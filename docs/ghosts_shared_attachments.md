# Shared Ghosts attachments

The common attachment library uses Ghosts models, reticles and attachment effects. Source-game ownership is separate from compatibility: a shared attachment still needs a valid mount on its host weapon.

## Installed set

| Family | Runtime class | Effect source |
|---|---|---|
| Red dot | `att_ghosts_reflex` | Ghosts reflex / class variants |
| Holographic | `att_ghosts_eotech` | Ghosts eotech / class variants |
| ACOG | `att_ghosts_acog` | Ghosts acog / sniper variant |
| Thermal hybrid | `att_ghosts_thermal_hybrid` | `thermal` (`thermalsmg`, `thermalsniper` by class); replaced the fixed thermal scope (same mesh) on 2026-10-10, and flips on every gun |
| L115A3 scope | `att_ghosts_variable_zoom` | Fixed scope by default; saved attachment ID retained |
| Variable Zoom Lens | `att_ghosts_variable_lens` | Separate Scope Mod, eligible with any rated 3x+ sight |
| Chrome Lined | `att_ghosts_chrome_lined` | Damage x1.20, recoil x1.20, idle sway x1.25; blocked by non-default Fire Control attachments |
| Burst Fire | `att_ghosts_burst_fire` | Three-round burst; automatic hosts gain 10% damage below the two-hit threshold; DMRs retain damage and gain 25% RPM / 10% recoil |
| Semi-Automatic | `att_ghosts_semi_auto` | Automatic hosts gain 50% base damage; headshot multiplier retained; native rifle / SMG cadence and range variants |
| Full-Automatic | `att_ghosts_full_auto` | DMRs: 40 close-range damage to every body zone, RPM x615/545, recoil x1.20; native range x0.90 retained |
| Silencer | `att_ghosts_silencer` | Class-specific silencer; ranges x0.75, sniper location modifiers |
| Muzzle brake | `att_ghosts_muzzle_brake` | Rifle x1.20 range; DMR/shotgun variant x1.15 |
| Flash suppressor | `att_ghosts_flash_suppressor` | Flash removal, horizontal recoil x0.90; vertical recoil unchanged |
| Foregrip | `att_ghosts_grip` | Recoil x0.90, including both signs of horizontal recoil |
| Extended mags | `att_ghosts_extended_mags` | Capacity x1.50, integer truncation; ADS-in speed x0.88 |
| Armor-piercing | `att_ghosts_armor_piercing` | Native penetration perk x2.0; bullet damage to streaks/vehicles x1.05 |
| Rapid fire | `att_ghosts_rapid_fire` | Fire interval x0.85; recoil x1.05 |

The IA-2, MK14 and Intervention have the five new optic choices, three muzzle choices, magazines and AP. Their original sights/defaults remain available. The Ripper keeps its own animated sight and gains muzzle choices, its native hidden-grip variant, magazines, AP and rapid fire. The Minigun retains its existing customization and crosshair.

The shared foregrip model is registered for future host fits. The current IA-2, MK14 and Intervention models have no foregrip hand-pose controls; a visible grip is therefore not offered on those three yet. The Ripper uses Ghosts' `griphide` behavior, so it gains the recoil effect without adding a second grip mesh. Bipods remain eligible for sharing; Ghosts' attachment table has no standalone bipod item to port.

## Animation ownership

Grenade launchers, underbarrel shotguns, and sights with a physical hybrid switch require the host's source game. Native Ghosts records identify the VMR, thermal hybrid and tracker as physical hybrids. A hybrid that flips itself (`ReticleHybrid.ToggleTilt`: its model's own hinge plus Ghosts' additive gun tilt in `mwc_hybrid_tilt`) is exempt, so the thermal hybrid fits every gun with sights. A real variable-zoom scope is shared and uses its own networked zoom level; changing zoom never selects a hybrid pose.

`SourceGame` identifies provenance (`iw4`, `iw5`, `iw6`, `iw8`, `t6`). `GameExclusive = true` enforces animation ownership. The MW3 M320 declares `iw5`; the older MW2019 GL/hybrid bases declare `iw8`. The native-record compatibility check also enforces the Ghosts exceptions.

## Adding a host

Call `mwc_ghosts_attachments.ConfigureWeapon` at the end of `shared.lua`, after the host's normal stats, customization, and mounts have been defined. Supply the source game, weapon class, supported families and physical mounts. The helper is idempotent. Class-specific variants follow the extracted Ghosts attachment map; `Variants` allows a weapon-specific override.

