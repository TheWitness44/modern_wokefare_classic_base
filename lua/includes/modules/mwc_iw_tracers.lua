-- MW2's (IW4) and Ghosts' (IW6) bullet tracers: their TracerDefs (data_static/mwc_tracers/tracers.json, read from the
-- games' zones by CoDTools/mwc_iw_tracers/build_tracers.py) drawn by iw4mp's rules. Ghosts' TracerDef has the same
-- fields and is drawn the same way here.
-- * Spawn (CG_SpawnTracer 0x622990): only for a shot longer than 5 units. The round's rear point leaves the muzzle at
--   speed, back-dated a random part of half a frame, and the tracer ends once the rear reaches the hit.
-- * Interval (0x622C40): a counter per shooter, so with drawInterval N every Nth round, from the Nth, has a tracer.
-- * Beam (0x495550, 0x622B30): from the rear point forward by beamLength, cut short at the hit; beamWidth to each side,
--   at most 4 (tracer_firstPersonMaxWidth) for the local player's own rounds; length * 8 / screwDist segments (1-255).
-- * Vertices (FX_GenerateBeam 0x4FA2D0): the five colour stops at 0, 0.1, 0.5, 0.9 and 1 of the beam, rear to front;
--   segment point i moves screwRadius around the beam on an 8-step circle (i & 7), in the plane of the beam's side and
--   its direction; a cap point one width past each end; the texture runs across the beam corner to corner: (1, 0) on
--   one side, (0, 1) on the other, (0, 0) at the rear cap and (1, 1) at the front one.
-- * Blend: MW2's gfx_tracer screen-blends (invdestcolor, one) and Ghosts' gfx_tracer_new adds; both pixel shaders
--   output rgb * a, so each vertex carries rgb * a.
-- The beam's side is perpendicular to it and to the view's forward axis. MW2's thermal tracer (gfx_tracer_thermal,
-- double width) isn't drawn: the pack's thermal sights don't switch tracers.
AddCSLuaFile()
module("mwc_iw_tracers", package.seeall)

if SERVER then return end

local DATA = "data_static/mwc_tracers/tracers.json"
local MIN_DISTANCE = 5
local FIRST_PERSON_MAX_WIDTH = 4
local SEGMENTS_PER_SCREW = 8
local MAX_SEGMENTS = 48
local MAX_TRACERS = 256
local STOPS = {0, 0.1, 0.5, 0.9, 1}
local SCREW = {{0, 1}, {0.71, 0.71}, {1, 0}, {0.71, -0.71}, {0, -1}, {-0.71, -0.71}, {-1, 0}, {-0.71, 0.71}}

local math_Clamp, math_floor, math_min = math.Clamp, math.floor, math.min
local mesh_Position, mesh_TexCoord, mesh_Color, mesh_AdvanceVertex = mesh.Position, mesh.TexCoord, mesh.Color,
    mesh.AdvanceVertex

local defs
local materialCache = {}
local tracers = {}
local counters = setmetatable({}, {__mode = "k"})

local function loadDefs()
    if defs then return defs end
    defs = {}
    local raw = file.Read(DATA, "GAME")
    local decoded = raw and util.JSONToTable(raw)
    for name, def in pairs(decoded and decoded.tracers or {}) do
        local mat = materialCache[def.m]
        if not mat then
            mat = Material(def.m)
            materialCache[def.m] = mat
        end
        def.mat = mat
        def.screen = def.blend == "screen"
        defs[name] = def
    end
    return defs
end

function Preload()
    loadDefs()
end

hook.Add("InitPostEntity", "mwc_iw_tracers_preload", Preload)

function Has(name)
    return loadDefs()[name] ~= nil
end

-- 0x622C40: whether this round of the shooter's draws its tracer
local function counts(shooter, interval)
    local count = counters[shooter] or 0
    if count > interval or count == 0 then count = interval end
    local draws = count == 1
    counters[shooter] = draws and interval or count - 1
    return draws
end

-- A round's tracer from the muzzle to its hit, for the weapon that fired it
function Tracer(name, start, finish, weapon)
    local def = loadDefs()[name]
    if not def then return end
    local owner = IsValid(weapon) and weapon:GetOwner() or nil
    local shooter = IsValid(owner) and owner or weapon
    if IsValid(shooter) and not counts(shooter, def.interval) then return end
    local delta = finish - start
    local distance = delta:Length()
    if distance <= MIN_DISTANCE then return end
    if #tracers >= MAX_TRACERS then table.remove(tracers, 1) end
    tracers[#tracers + 1] = {def = def, start = start, dir = delta / distance, distance = distance,
        born = UnPredictedCurTime() - math.random() * FrameTime() * 0.5, own = owner == LocalPlayer()}
end

-- the colour at f along the beam, rgb * a
local function stopColor(colors, f)
    local i = 1
    while i < 4 and f > STOPS[i + 1] do i = i + 1 end
    local t = (f - STOPS[i]) / (STOPS[i + 1] - STOPS[i])
    local a, b = colors[i], colors[i + 1]
    local alpha = (a[4] + (b[4] - a[4]) * t) * 255
    return (a[1] + (b[1] - a[1]) * t) * alpha, (a[2] + (b[2] - a[2]) * t) * alpha, (a[3] + (b[3] - a[3]) * t) * alpha
end

