AddCSLuaFile()

-- M200 customization. Slot 1 = sights: MW2's own CheyTac scope is the default (no iron sights on this rifle), with
-- MW2's and MW3's red dots, MW3's MK14 scope (universal mounts, see UniversalSightMounts in shared.lua) and the CQ-T.
-- Slot 3: MW2's heartbeat sensor (cheytac_heartbeat_mp; it rides the gun's tag_heartbeat and swivels).
SWEP.Customization = {
    {"att_iw4_m200_scope", "att_iw4_barrett_scope", "att_iw4_m21ebr_scope", "att_iw4_wa2000_scope", "att_iw4_reddot", "att_iw5_reddot", "att_iw5_mk14_scope", "att_ghosts_cqt"},
    {"att_mwc_m200_laser"},  -- default: the CheyTac's own laser/light unit (F toggles the light)
    {"att_accessory", "att_iw4_heartbeat"}
}

--NECESSARY: it loads custom attachments from other authors
require("mwc_utils")
mwc_utils.LoadInjectors(SWEP)
