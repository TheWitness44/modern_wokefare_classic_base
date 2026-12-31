AddCSLuaFile()

-- MW2's launchers (gen_lua.py includes this for the M79, RPG-7, AT4-HS, Stinger and Javelin; mwc_iw4/gun.lua calls
-- its hooks):
-- * The shot (FireWeapon 0x5505B0): from the eye along the view, through the shot's spread for a rocket (the gun's IW
--   spread: hip, or adsSpread toward the maximum when fully aimed; Weapon_RocketLauncher_Fire 0x550290 picks the
--   direction like a bullet's) and straight for the M79's grenade (G_FireGrenade gets none). The rocket is
--   mwc_iw4_missile (SWEP.IW4Missile), the M79's grenade the M203's (mwc_m203_grenade).
-- * Lock-on, run on the server every 50 ms as MW2's scripts run it (maps/mp/_stinger.gsc StingerUsageLoop for the
--   Stinger and the AT4-HS, _javelin.gsc JavelinUsageLoop for the Javelin), with WorldPointInReticle_Circle (0x542890):
--   a point projected through a 65 degree view onto 640x480 lies within a radius of the centre. The Stinger locks
--   onto the nearest aircraft inside 75 that the eye can see (its centre or either end) for a second, keeps it inside
--   85 and in sight (half a second's grace), and beeps (stinger_locking every 0.6 s from the target's pick,
--   stinger_locked every 0.25 s once locked). The Javelin, while fully aimed (no button: the script locks on its own),
--   locks onto an aircraft inside 40 for 1.15 s, or else onto ground: twelve aim points 25 ms apart within 400 of their
--   average (four misses reset it), then 1.15 s on their average inside 45; points under 1100 away are too close. An
--   aircraft is a direct attack, ground a top attack. Its seek tone (javelin_clu_aquiring_lock) plays from the lock's
--   start every 0.6 s, once per try (LoopLocalSeekSound), its lock tone once; a reset stops both (ResetJavelinLocking's
--   StopLocalSound). The tones are MW2's aliases on their own channels (mwc_iw4_sound: each beep cuts the last).
-- * The trigger (PM_Weapon_FireWeapon 0x475FD0): requireLockonToFire needs a lock ("Lock-On Required"), and a lock
--   that's too close can't fire ("Too Close to Target"): MW2's denied messages (CG_DrawDeniedMessage 0x49DC50).
-- * The Javelin's view (ui_mp/javelin_overlay_hd.menu, with the expression functions 0x595AE0): the CLU frame, grain,
--   lock lines through the target (weaplockscreenposx/y, blinking at 15 Hz while locking), the seeker box, the CLU /
--   TOP / DIR / ROCKET / NO ROCKET lamps, and the too-close prompts; shown once fully aimed (adsjavelin). The gun and
--   hands go once the view's zoom passes 0.01 (CG_AddViewWeapon 0x4B5300, mg_viewmodel: SWEP:HidesViewModel).
-- * The RPG-7's rocket (rocketModel on tag_clip) shows while one is loaded, and reloadShowRocketTime into a reload.

require("mwc_spread")
require("mwc_scopes")
require("mwc_iw4_sound")

local CYCLE = 0.05
-- the ADS overlay's fraction past which CG_AddViewWeapon draws no view weapon (0x488840)
local OVERLAY_HIDES = 0.01
local RETICLE_FOV = 65
local LOCK_FLAG = {LOCKING = 1, LOCKED = 2, TOP = 4, DIRECT = 8, TOO_CLOSE = 0x10, NO_CLEARANCE = 0x20, POINT = 0x40}
SWEP.IW4LockFlags = LOCK_FLAG

-- MW2's English strings (localized_common_mp)
local DENIED = {
    lockon = "Lock-On Required",
    tooClose = "Too Close to Target",
    clearance = "Not Enough Room To Fire"
}
local PROMPT_NOFIRE = "TOO CLOSE TO TARGET - CANNOT FIRE"
local PROMPT_NOLOCK = "TOO CLOSE FOR LOCK-ON"

-- WorldPointInReticle_Circle: the point in the view, projected with fov onto the 640x480 screen, within radius of
-- its centre
local function inReticle(ply, point, fov, radius)
    local eye, ang = ply:EyePos(), ply:EyeAngles()
    local d = point - eye
    local x = d:Dot(ang:Forward())
    if x <= 0 then return false end
    local t = math.tan(math.rad(fov) * 0.5)
    local sx = d:Dot(-ang:Right()) / x * -320 / t
    local sy = d:Dot(ang:Up()) / x * -240 / (t * 0.75)
    return sx * sx + sy * sy < radius * radius
end

function SWEP:SetupLauncherDataTables()
    self:CustomNetworkVar("Int", "IW4LockFlags")
    self:CustomNetworkVar("Entity", "IW4LockEntity")
    self:CustomNetworkVar("Vector", "IW4LockPoint")
    -- until when a denied pull keeps the weapon in its fire state (LauncherAfterBuild)
    self:CustomNetworkVar("Float", "IW4FireBusy")
end

