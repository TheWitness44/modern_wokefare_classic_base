AddCSLuaFile()
require("mwc_weapon_packs")

local FLAGS = {FCVAR_ARCHIVE, FCVAR_REPLICATED, FCVAR_NOTIFY}

local cvNpcMode = CreateConVar("mwc_sv_npc_weapons", "0", FLAGS,
    "NPC weapon spawn mode: 0 = Vanilla Weapons, 1 = Randomized Weapons, 2 = Specific Weapon, 3 = Match Original", 0, 3)
local cvNpcClass = CreateConVar("mwc_sv_npc_weapon_class", "", FLAGS,
    "Specific MWC weapon class given to gun-using NPCs when mwc_sv_npc_weapons is 2")
local cvNpcDamage = CreateConVar("mwc_sv_npc_damage", "1", FLAGS,
    "NPC MWC weapon damage multiplier", 0, 5)
CreateConVar("mwc_sv_npc_spread", "1", FLAGS,
    "NPC MWC weapon spread multiplier (higher = wider spread)", 0.1, 5)
local cvNpcDrops = CreateConVar("mwc_sv_npc_weapon_drops", "1", FLAGS,
    "Allow NPCs using MWC weapons to drop their weapon on death", 0, 1)

local cvRestrictMode = CreateConVar("mwc_sv_npc_restrict_mode", "0", FLAGS,
    "NPC weapon restriction mode: 0 = Weapon Class, 1 = Ammo Type", 0, 1)
local cvDamageMode = CreateConVar("mwc_sv_npc_dmg_mode", "0", FLAGS,
    "NPC per-category damage scaling mode: 0 = Weapon Class, 1 = Ammo Type", 0, 1)

MWC_NPCWeapons = MWC_NPCWeapons or {}

MWC_NPCWeapons.WEAPON_CLASSES = {
    {id = "ar", name = "Assault / Battle Rifles"},
    {id = "smg", name = "SMGs / Machine Pistols"},
    {id = "lmg", name = "LMGs / Specials"},
    {id = "shotgun", name = "Shotguns"},
    {id = "sniper", name = "Sniper / Marksman Rifles"},
    {id = "pistol", name = "Pistols"},
    {id = "launcher", name = "Launchers"}
}

MWC_NPCWeapons.AMMO_TYPES = {
    {id = "ar2", name = "AR2 (Rifle)"},
    {id = "smg1", name = "SMG1"},
    {id = "pistol", name = "Pistol"},
    {id = "357", name = "357 Magnum"},
    {id = "buckshot", name = "Buckshot (Shotgun)"},
    {id = "sniper", name = "Sniper"},
    {id = "explosive", name = "Rockets / 40mm"}
}

local allowClassCvars = {}
local dmgClassCvars = {}
for _, def in ipairs(MWC_NPCWeapons.WEAPON_CLASSES) do
    allowClassCvars[def.id] = CreateConVar("mwc_sv_npc_allow_class_" .. def.id, "1", FLAGS,
        "Allow NPCs to spawn with " .. def.name, 0, 1)
    dmgClassCvars[def.id] = CreateConVar("mwc_sv_npc_dmg_class_" .. def.id, "1", FLAGS,
        "NPC damage multiplier for " .. def.name, 0, 2)
end

local allowAmmoCvars = {}
local dmgAmmoCvars = {}
for _, def in ipairs(MWC_NPCWeapons.AMMO_TYPES) do
    allowAmmoCvars[def.id] = CreateConVar("mwc_sv_npc_allow_ammo_" .. def.id, "1", FLAGS,
        "Allow NPCs to spawn with " .. def.name .. " ammo weapons", 0, 1)
    dmgAmmoCvars[def.id] = CreateConVar("mwc_sv_npc_dmg_ammo_" .. def.id, "1", FLAGS,
        "NPC damage multiplier for " .. def.name .. " ammo weapons", 0, 2)
end

