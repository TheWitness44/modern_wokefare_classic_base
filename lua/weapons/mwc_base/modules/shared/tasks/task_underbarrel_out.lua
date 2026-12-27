AddCSLuaFile()

local task = {}
task.Name = "UnderbarrelOut"
task.Priority = 5

function task:CanBeSet(weapon)
    return weapon:GetAnimation("Underbarrel_Off")
        && weapon:HasFlag("UsingUnderbarrel")
end

function task:OnSet(weapon)
    weapon:PlayViewModelAnimation("Underbarrel_Off")
    --fork: IW's alt switch lifts the hip spread to at least half (mwc_spread)
    mwc_spread.Raise(weapon, true)
    weapon:SetNextPrimaryFire(CurTime() + weapon:GetAnimLength("Underbarrel_Off"))
    --fork: with the round spent, WaW lowers the gun to swap (Underbarrel_Off_Empty), so the flag stays on until the
    --rifle is brought back up below
    if (weapon:GetTranslatedAnimIndex("Underbarrel_Off") == "Underbarrel_Off") then
        weapon:RemoveFlag("UsingUnderbarrel")
    end
end

function task:Think(weapon)
    if (CurTime() <= weapon:GetNextPrimaryFire()) then
        return false
    end

    if (weapon:HasFlag("UsingUnderbarrel")) then
        weapon:RemoveFlag("UsingUnderbarrel")
        weapon:PlayViewModelAnimation("Draw_Quick")
        weapon:SetNextPrimaryFire(CurTime() + weapon:GetAnimLength("Draw_Quick"))
        return false
    end

    return true
end

SWEP:RegisterTask(task) 