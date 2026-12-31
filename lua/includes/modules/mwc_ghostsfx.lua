-- Call of Duty: Ghosts muzzle effects, and the sentry's, replayed from the game's own FxEffectDefs: read out of its
-- fastfiles into data_static/mwc_ghostsfx (muzzle.json, sentry.json), with the game's textures in
-- materials/mwc/ghostsfx.
--
-- IW6 semantics kept, per element: one-shot count, spawn delay and life are base + random * amplitude; runners start a
-- child effect picked from their list; spawn origins are in the effect's axes (forward, left, up); velocity samples
-- hold the integrated motion (units/msec summed over sample intervals, so offset = totalDelta * life / intervals);
-- gravity is a fraction of 800 u/s^2; visual samples lerp colour, alpha and HDR between their base and amplitude
-- curves by a per-particle random, and add random * amplitude to size, rotation and scale; atlases pick frames by
-- behaviour (random start, play over life, loop N times, fps); omni lights take their radius from size and their
-- intensity from scale. Elements that run relative to the effect follow the muzzle; the rest (smoke) stay where they
-- spawned.
--
-- First-person effects follow the viewmodel's muzzle and draw in the viewmodel pass (its FOV). Elements that stay in
-- the world are moved to where the muzzle appears on screen at the world FOV, and draw with the world.
-- Per weapon: SWEP.GhostsMuzzleFX = {Class = "dmr", ViewAttachment = "muzzle", WorldAttachment = "muzzle", Scale = 1};
-- the effects are vfx_muz_<class>_v, _v_ads and _w, with _si while a suppressor is fitted (or always, with
-- Suppressed = true: an integrally suppressed gun such as the Honey Badger).
--
-- Spent shells (USER 2026-10-19): the games' own shell eject effects (data_static/mwc_ghostsfx/shells_<game>.json, named
-- "<game>:<effect>"), played by SWEP:DoEjection through PlayShell with SWEP.ShellEject = {View = ..., World = ...}.
-- First person: the viewmodel is the game's at VIEWMODEL_SCALE about the eye, drawn at its own FOV, so its ejection
-- port maps to the world point that shows at the same spot and at the same size next to the gun; the effect stays in
-- the camera's frame there, as IW's draw-with-viewmodel elements do, its run-relative-to-effect shells fly with the view
-- and die where they touch the world, starting their resting effect (its "<impact>_<surface>" take where the game has
-- one). In flight they're drawn in mg_viewmodel's pass (DrawViewShells), mapped back onto the viewmodel, so they leave
-- the port in front of the gun. World: the world model's ejection port, for everyone else (and the owner in third
-- person). Shell models are drawn through one shared clientside model per path.
AddCSLuaFile()
require("mwc_infmap")
require("mwc_utils")
require("mwc_soft_sprites")
module("mwc_ghostsfx", package.seeall)

local NET_FLASH = "mwc_ghostsfx_flash"
local NET_WORLD = "mwc_ghostsfx_world"

if SERVER then
    util.AddNetworkString(NET_FLASH)
    util.AddNetworkString(NET_WORLD)
    -- Server -> PVS only, each client getting the position in its own frame (mwc_infmap). World-position events
    -- survive the source entity's removal.
    function PlayWorld(name, pos, ang)
        local filter = RecipientFilter()
        filter:AddPVS(pos)
        for _, ply in ipairs(filter:GetPlayers()) do
            if not ply:IsBot() then
                local clientPos = mwc_infmap.ClientPosition(pos, ply)
                if clientPos then
                    net.Start(NET_WORLD, true)
                    net.WriteString(name)
                    net.WriteVector(clientPos)
                    net.WriteAngle(ang or angle_zero)
                    net.Send(ply)
                end
            end
        end
    end
end

local function isSuppressor(att)
    local cls = att
    for _ = 1, 8 do
        if not istable(cls) then return false end
        if cls.ClassName == "att_suppressor" then return true end
        cls = cls.Base and MWC_ATTS and MWC_ATTS[cls.Base]
    end
    return false
end

local function isSuppressed(weapon)
    if weapon.GhostsMuzzleFX.Suppressed then return true end
    if not weapon.GetAllAttachmentsInUse then return false end
    local rev = weapon.m_StatRevision or 0
    if weapon.m_GhostsSuppressedRev == rev then
        return weapon.m_GhostsSuppressed
    end
    local res = false
    local inUse = weapon:GetAllAttachmentsInUse()
    if inUse then
        for _, att in pairs(inUse) do
            if isSuppressor(att) then
                res = true
                break
            end
        end
    end
    weapon.m_GhostsSuppressedRev = rev
    weapon.m_GhostsSuppressed = res
    return res
end

-- the effect for a weapon, first-person (view) or world
local function effectName(weapon, view)
    local cfg = weapon.GhostsMuzzleFX
    local name = "vfx_muz_" .. cfg.Class .. (view and "_v" or "_w")
    local suffix = isSuppressed(weapon) and "_si" or ""
    if view and weapon.GetAimDelta and weapon:GetAimDelta() > 0.5 then
        return name .. suffix .. "_ads"
    end
    return name .. suffix
end

-- SWEP:DoParticle(name, att) lands here on both realms. The shooting client plays its own
-- (predicted) flash; the server tells everyone else. In singleplayer the client runs no
-- animation events, so the server's message is the owner's flash too. left: an akimbo
-- weapon's left gun (mwc_beretta/akimbo.lua), which flashes on its viewmodel's muzzle_le and
-- on its left world gun (GetLeftWorldModel)
function WeaponParticle(weapon, name, att, left)
    if name ~= "MuzzleFlash" or not weapon.GhostsMuzzleFX or weapon.GhostsHideMuzzleFlash then return end

    if SERVER then
        if weapon.m_MPShotBatch ~= nil and not game.SinglePlayer() then
            weapon.m_MPShotBatch.flashKind = 0
            weapon.m_MPShotBatch.flashLeft = (left == true)
            return
        end
        local filter = RecipientFilter()
        filter:AddPVS(weapon:GetPos())
        local owner = weapon:GetOwner()
        if not game.SinglePlayer() and IsValid(owner) and owner:IsPlayer() then
            filter:RemovePlayer(owner)
        end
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

local DATA_PATH = "data_static/mwc_ghostsfx/muzzle.json"
local MATERIAL_ROOT = "mwc/ghostsfx/"
local GRAVITY = 800
local MAX_PARTICLES = 1000
-- model elements drawn (pooled models: a shell is a draw, not an entity); a 900 RPM gun keeps ~120 shells in the air and
-- on the ground
local MAX_MODELS = 512
-- the c_ viewmodels' $scale: the game's viewmodel shrunk about the eye
local VIEWMODEL_SCALE = 0.375
-- shells land on solid ground and water
local SHELL_MASK = bit.bor(MASK_SOLID, CONTENTS_WATER)
-- the most a first-person shell's resting shell inherits: the speed of a fall from the eye. The view shells' speed in
-- the camera's frame is stylized (~2x that as they land); MW2's own world shell lands at ~280 and bounces ~11 units
local INHERIT_SPEED_MAX = math.sqrt(2 * GRAVITY * 64)
-- Source surface materials -> the games' resting-effect surfaces
local SURFACES = {[MAT_DIRT] = "dirt", [MAT_GRASS] = "grass", [MAT_FOLIAGE] = "grass", [MAT_METAL] = "metalthick",
    [MAT_GRATE] = "metalthin", [MAT_VENT] = "metalthin", [MAT_WOOD] = "wood", [MAT_SAND] = "sand", [MAT_SNOW] = "snow",
    [MAT_SLOSH] = "mud"}
local EXTRA_DATA = {"sentry.json", "shells_iw4.json", "shells_iw6.json", "shells_iw7.json", "strobe_iw6.json", "minigun_iw6.json",
    "pap_t5.json", "tesla_t4.json", "flame_t4.json"}
-- one-shot sounds in an effect
local SOUND_LEVEL, SOUND_VOLUME = 55, 0.35

-- Cost controls. Ghosts drew these on a deferred renderer at up to ~900 RPM; Source pays per
-- world dynamic light (it rebuilds the lightmaps under it) and per refraction (a full-screen
-- copy), and the Death Machine fires at 2000 RPM:
--  * one muzzle light per weapon, its radius capped like HL2's own muzzle lights (Ghosts'
--    lights reach 900 units and would relight whole rooms every shot)
--  * the lingering elements (smoke, heat bulge) spawn at most every LINGER_INTERVAL per
--    weapon (~850 RPM, a Ghosts LMG): faster guns keep every flash, not every puff
--  * at most one refraction copy per frame, none for bulges too far away to see
--  * other players' flashes spawn only within range and in front of the camera
--  * fill: Ghosts' first-person smoke puffs are large and sit right in front of the camera;
--    rapid semi-auto fire stacked ~5 full screens of them per frame. Only the newest shots'
--    smoke is kept per weapon (older puffs fade out quickly), and quads too faint to see
--    aren't drawn
local LINGER_MS = 90                -- elements living this long stay behind as smoke
local LINGER_INTERVAL = 0.07
local SMOKE_FADE = 0.2              -- seconds an evicted shot's smoke takes to fade out
local ALPHA_CULL = 0.006            -- quads fainter than this aren't drawn
local LIGHT_RANGE = 2048            -- no muzzle lights from shooters further than this
local REFRACT_RANGE = 1024
local LIGHT_BASE = 0x6D77           -- DynamicLight ids reserved for muzzle lights
local LIGHT_SLOTS = 64

-- FxElemDef flags
local RUN_MASK = 0x1C0
local RUN_RELATIVE_TO_EFFECT = 0x80
local SPAWN_SHAPE_MASK = 0x30
local SPAWN_SPHERE = 0x10 -- otherwise a cylinder
local DIE_ON_TOUCH = 0x200
local HAS_GRAVITY = 0x4000000
local NONUNIFORM_SCALE = 0x10000000
-- FxElemAtlas behaviour
local ATLAS_START_MASK = 3
local ATLAS_START_RANDOM = 1
local ATLAS_START_INDEXED = 2
local ATLAS_PLAY_OVER_LIFE = 4
local ATLAS_LOOP_ONLY_N_TIMES = 8

local KIND_BLEND, KIND_ADD, KIND_REFRACT = 0, 1, 2
local ADDITIVE = {
    vfx_muzzle_flash_side_a_anim = true, vfx_muzzle_flash_side_b_anim = true,
    vfx_muzzle_flash_side_c_anim = true, vfx_muzzle_flash_side_d_anim = true,
    vfx_muzzle_flash_view_atlas = true, vfx_muzzle_glow = true
}
local REFRACT = {vfx_distort_bulge_slight_soft = true}

local cvEnable = CreateClientConVar("mwc_ghostsfx", "1", true, false, "Draw the Ghosts muzzle effects")
-- the guns' heat distortion is a choice, off by default (USER); the sentry's always draws
local cvDistortion = CreateClientConVar("mwc_ghostsfx_heat_distortion", "0", true, false,
    "Draw the heat distortion off Ghosts guns' muzzles (the sentry turret's always draws)")
local cvLights = CreateClientConVar("mwc_ghostsfx_lights", "1", true, false, "Ghosts muzzle flashes light the scene")
local cvLightRadius = CreateClientConVar("mwc_ghostsfx_light_radius", "256", true, false,
    "Largest muzzle light radius (Ghosts uses up to 900; big world lights are expensive in Source)")
local cvRange = CreateClientConVar("mwc_ghostsfx_range", "4096", true, false,
    "Other players' muzzle effects further than this don't spawn")
-- 4 recent shots halves rapid semi-auto fill (5.1 -> 2.6 screens per frame, measured) and
-- still covers over a second of smoke at a normal firing pace
local cvSmokeShots = CreateClientConVar("mwc_ghostsfx_smoke_shots", "4", true, false,
    "Smoke kept from this many recent shots per weapon (0 = all, as in Ghosts)")
local cvShells = CreateClientConVar("mwc_ghostsfx_shells", "1", true, false,
    "Draw the games' spent shells (MW2's, Ghosts', Infinite Warfare's)")
local cvMaxShells = CreateClientConVar("mwc_ghostsfx_max_shells", "32", true, false,
    "Maximum active spent shell models drawn at once", 0, 128)
local cvShellBlur = CreateClientConVar("mwc_ghostsfx_shell_blur", "0", true, false,
    "Draw MW2's 5x motion-blur duplicate shell models in first person (expensive)", 0, 1)
local cvMaxLights = CreateClientConVar("mwc_ghostsfx_max_lights", "1", true, false,
    "Maximum simultaneous muzzle dynamic lights (0 = unlimited, 1 = fastest)", 0, 8)

