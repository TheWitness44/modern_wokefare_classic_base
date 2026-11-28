AddCSLuaFile()
include("animations.lua")
include("customization.lua")
require("mwc_iw7_melee")

SWEP.Base = "mwc_base"
SWEP.PrintName = "Classic Melee Template"
SWEP.Category = "Classic CoD"
SWEP.SubCategory = "Melee"
SWEP.IsMelee = true
SWEP.Spawnable = false
SWEP.AdminSpawnable = false
SWEP.Slot = 0
SWEP.HoldType = "IW7Melee"
SWEP.UseHands = true

SWEP.VModel = Model("models/weapons/mwc/c_melee_template.mdl")
SWEP.WorldModel = Model("models/weapons/mwc/w_melee_template.mdl")

SWEP.Trigger = {Time = 0}
SWEP.Primary.Sound = Sound("")
SWEP.Primary.Ammo = "none"
SWEP.Primary.ClipSize = -1
SWEP.Primary.DefaultClip = 0
SWEP.Primary.MaxAmmo = 0
SWEP.Primary.Automatic = false
SWEP.Primary.BurstRounds = 1
SWEP.Primary.BurstDelay = 0
SWEP.Primary.RPM = 60
SWEP.CanChamberRound = false
SWEP.CanDisableAimReload = false
SWEP.ReloadRechambers = false
SWEP.QuickKnife = false

SWEP.MoveSpeedMultiplier = 1
SWEP.SprintDurationScale = 1

-- Melee parameters (mwc_iw7_melee)
SWEP.IW7Melee = {
    Damage = 150,
    DamageType = DMG_SLASH, -- DMG_SLASH for blades, DMG_CLUB for blunt
    Decal = "ManhackCut",   -- nil for blunt weapons
    Range = {Stand = 64, Crouch = 54, Prone = 54},
    ChargeRange = {Stand = 128, Crouch = 54},
    ChargeHeight = 36,
    Width = 65,
    Height = 10,
    Region = {Width = 420, Height = 240},
    ViewLerp = 10,
    MaxYaw = 0,
    MaxPitch = 0,
    Interruptible = false,
    Primary = {
        Time = 0.85,
        ChargeTime = 0.95,
        Delay = 0.2,
        Variants = {
            {Swipe = "Melee_P1_Swipe", Hit = "Melee_P1_Hit", Fatal = "Melee_P1_Fatal", Miss = "Melee_P1_Miss"}
        }
    },
    Alt = {
        Time = 0.75,
        ChargeTime = 0.85,
        Delay = 0.2,
        Variants = {
            {Swipe = "Melee_A1_Swipe", Hit = "Melee_A1_Hit", Fatal = "Melee_A1_Fatal", Miss = "Melee_A1_Miss"}
        }
    },
    Sounds = {
        Swing = "mwc_melee_template.swing",
        Hit = "mwc_melee_template.hit",
        Fatal = "mwc_melee_template.hit",
        Env = "mwc_melee_template.env"
    }
}

-- Registers sound scripts from sound/mwc/melee_template/<name>[_0..N].wav
mwc_iw7_melee.AddSounds("mwc_melee_template.", "mwc/melee_template/", {
    swing = 3,
    hit = 3,
    env = 2
})

SWEP.Firemodes = {
    {Name = "Melee", OnSet = function() return "Idle" end}
}

SWEP.Projectile = nil
SWEP.ParticleEffects = {}
SWEP.Cone = {Hip = 0, Ads = 0, Increase = 0, AdsMultiplier = 0, Max = 0}
SWEP.Recoil = {
    ViewKick = {
        Hip = {Pitch = {0, 0}, Yaw = {0, 0}, CenterSpeed = 0},
        Ads = {Pitch = {0, 0}, Yaw = {0, 0}, CenterSpeed = 0}
    },
    Shake = 0, AdsShakeMultiplier = 0
}
SWEP.Bullet = {
    Damage = {150, 150}, DropOffStartRange = 0, EffectiveRange = 0, Range = 1,
    Tracer = false, NumBullets = 1, PhysicsMultiplier = 1,
    Penetration = {DamageMultiplier = 1, MaxCount = 0, Thickness = 0}
}
SWEP.Zoom = {
    CanHoldBreath = false, IdleSway = 1, FovMultiplier = 1, ViewModelFovMultiplier = 1,
    BreathingMultiplier = 1, MovementMultiplier = 1, AdsZoomInFrac = 0.5, AdsZoomOutFrac = 0.4,
    Blur = {EyeFocusDistance = 10}
}

