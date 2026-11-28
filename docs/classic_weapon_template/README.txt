Classic CoD Weapon Template (MWC Base)

How to use:
1. Copy this folder into lua/weapons/mg_<your_weapon_name>/
2. Replace the placeholder model, sound, and icon paths in shared.lua and animations.lua.
3. Fill in your sequence names and frame counts in animations.lua.
4. Pick your attachment slots in customization.lua and ConfigureWeapon() at the bottom of shared.lua.
5. Set SWEP.Spawnable = true when ready to test in-game.

Notes:
- Keep SWEP.Base = "mwc_base" and include("mwc_iw4/gun.lua") for MW2-style ADS fire anims, empty raises, and bodygroup parts.
- For melee weapons, set SWEP.IsMelee = true, SWEP.Primary.Ammo = "none", SWEP.Primary.ClipSize = -1, and SWEP.IW4NoAds = true.
- For integrated silencers (10m stealth hearing range), set SWEP.IntegratedSilencer = true.
- For NPC weapon support, eligible firearms are picked up automatically as long as Spawnable = true and IsMelee is not set.
