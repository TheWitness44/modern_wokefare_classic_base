AddCSLuaFile()

include("animations.lua")
include("ads_motion.lua")
include("customization.lua")
AddCSLuaFile("mwc_iw4/gun.lua")
include("mwc_iw4/gun.lua")

SWEP.Base = "mwc_base"

SWEP.PrintName = "MK14 EBR (Sniper)"
SWEP.Category = "Classic CoD"
SWEP.SubCategory = "Sniper Rifles"
SWEP.Slot = 3
SWEP.Spawnable = true
SWEP.AdminSpawnable = true
SWEP.UseHands = true
SWEP.HoldType = "Rifle"
SWEP.IW4AnimType = "sniper"
SWEP.IW4WeaponClass = "sniper"

SWEP.VModel = Model("models/weapons/mwc/c_m21ebr.mdl")
SWEP.WorldModel = Model("models/weapons/mwc/w_m21ebr.mdl")

SWEP.Trigger = {
    Time = 0
}

SWEP.Primary.Sound = Sound("mwc_iw4s.weap_m14sniper_fire_plr")
SWEP.SuppressedSound = Sound("mwc_iw4s.weap_snipersilenced_fire_plr")
SWEP.SuppressedTrailingSound = Sound("mwc_iw4.mech_layer_s")
SWEP.DryFire = {Game = "iw4", Kind = "rifle"}
SWEP.Primary.Ammo = "SniperPenetratedRound"
SWEP.Primary.ClipSize = 20
SWEP.Primary.DefaultClip = SWEP.Primary.ClipSize * 4
SWEP.Primary.MaxAmmo = 60
SWEP.Primary.Automatic = false
SWEP.Primary.BurstRounds = 1
SWEP.Primary.BurstDelay = 0
SWEP.Primary.RPM = 16 / 0.05
SWEP.CanChamberRound = false
SWEP.CanDisableAimReload = false
SWEP.ReloadRechambers = false
SWEP.MoveSpeedMultiplier = 1
SWEP.AdsMoveSpeedMultiplier = 1
SWEP.SprintDurationScale = 1

SWEP.Projectile = {
    Class = "mwc_bullet",
    Speed = 32283,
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
        Hip = {Pitch = {-30, 50}, Yaw = {40, -45}, CenterSpeed = 750},
        Ads = {Pitch = {-30, 50}, Yaw = {40, -45}, CenterSpeed = 750}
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
    [HITGROUP_GENERIC] = 1, [HITGROUP_HEAD] = 1.75,
    [HITGROUP_CHEST] = 1.5, [HITGROUP_STOMACH] = 1,
    [HITGROUP_LEFTARM] = 1, [HITGROUP_RIGHTARM] = 1,
    [HITGROUP_LEFTLEG] = 1, [HITGROUP_RIGHTLEG] = 1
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
    AdsZoomInFrac = 0.05,
    AdsZoomOutFrac = 0.05,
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
        Pos = Vector(-3.7046, -8.9181, 0.4832)
    },
    Idle = {
        Angles = Angle(0, 0, 0),
        Pos = Vector(0, 0, 0)
    }
}

