-- MW2's own particle effects for the loadout's grenades: the FxEffectDefs of MW2's common_mp zone exported to
-- data_static/cod_mw2fx/fx.json (CoDTools/mw2_fx_tools/export_mw2fx.py) with the game's textures in
-- materials/cod_mw2fx, played with iw4mp.exe's own FX rules (addresses and maths: CoDTools/RE/mw2_fx_re.md):
--   * every random is fx_randomTable[seed + offset] (the game's table); an elem's seed is
--     (msecBegin + 296 * sequence + effect seed) % 479, so colours, sizes, motion and atlas frames match MW2's picks
--   * effect start: looping elems spawn once, one-shot elems their count; looping elems then spawn every interval
--     until their count runs out or the effect's looping life has passed
--   * spawn origins, sphere / cylinder offsets, run-relative frames, spawn range and frustum culling
--   * piecewise-linear velocity graphs (local in the elem's frame, world in world space), gravity 800 u/s^2 times
--     the elem's gravity, collision with reflection, impact effects and coming to rest
--   * visual state: BGRA colour sharing one random, light-grid tint, rotation, sizes, scale, distance fades; quads
--     built like FX_GenerateSpriteVerts (half extents, rotation, atlas frames); tails stretched along velocity
--   * emitted effects: an elem with effectEmitted drops one every emitDist along its path (0x515F70)
-- Not ported yet: model physics, sounds.
-- Ghosts' effects (the canister bomb's beacon and explosions) ride the same rules from a second data file,
-- data_static/cod_mw2fx/ghosts.json (CoDTools/ghosts_fx_tools/export_ghosts_mw2rt.py: IW6 fields mapped onto IW4's),
-- plus what IW6 adds: clouds (drawn as billboards), lens flares (type 13: screen-space sprites along the line from
-- the effect through the screen's centre), elems that run relative to the camera ("cam": the tocam screen dust) and
-- IW6's light terms ("gh": colour x ((1 - litUnlitBlend) x unlitHDRScalar + litUnlitBlend x light grid x
-- litHDRScalar), the light grid being the light where the effect starts).
-- CoD_MW2FX.Play(name, pos, normal) / PlayImpact(row, surface, pos, normal) play an effect here; the server side
-- (sv_cod_mw2fx.lua) sends them to everyone in the PVS. PlayOnEntity(name, ent, tag, gun) bolts one to an entity's
-- tag (missile trails, the base's MW2 weapon flashes: modern_wokefare_classic_base mwc_iw4_flash).

CoD_MW2FX = CoD_MW2FX or {}
local FX = CoD_MW2FX

local DATA_PATH = "data_static/cod_mw2fx/fx.json"
local GHOSTS_DATA_PATH = "data_static/cod_mw2fx/ghosts.json"
local MATERIAL_ROOT = "cod_mw2fx/"
local RANDOM_SIZE = 479
local MAX_ELEMS = 2048
local LIGHT_BASE, LIGHT_SLOTS = 0x4D57, 32

local TYPE_BILLBOARD, TYPE_ORIENTED, TYPE_TAIL, TYPE_TRAIL = 0, 1, 2, 3
local TYPE_SPARK_FOUNTAIN, TYPE_MODEL, TYPE_OMNI, TYPE_SOUND, TYPE_DECAL, TYPE_RUNNER = 6, 7, 8, 10, 11, 12
-- IW6 only: clouds draw as billboards here, flares are lens-flare sprites (FxFlareDef position along the flare axis)
local TYPE_CLOUD, TYPE_FLARE = 4, 13
-- flare sprite sizes are in the 480-line virtual screen
local FLARE_LINES = 480
local GAMMA = 1 / 2.2

-- FxElemDef flags
local SPAWN_RELATIVE_TO_EFFECT, SPAWN_FRUSTUM_CULL, RUNNER_RAND_ROT = 0x2, 0x4, 0x8
local OFFSET_MASK, OFFSET_SPHERE, OFFSET_CYLINDER = 0x30, 0x10, 0x20
local RUN_MASK, RUN_SPAWN, RUN_EFFECT, RUN_OFFSET = 0xC0, 0x40, 0x80, 0xC0
local USE_COLLISION, DIE_ON_TOUCH = 0x100, 0x200
local TRAIL_ALONG_PATH, EMIT_ORIENTED = 0x4000, 0x8000
local VEL_LOCAL, VEL_WORLD, HAS_GRAVITY, NONUNIFORM = 0x1000000, 0x2000000, 0x4000000, 0x10000000
local INTEGRATED = VEL_WORLD + HAS_GRAVITY

-- fx_randomTable offsets
local RAND = {
    VEL = 0, ANGVEL = 3, ORIGIN = 6, OFFSET_YAW = 9, OFFSET_HEIGHT = 10, OFFSET_RADIUS = 11, ANGLES = 12,
    GRAVITY = 15, REFLECTION = 16, LIFE = 17, DELAY = 18, COUNT = 19, EMIT_DIST = 20, VISUAL = 21, ATLAS = 22,
    COLOR = 23, ROTATION_INITIAL = 24, ROTATION = 25, SIZE0 = 26, SIZE1 = 27, SCALE = 28
}

local ATLAS_START_MASK, ATLAS_START_RANDOM, ATLAS_START_INDEXED = 3, 1, 2
local ATLAS_PLAY_OVER_LIFE, ATLAS_LOOP_ONLY_N = 4, 8
local EFFECT_DEF_LIT = 1
local GRAVITY_SCALE = 800
local REST_NORMAL_Z = 0.7
local SPRITE_FADE = 255
local TRUNCATE_BIAS = 9.313225746154785e-10
local ROT_RANDOM_DEGREES = 360
local MODEL_SPIN_STOP_MSEC = 300

-- spark fountains (0x5115D0 spawn, 0x510D70 / 0x510AA0 paths, 0x511980 / 0x511070 draw)
local SPARK = {
    BLOCK = 64, SEGMENTS = 4, MAX_MSEC = 5000, SKIP_MSEC = 10, FIRST_WINDOW = 20, WINDOW_GROWTH = 3,
    RAND_MAX = 32767, CAP_NUDGE = 0.01, RIBBON_V = {0, 0.333, 0.666, 1}, HALF_PI = math.pi * 0.5
}

local floor, ceil, sqrt, abs, min, max = math.floor, math.ceil, math.sqrt, math.abs, math.min, math.max
local sin, cos, tan, rad = math.sin, math.cos, math.tan, math.rad
local band = bit.band
local TWO_PI = math.pi * 2

local data
local R, RB
local fxDefs, materialInfo, modelPaths, impactRows, byteDirs = {}, {}, {}, {}, {}
local effects = {}
local elemCount = 0
local lightSlot = 0
local view = {ox = 0, oy = 0, oz = 0, fx = 1, fy = 0, fz = 0, rx = 0, ry = -1, rz = 0, ux = 0, uy = 0, uz = 1,
    tanH = 1, tanV = 0.75, secH = 1.41421356, secV = 1.25}
local decalMaterials = {}
local scratch = {
    pos = Vector(0, 0, 0),
    fwd = Vector(0, 0, 0),
    up = Vector(0, 0, 0),
    hull = {start = Vector(0, 0, 0), endpos = Vector(0, 0, 0), mins = Vector(0, 0, 0), maxs = Vector(0, 0, 0),
        mask = MASK_SOLID_BRUSHONLY, output = {}},
    spark = {start = Vector(0, 0, 0), endpos = Vector(0, 0, 0), mask = MASK_SOLID_BRUSHONLY, output = {}}
}

local cvEnable = CreateClientConVar("cod_mw2fx", "1", true, false, "Draw MW2's grenade effects")
local cvDistScale = CreateClientConVar("cod_mw2fx_dist_scale", "4", true, false,
    "Scales MW2/Ghosts explosion & trail visibility distance for larger GMod maps", 1, 16)
local cvDlights = CreateClientConVar("cod_mw2fx_dlights", "0", true, false,
    "Enable dynamic lights on close-range MW2/Ghosts effects (0 = faster explosions)")
local COLLIDE_STEP_MSEC = 33
local DIST_FLOOR_BIG = 12000
local DIST_SMALL_DEBRIS = 12
local DIST_DECAL_MAX = 3000
local DIST_DLIGHT_MARGIN = 1600
local DIST_LOD_MID = 2000
local DIST_LOD_FAR = 5000
-- Ghosts' omni lights are HDR: Ghosts adds them into an HDR frame that its dynamic irising, bloom and tonemap bring
-- back into range (iw6mp64: update_dynamic_iris_adaptation, material_bloom_apply), while a Source light goes straight
-- into the LDR frame, where a Ghosts grenade's intensity-5 light whites out everything within 1600 units. Their
-- intensity is scaled by this: an estimate matched to Ghosts footage (YouTube OQrSZF1xFz8: the 40mm's flash floods the
-- area warm white for about five frames and the scene stays readable), not a game value
local cvGhostsLight = CreateClientConVar("cod_mw2fx_ghosts_light", "0.2", true, false,
    "Scales Ghosts' HDR effect lights into GMod's range (an estimate matched to Ghosts footage)", 0, 1)

-- Cached ConVar values so hot per-particle loops stay pure Lua (zero C-API ConVar calls that abort LuaJIT traces)
local distScale = max(cvDistScale:GetFloat(), 1)
local dlightsEnabled = cvDlights:GetBool()
local ghostsLightScale = cvGhostsLight:GetFloat()
cvars.AddChangeCallback("cod_mw2fx_dist_scale", function(_, _, val)
    distScale = max(tonumber(val) or 4, 1)
end, "CoD_MW2FX_Cache")
cvars.AddChangeCallback("cod_mw2fx_dlights", function(_, _, val)
    dlightsEnabled = (tonumber(val) or 1) ~= 0
end, "CoD_MW2FX_Cache")
cvars.AddChangeCallback("cod_mw2fx_ghosts_light", function(_, _, val)
    ghostsLightScale = tonumber(val) or 0.2
end, "CoD_MW2FX_Cache")

-- Data

local function prepareElem(el)
    el.kn = el.k and #el.k - 1 or 0
    el.vn = el.v and #el.v - 1 or 0
    el.run = band(el.f, RUN_MASK)
    el.mats = {}
    el.infos = {}
    local maxSz = 0
    if el.k then
        for i = 1, #el.k do
            local kf = el.k[i]
            local sz = abs(kf[7]) + abs(kf[16])
            if sz > maxSz then maxSz = sz end
        end
    end
    el.maxSize = maxSz
    if el.t == TYPE_DECAL then
        if el.vis then
            for _, pair in ipairs(el.vis) do
                local dname = pair[2]
                if dname and decalMaterials[dname] == nil then
                    local mat = Material(MATERIAL_ROOT .. dname)
                    decalMaterials[dname] = not mat:IsError() and mat or false
                end
            end
        end
        return
    end
    if el.t == TYPE_RUNNER or el.t == TYPE_MODEL or not el.vis then return end
    local anyMat = false
    for i, name in ipairs(el.vis) do
        local info = materialInfo[name]
        el.mats[i] = info and info.mat or false
        el.infos[i] = info or false
        if info and info.mat then anyMat = true end
    end
    if not anyMat and el.t ~= TYPE_OMNI and el.t ~= TYPE_SOUND and not (el.imp or el.die or el.emit) then
        el.noDraw = true
    end
end

local function loadData()
    if data ~= nil then return data end
    local raw = file.Read(DATA_PATH, "GAME")
    local decoded = raw and util.JSONToTable(raw)
    if not (decoded and decoded.fx and decoded.materials and decoded.random and decoded.randomBits) then
        data = false
        ErrorNoHalt("[cod_mw2fx] missing or unreadable " .. DATA_PATH .. "\n")
        return false
    end
    data = decoded
    R, RB = decoded.random, decoded.randomBits
    fxDefs, materialInfo = decoded.fx, decoded.materials
    modelPaths, impactRows, byteDirs = decoded.models or {}, decoded.impact or {}, decoded.bytedirs or {}
    -- Ghosts' effects share the tables (their names, iw6/ materials and impact rows don't collide with MW2's)
    local ghosts = file.Read(GHOSTS_DATA_PATH, "GAME")
    ghosts = ghosts and util.JSONToTable(ghosts)
    if ghosts and ghosts.fx then
        for _, key in ipairs({"fx", "materials", "models", "impact"}) do
            local into = key == "fx" and fxDefs or key == "materials" and materialInfo or key == "models" and modelPaths
                or impactRows
            for name, value in pairs(ghosts[key] or {}) do into[name] = value end
        end
    end
    -- util.IsValidModel is false on clients for models the server never precached (the burnt M84 casing never
    -- showed), so the files are checked once here and precached for the first blast
    for name, path in pairs(modelPaths) do
        if file.Exists(path, "GAME") then
            util.PrecacheModel(path)
        else
            modelPaths[name] = nil
        end
    end
    local matId = 0
    for name, info in pairs(materialInfo) do
        local mat = Material(MATERIAL_ROOT .. name)
        -- a material whose texture couldn't be built (a wavelet iwi) draws nothing rather than the error texture;
        -- MW2's distortion technique isn't ported (its maps are luminance + alpha, not Source normal maps), so the
        -- heat haze and the concussion ring stay off rather than refracting the wrong way
        info.refract = info.blend == "refract"
        info.screen = info.blend == "screen"
        info.mat = not mat:IsError() and not info.refract and mat or nil
        matId = matId + 1
        info.id = matId
    end
    for _, def in pairs(fxDefs) do
        def.looping, def.oneShot = def.counts[1], def.counts[2]
        for _, el in ipairs(def.elems) do
            prepareElem(el)
            if el.gh and el.gh[3] > 0 then def.anyLit = true end
        end
    end
    return data
end

local function rand(seed, offset)
    return R[seed + offset + 1]
end

local function randRange(range, seed, offset)
    return range[1] + R[seed + offset + 1] * range[2]
end

-- base + ((amplitude + 1) * low 16 bits of the table entry) >> 16
local function randInt(base, amplitude, seed, offset)
    return base + floor((amplitude + 1) * RB[seed + offset + 1] / 65536)
end

local function truncate(value)
    return value >= 0 and floor(value) or -floor(-value)
end

-- Frames: origin + IW axes (forward, left, up)

local function normalize(x, y, z)
    local len = sqrt(x * x + y * y + z * z)
    if len <= 0 then len = 1 end
    return x / len, y / len, z / len
end

-- PerpendicularVector (0x5B43A0): the basis axis of the smallest component, made perpendicular
local function perpendicular(x, y, z)
    local sx, sy, sz = x * x, y * y, z * z
    local k, smaller = 1, sx
    if sx > sy then k, smaller = 2, sy end
    if smaller > sz then k = 3 end
    local c = k == 1 and x or k == 2 and y or z
    local px, py, pz = -x * c, -y * c, -z * c
    if k == 1 then px = px + 1 elseif k == 2 then py = py + 1 else pz = pz + 1 end
    return normalize(px, py, pz)
end

-- the frame an event's direction gives (0x5B7390): up = perpendicular(forward), left = up x forward
local function frameFromForward(px, py, pz, fx, fy, fz)
    local ux, uy, uz = perpendicular(fx, fy, fz)
    return {px = px, py = py, pz = pz, fx = fx, fy = fy, fz = fz,
        lx = uy * fz - uz * fy, ly = uz * fx - ux * fz, lz = ux * fy - uy * fx, ux = ux, uy = uy, uz = uz}
end

local function copyFrame(fr)
    return {px = fr.px, py = fr.py, pz = fr.pz, fx = fr.fx, fy = fr.fy, fz = fr.fz, lx = fr.lx, ly = fr.ly,
        lz = fr.lz, ux = fr.ux, uy = fr.uy, uz = fr.uz}
end

local IDENTITY = {px = 0, py = 0, pz = 0, fx = 1, fy = 0, fz = 0, lx = 0, ly = 1, lz = 0, ux = 0, uy = 0, uz = 1}

-- an entity's frame: its origin and angles (the missile pose the client game bolts trail effects to)
-- an entity's frame, or one of its model's tags (CG_Missile starts the trail / beacon / ignition effects on tag_fx,
-- iw4mp 0x48F730 with scr_const tag_fx)
local function frameFromEntity(ent, tag)
    local pos, ang = ent:GetPos(), ent:GetAngles()
    if tag then
        local id = ent:LookupAttachment(tag)
        local attachment = id and id > 0 and ent:GetAttachment(id)
        if attachment then pos, ang = attachment.Pos, attachment.Ang end
    end
    -- an entity drawn off its networked position (a launcher's rocket while it leaves the muzzle) says by how much
    local offset = ent.MW2FXOffset and ent:MW2FXOffset()
    if offset then pos = pos + offset end
    local f, r, u = ang:Forward(), ang:Right(), ang:Up()
    return {px = pos.x, py = pos.y, pz = pos.z, fx = f.x, fy = f.y, fz = f.z, lx = -r.x, ly = -r.y, lz = -r.z,
        ux = u.x, uy = u.y, uz = u.z}
end

-- The first-person gun as it was last drawn. MW2 draws its view weapon at the scene's FOV, so a tag on it is a world
-- point (viewFlashEffect rides the view weapon's tag_flash: 0x4B4BE0 -> CG_PlayBoltedEffect 0x48F730). GMod draws the
-- viewmodel at its own FOV, so a point on it maps to the world point that shows at the same spot on screen: its
-- offset across the view scales by k = tan(fov / 2) / tan(viewmodel fov / 2), its depth stays.
local gunView = {k = 1, ox = 0, oy = 0, oz = 0, fx = 1, fy = 0, fz = 0}

local function gunToWorld(x, y, z)
    local g = gunView
    local rx, ry, rz = x - g.ox, y - g.oy, z - g.oz
    local depth = rx * g.fx + ry * g.fy + rz * g.fz
    local dx, dy, dz = g.fx * depth, g.fy * depth, g.fz * depth
    return g.ox + dx + (rx - dx) * g.k, g.oy + dy + (ry - dy) * g.k, g.oz + dz + (rz - dz) * g.k
end

-- a direction through the same map, unit length
local function gunDirToWorld(x, y, z)
    local g = gunView
    local depth = x * g.fx + y * g.fy + z * g.fz
    local dx, dy, dz = g.fx * depth, g.fy * depth, g.fz * depth
    return normalize(dx + (x - dx) * g.k, dy + (y - dy) * g.k, dz + (z - dz) * g.k)
end

-- a viewmodel tag's frame in the world, kept orthonormal (up loses its share along the mapped forward)
local function frameFromViewModel(ent, tag)
    local fr = frameFromEntity(ent, tag)
    fr.px, fr.py, fr.pz = gunToWorld(fr.px, fr.py, fr.pz)
    local fx, fy, fz = gunDirToWorld(fr.fx, fr.fy, fr.fz)
    local ux, uy, uz = gunDirToWorld(fr.ux, fr.uy, fr.uz)
    local along = ux * fx + uy * fy + uz * fz
    ux, uy, uz = normalize(ux - fx * along, uy - fy * along, uz - fz * along)
    fr.fx, fr.fy, fr.fz, fr.ux, fr.uy, fr.uz = fx, fy, fz, ux, uy, uz
    fr.lx, fr.ly, fr.lz = uy * fz - uz * fy, uz * fx - ux * fz, ux * fy - uy * fx
    return fr
end

-- AxisToQuat (0x5B6750): (left.z - up.y, up.x - forward.z, forward.y - left.x, trace + 1) unless that is shorter
-- than 1 (a turn past about 151 degrees), then the next of its three other forms that isn't, normalized. Frames
-- interpolate like 0x5158A0 + 0x5B77F0: the raw quaternions lerped and normalized, with no sign check, so they must
-- come out with MW2's signs; back to axes by QuatToAxis (0x5B58E0)
local function frameQuat(fr)
    local fx, fy, fz, lx, ly, lz, ux, uy, uz = fr.fx, fr.fy, fr.fz, fr.lx, fr.ly, fr.lz, fr.ux, fr.uy, fr.uz
    local x, y, z, w = lz - uy, ux - fz, fy - lx, ly + fx + uz + 1
    local len = x * x + y * y + z * z + w * w
    if len < 1 then
        local diffZ, diffX = fy - lx, lz - uy
        local sumXZ, sumYZ, sumXY = ux + fz, uy + lz, lx + fy
        x, y, z, w = sumXZ, sumYZ, uz - ly - fx + 1, diffZ
        len = x * x + y * y + z * z + w * w
        if len < 1 then
            x, y, z, w = fx - ly - uz + 1, sumXY, sumXZ, diffX
            len = x * x + y * y + z * z + w * w
            if len < 1 then
                x, y, z, w = sumXY, ly - fx - uz + 1, sumYZ, ux - fz
                len = x * x + y * y + z * z + w * w
            end
        end
    end
    local inv = 1 / sqrt(len)
    return x * inv, y * inv, z * inv, w * inv
end

local function lerpFrame(a, b, f)
    local ax, ay, az, aw = frameQuat(a)
    local bx, by, bz, bw = frameQuat(b)
    local x, y, z, w = ax + (bx - ax) * f, ay + (by - ay) * f, az + (bz - az) * f, aw + (bw - aw) * f
    local len = sqrt(x * x + y * y + z * z + w * w)
    if len <= 0 then len = 1 end
    x, y, z, w = x / len, y / len, z / len, w / len
    local x2, y2, z2 = x + x, y + y, z + z
    local xx, xy, xz, xw = x * x2, x * y2, x * z2, w * x2
    local yy, yz, yw, zz, zw = y * y2, y * z2, w * y2, z * z2, w * z2
    return {px = a.px + (b.px - a.px) * f, py = a.py + (b.py - a.py) * f, pz = a.pz + (b.pz - a.pz) * f,
        fx = 1 - (yy + zz), fy = xy + zw, fz = xz - yw, lx = xy - zw, ly = 1 - (xx + zz), lz = yz + xw,
        ux = xz + yw, uy = yz - xw, uz = 1 - (xx + yy)}
end

local function toWorld(fr, x, y, z)
    return fr.px + fr.fx * x + fr.lx * y + fr.ux * z, fr.py + fr.fy * x + fr.ly * y + fr.uy * z,
        fr.pz + fr.fz * x + fr.lz * y + fr.uz * z
end

local function toLocal(fr, x, y, z)
    local dx, dy, dz = x - fr.px, y - fr.py, z - fr.pz
    return dx * fr.fx + dy * fr.fy + dz * fr.fz, dx * fr.lx + dy * fr.ly + dz * fr.lz,
        dx * fr.ux + dy * fr.uy + dz * fr.uz
end

-- RotatePointAroundVector (0x5B3DF0 / 0x5B3CD0), angle in degrees
local function rotateAround(dx, dy, dz, px, py, pz, degrees)
    local a = rad(degrees)
    local c, s = cos(a), sin(a)
    local t = 1 - c
    return (t * dx * dx + c) * px + (t * dx * dy - s * dz) * py + (t * dx * dz + s * dy) * pz,
        (t * dx * dy + s * dz) * px + (t * dy * dy + c) * py + (t * dy * dz - s * dx) * pz,
        (t * dx * dz - s * dy) * px + (t * dy * dz + s * dx) * py + (t * dz * dz + c) * pz
end

-- DirToByte (0x5B37E0) + ByteToDir: event directions travel as one of 162 directions
local function quantizeDir(x, y, z)
    if #byteDirs == 0 then return x, y, z end
    local best, bestDot = 1, 0
    for i, d in ipairs(byteDirs) do
        local dot = d[1] * x + d[2] * y + d[3] * z
        if bestDot < dot then best, bestDot = i, dot end
    end
    local d = byteDirs[best]
    return d[1], d[2], d[3]
end

-- View (spawn culling and drawing)

local function updateView()
    local setup = render.GetViewSetup()
    local angles, origin = setup.angles, setup.origin
    if not angles or not origin then return end
    local f, r, u = angles:Forward(), angles:Right(), angles:Up()
    view.ox, view.oy, view.oz = origin:Unpack()
    view.fx, view.fy, view.fz = f:Unpack()
    view.rx, view.ry, view.rz = r:Unpack()
    view.ux, view.uy, view.uz = u:Unpack()
    -- the view setup's fov is the real horizontal one, already widened for the screen (fov_unscaled is the 4:3 one)
    local aspect = setup.aspect or ScrW() / max(ScrH(), 1)
    local half = tan(rad(setup.fov * 0.5))
    view.tanH, view.tanV = half, half / aspect
    view.secH = sqrt(1 + view.tanH * view.tanH)
    view.secV = sqrt(1 + view.tanV * view.tanV)
end

local function outsideFrustum(x, y, z, radius)
    local dx, dy, dz = x - view.ox, y - view.oy, z - view.oz
    local depth = dx * view.fx + dy * view.fy + dz * view.fz
    if depth < -radius then return true end
    local side = abs(dx * view.rx + dy * view.ry + dz * view.rz)
    if side - depth * view.tanH > radius * view.secH then return true end
    local up = abs(dx * view.ux + dy * view.uy + dz * view.uz)
    return up - depth * view.tanV > radius * view.secV
end

local function viewDistance(x, y, z)
    local dx, dy, dz = x - view.ox, y - view.oy, z - view.oz
    return sqrt(dx * dx + dy * dy + dz * dz)
end

-- 0x512A60: spawnRange keeps an elem to cameras within [base, base + amplitude]; frustum-culled elems need their
-- sphere in view. Extended by cod_mw2fx_dist_scale for major visual elements while keeping tiny/colliding debris,
-- decals, and omni lights short-range so distant explosions stay visible and fast.
local function spawnCulled(el, fr)
    local dist = viewDistance(fr.px, fr.py, fr.pz)
    if el.t == TYPE_DECAL and dist > DIST_DECAL_MAX then return true end
    if el.t == TYPE_OMNI and (not dlightsEnabled or dist > el.maxSize + DIST_DLIGHT_MARGIN) then return true end
    if el.rng[2] ~= 0 then
        local base, amp = el.rng[1], el.rng[2]
        if base == 0 then
            local isDetail = el.t ~= TYPE_RUNNER and el.t ~= TYPE_FLARE and el.t ~= TYPE_TRAIL
                and (el.maxSize < DIST_SMALL_DEBRIS or band(el.f, USE_COLLISION) ~= 0 or el.t == TYPE_DECAL
                    or el.t == TYPE_OMNI)
            if not isDetail then
                amp = amp * distScale
                if distScale > 1 and (el.t == TYPE_RUNNER or el.maxSize >= 32) and amp < DIST_FLOOR_BIG then
                    amp = DIST_FLOOR_BIG
                end
            end
            if dist > amp then return true end
        else
            local d = dist - base
            if d < 0 or amp < d then return true end
        end
    end
    return band(el.f, SPAWN_FRUSTUM_CULL) ~= 0 and outsideFrustum(fr.px, fr.py, fr.pz, el.cull)
end

-- Spawning

local spawnEffect

-- FX_GetSpawnOrigin (0x518DC0)
local function spawnOrigin(fr, el, seed)
    local x = randRange(el.o[1], seed, RAND.ORIGIN)
    local y = randRange(el.o[2], seed, RAND.ORIGIN + 1)
    local z = randRange(el.o[3], seed, RAND.ORIGIN + 2)
    if band(el.f, SPAWN_RELATIVE_TO_EFFECT) ~= 0 then return toWorld(fr, x, y, z) end
    return fr.px + x, fr.py + y, fr.pz + z
end

-- FX_OffsetSpawnOrigin (0x518C60)
local function spawnOffset(fr, el, seed, x, y, z)
    local shape = band(el.f, OFFSET_MASK)
    if shape == OFFSET_SPHERE then
        local dz = rand(seed, RAND.OFFSET_HEIGHT) * 2 - 1
        local r = sqrt(1 - dz * dz)
        local yaw = rand(seed, RAND.OFFSET_YAW) * TWO_PI
        local radius = randRange(el["or"], seed, RAND.OFFSET_RADIUS)
        return x + cos(yaw) * r * radius, y + sin(yaw) * r * radius, z + dz * radius
    elseif shape == OFFSET_CYLINDER then
        local radius = randRange(el["or"], seed, RAND.OFFSET_RADIUS)
        local yaw = rand(seed, RAND.OFFSET_YAW) * TWO_PI
        local a, b = radius * cos(yaw), radius * sin(yaw)
        local h = randRange(el.oh, seed, RAND.OFFSET_HEIGHT)
        return x + fr.lx * a + fr.ux * b + fr.fx * h, y + fr.ly * a + fr.uy * b + fr.fy * h,
            z + fr.lz * a + fr.uz * b + fr.fz * h
    end
    return x, y, z
end

-- the elem's frame (0x518F40): world = identity, spawn = the effect's spawn frame, effect = its current frame,
-- offset = a frame whose forward points along the spawn offset
local function offsetFrame(effect, el, seed)
    local fs = effect.frameSpawn
    local px, py, pz = spawnOrigin(fs, el, seed)
    local ox, oy, oz = spawnOffset(fs, el, seed, 0, 0, 0)
    local fx, fy, fz = ox, oy, oz
    if fx * fx + fy * fy + fz * fz == 0 then fx, fy, fz = 1, 0, 0 else fx, fy, fz = normalize(fx, fy, fz) end
    local lx, ly, lz, ux, uy, uz
    if band(el.f, OFFSET_MASK) == OFFSET_SPHERE then
        ux, uy, uz = perpendicular(fx, fy, fz)
        lx, ly, lz = uy * fz - uz * fy, uz * fx - ux * fz, ux * fy - uy * fx
    else
        local vx, vy, vz = 0, 0, 1
        if abs(fz) >= 0.999 then vx, vy, vz = 0, 1, 0 end
        lx, ly, lz = normalize(vy * fz - vz * fy, vz * fx - vx * fz, vx * fy - vy * fx)
        ux, uy, uz = fy * lz - fz * ly, fz * lx - fx * lz, fx * ly - fy * lx
    end
    return {px = px + ox, py = py + oy, pz = pz + oz, fx = fx, fy = fy, fz = fz, lx = lx, ly = ly, lz = lz,
        ux = ux, uy = uy, uz = uz}
end

local cameraFrame = {px = 0, py = 0, pz = 0, fx = 1, fy = 0, fz = 0, lx = 0, ly = 1, lz = 0, ux = 0, uy = 0, uz = 1}

local function elemFrame(effect, elem)
    if elem.el.cam then return cameraFrame end
    local run = elem.el.run
    if run == 0 then return IDENTITY end
    if run == RUN_SPAWN then return effect.frameSpawn end
    if run == RUN_EFFECT then return effect.frame end
    return elem.offsetFrame
end

-- FX_GetOriginForElem (0x512F80): the spawn point, stored in the frame the elem runs in
local function originForElem(effect, el, fr, seed)
    if el.run == RUN_OFFSET then return 0, 0, 0 end
    if el.run == RUN_SPAWN then fr = effect.frameSpawn end
    local x, y, z = spawnOrigin(fr, el, seed)
    x, y, z = spawnOffset(fr, el, seed, x, y, z)
    if el.run == RUN_EFFECT or el.run == RUN_SPAWN then return toLocal(fr, x, y, z) end
    return x, y, z
end

local function visualIndex(el, seed)
    local count = #el.vis
    if count == 1 then return 1 end
    return floor(count * RB[seed + RAND.VISUAL + 1] / 65536) + 1
end

-- FX_SpawnRunner (0x514540): the child effect at the spawn point, in the parent's axes (randomly rolled)
local function spawnRunner(effect, el, fr, seed, msecBegin)
    local x, y, z = spawnOrigin(fr, el, seed)
    x, y, z = spawnOffset(fr, el, seed, x, y, z)
    local child = copyFrame(fr)
    child.px, child.py, child.pz = x, y, z
    if band(el.f, RUNNER_RAND_ROT) ~= 0 then
        local degrees = rand(seed, RAND.ROTATION_INITIAL) * ROT_RANDOM_DEGREES
        child.lx, child.ly, child.lz = rotateAround(fr.fx, fr.fy, fr.fz, fr.lx, fr.ly, fr.lz, degrees)
        child.ux = child.fy * child.lz - child.fz * child.ly
        child.uy = child.fz * child.lx - child.fx * child.lz
        child.uz = child.fx * child.ly - child.fy * child.lx
    end
    spawnEffect(el.vis[visualIndex(el, seed)], child, msecBegin)
end

local visualState

-- Spark fountains

-- 0x510830: C rand() per axis in [-1, 1], normalised
local function randomDir()
    return normalize(math.random(0, SPARK.RAND_MAX) / 16383.5 - 1, math.random(0, SPARK.RAND_MAX) / 16383.5 - 1,
        math.random(0, SPARK.RAND_MAX) / 16383.5 - 1)
end

-- 0x5108A0: a random direction turned into the axis' hemisphere, blended towards the axis by 1 - frac
local function coneDir(ax, ay, az, frac)
    local rx, ry, rz = randomDir()
    local k = (rx * ax + ry * ay + rz * az < 0 and -1 or 1) * frac
    return normalize(rx * k + ax * (1 - frac), ry * k + ay * (1 - frac), rz * k + az * (1 - frac))
end

-- 0x510960: the earliest t >= 0 with a t^2 + b t + c = 0
local function solveQuadratic(a, b, c)
    if abs(a) >= 1e-11 then
        local disc = b * b - a * 4 * c
        if disc < 0 then return 0 end
        local root, inv = sqrt(disc), 1 / (a + a)
        local sign = a < 0 and -1 or 1
        local first = (-b - sign * root) * inv
        if first >= 0 then return first end
        return max(inv * (root * sign - b), 0)
    end
    if abs(b) < 1e-11 then return 0 end
    return max(-c / b, 0)
end

-- 0x510AA0: the first hit of a spark leaving p with velocity v (units/msec, gravity gz units/msec^2) within
-- maxTime msec: traced from 10 ms on in windows of 20, 60, 180... ms; the hit time solved on z
local function sparkHit(px, py, pz, vx, vy, vz, gz, maxTime)
    local prev, t = SPARK.SKIP_MSEC, SPARK.FIRST_WINDOW
    local sx, sy, sz = px + vx * prev, py + vy * prev, pz + vz * prev + gz * prev * prev * 0.5
    local trData = scratch.spark
    local trStart, trEnd = trData.start, trData.endpos
    while true do
        if t >= maxTime then t = maxTime end
        local ex, ey, ez = px + vx * t, py + vy * t, pz + vz * t + gz * t * t * 0.5
        trStart:SetUnpacked(sx, sy, sz)
        trEnd:SetUnpacked(ex, ey, ez)
        local tr = util.TraceLine(trData)
        if tr.Fraction < 1 then
            local f = tr.Fraction
            local hx, hy, hz = sx + (ex - sx) * f, sy + (ey - sy) * f, sz + (ez - sz) * f
            local hitTime = solveQuadratic(gz * 0.5, gz * prev + vz, sz - hz) + prev
            local n = tr.HitNormal
            local hit = {x = hx, y = hy, z = hz, nx = n.x, ny = n.y, nz = n.z, t = hitTime, vx = vx, vy = vy, vz = vz}
            if hitTime > 0 then
                local half = hitTime * hitTime * 0.5
                hit.vx = vx + (hx - (px + vx * hitTime)) / hitTime
                hit.vy = vy + (hy - (py + vy * hitTime)) / hitTime
                hit.vz = vz + (hz - (pz + vz * hitTime + gz * half)) / hitTime
            end
            return hit
        end
        if t == maxTime then return nil end
        prev, t = t, t * SPARK.WINDOW_GROWTH
        sx, sy, sz = ex, ey, ez
    end
end

-- 0x510D70: up to four parabolic segments; each bounce reflects the velocity at the hit about a normal randomly
-- perturbed by bounceRand and scales it by bounceFrac
local function sparkPath(px, py, pz, vx, vy, vz, sf)
    local path = {times = {0}, pos = {{px, py, pz}}, vel = {{vx, vy, vz}}}
    local t = 0
    for segment = 2, SPARK.SEGMENTS do
        local hit = sparkHit(px, py, pz, vx, vy, vz, sf.gravity, SPARK.MAX_MSEC - t)
        if not hit then break end
        local hvx, hvy, hvz = hit.vx, hit.vy, hit.vz + sf.gravity * hit.t
        local nx, ny, nz = coneDir(hit.nx, hit.ny, hit.nz, sf.bounceRand)
        local d = (hvx * nx + hvy * ny + hvz * nz) * -2 * sf.bounceFrac
        vx, vy, vz = hvx * sf.bounceFrac + nx * d, hvy * sf.bounceFrac + ny * d, hvz * sf.bounceFrac + nz * d
        px, py, pz = hit.x, hit.y, hit.z
        t = t + hit.t
        path.times[segment], path.pos[segment], path.vel[segment] = t, {px, py, pz}, {vx, vy, vz}
    end
    for segment = #path.times + 1, SPARK.SEGMENTS do path.times[segment] = math.huge end
    return path
end

-- 0x5115D0: blocks of 64 sparks from the elem's position, along the spawn angles' forward (in the elem's frame)
local function spawnSparks(effect, elem)
    local el, sf, seed = elem.el, elem.el.sf, elem.seed
    local fr = elemFrame(effect, elem)
    local px, py, pz = toWorld(fr, elem.x, elem.y, elem.z)
    local p = randRange(el.ang[1], seed, RAND.ANGLES)
    local yw = randRange(el.ang[2], seed, RAND.ANGLES + 1)
    local cp = cos(p)
    local fx, fy, fz = cp * cos(yw), cp * sin(yw), -sin(p)
    local ax, ay, az = toWorld({px = 0, py = 0, pz = 0, fx = fr.fx, fy = fr.fy, fz = fr.fz, lx = fr.lx, ly = fr.ly,
        lz = fr.lz, ux = fr.ux, uy = fr.uy, uz = fr.uz}, fx, fy, fz)
    local sparks = {}
    for i = 1, SPARK.BLOCK * ceil(sf.sparkCount / SPARK.BLOCK) do
        local dx, dy, dz
        if sf.velConeFrac == 1 then dx, dy, dz = randomDir() else dx, dy, dz = coneDir(ax, ay, az, sf.velConeFrac) end
        local speed = sf.velMin + math.random(0, SPARK.RAND_MAX) / SPARK.RAND_MAX * (sf.velMax - sf.velMin)
        sparks[i] = sparkPath(px, py, pz, dx * speed, dy * speed, dz * speed, sf)
    end
    elem.sparks = sparks
end

-- util.DecalEx's colour never reaches world decals (MW2's dark mud splash marks came out as their grey-white mask), so
-- a mark coloured anything but opaque white draws with a copy of its material carrying the colour as $color / $alpha
local DECAL_WHITE = Color(255, 255, 255, 255)
local tintedDecals = {}

local function decalMaterial(name, mat, r, g, b, a)
    -- Quantize to 32-step buckets so repeated blasts hit the cache instead of calling CreateMaterial per light level
    r = min(floor((r + 16) / 32) * 32, 255)
    g = min(floor((g + 16) / 32) * 32, 255)
    b = min(floor((b + 16) / 32) * 32, 255)
    a = min(floor((a + 16) / 32) * 32, 255)
    if r >= 240 and g >= 240 and b >= 240 and a >= 240 then return mat end
    local key = string.format("%s_%d_%d_%d_%d", name, r, g, b, a)
    local tinted = tintedDecals[key]
    if tinted == nil then
        tinted = CreateMaterial("cod_mw2fx_tint/" .. key, mat:GetShader(), {
            ["$basetexture"] = mat:GetString("$basetexture"),
            ["$decal"] = "1",
            ["$decalscale"] = mat:GetFloat("$decalscale") or 1,
            ["$translucent"] = "1",
            ["$color"] = string.format("[%f %f %f]", r / 255, g / 255, b / 255),
            ["$alpha"] = a / 255
        })
        tintedDecals[key] = tinted
    end
    return tinted
end

-- FX_SpawnImpactMark (0x50FBF0 / 0x50F9E0): the visual state at t = 0, radius = size0, projected along forward; the
-- mark keeps no time (0x50F600 stores colour, material, radius and origin in a pool slot), so it stays until replaced
local function spawnDecal(effect, el, fr, seed)
    local pair = el.vis[visualIndex(el, seed)]
    local dname = pair[2]
    local mat = decalMaterials[dname]
    if mat == nil then
        mat = Material(MATERIAL_ROOT .. dname)
        mat = not mat:IsError() and mat or false
        decalMaterials[dname] = mat
    end
    if not mat then return end
    local s = visualState(el, seed, 0, 1, effect)
    if s.size0 < 0.1 then return end
    local width = mat:Width()
    if width <= 0 then return end
    local scale = s.size0 * 2 / width
    scratch.pos:SetUnpacked(fr.px, fr.py, fr.pz)
    scratch.fwd:SetUnpacked(fr.fx, fr.fy, fr.fz)
    util.DecalEx(decalMaterial(dname, mat, floor(s.r), floor(s.g), floor(s.b), floor(s.a)), game.GetWorld(),
        scratch.pos, scratch.fwd, DECAL_WHITE, scale, scale)
end

-- FX_SpawnElem (0x5151C0)
local function spawnElem(effect, index, fr, msecWhen, sequence, now)
    local el = effect.def.elems[index]
    if el.noDraw or spawnCulled(el, fr) then return end
    local msecBegin = msecWhen + el.d[1]
    if el.d[2] ~= 0 then
        local delaySeed = (msecBegin + effect.seed + 296 * sequence) % RANDOM_SIZE
        msecBegin = randInt(msecBegin, el.d[2], delaySeed, RAND.DELAY)
    end
    local seed = (msecBegin + 296 * sequence + effect.seed) % RANDOM_SIZE
    if el.t == TYPE_RUNNER then return spawnRunner(effect, el, fr, seed, msecBegin) end
    if el.t == TYPE_DECAL then return spawnDecal(effect, el, fr, seed) end
    if el.t == TYPE_SOUND then return end
    local life = randInt(el.lf[1], el.lf[2], seed, RAND.LIFE)
    if not (el.imp or el.die or el.emit) and msecBegin + life <= now then return end
    if elemCount >= MAX_ELEMS then return end
    local elem = {el = el, sequence = sequence, msecBegin = msecBegin, seed = seed, life = life, atRest = 255,
        vx = 0, vy = 0, vz = 0, msecUpdate = msecBegin, emitResidual = 0}
    if el.run == RUN_OFFSET then elem.offsetFrame = offsetFrame(effect, el, seed) end
    elem.x, elem.y, elem.z = originForElem(effect, el, fr, seed)
    -- IW6 run-relative-to-camera: the spawn origin and offset are in the camera's axes
    if el.cam then elem.x, elem.y, elem.z = spawnOffset(IDENTITY, el, seed, spawnOrigin(IDENTITY, el, seed)) end
    elem.gravity = band(el.f, INTEGRATED) ~= 0 and randRange(el.g, seed, RAND.GRAVITY) or 0
    -- a model elem with no visuals is an invisible emitter: it flies and emits (the Javelin explosion's debris trails)
    if el.t == TYPE_MODEL and el.vis then
        local path = modelPaths[el.vis[visualIndex(el, seed)]]
        if path then
            elem.model = ClientsideModel(path, RENDERGROUP_OPAQUE)
            if IsValid(elem.model) then elem.model:SetNoDraw(true) else elem.model = nil end
        end
    end
    elemCount = elemCount + 1
    effect.elems[#effect.elems + 1] = elem
    if el.t == TYPE_SPARK_FOUNTAIN and el.sf then spawnSparks(effect, elem) end
end

-- FX_SpawnOneShotElems (0x515DA0)
local function spawnOneShot(effect, index, fr, msecWhen, now)
    local el = effect.def.elems[index]
    if el.noDraw or spawnCulled(el, fr) then return end
    local count = el.sp[1]
    if el.sp[2] ~= 0 then count = randInt(count, el.sp[2], effect.seed, RAND.COUNT) end
    if count > 3 then
        local dist = viewDistance(fr.px, fr.py, fr.pz)
        if dist > DIST_LOD_FAR then
            count = max(1, ceil(count * 0.35))
        elseif dist > DIST_LOD_MID then
            count = max(1, ceil(count * 0.6))
        end
    end
    for sequence = 0, count - 1 do spawnElem(effect, index, fr, msecWhen, sequence, now) end
end

-- FX_SpawnLoopingElems (0x515C70): elem k (k >= 1) at msecBegin + k * interval while k < count
local function spawnLooping(effect, index, msecFrom, msecTo, now)
    local el = effect.def.elems[index]
    local interval, count = el.sp[1], el.sp[2]
    if interval <= 0 then return end
    local span = msecTo - msecFrom
    if span > 128 then
        local longest = el.d[1] + el.d[2] + el.lf[1] + el.lf[2] + 1
        if span > longest then msecFrom = msecTo - longest end
    end
    local k = floor((msecFrom - effect.msecBegin) / interval) + 1
    local when = effect.msecBegin + k * interval
    while when <= msecTo and k < count do
        spawnElem(effect, index, effect.frame, when, k, now)
        when = when + interval
        k = k + 1
    end
end

-- Trails

-- a basis axis stored as signed bytes (0x515830)
local function packAxis(x, y, z)
    local function byte(v) return math.Clamp(truncate(v * 127), -128, 127) / 127 end
    return byte(x), byte(y), byte(z)
end

-- FX_SpawnTrailElem (0x514740, gate 0x5129E0): a cross-section at the frame's spawn point, with the frame's left / up
-- as its basis; far away, sequences with fewer trailing zero bits are skipped (spawnRange * (zeros + 1))
local function spawnTrailElem(effect, el, trail, fr, msecWhen, distance, now)
    local sequence = trail.sequence
    local range = (el.rng[1] + el.rng[2]) * distScale
    if range ~= 0 and sequence ~= 0 then
        local steps, s = 1, sequence
        while band(s, 1) == 0 do
            s = bit.rshift(s, 1)
            steps = steps + 1
        end
        local dx, dy, dz = fr.px - view.ox, fr.py - view.oy, fr.pz - view.oz
        if (range * steps) ^ 2 < dx * dx + dy * dy + dz * dz then
            trail.sequence = (sequence + 1) % 256
            return
        end
    end
    local seed = (effect.seed + 296 * sequence) % RANDOM_SIZE
    local msecBegin = msecWhen + el.d[1]
    if el.d[2] ~= 0 then msecBegin = randInt(msecBegin, el.d[2], seed, RAND.DELAY) end
    local life = randInt(el.lf[1], el.lf[2], seed, RAND.LIFE)
    if not (el.imp or el.die or el.emit) and msecBegin + life <= now then return end
    local x, y, z = spawnOrigin(fr, el, seed)
    x, y, z = spawnOffset(fr, el, seed, x, y, z)
    local ax, ay, az = packAxis(fr.lx, fr.ly, fr.lz)
    local bx, by, bz = packAxis(fr.ux, fr.uy, fr.uz)
    trail.elems[#trail.elems + 1] = {seed = seed, msecBegin = msecBegin, life = life, x = x, y = y, z = z,
        ax = ax, ay = ay, az = az, bx = bx, by = by, bz = bz, distance = distance, sequence = sequence}
    trail.sequence = (sequence + 1) % 256
end

-- FX_UpdateTrail (0x515920): a cross-section each time distance * invSplitDist + time * invSplitTime passes a whole
-- number, along the frames of the update
local function updateTrail(effect, el, trail, from, to, t0, t1, d0, d1, now)
    local split = el.trail.invSplit
    local total = split[1] * (d1 - d0) + split[3] * (t1 - t0) + trail.split
    if total < 1 then
        trail.split = total
        return
    end
    local n = 1
    while true do
        local f = (n - trail.split) / (total - trail.split)
        spawnTrailElem(effect, el, trail, lerpFrame(from, to, f), t0 + floor(f * (t1 - t0)), d0 + (d1 - d0) * f, now)
        if total < n + 1 then break end
        n = n + 1
    end
    trail.split = total - n
end

-- 0x517EB0: dead cross-sections leave from the old end; while the effect runs, the newest rides on its frame
local function updateTrailElems(effect, el, trail, now)
    local elems = trail.elems
    while elems[1] and now >= elems[1].msecBegin + elems[1].life do table.remove(elems, 1) end
    local head = elems[#elems]
    if head and effect.looping then
        local fr = effect.frame
        head.msecBegin, head.distance = now, effect.distance
        head.x, head.y, head.z = spawnOffset(fr, el, head.seed, spawnOrigin(fr, el, head.seed))
        head.ax, head.ay, head.az = packAxis(fr.lx, fr.ly, fr.lz)
        head.bx, head.by, head.bz = packAxis(fr.ux, fr.uy, fr.uz)
    end
end

-- FX_SpawnEffect (0x513DE0) + FX_StartEffect (0x517B60)
function spawnEffect(name, fr, msecBegin)
    local def = fxDefs[name]
    if not def then return end
    local now = floor(UnPredictedCurTime() * 1000)
    local effect = {name = name, def = def, seed = floor(RANDOM_SIZE * math.random(0, 32767) / 32768),
        msecBegin = msecBegin, msecUpdate = msecBegin, frame = fr, frameSpawn = copyFrame(fr),
        looping = def.loopLife ~= 0, elems = {}, trails = {}, distance = 0, lr = 255, lg = 255, lb = 255}
    if band(def.flags, EFFECT_DEF_LIT) ~= 0 then
        scratch.pos:SetUnpacked(fr.px, fr.py, fr.pz)
        local c = render.GetLightColor(scratch.pos)
        effect.lr = math.Clamp(floor(c.x * 255 + 0.5), 0, 255)
        effect.lg = math.Clamp(floor(c.y * 255 + 0.5), 0, 255)
        effect.lb = math.Clamp(floor(c.z * 255 + 0.5), 0, 255)
    end
    -- IW6 lit elems take the light grid's colour where the effect starts (linear light, as a gamma-space tint)
    if def.anyLit then
        scratch.pos:SetUnpacked(fr.px, fr.py, fr.pz)
        local c = render.GetLightColor(scratch.pos)
        effect.litR, effect.litG, effect.litB = min(c.x, 1) ^ GAMMA, min(c.y, 1) ^ GAMMA, min(c.z, 1) ^ GAMMA
    end
    effects[#effects + 1] = effect
    for index = 1, def.looping do
        local el = def.elems[index]
        if el.t == TYPE_TRAIL then
            -- a trail starts with two cross-sections at the spawn point (0x517A20)
            local trail = {split = 0, sequence = 0, elems = {}}
            effect.trails[index] = trail
            spawnTrailElem(effect, el, trail, fr, msecBegin, 0, now)
            spawnTrailElem(effect, el, trail, fr, msecBegin, 0, now)
        else
            spawnElem(effect, index, fr, msecBegin, 0, now)
        end
    end
    for index = def.looping + 1, def.looping + def.oneShot do spawnOneShot(effect, index, fr, msecBegin, now) end
    return effect
end

-- Visual state (0x4FB810, 0x4FBA20, 0x4FB8A0, 0x4FB930, 0x4FB720, 0x4FB690, 0x4FB990)

local state = {}

-- colours are stored B, G, R, A; one random lerps base -> amplitude for all four channels
local function channel(a, b, c, r, t)
    local this = (1 - r) * a[c] + r * a[c + 9]
    local nextValue = (1 - r) * b[c] + r * b[c + 9]
    return floor(nextValue * t + this * (1 - t) + TRUNCATE_BIAS)
end

local function lightChannel(color, light, frac)
    local value = truncate(color * (truncate(frac * (2 * light - 255) / 255) + 255) / 255)
    return math.Clamp(value, 0, 255)
end

-- u = normalised time, lifeScale = the rotation's time scale (the elem's life in msec; 1 for impact marks)
function visualState(el, seed, u, lifeScale, effect)
    local n = el.kn
    local sample = n * u
    local i = floor(sample)
    if i >= n then i = max(n - 1, 0) end
    local t = n > 0 and sample - i or 0
    local a = el.k[i + 1]
    local b = el.k[i + 2] or a
    local r = rand(seed, RAND.COLOR)
    local blue, green, red = channel(a, b, 1, r, t), channel(a, b, 2, r, t), channel(a, b, 3, r, t)
    local alpha = channel(a, b, 4, r, t)
    if el.lfr ~= 0 then
        red = lightChannel(red, effect.lr, el.lfr)
        green = lightChannel(green, effect.lg, el.lfr)
        blue = lightChannel(blue, effect.lb, el.lfr)
    end
    local gh = el.gh
    if gh then
        local blend = gh[3]
        local unlit = (1 - blend) * gh[1]
        local lr, lg, lb = 1, 1, 1
        if blend > 0 and effect and effect.litR then lr, lg, lb = effect.litR, effect.litG, effect.litB end
        red = min(floor(red * (unlit + blend * lr * gh[2])), 255)
        green = min(floor(green * (unlit + blend * lg * gh[2])), 255)
        blue = min(floor(blue * (unlit + blend * lb * gh[2])), 255)
    end
    state.r, state.g, state.b = red, green, blue
    state.a = floor(SPRITE_FADE * alpha / 256)
    local rr = rand(seed, RAND.ROTATION)
    local half = t * t * 0.5
    local rotation = (a[6] + rr * a[15]) + (a[5] + rr * a[14]) * (t - half) + (b[5] + rr * b[14]) * half
    state.rotation = randRange(el.r0, seed, RAND.ROTATION_INITIAL) + rotation * lifeScale
    local rs = rand(seed, RAND.SIZE0)
    state.size0 = (a[7] + rs * a[16]) * (1 - t) + (b[7] + rs * b[16]) * t
    if band(el.f, NONUNIFORM) ~= 0 then
        local rs1 = rand(seed, RAND.SIZE1)
        state.size1 = (a[8] + rs1 * a[17]) * (1 - t) + (b[8] + rs1 * b[17]) * t
    else
        state.size1 = state.size0
    end
    local rc = rand(seed, RAND.SCALE)
    state.scale = (a[9] + rc * a[18]) * (1 - t) + (b[9] + rc * b[18]) * t
    return state
end

-- 0x4FCD60 / 0x4FCD00: distance fades
local function rangeFade(range, d)
    local f = d - range[1]
    if f < 0 then return 1 end
    if range[2] > f then return 1 - f / range[2] end
    return 0
end

local function distanceFade(el, d)
    if el.fi[2] == 0 and el.fo[2] == 0 then return 255 end
    local fadeIn, fadeOut = 1, 1
    if el.fi[2] ~= 0 then
        local f = d - el.fi[1] * distScale
        if f < 0 then
            fadeIn = 1
        elseif el.fi[2] * distScale > f then
            fadeIn = 1 - f / (el.fi[2] * distScale)
        else
            fadeIn = 0
        end
    end
    if el.fo[2] ~= 0 then fadeOut = 1 - rangeFade(el.fo, d) end
    return floor(min(fadeIn, fadeOut) * 255 + 0.5)
end

-- Motion (0x516540, 0x5164A0, 0x516300, 0x5166F0, 0x519160)

-- the velocity graph integrated over normalised time u0..u1: within interval i from fraction a to b the position
-- moves life * (v_i * ((b - a) - (b^2 - a^2) / 2) + v_i+1 * (b^2 - a^2) / 2); off = 0 local, 12 world
local function graphDelta(el, seed, life, u0, u1, off)
    local samples, n = el.v, el.vn
    if not samples then return 0, 0, 0 end
    local rx, ry, rz = rand(seed, RAND.VEL), rand(seed, RAND.VEL + 1), rand(seed, RAND.VEL + 2)
    local sx, sy, sz = 0, 0, 0
    local s0, s1 = n * u0, n * u1
    local i = floor(s0)
    while i < n and i < s1 do
        local a, b = max(s0 - i, 0), min(s1 - i, 1)
        if b > a then
            local w1 = (b * b - a * a) * 0.5
            local w0 = (b - a) - w1
            local p, q = samples[i + 1], samples[i + 2]
            sx = sx + (p[off + 1] + rx * p[off + 4]) * w0 + (q[off + 1] + rx * q[off + 4]) * w1
            sy = sy + (p[off + 2] + ry * p[off + 5]) * w0 + (q[off + 2] + ry * q[off + 5]) * w1
            sz = sz + (p[off + 3] + rz * p[off + 6]) * w0 + (q[off + 3] + rz * q[off + 6]) * w1
        end
        i = i + 1
    end
    return sx * life, sy * life, sz * life
end

-- the graph's velocity at u (units/s): n * lerp(v_i, v_i+1) * 1000
local function graphVelocity(el, seed, u, off)
    local samples, n = el.v, el.vn
    if not samples then return 0, 0, 0 end
    local s = n * u
    local i = min(floor(s), max(n - 1, 0))
    local frac = s - i
    local p, q = samples[i + 1], samples[i + 2] or samples[i + 1]
    local w0, w1 = (n - n * frac) * 1000, n * frac * 1000
    local rx, ry, rz = rand(seed, RAND.VEL), rand(seed, RAND.VEL + 1), rand(seed, RAND.VEL + 2)
    return (p[off + 1] + rx * p[off + 4]) * w0 + (q[off + 1] + rx * q[off + 4]) * w1,
        (p[off + 2] + ry * p[off + 5]) * w0 + (q[off + 2] + ry * q[off + 5]) * w1,
        (p[off + 3] + rz * p[off + 6]) * w0 + (q[off + 3] + rz * q[off + 6]) * w1
end

-- world-space velocity: base velocity + world graph + the local graph through the frame
local function elemVelocity(elem, fr, u)
    local el = elem.el
    local vx, vy, vz = elem.vx, elem.vy, elem.vz
    if band(el.f, VEL_WORLD) ~= 0 then
        local wx, wy, wz = graphVelocity(el, elem.seed, u, 12)
        vx, vy, vz = vx + wx, vy + wy, vz + wz
    end
    if band(el.f, VEL_LOCAL) ~= 0 then
        local lx, ly, lz = graphVelocity(el, elem.seed, u, 0)
        vx = vx + fr.fx * lx + fr.lx * ly + fr.ux * lz
        vy = vy + fr.fy * lx + fr.ly * ly + fr.uy * lz
        vz = vz + fr.fz * lx + fr.lz * ly + fr.uz * lz
    end
    return vx, vy, vz
end

-- position after moving from msec t0 to t1 (world): the graphs, the base velocity and gravity
local function stepPosition(elem, fr, t0, t1, x, y, z)
    local el = elem.el
    local life = elem.life
    local u0, u1 = (t0 - elem.msecBegin) / life, (t1 - elem.msecBegin) / life
    if band(el.f, VEL_LOCAL) ~= 0 then
        local lx, ly, lz = graphDelta(el, elem.seed, life, u0, u1, 0)
        x = x + fr.fx * lx + fr.lx * ly + fr.ux * lz
        y = y + fr.fy * lx + fr.ly * ly + fr.uy * lz
        z = z + fr.fz * lx + fr.lz * ly + fr.uz * lz
    end
    if band(el.f, VEL_WORLD) ~= 0 then
        local wx, wy, wz = graphDelta(el, elem.seed, life, u0, u1, 12)
        x, y, z = x + wx, y + wy, z + wz
    end
    local dt = (t1 - t0) * 0.001
    x, y, z = x + elem.vx * dt, y + elem.vy * dt, z + elem.vz * dt
    local fall = elem.gravity * GRAVITY_SCALE * dt
    elem.vz = elem.vz - fall
    return x, y, z - dt * fall * 0.5
end

local playEffectAt

-- FX_TraceElem / 0x5168B0: one update with collision; returns false when the elem dies on touch
local function collideStep(effect, elem, fr, t0, t1)
    local el = elem.el
    local trData = scratch.hull
    trData.mins:SetUnpacked(el.cmin[1], el.cmin[2], el.cmin[3])
    trData.maxs:SetUnpacked(el.cmax[1], el.cmax[2], el.cmax[3])
    local trStart, trEnd = trData.start, trData.endpos
    for _ = 1, 8 do
        if t0 >= t1 or elem.resting then return true end
        local sx, sy, sz = toWorld(fr, elem.x, elem.y, elem.z)
        local vzBefore = elem.vz
        local ex, ey, ez = stepPosition(elem, fr, t0, t1, sx, sy, sz)
        trStart:SetUnpacked(sx, sy, sz)
        trEnd:SetUnpacked(ex, ey, ez)
        local tr = util.TraceHull(trData)
        if not tr.Hit or tr.StartSolid then
            elem.x, elem.y, elem.z = toLocal(fr, ex, ey, ez)
            return true
        end
        local f = tr.Fraction
        local hx, hy, hz = sx + (ex - sx) * f, sy + (ey - sy) * f, sz + (ez - sz) * f
        local hitTime = t0 + floor((t1 - t0) * f)
        local n = tr.HitNormal
        if band(el.f, DIE_ON_TOUCH) ~= 0 or hitTime == elem.msecBegin + elem.life then
            if el.imp then playEffectAt(el.imp, hx, hy, hz, n.x, n.y, n.z, hitTime) end
            elem.x, elem.y, elem.z = toLocal(fr, hx, hy, hz)
            return band(el.f, DIE_ON_TOUCH) == 0
        end
        -- gravity applied after the hit is taken back, then the velocity at the hit is reflected
        elem.vz = vzBefore - elem.gravity * GRAVITY_SCALE * (hitTime - t0) * 0.001
        local u = (hitTime - elem.msecBegin) / elem.life
        local vx, vy, vz = elemVelocity(elem, fr, u)
        local reflect = randRange(el.rf, elem.seed, RAND.REFLECTION)
        local qx, qy, qz = vx * reflect, vy * reflect, vz * reflect
        if el.imp and vx * vx + vy * vy + vz * vz > 1 then
            playEffectAt(el.imp, hx, hy, hz, n.x, n.y, n.z, hitTime)
        end
        elem.x, elem.y, elem.z = toLocal(fr, hx, hy, hz)
        if hitTime == t0 then
            hitTime = hitTime + 1
            if qx * qx + qy * qy + qz * qz <= 1 and n.z > REST_NORMAL_Z then
                elem.atRest = ceil((hitTime - elem.msecBegin) * 255 / elem.life - 0.25)
                elem.vx, elem.vy, elem.vz = 0, 0, 0
                elem.resting = true
                return true
            end
        end
        local dot = (qx * n.x + qy * n.y + qz * n.z) * -2
        elem.vx = elem.vx + (qx + n.x * dot) - vx
        elem.vy = elem.vy + (qy + n.y * dot) - vy
        elem.vz = elem.vz + (qz + n.z * dot) - vz
        t0 = hitTime
    end
    return true
end

-- the elem's world position at msec now (evaluated elems integrate their graphs from spawn)
local function elemPosition(effect, elem, now)
    local el = elem.el
    local fr = elemFrame(effect, elem)
    if band(el.f, USE_COLLISION + INTEGRATED) ~= 0 then return fr, toWorld(fr, elem.x, elem.y, elem.z) end
    local x, y, z = elem.x, elem.y, elem.z
    if band(el.f, VEL_LOCAL) ~= 0 then
        local u = min((now - elem.msecBegin) / elem.life, 1)
        local lx, ly, lz = graphDelta(el, elem.seed, elem.life, 0, u, 0)
        x, y, z = x + lx, y + ly, z + lz
    end
    return fr, toWorld(fr, x, y, z)
end

-- an emitted effect's frame (0x515F70): forward along the motion, left = PerpendicularVector(forward),
-- up = forward x left
local function frameAlong(px, py, pz, fx, fy, fz)
    local lx, ly, lz = perpendicular(fx, fy, fz)
    return {px = px, py = py, pz = pz, fx = fx, fy = fy, fz = fz, lx = lx, ly = ly, lz = lz,
        ux = fy * lz - fz * ly, uy = fz * lx - fx * lz, uz = fx * ly - fy * lx}
end

-- FX_UpdateElement_HandleEmitting (0x515F70, every update from 0x517050): an elem with effectEmitted drops a child
-- every emitDist (fx_randomTable) + emitDistVariance (base + rand() * amplitude) units along the straight line it
-- moved this update, timed where it passed there; the distance since its last child carries over as a byte (256ths
-- of the longest gap). Elem flag 0x8000 gives the child the elem's orientation (no exported elem sets it: the elem's
-- frame stands in)
local function emitAlong(elem, fr, x0, y0, z0, x1, y1, z1, t0, t1)
    local el = elem.el
    local dx, dy, dz = x1 - x0, y1 - y0, z1 - z0
    local dist = sqrt(dx * dx + dy * dy + dz * dz)
    if dist == 0 then return end
    local fx, fy, fz = dx / dist, dy / dist, dz / dist
    local gap = randRange(el.ed, elem.seed, RAND.EMIT_DIST) + el.edv[1]
    local spread = el.edv[2]
    local longest = gap + spread
    if longest <= 0 then return end
    local last = -longest * elem.emitResidual / 256
    local at = math.random() * spread + gap + last
    while at <= dist do
        if at < 0 then at = 0 end
        local f = at / dist
        local px, py, pz = x0 + dx * f, y0 + dy * f, z0 + dz * f
        local child
        if band(el.f, EMIT_ORIENTED) ~= 0 then
            child = copyFrame(fr)
            child.px, child.py, child.pz = px, py, pz
        else
            child = frameAlong(px, py, pz, fx, fy, fz)
        end
        spawnEffect(el.emit, child, t0 + floor((t1 - t0) * f))
        last = at
        at = math.random() * spread + gap + at
    end
    elem.emitResidual = band(truncate((dist - last) * 256 / longest + TRUNCATE_BIAS), 0xFF)
end

-- per update: elems that integrate (gravity, world graph, collision) move incrementally like FX_UpdateElement;
-- the rest are evaluated where they're drawn. An emitter drops its children along the line it moved.
local function updateElem(effect, elem, now)
    local el = elem.el
    local stop = elem.msecBegin + elem.life
    local t1 = min(now, stop)
    local t0 = max(elem.msecUpdate, elem.msecBegin)
    if t1 > t0 then
        local hasColl = band(el.f, USE_COLLISION) ~= 0
        -- Step colliding debris at 30 Hz (matching IW4's tick cadence) instead of 200+ Hz client render FPS
        if hasColl and not el.emit and not elem.resting and t1 < stop and (t1 - t0) < COLLIDE_STEP_MSEC then
            return true
        end
        local x0, y0, z0
        if el.emit then
            x0, y0, z0 = elem.ex, elem.ey, elem.ez
            if not x0 then
                local _
                _, x0, y0, z0 = elemPosition(effect, elem, t0)
            end
        end
        if hasColl or band(el.f, INTEGRATED) ~= 0 then
            local fr = elemFrame(effect, elem)
            if hasColl then
                if not elem.resting and not collideStep(effect, elem, fr, t0, t1) then return false end
            else
                local x, y, z = toWorld(fr, elem.x, elem.y, elem.z)
                elem.x, elem.y, elem.z = toLocal(fr, stepPosition(elem, fr, t0, t1, x, y, z))
            end
        end
        if el.emit then
            local fr, x1, y1, z1 = elemPosition(effect, elem, t1)
            emitAlong(elem, fr, x0, y0, z0, x1, y1, z1, t0, t1)
            elem.ex, elem.ey, elem.ez = x1, y1, z1
        end
    end
    elem.msecUpdate = max(elem.msecUpdate, t1)
    return now < stop
end

local function releaseElem(elem)
    if elem.model and IsValid(elem.model) then elem.model:Remove() end
    elem.model = nil
    elemCount = elemCount - 1
end

-- Drawing

local quads, quadCount = {}, 0
local lights = {}
local flares = {}

-- FX_AtlasFrame (0x4FBB90): (u0, v0, du, dv)
local function atlasRect(el, elem, u, elapsed)
    local at = el.at
    local count = at[7]
    if count <= 1 then return 0, 0, 1, 1 end
    local behavior = at[1]
    local start = band(behavior, ATLAS_START_MASK)
    local frame
    if start == ATLAS_START_RANDOM then
        frame = floor(count * RB[elem.seed + RAND.ATLAS + 1] / 65536)
    elseif start == ATLAS_START_INDEXED then
        frame = band(count - 1, elem.sequence)
    else
        frame = at[2]
    end
    if band(behavior, ATLAS_PLAY_OVER_LIFE) ~= 0 then
        frame = frame + floor(u * count)
    elseif at[3] ~= 0 then
        frame = frame + floor(at[3] * floor(elapsed) / 1000)
    end
    if band(behavior, ATLAS_LOOP_ONLY_N) ~= 0 and frame >= count * at[4] then frame = count - 1 end
    frame = band(frame, count - 1)
    local cols, rows = 2 ^ at[5], 2 ^ at[6]
    local col = frame % cols
    local row = floor(frame / cols)
    return col / cols, row / rows, 1 / cols, 1 / rows
end

local function newQuad(info, s, x, y, z)
    quadCount = quadCount + 1
    local q = quads[quadCount]
    if not q then
        q = {}
        quads[quadCount] = q
    end
    q.info = info
    local r, g, b, a = s.r, s.g, s.b, s.a
    q.r1, q.g1, q.b1, q.a1, q.r2, q.g2, q.b2, q.a2 = r, g, b, a, r, g, b, a
    q.r3, q.g3, q.b3, q.a3, q.r4, q.g4, q.b4, q.a4 = r, g, b, a, r, g, b, a
    local dx, dy, dz = x - view.ox, y - view.oy, z - view.oz
    local distSqr = dx * dx + dy * dy + dz * dz
    q.dist = distSqr
    -- 128-unit depth slabs descending, with material id tiebreaker so co-located explosion/smoke sprites batch cleanly
    q.sortKey = floor(sqrt(distSqr) * 0.0078125) * 1024 - (info.id or 0)
    return q
end

local function pushQuad(info, s, x, y, z, ax, ay, az, bx, by, bz, u0, v0, du, dv)
    local q = newQuad(info, s, x, y, z)
    local c, sn = cos(s.rotation), sin(s.rotation)
    -- FX_GenerateSpriteVerts: left = A sin + B cos, up = -A cos + B sin, half extents size0 / size1
    local lx, ly, lz = (ax * sn + bx * c) * s.size0, (ay * sn + by * c) * s.size0, (az * sn + bz * c) * s.size0
    local ux, uy, uz = (bx * sn - ax * c) * s.size1, (by * sn - ay * c) * s.size1, (bz * sn - az * c) * s.size1
    q.x1, q.y1, q.z1, q.s1, q.t1 = x - lx + ux, y - ly + uy, z - lz + uz, u0, v0 + dv
    q.x2, q.y2, q.z2, q.s2, q.t2 = x - lx - ux, y - ly - uy, z - lz - uz, u0, v0
    q.x3, q.y3, q.z3, q.s3, q.t3 = x + lx - ux, y + ly - uy, z + lz - uz, u0 + du, v0
    q.x4, q.y4, q.z4, q.s4, q.t4 = x + lx + ux, y + ly + uy, z + lz + uz, u0 + du, v0 + dv
end

-- a quad from four (x, y, z, u, v) corners
local function pushCorners(info, s, a, b, c, d)
    local q = newQuad(info, s, (a[1] + c[1]) * 0.5, (a[2] + c[2]) * 0.5, (a[3] + c[3]) * 0.5)
    q.x1, q.y1, q.z1, q.s1, q.t1 = a[1], a[2], a[3], a[4], a[5]
    q.x2, q.y2, q.z2, q.s2, q.t2 = b[1], b[2], b[3], b[4], b[5]
    q.x3, q.y3, q.z3, q.s3, q.t3 = c[1], c[2], c[3], c[4], c[5]
    q.x4, q.y4, q.z4, q.s4, q.t4 = d[1], d[2], d[3], d[4], d[5]
end

-- 0x511470: the boost runs the spark clock up to boostFactor + 1 times faster, easing out over boostTime
local function boostedTime(sf, elapsed)
    local T, B = sf.boostTime, sf.boostFactor
    if T <= 0 then return elapsed, 1 end
    local t, extra, scale = elapsed, 0, 1
    if elapsed >= T then
        t, extra = T, elapsed - T
    else
        scale = (1 - sin(elapsed * (SPARK.HALF_PI / T))) * B + 1
    end
    return (B + 1) * t + (cos(SPARK.HALF_PI / T * t) - 1) * (T * B / SPARK.HALF_PI) + extra, scale
end

local function sparkPoint(path, segment, tau, gravity)
    local p, v = path.pos[segment], path.vel[segment]
    return p[1] + v[1] * tau, p[2] + v[2] * tau, p[3] + v[3] * tau + gravity * tau * tau * 0.5
end

-- 0x511070: a camera-facing ribbon through four points, half width size0 / 2, its ends pushed out by half a width
local function pushRibbon(info, s, points, u0, u1)
    local half = s.size0 * 0.5
    local sides, caps = {}, {}
    for k = 1, 3 do
        local p, n = points[k], points[k + 1]
        local dx, dy, dz = normalize(n[1] - p[1], n[2] - p[2], n[3] - p[3])
        local cx, cy, cz = view.ox - p[1], view.oy - p[2], view.oz - p[3]
        local sx, sy, sz = normalize(dy * cz - dz * cy + SPARK.CAP_NUDGE, dz * cx - dx * cz, dx * cy - dy * cx)
        local mx, my, mz = normalize(cy * sz - cz * sy, cz * sx - cx * sz, cx * sy - cy * sx)
        sides[k] = {sx * half, sy * half, sz * half}
        caps[k] = {mx * half, my * half, mz * half}
    end
    local function corner(p, side, sign, cap, capSign, u)
        local x, y, z = p[1] + side[1] * sign, p[2] + side[2] * sign, p[3] + side[3] * sign
        if cap then x, y, z = x + cap[1] * capSign, y + cap[2] * capSign, z + cap[3] * capSign end
        return {x, y, z, u, p[4]}
    end
    local v0, v2 = corner(points[1], sides[1], -1, caps[1], -1, u0), corner(points[1], sides[1], 1, caps[1], -1, u1)
    local v1, v3 = corner(points[2], sides[2], -1, nil, 0, u0), corner(points[2], sides[2], 1, nil, 0, u1)
    local v4, v6 = corner(points[3], sides[2], -1, nil, 0, u0), corner(points[3], sides[2], 1, nil, 0, u1)
    local v5, v7 = corner(points[4], sides[3], -1, caps[3], 1, u0), corner(points[4], sides[3], 1, caps[3], 1, u1)
    pushCorners(info, s, v0, v1, v3, v2)
    pushCorners(info, s, v1, v4, v6, v3)
    pushCorners(info, s, v4, v5, v7, v6)
end

-- 0x511980: spark j runs j * sparkSpacing behind the fountain's (boosted) clock, wraps every loopTime, and shows
-- the last sparkLength (scaled by the boost) of its path; its atlas cell is its index in the block
local function drawSparks(elem, s, info, elapsed)
    local el, sf = elem.el, elem.el.sf
    local now, scale = boostedTime(sf, elapsed)
    local length = sf.sparkLength * scale
    local cols, rows = 2 ^ el.at[5], 2 ^ el.at[6]
    for j, path in ipairs(elem.sparks) do
        local t = now - (j - 1) * sf.sparkSpacing
        if sf.loopTime > 0 and sf.loopTime < t then
            repeat t = t - sf.loopTime until not (t > sf.loopTime)
        end
        local times = path.times
        local from, to = 1, 1
        while from <= SPARK.SEGMENTS and times[from] <= t - length do from = from + 1 end
        to = from
        while to <= SPARK.SEGMENTS and times[to] <= t do to = to + 1 end
        local start = t - length
        local first, last = from - 1, to - 1
        local visible = true
        if first == 0 then
            if last == 0 then visible = false end
            first, start = 1, 0
        end
        if visible then
            local index = (j - 1) % SPARK.BLOCK
            local u0 = index % cols / cols
            local row = floor(index / cols) % rows / rows
            local points = {}
            if first == last then
                if last == SPARK.SEGMENTS then
                    local p = path.pos[last]
                    for k = 1, 4 do points[k] = {p[1], p[2], p[3], SPARK.RIBBON_V[k] / rows + row} end
                else
                    local gravity = first == SPARK.SEGMENTS and 0 or sf.gravity
                    local step = (t - start) / 3
                    local tau = start - times[first]
                    for k = 1, 4 do
                        local x, y, z = sparkPoint(path, first, tau, gravity)
                        points[k] = {x, y, z, SPARK.RIBBON_V[k] / rows + row}
                        tau = tau + step
                    end
                end
            else
                local boundary = times[last]
                local inv = 1 / (t - start)
                local half = (boundary - start) * 0.5
                local gravity = first == SPARK.SEGMENTS and 0 or sf.gravity
                local tau, v = start - times[first], 0
                for k = 1, 2 do
                    local x, y, z = sparkPoint(path, first, tau, gravity)
                    points[k] = {x, y, z, v / rows + row}
                    tau, v = tau + half, v + half * inv
                end
                local tail = t - boundary
                tau = 0
                for k = 3, 4 do
                    local x, y, z
                    if last == SPARK.SEGMENTS then
                        local p = path.pos[last]
                        x, y, z = p[1], p[2], p[3]
                    else
                        x, y, z = sparkPoint(path, last, tau, 0)
                    end
                    points[k] = {x, y, z, v / rows + row}
                    tau, v = tau + tail, v + tail * inv
                end
            end
            pushRibbon(info, s, points, u0, u0 + 1 / cols)
        end
    end
end

local function drawModelElem(effect, elem, fr, x, y, z, elapsed, s)
    local model = elem.model
    if not IsValid(model) or s.scale == 0 then return end
    local el, seed = elem.el, elem.seed
    -- 0x4FC940: the spin stops over 300 ms once the elem has come to rest
    local restMsec = elem.atRest * elem.life / 255
    local spin = elapsed
    local over = elapsed - restMsec
    if over > 0 then
        spin = over < MODEL_SPIN_STOP_MSEC and elapsed - over * over / (MODEL_SPIN_STOP_MSEC * 2)
            or restMsec + MODEL_SPIN_STOP_MSEC * 0.5
    end
    local p = randRange(el.ang[1], seed, RAND.ANGLES) + randRange(el.av[1], seed, RAND.ANGVEL) * spin
    local yw = randRange(el.ang[2], seed, RAND.ANGLES + 1) + randRange(el.av[2], seed, RAND.ANGVEL + 1) * spin
    local rl = randRange(el.ang[3], seed, RAND.ANGLES + 2) + randRange(el.av[3], seed, RAND.ANGVEL + 2) * spin
    -- AnglesToAxis (radians) times the elem's frame
    local sp, cp, sy, cy, sr, cr = sin(p), cos(p), sin(yw), cos(yw), sin(rl), cos(rl)
    local a0x, a0y, a0z = cp * cy, cp * sy, -sp
    local a2x, a2y, a2z = cr * sp * cy + sr * sy, cr * sp * sy - sr * cy, cr * cp
    local fwd, up, pos = scratch.fwd, scratch.up, scratch.pos
    fwd:SetUnpacked(a0x * fr.fx + a0y * fr.lx + a0z * fr.ux, a0x * fr.fy + a0y * fr.ly + a0z * fr.uy,
        a0x * fr.fz + a0y * fr.lz + a0z * fr.uz)
    up:SetUnpacked(a2x * fr.fx + a2y * fr.lx + a2z * fr.ux, a2x * fr.fy + a2y * fr.ly + a2z * fr.uy,
        a2x * fr.fz + a2y * fr.lz + a2z * fr.uz)
    pos:SetUnpacked(x, y, z)
    model:SetPos(pos)
    model:SetAngles(fwd:AngleEx(up))
    model:SetModelScale(s.scale, 0)
    model:SetupBones()
    model:DrawModel()
end

-- 0x4FD350: the texture's v offset: back by the first born cross-section's whole repeats, scrolling with time
local function trailScroll(repeatDist, period, firstDistance, now)
    local base = -floor(firstDistance / repeatDist)
    if period == 0 then return base end
    local m = now % abs(period)
    if period > 0 then return base - m / period end
    return 1 - m / period + base
end

-- 0x4FC4A0: a cross-section's vertices, the trail's 2D verts scaled by size0 / size1 in the rotated basis; each
-- vertex's normal is its 2D normal in the same basis, unscaled (what the falloff techsets read). The texture's U runs
-- along the trail (the section's uCoord, packed in the texcoord's high half, which the shaders read as U) and V across
-- it (the 2D vert's texCoord)
-- Reusable trail section and vertex buffers so drawTrail allocates zero tables per frame
local trailSections = {}
local trailVertsA, trailVertsB = {}, {}

local function allocTrailSection(idx)
    local sec = trailSections[idx]
    if not sec then
        sec = {}
        trailSections[idx] = sec
    end
    return sec
end

local function trailSectionInto(tr, sec, out)
    local c, s = cos(sec.rotation), sin(sec.rotation)
    local ax, ay, az = sec.bx * s + sec.ax * c, sec.by * s + sec.ay * c, sec.bz * s + sec.az * c
    local bx, by, bz = sec.ax * s - sec.bx * c, sec.ay * s - sec.by * c, sec.az * s - sec.bz * c
    for i, vert in ipairs(tr.verts) do
        local p, q = vert[1] * sec.size0, vert[2] * sec.size1
        local n, m = vert[3], vert[4]
        local dst = out[i]
        if not dst then
            dst = {}
            out[i] = dst
        end
        dst[1] = sec.x + ax * p + bx * q
        dst[2] = sec.y + ay * p + by * q
        dst[3] = sec.z + az * p + bz * q
        dst[4] = sec.v
        dst[5] = vert[5]
        dst[6] = ax * n + bx * m
        dst[7] = ay * n + by * m
        dst[8] = az * n + bz * m
    end
    return out
end

-- MW2's effect_*falloff* techsets (their vertex shader, disassembled from the zone): t = saturate(cos^2 * z + w), cos
-- between the eye-to-vertex direction and the vertex normal, so a ribbon seen edge-on fades out; the colour takes
-- lerp(end colour, begin colour, t), a blended material's alpha t, an additive one's colour t instead
local function falloffColor(falloff, additive, corner, r, g, b, a)
    local dx, dy, dz = normalize(corner[1] - view.ox, corner[2] - view.oy, corner[3] - view.oz)
    local c = dx * corner[6] + dy * corner[7] + dz * corner[8]
    local t = min(max(c * c * falloff[1] + falloff[2], 0), 1)
    local kr = falloff[6] + (falloff[3] - falloff[6]) * t
    local kg = falloff[7] + (falloff[4] - falloff[7]) * t
    local kb = falloff[8] + (falloff[5] - falloff[8]) * t
    if additive then return r * kr * t, g * kg * t, b * kb * t, a end
    return r * kr, g * kg, b * kb, a * t
end

-- whether a trail strip's winding faces the eye: the normal of its loop a0 a1 b1 b0, (b1 - a0) x (b0 - a1), which is
-- where its vertex normals point. A back-culled trail (most of MW2's, GFXS0_CULL in the material's state bits) draws
-- only the strips facing the eye; each of its planes comes twice, one strip per side
local function trailStripFaces(a0, a1, b0, b1, cx, cy, cz)
    local ux, uy, uz = b1[1] - a0[1], b1[2] - a0[2], b1[3] - a0[3]
    local vx, vy, vz = b0[1] - a1[1], b0[2] - a1[2], b0[3] - a1[3]
    local nx, ny, nz = uy * vz - uz * vy, uz * vx - ux * vz, ux * vy - uy * vx
    return nx * (view.ox - cx) + ny * (view.oy - cy) + nz * (view.oz - cz) > 0
end

local function lerpSectionInto(out, a, b, f)
    out.x = a.x + (b.x - a.x) * f
    out.y = a.y + (b.y - a.y) * f
    out.z = a.z + (b.z - a.z) * f
    out.ax = a.ax + (b.ax - a.ax) * f
    out.ay = a.ay + (b.ay - a.ay) * f
    out.az = a.az + (b.az - a.az) * f
    out.bx = a.bx + (b.bx - a.bx) * f
    out.by = a.by + (b.by - a.by) * f
    out.bz = a.bz + (b.bz - a.bz) * f
    out.v = a.v + (b.v - a.v) * f
    out.rotation = a.rotation
    out.size0, out.size1 = a.size0, a.size1
    out.r, out.g, out.b, out.a, out.seed = a.r, a.g, a.b, a.a, a.seed
    return out
end

local scratchDeadSec = {}

-- FX_DrawTrail (0x4FD4F0): cross-sections from the oldest born one on, each with its visual state; a dead one before
-- a living one leaves a section at the exact end of life; the oldest living section of sequence 0 is transparent;
-- consecutive sections are joined by a quad per index pair (0x4FC3E0)
local function drawTrail(effect, el, trail, now)
    local tr = el.trail
    local first
    local elems = trail.elems
    for i = 1, #elems do
        local e = elems[i]
        if e.msecBegin <= now then
            first = e
            break
        end
    end
    if not first then return end
    local scroll = trailScroll(tr.repeatDist, tr.scrollTimeMsec, first.distance, now)
    local secCount, prev, prevU = 0, nil, 1
    local alongPath = band(el.f, TRAIL_ALONG_PATH) ~= 0
    local invRepeat = 1 / tr.repeatDist
    for index = 1, #elems do
        local e = elems[index]
        if e.msecBegin <= now then
            local u = (now - e.msecBegin) / e.life
            local s = visualState(el, e.seed, min(u, 1), e.life, effect)
            local alpha = floor(distanceFade(el, viewDistance(e.x, e.y, e.z)) * s.a / 256)
            local sec = u < 1 and allocTrailSection(secCount + 2) or scratchDeadSec
            sec.x, sec.y, sec.z = e.x, e.y, e.z
            sec.ax, sec.ay, sec.az = e.ax, e.ay, e.az
            sec.bx, sec.by, sec.bz = e.bx, e.by, e.bz
            sec.rotation, sec.size0, sec.size1 = s.rotation, s.size0, s.size1
            sec.v = e.distance * invRepeat + scroll
            sec.r, sec.g, sec.b, sec.a, sec.seed = s.r, s.g, s.b, alpha, e.seed
            if alongPath and index ~= 1 and prev then
                local dx, dy, dz = normalize(e.x - prev.x, e.y - prev.y, e.z - prev.z)
                local len = sqrt(dy * dy + dx * dx)
                if len ~= 0 then
                    sec.ax, sec.ay, sec.az = dy / len, -dx / len, 0
                    sec.bx, sec.by, sec.bz = normalize(sec.ay * dz - sec.az * dy, sec.az * dx - sec.ax * dz,
                        sec.ax * dy - sec.ay * dx)
                end
            end
            if u < 1 then
                if index == 1 then
                    if e.sequence == 0 then sec.a = 0 end
                elseif prevU >= 1 and prev then
                    secCount = secCount + 1
                    lerpSectionInto(allocTrailSection(secCount), prev, sec, (1 - prevU) / (u - prevU))
                end
                secCount = secCount + 1
                if trailSections[secCount] ~= sec then
                    local dst = allocTrailSection(secCount)
                    dst.x, dst.y, dst.z = sec.x, sec.y, sec.z
                    dst.ax, dst.ay, dst.az = sec.ax, sec.ay, sec.az
                    dst.bx, dst.by, dst.bz = sec.bx, sec.by, sec.bz
                    dst.rotation, dst.size0, dst.size1 = sec.rotation, sec.size0, sec.size1
                    dst.v = sec.v
                    dst.r, dst.g, dst.b, dst.a, dst.seed = sec.r, sec.g, sec.b, sec.a, sec.seed
                    sec = dst
                end
            end
            prev, prevU = sec, u
        end
    end
    if secCount < 2 then return end

    local pairsList = tr.inds
    local va, vb = trailVertsA, trailVertsB
    local vaValid = false
    for k = 1, secCount - 1 do
        local a, b = trailSections[k], trailSections[k + 1]
        local info = materialInfo[el.vis[visualIndex(el, b.seed)]]
        local drawSeg = info and info.mat and (a.a > 0 or b.a > 0 or info.refract)
        local cx, cy, cz
        if drawSeg then
            cx, cy, cz = (a.x + b.x) * 0.5, (a.y + b.y) * 0.5, (a.z + b.z) * 0.5
            local ddx, ddy, ddz = b.x - a.x, b.y - a.y, b.z - a.z
            local segRadius = max(a.size0, a.size1, b.size0, b.size1) + sqrt(ddx * ddx + ddy * ddy + ddz * ddz) * 0.5
            if outsideFrustum(cx, cy, cz, segRadius) then
                drawSeg = false
            end
        end
        if drawSeg then
            if not vaValid then
                trailSectionInto(tr, a, va)
            end
            trailSectionInto(tr, b, vb)
            local falloff, additive = info.falloff, info.blend ~= "blend"
            local cull = info.cull == "back" and 1 or info.cull == "front" and -1 or nil
            for p = 1, #pairsList - 1, 2 do
                local i0, i1 = pairsList[p] + 1, pairsList[p + 1] + 1
                local c1, c2, c3, c4 = va[i1], vb[i1], vb[i0], va[i0]
                if not cull or trailStripFaces(va[i0], va[i1], vb[i0], vb[i1], cx, cy, cz) == (cull > 0) then
                    local q = newQuad(info, a, cx, cy, cz)
                    q.x1, q.y1, q.z1, q.s1, q.t1 = c1[1], c1[2], c1[3], c1[4], c1[5]
                    q.x2, q.y2, q.z2, q.s2, q.t2 = c2[1], c2[2], c2[3], c2[4], c2[5]
                    q.x3, q.y3, q.z3, q.s3, q.t3 = c3[1], c3[2], c3[3], c3[4], c3[5]
                    q.x4, q.y4, q.z4, q.s4, q.t4 = c4[1], c4[2], c4[3], c4[4], c4[5]
                    q.r2, q.g2, q.b2, q.a2 = b.r, b.g, b.b, b.a
                    q.r3, q.g3, q.b3, q.a3 = b.r, b.g, b.b, b.a
                    if falloff then
                        q.r1, q.g1, q.b1, q.a1 = falloffColor(falloff, additive, c1, q.r1, q.g1, q.b1, q.a1)
                        q.r2, q.g2, q.b2, q.a2 = falloffColor(falloff, additive, c2, q.r2, q.g2, q.b2, q.a2)
                        q.r3, q.g3, q.b3, q.a3 = falloffColor(falloff, additive, c3, q.r3, q.g3, q.b3, q.a3)
                        q.r4, q.g4, q.b4, q.a4 = falloffColor(falloff, additive, c4, q.r4, q.g4, q.b4, q.a4)
                    end
                end
            end
            va, vb = vb, va
            vaValid = true
        else
            vaValid = false
        end
    end
end

-- an elem is drawn while it lives, as updateElem keeps it: from msecBegin up to msecBegin + life. A grenade explosion's
-- billboards live 0 + rand(500) ms, so now and then one gets no life at all; drawn, its time came out 0 / 0 and the
-- keyframe lookup failed (USER 2026-10-25: cl_cod_mw2fx.lua:799 attempt to index local 'a')
local function alive(elem, now)
    return elem.msecBegin <= now and now < elem.msecBegin + elem.life
end

-- one elem's draw (FX_DrawElement 0x4FD2A0 and the type table at 0x695DE8)
local function buildElem(effect, elem, now)
    local el = elem.el
    if not alive(elem, now) or el.t == TYPE_MODEL then return end
    local elapsed = min(now - elem.msecBegin, elem.life)
    local u = elapsed / elem.life
    local fr, x, y, z = elemPosition(effect, elem, now)
    local s = visualState(el, elem.seed, u, elem.life, effect)
    local dist = viewDistance(x, y, z)
    local fade = distanceFade(el, dist)
    s.a = floor(fade * s.a / 256)
    if el.t == TYPE_OMNI then
        if not dlightsEnabled or dist > s.size0 + DIST_DLIGHT_MARGIN then return end
        -- (a Ghosts elem carries its HDR terms, gh)
        local scale = el.gh and s.scale * ghostsLightScale or s.scale
        lights[#lights + 1] = {elem = elem, x = x, y = y, z = z, radius = s.size0, scale = scale,
            r = s.r, g = s.g, b = s.b}
        return
    end
    local info = el.vis and el.infos[visualIndex(el, elem.seed)]
    if not info or not info.mat or s.a <= 0 and not info.refract then return end
    if el.t == TYPE_SPARK_FOUNTAIN then
        if elem.sparks and s.scale ~= 0 then drawSparks(elem, s, info, elapsed) end
        return
    end
    local u0, v0, du, dv = atlasRect(el, elem, u, elapsed)
    if el.t == TYPE_FLARE then
        flares[#flares + 1] = {info = info, x = x, y = y, z = z, pos = el.flare and el.flare.pos or 0, size = s.size0,
            r = s.r, g = s.g, b = s.b, a = s.a, u0 = u0, v0 = v0, du = du, dv = dv}
        return
    end
    if el.t == TYPE_BILLBOARD or el.t == TYPE_CLOUD then
        if outsideFrustum(x, y, z, max(s.size0, s.size1) * 1.42) then return end
        pushQuad(info, s, x, y, z, view.ux, view.uy, view.uz, view.rx, view.ry, view.rz, u0, v0, du, dv)
    elseif el.t == TYPE_ORIENTED then
        if outsideFrustum(x, y, z, max(s.size0, s.size1) * 1.42) then return end
        pushQuad(info, s, x, y, z, fr.ux, fr.uy, fr.uz, fr.lx, fr.ly, fr.lz, u0, v0, du, dv)
    elseif el.t == TYPE_TAIL then
        local dx, dy, dz = normalize(elemVelocity(elem, fr, u))
        x, y, z = x - dx * s.size1, y - dy * s.size1, z - dz * s.size1
        if outsideFrustum(x, y, z, max(s.size0, s.size1) * 1.42) then return end
        local cx, cy, cz = view.ox - x, view.oy - y, view.oz - z
        local ax, ay, az = normalize(dy * cz - dz * cy, dz * cx - dx * cz, dx * cy - dy * cx)
        pushQuad(info, s, x, y, z, dx, dy, dz, ax, ay, az, u0, v0, du, dv)
    end
end

-- Pure-Lua descending sort on quads[lo..hi] by sortKey so LuaJIT compiles it without C-to-Lua callbacks
local function sortQuadRange(arr, lo, hi)
    while hi - lo > 12 do
        local mid = floor((lo + hi) * 0.5)
        local pivot = arr[mid].sortKey
        local i, j = lo, hi
        while i <= j do
            while arr[i].sortKey > pivot do i = i + 1 end
            while arr[j].sortKey < pivot do j = j - 1 end
            if i <= j then
                arr[i], arr[j] = arr[j], arr[i]
                i, j = i + 1, j - 1
            end
        end
        if j - lo < hi - i then
            if lo < j then sortQuadRange(arr, lo, j) end
            lo = i
        else
            if i < hi then sortQuadRange(arr, i, hi) end
            hi = j
        end
    end
    for i = lo + 1, hi do
        local q = arr[i]
        local key = q.sortKey
        local j = i - 1
        while j >= lo and arr[j].sortKey < key do
            arr[j + 1] = arr[j]
            j = j - 1
        end
        arr[j + 1] = q
    end
end

-- one quad corner; tint = the material's colorTint. A screen material's pixel shader outputs rgb * a (its texture
-- was premultiplied when built), so its vertex colour is premultiplied here
local function quadVertex(x, y, z, s, t, r, g, b, a, tint, premultiply)
    r, g, b, a = min(r * tint[1], 255), min(g * tint[2], 255), min(b * tint[3], 255), min(a * tint[4], 255)
    if premultiply then
        local f = a / 255
        r, g, b = r * f, g * f, b * f
    end
    local pos = scratch.pos
    pos:SetUnpacked(x, y, z)
    mesh.Position(pos)
    mesh.TexCoord(0, s, t)
    mesh.Color(r, g, b, a)
    mesh.AdvanceVertex()
end

local NO_TINT = {1, 1, 1, 1}

local function drawQuads()
    if quadCount == 0 then return end
    if quadCount > 1 then sortQuadRange(quads, 1, quadCount) end
    local refracted = false
    local i = 1
    while i <= quadCount do
        local info = quads[i].info
        local j = i
        while j < quadCount and quads[j + 1].info == info do j = j + 1 end
        if info.refract and not refracted then
            render.UpdateRefractTexture()
            refracted = true
        end
        render.SetMaterial(info.mat)
        -- MW2's *_screen_* techsets blend GFXS invdestcolor / one; the destination alpha is left alone
        if info.screen then
            render.OverrideBlend(true, BLEND_ONE_MINUS_DST_COLOR, BLEND_ONE, BLENDFUNC_ADD, BLEND_ZERO, BLEND_ONE,
                BLENDFUNC_ADD)
        end
        mesh.Begin(MATERIAL_QUADS, j - i + 1)
        local tint, premultiply = info.tint or NO_TINT, info.screen
        for k = i, j do
            local q = quads[k]
            quadVertex(q.x1, q.y1, q.z1, q.s1, q.t1, q.r1, q.g1, q.b1, q.a1, tint, premultiply)
            quadVertex(q.x2, q.y2, q.z2, q.s2, q.t2, q.r2, q.g2, q.b2, q.a2, tint, premultiply)
            quadVertex(q.x3, q.y3, q.z3, q.s3, q.t3, q.r3, q.g3, q.b3, q.a3, tint, premultiply)
            quadVertex(q.x4, q.y4, q.z4, q.s4, q.t4, q.r4, q.g4, q.b4, q.a4, tint, premultiply)
        end
        mesh.End()
        if info.screen then render.OverrideBlend(false) end
        i = j + 1
    end
end

-- IW6 lens flares: each sprite sits on the line from the effect's screen point through the screen's centre (position
-- -1 at the effect, 0 at the centre), sized in 480-line units, while the effect itself is in view and unblocked
local function drawFlares()
    if #flares == 0 then return end
    local eye = EyePos()
    local w, h = ScrW(), ScrH()
    local screens = {}
    for _, f in ipairs(flares) do
        local at = Vector(f.x, f.y, f.z)
        local key = f.x .. ":" .. f.y .. ":" .. f.z
        local screen = screens[key]
        if screen == nil then
            local p = at:ToScreen()
            local tr = util.TraceLine({start = eye, endpos = at, mask = MASK_OPAQUE})
            screen = p.visible and tr.Fraction > 0.999 and p or false
            screens[key] = screen
        end
        f.screen = screen
    end
    cam.Start2D()
    for _, f in ipairs(flares) do
        if f.screen and f.a > 0 then
            local cx, cy = w * 0.5, h * 0.5
            local px, py = cx - (f.screen.x - cx) * f.pos, cy - (f.screen.y - cy) * f.pos
            local half = f.size * h / FLARE_LINES
            surface.SetMaterial(f.info.mat)
            surface.SetDrawColor(f.r, f.g, f.b, f.a)
            surface.DrawTexturedRectUV(px - half, py - half, half * 2, half * 2, f.u0, f.v0, f.u0 + f.du,
                f.v0 + f.dv)
        end
    end
    cam.End2D()
end

-- omni lights: radius = size0, colour = rgb * scale / 255 (0x4FCF70); Source lights take colour * 2^exponent
-- Throttled to 60 Hz and capped to 2 active lights so rapid fire doesn't flood CPU lightmap rebuilds.
local function drawLights()
    local nLights = #lights
    if nLights == 0 then return end
    local curT = CurTime()
    if scratch.lastLightUpdate and curT - scratch.lastLightUpdate < 0.016 then return end
    scratch.lastLightUpdate = curT
    local pos = scratch.pos
    local startIdx = max(1, nLights - 1)
    for idx = startIdx, nLights do
        local light = lights[idx]
        local elem = light.elem
        if not elem.lightId then
            lightSlot = (lightSlot + 1) % LIGHT_SLOTS
            elem.lightId = LIGHT_BASE + lightSlot
        end
        local intensity = max(light.r, light.g, light.b) * light.scale / 255
        if intensity > 0 and light.radius > 0 then
            local exponent = max(ceil(math.log(intensity, 2)), 0)
            local k = light.scale / 2 ^ exponent
            local dl = DynamicLight(elem.lightId)
            if dl then
                pos:SetUnpacked(light.x, light.y, light.z)
                dl.pos = pos
                dl.r, dl.g, dl.b = min(light.r * k, 255), min(light.g * k, 255), min(light.b * k, 255)
                dl.brightness = exponent
                dl.size = light.radius
                dl.decay = 0
                dl.dietime = curT + 0.08
            end
        end
    end
end

-- Update

-- an effect bolted to an entity follows its pose and adds up the distance it travels; it stops when the entity goes
local function followEntity(effect)
    local ent = effect.entity
    if not IsValid(ent) then
        effect.entity = nil
        effect.looping = false
        return effect.frame, effect.distance
    end
    local from = effect.frame
    local to = effect.gun and frameFromViewModel(ent, effect.tag) or frameFromEntity(ent, effect.tag)
    local d0 = effect.distance
    local dx, dy, dz = to.px - from.px, to.py - from.py, to.pz - from.pz
    effect.distance = d0 + sqrt(dx * dx + dy * dy + dz * dz)
    effect.frame = to
    return from, d0
end

local function updateEffects(now)
    local i = 1
    while i <= #effects do
        local effect = effects[i]
        local def = effect.def
        local from, d0 = effect.frame, effect.distance
        if effect.entity then from, d0 = followEntity(effect) end
        if effect.looping and now > effect.msecUpdate then
            for index = 1, def.looping do
                local el = def.elems[index]
                if el.t == TYPE_TRAIL then
                    local trail = effect.trails[index]
                    if trail then
                        updateTrail(effect, el, trail, from, effect.frame, effect.msecUpdate, now, d0, effect.distance,
                            now)
                    end
                else
                    spawnLooping(effect, index, effect.msecUpdate, now, now)
                end
            end
            if now - effect.msecBegin > def.loopLife then effect.looping = false end
        end
        effect.msecUpdate = max(effect.msecUpdate, now)
        local trailElems = 0
        for index, trail in pairs(effect.trails) do
            updateTrailElems(effect, def.elems[index], trail, now)
            trailElems = trailElems + #trail.elems
        end
        local elems = effect.elems
        local j = 1
        while j <= #elems do
            local elem = elems[j]
            if updateElem(effect, elem, now) then
                j = j + 1
            else
                releaseElem(elem)
                elems[j] = elems[#elems]
                elems[#elems] = nil
            end
        end
        if #elems == 0 and trailElems == 0 and not effect.looping and now >= effect.msecBegin then
            effects[i] = effects[#effects]
            effects[#effects] = nil
        else
            i = i + 1
        end
    end
end

-- Public

function playEffectAt(name, x, y, z, nx, ny, nz, msecBegin)
    local fr = frameFromForward(x, y, z, normalize(quantizeDir(nx, ny, nz)))
    return spawnEffect(name, fr, msecBegin)
end

function FX.Play(name, pos, normal)
    if not cvEnable:GetBool() or not loadData() then return end
    normal = normal or vector_up
    return playEffectAt(name, pos.x, pos.y, pos.z, normal.x, normal.y, normal.z,
        floor(UnPredictedCurTime() * 1000))
end

-- an effect bolted to an entity (a missile's projTrailEffect): it follows the entity until the entity is gone
-- tag: an attachment of the entity's model the effect rides (tag_fx for missiles), else the entity's origin
-- gun: ent is the first-person viewmodel (a viewFlashEffect on tag_flash), its tags mapped out of the gun's FOV
function FX.PlayOnEntity(name, ent, tag, gun)
    if not cvEnable:GetBool() or not loadData() or not IsValid(ent) then return end
    local frame = gun and frameFromViewModel(ent, tag) or frameFromEntity(ent, tag)
    local effect = spawnEffect(name, frame, floor(UnPredictedCurTime() * 1000))
    if effect then effect.entity, effect.tag, effect.gun = ent, tag, gun end
    return effect
end

-- FX_StopEffect: no more looping spawns; what's out plays out
function FX.Stop(effect)
    if effect then effect.looping = false end
end

-- the impact table's effect for a surface (CG impact lookup 0x4B5ED0: grenade_explode = row 12)
function FX.PlayImpact(row, surface, pos, normal)
    if not loadData() then return end
    local entries = impactRows[row]
    if not entries then return end
    -- MW2's impact table maps flesh on rocket_explode / grenade_explode to impacts/flesh_hit (no blast);
    -- fall back to the default explosion so direct hits on NPCs/players spawn the full explosion FX.
    local name = entries[surface] or entries.none
    if (row == "rocket_explode" or row == "grenade_explode") and surface == "flesh" then
        name = entries.none or "explosions/grenadeexp_default"
    end
    if name then return FX.Play(name, pos, normal) end
end

net.Receive("CoD_MW2FX_Play", function()
    local kind = net.ReadUInt(2)
    local name = net.ReadString()
    local surface = kind == 1 and net.ReadString() or nil
    local pos, normal = net.ReadVector(), net.ReadNormal()
    if kind == 1 then FX.PlayImpact(name, surface, pos, normal) else FX.Play(name, pos, normal) end
end)

hook.Add("Think", "CoD_MW2FX_Update", function()
    if #effects == 0 then return end
    updateEffects(floor(UnPredictedCurTime() * 1000))
end)

-- Skip water reflection/refraction sub-passes so explosions and rocket trails don't render 3x per frame on maps with water
local function isWaterPass()
    local rt = render.GetRenderTarget()
    if not rt then return false end
    local name = rt:GetName()
    return name == "_rt_waterreflection" or name == "_rt_waterrefraction"
end

hook.Add("PreDrawTranslucentRenderables", "CoD_MW2FX_View", function(depth, skybox)
    if depth or skybox or isWaterPass() then return end
    updateView()
end)

hook.Add("PostDrawViewModel", "CoD_MW2FX_GunView", function(vm, ply)
    if vm ~= ply:GetViewModel(0) then return end
    local setup = render.GetViewSetup()
    local angles, origin = setup.angles, setup.origin
    if not angles or not origin then return end
    local gunFov = setup.fovviewmodel or setup.fov
    gunView.k = tan(rad(setup.fov * 0.5)) / tan(rad(gunFov * 0.5))
    gunView.ox, gunView.oy, gunView.oz = origin:Unpack()
    gunView.fx, gunView.fy, gunView.fz = angles:Forward():Unpack()
end)

hook.Add("PostDrawOpaqueRenderables", "CoD_MW2FX_Models", function(depth, skybox)
    if depth or skybox or #effects == 0 or isWaterPass() then return end
    local now = floor(UnPredictedCurTime() * 1000)
    for _, effect in ipairs(effects) do
        for _, elem in ipairs(effect.elems) do
            if elem.model and alive(elem, now) then
                local elapsed = min(now - elem.msecBegin, elem.life)
                local fr, x, y, z = elemPosition(effect, elem, now)
                drawModelElem(effect, elem, fr, x, y, z, elapsed,
                    visualState(elem.el, elem.seed, elapsed / elem.life, elem.life, effect))
            end
        end
    end
end)

hook.Add("PostDrawTranslucentRenderables", "CoD_MW2FX_Draw", function(depth, skybox)
    if depth or skybox or #effects == 0 or isWaterPass() then return end
    local now = floor(UnPredictedCurTime() * 1000)
    quadCount = 0
    if #lights > 0 then lights = {} end
    if #flares > 0 then flares = {} end
    cameraFrame.px, cameraFrame.py, cameraFrame.pz = view.ox, view.oy, view.oz
    cameraFrame.fx, cameraFrame.fy, cameraFrame.fz = view.fx, view.fy, view.fz
    cameraFrame.lx, cameraFrame.ly, cameraFrame.lz = -view.rx, -view.ry, -view.rz
    cameraFrame.ux, cameraFrame.uy, cameraFrame.uz = view.ux, view.uy, view.uz
    for _, effect in ipairs(effects) do
        for _, elem in ipairs(effect.elems) do buildElem(effect, elem, now) end
        for index, trail in pairs(effect.trails) do drawTrail(effect, effect.def.elems[index], trail, now) end
    end
    drawQuads()
    drawLights()
    drawFlares()
end)

local function clear()
    for _, effect in ipairs(effects) do
        for _, elem in ipairs(effect.elems) do releaseElem(elem) end
    end
    effects, quads, quadCount, elemCount = {}, {}, 0, 0
end

hook.Add("PostCleanupMap", "CoD_MW2FX_Clear", clear)

-- the data (2 MB of JSON) and the 118 materials load in one go: left to the first effect, the canister's beacon at the
-- toss, that froze the game (USER 2026-10-26), so they load with the client's Lua, under the loading screen
if cvEnable:GetBool() then loadData() end
