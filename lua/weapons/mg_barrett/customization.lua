AddCSLuaFile()

SWEP.Customization = {
    {"att_iw4_barrett_scope", "att_iw4_m200_scope", "att_iw4_m21ebr_scope", "att_iw4_wa2000_scope", "att_iw4_reddot", "att_iw5_reddot", "att_iw4_acog", "att_iw4_thermal", "att_ghosts_cqt"},
    {"att_accessory", "att_iw4_heartbeat"}
}

require("mwc_utils")
mwc_utils.LoadInjectors(SWEP)
