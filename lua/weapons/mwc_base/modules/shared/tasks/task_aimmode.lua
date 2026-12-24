AddCSLuaFile()

local task = {}
task.Name = "AimMode"
task.Priority = 2
task.bCanAim = true
task.bCanBipod = true

local function hasAnim(weapon, anim)
    return anim ~= nil and weapon:GetAnimation(weapon:GetTranslatedAnimIndex(anim)) ~= nil
end

function task:CanSwitch(weapon)
    local hybrid = weapon:GetHybrid()
    if hybrid and hybrid.OnAnimation and not hybrid.AdsOnly then
        return true
    end

    return weapon:HasFlag("Aiming")
end

function task:CanBeSet(weapon)
	return self:CanSwitch(weapon)
        && weapon:CanChangeAimMode()
		&& weapon:GetHybrid()
        && !weapon:HasFlag("UsingUnderbarrel")
end

function task:OnSet(weapon)
    --fork: with a Ghosts variable zoom the aim mode key steps through the zoom stages instead
    local zoom = weapon:GetVariableZoom()
    if zoom then
        weapon:SetGhostsZoomLevel((weapon:GetGhostsZoomLevel() + 1) % #(zoom.FOVs || zoom.Magnifications))
        weapon:SetNextSecondaryFire(CurTime())
        weapon:SetNextPrimaryFire(CurTime() + zoom.Time)
        return
    end
    weapon:SetAimMode(weapon:GetAimMode() == 1 && 0 || 1)
    weapon:SetNextSecondaryFire(CurTime())
    
    if weapon:GetAimMode() == 0 then
        local anim = weapon:GetHybrid().OnAnimation
        if hasAnim(weapon, anim) then
            weapon:PlayViewModelAnimation(anim)
            weapon:SetNextPrimaryFire(CurTime() + weapon:GetAnimLength(anim))
        else
            weapon:SetNextPrimaryFire(CurTime() + weapon:GetAnimLength("Ads_Out"))
        end
    else
        local anim = weapon:GetHybrid().OffAnimation
        if hasAnim(weapon, anim) then
            weapon:PlayViewModelAnimation(anim)
            weapon:SetNextPrimaryFire(CurTime() + weapon:GetAnimLength(anim))
        else
            weapon:SetNextPrimaryFire(CurTime() + weapon:GetAnimLength("Ads_Out"))
        end
    end
end

function task:Think(weapon)
    if weapon:GetVariableZoom() then
        return CurTime() >= weapon:GetNextPrimaryFire()
    end
    local hybrid = weapon:GetHybrid()
    local elapsed = CurTime() - weapon:GetNextSecondaryFire()
    local total = weapon:GetNextPrimaryFire() - weapon:GetNextSecondaryFire()
    local anim = hybrid and (weapon:GetAimMode() == 0 and hybrid.OnAnimation or hybrid.OffAnimation)
    local delay = (hybrid and hasAnim(weapon, anim)) and (weapon:GetAimMode() == 0 and hybrid.OnSwitchDelay or hybrid.OffSwitchDelay) or 0
    local duration = (hybrid and hybrid.SwitchDuration) or math.min(math.max(total - delay, 0), 0.25)
    local delta = duration > 0 and math.Clamp((elapsed - delay) / duration, 0, 1) or (elapsed >= delay and 1 or 0)

    if (weapon:GetAimMode() > 0) then
        weapon:SetAimModeDelta(delta)
    else
        weapon:SetAimModeDelta(1 - delta)
    end

    return CurTime() >= weapon:GetNextPrimaryFire()
end

SWEP:RegisterTask(task)