local function vertex(pos, u, v, r, g, b)
    mesh_Position(pos)
    mesh_TexCoord(0, u, v)
    mesh_Color(r, g, b, 255)
    mesh_AdvanceVertex()
end

local sideL, sideR, shadeR, shadeG, shadeB = {}, {}, {}, {}, {}
local rearCapVec, frontCapVec = Vector(), Vector()
local math_sqrt = math.sqrt

-- false once the tracer has reached its hit
local function drawTracer(t, now, fx, fy, fz)
    local def = t.def
    local travelled = (now - t.born) * def.speed
    if travelled >= t.distance then return false end
    local dir, start = t.dir, t.start
    local dx, dy, dz = dir.x, dir.y, dir.z
    local rx, ry, rz = start.x + dx * travelled, start.y + dy * travelled, start.z + dz * travelled
    local length = math_min(def.len, t.distance - travelled)
    local width = t.own and math_min(def.width, FIRST_PERSON_MAX_WIDTH) or def.width
    local radius = def.screwRadius
    local segments = (radius and radius >= 0.01)
        and math_Clamp(math_floor(length * SEGMENTS_PER_SCREW / def.screwDist), 1, MAX_SEGMENTS)
        or 4
    local sx, sy, sz = dy * fz - dz * fy, dz * fx - dx * fz, dx * fy - dy * fx
    local sLenSq = sx * sx + sy * sy + sz * sz
    if sLenSq < 1e-8 then return true end
    local invSLen = 1 / math_sqrt(sLenSq)
    sx, sy, sz = sx * invSLen, sy * invSLen, sz * invSLen
    local wx, wy, wz = sx * width, sy * width, sz * width
    local colors = def.colors
    local invSeg = 1 / segments
    for i = 0, segments do
        local f = i * invSeg
        local screw = SCREW[i % 8 + 1]
        local along = length * f + radius * screw[2]
        local radial = radius * screw[1]
        local cx = rx + dx * along + sx * radial
        local cy = ry + dy * along + sy * radial
        local cz = rz + dz * along + sz * radial
        local k = i + 1
        local vl, vr = sideL[k], sideR[k]
        if not vl then
            vl, vr = Vector(), Vector()
            sideL[k], sideR[k] = vl, vr
        end
        vl:SetUnpacked(cx - wx, cy - wy, cz - wz)
        vr:SetUnpacked(cx + wx, cy + wy, cz + wz)
        shadeR[k], shadeG[k], shadeB[k] = stopColor(colors, f)
    end
    rearCapVec:SetUnpacked(rx - dx * width, ry - dy * width, rz - dz * width)
    local frontDist = length + width
    frontCapVec:SetUnpacked(rx + dx * frontDist, ry + dy * frontDist, rz + dz * frontDist)
    local first, last = 1, segments + 1
    render.SetMaterial(def.mat)
    mesh.Begin(MATERIAL_TRIANGLES, segments * 2 + 2)
    vertex(rearCapVec, 0, 0, shadeR[first], shadeG[first], shadeB[first])
    vertex(sideL[first], 1, 0, shadeR[first], shadeG[first], shadeB[first])
    vertex(sideR[first], 0, 1, shadeR[first], shadeG[first], shadeB[first])
    for i = 1, segments do
        local j = i + 1
        vertex(sideL[i], 1, 0, shadeR[i], shadeG[i], shadeB[i])
        vertex(sideR[i], 0, 1, shadeR[i], shadeG[i], shadeB[i])
        vertex(sideR[j], 0, 1, shadeR[j], shadeG[j], shadeB[j])
        vertex(sideL[i], 1, 0, shadeR[i], shadeG[i], shadeB[i])
        vertex(sideR[j], 0, 1, shadeR[j], shadeG[j], shadeB[j])
        vertex(sideL[j], 1, 0, shadeR[j], shadeG[j], shadeB[j])
    end
    vertex(sideL[last], 1, 0, shadeR[last], shadeG[last], shadeB[last])
    vertex(sideR[last], 0, 1, shadeR[last], shadeG[last], shadeB[last])
    vertex(frontCapVec, 1, 1, shadeR[last], shadeG[last], shadeB[last])
    mesh.End()
    return true
end

local SKIPPED_TARGETS = {_rt_waterreflection = true, _rt_waterrefraction = true}
local strLower = string.lower

hook.Add("PostDrawTranslucentRenderables", "mwc_iw_tracers", function(depth, skybox, skybox3D)
    -- on 2D-sky maps skybox is set in the main view too: skip the 3D skybox only, where GMod tells which it is
    if depth or skybox3D or skybox and skybox3D == nil then return end
    if #tracers == 0 then return end
    local target = render.GetRenderTarget()
    if target and SKIPPED_TARGETS[strLower(target:GetName())] then return end
    local now = UnPredictedCurTime()
    local fx, fy, fz = EyeVector():Unpack()
    local screen = false
    local i = 1
    while i <= #tracers do
        local t = tracers[i]
        if t.def.screen ~= screen then
            screen = t.def.screen
            if screen then
                render.OverrideBlend(true, BLEND_ONE_MINUS_DST_COLOR, BLEND_ONE, BLENDFUNC_ADD)
            else
                render.OverrideBlend(false)
            end
        end
        if drawTracer(t, now, fx, fy, fz) then
            i = i + 1
        else
            table.remove(tracers, i)
        end
    end
    if screen then render.OverrideBlend(false) end
end)
