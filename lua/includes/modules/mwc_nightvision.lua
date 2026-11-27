-- Night vision through a scope (the Widowmaker's clip-on unit, att_iw7_widowmaker_scope). At ADS the lens window (the
-- mwc_scopes stencil) is repainted as an image intensifier's picture of the world behind it: a soft greyscale
-- amplified by the tube's automatic brightness control, rolled off in the highlights, tinted white phosphor, with
-- halos around bright lights and scintillation grain that grows as the gain does. Infrared sources (the PEQ's IR laser,
-- and others' through the MWC_NightVisionInfrared hook: the IW7 Thermal's side laser) are drawn into the window first,
-- so only the tube shows them. The tube warms up over WarmSeconds when switched on.
AddCSLuaFile()
module("mwc_nightvision", package.seeall)
if SERVER then return end

local CFG = {
    -- automatic brightness control: the gain brings a grey surface lit as the aimed one is up to TargetLevel, within
    -- MinGain..MaxGain, following a change at GainRate per second
    TargetLevel = 0.42,
    MinGain = 1,
    MaxGain = 9,
    GainRate = 3,
    -- the albedo of the grey surface the gain is set for
    ReferenceAlbedo = 0.5,
    -- the gained greyscale screen-blended over itself at this weight: the tube's highlights roll off instead of clipping
    RollOff = 0.6,
    -- white phosphor (P45): a cool, faintly blue white
    Phosphor = Vector(0.86, 0.93, 1),
    SceneDivisor = 2,
    BloomDivisor = 4,
    BloomCutoff = 0.8,
    BloomIntensity = 0.55,
    -- in 720p pixels
    BloomRadius = 9,
    BloomPasses = 2,
    -- grain strength at the lowest and highest gain, in 0-255 draw alpha
    GrainMin = 40,
    GrainMax = 150,
    -- the grain texture's pixels per screen pixel at 720p
    GrainScale = 1,
    GrainSize = 256,
    WarmSeconds = 0.35,
    AimRange = 16384
}

-- texture flags: clamp S and T, no mips, no LOD
local RT_FLAGS = bit.bor(4, 8, 256, 512)
local DEPTH_PASS_RT = "_rt_resolvedfullframedepth"
local LUMINANCE = Vector(0.299, 0.587, 0.114)

local ccParams = {
    ["$pp_colour_addr"] = 0, ["$pp_colour_addg"] = 0, ["$pp_colour_addb"] = 0,
    ["$pp_colour_mulr"] = 0, ["$pp_colour_mulg"] = 0, ["$pp_colour_mulb"] = 0,
    ["$pp_colour_colour"] = 0, ["$pp_colour_brightness"] = 0
}

-- Every pass has its own material (only a material's last values of the frame reach the GPU under queued rendering),
-- and values set at creation don't stick, so DrawLens re-applies them every frame (as mwc_thermal does)
local passValues = {}

local function colourMaterial(name, contrast, brightness)
    local values = table.Copy(ccParams)
    values["$pp_colour_contrast"] = contrast
    values["$pp_colour_brightness"] = brightness or 0
    local keys = {["$fbtexture"] = "_rt_FullFrameFB", ["$ignorez"] = "1"}
    for k, v in pairs(values) do keys[k] = tostring(v) end
    local mat = CreateMaterial(name, "g_colourmodify", keys)
    passValues[mat] = values
    return mat
end

local function textureMaterial(name, additive)
    return CreateMaterial(name, "UnlitGeneric", {["$basetexture"] = "_rt_FullFrameFB", ["$ignorez"] = "1",
        ["$additive"] = additive and "1" or "0", ["$vertexcolor"] = "1", ["$vertexalpha"] = "1"})
end

local function applyPassValues()
    for mat, values in pairs(passValues) do
        for k, v in pairs(values) do mat:SetFloat(k, v) end
    end
end

local pipe = {
    down = textureMaterial("mwc_nightvision_down", false),
    grey = colourMaterial("mwc_nightvision_grey", 1),
    rollOff = colourMaterial("mwc_nightvision_rolloff", CFG.RollOff),
    bloomDown = textureMaterial("mwc_nightvision_bloomdown", false),
    threshold = colourMaterial("mwc_nightvision_threshold", 1 / (1 - CFG.BloomCutoff), -CFG.BloomCutoff),
    bloomAdd = textureMaterial("mwc_nightvision_bloomadd", true)
}
local grainMat = Material("mwc/nightvision/grain")

local function target(name, w, h)
    return GetRenderTargetEx(name .. "_" .. w .. "x" .. h, w, h, RT_SIZE_NO_CHANGE, MATERIAL_RT_DEPTH_NONE, RT_FLAGS,
        0, IMAGE_FORMAT_RGBA8888)
end

local function bindTargets(source, w, h)
    local key = w .. "x" .. h
    if pipe.key == key then return end
    pipe.key = key
    pipe.scene = target("mwc_nightvision_scene", math.ceil(w / CFG.SceneDivisor), math.ceil(h / CFG.SceneDivisor))
    pipe.bloomSrc = target("mwc_nightvision_bloomsrc", math.ceil(w / CFG.BloomDivisor), math.ceil(h / CFG.BloomDivisor))
    pipe.bloom = target("mwc_nightvision_bloom", math.ceil(w / CFG.BloomDivisor), math.ceil(h / CFG.BloomDivisor))
    pipe.down:SetTexture("$basetexture", source)
    pipe.bloomDown:SetTexture("$basetexture", source)
    pipe.grey:SetTexture("$fbtexture", pipe.scene)
    pipe.rollOff:SetTexture("$fbtexture", pipe.scene)
    pipe.threshold:SetTexture("$fbtexture", pipe.bloomSrc)
    pipe.bloomAdd:SetTexture("$basetexture", pipe.bloom)
end

local function drawInto(rt, mat)
    render.PushRenderTarget(rt)
    render.SetMaterial(mat)
    render.DrawScreenQuad()
    render.PopRenderTarget()
end

-- Automatic brightness control: the light on what the scope looks at (or around the eye, against the sky)

local gain, lastGainTime = CFG.MinGain, 0

local function measuredGain()
    local origin = EyePos()
    local tr = util.TraceLine({start = origin, endpos = origin + EyeAngles():Forward() * CFG.AimRange,
        mask = MASK_OPAQUE, filter = LocalPlayer()})
    local light = render.GetLightColor(tr.Hit and not tr.HitSky and tr.HitPos + tr.HitNormal * 4 or origin)
    -- a grey surface's framebuffer value under that light (Source's gamma-space output)
    local level = math.max(light:Dot(LUMINANCE) * CFG.ReferenceAlbedo, 0) ^ (1 / 2.2)
    return math.Clamp(CFG.TargetLevel / math.max(level, 1e-3), CFG.MinGain, CFG.MaxGain)
