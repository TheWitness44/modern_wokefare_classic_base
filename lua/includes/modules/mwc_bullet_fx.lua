-- Ghosts (IW6) bullet impacts and whizbys for mg_base rounds, on every bullet path (the stock FireBullets rounds and
-- their penetration/ricochet bullets, mg_bullet projectiles, and mwc_hitreg).
-- Impacts: the "mwc_impact" effect plays MWC_Ghosts.Impact.<small|large>.<surface> (sounds in mwc_ghosts_sfx.lua) and
-- draws Source's impact visuals with their HL2 "*.BulletImpact" sound blocked.
-- Whizbys follow IW6's own rule (snd_newWhizby, iw6mp64 0x1402B1390): the round's closest point to a listener must be
-- 64+ units down its path; within 40 / 80 / 160 units of it a near / medium / far take plays, its _L half half a spread
-- back along the path and its _R half half a spread ahead (spread 400-600 near, 600-1000 medium, 1000 far).
-- Energy rounds (SWEP.EnergyBullet, IW7's bEnergyBullet) are IW7's instead: its small-energy impact table (the effect,
-- burn and scorch, mwc_iw7vfx) and its energy impact Foley for the surface with the energy layer over it
-- (MWC_IW7.EnergyImpact.*), and its energy whizby takes (MWC_IW7.EnergyWhizby.*) on the same rule.
AddCSLuaFile()
require("mwc_infmap")
require("mwc_iw7vfx")
module("mwc_bullet_fx", package.seeall)

local WHIZBY_MIN_TRAVEL = 64
local WHIZBY_NEAR, WHIZBY_MEDIUM, WHIZBY_FAR = 40, 80, 160
local WHIZBY_MESSAGE = "mwc_bullet_fx_whizby"
local IMPACT_MESSAGE = "mwc_bullet_impacts"
local MAX_BATCH_IMPACTS = 32
-- the takes sit hundreds of units either side of the listener, so they barely attenuate
local WHIZBY_LEVEL = 110
-- Ghosts picks bullet_small_* for pistols and SMGs, bullet_large_* for the rest
local SMALL_SUBCATEGORIES = {["Pistols"] = true, ["Submachine Guns"] = true, ["Machine Pistols"] = true}
local FAMILY_SMALL, FAMILY_LARGE, FAMILY_ENERGY = 1, 2, 3

if SERVER then
    util.AddNetworkString(IMPACT_MESSAGE)
end

local batchState = {depth = 0, list = {}}
local playImpactEntry

function BeginBatch()
    batchState.depth = batchState.depth + 1
end

local function writeImpactListRaw(list, count, target, shooter)
    net.Start(IMPACT_MESSAGE, true)
    net.WriteUInt(count, 6)
    net.WriteEntity(IsValid(shooter) and shooter or NULL)
    for i = 1, count do
        local item = list[i]
        net.WriteVector(item.pos)
        net.WriteNormal(item.dir)
        net.WriteNormal(item.normal)
        net.WriteInt(item.surf, 12)
        net.WriteUInt(item.hitbox, 8)
        net.WriteEntity(item.ent)
        net.WriteUInt(item.family, 2)
        net.WriteBool(item.primary)
    end
    net.Send(target)
end

local function writeImpactList(list, count, ply, shooter)
    local out = {}
    for i = 1, count do
        local item = list[i]
        local pos = mwc_infmap.ClientPosition(item.pos, ply)
        if pos then
            out[#out + 1] = {item, pos}
        end
    end
    if #out == 0 then return end
    net.Start(IMPACT_MESSAGE, true)
    net.WriteUInt(#out, 6)
    net.WriteEntity(IsValid(shooter) and shooter or NULL)
    for i = 1, #out do
        local item, pos = out[i][1], out[i][2]
        net.WriteVector(pos)
        net.WriteNormal(item.dir)
        net.WriteNormal(item.normal)
        net.WriteInt(item.surf, 12)
        net.WriteUInt(item.hitbox, 8)
        net.WriteEntity(item.ent)
        net.WriteUInt(item.family, 2)
        net.WriteBool(item.primary)
    end
    net.Send(ply)
end

local function dispatchImpactBatch(list, count)
    if count <= 0 then return end
    -- Group by excludeOwner and shooter (all pellets in a shot share both)
    local firstEx = list[1].exclude
    local firstShooter = list[1].shooter
    local uniform = true
    for i = 2, count do
        if list[i].exclude ~= firstEx or list[i].shooter ~= firstShooter then uniform = false break end
    end
    if not uniform then
        for i = 1, count do
            dispatchImpactBatch({list[i]}, 1)
        end
        return
    end
    if _G.InfMap then
        for _, ply in player.Iterator() do
            if IsValid(ply) and ply ~= firstEx and not ply:IsBot() then
                writeImpactList(list, count, ply, firstShooter)
            end
        end
        return
    end

    local filter = RecipientFilter()
    filter:AddPVS(list[1].pos)
    if count > 1 then
        local lastItem = list[count]
        local lastPos = lastItem and lastItem.pos
        if lastPos and lastPos:DistToSqr(list[1].pos) > 65536 then filter:AddPVS(lastPos) end
    end
    if IsValid(firstEx) then filter:RemovePlayer(firstEx) end

    -- Strip bots so we never build or send impact packets when no human observers are in PVS,
    -- and broadcast once via RecipientFilter instead of one net.Start per player.
    local targets = filter:GetPlayers()
    local humans = 0
    for i = 1, #targets do
        local ply = targets[i]
        if IsValid(ply) and ply:IsBot() then
            filter:RemovePlayer(ply)
        elseif IsValid(ply) then
            humans = humans + 1
        end
    end
    if humans <= 0 then return end
    writeImpactListRaw(list, count, filter, firstShooter)
end

function FlushBatch()
    if batchState.depth <= 0 then return end
    batchState.depth = batchState.depth - 1
    if batchState.depth > 0 then return end
    local count = #batchState.list
    if count > 0 then
        if SERVER then
            dispatchImpactBatch(batchState.list, count)
        end
        for i = 1, count do batchState.list[i] = nil end
    end
end

function Family(weapon)
    if not IsValid(weapon) then return FAMILY_LARGE end
    if weapon.EnergyBullet then return FAMILY_ENERGY end
    return SMALL_SUBCATEGORIES[weapon.SubCategory] and FAMILY_SMALL or FAMILY_LARGE
end

local function clientPredictsImpacts(weapon)
    if not IsValid(weapon) then return true end
    if mwc_hitreg and mwc_hitreg.CanUse and mwc_hitreg.CanUse(weapon) then return true end
    local proj = (weapon.HasFlag and weapon:HasFlag("UsingUnderbarrel"))
        and (weapon.Secondary and weapon.Secondary.Projectile)
        or weapon.Projectile
    return proj == nil
end

-- The shooter's client draws its own impacts when client prediction traces the shot; server-only projectiles
-- (mwc_bullet when mwc_sv_hitreg is 0) are sent to the shooter as well.
function ExcludedShooter(owner, weapon)
    if not (SERVER and not game.SinglePlayer() and IsValid(owner) and owner:IsPlayer() and not owner:IsBot()) then
        return nil
    end
    if weapon ~= nil and not clientPredictsImpacts(weapon) then
        return nil
    end
    return owner
end

function Impact(tr, weapon, excludeOwner, pass)
    if not tr.Hit or tr.HitSky or tr.StartSolid then return end
    local direction = tr.Normal or (tr.HitPos - tr.StartPos):GetNormalized()
    local normal = tr.HitNormal or vector_up
    local surf = tr.SurfaceProps or 0
    local hitbox = math.Clamp(tr.HitBox or 0, 0, 255)
    local ent = IsValid(tr.Entity) and tr.Entity or game.GetWorld()
    local family = Family(weapon)
    local primary = (pass or 0) == 0

    if CLIENT then
        playImpactEntry(tr.HitPos, direction, normal, surf, hitbox, ent, family, primary, false)
        return
    end

    local shooter = IsValid(weapon) and weapon:GetOwner() or nil
    local entry = {
        pos = tr.HitPos, dir = direction, normal = normal, surf = surf,
        hitbox = hitbox, ent = ent, family = family, primary = primary,
        exclude = excludeOwner, shooter = shooter
    }
    if batchState.depth > 0 then
        local list = batchState.list
        if #list < MAX_BATCH_IMPACTS then
            list[#list + 1] = entry
        end
        return
    end
    dispatchImpactBatch({entry}, 1)
end

-- A FireBullets callback: Ghosts' impact instead of Source's, and the server's whizbys for the round
function BulletCallback(weapon, owner, tr)
    local pass = tr.MWCPenetrations or 0
    if SERVER then
        Impact(tr, weapon, ExcludedShooter(owner, weapon), pass)
        Whizby(owner, tr.StartPos, tr.HitPos, weapon)
    elseif IsFirstTimePredicted() then
        Impact(tr, weapon, nil, pass)
    end
    return {effects = false}
end

-- Plays a sound.Add entry at a point with the entry's own level (unless given), pitch and volume. Always by the
-- entry's name: GMod only plays a bare file path when it's a .wav or .mp3, and looks an .ogg path up as a script name
-- that doesn't exist ("No such sound"). A client-only entity (an effect) can't EmitSound an .ogg entry either, so
-- effects play theirs here. A name that isn't an entry (a raw path from someone else's weapon) plays as it is.
-- Shared: on the server it plays for everyone in earshot (the ricochet's zing, mg_base IWRicochet / mwc_hitreg).
local propsCache = {}

local function getSoundProps(name)
    local cached = propsCache[name]
    if cached ~= nil then return cached end
    local props = sound.GetProperties(name)
    if not props then
        propsCache[name] = false
        return false
    end
    local pitch = props.pitch
    local pMin, pMax
    if istable(pitch) then
        pMin, pMax = tonumber(pitch[1]) or 100, tonumber(pitch[2]) or 100
    else
        pMin = tonumber(pitch) or 100
    end
    local volume = props.volume
    local vol = (istable(volume) and volume[1] or volume) or 1
    cached = {level = props.level, pMin = pMin, pMax = pMax, volume = tonumber(vol) or 1}
    propsCache[name] = cached
    return cached
end

function PlayAt(name, pos, level)
    local props = getSoundProps(name)
    if not props then
        sound.Play(name, pos, level or SNDLVL_NORM)
        return false
    end
    local pitch = props.pMax and math.random(props.pMin, props.pMax) or props.pMin
    sound.Play(name, pos, level or props.level or SNDLVL_NORM, pitch, props.volume)
    return true
end

if SERVER then
    util.AddNetworkString(WHIZBY_MESSAGE)
    local whizbyCooldown = setmetatable({}, {__mode = "k"})
    local WHIZBY_VICTIM_INTERVAL = 0.04

    -- weapon: the round's, for its family (energy rounds play IW7's takes)
    function Whizby(shooter, start, finish, weapon)
        local delta = finish - start
        local length = delta:Length()
        if length <= WHIZBY_MIN_TRAVEL then return end
        local dir = delta / length
        local energy = Family(weapon) == FAMILY_ENERGY
        local now = CurTime()
        for _, ply in player.Iterator() do
            if ply ~= shooter and ply:Alive() and not ply:IsBot() and now >= (whizbyCooldown[ply] or 0) then
                local eye = ply:EyePos()
                local along = (eye - start):Dot(dir)
                if along >= WHIZBY_MIN_TRAVEL and along <= length then
                    local closest = start + dir * along
                    local dist = eye:Distance(closest)
                    local clientClosest = dist <= WHIZBY_FAR and mwc_infmap.ClientPosition(closest, ply)
                    if clientClosest then
                        whizbyCooldown[ply] = now + WHIZBY_VICTIM_INTERVAL
                        net.Start(WHIZBY_MESSAGE, true)
                        net.WriteVector(clientClosest)
                        net.WriteNormal(dir)
                        net.WriteFloat(dist)
                        net.WriteBool(energy)
                        net.Send(ply)
                    end
                end
            end
        end
    end
    return
end

-- Client

local SURFACES = {
    [MAT_CONCRETE] = "concrete", [MAT_DIRT] = "dirt", [MAT_METAL] = "metal", [MAT_COMPUTER] = "metal",
    [MAT_GRATE] = "metal_grate", [MAT_VENT] = "metal_grate", [MAT_WOOD] = "wood", [MAT_GLASS] = "glass",
    [MAT_TILE] = "ceramic", [MAT_GRASS] = "grass", [MAT_FOLIAGE] = "foliage", [MAT_SAND] = "sand", [MAT_SNOW] = "snow",
    [MAT_SLOSH] = "mud", [MAT_FLESH] = "flesh", [MAT_BLOODYFLESH] = "flesh", [MAT_ALIENFLESH] = "flesh",
    [MAT_ANTLION] = "flesh", [MAT_PLASTIC] = "plastic", [MAT_EGGSHELL] = "plaster", [MAT_WARPSHIELD] = "metal"
}

-- Source material -> {IW7 energy Foley surface (MWC_IW7.EnergyImpact.*), IW7 surftype (its impact table)}
local ENERGY_SURFACES = {
    [MAT_CONCRETE] = {"concrete", "concrete_dry"}, [MAT_DIRT] = {"dirt", "dirt"},
    [MAT_METAL] = {"metal", "metal_thick"}, [MAT_COMPUTER] = {"metal_painted", "metal_painted"},
    [MAT_GRATE] = {"metal", "metal_grate"}, [MAT_VENT] = {"metal_painted", "metal_thin"},
    [MAT_WOOD] = {"wood", "wood_solid"}, [MAT_GLASS] = {"glass", "glass_pane"}, [MAT_TILE] = {"ceramic", "ceramic"},
    [MAT_GRASS] = {"dirt", "grass_short"}, [MAT_FOLIAGE] = {"dirt", "foliage_dry"}, [MAT_SAND] = {"dirt", "sand"},
    [MAT_SNOW] = {"ice", "snow"}, [MAT_SLOSH] = {"water", "mud"}, [MAT_FLESH] = {"flesh", "flesh"},
    [MAT_BLOODYFLESH] = {"flesh", "flesh"}, [MAT_ALIENFLESH] = {"flesh", "flesh"}, [MAT_ANTLION] = {"flesh", "flesh"},
    [MAT_PLASTIC] = {"rubber", "plastic"}, [MAT_EGGSHELL] = {"plaster", "plaster"},
    [MAT_WARPSHIELD] = {"metal", "metal_thick"}
}
local ENERGY_DEFAULT = {"default", "surf_default"}
-- IW7 picks the flesh take by hit location
local FLESH_GROUPS = {[HITGROUP_HEAD] = "flesh_head", [HITGROUP_LEFTARM] = "flesh_limb",
    [HITGROUP_RIGHTARM] = "flesh_limb", [HITGROUP_LEFTLEG] = "flesh_limb", [HITGROUP_RIGHTLEG] = "flesh_limb"}

-- IW4 Player Mechanics owns bullet hits on players: MW2's finishPlayerDamage sends its own hit events (always flesh,
-- heard at the wound by everyone, the shooter too, the victim its own take), so a round that hit a player plays no
-- impact sound of its own while those are on
local function iw4OwnsHit(data)
    local ent, iw4 = data:GetEntity(), _G.IW4
    return IsValid(ent) and ent:IsPlayer() and iw4 ~= nil and iw4.Impacts ~= nil and iw4.Impacts.Enabled()
end

local function energyImpact(data, material)
    local surface = ENERGY_SURFACES[material] or ENERGY_DEFAULT
    local pos = data:GetOrigin()
    local take = surface[1]
    local ent = data:GetEntity()
    if take == "flesh" and IsValid(ent) and ent.GetHitBoxHitGroup then
        take = FLESH_GROUPS[ent:GetHitBoxHitGroup(data:GetHitBox(), 0) or HITGROUP_GENERIC] or take
    end
    if not iw4OwnsHit(data) then PlayAt("MWC_IW7.EnergyImpact." .. take, pos) end
    PlayAt("MWC_IW7.EnergyImpact.layer", pos)
    local dir = pos - data:GetStart()
    mwc_iw7vfx.PlayImpact(surface[2], pos, data:GetNormal(), dir, IsValid(ent) and ent or nil)
end

local impactCache = {}

local function resolveImpactSound(family, name)
    local key = family .. "." .. name
    local cached = impactCache[key]
    if cached ~= nil then return cached end
    local candidates = {family .. "." .. name, "large." .. name, family .. ".default"}
    for i = 1, 3 do
        local full = "MWC_Ghosts.Impact." .. candidates[i]
        if getSoundProps(full) then
            impactCache[key] = full
            return full
        end
    end
    impactCache[key] = false
    return false
end

local soundThrottle = {
    frame = -1, count = 0, byKey = {},
    fxFrame = -1, fxCount = 0,
    remoteFxFrame = -1, remoteFxCount = 0, nextRemoteFx = 0,
    localFxFrame = -1, localFxCount = 0,
}
local MAX_SOUNDS_PER_FRAME = 3
local SOUND_KEY_COOLDOWN = 0.025
local MAX_SECONDARY_IMPACT_FX_PER_FRAME = 16
local MAX_LOCAL_PRIMARY_IMPACT_FX_PER_FRAME = 24
local MAX_REMOTE_PRIMARY_IMPACT_FX_PER_FRAME = 16
local REMOTE_IMPACT_FX_INTERVAL = 0.028
local REMOTE_IMPACT_FX_RANGE_SQR = 2048 * 2048
local blockingSourceSound = false

hook.Add("EntityEmitSound", "MWCBulletFX_BlockSourceImpactSoundDirect", function(data)
    if not blockingSourceSound then return end
    local name = data.OriginalSoundName or data.SoundName or ""
    if string.find(name, "BulletImpact", 1, true) or string.find(name, "impact_bullet", 1, true) then return false end
end)

local function shouldPlayImpactSound(key)
    local fn = FrameNumber()
    if soundThrottle.frame ~= fn then
        soundThrottle.frame = fn
        soundThrottle.count = 0
    end
    if soundThrottle.count >= MAX_SOUNDS_PER_FRAME then return false end
    local now = UnPredictedCurTime()
    local last = soundThrottle.byKey[key]
    if last and now - last < SOUND_KEY_COOLDOWN then return false end
    soundThrottle.byKey[key] = now
    soundThrottle.count = soundThrottle.count + 1
    return true
end

-- Plays a round's impact; true when it drew its own visuals (energy rounds), so Source's must stay off
function PlayImpact(data)
    local surface = util.GetSurfaceData(data:GetSurfaceProp())
    if data:GetFlags() == FAMILY_ENERGY then
        energyImpact(data, surface and surface.material)
        return true
    end
    if iw4OwnsHit(data) then return end
    local name = SURFACES[surface and surface.material] or "default"
    local family = data:GetFlags() == FAMILY_SMALL and "small" or "large"
    local snd = resolveImpactSound(family, name)
    if snd and shouldPlayImpactSound(snd) then PlayAt(snd, data:GetOrigin()) end
end

playImpactEntry = function(pos, dir, normal, surf, hitbox, ent, family, primary, isRemote)
    local ed = EffectData()
    ed:SetOrigin(pos)
    ed:SetStart(pos - dir * 32)
    ed:SetNormal(normal)
    ed:SetSurfaceProp(surf)
    ed:SetDamageType(DMG_BULLET)
    ed:SetHitBox(hitbox)
    ed:SetEntity(ent)
    ed:SetFlags(family)
    if PlayImpact(ed) then return end

    local fn = FrameNumber()
    if not primary then
        if soundThrottle.fxFrame ~= fn then
            soundThrottle.fxFrame = fn
            soundThrottle.fxCount = 0
        end
        soundThrottle.fxCount = soundThrottle.fxCount + 1
        if soundThrottle.fxCount > MAX_SECONDARY_IMPACT_FX_PER_FRAME then return end
    elseif isRemote then
        -- Cap remote bullet impact dust clouds across frames so large full-auto firefights don't flood Source's
        -- particle renderer, while allowing every pellet of a shotgun blast arriving in the same frame to land.
        local eye = EyePos()
        local dx, dy, dz = pos.x - eye.x, pos.y - eye.y, pos.z - eye.z
        local distSqr = dx * dx + dy * dy + dz * dz
        if distSqr > REMOTE_IMPACT_FX_RANGE_SQR then return end
        if distSqr > 16384 then
            local fwd = EyeAngles():Forward()
            if dx * fwd.x + dy * fwd.y + dz * fwd.z < -64 then return end
        end
        if soundThrottle.remoteFxFrame ~= fn then
            local now = UnPredictedCurTime()
            if now < soundThrottle.nextRemoteFx then return end
            soundThrottle.remoteFxFrame = fn
            soundThrottle.remoteFxCount = 0
            soundThrottle.nextRemoteFx = now + REMOTE_IMPACT_FX_INTERVAL
        end
        if soundThrottle.remoteFxCount >= MAX_REMOTE_PRIMARY_IMPACT_FX_PER_FRAME then return end
        soundThrottle.remoteFxCount = soundThrottle.remoteFxCount + 1
    else
        if soundThrottle.localFxFrame ~= fn then
            soundThrottle.localFxFrame = fn
            soundThrottle.localFxCount = 0
        end
        soundThrottle.localFxCount = soundThrottle.localFxCount + 1
        if soundThrottle.localFxCount > MAX_LOCAL_PRIMARY_IMPACT_FX_PER_FRAME then return end
    end

    ed:SetFlags(0)
    blockingSourceSound = true
    util.Effect("Impact", ed, false)
    blockingSourceSound = false
end

net.Receive(IMPACT_MESSAGE, function()
    local count = net.ReadUInt(6)
    local shooter = net.ReadEntity()
    local lp = LocalPlayer()
    local isRemote = (IsValid(shooter) and shooter ~= lp) or (not IsValid(shooter) and not game.SinglePlayer())
    for _ = 1, count do
        local pos = net.ReadVector()
        local dir = net.ReadNormal()
        local normal = net.ReadNormal()
        local surf = net.ReadInt(12)
        local hitbox = net.ReadUInt(8)
        local ent = net.ReadEntity()
        local family = net.ReadUInt(2)
        local primary = net.ReadBool()
        playImpactEntry(pos, dir, normal, surf, hitbox, ent, family, primary, isRemote)
    end
end)

-- whizby takes per set and category, and a shuffle bag each so no take repeats until all have played
local WHIZBY_SETS = {[false] = "MWC_Ghosts.Whizby.", [true] = "MWC_IW7.EnergyWhizby."}
local takes, bags = {}, {}

local function countTakes(set, category)
    local key = set .. category
    if takes[key] then return takes[key] end
    local n = 0
    while sound.GetProperties(string.format("%s%s.%02d.L", set, category, n)) do n = n + 1 end
    takes[key] = n
    return n
end

local function drawTake(set, category)
    local key = set .. category
    local bag = bags[key]
    if not bag or #bag == 0 then
        bag = {}
        for i = 0, countTakes(set, category) - 1 do bag[#bag + 1] = i end
        bags[key] = bag
    end
    if #bag == 0 then return end
    return table.remove(bag, math.random(#bag))
end

local function spread(category, dist)
    if category == "near" then return 400 + 200 * dist / WHIZBY_NEAR end
    if category == "medium" then return 600 + 400 * (dist - WHIZBY_NEAR) / (WHIZBY_MEDIUM - WHIZBY_NEAR) end
    return 1000
end

function PlayWhizby(closest, dir, dist, energy)
    dist = math.max(dist, 1)
    if dist > WHIZBY_FAR then return end
    local category = dist < WHIZBY_NEAR and "near" or dist < WHIZBY_MEDIUM and "medium" or "far"
    local set = WHIZBY_SETS[energy == true]
    local take = drawTake(set, category)
    if not take then return end
    local half = dir * spread(category, dist) * 0.5
    local prefix = string.format("%s%s.%02d.", set, category, take)
    PlayAt(prefix .. "L", closest - half, WHIZBY_LEVEL)
    PlayAt(prefix .. "R", closest + half, WHIZBY_LEVEL)
end

net.Receive(WHIZBY_MESSAGE, function()
    PlayWhizby(net.ReadVector(), net.ReadNormal(), net.ReadFloat(), net.ReadBool())
end)

-- Background warmer for impact sound variants: the first time a given .wav variant plays via sound.Play, Source loads
-- it synchronously from disk (~10-15 ms stall on the first ~10 hits per surface). Warming them one at a time in the
-- background after InitPostEntity eliminates those mid-fire hitches.
local warmQueue = {}
local warmQueued = {}
local warmPos = Vector(0, 0, -30000)

local function enqueueScriptSounds(scriptName)
    local props = sound.GetProperties(scriptName)
    if not props or not props.sound then return end
    local sounds = istable(props.sound) and props.sound or {props.sound}
    for i = 1, #sounds do
        local path = sounds[i]
        if type(path) == "string" and path ~= "" then
            local clean = string.match(path, "^[%^%*%#@<>!%)%(%$]*(.+)$") or path
            if not warmQueued[clean] then
                warmQueued[clean] = true
                warmQueue[#warmQueue + 1] = clean
            end
        end
    end
end

local function startImpactWarmer()
    local priority = {"flesh", "concrete", "metal", "wood", "dirt", "glass", "default"}
    for i = 1, #priority do
        local surf = priority[i]
        enqueueScriptSounds("MWC_Ghosts.Impact.small." .. surf)
        enqueueScriptSounds("MWC_Ghosts.Impact.large." .. surf)
        enqueueScriptSounds("MWC_IW7.EnergyImpact." .. surf)
    end
    enqueueScriptSounds("MWC_IW7.EnergyImpact.layer")
    enqueueScriptSounds("MWC_IW7.EnergyImpact.flesh_head")
    enqueueScriptSounds("MWC_IW7.EnergyImpact.flesh_limb")

    for _, surf in pairs(SURFACES) do
        enqueueScriptSounds("MWC_Ghosts.Impact.small." .. surf)
        enqueueScriptSounds("MWC_Ghosts.Impact.large." .. surf)
    end

    if #warmQueue == 0 then return end
    local idx = 1
    timer.Create("MWC_BulletFX_WarmImpacts", 0.08, 0, function()
        local ply = LocalPlayer()
        if IsValid(ply) and ply:KeyDown(IN_ATTACK) then return end
        local path = warmQueue[idx]
        if not path then
            timer.Remove("MWC_BulletFX_WarmImpacts")
            return
        end
        idx = idx + 1
        sound.Play(path, warmPos, 1, 100, 0.001)
    end)
end

hook.Add("InitPostEntity", "MWC_BulletFX_WarmImpacts", function()
    timer.Simple(2, startImpactWarmer)
end)
