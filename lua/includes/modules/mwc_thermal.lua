-- Classic CoD white-hot thermal for optics with Optic.ThermalStyle = "classic" (the Ghosts Thermal Hybrid). At ADS
-- the lens window (the mwc_scopes stencil) is repainted as a soft greyscale of the world behind it, and heat sources
-- are drawn white over it, depth-tested against the world so walls still hide them, then bloomed. At hip the lens is
-- glass like every other 3x+ optic. Values from Ghosts' thermal_mp.vision (full desaturation, contrast 1, brightness
-- 0, glow radius 7, intensity 0.36), with the mid-tone lift matched to Ghosts footage.
-- Infinite Warfare's thermal (ThermalStyle "iw7", the IW7 Thermal) is further down.
AddCSLuaFile()
require("mwc_perks")
module("mwc_thermal", package.seeall)
if SERVER then return end

local CFG = {
    -- g_colourmodify: grey = (luminance + Brightness) * Contrast
    Contrast = 1,
    Brightness = 0,
    -- the greyscale screen-blended over itself at this weight (grey + Lift * grey * (1 - grey)): Ghosts' thermal world
    -- is brighter in the mid-tones than a plain greyscale
    Lift = 0.5,
    -- the scene at half resolution makes the soft thermal image
    SceneDivisor = 2,
    BloomDivisor = 4,
    -- the vision's 0.99 cutoff is HDR; in LDR only the heat whites pass this
    BloomCutoff = 0.95,
    BloomIntensity = 0.36,
    -- in 720p pixels
    BloomRadius = 7,
    BloomPasses = 2,
    ScanInterval = 0.25,
    BodyHeat = 1,
    -- powered machines: turrets, sentries, scanners
    MachineHeat = 0.55,
    -- running engines
    VehicleHeat = 0.6,
    OverheatHeat = 0.95,
    -- machines and engines take WarmSeconds to reach full heat and CoolSeconds to cool back down
    WarmSeconds = 10,
    CoolSeconds = 60,
    -- recently killed bodies fade from full heat down to 0 (cold/unhighlighted) over CorpseCoolSeconds
    CorpseCoolSeconds = 12,
    CorpseMinHeat = 0,
    MinHeat = 0.02,
    FireGlowScale = 2.5
}

-- NPC classes that are machines rather than living bodies
local MACHINE_NPCS = {
    npc_turret_floor = true, npc_turret_ceiling = true, npc_turret_ground = true, npc_combine_camera = true,
    npc_manhack = true, npc_rollermine = true, npc_cscanner = true, npc_clawscanner = true,
    npc_helicopter = true, npc_combinegunship = true, npc_combinedropship = true, npc_apcdriver = true
}
-- entities that are fire themselves, drawn as glows (whatever burns under them is drawn hot through IsOnFire)
local FIRE_CLASSES = {entityflame = true, _firesmoke = true, env_fire = true, vfire = true, vfire_ball = true}
local RAGDOLL_CLASSES = {prop_ragdoll = true, ["class C_ClientRagdoll"] = true, ["class C_HL2MPRagdoll"] = true}

local KIND_BODY, KIND_MACHINE, KIND_CORPSE, KIND_FIRE = 1, 2, 3, 4

-- texture flags: clamp S and T, no mips, no LOD
local RT_FLAGS = bit.bor(4, 8, 256, 512)
local DEPTH_PASS_RT = "_rt_resolvedfullframedepth"

local sources = {}
-- entity -> current heat of a machine or vehicle
local warmth = {}
-- entity -> CurTime it died (or false once cooled / known cold corpse)
local corpseBorn = {}
-- recent positions of living organic entities (used to distinguish freshly killed server ragdolls from cold props)
local recentLiving = {}
local nextScan, lastScan = 0, 0

-- Post-processing passes

local ccParams = {
    ["$pp_colour_addr"] = 0, ["$pp_colour_addg"] = 0, ["$pp_colour_addb"] = 0,
    ["$pp_colour_mulr"] = 0, ["$pp_colour_mulg"] = 0, ["$pp_colour_mulb"] = 0,
    ["$pp_colour_colour"] = 0
}

