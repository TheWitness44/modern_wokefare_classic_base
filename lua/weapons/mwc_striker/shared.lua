AddCSLuaFile()

include("animations.lua")
include("ads_motion.lua")
include("customization.lua")
AddCSLuaFile("mwc_iw4/gun.lua")
include("mwc_iw4/gun.lua")

SWEP.Base = "mwc_base"

SWEP.PrintName = "Striker"
SWEP.Category = "Classic CoD"
SWEP.SubCategory = "Shotguns"
SWEP.Slot = 1
SWEP.Spawnable = true
SWEP.AdminSpawnable = true
SWEP.UseHands = true
SWEP.HoldType = "Shotgun"
SWEP.IW4AnimType = "other"
SWEP.IW4WeaponClass = "spread"

SWEP.VModel = Model("models/weapons/mwc/c_striker.mdl")
SWEP.WorldModel = Model("models/weapons/mwc/w_striker.mdl")

SWEP.Trigger = {
    Time = 0
}

SWEP.Primary.Sound = Sound("mwc_iw4s.weap_stryker_fire_plr")
SWEP.SuppressedSound = Sound("mwc_iw4s.weap_aa12silenced_fire_plr")
SWEP.SuppressedTrailingSound = Sound("mwc_iw4.mech_layer_h")
SWEP.DryFire = {Game = "iw4", Kind = "rifle"}
SWEP.Primary.Ammo = "buckshot"
SWEP.Primary.ClipSize = 12
SWEP.Primary.DefaultClip = SWEP.Primary.ClipSize * 4
SWEP.Primary.MaxAmmo = 60
SWEP.Primary.Automatic = false
SWEP.Primary.BurstRounds = 1
SWEP.Primary.BurstDelay = 0
SWEP.Primary.RPM = 60 / 0.17
SWEP.CanChamberRound = false
SWEP.CanDisableAimReload = false
SWEP.ReloadRechambers = false
SWEP.MoveSpeedMultiplier = 1
SWEP.AdsMoveSpeedMultiplier = 1
SWEP.SprintDurationScale = 1

SWEP.Projectile = {
    Class = "mwc_bullet",
    Speed = 14370,
    Gravity = 8,
    Penetrate = true
}

SWEP.ParticleEffects = {
    MuzzleFlash = "mwb_muzzle_sr_0",
    MuzzleFlash_Suppressed = "mwb_suppressor_0",
    Ejection = "mwb_shell_eject"
}

SWEP.GhostsMuzzleFX = {Class = "ar", ViewAttachment = "muzzle", WorldAttachment = "muzzle"}

SWEP.Firemodes = {
    {
        Name = "Semi Auto",
        OnSet = function(self)
            self.Primary.Automatic = false
            return "Firemode_Semi"
        end
    }
}

SWEP.IWSpread = {Stand = {5, 5}, Ducked = {5, 5}, Prone = {5, 5},
    DecayRate = 5, FireAdd = 0, TurnAdd = 0, MoveAdd = 0.1, DuckedDecay = 1, ProneDecay = 1,
    Ads = 5.5}
SWEP.Cone = {Hip = 1.0, Ads = 1.1, Increase = 0.012, AdsMultiplier = 0, Max = 1.4, DecaySpeed = 0.8}

SWEP.Recoil = {
    ViewKick = {
        Hip = {Pitch = {85, 95}, Yaw = {-55, 55}, CenterSpeed = 1000},
        Ads = {Pitch = {85, 95}, Yaw = {-55, 55}, CenterSpeed = 1000}
    },
    GunKick = {
        Hip = {Pitch = {50, 60}, Yaw = {-30, 30}, Accel = 1000, SpeedMax = 1200, SpeedDecay = 100, StaticDecay = 2},
        Ads = {Pitch = {0, 0}, Yaw = {0, 0}, Accel = 260, SpeedMax = 600, SpeedDecay = 50, StaticDecay = 10},
        MaxPitch = 80,
        MaxYaw = 15
    },
    Shake = 0.5, AdsShakeMultiplier = 0.5
}

SWEP.Bullet = {
    Damage = {150, 90},
    DropOffStartRange = 300 * 0.0254,
    EffectiveRange = (600 - 300) * 0.0254,
    Range = 200,
    Tracer = true,
    NumBullets = 6,
    PhysicsMultiplier = 1,
    HeadshotMultiplier = 1 / 2,
    Penetration = {
        DamageMultiplier = 1,
        MaxCount = 1,
        Thickness = 12
    }
}

SWEP.GhostsRelativeLocationDamage = {
    [HITGROUP_GENERIC] = 1, [HITGROUP_HEAD] = 1,
    [HITGROUP_CHEST] = 1, [HITGROUP_STOMACH] = 1,
    [HITGROUP_LEFTARM] = 1, [HITGROUP_RIGHTARM] = 1,
    [HITGROUP_LEFTLEG] = 1, [HITGROUP_RIGHTLEG] = 1,
    LowerArm = 0.95, LowerLeg = 0.95
}

SWEP.IWTracer = "iw4/shotgun"
SWEP.IWTracerFMJ = "iw4/fmj_tracer"

