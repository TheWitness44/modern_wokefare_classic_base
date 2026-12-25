AddCSLuaFile()
include("animations.lua")
include("customization.lua")
require("mwc_iw7_melee")

SWEP.Base = "mwc_base"
SWEP.PrintName = "Fists"
SWEP.Category = "Classic CoD"
SWEP.SubCategory = "Melee"
SWEP.IsMelee = true
SWEP.Spawnable = true
SWEP.AdminSpawnable = true
SWEP.Slot = 0
SWEP.HoldType = "IW7Fists"
SWEP.UseHands = true

SWEP.VModel = Model("models/weapons/mwc/c_iw7_fists.mdl")
SWEP.WorldModel = ""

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

SWEP.IW7Melee = {
    Damage = 50,
    DamageType = DMG_CLUB,
    Decal = nil,
    Range = {Stand = 54, Crouch = 54, Prone = 54},
    ChargeRange = {Stand = 128, Crouch = 54},
    ChargeHeight = 36,
    Width = 65,
    Height = 10,
    Region = {Width = 520, Height = 240},
    ViewLerp = 10,
    MaxYaw = 0,
    MaxPitch = 0,
    Interruptible = false,
    Primary = {
        Time = 0.6,
        ChargeTime = 0.6,
        Delay = 0,
        Variants = {
            {Swipe = "Melee_P1_Swipe", Hit = "Melee_P1_Hit", Fatal = "Melee_P1_Fatal", Miss = "Melee_P1_Miss"}
        }
    },
    Alt = {
        Time = 0.6,
        ChargeTime = 0.6,
        Delay = 0,
        Variants = {
            {Swipe = "Melee_A1_Swipe", Hit = "Melee_A1_Hit", Fatal = "Melee_A1_Fatal", Miss = "Melee_A1_Miss"}
        }
    },
    Sounds = {
        Swing = "mwc_fists.fists_swing",
        Hit = "mwc_fists.fists_hit",
        Env = "mwc_fists.fists_env"
    }
}

mwc_iw7_melee.AddSounds("mwc_fists.", "mwc/fists/", {
    fists_swing = 6,
    fists_hit = 3,
    fists_env = 1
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
    Damage = {50, 50}, DropOffStartRange = 0, EffectiveRange = 0, Range = 1,
    Tracer = false, NumBullets = 1, PhysicsMultiplier = 1,
    Penetration = {DamageMultiplier = 1, MaxCount = 0, Thickness = 0}
}
SWEP.Zoom = {
    CanHoldBreath = false, IdleSway = 1, FovMultiplier = 1, ViewModelFovMultiplier = 1,
    BreathingMultiplier = 1, MovementMultiplier = 1, AdsZoomInFrac = 0.5, AdsZoomOutFrac = 0.4,
    Blur = {EyeFocusDistance = 10}
}

SWEP.HipViewModelFOV = 85.44
SWEP.AimViewModelFOV = 64
SWEP.ViewModelOffsets = {
    Aim = {Angles = Angle(0, 0, 0), Pos = Vector(0, -5.79, 0)},
    Idle = {Angles = Angle(0, 0, 0), Pos = Vector(0, -5.79, 0)}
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
    Idle = {Crouching = "fist", Standing = "fist"},
    Aim = {Crouching = "fist", Standing = "fist"},
    Down = {Crouching = "fist", Standing = "normal"},
    Attack = ACT_HL2MP_GESTURE_RANGE_ATTACK_FIST,
    Reload = ACT_HL2MP_GESTURE_RANGE_ATTACK_FIST,
    Draw = ACT_HL2MP_GESTURE_RANGE_ATTACK_FIST,
    Deploy = ACT_GMOD_GESTURE_ITEM_PLACE,
    Melee = ACT_HL2MP_GESTURE_RANGE_ATTACK_FIST
}

function SWEP:GetCurrentHoldType()
    self.HoldTypes.IW7Fists = self.HoldTypes.IW7Fists or HOLDTYPE
    return "IW7Fists"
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

local icon = Material("mwc/icons/iw7_fists/weapon")
SWEP.WepSelectIcon = surface.GetTextureID("mwc/icons/iw7_fists/weapon")
killicon.Add("mwc_iw7_fists", "mwc/icons/iw7_fists/kill", Color(255, 255, 255, 255))

function SWEP:DrawWeaponSelection(x, y, width, height, alpha)
    local w = math.min(width - 12, (height - 12) * 2)
    local h = w * 0.5
    surface.SetMaterial(icon)
    surface.SetDrawColor(255, 255, 255, alpha)
    surface.DrawTexturedRect(x + (width - w) * 0.5, y + (height - h) * 0.5, w, h)
end

function SWEP:DrawFiremode() end
function SWEP:DrawWorldModel() end
function SWEP:DrawWorldModelTranslucent() end
