-- MW2's CheyTac scope, built from MW2's own models (Saluki: viewmodel_cheytac's and weapon_cheytac's meshes on
-- tag_cheytac_scope; CoDTools/mwc_mw2_batch_20261009), through the shared 3x+ optic pipeline. It bonemerges onto the
-- M200's tag_cheytac_scope; other hosts use SWEP.UniversalSightMounts.att_iw4_m200_scope = {Bone, Position, Angles,
-- Bodygroups, AimPos, AimAng} (the root is MW2's tag frame: x forward, z up). The lens plug (c_m200_scope_hide) is a
-- disc over the eyepiece glass in the root's frame, and the reticle hangs off the model's "reticle" attachment at the
-- eyepiece centre.
ATTACHMENT.Base = "att_optic"
-- MW2's 15-degree sniper zoom, as the Ghosts L115 scope: its nominal power and Variable Zoom Lens stages too
ATTACHMENT.Magnification = 6
ATTACHMENT.GhostsVariableZoomFOVs = {25, 15, 8}
ATTACHMENT.Name = "CheyTac M200 Scope"
ATTACHMENT.Description = "A high-magnification sniper scope for precision at long range."
ATTACHMENT.Model = Model("models/weapons/mwc/c_m200_scope.mdl")
ATTACHMENT.WorldModel = Model("models/weapons/mwc/w_m200_scope.mdl")
-- MW2 has no attachment icon for the CheyTac's own scope, so it shows the CheyTac (as the L115 scope shows the L115)
ATTACHMENT.Icon = Material("mwc/icons/mw2_m200/weapon")
-- the M200's viewmodel has a bare rail: nothing to hide
ATTACHMENT.Bodygroups = {}
ATTACHMENT.AttachmentBodygroups = {}

-- The eye on the M200: the CheyTac's own aim (the end of viewmodel_cheytac_ads_up), centred on the eyepiece and 4 units
-- behind it like the pack's other scopes (MW2 brings it to 2.4 and shows its overlay instead of the lens). Being
-- class-level, it also skips the auto-align.
ATTACHMENT.AimPos = Vector(0.0112, 1.6143, 0.162)
ATTACHMENT.AimAng = Angle(0, 0, 0)

-- cheytac_mp's adsZoomFov 15
ATTACHMENT.Optic = {
    HideModel = Model("models/weapons/mwc/c_m200_scope_hide.mdl"),
    LensHideMaterial = Material("models/mwc/m200_scope/lens_rt"),
    -- the model has none; att_optic skips it
    LensBodygroup = "lens",
    FOV = 15,
    Thermal = false,
    HideWeapon = false
}

-- MW2's overlay (cheytac_mp's adsOverlayShader, scope_overlay_m40a3): a clear circle 0.78 of the texture's half-width,
-- black beyond. Size fits the circle to the eyepiece (0.851 across the glass's radius) at the 4-unit eye relief, a
-- little under so MW2's black vignette shows inside the lens: 200 * r * (d + 100) / (0.78 * d) * 0.95. Surround
-- carries the black past the texture's edge.
ATTACHMENT.Reticle = {
    Material = Material("models/mwc/m200_scope/overlay"),
    Size = 5390,
    Surround = Color(0, 0, 0, 255),
    Color = Color(255, 255, 255, 255),
    Attachment = "reticle"
}

-- the 2D overlay (mwc_scopes, the client's mgbase_cl_scope_2d): MW2's own, 480 x 480 of its 640 x 480 screen (every
-- sniper's overlayWidth / Height)
ATTACHMENT.Overlay2D = {Width = 480, Height = 480, Layers = {{Material = "models/mwc/m200_scope/overlay"}}}

local BaseClass = MWC_GetAttachmentBaseClass(ATTACHMENT.Base)

-- MW2 has separate view and world scopes, where mg_base reuses Model in third person. The world one only fits
-- bonemerged on the M200's world model; VElement hosts keep the view model their mount was measured on.
function ATTACHMENT:PostInitModels(weapon)
    BaseClass.PostInitModels(self, weapon)
    if CLIENT and self.VElement == nil and IsValid(self.m_TpModel) and self.WorldModel ~= nil then
        self.m_TpModel:SetModel(self.WorldModel)
    end
end

-- MW2's zoom as an absolute FOV, as the pack's other scopes take theirs; ViewModelFovMultiplier sets how close the
-- eyepiece sits at full ADS (the pack's scope recipe)
function ATTACHMENT:Stats(weapon)
    BaseClass.Stats(self, weapon)
    weapon.Animations.Ads_In.Fps = weapon.Animations.Ads_In.Fps * 0.9
    weapon.Animations.Ads_Out.Fps = weapon.Animations.Ads_Out.Fps * 0.9
    weapon.Zoom.ViewModelFovMultiplier = weapon.Zoom.ViewModelFovMultiplier * 0.5
    weapon.Zoom.GhostsADSFOV = self.Optic.FOV
    weapon.Zoom.FovMultiplier = self.Optic.FOV / 65
    -- cheytac_mp's idle: aimed 60 at speed 1.5, and no crouched or prone factor (mwc_breath)
    if weapon.IWIdle then
        weapon.IWIdle.Ads.Amount, weapon.IWIdle.Ads.Speed = 60, 1.5
        weapon.IWIdle.CrouchFactor, weapon.IWIdle.ProneFactor = 1, 1
    end
    weapon.Zoom.CanHoldBreath = true
end

function ATTACHMENT:PostProcess(weapon)
    BaseClass.PostProcess(self, weapon)
    -- a sniper scope's steadier aimed camera shake
    if weapon.Recoil.AdsShakeMultiplier then
        weapon.Recoil.AdsShakeMultiplier = weapon.Recoil.AdsShakeMultiplier * 0.25
    end
end
