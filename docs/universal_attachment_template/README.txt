Universal Attachment Addition Template (MWC Base)

Use this template to add a custom attachment (stat/perk/camo, muzzle/grip, or
universal sight/optic) that automatically registers with MW Base and attaches to
MWC weapons without editing any base weapon files.

Files included:
- att_universal_stat_template.lua     Stat / perk / cosmetic attachment (no model)
- att_universal_sight_template.lua    Universal 1x sight / red dot with collimated reticle
- mwc_universal_inject_template.lua   Auto-injects your attachment across all eligible MWC weapons
- inj_specific_weapons_template.lua   Standard MWBase injector for a specific list of weapon classes

How to use:
1. Copy your attachment file into:
   lua/weapons/mwc_base/modules/attachmentss/<your_pack>/att_<your_name>.lua
   (MW Base automatically loads every .lua file under attachmentss/ from any addon.)

2. Pick the right ATTACHMENT.Base for your slot type:
   - "att_base"          Generic base (set ATTACHMENT.Category yourself)
   - "att_sight_1x"      1x red dot / reflex / holo sight (Category = "Sights")
   - "att_sight_3x"      Magnified sight / ACOG (Category = "Sights")
   - "att_optic"         Stencil-lens scope with optional thermal & scope glint
   - "att_muzzle"        Muzzle brake / compensator (Category = "Muzzle Devices")
   - "att_suppressor"    Suppressor / silencer (Category = "Muzzle Devices")
   - "att_grip"          Foregrip (Category = "Grips")
   - "att_magazine"      Magazine / ammo mod (Category = "Magazines")
   - "att_perk"          Weapon perk (Category = "Perks")
   - "att_camo"          Cosmetic camo (Category = "Camos", CosmeticChange = true)
   - "att_iw4_camo_base" MW2 masked camo using native per-pixel *_cmask.vtf masks
   - "att_laser"         Laser sight (Category = "Lasers")
   - "att_underbarrel"   Underbarrel weapon / attachment (Category = "Underbarrels")
   - "att_stock"         Stock (Category = "Stocks")
   - "att_barrel"        Barrel (Category = "Barrels")

3. Choose how to attach it to weapons:
   - ALL eligible MWC weapons (recommended for universal packs):
     Copy mwc_universal_inject_template.lua into:
     lua/autorun/mwc_universal_<your_name>.lua
     It uses PreRegisterSWEP to find matching weapons, append your attachment to
     an existing slot (or create a new slot), and optionally clone a weapon's
     existing UniversalSightMounts rail fit for custom sights.
   - Specific weapon classes only:
     Copy inj_specific_weapons_template.lua into:
     lua/weapons/mwc_base/modules/injectors/inj_<your_name>.lua

Notes:
- Cosmetic attachments: set ATTACHMENT.CosmeticChange = true so the attachment
  does not count against server attachment limits (mgbase_sv_customization_limit).
- Exclusions: use ATTACHMENT.ExcludedAttachments = { "att_other" } or
  ATTACHMENT.ExcludedByCategories = { "Fire Control" } to block conflicting combos.
- Sights on guns with rails: MWC weapons store rail fits in SWEP.UniversalSightMounts
  (see lua/includes/modules/mwc_sight_mounts.lua). Copy a gun's existing
  att_ghosts_cqt or att_iw4_reddot entry and adjust Position / AimPos for your sight.
- Never name a parameter `mat` if you run the GLua linter; use `matName` instead.
