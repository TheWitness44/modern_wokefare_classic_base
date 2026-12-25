AddCSLuaFile()

AddCSLuaFile("shared.lua")
AddCSLuaFile("cl_init.lua")

--modules
AddCSLuaFile("modules/shared/sh_think.lua")
AddCSLuaFile("modules/shared/sh_sprint_behaviour.lua")
AddCSLuaFile("modules/shared/sh_datatables.lua")
AddCSLuaFile("modules/shared/sh_aim_behaviour.lua")
AddCSLuaFile("modules/shared/sh_reload_behaviour.lua")
AddCSLuaFile("modules/shared/sh_melee_behaviour.lua")
AddCSLuaFile("modules/shared/sh_firemode_behaviour.lua")
AddCSLuaFile("modules/shared/sh_primaryattack_behaviour.lua")
AddCSLuaFile("modules/shared/sh_holdtypes.lua")
AddCSLuaFile("modules/shared/sh_customization.lua")
--AddCSLuaFile("modules/client/cl_anim_think.lua")
AddCSLuaFile("modules/client/cl_calcview.lua")
--AddCSLuaFile("modules/client/cl_calcviewmodelview.lua")
--AddCSLuaFile("modules/client/cl_viewmodel_render.lua")
AddCSLuaFile("modules/client/cl_worldmodel_render.lua")
--AddCSLuaFile("modules/client/cl_viewmodel_blur.lua")
--AddCSLuaFile("modules/client/cl_rigs.lua")
AddCSLuaFile("modules/client/cl_hud.lua")
AddCSLuaFile("modules/client/cl_spawnmenu.lua")
AddCSLuaFile("modules/client/cl_new_customizemenu.lua")
--fork: a module only client files require never runs on the server, so its own AddCSLuaFile() never sends it (and
--singleplayer reads it from disk, so only a server shows it missing): the customize menu's
AddCSLuaFile("includes/modules/mwc_ghosts_ui.lua")
--and the pistols' slide lock (mwc_iw4/gun.lua, mwc_iw4/akimbo.lua, mwc_beretta)
AddCSLuaFile("includes/modules/mwc_slidelock.lua")

include("shared.lua")

util.AddNetworkString("mwc_tpanim")
util.AddNetworkString("mwc_customize_att")
util.AddNetworkString("mwc_fire_tracer")

concommand.Add("mwc_reloadatts", function(p)
    if (!p:IsSuperAdmin()) then
        return
    end

    --fork: the loader is autorun/mwc_loader.lua since the namespace split
    include("autorun/mwc_loader.lua")
    p:SendLua("include('autorun/mwc_loader.lua')")
end)

net.Receive("mwc_customize_att", function(len, ply)
    local slotIndex = net.ReadInt(32)
    local attIndex = net.ReadInt(32)
    local weapon = net.ReadEntity()

    if (!GetConVar("mwc_sv_customization"):GetBool()) then
        return
    end

    if (IsValid(weapon)) then
        if (weapon:GetOwner() != ply) then
            return
        end

        if (weapon.m_LastRestored != nil && CurTime() <= weapon.m_LastRestored + 1) then
            return
        end
        
        if not weapon.IsMWCBase and not weapons.IsBasedOn(weapon:GetClass(), "mwc_base") then
            return
        end

        if (weapon.Customization[slotIndex] == nil) then 
            return 
        end

        if (weapon:GetAttachmentInUseForSlot(slotIndex).ClassName == weapon.Customization[slotIndex][attIndex]) then
            attIndex = 1
        end

        weapon:CreateAttachmentEntity(weapon.Customization[slotIndex][attIndex])
    end
end)
