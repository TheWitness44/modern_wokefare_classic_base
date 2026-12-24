AddCSLuaFile()

local task = {}
task.Name = "SprintOut"
task.Priority = 6

function task:CanBeSet(weapon)
    return weapon:HasFlag("Sprinting")
end

function task:OnSet(weapon)
    weapon:RemoveFlag("Sprinting")
    weapon:PlayViewModelAnimation("Sprint_Out")
    weapon:SetNextPrimaryFire(CurTime() + weapon:GetAnimLength("Sprint_Out"))
end

function task:Think(weapon)
    return CurTime()
end

SWEP:RegisterTask(task)