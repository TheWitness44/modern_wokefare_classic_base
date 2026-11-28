-- MW2's sniper scopes: a sniper's own scope (MW2 builds it into the gun; CoDTools/mwc_mw2_batch_20261009
-- build_gun_scopes.py cuts it out as c_<gun>_scope, its lens plug c_<gun>_scope_hide and world w_<gun>_scope), through
-- the shared 3x+ optic pipeline as the M200's (att_iw4_m200_scope). The gun names its own in SWEP.IW4Scope = {Model,
-- WorldModel, HideModel, LensMaterial, FOV (its adsZoomFov), Size (the overlay fitted to its eyepiece), AimPos, Icon}:
-- the model bonemerges onto the gun's scope tag, the reticle hangs off its "reticle" attachment at the eyepiece, and the
-- eye sits 4 units behind it like the pack's other scopes (MW2 brings it to the eyepiece and shows its overlay instead
-- of the lens).
ATTACHMENT.Base = "att_optic"
-- MW2's 15-degree sniper zoom, as the M200's scope: its nominal power and Variable Zoom Lens stages too
ATTACHMENT.Magnification = 6
ATTACHMENT.GhostsVariableZoomFOVs = {25, 15, 8}
ATTACHMENT.Name = "Sniper Scope"
ATTACHMENT.Description = "The rifle's own high-magnification scope."
-- the M200's scope until Init swaps in the gun's own (an unknown host keeps a working model)
ATTACHMENT.Model = Model("models/weapons/mwc/c_m200_scope.mdl")
ATTACHMENT.WorldModel = Model("models/weapons/mwc/w_m200_scope.mdl")
ATTACHMENT.Icon = Material("mwc/icons/mw2_m200/weapon")
ATTACHMENT.Bodygroups = {}
ATTACHMENT.AttachmentBodygroups = {}
ATTACHMENT.AimPos = Vector(0, 0, 0)
ATTACHMENT.AimAng = Angle(0, 0, 0)

ATTACHMENT.Optic = {
    HideModel = Model("models/weapons/mwc/c_m200_scope_hide.mdl"),
    LensHideMaterial = Material("models/mwc/m200_scope/lens_rt"),
    -- the model has none; att_optic skips it
    LensBodygroup = "lens",
    FOV = 15,
    Thermal = false,
    HideWeapon = false
}

-- MW2's overlay (every sniper's adsOverlayShader, scope_overlay_m40a3): a clear circle 0.78 of the texture's
-- half-width, black beyond; the gun's Size fits it to its eyepiece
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

function ATTACHMENT:Init(weapon)
    local scope = weapon.IW4Scope
    if scope then
        self.Model = scope.Model
        self.WorldModel = scope.WorldModel
        self.Icon = scope.Icon or self.Icon
        self.AimPos = Vector(scope.AimPos)
        self.Optic = table.Copy(self.Optic)
        self.Optic.HideModel = scope.HideModel
        self.Optic.LensHideMaterial = scope.LensMaterial
        self.Optic.FOV = scope.FOV
        self.Reticle = table.Copy(self.Reticle)
        self.Reticle.Size = scope.Size
    end
    BaseClass.Init(self, weapon)
end

-- MW2 has separate view and world scopes, where mg_base reuses Model in third person: the world one bonemerges onto
-- the gun's world model
function ATTACHMENT:PostInitModels(weapon)
    BaseClass.PostInitModels(self, weapon)
    if CLIENT and IsValid(self.m_TpModel) and self.WorldModel ~= nil then
        self.m_TpModel:SetModel(self.WorldModel)
    end
end

-- MW2's zoom as an absolute FOV, as the pack's other scopes take theirs; ViewModelFovMultiplier sets how close the
-- eyepiece sits at full ADS (the pack's scope recipe). The rifle's own idle and kick numbers stay (they're its
-- weapon file's, which are the scoped rifle's).
function ATTACHMENT:Stats(weapon)
    BaseClass.Stats(self, weapon)
    weapon.Animations.Ads_In.Fps = weapon.Animations.Ads_In.Fps * 0.9
    weapon.Animations.Ads_Out.Fps = weapon.Animations.Ads_Out.Fps * 0.9
    weapon.Zoom.ViewModelFovMultiplier = weapon.Zoom.ViewModelFovMultiplier * 0.5
    weapon.Zoom.GhostsADSFOV = self.Optic.FOV
    weapon.Zoom.FovMultiplier = self.Optic.FOV / 65
    weapon.Zoom.CanHoldBreath = true
end

function ATTACHMENT:PostProcess(weapon)
    BaseClass.PostProcess(self, weapon)
    -- a sniper scope's steadier aimed camera shake
    if weapon.Recoil.AdsShakeMultiplier then
        weapon.Recoil.AdsShakeMultiplier = weapon.Recoil.AdsShakeMultiplier * 0.25
    end
end
