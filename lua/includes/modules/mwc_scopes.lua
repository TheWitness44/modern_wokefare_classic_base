-- Shared rules for optics. A sight with an Optic (lens material, bodygroup, hide model) and ATTACHMENT.Magnification
-- of 3 or more opens its lens at full ADS, masks the weapon out of its lens window and carries the aim sway on the
-- model. Magnification is the nominal zoom, kept apart from mg_base's own FOV recipes. With the server's dual render
-- on, those scopes zoom only through the lens, as in Ghosts. This module also owns the sight kick: the screen offset
-- recoil gives a sight, which the bullets follow. The aimed idle sway is mwc_breath's.
AddCSLuaFile()
require("mwc_utils")
module("mwc_scopes", package.seeall)

local MIN_MAGNIFICATION = 3
-- how far ahead of the eye the point of aim is projected to find it on screen
local AIM_DISTANCE = 8192

-- Server Controls (cl_spawnmenu); see Dual render below
local dualRender = CreateConVar("mwc_sv_ghosts_dualrender", "0", {FCVAR_ARCHIVE, FCVAR_REPLICATED},
    "Ghosts dual render: 3x+ scopes zoom only through the lens, and the world around them stays unzoomed and blurred")

function IsEnabled(sight)
    return sight ~= nil and sight.Optic ~= nil and isnumber(sight.Magnification)
        and sight.Magnification >= MIN_MAGNIFICATION
end

-- The client's 2D scopes (see 2D overlays below): a sight with its game's fullscreen overlay shows that instead of its
-- 3D scope, dual render or not
local scope2D = CLIENT and CreateClientConVar("mwc_cl_scope_2d", "0", true, false,
    "Scopes whose game drew them as a 2D fullscreen overlay (MW2's snipers and thermal, MW3's MK14 scope) draw it")

function Is2DSight(sight)
    return CLIENT and scope2D:GetBool() and sight ~= nil and sight.Overlay2D ~= nil
end

-- Whether a sight zooms only through its lens (Ghosts' dual render)
function IsDualRender(sight)
    return dualRender:GetBool() and IsEnabled(sight) and not Is2DSight(sight)
end

-- An MW2 offhand item in hand takes the gun off the screen, and its sight with it (mwc_offhand)
local function offhandInHand(weapon)
    return mwc_offhand ~= nil and mwc_offhand.Uses(weapon) and mwc_offhand.InHand(weapon)
end

-- Alternate sights take the weapon off its sight
local function isSightMode(weapon, sight)
    sight = sight or weapon:GetSight()
    local mode = weapon:GetAimModeDelta()
    -- att_hybrid switches to its reflex sight above 0.3, before other optics
    local alternate = sight and sight.ReticleHybrid and mode > 0.3 or mode >= 0.5
    return not alternate
end

-- Reloads, alternate sights and an offhand item in hand take the weapon out of its scope
local function isScopeMode(weapon, sight)
    return isSightMode(weapon, sight) and not weapon:HasFlag("Reloading") and not offhandInHand(weapon)
end

local drawnAimFraction

-- the share of the raise at which a non-dual lens starts fading open/closed
local LENS_OPEN_IN = 0.65
local LENS_OPEN_OUT = 0.75

local function smoothstep(t)
    t = math.Clamp(t, 0, 1)
    return t * t * (3 - 2 * t)
end

-- Continuous 0..1 lens openness for smooth fade-in / fade-out transitions (0 = closed glass, 1 = fully open)
function LensAlpha(weapon, sight)
    local s = sight or weapon:GetSight()
    if Is2DSight(s) then return 0 end
    if CLIENT and weapon.m_DualFrame == FrameNumber() and IsDualRender(s) then
        if weapon.m_DualBlend == nil then return 0 end
        return smoothstep(weapon.m_DualBlend)
    end
    if not isScopeMode(weapon, sight) then return 0 end
    local frac = CLIENT and drawnAimFraction and drawnAimFraction(weapon) or weapon:GetAimDelta()
    local start = weapon:HasFlag("Aiming") and LENS_OPEN_IN or LENS_OPEN_OUT
    if frac <= start then return 0 end
    return smoothstep((frac - start) / (1 - start))
end

function IsLensOpen(weapon, sight)
    local s = sight or weapon:GetSight()
    if Is2DSight(s) then return false end
    -- a dual render lens opens with the dual view once the scope is up, which the client works out once per frame
    -- (UpdateDualRender)
    if CLIENT and weapon.m_DualFrame == FrameNumber() and IsDualRender(s) then
        return weapon.m_DualLensOpen == true
    end
    return LensAlpha(weapon, sight) > 0
end

-- Whether the weapon itself draws a fullscreen overlay when aimed, whatever the client's 2D scopes setting: MW2 and MW3's
-- Javelins and the XM25 (SWEP.IW4AdsOverlay), and WaW's scopes (SWEP.T4ScopeOverlay, the reticle's nation)
function HasOwnOverlay(weapon)
    return weapon.IW4AdsOverlay == true or isstring(weapon.T4ScopeOverlay)
end

