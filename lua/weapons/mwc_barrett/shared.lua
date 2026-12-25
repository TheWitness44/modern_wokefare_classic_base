AddCSLuaFile()

include("animations.lua")
include("ads_motion.lua")
include("customization.lua")
AddCSLuaFile("mwc_iw4/gun.lua")
include("mwc_iw4/gun.lua")

SWEP.Base = "mwc_base"

SWEP.PrintName = "Barrett M82A1"
SWEP.Category = "Classic CoD"
SWEP.SubCategory = "Sniper Rifles"
SWEP.Slot = 3
SWEP.Spawnable = true
SWEP.AdminSpawnable = true
SWEP.UseHands = true
SWEP.HoldType = "Rifle"
SWEP.IW4AnimType = "sniper"
SWEP.IW4WeaponClass = "sniper"

SWEP.VModel = Model("models/weapons/mwc/c_barrett.mdl")
SWEP.WorldModel = Model("models/weapons/mwc/w_barrett.mdl")

SWEP.Trigger = {
    Time = 0
}

SWEP.Primary.Sound = Sound("mwc_iw4s.weap_barrett_fire_plr")
SWEP.SuppressedSound = Sound("mwc_iw4s.weap_snipersilenced_fire_plr")
SWEP.SuppressedTrailingSound = Sound("mwc_iw4.mech_layer_s")
SWEP.DryFire = {Game = "iw4", Kind = "rifle"}
SWEP.Primary.Ammo = "SniperPenetratedRound"
SWEP.Primary.ClipSize = 10
SWEP.Primary.DefaultClip = SWEP.Primary.ClipSize * 4
SWEP.Primary.MaxAmmo = 60
SWEP.Primary.Automatic = false
SWEP.Primary.BurstRounds = 1
SWEP.Primary.BurstDelay = 0
SWEP.Primary.RPM = 12 / 0.05
SWEP.CanChamberRound = false
SWEP.CanDisableAimReload = false
SWEP.ReloadRechambers = false
SWEP.MoveSpeedMultiplier = 1
SWEP.AdsMoveSpeedMultiplier = 1
SWEP.SprintDurationScale = 1

SWEP.Projectile = {
    Class = "mwc_bullet",
    Speed = 33583,
    Gravity = 8,
    Penetrate = true
}

SWEP.ParticleEffects = {
    MuzzleFlash = "mwb_muzzle_sr_0",
    MuzzleFlash_Suppressed = "mwb_suppressor_0",
    Ejection = "mwb_shell_eject"
}

SWEP.GhostsMuzzleFX = {Class = "snp", ViewAttachment = "muzzle", WorldAttachment = "muzzle"}

SWEP.Firemodes = {
    {
        Name = "Semi Auto",
        OnSet = function(self)
            self.Primary.Automatic = false
            return "Firemode_Semi"
        end
    }
}

SWEP.IWSpread = {Stand = {10, 15}, Ducked = {9.5, 14}, Prone = {9, 13},
    DecayRate = 5, FireAdd = 1, TurnAdd = 0, MoveAdd = 5, DuckedDecay = 1, ProneDecay = 1,
    Ads = 0}
SWEP.Cone = {Hip = 0.6, Ads = 0, Increase = 0.012, AdsMultiplier = 0, Max = 1.4, DecaySpeed = 0.8}

SWEP.Recoil = {
    ViewKick = {
        Hip = {Pitch = {80, 95}, Yaw = {-80, -95}, CenterSpeed = 1000},
        Ads = {Pitch = {80, 95}, Yaw = {-80, -95}, CenterSpeed = 1000}
    },
    GunKick = {
        Hip = {Pitch = {80, 85}, Yaw = {-35, 35}, Accel = 1000, SpeedMax = 1200, SpeedDecay = 100, StaticDecay = 100},
        Ads = {Pitch = {0, 0}, Yaw = {0, 0}, Accel = 600, SpeedMax = 600, SpeedDecay = 100, StaticDecay = 100},
        MaxPitch = 30,
        MaxYaw = 15
    },
    Shake = 0.5, AdsShakeMultiplier = 0.5
}

SWEP.Bullet = {
    Damage = {70, 70},
    DropOffStartRange = 4000 * 0.0254,
    EffectiveRange = (5000 - 4000) * 0.0254,
    Range = 200,
    Tracer = true,
    NumBullets = 1,
    PhysicsMultiplier = 1,
    HeadshotMultiplier = 1.5 / 2,
    Penetration = {
        DamageMultiplier = 1,
        MaxCount = 2,
        Thickness = 20
    }
}