-- Every pass has its own material: with queued rendering only a material's last values of the frame reach the GPU, so
-- one material can't be re-pointed between draws. Values set once after CreateMaterial don't stick (the contrast
-- reads back 0, a black lens), so DrawLens re-applies them every frame.
local passValues = {}

local function colourMaterial(name, contrast, brightness)
    local values = table.Copy(ccParams)
    values["$pp_colour_contrast"] = contrast
    values["$pp_colour_brightness"] = brightness
    local keys = {["$fbtexture"] = "_rt_FullFrameFB", ["$ignorez"] = "1"}
    for k, v in pairs(values) do keys[k] = tostring(v) end
    local mat = CreateMaterial(name, "g_colourmodify", keys)
    passValues[mat] = values
    return mat
end

local function textureMaterial(name, additive, color)
    local keys = {["$basetexture"] = "_rt_FullFrameFB", ["$ignorez"] = "1", ["$additive"] = additive and "1" or "0",
        ["$vertexcolor"] = "1", ["$vertexalpha"] = "1"}
    if color then keys["$color"] = string.format("[%g %g %g]", color, color, color) end
    local mat = CreateMaterial(name, "UnlitGeneric", keys)
    if color then passValues[mat] = {["$color"] = Vector(color, color, color)} end
    return mat
end

local function applyPassValues()
    for mat, values in pairs(passValues) do
        for k, v in pairs(values) do
            if isvector(v) then mat:SetVector(k, v) else mat:SetFloat(k, v) end
        end
    end
end

-- no $vertexcolor/$vertexalpha: studio models have no vertex colours, so those flags would draw them transparent
local heatMat = CreateMaterial("mwc_thermal_heat_model", "UnlitGeneric", {["$basetexture"] = "color/white",
    ["$model"] = "1", ["$translucent"] = "1"})
local fireMat = Material("sprites/light_glow02_add")

local pipe = {
    down = textureMaterial("mwc_thermal_down_lens", false),
    grey = colourMaterial("mwc_thermal_grey_lens", CFG.Contrast, CFG.Brightness),
    lift = colourMaterial("mwc_thermal_lift_lens", CFG.Contrast * CFG.Lift, CFG.Brightness),
    bloomDown = textureMaterial("mwc_thermal_bloomdown_lens", false),
    threshold = colourMaterial("mwc_thermal_threshold_lens", 1 / (1 - CFG.BloomCutoff), -CFG.BloomCutoff),
    bloomAdd = textureMaterial("mwc_thermal_bloomadd_lens", true, CFG.BloomIntensity)
}

local function target(name, w, h)
    return GetRenderTargetEx(name .. "_" .. w .. "x" .. h, w, h, RT_SIZE_NO_CHANGE, MATERIAL_RT_DEPTH_NONE, RT_FLAGS,
        0, IMAGE_FORMAT_RGBA8888)
end

-- Points the passes at screen-sized targets: the soft scene copy, the bloom source and the bloom
local function bindTargets(source, w, h)
    local key = w .. "x" .. h
    if pipe.key == key then return end
    pipe.key = key
    pipe.scene = target("mwc_thermal_scene_lens", math.ceil(w / CFG.SceneDivisor), math.ceil(h / CFG.SceneDivisor))
    pipe.bloomSrc = target("mwc_thermal_bloomsrc_lens", math.ceil(w / CFG.BloomDivisor), math.ceil(h / CFG.BloomDivisor))
    pipe.bloom = target("mwc_thermal_bloom_lens", math.ceil(w / CFG.BloomDivisor), math.ceil(h / CFG.BloomDivisor))
    pipe.down:SetTexture("$basetexture", source)
    pipe.bloomDown:SetTexture("$basetexture", source)
    pipe.grey:SetTexture("$fbtexture", pipe.scene)
    pipe.lift:SetTexture("$fbtexture", pipe.scene)
    pipe.threshold:SetTexture("$fbtexture", pipe.bloomSrc)
    pipe.bloomAdd:SetTexture("$basetexture", pipe.bloom)