-- Sight kick
--
-- At full ADS the bullets follow the sight through recoil. The client measures how far the viewmodel's kick has moved
-- the sight off the point of aim (the reticle in DrawReticle, or a red dot's aim point) and uploads it, since that
-- motion only exists on the client. It's clamped and expires, so a lost packet never leaves the aim bent.

local SIGHT_KICK_MESSAGE = "mwc_sightkick"
-- degrees
local SIGHT_KICK_MAX = 5
local SIGHT_KICK_STALE = 0.25
local SIGHT_KICK_ADS = 0.9
-- the client's own kick counts for this many frames after it was measured
local SIGHT_KICK_FRAMES = 2

if SERVER then
    util.AddNetworkString(SIGHT_KICK_MESSAGE)
    net.Receive(SIGHT_KICK_MESSAGE, function(_, ply)
        local p, y = net.ReadFloat(), net.ReadFloat()
        -- NaN
        if p ~= p or y ~= y then return end
        ply.m_MWCSightKick = Angle(math.Clamp(p, -SIGHT_KICK_MAX, SIGHT_KICK_MAX),
            math.Clamp(y, -SIGHT_KICK_MAX, SIGHT_KICK_MAX), 0)
        ply.m_MWCSightKickTime = CurTime()
    end)
end

function SightKick(weapon)
    if weapon:GetAimDelta() < SIGHT_KICK_ADS then return Angle() end
    if CLIENT then
        local fresh = weapon.m_SightKick and FrameNumber() - (weapon.m_SightKickFrame or 0) <= SIGHT_KICK_FRAMES
        return fresh and Angle(weapon.m_SightKick) or Angle()
    end
    local ply = weapon:GetOwner()
    if not IsValid(ply) or not ply.m_MWCSightKick or CurTime() - ply.m_MWCSightKickTime > SIGHT_KICK_STALE then
        return Angle()
    end
    return Angle(ply.m_MWCSightKick)
end

if SERVER then return end

-- Breathing presentation

-- At ADS every sight carries the sway on the model (camera steady, bullets following the gun); reloads and alternate
-- sights hand it back to the camera, easing over 1 / PRESENTATION_RATE seconds
local PRESENTATION_RATE = 8

-- Samples this frame's breathing angle before the viewmodel, so every consumer uses the same one
function SampleBreathing(weapon)
    local frame = FrameNumber()
    if weapon.m_ScopePresentationFrame == frame then return end
    weapon.m_ScopePresentationFrame = frame

    local out = weapon.Camera.LerpBreathing
    if out and weapon.SampleBreathingInto then
        weapon:SampleBreathingInto(out)
    else
        weapon.Camera.LerpBreathing = weapon:GetBreathingSwayAngle()
    end

    local target = isScopeMode(weapon) and 1 or 0
    weapon.m_ScopePresentation = math.Approach(weapon.m_ScopePresentation or target, target,
        FrameTime() * PRESENTATION_RATE)
end

function PresentationWeight(weapon)
    return weapon.m_ScopePresentation or (isScopeMode(weapon) and 1 or 0)
end

-- A dual render scope leaves the whole sway on the camera, as Ghosts does (see Dual render), and a fullscreen overlay as
-- MW2 and WaW (t4sp 0x45F4F0) do: it stays in the middle of the screen, so only the view can show where the shot goes
function CameraCarriesSway(weapon)
    local sight = weapon:GetSight()
    return IsDualRender(sight) or Is2DSight(sight) or HasOwnOverlay(weapon)
end

function CameraBreathScale(weapon)
    if CameraCarriesSway(weapon) then return 1 end
    return 1 - PresentationWeight(weapon) * weapon:GetAimDelta()
end

local swayEyeScratch = Angle()

-- The engine draws the viewmodel with its own projection: the world aim sway is converted to that FOV and the WHOLE
-- assembly turns about the eye, so the rail, housing, lens, hands and reticle all share its motion. A dual render
-- scope doesn't: the camera carries its sway, and mg_viewmodel turns the gun with the camera.
function ApplyViewModelSway(vm, pos, ang, eyePos, eyeAng)
    local w = vm:GetOwner()
    local opticBreath = vm.m_OpticBreathingAngle
    if not opticBreath then
        opticBreath = Angle()
        vm.m_OpticBreathingAngle = opticBreath
    else
        opticBreath:SetUnpacked(0, 0, 0)
    end
    local weight = PresentationWeight(w)
    if weight <= 0 then return end
    local lb = w.Camera.LerpBreathing
    local bp, by, br = lb.p * weight, lb.y * weight, lb.r * weight
    if math.abs(bp) < 1e-6 and math.abs(by) < 1e-6 and math.abs(br) < 1e-6 then return end
    if CameraCarriesSway(w) then return end
    local ratio = math.tan(math.rad(w.ViewModelFOV * 0.5)) / math.tan(math.rad(w.Camera.Fov * 0.5))
    -- roll (the weapon idle curve) turns the gun about the sight line, which no FOV changes
    local sp = math.deg(math.atan(math.tan(math.rad(bp)) * ratio))
    local sy = math.deg(math.atan(math.tan(math.rad(by)) * ratio))
    local localPos, localAng = WorldToLocal(pos, ang, eyePos, eyeAng)
    swayEyeScratch:SetUnpacked(eyeAng.p + sp, eyeAng.y + sy, eyeAng.r + br)
    local newPos, newAng = LocalToWorld(localPos, localAng, eyePos, swayEyeScratch)
    opticBreath:SetUnpacked(
        math.NormalizeAngle(newAng.p - ang.p),
        math.NormalizeAngle(newAng.y - ang.y),
        math.NormalizeAngle(newAng.r - ang.r)
    )
    pos:Set(newPos)
    ang:Set(newAng)
end

-- Dual render
--
-- Ghosts' useDualFOV, here for every 3x+ scope while mwc_sv_ghosts_dualrender is on: the zoom is only seen through
-- the lens. Past 0.4 of the ADS raise (0.7 on the way out) the view takes the scope's full zoom at once, and a second,
-- unzoomed pass of the world at half resolution covers everything around the lens, blurring in as the sight settles.
-- Until then the view doesn't zoom at all (iw6mp64 0x1401471D0, 0x14029A630, 0x140146E00). The scope's idle sway is in
-- the view angles, which both passes share (0x140248C50, from the view setup 0x14029B4D0), and the gun's look sway is
-- zeroed (0x140249F00). So the view sways, through the lens and around it, while the gun and its reticle hold their
-- place on screen.
--
-- The unzoomed pass costs a second scene build on the CPU each time it's drawn, at any resolution (measured: 2.7 ms
-- at half or quarter size). So it's drawn at most mwc_fx_dualrender_hz times a second, a little wider than the
-- screen, and in between the last one is warped onto the current view angles. That is exact for turning (sway, kick,
-- roll), so the world around the lens stays locked to it. Moving, the blur ramping in, a change of FOV, or a turn the
-- overscan no longer covers draws it again sooner.
local DUAL = {
    InFrac = 0.4,
    OutFrac = 0.7,
    -- the blur radius at a settled sight, in pixels at BlurLines lines of screen
    Blur = 4.6666665,
    BlurLines = 480,
    MinBlur = 0.05,
    Divisor = 2,
    -- how much wider than the screen the pass is drawn, so a reused one still covers it as the view turns
    Overscan = 1.15,
    -- the warp's grid, in cells per side
    Grid = 8,
    -- drawn again once the eye has moved this far (units: parallax, which a warp can't correct), the blur has ramped
    -- this far, or the FOV has changed this many degrees
    Move = 2,
    BlendStep = 0.1,
    FovStep = 0.25
}
local dualRate = CreateClientConVar("mwc_fx_dualrender_hz", "30", true, false,
    "How many times a second the Ghosts dual render redraws the world around a scope (0 = every frame)", 0, 300)
-- clamp S and T, no mips, no LOD
local DUAL_RT_FLAGS = bit.bor(4, 8, 256, 512)
-- an identity g_colourmodify: a post-process copy, which the HDR tonemap scale doesn't touch again. Every value goes
-- in as a keyvalue and is re-applied each frame, as values set on a fresh material don't stick.
local DUAL_COPY_VALUES = {
    ["$pp_colour_addr"] = 0, ["$pp_colour_addg"] = 0, ["$pp_colour_addb"] = 0,
    ["$pp_colour_mulr"] = 0, ["$pp_colour_mulg"] = 0, ["$pp_colour_mulb"] = 0,
    ["$pp_colour_brightness"] = 0, ["$pp_colour_contrast"] = 1, ["$pp_colour_colour"] = 1
}

local function dualCopyMaterial()
    local keys = {["$fbtexture"] = "_rt_FullFrameFB", ["$ignorez"] = "1"}
    for k, v in pairs(DUAL_COPY_VALUES) do keys[k] = tostring(v) end
    return CreateMaterial("mwc_dualrender_world", "g_colourmodify", keys)
end

-- view is the last pass drawn; us and vs are the warp's texture coordinates, one per grid point
local dualPass = {frame = -1, material = dualCopyMaterial(), us = {}, vs = {}}

-- Whether the view follows the dual render: a dual render sight up in its own mode (not its alternate sight or tac
-- stance)
function UsesDualRender(weapon)
    return IsDualRender(weapon:GetSight()) and isSightMode(weapon)
end

-- The share of the raise the gun is drawn at: mg_viewmodel eases its aim toward the weapon's (read a frame behind
-- here, as the viewmodel runs after this). Taken from the weapon's own fraction, the dual view ran ahead of the gun on
-- screen (on a server most of all): the lens opened on a scope still at the hip.
drawnAimFraction = function(weapon)
    local vm = weapon:GetViewModel()
    local frac = IsValid(vm) and vm.m_AimDelta
    return isnumber(frac) and frac or weapon:GetAimDelta()
