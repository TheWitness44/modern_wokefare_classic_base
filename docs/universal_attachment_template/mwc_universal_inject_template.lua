-- Universal Attachment Auto-Injector Template (MWC Base)
-- Place in: lua/autorun/mwc_universal_<your_name>.lua
--
-- Injects your attachment into all eligible MWC weapons at SWEP registration time
-- without modifying any base weapon files.

AddCSLuaFile()

local ATT_CLASS = "att_my_universal_attachment" -- must match your attachment filename (without .lua)
local SLOT_DEFAULT = "att_perk"                 -- default "None" attachment for this category:
                                                -- "att_perk", "att_camo", "att_sight", "att_muzzle", etc.
local CREATE_SLOT_IF_MISSING = true             -- true = append a new slot if the gun doesn't have SLOT_DEFAULT
local IS_UNIVERSAL_SIGHT = false                -- true = clone each gun's rail mount into UniversalSightMounts

-- Optional fine-tuning offsets relative to a weapon's existing reference rail mount
-- (only used when IS_UNIVERSAL_SIGHT = true).
-- Position uses MW Base VElement axes: x = right, y = forward, z = up.
local SIGHT_POS_OFFSET = Vector(0, 0, 0)
local SIGHT_AIM_OFFSET = Vector(0, 0, 0)
local SIGHT_RETICLE_OFFSET = Vector(0.75, 0, 1.05)

-- Filter which weapons should receive your attachment.
local function isEligibleWeapon(swep, className)
    if swep.Base ~= "mwc_base" then return false end
    if not swep.Customization then return false end
    if swep.IsMelee then return false end

    -- Example: skip launchers / riot shield
    if swep.SubCategory == "Launchers" or swep.SubCategory == "Specials" then
        return false
    end

    -- Example: restrict to a single source game ("iw4", "iw5", "iw6", "iw7", "t6")
    -- if swep.SourceGame ~= "iw4" then return false end

    return true
end

local function findSlotByDefault(customization, defaultAtt)
    for idx, slot in pairs(customization) do
        if isnumber(idx) and istable(slot) and slot[1] == defaultAtt then
            return slot
        end
    end
    return nil
end

local function cloneSightMount(swep)
    local mounts = swep.UniversalSightMounts
    if not mounts or mounts[ATT_CLASS] then return mounts and mounts[ATT_CLASS] ~= nil end

    -- Reuse the gun's already-fitted universal rail mount (prefer Ghosts CQ-T, then MW2 RDS)
    local ref = mounts.att_ghosts_cqt or mounts.att_iw4_reddot
    if not ref then return false end

    local mount = table.Copy(ref)
    if mount.Position then
        mount.Position = mount.Position + SIGHT_POS_OFFSET
    end
    if mount.AimPos then
        mount.AimPos = mount.AimPos + SIGHT_AIM_OFFSET
    end
    mount.ReticleLocal = nil
    mount.ReticleOffset = Vector(SIGHT_RETICLE_OFFSET.x, SIGHT_RETICLE_OFFSET.y, SIGHT_RETICLE_OFFSET.z)

    mounts[ATT_CLASS] = mount
    return true
end

-- Hook runs as each SWEP registers. Prefixing with "A_" ensures this runs before
-- MW19_PreRegisterSWEP validates attachment names.
hook.Add("PreRegisterSWEP", "A_MWC_Universal_" .. ATT_CLASS, function(swep, className)
    if not MWC_ATTS or not MWC_ATTS[ATT_CLASS] then return end
    if not isEligibleWeapon(swep, className) then return end

    if IS_UNIVERSAL_SIGHT then
        if not cloneSightMount(swep) then return end
    end

    local slot = findSlotByDefault(swep.Customization, SLOT_DEFAULT)
    if not slot then
        if not CREATE_SLOT_IF_MISSING then return end
        if not MWC_ATTS[SLOT_DEFAULT] then return end
        slot = { SLOT_DEFAULT }
        table.insert(swep.Customization, slot)
    end

    if not table.HasValue(slot, ATT_CLASS) then
        table.insert(slot, ATT_CLASS)
    end
end)
