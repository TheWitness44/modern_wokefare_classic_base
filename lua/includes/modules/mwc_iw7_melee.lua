-- Infinite Warfare's melee weapons (meleeOnly WeaponDefs with supportsAlternateMelee: Rave in the Redwoods' golf club,
-- machete, spiked bat and two-headed axe). The rules are iw7_ship's (the unpacked dump, IDA); the numbers are each
-- weapon's WeaponDef and anim package (SWEP.IW7Melee, written by CoDTools/mwc_iw7_melee_20261017 gen_melee_lua.py).
--
--   buttons 0x1403238E0   on a melee-only weapon the attack button is sent as the melee button; the ADS button sends
--                         the throw bit (0x80000) with its own. On a supportsAlternateMelee weapon 0x1407227E0 swaps
--                         their roles: the melee button (mouse 1, and MW Base's melee bind) swings the alternate set
--                         (ALT_MELEE), the throw bit (mouse 2) the primary set (MELEE). SWEP:TriggerLogic sends them.
--   press 0x1407227E0     a press starts a swing when none is on. During one, in zombies (game mode 3, feature 131),
--                         a press starts the next at once when the clip playing has passed its "interruptible"
--                         notetrack: time left <= (1 - the notetrack's fraction) x the swing's melee time (0x140728210).
--   variant 0x14071BEF0   the primary and the alternate sets each remember their last variant; the next is drawn from
--                         the others (0x1406F5FC0 over count - 1, moved up past the last): of two they alternate, and
--                         the first swing is the second variant.
--   start 0x140728FF0     with a lunge target (0x1407295C0: the aim-assist melee target, within the charge reach, a
--                         clear line at +18 units) the charge: the HIT clip, contact after max(timers[0] or [2], 200)
--                         ms, done after meleeChargeTime (altMeleeChargeTime). Otherwise the swipe: the SWIPE clip, the
--                         contact at once, done after iMeleeTime (altMeleeTime).
--   reach 0x140740B50     by the attacker's stance (0x1406FB1D0): standing playerMeleeRangeStanding, or for a charge
--                         playerMeleeRangeChargeStanding; crouched the Crouched pair; prone playerMeleeRangeProne; a
--                         charge with Commando (specialty_extendedmelee) 176.
--   contact 0x140728ED0   a charge's result picks its clip from the contact on (0x1407294F0): a kill restarts on the
--                         FATAL clip, a miss on the MISS clip, a hit keeps the HIT clip. The result is the server's:
--                         1 when no one is hit (0x140B68A70), else 2 + (the victim's health <= 0) (0x140B6AB10).
--   end 0x140728C30       when the swing's time is up the weapon goes back to its idle (0x140727910), cutting a longer
--                         clip short.
--   sounds 0x140875C10    the impact alias families melee_<meleeImpactType>_<victim>_default_<nonfatal|fatal> and
--                         melee_<type>_env (SWEP.IW7Melee.Sounds: Hit, Fatal, Env); the swing is the weapon's own swipe
--                         (or its clips' notetracks: the Katana's).
--   combo                 a weapon whose animOverrides name the "combosequence" attachment (the Katana's two: three
--                         steps, SWEP.IW7Melee.Steps) has a package per step, its own idle, raise, drop, sprint and
--                         swings. A swing's end moves to the next step (0x14071E5E0 / 0x140728C30), and so does the next
--                         press once 70% of the swing's melee time is gone (0x14071F7E0: bg_allowMeleeComboInterrupts 1,
--                         bg_timeRequiredInMeleeBeforeInterrupt 0.7), which starts the next step's swing at once. Its
--                         variants are drawn from all of the step's (0x14071BEF0), repeats and all.
-- The aim-assist target, the lunge, the view's turn toward the target and the rays are Ghosts' (mwc_quick_knife: the IW6
-- code IW7's descends from), on the WeaponDef's melee overrides: the aim-assist region (aim_automelee_region_width /
-- height), its view lerp and turn limits (aim_automelee_lerp, maxYawMovement, maxPitchMovement), the melee box
-- (player_meleeWidth / Height) and the charge height tolerance.
AddCSLuaFile()
require("mwc_hitreg")
require("mwc_perks")
module("mwc_iw7_melee", package.seeall)

TASK = "IW7Melee"

MODE_NONE, MODE_SWIPE, MODE_CHARGE = 0, 1, 2
RESULT_PENDING, RESULT_MISS, RESULT_HIT, RESULT_FATAL = 0, 1, 2, 3

-- a charge's contact comes no sooner than this (0x140728FF0)
local CONTACT_FLOOR = 0.2
-- a charge's reach with Commando (0x140740B50)
local COMMANDO_REACH = 176
-- bg_timeRequiredInMeleeBeforeInterrupt: the share of a combo swing's melee time before the next press cuts it short
local COMBO_INTERRUPT = 0.7
-- Ghosts' aim-assist melee range, its lunge and its rays (mwc_quick_knife)
local TARGET_RANGE = 100
local TARGET_LINE_HEIGHT = 18
local LUNGE_SPEED, LUNGE_MAX_UP, LUNGE_STOP = 600, 50, 30
local TRACE_BACK = 10
local FAN = {{0.5, 0}, {-0.5, 0}, {0, 0.5}, {0, -0.5}, {1, 1}, {-1, 1}, {1, -1}, {-1, -1}}
-- the virtual screen the aim-assist region is laid out on
local SCREEN_W, SCREEN_H = 640, 480
-- every melee's damage roll (Ghosts 0x1403DB440: + rand % 5); MW Base's bash pushes ragdolls 100 per damage point
local DAMAGE_ROLL = 4
local DAMAGE_FORCE = 100

local frictionConVar = GetConVar("sv_friction")
local stopSpeedConVar = GetConVar("sv_stopspeed")

-- ---------------------------------------------------------------------------------------------------------------------
-- state: mode + 4 * result + 16 * alternate + 32 * variant; the last variants: primary + 4 * alternate

local function readState(weapon)
    local s = weapon:GetIW7MeleeState()
    return s % 4, math.floor(s / 4) % 4, math.floor(s / 16) % 2 == 1, math.floor(s / 32) % 4
end

local function writeState(weapon, mode, result, alt, variant)
    weapon:SetIW7MeleeState(mode + result * 4 + (alt and 16 or 0) + variant * 32)
end

function Uses(weapon)
    return weapon.IW7Melee ~= nil and weapon.GetIW7MeleeState ~= nil
end

-- the task's network vars, on the weapons that carry SWEP.IW7Melee only
function SetupDataTables(weapon)
    weapon:CustomNetworkVar("Int", "IW7MeleeState")
    weapon:CustomNetworkVar("Int", "IW7MeleeLast")
    weapon:CustomNetworkVar("Entity", "IW7MeleeTarget")
    weapon:CustomNetworkVar("Float", "IW7MeleeStart")
    weapon:CustomNetworkVar("Float", "IW7MeleeContact")
    weapon:CustomNetworkVar("Float", "IW7MeleeEnd")
    -- a combo weapon's step (0-based)
    weapon:CustomNetworkVar("Int", "IW7MeleeStep")
end

local function isCurrentTask(weapon)
    local task = weapon.Tasks[weapon:GetCurrentTask()]
    return task ~= nil and task.Name == TASK
end

-- a swing on now
function IsSwinging(weapon)
    if not Uses(weapon) then return false end
    local mode = readState(weapon)
    return mode ~= MODE_NONE and isCurrentTask(weapon)
end

-- the swing sets of the weapon, or of a combo weapon's step now
local function setOf(weapon, alt)
    local cfg = weapon.IW7Melee
    local holder = cfg.Steps and cfg.Steps[weapon:GetIW7MeleeStep() + 1] or cfg
    return alt and holder.Alt or holder.Primary
end

local function advanceStep(weapon)
    local steps = weapon.IW7Melee.Steps
    if not steps then return end
    weapon:SetIW7MeleeStep((weapon:GetIW7MeleeStep() + 1) % #steps)
end

-- the clip playing: the swipe's, or the charge's hit clip until its result picks the kill's or the miss's
local function currentKind(mode, result)
    if mode == MODE_SWIPE then return "Swipe" end
    if result == RESULT_FATAL then return "Fatal" end
    if result == RESULT_MISS then return "Miss" end
    return "Hit"
end

-- ---------------------------------------------------------------------------------------------------------------------
-- the lunge target

local function isProne(ply)
    if not ply:IsPlayer() then return false end
    if IW4Prone and IW4Prone.IsProne then return IW4Prone.IsProne(ply) == true end
    return ply.IsProne ~= nil and ply:IsProne() == true
end

local function isAlive(ent)
    if ent:IsPlayer() then return ent:Alive() end
    return ent:Health() > 0
end

local function isActor(ent)
    return IsValid(ent) and (ent:IsPlayer() or ent:IsNPC() or ent:IsNextBot())
end

local function isCandidate(ply, ent)
    if ent == ply or not isAlive(ent) then return false end
    if ent:IsPlayer() then
        return not (GAMEMODE.TeamBased and ent:Team() == ply:Team())
    end
    if not (ent:IsNPC() or ent:IsNextBot()) then return false end
    if ent:GetOwner() == ply or (ent.GetDogOwner ~= nil and ent:GetDogOwner() == ply) then return false end
    -- dispositions are server-side; the server's pick overrides a client that lunged at a friend
    if SERVER and ent:IsNPC() and ent:Disposition(ply) == D_LI then return false end
    return true
end

-- 0x1406FB1D0 / 0x140740B50: the reach by the attacker's stance, the charge's or the swipe's
local function reach(cfg, ply, charge)
    if charge and mwc_perks.Has(ply, "specialty_extendedmelee") then return COMMANDO_REACH end
    if isProne(ply) then return cfg.Range.Prone end
    if ply:Crouching() then return charge and cfg.ChargeRange.Crouch or cfg.Range.Crouch end
    return charge and cfg.ChargeRange.Stand or cfg.Range.Stand
end

-- the target's box on screen as the view's tangent plane (x right, y up), nil when it's wholly behind: the FOV is the
-- 4:3 one, the screen assumed 16:9 (a player with no FOV set reads 0: Source's 90)
local function screenBox(ply, ent)
    local eye, ang = ply:EyePos(), ply:EyeAngles()
    local fwd, right, up = ang:Forward(), ang:Right(), ang:Up()
    local fov = ply:GetFOV()
    if fov <= 1 then fov = 90 end
    local tanY = math.tan(math.rad(fov * 0.5)) * 0.75
    local tanX = tanY * 16 / 9
    local mins, maxs = ent:WorldSpaceAABB()
    local loX, hiX, loY, hiY = math.huge, -math.huge, math.huge, -math.huge
    local inFront = false
    for i = 0, 7 do
        local corner = Vector(i % 2 == 0 and mins.x or maxs.x, i % 4 < 2 and mins.y or maxs.y, i < 4 and mins.z or maxs.z)
        local d = corner - eye
        local depth = d:Dot(fwd)
        if depth > 1 then
            inFront = true
            local x, y = d:Dot(right) / depth, d:Dot(up) / depth
            loX, hiX, loY, hiY = math.min(loX, x), math.max(hiX, x), math.min(loY, y), math.max(hiY, y)
        end
    end
    if not inFront then return nil end
    return loX / tanX, hiX / tanX, loY / tanY, hiY / tanY
end

-- the WeaponDef's aim-assist region: a box of the 640x480 screen around its centre
local function inRegion(ply, ent, region)
    local loX, hiX, loY, hiY = screenBox(ply, ent)
    if loX == nil then return false end
    local halfX, halfY = region.Width / SCREEN_W, region.Height / SCREEN_H
    return hiX >= -halfX and loX <= halfX and hiY >= -halfY and loY <= halfY
end

-- 0x1407295C0: not prone, within the charge height tolerance and the charge reach, a clear line at +18
local function isLungeValid(ply, ent, cfg)
    if isProne(ent) then return false end
    local from, to = ply:GetPos(), ent:GetPos()
    if math.abs(from.z - to.z) > cfg.ChargeHeight then return false end
    if from:Distance(to) > reach(cfg, ply, true) then return false end
    local lift = Vector(0, 0, TARGET_LINE_HEIGHT)
    local tr = util.TraceLine({start = from + lift, endpos = to + lift, filter = ply, mask = MASK_PLAYERSOLID})
    return not tr.StartSolid and (tr.Fraction >= 1 or tr.Entity == ent)
end

-- the nearest-to-crosshair enemy in reach and in the region; none off the ground, on a ladder or in noclip
local function findTarget(ply, cfg)
    if not ply:IsOnGround() or ply:GetMoveType() ~= MOVETYPE_WALK then return nil end
    local origin, eye, aim = ply:GetPos(), ply:EyePos(), ply:GetAimVector()
    local best, bestDot
    for _, ent in ipairs(ents.FindInSphere(origin, TARGET_RANGE)) do
        if isCandidate(ply, ent) and origin:Distance(ent:GetPos()) <= TARGET_RANGE and inRegion(ply, ent, cfg.Region)
            and isLungeValid(ply, ent, cfg) then
            local dot = aim:Dot((ent:WorldSpaceCenter() - eye):GetNormalized())
            if best == nil or dot > bestDot then
                best, bestDot = ent, dot
            end
        end
    end
    return best
end

-- ---------------------------------------------------------------------------------------------------------------------
-- sounds

-- path_0.wav .. path_<count - 1>.wav, or path.wav alone
local function takes(path, count)
    if count <= 1 then return path .. ".wav" end
    local files = {}
    for i = 0, count - 1 do
        files[#files + 1] = path .. "_" .. i .. ".wav"
    end
    return files
end

-- a weapon's sound scripts: sets = {name = take count}, from sound/<folder>/<name>[_<i>].wav, at IW7's LN.75 level
function AddSounds(prefix, folder, sets)
    for name, count in pairs(sets) do
        sound.Add({name = prefix .. name, channel = CHAN_STATIC, volume = 1, level = 75, pitch = 100,
            sound = takes(folder .. name, count)})
    end
end

-- the swing: the owner's predicted take, and the server's for everyone else (a predicted weapon's server sounds skip
-- their owner in multiplayer)
local function emitSwing(weapon)
    local name = weapon.IW7Melee.Sounds.Swing
    if not name then return end
    if CLIENT then
        if IsFirstTimePredicted() then weapon:EmitSound(name) end
    else
        weapon:EmitSound(name)
    end
end

local function impactSound(weapon, result)
    local sounds = weapon.IW7Melee.Sounds
    if result == RESULT_FATAL then return sounds.Fatal or sounds.Hit end
    if result == RESULT_HIT then return sounds.Hit end
    return sounds.Env
end

-- the impact is the server's to know (a kill or not): everyone else hears its take, the owner theirs through
-- SWEP:IW7MeleeImpact (CallOnClient)
local function emitImpact(weapon, result)
    weapon:EmitSound(impactSound(weapon, result))
    if not game.SinglePlayer() then
        weapon:CallOnClient("IW7MeleeImpact", tostring(result))
    end
end

-- SWEP:IW7MeleeImpact on the owner's client
function PlayImpact(weapon, result)
    weapon:EmitSound(impactSound(weapon, tonumber(result) or RESULT_MISS))
end

-- ---------------------------------------------------------------------------------------------------------------------
-- the swing

-- one ray: through the Ghosts hit registration when it's on (context), else Source's own trace
local function traceRay(ply, context, from, to)
    local tr = context and mwc_hitreg.TraceMelee(context, from, to)
        or util.TraceLine({start = from, endpos = to, filter = ply, mask = MASK_SHOT})
    if tr.Hit and not tr.HitSky then return tr end
    return nil
end

-- Ghosts' rays (0x1403DAB90) on the WeaponDef's melee box: the centre ray's hit wins; past nothing, the fan, where an
-- actor any ray reaches wins and otherwise the closest hit
local function meleeTrace(ply, cfg, range, context)
    local ang = ply:EyeAngles()
    local fwd, right, up = ang:Forward(), ang:Right(), ang:Up()
    local start = ply:EyePos() - fwd * TRACE_BACK
    local finish = start + fwd * range
    local centre = traceRay(ply, context, start, finish)
    if centre then return centre end

    local closest
    for _, ray in ipairs(FAN) do
        local tr = traceRay(ply, context, start, finish + right * (ray[1] * cfg.Width) + up * (ray[2] * cfg.Height))
        if tr and isActor(tr.Entity) then return tr end
        if tr and (closest == nil or tr.Fraction < closest.Fraction) then closest = tr end
    end
    return closest
end

local function bleed(ent, pos, normal)
    -- the victim's blood colour: GMod's EffectData starts at 50, not BLOOD_COLOR_RED
    local color = ent:GetBloodColor()
    if color == DONT_BLEED then return end
    local blood = EffectData()
    blood:SetOrigin(pos)
    blood:SetNormal(normal)
    blood:SetEntity(ent)
    blood:SetColor(color)
    util.Effect("BloodImpact", blood)
end

local function applyDamage(weapon, ply, ent, hitPos, hitNormal, forceDir, cfg, damageScale)
    local living = isActor(ent) and isAlive(ent)
    if living then
        bleed(ent, hitPos, hitNormal)
    end
    local damage = math.max(1, math.Round((cfg.Damage + math.random(0, DAMAGE_ROLL)) * (damageScale or 1)))
    local dmg = DamageInfo()
    dmg:SetDamage(damage)
    dmg:SetAttacker(ply)
    dmg:SetInflictor(weapon)
    dmg:SetDamageType(cfg.DamageType or DMG_CLUB)
    dmg:SetDamagePosition(hitPos)
    dmg:SetDamageForce(forceDir * damage * DAMAGE_FORCE)
    ent:TakeDamageInfo(dmg)
    if not living then return RESULT_MISS end
    return isAlive(ent) and RESULT_HIT or RESULT_FATAL
end

-- the server's damage; the result: a living target killed or not, else a miss (whatever else was struck)
local function hurt(weapon, ply, tr, cfg)
    local ent = tr.Entity
    if tr.HitWorld or not IsValid(ent) then
        if tr.HitWorld and cfg.Decal then
            -- a blade's cut (SWEP.IW7Melee.Decal); a blunt weapon leaves none
            util.Decal(cfg.Decal, tr.HitPos + tr.HitNormal, tr.HitPos - tr.HitNormal)
        end
        return RESULT_MISS
    end
    return applyDamage(weapon, ply, ent, tr.HitPos, tr.HitNormal, tr.Normal, cfg, 1)
end

-- opt-in IW7 zombies cone cleave (zombies_weapons.gsc axe_damage_cone / cp_disco.gsc katana_damage_cone):
-- SWEP.IW7Melee.MultiHit = { MaxTargets, FOV, Range, BackOffset, DamageScale, RequirePrimaryHit }
local function cleave(weapon, ply, cfg, swingRange, primaryEnt, result)
    local mh = cfg.MultiHit
    if not istable(mh) then return result end
    local maxTargets = mh.MaxTargets or 0
    if maxTargets <= 1 then return result end
    if mh.RequirePrimaryHit ~= false and not IsValid(primaryEnt) then return result end

    local extraCap = IsValid(primaryEnt) and (maxTargets - 1) or maxTargets
    if extraCap <= 0 then return result end

    local range = mh.Range or swingRange
    local rangeSqr = range * range
    local cosFov = math.cos(math.rad(mh.FOV or 45))
    local backOffset = mh.BackOffset or 25
    local damageScale = mh.DamageScale or 1

    local eye = ply:EyePos()
    local fwd = ply:EyeAngles():Forward()
    local coneOrigin = eye - fwd * backOffset
    local plyPos = ply:GetPos()

    local candidates = {}
    for _, ent in ipairs(ents.FindInSphere(plyPos, range + 64)) do
        if ent ~= primaryEnt and isCandidate(ply, ent) then
            local targetPos = ent:WorldSpaceCenter()
            local distSqr = math.min(plyPos:DistToSqr(ent:GetPos()), eye:DistToSqr(targetPos))
            if distSqr <= rangeSqr then
                local dir = (targetPos - coneOrigin):GetNormalized()
                if dir:Dot(fwd) >= cosFov then
                    local los = util.TraceLine({
                        start = eye,
                        endpos = targetPos,
                        filter = ply,
                        mask = MASK_SOLID_BRUSHONLY
                    })
                    if not los.Hit then
                        candidates[#candidates + 1] = {
                            ent = ent,
                            distSqr = distSqr,
                            pos = targetPos,
                            dir = dir
                        }
                    end
                end
            end
        end
    end

    if #candidates == 0 then return result end
    table.sort(candidates, function(a, b) return a.distSqr < b.distSqr end)

    local hitCount = math.min(#candidates, extraCap)
    for i = 1, hitCount do
        local c = candidates[i]
        if IsValid(c.ent) and isAlive(c.ent) then
            local hitRes = applyDamage(weapon, ply, c.ent, c.pos, -c.dir, c.dir, cfg, damageScale)
            if hitRes > result then
                result = hitRes
            end
        end
    end
    return result
end

-- the contact: the rays, the damage and the impact on the server; a charge's clip from its result on. The client
-- traces nothing and keeps the hit clip; the server's state and clip reach it
local function resolve(weapon)
    local ply = weapon:GetOwner()
    local cfg = weapon.IW7Melee
    local mode, _, alt, variant = readState(weapon)
    if CLIENT then
        writeState(weapon, mode, RESULT_HIT, alt, variant)
        return
    end

    local swingRange = reach(cfg, ply, mode == MODE_CHARGE)
    local context = mwc_hitreg.MeleeContext(ply)
    if context == nil then ply:LagCompensation(true) end
    local tr = meleeTrace(ply, cfg, swingRange, context)
    if context == nil then ply:LagCompensation(false) end
    local eye = ply:EyePos()
    hook.Run("MWC_MeleeSwing", ply, eye, tr and tr.HitPos or eye + ply:EyeAngles():Forward() * swingRange)

    local result = RESULT_MISS
    local primaryEnt = nil
    if tr then
        result = hurt(weapon, ply, tr, cfg)
        if result == RESULT_HIT or result == RESULT_FATAL then
            primaryEnt = tr.Entity
        end
    end
    local prevResult = result
    result = cleave(weapon, ply, cfg, swingRange, primaryEnt, result)
    if tr or result ~= prevResult then
        emitImpact(weapon, result)
    end
    writeState(weapon, mode, result, alt, variant)
    if mode ~= MODE_CHARGE or result == RESULT_HIT then return end
    local variants = setOf(weapon, alt).Variants[variant + 1]
    local clip = variants[currentKind(mode, result)]
    -- a weapon whose fatal or miss is its swing's own clip (the Katana's, the Nunchucks') goes on with it: restarted, its
    -- sound notetracks would play a second time over the first (USER 2026-10-20)
    if clip == variants[currentKind(mode, RESULT_PENDING)] then return end
    -- and another clip comes in where the swing is, not from its start: from the beginning it read as the lunge playing
    -- again (USER 2026-10-20), as the quick knife's miss enters at its contact frame
    if clip and weapon:GetAnimation(clip) then
        weapon:PlayViewModelAnimation(clip, CurTime() - weapon:GetIW7MeleeStart())
    end
end

-- 0x14071BEF0: alone, the one variant; a combo weapon's, any of its step's; else one of the others than the set's last
-- (0x1406F5FC0 over count - 1, moved up past the last): of two they alternate
local function pickVariant(weapon, alt, count)
    if count <= 1 then return 0 end
    local r = util.SharedRandom("MWC_IW7MeleeVariant", 0, 1, math.floor(CurTime() * 1000))
    if weapon.IW7Melee.Steps then
        return math.min(math.floor(r * count), count - 1)
    end
    local last = weapon:GetIW7MeleeLast()
    local lastPrimary, lastAlt = last % 4, math.floor(last / 4) % 4
    local pick = math.min(math.floor(r * (count - 1)), count - 2)
    if pick >= (alt and lastAlt or lastPrimary) then
        pick = pick + 1
    end
    weapon:SetIW7MeleeLast(alt and lastPrimary + pick * 4 or pick + lastAlt * 4)
    return pick
end

local function begin(weapon, alt)
    local ply = weapon:GetOwner()
    local cfg = weapon.IW7Melee
    local set = setOf(weapon, alt)
    local now = CurTime()
    local variant = pickVariant(weapon, alt, #set.Variants)
    local target = findTarget(ply, cfg)
    local mode, contact, finish
    if IsValid(target) then
        mode, contact, finish = MODE_CHARGE, now + math.max(set.Delay, CONTACT_FLOOR), now + set.ChargeTime
    else
        target = NULL
        mode, contact, finish = MODE_SWIPE, now, now + set.Time
    end

    weapon:SetIW7MeleeTarget(target)
    weapon:SetIW7MeleeStart(now)
    weapon:SetIW7MeleeContact(contact)
    weapon:SetIW7MeleeEnd(finish)
    writeState(weapon, mode, RESULT_PENDING, alt, variant)
    weapon:SetNextPrimaryFire(finish)
    weapon:SetNextSecondaryFire(finish)

    weapon:PlayViewModelAnimation(set.Variants[variant + 1][currentKind(mode, RESULT_PENDING)])
    local holdType = weapon.HoldTypes and weapon.HoldTypes[weapon:GetCurrentHoldType()]
    if holdType and holdType.Melee then
        weapon:PlayerGesture(GESTURE_SLOT_ATTACK_AND_RELOAD, holdType.Melee)
    end
    emitSwing(weapon)
    if mode == MODE_SWIPE then resolve(weapon) end
end

-- the next swing may start: in zombies (0x140728210) past the clip's "interruptible" notetrack; on a combo weapon
-- (0x14071F7E0) once 70% of the swing's melee time is gone. Never during a charge's run-in
local function canChain(weapon)
    local cfg = weapon.IW7Melee
    local mode, result, alt, variant = readState(weapon)
    if mode == MODE_NONE or (mode == MODE_CHARGE and result == RESULT_PENDING) then return false end
    local set = setOf(weapon, alt)
    local remaining = math.max(weapon:GetIW7MeleeEnd() - CurTime(), 0)
    if cfg.Interruptible then
        local anim = weapon:GetAnimation(set.Variants[variant + 1][currentKind(mode, result)])
        local fraction = anim and anim.Interruptible
        if fraction and fraction > 0 and remaining <= (1 - fraction) * set.Time then return true end
    end
    return cfg.Steps ~= nil and set.Time - remaining >= COMBO_INTERRUPT * set.Time
end

-- the attack button (alt false) or the melee bind (alt true)
function Press(weapon, alt)
    if not Uses(weapon) or weapon:HasFlag("Holstering") then return end
    if IsSwinging(weapon) then
        if canChain(weapon) then
            -- a combo weapon cut short moves on to its next step now (0x1407227E0)
            advanceStep(weapon)
            begin(weapon, alt)
        end
        return
    end
    weapon.m_IW7MeleeAlt = alt
    weapon:TrySetTask(TASK)
    weapon.m_IW7MeleeAlt = nil
end

-- the task (tasks/task_iw7melee.lua)
function CanStart(weapon)
    return Uses(weapon) and weapon:CanMelee()
end

function Start(weapon)
    begin(weapon, weapon.m_IW7MeleeAlt == true)
end

-- true once the swing's time is up: the weapon idles again (a combo weapon in its next step's idle)
function Think(weapon)
    local mode, result = readState(weapon)
    if mode == MODE_NONE then return true end
    local now = CurTime()
    if result == RESULT_PENDING and now >= weapon:GetIW7MeleeContact() then
        resolve(weapon)
    end
    if now < weapon:GetIW7MeleeEnd() then return false end
    local _, _, alt, variant = readState(weapon)
    writeState(weapon, MODE_NONE, RESULT_PENDING, alt, variant)
    advanceStep(weapon)
    weapon:PlayViewModelAnimation(weapon:GetIdleAnimation())
    return true
end

-- holstered or otherwise cut off: no lunge left; a combo weapon leaving its swing moves on a step all the same
-- (0x14071E5E0: whatever the weapon state goes to)
function Stop(weapon)
    local mode, _, alt, variant = readState(weapon)
    writeState(weapon, MODE_NONE, RESULT_PENDING, alt, variant)
    weapon:SetIW7MeleeEnd(0)
    if mode ~= MODE_NONE then advanceStep(weapon) end
end

-- ---------------------------------------------------------------------------------------------------------------------
-- the lunge (predicted movement): Ghosts' until the contact

-- Source's ground friction runs after the move hook; a speed meant to stand has to be raised to come out of it
local function precompensate(ply, vx, vy)
    local speed = math.sqrt(vx * vx + vy * vy)
    if speed <= 0 or not ply:IsOnGround() then return vx, vy end
    local k = frictionConVar:GetFloat() * FrameTime()
    local stop = stopSpeedConVar:GetFloat()
    local want = speed / (1 - k) >= stop and speed / (1 - k) or speed + stop * k
    return vx * want / speed, vy * want / speed
end

-- toward a point 30 units short of the target, leading its velocity, at up to 600 u/s (upward 50 at most); within 30
-- it stops
local function lungeVelocity(ply, mv, target, contact)
    local t = contact - CurTime()
    local vel = mv:GetVelocity()
    local origin, goal = mv:GetOrigin(), target:GetPos()
    local awayX, awayY = origin.x - goal.x, origin.y - goal.y
    local dist = math.sqrt(awayX * awayX + awayY * awayY)
    local vx, vy = 0, 0

    if dist > LUNGE_STOP then
        awayX, awayY = awayX / dist, awayY / dist
        local lead = target:GetVelocity()
        vx = (goal.x + awayX * LUNGE_STOP - origin.x + lead.x * t) / t
        vy = (goal.y + awayY * LUNGE_STOP - origin.y + lead.y * t) / t
        local speed = math.sqrt(vx * vx + vy * vy)
        if speed > LUNGE_SPEED then
            vx, vy = vx * LUNGE_SPEED / speed, vy * LUNGE_SPEED / speed
        end
        local ft = FrameTime()
        local nx, ny = origin.x + vx * ft - goal.x, origin.y + vy * ft - goal.y
        if nx * nx + ny * ny <= LUNGE_STOP * LUNGE_STOP then
            vx, vy = 0, 0
        end
    end

    vel.x, vel.y = precompensate(ply, vx, vy)
    vel.z = math.min(vel.z, LUNGE_MAX_UP)
    return vel
end

hook.Add("SetupMove", "MWCIW7Melee_Lunge", function(ply, mv)
    local weapon = ply:GetActiveWeapon()
    if not IsValid(weapon) or not Uses(weapon) then return end
    local mode, result = readState(weapon)
    if mode ~= MODE_CHARGE or result ~= RESULT_PENDING then return end
    local now, contact = CurTime(), weapon:GetIW7MeleeContact()
    if now >= contact then return end

    local target = weapon:GetIW7MeleeTarget()
    local vel
    if IsValid(target) and isAlive(target) then
        vel = lungeVelocity(ply, mv, target, contact)
    else
        vel = mv:GetVelocity()
        vel.x, vel.y = 0, 0
    end
    mv:SetVelocity(vel)
    mv:SetForwardSpeed(0)
    mv:SetSideSpeed(0)
    mv:SetUpSpeed(0)
end)

if SERVER then return end

-- ---------------------------------------------------------------------------------------------------------------------
-- the swing on the viewmodel: mg_viewmodel sends each clip in one unreliable message, and a lost one (or one overtaken
-- by the idle of a raise the tick before: the class melee's quick swing) let the swing play out unseen, the weapon held
-- idle (USER 2026-10-20). A swing whose clip isn't showing a moment in has it played here, where the swing is by now
-- (no tick: its sounds came with the swing).
local SHOWN_AFTER = 0.1

hook.Add("Think", "MWCIW7Melee_SwingShown", function()
    local weapon = LocalPlayer():GetActiveWeapon()
    if not IsValid(weapon) or not Uses(weapon) then return end
    local mode, result, alt, variant = readState(weapon)
    if mode == MODE_NONE then return end
    local now, start = CurTime(), weapon:GetIW7MeleeStart()
    if now - start < SHOWN_AFTER or now >= weapon:GetIW7MeleeEnd() then return end
    local variants = setOf(weapon, alt).Variants[variant + 1]
    local clip = variants and variants[currentKind(mode, result)]
    if not clip or not weapon:GetAnimation(clip) then return end
    local vm = weapon:GetViewModel()
    if not IsValid(vm) or vm.PlayAnimation == nil then return end
    local name = weapon:GetTranslatedAnimIndex(clip)
    if vm.m_LastSequenceIndex == name then return end
    vm:PlayAnimation(name, true, now - start)
end)

-- ---------------------------------------------------------------------------------------------------------------------
-- the view turns toward the target until the contact (client aim assist): aim_automelee_lerp x the gap a second, the
-- turn held within aim_automelee_maxYawMovement / maxPitchMovement of the view at the press

local turn = {start = -1, p = 0, y = 0}

hook.Add("CreateMove", "MWCIW7Melee_ViewTurn", function(cmd)
    local ply = LocalPlayer()
    if not IsValid(ply) or not ply:Alive() then return end
    local weapon = ply:GetActiveWeapon()
    if not IsValid(weapon) or not Uses(weapon) then return end
    local mode, result = readState(weapon)
    if mode ~= MODE_CHARGE or result ~= RESULT_PENDING then return end
    if CurTime() >= weapon:GetIW7MeleeContact() then return end
    local target = weapon:GetIW7MeleeTarget()
    if not IsValid(target) or not isAlive(target) then return end

    local delta = target:WorldSpaceCenter() - ply:EyePos()
    if delta:LengthSqr() < 1e-4 then return end

    local cfg = weapon.IW7Melee
    local ang = cmd:GetViewAngles()
    ang.p = math.Clamp(math.NormalizeAngle(ang.p), -89, 89)
    ang.y = math.NormalizeAngle(ang.y)
    local start = weapon:GetIW7MeleeStart()
    if turn.start ~= start then
        turn.start, turn.p, turn.y = start, ang.p, ang.y
    end
    local want = delta:Angle()
    local wantP = math.Clamp(math.NormalizeAngle(want.p), -89, 89)
    local f = math.min(cfg.ViewLerp * FrameTime(), 1)
    local p = ang.p + math.AngleDifference(wantP, ang.p) * f
    local y = ang.y + math.AngleDifference(want.y, ang.y) * f
    ang.p = math.Clamp(turn.p + math.Clamp(math.AngleDifference(p, turn.p), -cfg.MaxPitch, cfg.MaxPitch), -89, 89)
    ang.y = math.NormalizeAngle(turn.y + math.Clamp(math.AngleDifference(y, turn.y), -cfg.MaxYaw, cfg.MaxYaw))
    if ang.p ~= ang.p or ang.y ~= ang.y then return end
    ang.r = 0
    cmd:SetViewAngles(ang)
end)