local SKIPPED_TARGETS = {_rt_waterreflection = true, _rt_waterrefraction = true}
local SHELL_DRAW_RANGE_SQR = 450 * 450
local SHELL_STEP_INTERVAL = 1 / 60
local LIGHT_UPDATE_INTERVAL = 1 / 60
local nextLightUpdate = 0
local shellOpt = {
    remoteRangeSqr = 500 * 500,
    remoteInterval = 0.075,
    maxRemote = 12,
    maxResting = 24,
    remoteCount = 0,
    resting = {},
    remoteNext = setmetatable({}, {__mode = "k"}),
    list = {},
    pool = {},
    count = 0,
    -- Native C++ VPhysics shell pool (C_PhysPropClientside)
    physActive = {},
    physRemoteCount = 0,
    specs = {},
    defaultStartAng = Angle(0, 180, 0),
    nextSound = 0,
    nextCleanup = 0,
    soundRangeSqr = 260 * 260,
    shellLife = 4.5,
    -- Global world-smoke budget and distance LOD across all remote shooters
    worldSmoke = {},
    maxWorldSmoke = 6,
    smokeRange = 1024,
}

local meshPos, meshNrm, meshTanS, meshTanT, meshUV, meshCol, meshAdv =
    mesh.Position, mesh.Normal, mesh.TangentS, mesh.TangentT, mesh.TexCoord, mesh.Color, mesh.AdvanceVertex
local meshBegin, meshEnd, renderSetMat = mesh.Begin, mesh.End, render.SetMaterial
local getUnPredTime, getCurTime, getFrameNum = UnPredictedCurTime, CurTime, FrameNumber

local floor, min, max, sqrt, random = math.floor, math.min, math.max, math.sqrt, math.random
local band = bit.band
local cos, sin, tan, rad = math.cos, math.sin, math.tan, math.rad

