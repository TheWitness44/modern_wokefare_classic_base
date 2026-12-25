AddCSLuaFile()
module("mwc_weapon_packs", package.seeall)

local FLAGS = {FCVAR_ARCHIVE, FCVAR_REPLICATED, FCVAR_NOTIFY}

PACKS = {
    {id = "mw2", name = "Modern Warfare 2 (Base)", convar = "mwc_sv_pack_mw2"},
    {id = "cod4", name = "Call of Duty 4: Modern Warfare", convar = "mwc_sv_pack_cod4"},
    {id = "waw", name = "World at War", convar = "mwc_sv_pack_waw"},
    {id = "mw3", name = "Modern Warfare 3", convar = "mwc_sv_pack_mw3"},
    {id = "ghosts", name = "Ghosts", convar = "mwc_sv_pack_ghosts"},
    {id = "iw", name = "Infinite Warfare", convar = "mwc_sv_pack_iw"},
    {id = "bo2", name = "Black Ops II", convar = "mwc_sv_pack_bo2"},
    {id = "bo4", name = "Black Ops 4", convar = "mwc_sv_pack_bo4"}
}

local NET_SYNC = "mwc_weapon_pack_sync"
local PACK_BY_ID = {}
local PACK_INDEX = {}
local PACK_CONVARS = {}
local clientMask

for i = 1, #PACKS do
    local def = PACKS[i]
    PACK_BY_ID[def.id] = def
    PACK_INDEX[def.id] = i
    PACK_CONVARS[def.id] = CreateConVar(def.convar, "1", FLAGS,
        "Enable and show the " .. def.name .. " weapon pack.", 0, 1)
end

local function computeMask()
    local mask = 0
    for i = 1, #PACKS do
        local cv = PACK_CONVARS[PACKS[i].id]
        if not cv or cv:GetBool() then
            mask = bit.bor(mask, bit.lshift(1, i - 1))
        end
    end
    return mask
end

local CLASS_OVERRIDES = {
    mwc_iw7_fists = "mw2"
}

local CLASS_PREFIXES = {
    {"mwc_iw3_", "cod4"},
    {"mwc_t4_", "waw"},
    {"mwc_iw5_", "mw3"},
    {"mwc_mk14", "mw3"},
    {"mwc_iw6_", "ghosts"},
    {"mwc_iw7_", "iw"},
    {"mwc_bo2_", "bo2"},
    {"mwc_bo4_", "bo4"}
}

local MODEL_MARKERS = {
    {"/c_iw3_", "cod4"},
    {"/c_t4_", "waw"},
    {"/c_iw5_", "mw3"},
    {"/c_mk14", "mw3"},
    {"/c_iw6_", "ghosts"},
    {"/c_ghosts_", "ghosts"},
    {"/c_iw7_", "iw"},
    {"/c_bo2_", "bo2"},
    {"/c_bo4_", "bo4"}
}

local function isMWCClass(cls)
    return isstring(cls) and cls ~= "mwc_base" and weapons.IsBasedOn(cls, "mwc_base")
end

function GetPackId(wOrClass)
    local cls
    local w
    if isstring(wOrClass) then
        cls = wOrClass
        w = weapons.GetStored(cls) or weapons.Get(cls)
    elseif istable(wOrClass) then
        w = wOrClass
        cls = w.ClassName
    else
        return nil
    end

    if not isMWCClass(cls) then
        return nil
    end

    if w and isstring(w.MWCPack) and PACK_BY_ID[w.MWCPack] then
        return w.MWCPack
    end

    local override = CLASS_OVERRIDES[cls]
    if override then
        return override
    end

    local lowerCls = string.lower(cls)
    for i = 1, #CLASS_PREFIXES do
        local rule = CLASS_PREFIXES[i]
        if string.StartWith(lowerCls, rule[1]) then
            return rule[2]
        end
    end

    local stored = w
    local vm = stored and (stored.VModel or stored.ViewModel)
    if (not isstring(vm) or vm == "") and cls then
        local resolved = weapons.Get(cls)
        vm = resolved and (resolved.VModel or resolved.ViewModel)
    end
    if isstring(vm) and vm ~= "" then
        local lowerVm = string.lower(vm)
        for i = 1, #MODEL_MARKERS do
            local rule = MODEL_MARKERS[i]
            if string.find(lowerVm, rule[1], 1, true) then
                return rule[2]
            end
        end
    end

    return "mw2"
end

