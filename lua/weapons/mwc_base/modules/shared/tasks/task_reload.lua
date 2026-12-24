AddCSLuaFile()

local task = {}
task.Name = "Reload"
task.Flag = "Reloading"
task.Priority = 4
task.bCanAim = true
task.bCanBipod = true

--fork: prevent reloading belt-fed weapons once the visible belt has started disintegrating
--(0 < Clip1 < visible belt rounds) so the detached stub belt doesn't float out of an empty box
local function isBeltDisintegrating(weapon)
    local belt = weapon.AmmoBelt
    if not belt or not belt.Rounds then return false end

    local clip = weapon:Clip1()
    if clip <= 0 then return false end

    local threshold = belt.MinReloadClip
    if threshold == nil then
        threshold = 0
        for _, carried in ipairs(belt.Rounds) do
            threshold = threshold + carried
        end
    end

    return clip < threshold
end

local cvDebugMag
local function getDebugMag()
    cvDebugMag = cvDebugMag or GetConVar("mwc_debug_mag")
    if cvDebugMag ~= nil then
        local v = tonumber(cvDebugMag:GetString())
        if v ~= nil and v >= 1 then return math.min(math.floor(v), 2147483647) end
    end
    return 0
end

function task:CanBeSet(weapon)
    local debugMag = getDebugMag()
    local hasAmmo = weapon:Ammo1() > 0 or self:IsInfiniteReserve(weapon) or debugMag > 0
    local needsReload = debugMag > 0 and weapon:Clip1() ~= debugMag or weapon:Clip1() < weapon:GetMaxClip1WithChamber()

    return hasAmmo
    and weapon:GetMaxClip1() > 0
    and needsReload
    and not isBeltDisintegrating(weapon)
    and CurTime() >= weapon:LastShootTime() + 0.2
    and not weapon:HasFlag("Reloading")
end

function task:OnSet(weapon)
    local seqIndex = weapon:ChooseReloadAnim()

    weapon:PlayerGesture(GESTURE_SLOT_ATTACK_AND_RELOAD, weapon.HoldTypes[weapon:GetCurrentHoldType()].Reload)
    weapon:PlayViewModelAnimation(seqIndex)
    weapon:SetNextReloadSeq(seqIndex)

    if weapon:IsLoopReload() then
        if weapon:Clip1() <= 0 and weapon:GetAnimation("Reload_Loop_Empty") then
            weapon:AddFlag("ReloadEmptyVariant")
        else
            weapon:RemoveFlag("ReloadEmptyVariant")
        end
        
        weapon:SetNextPrimaryFire(CurTime())
        weapon:SetNextSecondaryFire(CurTime() + 999) -- surely no animation lasts this long
    else
        weapon:SetNextPrimaryFire(CurTime() + weapon:GetAnimLength(seqIndex))
        weapon:SetNextSecondaryFire(CurTime() + weapon:GetAnimLength(seqIndex, weapon:GetAnimation(seqIndex).MagLength))
        weapon:RemoveFlag("MagInserted")
        --fork: IW7's reload interrupt time (the anim package's i*ReloadInterruptTime, as InterruptLength)
        local interrupt = weapon:GetAnimation(seqIndex).InterruptLength
        weapon:SetReloadInterruptTime(interrupt ~= nil and CurTime() + weapon:GetAnimLength(seqIndex, interrupt) or 0)
    end
end

function task:SetupDataTables(weapon)
    weapon:CustomNetworkVar("Flag", "MagInserted")
    weapon:CustomNetworkVar("Flag", "Reloading")
    weapon:CustomNetworkVar("Int", "ReloadIndex")
    weapon:CustomNetworkVar("String", "NextReloadSeq")
    weapon:CustomNetworkVar("Flag", "ReloadEmptyVariant")
    weapon:CustomNetworkVar("Float", "ReloadInterruptTime")
end

function task:Think(weapon)
    self.bCanBipod = weapon:GetAimDelta() > 0.5
    self.bCanAim = !weapon.CanDisableAimReload
    
    if weapon:IsLoopReload() then
        return self:LoopReload(weapon)
    else
        return self:MagazineReload(weapon)
    end
    return false
end

function task:IsInfiniteReserve(weapon)
    return game.GetAmmoMax(weapon:GetPrimaryAmmoType()) == -2
end

