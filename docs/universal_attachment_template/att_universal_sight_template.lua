-- Universal 1x Sight / Red Dot Attachment Template (MWC Base)
-- Place in: lua/weapons/mwc_base/modules/attachmentss/<your_pack>/att_<your_name>.lua
--
-- Works automatically with SWEP.UniversalSightMounts (see mwc_sight_mounts.lua):
-- When a gun defines SWEP.UniversalSightMounts["att_<your_name>"], MW Base applies
-- its Bone, Position, Angles, Bodygroups, AimPos, AimAng, and ReticleLocal/ReticleOffset
-- automatically when the attachment is created.

require("mwc_scopes")

ATTACHMENT.Base = "att_sight_1x" -- use "att_sight_3x" or "att_optic" for magnified optics
ATTACHMENT.Name = "My Universal Red Dot"
ATTACHMENT.Description = "A universal reflex sight that mounts to any rail-equipped MWC weapon."
ATTACHMENT.Model = Model("models/weapons/mwc/c_iw5_rds.mdl") -- replace with your sight VM
ATTACHMENT.WorldModel = Model("models/weapons/mwc/w_iw5_rds.mdl") -- optional WM for bonemerged hosts
ATTACHMENT.Icon = Material("mg/genericattachment")

-- Fallback AimPos / AimAng if the host weapon bonemerges onto a shared tag without
-- overriding AimPos in SWEP.UniversalSightMounts.
ATTACHMENT.AimPos = Vector(0, -2.5, -0.9)
ATTACHMENT.AimAng = Angle(0, 0, 0)

-- Collimated reticle config (projected Distance units out from MountBone + LocalOffset).
-- When mounted via SWEP.UniversalSightMounts with ReticleOffset or ReticleLocal,
-- mwc_sight_mounts.Apply() updates MountBone and LocalOffset automatically.
ATTACHMENT.Reticle = {
    Material = Material("models/mwc/ghosts_shared/reflex_reticle"),
    Size = 64,
    Distance = 100,
    Color = Color(255, 255, 255, 255),
    Attachment = "reticle",
    MountBone = "tag_red_dot",
    LocalOffset = Vector(0.75, 0, 1.05)
}

ATTACHMENT.Bodygroups = {}
ATTACHMENT.AttachmentBodygroups = {}

local BaseClass = MWC_GetAttachmentBaseClass(ATTACHMENT.Base)

function ATTACHMENT:Stats(weapon)
    BaseClass.Stats(self, weapon)

    -- Optional minor ADS handling adjustment
    if weapon.Zoom then
        weapon.Zoom.FovMultiplier = 0.85
    end
end

-- Bonemerged hosts (VElement == nil) can swap to the matching WorldModel if provided.
function ATTACHMENT:PostInitModels(weapon)
    BaseClass.PostInitModels(self, weapon)

    if CLIENT and self.VElement == nil and IsValid(self.m_TpModel) and self.WorldModel ~= nil then
        self.m_TpModel:SetModel(self.WorldModel)
    end
end

-- Draws the collimated reticle dot anchored to the viewmodel's mount bone.
function ATTACHMENT:Render(weapon)
    local ret = self.Reticle
    local vm = weapon:GetViewModel()
    local bone = IsValid(vm) and vm:LookupBone(ret.MountBone)
    local frame = bone and vm:GetBoneMatrix(bone)
    local origin = frame and LocalToWorld(ret.LocalOffset, angle_zero, frame:GetTranslation(), frame:GetAngles())
    mwc_scopes.DrawCollimatedDot(self, weapon, origin, frame)
end