local SUBCAT_TO_CLASS = {
    ["Assault Rifles"] = "ar",
    ["Carbines"] = "ar",
    ["Battle Rifles"] = "ar",
    ["Submachine Guns"] = "smg",
    ["Machine Pistols"] = "smg",
    ["Light Machine Guns"] = "lmg",
    ["Specials"] = "lmg",
    ["Shotguns"] = "shotgun",
    ["Sniper Rifles"] = "sniper",
    ["Marksman Rifles"] = "sniper",
    ["Pistols"] = "pistol",
    ["Launchers"] = "launcher"
}

local AMMO_TO_GROUP = {
    ar2 = "ar2",
    smg1 = "smg1",
    pistol = "pistol",
    ["357"] = "357",
    buckshot = "buckshot",
    sniperpenetratedround = "sniper",
    rpg_round = "explosive",
    smg1_grenade = "explosive"
}

function MWC_NPCWeapons.GetWeaponClassId(w)
    if not w then return "ar" end
    local sub = w.SubCategory
    if sub and SUBCAT_TO_CLASS[sub] then
        return SUBCAT_TO_CLASS[sub]
    end
    if w.Projectile and w.Projectile.Class ~= "mwc_bullet" and w.Projectile.Class ~= "mwc_slug" then
        return "launcher"
    end
    local ht = w.HoldType
    if ht == "RPG" then return "launcher" end
    if ht == "Shotgun" then return "shotgun" end
    if ht == "Pistol" or ht == "Revolver" then return "pistol" end
    if ht == "BoltAction" then return "sniper" end
    if ht == "TinyGun" or ht == "RifleWithVerticalGrip" then return "smg" end
    if ht == "Saw" or ht == "Bipod" or ht == "BigGun" then return "lmg" end
    return "ar"
end

function MWC_NPCWeapons.GetAmmoGroupId(w)
    if not w then return "ar2" end
    local ammo = w.Primary and w.Primary.Ammo
    if isstring(ammo) and ammo ~= "" then
        local mapped = AMMO_TO_GROUP[string.lower(ammo)]
        if mapped then return mapped end
    end
    local clsId = MWC_NPCWeapons.GetWeaponClassId(w)
    if clsId == "launcher" then return "explosive" end
    if clsId == "shotgun" then return "buckshot" end
    if clsId == "sniper" then return "sniper" end
    if clsId == "pistol" then return "pistol" end
    if clsId == "smg" then return "smg1" end
    return "ar2"
end

function MWC_NPCWeapons.IsWeaponAllowed(wOrItem)
    if not wOrItem then return false end
    if mwc_weapon_packs and not mwc_weapon_packs.IsClassEnabled(wOrItem.class or wOrItem.ClassName) then
        return false
    end
    local rMode = cvRestrictMode:GetInt()
    if rMode == 1 then
        local ammoId = wOrItem.ammoGroup or MWC_NPCWeapons.GetAmmoGroupId(wOrItem)
        local cv = allowAmmoCvars[ammoId]
        return not cv or cv:GetBool()
    end
    local clsId = wOrItem.weaponClass or MWC_NPCWeapons.GetWeaponClassId(wOrItem)
    local cv = allowClassCvars[clsId]
    return not cv or cv:GetBool()
end

function MWC_NPCWeapons.GetDamageMultiplier(w)
    if not w then return 1 end
    local dMode = cvDamageMode:GetInt()
    if dMode == 1 then
        local ammoId = MWC_NPCWeapons.GetAmmoGroupId(w)
        local cv = dmgAmmoCvars[ammoId]
        return cv and math.max(cv:GetFloat(), 0) or 1
    end
    local clsId = MWC_NPCWeapons.GetWeaponClassId(w)
    local cv = dmgClassCvars[clsId]
    return cv and math.max(cv:GetFloat(), 0) or 1
end

local cachedList