end

local function drawInto(rt, mat)
    render.PushRenderTarget(rt)
    render.SetMaterial(mat)
    render.DrawScreenQuad()
    render.PopRenderTarget()
end

-- Heat sources

local function isWarmLivingSource(ent)
    if not IsValid(ent) then return false end
    if ent:IsPlayer() then return not mwc_perks.Has(ent, "specialty_coldblooded") end
    if ent:IsNPC() then return not MACHINE_NPCS[ent:GetClass()] end
    return ent:IsNextBot()
end

local function nearRecentLiving(pos, now)
    for k, rec in pairs(recentLiving) do
        if (now - rec.time) > 2.5 then
            recentLiving[k] = nil
        elseif rec.pos:DistToSqr(pos) <= 128 * 128 then
            return true
        end
    end
    return false
end

-- Fires the instant an NPC or player spawns a clientside death ragdoll
hook.Add("CreateClientsideRagdoll", "MWCThermal_ClientCorpses", function(ent, ragdoll)
    if not IsValid(ragdoll) then return end
    if isWarmLivingSource(ent) then
        corpseBorn[ragdoll] = CurTime()
    else
        corpseBorn[ragdoll] = false
    end
end)

hook.Add("OnEntityCreated", "MWCThermal_Corpses", function(ent)
    timer.Simple(0, function()
        if not IsValid(ent) or corpseBorn[ent] ~= nil then return end
        local cls = ent:GetClass()
        if not (RAGDOLL_CLASSES[cls] or ent:IsRagdoll()) then return end
        if cls == "class C_HL2MPRagdoll" then
            local owner = ent.GetRagdollOwner and ent:GetRagdollOwner()
            if IsValid(owner) and owner:IsPlayer() and mwc_perks.Has(owner, "specialty_coldblooded") then
                corpseBorn[ent] = false
            else
                corpseBorn[ent] = CurTime()
            end
            return
        end
        -- Server-side prop_ragdoll or other ragdoll: only warm if it replaced a recently living body nearby
        if nearRecentLiving(ent:WorldSpaceCenter(), CurTime()) then
            corpseBorn[ent] = CurTime()
        else
            corpseBorn[ent] = false
        end
    end)
end)

hook.Add("EntityRemoved", "MWCThermal_Forget", function(ent)
    if isWarmLivingSource(ent) then
        recentLiving["dead_" .. tostring(ent:EntIndex())] = {pos = ent:WorldSpaceCenter(), time = CurTime()}
    end
    corpseBorn[ent] = nil
    warmth[ent] = nil
    recentLiving[ent] = nil
end)

local function machineHeat(ent)
    if ent:GetClass() == "mwc_sentry_turret" then
        if ent:GetDead() then return 0 end
        if ent:GetOverheated() then return CFG.OverheatHeat end
        return ent:GetCarried() and 0 or CFG.MachineHeat
    end
    if ent.IsGlideVehicle then return ent:IsEngineOn() and CFG.VehicleHeat or 0 end
    if ent.IsSimfphyscar then return ent.EngineActive and ent:EngineActive() and CFG.VehicleHeat or 0 end
    if ent:IsVehicle() then return IsValid(ent:GetDriver()) and CFG.VehicleHeat or 0 end
    return CFG.MachineHeat
end

local function classify(ent)
    local class = ent:GetClass()
    if FIRE_CLASSES[class] then return KIND_FIRE end
    -- Cold-Blooded (specialty_coldblooded) players give off no heat
    if ent:IsPlayer() then return ent:Alive() and not mwc_perks.Has(ent, "specialty_coldblooded") and KIND_BODY or nil end
    if ent:IsNPC() then
        if MACHINE_NPCS[class] then return KIND_MACHINE end
        if ent:Health() > 0 then return KIND_BODY end
        return corpseBorn[ent] ~= false and KIND_CORPSE or nil
    end
    if ent:IsNextBot() then
        if ent.GetDead and ent:GetDead() then
            return corpseBorn[ent] ~= false and KIND_CORPSE or nil
        end
        return KIND_BODY
    end
    if isnumber(corpseBorn[ent]) then return KIND_CORPSE end
    if class == "mwc_sentry_turret" or ent.IsGlideVehicle or ent.IsSimfphyscar or ent:IsVehicle() then
        return KIND_MACHINE
    end
    if ent:IsOnFire() then return KIND_BODY end
