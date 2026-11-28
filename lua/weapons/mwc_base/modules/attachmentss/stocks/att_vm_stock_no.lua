ATTACHMENT.Base = "att_stock"
ATTACHMENT.Name = "No Stock"
ATTACHMENT.Model = Model("models/viper/mw/attachments/attachment_vm_stock_no.mdl")
ATTACHMENT.Icon = Material("viper/mw/attachments/icons/stock/icon_attachment_stock_no.vmt")
ATTACHMENT.Bodygroups ={

    ["tag_stock"] = 1,
    ["stock_hide"] = 1
    
}
ATTACHMENT.AttachmentBodygroups ={

    ["tag_stock"] = 1,
    ["stock_hide"] = 1
    
}

local BaseClass = MWC_GetAttachmentBaseClass(ATTACHMENT.Base)
function ATTACHMENT:Stats(weapon)
    BaseClass.Stats(self, weapon)
    weapon.Animations.Ads_In.Fps = weapon.Animations.Ads_In.Fps * 1.5
    weapon.Animations.Ads_Out.Fps = weapon.Animations.Ads_Out.Fps * 1.5
    weapon.Animations.Draw.Fps = weapon.Animations.Draw.Fps * 1.5
    weapon.Animations.Holster.Fps = weapon.Animations.Holster.Fps * 1.5
    mwc_recoil.ScaleViewKick(weapon, 1.25)
    weapon.Zoom.IdleSway = weapon.Zoom.IdleSway * 1.5
end