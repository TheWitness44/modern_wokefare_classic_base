-- Selectable ValveBiped c_arms viewmodel rigs for MWC.
-- Any addon can register a standalone c_arms model (bonemerged onto every MWC weapon, quick-knife,
-- and offhand viewmodel the same way player c_hands are) either by:
--   1) Dropping a .lua file into lua/weapons/mwc_base/modules/rigs/ defining HAND_RIG = { Name, Model, [Skins] }, or
--   2) Calling mwc_hand_rigs.Register(id, { Name = "...", Model = "models/...", Skins = { ... } })
AddCSLuaFile()
module("mwc_hand_rigs", package.seeall)

local RIGS = {}
local BY_ID = {}

function Register(id, dataOrName, model, skins)
    if not isstring(id) or id == "" then return false end

    local entry
    if istable(dataOrName) then
        entry = {
            Id = id,
            Name = dataOrName.Name or id,
            Model = dataOrName.Model,
            Skins = istable(dataOrName.Skins) and table.Copy(dataOrName.Skins) or nil,
            Bodygroups = dataOrName.Bodygroups
        }
    else
        entry = {
            Id = id,
            Name = dataOrName or id,
            Model = model,
            Skins = istable(skins) and table.Copy(skins) or nil
        }
    end

    if not isstring(entry.Model) or entry.Model == "" then return false end
    if not file.Exists(entry.Model, "GAME") then return false end

    local existing = BY_ID[id]
    if existing then
        existing.Name = entry.Name
        existing.Model = entry.Model
        existing.Skins = entry.Skins
        existing.Bodygroups = entry.Bodygroups
        return true
    end

    RIGS[#RIGS + 1] = entry
    BY_ID[id] = entry
    return true
end

function List()
    return RIGS
end

function Get(id)
    return BY_ID[id]
end

if SERVER then return end

local cvRig
local cvRigSkin

function Active()
    cvRig = cvRig or GetConVar("mwc_rig")
    return cvRig and BY_ID[cvRig:GetString()] or nil
end

function Model()
    local rig = Active()
    return rig and rig.Model or nil
end

local function applyBodygroups(ent, bodygroups)
    if isstring(bodygroups) then
        ent:SetBodyGroups(bodygroups)
        return
    end
    for b = 0, ent:GetNumBodyGroups() - 1 do
        local want = istable(bodygroups) and bodygroups[b] or 0
        if ent:GetBodygroup(b) ~= want then
            ent:SetBodygroup(b, want)
        end
    end
end

-- Dress a bonemerged hands entity with the chosen c_arms rig, or the player's own c_hands.
function Dress(ent, source)
    local rig = Active()
    if rig then
        local skin = 0
        if rig.Skins and #rig.Skins > 0 then
            cvRigSkin = cvRigSkin or GetConVar("mwc_rig_skin")
            if cvRigSkin then
                skin = math.Clamp(cvRigSkin:GetInt(), 0, #rig.Skins - 1)
            end
        end
        if ent.m_DressedRig == rig and ent.m_DressedSkin == skin and ent.m_DressedModel == rig.Model then
            return
        end
        if ent:GetModel() ~= rig.Model then ent:SetModel(rig.Model) end
        if ent:GetSkin() ~= skin then ent:SetSkin(skin) end
        applyBodygroups(ent, rig.Bodygroups)
        ent.m_DressedRig = rig
        ent.m_DressedSkin = skin
        ent.m_DressedModel = rig.Model
        ent.m_DressedSource = nil
        return
    end

    if not IsValid(source) then return end
    local now = RealTime()
    if ent.m_DressedRig == nil and ent.m_DressedSource == source and now < (ent.m_DressedNextSync or 0) then
        return
    end
    ent.m_DressedRig = nil
    ent.m_DressedSource = source
    ent.m_DressedNextSync = now + 0.25

    local srcModel = source:GetModel()
    if ent.m_DressedModel ~= srcModel or ent:GetModel() ~= srcModel then
        ent:SetModel(srcModel)
        ent.m_DressedModel = srcModel
    end
    local srcSkin = source:GetSkin()
    if ent.m_DressedSkin ~= srcSkin or ent:GetSkin() ~= srcSkin then
        ent:SetSkin(srcSkin)
        ent.m_DressedSkin = srcSkin
    end
    for b = 0, source:GetNumBodyGroups() - 1 do
        local bg = source:GetBodygroup(b)
        if ent:GetBodygroup(b) ~= bg then
            ent:SetBodygroup(b, bg)
        end
    end
end
