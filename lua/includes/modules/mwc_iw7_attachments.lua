-- Infinite Warfare attachments' scalar overrides: the floats after a WeaponAttachment's sub-struct pointers (iw7-mod
-- database.hpp, 0x218 bytes; the values from Jekyll's weapons/attachments/<name>/attachment.bin). IW7 gathers every
-- fitted attachment (0x140743CF0) and multiplies their fields together; each helper here applies one field as IW7's
-- own getter does (iw7_ship_dump, CoDTools mwc_iw7_emc_20261010/ATTACHMENTS_PLAN.md).
-- Below them, the optics every gun with a rail shares (the Reflex, ELO and Trojan, the Scout Hybrid and the Thermal).
AddCSLuaFile()
require("mwc_spread")
require("mwc_scopes")
require("mwc_iw7_lui")
module("mwc_iw7_attachments", package.seeall)

-- +0x19C (iw7-mod's "damageScale"): the damage ranges. 0x140742570 multiplies WeaponDef's four range fields (0x908 to
-- 0x914) by it. A gun with stepped damage (Bullet.DamageSteps) defaults Bullet.DamageStepRangeScale to 1.
function ScaleRange(weapon, scale)
    local bullet = weapon.Bullet
    bullet.DamageStepRangeScale = (bullet.DamageStepRangeScale or 1) * scale
    bullet.DropOffStartRange = bullet.DropOffStartRange * scale
    bullet.EffectiveRange = bullet.EffectiveRange * scale
end

-- +0x1CC: the hip spread (every value but the shot's bloom, as Ghosts' attachments scale it)
function ScaleHipSpread(weapon, scale)
    for _, key in ipairs({"Hip", "Max", "Increase"}) do
        weapon.Cone[key] = weapon.Cone[key] * scale
    end
    if weapon.IWSpread then mwc_spread.Scale(weapon.IWSpread, scale) end
end

-- +0x1E0 and +0x1E4 (iw7-mod's "adsSwayScale", "adsSwayScale2"): the look sway at hip and at full ADS. 0x140743200 lerps
-- them by the aim fraction, and 0x140756A56 scales WeaponDef's swayPitchScale, swayYawScale, swayHorizScale and
-- swayVertScale (or the ADS set) by the result: SWEP.IWSway's Hip and Ads scales.
function ScaleSway(weapon, hip, ads)
    local sway = weapon.IWSway
    if not sway then return end
    for _, key in ipairs({"PitchScale", "YawScale", "HorizScale", "VertScale"}) do
        sway.Hip[key] = sway.Hip[key] * hip
        sway.Ads[key] = sway.Ads[key] * ads
    end
end

-- +0x1C4: the ADS settings (0x14073B783). Quickdraw sets 2 ("Custom grip for fast aiming down sights"): in and out
-- twice as fast (mwc_ghosts_attachments.ApplyFinalStats applies the multipliers once every attachment has set its
-- timing).
function ScaleAdsSpeed(weapon, scale)
    local zoom = weapon.Zoom
    zoom.GhostsADSSpeedMultiplier = zoom.GhostsADSSpeedMultiplier * scale
    zoom.GhostsADSOutSpeedMultiplier = zoom.GhostsADSOutSpeedMultiplier * scale
end

-- +0x1B0: the fire timers (the shot's interval)
function ScaleFireTime(weapon, scale)
    weapon.Primary.RPM = weapon.Primary.RPM / scale
end

-- Optics: the Reflex, ELO and Trojan, the Scout Hybrid and the Thermal, on every gun with a rail.
-- mwc_ghosts_attachments' OPTICS derives their mounts from each gun's CQ-T mount (AddDerivedOptics for guns that place
-- their optics themselves). IW7's records set the timing and zoom, with equal in and out times (Cordycep
-- global_core_mp, by mp/attachmentmap.csv's class rows; CoDTools mwc_iw7_emc_20261010 weapdef/universal_attachments.json
-- and read_scope_records.py). IW7 has no Reflex or Trojan for snipers and DMRs, its elodmr_camo isn't in
-- global_core_mp, and the scopes' records are the assault, SMG and LMG ones: other classes keep their own timing unless
-- the gun names its own record (SWEP.IW7OpticAdsTime).
local OPTIC_ADS_TIME = {
    -- weapon_assault: reflex_camo, elo_camo, phase_camo, acog_camo's scope mode (adsSettingsMain) and thermal_camo
    ar = {reflex = 0.25, elo = 0.24, phase = 0.26, scout = 0.28, thermal = 0.28},
    lmg = {reflex = 0.3, elo = 0.29, phase = 0.31, scout = 0.32, thermal = 0.32},
    smg = {reflex = 0.225, elo = 0.215, phase = 0.235, scout = 0.25, thermal = 0.245},
    -- reflexshotgun_camo, eloshtgn_camo, phaseshotgun_camo
    shotgun = {reflex = 0.2, elo = 0.19, phase = 0.21},
    pistol = {reflex = 0.12, elo = 0.11, phase = 0.13}
}
-- adsZoomFov: 50 on every rail optic record, 22 for the Scout's scope and 30 for the Thermal on every class
local OPTIC_ZOOM_FOV = {reflex = 50, elo = 50, phase = 50, scout = 22, thermal = 30}
-- a hybrid's alternate sight (the record's adsSettings): the Scout's canted dot, 53 on acogsmg_camo, 48 on acog_camo
-- and acoglmg_camo (and on the classes without a record of their own). The Thermal's red dot, which IW7 never used,
-- takes the Scout's (USER 2026-10-11). mg_base has one ADS time, the scope's.
local OPTIC_ALT_ZOOM_FOV = {scout = {default = 48, smg = 53}, thermal = {default = 48, smg = 53}}
-- IW7's cg_fov, which its ADS FOVs are relative to
local IW7_FOV = 65
-- adsViewBobMult: 0.25 on the shotgun records, 0.2 on the others
local OPTIC_VIEW_BOB, SHOTGUN_VIEW_BOB = 0.2, 0.25

local function setAdsTime(weapon, seconds)
    for _, name in ipairs({"Ads_In", "Ads_Out"}) do
        local entry = weapon.Animations[name]
        if entry and entry.Length then entry.Fps = 30 * entry.Length / seconds end
    end
end

-- The aimed gun FOV that Zoom.ViewModelFovMultiplier scales (mg_viewmodel's)
local function aimedViewModelFov(weapon)
    return weapon.AimViewModelFOV or weapon.HipViewModelFOV or weapons.GetStored("mwc_base").ViewModelFOV
end

-- An optic's stats (the attachment's IW7OpticKind: "reflex", "elo", "phase", "scout" or "thermal"): the record's ADS
-- time for the gun's class, its zoom (and a hybrid's alternate zoom), its view bob, and no breath hold (canHoldBreath
-- 0 on every one). IW7 has no gun FOV: the gun is drawn at the view's FOV, the zoom's, or cg_fov's for a dual FOV
-- scope (useDualFOV: the Thermal), whose zoom is only seen through it. IW7GunFov / IW7GunFovAlt keep those for the LUI
-- units, and a sight with IW7ScopeFraming draws the gun at them (the Scout's and Thermal's screens frame as in IW7).
-- On the EMC the optic's aimed fire clips play (SWEP.IW7Optic: mwc_emc's Fire_Ads_<Optic>).
function ApplyOpticStats(attachment, weapon)
    local kind = attachment.IW7OpticKind
    local own = weapon.IW7OpticAdsTime and weapon.IW7OpticAdsTime[kind]
    local class = OPTIC_ADS_TIME[weapon.GhostsAttachmentClass]
    local seconds = own or class and class[kind]
    if seconds then setAdsTime(weapon, seconds) end

    local zoom = weapon.Zoom
    local fov = OPTIC_ZOOM_FOV[kind]
    zoom.GhostsADSFOV = fov
    zoom.FovMultiplier = fov / IW7_FOV
    local alt = OPTIC_ALT_ZOOM_FOV[kind]
    if alt then zoom.GhostsADSFOVAlt = alt[weapon.GhostsAttachmentClass] or alt.default end
    local shotgunRecord = weapon.GhostsAttachmentClass == "shotgun" and OPTIC_ADS_TIME.shotgun[kind]
    zoom.AdsViewBobMult = shotgunRecord and SHOTGUN_VIEW_BOB or OPTIC_VIEW_BOB
    zoom.CanHoldBreath = false

    attachment.IW7GunFov = attachment.IW7DualFov and IW7_FOV or fov
    attachment.IW7GunFovAlt = alt and zoom.GhostsADSFOVAlt or nil
    if attachment.IW7ScopeFraming then
        local aimed = aimedViewModelFov(weapon)
        zoom.ViewModelFovMultiplier = attachment.IW7GunFov / aimed
        attachment.HybridViewModelFovMultiplier = alt and attachment.IW7GunFovAlt / aimed or nil
    end

    local clip = string.upper(string.sub(kind, 1, 1)) .. string.sub(kind, 2)
    if weapon.Animations["Fire_Ads_" .. clip] then weapon.IW7Optic = clip end
