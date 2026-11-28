ATTACHMENT.Base = "att_grip"
ATTACHMENT.Name = "Ergo Foregrip"
ATTACHMENT.Model = Model("models/viper/mw/attachments/attachment_vm_vertgrip_stubby01.mdl")
ATTACHMENT.Icon = Material("viper/mw/attachments/icons/grips/icon_attachment_vertgrip_stubby01.vmt")
local BaseClass = MWC_GetAttachmentBaseClass(ATTACHMENT.Base)
function ATTACHMENT:Stats(weapon)
    BaseClass.Stats(self, weapon)

    mwc_recoil.ScaleViewKick(weapon, 1, 0.9)
    weapon.HoldType = "RifleWithVerticalGrip"
end