-- MW2's (IW4) and Infinite Warfare's (IW7) laser sights: the beam and the light it throws where it lands, by iw4mp's
-- rules, drawn with MW2's own shaders (mwc_laser_<rev>_*.vcs; CoDTools/mwc_iw_lasers, which also builds the maps).
-- * Trace (CG_Laser 0x494F60): from the emitter along its forward axis out to the range; nothing at all when it starts
--   inside something. The beam ends endOffset short of the hit.
-- * Beam (0x494F60, built by FX_GenerateBeam 0x4FA2D0 as a tracer with one segment, no screw and two colour stops):
--   radius to each side at the emitter, radius * flare at the end, flare = 1 + flarePct * (the end's distance from the
--   eye) / 100; white, opaque at the emitter and (1 - the trace's fraction) at the end; a cap one width past each end;
--   the colour map runs across it corner to corner, (1, 0) on one side, (0, 1) on the other, (0, 0) and (1, 1) at the
--   caps.
-- * Dust (the "laser" techset's vertex shader): the dust map's texcoord is 0.1 * the corner's plus (0.01 x + 0.007 z +
--   0.05 * time, 0.01 y + 0.007 z) of the point on the beam's axis beside the vertex.
-- * Light (0x494F60, built by 0x50FCF0 as a PostLight): a segment from beginOffset past the emitter to endOffset past
--   the hit (bodyTweak further when it hits a body; at least 4 long) with radius lightRadius * flare. It's drawn through
--   an octagonal slab around the segment's beginning (sqrt(2) * radius out, radius either way along it): each of its
--   pixels lights the surface behind it by that surface's distance to the segment. From behind the emitter the slab
--   covers where the beam lands, which is where its owner sees the dot. It needs the scene's depth, so a laser asks for
--   GMod's depth pass while it's on.
-- First-person lasers are traced along the world line they're seen on and drawn back in the viewmodel's projection
-- (mwc_lasers); their light is drawn in the world's.
AddCSLuaFile()
module("mwc_iw_lasers", package.seeall)

if SERVER then return end

require("mwc_lasers")

local SHADER_REV = "a"
local SHADER_PREFIX = "mwc_laser_" .. SHADER_REV .. "_"
local DUST_MAP = "mwc/lasers/iw4/laser_dust"
-- GMod's _rt_ResolvedFullFrameDepth holds the view depth over this. The depth pass draws the viewmodel and the world
-- into it before the screen: nothing of a laser goes there.
local DEPTH_SCALE = 4000
local DEPTH_PASS_RT = "_rt_resolvedfullframedepth"
-- the depth pass stays on this long after the last light was wanted
local DEPTH_LINGER = 0.5
-- the dust map's texcoord (the "laser" vertex shader's constants)
local DUST_CORNER, DUST_SCROLL, DUST_X, DUST_Y, DUST_Z = 0.1, 0.05, 0.01, 0.01, 0.007
local FLARE_SCALE = 0.01
local LIGHT_MIN_LENGTH = 4
local LIGHT_SIDES = 8
local SQRT2 = math.sqrt(2)

-- The lasers. MW2: its laser dvars' defaults (0x494C40; laserRange and laserRangePlayer alike) and gfx_laser /
-- gfx_laser_light. IW7: LaserDef hipaimlaser (CoDTools mwc_iw7_emc_20261010 weapdef/laserdefs.json) with IW7's team
-- laser maps; its laserLightRadius is 0.001, so it throws no light. Its dust map isn't exported: MW2's stands in, as
-- MW2's drawing rules do for IW7's own (unread) ones.
local DEFS = {
    iw4 = {
        range = 1500, radius = 0.8, endOffset = 0.5, flarePct = 0.2,
        maps = {default = "mwc/lasers/iw4/laser"},
        light = {
            radius = 3, beginOffset = 13, endOffset = -3, bodyTweak = 15,
            map = "mwc/lasers/iw4/laser_light",
            spotMap = "mwc/lasers/iw4/laser_light_spot"
        }
    },
    iw7 = {
        range = 1500, radius = 0.4, endOffset = 1, flarePct = 0.2,
        maps = {ally = "mwc/lasers/iw7/ally_laser_mp", enemy = "mwc/lasers/iw7/enemy_laser_mp"}
    }
}

