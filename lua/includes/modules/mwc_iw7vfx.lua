-- Call of Duty: Infinite Warfare particle effects, replayed from the game's own ParticleSystemDefs: read out of its
-- fastfiles (CoDTools/mwc_iw7_emc_20261010/vfx: export_vfx.py, build_vfx.py) into data_static/mwc_iw7vfx/vfx.json,
-- with the game's textures in materials/mwc/iw7vfx. The EMC's muzzle flashes and IW7's small-energy impacts and exits
-- for every surface, the burn marks included.
--
-- IW7 semantics kept, per emitter: a burst of n particles (or, with an emitter life, bursts at the spawn rate across
-- it), each delayed and living a random time in its range. Particles start from the emitter's spawn shape (box,
-- cylinder about Z, sphere, ellipsoid) in effect space: X forward, Y left, Z up, where an impact's Z is the surface
-- normal and a muzzle's X its barrel. Attributes give the starting size, colour and velocity (a random point between
-- their min and max); graphs then run over the particle's life: colour (RGBA), intensity, size (XYZ) and velocity
-- (XYZ) as two curve sets lerped by a per-particle random (or the first alone), rotation, plus colour and size lerps.
-- The update modules set what they drive, as their data shows (the attributes then hold the editor's default size
-- of 10, or the graph's own scale): sizes are XYZ (a tail's X its width, Y its length), colour RGBA, and a velocity
-- graph replaces the starting velocity. Gravity is a fraction of 800 u/s^2 and
-- forces are accelerations, both world-down. Velocities are in the effect's frame (local), the world's, or one
-- turned to point X away from the effect origin (relative); the "bolted" kinds follow the effect (a muzzle flash
-- stays on the gun), the rest stay where they spawned. Atlases play at their rate (0: over the particle's life) for
-- their loop count (-1: a random still frame, or forever when they have a rate); textures mirror per their mode.
-- Runners start one of their systems; decals are a Source decal for the lit surface marks and a fading quad on the
-- surface for the additive energy glow (IW7's burn: the glowing hole cools in under a second, the scorch stays), which
-- fades in and out over the decal's own fade times.
--
-- HDR: IW7 lights these in linear HDR (intensity graphs of 25-150, material tints of 2.5-1000) and tonemaps. Here a
-- particle's colour is also multiplied by its material's tint (IW7's colorTint), and an unlit (emissive) material's
-- by EXPOSURE, IW7's look fitted to a capture. Additive textures are linear and their light adds in the gamma-space
-- frame buffer, which over mid-tone scenes lands close to IW7's linear sum; an additive quad draws up to
-- mwc_iw7vfx_hdr extra passes while its colour exceeds 1, so hot cores burn out to white as the game's do. A blended
-- quad's colour is a display value: its HDR scale (intensity, tint, exposure) is gamma-encoded.
--
-- Tracers are IW7 TracerDefs: a beam of beamLength whose head flies at its speed from the muzzle to the hit, coloured
-- along its length by the def's five colour stops (RGB and an intensity), drawn every drawInterval rounds.
--
-- Per weapon: SWEP.IW7MuzzleFX = {View = system, Ads = system, World = system, ViewAttachment = "muzzle",
-- WorldAttachment = "muzzle", Scale = 1}; SWEP.IW7Tracer = TracerDef name (mg_base's tracer path); impacts go
-- through PlayImpact (mwc_bullet_fx's energy family).
AddCSLuaFile()
require("mwc_infmap")
require("mwc_utils")
module("mwc_iw7vfx", package.seeall)

local NET_FLASH = "mwc_iw7vfx_flash"
local NET_TRACER = "mwc_iw7vfx_tracer"

if SERVER then
    util.AddNetworkString(NET_FLASH)
    util.AddNetworkString(NET_TRACER)
end

-- One leg of a round's path that the weapon's muzzle tracer doesn't cover (a ricochet's), as its IW7Tracer, on both
-- realms: a client draws it, the server sends it to everyone but excludeOwner (the shooter drawing its own), each
-- getting the points in its own frame (mwc_infmap)
function TracerSegment(weapon, start, finish, excludeOwner)
    local name = weapon.IW7Tracer
    if not name then return end
    if CLIENT then
        Tracer(name, start, finish)
        return
    end
    for _, ply in player.Iterator() do
        if ply ~= excludeOwner then
            local a, b = mwc_infmap.ClientPosition(start, ply), mwc_infmap.ClientPosition(finish, ply)
            if a and b then
                net.Start(NET_TRACER, true)
                net.WriteString(name)
                net.WriteVector(a)
                net.WriteVector(b)
                net.Send(ply)
            end
        end
    end
end

-- SWEP:DoParticle(name, att) for a weapon with IW7MuzzleFX, on both realms: the shooting client plays its own
-- (predicted) flash and the server tells everyone else (in singleplayer the owner too: its client runs no events).
-- left: an akimbo weapon's left gun (IW7MuzzleFX.ViewAttachmentLeft / WorldAttachmentLeft)
function WeaponParticle(weapon, name, left)
    if name ~= "MuzzleFlash" or not weapon.IW7MuzzleFX or weapon.IW7HideMuzzleFlash then return end
    if SERVER then
        if weapon.m_MPShotBatch ~= nil and not game.SinglePlayer() then
            weapon.m_MPShotBatch.flashKind = 2
            weapon.m_MPShotBatch.flashLeft = (left == true)
            return
        end
        local filter = RecipientFilter()
        filter:AddPVS(weapon:GetPos())
        local owner = weapon:GetOwner()
        if not game.SinglePlayer() and IsValid(owner) and owner:IsPlayer() then filter:RemovePlayer(owner) end
        if filter:GetCount() > 0 then
            net.Start(NET_FLASH, true)
            net.WriteEntity(weapon)
            net.WriteBool(left == true)
            net.Send(filter)
        end
        return
    end
    if game.SinglePlayer() or not IsFirstTimePredicted() then return end
    PlayWeaponFlash(weapon, left)
end

if SERVER then return end

-- Cost controls. Each emitter spawns at most its countMax particles, as IW7's do. Past SOFT_PARTICLES live
-- particles (hits stacking up), and past LOD_DISTANCE, a new effect's sprite emitters spawn proportionally fewer; its
-- marks, lights and runners stay whole. Source re-lights the world under every dynamic light, so at most MAX_LIGHTS
-- effect lights burn at once, the newest taking over from the oldest. Every quad costs the same Lua->C calls however
-- small it draws, so world quads under MIN_PIXELS on screen aren't drawn (most of a flesh hit's droplets at 700
-- units). The data and textures load when an IW7 weapon is created (Preload), WARM_PER_FRAME materials a frame, not
-- on the first shot or the first hit on each surface.
local CFG = {
    DATA = "data_static/mwc_iw7vfx/vfx.json",
    GRAVITY = 800,
    MAX_PARTICLES = 900,
    SOFT_PARTICLES = 300,
    MIN_LOD = 0.2,
    LOD_DISTANCE = 1024,
    FAR_LOD = 0.35,
    ALPHA_CULL = 0.004,
    LIGHT_BASE = 0x6E77,
    LIGHT_SLOTS = 8,
    MAX_LIGHTS = 4,
    LIGHT_RANGE = 2048,
    REFRACT_RANGE = 768,
    -- a glow decal sits this far off its surface
    GLOW_LIFT = 0.15,
    -- IW7's exposure on unlit materials' HDR light, fitted to an IW7 capture of the energy burn (a white-hot core in
    -- a blue halo, cooling to blue) with the linear textures build_vfx.py stores
    EXPOSURE = 1 / 12,
    -- display values from linear ones
    GAMMA = 1 / 2.2,
    -- Source decal materials are 256 px with $decalscale 0.25: 64 units at scale 1
    DECAL_UNITS = 64,
    MAX_HDR_PASSES = 4,
    MIN_PIXELS = 1,
    WARM_PER_FRAME = 8
}

-- passes drawn into these targets get no effects (water reflection and refraction)
local SKIPPED_TARGETS = {_rt_waterreflection = true, _rt_waterrefraction = true}
local DEPTH_TARGET = "_rt_resolvedfullframedepth"
local IW7_LIGHT_INTERVAL = 1 / 60
local nextIW7LightUpdate = 0

-- emitter element kinds
local EL_BILLBOARD, EL_ORIENTED, EL_TAIL, EL_LIGHT, EL_RUNNER, EL_DECAL = "B", "O", "T", "L", "R", "D"
-- velocity frames (INIT_RELATIVE_VELOCITY): local, world, relative to the effect origin; +3 = bolted to the effect
local VEL_WORLD, VEL_RELATIVE = 1, 2
local KIND_BLEND, KIND_ADD, KIND_REFRACT = 0, 1, 2
-- spawn shape axis flags
local AXIS_POS_X, AXIS_NEG_X, AXIS_POS_Y, AXIS_NEG_Y, AXIS_POS_Z, AXIS_NEG_Z = 1, 2, 4, 8, 16, 32
-- mirror modes
local MIRROR_ALWAYS, MIRROR_RANDOM = 1, 2

local cvEnable = CreateClientConVar("mwc_iw7vfx", "1", true, false, "Draw the Infinite Warfare particle effects")
local cvLights = CreateClientConVar("mwc_iw7vfx_lights", "1", true, false, "Infinite Warfare effects light the scene")
local cvLightRadius = CreateClientConVar("mwc_iw7vfx_light_radius", "256", true, false,
    "Largest Infinite Warfare effect light radius")
local cvRange = CreateClientConVar("mwc_iw7vfx_range", "4096", true, false,
    "Infinite Warfare effects further than this don't spawn")
local cvDecals = CreateClientConVar("mwc_iw7vfx_decals", "1", true, false, "Infinite Warfare impact marks and burns")
local cvDistortion = CreateClientConVar("mwc_iw7vfx_distortion", "1", true, false,
    "Draw the Infinite Warfare heat distortion")
local cvHdr = CreateClientConVar("mwc_iw7vfx_hdr", "1", true, false,
    "Extra additive passes for overbright Infinite Warfare effects (0-4)")

local floor, min, max, sqrt, random, abs = math.floor, math.min, math.max, math.sqrt, math.random, math.abs
local cos, sin, tan, rad, pi = math.cos, math.sin, math.tan, math.rad, math.pi
local band = bit.band

local defs
local view, world = {}, {}          -- live particles by draw pass
-- An emitter's run in one effect instance ("job"): {inst, e, spawned, cap, lod}
local pending = {}                  -- delayed spawns {time, job}
local bursts = {}                   -- emitters with a life: {time, interval, finish, job}
local lightOrder = {}               -- the sources with a light, oldest first
local tracers = {}                  -- live tracers {def, start, dir, length, born}
local tracerCount = setmetatable({}, {__mode = "k"}) -- weapon -> rounds since its last drawn tracer
local lights = {}                   -- source -> live light particle
local lightSlot = setmetatable({}, {__mode = "k"})
local nextLightSlot = 0
local count = 0
local passStamp = 0
-- materials by draw order: additive quads group by these ids
local materialIds, materialCount = {}, 0
-- one IMaterial per path, and the ones not yet bound once
local materialCache, warmQueue = {}, {}
local refractFrame = -1
local vmFov, vmOx, vmOy, vmOz, vmFx, vmFy, vmFz = 64, 0, 0, 0, 1, 0, 0

local function rnd(r) return r[1] + random() * (r[2] - r[1]) end

-- Data

local function curveAt(c, u)
    -- c = {scale, t0, v0, t1, v1, ...}
    local n = #c
    if n < 3 then return 0 end
    if u <= c[2] or n == 3 then return c[3] * c[1] end
    for i = 4, n - 1, 2 do
        local t1 = c[i]
        if u <= t1 then
            local t0, v0 = c[i - 2], c[i - 1]
            local span = t1 - t0
            local k = span > 1e-6 and (u - t0) / span or 1
            return (v0 + (c[i + 1] - v0) * k) * c[1]
        end
    end
    return c[n] * c[1]
end

-- a graph's value for component `axis` of `per` per set, lerped between its two sets by r
local function graphAt(g, per, axis, u, r)
    local a = curveAt(g.c[axis], u)
    if g.r == 0 or not g.c[axis + per] then return a end
    return a + (curveAt(g.c[axis + per], u) - a) * r
end

local function materialId(mat)
    local id = materialIds[mat]
    if not id then
        materialCount = materialCount + 1
        id = materialCount
        materialIds[mat] = id
    end
    return id
end

-- Source loads a material's textures when it's first bound: queue each new one to be bound ahead of its first draw
local function material(path)
    local mat = materialCache[path]
    if not mat then
        mat = Material(path)
        materialCache[path] = mat
        warmQueue[#warmQueue + 1] = mat
    end
    return mat
end

-- a material's colour scale: its tint, times the exposure on an unlit material's light (false: none)
local function colourScale(m)
    local k = m.u and CFG.EXPOSURE or 1
    local ct = m.ct
    if ct then return {ct[1] * k, ct[2] * k, ct[3] * k} end
    return k ~= 1 and {k, k, k}
end

local function prepare(e, materials)
    e.follow = (e.rv or 0) >= 3
    local frame = (e.rv or 0) % 3
    e.velWorld, e.velRelative = frame == VEL_WORLD, frame == VEL_RELATIVE
    if e.mats then
        e.imats, e.kinds, e.rows, e.cols, e.ids, e.tints = {}, {}, {}, {}, {}, {}
        for i, name in ipairs(e.mats) do
            local m = materials[name]
            e.imats[i] = material(m.t)
            e.ids[i] = materialId(m.t)
            e.kinds[i] = m.b == "add" and KIND_ADD or m.b == "dist" and KIND_REFRACT or KIND_BLEND
            e.rows[i], e.cols[i] = m.a[1], m.a[2]
            e.tints[i] = colourScale(m)
        end
    end
    if e.dec then
        e.glows, e.marks = {}, {}
        for _, name in ipairs(e.dec) do
            local m = defs.dec[name]
            if m and m.glow then
                e.glows[#e.glows + 1] = {mat = material(m.t), rows = m.a[1], cols = m.a[2], id = materialId(m.t),
                    tint = colourScale(m)}
            elseif m then
                e.marks[#e.marks + 1] = material(m.t)
            end
        end
    end
    e.nonUniformSize = e.nu and e.nu[2] == 1
    e.nonUniformColor = e.nu and e.nu[1] == 1
end

local function loadDefs()
    if defs ~= nil then return defs end
    local raw = file.Read(CFG.DATA, "GAME")
    defs = raw and util.JSONToTable(raw) or {s = {}, m = {}, dec = {}, imp = {}, exit = {}, muz = {}, tr = {}}
    if not raw then ErrorNoHalt("[mwc_iw7vfx] missing " .. CFG.DATA .. "\n") end
    for _, emitters in pairs(defs.s) do
        for _, e in ipairs(emitters) do prepare(e, defs.m) end
    end
    for _, tr in pairs(defs.tr or {}) do tr.mat = material(tr.t) end
    return defs
end

-- Loads the effect data now and binds every effect material over the next frames, so an IW7 weapon's first shot and
-- its first hit on each surface don't stall on loading them (mg_base calls it as an IW7 weapon is created)
function Preload()
    if cvEnable:GetBool() then loadDefs() end
end

local function warmMaterials()
    for _ = 1, min(CFG.WARM_PER_FRAME, #warmQueue) do
        render.SetMaterial(warmQueue[#warmQueue])
        warmQueue[#warmQueue] = nil
    end
end

-- Frames: an effect's transform (position and X forward / Y left / Z up axes), refreshed once per pass

local attachmentCache = setmetatable({}, {__mode = "k"})

local function findAttachment(ent, name)
    if not IsValid(ent) then return end
    local cache = attachmentCache[ent]
    if cache and cache.model ~= ent:GetModel() then cache = nil end
    if not cache then
        cache = {model = ent:GetModel()}
        attachmentCache[ent] = cache
    end
    local hit = cache[name]
    if hit ~= nil then
        if hit and IsValid(hit[1]) then return hit[1], hit[2] end
        if hit == false then return end
    end
    local function search(e)
        local id = e:LookupAttachment(name)
        if id and id > 0 then return e, id end
        for _, c in ipairs(e:GetChildren()) do
            local ce, ci = search(c)
            if ci then return ce, ci end
        end
    end
    local e, id = search(ent)
    cache[name] = id and {e, id} or false
    return e, id
end

local function frameValid(fr)
    if fr.stamp ~= passStamp then
        fr.stamp = passStamp
        fr:update()
    end
    return fr.ok
end

local function setFrame(fr, pos, ang)
    fr.px, fr.py, fr.pz = pos:Unpack()
    fr.fx, fr.fy, fr.fz = ang:Forward():Unpack()
    local rx, ry, rz = ang:Right():Unpack()
    fr.lx, fr.ly, fr.lz = -rx, -ry, -rz
    fr.ux, fr.uy, fr.uz = ang:Up():Unpack()
    fr.ok = true
end

local function attachmentUpdate(fr)
    local ent = fr.ent
    if not IsValid(ent) then fr.ok = false return end
    local a = ent:GetAttachment(fr.id)
    if not a then fr.ok = false return end
    setFrame(fr, a.Pos, a.Ang)
end

-- a point on a bone a BuildBonePositions callback moves (the akimbo EMC's left gun): the bone's own matrix and the
-- point's offset, where GetAttachment would give the clip's pose (mwc_utils.MovedAttachmentBone)
local function boneUpdate(fr)
    local ent = fr.ent
    if not IsValid(ent) then fr.ok = false return end
    local pos, ang = mwc_utils.MovedAttachmentPoint(ent, fr.bone, fr.offset)
    if not pos then fr.ok = false return end
    setFrame(fr, pos, ang)
end

local function childUpdate(fr)
    local pa = fr.parent
    if not frameValid(pa) then fr.ok = false return end
    local ox, oy, oz = fr.ox, fr.oy, fr.oz
    fr.fx, fr.fy, fr.fz = pa.fx, pa.fy, pa.fz
    fr.lx, fr.ly, fr.lz = pa.lx, pa.ly, pa.lz
    fr.ux, fr.uy, fr.uz = pa.ux, pa.uy, pa.uz
    fr.px = pa.px + pa.fx * ox + pa.lx * oy + pa.ux * oz
    fr.py = pa.py + pa.fy * ox + pa.ly * oy + pa.uy * oz
    fr.pz = pa.pz + pa.fz * ox + pa.lz * oy + pa.uz * oz
    fr.ok = true
end

local function staticUpdate() end

local function staticFrame(src, x, y, z)
    return {ok = true, update = staticUpdate, stamp = passStamp, px = x, py = y, pz = z,
        fx = src.fx, fy = src.fy, fz = src.fz, lx = src.lx, ly = src.ly, lz = src.lz, ux = src.ux, uy = src.uy,
        uz = src.uz}
end

-- an impact's frame: Z the surface normal, X the round's direction along the surface
local function surfaceFrame(pos, normal, dir)
    local n = normal:GetNormalized()
    local x = dir and (dir - n * dir:Dot(n)) or vector_origin
    if x:LengthSqr() < 1e-6 then
        x = math.abs(n.z) < 0.9 and Vector(0, 0, 1):Cross(n) or Vector(1, 0, 0):Cross(n)
    end
    x:Normalize()
    local y = n:Cross(x)
    return {ok = true, update = staticUpdate, px = pos.x, py = pos.y, pz = pos.z, fx = x.x, fy = x.y, fz = x.z,
        lx = y.x, ly = y.y, lz = y.z, ux = n.x, uy = n.y, uz = n.z}
end

-- first-person point -> the world point that appears at the same spot on screen
local function viewToWorld(x, y, z)
    local k = tan(rad(render.GetViewSetup().fov * 0.5)) / tan(rad(vmFov * 0.5))
    local rx, ry, rz = x - vmOx, y - vmOy, z - vmOz
    local depth = rx * vmFx + ry * vmFy + rz * vmFz
    local dx, dy, dz = vmFx * depth, vmFy * depth, vmFz * depth
    return vmOx + dx + (rx - dx) * k, vmOy + dy + (ry - dy) * k, vmOz + dz + (rz - dz) * k
end

local function toWorld(fr, x, y, z)
    return fr.px + fr.fx * x + fr.lx * y + fr.ux * z, fr.py + fr.fy * x + fr.ly * y + fr.uy * z,
        fr.pz + fr.fz * x + fr.lz * y + fr.uz * z
end

-- world direction -> the frame's axes
local function toLocal(fr, x, y, z)
    return fr.fx * x + fr.fy * y + fr.fz * z, fr.lx * x + fr.ly * y + fr.lz * z, fr.ux * x + fr.uy * y + fr.uz * z
end

-- Spawning

local startSystem

local function stopped(inst)
    local control = inst.control or inst
    return control.stopped or control.attached and not IsValid(control.source)
end

local function signed(v, pos, neg, flags)
    local allowPos, allowNeg = band(flags, pos) ~= 0, band(flags, neg) ~= 0
    if allowPos and not allowNeg then return abs(v) end
    if allowNeg and not allowPos then return -abs(v) end
    return v
end

-- a spawn point in effect space (scaled)
local function spawnPoint(shape, scale)
    if not shape then return 0, 0, 0 end
    local o = shape.o
    local x, y, z = 0, 0, 0
    local kind = shape.t
    if kind == "b" then
        local mn, mx = shape.mn, shape.mx
        x = mn[1] + (mx[1] - mn[1]) * random()
        y = mn[2] + (mx[2] - mn[2]) * random()
        z = mn[3] + (mx[3] - mn[3]) * random()
    elseif kind == "c" then
        local theta = random() * pi * 2
        local radius = shape.surf and shape.r[2] or rnd(shape.r)
        x, y = cos(theta) * radius, sin(theta) * radius
        z = (random() * 2 - 1) * (shape.hh or 0)
    else
        -- a random direction, on the shell or inside it
        local dz = random() * 2 - 1
        local theta = random() * pi * 2
        local ring = sqrt(max(0, 1 - dz * dz))
        local dx, dy = cos(theta) * ring, sin(theta) * ring
        if kind == "s" then
            local radius = shape.surf and shape.r[2] or rnd(shape.r)
            x, y, z = dx * radius, dy * radius, dz * radius
        else
            local k = random()
            local mn, mx = shape.mn, shape.mx
            x = dx * (mn[1] + (mx[1] - mn[1]) * k)
            y = dy * (mn[2] + (mx[2] - mn[2]) * k)
            z = dz * (mn[3] + (mx[3] - mn[3]) * k)
        end
        local ax = shape.ax or 63
        x = signed(x, AXIS_POS_X, AXIS_NEG_X, ax)
        y = signed(y, AXIS_POS_Y, AXIS_NEG_Y, ax)
        z = signed(z, AXIS_POS_Z, AXIS_NEG_Z, ax)
    end
    return (x + o[1]) * scale, (y + o[2]) * scale, (z + o[3]) * scale
end

-- the velocity frame's axes in effect space: identity, the world's, or X pointing away from the effect origin
local function velocityBasis(p, e, fr)
    if e.velWorld then
        p.b1x, p.b1y, p.b1z = toLocal(fr, 1, 0, 0)
        p.b2x, p.b2y, p.b2z = toLocal(fr, 0, 1, 0)
        p.b3x, p.b3y, p.b3z = toLocal(fr, 0, 0, 1)
        return
    end
    p.b1x, p.b1y, p.b1z, p.b2x, p.b2y, p.b2z, p.b3x, p.b3y, p.b3z = 1, 0, 0, 0, 1, 0, 0, 0, 1
    if not e.velRelative then return end
    local len = sqrt(p.x * p.x + p.y * p.y + p.z * p.z)
    if len < 1e-4 then return end
    local ax, ay, az = p.x / len, p.y / len, p.z / len
    -- Z: the effect's up made perpendicular to X; Y completes the frame
    local d = az
    local zx, zy, zz = -ax * d, -ay * d, 1 - az * d
    local zl = sqrt(zx * zx + zy * zy + zz * zz)
    if zl < 1e-4 then zx, zy, zz, zl = 1, 0, 0, 1 end
    zx, zy, zz = zx / zl, zy / zl, zz / zl
    p.b1x, p.b1y, p.b1z = ax, ay, az
    p.b2x, p.b2y, p.b2z = zy * az - zz * ay, zz * ax - zx * az, zx * ay - zy * ax
    p.b3x, p.b3y, p.b3z = zx, zy, zz
end

local function lightSlotFor(src)
    local slot = lightSlot[src]
    if not slot then
        nextLightSlot = (nextLightSlot + 1) % CFG.LIGHT_SLOTS
        slot = CFG.LIGHT_BASE + nextLightSlot
        lightSlot[src] = slot
    end
    return slot
end

local function dropLight(src)
    local p = lights[src]
    if not p then return end
    local dl = DynamicLight(p.lightId)
    if dl then dl.dietime = CurTime() end
    lights[src] = nil
    for i = 1, #lightOrder do
        if lightOrder[i] == src then
            table.remove(lightOrder, i)
            break
        end
    end
end

-- a source's light: a new one past MAX_LIGHTS puts out the oldest
local function addLight(src, p)
    if not lights[src] then
        while #lightOrder >= CFG.MAX_LIGHTS do dropLight(lightOrder[1]) end
        lightOrder[#lightOrder + 1] = src
    end
    p.lightId = lightSlotFor(src)
    lights[src] = p
end

local function placeMarks(inst, e, fr, x, y, z, size, r, g, b, a)
    if not cvDecals:GetBool() or #e.marks == 0 then return end
    local mat = e.marks[random(#e.marks)]
    local wx, wy, wz = toWorld(fr, x, y, z)
    local scale = size * 2 / CFG.DECAL_UNITS
    local ent = IsValid(inst.ent) and inst.ent or game.GetWorld()
    util.DecalEx(mat, ent, Vector(wx, wy, wz), Vector(fr.ux, fr.uy, fr.uz),
        Color(min(r, 1) * 255, min(g, 1) * 255, min(b, 1) * 255, min(a, 1) * 255), scale, scale)
end

local function spawnParticle(job, now)
    local inst, e = job.inst, job.e
    local fr = inst.frame
    if job.spawned >= job.cap or stopped(inst) or not frameValid(fr) then return end
    job.spawned = job.spawned + 1
    local scale = inst.scale
    local x, y, z = spawnPoint(e.shape, scale)
    local el = e.el

    if el == EL_RUNNER then
        local child
        if e.follow then
            child = {parent = fr, ox = x, oy = y, oz = z, update = childUpdate}
        else
            child = staticFrame(fr, toWorld(fr, x, y, z))
        end
        startSystem(e.run[random(#e.run)], {
            frame = child, view = inst.view, scale = scale, source = inst.source, lit = inst.lit, ent = inst.ent,
            control = inst.control or inst, lod = inst.lod
        }, now)
        return
    end
    if count >= CFG.MAX_PARTICLES then return end

    local p = {e = e, born = now, t = now, life = max(rnd(e.life), 0.001), scale = scale, x = x, y = y, z = z,
        control = inst.control or inst, source = inst.source, view = inst.view,
        rc = random(), ri = random(), rs = random(), rgx = random(), rgy = random(), rgz = random(), rr = random()}
    -- attributes: size, colour and starting velocity
    local k = random()
    local size, col, vel = e.size, e.col, e.vel
    if size then
        local ky = e.nonUniformSize and random() or k
        p.sx = (size[1][1] + (size[2][1] - size[1][1]) * k) * scale
        p.sy = (size[1][2] + (size[2][2] - size[1][2]) * ky) * scale
        p.sz = (size[1][3] + (size[2][3] - size[1][3]) * k) * scale
    else
        p.sx, p.sy, p.sz = scale, scale, scale
    end
    if col then
        local kc = e.nonUniformColor and random() or k
        local c0, c1 = col[1], col[2]
        p.cr, p.cg = c0[1] + (c1[1] - c0[1]) * kc, c0[2] + (c1[2] - c0[2]) * kc
        p.cb, p.ca = c0[3] + (c1[3] - c0[3]) * kc, c0[4] + (c1[4] - c0[4]) * kc
    else
        p.cr, p.cg, p.cb, p.ca = 1, 1, 1, 1
    end
    velocityBasis(p, e, fr)
    p.vx, p.vy, p.vz = 0, 0, 0
    if vel then
        local v0, v1 = vel[1], vel[2]
        local a = (v0[1] + (v1[1] - v0[1]) * random()) * scale
        local b = (v0[2] + (v1[2] - v0[2]) * random()) * scale
        local c = (v0[3] + (v1[3] - v0[3]) * random()) * scale
        p.vx = p.b1x * a + p.b2x * b + p.b3x * c
        p.vy = p.b1y * a + p.b2y * b + p.b3y * c
        p.vz = p.b1z * a + p.b2z * b + p.b3z * c
    end
    p.ax, p.ay, p.az = 0, 0, 0
    p.grav = e.grav and rnd(e.grav) * CFG.GRAVITY or 0
    if e.force then
        p.force = (e.force[1][3] + (e.force[2][3] - e.force[1][3]) * random()) * scale
    end
    if e.rot then
        p.rot0, p.rotRate = rnd(e.rot[1]), rnd(e.rot[2])
    else
        p.rot0, p.rotRate = 0, 0
    end

    if el == EL_LIGHT then
        if not cvLights:GetBool() or not inst.lit then return end
        p.frame = fr
        addLight(inst.source or inst, p)
        return
    end

    if el == EL_DECAL then
        -- a mark takes its size from the size module that drives it, at birth
        local size = p.sx
        if e.sg then
            size = graphAt(e.sg, 3, 1, 0, p.rs) * scale
        elseif e.sl then
            size = e.sl[1][1] * scale
        end
        placeMarks(inst, e, fr, x, y, z, size, p.cr, p.cg, p.cb, p.ca)
        if #e.glows == 0 then return end
        local glow = e.glows[random(#e.glows)]
        p.mat, p.kind, p.rows, p.cols, p.matIndex = glow.mat, KIND_ADD, glow.rows, glow.cols, glow.id
        p.glow, p.tint = true, glow.tint
        p.z = p.z + CFG.GLOW_LIFT
        p.frame = staticFrame(fr, fr.px, fr.py, fr.pz)
        count = count + 1
        world[#world + 1] = p
        return
    end

    local pick = random(#e.imats)
    p.mat, p.kind, p.rows, p.cols, p.matIndex = e.imats[pick], e.kinds[pick], e.rows[pick], e.cols[pick], e.ids[pick]
    p.tint = e.tints[pick]
    local frames = p.rows * p.cols
    local atlas = e.atlas
    if frames > 1 then
        local start = atlas and atlas[2] or 0
        if not atlas or atlas[1] == 0 and atlas[3] == -1 then start = random(0, frames - 1) end
        p.frame0 = start % frames
    else
        p.frame0 = 0
    end
    if e.mir then
        p.mirU = e.mir[1] == MIRROR_ALWAYS or e.mir[1] == MIRROR_RANDOM and random() < 0.5
        p.mirV = e.mir[2] == MIRROR_ALWAYS or e.mir[2] == MIRROR_RANDOM and random() < 0.5
    end

    local list
    if e.follow then
        p.frame = fr
        list = inst.view and view or world
    else
        -- stays where it spawned: freeze the frame (moved into the world if first-person)
        local fx, fy, fz = fr.px, fr.py, fr.pz
        if inst.view then fx, fy, fz = viewToWorld(fx, fy, fz) end
        p.frame = staticFrame(fr, fx, fy, fz)
        p.view = false
        list = world
    end
    count = count + 1
    list[#list + 1] = p
end

-- n particles of a job now (each after its own spawn delay), or at `at`
local function queue(job, now, n, at)
    local e = job.e
    for _ = 1, n do
        local time = (at or now) + rnd(e.delay)
        if time <= now then
            spawnParticle(job, now)
        else
            pending[#pending + 1] = {time, job}
        end
    end
end

-- a sprite emitter's count at the effect's level of detail, rounded at random so fractions still average out
local function scaled(n, lod)
    if lod >= 1 then return n end
    local x = n * lod
    local whole = floor(x)
    return whole + (random() < x - whole and 1 or 0)
end

-- the level of detail for a new effect at this distance: fewer sprites past LOD_DISTANCE and while many are alive
local function levelOfDetail(dist)
    local lod = 1
    if count > CFG.SOFT_PARTICLES then
        lod = max(CFG.MIN_LOD, 1 - (count - CFG.SOFT_PARTICLES) / (CFG.MAX_PARTICLES - CFG.SOFT_PARTICLES))
    end
    if dist and dist > CFG.LOD_DISTANCE then lod = lod * max(CFG.FAR_LOD, CFG.LOD_DISTANCE / dist) end
    return lod
end

local SPRITES = {[EL_BILLBOARD] = true, [EL_ORIENTED] = true, [EL_TAIL] = true}

-- inst: {frame, view, scale, source, lit, ent, lod}. Each emitter makes its burst at once, then (with an emitter
-- life) more at its spawn rate across that life, never more than its countMax in all.
function startSystem(name, inst, now)
    local emitters = defs.s[name]
    if not emitters then return end
    local eye = EyePos()
    local lod = inst.lod or 1
    for _, e in ipairs(emitters) do
        local cull = e.cull
        local fr = inst.frame
        if not (cull and frameValid(fr) and not inst.view
            and eye:DistToSqr(Vector(fr.px, fr.py, fr.pz)) > cull * cull) then
            local detail = SPRITES[e.el] and lod or 1
            local job = {inst = inst, e = e, spawned = 0, cap = e.cmax > 0 and scaled(e.cmax, detail) or math.huge}
            local burst = scaled(random(e.n[1], max(e.n[1], e.n[2])), detail)
            local start = now + rnd(e.edelay)
            if burst > 0 then queue(job, now, burst, start) end
            if e.elife[2] > 0 and job.spawned + burst < job.cap then
                local rate = max(rnd(e.rate) * detail, 0.001)
                bursts[#bursts + 1] = {time = start + 1 / rate, interval = 1 / rate, finish = start + rnd(e.elife),
                    job = job}
            end
        end
    end
end

local function inRange(x, y, z)
    local eye = EyePos()
    local dx, dy, dz = x - eye.x, y - eye.y, z - eye.z
    local dist = sqrt(dx * dx + dy * dy + dz * dz)
    return dist <= cvRange:GetFloat(), dist
end

-- Plays `name` on an attachment; isView = drawn with the viewmodel; source = whose effect (one light per source)
function Play(name, ent, attachment, isView, scale, source)
    if not cvEnable:GetBool() then return end
    loadDefs()
    if not defs.s[name] then return end
    local fr
    local bone, offset = mwc_utils.MovedAttachmentBone(ent, attachment)
    if bone then
        fr = {ent = ent, bone = bone, offset = offset, update = boneUpdate}
    else
        local e, id = findAttachment(ent, attachment)
        if not id then return end
        fr = {ent = e, id = id, update = attachmentUpdate}
    end
    if not frameValid(fr) then return end
    local lit, lod = true, 1
    if not isView then
        local ok, dist = inRange(fr.px, fr.py, fr.pz)
        if not ok then return end
        lit, lod = dist <= CFG.LIGHT_RANGE, levelOfDetail(dist)
    end
    local inst = {frame = fr, view = isView, scale = scale or 1, source = source or ent, lit = lit, attached = true,
        lod = lod}
    startSystem(name, inst, UnPredictedCurTime())
    return inst
end

-- Plays `name` at a surface point: normal the surface's, dir the round's (its frame's X along the surface)
function PlayAtSurface(name, pos, normal, dir, ent)
    if not cvEnable:GetBool() then return end
    loadDefs()
    if not defs.s[name] then return end
    local ok, dist = inRange(pos.x, pos.y, pos.z)
    if not ok then return end
    local inst = {frame = surfaceFrame(pos, normal, dir), view = false, scale = 1, lit = dist <= CFG.LIGHT_RANGE,
        ent = ent, lod = levelOfDetail(dist)}
    inst.source = inst
    startSystem(name, inst, UnPredictedCurTime())
    return inst
end

-- IW7's impact table: the effect for a surface (IW7 surftype name), or for an exit
function ImpactSystem(surface, exit)
    loadDefs()
    local table_ = exit and defs.exit or defs.imp
    return table_[surface] or (not exit and defs.imp.surf_default) or nil
end

function PlayImpact(surface, pos, normal, dir, ent, exit)
    local name = ImpactSystem(surface, exit)
    if not name then return end
    return PlayAtSurface(name, pos, normal, dir, ent)
end

local function muzzleSystem(weapon, isView)
    local cfg = weapon.IW7MuzzleFX
    if not isView then return cfg.World end
    if cfg.Ads and weapon.GetAimDelta and weapon:GetAimDelta() > 0.5 then return cfg.Ads end
    return cfg.View
end

-- each akimbo left gun's light source, so the two guns' flashes don't put each other's lights out. An attached effect
-- stops once its source isn't valid, so the source is valid while its weapon is (a bare table never was: the left gun's
-- flashes stopped as they started, USER 2026-10-12). It holds the weapon weakly, so the weak-keyed table still lets go.
local LEFT_SOURCE = {__mode = "v", __index = {IsValid = function(source) return IsValid(source.weapon) end}}
local leftSources = setmetatable({}, {__mode = "k"})

-- left: the akimbo left gun's flash, on the viewmodel's left muzzle or the weapon's left world gun (GetLeftWorldModel)
function PlayWeaponFlash(weapon, left)
    local cfg = weapon.IW7MuzzleFX
    if not cfg then return end
    local source = weapon
    if left then
        leftSources[weapon] = leftSources[weapon] or setmetatable({weapon = weapon}, LEFT_SOURCE)
        source = leftSources[weapon]
    end
    local owner = weapon:GetOwner()
    local firstPerson = IsValid(owner) and owner == LocalPlayer() and not owner:ShouldDrawLocalPlayer()
    -- an attachment's own muzzle (a suppressor's tip) where it has one, else the gun's
    if firstPerson then
        local vm = weapon:GetViewModel()
        if not IsValid(vm) then return end
        local system, fallback = muzzleSystem(weapon, true), left and "muzzle_le" or "muzzle"
        local attachment = (left and cfg.ViewAttachmentLeft or not left and cfg.ViewAttachment) or fallback
        if not Play(system, vm, attachment, true, cfg.Scale, source) and attachment ~= fallback then
            Play(system, vm, fallback, true, cfg.Scale, source)
        end
        return
    end
    local ent = left and weapon.GetLeftWorldModel and weapon:GetLeftWorldModel()
        or (not left and IsValid(weapon.MWBTPIK_Model) and weapon.MWBTPIK_Model)
        or weapon
    if not IsValid(ent) then return end
    local system = muzzleSystem(weapon, false)
    local attachment = (ent == weapon.MWBTPIK_Model and cfg.ViewAttachment) or cfg.WorldAttachment or "muzzle"
    if not Play(system, ent, attachment, false, cfg.Scale, source) and attachment ~= "muzzle" then
        Play(system, ent, "muzzle", false, cfg.Scale, source)
    end
end

net.Receive(NET_TRACER, function()
    local name = net.ReadString()
    Tracer(name, net.ReadVector(), net.ReadVector())
end)

net.Receive(NET_FLASH, function()
    local weapon = net.ReadEntity()
    local left = net.ReadBool()
    if IsValid(weapon) and weapon.IW7MuzzleFX then PlayWeaponFlash(weapon, left) end
end)

-- A round's tracer from start to finish (mg_base's tracer path), every drawInterval rounds of the weapon
function Tracer(name, start, finish, weapon)
    if not cvEnable:GetBool() then return end
    loadDefs()
    local def = defs.tr and defs.tr[name]
    if not def then return end
    if IsValid(weapon) then
        local n = (tracerCount[weapon] or 0) + 1
        if n < def.interval then
            tracerCount[weapon] = n
            return
        end
        tracerCount[weapon] = 0
    end
    local delta = finish - start
    local length = delta:Length()
    if length < 1 then return end
    tracers[#tracers + 1] = {def = def, start = start, dir = delta / length, length = length,
        born = UnPredictedCurTime()}
end

-- Simulation: velocities integrate in the particle's frame (Think), graphs are read at draw time

local function step(p, now)
    local dt = now - p.t
    if dt <= 0 then return end
    p.t = now
    local e = p.e
    local age = now - p.born
    local u = min(age / p.life, 1)
    -- the starting velocity, or the velocity graph's in its place
    local gx, gy, gz = p.vx, p.vy, p.vz
    local vg = e.vg
    if vg then
        local a = graphAt(vg, 3, 1, u, p.rgx) * p.scale
        local b = graphAt(vg, 3, 2, u, p.rgy) * p.scale
        local c = graphAt(vg, 3, 3, u, p.rgz) * p.scale
        gx = p.b1x * a + p.b2x * b + p.b3x * c
        gy = p.b1y * a + p.b2y * b + p.b3y * c
        gz = p.b1z * a + p.b2z * b + p.b3z * c
    end
    -- world-down acceleration from gravity and forces, in the frame's axes
    local down = p.grav + (p.force and -p.force or 0)
    if down ~= 0 then
        local fr = p.frame
        p.ax = p.ax - fr.fz * down * dt
        p.ay = p.ay - fr.lz * down * dt
        p.az = p.az - fr.uz * down * dt
    end
    p.gvx, p.gvy, p.gvz = gx + p.ax, gy + p.ay, gz + p.az
    p.x = p.x + p.gvx * dt
    p.y = p.y + p.gvy * dt
    p.z = p.z + p.gvz * dt
end

-- colour, alpha, intensity, size (x, y) and rotation at life fraction u
local function visual(p, e, u, age)
    local r, g, b, a = p.cr, p.cg, p.cb, p.ca
    local cg, cl = e.cg, e.cl
    if cg then
        local k = p.rc
        r, g = graphAt(cg, 4, 1, u, k), graphAt(cg, 4, 2, u, k)
        b, a = graphAt(cg, 4, 3, u, k), graphAt(cg, 4, 4, u, k)
    elseif cl then
        local c0, c1 = cl[1], cl[2]
        r, g = c0[1] + (c1[1] - c0[1]) * u, c0[2] + (c1[2] - c0[2]) * u
        b, a = c0[3] + (c1[3] - c0[3]) * u, c0[4] + (c1[4] - c0[4]) * u
    end
    local intensity = e.ig and graphAt(e.ig, 1, 1, u, p.ri) or 1
    local sx, sy = p.sx, p.sy
    local sg, sl = e.sg, e.sl
    if sg then
        sx = graphAt(sg, 3, 1, u, p.rs) * p.scale
        -- Y is its own curve where it has one (a tail's length, a streak's height), else X
        sy = sg.c[2][1] ~= 0 and graphAt(sg, 3, 2, u, p.rs) * p.scale or sx
    elseif sl then
        local s0, s1 = sl[1], sl[2]
        sx = (s0[1] + (s1[1] - s0[1]) * u) * p.scale
        sy = s0[2] + s1[2] ~= 0 and (s0[2] + (s1[2] - s0[2]) * u) * p.scale or sx
    end
    local rot = p.rot0 + p.rotRate * age
    local rg = e.rg
    if rg then
        local v = graphAt(rg, 1, 1, u, p.rr)
        rot = rot + (rg.rate == 1 and v * age or v)
    end
    return r, g, b, a, intensity, sx, sy, rot
end

-- an energy glow's fade at its age: in and out over the decal's fade times
local function decalFade(p, e, age)
    local k = 1
    local fade = e.dfade
    if fade then
        if fade[1] > 0 then k = k * min(age / fade[1], 1) end
        if fade[2] > 0 then k = k * min((p.life - age) / fade[2], 1) end
    end
    return max(k, 0)
end

local function atlasFrame(p, e, u, age)
    local frames = p.rows * p.cols
    if frames <= 1 then return 0 end
    local atlas = e.atlas
    if not atlas then return p.frame0 end
    local rate, loops = atlas[1], atlas[3]
    local frame
    if rate == 0 then
        if loops == -1 then return p.frame0 end
        frame = p.frame0 + floor(u * frames * max(loops, 1))
    else
        frame = p.frame0 + floor(age * rate)
    end
    if loops > 0 and frame >= p.frame0 + frames * loops then return frames - 1 end
    return frame % frames
end

-- Drawing. A pass's quads: blended ones sorted back to front, additive and refracting ones bucketed by material
-- (their order doesn't matter), so the only sort is over the blended ones.

local quadPool, poolUsed = {}, 0
local blendQuads, blendCount, lastBlendCount = {}, 0, 0
local buckets, bucketOrder, bucketCount = {}, {}, 0   -- material id -> {n, quads, mat, kind, [i] = quad}
local C1, C2, C3, C4 = Vector(), Vector(), Vector(), Vector()
local NRM, TGS, TGT = Vector(), Vector(), Vector()

local function farFirst(a, b) return a.key > b.key end

local function vertex(pos, u, v, r, g, b, a)
    mesh.Position(pos)
    mesh.TexCoord(0, u, v)
    mesh.Color(r, g, b, a)
    mesh.AdvanceVertex()
end

-- Refract reads the tangent frame
local function refractVertex(pos, u, v, r, g, b, a)
    mesh.Position(pos)
    mesh.Normal(NRM)
    mesh.TangentS(TGS)
    mesh.TangentT(TGT)
    mesh.TexCoord(0, u, v)
    mesh.Color(r, g, b, a)
    mesh.AdvanceVertex()
end

local function expire(list, i)
    list[i] = list[#list]
    list[#list] = nil
    count = count - 1
end

local function bucketFor(p)
    local id = p.matIndex or 0
    local b = buckets[id]
    if not b then
        b = {n = 0, quads = 0}
        buckets[id] = b
    end
    if b.n == 0 then
        bucketCount = bucketCount + 1
        bucketOrder[bucketCount] = id
        b.mat, b.kind, b.quads = p.mat, p.kind, 0
    end
    return b
end

-- evaluates a pass's particles into the blend list and the buckets; drops the expired ones. sizeCull: a quad whose
-- squared half extent is under sizeCull times its squared distance is too small to draw
local function build(list, now, ex, ey, ez, hdrPasses, sizeCull)
    poolUsed, blendCount, bucketCount = 0, 0, 0
    local refractRange = cvDistortion:GetBool() and CFG.REFRACT_RANGE * CFG.REFRACT_RANGE or -1
    local gamma = CFG.GAMMA
    local i = 1
    while i <= #list do
        local p = list[i]
        local e = p.e
        local age = max(now - p.born, 0)
        local u = age / p.life
        local fr = p.frame
        local ok = frameValid(fr)
        -- anything spawned is drawn at least once: a 20 ms flash can fall between frames
        if u >= 1 and not p.drawn and ok then u, age = 0.999, p.life * 0.999 end
        if u >= 1 or not ok or p.control.kill then
            expire(list, i)
        else
            i = i + 1
            p.drawn = true
            local x, y, z = toWorld(fr, p.x, p.y, p.z)
            local r, g, b, a, intensity, sx, sy, rot = visual(p, e, u, age)
            if p.glow then intensity = intensity * decalFade(p, e, age) end
            local kind = p.kind
            local tint = p.tint
            if tint and kind == KIND_ADD then
                r, g, b = r * tint[1], g * tint[2], b * tint[3]
            end
            local bright = kind == KIND_ADD and a * max(intensity, 0) or a
            local dx, dy, dz = x - ex, y - ey, z - ez
            local dist = dx * dx + dy * dy + dz * dz
            local visible = kind == KIND_REFRACT and dist <= refractRange or kind ~= KIND_REFRACT
                and (kind == KIND_ADD and bright * max(r, g, b) or bright) > CFG.ALPHA_CULL
            local extent = sx > sy and sx or sy
            if visible and extent > 0 and extent * extent >= sizeCull * dist then
                -- additive heat beyond 1 burns out over extra passes of the same quad
                local passes = 1
                if kind == KIND_ADD then
                    local peak = max(r, g, b) * bright
                    passes = min(max(1, math.ceil(peak)), 1 + hdrPasses)
                    local k = bright / passes
                    r, g, b, a = r * k, g * k, b * k, 1
                elseif kind == KIND_BLEND then
                    -- a display value: its HDR scale gamma-encoded (emit clamps it to 1)
                    local k = max(intensity, 0)
                    if tint then
                        r, g, b = r * (k * tint[1]) ^ gamma, g * (k * tint[2]) ^ gamma, b * (k * tint[3]) ^ gamma
                    else
                        k = k ^ gamma
                        r, g, b = r * k, g * k, b * k
                    end
                end
                poolUsed = poolUsed + 1
                local q = quadPool[poolUsed]
                if not q then
                    q = {}
                    quadPool[poolUsed] = q
                end
                q.p, q.u, q.age, q.x, q.y, q.z, q.passes = p, u, age, x, y, z, passes
                q.r, q.g, q.b, q.a, q.rot, q.sx, q.sy = r, g, b, a, rot, sx, sy
                if e.el == EL_TAIL then
                    local vx, vy, vz = p.gvx or p.vx, p.gvy or p.vy, p.gvz or p.vz
                    local tx = fr.fx * vx + fr.lx * vy + fr.ux * vz
                    local ty = fr.fy * vx + fr.ly * vy + fr.uy * vz
                    local tz = fr.fz * vx + fr.lz * vy + fr.uz * vz
                    local len = sqrt(tx * tx + ty * ty + tz * tz)
                    if len < 1e-6 then tx, ty, tz, len = fr.ux, fr.uy, fr.uz, 1 end
                    q.tx, q.ty, q.tz = tx / len, ty / len, tz / len
                end
                if kind == KIND_BLEND then
                    q.key = dist
                    blendCount = blendCount + 1
                    blendQuads[blendCount] = q
                else
                    local bucket = bucketFor(p)
                    bucket.n = bucket.n + 1
                    bucket[bucket.n] = q
                    bucket.quads = bucket.quads + passes
                end
            end
        end
    end
    for j = blendCount + 1, lastBlendCount do blendQuads[j] = nil end
    lastBlendCount = blendCount
    if blendCount > 1 then table.sort(blendQuads, farFirst) end
end

local function emit(q, ex, ey, ez, rx, ry, rz, ux, uy, uz)
    local p = q.p
    local e = p.e
    local frame = atlasFrame(p, e, q.u, q.age)
    local cols, rows = p.cols, p.rows
    local u0 = (frame % cols) / cols
    local v0 = floor(frame / cols) / rows
    local u1, v1 = u0 + 1 / cols, v0 + 1 / rows
    if p.mirU then u0, u1 = u1, u0 end
    if p.mirV then v0, v1 = v1, v0 end

    local ax, ay, az, bx, by, bz   -- half extents: across and along
    local sx, sy = q.sx, q.sy
    local el = e.el
    if el == EL_TAIL then
        -- a tail stretches along its velocity and turns to face the camera around it
        local tx, ty, tz = q.tx, q.ty, q.tz
        local vx, vy, vz = q.x - ex, q.y - ey, q.z - ez
        local cx, cy, cz = ty * vz - tz * vy, tz * vx - tx * vz, tx * vy - ty * vx
        local len = sqrt(cx * cx + cy * cy + cz * cz)
        if len < 1e-6 then cx, cy, cz, len = rx, ry, rz, 1 end
        ax, ay, az = cx / len * sx, cy / len * sx, cz / len * sx
        bx, by, bz = tx * sy, ty * sy, tz * sy
    elseif el == EL_ORIENTED or p.glow then
        -- the sprite's plane: its quat-turned X and Y in effect space (the glow lies on the surface: X, Y)
        local fr = p.frame
        local x1, y1, z1, x2, y2, z2 = 1, 0, 0, 0, 1, 0
        local oq = e.oq
        if oq and not p.glow then
            local qx, qy, qz, qw = oq[1], oq[2], oq[3], oq[4]
            x1, y1, z1 = 1 - 2 * (qy * qy + qz * qz), 2 * (qx * qy + qz * qw), 2 * (qx * qz - qy * qw)
            x2, y2, z2 = 2 * (qx * qy - qz * qw), 1 - 2 * (qx * qx + qz * qz), 2 * (qy * qz + qx * qw)
        end
        local c, s = cos(q.rot), sin(q.rot)
        local ix, iy, iz = x1 * c + x2 * s, y1 * c + y2 * s, z1 * c + z2 * s
        local jx, jy, jz = x2 * c - x1 * s, y2 * c - y1 * s, z2 * c - z1 * s
        ax = (fr.fx * ix + fr.lx * iy + fr.ux * iz) * sx
        ay = (fr.fy * ix + fr.ly * iy + fr.uy * iz) * sx
        az = (fr.fz * ix + fr.lz * iy + fr.uz * iz) * sx
        bx = (fr.fx * jx + fr.lx * jy + fr.ux * jz) * sy
        by = (fr.fy * jx + fr.ly * jy + fr.uy * jz) * sy
        bz = (fr.fz * jx + fr.lz * jy + fr.uz * jz) * sy
    else
        local c, s = cos(q.rot), sin(q.rot)
        ax, ay, az = (rx * c + ux * s) * sx, (ry * c + uy * s) * sx, (rz * c + uz * s) * sx
        bx, by, bz = (ux * c - rx * s) * sy, (uy * c - ry * s) * sy, (uz * c - rz * s) * sy
    end

    local r, g, b = min(max(q.r, 0), 1) * 255, min(max(q.g, 0), 1) * 255, min(max(q.b, 0), 1) * 255
    local a = min(max(q.a, 0), 1) * 255
    local put = vertex
    if p.kind == KIND_REFRACT then
        -- tangent frame for Refract: s along "across", t down "along", normal toward the viewer
        local la = sqrt(ax * ax + ay * ay + az * az)
        local lb = sqrt(bx * bx + by * by + bz * bz)
        if la > 0 and lb > 0 then
            TGS:SetUnpacked(ax / la, ay / la, az / la)
            TGT:SetUnpacked(-bx / lb, -by / lb, -bz / lb)
            NRM:SetUnpacked(TGT.y * TGS.z - TGT.z * TGS.y, TGT.z * TGS.x - TGT.x * TGS.z,
                TGT.x * TGS.y - TGT.y * TGS.x)
        end
        put = refractVertex
    end

    local x, y, z = q.x, q.y, q.z
    C1:SetUnpacked(x - ax + bx, y - ay + by, z - az + bz)
    C2:SetUnpacked(x + ax + bx, y + ay + by, z + az + bz)
    C3:SetUnpacked(x + ax - bx, y + ay - by, z + az - bz)
    C4:SetUnpacked(x - ax - bx, y - ay - by, z - az - bz)
    for _ = 1, q.passes do
        put(C1, u0, v0, r, g, b, a)
        put(C2, u1, v0, r, g, b, a)
        put(C3, u1, v1, r, g, b, a)
        put(C4, u0, v1, r, g, b, a)
    end
end

local function draw(list, sizeCull)
    if #list == 0 then return end
    passStamp = passStamp + 1
    local now = UnPredictedCurTime()
    local eye, ang = EyePos(), EyeAngles()
    local ex, ey, ez = eye:Unpack()
    local rx, ry, rz = ang:Right():Unpack()
    local ux, uy, uz = ang:Up():Unpack()
    build(list, now, ex, ey, ez, math.Clamp(cvHdr:GetInt(), 0, CFG.MAX_HDR_PASSES), sizeCull)
    -- blended, back to front, one mesh while the material repeats
    local i = 1
    while i <= blendCount do
        local mat = blendQuads[i].p.mat
        local j = i
        while j < blendCount and blendQuads[j + 1].p.mat == mat do j = j + 1 end
        render.SetMaterial(mat)
        mesh.Begin(MATERIAL_QUADS, j - i + 1)
        for k = i, j do emit(blendQuads[k], ex, ey, ez, rx, ry, rz, ux, uy, uz) end
        mesh.End()
        i = j + 1
    end
    -- additive and refracting, one mesh per material
    for k = 1, bucketCount do
        local b = buckets[bucketOrder[k]]
        if b.kind == KIND_REFRACT and refractFrame ~= FrameNumber() then
            refractFrame = FrameNumber()
            render.UpdateRefractTexture()
        end
        render.SetMaterial(b.mat)
        mesh.Begin(MATERIAL_QUADS, b.quads)
        for m = 1, b.n do emit(b[m], ex, ey, ez, rx, ry, rz, ux, uy, uz) end
        mesh.End()
        b.n = 0
    end
end

hook.Add("PostDrawViewModel", "mwc_iw7vfx", function(vm, ply)
    if vm ~= ply:GetViewModel(0) then return end
    local setup = render.GetViewSetup()
    vmFov = setup.fovviewmodel or setup.fov
    vmOx, vmOy, vmOz = setup.origin:Unpack()
    vmFx, vmFy, vmFz = setup.angles:Forward():Unpack()
    if #view == 0 then return end
    -- the viewmodel is drawn twice when something wants depth: the first pass only fills the depth target
    local target = render.GetRenderTarget()
    if target and target:GetName() == DEPTH_TARGET then return end
    draw(view, 0)
end)

local B1, B2, B3, B4 = Vector(), Vector(), Vector(), Vector()
local tracerHeadScratch, tracerAcrossScratch, iw7LightPosScratch = Vector(), Vector(), Vector()

-- the beam between two colour stops: fractions f0..f1 of the drawn span back from the head, facing the camera
local function tracerSegment(head, dir, across, span, f0, f1, c0, c1)
    B1:Set(dir) B1:Mul(-span * f0) B1:Add(head)
    B3:Set(dir) B3:Mul(-span * f1) B3:Add(head)
    B2:Set(B1) B2:Sub(across)
    B1:Add(across)
    B4:Set(B3) B4:Add(across)
    B3:Sub(across)
    local r0, g0, b0 = min(c0[1] * c0[4], 1) * 255, min(c0[2] * c0[4], 1) * 255, min(c0[3] * c0[4], 1) * 255
    local r1, g1, b1 = min(c1[1] * c1[4], 1) * 255, min(c1[2] * c1[4], 1) * 255, min(c1[3] * c1[4], 1) * 255
    vertex(B1, 0, f0, r0, g0, b0, 255)
    vertex(B2, 1, f0, r0, g0, b0, 255)
    vertex(B3, 1, f1, r1, g1, b1, 255)
    vertex(B4, 0, f1, r1, g1, b1, 255)
end

local function drawTracers()
    if #tracers == 0 then return end
    local now = UnPredictedCurTime()
    local eye = EyePos()
    local i = 1
    while i <= #tracers do
        local t = tracers[i]
        local def = t.def
        local travelled = (now - t.born) * def.speed
        -- the head stops at the hit; the tail follows it in
        if travelled - def.len >= t.length then
            tracers[i] = tracers[#tracers]
            tracers[#tracers] = nil
        else
            i = i + 1
            local headDist = min(travelled, t.length)
            local tailDist = max(travelled - def.len, 0)
            local span = headDist - tailDist
            if span > 0 then
                local dir, start = t.dir, t.start
                local hx, hy, hz = start.x + dir.x * headDist, start.y + dir.y * headDist, start.z + dir.z * headDist
                tracerHeadScratch:SetUnpacked(hx, hy, hz)
                local ex, ey, ez = hx - eye.x, hy - eye.y, hz - eye.z
                tracerAcrossScratch:SetUnpacked(
                    dir.y * ez - dir.z * ey,
                    dir.z * ex - dir.x * ez,
                    dir.x * ey - dir.y * ex
                )
                tracerAcrossScratch:Normalize()
                tracerAcrossScratch:Mul(def.width)
                local colors = def.colors
                local stops = #colors - 1
                -- the stops spread head to tail over the whole beam; the part past the hit isn't drawn
                local hidden = travelled - headDist
                render.SetMaterial(def.mat)
                mesh.Begin(MATERIAL_QUADS, stops)
                for s = 1, stops do
                    local f0 = math.Clamp(((s - 1) / stops * def.len - hidden) / span, 0, 1)
                    local f1 = math.Clamp((s / stops * def.len - hidden) / span, 0, 1)
                    tracerSegment(tracerHeadScratch, dir, tracerAcrossScratch, span, f0, f1, colors[s], colors[s + 1])
                end
                mesh.End()
            end
        end
    end
end

-- LuaJIT x64 can fault (DEP/NX in lj_BC_FUNCC) when tracing hot loops around GMod's mesh.* C-API calls
local jitOff = jit and rawget(jit, "off")
if jitOff then
    jitOff(emit)
    jitOff(draw)
    jitOff(drawTracers)
end

hook.Add("PostDrawTranslucentRenderables", "mwc_iw7vfx", function(depth, skybox, skybox3D)
    -- on 2D-sky maps skybox is set in the main view too: skip the 3D skybox only, where GMod tells which it is
    if depth or skybox3D or skybox and skybox3D == nil then return end
    if #warmQueue > 0 then warmMaterials() end
    if #world == 0 and #tracers == 0 then return end
    local target = render.GetRenderTarget()
    if target and SKIPPED_TARGETS[string.lower(target:GetName())] then return end
    -- the squared half extent of a quad MIN_PIXELS wide, per unit of distance
    local setup = render.GetViewSetup()
    local half = tan(rad(setup.fov * 0.5)) / setup.width * CFG.MIN_PIXELS
    draw(world, half * half)
    drawTracers()
end)

local function updateLights(now)
    if now < nextIW7LightUpdate then return end
    nextIW7LightUpdate = now + IW7_LIGHT_INTERVAL
    local cap = cvLightRadius:GetFloat()
    local curT = CurTime()
    for src, p in pairs(lights) do
        local u = max(now - p.born, 0) / p.life
        local fr = p.frame
        if u >= 1 or not frameValid(fr) or not cvLights:GetBool() or p.control.kill then
            dropLight(src)
        else
            local r, g, b, a, intensity, sx, sy = visual(p, p.e, u, now - p.born)
            local x, y, z = toWorld(fr, p.x, p.y, p.z)
            if p.view then x, y, z = viewToWorld(x, y, z) end
            local dl = DynamicLight(p.lightId)
            if dl then
                local peak = max(r, g, b, 1e-6)
                iw7LightPosScratch:SetUnpacked(x, y, z)
                dl.pos = iw7LightPosScratch
                dl.r, dl.g, dl.b = r / peak * 255, g / peak * 255, b / peak * 255
                dl.brightness = min(peak * a * max(intensity, 0) * max(sy, 0.5), 8)
                dl.size = min(sx, cap)
                dl.decay = 0
                dl.dietime = curT + 0.05
            end
        end
    end
end

hook.Add("Think", "mwc_iw7vfx", function()
    if count == 0 and #pending == 0 and #bursts == 0 and next(lights) == nil then return end
    local now = UnPredictedCurTime()
    passStamp = passStamp + 1

    -- emitters with a life: a particle at a time at their rate, with a bounded catch-up, until their life or their
    -- countMax runs out
    for i = #bursts, 1, -1 do
        local burst = bursts[i]
        local job = burst.job
        if stopped(job.inst) or job.spawned >= job.cap then
            table.remove(bursts, i)
        else
            local emitted = 0
            while burst.time <= now and burst.time <= burst.finish and emitted < 16 do
                queue(job, now, 1, burst.time)
                burst.time, emitted = burst.time + burst.interval, emitted + 1
            end
            if burst.time > burst.finish then table.remove(bursts, i) end
        end
    end

    -- delayed spawns
    local i = 1
    while i <= #pending do
        local entry = pending[i]
        if entry[1] <= now or stopped(entry[2].inst) then
            pending[i] = pending[#pending]
            pending[#pending] = nil
            spawnParticle(entry[2], now)
        else
            i = i + 1
        end
    end

    for j = 1, #view do
        local p = view[j]
        if frameValid(p.frame) then step(p, now) end
    end
    for j = 1, #world do
        local p = world[j]
        if frameValid(p.frame) then step(p, now) end
    end

    if next(lights) ~= nil then updateLights(now) end
end)

local function clear()
    for _, p in pairs(lights) do
        local dl = DynamicLight(p.lightId)
        if dl then dl.dietime = CurTime() end
    end
    view, world, pending, bursts, lights, tracers, lightOrder = {}, {}, {}, {}, {}, {}, {}
    count = 0
end
hook.Add("PostCleanupMap", "mwc_iw7vfx", clear)
hook.Add("ShutDown", "mwc_iw7vfx", clear)