SWEP.Zoom = {
    CanHoldBreath = false,
    IdleSway = 1,
    FovMultiplier = 55 / 65,
    ViewModelFovMultiplier = 1,
    BreathingMultiplier = 1,
    MovementMultiplier = 1,
    AdsZoomInFrac = 0.5,
    AdsZoomOutFrac = 0.4,
    AdsViewBobMult = 0.25,
    Blur = {EyeFocusDistance = 10}
}

SWEP.WorldModelOffsets = {
    Bone = "ValveBiped.Bip01_R_Hand",
    Angles = Angle(0, 0, 0),
    Pos = Vector(0, 0, 0)
}

SWEP.ViewModelOffsets = {
    Aim = {
        Angles = Angle(0, 0, 0),
        Pos = Vector(-3.1847, -4.4289, 0.7588)
    },
    Idle = {
        Angles = Angle(0, 0, 0),
        Pos = Vector(0, 0, 0)
    }
}

SWEP.UniversalSightMounts = {
    att_iw4_reddot = {AimPos = Vector(0.1063, -0.6963, 0.10126)},
    att_iw4_eotech = {AimPos = Vector(-0.01448, 0.90278, -0.30285)},
    att_ghosts_cqt = {
        Bone = "tag_red_dot",
        Position = Vector(-0.207574, 0, 0.5271),
        Angles = Angle(0, 0, 0),
        Bodygroups = {sight_on = 1},
        AimPos = Vector(0.1063, 1.14291, -0.49128),
        WorldPosition = Vector(-0.207574, 0, 0.5271)
    },
    att_iw5_reddot = {AimPos = Vector(0.1063, -0.6963, 0.1013), Bodygroups = {sight_on = 1}},
    att_iw5_eotech = {AimPos = Vector(-0.0145, 0.9028, -0.3029), Bodygroups = {sight_on = 1}},
    att_iw5_acog = {
        Bone = "tag_eotech",
        Position = Vector(-0.0, 0.0, 0.0),
        WorldPosition = Vector(-0.0, 0.0, 0.0),
        Angles = Angle(0, 0, 0),
        Bodygroups = {sight_on = 1},
        AimPos = Vector(-0.0145, 3.0728, -0.1419)
    },
    att_iw5_hamr = {
        Bone = "tag_eotech",
        Position = Vector(-0.0, 0.0, 0.05),
        WorldPosition = Vector(-0.0, 0.0, 0.05),
        Angles = Angle(0, 0, 0),
        Bodygroups = {sight_on = 1},
        AimPos = Vector(-0.0145, 2.9122, 0.1198)
    },
}

SWEP.IW4Parts = {
    sight_on = {Base = true, reflex = false}
}

SWEP.Shell = "mwc_shelleject_12g"
SWEP.ShellEject = {View = "iw4:shellejects/shotgun_view", World = "iw4:shellejects/shotgun"}

SWEP.ProceduralMoveBob = true
SWEP.ProceduralIdleSway = true
SWEP.IdleSwayScale = 1
SWEP.IWMotion = {
    StandMove = {0, 0, -0.5}, StandRot = {0, 0, 0},
    StrafeMove = {0, 0.5, 0}, StrafeRot = {0, 0, 5},
    DuckedOfs = {0, 0.8, 0}, DuckedMove = {-0.5, 0, 0}, DuckedRot = {0, 0, 0},
    ProneOfs = {-0.5, 2, 0.8}, ProneMove = {-100, 3, -105}, ProneRot = {0, 220, -300},
    PosMoveRate = 6, PosProneMoveRate = 25, PosRotRate = 6, PosProneRotRate = 30,
    StandMoveMinSpeed = 0, DuckedMoveMinSpeed = 0, ProneMoveMinSpeed = 0,
    AdsAimPitch = -0.1
}
SWEP.IWIdle = {
    Hip = {Amount = 15, Speed = 5}, Ads = {Amount = 2, Speed = 0.8},
    CrouchFactor = 0.8, ProneFactor = 0.4, MW2 = true
}
SWEP.IWSway = {
    Hip = {MaxAngle = 20, LerpSpeed = 4, PitchScale = -1, YawScale = -1, HorizScale = 0.3, VertScale = 0.1},
    Ads = {MaxAngle = 8, LerpSpeed = 6, PitchScale = 0.1, YawScale = 0.1, HorizScale = 0.12, VertScale = 0.2}
}

SWEP.ClassicSprintLoop = true
SWEP.DisableTacStance = true

require("mwc_ghosts_attachments")
mwc_ghosts_attachments.ConfigureWeapon(SWEP, "iw4", "shotgun", {
    Optics = true,
    OpticRail = {Height = 0.1861, Forward = 0, Bodygroups = {default = {sight_on = 1}}},
    Families = {barrelrange = true, flashsuppress = true, fmj = true, grip = true, silencer = true, xmags = true},
    HiddenGrip = true,
    Mounts = {muzzle = {Bone = "tag_silencer", Position = Vector(), Angles = Angle()},
        att_iw4_silencer = {Bonemerge = true}}
})

if SERVER then return end

SWEP.WepSelectIcon = surface.GetTextureID("mwc/icons/mw2_striker/weapon")
SWEP.IW4Icon = {Material("mwc/icons/mw2_striker/weapon"), 42, 5, 274, 147}
killicon.Add("mwc_striker", "mwc/icons/mw2_striker/kill", Color(255, 80, 0, 255))