end

-- Once per frame, before the view: how far in the dual view's blur is, and whether the lens is open
function UpdateDualRender(weapon)
    local frame = FrameNumber()
    if weapon.m_DualFrame == frame then return end
    weapon.m_DualFrame = frame
    weapon.m_DualBlend = nil
    weapon.m_DualLensOpen = false
    if not dualRender:GetBool() or weapon:GetSight() == nil then return end
    if not UsesDualRender(weapon) or weapon:HasFlag("Reloading") or offhandInHand(weapon) then return end

    -- Ghosts reads the direction off the ADS fraction; the aim flag says the same without the frames where it holds
    local frac = drawnAimFraction(weapon)
    if weapon:HasFlag("Aiming") then
        if frac > DUAL.InFrac then weapon.m_DualBlend = (frac - DUAL.InFrac) / (1 - DUAL.InFrac) end
    elseif frac > DUAL.OutFrac then
        weapon.m_DualBlend = (frac - DUAL.OutFrac) / (1 - DUAL.OutFrac)
    end
    -- Open the lens along the full Ghosts dual-render transition (InFrac..1 on ADS in, 1..OutFrac on ADS out);
    -- DrawReticle fades a dark veil out over the lens window by (1 - LensAlpha) so the zoomed view and reticle
    -- transition smoothly instead of popping in on a single frame.
    weapon.m_DualLensOpen = weapon.m_DualBlend ~= nil and weapon.m_DualBlend > 0
end

-- This frame's dual view blend, 0 as the lens opens to 1 settled, or nil with the lens closed
function DualBlend(weapon)
    if weapon.m_DualFrame ~= FrameNumber() then return end
    return weapon.m_DualBlend
end

local function dualTarget()
    local w, h = math.ceil(ScrW() / DUAL.Divisor), math.ceil(ScrH() / DUAL.Divisor)
    local key = w .. "x" .. h
    if dualPass.key ~= key then
        dualPass.key, dualPass.w, dualPass.h = key, w, h
        dualPass.rt = GetRenderTargetEx("mwc_dualrender_" .. key, w, h, RT_SIZE_NO_CHANGE, MATERIAL_RT_DEPTH_SEPARATE,
            DUAL_RT_FLAGS, 0, IMAGE_FORMAT_RGBA8888)
        dualPass.material:SetTexture("$fbtexture", dualPass.rt)
    end
    return dualPass.rt
end

-- RenderView takes the FOV as drawn. The engine widens CalcView's FOV for the screen before it draws the main view, and
-- not by Source's 4:3 rule (tan x aspect / (4/3)) on every screen: at 2560x1080 it draws x1.388 on the tangent where
-- the rule gives x1.778 (measured in game, 2026-10-19), which drew the world around the lens zoomed out. So the
-- unzoomed FOV takes the main view's own widening this frame: its FOV as drawn (RenderScene's) against the weapon's
-- CalcView FOV. Without those, the rule.
local function drawnFov(calcFov, aspect, viewFov, viewCalcFov)
    local widen = aspect / (4 / 3)
    if viewFov and viewCalcFov and viewCalcFov > 0 then
        widen = math.tan(math.rad(viewFov * 0.5)) / math.tan(math.rad(viewCalcFov * 0.5))
    end
    return math.deg(2 * math.atan(math.tan(math.rad(calcFov * 0.5)) * widen))
end

-- Draws the pass for this view (fov as drawn), overscanned, and blurs it
local function renderDual(origin, angles, fov, aspect, blend)
    local rt = dualTarget()
    local tan = math.tan(math.rad(fov * 0.5)) * DUAL.Overscan
    dualPass.rendering = true
    render.PushRenderTarget(rt)
    render.RenderView({
        origin = origin, angles = angles, fov = math.deg(2 * math.atan(tan)), aspect = aspect,
        x = 0, y = 0, w = dualPass.w, h = dualPass.h,
        drawhud = false, drawmonitors = false, drawviewmodel = false, dopostprocess = false, bloomtone = false
    })
    -- in screen pixels, which each texel of the overscanned pass covers more of
    local radius = blend * DUAL.Blur * ScrH() / DUAL.BlurLines / DUAL.Divisor / DUAL.Overscan
    -- BlurRenderTarget leaves its own target bound; the pop restores the caller's
    if radius > DUAL.MinBlur then render.BlurRenderTarget(rt, radius, radius, 1) end
    render.PopRenderTarget()
    dualPass.rendering = false
    dualPass.view = {origin = Vector(origin), angles = Angle(angles), fov = fov, tan = tan, blend = blend,
        time = RealTime(), key = dualPass.key}
end

