AddCSLuaFile()

local task = {}
task.Name = "Deploy"
task.Flag = "Drawing"
task.Priority = 998
task.bCanAim = true

function task:CanBeSet(weapon)
    return true --always
end

function task:OnSet(weapon)
    local seqIndex = "Draw"
    
    if (weapon:HasFlag("PlayFirstDraw")) then
        seqIndex = "Equip"
    --fork: the quick raise (MW2's quickRaiseAnim on quickRaiseTime) coming back from a switch another add-on marks quick
    --(the Classic CoD loadout's class melee weapon, sh_cod_class_melee.lua), on a gun that has one
    elseif weapon:GetAnimation("Draw_Quick") ~= nil and hook.Run("MWBase_QuickDraw", weapon) == true then
        seqIndex = "Draw_Quick"
    end
    --fork: no raise for a switch another add-on marks instant (the Classic CoD loadout's class melee tap): ready at
    --once, its idle showing until the swing takes over
    local bInstant = hook.Run("MWBase_InstantDraw", weapon) == true
    if bInstant then
        seqIndex = "Idle"
    end
    
    if (weapon:GetOwner():GetInfoNum("mgbase_underbarrelswitch", 1) <= 0) then
        weapon:RemoveFlag("UsingUnderbarrel")
    end

    self.bCanAim = !weapon:HasFlag("PlayFirstDraw")

    weapon:PlayViewModelAnimation(seqIndex)
    weapon:SetNextPrimaryFire(CurTime() + (bInstant and 0 or weapon:GetAnimLength(seqIndex)))
    weapon:SetBurstRounds(0)
    weapon:SetSprayRounds(0)
    --fork: IW's raise sets the hip spread full (mwc_spread)
    mwc_spread.Raise(weapon)
    
    --fork: not for a gun taken out again in place (SWEP:Deploy), and the player's flashlight is switched off only when
    --it's on: Player:Flashlight can run PlayerSwitchFlashlight, whose handler (sh_customization) would step the gun's
    --light and laser to their next mode on every raise
    if weapon:GetFlashlightAttachment() ~= nil and not weapon.m_bDeployInPlace then
        local bFlashlightOn = weapon:GetOwner():FlashlightIsOn()

        if SERVER and bFlashlightOn then
            weapon:GetOwner():Flashlight(false)
        end

        if (bFlashlightOn) then
            weapon:AddFlag("FlashlightOn") 
        else
            weapon:RemoveFlag("FlashlightOn")
        end
    end
    
    weapon:RemoveFlag("Aiming") --for toggle aim
    weapon:PlayerGesture(GESTURE_SLOT_CUSTOM, weapon.HoldTypes[weapon:GetCurrentHoldType()].Draw)
    
    --meme marine
    weapon:SetShouldHoldType(true)
end

function task:Think(weapon)
    if (CurTime() > weapon:GetNextPrimaryFire()) then
        weapon:RemoveFlag("Drawing")
        weapon:RemoveFlag("PlayFirstDraw")
        return true
    end

    return false
end

function task:SetupDataTables(weapon)
    weapon:CustomNetworkVar("Flag", "PlayFirstDraw")
    weapon:CustomNetworkVar("Flag", "Drawing")
end

function task:Initialize(weapon)
    if (weapon:GetAnimation("Equip") != nil && GetConVar("mgbase_sv_firstdraws"):GetInt() > 0) then
        weapon:AddFlag("PlayFirstDraw")
    end
end

SWEP:RegisterTask(task)