local defs
local materialInfo = {}
local warm = {cache = {}, mats = {}, models = {}, matsPerFrame = 6}
local view, world = {}, {}      -- live particles by draw pass
local loops = {}                -- bounded looping-emitter jobs, not random one-shot counts
local pending = {}              -- delayed spawns {time, inst, el}
local lights = {}               -- source -> live light particle
local lightSlot = setmetatable({}, {__mode = "k"}) -- source -> DynamicLight id
local nextLightSlot = 0
local lingerNext = setmetatable({}, {__mode = "k"})
local smokeShots = setmetatable({}, {__mode = "k"}) -- source -> recent shots with smoke, oldest first
local count = 0
local passStamp = 0
local refractFrame = -1
-- the viewmodel pass's camera, for moving first-person spawns into the world, and the world pass's FOV
local vmFov, vmOx, vmOy, vmOz, vmFx, vmFy, vmFz = 64, 0, 0, 0, 1, 0, 0
local worldFov = 90
-- the camera the viewmodel pass draws from (the view's own, in first person): EyePos() and EyeAngles() are only
-- reliable inside render hooks, and shells start from net messages
local camOrigin, camAngles = Vector(), Angle()
-- one clientside model per model path, drawn for every particle using it
local modelPool = {}
-- the first-person shells in flight, drawn with the gun (DrawViewShells) through models of their own: in the viewmodel's
-- render group and render mode (with the default one a model fails the depth test against the gun)
local viewModelPool = {}
local flying = {}

local function rnd(r) return r[1] + random() * r[2] end

-- per-element constants, resolved once
local function prepare(el)
    local f = el.f
    el.follow = band(f, RUN_MASK) == RUN_RELATIVE_TO_EFFECT
    el.gravity = band(f, HAS_GRAVITY) ~= 0
    el.nonuniform = band(f, NONUNIFORM_SCALE) ~= 0
    el.lingers = not el.extended and el.t ~= "r" and el.t ~= "l" and not el.follow and el.lf[1] >= LINGER_MS
    el.kn = el.k and #el.k - 1 or 0
    el.vn = el.v and #el.v - 1 or 0
    local at = el.at
    el.frames = at[7]
    el.cols, el.rows = at[5], at[6]
    el.startMode = band(at[1], ATLAS_START_MASK)
    el.overLife = band(at[1], ATLAS_PLAY_OVER_LIFE) ~= 0
    el.loopN = band(at[1], ATLAS_LOOP_ONLY_N_TIMES) ~= 0
    el.loops = max(at[4], 1)
    if el.m then
        el.mats, el.kinds, el.eyeOffsets, el.falloffs, el.softs = {}, {}, {}, {}, {}
        for i, name in ipairs(el.m) do
            local path = MATERIAL_ROOT .. name
            local mat = warm.cache[path]
            if not mat then
                mat = Material(path)
                warm.cache[path] = mat
                warm.mats[#warm.mats + 1] = mat
            end
            local info = materialInfo[name]
            el.softs[i] = info and info.soft and mwc_soft_sprites.Create(path, info.soft) or false
            el.mats[i] = el.softs[i] and el.softs[i].mat or mat
            el.kinds[i] = (ADDITIVE[name] or info and info.kind == "add") and KIND_ADD
                or (REFRACT[name] or info and info.kind == "refract") and KIND_REFRACT or KIND_BLEND
            el.eyeOffsets[i] = info and info.eyeOffset or 0
            el.falloffs[i] = info and info.falloff or false
            el.lingers = el.lingers or REFRACT[name] ~= nil
        end
    end
end

local function queueShellModels()
    if not defs or not cvShells:GetBool() then return end
    local seen = {}
    for _, path in pairs(defs.models) do
        if isstring(path) and not seen[path] and not IsValid(modelPool[path]) then
            seen[path] = true
            warm.models[#warm.models + 1] = path
        end
    end
end

local function loadDefs()
    if defs ~= nil then return defs end
    local raw = file.Read(DATA_PATH, "GAME")
    defs = raw and util.JSONToTable(raw) or {fx = {}}
    if not raw then ErrorNoHalt("[mwc_ghostsfx] missing " .. DATA_PATH .. "\n") end
    defs.models, defs.sounds = {}, {}
    -- the sentry's effects, the games' shells, the Ghosts Vector's strobe and Black Ops 1's upgraded flashes, each
    -- from whichever add-on ships it
    for _, name in ipairs(EXTRA_DATA) do
        local extra = file.Read("data_static/mwc_ghostsfx/" .. name, "GAME")
        extra = extra and util.JSONToTable(extra)
        if extra and extra.version == 2 then
            for key, def in pairs(extra.fx) do defs.fx[key] = def end
            for key, info in pairs(extra.materialInfo or {}) do materialInfo[key] = info end
            for key, model in pairs(extra.models or {}) do defs.models[key] = model end
            for key, snd in pairs(extra.sounds or {}) do defs.sounds[key] = snd end
        end
    end
    for _, def in pairs(defs.fx) do
        for _, el in ipairs(def.e) do prepare(el) end
    end
    queueShellModels()
    return defs
end

-- Loads the effect data now and warms materials/shell models over the next frames, so the first shot doesn't stall
function Preload()
    if cvEnable:GetBool() then loadDefs() end
end

hook.Add("InitPostEntity", "mwc_ghostsfx_preload", Preload)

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

-- Frames: an effect's transform, refreshed at most once per draw pass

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

-- a point on a bone a BuildBonePositions callback moves (an akimbo left gun's muzzle): the bone's own matrix, where
-- GetAttachment would give the clip's pose (mwc_utils.MovedAttachmentBone)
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

-- a frame held in the camera's frame: it moves with the view
local function cameraUpdate(fr)
    local pos, ang = LocalToWorld(fr.localPos, fr.localAng, camOrigin, camAngles)
    setFrame(fr, pos, ang)
end

local function copyFrame(src, x, y, z)
    return {
        ok = true, update = staticUpdate, stamp = passStamp,
        px = x, py = y, pz = z,
        fx = src.fx, fy = src.fy, fz = src.fz, lx = src.lx, ly = src.ly, lz = src.lz,
        ux = src.ux, uy = src.uy, uz = src.uz
    }
end

-- first-person point -> the world point that appears at the same spot on screen
local function viewToWorld(x, y, z)
    local k = tan(rad(render.GetViewSetup().fov * 0.5)) / tan(rad(vmFov * 0.5))
    local rx, ry, rz = x - vmOx, y - vmOy, z - vmOz
    local depth = rx * vmFx + ry * vmFy + rz * vmFz
    local dx, dy, dz = vmFx * depth, vmFy * depth, vmFz * depth
    return vmOx + dx + (rx - dx) * k, vmOy + dy + (ry - dy) * k, vmOz + dz + (rz - dz) * k
end

local vmToWorldScratch, worldToVmScratch = Vector(), Vector()

-- a point on the viewmodel -> the world point that shows at the same spot and at the same size next to the gun: depth
-- and offsets divided by the viewmodel's scale, the depth also by the ratio of the FOVs (the gun's is narrower)
local function viewmodelToWorld(pos)
    local rx, ry, rz = pos.x - vmOx, pos.y - vmOy, pos.z - vmOz
    local depth = rx * vmFx + ry * vmFy + rz * vmFz
    local k = tan(rad(worldFov * 0.5)) / tan(rad(vmFov * 0.5))
    local dx, dy, dz = vmFx * depth, vmFy * depth, vmFz * depth
    local invScale = 1 / VIEWMODEL_SCALE
    local depthTerm = depth / k
    vmToWorldScratch:SetUnpacked(
        vmOx + (vmFx * depthTerm + (rx - dx)) * invScale,
        vmOy + (vmFy * depthTerm + (ry - dy)) * invScale,
        vmOz + (vmFz * depthTerm + (rz - dz)) * invScale
    )
    return vmToWorldScratch
end

-- and back: where a first-person shell in the world is drawn in the viewmodel's pass, at VIEWMODEL_SCALE
local function worldToViewmodelXYZ(px, py, pz)
    local rx, ry, rz = px - vmOx, py - vmOy, pz - vmOz
    local depth = rx * vmFx + ry * vmFy + rz * vmFz
    local k = tan(rad(worldFov * 0.5)) / tan(rad(vmFov * 0.5))
    local dx, dy, dz = vmFx * depth, vmFy * depth, vmFz * depth
    local depthTerm = depth * k
    worldToVmScratch:SetUnpacked(
        vmOx + (vmFx * depthTerm + (rx - dx)) * VIEWMODEL_SCALE,
        vmOy + (vmFy * depthTerm + (ry - dy)) * VIEWMODEL_SCALE,
        vmOz + (vmFz * depthTerm + (rz - dz)) * VIEWMODEL_SCALE
    )
    return worldToVmScratch
end

-- the resting effect for a shell landing on what tr hit: the game's take for that surface where it has one
local function impactEffect(name, tr)
    local surface = band(tr.Contents, CONTENTS_WATER) ~= 0 and "water" or SURFACES[tr.MatType]
    local take = surface and name .. "_" .. surface
    return take and defs.fx[take] and take or name
end

local function pooledModel(path)
    local ent = modelPool[path]
    if IsValid(ent) then return ent end
    ent = ClientsideModel(path, RENDERGROUP_TRANSLUCENT)
    if not IsValid(ent) then return end
    ent:SetNoDraw(true)
    ent:DrawShadow(false)
    ent:DestroyShadow()
    ---@diagnostic disable-next-line: param-type-mismatch
    ent:RemoveEFlags(EFL_USE_PARTITION_WHEN_NOT_SOLID)
    modelPool[path] = ent
    return ent
end

local function playSound(snd, pos)
    if istable(snd) then
        local volume = snd.vol and snd.vol[1] + random() * (snd.vol[2] - snd.vol[1]) or SOUND_VOLUME
        local pitch = snd.pitch and snd.pitch[1] + random() * (snd.pitch[2] - snd.pitch[1]) or 1
        sound.Play(snd.files[random(#snd.files)], pos, SOUND_LEVEL, pitch * 100, volume)
    else
        sound.Play(snd, pos, SOUND_LEVEL, 100, SOUND_VOLUME)
    end
end

-- Spawning

local startEffect
local extendedInit, extendedPosition, extendedVelocity, extendedStep, releaseParticle, drawModelParticle, runnerFrame
local modelCount = 0

function shellOpt.isOwnSource(source)
    if not IsValid(source) then return false end
    local lp = LocalPlayer()
    if source == lp then return true end
    return source.GetOwner and source:GetOwner() == lp or false
end

function shellOpt.evictOldestResting()
    local resting = shellOpt.resting
    while #resting > 0 do
        local old = table.remove(resting, 1)
        if old and not old.died and old.model then
            old.died = true
            return true
        end
    end
    return false
end

function shellOpt.order(a, b) return a.key < b.key end

function shellOpt.nonBlurModelPath(assetKey)
    if not assetKey or not defs or not defs.models then return nil end
    local baseKey = string.gsub(assetKey, "_blur$", "")
    return defs.models[baseKey] or defs.models[assetKey]
end

function shellOpt.collectRestingSounds(impName)
    local sounds = {}
    if not impName or not defs or not defs.fx or not defs.sounds then return sounds end
    local function findSound(fxName)
        local d = defs.fx[fxName]
        if not d or not d.e then return nil end
        for _, el in ipairs(d.e) do
            if el.t == "s" and el.assets and el.assets[1] then
                return defs.sounds[el.assets[1]]
            end
        end
        return nil
    end
    sounds.default = findSound(impName)
    for _, surf in pairs(SURFACES) do
        if not sounds[surf] then
            sounds[surf] = findSound(impName .. "_" .. surf)
        end
    end
    sounds.water = findSound(impName .. "_water")
    return sounds
end

function shellOpt.inferWorldRestingName(fxName, modelPath)
    if not fxName then return nil end
    local prefix = string.match(fxName, "^(iw%d+):")
    if not prefix then return nil end
    local base = prefix == "iw4" and "iw4:shellejects/" or (prefix .. ":fx/shellejects/")
    local suffix = "rifle_resting"
    if modelPath and string.find(modelPath, "bullet_chain", 1, true) then
        suffix = "saw_link_resting"
    elseif modelPath and string.find(modelPath, "shotgun", 1, true) then
        suffix = "shotgun_resting"
    elseif modelPath and string.find(modelPath, "pistol", 1, true) then
        suffix = "pistol_resting"
    end
    local candidate = base .. suffix
    if prefix == "iw4" or (defs and defs.fx and defs.fx[candidate]) then
        return candidate
    end
    local fallback = prefix .. ":fx/shellejects/rifle_resting"
    if defs and defs.fx and defs.fx[fallback] then return fallback end
    return nil
end

function shellOpt.resolveSpec(name)
    local cached = shellOpt.specs[name]
    if cached ~= nil then return cached end
    local out = {}
    local fxTable = defs and defs.fx
    local def = fxTable and fxTable[name]
    if not fxTable or not def or not def.e then
        shellOpt.specs[name] = false
        return false
    end

    local function extractItem(fxName, depth)
        if depth > 4 then return end
        local d = fxTable[fxName]
        if not d or not d.e then return end
        local modelDone = false
        for _, el in ipairs(d.e) do
            if el.t == "m" and not modelDone and el.assets and el.assets[1] then
                local imp = el.imp
                local modelPath = shellOpt.nonBlurModelPath(el.assets[1])
                local impDef = imp and fxTable[imp]
                if impDef and impDef.e then
                    for _, re in ipairs(impDef.e) do
                        if re.t == "m" and re.assets and re.assets[1] then
                            modelPath = shellOpt.nonBlurModelPath(re.assets[1]) or modelPath
                            break
                        end
                    end
                end
                if modelPath then
                    local impName = imp or shellOpt.inferWorldRestingName(fxName, modelPath)
                    local isShotgun = string.find(modelPath, "shotgun", 1, true) ~= nil
                    local isLink = string.find(modelPath, "bullet_chain", 1, true) ~= nil
                    local v0x = (el.v and el.v[1] and el.v[1][7]) or 0.1
                    local baseSpd = math.Clamp(math.abs(v0x) * 1000, 30, 140)
                    local startAng = shellOpt.defaultStartAng
                    if el.ang then
                        local ap = (el.ang[1] and el.ang[1][1]) or 0
                        local ay = (el.ang[2] and el.ang[2][1]) or 0
                        local ar = (el.ang[3] and el.ang[3][1]) or 0
                        startAng = Angle(math.deg(ap), math.deg(ay), math.deg(ar))
                    end
                    out[#out + 1] = {
                        model = modelPath,
                        startAng = startAng,
                        mins = isShotgun and Vector(-0.45, -1.1, -0.45)
                            or isLink and Vector(-0.5, -0.7, -0.3)
                            or Vector(-0.35, -0.85, -0.35),
                        maxs = isShotgun and Vector(0.45, 1.1, 0.45)
                            or isLink and Vector(0.5, 0.7, 0.3)
                            or Vector(0.35, 0.85, 0.35),
                        speedMin = isLink and 32 or math.max(baseSpd * 0.85, 75),
                        speedMax = isLink and 58 or math.max(baseSpd * 1.25, 115),
                        upMin = isLink and 18 or 22,
                        upMax = isLink and 38 or 48,
                        sounds = shellOpt.collectRestingSounds(impName),
                    }
                    modelDone = true
                end
            elseif el.t == "r" and el.fx and el.fx[1] then
                local before = #out
                extractItem(el.fx[1], depth + 1)
                if #out > before and el.imp and (not out[#out].sounds or not out[#out].sounds.default) then
                    out[#out].sounds = shellOpt.collectRestingSounds(el.imp)
                end
            end
        end
    end

    extractItem(name, 0)
    if #out == 0 then
        shellOpt.specs[name] = false
        return false
    end
    shellOpt.specs[name] = out
    return out
end

function shellOpt.onCollide(ent, data)
    if not IsValid(ent) or not data or data.Speed < 22 then return end
    local bounces = (ent._mwcBounces or 0) + 1
    ent._mwcBounces = bounces

    if bounces <= 2 then
        local now = getUnPredTime()
        if now >= shellOpt.nextSound then
            local spec = ent._mwcSpec
            if spec and spec.sounds then
                local canHear = not ent._mwcRemote
                if not canHear then
                    local eye = EyePos()
                    local hp = data.HitPos
                    local dx, dy, dz = hp.x - eye.x, hp.y - eye.y, hp.z - eye.z
                    canHear = (dx * dx + dy * dy + dz * dz) <= shellOpt.soundRangeSqr
                end
                if canHear then
                    local sd = data.TheirSurfaceProps and util.GetSurfaceData(data.TheirSurfaceProps)
                    local surf = sd and SURFACES[sd.material]
                    local snd = (surf and spec.sounds[surf]) or spec.sounds.default
                    if snd then
                        shellOpt.nextSound = now + 0.035
                        playSound(snd, data.HitPos)
                    end
                end
            end
        end
    elseif data.Speed < 35 then
        local phys = ent:GetPhysicsObject()
        if IsValid(phys) then phys:Sleep() end
    end
end

function shellOpt.spawnPhys(spec, pos, ang, vel, spin, isRemote, now)
    local maxShells = min(64, max(0, cvMaxShells:GetInt()))
    if maxShells <= 0 then return end

    local active = shellOpt.physActive
    local recycleIdx

    if isRemote and shellOpt.physRemoteCount >= shellOpt.maxRemote then
        for i = 1, #active do
            if active[i].remote then
                recycleIdx = i
                break
            end
        end
        if not recycleIdx then return end
    elseif #active >= maxShells then
        if not isRemote then
            for i = 1, #active do
                if active[i].remote then
                    recycleIdx = i
                    break
                end
            end
        end
        recycleIdx = recycleIdx or 1
    end

    local ent
    if recycleIdx then
        local old = table.remove(active, recycleIdx)
        if old then
            if old.remote then
                shellOpt.physRemoteCount = max(0, shellOpt.physRemoteCount - 1)
            end
            if IsValid(old.ent) then
                if old.ent._mwcModel == spec.model then
                    ent = old.ent
                else
                    old.ent:Remove()
                end
            end
        end
    end

    if not IsValid(ent) then
        ent = ents.CreateClientProp(spec.model)
        if not IsValid(ent) then return end
        ent:SetPos(pos)
        ent:SetAngles(ang)
        ent:Spawn()
        ent:DrawShadow(false)
        ent:DestroyShadow()
        ---@diagnostic disable-next-line: param-type-mismatch
        ent:SetCollisionGroup(COLLISION_GROUP_DEBRIS)
        ent:PhysicsInitBox(spec.mins, spec.maxs)
        ent:SetMoveType(MOVETYPE_VPHYSICS)
        ent:AddCallback("PhysicsCollide", shellOpt.onCollide)
        ent._mwcModel = spec.model
        local phys = ent:GetPhysicsObject()
        if IsValid(phys) then
            phys:SetMaterial("gmod_silent")
            phys:SetMass(0.05)
            phys:SetDamping(0.18, 0.35)
        end
    end

    ent._mwcSpec = spec
    ent._mwcBounces = 0
    ent._mwcRemote = isRemote

    local phys = ent:GetPhysicsObject()
    if IsValid(phys) then
        phys:SetPos(pos)
        phys:SetAngles(ang)
        phys:SetVelocity(vel)
        phys:SetAngleVelocityInstantaneous(spin)
        phys:Wake()
    else
        ent:SetPos(pos)
        ent:SetAngles(ang)
    end

    if isRemote then
        shellOpt.physRemoteCount = shellOpt.physRemoteCount + 1
    end
    active[#active + 1] = {ent = ent, die = now + shellOpt.shellLife, remote = isRemote}
end

function shellOpt.cleanupPhys(now, forceAll)
    local active = shellOpt.physActive
    local i = 1
    while i <= #active do
        local s = active[i]
        if forceAll or not IsValid(s.ent) or now >= s.die then
            if IsValid(s.ent) then s.ent:Remove() end
            if s.remote then
                shellOpt.physRemoteCount = max(0, shellOpt.physRemoteCount - 1)
            end
            table.remove(active, i)
        else
            i = i + 1
        end
    end
    if forceAll then
        shellOpt.physRemoteCount = 0
    end
end

local function stopped(inst)
    local control = inst.control or inst
    return control.stopped or control.attached and not IsValid(control.source)
end

local function position(fr, x, y, z)
    return Vector(fr.px + fr.fx * x + fr.lx * y + fr.ux * z,
        fr.py + fr.fy * x + fr.ly * y + fr.uy * z, fr.pz + fr.fz * x + fr.lz * y + fr.uz * z)
end

local function axes(fr, v)
    return Vector(fr.fx * v.x + fr.lx * v.y + fr.ux * v.z,
        fr.fy * v.x + fr.ly * v.y + fr.uy * v.z, fr.fz * v.x + fr.lz * v.y + fr.uz * v.z)
end

local function angleFrame(pos, ang)
    local f, l, u = ang:Forward(), -ang:Right(), ang:Up()
    return {ok = true, update = staticUpdate, px = pos.x, py = pos.y, pz = pos.z,
        fx = f.x, fy = f.y, fz = f.z, lx = l.x, ly = l.y, lz = l.z, ux = u.x, uy = u.y, uz = u.z}
end

local function offsetOrigin(el, scale)
    local x, y, z = rnd(el.o[1]) * scale, rnd(el.o[2]) * scale, rnd(el.o[3]) * scale
    if not el.extended then return x, y, z end
    -- a sphere or a cylinder along the effect's X
    local mode = band(el.f, SPAWN_SHAPE_MASK)
    if mode ~= 0 then
        local sphere = mode == SPAWN_SPHERE
        local theta = random() * math.pi * 2
        local radius = rnd(el.off[1]) * scale
        local axial = sphere and random() * 2 - 1 or rnd(el.off[2]) * scale
        local radial = sphere and sqrt(max(0, 1 - axial * axial)) * radius or radius
        x, y, z = x + (sphere and axial * radius or axial), y + cos(theta) * radial, z + sin(theta) * radial
    end
    return x, y, z
end

-- Black Ops 1 (T5) elements carry a few things Ghosts' don't: a camera distance range to spawn in (rg), alpha that fades
-- in away from the camera (nf) and out far from it (ff), a pivot (pv, in half extents), quads turned off the effect's
-- axes by random angles ("q", sa) and quads stretched ahead of their origin or behind it ("n", lead 1 or -1)
local t5 = {}

function t5.inRange(inst, fr, range)
    local eye = inst.view and camOrigin or EyePos()
    local dx, dy, dz = fr.px - eye.x, fr.py - eye.y, fr.pz - eye.z
    local dist = sqrt(dx * dx + dy * dy + dz * dz)
    return dist >= range[1] and dist <= range[1] + range[2]
end

function t5.distanceFade(el, dist)
    local near, far = el.nf, el.ff
    local fade = 1
    if near then fade = min(fade, max(dist - near[1], 0) / near[2]) end
    if far then fade = min(fade, 1 - max(dist - far[1], 0) / far[2]) end
    return max(fade, 0)
end

-- the turned quad's axes, in the effect's (forward, left, up)
function t5.spawnAxes(p, angles)
    local ang = Angle(math.deg(rnd(angles[1])), math.deg(rnd(angles[2])), math.deg(rnd(angles[3])))
    p.left, p.up = -ang:Right(), ang:Up()
end

-- the flames whose plane turns away from the camera lose up to half their colour and alpha
function t5.falloff(parms, ax, ay, az, bx, by, bz, vx, vy, vz)
    local nx, ny, nz = ay * bz - az * by, az * bx - ax * bz, ax * by - ay * bx
    local dot = nx * vx + ny * vy + nz * vz
    local len2 = (nx * nx + ny * ny + nz * nz) * (vx * vx + vy * vy + vz * vz)
    if len2 <= 0 then return 1 end
    return 0.5 + 0.5 * math.Clamp(dot * dot / len2 * parms[1] + parms[2], 0, 1)
end

local function spawnElement(inst, el, now, sparkIndex)
    local fr = inst.frame
    if stopped(inst) or not frameValid(fr) then return end
    -- A fountain is a collection of independently moving sparks, not one giant sprite.
    if el.t == "f" and not sparkIndex then
        for i = 1, min(el.sf.sparkCount, MAX_PARTICLES - count) do spawnElement(inst, el, now, i) end
        return
    end
    if el.lingers and not inst.linger then return end
    if el.rg and not t5.inRange(inst, fr, el.rg) then return end
    local scale = inst.scale
    local ox, oy, oz = offsetOrigin(el, scale)
    if el.extended and not el.motionFlags.spawnRelativeToEffect then
        -- Origins on these runners are world-space offsets; retain the emitter orientation.
        local v = Vector(ox, oy, oz)
        ox = v:Dot(Vector(fr.fx, fr.fy, fr.fz))
        oy = v:Dot(Vector(fr.lx, fr.ly, fr.lz))
        oz = v:Dot(Vector(fr.ux, fr.uy, fr.uz))
    end
    if el.t == "s" then
        local snd = defs.sounds[el.assets[random(#el.assets)]]
        if snd then playSound(snd, position(fr, ox, oy, oz)) end
        return
    end

    if el.t == "r" then
        local child
        if el.extended then
            child = runnerFrame(inst, el, fr, ox, oy, oz, now)
        elseif el.follow then
            child = {parent = fr, ox = ox, oy = oy, oz = oz, update = childUpdate}
        else
            child = copyFrame(fr,
                fr.px + fr.fx * ox + fr.lx * oy + fr.ux * oz,
                fr.py + fr.fy * ox + fr.ly * oy + fr.uy * oz,
                fr.pz + fr.fz * ox + fr.lz * oy + fr.uz * oz)
        end
        startEffect(el.fx[random(#el.fx)], {
            frame = child, view = inst.view, scale = scale, source = inst.source, follows = inst.follows,
            linger = inst.linger, lit = inst.lit, shot = inst.shot, control = inst.control or inst
        }, now)
        return
    end

    if count >= MAX_PARTICLES then return end
    -- a life that can come out negative is a chance not to show at all (the embers off World at War's flamethrower)
    local life = rnd(el.lf)
    if life < 0 then return end
    life = max(life, 1)
    local p = {
        el = el, born = now, life = life / 1000, lifeMs = life, scale = scale,
        control = inst.control or inst, source = inst.source, sparkIndex = sparkIndex,
        ox = ox, oy = oy, oz = oz,
        rvx = random(), rvy = random(), rvz = random(),
        rc = random(), ra = random(), rs0 = random(), rrot = random(),
        rot0 = rnd(el.r0), grav = el.gravity and rnd(el.g) * GRAVITY or 0
    }
    p.rs1 = el.nonuniform and random() or p.rs0

    if el.t == "l" then
        if not cvLights:GetBool() or not inst.lit then return end
        p.frame = fr
        p.view = inst.view
        local src = el.extended and p.control or inst.source
        local slot = lightSlot[src]
        if not slot then
            nextLightSlot = (nextLightSlot + 1) % LIGHT_SLOTS
            slot = LIGHT_BASE + nextLightSlot
            lightSlot[src] = slot
        end
        p.lightId = slot
        lights[src] = p      -- a new shot takes over the weapon's light
        return
    end

    if el.t == "m" then
        if inst.follows and not cvShellBlur:GetBool() then
            local ctrl = inst.control or inst
            if ctrl.spawnedShell then return end
            ctrl.spawnedShell = true
        end
        local isRemote = not inst.follows and not shellOpt.isOwnSource(inst.source)
        if isRemote and shellOpt.remoteCount >= shellOpt.maxRemote then return end
        local maxModels = min(MAX_MODELS, max(0, cvMaxShells:GetInt()))
        if maxModels <= 0 then return end
        if modelCount >= maxModels then
            if isRemote or not shellOpt.evictOldestResting() then return end
        end
        local path = defs.models[el.assets[random(#el.assets)]]
        if not path then return end
        p.model = pooledModel(path)
        if not p.model then return end
        p.modelKey = path
        modelCount = modelCount + 1
        if isRemote then
            p.remoteModel = true
            shellOpt.remoteCount = shellOpt.remoteCount + 1
        end
    else
        local pick = random(#el.mats)
        p.mat, p.kind = el.mats[pick], el.kinds[pick]
        p.eyeOffset = el.eyeOffsets[pick]
        p.falloff = el.falloffs[pick]
        p.soft = el.softs[pick]
        if el.t == "q" then t5.spawnAxes(p, el.sa) end
    end
    local frames = el.frames
    p.frame0 = el.startMode == ATLAS_START_RANDOM and random(0, frames - 1)
        or el.startMode == ATLAS_START_INDEXED and el.at[2] % frames or 0

    local list
    if el.follow and (el.t ~= "f" and el.t ~= "m" or inst.follows) then
        -- a first-person shell flies with its (camera-held) frame
        p.frame = fr
        p.follows = el.t == "m" or nil
        list = inst.view and view or world
    else
        -- stays where it spawned: freeze the frame (moved into the world if first-person)
        local x, y, z = fr.px, fr.py, fr.pz
        if inst.view then x, y, z = viewToWorld(x, y, z) end
        p.frame = copyFrame(fr, x, y, z)
        list = world
    end

    if el.extended then extendedInit(p, inst) end

    if el.lit == 1 then
        local c = render.GetLightColor(Vector(fr.px, fr.py, fr.pz))
        p.tr, p.tg, p.tb = min(c.x, 1), min(c.y, 1), min(c.z, 1)
    end

    if el.lingers and inst.shot then
        p.shot = inst.shot
        p.shot.live = p.shot.live + 1
    end

    count = count + 1
    list[#list + 1] = p
end

-- inst: {frame, view, scale, source, linger (spawn smoke this shot), lit (spawn lights)}
function startEffect(name, inst, now)
    local def = defs.fx[name]
    if not def then return end
    for _, el in ipairs(def.e) do
        if el.mode == "looping" then
            local interval = max(el.n[1], 1) / 1000
            local first = now + rnd(el.d) / 1000
            local finish = now + (def.loopLife or 0) / 1000
            local limit = max(floor(el.n[2]), 0)
            if limit > 0 and first <= finish then
                loops[#loops + 1] = {time = first, interval = interval, remaining = limit,
                    finish = finish, inst = inst, el = el}
            end
        else
            local n = floor(rnd(el.n) + 0.5)
            for _ = 1, min(n, MAX_PARTICLES) do
                local delay = rnd(el.d) / 1000
                if delay <= 0 then
                    spawnElement(inst, el, now)
                else
                    pending[#pending + 1] = {now + delay, inst, el}
                end
            end
        end
    end
end

local function inFront(x, y, z, radius)
    local eye = EyePos()
    local dx, dy, dz = x - eye.x, y - eye.y, z - eye.z
    local dist = sqrt(dx * dx + dy * dy + dz * dz)
    if dist > cvRange:GetFloat() then return false, dist end
    local f = EyeAngles():Forward()
    return dist <= radius or dx * f.x + dy * f.y + dz * f.z > -radius, dist
end

-- plays `name` on an attachment; view = drawn with the viewmodel; source = whose effect it
-- is (one light and one smoke cadence per source)
function Play(name, ent, attachment, isView, scale, source)
    if not cvEnable:GetBool() then return end
    local loaded = loadDefs()
    local def = loaded and loaded.fx and loaded.fx[name]
    if not def then return end
    local fr
    local bone, offset = mwc_utils.MovedAttachmentBone(ent, attachment)
    if bone then
        fr = {ent = ent, bone = bone, offset = offset, update = boneUpdate, px = 0, py = 0, pz = 0}
    else
        local e, id = findAttachment(ent, attachment)
        if not id then return end
        fr = {ent = e, id = id, update = attachmentUpdate, px = 0, py = 0, pz = 0}
    end
    if not frameValid(fr) then return end
    source = source or ent

    local lit = true
    local smokeDist = 0
    if not isView then
        local visible, dist = inFront(fr.px, fr.py, fr.pz, def.r or 256)
        if not visible then return end
        lit = dist <= LIGHT_RANGE
        smokeDist = dist
    end

    local now = UnPredictedCurTime()
    local linger = (isView or smokeDist <= shellOpt.smokeRange) and now >= (lingerNext[source] or 0)
    local shot
    if linger and not def.e[1].extended then
        lingerNext[source] = now + LINGER_INTERVAL
        shot = {live = 0, born = now}
        local shots = smokeShots[source]
        if not shots then
            shots = {}
            smokeShots[source] = shots
        end
        -- forget shots whose smoke is gone, then fade the oldest beyond the budget
        while shots[1] and shots[1].live <= 0 and now - shots[1].born > 0.1 do table.remove(shots, 1) end
        shots[#shots + 1] = shot
        local keep = cvSmokeShots:GetInt()
        if keep > 0 then
            local kept = 0
            for i = #shots, 1, -1 do
                local s = shots[i]
                if not s.fade then
                    kept = kept + 1
                    if kept > keep then s.fade = now end
                end
            end
        end
        -- Global cap on simultaneous world smoke shots across all remote shooters
        if not isView then
            local ws = shellOpt.worldSmoke
            while ws[1] and ws[1].live <= 0 and now - ws[1].born > 0.1 do table.remove(ws, 1) end
            ws[#ws + 1] = shot
            local keptWorld = 0
            for i = #ws, 1, -1 do
                local s = ws[i]
                if not s.fade then
                    keptWorld = keptWorld + 1
                    if keptWorld > shellOpt.maxWorldSmoke then s.fade = now end
                end
            end
        end
    end
    local inst = {frame = fr, view = isView, scale = scale or 1, source = source,
        linger = linger, lit = lit, shot = shot, attached = true}
    startEffect(name, inst, now)
    return inst
end

-- Stops future emissions; kill also removes this handle's visible particles and light.
function Stop(handle, kill)
    if not handle then return end
    handle.stopped, handle.kill = true, kill == true
end

local function playInWorld(name, fr, scale, source, velocity, anywhere)
    if not cvEnable:GetBool() then return end
    local loaded = loadDefs()
    local def = loaded and loaded.fx and loaded.fx[name]
    if not def or not frameValid(fr) then return end
    local visible, dist = inFront(fr.px, fr.py, fr.pz, def.r or 256)
    if not visible and not anywhere then return end
    local inst = {frame = fr, view = false, scale = scale or 1, linger = true, lit = dist <= LIGHT_RANGE,
        velocity = velocity}
    inst.source = source or inst
    startEffect(name, inst, UnPredictedCurTime())
    return inst
end

-- velocity: what the effect's physics models start with on top of their own (a shell's resting shell drops in moving)
function PlayAt(name, pos, ang, scale, source, velocity)
    return playInWorld(name, angleFrame(pos, ang or angle_zero), scale, source, velocity)
end

local function followUpdate(fr)
    local pos, ang = fr.follow()
    if not pos then fr.ok = false return end
    setFrame(fr, pos, ang)
end

-- plays `name` on something without an attachment of its own (a bolt in flight, a body's bone): follow() gives its
-- position and angles now, or nil once it's gone. It may come into view later, so it always starts; Stop ends it
function PlayFollow(name, follow, scale, source)
    return playInWorld(name, {follow = follow, update = followUpdate, px = 0, py = 0, pz = 0}, scale, source, nil, true)
end
-- clients play world effects where they are
PlayWorld = PlayAt

-- A spent shell: spawned as a native C++ VPhysics clientside prop (C_PhysPropClientside) using the
-- game's own CoD shell .mdl and surface-matched clink sounds, avoiding per-frame Lua SetupBones/DrawModel
-- and util.TraceLine physics overhead.
function PlayShell(name, pos, ang, view, source)
    if not cvEnable:GetBool() or not cvShells:GetBool() then return end
    loadDefs()
    local specs = shellOpt.resolveSpec(name)
    if not specs then return end

    local now = getUnPredTime()
    local spawnPos, spawnAng, baseVel, isRemote
    if view then
        local wp = viewmodelToWorld(pos)
        local fwd = ang:Forward()
        spawnPos = Vector(wp.x + fwd.x * 1.5, wp.y + fwd.y * 1.5, wp.z + fwd.z * 1.5)
        spawnAng = ang
        local lp = LocalPlayer()
        baseVel = IsValid(lp) and lp:GetVelocity() * 0.85 or vector_origin
        isRemote = false
    else
        local own = shellOpt.isOwnSource(source)
        isRemote = not own
        if isRemote then
            local eye = EyePos()
            local dx, dy, dz = pos.x - eye.x, pos.y - eye.y, pos.z - eye.z
            if dx * dx + dy * dy + dz * dz > shellOpt.remoteRangeSqr then return end
            local key = source or name
            if now < (shellOpt.remoteNext[key] or 0) then return end
            shellOpt.remoteNext[key] = now + shellOpt.remoteInterval
        end
        if not inFront(pos.x, pos.y, pos.z, 256) then return end
        spawnPos = pos
        spawnAng = ang
        local owner = IsValid(source) and source.GetOwner and source:GetOwner()
        baseVel = IsValid(owner) and owner:GetVelocity() * 0.85 or vector_origin
    end

    local fwd, right, up = spawnAng:Forward(), spawnAng:Right(), spawnAng:Up()
    local speedScale = IsValid(source) and source.EjectSpeedScale or 1
    for i = 1, #specs do
        local spec = specs[i]
        local spd = (spec.speedMin + random() * (spec.speedMax - spec.speedMin)) * speedScale
        local side = (random() - 0.5) * 28 * speedScale
        local lift = (spec.upMin + random() * (spec.upMax - spec.upMin)) * speedScale
        local vel = Vector(
            baseVel.x + fwd.x * spd + right.x * side + up.x * lift,
            baseVel.y + fwd.y * spd + right.y * side + up.y * lift,
            baseVel.z + fwd.z * spd + right.z * side + up.z * lift
        )
        local spin = Vector((random() - 0.5) * 1100, (random() - 0.5) * 1600, (random() - 0.5) * 900)
        local _, modelAng = LocalToWorld(vector_origin, spec.startAng or shellOpt.defaultStartAng, vector_origin, spawnAng)
        shellOpt.spawnPhys(spec, spawnPos, modelAng, vel, spin, isRemote, now)
    end
end
net.Receive(NET_WORLD, function()
    local name, pos, ang = net.ReadString(), net.ReadVector(), net.ReadAngle()
    PlayAt(name, pos, ang)
end)

-- each akimbo left gun's own source, so the two guns keep their own light and smoke cadence. An attached effect stops
-- once its source isn't valid, so the source is valid while its weapon is; it holds the weapon weakly (as
-- mwc_iw7vfx's)
local LEFT_SOURCE = {__mode = "v", __index = {IsValid = function(source) return IsValid(source.weapon) end}}
local leftSources = setmetatable({}, {__mode = "k"})

-- left: an akimbo weapon's left gun, on its viewmodel's muzzle_le or its left world gun (GetLeftWorldModel)
function PlayWeaponFlash(weapon, left)
    local cfg = weapon.GhostsMuzzleFX
    if not cfg then return end
    local source = weapon
    if left then
        leftSources[weapon] = leftSources[weapon] or setmetatable({weapon = weapon}, LEFT_SOURCE)
        source = leftSources[weapon]
    end
    local owner = weapon:GetOwner()
    local firstPerson = IsValid(owner) and owner == LocalPlayer() and not owner:ShouldDrawLocalPlayer()
    local inst
    if firstPerson then
        local vm = weapon:GetViewModel()
        if not IsValid(vm) then return end
        local attachment = left and "muzzle_le" or cfg.ViewAttachment or "muzzle"
        inst = Play(effectName(weapon, true), vm, attachment, true, cfg.Scale, source)
    else
        local ent = weapon
        local attachment = cfg.WorldAttachment or "muzzle"
        if left then
            ent = weapon.GetLeftWorldModel and weapon:GetLeftWorldModel()
        elseif IsValid(weapon.MWBTPIK_Model) then
            ent = weapon.MWBTPIK_Model
            attachment = cfg.ViewAttachment or attachment
        end
        if not IsValid(ent) then return end
        inst = Play(effectName(weapon, false), ent, attachment, false, cfg.Scale, source)
    end
    -- a gun's effect: its heat distortion follows mwc_ghostsfx_heat_distortion (every particle's control is this root)
    if inst then inst.gun = true end
end

net.Receive(NET_FLASH, function()
    local weapon = net.ReadEntity()
    local left = net.ReadBool()
    if IsValid(weapon) and weapon.GhostsMuzzleFX then
        PlayWeaponFlash(weapon, left)
    end
end)

-- Evaluation (scalar maths: nothing is allocated per particle per frame)

-- lower sample index (1-based) and fraction for normalised time u over n intervals
local function sample(n, u)
    if n <= 0 then return 1, 0 end
    -- Spawn and draw clocks can straddle a time correction; even a slightly negative age would otherwise select
    -- sample 0.
    u = max(0, min(u, 1))
    local s = u * n
    local i = floor(s)
    if i >= n then i = n - 1 end
    return i + 1, s - i
end

-- visual state: r, g, b, alpha, hdr, rotation, size0, size1, scale
local function visual(p, el, u)
    local k = el.k
    local i, f = sample(el.kn, u)
    local a, b = k[i], k[i + 1] or k[i]
    local g = 1 - f
    local rc, ra, rs0, rs1 = p.rc, p.ra, p.rs0, p.rs1
    local r = (a[1] + (a[5] - a[1]) * rc) * g + (b[1] + (b[5] - b[1]) * rc) * f
    local gg = (a[2] + (a[6] - a[2]) * rc) * g + (b[2] + (b[6] - b[2]) * rc) * f
    local bb = (a[3] + (a[7] - a[3]) * rc) * g + (b[3] + (b[7] - b[3]) * rc) * f
    local alpha = (a[4] + (a[8] - a[4]) * ra) * g + (b[4] + (b[8] - b[4]) * ra) * f
    local hdr = (a[9] + (a[10] - a[9]) * rc) * g + (b[9] + (b[10] - b[9]) * rc) * f
    local rot = (a[11] + p.rrot * a[12]) * g + (b[11] + p.rrot * b[12]) * f
    local s0 = (a[13] + rs0 * a[14]) * g + (b[13] + rs0 * b[14]) * f
    local s1 = (a[15] + rs1 * a[16]) * g + (b[15] + rs1 * b[16]) * f
    local sc = (a[17] + rs0 * a[18]) * g + (b[17] + rs0 * b[18]) * f
    return r, gg, bb, alpha, hdr, p.rot0 + rot * p.lifeMs / max(el.kn, 1), s0, s1, sc
end

-- local offset (forward, left, up) at normalised time u
local function motion(p, el, u)
    local v = el.v
    if not v then return p.ox, p.oy, p.oz end
    local i, f = sample(el.vn, u)
    local a, b = v[i], v[i + 1] or v[i]
    local k = p.lifeMs / max(el.vn, 1) * p.scale
    local rx, ry, rz = p.rvx, p.rvy, p.rvz
    local ax, ay, az = a[1] + rx * a[4], a[2] + ry * a[5], a[3] + rz * a[6]
    return p.ox + (ax + (b[1] + rx * b[4] - ax) * f) * k,
        p.oy + (ay + (b[2] + ry * b[5] - ay) * f) * k,
        p.oz + (az + (b[3] + rz * b[6] - az) * f) * k
end

-- velocity direction in the frame's axes (tails)
local function velocity(p, el, u)
    local v = el.v
    if not v then return 1, 0, 0 end
    local i, f = sample(el.vn, u)
    local a, b = v[i], v[i + 1] or v[i]
    local rx, ry, rz = p.rvx, p.rvy, p.rvz
    local ax, ay, az = a[7] + rx * a[10], a[8] + ry * a[11], a[9] + rz * a[12]
    return ax + (b[7] + rx * b[10] - ax) * f, ay + (b[8] + ry * b[11] - ay) * f, az + (b[9] + rz * b[12] - az) * f
end

-- Extra IW6 emitter types used by sentries. Old muzzle definitions use the scalar path above.
-- IW6 velocities are units/ms, angles radians, angular velocities radians/ms.
-- Source traces substitute for IW6's particle/model collision solver; these are cosmetic only.
local function graphXYZ(p, samples, u, velocityGraph)
    if not samples then return 0, 0, 0 end
    local countSamples = #samples
    if countSamples == 0 then return 0, 0, 0 end
    local n = countSamples - 1
    local i, f = sample(n, u)
    local a, b = samples[i], samples[i + 1] or samples[i]
    local k = velocityGraph and 1000 * p.scale or p.lifeMs / max(n, 1) * p.scale
    local ax, ay, az
    if velocityGraph then
        ax = a[7] + p.rvx * a[10]
        ay = a[8] + p.rvy * a[11]
        az = a[9] + p.rvz * a[12]
        return (ax + (b[7] + p.rvx * b[10] - ax) * f) * k,
            (ay + (b[8] + p.rvy * b[11] - ay) * f) * k,
            (az + (b[9] + p.rvz * b[12] - az) * f) * k
    end
    ax = a[1] + p.rvx * a[4]
    ay = a[2] + p.rvy * a[5]
    az = a[3] + p.rvz * a[6]
    return (ax + (b[1] + p.rvx * b[4] - ax) * f) * k,
        (ay + (b[2] + p.rvy * b[5] - ay) * f) * k,
        (az + (b[3] + p.rvz * b[6] - az) * f) * k
end

local function axesXYZ(fr, vx, vy, vz)
    return fr.fx * vx + fr.lx * vy + fr.ux * vz,
        fr.fy * vx + fr.ly * vy + fr.uy * vz,
        fr.fz * vx + fr.lz * vy + fr.uz * vz
end

local function orientedGraphXYZ(p, u, velocityGraph)
    local el, fr = p.el, p.frame
    local vx, vy, vz = 0, 0, 0
    if el.motionFlags.hasLocalVelocityGraph then
        vx, vy, vz = graphXYZ(p, el.v, u, velocityGraph)
    end
    -- Offset-relative motion radiates along the sampled sphere/cylinder spawn offset.
    if p.offsetAxes then vx, vy, vz = axesXYZ(p.offsetAxes, vx, vy, vz) end
    if el.motionFlags.runRelativeTo ~= "world" then vx, vy, vz = axesXYZ(fr, vx, vy, vz) end
    if el.motionFlags.hasWorldVelocityGraph then
        local wx, wy, wz = graphXYZ(p, el.vw, u, velocityGraph)
        vx, vy, vz = vx + wx, vy + wy, vz + wz
    end
    return vx, vy, vz
end

local function extendedPositionXYZ(p, u, age)
    local pp = p.physPos
    if pp then
        if not p.resting and p.physVel and p.physTime then
            local dt = min(max(getUnPredTime() - p.physTime, 0), 0.033)
            if dt > 0 then
                local pv = p.physVel
                return pp.x + pv.x * dt, pp.y + pv.y * dt, pp.z + pv.z * dt - 0.5 * p.grav * dt * dt
            end
        end
        return pp.x, pp.y, pp.z
    end
    local fr = p.frame
    local px = fr.px + fr.fx * p.ox + fr.lx * p.oy + fr.ux * p.oz
    local py = fr.py + fr.fy * p.ox + fr.ly * p.oy + fr.uy * p.oz
    local pz = fr.pz + fr.fz * p.ox + fr.lz * p.oy + fr.uz * p.oz
    local gx, gy, gz = orientedGraphXYZ(p, u, false)
    return px + gx, py + gy, pz + gz - 0.5 * p.grav * age * age
end

local function extendedVelocityXYZ(p, u, age)
    local pv = p.physVel
    if pv then return pv.x, pv.y, pv.z end
    local vx, vy, vz = orientedGraphXYZ(p, u, true)
    return vx, vy, vz - p.grav * age
end

function extendedPosition(p, u, age)
    if p.physPos then return p.physPos end
    return Vector(extendedPositionXYZ(p, u, age))
end

function extendedVelocity(p, u, age)
    if p.physVel then return p.physVel end
    return Vector(extendedVelocityXYZ(p, u, age))
end

function extendedInit(p, inst)
    local el = p.el
    local offset = Vector(p.ox, p.oy, p.oz)
    if el.motionFlags.runRelativeTo == "offset" and offset:LengthSqr() > 1e-8 then
        p.offsetAxes = angleFrame(vector_origin, offset:Angle())
    end
    p.spin = Angle(math.deg(rnd(el.av[1])) * 1000, math.deg(rnd(el.av[2])) * 1000, math.deg(rnd(el.av[3])) * 1000)
    p.startAng = Angle(math.deg(rnd(el.ang[1])), math.deg(rnd(el.ang[2])), math.deg(rnd(el.ang[3])))
    local fr = p.frame
    p.baseAng = Vector(fr.fx, fr.fy, fr.fz):AngleEx(Vector(fr.ux, fr.uy, fr.uz))
    if p.follows then
        p.followTrace = el.motionFlags.useCollision
        p.filter = {inst.source, IsValid(inst.source) and inst.source.GetOwner and inst.source:GetOwner() or nil}
    elseif el.t == "f" or el.motionFlags.useCollision or el.motionFlags.useModelPhysics then
        p.physPos = Vector(extendedPositionXYZ(p, 0, 0))
        local vx, vy, vz = orientedGraphXYZ(p, 0, true)
        p.physVel = Vector(vx, vy, vz)
        -- the graph's own velocity, which each step follows the changes of; what the effect inherits comes on top
        p.lastGraphX, p.lastGraphY, p.lastGraphZ = vx, vy, vz
        if inst.velocity then p.physVel:Add(inst.velocity) end
        p.physTime = p.born
        p.bounce = math.Clamp(rnd(el.reflect), 0, 1)
        p.collision = true
        p.filter = IsValid(inst.source) and {inst.source} or {}
        if IsValid(inst.source) and inst.source.GetSentryOwner then
            p.filter[2] = inst.source:GetSentryOwner()
        elseif IsValid(inst.source) and inst.source.GetOwner then
            p.filter[2] = inst.source:GetOwner()
        end
        if el.t == "f" then
            local sf = el.sf
            -- Uniform cone about local +X, rotated by the emitter's sampled spawn angles.
            local x = 1 - random() * math.Clamp(sf.velConeFrac, 0, 1) * 2
            local t = random() * math.pi * 2
            local r = sqrt(max(0, 1 - x * x))
            local dir = Vector(x, cos(t) * r, sin(t) * r)
            dir:Rotate(p.startAng)
            dir = axes(fr, dir)
            p.physVel = p.physVel + dir * (sf.velMin + random() * (sf.velMax - sf.velMin)) * 1000 * p.scale
            p.grav = -sf.gravity * 1000000 * p.scale
            p.bounce = math.Clamp(sf.bounceFrac + random() * sf.bounceRand, 0, 1)
            p.restSpeed = sf.restSpeed * 1000
            p.collision = not el.motionFlags.fountainDisableCollision
            -- A boost is a short initial acceleration, applied once, not every bounce.
            p.boostEnd = p.born + sf.boostTime / 1000
            p.boost = sf.boostFactor
        end
    end
end

function releaseParticle(p)
    if p.model then
        p.model = nil
        modelCount = max(0, modelCount - 1)
        if p.remoteModel then
            p.remoteModel = nil
            shellOpt.remoteCount = max(0, shellOpt.remoteCount - 1)
        end
    end
end

function runnerFrame(inst, el, fr, ox, oy, oz, now)
    local life = max(rnd(el.lf), 1)
    local p = {el = el, born = now, life = life / 1000, lifeMs = life, scale = inst.scale, ox = ox, oy = oy, oz = oz,
        rvx = random(), rvy = random(), rvz = random(), control = inst.control or inst, source = inst.source,
        frame = el.follow and fr or copyFrame(fr, fr.px, fr.py, fr.pz),
        grav = el.gravity and rnd(el.g) * GRAVITY or 0}
    extendedInit(p, inst)
    local child = copyFrame(fr, fr.px, fr.py, fr.pz)
    child.stamp = nil
    child.update = function(frame)
        if p.control.kill or not frameValid(p.frame) then frame.ok = false return end
        local age = math.Clamp(UnPredictedCurTime() - p.born, 0, p.life)
        extendedStep(p, p.born + age)
        frame.px, frame.py, frame.pz = extendedPositionXYZ(p, age / p.life, age)
        frame.ok = true
    end
    frameValid(child)
    return child
end

local function expireParticle(p, now)
    if p.el.death and not p.control.kill and (p.died or now >= p.born + p.life) then
        local pos = extendedPosition(p, 1, p.life)
        PlayAt(p.el.death, pos, p.baseAng, p.scale, p.source)
    end
    releaseParticle(p)
end

local followStartScratch, followEndScratch = Vector(), Vector()
local followTraceOut = {}
local followTraceTbl = {mask = SHELL_MASK, collisiongroup = COLLISION_GROUP_DEBRIS, output = followTraceOut}

-- a first-person shell: traced along its path in the world; where it touches, it's gone and its resting effect starts
-- (IW's view shells all die on touch)
local function followStep(p, now)
    local lastTime = p.lastStep
    if lastTime and now - lastTime < SHELL_STEP_INTERVAL then return end
    local age = math.Clamp(now - p.born, 0, p.life)
    local px, py, pz = extendedPositionXYZ(p, age / p.life, age)
    local lx, ly, lz = p.lastX, p.lastY, p.lastZ
    p.lastX, p.lastY, p.lastZ, p.lastStep = px, py, pz, now
    if not lx or not p.followTrace then return end
    followStartScratch:SetUnpacked(lx, ly, lz)
    followEndScratch:SetUnpacked(px, py, pz)
    followTraceTbl.start = followStartScratch
    followTraceTbl.endpos = followEndScratch
    followTraceTbl.filter = p.filter
    ---@diagnostic disable-next-line: param-type-mismatch
    util.TraceLine(followTraceTbl)
    local tr = followTraceOut
    if not tr.Hit or tr.StartSolid then return end
    if p.el.imp then
        local invDt = 1 / math.max(now - (lastTime or now), 0.001)
        local velocity = Vector((px - lx) * invDt, (py - ly) * invDt, (pz - lz) * invDt)
        if velocity:Length() > INHERIT_SPEED_MAX then velocity = velocity:GetNormalized() * INHERIT_SPEED_MAX end
        PlayAt(impactEffect(p.el.imp, tr), tr.HitPos + tr.HitNormal * 0.05, tr.HitNormal:Angle(), p.scale, p.source,
            velocity)
    end
    p.died = true
    -- the shot's blur copies that don't collide (IW lets them fall through the floor for the rest of their life) end
    -- with it: hidden under the floor anyway, they'd only hold the model budget
    p.control.landed = true
end

local shellNextPos = Vector()
local shellTraceOut = {}
local shellTraceTbl = {collisiongroup = COLLISION_GROUP_DEBRIS, output = shellTraceOut}

function extendedStep(p, now)
    if p.follows then return followStep(p, now) end
    if not p.physPos or p.resting or now - p.physTime < SHELL_STEP_INTERVAL then return end
    -- At most two swept steps per frame (60 Hz cadence) so FPS dips never trigger a trace spiral.
    local elapsed = min(now - p.physTime, 0.1)
    local steps = min(2, max(1, math.ceil(elapsed * 60)))
    local dt = elapsed / steps
    for _ = 1, steps do
        local t = p.physTime + dt
        local vx, vy, vz = orientedGraphXYZ(p, math.Clamp((t - p.born) / p.life, 0, 1), true)
        local pv = p.physVel
        pv.x = pv.x + (vx - p.lastGraphX)
        pv.y = pv.y + (vy - p.lastGraphY)
        pv.z = pv.z + (vz - p.lastGraphZ)
        p.lastGraphX, p.lastGraphY, p.lastGraphZ = vx, vy, vz
        if p.boostEnd and t < p.boostEnd then pv:Mul(1 + p.boost * dt) end
        local pp = p.physPos
        shellNextPos:SetUnpacked(
            pp.x + pv.x * dt,
            pp.y + pv.y * dt,
            pp.z + pv.z * dt - 0.5 * p.grav * dt * dt
        )
        pv.z = pv.z - p.grav * dt
        local tr
        if p.collision then
            shellTraceTbl.start = pp
            shellTraceTbl.endpos = shellNextPos
            shellTraceTbl.mask = p.model and SHELL_MASK or MASK_SOLID
            shellTraceTbl.filter = p.filter
            util.TraceLine(shellTraceTbl)
            tr = shellTraceOut
        end
        if tr and tr.Hit then
            local hitVelocity = Vector(p.physVel)
            p.physPos = tr.HitPos + tr.HitNormal * 0.05
            -- its impact effect first: a die-on-touch element starts it too (IW's shells hand over to their resting
            -- effect that way)
            if not p.impacted and p.el.imp then
                p.impacted = true
                PlayAt(impactEffect(p.el.imp, tr), p.physPos, tr.HitNormal:Angle(), p.scale, p.source, hitVelocity)
            end
            if band(p.el.f, DIE_ON_TOUCH) ~= 0 then
                p.died = true
                break
            end
            p.physVel = (p.physVel - tr.HitNormal * (2 * p.physVel:Dot(tr.HitNormal))) * p.bounce
            -- a shell sinks
            if band(tr.Contents, CONTENTS_WATER) ~= 0 then
                p.died = true
                break
            end
            -- Rest only on a supporting plane; stop spin along with the debris.
            if tr.StartSolid or tr.HitNormal.z > 0.5 and p.physVel:Length() < max(12, p.restSpeed or 0) then
                p.resting = true
                p.restAge = max(t - p.born, 0)
                p.restNormal = tr.StartSolid and Vector(0, 0, 1) or Vector(tr.HitNormal)
                p.physVel = Vector()
                if p.model and not p.follows then
                    local resting = shellOpt.resting
                    resting[#resting + 1] = p
                    while #resting > shellOpt.maxResting do
                        shellOpt.evictOldestResting()
                    end
                end
                break
            end
        else
            pp:Set(shellNextPos)
        end
        p.physTime = t
    end
    p.physTime = now
end

-- a model at rest lies on the surface: its long axis (an XModel's y) in the plane, its z along the normal
local function lyingFlat(ang, normal)
    local y = -ang:Right()
    y = y - normal * y:Dot(normal)
    if y:LengthSqr() < 1e-6 then y = ang:Forward() - normal * ang:Forward():Dot(normal) end
    y:Normalize()
    return y:Cross(normal):AngleEx(normal)
end

local shellAngScratch = Angle()
local followFwdScratch, followUpScratch = Vector(), Vector()

-- model: the clientside model to draw it with (the particle's own by default)
function drawModelParticle(p, pos, age, r, g, b, alpha, scale, model)
    model = model or p.model
    if not IsValid(model) then return end
    local ang = p.restAngle
    if not ang then
        age = p.restAge or age
        shellAngScratch:SetUnpacked(p.startAng.p + p.spin.p * age, p.startAng.y + p.spin.y * age,
            p.startAng.r + p.spin.r * age)
        local base = p.baseAng
        if p.follows then
            local fr = p.frame
            followFwdScratch:SetUnpacked(fr.fx, fr.fy, fr.fz)
            followUpScratch:SetUnpacked(fr.ux, fr.uy, fr.uz)
            base = followFwdScratch:AngleEx(followUpScratch)
        end
        _, ang = LocalToWorld(vector_origin, shellAngScratch, vector_origin, base)
        if p.restNormal then
            ang = lyingFlat(ang, p.restNormal)
            p.restAngle = ang
        end
    end
    local sc = max(scale * p.scale, 0.001)
    if model.m_LastScale ~= sc then
        model:SetModelScale(sc, 0)
        model.m_LastScale = sc
    end
    model:SetRenderOrigin(pos)
    model:SetRenderAngles(ang)
    model:SetupBones()
    if not p.follows then
        -- Cache ambient light color once (and once on rest) and bypass engine dynamic lighting on world shells so
        -- active muzzle DynamicLights don't multiply per-shell DrawModel cost.
        if not p.lr or (p.resting and not p.restLit) then
            local c = render.GetLightColor(pos)
            p.lr, p.lg, p.lb = math.Clamp(c.x + 0.12, 0.12, 1.25), math.Clamp(c.y + 0.12, 0.12, 1.25),
                math.Clamp(c.z + 0.12, 0.12, 1.25)
            if p.resting then p.restLit = true end
        end
        render.SuppressEngineLighting(true)
        render.SetColorModulation(math.Clamp(r * p.lr, 0, 1.25), math.Clamp(g * p.lg, 0, 1.25),
            math.Clamp(b * p.lb, 0, 1.25))
        render.SetBlend(math.Clamp(alpha, 0, 1))
        model:DrawModel()
        render.SuppressEngineLighting(false)
    else
        render.SetColorModulation(math.Clamp(r, 0, 1), math.Clamp(g, 0, 1), math.Clamp(b, 0, 1))
        render.SetBlend(math.Clamp(alpha, 0, 1))
        model:DrawModel()
    end
    render.SetBlend(1)
    render.SetColorModulation(1, 1, 1)
end

local function atlasFrame(p, el, u, age)
    local frames = el.frames
    if frames <= 1 then return 0 end
    local frame
    if el.overLife then
        frame = p.frame0 + floor(u * frames * el.loops)
    else
        frame = p.frame0 + floor(age * el.at[3])
    end
    if el.loopN and frame >= frames * el.loops then return frames - 1 end
    return frame % frames
end

-- Drawing

local quads = {}      -- this pass's quads, sorted
local quadPool = {}   -- their tables, kept between frames
local quadCount = 0
local NRM, TGS, TGT = Vector(), Vector(), Vector()

local function quadOrder(a, b) return a.key < b.key end

local function vertex(x, y, z, u, v, r, g, b, a)
    meshPos(x, y, z)
    meshUV(0, u, v)
    meshCol(r, g, b, a)
    meshAdv()
end

local function vertexRefract(x, y, z, u, v, r, g, b, a)
    meshPos(x, y, z)
    meshNrm(NRM)
    meshTanS(TGS)
    meshTanT(TGT)
    meshUV(0, u, v)
    meshCol(r, g, b, a)
    meshAdv()
end

local shellDrawPos = Vector()

function shellOpt.drawBatch(n)
    if n <= 0 then return end
    local list = shellOpt.list
    if n > 1 then table.sort(list, shellOpt.order) end
    render.SuppressEngineLighting(true)
    local lastBlend = -1
    for i = 1, n do
        local s = list[i]
        local p = s.p
        local model = p.model
        if IsValid(model) then
            local ang = p.restAngle
            if not ang then
                local age = p.restAge or s.age
                shellAngScratch:SetUnpacked(p.startAng.p + p.spin.p * age, p.startAng.y + p.spin.y * age,
                    p.startAng.r + p.spin.r * age)
                _, ang = LocalToWorld(vector_origin, shellAngScratch, vector_origin, p.baseAng)
                if p.restNormal then
                    ang = lyingFlat(ang, p.restNormal)
                    p.restAngle = ang
                end
            end
            local sc = max(s.size * p.scale, 0.001)
            if model.m_LastScale ~= sc then
                model:SetModelScale(sc, 0)
                model.m_LastScale = sc
            end
            shellDrawPos:SetUnpacked(s.x, s.y, s.z)
            model:SetRenderOrigin(shellDrawPos)
            model:SetRenderAngles(ang)
            model:SetupBones()
            if not p.lr or (p.resting and not p.restLit) then
                local c = render.GetLightColor(shellDrawPos)
                p.lr, p.lg, p.lb = math.Clamp(c.x + 0.12, 0.12, 1.25), math.Clamp(c.y + 0.12, 0.12, 1.25),
                    math.Clamp(c.z + 0.12, 0.12, 1.25)
                if p.resting then p.restLit = true end
            end
            render.SetColorModulation(math.Clamp(s.r * p.lr, 0, 1.25), math.Clamp(s.g * p.lg, 0, 1.25),
                math.Clamp(s.b * p.lb, 0, 1.25))
            local bl = math.Clamp(s.a, 0, 1)
            if bl ~= lastBlend then
                render.SetBlend(bl)
                lastBlend = bl
            end
            model:DrawModel()
        end
    end
    render.SetBlend(1)
    render.SetColorModulation(1, 1, 1)
    render.SuppressEngineLighting(false)
end

-- evaluates a pass's particles into `quads` (and visible world shells into `worldShells`); drops the expired ones
local function build(list, now, ex, ey, ez, fx, fy, fz, hide)
    local n = 0
    local nShells = 0
    local i = 1
    while i <= #list do
        local p = list[i]
        local el = p.el
        local age = max(now - p.born, 0)
        local u = age / p.life
        local fr = p.frame
        local ok = frameValid(fr)
        -- like IW, anything spawned is drawn at least once: a 5 ms flash can fall between frames
        if u >= 1 and not p.drawn and ok and not el.extended then u, age = 0.999, p.life * 0.999 end
        -- smoke from a shot past the budget fades out
        local fade = 1
        local shot = p.shot
        if shot and shot.fade then
            fade = 1 - max(now - shot.fade, 0) / SMOKE_FADE
            if fade <= 0 then u = 1 end
        end
        if u >= 1 or not ok or p.died or p.control and p.control.kill then
            list[i] = list[#list]
            list[#list] = nil
            count = count - 1
            if el.extended then expireParticle(p, now) else releaseParticle(p) end
            if shot then shot.live = shot.live - 1 end
        else
            i = i + 1
            p.drawn = true
            if not (hide and el.follow) then
                local x, y, z
                if el.extended then
                    x, y, z = extendedPositionXYZ(p, u, age)
                else
                    local lx, ly, lz = motion(p, el, u)
                    x = fr.px + fr.fx * lx + fr.lx * ly + fr.ux * lz
                    y = fr.py + fr.fy * lx + fr.ly * ly + fr.uy * lz
                    z = fr.pz + fr.fz * lx + fr.lz * ly + fr.uz * lz
                    if p.grav ~= 0 then z = z - 0.5 * p.grav * age * age end
                end
                if p.model then
                    -- a first-person shell in flight is drawn with the gun (DrawViewShells)
                    if p.follows then
                        flying[#flying + 1] = p
                    else
                        local dx, dy, dz = x - ex, y - ey, z - ez
                        local distSqr = dx * dx + dy * dy + dz * dz
                        if distSqr <= SHELL_DRAW_RANGE_SQR and (distSqr <= 1024 or dx * fx + dy * fy + dz * fz > -32) then
                            local r, g, b, a, size
                            if p.resting and p.restVisCached and u < 0.8 then
                                r, g, b, a, size = p.rr, p.rg, p.rb, p.ra, p.rsize
                            else
                                local _, _, _, _
                                r, g, b, a, _, _, _, _, size = visual(p, el, u)
                                if p.resting and u < 0.8 then
                                    p.rr, p.rg, p.rb, p.ra, p.rsize = r, g, b, a, size
                                    p.restVisCached = true
                                end
                            end
                            nShells = nShells + 1
                            local s = shellOpt.pool[nShells]
                            if not s then s = {} shellOpt.pool[nShells] = s end
                            shellOpt.list[nShells] = s
                            s.p, s.x, s.y, s.z, s.age = p, x, y, z, age
                            s.r, s.g, s.b, s.a, s.size = r, g, b, a * fade, size
                            s.key = p.modelKey or ""
                        end
                    end
                    continue
                end
                -- out of view first: what a sprite looks like is most of its cost
                local dx, dy, dz = x - ex, y - ey, z - ez
                local dist = dx * dx + dy * dy + dz * dz
                if list == world and dist > 4096 and dx * fx + dy * fy + dz * fz <= -64 then
                    continue
                end
                if el.nf or el.ff then fade = fade * t5.distanceFade(el, sqrt(dist)) end
                if fade <= 0 then
                    continue
                end
                local r, g, b, a, hdr, rot, s0, s1 = visual(p, el, u)
                a = a * fade
                local visible = (p.kind == KIND_ADD and a * hdr or a) > ALPHA_CULL or p.kind == KIND_REFRACT
                if visible and (s0 > 0 or s1 > 0)
                    and not (p.kind == KIND_REFRACT and (p.control.gun and not cvDistortion:GetBool()
                        or dist > REFRACT_RANGE * REFRACT_RANGE)) then
                    n = n + 1
                    local q = quadPool[n]
                    if not q then q = {} quadPool[n] = q end
                    quads[n] = q
                    q.p, q.u, q.age, q.x, q.y, q.z = p, u, age, x, y, z
                    q.r, q.g, q.b, q.a, q.hdr, q.rot = r, g, b, a, hdr, rot
                    local sc = p.scale
                    q.s0, q.s1 = s0 * sc, (el.nonuniform and s1 or s0) * sc
                    if el.t == "f" then
                        local pv = p.physVel
                        local vLen = pv:Length()
                        if vLen > 1e-6 then
                            q.tx, q.ty, q.tz = pv.x / vLen, pv.y / vLen, pv.z / vLen
                        else
                            q.tx, q.ty, q.tz = fr.fx, fr.fy, fr.fz
                        end
                        q.s1 = min(el.sf.sparkLength * p.scale * 0.5, vLen * 0.025)
                    elseif el.t == "t" or el.t == "n" then
                        local tx, ty, tz
                        if el.extended then
                            tx, ty, tz = extendedVelocityXYZ(p, u, age)
                        else
                            local vx, vy, vz = velocity(p, el, u)
                            tx = fr.fx * vx + fr.lx * vy + fr.ux * vz
                            ty = fr.fy * vx + fr.ly * vy + fr.uy * vz
                            tz = fr.fz * vx + fr.lz * vy + fr.uz * vz
                        end
                        local len = sqrt(tx * tx + ty * ty + tz * tz)
                        if len < 1e-6 then tx, ty, tz, len = fr.fx, fr.fy, fr.fz, 1 end
                        q.tx, q.ty, q.tz = tx / len, ty / len, tz / len
                        if el.lead then
                            local shift = q.s1 * el.lead
                            q.x, q.y, q.z = x + q.tx * shift, y + q.ty * shift, z + q.tz * shift
                        end
                    end
                    q.key = el.so * 1e9 - dist
                end
            end
        end
    end
    for j = n + 1, quadCount do quads[j] = nil end
    quadCount = n
    for j = nShells + 1, shellOpt.count do shellOpt.list[j] = nil end
    shellOpt.count = nShells
    if n > 1 then table.sort(quads, quadOrder) end
    return n, nShells
end
-- LuaJIT keeps compiling this loop and giving up on it, which takes longer than running it plainly and leaves garbage
-- behind every frame
jit.off(build)

local function emit(q, ex, ey, ez, rx, ry, rz, ux, uy, uz)
    local p = q.p
    local el = p.el
    local frame = atlasFrame(p, el, q.u, q.age)
    local cols, rows = el.cols, el.rows
    local u0 = (frame % cols) / cols
    local v0 = floor(frame / cols) / rows
    local u1, v1 = u0 + 1 / cols, v0 + 1 / rows

    local ax, ay, az, bx, by, bz   -- half extents: across (right) and along (up)
    local s0, s1 = q.s0, q.s1
    if el.t == "t" or el.t == "f" then
        -- a tail stretches along its velocity and turns to face the camera around it
        local tx, ty, tz = q.tx, q.ty, q.tz
        local vx, vy, vz = q.x - ex, q.y - ey, q.z - ez
        local sx, sy, sz = ty * vz - tz * vy, tz * vx - tx * vz, tx * vy - ty * vx
        local len = sqrt(sx * sx + sy * sy + sz * sz)
        if len < 1e-6 then sx, sy, sz, len = rx, ry, rz, 1 end
        ax, ay, az = sx / len * s0, sy / len * s0, sz / len * s0
        bx, by, bz = tx * s1, ty * s1, tz * s1
    elseif el.t == "n" then
        -- the same, but turned by its rotation too
        local tx, ty, tz = q.tx, q.ty, q.tz
        local vx, vy, vz = ex - q.x, ey - q.y, ez - q.z
        local sx, sy, sz = ty * vz - tz * vy, tz * vx - tx * vz, tx * vy - ty * vx
        local len = sqrt(sx * sx + sy * sy + sz * sz)
        if len < 1e-6 then sx, sy, sz, len = rx, ry, rz, 1 end
        sx, sy, sz = sx / len, sy / len, sz / len
        local c, s = cos(q.rot), sin(q.rot)
        ax, ay, az = (sx * c + tx * s) * s0, (sy * c + ty * s) * s0, (sz * c + tz * s) * s0
        bx, by, bz = (tx * c - sx * s) * s1, (ty * c - sy * s) * s1, (tz * c - sz * s) * s1
    elseif el.t == "q" then
        local fr, l, u = p.frame, p.left, p.up
        local lx, ly, lz = fr.fx * l.x + fr.lx * l.y + fr.ux * l.z, fr.fy * l.x + fr.ly * l.y + fr.uy * l.z,
            fr.fz * l.x + fr.lz * l.y + fr.uz * l.z
        local wx, wy, wz = fr.fx * u.x + fr.lx * u.y + fr.ux * u.z, fr.fy * u.x + fr.ly * u.y + fr.uy * u.z,
            fr.fz * u.x + fr.lz * u.y + fr.uz * u.z
        local c, s = cos(q.rot), sin(q.rot)
        ax, ay, az = (lx * c + wx * s) * s0, (ly * c + wy * s) * s0, (lz * c + wz * s) * s0
        bx, by, bz = (wx * c - lx * s) * s1, (wy * c - ly * s) * s1, (wz * c - lz * s) * s1
    elseif el.t == "o" then
        local fr = p.frame
        local c, s = cos(q.rot), sin(q.rot)
        ax, ay, az = (fr.lx * c + fr.ux * s) * s0, (fr.ly * c + fr.uy * s) * s0, (fr.lz * c + fr.uz * s) * s0
        bx, by, bz = (fr.ux * c - fr.lx * s) * s1, (fr.uy * c - fr.ly * s) * s1, (fr.uz * c - fr.lz * s) * s1
    else
        local c, s = cos(q.rot), sin(q.rot)
        ax, ay, az = (rx * c + ux * s) * s0, (ry * c + uy * s) * s0, (rz * c + uz * s) * s0
        bx, by, bz = (ux * c - rx * s) * s1, (uy * c - ry * s) * s1, (uz * c - rz * s) * s1
    end

    local r, g, b, a = q.r, q.g, q.b, q.a
    if p.tr then r, g, b = r * p.tr, g * p.tg, b * p.tb end
    if p.kind == KIND_ADD then
        a = a * q.hdr
    else
        r, g, b = r * q.hdr, g * q.hdr, b * q.hdr
    end
    r, g, b = min(r, 1) * 255, min(g, 1) * 255, min(b, 1) * 255
    a = (a < 0 and 0 or a > 1 and 1 or a) * 255

    local x, y, z = q.x, q.y, q.z
    local pivot = el.pv
    if pivot then
        local px, py = pivot[1], pivot[2]
        x, y, z = x + ax * px - bx * py, y + ay * px - by * py, z + az * px - bz * py
    end
    if p.falloff then
        local k = t5.falloff(p.falloff, ax, ay, az, bx, by, bz, ex - x, ey - y, ez - z)
        r, g, b, a = r * k, g * k, b * k, a * k
    end
    if p.eyeOffset and p.eyeOffset > 0 then
        local dx, dy, dz = ex - x, ey - y, ez - z
        local len = sqrt(dx * dx + dy * dy + dz * dz)
        local k = min(p.eyeOffset * p.scale / max(len, 0.001), 1)
        x, y, z = x + dx * k, y + dy * k, z + dz * k
    end

    if p.kind == KIND_REFRACT then
        -- tangent frame for Refract: s along "across", t down "along", normal toward the viewer
        local la = sqrt(ax * ax + ay * ay + az * az)
        local lb = sqrt(bx * bx + by * by + bz * bz)
        if la > 0 and lb > 0 then
            TGS:SetUnpacked(ax / la, ay / la, az / la)
            TGT:SetUnpacked(-bx / lb, -by / lb, -bz / lb)
            NRM:SetUnpacked(TGT.y * TGS.z - TGT.z * TGS.y, TGT.z * TGS.x - TGT.x * TGS.z, TGT.x * TGS.y - TGT.y * TGS.x)
        end
        vertexRefract(x - ax + bx, y - ay + by, z - az + bz, u0, v0, r, g, b, a)
        vertexRefract(x + ax + bx, y + ay + by, z + az + bz, u1, v0, r, g, b, a)
        vertexRefract(x + ax - bx, y + ay - by, z + az - bz, u1, v1, r, g, b, a)
        vertexRefract(x - ax - bx, y - ay - by, z - az - bz, u0, v1, r, g, b, a)
    else
        vertex(x - ax + bx, y - ay + by, z - az + bz, u0, v0, r, g, b, a)
        vertex(x + ax + bx, y + ay + by, z + az + bz, u1, v0, r, g, b, a)
        vertex(x + ax - bx, y + ay - by, z + az - bz, u1, v1, r, g, b, a)
        vertex(x - ax - bx, y - ay - by, z - az - bz, u0, v1, r, g, b, a)
    end
end

-- Sprites that only add light come out the same in any order, so between two that don't they are put together by
-- material, which draws a field of fires in a handful of batches
local groupSums
do
    local groups, sizes = {}, {}

    local function flush(first, last, materials)
        if materials > 1 then
            local k = first
            for m = 1, materials do
                local group = groups[m]
                for i = 1, sizes[m] do quads[k], k = group[i], k + 1 end
            end
        end
        for m = 1, materials do groups[groups[m].mat] = nil end
    end

    function groupSums(n)
        local first, materials = 1, 0
        for i = 1, n do
            local q = quads[i]
            local soft = q.p.soft
            if soft and soft.sums then
                local mat = q.p.mat
                local m = groups[mat]
                if not m then
                    materials = materials + 1
                    m = materials
                    groups[m] = groups[m] or {}
                    groups[m].mat, groups[mat], sizes[m] = mat, m, 0
                end
                sizes[m] = sizes[m] + 1
                groups[m][sizes[m]] = q
            else
                flush(first, i - 1, materials)
                first, materials = i + 1, 0
            end
        end
        flush(first, n, materials)
    end
end

local function draw(list, hide)
    if #list == 0 then return end
    passStamp = passStamp + 1
    local now = getUnPredTime()
    local eye, ang = EyePos(), EyeAngles()
    local ex, ey, ez = eye:Unpack()
    local fx, fy, fz = ang:Forward():Unpack()
    local rx, ry, rz = ang:Right():Unpack()
    local ux, uy, uz = ang:Up():Unpack()
    local n, nShells = build(list, now, ex, ey, ez, fx, fy, fz, hide)
    if nShells > 0 then shellOpt.drawBatch(nShells) end
    groupSums(n)
    local i = 1
    while i <= n do
        local mat, kind, soft = quads[i].p.mat, quads[i].p.kind, quads[i].p.soft
        local j = i
        while j < n and quads[j + 1].p.mat == mat do j = j + 1 end
        if kind == KIND_REFRACT and refractFrame ~= getFrameNum() then
            refractFrame = getFrameNum()
            render.UpdateRefractTexture()
        end
        if soft then mwc_soft_sprites.Begin(soft) else renderSetMat(mat) end
        meshBegin(MATERIAL_QUADS, j - i + 1)
        for k = i, j do emit(quads[k], ex, ey, ez, rx, ry, rz, ux, uy, uz) end
        meshEnd()
        if soft then mwc_soft_sprites.End(soft) end
        i = j + 1
    end
end

local function lensOpen()
    local ply = LocalPlayer()
    local w = IsValid(ply) and ply:GetActiveWeapon()
    if not IsValid(w) or not w.GetSight or not mwc_scopes then return false end
    local sight = w:GetSight()
    return mwc_scopes.IsEnabled(sight) and mwc_scopes.IsLensOpen(w, sight)
end

-- the viewmodel pass's camera
local function captureView()
    local setup = render.GetViewSetup()
    vmFov = setup.fovviewmodel or setup.fov
    vmOx, vmOy, vmOz = setup.origin:Unpack()
    vmFx, vmFy, vmFz = setup.angles:Forward():Unpack()
    camOrigin:Set(setup.origin)
    camAngles:Set(setup.angles)
end

local function viewPassModel(path)
    local ent = viewModelPool[path]
    if IsValid(ent) then return ent end
    ent = ClientsideModel(path, RENDERGROUP_VIEWMODEL)
    if not IsValid(ent) then return end
    ent:SetNoDraw(true)
    ent:DrawShadow(false)
    ent:DestroyShadow()
    ent:SetRenderMode(RENDERMODE_ENVIROMENTAL)
    ---@diagnostic disable-next-line: param-type-mismatch
    ent:RemoveEFlags(EFL_USE_PARTITION_WHEN_NOT_SOLID)
    viewModelPool[path] = ent
    return ent
end

-- mg_viewmodel's pass (its Draw): the first-person shells in flight, each at the viewmodel point that shows where it is
-- in the world and at the viewmodel's scale
function DrawViewShells()
    if #flying == 0 then return end
    captureView()
    -- their camera-held frames follow this pass's camera
    passStamp = passStamp + 1
    local now = UnPredictedCurTime()
    for i = 1, #flying do
        local p = flying[i]
        local model = IsValid(p.model) and not p.died and frameValid(p.frame) and viewPassModel(p.model:GetModel())
        if model then
            local age = max(now - p.born, 0)
            local u = min(age / p.life, 1)
            local r, g, b, a, _, _, _, _, size = visual(p, p.el, u)
            local px, py, pz = extendedPositionXYZ(p, u, age)
            local pos = worldToViewmodelXYZ(px, py, pz)
            drawModelParticle(p, pos, age, r, g, b, a, size * VIEWMODEL_SCALE, model)
        end
    end
end

hook.Add("PostDrawViewModel", "mwc_ghostsfx", function(vm, ply, weapon)
    if vm ~= ply:GetViewModel(0) then return end
    captureView()
    if #view == 0 then return end
    -- a 3x+ lens shows the world through the housing: the flash sprites stay off it
    draw(view, lensOpen())
end)

hook.Add("PostDrawTranslucentRenderables", "mwc_ghostsfx", function(depth, skybox, skybox3D)
    if depth or skybox3D or skybox and skybox3D == nil then return end
    local target = render.GetRenderTarget()
    if target and SKIPPED_TARGETS[string.lower(target:GetName())] then return end
    local mats = warm.mats
    if #mats > 0 then
        for _ = 1, min(warm.matsPerFrame, #mats) do
            render.SetMaterial(mats[#mats])
            mats[#mats] = nil
        end
    end
    if #world == 0 then return end
    worldFov = render.GetViewSetup().fov
    for i = #flying, 1, -1 do flying[i] = nil end
    draw(world, false)
end)

local lightState = {
    pos = Vector(),
    cands = {},
    pool = {},
    count = 0,
    order = function(a, b) return a.prio < b.prio end,
    stepExtended = function(list, now)
        for i = #list, 1, -1 do
            local p = list[i]
            if p.el.extended then
                if p.died or now >= p.born + p.life or not frameValid(p.frame) or p.control.kill
                    or p.follows and not p.followTrace and p.control.landed or not cvEnable:GetBool() then
                    expireParticle(p, now)
                    table.remove(list, i)
                    count = count - 1
                else
                    extendedStep(p, now)
                end
            end
        end
    end
}

hook.Add("Think", "mwc_ghostsfx", function()
    local models = warm.models
    if #models > 0 then
        local path = models[#models]
        models[#models] = nil
        pooledModel(path)
        viewPassModel(path)
    end
    local now = UnPredictedCurTime()
    if #shellOpt.physActive > 0 and now >= shellOpt.nextCleanup then
        shellOpt.nextCleanup = now + 0.25
        shellOpt.cleanupPhys(now, not cvEnable:GetBool() or not cvShells:GetBool())
    end
    passStamp = passStamp + 1
    -- Bounded catch-up avoids an unbounded burst after a pause or time correction.
    for i = #loops, 1, -1 do
        local job = loops[i]
        if stopped(job.inst) or not cvEnable:GetBool() then
            if not cvEnable:GetBool() then (job.inst.control or job.inst).stopped = true end
            table.remove(loops, i)
        else
            local emitted = 0
            while job.time <= now and job.time <= job.finish + 1e-6 and job.remaining > 0 and emitted < 32 do
                if now - job.time < max(job.el.lf[1] + job.el.lf[2], 100) / 1000 then
                    spawnElement(job.inst, job.el, job.time)
                end
                job.time, job.remaining, emitted = job.time + job.interval, job.remaining - 1, emitted + 1
            end
            if job.time <= now then
                local skip = floor((now - job.time) / job.interval) + 1
                job.time, job.remaining = job.time + skip * job.interval, job.remaining - skip
            end
            if job.remaining <= 0 or job.time > job.finish + 1e-6 then table.remove(loops, i) end
        end
    end
    -- Extended particles expire even when no world draw pass runs (PVS, menus, culling).
    if #view > 0 then lightState.stepExtended(view, now) end
    if #world > 0 then lightState.stepExtended(world, now) end

    -- delayed spawns
    if #pending > 0 then
        passStamp = passStamp + 1
        local i = 1
        while i <= #pending do
            local job = pending[i]
            if job[1] <= now or stopped(job[2]) then
                pending[i] = pending[#pending]
                pending[#pending] = nil
                spawnElement(job[2], job[3], now)
            else
                i = i + 1
            end
        end
    end

    -- muzzle lights: capped concurrently (view light prioritized, then closest) and updated at 60 Hz so
    -- high-FPS clients and multiple shooters don't hammer Source's CPU lightmap rebuilds every frame
    if next(lights) ~= nil and now >= nextLightUpdate then
        nextLightUpdate = now + LIGHT_UPDATE_INTERVAL
        passStamp = passStamp + 1
        local cap = cvLightRadius:GetFloat()
        local maxLights = cvMaxLights:GetInt()
        local curT = getCurTime()
        local eye = EyePos()
        local ex, ey, ez = eye:Unpack()
        local nCand = 0
        local cands = lightState.cands
        local pool = lightState.pool
        for src, p in pairs(lights) do
            local u = max(now - p.born, 0) / p.life
            local fr = p.frame
            if u >= 1 or not frameValid(fr) or not cvLights:GetBool() or p.control and p.control.kill then
                if p.lightActive then
                    local dl = DynamicLight(p.lightId)
                    if dl then dl.dietime = curT end
                    p.lightActive = false
                end
                lights[src] = nil
            else
                local x = fr.px + fr.fx * p.ox + fr.lx * p.oy + fr.ux * p.oz
                local y = fr.py + fr.fy * p.ox + fr.ly * p.oy + fr.uy * p.oz
                local z = fr.pz + fr.fz * p.ox + fr.lz * p.oy + fr.uz * p.oz
                if p.view then x, y, z = viewToWorld(x, y, z) end
                local dx, dy, dz = x - ex, y - ey, z - ez
                nCand = nCand + 1
                local c = pool[nCand]
                if not c then
                    c = {}
                    pool[nCand] = c
                end
                c.p, c.u, c.x, c.y, c.z = p, u, x, y, z
                c.prio = p.view and -1 or (dx * dx + dy * dy + dz * dz)
                cands[nCand] = c
            end
        end
        for j = nCand + 1, lightState.count do
            cands[j] = nil
        end
        lightState.count = nCand
        if maxLights > 0 and nCand > maxLights then
            table.sort(cands, lightState.order)
            for i = maxLights + 1, nCand do
                local cp = cands[i].p
                if cp.lightActive then
                    local dl = DynamicLight(cp.lightId)
                    if dl then dl.dietime = curT end
                    cp.lightActive = false
                end
            end
            nCand = maxLights
        end
        for i = 1, nCand do
            local c = cands[i]
            local p = c.p
            local r, g, b, _, hdr, _, radius, _, intensity = visual(p, p.el, c.u)
            local dl = DynamicLight(p.lightId)
            if dl then
                lightState.pos:SetUnpacked(c.x, c.y, c.z)
                dl.pos = lightState.pos
                dl.r, dl.g, dl.b = min(r, 1) * 255, min(g, 1) * 255, min(b, 1) * 255
                dl.brightness = intensity * hdr
                dl.size = min(radius * p.scale, cap)
                dl.decay = 0
                dl.dietime = curT + 0.05
                p.lightActive = true
            end
        end
    end
end)

lightState.clear = function()
    for _, list in ipairs({view, world}) do
        for _, p in ipairs(list) do releaseParticle(p) end
    end
    for _, p in pairs(lights) do
        local dl = DynamicLight(p.lightId)
        if dl then dl.dietime = CurTime() end
    end
    view, world, pending, loops, lights = {}, {}, {}, {}, {}
    count, modelCount = 0, 0
    shellOpt.remoteCount = 0
    shellOpt.resting = {}
    shellOpt.worldSmoke = {}
    shellOpt.cleanupPhys(0, true)
    for _, pool in ipairs({modelPool, viewModelPool}) do
        for _, ent in pairs(pool) do
            if IsValid(ent) then ent:Remove() end
        end
    end
    modelPool, viewModelPool, flying = {}, {}, {}
    warm.models = {}
    queueShellModels()
end
hook.Add("PostCleanupMap", "mwc_ghostsfx", lightState.clear)
hook.Add("ShutDown", "mwc_ghostsfx", lightState.clear)
