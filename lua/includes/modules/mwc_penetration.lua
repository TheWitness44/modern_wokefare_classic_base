-- Bullet penetration as MW2, Ghosts and Infinite Warfare share it (USER 2026-10-20: "rework the penetration"; RE'd from
-- iw4mp 0x51A620, iw6mp64 0x140376740, iw7 0x140AE6790). A round goes through at most five things, walls and bodies
-- alike, and starts with all of its damage (energy 1). Each thing it enters costs it max(thickness, 1) / depth, where
-- depth is how far its penetration class gets through the entry and the exit surfaces (the smaller of the two),
-- from info/bullet_penetration_mp, times the weapon's penetration multiplier (FMJ, Armor Piercing). It stops when its
-- energy runs out, and everything it hits takes its range-falloff damage times the energy left. A body is the
-- "flesh" surface: the victim takes the hit and the round goes on, paying for the body's thickness on its path, so
-- collaterals are the same rule as wallbangs. Ghosts' form (the multiplier applied once; MW2 applied it twice to the
-- entry by mistake) with IW7's "maximum" class, which loses nothing, and MW2's Deep Impact.
-- mg_base's own rounds penetrate through Continue (SWEP:BulletCallbackInternal), Ghosts hit registration through
-- Profile, Depth, Remaining and FindExit in its own trace (mwc_hitreg). Infinite Warfare's ricochet rounds bounce
-- instead (SWEP:IWRicochet).
AddCSLuaFile()
require("mwc_perks")
require("mwc_bullet_fx")
module("mwc_penetration", package.seeall)

-- info/bullet_penetration_mp, the same file in MW2, MW3 and Ghosts (Jekyll export): how many units of each surface a
-- small, medium and large round gets through. Infinite Warfare's own table (bullpen/bullet_penetration_mp) stops
-- rounds at much thinner walls; every gun here uses this one (USER 2026-10-20).
local TABLE = {
    --            small medium large
    bark       = {20,   28,    28},
    brick      = {6,    20,    20},
    carpet     = {20,   20,    20},
    cloth      = {72,   72,    72},
    concrete   = {6,    12,    12},
    flesh      = {24,   34,    40},
    foliage    = {72,   72,    72},
    glass      = {72,   72,    72},
    gravel     = {32,   32,    32},
    ice        = {72,   72,    72},
    metal      = {12,   20,    20},
    paper      = {72,   72,    72},
    plaster    = {12,   20,    20},
    rock       = {6,    12,    12},
    snow       = {72,   72,    72},
    wood       = {12,   16,    16},
    asphalt    = {6,    12,    12},
    ceramic    = {72,   72,    72},
    plastic    = {32,   32,    32},
    rubber     = {72,   72,    72},
    cushion    = {72,   72,    72},
    fruit      = {72,   72,    72}
    -- dirt, grass, mud, sand, water, painted metal, riot shield, slush and the default surface: 0
}
local COLUMNS = {small = 1, medium = 2, large = 3}
-- Infinite Warfare's penetrateType 4: no depth, no cost (iw7 0x140AE6790)
local LOSSLESS = "maximum"

-- Source surface properties named after IW's surfaces, matched first (MAT_ types are coarser), then MAT_ types
local SURFACE_NAMES = {
    {"ceiling_tile", "plaster"}, {"plaster", "plaster"}, {"brick", "brick"}, {"carpet", "carpet"},
    {"upholstery", "cushion"}, {"cloth", "cloth"}, {"cardboard", "paper"}, {"paper", "paper"}, {"rubber", "rubber"},
    {"watermelon", "fruit"}, {"porcelain", "ceramic"}, {"pottery", "ceramic"}, {"tile", "ceramic"},
    {"asphalt", "asphalt"}, {"gravel", "gravel"}, {"boulder", "rock"}, {"rock", "rock"}, {"ice", "ice"},
    {"snow", "snow"}, {"glass", "glass"}, {"plastic", "plastic"}, {"wood", "wood"}, {"concrete", "concrete"},
    {"foliage", "foliage"}, {"mud", "mud"}, {"sand", "sand"}
}
local MAT_SURFACES = {
    [MAT_CONCRETE] = "concrete", [MAT_METAL] = "metal", [MAT_VENT] = "metal", [MAT_GRATE] = "metal",
    [MAT_COMPUTER] = "metal", [MAT_WOOD] = "wood", [MAT_GLASS] = "glass", [MAT_FLESH] = "flesh",
    [MAT_BLOODYFLESH] = "flesh", [MAT_ALIENFLESH] = "flesh", [MAT_ANTLION] = "flesh", [MAT_PLASTIC] = "plastic",
    [MAT_TILE] = "ceramic", [MAT_FOLIAGE] = "foliage", [MAT_SNOW] = "snow"
}