SWEP.UniversalSightMounts = {
    att_iw4_scope = {AimPos = Vector(0.00423, 1.50538, 0.02043), AimAngles = Angle(0, 0, 0)},
    att_iw4_thermal = {AimPos = Vector(0.00423, 0.61917, 0.15518)},
    att_iw4_acog = {AimPos = Vector(0.00629, 4.21205, 0.00966)},
    att_ghosts_cqt = {
        Bone = "tag_acog_2",
        Position = Vector(-0.207574, 1.75, 0.471),
        Angles = Angle(0, 0, 0),
        Bodygroups = {},
        AimPos = Vector(0.00427, 0.72812, -0.32798),
        WorldPosition = Vector(-0.207574, 1.75, 0.471)
    },
    att_iw4_reddot = {
        Bone = "tag_acog_2",
        Position = Vector(0, 1.75, -0.0561),
        Angles = Angle(0, 0, 0),
        Bodygroups = {},
        AimPos = Vector(0.00427, -2.74458, 0.26452),
        ReticleLocal = Vector(3.0933, 0, 1.0196)
    },
    att_iw5_reddot = {
        Bone = "tag_acog_2",
        Position = Vector(0, 1.5614, -0.0138),
        Angles = Angle(0, 0, 0),
        Bodygroups = {},
        AimPos = Vector(0.00417, -2.35118, 0.22222),
        ReticleLocal = Vector(2.6999, -0.0001, 1.0619)
    },
    att_iw4_m200_scope = {
        Bone = "tag_acog_2",
        Position = Vector(0, 2.27013, 1.70261),
        Angles = Angle(0, 0, 0),
        Bodygroups = {},
        AimPos = Vector(0.00427, 2.52859, -0.2128)
    },
    att_iw4_barrett_scope = {
        Bone = "tag_acog_2",
        Position = Vector(0, -1.3127, -1.0042),
        Angles = Angle(0, 0, 0),
        Bodygroups = {},
        AimPos = Vector(0.03258, 2.48375, -0.12904)
    },
    att_iw4_wa2000_scope = {
        Bone = "tag_acog_2",
        Position = Vector(0, 1.8346, 1.6823),
        Angles = Angle(0, 0, 0),
        Bodygroups = {},
        AimPos = Vector(0.00427, 2.5433, -0.39761)
    },
    att_iw5_eotech = {
        Bone = "tag_acog_2",
        Position = Vector(-0.0, 1.0496, 0.0),
        WorldPosition = Vector(-0.0, 1.0496, 0.0),
        Angles = Angle(0, 0, 0),
        Bodygroups = {},
        AimPos = Vector(0.0063, 1.9215, -0.1513)
    },
    att_iw5_acog = {
        Bone = "tag_acog_2",
        Position = Vector(-0.0, 0.1822, 0.0),
        WorldPosition = Vector(-0.0, 0.1822, 0.0),
        Angles = Angle(0, 0, 0),
        Bodygroups = {},
        AimPos = Vector(0.0063, 4.0298, 0.0097)
    },
    att_iw5_thermal = {AimPos = Vector(0.0042, 0.6192, 0.1552), Bodygroups = {}},
    att_iw5_hybrid = {
        Bone = "tag_acog_2",
        Position = Vector(-0.0, 0.0, 0.0),
        WorldPosition = Vector(-0.0, 0.0, 0.0),
        Angles = Angle(0, 0, 0),
        Bodygroups = {},
        AimPos = Vector(0.0063, 0.7691, -0.1611)
    },
    att_iw5_hamr = {
        Bone = "tag_acog_2",
        Position = Vector(-0.0, 0.4045, 0.1357),
        WorldPosition = Vector(-0.0, 0.4045, 0.1357),
        Angles = Angle(0, 0, 0),
        Bodygroups = {},
        AimPos = Vector(0.0063, 3.6469, 0.1857)
    },
    att_iw5_as50_scope = {
        Bone = "tag_acog_2",
        Position = Vector(-0.0, 0.0, -0.1924),
        WorldPosition = Vector(-0.0, 0.0, -0.1924),
        Angles = Angle(0, 0, 0),
        Bodygroups = {},
        AimPos = Vector(-0.0468, 2.9962, -0.3754)
    },
    att_iw5_barrett_scope = {
        Bone = "tag_acog_2",
        Position = Vector(-0.0, -2.201, -0.177),
        WorldPosition = Vector(-0.0, -2.201, -0.177),
        Angles = Angle(0, 0, 0),
        Bodygroups = {},
        AimPos = Vector(-0.0101, 4.3982, -0.4064)
    },
    att_iw5_l118a_scope = {
        Bone = "tag_acog_2",
        Position = Vector(-0.0, 2.4175, 2.4673),
        WorldPosition = Vector(-0.0, 2.4175, 2.4673),
        Angles = Angle(0, 0, 0),
        Bodygroups = {},
        AimPos = Vector(0.0042, 3.6165, -0.3379)
    },
    att_iw5_msr_scope = {
        Bone = "tag_acog_2",
        Position = Vector(-0.0, 1.8947, 2.3467),
        WorldPosition = Vector(-0.0, 1.8947, 2.3467),
        Angles = Angle(0, 0, 0),
        Bodygroups = {},
        AimPos = Vector(0.0043, 2.5395, -0.365)
    },
    att_iw5_rsass_scope = {
        Bone = "tag_acog_2",
        Position = Vector(-0.0, 3.2891, 2.5159),
        WorldPosition = Vector(-0.0, 3.2891, 2.5159),
        Angles = Angle(0, 0, 0),
        Bodygroups = {},
        AimPos = Vector(0.0043, 2.3189, -0.2943)
    },
}

SWEP.IW4Scope = {
    Model = Model("models/weapons/mwc/c_m21ebr_scope.mdl"),
    WorldModel = Model("models/weapons/mwc/w_m21ebr_scope.mdl"),
    HideModel = Model("models/weapons/mwc/c_m21ebr_scope_hide.mdl"),
    LensMaterial = Material("models/mwc/m21ebr/lens_rt"),
    FOV = 15,
    Size = 5305.8,
    AimPos = Vector(0.00423, 1.50538, 0.02043),
    Icon = Material("mwc/icons/mw2_m21ebr/weapon")
}

SWEP.Shell = "mwc_shelleject_308"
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
    OpticRail = {Height = 0.13, Forward = 0},
    Families = {barrelrange = true, flashsuppress = true, fmj = true, silencer = true, xmags = true},
    Mounts = {muzzle = {Bone = "tag_silencer", Position = Vector(), Angles = Angle()},
        att_iw4_silencer = {Bonemerge = true}}
})

if SERVER then return end

SWEP.WepSelectIcon = surface.GetTextureID("mwc/icons/mw2_m21ebr/weapon")
SWEP.IW4Icon = {Material("mwc/icons/mw2_m21ebr/weapon"), 0, 3, 300, 132}
killicon.Add("mwc_m21ebr", "mwc/icons/mw2_m21ebr/kill", Color(255, 80, 0, 255))