The current optic adapters apply separate native clamp heights and ADS eye relief to the previously fitted `UniversalSightMounts.att_ghosts_cqt`, then compensate for the native optic's reticle pivot. Each vector/angle is cloned independently. New hosts need a fitted reference or individually authored mounts; do not enable every attachment merely because it is shared.

Muzzle mounts use `Mounts.muzzle = {Bone=..., Position=Vector(...), Angles=Angle(...)}`. A visible foregrip needs `Mounts.grip`, an appropriate hand fit and, where applicable, a real `GripPose`. `HiddenGrip=true` is reserved for native built-in/hidden-grip behavior.

## Data and verification

`data_static/mwc_ghosts/attachments.json` preserves 70 native variants from the retail fastfiles and patches. Only supported runtime effects are applied; unresolved serialized assets remain marked in the records. The create-a-class stat bars are not used as gameplay modifiers.

The misleading `damageScale` / `damageScaleMin` fields modify damage falloff ranges, confirmed in the Ghosts executable at `0x14023E310`. Native variable zoom cycles modulo three at `0x140230650`, with the 25 / 15 / 8 FOV table at `0x140239130`. The penetration perk's default is 2.0 (`0x14021BC20`, constant `0x140826018`). Only the Ghosts database was inspected.

All models were compiled with the preferred StudioMDL++. SourceIO previews and GMod model/material checks passed. Native-VM tests cover class variants, recoil signs, timing, capacity, range/penetration changes, game restrictions, independent mount vectors, repeated equip/remove restoration, variable-zoom cycling and legacy hybrid behavior. GMod offscreen mount previews cover the three rifle rails and the five new optics on the IA-2.

Fresh-level first-person ADS, firing/audio, and multiplayer acceptance remain necessary. A level reload and weapon respawn are required for the added zoom datatable. The live bridge became unavailable before that gameplay pass; the native/offscreen checks do not replace it.

### Subsequent live inspection â€” 2026-09-27

First-person visual acceptance failed in the running game. All five new sights were inspected on IA-2, MK14 and Intervention in hip fire and full ADS. Reflex/EOTech glass is opaque with no visible aiming reticle; ACOG's reticle is tiny; thermal is excessively dark; variable zoom presents a black disc. ADS eye relief and physical mount placement need fitting, with visible gaps under the IA-2 optic clamps. Side views also cover all three muzzle devices on the four supported hosts. Earlier model/material and logic checks do not establish visual correctness.

The full review, 30 normal hip/ADS captures and 27 mount side views are saved in `C:\Users\harak\CoDTools\mwc_ghosts_live_inspection_20260927`. This inspection changed no gameplay code or assets. Original attachment selections and FOV were restored. Third-person placement, firing and the complete zoom cycle remain unverified.

Build sources, extracted records, before-files, hashes, diffs and verification results are in `C:\Users\harak\CoDTools\mwc_shared_attachments_20260927`. This change is installed locally; it has not been uploaded through SFTP.


### First-person optic repairs - 2026-09-27

The subsequent repair pass fixes the opaque glass and black ADS disc recorded above.
Glass textures now explicitly carry eight-bit alpha, without altering the opaque body
textures that share their source images. The thermal and variable scope hip lenses use
tinted glass; their IW scene-multiply reticles are rendered only in ADS.

The thermal and L115A3 lens masks retain native atlas UVs. `Optic.AtlasLens` clears their render target
instead of sampling the legacy full-image parallax vignette through those atlas UVs.
`Reticle.LensRadius` and `LensScale` fit magnified reticles to the physical aperture,
avoiding model bounds that include empty space back to the mount. Existing optics keep
their previous rendering path. The reflex dot and EOTech ring have separate calibrated sizes.

Each of the five optics now has its own clamp-height and eye-relief correction, while
using measured rail crowns: IA-2 -0.322, Intervention -1.68, MK14 -0.084 in each host's mount-bone frame. MK14 Ghosts optics move 3.1 units forward onto the long rail; their ADS offsets compensate for the physical move. Explicit class-level AimPos keeps the
Intervention's automatic alignment from replacing the fitted host values. Variable
zoom displays CHANGE ZOOM. Ghosts attachment effects and animation restrictions are
unchanged.

