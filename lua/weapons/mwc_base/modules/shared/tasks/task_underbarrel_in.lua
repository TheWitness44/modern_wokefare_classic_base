AddCSLuaFile()

local task = {}
task.Name = "UnderbarrelIn"
task.Priority = 5

function task:CanBeSet(weapon)
    return weapon.Secondary != nil
        && weapon.Secondary.ClipSize != nil && weapon.Secondary.ClipSize > 0
        && weapon.Secondary.Ammo != nil
        && weapon:GetUnderbarrel() != nil --an underbarrel attachment must actually be mounted
        && weapon:GetAnimation("Underbarrel_On")
        && !weapon:HasFlag("UsingUnderbarrel")
        --fork: a launcher loaded by fitting its grenade needs one to fit
        && (!weapon.Secondary.LoadedByFitting || weapon:Clip2() > 0 || weapon:Ammo2() > 0)
end

function task:OnSet(weapon)
    weapon:PlayViewModelAnimation("Underbarrel_On")
    --fork: IW's alt switch lifts the hip spread to at least half (mwc_spread)
    mwc_spread.Raise(weapon, true)
    weapon:SetNextPrimaryFire(CurTime() + weapon:GetAnimLength("Underbarrel_On"))
end

function task:Think(weapon)
    if (CurTime() > weapon:GetNextPrimaryFire()) then
        weapon:AddFlag("UsingUnderbarrel")
        --fork: WaW's rifle grenade is loaded by fitting it, so one taken off spent goes back on ready to fire
        if (weapon.Secondary.LoadedByFitting and weapon:Clip2() <= 0 and weapon:Ammo2() > 0) then
            weapon:SetClip2(1)
            weapon:GetOwner():SetAmmo(weapon:Ammo2() - 1, weapon:GetSecondaryAmmoType())
        end
        return true
    end

    return false
end

function task:SetupDataTables(weapon)
    weapon:CustomNetworkVar("Flag", "UsingUnderbarrel")
end

SWEP:RegisterTask(task) 