-- Each pack gun's penetrateType, from its own game: MW2's weapon files, Ghosts' and Infinite Warfare's weapon
-- definitions, MW3's WeaponDef (+92). The Masterkey and other guns without one here go by their kind (classOf).
local CLASSES = {
    -- MW2
    mwc_aa12 = "small", mwc_acr = "medium", mwc_ak47 = "medium", mwc_aug_hbar = "large", mwc_barrett = "large",
    mwc_beretta = "small", mwc_mw2_deagle = "medium", mwc_deagle_gold = "medium", mwc_f2000 = "medium", mwc_fal = "medium",
    mwc_famas = "medium", mwc_g18 = "small", mwc_l86 = "large", mwc_m1014 = "small", mwc_m16a4 = "medium",
    mwc_m200 = "large", mwc_m21ebr = "large", mwc_m240 = "large", mwc_m4a1 = "medium", mwc_m93r = "small",
    mwc_magnum = "medium", mwc_mg4 = "large", mwc_model1887 = "small", mwc_mp5k = "small", mwc_p90 = "small",
    mwc_pp2000 = "small", mwc_ranger = "small", mwc_rpd = "large", mwc_scarh = "medium", mwc_spas12 = "small",
    mwc_striker = "small", mwc_tar21 = "medium", mwc_tmp = "small", mwc_ump45 = "large", mwc_mw2_usp = "small",
    mwc_uzi = "small", mwc_vector = "small", mwc_wa2000 = "large",
    -- Ghosts
    mwc_iw6_honeybadger = "medium", mwc_iw6_ia2 = "large", mwc_iw6_l115 = "large", mwc_iw6_ripper = "small",
    -- MW3
    mwc_mk14 = "medium", mwc_mk14_dmr = "medium",
    -- Infinite Warfare
    mwc_rpr_evo = "small", mwc_widowmaker = "large"
}
-- A gun's kind, by its spawn menu subcategory (first match), the way MW2's own guns of that kind mostly go
local KINDS = {
    {"launcher", "none"}, {"melee", "none"}, {"shield", "none"},
    {"sniper", "large"}, {"marksman", "large"}, {"battle", "medium"}, {"submachine", "small"}, {"pdw", "small"},
    {"personal defense", "small"}, {"machine pistol", "small"}, {"pistol", "small"}, {"handgun", "small"},
    {"machine gun", "large"}, {"lmg", "large"}, {"shotgun", "small"}, {"assault", "medium"}, {"carbine", "medium"}, {"rifle", "medium"}
}
-- else by its ammo
local AMMO_CLASSES = {pistol = "small", smg1 = "small", buckshot = "small"}

