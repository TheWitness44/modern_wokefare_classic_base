AddCSLuaFile()

-- ACR customization. Slot 1 = sights: the iron sights by default (att_sight), MW2's red dot (the ACR's own, which
-- bonemerges onto tag_red_dot), MW3's and the CQ-T (UniversalSightMounts in shared.lua); ConfigureWeapon adds the
-- Ghosts optics and MW2's thermal, muzzle devices, extended magazines, FMJ and the burst / semi-automatic fire mods.
-- Then MW2's underbarrels (the M203 and the Masterkey) and its heartbeat sensor, all cut from the ACR.
SWEP.Customization = {
    {"att_sight", "att_iw4_reddot", "att_iw5_reddot", "att_ghosts_cqt"},
    {"att_underbarrel", "att_iw4_m203", "att_iw4_masterkey"},
    {"att_accessory", "att_iw4_heartbeat"}
}

--NECESSARY: it loads custom attachments from other authors
require("mwc_utils")
mwc_utils.LoadInjectors(SWEP)
