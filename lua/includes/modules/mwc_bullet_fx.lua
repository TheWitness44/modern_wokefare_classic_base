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
-- the takes sit hundreds of units either side of the listener, so they barely attenuate
local WHIZBY_LEVEL = 110
-- Ghosts picks bullet_small_* for pistols and SMGs, bullet_large_* for the rest
local SMALL_SUBCATEGORIES = {["Pistols"] = true, ["Submachine Guns"] = true, ["Machine Pistols"] = true}
local FAMILY_SMALL, FAMILY_LARGE, FAMILY_ENERGY = 1, 2, 3

function Family(weapon)
    if not IsValid(weapon) then return FAMILY_LARGE end
    if weapon.EnergyBullet then return FAMILY_ENERGY end
    return SMALL_SUBCATEGORIES[weapon.SubCategory] and FAMILY_SMALL or FAMILY_LARGE
end

-- The shooter's client draws its own impacts (prediction); the server sends them to everyone else
function ExcludedShooter(owner)
    return SERVER and not game.SinglePlayer() and IsValid(owner) and owner:IsPlayer() and not owner:IsBot() and owner
        or nil
end

function Impact(tr, weapon, excludeOwner)
    if not tr.Hit or tr.HitSky or tr.StartSolid then return end
    local effect = EffectData()
    effect:SetOrigin(tr.HitPos)
    -- The start only aims Source's impact trace: a point just back along the round aims it the same and stays in the
    -- hit's own coordinates. On InfMap maps tr.StartPos is a world position far outside the network range ("DataTable
    -- warning ... m_vStart, clamping" spam on gm_infmap_rockport, 2026-10-05).
    local direction = tr.Normal or (tr.HitPos - tr.StartPos):GetNormalized()
    effect:SetStart(tr.HitPos - direction * 32)
    effect:SetNormal(tr.HitNormal)
    effect:SetSurfaceProp(tr.SurfaceProps or 0)
    effect:SetDamageType(DMG_BULLET)
    effect:SetHitBox(tr.HitBox or 0)
    effect:SetEntity(tr.Entity)
    effect:SetFlags(Family(weapon))
    local recipients = true
    if SERVER and IsValid(excludeOwner) then
        recipients = RecipientFilter()
        recipients:AddPVS(tr.HitPos)
        recipients:RemovePlayer(excludeOwner)
    end
    util.Effect("mwc_impact", effect, true, recipients)
end

-- A FireBullets callback: Ghosts' impact instead of Source's, and the server's whizbys for the round
function BulletCallback(weapon, owner, tr)
    if SERVER then
        Impact(tr, weapon, ExcludedShooter(owner))
        Whizby(owner, tr.StartPos, tr.HitPos, weapon)
    elseif IsFirstTimePredicted() then
        Impact(tr, weapon)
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

    -- weapon: the round's, for its family (energy rounds play IW7's takes)
    function Whizby(shooter, start, finish, weapon)
        local delta = finish - start
        local length = delta:Length()
        if length <= WHIZBY_MIN_TRAVEL then return end
        local dir = delta / length
        local energy = Family(weapon) == FAMILY_ENERGY
        for _, ply in player.Iterator() do
            if ply ~= shooter and ply:Alive() and not ply:IsBot() then
                local eye = ply:EyePos()
                local along = (eye - start):Dot(dir)
                if along >= WHIZBY_MIN_TRAVEL and along <= length then
                    local closest = start + dir * along
                    local dist = eye:Distance(closest)
                    local clientClosest = dist <= WHIZBY_FAR and mwc_infmap.ClientPosition(closest, ply)
                    if clientClosest then
                        net.Start(WHIZBY_MESSAGE)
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
    if snd then PlayAt(snd, data:GetOrigin()) end
end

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
