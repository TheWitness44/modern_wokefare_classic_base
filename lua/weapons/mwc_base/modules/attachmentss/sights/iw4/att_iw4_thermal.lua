-- MW2's thermal scope (masada_thermal_mp), cut from MW2's ACR (Saluki: viewmodel / weapon_magpul_masada_dust, the
-- meshes on tag_thermal_scope; CoDTools/mwc_mw2_batch_20261009), through the shared 3x+ optic pipeline with the pack's
-- white-hot CoD thermal (mwc_thermal). It bonemerges onto the ACR's tag_thermal_scope; every other gun with a CQ-T
-- mount gets it derived from that mount like the Ghosts optics (mwc_ghosts_attachments' OPTICS), seated as MW2 seats
-- it on the ACR's rail. Mounts: SWEP.UniversalSightMounts.att_iw4_thermal = {Bone, Position, Angles, Bodygroups,
-- AimPos, AimAng, WorldPosition}; one without a Position bonemerges and only sets the eye. The lens plug
-- (c_iw4_thermal_hide) is a disc over the scope's display, and the reticle hangs off the model's "reticle" attachment
-- at its centre.
ATTACHMENT.Base = "att_optic"
-- masada_thermal_mp's 15-degree zoom: the pack's nominal power for it
ATTACHMENT.Magnification = 6
ATTACHMENT.Name = "Thermal Scope (MW2)"
ATTACHMENT.Description = "A thermal scope that shows heat signatures in white."
ATTACHMENT.Model = Model("models/weapons/mwc/c_iw4_thermal.mdl")
ATTACHMENT.WorldModel = Model("models/weapons/mwc/w_iw4_thermal.mdl")
ATTACHMENT.Icon = Material("mwc/icons/mw2_shared/weapon_attachment_thermal.png")
ATTACHMENT.Bodygroups = {}
ATTACHMENT.AttachmentBodygroups = {}
-- the mounts set the eye: 4 units behind the display, like the pack's other scopes (MW2 shows its overlay instead)
ATTACHMENT.AimPos = Vector(0, 0, 0)
ATTACHMENT.AimAng = Angle(0, 0, 0)

-- adsZoomFov 15, thermalScope 1
ATTACHMENT.Optic = {
    HideModel = Model("models/weapons/mwc/c_iw4_thermal_hide.mdl"),
    LensHideMaterial = Material("models/mwc/iw4_thermal/lens_rt"),
    -- the model has none; att_optic skips it
    LensBodygroup = "lens",
    FOV = 15,
    Thermal = true,
    ThermalStyle = "classic",
    HideWeapon = false
}

-- MW2's overlay (adsOverlayShader scope_overlay_m14_night), premultiplied as MW2 draws it: its alpha darkens, then its
-- red reticle, MILS marks and honeycomb add. A clear circle 0.76 of the texture's half-width, fitted to the display
-- (radius 0.439) at the 4-unit eye relief, a little under so its rim shows: 200 * r * (d + 100) / (0.76 * d) * 0.95.
local OVERLAY_DARK = Material("models/mwc/iw4_thermal/overlay_dark")
ATTACHMENT.Reticle = {
    Material = OVERLAY_DARK,
    Layers = {
        {Material = OVERLAY_DARK, Color = Color(255, 255, 255, 255)},
        {Material = Material("models/mwc/iw4_thermal/overlay_glow"), Color = Color(255, 255, 255, 255)}
    },
    Size = 2850,
    Surround = Color(0, 0, 0, 255),
    Color = Color(255, 255, 255, 255),
    Attachment = "reticle"
}

-- the 2D overlay (mwc_scopes, the client's mgbase_cl_scope_2d): MW2's own over a thermal screen, 480 x 480 of its
-- 640 x 480 screen (thermal_mp's overlayWidth / Height), its two layers as above
ATTACHMENT.Overlay2D = {Width = 480, Height = 480, Layers = {{Material = "models/mwc/iw4_thermal/overlay_dark"},
    {Material = "models/mwc/iw4_thermal/overlay_glow", Additive = true}}}

local BaseClass = MWC_GetAttachmentBaseClass(ATTACHMENT.Base)

-- MW2 has separate view and world models, where mg_base reuses Model in third person. The world one only fits
-- bonemerged on an MW2 world model; mounted hosts keep the view model their mount was measured on.
function ATTACHMENT:PostInitModels(weapon)
    BaseClass.PostInitModels(self, weapon)
    if CLIENT and self.VElement == nil and IsValid(self.m_TpModel) and self.WorldModel ~= nil then
        self.m_TpModel:SetModel(self.WorldModel)
    end
end

-- MW2's zoom as an absolute FOV, as the pack's other scopes take theirs, and masada_thermal_mp's 400 ms raise against
-- the ACR's 250 (scaled from whichever gun it's on); ViewModelFovMultiplier sets how close the display sits at full
-- ADS (the pack's scope recipe)
function ATTACHMENT:Stats(weapon)
    BaseClass.Stats(self, weapon)
    weapon.Animations.Ads_In.Fps = weapon.Animations.Ads_In.Fps * 0.25 / 0.4
    weapon.Animations.Ads_Out.Fps = weapon.Animations.Ads_Out.Fps * 0.25 / 0.4
    weapon.Zoom.ViewModelFovMultiplier = weapon.Zoom.ViewModelFovMultiplier * 0.5
    weapon.Zoom.GhostsADSFOV = self.Optic.FOV
    weapon.Zoom.FovMultiplier = self.Optic.FOV / 65
    -- the idle of MW2's thermal variants (masada_thermal_mp, every rifle's): aimed 40 at speed 1.5, and no
    -- crouched or prone factor (mwc_breath)
    if weapon.IWIdle then
        weapon.IWIdle.Ads.Amount, weapon.IWIdle.Ads.Speed = 40, 1.5
        weapon.IWIdle.CrouchFactor, weapon.IWIdle.ProneFactor = 1, 1
    end
    weapon.Zoom.CanHoldBreath = true
end