end

-- Hybrids. IW7's aimed toggle clips (vm_<gun>_acog_toggle_off_ads / _on_ads): 5 frames at 30 fps, the sound on the
-- first. The hip ones (33 frames) turn the gun aside to show the switch, a motion no host gun has, so the toggle keeps
-- the aimed timing and plays the hip sound when not aiming. A hybrid names them as its ReticleHybrid's OffAnimation
-- (into the alternate sight) and OnAnimation (back), and adds them with AddHybridToggles.
HYBRID_TOGGLE_OFF, HYBRID_TOGGLE_ON = "IW7_Hybrid_Toggle_Off", "IW7_Hybrid_Toggle_On"
local TOGGLE_LENGTH = 5 / 30
local TOGGLES = {
    [HYBRID_TOGGLE_OFF] = {Ads = Sound("mwc_iw7_attachment.acog_ads_toggle_off"),
        Hip = Sound("mwc_iw7_attachment.acog_hip_toggle_off")},
    [HYBRID_TOGGLE_ON] = {Ads = Sound("mwc_iw7_attachment.acog_ads_toggle_on"),
        Hip = Sound("mwc_iw7_attachment.acog_hip_toggle_on")}
}

local function toggleHold(idle, sounds)
    return {Base = idle, Fps = 30, Length = TOGGLE_LENGTH,
        Events = {{Time = 0, Callback = function(weapon)
            weapon:DoSound(weapon:HasFlag("Aiming") and sounds.Ads or sounds.Hip)
        end}}}
