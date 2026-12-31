AddCSLuaFile()

local task = {}
task.Name = "PrimaryFire"
task.Priority = 3
task.bCanAim = true
task.bCanBipod = true

function task:CanBeSet(weapon)
    if !weapon:GetAnimation("Rechamber") && !weapon:HasFlag("Rechambered") && !weapon:IsEmpty() then
        weapon:AddFlag("Rechambered")
    end

    return self:CanContinueFire(weapon)
end

function task:GetBurstRounds(weapon)
    return weapon.Primary.BurstRounds || 1
end

function task:GetBurstDelay(weapon)
    local delay = weapon.Primary.BurstDelay
    return delay && delay * mwc_perks.FireScale(weapon:GetOwner()) || weapon:GetPrimaryDelay()
end

function task:ShouldAutoFire(weapon)
    return weapon.Primary.Automatic || self:GetBurstRounds(weapon) > 1
end

function task:ShouldContinueToFire(weapon)
    return (self:GetBurstRounds(weapon) > 1 && weapon:GetBurstRounds() > 0)
        || (weapon.Primary.Automatic && weapon:GetOwner():KeyDown(IN_ATTACK))
        || (weapon.UseLauncherLogic)
end

function task:HasReachedMaxBurstRounds(weapon)
    return weapon:GetBurstRounds() >= self:GetBurstRounds(weapon) || weapon:IsEmpty()
end

function task:CanContinueFire(weapon)
    local check = weapon["CanFireNow"]
    if check and not check(weapon) then return false end
    local due
    if self:ShouldAutoFire(weapon) then
        due = weapon:GetNextPrimaryFire() <= CurTime() + FrameTime()
    else
        due = CurTime() >= weapon:GetNextPrimaryFire()
    end
    return !weapon:IsEmpty()
    && due
    && weapon:HasFlag("Rechambered")
    && (!weapon.UseLauncherLogic || weapon:GetAimDelta() > 0.95)
end

function task:IsBottomless(weapon)
    return weapon:GetMaxClip1() < 0
end

