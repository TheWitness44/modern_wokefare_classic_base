-- Universal Stat / Perk / Cosmetic Attachment Template (MWC Base)
-- Place in: lua/weapons/mwc_base/modules/attachmentss/<your_pack>/att_<your_name>.lua
--
-- MW Base auto-loads every .lua file inside lua/weapons/mwc_base/modules/attachmentss/
-- across all mounted addons. The attachment's ClassName is its filename without ".lua".

ATTACHMENT.Base = "att_perk" -- or "att_camo", "att_magazine", "att_muzzle", "att_base", etc.
ATTACHMENT.Name = "My Universal Attachment"
ATTACHMENT.Description = "Short description shown in the customization menu."
ATTACHMENT.Icon = Material("mg/genericattachment") -- replace with your icon PNG/VMT

-- Optional: set true for purely cosmetic attachments (e.g. camos, charms) so they
-- do NOT count toward server attachment limits (mgbase_sv_customization_limit).
ATTACHMENT.CosmeticChange = false

-- Optional: mutual exclusions with specific attachments or entire categories.
-- ATTACHMENT.ExcludedAttachments = { "att_perk_fmj" }
-- ATTACHMENT.ExcludedByCategories = { "Fire Control" }

local BaseClass = MWC_GetAttachmentBaseClass(ATTACHMENT.Base)

-- Runs during weapon stat rebuild (both client preview and server gameplay).
-- Always multiply or offset existing stats rather than hardcoding absolute values
-- so the attachment works cleanly on any firearm.
function ATTACHMENT:Stats(weapon)
    BaseClass.Stats(self, weapon)

    if weapon.Recoil then
        weapon.Recoil.Vertical[1] = weapon.Recoil.Vertical[1] * 0.90
        weapon.Recoil.Vertical[2] = weapon.Recoil.Vertical[2] * 0.90
    end

    if weapon.Animations and weapon.Animations.Reload then
        weapon.Animations.Reload.Fps = weapon.Animations.Reload.Fps * 1.10
    end

    -- Example: ADS speed tweak (higher = faster ADS-in)
    if weapon.Zoom then
        weapon.Zoom.GhostsADSSpeedMultiplier = (weapon.Zoom.GhostsADSSpeedMultiplier or 1) * 1.05
    end
end

-- Optional: runs after all attachments' Stats() have been applied.
-- Useful for final clamping or rules that must not be overwritten by slot order.
function ATTACHMENT:PostProcess(weapon)
    BaseClass.PostProcess(self, weapon)
end

-- Optional: swap weapon materials (for custom camos / finishes).
-- Returning a path + name that does not exist on disk safely falls back to default.
--[[
function ATTACHMENT:OverrideWeaponMaterial(path, matName)
    return path, matName .. "_mycamo"
end
]]