SWEP.GhostsRelativeLocationDamage = {
    [HITGROUP_GENERIC] = 1, [HITGROUP_HEAD] = 2,
    [HITGROUP_CHEST] = 1.5, [HITGROUP_STOMACH] = 1.5,
    [HITGROUP_LEFTARM] = 1.45, [HITGROUP_RIGHTARM] = 1.45,
    [HITGROUP_LEFTLEG] = 1.2, [HITGROUP_RIGHTLEG] = 1.2
}

SWEP.IWTracer = "iw4/sniper"
SWEP.IWTracerFMJ = "iw4/sniper_fmj_tracer"

SWEP.Zoom = {
    CanHoldBreath = false,
    IdleSway = 1,
    FovMultiplier = 15 / 65,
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
        Angles = Angle(0, 0, 0),
        Pos = Vector(-4.0569, -6.0394, 1.2267)
    },
    Idle = {
        Angles = Angle(0, 0, 0),
        Pos = Vector(0, 0, 0)
    }
}

SWEP.UniversalSightMounts = {
    att_iw4_scope = {AimPos = Vector(-0.02557, 1.88891, 0.00918), AimAngles = Angle(0, 0, 0)},
    att_iw4_thermal = {AimPos = Vector(-0.05389, -1.53453, 0.16574)},
    att_iw4_acog = {AimPos = Vector(-0.05191, 1.06175, 0.13211)},
    att_ghosts_cqt = {
        Bone = "tag_acog_2",
        Position = Vector(-0.207574, 0, 0.6103),
        Angles = Angle(0, 0, 0),
        Bodygroups = {},
        AimPos = Vector(-0.05387, 0.61829, -0.33977),
        WorldPosition = Vector(-0.207574, 0, 0.6103)
    },
    att_iw4_reddot = {
        Bone = "tag_acog_2",
        Position = Vector(0, 0, 0.0832),
        Angles = Angle(0, 0, 0),
        Bodygroups = {},
        AimPos = Vector(-0.05387, -2.85441, 0.25273),
        ReticleLocal = Vector(1.3433, 0, 1.1589)
    },
    att_iw5_reddot = {
        Bone = "tag_acog_2",
        Position = Vector(0, -0.1886, 0.1255),
        Angles = Angle(0, 0, 0),
        Bodygroups = {},
        AimPos = Vector(-0.05397, -2.46101, 0.21043),
        ReticleLocal = Vector(0.9499, -0.0001, 1.2012)
    },
    att_iw4_m200_scope = {
        Bone = "tag_acog_2",
        Position = Vector(0, 1.35013, 1.84191),
        Angles = Angle(0, 0, 0),
        Bodygroups = {},
        AimPos = Vector(-0.05387, 1.58876, -0.2246)
    },
    att_iw4_m21ebr_scope = {
        Bone = "tag_acog_2",
        Position = Vector(0, -3.0622, 1.5247),
        Angles = Angle(0, 0, 0),
        Bodygroups = {},
        AimPos = Vector(-0.05387, 1.50754, 0.02793)
    },
    att_iw4_wa2000_scope = {
        Bone = "tag_acog_2",
        Position = Vector(0, 0.0166, 1.8216),
        Angles = Angle(0, 0, 0),
        Bodygroups = {},
        AimPos = Vector(-0.05387, 2.50146, -0.40941)
    },
    att_iw5_eotech = {
        Bone = "tag_acog_2",
        Position = Vector(-0.0, 0.0, 0.0),
        WorldPosition = Vector(-0.0, 0.0, 0.0),
        Angles = Angle(0, 0, 0),
        Bodygroups = {},
        AimPos = Vector(-0.0519, -0.1791, -0.0289)
    },
    att_iw5_acog = {AimPos = Vector(-0.0519, 1.0617, 0.1321), Bodygroups = {}},
    att_iw5_thermal = {AimPos = Vector(-0.0539, -1.5345, 0.1657), Bodygroups = {}},
    att_iw5_hybrid = {
        Bone = "tag_acog_2",
        Position = Vector(-0.0, -0.707, 0.0),
        WorldPosition = Vector(-0.0, -0.707, 0.0),
        Angles = Angle(0, 0, 0),
        Bodygroups = {},
        AimPos = Vector(-0.0519, -1.6742, -0.0387)
    },
    att_iw5_hamr = {
        Bone = "tag_acog_2",
        Position = Vector(-0.0, 0.0, 0.1357),
        WorldPosition = Vector(-0.0, 0.0, 0.1357),
        Angles = Angle(0, 0, 0),
        Bodygroups = {},
        AimPos = Vector(-0.0519, 0.9012, 0.3081)
    },
    att_iw5_as50_scope = {
        Bone = "tag_acog_2",
        Position = Vector(-0.0, -1.9273, -0.2074),
        WorldPosition = Vector(-0.0, -1.9273, -0.2074),
        Angles = Angle(0, 0, 0),
        Bodygroups = {},
        AimPos = Vector(-0.105, 1.7732, -0.238)
    },
    att_iw5_barrett_scope = {
        Bone = "tag_acog_2",
        Position = Vector(-0.0, -3.7783, -0.2941),
        WorldPosition = Vector(-0.0, -3.7783, -0.2941),
        Angles = Angle(0, 0, 0),
        Bodygroups = {},
        AimPos = Vector(-0.0683, 2.8253, -0.1669)
    },
    att_iw5_msr_scope = {
        Bone = "tag_acog_2",
        Position = Vector(-0.0, 0.0, 2.331),
        WorldPosition = Vector(-0.0, 0.0, 2.331),
        Angles = Angle(0, 0, 0),
        Bodygroups = {},
        AimPos = Vector(-0.0539, 1.2839, -0.2269)
    },
    att_iw5_rsass_scope = {
        Bone = "tag_acog_2",
        Position = Vector(-0.0, 2.0633, 2.5345),
        WorldPosition = Vector(-0.0, 2.0633, 2.5345),
        Angles = Angle(0, 0, 0),
        Bodygroups = {},
        AimPos = Vector(-0.0539, 0.3944, -0.1905)
    },
}