function SWEP:IW4Locked()
    return bit.band(self:GetIW4LockFlags(), LOCK_FLAG.LOCKED) ~= 0
end

-- the javelin's noAdsWhenMagEmpty
function SWEP:LauncherCanAim()
    return not (self.IW4NoAdsWhenEmpty and self:Clip1() <= 0)
end

-- A weapon with an ADS overlay (SWEP.IW4AdsOverlay: the Javelin's CLU) draws no gun or hands once the overlay's
-- fraction (0x4B6D50: the view's zoom fraction, GetZoomDelta) passes 0.01 (mg_viewmodel asks)
function SWEP:HidesViewModel()
    return self.IW4AdsOverlay == true and self:GetZoomDelta() > OVERLAY_HIDES
end

-- PM_Weapon_FireWeapon's checks: the denied message's key, or nil to fire
function SWEP:LauncherFireDenied()
    local lockon = self.IW4Lockon
    if not lockon then return end
    local flags = self:GetIW4LockFlags()
    if lockon.Required and bit.band(flags, LOCK_FLAG.LOCKED) == 0 then return "lockon" end
    if bit.band(flags, LOCK_FLAG.LOCKED) ~= 0 and bit.band(flags, LOCK_FLAG.TOO_CLOSE) ~= 0 then return "tooClose" end
    if bit.band(flags, LOCK_FLAG.NO_CLEARANCE) ~= 0 then return "clearance" end
end

-- the denied message drawn here when the IW4 Player Mechanics' HUD isn't there to draw it
local deniedFallback

local function showDenied(key)
    local text = DENIED[key]
    if not text then return end
    if IW4 and IW4.ShowDeniedText then
        IW4.ShowDeniedText(text)
    else
        deniedFallback = {text = text, at = CurTime()}
    end
end

function SWEP:IW4ShowDenied(key)
    if CLIENT then showDenied(key) end
end

local function notifyDenied(weapon, key)
    if SERVER then
        if game.SinglePlayer() then
            weapon:CallOnClient("IW4ShowDenied", key)
        end
    elseif IsFirstTimePredicted() then
        showDenied(key)
    end
end

-- After every build: the fire task asks the lock first. PM_Weapon_FireWeapon (0x475FD0) starts firing
-- (PM_Weapon_StartFiring 0x475B70: the fire state, weaponTime = fireTime, weaponDelay = fireDelay) BEFORE it checks the
-- lock, so a pull the lock denies still holds the weapon in its fire state for fireTime (the Javelin's 1.059 s): a
-- held trigger tries again only once that's over, and the shot comes up to fireTime after the lock tone. Each denied
-- pull shows the message again (its own predictable event). An empty tube reloads instead (0x475D90).
function SWEP:LauncherAfterBuild()
    local task = self:GetTaskByName("PrimaryFire")
    if not task or task.m_IW4LockGate then return end
    task.m_IW4LockGate = true
    local canBeSet = task.CanBeSet
    function task:CanBeSet(weapon)
        if CurTime() < weapon:GetIW4FireBusy() then return false end
        local adsFireOnly = weapon.AdsFireOnly
        if adsFireOnly == nil then adsFireOnly = weapon.IW4Missile ~= nil end
        if adsFireOnly and weapon:Clip1() > 0 and weapon:GetAimDelta() < 0.95 then
            return false
        end
        local lockon = weapon.IW4Lockon
        if lockon and lockon.Kind == "javelin" and not weapon.m_IW4ReleaseFire then
            -- While fully aimed, holding Left-Click primes ground lock and releasing fires once locked.
            if weapon:GetAimDelta() >= 0.95 then
                local flags = weapon:GetIW4LockFlags()
                local locked = bit.band(flags, LOCK_FLAG.LOCKED) ~= 0
                local isPoint = bit.band(flags, LOCK_FLAG.POINT) ~= 0
                if not locked or isPoint or weapon.m_IW4HoldToRelease then
                    return false
                end
            end
        end
        local denied = weapon:LauncherFireDenied()
        if denied then
            if weapon:Clip1() > 0 then
                weapon:SetIW4FireBusy(CurTime() + 60 / weapon.Primary.RPM)
                notifyDenied(weapon, denied)
            end
            return false
        end
        return canBeSet(self, weapon)
    end
end

-- IW's shot direction: around the circle, at a linear random radius of tan(spread)
local function spreadDirection(angles, degrees)
    local theta = math.Rand(0, 1) * math.pi * 2
    local r = math.tan(math.rad(degrees)) * math.Rand(0, 1)
    local dir = angles:Forward() + angles:Right() * (math.cos(theta) * r) + angles:Up() * (math.sin(theta) * r)
    dir:Normalize()
    return dir
end

function SWEP:IW4LockTarget()
    local flags = self:GetIW4LockFlags()
    if bit.band(flags, LOCK_FLAG.LOCKED) == 0 then return nil end
    local point = bit.band(flags, LOCK_FLAG.POINT) ~= 0
    local ent = self:GetIW4LockEntity()
    return {Locked = true, Entity = not point and IsValid(ent) and ent or nil, Offset = self.m_IW4LockOffset,
        Point = self:GetIW4LockPoint(), TopAttack = bit.band(flags, LOCK_FLAG.TOP) ~= 0}
end

function SWEP:Projectiles(shotIndex)
    if CLIENT then return end
    local owner = self:GetOwner()
    if not IsValid(owner) then return end
    local angles = self:GetFireEyeAngles() + self:GetFireViewPunchAngles() + self:GetBreathingSwayAngle()
        + mwc_scopes.SightKick(self)
    local start = owner:EyePos()
    local def = self.IW4Missile
    if not def then
        -- the M79: the M203's grenade, straight along the view
        local tbl = self.Projectile
        local grenade = ents.Create(tbl.Class)
        if not IsValid(grenade) then return end
        grenade.Weapon = self
        grenade.Projectile = table.Copy(tbl)
        grenade:SetPos(start)
        grenade:SetAngles(angles)
        grenade:SetOwner(owner)
        grenade:Spawn()
        return
    end
    local degrees = mwc_spread.Uses(self) and mwc_spread.Cone(self) * 5 or 0
    local projClass = self.Projectile and self.Projectile.Class
    local missile
    if projClass == "mwc_iw4_hs_missile" then
        missile = ents.Create("mwc_iw4_hs_missile")
    elseif projClass == "mwc_iw4_heat_missile" then
        missile = ents.Create("mwc_iw4_heat_missile")
    elseif projClass == "mwc_iw5_hedm_missile" then
        missile = ents.Create("mwc_iw5_hedm_missile")
    else
        missile = ents.Create("mwc_iw4_missile")
    end
    if not IsValid(missile) then return end
    missile.m_Weapon = self
    if missile.SetWeaponClass then missile:SetWeaponClass(self:GetClass()) end
    missile:SetPos(start)
    missile:Spawn()
    if missile.Launch then
        missile:Launch(owner, start, spreadDirection(angles, degrees), self:IW4LockTarget())
    end
end

-- The aircraft and vehicles a lock-on can take: Stinger/AT4-HS lock onto aircraft only; Javelin auto-locks onto
-- all vehicles (aircraft = direct attack, ground/sea vehicles = top attack) and never random geometry or entities.
local AIR_CLASSES = {npc_helicopter = true, npc_combinegunship = true, npc_combinedropship = true}

local function airborneGlide(ent)
    local glide = Glide
    local types = glide and glide.VEHICLE_TYPE
    return types ~= nil and (ent.VehicleType == types.HELICOPTER or ent.VehicleType == types.PLANE)
end

local function isAirTarget(ent)
    if AIR_CLASSES[ent:GetClass()] or ent.IW4AirTarget or ent.isWacAircraft then return true end
    if ent.IsGlideVehicle and airborneGlide(ent) then return true end
    if ent.LVS and (ent.VehicleType == "helicopter" or ent.VehicleType == "plane" or ent.LVS_AIRCRAFT) then return true end
    return false
end

local function isGroundVehicle(ent)
    if ent.hasExploded or ent.IsGlideSeat or IsValid(ent:GetParent()) then return false end
    if ent.IsGlideVehicle and not airborneGlide(ent) then return true end
    if ent.IsSimfphyscar or ent.IsScar then return true end
    if ent.LVS and not isAirTarget(ent) then return true end
    if ent:IsVehicle() and ent:GetClass() ~= "prop_vehicle_prisoner_pod" then return true end
    return false
end

local function friendly(ply, ent)
    if not GAMEMODE.TeamBased then return false end
    local driver = ent.GetDriver and ent:GetDriver()
    return IsValid(driver) and driver:IsPlayer() and driver ~= ply and driver:Team() == ply:Team()
end

local function targetList(ply, includeGround)
    local out = {}
    local riding = ply.GlideGetVehicle and ply:GlideGetVehicle()
    for _, ent in ents.Iterator() do
        if ent ~= ply:GetVehicle() and ent ~= riding and not ent.hasExploded then
            local match = isAirTarget(ent) or (includeGround and isGroundVehicle(ent))
            if match and not friendly(ply, ent) then
                out[#out + 1] = ent
            end
        end
    end
    hook.Run("MWC_IW4_LockTargets", ply, out)
    return out
end

local function sortByDistance(list, origin)
    table.sort(list, function(a, b) return a:GetPos():DistToSqr(origin) < b:GetPos():DistToSqr(origin) end)
    return list
end

-- GetPointInBounds: a point of the entity's box, -1..1 along each of its axes
local function pointInBounds(ent, x, y, z)
    local mins, maxs = ent:OBBMins(), ent:OBBMaxs()
    local center, extents = (mins + maxs) * 0.5, (maxs - mins) * 0.5
    return ent:LocalToWorld(center + Vector(extents.x * x, extents.y * y, extents.z * z))
end

-- BulletTracePassed without characters or clip brushes, passing the target and its children
local function tracePassed(ply, from, to, target)
    local tr = util.TraceLine({
        start = from,
        endpos = to,
        mask = MASK_VISIBLE,
        filter = function(ent)
            if ent == ply or ent == target then return false end
            if ent:GetParent() == target or ent:GetOwner() == target then return false end
            if ent:GetParent() == ply or ent:GetOwner() == ply then return false end
            return true
        end
    })
    return not tr.Hit or tr.HitSky or tr.Entity == target
end

local function targetInReticle(ply, target, fov, radius)
    if not IsValid(target) then return false end
    return inReticle(ply, target:WorldSpaceCenter(), fov, radius)
        or inReticle(ply, target:GetPos(), fov, radius)
end

-- _stinger.gsc LockSightTest (the centre, origin and the box's ends) / _javelin.gsc VehicleLockSightTest
local function sightTest(ply, target, center)
    if not IsValid(target) then return false end
    local eye = ply:EyePos()
    if tracePassed(ply, eye, target:WorldSpaceCenter(), target) then return true end
    if not center and tracePassed(ply, eye, target:GetPos(), target) then return true end
    if tracePassed(ply, eye, pointInBounds(target, 1, 0, 0), target) then return true end
    if tracePassed(ply, eye, pointInBounds(target, -1, 0, 0), target) then return true end
    return tracePassed(ply, eye, pointInBounds(target, 0, 0, -0.5), target)
end

if SERVER then
    -- playLocalSound / StopLocalSound: only the shooter hears it
    local function localSound(ply, alias)
        mwc_iw4_sound.PlayLocal(ply, alias)
    end

    local function stopLocalSound(ply, alias)
        mwc_iw4_sound.StopLocal(ply, alias)
    end

    -- A tone the scripts repeat in a thread of its own (LoopLocalSeekSound, LoopStingerLockingFeedback,
    -- LoopStingerLockedFeedback): now, then every interval, until the thread is ended (a notify, or a reset)
    local function startTone(state, alias, interval, now)
        state.tone = {alias = alias, interval = interval, next = now}
    end

    local function stopTone(state)
        state.tone = nil
    end

    -- the tone's thread, run after each cycle, where the script's waits end
    local function runTone(state, ply, now)
        local tone = state.tone
        if tone == nil or now < tone.next then return end
        tone.next = tone.next + tone.interval
        localSound(ply, tone.alias)
    end

    local function lockFree(wpn)
        wpn:SetIW4LockFlags(0)
        wpn:SetIW4LockEntity(NULL)
    end

    -- WeaponLockStart / WeaponLockFinalize (0x5238C0 / 0x5239B0): an entity or a point; locking, then locked with the
    -- attack mode (a third argument true = top attack, else direct)
    local function lockOn(wpn, target, offset, topAttack, final)
        local flags = bit.band(wpn:GetIW4LockFlags(), LOCK_FLAG.TOO_CLOSE + LOCK_FLAG.NO_CLEARANCE)
        if isvector(target) then
            flags = flags + LOCK_FLAG.POINT
            wpn:SetIW4LockPoint(target)
            wpn:SetIW4LockEntity(NULL)
        else
            wpn:SetIW4LockEntity(target)
        end
        flags = flags + LOCK_FLAG.LOCKING
        if final then
            flags = flags + LOCK_FLAG.LOCKED + (topAttack and LOCK_FLAG.TOP or LOCK_FLAG.DIRECT)
            wpn.m_IW4LockOffset = offset
        end
        wpn:SetIW4LockFlags(flags)
    end

    local function setTooClose(wpn, on)
        local flags = wpn:GetIW4LockFlags()
        flags = on and bit.bor(flags, LOCK_FLAG.TOO_CLOSE) or bit.band(flags, bit.bnot(LOCK_FLAG.TOO_CLOSE))
        wpn:SetIW4LockFlags(flags)
    end

    -- ---- the Stinger and the AT4-HS ---------------------------------------------------------------------------------
    local STINGER_LOCK_LENGTH = 1.0
    local LOST_SIGHT_LIMIT = 0.5

    local function stingerReset(wpn, state)
        if not state.used then return end
        for k in pairs(state) do state[k] = nil end
        lockFree(wpn)
    end

    local function stillValidStinger(ply, target)
        return IsValid(target) and targetInReticle(ply, target, RETICLE_FOV, 85)
    end

    -- SoftSightTest: half a second's grace out of sight
    local function softSight(wpn, state, ply, now, center, reset)
        if sightTest(ply, state.target, center) then
            state.lostSight = 0
            return true
        end
        if state.lostSight == 0 then state.lostSight = now end
        if now - state.lostSight >= LOST_SIGHT_LIMIT then
            reset(wpn, state)
            return false
        end
        return true
    end

    local function stingerCycle(wpn, state, ply, now)
        if wpn:GetAimDelta() < 0.95 then
            stingerReset(wpn, state)
            return
        end
        state.used = true
        state.stage = state.stage or 0
        if state.stage == 0 then
            local inside = {}
            local includeGround = wpn.IW4Lockon and wpn.IW4Lockon.IncludeGround == true
            for _, target in ipairs(targetList(ply, includeGround)) do
                if targetInReticle(ply, target, RETICLE_FOV, 75) then inside[#inside + 1] = target end
            end
            if #inside == 0 then return end
            local nearest = sortByDistance(inside, ply:GetPos())[1]
            if not sightTest(ply, nearest, false) then return end
            lockOn(wpn, nearest, nil, false, false)
            startTone(state, "stinger_locking", 0.6, now)
            state.target, state.lockStart, state.stage, state.lostSight = nearest, now, 1, 0
        end
        if state.stage == 1 then
            if not stillValidStinger(ply, state.target) then
                stingerReset(wpn, state)
                return
            end
            if not softSight(wpn, state, ply, now, false, stingerReset) then return end
            if now - state.lockStart < STINGER_LOCK_LENGTH then return end
            stopTone(state)
            startTone(state, "stinger_locked", 0.25, now)
            -- MW2 aims at its aircraft's body (an offset under the chopper's origin); here, the target's centre
            lockOn(wpn, state.target, state.target:OBBCenter(), false, true)
            state.stage = 2
        end
        if state.stage == 2 then
            if not softSight(wpn, state, ply, now, false, stingerReset) then return end
            if not stillValidStinger(ply, state.target) then stingerReset(wpn, state) end
        end
    end

    -- ---- the Javelin ----------------------------------------------------------------------------------------------
    local JAV_LOCK_LENGTH, GATHER_DELAY, ADS_DELAY = 1.15, 0.025, 0.1
    local MAX_POINT_PEER_DIST, POINTS_NEEDED, MAX_MISSES, MIN_DIST = 400, 12, 4, 1100
    local EYE_TRACE_STD = 65536
    local EYE_TRACE_INFMAP = 1e7

    -- ResetJavelinLocking: the seek tone's thread ends, the lock goes, and both tones stop (StopLocalSound)
    local function javelinReset(wpn, state)
        wpn.m_IW4HoldToRelease = false
        if not state.used then return end
        local lastOutOfADS, lastGather, wasAttackDown = state.lastOutOfADS, state.lastGather, state.wasAttackDown
        for k in pairs(state) do state[k] = nil end
        state.lastOutOfADS, state.lastGather, state.wasAttackDown = lastOutOfADS, lastGather, wasAttackDown
        lockFree(wpn)
        local ply = wpn:GetOwner()
        if not IsValid(ply) or not ply:IsPlayer() then return end
        stopLocalSound(ply, "javelin_clu_lock")
        stopLocalSound(ply, "javelin_clu_aquiring_lock")
    end

    -- Ground/world surface check: accepts world geometry, static map brushes, and InfMap terrain colliders;
    -- rejects random props, NPCs, players, and non-terrain entities.
    local function isGroundSurface(tr)
        if tr.HitWorld then return true end
        local ent = tr.Entity
        if not IsValid(ent) then return false end
        local cls = ent:GetClass()
        return cls == "func_brush" or cls == "func_detail" or cls:sub(1, 7) == "infmap_"
    end

    -- EyeTraceForward: where the view meets ground/world geometry at unlimited map range
    local function eyeTrace(ply)
        local eye = ply:EyePos()
        local reach = _G.InfMap and EYE_TRACE_INFMAP or EYE_TRACE_STD
        local tr = util.TraceLine({start = eye, endpos = eye + ply:EyeAngles():Forward() * reach,
            filter = ply, mask = MASK_SOLID})
        if not tr.Hit or tr.HitSky or tr.HitNoDraw or not isGroundSurface(tr) then return end
        return tr.HitPos, tr.HitNormal
    end

    local function average(points)
        local sum = Vector()
        for _, p in ipairs(points) do sum = sum + p end
        return sum / #points
    end

    -- javelinLockVehicle: auto-locks onto any vehicle (ground vehicles = top attack, aircraft = direct attack)
    local function lockVehicle(wpn, state, ply, now)
        local target = state.target
        local topAttack = IsValid(target) and not isAirTarget(target)
        if state.stage == 2 then
            lockOn(wpn, target, nil, topAttack, false)
            if not (IsValid(target) and not target.hasExploded
                and targetInReticle(ply, target, RETICLE_FOV, 85)) then
                javelinReset(wpn, state)
                return
            end
            if not softSight(wpn, state, ply, now, true, javelinReset) then
                return
            end
            if not state.currentlyLocking then
                startTone(state, "javelin_clu_aquiring_lock", 0.6, now)
                state.currentlyLocking = true
            end
            if now - state.lockStart < JAV_LOCK_LENGTH then return end
            lockOn(wpn, target, target:OBBCenter(), topAttack, true)
            stopTone(state)
            if not state.currentlyLocked then
                localSound(ply, "javelin_clu_lock")
                state.currentlyLocked = true
            end
            wpn.m_IW4HoldToRelease = ply:KeyDown(IN_ATTACK)
            state.stage = 3
        end
        if state.stage == 3 then
            if not (IsValid(target) and not target.hasExploded) then
                javelinReset(wpn, state)
                return
            end
            if not softSight(wpn, state, ply, now, true, javelinReset) then return end
            if not targetInReticle(ply, target, RETICLE_FOV, 85) then
                javelinReset(wpn, state)
            end
        end
    end

    local function javelinCycle(wpn, state, ply, now)
        if wpn:GetAimDelta() < 0.95 then
            state.lastOutOfADS = now
            javelinReset(wpn, state)
            return
        end
        state.used = true
        state.stage = state.stage or 1

        -- Active vehicle lock takes priority and tracks until lost or fired
        if state.vehicleMode then
            lockVehicle(wpn, state, ply, now)
            return
        end

        -- Auto-lock onto vehicles only (when not already in a manual ground lock)
        if not state.pointMode then
            local inside = {}
            for _, target in ipairs(targetList(ply, true)) do
                if targetInReticle(ply, target, RETICLE_FOV, 40) then inside[#inside + 1] = target end
            end
            if #inside > 0 then
                local nearest = sortByDistance(inside, ply:GetPos())[1]
                if sightTest(ply, nearest, true) then
                    state.vehicleMode = true
                    state.target = nearest
                    state.lockStart = now
                    state.stage, state.lostSight = 2, 0
                    lockVehicle(wpn, state, ply, now)
                    return
                end
            end
        end

        -- Ground lock requires holding Left-Click (IN_ATTACK) while aimed in; releasing once primed fires
        if not ply:KeyDown(IN_ATTACK) or wpn:Clip1() <= 0 then
            if state.pointMode then
                javelinReset(wpn, state)
            end
            return
        end

        if state.stage == 1 then
            if (state.misses or 0) >= MAX_MISSES then
                javelinReset(wpn, state)
                return
            end
            if now - (state.lastOutOfADS or 0) < ADS_DELAY then return end
            if now - (state.lastGather or 0) < GATHER_DELAY then return end
            state.lastGather = now
            local pos, normal = eyeTrace(ply)
            if not pos then
                state.misses = (state.misses or 0) + 1
                return
            end
            local dist = ply:GetPos():Distance(pos)
            if dist < MIN_DIST then
                setTooClose(wpn, true)
                return
            end
            setTooClose(wpn, false)
            if state.points then
                -- Scale peer tolerance with distance so long-range ground locks stay steady despite sway
                local peerLimit = math.max(MAX_POINT_PEER_DIST, dist * 0.04)
                if average(state.points):Distance(pos) > peerLimit then
                    state.misses = (state.misses or 0) + 1
                    return
                end
            else
                state.points, state.normals = {}, {}
            end
            state.pointMode = true
            state.points[#state.points + 1] = pos
            state.normals[#state.normals + 1] = normal
            state.misses = nil
            if #state.points < POINTS_NEEDED then return end
            state.point = average(state.points)
            state.misses, state.points, state.normals = nil, nil, nil
            state.lockStart = now
            lockOn(wpn, state.point, nil, true, false)
            startTone(state, "javelin_clu_aquiring_lock", 0.6, now)
            state.stage = 2
        end
        if state.stage == 2 then
            if not inReticle(ply, state.point, RETICLE_FOV, 45) then
                javelinReset(wpn, state)
                return
            end
            setTooClose(wpn, ply:GetPos():Distance(state.point) < MIN_DIST)
            if now - state.lockStart < JAV_LOCK_LENGTH then return end
            lockOn(wpn, state.point, Vector(), true, true)
            stopTone(state)
            localSound(ply, "javelin_clu_lock")
            state.stage = 3
        end
        if state.stage == 3 then
            if not inReticle(ply, state.point, RETICLE_FOV, 45) then
                javelinReset(wpn, state)
                return
            end
            setTooClose(wpn, ply:GetPos():Distance(state.point) < MIN_DIST)
        end
    end

    function SWEP:LauncherThink()
        local lockon = self.IW4Lockon
        if not lockon then return end
        local ply = self:GetOwner()
        if not IsValid(ply) or not ply:IsPlayer() or ply:GetActiveWeapon() ~= self then return end
        local state = self.m_IW4LockState or {}
        self.m_IW4LockState = state
        local now = CurTime()

        -- Instant release-to-fire detection for Javelin (fires on Left-Click release once primed)
        if lockon.Kind == "javelin" then
            local attackDown = ply:KeyDown(IN_ATTACK)
            if attackDown and not state.wasAttackDown then
                state.attackPressTime = now
            end
            if state.wasAttackDown and not attackDown then
                local primedGround = state.pointMode and state.stage == 3
                local primedVeh = state.vehicleMode and state.stage == 3 and self.m_IW4HoldToRelease
                if primedGround or primedVeh then
                    local denied = self:LauncherFireDenied()
                    if self:Clip1() > 0 and denied == nil then
                        self.m_IW4ReleaseFire = true
                        self:TrySetTask("PrimaryFire")
                        self.m_IW4ReleaseFire = false
                    elseif self:Clip1() > 0 and denied then
                        self:CallOnClient("IW4ShowDenied", denied)
                    end
                    javelinReset(self, state)
                else
                    if self:GetAimDelta() >= 0.95 and self:Clip1() > 0 and now - (state.attackPressTime or 0) < 0.35 then
                        local denied = self:LauncherFireDenied()
                        if denied then self:CallOnClient("IW4ShowDenied", denied) end
                    end
                    if state.pointMode then
                        javelinReset(self, state)
                    end
                end
            end
            state.wasAttackDown = attackDown
        end

        local due = self.m_IW4LockNext or 0
        if now >= due then
            -- the script's wait 0.05: the next cycle is due 50 ms after this one was, whichever tick runs it
            self.m_IW4LockNext = now - due < CYCLE and due + CYCLE or now + CYCLE
            if lockon.Kind == "javelin" then
                javelinCycle(self, state, ply, now)
            else
                stingerCycle(self, state, ply, now)
            end
        end
        -- the tone's thread waits on its own clock, not the lock's cycle
        runTone(state, ply, now)
    end

    return
end

-- ---- client ------------------------------------------------------------------------------------------------------

-- the RPG-7's rocket part
function SWEP:LauncherThink()
    local rocket = self.IW4Rocket
    if not rocket then return end
    local vm = self:GetViewModel()
    if not IsValid(vm) then return end
    local shown = self:Clip1() > 0
    if not shown and rocket.ReloadSequence then
        local seq = vm:LookupSequence(rocket.ReloadSequence)
        if seq and seq >= 0 and vm:GetSequence() == seq then
            shown = vm:GetCycle() * vm:SequenceDuration(seq) >= rocket.ShowTime
        end
    end
    self:DoBodygroup(rocket.Bodygroup, shown and 0 or 1)
end

-- the Javelin's CLU (javelin_overlay_hd.menu); the menu's 480-high space around the screen centre
local JAVELIN_ART = {
    bg = Material("mwc/iw4/javelin/hud_javelin_bg"),
    lockBox = Material("mwc/iw4/javelin/hud_javelin_lock_box"),
    lockOn = Material("mwc/iw4/javelin/hud_javelin_lock_on"),
    clu = Material("mwc/iw4/javelin/hud_javelin_clu_on"),
    top = Material("mwc/iw4/javelin/hud_javelin_top_on"),
    dir = Material("mwc/iw4/javelin/hud_javelin_dir_on"),
    rocket = Material("mwc/iw4/javelin/hud_javelin_rocket_on"),
    noRocket = Material("mwc/iw4/javelin/hud_javelin_norocket_on"),
    grain = Material("mwc/iw4/javelin/ac130_overlay_grain")
}
local LINE_BG = Color(64, 64, 64, 242)
local LINE_FG = Color(242, 255, 242, 242)
local PROMPT_COLOR = {255, 153, 166, 255}

-- weaplockblink(rate): on while locked, blinking at rate (on every odd period) while locking
local function lockBlink(flags, rate)
    if bit.band(flags, LOCK_FLAG.LOCKED) ~= 0 then return true end
    if bit.band(flags, LOCK_FLAG.LOCKING) == 0 then return false end
    if rate <= 0 then return true end
    local ms = math.floor(CurTime() * 1000)
    return math.floor(ms / math.floor(1000 / rate)) % 2 ~= 0
end

-- weaplockscreenposx/y (0x4B27F0 / 0x48BD00): the lock in screen pixels, pinned to the edge when it's behind
local function lockScreenPos(wpn, flags)
    local point
    if bit.band(flags, LOCK_FLAG.POINT) ~= 0 then
        point = wpn:GetIW4LockPoint()
    else
        local ent = wpn:GetIW4LockEntity()
        if not IsValid(ent) then return ScrW() * 0.5, ScrH() * 0.5 end
        point = ent:GetPos()
    end
    local data = point:ToScreen()
    return data.x, data.y
end

local function quad(material, x, y, w, h, color)
    local s = ScrH() / 480
    local cx, cy = ScrW() * 0.5, ScrH() * 0.5
    surface.SetMaterial(material)
    surface.SetDrawColor(color or color_white)
    surface.DrawTexturedRect(cx + x * s, cy + y * s, w * s, h * s)
end

-- The frame is the menu's 854 x 480 (16:9) rect; MW2 has nothing past it. On a wider screen its plain outer band (the
-- first 120 units in from either edge, before the buttons) is mirrored out to the screen's edges at the frame's scale,
-- band after band, so the frame reads as one plate
local FRAME_HALF_WIDTH, FRAME_HALF_HEIGHT = 427, 240
local FRAME_BAND = 120

local function frameSides(material)
    local s = ScrH() / 480
    local cx, cy = ScrW() * 0.5, ScrH() * 0.5
    local band = FRAME_BAND * s
    local bandU = FRAME_BAND / (FRAME_HALF_WIDTH * 2)
    local y, h = cy - FRAME_HALF_HEIGHT * s, FRAME_HALF_HEIGHT * 2 * s
    surface.SetMaterial(material)
    surface.SetDrawColor(color_white)
    local inner, mirrored = cx - FRAME_HALF_WIDTH * s, true
    while inner > 0 do
        local w = math.min(band, inner)
        local u = bandU * w / band
        -- left: the band's edge column against what's drawn next to it; right: the same, mirrored about the centre
        if mirrored then
            surface.DrawTexturedRectUV(inner - w, y, w, h, u, 0, 0, 1)
            surface.DrawTexturedRectUV(ScrW() - inner, y, w, h, 1, 0, 1 - u, 1)
        else
            surface.DrawTexturedRectUV(inner - w, y, w, h, bandU - u, 0, bandU, 1)
            surface.DrawTexturedRectUV(ScrW() - inner, y, w, h, 1 - bandU, 0, 1 - bandU + u, 1)
        end
        inner, mirrored = inner - w, not mirrored
    end
end

local function prompt(text)
    if IW4 and IW4.DrawHUDText then
        IW4.DrawHUDText("objective", text, 0, -60, 0.4583, unpack(PROMPT_COLOR))
        return
    end
    draw.SimpleText(text, "DermaLarge", ScrW() * 0.5, ScrH() * 0.5 - 60 * ScrH() / 480,
        Color(unpack(PROMPT_COLOR)), TEXT_ALIGN_CENTER, TEXT_ALIGN_BOTTOM)
end

function SWEP:DrawJavelinOverlay()
    local flags = self:GetIW4LockFlags()
    local locked = bit.band(flags, LOCK_FLAG.LOCKED) ~= 0
    local locking = not locked and bit.band(flags, LOCK_FLAG.LOCKING) ~= 0
    local tooClose = bit.band(flags, LOCK_FLAG.TOO_CLOSE) ~= 0
    if lockBlink(flags, 15) then
        local x, y = lockScreenPos(self, flags)
        surface.SetDrawColor(LINE_BG)
        surface.DrawRect(0, y - 1, ScrW(), 4)
        surface.DrawRect(x - 2, 0, 6, ScrH())
        surface.SetDrawColor(LINE_FG)
        surface.DrawRect(0, y, ScrW(), 2)
        surface.DrawRect(x, 0, 2, ScrH())
    end
    if (locking or locked) and tooClose then
        prompt(PROMPT_NOFIRE)
    elseif not locking and not locked and tooClose then
        prompt(PROMPT_NOLOCK)
    end
    -- the seeker box breathes about the centre: MW2 groups the menu's "- 40 + ( sin( milliseconds( ) / 90 ) ) * 2" as
    -- -(40 + 2 sin) (a leading '-' negates its whole chain, iw4mp 0x597E70); sin in radians, milliseconds / 90 a float
    -- (0x592B60, 0x598B50)
    if not locking and not locked then
        local wave = math.sin(CurTime() * 1000 / 90)
        quad(JAVELIN_ART.lockBox, -(40 + wave * 2), -(20 + wave), 80 + wave * 4, 40 + wave * 2, LINE_FG)
    end
    surface.SetMaterial(JAVELIN_ART.grain)
    surface.SetDrawColor(230, 255, 255, 77)
    surface.DrawTexturedRect(0, 0, ScrW(), ScrH())
    quad(JAVELIN_ART.bg, -427, -240, 854, 480)
    frameSides(JAVELIN_ART.bg)
    if lockBlink(flags, 4.5) then quad(JAVELIN_ART.lockOn, 154, -198, 64, 64) end
    local top, direct = bit.band(flags, LOCK_FLAG.TOP) ~= 0, bit.band(flags, LOCK_FLAG.DIRECT) ~= 0
    if lockBlink(flags, 0) and not top and not direct then quad(JAVELIN_ART.clu, -300, -28, 64, 64) end
    if top then quad(JAVELIN_ART.top, 228, -124, 64, 64) end
    if direct then quad(JAVELIN_ART.dir, 228, -28, 64, 64) end
    if self:Clip1() > 0 then
        quad(JAVELIN_ART.rocket, 30, 144, 64, 64)
    else
        quad(JAVELIN_ART.noRocket, 154, 144, 64, 64)
    end
end

-- adsjavelin(): fully aimed, not in a vehicle
local function javelinOverlayUp(wpn, ply)
    return wpn.IW4Lockon and wpn.IW4Lockon.Kind == "javelin" and wpn:GetAimDelta() >= 1 and not ply:InVehicle()
end

hook.Add("HUDPaint", "MWC_IW4_Launchers", function()
    local ply = LocalPlayer()
    if not IsValid(ply) then return end
    local wpn = ply:GetActiveWeapon()
    if IsValid(wpn) and wpn.DrawJavelinOverlay and ply:Alive() and javelinOverlayUp(wpn, ply) then
        wpn:DrawJavelinOverlay()
    end
    -- the denied message without the IW4 Player Mechanics' HUD (cg_invalidCmdHintDuration 1.8 s, blinking every 0.6)
    local denied = deniedFallback
    if denied then
        local age = CurTime() - denied.at
        if age > 1.8 then
            deniedFallback = nil
        else
            local alpha = (age % 0.6) / 0.6 * 255
            local cx, cy = ScrW() * 0.5, ScrH() * 0.5 - 130 * ScrH() / 480
            draw.SimpleText(denied.text, "DermaLarge", cx + 1, cy + 1,
                Color(0, 0, 0, alpha), TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)
            draw.SimpleText(denied.text, "DermaLarge", cx, cy,
                Color(255, 255, 255, alpha), TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)
        end
    end
end)