end

local function scan()
    local now = CurTime()
    local dt = math.min(now - lastScan, 1)
    lastScan = now
    for ent, rec in pairs(recentLiving) do
        if (not isstring(ent) and not IsValid(ent)) or (now - rec.time) > 2.5 then
            recentLiving[ent] = nil
        end
    end
    table.Empty(sources)
    for _, ent in ents.Iterator() do
        if not IsValid(ent) or ent:IsDormant() then continue end
        local kind = classify(ent)
        if not kind then continue end
        if kind == KIND_BODY and isWarmLivingSource(ent) then
            recentLiving[ent] = {pos = ent:WorldSpaceCenter(), time = now}
        elseif kind == KIND_MACHINE then
            local goal = machineHeat(ent)
            local heat = warmth[ent] or goal
            local rate = goal > heat and 1 / CFG.WarmSeconds or 1 / CFG.CoolSeconds
            warmth[ent] = math.Approach(heat, goal, dt * rate)
        elseif kind == KIND_CORPSE then
            local skip = false
            if corpseBorn[ent] == nil then
                -- an NPC or NextBot that just died while we were tracking it
                if recentLiving[ent] then
                    corpseBorn[ent] = now
                else
                    corpseBorn[ent] = false
                    skip = true
                end
            end
            if not skip and isnumber(corpseBorn[ent]) and (now - corpseBorn[ent]) >= CFG.CorpseCoolSeconds and not ent:IsOnFire() then
                corpseBorn[ent] = false
                skip = true
            end
            if not skip then
                sources[#sources + 1] = {ent = ent, kind = kind}
            end
        end
        if kind ~= KIND_CORPSE then
            sources[#sources + 1] = {ent = ent, kind = kind}
        end
    end
end

local function heatOf(src)
    local ent = src.ent
    if ent:IsOnFire() then return 1 end
    if src.kind == KIND_BODY then return CFG.BodyHeat end
    if src.kind == KIND_MACHINE then return warmth[ent] or 0 end
    if src.kind == KIND_CORPSE then
        local born = corpseBorn[ent]
        if not isnumber(born) then return 0 end
        local t = math.Clamp((CurTime() - born) / CFG.CorpseCoolSeconds, 0, 1)
        if t >= 1 then return 0 end
        -- Smooth cooling curve so body heat visibly drains away to 0
        local frac = (1 - t) ^ 1.5
        return Lerp(1 - frac, CFG.BodyHeat, CFG.CorpseMinHeat)
    end
    return 0
end

-- Draws every heat source in view white, blended by its heat, into the current 3D view
local function drawHeat(origin, forward, cosHalf)
    local localPly = LocalPlayer()
    local hideLocal = not localPly:ShouldDrawLocalPlayer()
    render.SuppressEngineLighting(true)
    render.MaterialOverride(heatMat)
    render.SetColorModulation(1, 1, 1)
    for _, src in ipairs(sources) do
        local ent = src.ent
        if not IsValid(ent) or src.kind == KIND_FIRE or ent:GetNoDraw() or ent:IsDormant() then continue end
        if hideLocal and ent == localPly then continue end
        local offset = ent:WorldSpaceCenter() - origin
        if offset:Dot(forward) < offset:Length() * cosHalf - ent:BoundingRadius() then continue end
        local heat = heatOf(src)
        if heat < CFG.MinHeat then continue end
        render.SetBlend(heat)
        ent:DrawModel()
    end
    render.SetBlend(1)
    render.MaterialOverride()
    render.SuppressEngineLighting(false)

    render.SetMaterial(fireMat)
    for _, src in ipairs(sources) do
        local ent = src.ent
        if src.kind ~= KIND_FIRE or not IsValid(ent) or ent:IsDormant() then continue end
        local size = math.max(ent:BoundingRadius(), 16) * CFG.FireGlowScale
        render.DrawSprite(ent:WorldSpaceCenter(), size, size, color_white)
    end
end

-- Lens drawing. The offscreen passes run with the stencil off; the lens-window stencil masks the final draws.

-- the screen downsampled into the soft scene target, drawn back as greyscale and lifted
local function greyscale()
    render.SetStencilEnable(false)
    drawInto(pipe.scene, pipe.down)
    render.SetStencilEnable(true)
    render.SetMaterial(pipe.grey)
    render.DrawScreenQuad()
    render.OverrideBlend(true, BLEND_ONE_MINUS_DST_COLOR, BLEND_ONE, BLENDFUNC_ADD)
    render.SetMaterial(pipe.lift)
    render.DrawScreenQuad()
    render.OverrideBlend(false)
end

local function bloom()
    render.SetStencilEnable(false)
    drawInto(pipe.bloomSrc, pipe.bloomDown)
    drawInto(pipe.bloom, pipe.threshold)
    local radius = CFG.BloomRadius * ScrH() / 720 / CFG.BloomDivisor
    -- BlurRenderTarget leaves its own target bound; the push and pop restore the caller's
    render.PushRenderTarget(pipe.bloom)
    render.BlurRenderTarget(pipe.bloom, radius, radius, CFG.BloomPasses)
    render.PopRenderTarget()
    render.SetStencilEnable(true)
    render.SetMaterial(pipe.bloomAdd)
    render.DrawScreenQuad()
end

local function inDepthPass()
    local rt = render.GetRenderTarget()
    return rt ~= nil and rt:GetName() == DEPTH_PASS_RT
end

-- Infinite Warfare's thermal: its HUD-outline thermal, every value iw7_ship's (r_hudOutlineThermal*, CoDTools
-- mwc_iw7_emc_20261010 weapdef/dvar_defaults.py). The scene is a blue ramp of its own brightness,
-- lerp(dark, bright, L ^ 1.63), under a little noise; bodies go over it through ramps of 1 - N.V (power 0.34: enemies
-- yellow at the core to red at the rim, friends a faint blue) under heavy noise. Checked against IW7 footage (CoDTools
-- iw7_optics_research_20261011): the scene's pixels sit on its ramp line, the enemies' at 0.4 to 0.8 along theirs.
-- The bodies' ramps are light warps (attachments/build_thermal_assets.py): Source's phong path lights a model as
-- 2 x warp(N.L * 0.5 + 0.5), and one directional light from the eye makes that N.V.
local IW7 = {
    DarkBackground = Vector(0.11, 0.24, 0.34),
    BrightBackground = Vector(0.25, 0.62, 0.78),
    -- L ^ 1.63 (r_hudOutlineThermalPowerBackground) as 0.37 L + 0.63 L^2, within 0.03
    PowerLinear = 0.37,
    PowerSquare = 0.63,
    -- r_hudOutlineThermalNoiseScaleBG, in the ramp's units
    NoiseBackground = 0.091,
    NoiseSize = 256,
    -- att_optic's lens window value (on MWC_STENCIL_REFVALUE), and the bit bodies add to it for their noise
    LensRef = 2,
    BodyBit = 0x80
}
-- the sides and teams a sandbox or free-for-all puts everyone in: nobody shares them as friends
local NO_TEAM = {[TEAM_UNASSIGNED] = true, [TEAM_SPECTATOR] = true, [TEAM_CONNECTING] = true}

local function bodyMaterial(name, warp)
    return CreateMaterial(name, "VertexLitGeneric", {
        ["$basetexture"] = "color/white", ["$bumpmap"] = "mwc/iw7_thermal/flat_normal",
        ["$lightwarptexture"] = warp, ["$phong"] = "1", ["$phongboost"] = "0", ["$model"] = "1",
        ["$translucent"] = "1"
    })
end

local function overlayMaterial(name, texture, additive)
    return CreateMaterial(name, "UnlitGeneric", {["$basetexture"] = texture, ["$ignorez"] = "1",
        ["$additive"] = additive and "1" or "0", ["$vertexcolor"] = "1", ["$vertexalpha"] = "1"})
end

local iw7 = {
    grey = colourMaterial("mwc_thermal_iw7_grey", 1, 0),
    copy = textureMaterial("mwc_thermal_iw7_copy", false),
    addLinear = overlayMaterial("mwc_thermal_iw7_linear", "_rt_FullFrameFB", true),
    addSquare = overlayMaterial("mwc_thermal_iw7_square", "_rt_FullFrameFB", true),
    noise = overlayMaterial("mwc_thermal_iw7_noise", "mwc/iw7_thermal/noise", true),
    bodyNoise = overlayMaterial("mwc_thermal_iw7_body_noise", "mwc/iw7_thermal/noise_fg", false),
    enemy = bodyMaterial("mwc_thermal_iw7_enemy", "mwc/iw7_thermal/heat_enemy"),
    friend = bodyMaterial("mwc_thermal_iw7_friend", "mwc/iw7_thermal/heat_friend")
}
local eyeLight = {{type = MATERIAL_LIGHT_DIRECTIONAL, color = Vector(1, 1, 1), dir = Vector(0, 0, -1)}}

-- the luminance and its square, screen-sized
local function bindIW7Targets(w, h)
    local key = w .. "x" .. h
    if iw7.key == key then return end
    iw7.key = key
    iw7.linear = target("mwc_thermal_iw7_linear", w, h)
    iw7.square = target("mwc_thermal_iw7_square", w, h)
    iw7.copy:SetTexture("$basetexture", iw7.linear)
    iw7.addLinear:SetTexture("$basetexture", iw7.linear)
    iw7.addSquare:SetTexture("$basetexture", iw7.square)
end

local function drawTiled(mat, w, h)
    local u, v = math.random(), math.random()
    surface.SetMaterial(mat)
    surface.DrawTexturedRectUV(0, 0, w, h, u, v, u + w / IW7.NoiseSize, v + h / IW7.NoiseSize)
end

local function setColour(colour, scale)
    surface.SetDrawColor(colour.x * scale * 255, colour.y * scale * 255, colour.z * scale * 255, 255)
end

-- The scene's ramp: dark + (bright - dark) * (0.37 L + 0.63 L^2), then its noise
local function iw7Scene(w, h)
    render.SetStencilEnable(false)
    drawInto(iw7.linear, iw7.grey)
    drawInto(iw7.square, iw7.copy)
    render.PushRenderTarget(iw7.square)
    render.OverrideBlend(true, BLEND_DST_COLOR, BLEND_ZERO, BLENDFUNC_ADD)
    render.SetMaterial(iw7.copy)
    render.DrawScreenQuad()
    render.OverrideBlend(false)
    render.PopRenderTarget()
    render.SetStencilEnable(true)

    local span = IW7.BrightBackground - IW7.DarkBackground
    cam.Start2D()
        setColour(IW7.DarkBackground, 1)
        surface.DrawRect(0, 0, w, h)
        surface.SetMaterial(iw7.addLinear)
        setColour(span, IW7.PowerLinear)
        surface.DrawTexturedRect(0, 0, w, h)
        surface.SetMaterial(iw7.addSquare)
        setColour(span, IW7.PowerSquare)
        surface.DrawTexturedRect(0, 0, w, h)
        setColour(span, IW7.NoiseBackground)
        drawTiled(iw7.noise, w, h)
    cam.End2D()
end

local function isFriend(ent, viewer)
    if ent == viewer then return true end
    if not ent:IsPlayer() then return false end
    local team = ent:Team()
    return team == viewer:Team() and not NO_TEAM[team]
end

-- The bodies through their ramps, each marking the stencil's body bit, then the noise on them
local function iw7Bodies(view, w, h)
    local lensRef = MWC_STENCIL_REFVALUE + IW7.LensRef
    render.SetStencilReferenceValue(bit.bor(lensRef, IW7.BodyBit))
    render.SetStencilTestMask(bit.band(bit.bnot(IW7.BodyBit), 0xFF))
    render.SetStencilWriteMask(IW7.BodyBit)
    render.SetStencilCompareFunction(STENCIL_EQUAL)
    render.SetStencilPassOperation(STENCIL_REPLACE)

    local viewer = LocalPlayer()
    local hideLocal = not viewer:ShouldDrawLocalPlayer()
    local forward = view.angles:Forward()
    local cosHalf = math.cos(math.rad(math.min(view.fov * 0.75, 89)))
    eyeLight[1].dir = forward
    cam.Start3D(view.origin, view.angles, view.fov, 0, 0, w, h, view.znear, view.zfar)
        render.SuppressEngineLighting(true)
        render.ResetModelLighting(0, 0, 0)
        render.SetLocalModelLights(eyeLight)
        for _, src in ipairs(sources) do
            local ent = src.ent
            if not IsValid(ent) or src.kind == KIND_FIRE or ent:GetNoDraw() or ent:IsDormant() then continue end
            if hideLocal and ent == viewer then continue end
            local offset = ent:WorldSpaceCenter() - view.origin
            if offset:Dot(forward) < offset:Length() * cosHalf - ent:BoundingRadius() then continue end
            local heat = heatOf(src)
            if heat < CFG.MinHeat then continue end
            render.MaterialOverride(isFriend(ent, viewer) and iw7.friend or iw7.enemy)
            render.SetBlend(heat)
            ent:DrawModel()
        end
        render.SetBlend(1)
        render.MaterialOverride()
        render.SetLocalModelLights()
        render.SuppressEngineLighting(false)
    cam.End3D()

    render.SetStencilTestMask(0xFF)
    render.SetStencilWriteMask(0xFF)
    render.SetStencilPassOperation(STENCIL_KEEP)
    cam.Start2D()
        render.OverrideBlend(true, BLEND_DST_COLOR, BLEND_SRC_COLOR, BLENDFUNC_ADD)
        surface.SetDrawColor(255, 255, 255, 255)
        drawTiled(iw7.bodyNoise, w, h)
        render.OverrideBlend(false)
    cam.End2D()
    render.SetStencilReferenceValue(lensRef)
end

local function drawLensIW7()
    local view = render.GetViewSetup()
    local w, h = ScrW(), ScrH()
    render.UpdateScreenEffectTexture()
    bindIW7Targets(w, h)
    iw7Scene(w, h)
    iw7Bodies(view, w, h)
end

-- The whole screen through the thermal (a 2D overlay scope, mwc_scopes): DrawLens with a stencil test that passes
-- everywhere
function DrawFullscreen(style)
    render.SetStencilWriteMask(0xFF)
    render.SetStencilTestMask(0xFF)
    render.SetStencilReferenceValue(0)
    render.SetStencilCompareFunction(STENCIL_ALWAYS)
    render.SetStencilPassOperation(STENCIL_KEEP)
    render.SetStencilFailOperation(STENCIL_KEEP)
    render.SetStencilZFailOperation(STENCIL_KEEP)
    render.SetStencilEnable(true)
    DrawLens(style)
    render.SetStencilEnable(false)
end

-- Called by att_optic with the lens-window stencil test active, after the housing is drawn: style "classic" (the
-- default) or "iw7"
function DrawLens(style)
    if inDepthPass() then return end
    if CurTime() >= nextScan then
        nextScan = CurTime() + CFG.ScanInterval
        scan()
    end
    applyPassValues()
    if style == "iw7" then
        drawLensIW7()
        return
    end
    local view = render.GetViewSetup()

    render.UpdateScreenEffectTexture()
    bindTargets(render.GetScreenEffectTexture(), ScrW(), ScrH())
    greyscale()

    cam.Start3D(view.origin, view.angles, view.fov, 0, 0, ScrW(), ScrH(), view.znear, view.zfar)
    drawHeat(view.origin, view.angles:Forward(), math.cos(math.rad(math.min(view.fov * 0.75, 89))))
    cam.End3D()

    render.UpdateScreenEffectTexture()
    bloom()
end
