# Example Models & QCs (MWC Base)

Reference Source `.qc`, `.qci`, and `.smd` model files showing how MWC Base viewmodels, worldmodels, akimbo weapons, tactical knives, melee weapons, and attachments are structured and rigged.

> Note: `addon.json` ignores `docs/*`, so these source examples stay on GitHub without bloating Workshop `.gma` builds.

## Included Examples

### 1. `pistol_akimbo_tacknife/` (M9 Beretta)
Demonstrates a single viewmodel supporting **standard**, **Akimbo (dual-wield)**, and **Tactical Knife** modes:
- `viewmodel/c_beretta.qc` & `beretta_rig.qci`: `$origin 0 0 0 -90` + `$scale 0.375` frame pair, ValveBiped `c_hands` `$definebone` / `$bonemerge` rig, `$bodygroup "akimbo"` (`blank` / `smd/lgun.smd`), `$bodygroup "knife"` (`blank` / `smd/knife.smd`), and full `akimbo_l_*`, `akimbo_r_*`, and `tactical_*` sequence naming.
- `viewmodel/smd/`: `gun.smd`, `lgun.smd`, `knife.smd` reference meshes.
- `viewmodel/anims/`: Sample `idle.smd`, `akimbo_l_idle.smd`, `akimbo_r_idle.smd`, and `tactical_idle.smd` poses showing left/right akimbo bone alignment.
- `worldmodel/`: `w_beretta.qc` with LOD0, LOD1, and collision mesh (`w_beretta_phys.smd`).

### 2. `rifle_standard/` (M4A1)
Demonstrates a standard primary firearm with modular attachment bodygroups:
- `viewmodel/c_m4a1.qc` & `m4a1_rig.qci`: `$bodygroup` switching for iron sights (`sight_on.smd` / `sight_off.smd`) and underbarrel foregrip (`foregrip.smd`), plus standard `muzzle`, `eject`, and `camera` `$attachment` points.
- `viewmodel/smd/` & `viewmodel/anims/m4_idle.smd`: Reference meshes and idle pose.
- `worldmodel/`: `w_m4a1.qc` with matching worldmodel bodygroups, LODs, and physics hull.

### 3. `melee_riotshield/` (Riot Shield)
Demonstrates a melee/shield viewmodel & worldmodel rig (`c_riotshield.qc`, `riotshield_rig.qci`, `smd/gun.smd`, `anims/riotshield_idle.smd`, and `worldmodel/`).

### 4. `attachments/` (Optics, Silencer, Foregrip)
Viewmodel (`c_*`) and worldmodel (`w_*`) attachment `.qc` and `.smd` examples:
- `c_iw4_eotech/` & `w_iw4_eotech/` — Reflex optic
- `c_iw4_acog/` & `w_iw4_acog/` — 3D / dual-render scope optic
- `c_iw4_silencer/` & `w_iw4_silencer/` — Muzzle suppressor
- `c_iw4_grip/` — Underbarrel foregrip

## Compilation Notes
- Only sample `idle` animation SMDs are bundled here to keep the repository lightweight; replace or add the full `anims/*.smd` set referenced in each `.qc` before compiling.
- Compile with `studiomdl++` targeting your Garry's Mod `garrysmod` gameinfo directory.
