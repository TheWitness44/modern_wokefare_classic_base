-- Ghosts (IW6) hit registration for mg_base weapons, enabled by mwc_sv_hitreg 1. Bullets become hitscan rounds with
-- IW6's spread and penetration, traced against player hitboxes rewound by up to mwc_sv_ghosts_rewind_ms. Live
-- entities are never moved, so Source's own lag compensation is untouched. The shooter's client predicts the impacts
-- and reports actor hits the server missed; the server re-traces each report against its own records before it
-- applies any damage.
AddCSLuaFile()
require("mwc_bullet_fx")
require("mwc_penetration")
module("mwc_hitreg", package.seeall)

local clamp = math.Clamp

local MAX_REWIND_MS = 1000
local mode = CreateConVar("mwc_sv_hitreg", "0", {FCVAR_ARCHIVE, FCVAR_REPLICATED, FCVAR_NOTIFY},
    "0: existing Modern ballistics; 1: Ghosts hitscan and bounded rewind", 0, 1)
local maxRewind = CreateConVar("mwc_sv_ghosts_rewind_ms", "400", {FCVAR_ARCHIVE, FCVAR_REPLICATED},
    "Ghosts maximum player/NPC rewind in milliseconds (0 disables rewind)", 0, MAX_REWIND_MS)
local bodyTolerance = CreateConVar("mwc_sv_ghosts_body_tolerance", "2", {FCVAR_ARCHIVE, FCVAR_REPLICATED},
    "Maximum body hitbox edge allowance for verified client hit reports, in Source units (head unchanged)", 0, 4)
local nearMiss = CreateConVar("mwc_sv_ghosts_nearmiss", "4", {FCVAR_ARCHIVE, FCVAR_REPLICATED},
    "Ghosts actor head/body near-miss allowance per hitbox axis, in Source units (0 disables)", 0, 6)
local debugHitreg = CreateConVar("mwc_debug_hitreg", "0", {FCVAR_ARCHIVE, FCVAR_REPLICATED},
    "Debug Ghosts hitreg traces, rewound hitboxes, and unacknowledged client hits (requires developer 1)", 0, 1)

local function enabled() return mode:GetBool() end

local function isActor(entity)
    return IsValid(entity) and (entity:IsPlayer() or entity:IsNPC() or entity:IsNextBot())
end

local function isTarget(entity)
    if not IsValid(entity) or not entity:IsSolid() or entity:Health() <= 0 then return false end
    if entity:IsPlayer() then return entity:Alive() and entity:GetObserverMode() == OBS_MODE_NONE end
    return entity:IsNPC() or entity:IsNextBot()
end

-- Inside weapon prediction CurTime is the shooter's tickbase, not the world clock the history is recorded on
local function serverTime() return engine.TickCount() * engine.TickInterval() end
local function now() return SERVER and serverTime() or CurTime() end

local function weakTable() return setmetatable({}, {__mode = "k"}) end

-- Damage shared with mg_base's own bullets

local STREAK_CLASSES = {
    mwc_guard_dog_npc = true, mwc_sentry_turret = true,
    npc_turret_floor = true, npc_turret_ceiling = true, npc_turret_ground = true,
    npc_helicopter = true, npc_combinegunship = true, npc_combinedropship = true,
    npc_strider = true, prop_vehicle_apc = true
}
-- how many parents a hit proxy may sit under its sentry or vehicle
local MAX_PROXY_DEPTH = 5
-- the share of a bullet a strider takes
local STRIDER_SHARE = 0.05

-- Source's stock hit group scaling (ScalePlayerDamage / ScaleNPCDamage)
function SourceHitgroupScale(group)
    if group == HITGROUP_HEAD then return 2 end
    if group == HITGROUP_LEFTARM or group == HITGROUP_RIGHTARM or group == HITGROUP_LEFTLEG
        or group == HITGROUP_RIGHTLEG then return 0.25 end
    return 1
end

-- IW splits each limb in two (locLeftArmLower, locLeftLegLower...), Source's hit groups don't: the hit's hitbox bone
-- tells a forearm, hand or finger from the upper arm, and a calf, foot or toe from the thigh
local LOWER_PARTS = {LowerArm = {"forearm", "hand", "finger", "wrist", "ulna"}, LowerLeg = {"calf", "foot", "toe"}}
local LIMB_ZONES = {[HITGROUP_LEFTARM] = "LowerArm", [HITGROUP_RIGHTARM] = "LowerArm",
    [HITGROUP_LEFTLEG] = "LowerLeg", [HITGROUP_RIGHTLEG] = "LowerLeg"}
-- per model and hitbox set, each hitbox's zone (false: none)
local lowerZones = {}

-- The lower limb a hit landed on, as the key a weapon's location table can give its own multiplier ("LowerArm",
-- "LowerLeg"), or nil
function LowerLimb(tr)
    local zone = LIMB_ZONES[tr.HitGroup]
    local entity = tr.Entity
    if not zone or not tr.HitBox or not IsValid(entity) then return end
    local set = entity:GetHitboxSet() or 0
    local key = (entity:GetModel() or "") .. "#" .. set
    local zones = lowerZones[key]
    if not zones then
        zones = {}
        lowerZones[key] = zones
    end
    local found = zones[tr.HitBox]
    if found == nil then
        found = false
        local bone = entity:GetHitBoxBone(tr.HitBox, set)
        local name = bone and string.lower(entity:GetBoneName(bone) or "") or ""
        for _, part in ipairs(LOWER_PARTS[zone]) do
            if string.find(name, part, 1, true) then
                found = zone
                break
            end
        end
        zones[tr.HitBox] = found
    end
    return found or nil
end

-- Hit proxies forward their damage to the sentry or vehicle they belong to, so the streak bonus is decided here by
-- walking up the parents: scaling in EntityTakeDamage would scale a forwarded hit twice
local function isStreakTarget(entity)
    for _ = 1, MAX_PROXY_DEPTH do
        if not IsValid(entity) or entity:IsPlayer() then return false end
        if STREAK_CLASSES[entity:GetClass()] or entity:IsVehicle() or entity.IsGlideVehicle or entity.IsSimfphyscar
            or entity.LVS or entity.LFS or entity.IS_DRONE then return true end
        if (entity:IsNPC() or entity:IsNextBot()) and not entity.MWCSentryProxy then return false end
        entity = entity:GetParent()
    end
    return false
end

-- Applies the streak bonus from the bullet callback. A strider's TraceAttack throws ordinary bullets away, so its hit
-- becomes generic damage for DeliverStrider (returns true): a share of this bullet, not of the strider's health, with
-- the hit group scaling the callback cancelled put back.
function PrepareDamage(bullet, tr, damage)
    if not damage:IsBulletDamage() or not IsValid(tr.Entity) then return false end
    if isStreakTarget(tr.Entity) then damage:ScaleDamage(bullet.GhostsStreakDamageMultiplier or 1) end
    if tr.Entity:GetClass() ~= "npc_strider" then return false end
    damage:ScaleDamage(STRIDER_SHARE * SourceHitgroupScale(tr.HitGroup))
    damage:SetDamageType(DMG_GENERIC)
    damage:SetDamageForce(damage:GetDamageForce() * STRIDER_SHARE)
    return true
end

-- TakeDamageInfo still goes through the usual damage hooks and protections
function DeliverStrider(entity, damage)
    if not SERVER or not IsValid(entity) or entity:GetClass() ~= "npc_strider"
        or damage:GetDamageType() ~= DMG_GENERIC then return false end
    if damage:GetDamage() > 0 then entity:TakeDamageInfo(damage) end
    return true
end

-- Spread

-- projectile classes that are plain bullets, and so become hitscan rounds
local HITSCAN_PROJECTILES = {mwc_bullet = true, mwc_slug = true}
-- mg_base cone to degrees, and IW6's widest spread
local CONE_DEGREES, MAX_SPREAD = 5, 80
-- shot and pellet indices travel in 9 bits
local INDEX_BITS, MAX_INDEX = 9, 256