Repair sources, before-files, hashes, native-GLua regression checks and fresh live
captures are in `C:\Users\harak\CoDTools\mwc_ghosts_attachment_fixes_20260927`.
See that directory's REPORT.md for the final coverage and remaining limits.


### Scope Mod, reference reticles and MK14 profiles

Variable Zoom is independent of the sight model. Scope Mod offers None / Variable
Zoom Lens. A rated 3x sight switches 3x/1x, 4x switches 4x/2x, 5x switches 5x/3x,
and 6x switches 6x/4x. Above 6x it uses the Ghosts 25/15/8 degree FOV cycle.
The low-power pairs use angular magnification relative to the player's hip FOV.
Changing to a sight below 3x removes the lens upgrade; removing it restores fixed
zoom. The networked zoom stage is independent of hybrid animation/pose selection.

The ACOG uses transparent model glass and the same collimated rendering as the
red dot. It has no scope lens mask or scene overlay. Its native artwork rotates
90 degrees (top gap, bottom post) and Size=24. EOTech Size=32. These proportions
were adjusted against the user's cropped Ghosts screenshots. ACOG remains rated
3x and eligible for Scope Mod despite using the glass rendering path.

Chrome Lined is in Barrel on the Intervention, IA-2 and MK14 DMR. Fire Control
offers class-appropriate conversions: burst/semi on the Ripper and MK14 BR;
burst/full-auto on IA-2 and MK14 DMR. The bolt-action Intervention has no automatic
or burst conversion. Selecting a conversion replaces the native firemode list;
removal restores that list and its stats. Burst cooldown is 200 ms, matching the
extracted IA-2 weapon's burstFireCooldown. Native class records supply other cadence, range, hip-spread and recoil effects.
The damage and DMR-burst adjustments below take precedence over the native
attachment hit-location tables.

`mg_mk14` is now MK14 EBR (BR), in Battle Rifles, retaining its original modes and
base stats. `mg_mk14_dmr` is a separate Marksman Rifle using the same native model,
animations and fitted mounts. Its default is the MW3 MK14 scope and a single
semi-auto mode at 380 RPM. It deals 75 upper torso/arm damage, 49 stomach/leg damage,
and a lethal headshot against an unarmored 100-health target throughout its range.
Upper/arm damage falls to 45 over 150 m after the initial 60 m; the two-shot cutoff
is 185 m, versus 148.75 m for the default IA-2. The hit-location profile compensates
for Source's standard scaling. Global server damage settings and armor still apply.
Chrome Lined multiplies the custom DMR damage profile by 1.20 without replacing
its hit-zone ratios. It can expand lower-body two-shot kills, and Fire Control
can replace semi-auto, as explicitly requested.

Current checks: native GLua syntax/logic checks, plus 71 in-game damage-callback,
class, attachment and restoration checks. Final rail close-ups cover all fifteen
Ghosts optic/host fits. Live screenshots are singleplayer; they do not establish
dedicated-server, multiplayer, thermal target discrimination or fresh-launch
acceptance. See the repair work directory REPORT.md for current visual/zoom status.


### Damage and icon corrections — 2026-09-27

Chrome Lined increases the maximum and minimum damage by 20%, retaining its
20% recoil and 25% idle-sway penalties. It no longer substitutes a generic native
location table that could lower a host's head or body damage.

On automatic weapons, Semi-Automatic increases base damage by 50%; Burst Fire
increases it by 10%, capped to avoid crossing the two-shot torso boundary for
an otherwise three-shot weapon at 100 health. Both retain the host's headshot
multiplier and hit-zone ratios. MK14 BR: 40 -> 60 semi / 44 burst. Ripper:
34 -> 51 semi / 37.4 burst. The MK14 stored damage now correctly matches its
default automatic mode so conversion stats start from 40 rather than the old
unused 55-damage template. Native unmodified modes retain their original stats.

On DMRs, Burst Fire retains damage and falloff distances, raises RPM by 25%, and
raises recoil by 10%. The MK14 DMR becomes 475 RPM; IA-2 becomes 681.25 RPM.
These are the user's balancing rules, applied over the extracted Ghosts records.

All three attachment icon draw sites use a shared aspect-preserving layout.
Ghosts icons are cropped by their alpha bounds in UV space and fitted inside
the existing slot; the PNG assets remain unchanged. Non-Ghosts icons keep their
original full-rectangle layout.

