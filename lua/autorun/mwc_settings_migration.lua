AddCSLuaFile()

--fork: MWC's settings and binds were called mgbase_*, the same names as stock MW Base's, so with both installed they
--overwrote each other (and the first addon to load set the defaults and limits). They are mwc_* now. Once per realm,
--after everything has made its settings, a setting still at MWC's default takes the value the player had saved under
--the old name. Creating the old name reads the value the game archived for it; with MW Base installed it already
--exists, and is left as MW Base made it.
local OLD_NAMES = {
    "aimassist", "autoreload", "binds_customize", "binds_doubletap_delay", "binds_firemode", "binds_holdbreath",
    "binds_holster", "binds_inspect", "binds_melee", "binds_nightvision", "binds_safety", "binds_switchsights",
    "binds_underbarrel", "cl_contextual_lean", "cl_scope_2d", "debug_crosshair",
    "debug_freeview", "debug_hitreg", "debug_mag", "debug_projectiles", "debug_range", "debug_vmrender",
    "debug_wmrender", "fx_blur", "fx_bullet_dlight", "fx_debris", "fx_dualrender_hz", "fx_laser_weaponcolor",
    "fx_vmfov", "fx_vmfov_ads", "fx_vmposx", "fx_vmposy", "fx_vmposz", "gloves", "gloves_skin", "hud_controls",
    "hud_firemode", "hud_xhair", "hud_xhaircolor", "hud_xhairdot", "manualrechamber", "precacheatts",
    "presetspawnmethod", "quickmelee_hero", "rig", "rig_skin", "save_firemode", "sensitivity_ads",
    "sv_accuracy", "sv_aimassist", "sv_breathing", "sv_customization",
    "sv_customization_limit", "sv_firstdraws", "sv_flinch", "sv_ghosts_body_tolerance", "sv_ghosts_dualrender",
    "sv_ghosts_nearmiss", "sv_ghosts_rewind_ms", "sv_hitreg", "sv_insane_commando_lunge", "sv_npc_allow_ammo_357",
    "sv_npc_allow_ammo_ar2", "sv_npc_allow_ammo_buckshot", "sv_npc_allow_ammo_explosive",
    "sv_npc_allow_ammo_pistol", "sv_npc_allow_ammo_smg1", "sv_npc_allow_ammo_sniper", "sv_npc_allow_class_ar",
    "sv_npc_allow_class_launcher", "sv_npc_allow_class_lmg", "sv_npc_allow_class_pistol",
    "sv_npc_allow_class_shotgun", "sv_npc_allow_class_smg", "sv_npc_allow_class_sniper", "sv_npc_damage",
    "sv_npc_dmg_ammo_357", "sv_npc_dmg_ammo_ar2", "sv_npc_dmg_ammo_buckshot", "sv_npc_dmg_ammo_explosive",
    "sv_npc_dmg_ammo_pistol", "sv_npc_dmg_ammo_smg1", "sv_npc_dmg_ammo_sniper", "sv_npc_dmg_class_ar",
    "sv_npc_dmg_class_launcher", "sv_npc_dmg_class_lmg", "sv_npc_dmg_class_pistol", "sv_npc_dmg_class_shotgun",
    "sv_npc_dmg_class_smg", "sv_npc_dmg_class_sniper", "sv_npc_dmg_mode", "sv_npc_restrict_mode", "sv_npc_spread",
    "sv_npc_weapon_class", "sv_npc_weapon_drops", "sv_npc_weapons", "sv_projectile_nearmiss", "sv_pvedamage",
    "sv_pvpdamage", "sv_quickmelee", "sv_range", "sv_recoil", "sv_save_attachments", "sv_scope_glint",
    "sv_sprintgcal", "sv_sprintreloads", "toggleaim", "underbarrelswitch",
}

