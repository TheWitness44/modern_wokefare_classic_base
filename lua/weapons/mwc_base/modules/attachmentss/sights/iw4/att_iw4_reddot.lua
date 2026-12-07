-- MW2's red dot sight, built from MW2's own models (Saluki: MW2 bakes its attachments into each gun, so it's the
-- ACR's tag_red_dot meshes, viewmodel / weapon_magpul_masada_dust; CoDTools/mwc_mw2_batch_20261009). MW2 and MW3 hang
-- their sights off the same tag_red_dot bone, so it fits the MW3 guns too, and everything but the assets comes from
-- the MW3 red dot (bone-anchored reticle, sight axis, world model swap, the rail mount bodygroup).
ATTACHMENT.Base = "att_iw5_reddot"
ATTACHMENT.Name = "Red Dot Sight (MW2)"
ATTACHMENT.Description = "A classic MW2 red dot sight for a clear aiming picture."
ATTACHMENT.Model = Model("models/weapons/mwc/c_iw4_rds.mdl")
ATTACHMENT.WorldModel = Model("models/weapons/mwc/w_iw4_rds.mdl")
ATTACHMENT.Icon = Material("mwc/icons/mw2_shared/weapon_attachment_reflex.png")

-- the MW3 dot's AimPos: IW reused the reticle height above the mount between games (it's only 0.58 units further
-- forward, which doesn't move the eye line)
ATTACHMENT.AimPos = Vector(-0.005, -2.6722, -0.8953)
ATTACHMENT.AimAng = Angle(0, 0, 0)

-- MW2's own dot (weapon_red_dot_reflex_2) at the size it has always had in the pack
ATTACHMENT.Reticle = {
    Material = Material("models/mwc/iw4_reflex/dot", "noclamp nocull smooth"),
    Size = 18,
    Distance = 100,
    Color = Color(255, 255, 255, 255),
    Attachment = "reticle",
    MountBone = "tag_red_dot",
    -- tag_reticle_red_dot in tag_red_dot's frame (the model's "reticle" attachment)
    LocalOffset = Vector(1.3433, 0, 1.0757)
}

local BaseClass = MWC_GetAttachmentBaseClass(ATTACHMENT.Base)

function ATTACHMENT:Stats(weapon)
    BaseClass.Stats(self, weapon)
    weapon.Zoom.ViewModelFovMultiplier = weapon.Zoom.ViewModelFovMultiplier * 0.85
    weapon.Zoom.GhostsADSFOV = 50
    weapon.Zoom.FovMultiplier = 50 / 65
    weapon.Zoom.CanHoldBreath = false
end

-- MW2's red dot on a gun with a sight of its own (the F2000's and the TAR-21's: MW2 shows that sight for this
-- attachment): the gun's SWEP.IW4OwnOptics.att_iw4_reddot = {Model, WorldModel, MountBone, LocalOffset, Material,
-- Size} puts its model (bonemerged onto its own tag) and its own dot in place of this one's
function ATTACHMENT:Init(weapon)
    local own = weapon.IW4OwnOptics and weapon.IW4OwnOptics[self.ClassName]
    if own then
        self.Model = own.Model
        self.WorldModel = own.WorldModel
        self.Reticle = table.Copy(self.Reticle)
        self.Reticle.MountBone = own.MountBone
        self.Reticle.LocalOffset = Vector(own.LocalOffset)
        self.Reticle.Material = own.Material or self.Reticle.Material
        self.Reticle.Size = own.Size or self.Reticle.Size
    end
    BaseClass.Init(self, weapon)
end
