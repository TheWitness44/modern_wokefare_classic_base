-- MW2's holographic sight (masada_eotech_mp), cut from MW2's ACR (the meshes on tag_eotech; CoDTools/
-- mwc_mw2_attachments_20261014). Its reticle is MW2's reflexsight (mtl_weapon_red_dot3: weapon_red_dot_eotech_2 at
-- detailScale 40), which samples the image by the view direction: it sits at infinity down the sight's axis, the whole
-- 32x32 image 2 asin(0.5 / 40) = 1.43 degrees across, so it's drawn collimated like the MW2 red dot. MW2 keeps the
-- gun's own zoom with it. It bonemerges onto the ACR's tag_eotech; every other gun with a CQ-T mount derives it like
-- the Ghosts optics (mwc_ghosts_attachments' OPTICS), the eye where MW2 puts it.
require("mwc_iw4_attachments")
require("mwc_scopes")
ATTACHMENT.Base = "att_sight_reticle"
ATTACHMENT.Name = "Holographic Sight (MW2)"
ATTACHMENT.Description = "Precision holographic sight."
ATTACHMENT.Model = Model("models/weapons/mwc/c_iw4_eotech.mdl")
ATTACHMENT.WorldModel = Model("models/weapons/mwc/w_iw4_eotech.mdl")
ATTACHMENT.Icon = Material("mwc/icons/mw2_shared/weapon_attachment_eotech.png")
-- the mounts set the eye
ATTACHMENT.AimPos = Vector(0, 0, 0)
ATTACHMENT.AimAng = Angle(0, 0, 0)
-- the gun's own holographic sight raise (the ACR's viewmodel_masada_ads_eotech_up)
ATTACHMENT.AdsMotion = "eotech"
ATTACHMENT.Reticle = {
    Material = Material("models/mwc/iw4_eotech/reticle", "noclamp nocull smooth"),
    -- mwc_scopes draws the quad 2 * Size / 1000 radians across: MW2's 1.43 degrees
    Size = 12.5,
    Distance = 100,
    Color = Color(255, 255, 255, 255),
    Attachment = "reticle",
    -- bonemerged, the dot comes off the gun's own tag_eotech: tag_eotech_reticle in its frame
    MountBone = "tag_eotech",
    LocalOffset = Vector(-0.594166, 0, 1.434906)
}
mwc_iw4_attachments.MakeOptic(ATTACHMENT, "eotech")

-- Bonemerged, the dot reads the viewmodel's own tag (bone matrices on a bonemerged sight are unreliable); mounted, the
-- sight model's "reticle" attachment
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
