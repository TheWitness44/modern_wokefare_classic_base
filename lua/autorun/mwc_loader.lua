MWC_BASE = true

--fork: MWC keeps its favorites, presets and saved attachments in data/mwc, so stock MW Base (data/mwbase) and MWC
--don't overwrite each other's files when both are installed. Once, copy what MWC saved in the old shared folder.
if not file.Exists("mwc/migrated_from_mwbase.txt", "DATA") then
    file.CreateDir("mwc/presets")
    for _, name in ipairs({"favorites.json", "selected_presets.json", "saved_attachments.json"}) do
        if file.Exists("mwbase/" .. name, "DATA") and not file.Exists("mwc/" .. name, "DATA") then
            file.Write("mwc/" .. name, file.Read("mwbase/" .. name, "DATA") or "")
        end
    end
    for _, name in ipairs(file.Find("mwbase/presets/*.json", "DATA") or {}) do
        if not file.Exists("mwc/presets/" .. name, "DATA") then
            file.Write("mwc/presets/" .. name, file.Read("mwbase/presets/" .. name, "DATA") or "")
        end
    end
    file.Write("mwc/migrated_from_mwbase.txt", "data copied from data/mwbase on " .. os.date("%Y-%m-%d"))
end

CreateConVar("mwc_precacheatts", "0", FCVAR_ARCHIVE + FCVAR_REPLICATED, "Attachments limit.", 0, 1)
require("mwc_utils")
require("mwc_weapon_packs")

local function IncludeDir(dir) 
    dir = dir .. "/"
    local File, Directory = file.Find(dir.."*", "LUA")
    for k, v in ipairs(File) do
        if string.EndsWith(v, ".lua") then 
            AddCSLuaFile(dir..v)
            include(dir..v) 
        end   
    end
    
    for k, v in ipairs(Directory) do 
        IncludeDir(dir..v)   
    end    
end      
     
CHAN_ATMO = 137 
CHAN_REFLECTION = 138
CHAN_CASINGS = 139 
CHAN_TRIGGER = 140  
CHAN_MINIGUNFIRE = 141 
CHAN_MAGAZINEDROP = 142
CHAN_WPNFOLEY = 143

IncludeDir("weapons/mwc_base/modules/sounds")

CUSTOMIZATION_COLOR_COMMON = Color(0, 220, 30, 255)
CUSTOMIZATION_COLOR_LEGENDARY = Color(255, 175, 0, 255)
CUSTOMIZATION_COLOR_EPIC = Color(255, 0, 150, 255)
CUSTOMIZATION_COLOR_RARE = Color(0, 175, 255, 255)

SLOT_CONVERSIONS = -999

include("mwc_assets/rigs.lua")
include("mwc_assets/attachments.lua")
include("mwc_assets/injectors.lua")
include("mwc_assets/presets.lua")
include("mwc_assets/favorites.lua")

hook.Call("MWC_OnAssetsLoaded")

--fork: MW2's tracer (its weapon files' tracerType) for each kind of gun
local IW_TRACERS = {
    ["Assault Rifles"] = "iw4/assaultrifle", ["Carbines"] = "iw4/assaultrifle", ["Battle Rifles"] = "iw4/assaultrifle",
    ["Submachine Guns"] = "iw4/smg", ["Machine Pistols"] = "iw4/pistol", ["Pistols"] = "iw4/pistol",
    ["Light Machine Guns"] = "iw4/lmg", ["Sniper Rifles"] = "iw4/sniper", ["Marksman Rifles"] = "iw4/sniper",
    ["Shotguns"] = "iw4/shotgun"
}

local mwbInstalled = file.Exists("weapons/mg_base/shared.lua", "LUA")

local function isMWCSwep(swep)
    if not istable(swep) then return false end
    if swep.Base == "mwc_base" or swep.MWCBase then return true end
    if isstring(swep.Base) and weapons.IsBasedOn(swep.Base, "mwc_base") then return true end
    return false
end

if mwbInstalled then
    -- Stock MWB is co-installed: prevent its MW19_PreRegisterSWEP from stripping MWC attachments
    -- out of mwc_base SWEPs (stock MWB checks MW_ATTS on every SWEP with Customization).
    local wrappedMWBFn
    local function wrapMWBHook()
        local tbl = hook.GetTable().PreRegisterSWEP
        local orig = tbl and tbl.MW19_PreRegisterSWEP
        if isfunction(orig) and orig ~= wrappedMWBFn then
            wrappedMWBFn = function(swep, class)
                if isMWCSwep(swep) then return end
                return orig(swep, class)
            end
            hook.Add("PreRegisterSWEP", "MW19_PreRegisterSWEP", wrappedMWBFn)
        end
    end
    wrapMWBHook()
    hook.Add("MW19_OnAssetsLoaded", "MWC_WrapMWBPreRegister", wrapMWBHook)
else
    -- Standalone MWC (no stock MWB): alias legacy MWBase globals so third-party MWBase guns still work.
    if MW_ATTS == nil then MW_ATTS = MWC_ATTS end
    if MW_ATT_INJECTORS == nil then MW_ATT_INJECTORS = MWC_ATT_INJECTORS end
    if mw_utils == nil then mw_utils = mwc_utils end
    if GetAttachmentBaseClass == nil then GetAttachmentBaseClass = MWC_GetAttachmentBaseClass end
end

hook.Add("PreRegisterSWEP", "MWC_PreRegisterSWEP", function(swep, class)
    if not isMWCSwep(swep) then
        return
    end

    if (swep.Customization != nil) then

        --fork: tracers are MW2's TracerDefs (mwc_iw_tracers). A gun without its own (SWEP.IWTracer, or an Infinite
        --Warfare one, SWEP.IW7Tracer) takes MW2's for its kind, MW2's defaulttracer past those
        if swep.IWTracer == nil and swep.IW7Tracer == nil then
            swep.IWTracer = IW_TRACERS[swep.SubCategory] or "iw4/defaulttracer"
        end

        --check if we have missing attachments and if yes remove em
        for slot, atts in pairs(swep.Customization) do
            if (isstring(slot)) then --old sweps
                mwc_utils.ErrorPrint("PreRegisterSWEP: "..swep.Folder.." is using old base! SWEP will not show up in menu...")
                return false --bye
            end

            local newAtts = table.Copy(atts)

            --fork: backwards, so a removal doesn't shift the indices still to check (two missing attachments in one
            --slot used to remove the wrong one)
            for i = #atts, 1, -1 do
                local attClass = atts[i]
                if (!isstring(attClass)) then --old sweps
                    mwc_utils.ErrorPrint("PreRegisterSWEP: "..swep.Folder.." is using old base! SWEP will not show up in menu...")
                    swep = {}
                    return false --bye
                end

                if (MWC_ATTS[attClass] == nil) then
                    mwc_utils.ErrorPrint("PreRegisterSWEP: "..swep.Folder.." tried loading an attachment that doesn't exist ("..attClass..")!")
                    table.remove(newAtts, i)
                end
            end

            if (#newAtts <= 0) then
                table.remove(swep.Customization, slot)
            else
                swep.Customization[slot] = newAtts
            end
        end
    end
end)