Classic CoD Melee Weapon Template (MWC Base)

How to use:
1. Copy this folder into lua/weapons/mg_<your_melee_name>/
2. Replace the model, sound, and icon paths in shared.lua and animations.lua.
3. Fill in your sequence names and frame counts in animations.lua.
4. Tune SWEP.IW7Melee (Damage, Range, ChargeRange, Primary/Alt swing timers, and Sounds).
5. Set SWEP.Spawnable = true when ready to test in-game.

Controls:
- Mouse 1: Primary swing set (Primary)
- Mouse 2: Alternate swing set (Alt)
- SWEP.IsMelee = true registers it as a melee weapon in code and hides the gun crosshair.
