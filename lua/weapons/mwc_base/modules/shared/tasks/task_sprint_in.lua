AddCSLuaFile()

local task = {}
task.Name = "SprintIn"
task.Flag = "Sprinting"
task.Priority = 6

function task:CanBeSet(weapon)
    local owner = weapon:GetOwner()
    local bCanSwimSprint = weapon.CanFireUnderwater and owner:WaterLevel() == 3
    return owner:KeyDown(IN_SPEED)
        and weapon:IsOwnerMoving()
        and weapon:CanSprint()
        and (owner:IsOnGround() or bCanSwimSprint)
        and not owner:Crouching()
        --fork: sprint is held breath while aiming, as in CoD, and the ADS key blocks it too: Think tries SprintIn
        --before AimLogic, so pressing both on one tick would start a sprint that ADS can't end (pressing ADS mid-sprint
        --ends it)
        and not weapon:HasFlag("Aiming")
        and not owner:KeyDown(IN_ATTACK2)
end

function task:OnSet(weapon)
    weapon:PlayerGesture(GESTURE_SLOT_ATTACK_AND_RELOAD, 0)
    weapon:PlayViewModelAnimation("Sprint_In")
end

function task:Think(weapon)
    if not task:CanBeSet(weapon) then
        weapon:TrySetTask("SprintOut")
        return true
    end

    return false
end

function task:SetupDataTables(weapon)
    weapon:CustomNetworkVar("Flag", "Sprinting")
end

SWEP:RegisterTask(task)
