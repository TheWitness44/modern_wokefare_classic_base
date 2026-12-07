-- The spawn menu's server settings for admins (USER 2026-10-26: "the serverside options are not accessible by admins
-- in a server, only through the server console"). The Server Controls and Debug panels bind their controls to server
-- ConVars, and a client's console can't change a server's ConVar: only the server console, or a listen server's host,
-- could. Every control bound to one of these ConVars asks the server instead, which sets it for an admin, as
-- mwc_hitreg's settings do. The panels were also built once, for whoever was an admin at that moment; a player's group
-- can arrive after the spawn menu is built, so the controls are now enabled or disabled while the panel is shown.
AddCSLuaFile()
module("mwc_server_settings", package.seeall)

local MESSAGE = "mwc_server_setting"
local MAX_VALUE_LENGTH = 64
local EDIT_WINDOW = 1
local EDIT_BUDGET = 32

-- the only ConVars a request may set
local CONVARS = {
    mgbase_sv_pvpdamage = true,
    mgbase_sv_pvedamage = true,
    mgbase_sv_recoil = true,
    mgbase_sv_accuracy = true,
    mgbase_sv_range = true,
    mgbase_sv_flinch = true,
    mgbase_sv_quickmelee = true,
    mgbase_sv_insane_commando_lunge = true,
    mgbase_sv_ghosts_dualrender = true,
    mgbase_sv_scope_glint = true,
    mgbase_sv_tacstance = true,
    mgbase_sv_aimassist = true,
    mgbase_sv_projectile_nearmiss = true,
    mgbase_sv_ghosts_nearmiss = true,
    mgbase_sv_breathing = true,
    mgbase_sv_customization = true,
    mgbase_sv_save_attachments = true,
    mgbase_sv_save_firemode = true,
    mgbase_sv_customization_limit = true,
    mgbase_sv_firstdraws = true,
    mgbase_sv_sprintreloads = true,
    mgbase_sv_sprintgcal = true,
    mgbase_sv_npc_weapons = true,
    mgbase_sv_npc_weapon_class = true,
    mgbase_sv_npc_damage = true,
    mgbase_sv_npc_spread = true,
    mgbase_sv_npc_weapon_drops = true,
    mgbase_sv_npc_restrict_mode = true,
    mgbase_sv_npc_dmg_mode = true,
    mgbase_sv_npc_allow_class_ar = true,
    mgbase_sv_npc_allow_class_smg = true,
    mgbase_sv_npc_allow_class_lmg = true,
    mgbase_sv_npc_allow_class_shotgun = true,
    mgbase_sv_npc_allow_class_sniper = true,
    mgbase_sv_npc_allow_class_pistol = true,
    mgbase_sv_npc_allow_class_launcher = true,
    mgbase_sv_npc_allow_ammo_ar2 = true,
    mgbase_sv_npc_allow_ammo_smg1 = true,
    mgbase_sv_npc_allow_ammo_pistol = true,
    mgbase_sv_npc_allow_ammo_357 = true,
    mgbase_sv_npc_allow_ammo_buckshot = true,
    mgbase_sv_npc_allow_ammo_sniper = true,
    mgbase_sv_npc_allow_ammo_explosive = true,
    mgbase_sv_npc_dmg_class_ar = true,
    mgbase_sv_npc_dmg_class_smg = true,
    mgbase_sv_npc_dmg_class_lmg = true,
    mgbase_sv_npc_dmg_class_shotgun = true,
    mgbase_sv_npc_dmg_class_sniper = true,
    mgbase_sv_npc_dmg_class_pistol = true,
    mgbase_sv_npc_dmg_class_launcher = true,
    mgbase_sv_npc_dmg_ammo_ar2 = true,
    mgbase_sv_npc_dmg_ammo_smg1 = true,
    mgbase_sv_npc_dmg_ammo_pistol = true,
    mgbase_sv_npc_dmg_ammo_357 = true,
    mgbase_sv_npc_dmg_ammo_buckshot = true,
    mgbase_sv_npc_dmg_ammo_sniper = true,
    mgbase_sv_npc_dmg_ammo_explosive = true,
    mgbase_debug_range = true,
    mgbase_debug_projectiles = true,
    mgbase_debug_hitreg = true,
    mgbase_debug_mag = true
}

function CanEdit(ply)
    return IsValid(ply) and (game.SinglePlayer() or ply:IsAdmin())
end

if SERVER then
    util.AddNetworkString(MESSAGE)

    local edits = setmetatable({}, {__mode = "k"})

    local function withinBudget(ply)
        local now = RealTime()
        local entry = edits[ply]
        if entry == nil or entry.resetAt <= now then
            entry = {resetAt = now + EDIT_WINDOW, left = EDIT_BUDGET}
            edits[ply] = entry
        end
        entry.left = entry.left - 1
        return entry.left >= 0
    end

    net.Receive(MESSAGE, function(_, ply)
        local name, value = net.ReadString(), net.ReadString()
        if not CONVARS[name] or #value > MAX_VALUE_LENGTH or not CanEdit(ply) or not withinBudget(ply) then return end
        local convar = GetConVar(name)
        if convar then convar:SetString(value) end
    end)

    return
end

function Request(name, value)
    net.Start(MESSAGE)
    net.WriteString(name)
    net.WriteString(tostring(value))
    net.SendToServer()
end

local function requestValue(self, value)
    Request(self.m_strConVar, value)
end

-- DForm:ComboBox writes its ConVar in OnSelect rather than through ConVarChanged
local function requestChoice(self, _, value, data)
    Request(self.m_strConVar, data or value)
end

-- the ConVar a control shows: its own, or a slider's (DNumSlider keeps it on its scratch and text box)
local function boundConVar(control)
    if control.ClassName == "DNumSlider" and IsValid(control.TextArea) then return control.TextArea.m_strConVar end
    return control.m_strConVar
end

-- Routes a built panel's controls bound to these ConVars through the server, and keeps them (with gateAll, every
-- ConVar control in the panel: the Debug panel's own client ConVars too) enabled only for an admin.
function Route(panel, gateAll)
    local gated = {}

    local function walk(parent)
        for _, child in ipairs(parent:GetChildren()) do
            if child.m_strConVar and CONVARS[child.m_strConVar] then
                child.ConVarChanged = requestValue
                if child.ClassName == "DComboBox" then child.OnSelect = requestChoice end
            end
            local name = boundConVar(child)
            if name and (gateAll or CONVARS[name]) then gated[#gated + 1] = child end
            walk(child)
        end
    end
    walk(panel)

    local baseThink = panel.Think
    local editable
    function panel:Think(...)
        if baseThink then baseThink(self, ...) end
        local allowed = CanEdit(LocalPlayer())
        if allowed == editable then return end
        editable = allowed
        for _, control in ipairs(gated) do
            if IsValid(control) then control:SetEnabled(allowed) end
        end
    end
end
