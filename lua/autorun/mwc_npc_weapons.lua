AddCSLuaFile()

local cvNpcMode = CreateConVar("mgbase_sv_npc_weapons", "0", {FCVAR_ARCHIVE, FCVAR_REPLICATED, FCVAR_NOTIFY},
    "NPC weapon spawn mode: 0 = Vanilla Weapons, 1 = Randomized Weapons, 2 = Specific Weapon", 0, 2)
local cvNpcClass = CreateConVar("mgbase_sv_npc_weapon_class", "", {FCVAR_ARCHIVE, FCVAR_REPLICATED, FCVAR_NOTIFY},
    "Specific MWC weapon class given to gun-using NPCs when mgbase_sv_npc_weapons is 2")
CreateConVar("mgbase_sv_npc_damage", "1", {FCVAR_ARCHIVE, FCVAR_REPLICATED, FCVAR_NOTIFY},
    "NPC MWC weapon damage multiplier", 0, 5)
CreateConVar("mgbase_sv_npc_spread", "1", {FCVAR_ARCHIVE, FCVAR_REPLICATED, FCVAR_NOTIFY},
    "NPC MWC weapon spread multiplier (higher = wider spread)", 0.1, 5)
local cvNpcDrops = CreateConVar("mgbase_sv_npc_weapon_drops", "1", {FCVAR_ARCHIVE, FCVAR_REPLICATED, FCVAR_NOTIFY},
    "Allow NPCs using MWC weapons to drop their weapon on death", 0, 1)

MWC_NPCWeapons = MWC_NPCWeapons or {}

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
    if cachedList and not refresh then return cachedList end
    local out = {}
    for _, w in ipairs(weapons.GetList()) do
        if isEligibleNPCWeapon(w) then
            out[#out + 1] = {
                class = w.ClassName,
                name = w.PrintName or w.ClassName,
                icon = w.IconOverride or ("entities/" .. w.ClassName .. ".png"),
                category = w.SubCategory or w.Category or "Other"
            }
        end
    end
    table.sort(out, function(a, b)
        return a.name:lower() < b.name:lower()
    end)
    cachedList = out
    return out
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

local function pickWeaponClass(mode)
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

    return eligible[math.random(1, #eligible)].class
end

local function equipMWCWeapon(npc)
    if not IsValid(npc) then return end
    local curMode = cvNpcMode:GetInt()
    if curMode <= 0 or not isWeaponCapableNPC(npc) then return end

    local curWep = npc.GetActiveWeapon and npc:GetActiveWeapon() or nil
    local isAlreadyMWC = IsValid(curWep) and weapons.IsBasedOn(curWep:GetClass(), "mwc_base")

    if curMode == 1 and isAlreadyMWC then return end

    local targetClass = pickWeaponClass(curMode)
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
