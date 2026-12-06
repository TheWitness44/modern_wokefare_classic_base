AddCSLuaFile()

SWEP.Customization = {
    {"att_sight", "att_iw4_reddot", "att_iw4_acog", "att_iw4_eotech", "att_iw4_thermal", "att_ghosts_cqt"},
    {"att_underbarrel", "att_iw4_m203", "att_iw4_masterkey"},
    {"att_accessory", "att_iw4_heartbeat"}
}

require("mwc_utils")
mwc_utils.LoadInjectors(SWEP)
