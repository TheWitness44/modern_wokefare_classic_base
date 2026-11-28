-- Shared base for Modern Warfare 2 weapon camos.
-- Uses MW2's native per-pixel camo mask alpha channels (DXT5 _cmask VTFs with $detailblendmode 4) so
-- rails, iron sights, shotgun shells, barrels, bolts, glass, lenses, reticles, and grips stay unpainted
-- just like in MW2. Weapons without a native MW2 camo mask (launchers, pistols, riot shield) use
-- $detailblendmode 2 on their main body material only.
AddCSLuaFile("mwc_iw4/camo_masks.lua")
include("mwc_iw4/camo_masks.lua")

ATTACHMENT.Base = "att_camo"
ATTACHMENT.Name = "MW2 Camo Base"
ATTACHMENT.Category = "Camos"
ATTACHMENT.CosmeticChange = true

if SERVER then return end

local camoMatCache = {}

local function getOrCreateCamoMaterial(camoKey, path, matName, mode, baseTex)
    local full = path .. matName
    local cacheId = "mwc_iw4_camo3_" .. camoKey .. "_" .. string.gsub(string.lower(full), "[^a-z0-9_]", "_")
    if camoMatCache[cacheId] then
        return "", "!" .. cacheId
    end

    local orig = Material(full)
    if not orig or orig:IsError() then return path, matName end

    local params = {
        ["$basetexture"] = baseTex,
        ["$detail"] = "models/mwc/iw4_camos/" .. camoKey,
        ["$detailscale"] = "4",
        ["$detailblendmode"] = mode == "cmask" and "4" or "2",
        ["$detailblendfactor"] = mode == "cmask" and "1" or "0.72",
        ["$phong"] = "1",
        ["$phongboost"] = tostring(orig:GetFloat("$phongboost") or 0.45),
        ["$phongexponent"] = tostring(orig:GetFloat("$phongexponent") or 24),
        ["$phongfresnelranges"] = "[0.2 0.5 1]",
        ["$envmap"] = "env_cubemap",
        ["$envmaptint"] = "[0.01 0.01 0.01]",
        ["$nocull"] = "1"
    }
    local bump = orig:GetString("$bumpmap")
    if bump and bump ~= "" then
        params["$bumpmap"] = bump
    end

    CreateMaterial(cacheId, "VertexLitGeneric", params)
    camoMatCache[cacheId] = true
    return "", "!" .. cacheId
end

function ATTACHMENT:OverrideWeaponMaterial(path, matName)
    if not self.IW4CamoKey or not MWC_IW4_CAMO_COVERAGE then return path, matName end
    local entry = MWC_IW4_CAMO_COVERAGE[string.lower((path or "") .. (matName or ""))]
    if not entry then return path, matName end
    return getOrCreateCamoMaterial(self.IW4CamoKey, path, matName, entry[1], entry[2])
end
