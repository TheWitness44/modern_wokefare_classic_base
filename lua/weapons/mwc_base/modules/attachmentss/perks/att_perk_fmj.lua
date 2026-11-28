ATTACHMENT.Base = "att_perk"
ATTACHMENT.Name = "FMJ"
ATTACHMENT.Icon = Material("viper/mw/attachments/icons/perks/perk_icon_fmj.vmt")
local BaseClass = MWC_GetAttachmentBaseClass(ATTACHMENT.Base)
function ATTACHMENT:Stats(weapon)
    BaseClass.Stats(self, weapon)
    
    --fork: penetration is MW2 / Ghosts / IW7's (mwc_penetration): MW Base's one more surface and half again the trace
    --depth become half again the round's penetration depth
    weapon.Bullet.GhostsPenetrationMultiplier = (weapon.Bullet.GhostsPenetrationMultiplier or 1) * 1.5
end