function IsPackEnabled(packId)
    if packId == nil then return true end
    if CLIENT and clientMask ~= nil then
        local idx = PACK_INDEX[packId]
        if idx then
            return bit.band(clientMask, bit.lshift(1, idx - 1)) ~= 0
        end
    end
    local cv = PACK_CONVARS[packId]
    if not cv then return true end
    return cv:GetBool()
end

function IsClassEnabled(cls)
    local packId = GetPackId(cls)
    if packId == nil then return true end
    return IsPackEnabled(packId)
end

function IsWeaponEnabled(wOrClass)
    local packId = GetPackId(wOrClass)
    if packId == nil then return true end
    return IsPackEnabled(packId)
end

function GetInstalledPacks()
    local present = {}
    local allWeps = weapons.GetList()
    for i = 1, #allWeps do
        local w = allWeps[i]
        if w and w.Spawnable and w.ClassName then
            local packId = GetPackId(w)
            if packId then
                present[packId] = true
            end
        end
    end

    local out = {}
    for i = 1, #PACKS do
        local def = PACKS[i]
        local cv = PACK_CONVARS[def.id]
        if present[def.id] or (cv and not cv:GetBool()) then
            out[#out + 1] = def
        end
    end
    return out
end

if SERVER then
    util.AddNetworkString(NET_SYNC)

    local function sendSync(ply)
        net.Start(NET_SYNC)
        net.WriteUInt(computeMask(), 16)
        if IsValid(ply) then
            net.Send(ply)
        else
            net.Broadcast()
        end
    end

    for i = 1, #PACKS do
        cvars.AddChangeCallback(PACKS[i].convar, function()
            sendSync()
        end, "MWC_WeaponPacks_Broadcast")
    end

    hook.Add("PlayerInitialSpawn", "MWC_WeaponPacks_InitialSync", function(ply)
        timer.Simple(0, function()
            if IsValid(ply) then sendSync(ply) end
        end)
    end)

    hook.Add("PlayerGiveSWEP", "MWC_WeaponPacks_BlockGive", function(_, cls)
        if not IsClassEnabled(cls) then return false end
    end)

    hook.Add("PlayerSpawnSWEP", "MWC_WeaponPacks_BlockSpawn", function(_, cls)
        if not IsClassEnabled(cls) then return false end
    end)

    hook.Add("PlayerCanPickupWeapon", "MWC_WeaponPacks_BlockPickup", function(_, wep)
        if IsValid(wep) and not IsClassEnabled(wep:GetClass()) then return false end
    end)

    return
end

local savedListEntries = {}
local changeCallbacks = {}
local pendingRefresh = false
local lastSyncedMask

function GetSavedWeapons()
    return savedListEntries
end

function SyncWeaponList()
    local editList = list.GetForEdit("Weapon")
    for cls, entry in pairs(editList) do
        if istable(entry) and isMWCClass(cls) then
            savedListEntries[cls] = entry
        end
    end

    for cls, entry in pairs(savedListEntries) do
        if IsClassEnabled(cls) then
            editList[cls] = entry
        else
            editList[cls] = nil
        end
    end

    lastSyncedMask = clientMask ~= nil and clientMask or computeMask()
end

function OnChange(id, fn)
    changeCallbacks[id] = fn
end

local function scheduleRefresh()
    if pendingRefresh then return end
    pendingRefresh = true
    timer.Simple(0, function()
        pendingRefresh = false
        SyncWeaponList()
        for _, fn in pairs(changeCallbacks) do
            fn()
        end
    end)
end

net.Receive(NET_SYNC, function()
    clientMask = net.ReadUInt(16)
    scheduleRefresh()
end)

for i = 1, #PACKS do
    local def = PACKS[i]
    cvars.AddChangeCallback(def.convar, function()
        clientMask = nil
        scheduleRefresh()
    end, "MWC_WeaponPacks_Sync")
end

hook.Add("SpawnMenuOpen", "MWC_WeaponPacks_OpenSync", function()
    local cur = clientMask ~= nil and clientMask or computeMask()
    if cur ~= lastSyncedMask then
        scheduleRefresh()
    end
end)

hook.Add("InitPostEntity", "MWC_WeaponPacks_InitSync", SyncWeaponList)

function BuildMenu(panel)
    local divider = vgui.Create("DPanel", panel)
    divider:SetTall(4)
    panel:AddItem(divider)

    panel:Help("Weapon Packs")
    panel:ControlHelp("Disable packs to hide them from the spawnmenu and block spawning and NPC use.")

    local installed = GetInstalledPacks()
    for i = 1, #installed do
        local def = installed[i]
        panel:CheckBox(def.name, def.convar)
    end
end
