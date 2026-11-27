-- Zombies in Spaceland's heroes' viewmodel arms as the player's hands (USER 2026-10-17: "the hero arms can just be
-- rigs ... I want the anims to still use C-Hands"). Each hero's arms (viewmodel_zmb_hero_*) are re-skinned onto the
-- ValveBiped helpers the pack's viewmodels carry for the player's c_hands (CoDTools/mwc_iw7_melee_20261017
-- build_hero_hands.py), so they bonemerge onto every gun the way c_hands do. They're Rig choices beside C_Hands
-- (mgbase_rig = the hero's Id); wherever the pack draws the C_Hands (mg_viewmodel, the quick knife, the offhand items)
-- the chosen hero's arms are drawn in their place.
AddCSLuaFile()
module("mwc_hero_hands", package.seeall)

local HANDS = {
    {Id = "iw7_rapper", Name = "IW Zombies: Rapper", Model = "models/weapons/mwc/c_arms_iw7_rapper.mdl"},
    {Id = "iw7_jock", Name = "IW Zombies: Jock", Model = "models/weapons/mwc/c_arms_iw7_jock.mdl"},
    {Id = "iw7_nerd", Name = "IW Zombies: Nerd", Model = "models/weapons/mwc/c_arms_iw7_nerd.mdl"},
    {Id = "iw7_valley_girl", Name = "IW Zombies: Valley Girl", Model = "models/weapons/mwc/c_arms_iw7_valley_girl.mdl"},
    {Id = "iw7_soldier", Name = "IW Zombies: Soldier", Model = "models/weapons/mwc/c_arms_iw7_soldier.mdl"}
}
-- the arms ship with the Infinite Warfare pack: without it there are no hero rigs
for i = #HANDS, 1, -1 do
    if not file.Exists(HANDS[i].Model, "GAME") then table.remove(HANDS, i) end
end
local BY_ID = {}
for _, hands in ipairs(HANDS) do
    BY_ID[hands.Id] = hands
end

-- the heroes' hands, for the Viewmodel panel's Rig list
function List()
    return HANDS
end

-- the hero hands a rig name stands for, or nil
function Get(id)
    return BY_ID[id]
end

if SERVER then return end

local cvRig

-- the chosen hero's hands model, or nil (C_Hands, or an MW rig)
function Model()
    cvRig = cvRig or GetConVar("mgbase_rig")
    local hands = cvRig and BY_ID[cvRig:GetString()]
    return hands and hands.Model or nil
end

-- dress a bonemerged hands entity as the player's hands: the chosen hero's arms, else the player's c_hands with their
-- skin and bodygroups (source: LocalPlayer():GetHands())
function Dress(ent, source)
    local model = Model()
    if model then
        if ent:GetModel() ~= model then ent:SetModel(model) end
        if ent:GetSkin() ~= 0 then ent:SetSkin(0) end
        return
    end
    local srcModel = source:GetModel()
    if ent:GetModel() ~= srcModel then ent:SetModel(srcModel) end
    local srcSkin = source:GetSkin()
    if ent:GetSkin() ~= srcSkin then ent:SetSkin(srcSkin) end
    for b = 0, source:GetNumBodyGroups() do
        local bg = source:GetBodygroup(b)
        if ent:GetBodygroup(b) ~= bg then
            ent:SetBodygroup(b, bg)
        end
    end
end
