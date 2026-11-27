AddCSLuaFile()

-- M9 customization: the shared library's slots (mwc_ghosts_attachments.ConfigureWeapon in shared.lua: muzzle,
-- magazine, ammunition, barrel), then MW2's akimbo (shared.lua, akimbo.lua). MW2's M9 has no rail, so no sights.
SWEP.Customization = {}

--NECESSARY: it loads custom attachments from other authors
require("mw_utils")
mw_utils.LoadInjectors(SWEP)