end

-- A hold for the gun's idle and one for each of its idle variants (the Evo's Idle_AR), which the gun's own
-- translation picks by the same suffix. A gun's own toggle clips stay.
function AddHybridToggles(weapon)
    local animations = weapon.Animations
    local suffixes = {""}
    for name in pairs(animations) do
        local suffix = string.match(name, "^Idle(_.+)$")
        if suffix then suffixes[#suffixes + 1] = suffix end
    end
    for name, sounds in pairs(TOGGLES) do
        for _, suffix in ipairs(suffixes) do
            if not animations[name .. suffix] then animations[name .. suffix] = toggleHold("Idle" .. suffix, sounds) end
        end
    end
end

-- IW7's flip for a hybrid's moving part: the Scout's j_front_sight keys from its toggle clips
-- (attachments/scout_front_sight.py: the same on every gun that has them), as offsets from the bone's bind pose, the
-- scope mode: {fraction of the clip, angles}. Into the alternate sight it flips up and bounces (toggle_off_ads); back
-- to the scope it holds, then folds down (toggle_on_ads).
local FLIP_UP = {
    {0, Angle(0.002, 0.264, 0.133)}, {0.4, Angle(-79.998, 0.247, 0.132)}, {0.6, Angle(-71.101, 0.255, 0.127)},
    {0.8, Angle(-65.767, 0.255, 0.135)}, {1, Angle(-79.995, 0.244, 0.13)}
}
local FLIP_DOWN = {
    {0, Angle(-80.002, -0.008, -0.005)}, {0.2, Angle(-79.997, -0.026, 0.009)}, {0.6, Angle(0, 0, 0.004)},
    {1, Angle(0, 0, 0)}
}
-- the front sight's flip, which scale 1 gives
local FLIP_DEGREES = 80

local flipAngle = Angle()

local function sampleFlip(keys, t, scale)
    for i = 2, #keys do
        local a, b = keys[i - 1], keys[i]
        if t <= b[1] or i == #keys then
            local k = math.Clamp((t - a[1]) / (b[1] - a[1]), 0, 1)
            flipAngle:SetUnpacked(Lerp(k, a[2].p, b[2].p) * scale, Lerp(k, a[2].y, b[2].y) * scale,
                Lerp(k, a[2].r, b[2].r) * scale)
            return flipAngle
        end
    end
end

-- The flip's angles now, for a part that flips the given degrees, following the aim mode task's clock
-- (GetAimModeDelta runs 0 to 1 over the toggle) and holding at either end. The angle is reused: set it at once.
function HybridFlip(weapon, degrees)
    local delta = math.Clamp(weapon:GetAimModeDelta(), 0, 1)
    local scale = (degrees or FLIP_DEGREES) / FLIP_DEGREES
    if weapon:GetAimMode() == 1 then return sampleFlip(FLIP_UP, delta, scale) end
    return sampleFlip(FLIP_DOWN, 1 - delta, scale)
end

-- Drawing an optic as IW7 does (mwc_iw7_lui has the rules): the glass for the moment, then the optic's LUI widgets
-- on its "reticle" attachment (tag_reticle_attach). The sight names them: IW7Lui = {Reticle = the ReticleDef's
-- widget, MaxScale = its maxReticleScale (1 to 2 otherwise), AltReticle = a hybrid's altReticles[0] widget, drawn on
-- ReticleHybrid.Attachment (tag_reticle_attach2) in place of the reticle while the alternate sight is up, Info = the
-- attachment's weapon info widget, InfoStencil = whether that one is masked too}. The reticles show only through IW7's
-- reticle window (Reticle.WindowModel, or ReticleHybrid.WindowModel for the alternate one), as does whatever the
-- sight's DrawThroughWindow(weapon) draws (screen-space, under the reticle). ReticleHybrid.LevelWithMain draws the
-- alternate reticle in the main one's orientation, for a dot on a part that flips (the Thermal's, whose tag tilts
-- with its hinge).
-- IW7's glass swap (0x140750380): the hip glass under half ADS, the aimed one from there (the models' "glass"
-- bodygroup)
local GLASS_SWAP = 0.5
local GLASS_HIP, GLASS_ADS = 0, 1
-- ReticleDef naturalDistance for all of them, and the info widgets' (ScopeReticleManager: 10, scale 1 to 2)
local NATURAL_DISTANCE = 10
local WINDOW_REF = 1
-- mwc_scopes switches a hybrid to its alternate sight past this aim mode fraction (IW7's switch, the engine's
-- primaryReticleVisible / altReticleVisible, comes within its 5-frame toggle)
local ALTERNATE = 0.3