function task:LoopReload(weapon)
    if weapon:GetOwner():KeyPressed(IN_ATTACK) && weapon:Clip1() > 0 then
        weapon:TrySetTask("ReloadEnd") --abort but really early
        return true
    end

    local seqIndex = weapon:GetNextReloadSeq()
    local curAnim = weapon:GetAnimation(seqIndex)
    local magAmount = curAnim.MagAmount or 1
    local magLength = curAnim.MagLength
    local lengthIsTable = istable(magLength)

    if CurTime() > weapon:GetNextSecondaryFire() and not weapon:HasFlag("MagInserted") then
        local debugMag = getDebugMag()
        if debugMag > 0 then
            weapon:SetClip1(debugMag)
        else
            local needed = math.max(weapon:GetMaxClip1WithChamber() - weapon:Clip1(), 0)
            local addAmount = (not curAnim.FillClip and magAmount < needed) and magAmount or needed
            if not self:IsInfiniteReserve(weapon) then addAmount = math.min(addAmount, weapon:Ammo1()) end
            weapon:SetClip1(weapon:Clip1() + addAmount)
            weapon:GetOwner():SetAmmo(weapon:Ammo1() - addAmount, weapon:GetPrimaryAmmoType())
        end

        if curAnim.Rechamber then
            weapon:AddFlag("Rechambered")
            weapon:SetRoundsUntilRechamber(0)
        end

        -- Loop for multiple rounds
        if lengthIsTable then
            local curMagIndex = weapon:GetReloadIndex() or 1
            weapon:SetReloadIndex(curMagIndex + 1)
            if curMagIndex + 1 > #magLength then
                weapon:AddFlag("MagInserted")
                weapon:SetNextReloadSeq(weapon:ChooseReloadLoopAnim())
            else
                weapon:SetNextSecondaryFire(CurTime() + weapon:GetAnimLength(seqIndex, magLength[curMagIndex + 1]))
            end
        else
            weapon:AddFlag("MagInserted")
            weapon:SetNextReloadSeq(weapon:ChooseReloadLoopAnim())
        end
    end

    if CurTime() > weapon:GetNextPrimaryFire() then
        local debugMag = getDebugMag()
        local bShouldFinish = weapon:Clip1() >= weapon:GetMaxClip1WithChamber() or (debugMag <= 0 and not self:IsInfiniteReserve(weapon) and weapon:GetOwner():GetAmmoCount(weapon:GetPrimaryAmmoType()) <= 0)
		if bShouldFinish then
			weapon:TrySetTask("ReloadEnd") --abort
			return true
		end
        
        weapon:PlayViewModelAnimation(seqIndex)
        weapon:PlayerGesture(GESTURE_SLOT_ATTACK_AND_RELOAD, weapon.HoldTypes[weapon:GetCurrentHoldType()].Reload)

		local primaryDelay = weapon:GetAnimLength(seqIndex)

        if lengthIsTable then
            weapon:SetNextSecondaryFire(CurTime() + weapon:GetAnimLength(seqIndex, magLength[1]))
        else
            weapon:SetNextSecondaryFire(CurTime() + weapon:GetAnimLength(seqIndex, magLength))
			-- New system breaks if Length == MagLength
			primaryDelay = magLength == curAnim.Length && primaryDelay + FrameTime() || primaryDelay
        end
		
        weapon:SetNextPrimaryFire(CurTime() + primaryDelay)
        ---@diagnostic disable-next-line: undefined-field
        weapon:SetReloadIndex(1)
        weapon:RemoveFlag("MagInserted")
    end

    return false 
end

--fork: IW7's reload interrupt (iw7_ship 0x140728210: interruptible once the time left is under the reload time minus
--the interrupt time; the reload update 0x140725220 then hands the gun to the trigger, and the sprint check 0x1407245D0 to
--the sprint): past it, with the rounds in, a pull of the trigger or a sprint ends the reload. A pull is what
--TriggerLogic would fire on (a held trigger keeps AutoFire only on automatics), a sprint one SprintIn would start
function task:Interrupted(weapon)
    local at = weapon:GetReloadInterruptTime()
    if at <= 0 or CurTime() < at or not weapon:HasFlag("MagInserted") then
        return false
    end
    local owner = weapon:GetOwner()
    local pull = owner:KeyDown(IN_ATTACK) and (owner:KeyPressed(IN_ATTACK) or weapon:HasFlag("AutoFire"))
    if (pull and weapon:Clip1() > 0) or weapon:GetTaskByName("SprintIn"):CanBeSet(weapon) then
        weapon:SetNextPrimaryFire(CurTime())
        return true
    end
    return false
end

function task:MagazineReload(weapon)
    if CurTime() > weapon:GetNextSecondaryFire() and not weapon:HasFlag("MagInserted") then
        local seqIndex = weapon:GetNextReloadSeq()
        local debugMag = getDebugMag()
        local maxClip = weapon:GetMaxClip1WithChamber()

        if debugMag > 0 then
            weapon:SetClip1(debugMag)
        else
            local magAmount = self:IsInfiniteReserve(weapon) and (maxClip - weapon:Clip1()) or math.min(maxClip - weapon:Clip1(), weapon:Ammo1())
            weapon:SetClip1(weapon:Clip1() + magAmount)
            weapon:GetOwner():SetAmmo(weapon:Ammo1() - magAmount, weapon:GetPrimaryAmmoType())
        end

        if (seqIndex == "Reload_Empty" && weapon.EmptyReloadRechambers) || weapon.ReloadRechambers || !weapon:GetAnimation("Rechamber") then
            weapon:AddFlag("Rechambered")
            weapon:SetRoundsUntilRechamber(0)
        end

        weapon:AddFlag("MagInserted")
    end

    if self:Interrupted(weapon) then
        return true
    end
    
    if CurTime() > weapon:GetNextPrimaryFire() then
        return true
    end

    return false
end

SWEP:RegisterTask(task)