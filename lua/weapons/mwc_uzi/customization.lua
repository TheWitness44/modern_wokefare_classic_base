AddCSLuaFile()

SWEP.Customization = {
    {"att_sight", "att_iw4_reddot", "att_iw4_acog", "att_iw4_eotech", "att_iw4_thermal", "att_iw5_reddot", "att_iw5_eotech", "att_iw5_acog", "att_iw5_thermal", "att_iw5_hybrid", "att_iw5_hamr", "att_ghosts_cqt"},
    {"att_stock", "att_mwc_uzi_stock"}
}

require("mwc_utils")
mwc_utils.LoadInjectors(SWEP)
