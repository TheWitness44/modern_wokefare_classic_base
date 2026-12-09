-- MW3's red dot sight, built from MW3's own models (Saluki: viewmodel_reflex_iw5 and weapon_reflex_iw5;
-- CoDTools/mwc_mw3_mk14_20261009). MW3 models bonemerge onto the gun through their shared tag (tag_red_dot), which is
-- mg_base's default for an attachment without a VElement.
ATTACHMENT.Base = "att_sight_reticle"
ATTACHMENT.Name = "Red Dot Sight (MW3)"
ATTACHMENT.Description = "Replaces iron sights with a precision red dot sight."
ATTACHMENT.Model = Model("models/weapons/mwc/c_iw5_rds.mdl")
ATTACHMENT.WorldModel = Model("models/weapons/mwc/w_iw5_rds.mdl")
ATTACHMENT.Icon = Material("mwc/icons/mw3_shared/weapon_attachment_reflex_iw5.png")

-- MW3's own eye position on the MK14: the end of viewmodel_m14ebr_reflex_ads_up less the iron sight's (ads_motion.lua).
-- Being class-level, it also skips the auto-align (MW3 models have no "align" attachment).
ATTACHMENT.AimPos = Vector(-0.005, -2.6722, -0.8953)
ATTACHMENT.AimAng = Angle(0, 0, 0)

-- Ghosts' crisp dot (USER: MW3's own soft glow read as blurry), drawn collimated: projected Distance units out from
-- the reticle tag (tag_reticle_attach, where MW3 hangs its reticle model). Ghosts' reticle quad is the same 3.48 as
-- MW3's, which sits 8.31 from the eye on the MK14, so it covers 2 * Size / 1000 radians: Ghosts' dot at its own
-- size (the Ghosts reflex draws it at 36). The dot is anchored on the viewmodel's mount bone plus the reticle tag's
-- offset in it, as bone matrices on a bonemerged sight are unreliable.
ATTACHMENT.Reticle = {
    Material = Material("models/mwc/ghosts_shared/reflex_reticle"),
    Size = 78.5,
    -- mg_base's projection distance; 1000 risks the viewmodel pass's far plane
    Distance = 100,
    Color = Color(255, 255, 255, 255),
    Attachment = "reticle",
    MountBone = "tag_red_dot",
    LocalOffset = Vector(0.7613, -0.0001, 1.0757)
}

-- MW3 shows the rail mount under it (the MK14's "sight" bodygroup)
ATTACHMENT.Bodygroups = {sight = 1}
ATTACHMENT.AttachmentBodygroups = {}

-- Guns without tag_red_dot host it with a SWEP.UniversalSightMounts row (mwc_sight_mounts), its ReticleLocal or
-- ReticleOffset placing the dot. Bonemerged hosts get the matching world model; rail mounts keep the one their fit was
-- measured on.
function ATTACHMENT:PostInitModels(weapon)
    if CLIENT and self.VElement == nil and IsValid(self.m_TpModel) and self.WorldModel ~= nil then
        self.m_TpModel:SetModel(self.WorldModel)
    end
end

function ATTACHMENT:Render(weapon)
    local ret = self.Reticle
    local vm = weapon:GetViewModel()
    local bone = self.VElement == nil and IsValid(vm) and vm:LookupBone(ret.MountBone)
    if not bone then
        mwc_scopes.DrawAttachmentDot(self, weapon)
        return
    end
    local frame = vm:GetBoneMatrix(bone)
    local origin = frame and LocalToWorld(ret.LocalOffset, angle_zero, frame:GetTranslation(), frame:GetAngles())
    mwc_scopes.DrawCollimatedDot(self, weapon, origin, frame)
end
