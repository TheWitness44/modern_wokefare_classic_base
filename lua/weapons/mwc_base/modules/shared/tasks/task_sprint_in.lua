AddCSLuaFile()

local task = {}
task.Name = "SprintIn"
task.Flag = "Sprinting"
task.Priority = 6

function task:CanBeSet(weapon)
    return weapon:GetOwner():KeyDown(IN_SPEED)
        && weapon:IsOwnerMoving()
        && weapon:CanSprint()
		&& weapon:GetOwner():IsOnGround()
        && !weapon:GetOwner():Crouching()
        --fork: sprint is held breath while aiming, as in CoD, and the ADS key blocks it too: Think tries SprintIn
        --before AimLogic, so pressing both on one tick would start a sprint that ADS can't end (pressing ADS mid-sprint
        --ends it)
        && !weapon:HasFlag("Aiming")
        && !weapon:GetOwner():KeyDown(IN_ATTACK2)
end

function task:CanSuperSprint(weapon)
    local sfr = weapon:GetNextSecondaryFire()
    return weapon:GetAnimation("Super_Sprint_In") && (sfr < 0 || CurTime() < sfr) && weapon:GetOwner():KeyDown(IN_FORWARD)
end

--fork: the classic CoD guns have no tactical sprint, their Super_Sprint clips are the plain ones (Base aliases), so
--switching only flips the flag: replaying the sprint in 3 s into every sprint, and on each forward key change, threw
--the gun back up mid-run (USER 2026-10-26, the Widowmaker)
local function sameClip(weapon, a, b)
    local animA, animB = weapon:GetAnimation(a), weapon:GetAnimation(b)
    if !animA || !animB || !animA.Sequences || !animB.Sequences || #animA.Sequences != #animB.Sequences then
        return false
    end

    for i, sequence in ipairs(animA.Sequences) do
        if sequence != animB.Sequences[i] then return false end
    end

    return true
end

function task:SetSuperSprint(weapon, toSet, starting)
    local play = starting || !sameClip(weapon, "Super_Sprint_In", "Sprint_In")

    if toSet then
        if play then weapon:PlayViewModelAnimation("Super_Sprint_In") end
        weapon:SetNextSecondaryFire(CurTime() + 3)
        weapon:AddFlag("SuperSprint")
    else
        if play then weapon:PlayViewModelAnimation("Sprint_In") end
        weapon:RemoveFlag("SuperSprint")
    end
end

function task:OnSet(weapon)
    weapon:PlayerGesture(GESTURE_SLOT_ATTACK_AND_RELOAD, 0)
    weapon:SetNextSecondaryFire(-1)
    self:SetSuperSprint(weapon, false, true)

    if weapon:GetOwner():GetInfoNum("mgbase_tacsprint", 1) > 1 && CurTime() < weapon:GetSprintTap() && weapon:GetOwner():KeyDown(IN_FORWARD) then
        self:SetSuperSprint(weapon, true)
    end

    weapon:SetSprintTap(CurTime() + 0.3)
end

function task:Think(weapon)
    if !task:CanBeSet(weapon) then
        weapon:TrySetTask("SprintOut")
        return true
    end

    if self:CanSuperSprint(weapon) && !weapon:HasFlag("SuperSprint") && weapon:GetOwner():GetInfoNum("mgbase_tacsprint", 1) == 1 then
        self:SetSuperSprint(weapon, true)
    elseif !self:CanSuperSprint(weapon) && weapon:HasFlag("SuperSprint") then
        self:SetSuperSprint(weapon, false)
    end

    return false
end

function task:SetupDataTables(weapon)
    weapon:CustomNetworkVar("Flag", "Sprinting")
    weapon:CustomNetworkVar("Flag", "SuperSprint")
    weapon:CustomNetworkVar("Float", "SprintTap")
end

SWEP:RegisterTask(task)