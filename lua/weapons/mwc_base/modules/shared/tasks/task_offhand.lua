AddCSLuaFile()
require("mwc_offhand")

--fork: Modern Warfare 2's offhand (mwc_offhand): the lethal / tactical buttons throw or use equipment without
--leaving the gun. Started from the gun's Think (mwc_offhand.Update); a press while the gun comes back up restarts it.
--Above the melee / quick knife (254) and Customize (255): MW2 cuts whatever the gun is doing for it, and nothing but a
--holster (the ladder's, a mantle's) cuts it
local task = {}
task.Name = "Offhand"
task.Priority = 256
task.Flag = "Offhanding"

function task:CanBeSet(weapon)
    return weapon.m_OffhandPending ~= nil
end

function task:OnSet(weapon)
    mwc_offhand.Start(weapon)
end

function task:Think(weapon)
    weapon:SetCone(weapon:GetConeMax())
    return mwc_offhand.Think(weapon)
end

function task:OnInterrupted(weapon, nextTask)
    mwc_offhand.Stop(weapon)
end

function task:SetupDataTables(weapon)
    weapon:CustomNetworkVar("Flag", "Offhanding")
    weapon:CustomNetworkVar("Int", "OffhandState")
    weapon:CustomNetworkVar("Int", "OffhandItem")
    weapon:CustomNetworkVar("Int", "OffhandSlot")
    weapon:CustomNetworkVar("Float", "OffhandStart")
    weapon:CustomNetworkVar("Float", "OffhandEnd")
    weapon:CustomNetworkVar("Float", "OffhandFuse")
    weapon:CustomNetworkVar("Bool", "OffhandThrowback")
    weapon:CustomNetworkVar("Bool", "OffhandReleased")
end

SWEP:RegisterTask(task)