SWEP.ViewModelOffsets = {
    Aim = {Angles = Angle(0, 0, 0), Pos = Vector(0, 0, 0)},
    Idle = {Angles = Angle(0, 0, 0), Pos = Vector(0, 0, 0)}
}
SWEP.WorldModelOffsets = {
    Bone = "ValveBiped.Bip01_R_Hand", Angles = Angle(0, 0, 0), Pos = Vector(0, 0, 0)
}

SWEP.ProceduralMoveBob = true
SWEP.ProceduralIdleSway = true
SWEP.IdleSwayScale = 1
SWEP.IWMotion = {
    StandMove = {0, 0, -0.5}, StandRot = {0, 0, 0},
    StrafeMove = {0, 0, 0}, StrafeRot = {0, 0, 0},
    DuckedOfs = {0, 0.8, 0}, DuckedMove = {-0.5, 0, 0}, DuckedRot = {0, 0, 0},
    ProneOfs = {-2, 1, -1}, ProneMove = {-160, 3, -120}, ProneRot = {0, 300, -300},
    PosMoveRate = 6, PosProneMoveRate = 0, PosRotRate = 6, PosProneRotRate = 0,
    StandMoveMinSpeed = 0, DuckedMoveMinSpeed = 0, ProneMoveMinSpeed = 0,
    AdsAimPitch = 0
}
SWEP.IWIdle = {
    Hip = {Amount = 15, Speed = 5}, Ads = {Amount = 25, Speed = 1},
    CrouchFactor = 0.5, ProneFactor = 0.15, AdsLerp = {Start = 0, Time = 3}
}
SWEP.IWSway = {
    Hip = {MaxAngle = 30, LerpSpeed = 6, PitchScale = 0.1, YawScale = 0.1, HorizScale = 0.1, VertScale = 0.1},
    Ads = {MaxAngle = 30, LerpSpeed = 6, PitchScale = 0.1, YawScale = 0.1, HorizScale = 0.1, VertScale = 0.1}
}
SWEP.ClassicSprintLoop = true
SWEP.DisableTacStance = true

local HOLDTYPE = {
    Idle = {Crouching = "melee", Standing = "melee"},
    Aim = {Crouching = "melee", Standing = "melee"},
    Down = {Crouching = "melee", Standing = "passive"},
    Attack = ACT_HL2MP_GESTURE_RANGE_ATTACK_MELEE,
    Reload = ACT_HL2MP_GESTURE_RANGE_ATTACK_MELEE,
    Draw = ACT_HL2MP_GESTURE_RANGE_ATTACK_KNIFE,
    Deploy = ACT_GMOD_GESTURE_ITEM_PLACE,
    Melee = ACT_HL2MP_GESTURE_RANGE_ATTACK_MELEE
}

function SWEP:GetCurrentHoldType()
    self.HoldTypes.IW7Melee = self.HoldTypes.IW7Melee or HOLDTYPE
    return "IW7Melee"
end

function SWEP:CanAim()
    return false
end

function SWEP:GetIdleAnimation()
    if self:HasFlag("Sprinting") then
        return self:HasFlag("SuperSprint") and "Super_Sprint_Loop" or "Sprint_Loop"
    end
    return "Idle"
end

function SWEP:TriggerLogic()
    local owner = self:GetOwner()
    if not IsValid(owner) or not owner:IsPlayer() then return end
    if owner:KeyPressed(IN_ATTACK) then
        mwc_iw7_melee.Press(self, false)
    elseif owner:KeyPressed(IN_ATTACK2) then
        mwc_iw7_melee.Press(self, true)
    end
end

function SWEP:IW7MeleeImpact(result)
    mwc_iw7_melee.PlayImpact(self, result)
end

if SERVER then return end

function SWEP:DrawFiremode() end