function task:OnSet(weapon)
    local delay = weapon:GetPrimaryDelay()
    local clip1 = weapon:Clip1()
    local ammo1 = weapon:Ammo1()
    
    if !weapon.Primary.Automatic then
        weapon:RemoveFlag("AutoFire")
    end

    if self:ShouldAutoFire(weapon) then
		while math.max(weapon:GetNextPrimaryFire(), CurTime()) <= CurTime() + FrameTime() do
			weapon:SetNextPrimaryFire(math.max(weapon:GetNextPrimaryFire(), CurTime()) + delay)
			
            if self:IsBottomless(weapon) then
                weapon:GetOwner():SetAmmo(weapon:Ammo1() - 1, weapon:GetPrimaryAmmoType())
            else
                weapon:SetClip1(weapon:Clip1() - 1)
            end

            if weapon:IsEmpty() then
                break
            end

            if self:GetBurstRounds(weapon) > 1 && (self:IsBottomless(weapon) && ammo1 - weapon:Ammo1() >= self:GetBurstRounds(weapon) || clip1 - weapon:Clip1() >= self:GetBurstRounds(weapon)) then
                break
            end
        end
	else
		if self:IsBottomless(weapon) then
            weapon:GetOwner():SetAmmo(weapon:Ammo1() - 1, weapon:GetPrimaryAmmoType())
        else
            weapon:SetClip1(weapon:Clip1() - 1)
        end

		weapon:SetNextPrimaryFire(CurTime() + delay)
    end

    local bulletsFired = self:IsBottomless(weapon) && ammo1 - weapon:Ammo1() || clip1 - weapon:Clip1()
    local seqIndex = "Fire"

    if weapon:GetAnimation("Fire_Last") && weapon:IsEmpty() then
        seqIndex = "Fire_Last"
    end

    if SERVER and not game.SinglePlayer() and weapon.BeginMPShotBatch ~= nil then
        weapon:BeginMPShotBatch()
    end

    weapon:PlayViewModelAnimation(seqIndex)
    weapon:PlayerGesture(GESTURE_SLOT_ATTACK_AND_RELOAD, weapon.HoldTypes[weapon:GetCurrentHoldType()].Attack)

    weapon:SetSprayRounds(weapon:GetSprayRounds() + bulletsFired)
    weapon:SetRoundsUntilRechamber(weapon:GetRoundsUntilRechamber() + bulletsFired)

    local rur = weapon.RoundsUntilRechamber || 1
    if (weapon:GetAnimation("Rechamber") && rur >= 0 && weapon:GetRoundsUntilRechamber() >= rur) || (!self:IsBottomless(weapon) && weapon:Clip1() <= 0) then
        weapon:RemoveFlag("Rechambered")
    end

    if self:GetBurstRounds(weapon) > 1 then
        weapon:SetBurstRounds(weapon:GetBurstRounds() + bulletsFired)

        if self:HasReachedMaxBurstRounds(weapon) then
            weapon:SetNextPrimaryFire(CurTime() + self:GetBurstDelay(weapon))
            weapon:SetBurstRounds(0)
        end
    else
        weapon:SetBurstRounds(0)
    end
    
    weapon:SetLastShootTime(CurTime())
    weapon:SetNextSecondaryFire(CurTime() + 0.2)

    --fork: Primary.Sound "" marks a weapon whose own start/loop/stop driver plays the fire sound: no per-shot sound,
    --which at minigun rates would flood the channels and steal the loop's
    local stealthLvl
    if MWC_Stealth and MWC_Stealth.GetWeaponSilence then
        local silenced, _, _, lvl = MWC_Stealth.GetWeaponSilence(weapon)
        if silenced then stealthLvl = lvl end
    end
    if weapon.Primary.Sound ~= nil and weapon.Primary.Sound ~= "" then
        local snd = (weapon:GetAimDelta() > 0.5 and weapon.Primary.AdsSound and weapon.Primary.AdsSound ~= "") and weapon.Primary.AdsSound or weapon.Primary.Sound
        -- Do not pass stealthLvl as the 2nd arg: EmitSound(script, level) overrides the script's channel,
        -- causing Primary.TrailingSound to collide with and cut off Primary.Sound. mwc_stealth.lua caps
        -- SoundLevel via EntityEmitSound without disturbing CHAN_WEAPON / CHAN_STATIC.
        weapon:EmitSound(snd)
    end
    
    if weapon.Primary.TrailingSound then
        weapon:EmitSound(weapon.Primary.TrailingSound)
    end

    if SERVER and stealthLvl and MWC_Stealth and MWC_Stealth.OnWeaponFired then
        MWC_Stealth.OnWeaponFired(weapon:GetOwner(), weapon)
    end

    --fork: Infinite Warfare's gun reflections, for the shooter (mwc_iw7_reflections)
    mwc_iw7_reflections.WeaponShot(weapon)
    
    for b = 1, bulletsFired do
        if weapon.Projectile then
            weapon:Projectiles(b)
        else
            weapon:Bullets(nil, b)
        end
    end

    if SERVER and not game.SinglePlayer() and weapon.FlushMPShotBatch ~= nil then
        weapon:FlushMPShotBatch()
    end

    if weapon:ShouldSuppressConeIncrease() then
        weapon:SetCone(weapon:GetConeMin())
    else
        weapon:SetCone(math.min(weapon:GetCone() + weapon.Cone.Increase * Lerp(weapon:GetAimDelta(), 10, 10 * weapon.Cone.AdsMultiplier), weapon:GetConeMax()))
    end
    --fork: IW's bloom, a shot at a time short of full ADS (mwc_spread)
    mwc_spread.FireAdd(weapon, bulletsFired)
    --and a shot ends a held breath (mwc_breath)
    mwc_breath.Fired(weapon)
    --and the round that leaves no ammo at all clicks (mwc_dryfire)
    mwc_dryfire.Fired(weapon)

    --fork: the camera shake, then Ghosts' recoil (KickRecoil) in place of MW Base's punch and viewmodel shake.
    --Singleplayer has no client fire task.
    if CLIENT and IsFirstTimePredicted() then
        weapon:ShakeCamera()
        weapon:KickRecoil(weapon:GetSprayRounds())
    elseif SERVER and game.SinglePlayer() then
        local owner = weapon:GetOwner()
        if IsValid(owner) and owner:IsPlayer() then
            net.Start("mwc_sp_shotfeedback", true)
            net.WriteEntity(weapon)
            net.WriteUInt(math.min(weapon:GetSprayRounds(), 1023), 10)
            net.Send(owner)
        end
    end
end

function task:OnInterrupted(weapon, name)
    if name ~= task.Name then
        weapon:SetSprayRounds(0)
        weapon:SetBurstRounds(0)
    end
end

function task:Think(weapon)
    if self:ShouldContinueToFire(weapon) and self:CanContinueFire(weapon) then
        weapon:TrySetTask("PrimaryFire")
    end

    if CurTime() >= weapon:GetNextPrimaryFire() then
        weapon:SetSprayRounds(0)
        weapon:SetBurstRounds(0)
        return true
    end

    return false
end

SWEP:RegisterTask(task)
