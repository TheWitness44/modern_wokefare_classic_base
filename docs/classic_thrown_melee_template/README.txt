Classic CoD Thrown Melee Weapon Template (MWC Base)

How to use:
1. Copy shared.lua, animations.lua, and customization.lua into lua/weapons/mg_<your_thrown_melee>/
2. Copy thrown_entity.lua into lua/entities/mwc_thrown_<your_thrown_melee>.lua and update THROWN_ENTITY in shared.lua and WEAPON_CLASS in thrown_entity.lua.
3. Replace the placeholder model, sound, reticle, and icon paths.
4. Adjust WIND_TIME, RELEASE_TIME, OUT_TIME, THROW_SPEED, and THROW_SPEED_UP to match your throw clips.
5. Set SWEP.Spawnable = true when ready to test in-game.

Controls:
- Mouse 1 / Melee bind: Swing melee weapon (or fists after throwing)
- Mouse 2 (hold and release): Wind up and throw the melee weapon; switches to fists until you pick the thrown weapon back up.
