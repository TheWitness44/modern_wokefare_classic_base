AddCSLuaFile()

-- Attachment slots; ConfigureWeapon() in shared.lua adds shared attachment families automatically.
SWEP.Customization = {
    {"att_sight", "att_iw4_reddot", "att_iw4_acog", "att_iw4_eotech", "att_iw4_thermal"},
    {"att_underbarrel"},
    {"att_accessory"}
}

require("mw_utils")
mw_utils.LoadInjectors(SWEP)
