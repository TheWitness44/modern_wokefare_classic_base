ATTACHMENT.Base = "att_underbarrel"
ATTACHMENT.Name = "Grenade Launcher"

local BaseClass = MWC_GetAttachmentBaseClass(ATTACHMENT.Base)

function ATTACHMENT:Stats(weapon)
    BaseClass.Stats(self, weapon)

    weapon.Secondary.Automatic = false
    weapon.Secondary.Ammo = "SMG1_Grenade"
    weapon.Secondary.ClipSize = 1
    weapon.Secondary.RPM = 100
    weapon.Secondary.Sound = Sound("MWC.M203")

    weapon.Secondary.Projectile = {
        Class = "mwc_40mm",
        Speed = 1500
    }

    weapon.Secondary.Cone = {
        Hip = 0,
        Increase = 0,
        Max = 0
    }

    weapon.Secondary.GhostsCrosshair = "grenade"

    -- MW3's underbarrel launcher (gl_mp) kick (mwc_recoil)
    weapon.Secondary.Recoil = {
        ViewKick = {
            Hip = {Pitch = {100, 150}, Yaw = {-50, -80}, CenterSpeed = 1500},
            Ads = {Pitch = {20, 95}, Yaw = {-10, 30}, CenterSpeed = 2500}
        },
        GunKick = {
            Hip = {Pitch = {-5, -3}, Yaw = {-15, 15}, Accel = 250, SpeedMax = 500, SpeedDecay = 15, StaticDecay = 1},
            Ads = {Pitch = {-30, -20}, Yaw = {-17, 17}, Accel = 250, SpeedMax = 1000, SpeedDecay = 10, StaticDecay = 1},
            MaxPitch = 30, MaxYaw = 30
        },
        Shake = 3
    }

    --THIS IS HERE JUST AS AN EXAMPLE
    --this tells code to translate normal anims (left) to the underbarrel ones (right)
    --if no animation is found then the underbarrel is toggled
    --[[

    weapon.Secondary.TranslateAnimations = {
        ["Holster"] = "Underbarrel_Holster",
        ["Draw"] = "Underbarrel_Draw",
        ["Melee"] = "Underbarrel_Melee",
        ["Melee_Hit"] = "Underbarrel_Melee_Hit",
        ["Inspect"] = "Underbarrel_Inspect",
        ["Inspect_Empty"] = "Underbarrel_Inspect",
        ["Underbarrel_Fire"] = "Underbarrel_Fire"
    }

    ]]
end

function ATTACHMENT:PostProcess(weapon)
    BaseClass.PostProcess(self, weapon)

    local task = {}
    task.Name = "UnderbarrelReload"
    task.Priority = 4
    task.Flag = "Reloading"

    function task:CanBeSet(wpn)
        if (wpn:Ammo2() <= 0) then
            return false
        end
    
        if (wpn:Clip2() >= wpn:GetMaxClip2()) then
            return false
        end
    
        if (CurTime() < wpn:GetNextSecondaryFire()) then
            return false
        end
    
        return true
    end
    
    function task:OnSet(wpn)
        wpn:RemoveFlag("MagInserted")
        
        local seqIndex = "Underbarrel_Reload"
        local length = wpn:GetAnimLength(seqIndex)
        local magLength = wpn:GetAnimLength(seqIndex, wpn:GetAnimation(seqIndex).MagLength)
    
        wpn:SetNextPrimaryFire(CurTime() + length)
        wpn:SetNextSecondaryFire(CurTime() + magLength)
        wpn:PlayerGesture(GESTURE_SLOT_ATTACK_AND_RELOAD, wpn.HoldTypes[wpn:GetCurrentHoldType()].Reload)
        wpn:PlayViewModelAnimation(seqIndex)
        wpn:AddFlag("UsingUnderbarrel")
    end
    
    function task:Think(wpn) 
        if (CurTime() > wpn:GetNextSecondaryFire() && !wpn:HasFlag("MagInserted")) then
            local maxClip = wpn:GetMaxClip2()
            local ammoNeeded = math.min(maxClip - wpn:Clip2(), wpn:Ammo2())
            wpn:SetClip2(wpn:Clip2() + ammoNeeded)
            wpn:GetOwner():SetAmmo(wpn:Ammo2() - ammoNeeded, wpn:GetSecondaryAmmoType())
            wpn:AddFlag("MagInserted")
        end

        return CurTime() > wpn:GetNextPrimaryFire()
    end
    
    weapon:RegisterTask(task)
end
--fork: its host animations exist only for MW19's guns
ATTACHMENT.SourceGame = "iw8"
ATTACHMENT.GameExclusive = true
