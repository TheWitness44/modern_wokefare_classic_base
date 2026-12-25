AddCSLuaFile()

include("animations.lua")
include("ads_motion.lua")
include("customization.lua")
AddCSLuaFile("mwc_iw4/gun.lua")
include("mwc_iw4/gun.lua")
AddCSLuaFile("mwc_iw4/launcher.lua")
include("mwc_iw4/launcher.lua")

SWEP.Base = "mwc_base"

SWEP.PrintName = "FGM-148 Javelin"
SWEP.Category = "Classic CoD"
SWEP.SubCategory = "Launchers"
SWEP.Slot = 4
SWEP.Spawnable = true
SWEP.AdminSpawnable = true
SWEP.UseHands = true
SWEP.HoldType = "RPG"
SWEP.IW4AnimType = "rocketlauncher"
SWEP.IW4WeaponClass = "rocketlauncher"

SWEP.VModel = Model("models/weapons/mwc/c_javelin.mdl")
SWEP.WorldModel = Model("models/weapons/mwc/w_javelin.mdl")

SWEP.Trigger = {
    Time = 0
}

SWEP.Primary.Sound = Sound("mwc_iw4s.javelin_fire_plr")
SWEP.DryFire = {Game = "iw4", Kind = "smg", Player = false}
SWEP.Primary.Ammo = "RPG_Round"
SWEP.Primary.ClipSize = 1
SWEP.Primary.DefaultClip = SWEP.Primary.ClipSize * 4
SWEP.Primary.MaxAmmo = 1
SWEP.Primary.Automatic = true
SWEP.Primary.BurstRounds = 1
SWEP.Primary.BurstDelay = 0
SWEP.Primary.RPM = 60 / 1.059
SWEP.CanChamberRound = false
SWEP.CanDisableAimReload = false
SWEP.ReloadRechambers = false
SWEP.MoveSpeedMultiplier = 1
SWEP.AdsMoveSpeedMultiplier = 1
SWEP.SprintDurationScale = 1

SWEP.Projectile = {Class = "mwc_iw4_missile"}
SWEP.IW4Missile = {
    Model = Model("models/weapons/mwc/projectile_javelin_missile.mdl"),
    Speed = 600,
    Lifetime = 30,
    Guidance = "javelin",
    MaxSteeringAccel = 3000,
    IgnitionDelay = 500,
    DestabilizationRateTime = 0.4,
    DestabilizationCurvatureMax = 10,
    DestabilizeDistance = 300,
    ImpactDamage = 1000,
    InnerDamage = 300,
    OuterDamage = 50,
    Radius = 900,
    DestroyArmor = true,
    ActivateDist = 0,
    LoopSound = "move_javelin_proj_loop_flame",
    IgnitionSound = "javelin_ignition",
    ExplosionSound = "exp_javelin_armor_destroy",
    DudSound = "tv_shot_burst",
    TrailEffect = "smoke/smoke_geotrail_javelin",
    IgnitionEffect = "misc/javelin_ignition",
    ExplosionEffect = "explosions/javelin_explosion",
    DudEffect = "misc/javelin_ignition",
    ConeSound = {
        Alias = "move_javelin_proj_loop2",
        AliasAtBase = "move_javelin_proj_loop1",
        RadiusAtTop = 6500,
        RadiusAtBase = 5000,
        Height = 6000,
        OriginOffset = -500,
        VolumeAtCore = 1,
        VolumeAtEdge = 0,
        CoreSize = 0.5,
        Pitch = {Top = 1.2, Bottom = 0.8, TopSize = 0, BottomSize = 0},
        Crossfade = {TopSize = 0, BottomSize = 0}
    }
}
SWEP.IW4AdsOverlay = true
SWEP.IW4Lockon = {Kind = "javelin", Required = true}
SWEP.GhostsCrosshair = "none"
SWEP.IW4NoAdsWhenEmpty = true

SWEP.ParticleEffects = {
    MuzzleFlash = "",
    MuzzleFlash_Suppressed = "mwb_suppressor_0",
    Ejection = "mwb_shell_eject"
}

SWEP.IW4FlashEffect = {View = "muzzleflashes/at4_flash", World = "muzzleflashes/at4_flash"}

SWEP.Firemodes = {
    {
        Name = "Lock-On",
        OnSet = function(self)
            self.Primary.Automatic = true
            return "Firemode_Auto"
        end
    }
}

SWEP.IWSpread = {Stand = {5, 6}, Ducked = {3.5, 6}, Prone = {2, 6},
    DecayRate = 2.5, FireAdd = 0.4, TurnAdd = 0, MoveAdd = 2.3, DuckedDecay = 1.375, ProneDecay = 1.6,
    Ads = 1.7}
