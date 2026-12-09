AddCSLuaFile()

SWEP.Customization = {
    {"att_iw4_m200_scope", "att_iw4_barrett_scope", "att_iw4_m21ebr_scope", "att_iw4_wa2000_scope", "att_iw5_as50_scope", "att_iw5_barrett_scope", "att_iw5_l118a_scope", "att_iw5_msr_scope", "att_iw5_rsass_scope", "att_iw4_reddot", "att_iw5_reddot", "att_iw5_mk14_scope", "att_iw5_eotech", "att_iw5_acog", "att_iw5_thermal", "att_iw5_hybrid", "att_iw5_hamr", "att_ghosts_cqt"},
    {"att_mwc_m200_laser"},
    {"att_accessory", "att_iw4_heartbeat"}
}

require("mwc_utils")
mwc_utils.LoadInjectors(SWEP)
