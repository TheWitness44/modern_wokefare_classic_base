-- Shared base for Modern Warfare 2 weapon camos.
-- Uses MW2's native per-pixel camo mask alpha channels (DXT5 _cmask VTFs with $detailblendmode 4) so
-- rails, iron sights, shotgun shells, barrels, bolts, glass, lenses, reticles, and grips stay unpainted
-- just like in MW2. Weapons without a native MW2 camo mask (launchers, pistols, riot shield) use
-- $detailblendmode 2 on their main body material only.
AddCSLuaFile("mwc_iw4/camo_masks.lua")
include("mwc_iw4/camo_masks.lua")
if file.Exists("mwc_iw4/gold_masks.lua", "LUA") then
    AddCSLuaFile("mwc_iw4/gold_masks.lua")
    include("mwc_iw4/gold_masks.lua")
end
if file.Exists("mwc_iw5/camo_masks.lua", "LUA") then
    AddCSLuaFile("mwc_iw5/camo_masks.lua")
    include("mwc_iw5/camo_masks.lua")
end

ATTACHMENT.Base = "att_camo"
ATTACHMENT.Name = "MW2 Camo Base"
ATTACHMENT.Category = "Camos"
ATTACHMENT.CosmeticChange = true

if SERVER then return end

local camoMatCache = {}

local function getOrCreateCamoMaterial(camoKey, detailTex, isGold, path, matName, mode, baseTex, goldBump)
    local full = path .. matName
    local cacheId = "mwc_iw4_camo5_" .. camoKey .. "_" .. string.gsub(string.lower(full), "[^a-z0-9_]", "_")
    if camoMatCache[cacheId] then
        return "", "!" .. cacheId
    end

    local orig = Material(full)
    if not orig or orig:IsError() then return path, matName end

    local params = {
        ["$basetexture"] = baseTex,
        ["$detail"] = detailTex,
        ["$detailscale"] = isGold and "1" or "4",
        ["$detailblendmode"] = mode == "cmask" and "4" or "2",
        ["$detailblendfactor"] = mode == "cmask" and "1" or (isGold and "0.85" or "0.72"),
        ["$phong"] = "1",
        ["$phongboost"] = isGold and "4.5" or tostring(orig:GetFloat("$phongboost") or 0.45),
        ["$phongexponent"] = isGold and "48" or tostring(orig:GetFloat("$phongexponent") or 24),
        ["$phongfresnelranges"] = isGold and "[0.6 0.85 1]" or "[0.2 0.5 1]",
        ["$phongtint"] = isGold and "[1 0.82 0.36]" or "[1 1 1]",
        ["$envmap"] = "env_cubemap",
        ["$envmaptint"] = isGold and "[0.55 0.42 0.14]" or "[0.01 0.01 0.01]",
        ["$nocull"] = orig:GetInt("$nocull") == 1 and "1" or "0"
    }
    if isGold and goldBump and goldBump ~= "" then
        params["$bumpmap"] = goldBump
        params["$normalmapalphaenvmapmask"] = "1"
    else
        local bump = orig:GetString("$bumpmap")
        if bump and bump ~= "" then
            params["$bumpmap"] = bump
        end
    end

    CreateMaterial(cacheId, "VertexLitGeneric", params)
    camoMatCache[cacheId] = true
    return "", "!" .. cacheId
end

function ATTACHMENT:OverrideWeaponMaterial(path, matName)
    if not self.IW4CamoKey or not MWC_IW4_CAMO_COVERAGE then return path, matName end
    local fullLower = string.lower((path or "") .. (matName or ""))
    local isGold = self.CamoGold == true
    local goldTable = isGold and MWC_IW4_GOLD_OVERRIDES or nil
    local entry
    if goldTable and goldTable[fullLower] ~= nil then
        if goldTable[fullLower] == false then return path, matName end
        entry = goldTable[fullLower]
    else
        entry = MWC_IW4_CAMO_COVERAGE[fullLower]
    end
    if not entry then return path, matName end
    local detailTex = self.CamoTexPath or ("models/mwc/iw4_camos/" .. self.IW4CamoKey)
    return getOrCreateCamoMaterial(self.IW4CamoKey, detailTex, isGold, path, matName, entry[1], entry[2], entry[3])
end