local cvLight = CreateClientConVar("mwc_laser_light", "1", true, false,
    "Draw the light MW2's lasers throw where they land (0 = off, 1 = fast surface glow, 2 = full-scene depth slab)", 0, 2)

local mesh_Position, mesh_Color, mesh_TexCoord, mesh_AdvanceVertex = mesh.Position, mesh.Color, mesh.TexCoord,
    mesh.AdvanceVertex
local math_Clamp, math_floor, math_cos, math_sin, math_pi = math.Clamp, math.floor, math.cos, math.sin, math.pi

local supported
local function shadersFound()
    if supported == nil then
        supported = render.GetDXLevel() >= 95
        for _, name in ipairs({"beam_vs30", "beam_ps30", "light_vs30", "light_ps30"}) do
            supported = supported and file.Exists("shaders/fxc/" .. SHADER_PREFIX .. name .. ".vcs", "GAME")
        end
        if not supported then print("[mwc_iw_lasers] the laser shaders aren't loaded (restart GMod): plain beams") end
    end
    return supported
end

local beamMaterials, lightMaterials, surfaceLightMaterials = {}, {}, {}

local function beamMaterial(map)
    local material = beamMaterials[map]
    if material then return material end
    if shadersFound() then
        material = CreateMaterial("mwc_iw_lasers/" .. SHADER_REV .. "/" .. map, "screenspace_general", {
            ["$pixshader"] = SHADER_PREFIX .. "beam_ps30", ["$vertexshader"] = SHADER_PREFIX .. "beam_vs30",
            ["$basetexture"] = map, ["$texture1"] = DUST_MAP,
            ["$linearread_basetexture"] = "1", ["$linearread_texture1"] = "1",
            ["$vertexcolor"] = "1", ["$depthtest"] = "1"
        })
    else
        material = CreateMaterial("mwc_iw_lasers/plain/" .. map, "UnlitGeneric", {
            ["$basetexture"] = map, ["$additive"] = "1", ["$vertexcolor"] = "1", ["$nocull"] = "1"
        })
    end
    beamMaterials[map] = material
    return material
end

local function lightMaterial(map)
    local material = lightMaterials[map]
    if material then return material end
    material = CreateMaterial("mwc_iw_lasers/" .. SHADER_REV .. "/light/" .. map, "screenspace_general", {
        ["$pixshader"] = SHADER_PREFIX .. "light_ps30", ["$vertexshader"] = SHADER_PREFIX .. "light_vs30",
        ["$basetexture"] = map, ["$linearread_basetexture"] = "1",
        ["$texture1"] = "_rt_ResolvedFullFrameDepth",
        ["$vertexcolor"] = "1", ["$cull"] = "1", ["$depthtest"] = "0"
    })
    lightMaterials[map] = material
    return material
end

local function surfaceLightMaterial(map)
    local material = surfaceLightMaterials[map]
    if material then return material end
    material = CreateMaterial("mwc_iw_lasers/surface_light/" .. map, "UnlitGeneric", {
        ["$basetexture"] = map,
        ["$additive"] = "1",
        ["$vertexcolor"] = "1",
        ["$vertexalpha"] = "1",
        ["$nocull"] = "1"
    })
    surfaceLightMaterials[map] = material
    return material
end

-- the beam shader's fog: GMod's map fog (start, 1 / range, density) in place of MW2's
local function setFog(material)
    if render.GetFogMode() == MATERIAL_FOG_NONE then
        material:SetFloat("$c0_z", 0)
        return
    end
    local fogStart, fogEnd = render.GetFogDistances()
    material:SetFloat("$c0_x", fogStart)
    material:SetFloat("$c0_y", 1 / math.max(fogEnd - fogStart, 1))
    material:SetFloat("$c0_z", 1)
end

local lightWantedAt, depthFrame = -math.huge, -1

hook.Add("NeedsDepthPass", "mwc_iw_lasers", function()
    if RealTime() - lightWantedAt < DEPTH_LINGER then
        depthFrame = FrameNumber()
        return true
    end
end)

local function isBody(ent)
    return IsValid(ent) and (ent:IsPlayer() or ent:IsNPC() or ent:IsNextBot())
end