SWEP.Cone = {Hip = 0.6, Ads = 0, Increase = 0.012, AdsMultiplier = 0, Max = 1.4, DecaySpeed = 0.8}

SWEP.Recoil = {
    ViewKick = {
        Hip = {Pitch = {100, 150}, Yaw = {-50, -80}, CenterSpeed = 1500},
        Ads = {Pitch = {20, 95}, Yaw = {-10, 30}, CenterSpeed = 2500}
    },
    GunKick = {
        Hip = {Pitch = {-5, -3}, Yaw = {-15, 15}, Accel = 250, SpeedMax = 500, SpeedDecay = 15, StaticDecay = 1},
        Ads = {Pitch = {-30, -20}, Yaw = {-17, 17}, Accel = 250, SpeedMax = 1000, SpeedDecay = 10, StaticDecay = 1},
        MaxPitch = 30,
        MaxYaw = 30
    },
    Shake = 0.5, AdsShakeMultiplier = 0.5
}

SWEP.Bullet = {
    Damage = {1000, 0},
    DropOffStartRange = 999999 * 0.0254,
    EffectiveRange = (999999 - 999999) * 0.0254,
    Range = 200,
    Tracer = false,
    NumBullets = 1,
    PhysicsMultiplier = 1,
    HeadshotMultiplier = 0 / 2,
    Penetration = {
        DamageMultiplier = 1,
        MaxCount = 2,
        Thickness = 0
    }
}

SWEP.Zoom = {
    CanHoldBreath = false,
    IdleSway = 1,
    FovMultiplier = 25 / 65,
    ViewModelFovMultiplier = 1,
    BreathingMultiplier = 1,
    MovementMultiplier = 1,
    AdsZoomInFrac = 0,
    AdsZoomOutFrac = 0,
    AdsViewBobMult = 1,
    Blur = {EyeFocusDistance = 10}
}

SWEP.WorldModelOffsets = {
    Bone = "ValveBiped.Bip01_R_Hand",
    Angles = Angle(0, 0, 0),
    Pos = Vector(0, 0, 0)
}

SWEP.ViewModelOffsets = {
    Aim = {
        Angles = Angle(-21.4305, 0.0006, 6.9983),
        Pos = Vector(0.0384, -13.7375, 2.2031)
    },
    Idle = {
        Angles = Angle(0, 0, 0),
        Pos = Vector(0, 0, 0)
    }
}

SWEP.ProceduralMoveBob = true
SWEP.ProceduralIdleSway = true
SWEP.IdleSwayScale = 1
SWEP.IWMotion = {
    StandMove = {0, 0, -0.5}, StandRot = {0, 0, 0},
    StrafeMove = {0, 0, 0}, StrafeRot = {0, 0, 0},
    DuckedOfs = {0, 0.8, 0}, DuckedMove = {-0.5, 0, 0}, DuckedRot = {0, 0, 0},
    ProneOfs = {-2, 1.5, -0.5}, ProneMove = {-160, 3, -100}, ProneRot = {0, 160, -160},
    PosMoveRate = 6, PosProneMoveRate = 15, PosRotRate = 6, PosProneRotRate = 20,
    StandMoveMinSpeed = 0, DuckedMoveMinSpeed = 0, ProneMoveMinSpeed = 0,
    AdsAimPitch = 0
}
SWEP.IWIdle = {
    Hip = {Amount = 15, Speed = 5}, Ads = {Amount = 25, Speed = 1},
    CrouchFactor = 0.5, ProneFactor = 0.15, MW2 = true
}
SWEP.IWSway = {
    Hip = {MaxAngle = 30, LerpSpeed = 6, PitchScale = 0.1, YawScale = 0.1, HorizScale = 0.1, VertScale = 0.1},
    Ads = {MaxAngle = 30, LerpSpeed = 5, PitchScale = 0.1, YawScale = 0.1, HorizScale = 0.1, VertScale = 0.1}
}

SWEP.ClassicSprintLoop = true
SWEP.DisableTacStance = true

require("mwc_ghosts_attachments")
mwc_ghosts_attachments.ConfigureWeapon(SWEP, "iw4", "launcher", {
})

if SERVER then return end

SWEP.WepSelectIcon = surface.GetTextureID("mwc/icons/mw2_javelin/weapon")
SWEP.IW4Icon = {Material("mwc/icons/mw2_javelin/weapon"), 7, 8, 297, 150}
killicon.Add("mwc_javelin", "mwc/icons/mw2_javelin/kill", Color(255, 80, 0, 255))