local function getProfile(weapon)
    local data = weapon:HasFlag("UsingUnderbarrel") and weapon.Secondary or weapon
    local bullet, projectile = data.Bullet, data.Projectile
    if not bullet or data.Explosive or weapon.Explosive or bullet.Ricochet then return end
    if projectile and not HITSCAN_PROJECTILES[projectile.Class] then return end
    return bullet, projectile
end

function CanUse(weapon) return enabled() and getProfile(weapon) ~= nil end

local function clampIndex(index)
    return isnumber(index) and clamp(math.floor(index), 1, MAX_INDEX) or 1
end

-- IW6's random: an LCG whose upper 15 bits give [0, 1)
local function random(seed)
    seed = (seed * 214013 + 2531011) % 4294967296
    return seed, math.floor(seed / 131072) / 32768
end

-- IW6 spread: a random direction around the circle at a LINEAR random radius (not sqrt, so shots bunch toward the
-- middle)
local function spreadDirection(angles, cone, seed)
    local azimuth, radius
    seed, azimuth = random(seed)
    seed, radius = random(seed)
    local theta = azimuth * math.pi * 2
    local r = math.tan(math.rad(clamp(cone * CONE_DEGREES, 0, MAX_SPREAD))) * radius
    local dir = angles:Forward() + angles:Right() * (math.cos(theta) * r) + angles:Up() * (math.sin(theta) * r)
    return dir:GetNormalized(), seed
end

-- Source hands both predicted realms the same command seed; a Lua shot counter or the clock would drift apart on
-- prediction replays
local function shotSeed(weapon, shotIndex)
    local ammo = weapon:HasFlag("UsingUnderbarrel") and weapon:Clip2() or weapon:Clip1()
    local extra = weapon:EntIndex() * 131 + clampIndex(shotIndex) * 17 + math.max(ammo, 0)
    return math.floor(util.SharedRandom("mwc_ghosts_hitscan", 0, 0x7FFFFFFF, extra))
end

-- Rewind history

local MAX_HISTORY, MAX_RECORDS = 1.0, 128
local MAX_FRAME_GAP, MAX_FRAME_JUMP = 0.35, 128
local MAX_NPC_HISTORIES = 64

local histories = weakTable()

-- Rewind to the pose the shooter saw: full RTT (snapshot travel + command return) plus view interpolation,
-- preferring the command's tick age when it agrees with measured latency.
local function getRewind(owner, time)
    if not owner:IsPlayer() or owner:IsBot() or game.SinglePlayer() then return 0 end
    local tick = engine.TickInterval()
    local limit = clamp(maxRewind:GetFloat() * 0.001, 0, MAX_HISTORY)
    if limit <= 0 then return 0 end
    local interp = math.max(owner:GetInfoNum("cl_interp", 0),
        owner:GetInfoNum("cl_interp_ratio", 1) / math.max(owner:GetInfoNum("cl_updaterate", 66), 1))
    local lerp = clamp(interp, 0, limit)
    local rtt = math.max(owner:Ping(), 0) * 0.001
    local budget = clamp(rtt + lerp, 0, limit)
    local cmd = owner:GetCurrentCommand()
    if cmd and cmd:TickCount() > 0 then
        local age = time - cmd:TickCount() * tick
        if age >= 0 and math.abs((age + lerp) - (rtt + lerp)) <= tick * 4 + 0.05 then
            return clamp(age + lerp, 0, limit)
        end
    end
    return budget
end

local function clampToBox(v, box)
    return Vector(clamp(v.x, box.mins.x, box.maxs.x), clamp(v.y, box.mins.y, box.maxs.y),
        clamp(v.z, box.mins.z, box.maxs.z))
end

-- What never changes about a model's hitboxes, read once per model and hitbox set. `false` marks a set with a hitbox
-- that has no bone or bounds.
local layouts = {}

local function readLayout(entity, set)
    local count = entity:GetHitBoxCount(set) or 0
    if count == 0 then return false end
    local layout = {}
    for i = 0, count - 1 do
        local bone = entity:GetHitBoxBone(i, set)
        local mins, maxs = entity:GetHitBoxBounds(i, set)
        if not bone or not mins or not maxs then return false end
        layout[i + 1] = {bone = bone, mins = mins, maxs = maxs, group = entity:GetHitBoxHitGroup(i, set)}
    end
    return layout
end

local function layoutOf(entity)
    local model, set = entity:GetModel(), entity:GetHitboxSet()
    if not model or not set then return end
    local bySet = layouts[model]
    if not bySet then
        bySet = {}
        layouts[model] = bySet
    end
    local layout = bySet[set]
    if layout == nil then
        layout = readLayout(entity, set)
        bySet[set] = layout
    end
    return layout
end

-- Snapshots an entity's hitbox bones. This runs for every player each tick and few poses are ever shot at, so the
-- hitboxes themselves are left to boxed().
local function capture(entity, time)
    local layout = layoutOf(entity)
    if not layout then return end
    if CLIENT then
        entity:InvalidateBoneCache()
        entity:SetupBones()
    end
    local matrices = {}
    local origin = entity:GetPos()
    -- some custom models give the server broken bone matrices; those entities keep the engine's live trace rather
    -- than getting made-up hitboxes
    local maxBoneDistance = math.max(512, entity:BoundingRadius() * 4)
    for i = 1, #layout do
        local matrix = entity:GetBoneMatrix(layout[i].bone)
        if not matrix then return end
        local distance = matrix:GetTranslation():Distance(origin)
        if distance ~= distance or distance > maxBoneDistance then return end
        matrices[i] = matrix
    end
    return {time = time, origin = origin, layout = layout, scale = entity:GetModelScale(), matrices = matrices}
end

