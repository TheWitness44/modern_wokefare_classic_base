AddCSLuaFile()

local task = {}
task.Name = "Holster"
task.Flag = "Holstering"
task.Priority = 999 --priority over deploy, this should be highest

function task:CanBeSet(weapon)
    return true --always
end

function task:OnSet(weapon)
    --fork: no drop at all for a switch another add-on marks instant (the Classic CoD loadout's class melee tap: the
    --gun gives way to the melee weapon's swing at once, the melee weapon to the gun's quick raise after it)
    if hook.Run("MWBase_InstantHolster", weapon, weapon:GetNextWeapon()) == true then
        weapon:SetNextPrimaryFire(CurTime())
        weapon:RemoveFlag("CanSwitch")
        return
    end

    --fork: the quick drop (MW2's quickDropAnim on quickDropTime) for a switch another add-on marks quick (the Classic CoD
    --loadout's class melee weapon, sh_cod_class_melee.lua), on a gun that has one
    local seqIndex = "Holster"
    if weapon:GetAnimation("Holster_Quick") ~= nil
        and hook.Run("MWBase_QuickHolster", weapon, weapon:GetNextWeapon()) == true then
        seqIndex = "Holster_Quick"
    end

    weapon:PlayViewModelAnimation(seqIndex)
    weapon:SetNextPrimaryFire(CurTime() + weapon:GetAnimLength(seqIndex))
    weapon:RemoveFlag("CanSwitch")
end

function task:Think(weapon)
    if (CurTime() > weapon:GetNextPrimaryFire() && IsValid(weapon:GetNextWeapon())) then
        weapon:AddFlag("CanSwitch") --for holster

        if (CLIENT && IsFirstTimePredicted()) then 
            input.SelectWeapon(weapon:GetNextWeapon()) 
        elseif (SERVER && game.SinglePlayer()) then
            --weapon:GetOwner():SelectWeapon(weapon:GetNextWeapon():GetClass())
            weapon:GetOwner():SendLua("input.SelectWeapon(Entity("..weapon:GetNextWeapon():EntIndex().."))")
        end
    end

    --always return false, holster should be last thing we do
    return false
end

--fork: put away with no weapon to switch to (Holster(NULL): an IW4 Player Mechanics mantle), so the next raise takes the
--same gun out again in place (SWEP:Deploy, task_deploy)
function task:IsInPlace(weapon)
    return not IsValid(weapon:GetNextWeapon())
end

function task:SetupDataTables(weapon)
    weapon:CustomNetworkVar("Flag", "CanSwitch")
    weapon:CustomNetworkVar("Flag", "Holstering")
    weapon:CustomNetworkVar("Entity", "NextWeapon")
end

SWEP:RegisterTask(task)