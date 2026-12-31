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
if file.Exists("mwc_iw5/gold_masks.lua", "LUA") then
    AddCSLuaFile("mwc_iw5/gold_masks.lua")
    include("mwc_iw5/gold_masks.lua")
end
if file.Exists("mwc_iw3/camo_masks.lua", "LUA") then
    AddCSLuaFile("mwc_iw3/camo_masks.lua")
    include("mwc_iw3/camo_masks.lua")
end
if file.Exists("mwc_iw6/camo_masks.lua", "LUA") then
    AddCSLuaFile("mwc_iw6/camo_masks.lua")
    include("mwc_iw6/camo_masks.lua")
end
if file.Exists("mwc_iw6/gold_masks.lua", "LUA") then
    AddCSLuaFile("mwc_iw6/gold_masks.lua")
    include("mwc_iw6/gold_masks.lua")
end

ATTACHMENT.Base = "att_camo"
ATTACHMENT.Name = "MW2 Camo Base"
ATTACHMENT.Category = "Camos"
ATTACHMENT.CosmeticChange = true

if SERVER then return end

local camoMatCache = {}

local function vecToVMT(v, fallback)
    if v and (v.x ~= 0 or v.y ~= 0 or v.z ~= 0) then
        return string.format("[%.4f %.4f %.4f]", v.x, v.y, v.z)
    end
    return fallback
end

local function getOrCreateCamoMaterial(camoKey, detailTex, isGold, isIW6Gold, path, matName, mode, baseTex, goldBump, detailScaleOrSpec)
    local full = path .. matName
    local cacheId = "mwc_iw4_camo6_" .. camoKey .. "_" .. string.gsub(string.lower(full), "[^a-z0-9_]", "_")
    if camoMatCache[cacheId] then
        return "", "!" .. cacheId
    end

    local orig = Material(full)
    if not orig or orig:IsError() then return path, matName end

    local params
    if mode == "iw6_gold" then
        -- Authentic CoD: Ghosts Gold shader (mc_l_sm_r0c0q0n0s0l0_nfwpf):
        -- Full-body gold_detail_iw6_col + whiteout-blended (weapon_nml + gold_detail_iw6_nml) DXT5 normal
        -- with gold_detail_iw6_spc intensity in alpha + IW6 gloss $phongexponenttexture.
        params = {
            ["$basetexture"] = baseTex,
            ["$bumpmap"] = goldBump,
            ["$phong"] = "1",
            ["$phongexponenttexture"] = detailScaleOrSpec or "models/mwc/iw6_camos/gold_spec",
            ["$phongboost"] = "3.5",
            ["$phongalbedotint"] = "1",
            ["$phongtint"] = "[1.000 0.840 0.465]",
            ["$phongfresnelranges"] = "[0.5 0.8 1]",
            ["$envmap"] = "env_cubemap",
            ["$normalmapalphaenvmapmask"] = "1",
            ["$envmaptint"] = "[0.75 0.60 0.25]",
            ["$nocull"] = orig:GetInt("$nocull") == 1 and "1" or "0"
        }
    else
        local dScale = isGold and "1" or tostring(tonumber(detailScaleOrSpec) or 4)
        local origExpTex = orig:GetString("$phongexponenttexture")
        local hasOrigExpTex = (not isGold) and origExpTex and origExpTex ~= ""
        params = {
            ["$basetexture"] = baseTex,
            ["$detail"] = detailTex,
            ["$detailscale"] = dScale,
            ["$detailblendmode"] = mode == "cmask" and "4" or "2",
            ["$detailblendfactor"] = mode == "cmask" and "1" or (isGold and "0.85" or "0.72"),
            ["$phong"] = "1",
            ["$phongboost"] = isGold and (isIW6Gold and "3.5" or "4.5") or tostring(orig:GetFloat("$phongboost") or 0.45),
            ["$phongfresnelranges"] = isGold and (isIW6Gold and "[0.5 0.8 1]" or "[0.6 0.85 1]") or vecToVMT(orig:GetVector("$phongfresnelranges"), "[0.2 0.5 1]"),
            ["$phongtint"] = isGold and (isIW6Gold and "[1.000 0.840 0.465]" or "[1 0.82 0.36]") or vecToVMT(orig:GetVector("$phongtint"), "[1 1 1]"),
            ["$envmap"] = "env_cubemap",
            ["$envmaptint"] = isGold and (isIW6Gold and "[0.75 0.60 0.25]" or "[0.55 0.42 0.14]") or vecToVMT(orig:GetVector("$envmaptint"), "[0.01 0.01 0.01]"),
            ["$nocull"] = orig:GetInt("$nocull") == 1 and "1" or "0"
        }
        if isIW6Gold then
            params["$phongexponenttexture"] = "models/mwc/iw6_camos/gold_spec"
            params["$phongalbedotint"] = "1"
        elseif hasOrigExpTex then
            params["$phongexponenttexture"] = origExpTex
        else
            params["$phongexponent"] = isGold and "48" or tostring(orig:GetFloat("$phongexponent") or 24)
        end
        if not isGold and orig:GetInt("$phongalbedotint") == 1 then
            params["$phongalbedotint"] = "1"
        end
        if isGold and goldBump and goldBump ~= "" then
            params["$bumpmap"] = goldBump
            params["$normalmapalphaenvmapmask"] = "1"
        else
            local bump = orig:GetString("$bumpmap")
            if bump and bump ~= "" then
                params["$bumpmap"] = bump
            end
            if not isGold and orig:GetInt("$normalmapalphaenvmapmask") == 1 then
                params["$normalmapalphaenvmapmask"] = "1"
            end
        end
    end

    local illumMask = orig:GetString("$selfillummask")
    if illumMask and illumMask ~= "" then
        params["$selfillum"] = "1"
        params["$selfillummask"] = illumMask
        local illumTint = orig:GetVector("$selfillumtint")
        if illumTint and (illumTint.x ~= 0 or illumTint.y ~= 0 or illumTint.z ~= 0) then
            params["$selfillumtint"] = vecToVMT(illumTint, "[1 1 1]")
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
    local isIW6Gold = self.IW6Gold == true
    local entry
    if isIW6Gold and MWC_IW6_GOLD_OVERRIDES and MWC_IW6_GOLD_OVERRIDES[fullLower] ~= nil then
        if MWC_IW6_GOLD_OVERRIDES[fullLower] == false then return path, matName end
        entry = MWC_IW6_GOLD_OVERRIDES[fullLower]
    elseif isGold and MWC_IW4_GOLD_OVERRIDES and MWC_IW4_GOLD_OVERRIDES[fullLower] ~= nil then
        if MWC_IW4_GOLD_OVERRIDES[fullLower] == false then return path, matName end
        entry = MWC_IW4_GOLD_OVERRIDES[fullLower]
    else
        entry = MWC_IW4_CAMO_COVERAGE[fullLower]
    end
    if not entry then return path, matName end
    local detailTex = self.CamoTexPath or ("models/mwc/iw4_camos/" .. self.IW4CamoKey)
    return getOrCreateCamoMaterial(self.IW4CamoKey, detailTex, isGold, isIW6Gold, path, matName, entry[1], entry[2], entry[3], entry[4])
end
