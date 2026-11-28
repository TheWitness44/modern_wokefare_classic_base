-- MW2's ACOG scope (masada_acog_mp), cut from MW2's ACR (Saluki: viewmodel / weapon_magpul_masada_dust, the meshes on
-- tag_acog_2; CoDTools/mwc_mw2_attachments_20261014). MW2 draws its reticle on the model, not collimated (its reticle
-- materials have no detailScale): the etched base (the tube's vignette, crosshair and drop marks) and the lit chevron
-- sit at tag_reticle_acog, and the view and the gun zoom to 30 together. It bonemerges onto the ACR's tag_acog_2; the
-- M200 mounts it where MW2's CheyTac carries it, and every other gun with a CQ-T mount derives it like the Ghosts
-- optics (mwc_ghosts_attachments' OPTICS), the eye where MW2 puts it.
require("mwc_iw4_attachments")
require("mwc_scopes")
ATTACHMENT.Base = "att_sight"
ATTACHMENT.Name = "ACOG Scope (MW2)"
ATTACHMENT.Description = "Enhanced zoom ACOG scope."
ATTACHMENT.Model = Model("models/weapons/mwc/c_iw4_acog.mdl")
ATTACHMENT.WorldModel = Model("models/weapons/mwc/w_iw4_acog.mdl")
ATTACHMENT.Icon = Material("mwc/icons/mw2_shared/weapon_attachment_acog.png")
-- the mounts set the eye
ATTACHMENT.AimPos = Vector(0, 0, 0)
ATTACHMENT.AimAng = Angle(0, 0, 0)
-- the gun's own ACOG raise (the ACR's viewmodel_masada_ads_acog_up)
ATTACHMENT.AdsMotion = "acog"
-- the model draws the reticle; this marks it as the gun's sight, and the bullets follow its "reticle" attachment
ATTACHMENT.Reticle = {Attachment = "reticle"}
mwc_iw4_attachments.MakeOptic(ATTACHMENT, "acog")

local BaseClass = MWC_GetAttachmentBaseClass(ATTACHMENT.Base)

-- tag_reticle_acog in tag_acog_2's frame
local RETICLE_OFFSET = Vector(-0.160579, 0, 1.273945)
local MOUNT_BONE = "tag_acog_2"

-- MW2's ACOG on a gun with a sight of its own (the L86's SUSAT: MW2 shows that sight for this attachment): the gun's
-- SWEP.IW4OwnOptics.att_iw4_acog = {Model, WorldModel, MountBone, LocalOffset} puts its model (bonemerged onto its own
-- tag) in place of this one's, its reticle at LocalOffset on that tag
function ATTACHMENT:Init(weapon)
    local own = weapon.IW4OwnOptics and weapon.IW4OwnOptics[self.ClassName]
    if own then
        self.Model = own.Model
        self.WorldModel = own.WorldModel
        self.IW4MountBone = own.MountBone
        self.IW4ReticleOffset = Vector(own.LocalOffset)
    end
    BaseClass.Init(self, weapon)
end

-- Bonemerged, the reticle comes off the viewmodel's own tag_acog_2: a bonemerged sight's bone matrices are unreliable
-- (mwc_utils' fast attachment couldn't invert its root and its timer failed, USER 2026-10-14); mounted, off the sight's
-- own "reticle" attachment.
local function reticlePoint(sight, weapon, model)
    if sight.VElement == nil then
        local vm = weapon:GetViewModel()
        local bone = IsValid(vm) and vm:LookupBone(sight.IW4MountBone or MOUNT_BONE)
        local frame = bone and vm:GetBoneMatrix(bone)
        return frame and LocalToWorld(sight.IW4ReticleOffset or RETICLE_OFFSET, angle_zero, frame:GetTranslation(),
            frame:GetAngles())
    end
    local id = model:LookupAttachment(sight.Reticle.Attachment)
    local att = id and id > 0 and model:GetAttachment(id)
    return att and att.Pos
end

-- The bullets land where the reticle points through the gun's kick, as with the pack's other sights
function ATTACHMENT:Render(weapon, model)
    BaseClass.Render(self, weapon)
    if not IsValid(model) or model ~= self.m_Model then return end
    local point = reticlePoint(self, weapon, model)
    if point then mwc_scopes.TrackSightKick(self, weapon, point) end
end