local function isEligibleNPCWeapon(w)
    if not w or not w.ClassName or not w.Spawnable then return false end
    if w.ClassName == "mwc_base" then return false end
    if not weapons.IsBasedOn(w.ClassName, "mwc_base") then return false end
    if w.IsMelee or w.HoldType == "Shield" or w.HoldType == "AmmoBox" then return false end
    if w.IW7Melee then return false end
    if w.IW4Lockon and w.IW4Lockon.Required then return false end
    if w.CanBePickedUpByNPCs and not w:CanBePickedUpByNPCs() then return false end
    return true
end

function MWC_NPCWeapons.GetEligibleWeapons(refresh)
    if cachedList and not refresh then
        local filtered = {}
        for i = 1, #cachedList do
            local item = cachedList[i]
            if not mwc_weapon_packs or mwc_weapon_packs.IsClassEnabled(item.class) then
                filtered[#filtered + 1] = item
            end
        end
        return filtered
    end
    local out = {}
    for _, w in ipairs(weapons.GetList()) do
        if isEligibleNPCWeapon(w) then
            out[#out + 1] = {
                class = w.ClassName,
                name = w.PrintName or w.ClassName,
                icon = w.IconOverride or ("entities/" .. w.ClassName .. ".png"),
                category = w.SubCategory or w.Category or "Other",
                weaponClass = MWC_NPCWeapons.GetWeaponClassId(w),
                ammoGroup = MWC_NPCWeapons.GetAmmoGroupId(w)
            }
        end
    end
    table.sort(out, function(a, b)
        return a.name:lower() < b.name:lower()
    end)
    cachedList = out
    local filtered = {}
    for i = 1, #out do
        local item = out[i]
        if not mwc_weapon_packs or mwc_weapon_packs.IsClassEnabled(item.class) then
            filtered[#filtered + 1] = item
        end
    end
    return filtered
end

local function registerNPCUsable()
    local existing = {}
    for _, entry in ipairs(list.Get("NPCUsableWeapons") or {}) do
        if entry.class then existing[entry.class] = true end
    end
    for _, item in ipairs(MWC_NPCWeapons.GetEligibleWeapons(true)) do
        if not existing[item.class] then
            list.Add("NPCUsableWeapons", {class = item.class, title = item.name})
            existing[item.class] = true
        end
    end
end

hook.Add("PostGamemodeLoaded", "MWC_RegisterNPCWeapons", registerNPCUsable)
hook.Add("InitPostEntity", "MWC_RegisterNPCWeaponsLate", registerNPCUsable)

if CLIENT then return end

local NON_GUN_WEAPONS = {
    weapon_crowbar = true,
    weapon_stunstick = true,
    weapon_fists = true,
    weapon_medkit = true,
    weapon_physgun = true,
    weapon_physcannon = true,
    gmod_tool = true,
    gmod_camera = true
}

local EXCLUDED_NPCS = {
    npc_gman = true,
    npc_breen = true,
    npc_eli = true,
    npc_kleiner = true,
    npc_mossman = true,
    npc_magnusson = true,
    npc_dog = true,
    npc_vortigaunt = true,
    npc_stalker = true
}

local function isWeaponCapableNPC(npc)
    if not IsValid(npc) or not npc:IsNPC() then return false end
    if EXCLUDED_NPCS[npc:GetClass()] then return false end
    if npc.CapabilitiesGet and bit.band(npc:CapabilitiesGet(), CAP_USE_WEAPONS) ~= 0 then
        return true
    end
    local wep = npc.GetActiveWeapon and npc:GetActiveWeapon() or nil
    if not IsValid(wep) then return false end
    local cls = wep:GetClass()
    if NON_GUN_WEAPONS[cls] then return false end
    if wep.HoldType == "melee" or wep.HoldType == "melee2" or wep.HoldType == "knife"
        or wep.HoldType == "fist" or wep.HoldType == "normal" then
        return false
    end
    return true
end

local ORIG_WEAPON_MATCH = {
    weapon_pistol = {pistol = true},
    weapon_357 = {pistol = true},
    weapon_alyxgun = {pistol = true, smg = true},
    weapon_smg1 = {smg = true},
    weapon_shotgun = {shotgun = true},
    weapon_annabelle = {shotgun = true, sniper = true},
    weapon_ar2 = {ar = true, lmg = true},
    weapon_crossbow = {sniper = true},
    weapon_rpg = {launcher = true}
}

local NPC_CLASS_MATCH = {
    npc_metropolice = {pistol = true, smg = true},
    npc_combine_s = {ar = true, smg = true, lmg = true, shotgun = true, sniper = true},
    npc_alyx = {pistol = true, smg = true},
    npc_barney = {pistol = true, smg = true, ar = true},
    npc_monk = {shotgun = true, sniper = true},
    npc_citizen = {pistol = true, smg = true, ar = true, shotgun = true, sniper = true, launcher = true}
}

local function matchClassesForNPC(npc, curWep)
    if IsValid(curWep) then
        local cls = string.lower(curWep:GetClass() or "")
        if ORIG_WEAPON_MATCH[cls] then
            return ORIG_WEAPON_MATCH[cls]
        end
        local ammoName = curWep.Primary and isstring(curWep.Primary.Ammo) and string.lower(curWep.Primary.Ammo) or ""
        if ammoName == "" and curWep.GetPrimaryAmmoType then
            local id = curWep:GetPrimaryAmmoType()
            if id and id > 0 then
                ammoName = string.lower(game.GetAmmoName(id) or "")
            end
        end
        if ammoName == "pistol" or ammoName == "357" then return {pistol = true} end
        if ammoName == "smg1" then return {smg = true} end
        if ammoName == "buckshot" then return {shotgun = true} end
        if ammoName == "ar2" then return {ar = true, lmg = true} end
        if ammoName == "xbowbolt" or ammoName == "sniperpenetratedround" then return {sniper = true} end
        if ammoName == "rpg_round" or ammoName == "smg1_grenade" then return {launcher = true} end

        local ht = string.lower(curWep.HoldType or (curWep.GetHoldType and curWep:GetHoldType()) or "")
        if ht == "pistol" or ht == "revolver" then return {pistol = true} end
        if ht == "smg" then return {smg = true} end
        if ht == "shotgun" then return {shotgun = true} end
        if ht == "rpg" then return {launcher = true} end
        if ht == "crossbow" then return {sniper = true} end
        if ht == "ar2" then return {ar = true, lmg = true} end
    end

    if IsValid(npc) then
        local npcMatch = NPC_CLASS_MATCH[string.lower(npc:GetClass() or "")]
        if npcMatch then return npcMatch end
    end

    return nil
end

local function pickWeaponClass(mode, npc, curWep)
    local eligible = MWC_NPCWeapons.GetEligibleWeapons()
    if #eligible == 0 then return nil end

    if mode == 2 then
        local wanted = cvNpcClass:GetString()
        if wanted ~= "" then
            for _, item in ipairs(eligible) do
                if item.class == wanted then return wanted end
            end
            eligible = MWC_NPCWeapons.GetEligibleWeapons(true)
            for _, item in ipairs(eligible) do
                if item.class == wanted then return wanted end
            end
        end
    end

    local matched = mode == 3 and matchClassesForNPC(npc, curWep) or nil
    local pool = {}
    for _, item in ipairs(eligible) do
        if MWC_NPCWeapons.IsWeaponAllowed(item) and (not matched or matched[item.weaponClass]) then
            pool[#pool + 1] = item
        end
    end
    if #pool == 0 then return nil end

    return pool[math.random(1, #pool)].class
end

local function equipMWCWeapon(npc)
    if not IsValid(npc) then return end
    local curMode = cvNpcMode:GetInt()
    if curMode <= 0 or not isWeaponCapableNPC(npc) then return end

    local curWep = npc.GetActiveWeapon and npc:GetActiveWeapon() or nil
    local isAlreadyMWC = IsValid(curWep) and weapons.IsBasedOn(curWep:GetClass(), "mwc_base")

    if (curMode == 1 or curMode == 3) and isAlreadyMWC then return end

    local targetClass = pickWeaponClass(curMode, npc, curWep)
    if not targetClass then return end

    if IsValid(curWep) and curWep:GetClass() == targetClass then return end

    if IsValid(curWep) then
        curWep:Remove()
    end

    local given = npc:Give(targetClass)
    if IsValid(given) and given.SetupNPCWeapon then
        given:SetupNPCWeapon()
    end
end

local function scheduleNPCEquip(ent)
    if not IsValid(ent) or not ent:IsNPC() then return end
    if cvNpcMode:GetInt() <= 0 then return end

    -- Run on the next tick for HL2/Sandbox NPCs, plus a short follow-up for custom/VJ NPCs
    -- that assign their starting weapon after Initialize.
    timer.Simple(0, function() equipMWCWeapon(ent) end)
    timer.Simple(0.15, function() equipMWCWeapon(ent) end)
end

hook.Add("OnEntityCreated", "MWC_NPCWeaponSpawn", scheduleNPCEquip)
hook.Add("PlayerSpawnedNPC", "MWC_NPCWeaponSpawnSandbox", function(_, npc)
    scheduleNPCEquip(npc)
end)

-- Scale NPC explosive/launcher projectile damage by global + per-class/per-ammo NPC damage multipliers.
-- Bullet weapons are already scaled in sh_npc.lua (getNPCDamage), so skip DMG_BULLET here.
hook.Add("EntityTakeDamage", "MWC_NPCLauncherDamageScale", function(_, dmginfo)
    if dmginfo:IsBulletDamage() then return end
    local attacker = dmginfo:GetAttacker()
    if not IsValid(attacker) or not attacker:IsNPC() then return end
    local inflictor = dmginfo:GetInflictor()
    local wep
    if IsValid(inflictor) then
        if inflictor:IsWeapon() and weapons.IsBasedOn(inflictor:GetClass(), "mwc_base") then
            wep = inflictor
        elseif IsValid(inflictor.Weapon) and weapons.IsBasedOn(inflictor.Weapon:GetClass(), "mwc_base") then
            wep = inflictor.Weapon
        elseif IsValid(inflictor.m_Weapon) and weapons.IsBasedOn(inflictor.m_Weapon:GetClass(), "mwc_base") then
            wep = inflictor.m_Weapon
        end
    end
    if not IsValid(wep) then return end
    local mult = math.max(cvNpcDamage:GetFloat(), 0) * MWC_NPCWeapons.GetDamageMultiplier(wep)
    if mult ~= 1 then
        dmginfo:ScaleDamage(mult)
    end
end)

local function removeDroppedMWCWeapon(wep, npc)
    if not IsValid(wep) or not weapons.IsBasedOn(wep:GetClass(), "mwc_base") then return end
    local owner = wep:GetOwner()
    if not IsValid(owner) or owner == npc then
        wep:Remove()
    end
end

hook.Add("OnNPCKilled", "MWC_NPCWeaponDrops", function(npc)
    if cvNpcDrops:GetBool() or not IsValid(npc) then return end
    local active = npc.GetActiveWeapon and npc:GetActiveWeapon() or nil
    local tracked = npc.m_MWCNPCWeapon
    if not IsValid(active) and not IsValid(tracked) then return end
    removeDroppedMWCWeapon(active, npc)
    if tracked ~= active then
        removeDroppedMWCWeapon(tracked, npc)
    end
    timer.Simple(0, function()
        removeDroppedMWCWeapon(active, npc)
        if tracked ~= active then
            removeDroppedMWCWeapon(tracked, npc)
        end
    end)
end)