local function migrate()
    local marker = "mwc/settings_migrated_" .. (SERVER and "server" or "client") .. ".txt"
    if file.Exists(marker, "DATA") then return end

    local moved = 0
    for _, suffix in ipairs(OLD_NAMES) do
        local new = GetConVar("mwc_" .. suffix)
        --server settings on the server, the player's own on the client (one list of convars in singleplayer)
        local serverSide = new ~= nil and (new:IsFlagSet(FCVAR_REPLICATED) or string.StartWith(suffix, "sv_"))
        if new == nil or serverSide ~= (SERVER == true) then continue end

        local old = GetConVar("mgbase_" .. suffix) or CreateConVar("mgbase_" .. suffix, new:GetDefault(), FCVAR_ARCHIVE)
        if old ~= nil and old:GetString() ~= old:GetDefault() and new:GetString() == new:GetDefault()
            and old:GetString() ~= new:GetString() then
            --a setting made by the other realm's Lua can't be set from here with SetString; the console can
            if not pcall(new.SetString, new, old:GetString()) then RunConsoleCommand("mwc_" .. suffix, old:GetString()) end
            moved = moved + 1
        end
    end

    file.CreateDir("mwc")
    file.Write(marker, moved .. " settings carried over from mgbase_* on " .. os.date("%Y-%m-%d"))
end

local function mapRenamedClass(cls)
    if not isstring(cls) or not string.StartWith(cls, "mg_") then return nil end
    local renamed = "mwc_" .. string.sub(cls, 4)
    if weapons.GetStored(renamed) ~= nil then
        return renamed
    end
    return nil
end

local function migrateJsonMapKeys(path, globalTbl)
    if not file.Exists(path, "DATA") then return 0 end
    local data = util.JSONToTable(file.Read(path, "DATA") or "")
    if not istable(data) then return 0 end

    local moves = {}
    for cls, val in pairs(data) do
        local renamed = mapRenamedClass(cls)
        if renamed ~= nil then
            moves[#moves + 1] = {old = cls, new = renamed, val = val}
        end
    end
    if #moves == 0 then return 0 end

    for i = 1, #moves do
        local m = moves[i]
        if data[m.new] == nil then
            data[m.new] = m.val
        end
        data[m.old] = nil
        if istable(globalTbl) then
            if globalTbl[m.new] == nil then
                globalTbl[m.new] = m.val
            end
            globalTbl[m.old] = nil
        end
    end

    file.Write(path, util.TableToJSON(data, true))
    return #moves
end

local function migrateClassNames()
    local marker = "mwc/migrated_mg_to_mwc_classes_" .. (SERVER and "server" or "client") .. ".txt"
    if file.Exists(marker, "DATA") then return end

    local moved = 0
    if SERVER then
        local cv = GetConVar("mwc_sv_npc_weapon_class")
        local renamed = cv and mapRenamedClass(cv:GetString()) or nil
        if renamed ~= nil then
            cv:SetString(renamed)
            moved = moved + 1
        end
    else
        moved = moved + migrateJsonMapKeys("mwc/favorites.json", rawget(_G, "MWC_FAVORITES"))
        moved = moved + migrateJsonMapKeys("mwc/selected_presets.json", rawget(_G, "MWC_SELECTED_PRESETS"))
        moved = moved + migrateJsonMapKeys("mwc/saved_attachments.json", rawget(_G, "MWC_SAVED_ATTACHMENTS"))

        local presets = rawget(_G, "MWC_PRESETS")
        for _, name in ipairs(file.Find("mwc/presets/*.json", "DATA") or {}) do
            local path = "mwc/presets/" .. name
            local preset = util.JSONToTable(file.Read(path, "DATA") or "")
            if istable(preset) then
                local renamed = mapRenamedClass(preset.SWEP)
                if renamed ~= nil then
                    preset.SWEP = renamed
                    file.Write(path, util.TableToJSON(preset, true))
                    local id = string.StripExtension(name)
                    if istable(presets) and istable(presets[id]) then
                        presets[id].SWEP = renamed
                    end
                    moved = moved + 1
                end
            end
        end
    end

    file.CreateDir("mwc")
    file.Write(marker, moved .. " weapon class references carried over from mg_* to mwc_* on " .. os.date("%Y-%m-%d"))
end

hook.Add("InitPostEntity", "MWC_SettingsMigration", function()
    migrate()
    migrateClassNames()
end)