-- the beam's points, in the world: emitter side, end side, and their caps
local rearCap, frontCap, rearAxis, frontAxis = Vector(), Vector(), Vector(), Vector()
local sideL, sideR, axis = {Vector(), Vector()}, {Vector(), Vector()}, {Vector(), Vector()}

local function beamVertex(pos, u, v, alpha, along, time, toView)
    mesh_Position(toView and mwc_lasers.ToView(pos) or pos)
    if supported then
        mesh_Color(u * 255, v * 255, 255, alpha)
        mesh_TexCoord(0, DUST_CORNER * u + DUST_SCROLL * time + DUST_X * along.x + DUST_Z * along.z,
            DUST_CORNER * v + DUST_Y * along.y + DUST_Z * along.z)
    else
        mesh_Color(alpha, alpha, alpha, 255)
        mesh_TexCoord(0, u, v)
    end
    mesh_AdvanceVertex()
end

local function drawBeam(def, map, start, dir, length, endAlpha, flare, toView)
    local side = dir:Cross(EyeVector())
    if side:LengthSqr() < 1e-8 then return end
    side:Normalize()
    local width0, width1 = def.radius, def.radius * flare
    local finish = start + dir * length
    axis[1]:Set(start)
    axis[2]:Set(finish)
    sideL[1]:Set(start - side * width0)
    sideR[1]:Set(start + side * width0)
    sideL[2]:Set(finish - side * width1)
    sideR[2]:Set(finish + side * width1)
    rearAxis:Set(start - dir * width0)
    frontAxis:Set(finish + dir * width1)
    rearCap:Set(rearAxis)
    frontCap:Set(frontAxis)

    local material = beamMaterial(map)
    if supported then setFog(material) end
    local time = CurTime()
    render.SetMaterial(material)
    render.OverrideBlend(true, BLEND_ONE, BLEND_ONE, BLENDFUNC_ADD, BLEND_ZERO, BLEND_ONE, BLENDFUNC_ADD)
    mesh.Begin(MATERIAL_TRIANGLES, 4)
    beamVertex(rearCap, 0, 0, 255, rearAxis, time, toView)
    beamVertex(sideL[1], 1, 0, 255, axis[1], time, toView)
    beamVertex(sideR[1], 0, 1, 255, axis[1], time, toView)
    beamVertex(sideL[1], 1, 0, 255, axis[1], time, toView)
    beamVertex(sideR[1], 0, 1, 255, axis[1], time, toView)
    beamVertex(sideR[2], 0, 1, endAlpha, axis[2], time, toView)
    beamVertex(sideL[1], 1, 0, 255, axis[1], time, toView)
    beamVertex(sideR[2], 0, 1, endAlpha, axis[2], time, toView)
    beamVertex(sideL[2], 1, 0, endAlpha, axis[2], time, toView)
    beamVertex(sideL[2], 1, 0, endAlpha, axis[2], time, toView)
    beamVertex(sideR[2], 0, 1, endAlpha, axis[2], time, toView)
    beamVertex(frontCap, 1, 1, endAlpha, frontAxis, time, toView)
    mesh.End()
    render.OverrideBlend(false)
end

-- MW2's PerpendicularVector (0x5B43A0): the axis the direction leans on least, made perpendicular to it
local function perpendicular(dir)
    local x, y, z = dir.x * dir.x, dir.y * dir.y, dir.z * dir.z
    local smallest = x > y and 2 or 1
    if (smallest == 2 and y or x) > z then smallest = 3 end
    local scale = -dir[smallest]
    local out = dir * scale
    out[smallest] = out[smallest] + 1
    out:Normalize()
    return out
end