local MAX_PENETRATIONS = 5
-- the deepest exit searched for (a lossless round's), and the multiplier's cap
local MAX_DEPTH, MAX_MULTIPLIER = 288, 4
-- IW charges at least a unit of thickness
local MIN_THICKNESS = 1
-- MW2's Deep Impact (specialty_bulletpenetration): perk_bulletPenetrationMultiplier
local DEEP_IMPACT, DEEP_IMPACT_MULTIPLIER = "specialty_bulletpenetration", 2
-- how far off a surface the exit search and the next leg start
local SURFACE_OFFSET = 0.01
-- how far past a hull hit a body's own front may be: an mg_bullet's FireBullets hull is 21 units across
local BODY_REACH = 64
-- the world brushes a round has to come out of
local SOLID_CONTENTS = bit.bor(CONTENTS_SOLID, CONTENTS_WINDOW)

local function isActor(entity)
    return IsValid(entity) and (entity:IsPlayer() or entity:IsNPC() or entity:IsNextBot())
end

local function surfaceOf(tr)
    -- a body is flesh whatever the trace reports, as IW makes any player hit (USER 2026-10-20: collaterals lost most
    -- of their damage): an mg_bullet's hull hit, or aim assist's, reports the bounding box's default surface (concrete)
    if isActor(tr.Entity) then return "flesh" end
    local name = tr.SurfaceProps and tr.SurfaceProps >= 0 and util.GetSurfacePropName(tr.SurfaceProps) or ""
    for _, pair in ipairs(SURFACE_NAMES) do
        if string.find(name, pair[1], 1, true) then return pair[2] end
    end
    return MAT_SURFACES[tr.MatType]
end

local function classOf(weapon, bullet, underbarrel)
    if bullet.PenetrateType then return bullet.PenetrateType end
    -- a weapon entity, or a weapon table (the stats page's copies)
    local name = weapon.GetClass and weapon:GetClass() or weapon.ClassName
    if not underbarrel and CLASSES[name] then return CLASSES[name] end
    local ammo = string.lower((underbarrel and weapon.Secondary.Ammo or weapon.Primary.Ammo) or "")
    if ammo == "" or ammo == "none" then return end
    if not underbarrel then
        local category = string.lower(weapon.SubCategory or "")
        for _, pair in ipairs(KINDS) do
            if string.find(category, pair[1], 1, true) then return pair[2] end
        end
    end
    if string.find(ammo, "sniper", 1, true) then return "large" end
    return AMMO_CLASSES[ammo] or "medium"
end

-- How the weapon's current rounds (its underbarrel's while it's in use) penetrate: {column, lossless, multiplier, max},
-- or nil for rounds that don't (explosive, ricochet, no class, a projectile that stops)
function Profile(weapon)
    local underbarrel = weapon.HasFlag and weapon:HasFlag("UsingUnderbarrel")
    local data = underbarrel and weapon.Secondary or weapon
    local bullet = data.Bullet
    if not bullet or weapon.Explosive or data.Explosive or bullet.IWRicochet then return end
    if data.Projectile and data.Projectile.Penetrate == false then return end
    local class = classOf(weapon, bullet, underbarrel)
    if class ~= LOSSLESS and not COLUMNS[class] then return end
    local multiplier = math.Clamp(bullet.GhostsPenetrationMultiplier or 1, 0, MAX_MULTIPLIER)
    local owner = weapon.GetOwner and weapon:GetOwner()
    if mwc_perks.Has(owner, DEEP_IMPACT) then multiplier = multiplier * DEEP_IMPACT_MULTIPLIER end
    return {column = COLUMNS[class], lossless = class == LOSSLESS, multiplier = multiplier, max = MAX_PENETRATIONS}
end

-- How many units of what tr hit the round gets through at full energy
function Depth(profile, tr)
    if profile.lossless then return MAX_DEPTH end
    local row = TABLE[surfaceOf(tr)]
    return row and row[profile.column] * profile.multiplier or 0
end

-- How far past the entry an exit can be, at this energy
function SearchDepth(profile, depth, energy)
    if profile.lossless then return MAX_DEPTH end
    return math.min(depth * energy, MAX_DEPTH)
end

-- The round's energy after going through thickness units, entering one surface and leaving another
function Remaining(profile, energy, thickness, entryDepth, exitDepth)
    if profile.lossless then return energy end
    local depth = math.min(entryDepth, exitDepth)
    if depth <= 0 then return 0 end
    return energy - math.max(thickness, MIN_THICKNESS) / depth
end

---@type Trace
local worldExitTrace = {mask = MASK_SOLID_BRUSHONLY}
---@type Trace
local entityExitTrace = {mask = MASK_SHOT, ignoreworld = true}
local cvRange

-- The far face of the world brush tr entered. Probes step 2 units at a time then refine 1 unit back so the exact
-- boundary is found with half the PointContents calls, and the reverse trace uses MASK_SOLID_BRUSHONLY in C++.
local function worldExit(tr, dir, maxDepth)
    local entry = tr.HitPos
    local ceilMax = math.ceil(maxDepth)
    local hitDist
    for distance = 2, ceilMax, 2 do
        local d = math.min(distance, maxDepth)
        local point = entry + dir * (d + SURFACE_OFFSET)
        if bit.band(util.PointContents(point), SOLID_CONTENTS) == 0 then
            hitDist = d
            local prev = distance - 1
            if prev >= 1 then
                local prevPoint = entry + dir * (prev + SURFACE_OFFSET)
                if bit.band(util.PointContents(prevPoint), SOLID_CONTENTS) == 0 then
                    hitDist = prev
                end
            end
            break
        end
    end
    if not hitDist and ceilMax % 2 == 1 then
        local point = entry + dir * (maxDepth + SURFACE_OFFSET)
        ---@diagnostic disable-next-line: param-type-mismatch
        if bit.band(util.PointContents(point), SOLID_CONTENTS) == 0 then
            hitDist = maxDepth
        end
    end
    if not hitDist then return end
    worldExitTrace.start = entry + dir * (hitDist + SURFACE_OFFSET)
    worldExitTrace.endpos = entry - dir * SURFACE_OFFSET
    local back = util.TraceLine(worldExitTrace)
    if back.Hit and back.HitWorld and not back.StartSolid and back.Fraction > 0 then return back end
end

-- The far side of an entity: traced back to it from as deep as the round could reach, against it alone. A body's
-- far side is its last hitbox on the ray, so an arm in front of the chest costs the whole span, as in IW.
local function entityExit(tr, dir, maxDepth)
    local entity = tr.Entity
    entityExitTrace.start = tr.HitPos + dir * (maxDepth + SURFACE_OFFSET)
    entityExitTrace.endpos = tr.HitPos - dir * SURFACE_OFFSET
    entityExitTrace.filter = function(e) return e == entity end
    local back = util.TraceLine(entityExitTrace)
    entityExitTrace.filter = nil
    if back.Hit and back.Entity == entity and not back.StartSolid and back.Fraction > 0 then return back end
end

-- A body's span on the ray. A hull hit (an mg_bullet's on a character, aim assist's) lands on the bounding box, ahead
-- of the hitboxes: the body's own front is traced for first, against it alone, and its far side found from there.
-- A ray that passes beside the body the hull touched has nothing to go through.
local function bodySpan(tr, dir, maxDepth)
    local entity = tr.Entity
    local function only(e) return e == entity end
    local front = util.TraceLine({start = tr.HitPos - dir * SURFACE_OFFSET, endpos = tr.HitPos + dir * BODY_REACH,
        mask = MASK_SHOT, ignoreworld = true, filter = only})
    if not front.Hit or front.Entity ~= entity then
        return {HitPos = tr.HitPos, MWCEntry = tr.HitPos, Entity = entity, MatType = MAT_FLESH}
    end
    local entry = front.HitPos
    local back = util.TraceLine({start = entry + dir * (maxDepth + SURFACE_OFFSET),
        endpos = entry - dir * SURFACE_OFFSET, mask = MASK_SHOT, ignoreworld = true, filter = only})
    if back.Hit and back.Entity == entity and not back.StartSolid and back.Fraction > 0 then
        back.MWCEntry = entry
        return back
    end
end

-- Where the round leaves what tr hit, within maxDepth units of the entry, as a trace of that face; nil when it's
-- thicker. For a body, MWCEntry is where its own front is (the thickness runs from there).
function FindExit(tr, dir, maxDepth)
    if maxDepth <= 0 then return end
    if isActor(tr.Entity) then return bodySpan(tr, dir, maxDepth) end
    if tr.HitWorld or not IsValid(tr.Entity) then return worldExit(tr, dir, maxDepth) end
    return entityExit(tr, dir, maxDepth)
end

-- mg_base's own rounds (FireBullets, and mg_bullet projectiles where they land): after the bullet callback has
-- damaged what tr hit, the round goes through it and on as a new leg, its energy carried in tr.MWCGhostsEnergy (which
-- the callback's damage takes) and its penetrations in tr.MWCPenetrations
function Continue(weapon, bullet, tr)
    if not tr.Hit or tr.HitSky or tr.HitNoDraw or tr.StartSolid or tr.AllSolid or tr.bFromRicochet then return end
    if tr.HitTexture == "**displacement**" then return end
    ---@diagnostic disable-next-line: param-type-mismatch
    if bit.band(util.PointContents(tr.HitPos), CONTENTS_WATER) ~= 0 then return end
    -- prediction repeats the shot: only its first pass goes on
    if CLIENT and not IsFirstTimePredicted() then return end
    local owner = weapon:GetOwner()
    if not IsValid(owner) then return end
    local profile = Profile(weapon)
    local pass = tr.MWCPenetrations or 0
    if not profile or pass >= profile.max then return end

    local energy, dir = tr.MWCGhostsEnergy or 1, tr.Normal
    local entryDepth = Depth(profile, tr)
    if entryDepth <= 0 then return end
    local exit = FindExit(tr, dir, SearchDepth(profile, entryDepth, energy))
    if not exit then return end
    local thickness = (exit.MWCEntry or tr.HitPos):Distance(exit.HitPos)
    energy = Remaining(profile, energy, thickness, entryDepth, Depth(profile, exit))
    if energy <= 0 then return end

    local travelled = (tr.MWCTravelled or 0) + tr.StartPos:Distance(tr.HitPos) + thickness
    cvRange = cvRange or GetConVar("mwc_sv_range")
    local range = weapon:MetersToHU(bullet.Range) * (cvRange and cvRange:GetFloat() or 1)
    local remaining = range - travelled
    if remaining <= SURFACE_OFFSET then return end

    -- the exit hole on a wall or prop; a body's exit is the next victim's hit
    if not isActor(tr.Entity) then
        owner:FireBullets({
            Attacker = owner, Inflictor = weapon, Src = exit.HitPos + dir, Dir = -dir, Spread = vector_origin,
            Num = 1, Tracer = 0, Damage = 0, Force = 0, Distance = 2,
            Callback = function(_, hole) return mwc_bullet_fx.BulletCallback(weapon, owner, hole) end
        })
    end

    local src = exit.HitPos + dir * SURFACE_OFFSET
    owner:FireBullets({
        Attacker = owner, Inflictor = weapon, Src = src, Dir = dir, Spread = vector_origin, Num = 1, Tracer = 0,
        Damage = bullet.Damage[1], Distance = remaining,
        IgnoreEntity = (not tr.HitWorld and IsValid(tr.Entity)) and tr.Entity or nil,
        Callback = function(attacker, leg, dmgInfo)
            leg.MWCGhostsEnergy = energy
            leg.MWCPenetrations = pass + 1
            leg.MWCTravelled = travelled
            weapon:BulletCallback(attacker, leg, dmgInfo)
            return mwc_bullet_fx.BulletCallback(weapon, owner, leg)
        end
    })
end

-- For the weapon stats page: how many units of concrete and of a body (flesh) the weapon's rounds get through at full
-- energy; nil when they don't penetrate
function StatDepths(weapon)
    local profile = Profile(weapon)
    if not profile then return end
    if profile.lossless then return MAX_DEPTH, MAX_DEPTH end
    return TABLE.concrete[profile.column] * profile.multiplier, TABLE.flesh[profile.column] * profile.multiplier
end
