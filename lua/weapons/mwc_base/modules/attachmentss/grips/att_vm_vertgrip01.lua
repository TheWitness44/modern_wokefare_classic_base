ATTACHMENT.Base = "att_grip"
ATTACHMENT.Name = "Ranger Foregrip"
ATTACHMENT.Model = Model("models/viper/mw/attachments/attachment_vm_vertgrip02_lod0.mdl")
ATTACHMENT.Icon = Material("viper/mw/attachments/icons/grips/icon_attachment_vertgrip02.vmt")

local BaseClass = MWC_GetAttachmentBaseClass(ATTACHMENT.Base)
function ATTACHMENT:Stats(weapon)
    BaseClass.Stats(self, weapon)

    mwc_recoil.ScaleViewKick(weapon, 0.95, 1)
    weapon.Zoom.IdleSway = weapon.Zoom.IdleSway * 0.9
    weapon.HoldType = "RifleWithVerticalGrip"
end