-- the slab's 16 corners (0x50FCF0): ring 0 behind the segment's beginning, ring 1 in front of it
local corners = {}
for i = 1, LIGHT_SIDES * 2 do corners[i] = Vector() end
-- its 28 triangles, MW2's index order (0-based corners): the sides, then a fan over each ring
local SLAB = {}
for i = 0, LIGHT_SIDES - 1 do
    local j = (i + 1) % LIGHT_SIDES
    for _, k in ipairs({i, j, i + 8, i + 8, j, j + 8}) do SLAB[#SLAB + 1] = k end
end
for j = 0, 4, 2 do
    for _, k in ipairs({j + 2, j + 1, 0, j + 3, j + 2, 0}) do SLAB[#SLAB + 1] = k end
end
for j = 0, 4, 2 do
    for _, k in ipairs({8, j + 9, j + 10, 8, j + 10, j + 11}) do SLAB[#SLAB + 1] = k end
end

local function drawLight(light, start, dir, hitDistance, hitBody, flare, toView)
    local first, last = light.beginOffset, hitDistance - light.endOffset
    if hitBody then last = last + light.bodyTweak end
    if last - first < LIGHT_MIN_LENGTH then
        local mid = (first + last) * 0.5
        first, last = mid - LIGHT_MIN_LENGTH * 0.5, mid + LIGHT_MIN_LENGTH * 0.5
    end
    local radius = light.radius * flare
    local begin = start + dir * first
    local segment = dir * (last - first)

    local perp = perpendicular(dir)
    local other = dir:Cross(perp)
    local along, out = dir * radius, radius * SQRT2
    for k = 0, LIGHT_SIDES - 1 do
        local angle = k * math_pi * 0.25
        local offset = other * (math_cos(angle) * out) + perp * (math_sin(angle) * out)
        corners[k + 1]:Set(begin + offset - along)
        corners[k + 9]:Set(begin + offset + along)
    end

    local view = render.GetViewSetup()
    local eye = EyePos()
    local material = lightMaterial(light.map)
    material:SetFloat("$c0_x", begin.x)
    material:SetFloat("$c0_y", begin.y)
    material:SetFloat("$c0_z", begin.z)
    material:SetFloat("$c0_w", 1 / radius)
    material:SetFloat("$c1_x", segment.x)
    material:SetFloat("$c1_y", segment.y)
    material:SetFloat("$c1_z", segment.z)
    material:SetFloat("$c1_w", 1 / segment:LengthSqr())
    material:SetFloat("$c2_x", eye.x)
    material:SetFloat("$c2_y", eye.y)
    material:SetFloat("$c2_z", eye.z)
    material:SetFloat("$c2_w", DEPTH_SCALE)
    material:SetFloat("$c3_x", 1 / ScrW())
    material:SetFloat("$c3_y", 1 / ScrH())

    -- a viewmodel's light goes into the world's projection, where its depth is
    if toView then cam.Start3D(eye, EyeAngles(), view.fov, 0, 0, ScrW(), ScrH(), view.znear, view.zfar) end
    render.SetMaterial(material)
    render.OverrideBlend(true, BLEND_ONE, BLEND_ONE, BLENDFUNC_ADD, BLEND_ZERO, BLEND_ONE, BLENDFUNC_ADD)
    cam.IgnoreZ(true)
    mesh.Begin(MATERIAL_TRIANGLES, #SLAB / 3)
    for i = 1, #SLAB do
        mesh_Position(corners[SLAB[i] + 1])
        mesh_Color(255, 255, 255, 255)
        mesh_AdvanceVertex()
    end
    mesh.End()
    cam.IgnoreZ(false)
    render.OverrideBlend(false)
    if toView then cam.End3D() end
end

local surfaceSpotPos = Vector()
local surfaceSpotNormal = Vector()
local surfaceQuadColor = Color(255, 255, 255, 255)

local function drawSurfaceLight(light, hitPos, hitNormal, dir, flare, toView)
    local diameter = light.radius * flare * 2
    if diameter <= 0 then return end
    surfaceSpotPos:SetUnpacked(
        hitPos.x + hitNormal.x * 0.2,
        hitPos.y + hitNormal.y * 0.2,
        hitPos.z + hitNormal.z * 0.2
    )
    local view = render.GetViewSetup()
    local eye = EyePos()
    -- Pull slightly toward eye as well so uneven displacements / prop detail never Z-fight the glow
    local dx, dy, dz = eye.x - surfaceSpotPos.x, eye.y - surfaceSpotPos.y, eye.z - surfaceSpotPos.z
    local dLen = math.sqrt(dx * dx + dy * dy + dz * dz)
    if dLen > 1e-3 then
        local pull = math.min(0.35, dLen * 0.05) / dLen
        surfaceSpotPos.x = surfaceSpotPos.x + dx * pull
        surfaceSpotPos.y = surfaceSpotPos.y + dy * pull
        surfaceSpotPos.z = surfaceSpotPos.z + dz * pull
    end
    surfaceSpotNormal:Set(hitNormal)
    if hitNormal.x * dx + hitNormal.y * dy + hitNormal.z * dz < 0 then
        surfaceSpotNormal:Negate()
    end

    if toView then cam.Start3D(eye, EyeAngles(), view.fov, 0, 0, ScrW(), ScrH(), view.znear, view.zfar) end
    render.SetMaterial(surfaceLightMaterial(light.spotMap or light.map))
    render.DrawQuadEasy(surfaceSpotPos, surfaceSpotNormal, diameter, diameter, surfaceQuadColor, 0)
    if toView then cam.End3D() end
end

local RESET_MAT = Material("vgui/white")
local ZERO_VEC = Vector(0, 0, 0)

local function resetRenderState()
    render.OverrideBlend(false)
    render.OverrideDepthEnable(false, false)
    render.OverrideAlphaWriteEnable(false, false)
    render.OverrideColorWriteEnable(false, false)
    render.SetBlend(1)
    render.SetColorModulation(1, 1, 1)
    render.SetMaterial(RESET_MAT)
    -- Flush a zero-area opaque primitive so D3D9 commits the restored blend/depth state immediately.
    mesh.Begin(MATERIAL_TRIANGLES, 1)
    mesh_Position(ZERO_VEC)
    mesh_AdvanceVertex()
    mesh_Position(ZERO_VEC)
    mesh_AdvanceVertex()
    mesh_Position(ZERO_VEC)
    mesh_AdvanceVertex()
    mesh.End()
end

local laserEndScratch = Vector()
local laserFinishScratch = Vector()
local laserFilter = {nil, nil}
local laserTraceOut = {}
local laserTraceTbl = {filter = laserFilter, mask = MASK_SHOT, output = laserTraceOut}

-- A laser (kind: "iw4" or "iw7"; map: which of its laser maps, IW7's "ally" or "enemy") from an emitter (pos, the
-- direction it points). inView: the emitter is the viewmodel's, in its pass (mwc_lasers.BeginView first).
function Draw(kind, weapon, pos, direction, inView, map)
    local def = DEFS[kind]
    if not def then return end
    local target = render.GetRenderTarget()
    if target and target:GetName() == DEPTH_PASS_RT then return end
    local start, dir = pos, direction
    if inView then start, dir = mwc_lasers.ToWorld(pos), mwc_lasers.ToWorldDirection(direction) end
    local owner = weapon:GetOwner()
    laserEndScratch:SetUnpacked(
        start.x + dir.x * def.range,
        start.y + dir.y * def.range,
        start.z + dir.z * def.range
    )
    laserFilter[1] = weapon
    laserFilter[2] = owner
    laserTraceTbl.start = start
    laserTraceTbl.endpos = laserEndScratch
    ---@diagnostic disable-next-line: param-type-mismatch
    util.TraceLine(laserTraceTbl)
    local tr = laserTraceOut
    if tr.StartSolid then return end
    local hitDistance = tr.Fraction * def.range
    local length = hitDistance - def.endOffset
    if length <= 0 then return end

    laserFinishScratch:SetUnpacked(
        start.x + dir.x * length,
        start.y + dir.y * length,
        start.z + dir.z * length
    )
    local flare = 1 + def.flarePct * laserFinishScratch:Distance(EyePos()) * FLARE_SCALE
    local endAlpha = math_Clamp(math_floor((1 - tr.Fraction) * 255), 0, 255)
    shadersFound()
    drawBeam(def, def.maps[map] or def.maps.default, start, dir, length, endAlpha, flare, inView)

    local light = def.light
    local lightMode = light and cvLight:GetInt() or 0
    if light and lightMode >= 2 and supported then
        lightWantedAt = RealTime()
        -- the scene's depth only exists this frame once the depth pass was asked for, and only for the screen
        if depthFrame == FrameNumber() and target == nil then
            drawLight(light, start, dir, hitDistance, isBody(tr["Entity"]), flare, inView)
        end
    elseif light and lightMode == 1 and tr.Hit and not tr.HitSky and target == nil then
        drawSurfaceLight(light, tr.HitPos, tr.HitNormal, dir, flare, inView)
    end

    resetRenderState()
end