end

local function updateGain()
    local now = RealTime()
    local dt = math.min(now - lastGainTime, 0.25)
    lastGainTime = now
    gain = gain + (measuredGain() - gain) * math.min(dt * CFG.GainRate, 1)
    passValues[pipe.grey]["$pp_colour_contrast"] = gain
    passValues[pipe.rollOff]["$pp_colour_contrast"] = gain * CFG.RollOff
end

-- Lens drawing. The offscreen passes run with the stencil off; the lens-window stencil masks the final draws.

local function intensify()
    render.SetStencilEnable(false)
    drawInto(pipe.scene, pipe.down)
    render.SetStencilEnable(true)
    render.SetMaterial(pipe.grey)
    render.DrawScreenQuad()
    render.OverrideBlend(true, BLEND_ONE_MINUS_DST_COLOR, BLEND_ONE, BLENDFUNC_ADD)
    render.SetMaterial(pipe.rollOff)
    render.DrawScreenQuad()
    render.OverrideBlend(false)
end

-- the phosphor's colour (and the warm-up) multiplied over the lens
local function phosphor(warm)
    local tint = CFG.Phosphor * warm
    render.OverrideBlend(true, BLEND_DST_COLOR, BLEND_ZERO, BLENDFUNC_ADD)
    cam.Start2D()
    draw.NoTexture()
    surface.SetDrawColor(tint.x * 255, tint.y * 255, tint.z * 255, 255)
    surface.DrawRect(0, 0, ScrW(), ScrH())
    cam.End2D()
    render.OverrideBlend(false)
end

local function bloom(warm)
    render.SetStencilEnable(false)
    drawInto(pipe.bloomSrc, pipe.bloomDown)
    drawInto(pipe.bloom, pipe.threshold)
    local radius = CFG.BloomRadius * ScrH() / 720 / CFG.BloomDivisor
    render.PushRenderTarget(pipe.bloom)
    render.BlurRenderTarget(pipe.bloom, radius, radius, CFG.BloomPasses)
    render.PopRenderTarget()
    render.SetStencilEnable(true)
    local k = CFG.BloomIntensity * warm
    pipe.bloomAdd:SetVector("$color", Vector(k, k, k))
    render.SetMaterial(pipe.bloomAdd)
    render.DrawScreenQuad()
end

local function grain(warm)
    local share = (gain - CFG.MinGain) / (CFG.MaxGain - CFG.MinGain)
    local alpha = Lerp(share, CFG.GrainMin, CFG.GrainMax) * warm
    local tint = CFG.Phosphor
    local w, h = ScrW(), ScrH()
    local span = CFG.GrainSize * CFG.GrainScale * h / 720
    local u, v = math.random(), math.random()
    cam.Start2D()
    surface.SetMaterial(grainMat)
    surface.SetDrawColor(tint.x * 255, tint.y * 255, tint.z * 255, alpha)
    surface.DrawTexturedRectUV(0, 0, w, h, u, v, u + w / span, v + h / span)
    cam.End2D()
end

local function inDepthPass()
    local rt = render.GetRenderTarget()
    return rt ~= nil and rt:GetName() == DEPTH_PASS_RT
end

-- Called by the scope with the lens-window stencil test active, after the housing is drawn. since: when the tube was
-- switched on (CurTime). drawInfrared(view): draws what only the tube sees, in the world's 3D view; the
-- MWC_NightVisionInfrared hook (view) then draws every other infrared source.
function DrawLens(since, drawInfrared)
    if inDepthPass() then return end
    local warm = math.Clamp((CurTime() - since) / CFG.WarmSeconds, 0, 1)
    updateGain()
    applyPassValues()
    local view = render.GetViewSetup()
    cam.Start3D(view.origin, view.angles, view.fov, 0, 0, ScrW(), ScrH(), view.znear, view.zfar)
    if drawInfrared then drawInfrared(view) end
    hook.Run("MWC_NightVisionInfrared", view)
    cam.End3D()

    render.UpdateScreenEffectTexture()
    bindTargets(render.GetScreenEffectTexture(), ScrW(), ScrH())
    intensify()
    phosphor(warm)
    render.UpdateScreenEffectTexture()
    bloom(warm)
    grain(warm)
end

-- The phosphor's colour for something drawn over the tube's picture (a reticle seen through it), as a Color with
-- the given luminance and alpha
function PhosphorColor(luminance, alpha)
    local tint = CFG.Phosphor
    return Color(tint.x * luminance, tint.y * luminance, tint.z * luminance, alpha)
end
