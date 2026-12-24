AddCSLuaFile()
require("mwc_quick_knife")

--fork: the quick knife (Ghosts' or MW2's, mwc_sv_quickmelee), the melee bind on the guns mwc_quick_knife.Uses picks
--(the classic pack's, and any that set SWEP.QuickKnife = true); the rest keep MW Base's bash (task_melee)
local task = {}
task.Name = "QuickKnife"
task.Priority = 254
task.Flag = "Meleeing"

function task:CanBeSet(weapon)
    return mwc_quick_knife.Uses(weapon) and weapon:CanMelee()
end

function task:OnSet(weapon)
    mwc_quick_knife.Start(weapon)
end

function task:Think(weapon)
    weapon:SetCone(weapon:GetConeMax())
    return mwc_quick_knife.Think(weapon)
end

function task:OnInterrupted(weapon, nextTask)
    mwc_quick_knife.Stop(weapon)
end

function task:SetupDataTables(weapon)
    weapon:CustomNetworkVar("Flag", "Meleeing")
    weapon:CustomNetworkVar("Int", "QuickKnifeState")
    weapon:CustomNetworkVar("Entity", "QuickKnifeTarget")
    weapon:CustomNetworkVar("Float", "QuickKnifeStart")
    weapon:CustomNetworkVar("Float", "QuickKnifeContact")
    weapon:CustomNetworkVar("Float", "QuickKnifeSwingEnd")
    weapon:CustomNetworkVar("Float", "QuickKnifeEnd")
    --fork: MW2's charge: its yaw and distance from the press
    weapon:CustomNetworkVar("Float", "QuickKnifeYaw")
    weapon:CustomNetworkVar("Float", "QuickKnifeDist")
    --fork: the Insane Commando Lunge's landing (zero once the warp is done)
    weapon:CustomNetworkVar("Vector", "QuickKnifeWarp")
end

SWEP:RegisterTask(task)