function SetGlass(model, ads)
    local group = model.m_IW7GlassGroup
    if group == nil then
        group = model:FindBodygroupByName("glass")
        model.m_IW7GlassGroup = group
    end
    if group >= 0 then model:SetBodygroup(group, ads >= GLASS_SWAP and GLASS_ADS or GLASS_HIP) end
end

-- A sight's window model (path), made on first use and kept on the sight per path; OnRemove removes them. Unparented:
-- mg_viewmodel draws every child of the viewmodel's models, which showed a parented one as a white panel.
function GetWindow(sight, path)
    sight.m_ReticleWindows = sight.m_ReticleWindows or {}
    local window = sight.m_ReticleWindows[path]
    if IsValid(window) then return window end
    window = ClientsideModel(path, RENDERGROUP_OPAQUE)
    if not IsValid(window) then return end
    window:SetNoDraw(true)
    sight.m_ReticleWindows[path] = window
    return window
end

-- The window, placed on the optic's bone 0 for this draw
local function placedWindow(sight, model, path)
    if not path then return end
    local window = GetWindow(sight, path)
    local matrix = model:GetBoneMatrix(0)
    if not window or not matrix then return end
    window:SetPos(matrix:GetTranslation())
    window:SetAngles(matrix:GetAngles())
    return window
end