-- Gives a snapshot its hitboxes in world space
local function boxed(frame)
    if frame.boxes then return frame end
    local boxes = {}
    for i, part in ipairs(frame.layout) do
        local matrix = frame.matrices[i]
        -- the bounds scaled by the bone, in plain numbers (a negative scale swaps an axis's ends)
        local sx, sy, sz = matrix:GetScale():Unpack()
        local ax, ay, az = part.mins:Unpack()
        local bx, by, bz = part.maxs:Unpack()
        ax, ay, az, bx, by, bz = ax * sx, ay * sy, az * sz, bx * sx, by * sy, bz * sz
        boxes[i] = {
            pos = matrix:GetTranslation(), ang = matrix:GetAngles(),
            mins = Vector(math.min(ax, bx), math.min(ay, by), math.min(az, bz)),
            maxs = Vector(math.max(ax, bx), math.max(ay, by), math.max(az, bz)),
            group = part.group, bone = part.bone, index = i - 1
        }
    end
    frame.boxes = boxes
    return frame
end

local function compatible(a, b)
    return a and b and a.layout == b.layout and a.scale == b.scale
        and b.time >= a.time and b.time - a.time <= MAX_FRAME_GAP
        and a.origin:DistToSqr(b.origin) <= MAX_FRAME_JUMP * MAX_FRAME_JUMP
end

-- Like IW6, bracket the rewind time between two recorded frames and interpolate. IW6 records only each player's
-- origin; Source needs every hitbox, or crouching and poses wouldn't rewind.
local function sample(records, time, current)
    if not records or #records == 0 or time < records[1].time or time > current.time then return end
    local a, b = records[#records], current
    if not compatible(a, current) then return end
    if time < a.time then
        for i = #records - 1, 1, -1 do
            if records[i].time <= time then
                a, b = records[i], records[i + 1]
                break
            end
        end
    end
    if not compatible(a, b) then return end
    local f = b.time > a.time and clamp((time - a.time) / (b.time - a.time), 0, 1) or 0
    local boxes = {}
    local ends = boxed(b).boxes
    for i, first in ipairs(boxed(a).boxes) do
        local last = ends[i]
        boxes[i] = {pos = LerpVector(f, first.pos, last.pos), ang = LerpAngle(f, first.ang, last.ang),
            mins = LerpVector(f, first.mins, last.mins), maxs = LerpVector(f, first.maxs, last.maxs),
            group = first.group, bone = first.bone, index = first.index}
    end
    return {time = time, origin = LerpVector(f, a.origin, b.origin), boxes = boxes}
end

local liveNPCs, npcsSeeded = weakTable(), false

local function ensureNPCTracking()
    if npcsSeeded then return end
    npcsSeeded = true
    for _, ent in ents.Iterator() do
        if IsValid(ent) and (ent:IsNPC() or ent:IsNextBot()) then
            liveNPCs[ent] = true
        end
    end
end

hook.Add("OnEntityCreated", "MWC_HitregTrackNPCs", function(ent)
    if IsValid(ent) and (ent:IsNPC() or ent:IsNextBot()) then
        liveNPCs[ent] = true
    end
end)

hook.Add("EntityRemoved", "MWC_HitregTrackNPCs", function(ent)
    liveNPCs[ent] = nil
end)

local function rewindsPossible()
    if game.SinglePlayer() then return false end
    for _, p in player.Iterator() do
        if not p:IsBot() then return true end
    end
    return false
end

local function recordEntityFrame(ent, time, oldest)
    local frame = isTarget(ent) and capture(ent, time)
    if not frame then
        histories[ent] = nil
        return false
    end
    local records = histories[ent] or {}
    local last = records[#records]
    if last and not compatible(last, frame) then records = {} end
    if last and last.time == time then return true end
    records[#records + 1] = frame
    while #records > 2 and (records[2].time < oldest or #records > MAX_RECORDS) do
        table.remove(records, 1)
    end
    histories[ent] = records
    return true
end

if SERVER then
    hook.Add("Tick", "MWC_GhostsHitHistory", function()
        if not enabled() or maxRewind:GetFloat() <= 0 or not rewindsPossible() then
            for ent in pairs(histories) do histories[ent] = nil end
            return
        end
        local time = serverTime()
        local keep = clamp(maxRewind:GetFloat() * 0.001, 0, MAX_HISTORY)
        local oldest = time - keep - engine.TickInterval() * 3
        for _, p in player.Iterator() do
            recordEntityFrame(p, time, oldest)
        end
        ensureNPCTracking()
        if next(liveNPCs) == nil then return end
        local npcCount = 0
        for _, ent in ents.Iterator() do
            if npcCount >= MAX_NPC_HISTORIES then break end
            if liveNPCs[ent] and IsValid(ent) then
                if recordEntityFrame(ent, time, oldest) then
                    npcCount = npcCount + 1
                end
            end
        end
    end)
end

local function makeContext(owner, time)
    local rewind = SERVER and getRewind(owner, time) or 0
    local allowance = nearMiss:GetFloat()
    local context = {owner = owner, time = time, rewind = rewind, allowance = allowance, targets = {}}
    if rewind <= 0 and allowance <= 0 then return context end
    for _, p in player.Iterator() do
        if p == owner or not isTarget(p) then continue end
        local current = capture(p, time)
        local past = current and rewind > 0 and sample(histories[p], time - rewind, current)
        -- near misses also work without a rewind (bots, singleplayer, no latency, no history yet) on the current
        -- pose; a historical pose is never made up
        if not past and allowance > 0 then past = current and boxed(current) end
        if past then context.targets[p] = {past = past, current = current} end
    end
    return context
end

-- Tracing

-- how far beyond the near-miss allowance to look for NPCs: raised limbs reach outside the collision hull
local NPC_SEARCH_PAD = 32
local FLESH = util.GetSurfaceIndex("flesh")

local perfState = {
    traceData = {mask = MASK_SHOT},
    filterList = {},
    coverData = {mask = MASK_SHOT},
    coverFilter = {},
    cvRange = nil
}

-- Populate NPCs/NextBots along the ray using rewound history when available (or current pose for near-miss)
local function addRayNPCs(context, start, finish, allowance, ignored)
    ensureNPCTracking()
    if next(liveNPCs) == nil then return false end
    local pad = math.max(allowance, 0) + NPC_SEARCH_PAD + (context.rewind and context.rewind > 0 and 96 or 0)
    local reach = Vector(pad, pad, pad)
    local checked = context.checkedNPCs or {}
    context.checkedNPCs = checked
    local added = false
    for _, entity in ipairs(ents.FindAlongRay(start, finish, -reach, reach)) do
        if entity == context.owner or entity:IsPlayer() or checked[entity] or context.targets[entity]
            or ignored[entity] or not isTarget(entity) then continue end
        checked[entity] = true
        local current = capture(entity, context.time)
        if current then
            local past = context.rewind and context.rewind > 0
                and sample(histories[entity], context.time - context.rewind, current)
            if past then
                context.targets[entity] = {past = past, current = current}
                added = true
            elseif allowance > 0 then
                context.targets[entity] = {past = boxed(current), current = current, nearOnly = true}
                added = true
            end
        end
    end
    return added
end

local function intersect(start, delta, box)
    return util.IntersectRayWithOBB(start, delta, box.pos, box.ang, box.mins, box.maxs)
end

-- The point of a box closest to a finite segment. In box space the squared distance is quadratic between the places
-- the segment crosses a face plane, so each of those intervals is minimised on its own.
local function closestBoxContact(start, delta, box)
    local origin = WorldToLocal(start, angle_zero, box.pos, box.ang)
    local direction = WorldToLocal(start + delta, angle_zero, box.pos, box.ang) - origin
    local axes, cuts = {"x", "y", "z"}, {0, 1}
    for _, axis in ipairs(axes) do
        if math.abs(direction[axis]) < 1e-9 then continue end
        for _, bound in ipairs({box.mins[axis], box.maxs[axis]}) do
            local t = (bound - origin[axis]) / direction[axis]
            if t > 0 and t < 1 then cuts[#cuts + 1] = t end
        end
    end
    table.sort(cuts)
    local bestPoint, bestDistance = nil, math.huge
    for i = 1, #cuts - 1 do
        local low, high = cuts[i], cuts[i + 1]
        local middle, quadratic, linear = (low + high) * 0.5, 0, 0
        for _, axis in ipairs(axes) do
            local value = origin[axis] + direction[axis] * middle
            local bound = value < box.mins[axis] and box.mins[axis] or value > box.maxs[axis] and box.maxs[axis]
            if bound then
                quadratic = quadratic + direction[axis] * direction[axis]
                linear = linear + direction[axis] * (origin[axis] - bound)
            end
        end
        local t = quadratic > 0 and clamp(-linear / quadratic, low, high) or low
        local rayPoint = origin + direction * t
        local point = clampToBox(rayPoint, box)
        local distance = point:DistToSqr(rayPoint)
        if distance < bestDistance then bestPoint, bestDistance = point, distance end
    end
    return LocalToWorld(bestPoint, angle_zero, box.pos, box.ang), bestDistance
end

local function coverClear(start, hit, owner, target)
    local fl = perfState.coverFilter
    local n = 1
    fl[1] = owner
    if IsValid(target) and target ~= owner then
        n = n + 1
        fl[n] = target
    end
    for _, p in player.Iterator() do
        if p ~= owner and p ~= target then
            n = n + 1
            fl[n] = p
        end
    end
    for i = n + 1, #fl do fl[i] = nil end
    ---@type Trace
    local cd = perfState.coverData
    cd.start = start
    cd.endpos = hit
    cd.filter = fl
    local cover = util.TraceLine(cd)
    return not cover.Hit and not cover.StartSolid
end

local function buildTraceFilter(owner, targets, ignored)
    local hasExtra = next(ignored) ~= nil
    if not hasExtra then
        for _, frames in pairs(targets) do
            if not frames.nearOnly then
                hasExtra = true
                break
            end
        end
    end
    if not hasExtra then return owner end
    local fl = perfState.filterList
    local n = 1
    fl[1] = owner
    for ent in pairs(ignored) do
        if ent ~= owner then
            n = n + 1
            fl[n] = ent
        end
    end
    for ent, frames in pairs(targets) do
        if not frames.nearOnly and ent ~= owner and not ignored[ent] then
            n = n + 1
            fl[n] = ent
        end
    end
    for i = n + 1, #fl do fl[i] = nil end
    return fl
end

local function trace(context, start, finish, ignored)
    ---@type Trace
    local td = perfState.traceData
    td.start = start
    td.endpos = finish
    td.filter = buildTraceFilter(context.owner, context.targets, ignored)
    local tr = util.TraceLine(td)
    if next(context.targets) == nil then return tr end
    local delta = finish - start
    for p, frames in pairs(context.targets) do
        if not isTarget(p) or ignored[p] or frames.nearOnly and not context.nearMissPass then continue end
        local padding = (context.nearMissPass or context.paddedTarget == p) and context.padding or 0
        local best, bestDistance
        for i, box in ipairs(frames.past.boxes) do
            local pos, normal, fraction = intersect(start, delta, box)
            local padded, missDistance = false, 0
            local paddable = box.group >= HITGROUP_CHEST and box.group <= HITGROUP_RIGHTLEG
                or context.nearMissPass and box.group == HITGROUP_HEAD
            if not pos and padding > 0 and paddable then
                local pad = Vector(padding, padding, padding)
                pos, normal, fraction = util.IntersectRayWithOBB(start, delta, box.pos, box.ang, box.mins - pad,
                    box.maxs + pad)
                if pos then
                    -- the contact goes on the real box, not the padded shell, and that point needs a clear line too:
                    -- otherwise the padding could poke round a thin wall the body itself can't
                    if context.nearMissPass then
                        pos, missDistance = closestBoxContact(start, delta, box)
                    else
                        pos = LocalToWorld(clampToBox(WorldToLocal(pos, angle_zero, box.pos, box.ang), box),
                            angle_zero, box.pos, box.ang)
                    end
                    if pos:DistToSqr(start) > delta:Dot(delta) or not coverClear(start, pos, context.owner, p) then
                        continue
                    end
                    padded = true
                end
            end
            if not pos or fraction < 0 or fraction >= tr.Fraction then continue end
            if not padded and not coverClear(start, pos, context.owner, p) then continue end
            if best then
                -- near misses go to the closest contact, then the earliest
                if context.nearMissPass then
                    if missDistance > bestDistance + 1e-6
                        or math.abs(missDistance - bestDistance) <= 1e-6 and fraction >= best.Fraction then continue end
                elseif fraction >= best.Fraction then
                    continue
                end
            end
            bestDistance = missDistance
            best = {Hit = true, HitWorld = false, HitNonWorld = true, Entity = p, Fraction = fraction, HitPos = pos,
                HitNormal = normal, Normal = delta:GetNormalized(), StartPos = start, StartSolid = false,
                AllSolid = false, HitSky = false, HitNoDraw = false, HitGroup = box.group, HitBox = box.index,
                PhysicsBone = 0, MatType = MAT_FLESH, SurfaceProps = FLESH, Contents = CONTENTS_HITBOX,
                MWCHistoricalBox = box, MWCNearMiss = padded and context.nearMissPass or nil}
        end
        if best then tr = best end
    end
    return tr
end

local function traceShot(context, start, finish, ignored)
    local allowance = math.min(context.allowance or 0, nearMiss:GetFloat())
    if context.rewind and context.rewind > 0 then
        addRayNPCs(context, start, finish, allowance, ignored)
    end
    local tr = trace(context, start, finish, ignored)
    if allowance <= 0 or tr.StartSolid or tr.AllSolid or isActor(tr.Entity) then return tr end
    if addRayNPCs(context, start, tr.Hit and tr.HitPos or finish, allowance, ignored) then
        tr = trace(context, start, finish, ignored)
        if tr.StartSolid or tr.AllSolid or isActor(tr.Entity) then return tr end
    end
    if next(context.targets) == nil then return tr end
    return trace({owner = context.owner, targets = context.targets, nearMissPass = true, padding = allowance},
        start, finish, ignored)
end

-- Melee (mwc_quick_knife's knife) traces its rays like rounds: against the shot-time player hitboxes, then with the
-- near-miss allowance on players and NPCs. One context serves all of a swing's rays. nil when the mode is off.
function MeleeContext(owner)
    if not enabled() then return nil end
    return makeContext(owner, now())
end

function TraceMelee(context, start, finish)
    return traceShot(context, start, finish, {})
end

-- Penetration

-- Where the round comes out of what it hit, if within maxDepth
local function findExit(context, tr, dir, maxDepth)
    -- a near miss touches a real body surface beside the ray: the round stops there rather than taking a made-up path
    if tr.MWCNearMiss then return end
    if tr.MWCHistoricalBox then
        -- the actor is only damaged once, so charge the whole body depth on the ray, not just an arm in front of it
        local frames = context.targets[tr.Entity]
        local far = tr.HitPos + dir * (maxDepth + 0.1)
        local exit, normal, depth = nil, nil, 0
        for _, box in ipairs(frames and frames.past.boxes or {tr.MWCHistoricalBox}) do
            if intersect(tr.HitPos - dir * 0.1, dir * (maxDepth + 0.2), box) then
                if WorldToLocal(far, angle_zero, box.pos, box.ang):WithinAABox(box.mins, box.maxs) then return end
                local out, outNormal = intersect(far, -dir * (maxDepth + 0.2), box)
                local d = out and (out - tr.HitPos):Dot(dir) or 0
                if d > depth then exit, normal, depth = out, outNormal, d end
            end
        end
        if exit and depth <= maxDepth then
            return {HitPos = exit, HitNormal = normal, MatType = tr.MatType, SurfaceProps = tr.SurfaceProps}
        end
        return
    end
    -- anything else: the world's or a live entity's far side (mwc_penetration)
    return mwc_penetration.FindExit(tr, dir, maxDepth)
end

-- Follows one round through everything it penetrates, calling visit(tr, energy) at each surface it reaches. Stops when
-- visit returns true, the round misses, or it runs out of penetrations, energy or range; returns the last trace.
local function walkRound(context, start, dir, range, pen, visit)
    local position, finish = start, start + dir * range
    local ignored, energy = {}, 1
    local max = pen and pen.max or 0
    for pass = 0, max do
        local tr = traceShot(context, position, finish, ignored)
        if not tr.Hit or tr.HitSky or tr.StartSolid or tr.AllSolid then return tr end
        local depth = pen and mwc_penetration.Depth(pen, tr) or 0
        -- find the exit before damage can break or move what was hit
        local exit = pass < max and depth > 0
            and findExit(context, tr, dir, mwc_penetration.SearchDepth(pen, depth, energy))
        if visit(tr, energy, pass) or not exit then return tr end
        -- a body's thickness runs from its own front (mwc_penetration.FindExit's MWCEntry), not a padded contact
        energy = mwc_penetration.Remaining(pen, energy, (exit.MWCEntry or tr.HitPos):Distance(exit.HitPos), depth,
            mwc_penetration.Depth(pen, exit))
        if energy <= 0 or (exit.HitPos - start):Dot(dir) >= range then return tr end
        if IsValid(tr.Entity) and not tr.HitWorld then ignored[tr.Entity] = true end
        position = exit.HitPos + dir * 0.05
    end
end

-- Impacts and damage

-- Ghosts' impact sound with Source's visuals (mwc_bullet_fx)
local function impact(tr, excludeOwner, weapon, pass)
    mwc_bullet_fx.Impact(tr, weapon, excludeOwner, pass)
end

local postFireBulletsData = {
    AmmoType = "",
    Force = 1,
    HullSize = 0,
    Num = 1,
    Tracer = 0,
    TracerName = "Tracer",
    Spread = vector_origin
}

-- Fires Source's PostEntityFireBullets hook so external tools (e.g. gmod_perfutils hitreg_debugger)
-- see Ghosts hitscan rounds the same way they see Entity:FireBullets().
local function notifyPostFireBullets(owner, weapon, bullet, tr, dir, range)
    if not tr or not IsValid(owner) then return end
    local hooks = hook.GetTable().PostEntityFireBullets
    if not hooks or next(hooks) == nil then return end
    postFireBulletsData.Attacker = owner
    postFireBulletsData.Inflictor = weapon
    postFireBulletsData.Damage = bullet and bullet.Damage and bullet.Damage[1] or 0
    postFireBulletsData.Distance = range or 56756
    postFireBulletsData.Src = tr.StartPos
    postFireBulletsData.Dir = dir
    postFireBulletsData.IgnoreEntity = owner
    postFireBulletsData.Trace = tr
    hook.Run("PostEntityFireBullets", owner, postFireBulletsData)
end

local DEBUG_MESSAGE = "mwc_hitreg_debug"
local DEBUG_DURATION = 10
local pendingDebugClaims = {}

local function debugDrawBoxes(boxes, hitIndex, baseCol, hitCol)
    if not boxes then return end
    for _, b in ipairs(boxes) do
        local col = (hitIndex ~= nil and b.index == hitIndex) and hitCol or baseCol
        debugoverlay.BoxAngles(b.pos, b.mins, b.maxs, b.ang, DEBUG_DURATION, col)
    end
end

local function debugDrawShot(context, tr, actorHit)
    if not debugHitreg:GetBool() or not tr then return end
    local col
    if SERVER then
        col = actorHit and Color(0, 170, 255, 255) or Color(120, 210, 255, 180)
    else
        col = actorHit and Color(255, 200, 0, 255) or Color(255, 230, 120, 160)
    end
    debugoverlay.Line(tr.StartPos, tr.HitPos, DEBUG_DURATION, col, true)
    debugoverlay.Box(tr.HitPos, Vector(-1.5, -1.5, -1.5), Vector(1.5, 1.5, 1.5), DEBUG_DURATION, col, true)
    if SERVER and context and context.targets then
        local hitEnt = tr.Entity
        for target, frames in pairs(context.targets) do
            if IsValid(target) and frames and frames.past then
                local isHitTarget = target == hitEnt
                if isHitTarget or frames.past.origin:DistToSqr(tr.HitPos) <= 256 * 256 then
                    debugDrawBoxes(frames.past.boxes, isHitTarget and tr.HitBox or nil,
                        Color(30, 144, 255, 30), Color(0, 255, 90, 60))
                end
            end
        end
    end
end

local function sendDebugResult(owner, command, index, pellet, accepted, reason, rewindMs, serverStart, serverHitPos)
    if not SERVER or not debugHitreg:GetBool() then return end
    if not IsValid(owner) or not owner:IsPlayer() or owner:IsBot() then return end
    if util.NetworkStringToID(DEBUG_MESSAGE) == 0 then return end
    net.Start(DEBUG_MESSAGE)
    net.WriteUInt(command or 0, 32)
    net.WriteUInt(clampIndex(index), INDEX_BITS)
    net.WriteUInt(clampIndex(pellet), INDEX_BITS)
    net.WriteBool(accepted == true)
    net.WriteString(reason or "")
    net.WriteFloat(rewindMs or 0)
    net.WriteVector(serverStart or vector_origin)
    net.WriteVector(serverHitPos or vector_origin)
    net.Send(owner)
end

if CLIENT then
    net.Receive(DEBUG_MESSAGE, function()
        local command = net.ReadUInt(32)
        local index = net.ReadUInt(INDEX_BITS)
        local pellet = net.ReadUInt(INDEX_BITS)
        local accepted = net.ReadBool()
        local reason = net.ReadString()
        local rewindMs = net.ReadFloat()
        local serverStart = net.ReadVector()
        local serverHitPos = net.ReadVector()

        local key = command .. ":" .. index .. ":" .. pellet
        local pending = pendingDebugClaims[key]
        pendingDebugClaims[key] = nil

        if not debugHitreg:GetBool() then return end

        local clientHitPos = pending and pending.hitPos or serverHitPos
        if not accepted then
            local errCol = Color(255, 0, 80, 255)
            local srvCol = Color(255, 0, 255, 255)
            debugoverlay.Cross(clientHitPos, 6, DEBUG_DURATION, errCol, true)
            debugoverlay.Box(clientHitPos, Vector(-2.5, -2.5, -2.5), Vector(2.5, 2.5, 2.5), DEBUG_DURATION, errCol, true)
            debugoverlay.Text(clientHitPos + Vector(0, 0, 8), "UNACKED: " .. reason, DEBUG_DURATION)
            if serverStart ~= vector_origin or serverHitPos ~= vector_origin then
                debugoverlay.Line(serverStart, serverHitPos, DEBUG_DURATION, srvCol, true)
                debugoverlay.Box(serverHitPos, Vector(-1.5, -1.5, -1.5), Vector(1.5, 1.5, 1.5), DEBUG_DURATION, srvCol, true)
                debugoverlay.Line(clientHitPos, serverHitPos, DEBUG_DURATION, Color(255, 255, 255, 255), true)
            end
            local gap = clientHitPos:Distance(serverHitPos)
            MsgC(Color(255, 80, 100), string.format(
                "[MWC Hitreg UNACKED] reason=%s | rewind=%.1fms | gap=%.2fu | client=(%.1f, %.1f, %.1f) | server=(%.1f, %.1f, %.1f)\n",
                reason, rewindMs, gap, clientHitPos.x, clientHitPos.y, clientHitPos.z,
                serverHitPos.x, serverHitPos.y, serverHitPos.z))
        else
            local okCol = Color(0, 255, 100, 255)
            debugoverlay.Cross(serverHitPos, 4, DEBUG_DURATION, okCol, true)
            debugoverlay.Text(serverHitPos + Vector(0, 0, 6), reason, DEBUG_DURATION)
            MsgC(Color(80, 255, 120), string.format(
                "[MWC Hitreg ACK] %s | rewind=%.1fms\n", reason, rewindMs))
        end
    end)
end

-- Server only. The weapon's bullet callback scales the damage; MWCGhosts tells it the round was traced here.
-- travelled: the round's path before start (a ricochet's earlier legs), which its damage range counts
local function applyDamage(weapon, owner, tr, dir, start, energy, travelled)
    tr.MWCGhosts = true
    tr.MWCGhostsEnergy = energy
    tr.MWCGhostsDistance = (travelled or 0) + start:Distance(tr.HitPos)
    local damage = DamageInfo()
    damage:SetAttacker(owner)
    damage:SetInflictor(weapon)
    damage:SetDamageType(DMG_BULLET)
    damage:SetDamage(getProfile(weapon).Damage[1])
    damage:SetDamagePosition(tr.HitPos)
    damage:SetReportedPosition(start)
    weapon:BulletCallback(owner, tr, damage)
    if IsValid(tr.Entity) and not DeliverStrider(tr.Entity, damage) then
        tr.Entity:DispatchTraceAttack(damage, tr, dir)
    end
end

-- Client hit reports
--
-- A report is a hint, never permission to apply damage. It only supplies the shooter's displayed aim offset and a
-- target. The server matches it to a shot it fired itself, then repeats that shot's ray, spread and penetration
-- against the shot-time hitboxes; positions, hit groups, damage, timestamps and spread from the client are never used.

local CLAIM_MESSAGE = "mwc_hitreg_claim"
local CLAIM_TTL, CLAIM_CAPACITY, CLAIM_RATE = 1.0, 128, 256
-- how far (degrees) the displayed aim may sit from the server's: breathing sway and ADS bob scaled by the weapon's
-- own settings, plus the sight kick (mwc_scopes caps it at 5 degrees, applied from 0.9 ADS)
local MAX_AIM_OFFSET, SIGHT_KICK_MAX, SIGHT_KICK_ADS = 12, 5, 0.9
-- the weapon stats a shot's damage depends on: a report for a shot fired before an attachment swap is void
local PROFILE_FIELDS = {"NumBullets", "EffectiveRange", "DropOffStartRange", "HeadshotMultiplier", "TorsoMultiplier",
    "LimbMultiplier", "PhysicsMultiplier"}

local claims = weakTable()

local function finite(n) return isnumber(n) and n == n and math.abs(n) < math.huge end

local function commandNumber(owner)
    local cmd = owner:GetCurrentCommand()
    return cmd and cmd:CommandNumber() or 0
end

local function claimKey(weapon, command, index, pellet)
    return weapon:EntIndex() .. ":" .. command .. ":" .. index .. ":" .. pellet
end

local function profileKey(weapon, bullet)
    local values = {tostring(bullet.Damage[1]), tostring(bullet.Damage[2])}
    for _, field in ipairs(PROFILE_FIELDS) do values[#values + 1] = tostring(bullet[field]) end
    values[#values + 1] = tostring(weapon.InAsltFire and weapon:InAsltFire() or false)
    return table.concat(values, ":")
end

local function aimOffsetLimit(weapon)
    local zoom = weapon.Zoom or {}
    local aim = clamp(weapon:GetAimDelta(), 0, 1)
    local sway = math.abs(zoom.IdleSway or 0) * 2.5 + math.abs(zoom.AdsViewBobMult or 0.5) * 8
    return math.min(MAX_AIM_OFFSET, sway * aim + (aim >= SIGHT_KICK_ADS and SIGHT_KICK_MAX or 0) + 0.05)
end

-- the player's waiting shots and reports, with the expired ones dropped
local function claimState(owner, time)
    local state = claims[owner]
    if not state then
        state = {entries = {}, count = 0, tokens = CLAIM_RATE, refill = time}
        claims[owner] = state
    end
    for id, entry in pairs(state.entries) do
        if time - entry.time > CLAIM_TTL or time < entry.time then
            state.entries[id] = nil
            state.count = state.count - 1
        end
    end
    return state
end

local function addEntry(state, id, entry)
    if state.count >= CLAIM_CAPACITY then
        local oldest, oldestTime
        for key, value in pairs(state.entries) do
            if not oldestTime or value.time < oldestTime then oldest, oldestTime = key, value.time end
        end
        state.entries[oldest] = nil
        state.count = state.count - 1
    end
    state.entries[id] = entry
    state.count = state.count + 1
end

-- The reported hit along the reported aim, or nil plus whether another actor was in the way and the last trace endpos
local function traceClaim(context, record, target, dir)
    local hit, hitEnergy, lastHitPos
    local last = walkRound(context, record.start, dir, record.range, record.pen, function(tr, energy)
        lastHitPos = tr.HitPos
        if isActor(tr.Entity) then
            hit, hitEnergy = tr, energy
            return true
        end
    end)
    if not lastHitPos and last then lastHitPos = last.HitPos end
    if not hit then return nil, false, lastHitPos end
    if hit.Entity ~= target then return nil, true, hit.HitPos end
    return {trace = hit, dir = dir, energy = hitEnergy}, false, hit.HitPos
end

local function validateClaim(record, claim)
    local target = claim.target
    if not isTarget(target) then return nil, "target_invalid", record.serverHitPos end
    local time = serverTime()
    local rewind = record.context.rewind or 0
    local context = {owner = record.owner, time = time, rewind = rewind, targets = {},
        allowance = math.min(record.context.allowance, nearMiss:GetFloat())}
    for p, frames in pairs(record.context.targets) do
        if isTarget(p) then
            context.targets[p] = {past = frames.past, current = frames.current}
        end
    end
    if not context.targets[target] then
        local current = capture(target, time)
        if not current then return nil, "no_hitbox_capture", record.serverHitPos end
        local past = rewind > 0 and sample(histories[target], record.time - rewind, current) or boxed(current)
        context.targets[target] = {past = past, current = current}
    end
    local dir = spreadDirection(record.base + Angle(claim.p, claim.y, record.offset.r), record.cone, record.seed)
    local result, blocked, lastPos = traceClaim(context, record, target, dir)
    if result then return result, "ACK_CLAIM", result.trace.HitPos end
    if blocked then return nil, "blocked_by_other_actor", lastPos end

    -- Check +/- 1 tick neighbor poses in rewind history to absorb network jitter on high-ping shots.
    local recs = histories[target]
    if recs and rewind > 0 then
        local tick = engine.TickInterval()
        local baseFrames = context.targets[target]
        local shotTime = record.time - rewind
        for _, dt in ipairs({-tick, tick, -tick * 2, tick * 2}) do
            local alt = sample(recs, shotTime + dt, baseFrames.current)
            if alt then
                context.targets[target] = {past = alt, current = baseFrames.current}
                result, blocked, lastPos = traceClaim(context, record, target, dir)
                if result then return result, "ACK_CLAIM_JITTER", result.trace.HitPos end
                if blocked then return nil, "blocked_by_other_actor", lastPos end
            end
        end
        context.targets[target] = baseFrames
    end

    local padding = bodyTolerance:GetFloat()
    if padding > 0 then
        context.paddedTarget, context.padding = target, padding
        result, blocked, lastPos = traceClaim(context, record, target, dir)
        if result then return result, "ACK_CLAIM_TOLERANCE", result.trace.HitPos end
        if blocked then return nil, "blocked_by_other_actor", lastPos end
    end

    if debugHitreg:GetBool() then
        local targetFrames = context.targets[target]
        if targetFrames and targetFrames.past then
            debugDrawBoxes(targetFrames.past.boxes, nil, Color(255, 30, 30, 45), Color(255, 30, 30, 45))
        end
        if lastPos then
            debugoverlay.Line(record.start, lastPos, DEBUG_DURATION, Color(255, 0, 255, 255), true)
        end
    end
    return nil, "missed_rewound_hitboxes", lastPos or record.serverHitPos
end

-- Runs once both halves (the server's shot and the client's report) have arrived
local function resolve(entry)
    local record, claim = entry.record, entry.claim
    if not record or not claim or entry.resolved then return end
    -- spend the report before any damage callback can come back in here
    entry.resolved = true
    local weapon, owner = record.weapon, record.owner
    local rewindMs = (record.context and record.context.rewind or 0) * 1000
    -- the server's own trace already hit an actor, or damaged a breakable that changed the path
    if record.actorHit then
        sendDebugResult(owner, claim.command, claim.index, claim.pellet, true, "ACK_DIRECT", rewindMs,
            record.start, record.serverHitPos)
        return
    end
    if record.damagedProp then
        sendDebugResult(owner, claim.command, claim.index, claim.pellet, false, "damaged_prop", rewindMs,
            record.start, record.serverHitPos)
        return
    end
    if not enabled() or not IsValid(weapon) or not IsValid(owner) or not owner:Alive()
        or weapon:GetOwner() ~= owner or owner:GetActiveWeapon() ~= weapon or getProfile(weapon) ~= record.bullet
        or profileKey(weapon, record.bullet) ~= record.profileKey then
        sendDebugResult(owner, claim.command, claim.index, claim.pellet, false, "weapon_or_state_changed", rewindMs,
            record.start, record.serverHitPos)
        return
    end
    local time = serverTime()
    if time - record.time > CLAIM_TTL or time < record.time then
        sendDebugResult(owner, claim.command, claim.index, claim.pellet, false, "claim_expired", rewindMs,
            record.start, record.serverHitPos)
        return
    end
    if math.abs(claim.p) > record.aimLimit or math.abs(claim.y) > record.aimLimit then
        sendDebugResult(owner, claim.command, claim.index, claim.pellet, false, "aim_offset_limit", rewindMs,
            record.start, record.serverHitPos)
        return
    end
    local result, reason, serverPos = validateClaim(record, claim)
    if not result then
        sendDebugResult(owner, claim.command, claim.index, claim.pellet, false, reason or "rejected", rewindMs,
            record.start, serverPos or record.serverHitPos)
        return
    end
    record.actorHit = true
    applyDamage(weapon, owner, result.trace, result.dir, record.start, result.energy)
    notifyPostFireBullets(owner, weapon, record.bullet, result.trace, result.dir, record.range)
    sendDebugResult(owner, claim.command, claim.index, claim.pellet, true, reason or "ACK_CLAIM", rewindMs,
        record.start, result.trace.HitPos)
    -- server-confirmed actor impacts go to everyone, the shooter included
    impact(result.trace, nil, weapon)
end

-- Keeps the server's shot briefly so the shooter's report can be checked against it
local function rememberShot(record, index, pellet)
    local command = commandNumber(record.owner)
    if command <= 0 or pellet > MAX_INDEX then return end
    local time = serverTime()
    local state = claimState(record.owner, time)
    local id = claimKey(record.weapon, command, clampIndex(index), pellet)
    local entry = state.entries[id]
    -- the same command simulated again
    if entry and entry.record then return end
    record.aimLimit = aimOffsetLimit(record.weapon)
    record.profileKey = profileKey(record.weapon, record.bullet)
    if entry then
        entry.record = record
    else
        entry = {record = record, time = time}
        addEntry(state, id, entry)
    end
    resolve(entry)
end

local function reportClaim(weapon, index, pellet, target, offset, hitPos)
    if pellet > MAX_INDEX or util.NetworkStringToID(CLAIM_MESSAGE) == 0 then return end
    local command = commandNumber(weapon:GetOwner())
    if command <= 0 then return end
    local clampedIdx = clampIndex(index)
    if debugHitreg:GetBool() and hitPos then
        local rt = RealTime()
        for k, v in pairs(pendingDebugClaims) do
            if rt - v.time > 5 then pendingDebugClaims[k] = nil end
        end
        pendingDebugClaims[command .. ":" .. clampedIdx .. ":" .. pellet] = {hitPos = hitPos, time = rt}
    end
    -- reliable; the server's own damage never waits for it
    net.Start(CLAIM_MESSAGE)
    net.WriteEntity(weapon)
    net.WriteUInt(command, 32)
    net.WriteUInt(clampedIdx, INDEX_BITS)
    net.WriteUInt(pellet, INDEX_BITS)
    net.WriteEntity(target)
    net.WriteFloat(offset.p)
    net.WriteFloat(offset.y)
    net.SendToServer()
end

if SERVER then
    util.AddNetworkString(CLAIM_MESSAGE)
    util.AddNetworkString(DEBUG_MESSAGE)
    net.Receive(CLAIM_MESSAGE, function(_, owner)
        local weapon = net.ReadEntity()
        local command, index, pellet = net.ReadUInt(32), net.ReadUInt(INDEX_BITS), net.ReadUInt(INDEX_BITS)
        local target = net.ReadEntity()
        local p, y = net.ReadFloat(), net.ReadFloat()
        if not owner:Alive() or not IsValid(weapon) or weapon:GetOwner() ~= owner
            or owner:GetActiveWeapon() ~= weapon or not weapon.HasFlag or not CanUse(weapon)
            or not isTarget(target) or target == owner or command <= 0
            or index < 1 or index > MAX_INDEX or pellet < 1 or pellet > MAX_INDEX
            or not finite(p) or not finite(y) or math.abs(p) > MAX_AIM_OFFSET or math.abs(y) > MAX_AIM_OFFSET then
            local reason = not isTarget(target) and "target_dead_or_invalid"
                or (math.abs(p) > MAX_AIM_OFFSET or math.abs(y) > MAX_AIM_OFFSET) and "aim_offset_max"
                or "claim_header_rejected"
            sendDebugResult(owner, command, index, pellet, false, reason, 0, owner:GetShootPos(), owner:GetShootPos())
            return
        end

        local time = serverTime()
        local state = claimState(owner, time)
        state.tokens = math.min(CLAIM_RATE, state.tokens + math.max(time - state.refill, 0) * CLAIM_RATE)
        state.refill = time
        if state.tokens < 1 then
            sendDebugResult(owner, command, index, pellet, false, "rate_limited", 0, owner:GetShootPos(), owner:GetShootPos())
            return
        end
        state.tokens = state.tokens - 1

        local id = claimKey(weapon, command, index, pellet)
        local entry = state.entries[id]
        if entry and (entry.resolved or entry.claim) then return end
        local claim = {target = target, p = p, y = y, command = command, index = index, pellet = pellet}
        if entry then
            entry.claim = claim
        else
            -- the report can beat the shot's input command here: it waits (firing nothing itself) for the shot or
            -- expires
            entry = {claim = claim, time = time}
            addEntry(state, id, entry)
        end
        resolve(entry)
    end)

    local function clearPlayer(p) histories[p], claims[p] = nil, nil end
    local function clearAll() histories, claims = weakTable(), weakTable() end
    for _, name in ipairs({"PlayerSpawn", "PlayerDeath", "PlayerDisconnected"}) do
        hook.Add(name, "MWC_GhostsHitreg", clearPlayer)
    end
    hook.Add("PostCleanupMap", "MWC_GhostsHitreg", clearAll)
    cvars.AddChangeCallback("mwc_sv_hitreg", clearAll, "MWC_GhostsHitreg")
end

-- Firing

-- Fires the weapon's rounds as Ghosts hitscan; false means mg_base's own ballistics should fire instead
-- a ricochet leaves the round's last surface just this far out
local RICOCHET_LIFT = 0.5

-- a round can ricochet off where it stopped: the world or a prop, not a character, the sky or the inside of a solid
local function canRicochet(tr)
    return tr.Hit and not tr.HitSky and not tr.HitNoDraw and not tr.StartSolid and not isActor(tr.Entity)
end

function Fire(weapon, hitpos, shotIndex)
    local bullet, projectile = getProfile(weapon)
    if not enabled() or not bullet then return false end
    local owner = weapon:GetOwner()
    if not IsValid(owner) then return true end
    -- the shooter's client plays the impacts at once and only once; singleplayer has no client fire task, so its
    -- server plays them
    if CLIENT and (game.SinglePlayer() or not IsFirstTimePredicted() or owner ~= LocalPlayer()) then return true end
    perfState.cvRange = perfState.cvRange or GetConVar("mwc_sv_range")
    local range = weapon.GetBulletMaxRange and weapon:GetBulletMaxRange(bullet)
        or (weapon:MetersToHU(bullet.Range) * (perfState.cvRange and perfState.cvRange:GetFloat() or 1))
    if range <= 0 then return true end

    local time = now()
    local context = makeContext(owner, time)
    -- the shooter has already drawn its own world impacts
    local excludeOwner = SERVER and not game.SinglePlayer() and owner:IsPlayer() and not owner:IsBot() and owner or nil
    local start = owner:GetShootPos()
    local base = weapon:GetFireEyeAngles() + weapon:GetFireViewPunchAngles()
    if not isvector(hitpos) and weapon.ApplyThirdPersonAim then
        base = weapon:ApplyThirdPersonAim(start, base)
    end
    local offset = weapon:GetBreathingSwayAngle() + mwc_scopes.SightKick(weapon)
    local angles, cone = base + offset, weapon:GetEffectiveCone()
    if isvector(hitpos) then
        angles, cone = (hitpos - start):Angle(), 0
    end
    -- nil: rounds that don't penetrate
    local pen = mwc_penetration.Profile(weapon)
    local seed = shotSeed(weapon, shotIndex)

    local numPellets = math.max(1, bullet.NumBullets)
    local tracerHits = bullet.Tracer and {} or nil
    mwc_bullet_fx.BeginBatch()

    for pellet = 1, numPellets do
        local pelletSeed = seed
        local dir
        dir, seed = spreadDirection(angles, cone, seed)
        local actorHit, damagedProp, claimed, claimedPos, visited = false, false, nil, nil, false
        -- the round's current leg, and the path before it: a ricochet starts a new leg
        local legStart, legDir, travelled = start, dir, 0
        local function visit(tr, energy, pass)
            visited = true
            local actor = isActor(tr.Entity)
            -- prediction traces the same round, but only the server damages anything
            if SERVER then
                actorHit = actorHit or actor
                damagedProp = damagedProp or IsValid(tr.Entity) and not tr.HitWorld and not actor
                    and tr.Entity:Health() > 0
                applyDamage(weapon, owner, tr, legDir, legStart, energy, travelled)
            elseif not claimed and isTarget(tr.Entity) then
                claimed = tr.Entity
                claimedPos = tr.HitPos
            end
            notifyPostFireBullets(owner, weapon, bullet, tr, legDir, range)
            debugDrawShot(context, tr, actor)
            -- world impacts show at once, blood only from the server: a predicted miss can't fake a hit
            if SERVER or not actor then impact(tr, not actor and excludeOwner or nil, weapon, pass) end
        end
        local last = walkRound(context, start, dir, range, pen, visit)
        if not visited and last then
            notifyPostFireBullets(owner, weapon, bullet, last, legDir, range)
            debugDrawShot(context, last, false)
        end
        if SERVER then mwc_bullet_fx.Whizby(owner, start, last.HitPos, weapon) end
        local firstHit = last.HitPos
        -- Infinite Warfare's ricochet rounds (SWEP:IWRicochet's rule): off the world or a prop, mirrored about the
        -- surface, on with the range left, Bullet.IWRicochet.Max times
        local bounces = bullet.IWRicochet and bullet.IWRicochet.Max or 0
        while bounces > 0 and canRicochet(last) do
            travelled = travelled + last.HitPos:Distance(legStart)
            local remaining = range - travelled
            if remaining <= RICOCHET_LIFT then break end
            local normal = last.HitNormal
            legDir = legDir - normal * (2 * legDir:Dot(normal))
            legStart = last.HitPos + normal * RICOCHET_LIFT
            if SERVER then mwc_bullet_fx.PlayAt("MWC_IW7.EnergyImpact.ricochet", last.HitPos) end
            visited = false
            last = walkRound(context, legStart, legDir, remaining, pen, visit)
            if not visited and last then
                notifyPostFireBullets(owner, weapon, bullet, last, legDir, remaining)
                debugDrawShot(context, last, false)
            end
            if SERVER then mwc_bullet_fx.Whizby(owner, legStart, last.HitPos, weapon) end
            if bullet.Tracer then mwc_iw7vfx.TracerSegment(weapon, legStart, last.HitPos, excludeOwner) end
            bounces = bounces - 1
        end
        if not isvector(hitpos) then
            if CLIENT and claimed then
                reportClaim(weapon, shotIndex, pellet, claimed, offset, claimedPos)
            elseif excludeOwner then
                rememberShot({weapon = weapon, owner = owner, bullet = bullet, context = context, base = base,
                    offset = offset, start = start, cone = cone, seed = pelletSeed, range = range, pen = pen,
                    time = time, actorHit = actorHit, damagedProp = damagedProp, serverHitPos = firstHit},
                    shotIndex, pellet)
            end
        end
        if tracerHits then tracerHits[#tracerHits + 1] = firstHit end
    end

    mwc_bullet_fx.FlushBatch()
    if tracerHits and #tracerHits > 0 then
        if weapon.FireTracers then
            weapon:FireTracers(tracerHits, true, excludeOwner ~= nil)
        else
            for i = 1, #tracerHits do
                weapon:FireTracer(tracerHits[i], true, excludeOwner ~= nil)
            end
        end
    end
    return true
end

-- Traces a single flight segment of a physical projectile (e.g. APS underwater dart) using Ghosts'
-- rewound hitboxes, near-miss allowance, penetration, and Ghosts damage/location/strider delivery.
-- Returns hit (bool), lastTrace (table), remainingEnergy (number).
function TraceProjectileStep(weapon, owner, startPos, endPos, travelled, energy)
    if not SERVER then return false, nil, energy or 1 end
    if not IsValid(weapon) or not IsValid(owner) then return false, nil, energy or 1 end
    local bullet = getProfile(weapon)
    if not bullet then return false, nil, energy or 1 end
    local delta = endPos - startPos
    local dist = delta:Length()
    if dist <= 0.001 then return false, nil, energy or 1 end
    local dir = delta / dist

    local context = makeContext(owner, serverTime())
    local pen = mwc_penetration.Profile(weapon)
    local currentEnergy = energy or 1
    local hitAny = false
    local visited = false
    local function visit(tr, segEnergy)
        visited = true
        hitAny = true
        currentEnergy = segEnergy
        applyDamage(weapon, owner, tr, dir, startPos, segEnergy, travelled or 0)
        notifyPostFireBullets(owner, weapon, bullet, tr, dir, dist)
        debugDrawShot(context, tr, isActor(tr.Entity))
        impact(tr, nil, weapon)
    end
    local last = walkRound(context, startPos, dir, dist, pen, visit)
    if not visited and last then
        notifyPostFireBullets(owner, weapon, bullet, last, dir, dist)
        debugDrawShot(context, last, false)
    end
    mwc_bullet_fx.Whizby(owner, startPos, last and last.HitPos or endPos, weapon)
    return hitAny, last, currentEnergy
end

-- Settings

local SETTINGS_MESSAGE = "mwc_hitreg_settings"

if SERVER then
    util.AddNetworkString(SETTINGS_MESSAGE)
    net.Receive(SETTINGS_MESSAGE, function(_, ply)
        if not ply:IsAdmin() then return end
        local isRewind, value = net.ReadBool(), net.ReadUInt(10)
        if isRewind then maxRewind:SetInt(clamp(value, 0, MAX_REWIND_MS)) else mode:SetInt(clamp(value, 0, 1)) end
    end)
    return
end

-- the slider sends once it settles, not on every step of a drag
local SLIDER_SETTLE = 0.15

local function sendSetting(isRewind, value)
    net.Start(SETTINGS_MESSAGE)
    net.WriteBool(isRewind)
    net.WriteUInt(clamp(math.Round(value), 0, MAX_REWIND_MS), 10)
    net.SendToServer()
end

-- Adds the ballistics choice and the rewind slider to mg_base's server settings
function BuildMenu(panel)
    local choice = panel:ComboBox("Hit Registration")
    choice:AddChoice("Modern CoD", 0, not mode:GetBool())
    choice:AddChoice("CoD Ghosts", 1, mode:GetBool())
    function choice:OnSelect(_, _, value) sendSetting(false, value) end
    panel:ControlHelp("Modern CoD uses projectiles. CoD Ghosts uses instant hitscan.")

    local slider = vgui.Create("DNumSlider", panel)
    slider:SetText("Ghosts Max Rewind (ms)")
    slider:SetMinMax(0, MAX_REWIND_MS)
    slider:SetDecimals(0)
    slider:SetValue(maxRewind:GetFloat())
    panel:AddItem(slider)
    function slider:OnValueChanged(value)
        self.PendingRewind = math.Round(value)
        self.SendAt = RealTime() + SLIDER_SETTLE
    end
    local baseThink = slider.Think
    function slider:Think()
        if baseThink then baseThink(self) end
        if self.SendAt and RealTime() >= self.SendAt then
            self.SendAt = nil
            sendSetting(true, self.PendingRewind)
        end
    end
    panel:ControlHelp("Maximum lag compensation rewind in milliseconds. Zero disables rewind.")
end