-- Whether the last pass can't be reused for this view
local function dualStale(view, origin, fov, blend)
    if view == nil or view.key ~= dualPass.key or dualPass.frame ~= FrameNumber() - 1 then return true end
    local hz = dualRate:GetFloat()
    if hz <= 0 or RealTime() - view.time >= 1 / hz then return true end
    if origin:DistToSqr(view.origin) > DUAL.Move * DUAL.Move or math.abs(fov - view.fov) > DUAL.FovStep then
        return true
    end
    -- the blur ramps in steps, and always ends on the settled one
    return math.abs(blend - view.blend) >= DUAL.BlendStep or blend == 1 and view.blend < 1
end

-- Fills the warp for the current view: each grid point's ray, found in the view the pass was drawn from. Returns
-- false once the pass no longer covers the screen.
local function warpDual(view, angles, fov, aspect)
    local f1, r1, u1 = angles:Forward(), angles:Right(), angles:Up()
    local f0, r0, u0 = view.angles:Forward(), view.angles:Right(), view.angles:Up()
    -- every ray is f1 + a r1 + b u1, so these dot products give its coordinates in the old view
    local ff, rf, uf = f1:Dot(f0), r1:Dot(f0), u1:Dot(f0)
    local fr, rr, ur = f1:Dot(r0), r1:Dot(r0), u1:Dot(r0)
    local fu, ru, uu = f1:Dot(u0), r1:Dot(u0), u1:Dot(u0)
    local tan = math.tan(math.rad(fov * 0.5))
    local tanV, oldTan, oldTanV = tan / aspect, view.tan, view.tan / aspect
    local us, vs, n = dualPass.us, dualPass.vs, DUAL.Grid
    local covered, k = true, 0
    for j = 0, n do
        local b = (1 - 2 * j / n) * tanV
        for i = 0, n do
            local a = (2 * i / n - 1) * tan
            local z = ff + a * rf + b * uf
            if z <= 0 then return false end
            local u = 0.5 + 0.5 * (fr + a * rr + b * ur) / (z * oldTan)
            local v = 0.5 - 0.5 * (fu + a * ru + b * uu) / (z * oldTanV)
            if u < 0 or u > 1 or v < 0 or v > 1 then covered = false end
            k = k + 1
            us[k], vs[k] = u, v
        end
    end
    return covered
end

-- The pass for this frame, before the main view and from the same eye: drawn again or reused. The weapon's CalcView
-- has run by now and left its unzoomed FOV in Camera.DualFov. The scene isn't post-processed here: the main view's
-- post-processing comes after the viewmodel, over the copy too.
hook.Add("RenderScene", "MWC_DualRender", function(origin, angles, viewFov)
    if dualPass.rendering then return end
    local ply = LocalPlayer()
    if not IsValid(ply) or GetViewEntity() ~= ply or ply:ShouldDrawLocalPlayer() then return end
    local weapon = ply:GetActiveWeapon()
    if not IsValid(weapon) or not istable(weapon.Camera) or weapon.Camera.DualFov == nil then return end
    local blend = DualBlend(weapon)
    if blend == nil then return end

    dualTarget()
    -- the screen's, which the half-size target only approximates
    local aspect = ScrW() / ScrH()
    local fov = drawnFov(weapon.Camera.DualFov, aspect, viewFov, weapon.Camera.Fov)
    if dualStale(dualPass.view, origin, fov, blend) or not warpDual(dualPass.view, angles, fov, aspect) then
        renderDual(origin, angles, fov, aspect, blend)
        warpDual(dualPass.view, angles, fov, aspect)
    end
    dualPass.frame = FrameNumber()
end)

local warpCorner = Vector()

local function warpVertex(x, y, u, v)
    warpCorner:SetUnpacked(x, y, 0)
    mesh.Position(warpCorner)
    mesh.TexCoord(0, u, v)
    mesh.Color(255, 255, 255, 255)
    mesh.AdvanceVertex()
end

-- The warp grid in screen pixels, under a 2D camera: the copy's shader does apply the view's transform, and in the
-- viewmodel pass that is the 3D view's
local function drawWarp(mat)
    local us, vs, n = dualPass.us, dualPass.vs, DUAL.Grid
    local row, w, h = n + 1, ScrW(), ScrH()
    cam.Start2D()
    render.SetMaterial(mat)
    mesh.Begin(MATERIAL_QUADS, n * n)
    for j = 0, n - 1 do
        local y0, y1 = h * j / n, h * (j + 1) / n
        for i = 0, n - 1 do
            local x0, x1 = w * i / n, w * (i + 1) / n
            local k = j * row + i + 1
            warpVertex(x0, y0, us[k], vs[k])
            warpVertex(x1, y0, us[k + 1], vs[k + 1])
            warpVertex(x1, y1, us[k + row + 1], vs[k + row + 1])
            warpVertex(x0, y1, us[k + row], vs[k + row])
        end
    end
    mesh.End()
    cam.End2D()
end

-- Copies the unzoomed pass wherever the current stencil passes. mg_viewmodel calls it inside the weapon mask (around
-- the lens) before the weapon draws over it, or over the whole screen while the lens is still closed.
function DrawDualWorld(weapon)
    if dualPass.frame ~= FrameNumber() or DualBlend(weapon) == nil then return end
    local mat = dualPass.material
    for k, v in pairs(DUAL_COPY_VALUES) do mat:SetFloat(k, v) end
    -- the weapon still has to draw over it
    render.OverrideDepthEnable(true, false)
    drawWarp(mat)
    render.OverrideDepthEnable(false, false)
end

-- Reticle kick
--
-- The reticle rides the weapon's kick as if etched on the lens: it keeps its place in the lens window and grows with
-- it when the housing is shoved at the eye. It holds for KICK_HOLD after the last shot, longer while a heavy kick is
-- still moving the lens (up to KICK_MAX_HOLD), then eases back onto the point of aim over KICK_RELEASE.

local KICK_HOLD, KICK_MAX_HOLD, KICK_RELEASE = 0.3, 1.5, 0.25
-- lens motion (px/s) below which it counts as settled
local KICK_SETTLED = 60
-- the sight must have finished sliding in before kicks count
local KICK_ARMED_ADS = 0.99
local SIGHT_KICK_RESEND = 0.1
-- about one per server tick
local SIGHT_KICK_MIN_GAP = 0.015
-- degrees
local SIGHT_KICK_EPSILON = 0.005