Verification: 177 in-game fixture checks pass, including real damage callbacks,
all hit groups, DMR damage at six distances, headshot ratios, removal restoration,
burst thresholds and icon UV/aspect fits. The corrected icon sheet was rendered
and visually inspected in-game. Evidence and before-files are in
`C:\Users\harak\CoDTools\mwc_ghosts_attachment_balance_20260927`.


### Stat and anti-streak adjustments - 2026-09-27

These requested balance changes override the corresponding native attachment
effects. Flash Suppressor reduces both signs of horizontal recoil by 10%, while
leaving vertical recoil and kick unchanged. Extended Mags reduces ADS-in speed
by 12% (transition duration divided by 0.88, about 13.64% longer); ADS-out stays
unchanged. Its final timing pass runs after optic stats, including in attachment
stat previews, so optic slot order cannot overwrite the penalty.

Armor Piercing retains doubled penetration and multiplies bullet damage by 1.05
against the Ghosts guard dog and sentry, Source turrets/aircraft/vehicles/Striders,
and vehicles identified by Glide, simfphys, LVS, LFS or drone flags. Non-character
components and the sentry bullseye proxy inherit their parent's classification.
Players in vehicles do not receive this target bonus. Apply the multiplier in
the weapon callback only; damage forwarded to a parent must not multiply again.
This does not override a vehicle framework's own immunity or damage rules.

MWBase bullets can now deal 5% of their post-falloff, post-penetration damage to
Striders (5.25% with AP). As in the sentry, generic TakeDamageInfo bypasses the
Strider's bullet TraceAttack reduction. The amount is a fraction of bullet damage,
not of Strider health. Source FireBullets and physical rounds cancel their original
hit after direct delivery; Ghosts hitscan substitutes direct delivery for its trace
dispatch. Normal damage/protection hooks and attacker/weapon attribution remain.
No sentry damage or targeting code was edited by this pass.

Full Auto on DMRs now gives 40 damage to every body zone at close range, including
arms and legs, against an unarmored 100-health target at default server scaling.
The head multiplier stays unchanged. Damage still falls with distance; the native
Full Auto range penalty remains. Recoil/kick increase 20%, and RPM increases by
615/545: IA-2 545 -> 615, MK14 DMR 380 -> approximately 429. Chrome Lined is now
incompatible with this conversion (see the follow-up below). Removing the conversion
restores the original damage profile and firemodes; DMR Burst retains its prior
damage-preserving behavior.

Offline validation: 891 native-GLua assertions using actual host definitions,
attachment application, pristine reset, stat previews, bullet callbacks and Ghosts
damage dispatch, with simulated entities; six edited/new Lua files compile.
Artifacts and before-files: `C:\Users\harak\CoDTools\mwc_ghosts_stats_streaks_20260927`.
The GMod MCP was reserved for Claude and was not used. No live reload, gameplay
test or SFTP upload was performed for this pass. Fresh-level/respawn verification
of the stats and actual NPC/vehicle health loss remains pending.


### Chrome Lined compatibility and headshot verification - 2026-09-27

Chrome Lined declares `ExcludedByCategories = {"Fire Control"}` using the base's
existing blocker system. Any non-default Fire Control attachment blocks it:
Burst, Semi-Automatic, Full Auto and Rapid Fire. Default Fire Control remains
compatible. Selecting an upgrade while Chrome Lined is equipped removes Chrome
Lined during the normal rebuild. Existing incompatible saved selections retain
Fire Control and lose Chrome Lined, independent of slot iteration order. Returning
to default Fire Control makes Chrome Lined selectable again. This supersedes the
previous ability to combine Chrome Lined with fire-control damage changes.

Full Auto already reduces actual headshot damage by lowering base damage while
preserving the head multiplier. Actual callback checks at default server scaling
confirm IA-2 close-range head damage 202.8 -> 124.8, and MK14 DMR approximately
166.67 -> 136.05. Both still one-shot an unarmored 100-health target up close.
No additional head multiplier or damage change was needed for this request.

78 offline native-GLua checks passed: actual blocker/eligibility methods, all four
Fire Control choices, default/removal behavior, both saved-slot orders, and actual
head/body damage callbacks across both DMRs. Artifacts and before-files are in
`C:\Users\harak\CoDTools\mwc_ghosts_chrome_block_20260927`. No GMod MCP, live
reload/gameplay test or SFTP upload was performed in this follow-up.
