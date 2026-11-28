-- MW2's M21 EBR scope (m21_mp), standalone so any sniper can mount it via UniversalSightMounts.
-- Bonemerges onto the M21 EBR's tag_m14ebr_scope; other hosts place it via VElement.
ATTACHMENT.Base = "att_optic"
ATTACHMENT.Magnification = 6
ATTACHMENT.GhostsVariableZoomFOVs = {25, 15, 8}
ATTACHMENT.Name = "M21 EBR Scope"
ATTACHMENT.Description = "A high-magnification sniper scope for precision at long range."
ATTACHMENT.Model = Model("models/weapons/mwc/c_m21ebr_scope.mdl")
ATTACHMENT.WorldModel = Model("models/weapons/mwc/w_m21ebr_scope.mdl")
ATTACHMENT.Icon = Material("mwc/icons/mw2_m21ebr/weapon")
ATTACHMENT.Bodygroups = {}
ATTACHMENT.AttachmentBodygroups = {}
ATTACHMENT.AimPos = Vector(0.00423, 1.50538, 0.02043)
ATTACHMENT.AimAng = Angle(0, 0, 0)

ATTACHMENT.Optic = {
    HideModel = Model("models/weapons/mwc/c_m21ebr_scope_hide.mdl"),
    LensHideMaterial = Material("models/mwc/m21ebr/lens_rt"),
    LensBodygroup = "lens",
    FOV = 15,
    Thermal = false,
    HideWeapon = false
}

ATTACHMENT.Reticle = {
    Material = Material("models/mwc/m200_scope/overlay"),
    Size = 5305.8,
    Surround = Color(0, 0, 0, 255),
    Color = Color(255, 255, 255, 255),
    Attachment = "reticle"
}

ATTACHMENT.Overlay2D = {Width = 480, Height = 480, Layers = {{Material = "models/mwc/m200_scope/overlay"}}}

local BaseClass = MWC_GetAttachmentBaseClass(ATTACHMENT.Base)

function ATTACHMENT:PostInitModels(weapon)
    BaseClass.PostInitModels(self, weapon)
    if CLIENT and self.VElement == nil and IsValid(self.m_TpModel) and self.WorldModel ~= nil then
        self.m_TpModel:SetModel(self.WorldModel)
    end
end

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
    if weapon.Recoil.AdsShakeMultiplier then
        weapon.Recoil.AdsShakeMultiplier = weapon.Recoil.AdsShakeMultiplier * 0.25
    end
end
