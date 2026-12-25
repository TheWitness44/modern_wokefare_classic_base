AddCSLuaFile()

SWEP.Customization = {
    {"att_sight", "att_mwc_famas_irons", "att_iw4_reddot", "att_iw4_acog", "att_iw4_eotech", "att_iw4_thermal", "att_iw5_reddot", "att_iw5_eotech", "att_iw5_acog", "att_iw5_thermal", "att_iw5_hybrid", "att_iw5_hamr", "att_ghosts_cqt"},
    {"att_underbarrel", "att_iw4_m203", "att_iw4_masterkey"},
    {"att_accessory", "att_iw4_heartbeat"},
    {"att_mwc_famas_laser"}
}

require("mwc_utils")
mwc_utils.LoadInjectors(SWEP)