SWEP.IW4Scope = {
    Model = Model("models/weapons/mwc/c_barrett_scope.mdl"),
    WorldModel = Model("models/weapons/mwc/w_barrett_scope.mdl"),
    HideModel = Model("models/weapons/mwc/c_barrett_scope_hide.mdl"),
    LensMaterial = Material("models/mwc/barrett/lens_rt"),
    FOV = 15,
    Size = 4943.6,
    AimPos = Vector(-0.02557, 1.88891, 0.00918),
    Icon = Material("mwc/icons/mw2_barrett/weapon")
}

SWEP.IW4Parts = {
    tip = {Base = true, silencer = false}
}

SWEP.Shell = "mwc_shelleject_50bmg"
SWEP.ShellEject = {View = "iw4:shellejects/rifle_view", World = "iw4:shellejects/rifle"}

SWEP.ProceduralMoveBob = true
SWEP.ProceduralIdleSway = true
SWEP.IdleSwayScale = 1
SWEP.IWMotion = {
    StandMove = {0, 0, -0.5}, StandRot = {0, 0, 0},
    StrafeMove = {0, 0.5, 0}, StrafeRot = {0, 0, 5},
    DuckedOfs = {0, 0.8, 0}, DuckedMove = {-0.5, 0, 0}, DuckedRot = {0, 0, 0},
    ProneOfs = {-2, 1.5, 0.8}, ProneMove = {-55, 3, -145}, ProneRot = {0, 220, -200},
    PosMoveRate = 6, PosProneMoveRate = 25, PosRotRate = 6, PosProneRotRate = 30,
    StandMoveMinSpeed = 0, DuckedMoveMinSpeed = 0, ProneMoveMinSpeed = 0,
    AdsAimPitch = 0
}
SWEP.IWIdle = {
    Hip = {Amount = 15, Speed = 5}, Ads = {Amount = 40, Speed = 1.5},
    CrouchFactor = 1, ProneFactor = 1, MW2 = true
}
SWEP.IWSway = {
    Hip = {MaxAngle = 20, LerpSpeed = 4, PitchScale = -1, YawScale = -1, HorizScale = 0.3, VertScale = 0.1},
    Ads = {MaxAngle = 2, LerpSpeed = 6, PitchScale = 0, YawScale = 0, HorizScale = 0, VertScale = 0}
}

SWEP.ClassicSprintLoop = true
SWEP.DisableTacStance = true

require("mwc_ghosts_attachments")
mwc_ghosts_attachments.ConfigureWeapon(SWEP, "iw4", "sniper", {
    Optics = true,
    OpticRail = {Height = 0.2693, Forward = 0},
    Families = {barrelrange = true, flashsuppress = true, fmj = true, silencer = true, xmags = true},
    Mounts = {muzzle = {Bone = "tag_silencer", Position = Vector(), Angles = Angle()},
        att_iw4_silencer = {Bonemerge = true}}
})

if SERVER then return end

SWEP.WepSelectIcon = surface.GetTextureID("mwc/icons/mw2_barrett/weapon")
SWEP.IW4Icon = {Material("mwc/icons/mw2_barrett/weapon"), 2, 11, 300, 130}
killicon.Add("mwc_barrett", "mwc/icons/mw2_barrett/kill", Color(255, 80, 0, 255))