-- driftX/Y is the sight's screen offset from the point of aim (the lens window centre, or a red dot's aim point) and
-- radius the lens's on-screen size (nil for sights without a lens). The rest pose is that offset with the sight settled
-- (its alignment residue, the same each time it comes up), so only the motion away from it counts. It's taken only while
-- the sight holds still with nothing to follow and the gun kick at rest, and kept while the sight moves: a shot as the
-- gun was still settling into ADS took it from the half-settled lens and read the rest of the settle as recoil, leaving
-- the reticle off-centre for a second (USER 2026-10-19). state is per sight and per path, so the lens and dot paths
-- never share a rest pose.
local function kickTransform(state, weapon, driftX, driftY, radius)
    -- still sliding into ADS: stay at rest and re-arm
    if weapon:GetAimDelta() < KICK_ARMED_ADS then
        state.frame = nil
        return 0, 0, 1
    end

    local now = RealTime()
    local vm = weapon:GetViewModel()
    local shot = IsValid(vm) and vm.m_RecoilKickTime or -math.huge
    -- the gun kick still moving (mwc_recoil rests it at exactly 0)
    local gunKick = IsValid(vm) and vm.m_GunKick
    local kicked = gunKick ~= nil and gunKick ~= false and (gunKick.pitch ~= 0 or gunKick.yaw ~= 0)
    local frame = FrameNumber()
    local fresh = state.frame == nil or frame - state.frame > 1
    if fresh then
        state.moving = -math.huge
        state.since = now
        state.rodeUntil = nil
        -- a gun still kicked from shots before the sight came up: its lens isn't at rest, so the reticle rides it from
        -- the sight's rest pose until the gun settles (left on the point of aim it came up off-centre in the window)
        state.riding = kicked and state.restX ~= nil
    end
    if state.riding and not kicked then
        state.riding = false
        state.rodeUntil = now
    end
    -- only shots fired with the sight already up count, or aiming in after a hip shot would read the ADS slide as
    -- recoil
    if shot < state.since then shot = -math.huge end

    -- whether the sight held still across the screen since the last frame (a fresh one hasn't been seen still yet)
    local still = false
    if not fresh and frame ~= state.frame then
        local moved = math.abs(driftX - state.prevX) + math.abs(driftY - state.prevY)
            + (radius and state.prevRadius and math.abs(radius - state.prevRadius) or 0)
        still = moved / math.max(RealFrameTime(), 0.001) <= KICK_SETTLED
        if not still and now - shot < KICK_MAX_HOLD then state.moving = now end
    end
    state.frame = frame
    state.prevX, state.prevY, state.prevRadius = driftX, driftY, radius

    local holdUntil = math.max(shot + KICK_HOLD, math.min(state.moving, shot + KICK_MAX_HOLD),
        state.riding and now or state.rodeUntil or -math.huge)
    local weight = 1 - math.Clamp((now - holdUntil) / KICK_RELEASE, 0, 1)
    -- the rest pose: taken with the sight still, nothing followed and the gun kick at rest, or the sight's first
    if weight <= 0 and still and not kicked or state.restX == nil then
        state.restX, state.restY, state.restRadius = driftX, driftY, radius
    end
    local scale = radius and Lerp(weight, 1, radius / math.max(state.restRadius, 0.001)) or 1
    return (driftX - state.restX) * weight, (driftY - state.restY) * weight, scale
end

-- Hands the sight's kick (screen pixels in a world view of the given FOV) to the bullets as a pitch and yaw offset:
-- locally for prediction, and uploaded for the server (see SightKick)
local function publishSightKick(weapon, kickX, kickY, fov)
    -- the bullets only take it at full ADS; below that it settles to zero, and that is uploaded too
    if weapon:GetAimDelta() < SIGHT_KICK_ADS then kickX, kickY = 0, 0 end

    local focal = ScrW() * 0.5 / math.tan(math.rad(fov * 0.5))
    local p, y = math.deg(math.atan(kickY / focal)), -math.deg(math.atan(kickX / focal))
    weapon.m_SightKick = weapon.m_SightKick or Angle()
    weapon.m_SightKick:SetUnpacked(p, y, 0)
    weapon.m_SightKickFrame = FrameNumber()

    local now = RealTime()
    local sentP, sentY = weapon.m_SightKickSentP or 0, weapon.m_SightKickSentY or 0
    local changed = math.abs(p - sentP) + math.abs(y - sentY) > SIGHT_KICK_EPSILON
    local idle = p == 0 and y == 0 and sentP == 0 and sentY == 0
    local elapsed = now - (weapon.m_SightKickSentTime or 0)
    if idle or elapsed < SIGHT_KICK_MIN_GAP or not changed and elapsed < SIGHT_KICK_RESEND then return end

    weapon.m_SightKickSentP, weapon.m_SightKickSentY, weapon.m_SightKickSentTime = p, y, now
    net.Start(SIGHT_KICK_MESSAGE, true)
    net.WriteFloat(p)
    net.WriteFloat(y)
    net.SendToServer()
end

-- Where the bullets' point of aim is on screen, in the current world view
local function aimOnScreen(weapon, eyePos, eyeAng, fov)
    local aim = weapon:GetFireEyeAngles() + weapon:GetFireViewPunchAngles() + weapon.Camera.LerpBreathing
    cam.Start3D(eyePos, eyeAng, fov)
    local target = (eyePos + aim:Forward() * AIM_DISTANCE):ToScreen()
    cam.End3D()
    return target
end

-- Low-zoom sights (red dots, 1-2x) are rigid on the gun, so their aim point (in the viewmodel projection) shows where
-- the kick has pointed them
function TrackSightKick(sight, weapon, point)
    if not IsValid(weapon) or not weapon:IsCarriedByLocalPlayer() then return end
    sight.m_KickDot = sight.m_KickDot or {}
    -- the dot only counts at full ADS; below it the tracker re-arms
    if weapon:GetAimDelta() < SIGHT_KICK_ADS then
        sight.m_KickDot.frame = nil
        return
    end

    local screen = point:ToScreen()
    if not screen.visible then return end
    local fov = render.GetViewSetup().fov
    local target = aimOnScreen(weapon, EyePos(), EyeAngles(), fov)
    local kickX, kickY = kickTransform(sight.m_KickDot, weapon, screen.x - target.x, screen.y - target.y)
    publishSightKick(weapon, kickX, kickY, fov)
end

-- Scope reticles

-- Reticle.Surround (a Color) extends an overlay that is opaque out to its texture edge with a band of that colour, so
-- a kick-enlarged lens window never shows the square edge. The bands overlap the quad by a pixel.
local SURROUND_REACH = 8192

local function surroundBand(x, y, cos, sin, ox, oy, w, h, rot)
    surface.DrawTexturedRectRotated(x + ox * cos + oy * sin, y - ox * sin + oy * cos, w, h, rot)
end

local function drawSurround(x, y, w, h, rot, color)
    local rad = math.rad(rot)
    local cos, sin = math.cos(rad), math.sin(rad)
    local halfW, halfH = w * 0.5 - 1, h * 0.5 - 1
    local reach, mid = SURROUND_REACH, SURROUND_REACH * 0.5
    draw.NoTexture()
    surface.SetDrawColor(color)
    surroundBand(x, y, cos, sin, 0, -(halfH + mid), w + reach * 2, reach, rot)
    surroundBand(x, y, cos, sin, 0, halfH + mid, w + reach * 2, reach, rot)
    -- the side bands stop where the top and bottom ones start: a translucent colour would show any strip drawn twice
    -- as a line
    surroundBand(x, y, cos, sin, -(halfW + mid), 0, reach, halfH * 2, rot)
    surroundBand(x, y, cos, sin, halfW + mid, 0, reach, halfH * 2, rot)
end

-- Draws a 3x+ scope's reticle. It keeps its authored size in the viewmodel projection, but its centre sits on the
-- world-space direction the bullets take: the viewmodel FOV differs from the world's, so turning the quad alone would
-- show the wrong point of aim on other screens and zoom settings. Reticle.Layers ({{Material, Color}, ...}, drawn in
-- order) replaces Material/Color for reticles the game composes from several images (IW7's LUI widgets).
-- A reticle's colour, however a sight's data gives it (USER 2026-10-20: a Workshop MW Base scope's errored here, leaving
-- cam.Start2D open): a Color, the plain {r, g, b, a} table mg_base's DeepObjectCopy turns one into, a {r, g, b} list,
-- or nothing (white)
local function setReticleColor(color)
    if not istable(color) then
        surface.SetDrawColor(255, 255, 255, 255)
        return
    end
    surface.SetDrawColor(tonumber(color.r or color[1]) or 255, tonumber(color.g or color[2]) or 255,
        tonumber(color.b or color[3]) or 255, tonumber(color.a or color[4]) or 255)
end

function DrawReticle(sight, weapon, att, ret, size, offset)
    local centre = att.Pos + offset
    -- half of mg_base's reticle quad (size * 0.01)
    local halfSize = size * 0.005
    local left = (centre - att.Ang:Right() * halfSize):ToScreen()
    local right = (centre + att.Ang:Right() * halfSize):ToScreen()
    local top = (centre + att.Ang:Up() * halfSize):ToScreen()
    local bottom = (centre - att.Ang:Up() * halfSize):ToScreen()
    -- attachment data takes a frame to initialise after a sight swap, and a quad behind the eye has no screen size yet
    if not left.visible or not right.visible or not top.visible or not bottom.visible then return end
    local width = math.Distance(left.x, left.y, right.x, right.y)
    local height = math.Distance(top.x, top.y, bottom.x, bottom.y)

    -- The lens window (stencil hole) as drawn, in the viewmodel projection like the housing; its screen radius grows
    -- when a kick shoves the lens at the eye. Native Ghosts masks keep their root at the mount, so their bounds include
    -- the empty space up to the eyepiece: those use the measured Reticle.LensRadius instead.
    local hide = sight.hideModel
    local lensPos = ret.LensRadius and att.Pos or (IsValid(hide) and hide:LocalToWorld(hide:OBBCenter()) or att.Pos)
    local lensRadius = ret.LensRadius or (IsValid(hide) and hide:BoundingRadius() or 1)
    local lens = lensPos:ToScreen()
    local rim = (lensPos + att.Ang:Right() * lensRadius):ToScreen()
    local lensVisible = lens.visible and rim.visible
    if ret.LensRadius and lensVisible then
        width = math.Distance(lens.x, lens.y, rim.x, rim.y) * 2 * (ret.LensScale or 1)
        height = width
    end

    -- the active view's FOV includes Source's aspect-ratio scaling; Camera.Fov is the unscaled request and would
    -- overstate the sway on widescreen
    local eyeAng, fov = EyeAngles(), render.GetViewSetup().fov
    local target = aimOnScreen(weapon, EyePos(), eyeAng, fov)
    local kickX, kickY, scale = 0, 0, 1
    if lensVisible then
        sight.m_KickLens = sight.m_KickLens or {}
        kickX, kickY, scale = kickTransform(sight.m_KickLens, weapon, lens.x - target.x, lens.y - target.y,
            math.Distance(lens.x, lens.y, rim.x, rim.y))
    end
    -- the bullets land where the kicked reticle is
    publishSightKick(weapon, kickX, kickY, fov)

    -- an aperture-sized overlay already has this frame's kick scaling
    if ret.LensRadius then scale = 1 end
    local x, y = target.x + kickX, target.y + kickY
    local w, h, rot = width * scale, height * scale, eyeAng.r - att.Ang.r
    cam.Start2D()
    if ret.Layers then
        for _, layer in ipairs(ret.Layers) do
            surface.SetMaterial(layer.Material)
            setReticleColor(layer.Color)
            surface.DrawTexturedRectRotated(x, y, w, h, rot)
        end
    else
        surface.SetMaterial(ret.Material)
        setReticleColor(ret.Color)
        surface.DrawTexturedRectRotated(x, y, w, h, rot)
    end
    if ret.Surround then drawSurround(x, y, w, h, rot, ret.Surround) end
    -- Smooth lens transition veil: dissolves from opaque dark glass to clear as LensAlpha ramps 0 -> 1
    local lensAlpha = LensAlpha(weapon, sight)
    if lensAlpha < 0.999 then
        draw.NoTexture()
        surface.SetDrawColor(0, 0, 0, math.Round((1 - lensAlpha) * 255))
        surface.DrawRect(0, 0, ScrW(), ScrH())
    end
    cam.End2D()
end

-- Which axis of a sight's frame points down the barrel: CoD tags don't share one convention, so it's the axis that best
-- matches the viewmodel's forward, found once per sight
local function sightAxis(sight, frame, vm)
    if not sight.m_AxisIdx then
        local angles = IsValid(vm) and vm:GetRenderAngles()
        local forward = angles and angles:Forward() or EyeAngles():Forward()
        local bestIdx, bestDot = 1, 0
        for i, axis in ipairs({frame:GetForward(), frame:GetRight(), frame:GetUp()}) do
            local dot = axis:Dot(forward)
            if math.abs(dot) > math.abs(bestDot) then bestIdx, bestDot = i, dot end
        end
        sight.m_AxisIdx, sight.m_AxisSign = bestIdx, bestDot >= 0 and 1 or -1
    end
    local axis = sight.m_AxisIdx == 1 and frame:GetForward() or sight.m_AxisIdx == 2 and frame:GetRight()
        or frame:GetUp()
    return axis * sight.m_AxisSign
end

-- A sight's reticle window (Reticle.WindowModel): a model holding only the game's reticle mask (IW7's
-- stencil_outline: a glass, a screen, or an open window above the sight's body) in the sight's root frame, built like
-- the scopes' lens plugs and placed like att_optic's: on the sight's bone 0 for each draw. It stays unparented:
-- mg_viewmodel draws every child of the viewmodel's models with DrawModel, which showed a parented one as a white
-- panel. Made on first use; the sight's attachment removes it (mwc_iw7_attachments).
local function reticleWindow(sight, model)
    local path = sight.Reticle.WindowModel
    if not path then return end
    local window = sight.m_ReticleWindow
    if not IsValid(window) then
        window = ClientsideModel(path, RENDERGROUP_OPAQUE)
        if not IsValid(window) then return end
        window:SetNoDraw(true)
        sight.m_ReticleWindow = window
    end
    model:SetupBones()
    local matrix = model:GetBoneMatrix(0)
    if not matrix then return end
    window:SetPos(matrix:GetTranslation())
    window:SetAngles(matrix:GetAngles())
    return window
end

-- Draws a red dot sight: the model, then its dot masked to the model's silhouette, or to its reticle window
-- (Reticle.WindowModel). The dot sits Reticle.Distance out along the sight's own axis, not the eye ray, so it's on
-- target at ADS and drifts off the glass at hip like a real collimator. So do the games': their reflexsight shader
-- samples the reticle at 0.5 + detailScale * (the view direction against the reticle quad's axes), so it sits at
-- infinity down the sight's axis and is gone a few degrees off it; only the laser-noise detail is fixed on the glass
-- (the BO1 Mod Tools' compiled reflexsight vs/ps, TEXCOORD0 -> colorMap; MW3's pixel shader is the same). It's drawn
-- without a depth test, as the viewmodel draws as a world entity and nearby walls would cull it. origin is the dot's
-- emitter (nil while unknown) and frame a matrix in the sight's orientation.
function DrawCollimatedDot(sight, weapon, origin, frame)
    local model = sight.m_Model
    if not IsValid(model) then return end
    local window = reticleWindow(sight, model)
    if window then model:DrawModel() end

    render.SetStencilWriteMask(0xFF)
    render.SetStencilTestMask(0xFF)
    render.SetStencilReferenceValue(MWC_STENCIL_REFVALUE + 1)
    render.SetStencilCompareFunction(STENCIL_ALWAYS)
    render.SetStencilPassOperation(STENCIL_REPLACE)
    render.SetStencilFailOperation(STENCIL_KEEP)
    render.SetStencilZFailOperation(STENCIL_KEEP)
    render.SetStencilEnable(true)
    if window then
        -- only the stencil: the window is depth tested (the sight's own frame still covers its edges) but writes no
        -- depth, and its material (black, additive) adds nothing to the picture
        render.OverrideDepthEnable(true, false)
        window:DrawModel()
        render.OverrideDepthEnable(false, false)
    else
        model:DrawModel()
    end
    render.SetStencilCompareFunction(STENCIL_EQUAL)

    if origin then
        local ret = sight.Reticle
        local vm = weapon:GetViewModel()
        local dotPos = origin + sightAxis(sight, frame, vm) * ret.Distance
        local toEye = EyePos() - dotPos
        toEye:Normalize()
        local size = ret.Size * 2 * (ret.Distance / 1000) * (IsValid(vm) and vm.m_AdsFovMult or 1)
        render.OverrideDepthEnable(true, false)
        -- Reticle.Layers ({{Material, Color}, ...}, drawn in order): dots the game composes from several images (IW7's
        -- LUI widgets, as translucent and additive layers)
        local layers = ret.Layers
        if layers then
            for _, layer in ipairs(layers) do
                render.SetMaterial(layer.Material)
                render.DrawQuadEasy(dotPos, toEye, size, size, layer.Color or ret.Color, ret.Rotation or 0)
            end
        else
            render.SetMaterial(ret.Material)
            render.DrawQuadEasy(dotPos, toEye, size, size, ret.Color, ret.Rotation or 0)
        end
        render.OverrideDepthEnable(false, false)
        -- the bullets follow the dot through recoil
        TrackSightKick(sight, weapon, dotPos)
    end

    render.SetStencilEnable(false)
end

local attachmentDotMatrix = Matrix()

-- A collimated dot from the sight model's own reticle attachment (Reticle.Attachment), which holds up on a FollowBone
-- mount; without one, the dot falls back to the sight's axis alone. The fast attachment only updates when the model's
-- bones are built, which its own draw (after this read) does: read first, the dot trailed the sight by a frame
-- whenever it moved (USER 2026-10-12: "still getting offset by movement"), so the bones are built for this frame here.
function DrawAttachmentDot(sight, weapon)
    local model = sight.m_Model
    if IsValid(model) then
        model:InvalidateBoneCache()
        model:SetupBones()
    end
    local att = IsValid(model) and mwc_utils.GetFastAttachment(model, sight.Reticle.Attachment)
    if not att or att.Pos == vector_origin then
        DrawCollimatedDot(sight, weapon)
        return
    end
    attachmentDotMatrix:Identity()
    attachmentDotMatrix:SetTranslation(att.Pos)
    attachmentDotMatrix:SetAngles(att.Ang)
    DrawCollimatedDot(sight, weapon, att.Pos, attachmentDotMatrix)
end

-- The reticle anchor ({Pos, Ang}, Ang:Forward() down the sight line): the sight model's Reticle.Attachment, or for
-- models compiled without one (the Widowmaker's scope anchor) Reticle.AnchorPos/AnchorAng in the frame of bone 0,
-- which the lens plug rides
function GetReticleAttachment(sight)
    local ret = sight.Reticle
    if ret.AnchorPos == nil then return mwc_utils.GetFastAttachment(sight.m_Model, ret.Attachment) end

    local matrix = sight.m_Model:GetBoneMatrix(0)
    if not matrix then return end
    sight.m_ReticleAnchor = sight.m_ReticleAnchor or {}
    local anchor = sight.m_ReticleAnchor
    anchor.Pos, anchor.Ang = LocalToWorld(ret.AnchorPos, ret.AnchorAng or angle_zero, matrix:GetTranslation(),
        matrix:GetAngles())
    return anchor
end

-- Weapon lens mask
--
-- With the lens open, nothing of the weapon (rifle, hands, attachments, their beams) may show through the glass. The
-- lens plug is stencilled first and the weapon then draws everywhere EXCEPT that window, so the gun stays whole around
-- the scope.

local WEAPON_MASK_REF = 3

-- Returns whether the mask is active; pass that to EndWeaponMask
function BeginWeaponMask(w)
    if not IsValid(w) then return false end
    local sight = w:GetSight()
    if not IsEnabled(sight) or not IsLensOpen(w, sight) or not IsValid(sight.hideModel)
        or not IsValid(sight.m_Model) then return false end

    -- the placement att_optic gives the plug
    sight.m_Model:SetupBones()
    sight.m_Model:InvalidateBoneCache()
    local matrix = sight.m_Model:GetBoneMatrix(0)
    if not matrix then return false end
    sight.hideModel:SetPos(matrix:GetTranslation())
    sight.hideModel:SetAngles(matrix:GetAngles())

    render.SetStencilWriteMask(0xFF)
    render.SetStencilTestMask(0xFF)
    render.ClearStencil()
    render.SetStencilEnable(true)
    render.SetStencilReferenceValue(MWC_STENCIL_REFVALUE + WEAPON_MASK_REF)
    render.SetStencilPassOperation(STENCIL_KEEP)
    render.SetStencilZFailOperation(STENCIL_KEEP)
    render.SetStencilCompareFunction(STENCIL_NEVER)
    render.SetStencilFailOperation(STENCIL_REPLACE)
    sight.hideModel:DrawModel()

    render.SetStencilCompareFunction(STENCIL_NOTEQUAL)
    render.SetStencilFailOperation(STENCIL_KEEP)
    return true
end

function EndWeaponMask(active)
    if not active then return end
    render.SetStencilEnable(false)
    render.ClearStencil()
end

-- 2D overlays
--
-- USER 2026-10-19: an option over the 3D scopes, the client's mwc_cl_scope_2d. A sight with ATTACHMENT.Overlay2D =
-- {Width, Height, Layers = {{Material, Additive}}} (its game's adsOverlayShader and overlayWidth / Height: MW2's snipers
-- and thermal, MW3's MK14 scope; Ghosts and IW7 drew their scopes in 3D) shows it as iw4mp does (0x488F50 ->
-- 0x488C40): Width x Height of the game's 640 x 480 screen (ScrPlace: the full height, 4:3 wide at most) in the
-- middle, the rest filled black, both at the zoom fraction's alpha (0x4B6D50: GetZoomDelta, adsZoomInFrac), centred
-- as the snipers' overlayReticle keeps it (0x4B3EB0). Past a 0.01 fraction the gun and its attachments are off the
-- screen (0x488840; mg_viewmodel cl_render) and a thermal sight's whole view is thermal. The sway rides the camera, as
-- with dual render. Reloads, alternate sights and tac stance take the overlay down (isScopeMode).
local OVERLAY_UP = 0.01
local hudMaterials, hudMaterialCount = {}, 0

function Overlay2DFraction(weapon)
    local sight = weapon:GetSight()
    if not Is2DSight(sight) or not isScopeMode(weapon, sight) then return 0 end
    return weapon:GetZoomDelta()
end

function Overlay2DUp(weapon)
    return Overlay2DFraction(weapon) > OVERLAY_UP
end

-- an overlay texture as a HUD material: the scopes' materials draw in the world and ignore the vertex alpha of the fade
local function hudMaterial(layer)
    local key = layer.Material .. (layer.Additive and "+" or "")
    local mat = hudMaterials[key]
    if mat then return mat end
    local texture = Material(layer.Material):GetTexture("$basetexture")
    hudMaterialCount = hudMaterialCount + 1
    mat = CreateMaterial("mwc_scope2d_" .. hudMaterialCount, "UnlitGeneric", {
        ["$basetexture"] = texture and texture:GetName() or layer.Material,
        ["$translucent"] = layer.Additive and 0 or 1,
        ["$additive"] = layer.Additive and 1 or 0,
        ["$vertexalpha"] = 1,
        ["$vertexcolor"] = 1,
        ["$ignorez"] = 1,
        ["$nocull"] = 1
    })
    hudMaterials[key] = mat
    return mat
end

local function firstPersonWeapon()
    local ply = LocalPlayer()
    if not IsValid(ply) or ply:ShouldDrawLocalPlayer() then return end
    local weapon = ply:GetActiveWeapon()
    if IsValid(weapon) and weapon.GetZoomDelta ~= nil and weapon.GetSight ~= nil then return weapon end
end

-- a thermal sight's view, before the overlay
hook.Add("RenderScreenspaceEffects", "MWC_Scope2D", function()
    local weapon = firstPersonWeapon()
    if not weapon or not Overlay2DUp(weapon) then return end
    local optic = weapon:GetSight().Optic
    if optic ~= nil and optic.Thermal and mwc_thermal ~= nil then
        mwc_thermal.DrawFullscreen(optic.ThermalStyle)
    end
end)

-- under the HUD, as MW2 draws it
hook.Add("HUDPaintBackground", "MWC_Scope2D", function()
    local weapon = firstPersonWeapon()
    if not weapon then return end
    local fraction = Overlay2DFraction(weapon)
    if fraction <= 0 then return end
    local overlay = weapon:GetSight().Overlay2D
    local sw, sh = ScrW(), ScrH()
    local x = math.floor((sw - overlay.Width * math.min(sh * 4 / 3, sw) / 640) / 2)
    local y = math.floor((sh - overlay.Height * sh / 480) / 2)
    local w, h = sw - 2 * x, sh - 2 * y
    local alpha = fraction * 255
    surface.SetDrawColor(0, 0, 0, alpha)
    if x > 0 then
        surface.DrawRect(0, 0, x, sh)
        surface.DrawRect(x + w, 0, sw - x - w, sh)
    end
    if y > 0 then
        surface.DrawRect(x, 0, w, y)
        surface.DrawRect(x, y + h, w, sh - y - h)
    end
    surface.SetDrawColor(255, 255, 255, alpha)
    for _, layer in ipairs(overlay.Layers) do
        surface.SetMaterial(hudMaterial(layer))
        surface.DrawTexturedRect(x, y, w, h)
    end
end)