-- Only the stencil: the window is depth tested (the optic's own frame still covers its edges) but writes no depth,
-- and its material (black, additive) adds nothing to the picture
local function beginWindow(window)
    render.SetStencilWriteMask(0xFF)
    render.SetStencilTestMask(0xFF)
    render.SetStencilReferenceValue(MWC_STENCIL_REFVALUE + WINDOW_REF)
    render.SetStencilCompareFunction(STENCIL_ALWAYS)
    render.SetStencilPassOperation(STENCIL_REPLACE)
    render.SetStencilFailOperation(STENCIL_KEEP)
    render.SetStencilZFailOperation(STENCIL_KEEP)
    render.SetStencilEnable(true)
    render.OverrideDepthEnable(true, false)
    window:DrawModel()
    render.OverrideDepthEnable(false, false)
    render.SetStencilCompareFunction(STENCIL_EQUAL)
end

local function endWindow()
    render.SetStencilEnable(false)
    render.ClearStencil()
end

-- The widgets draw over the viewmodel without a depth test, as the viewmodel draws as a world entity and nearby walls
-- would cull them
local function drawWidget(inst, frame, ctx, now)
    mwc_iw7_lui.Update(inst, ctx, now)
    cam.IgnoreZ(true)
    mwc_iw7_lui.Draw(inst, frame, ctx)
    cam.IgnoreZ(false)
end

local function empActive()
    local viewer = GetViewEntity()
    return IsValid(viewer) and CurTime() < viewer:GetNWFloat("MW19_EMPEffect", CurTime())
end

-- The FOV IW7 draws the sight's LUI in, the gun's (ApplyOpticStats): a hybrid's blends to its alternate's
local function luiFov(sight, weapon)
    if not sight.IW7GunFov then return end
    if not sight.IW7GunFovAlt then return sight.IW7GunFov end
    return Lerp(weapon:GetAimModeDelta(), sight.IW7GunFov, sight.IW7GunFovAlt)
end

local function validAttachment(model, name)
    local att = mwc_utils.GetFastAttachment(model, name)
    if att and att.Pos ~= vector_origin then return att end
end

-- This frame's widget set and logic inputs
local function widgets(sight, weapon, now)
    local set = mwc_iw7_lui.Instances(sight, now)
    set.Ctx = set.Ctx or {}
    local ctx = set.Ctx
    ctx.Ads = weapon:GetAimDelta()
    ctx.InAds = weapon:HasFlag("Aiming")
    ctx.Spread = mwc_iw7_lui.Spread(weapon)
    ctx.Clip = weapon:Clip1()
    return set, ctx
end

local function zoomFraction(weapon)
    return weapon.GetZoomDelta and weapon:GetZoomDelta() or weapon:GetAimDelta()
end

local levelled = {}

function DrawOptic(sight, weapon)
    local model = sight.m_Model
    if not IsValid(model) then return end
    local ads = weapon:GetAimDelta()
    SetGlass(model, ads)
    model:SetupBones()
    local hybrid = sight.ReticleHybrid
    local alternate = hybrid ~= nil and weapon:GetAimModeDelta() > ALTERNATE
    local window = placedWindow(sight, model, alternate and hybrid.WindowModel or sight.Reticle.WindowModel)
    model:DrawModel()
    -- att_sight_reticle's rule: no reticle while EMP'd
    if empActive() then return end
    -- attachment data takes a frame to initialise after a sight swap
    local att = validAttachment(model, sight.Reticle.Attachment)
    if not att then return end

    local now = RealTime()
    local spec = sight.IW7Lui
    local set, ctx = widgets(sight, weapon, now)
    local zoom = zoomFraction(weapon)
    local fov = luiFov(sight, weapon)
    local eyePos, eyeAng = EyePos(), EyeAngles()

    -- the main reticle, or a hybrid's alternate one on its own tag
    local reticle, reticleAtt, axes, maxScale = set.Reticle, att, set.Axes, spec.MaxScale or 2
    if alternate then
        reticle, reticleAtt, axes, maxScale = set.AltReticle, validAttachment(model, hybrid.Attachment), set.AltAxes, 2
        if reticleAtt and hybrid.LevelWithMain then
            levelled.Pos, levelled.Ang = reticleAtt.Pos, att.Ang
            reticleAtt = levelled
        end
    end
    local reticleFrame, anchor
    if reticle and reticleAtt then
        reticleFrame, anchor = mwc_iw7_lui.Frame(reticleAtt.Pos, reticleAtt.Ang, axes, eyePos, eyeAng, ads, zoom, false,
            NATURAL_DISTANCE, 1, maxScale, fov)
    end
    -- the hidden one's logic runs on, as IW7's does (ScopeReticleManager only sets the reticles' alpha)
    local hidden = reticle == set.AltReticle and set.Reticle or set.AltReticle
    if hidden then mwc_iw7_lui.Update(hidden, ctx, now) end
    local infoFrame
    if set.Info then
        infoFrame = mwc_iw7_lui.Frame(att.Pos, att.Ang, set.Axes, eyePos, eyeAng, ads, zoom, true, NATURAL_DISTANCE, 1, 2,
            fov)
    end

    -- a Lua error mid-draw must not leave the stencil on
    ProtectedCall(function()
        if window then beginWindow(window) end
        -- what the optic shows only through its window (the Trojan's enemy outlines)
        if window and sight.DrawThroughWindow then sight:DrawThroughWindow(weapon) end
        if reticleFrame then drawWidget(reticle, reticleFrame, ctx, now) end
        if set.Info and spec.InfoStencil then drawWidget(set.Info, infoFrame, ctx, now) end
    end)
    if window then endWindow() end
    if set.Info and not spec.InfoStencil then
        ProtectedCall(function() drawWidget(set.Info, infoFrame, ctx, now) end)
    end

    -- the bullets follow the reticle through recoil (mwc_scopes' house rule)
    if anchor then mwc_scopes.TrackSightKick(sight, weapon, anchor) end
end

-- A scope's LUI reticle in att_optic's open lens (the Thermal's ReticleThermal), masked by the lens plug att_optic has
-- just placed: att_optic calls it as the sight's DoReticleStencil(plug, ...)
function DrawLensReticle(sight, weapon, plug)
    local model = sight.m_Model
    if not IsValid(model) or not IsValid(plug) or empActive() then return end
    local att = validAttachment(model, sight.Reticle.Attachment)
    if not att then return end
    local now = RealTime()
    local set, ctx = widgets(sight, weapon, now)
    if not set.Reticle then return end
    local frame, anchor = mwc_iw7_lui.Frame(att.Pos, att.Ang, set.Axes, EyePos(), EyeAngles(), ctx.Ads,
        zoomFraction(weapon), false, NATURAL_DISTANCE, 1, sight.IW7Lui.MaxScale or 2, luiFov(sight, weapon))
    ProtectedCall(function()
        beginWindow(plug)
        drawWidget(set.Reticle, frame, ctx, now)
    end)
    endWindow()
    if set.AltReticle then mwc_iw7_lui.Update(set.AltReticle, ctx, now) end
    mwc_scopes.TrackSightKick(sight, weapon, anchor)
end

-- Makes an attachment file one of the IW7 optics (set ATTACHMENT.Base first): its stats and its IW7 reticle
-- (DrawOptic). The EMC aims with IW7's clip for the optic (ADS motion set kind, or the sight's own
-- AdsMotion); other guns with their red dot clip.
function MakeOptic(attachment, kind)
    attachment.IW7OpticKind = kind
    attachment.AdsMotion = attachment.AdsMotion or kind
    attachment.AdsMotionFallback = "reflex"
    -- class-level: the mounts set the eye, never the auto-align
    attachment.AimPos = Vector()
    attachment.AimAng = Angle()
    attachment.Bodygroups = {}
    attachment.AttachmentBodygroups = {}

    local BaseClass = MWC_GetAttachmentBaseClass(attachment.Base)
    function attachment:Stats(weapon)
        BaseClass.Stats(self, weapon)
        ApplyOpticStats(self, weapon)
    end
    -- a hybrid's toggle holds
    if attachment.ReticleHybrid then
        function attachment:PostProcess(weapon)
            BaseClass.PostProcess(self, weapon)
            AddHybridToggles(weapon)
        end
    end
    function attachment:Render(weapon)
        DrawOptic(self, weapon)
    end
    function attachment:OnRemove(weapon)
        for _, window in pairs(self.m_ReticleWindows or {}) do
            if IsValid(window) then window:Remove() end
        end
        BaseClass.OnRemove(self, weapon)
    end
end
