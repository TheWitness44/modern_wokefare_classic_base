AddCSLuaFile()

include("animations.lua")
include("ads_motion.lua")
include("customization.lua")
AddCSLuaFile("mwc_iw4/gun.lua")
include("mwc_iw4/gun.lua")

SWEP.Base = "mwc_base"

SWEP.PrintName = "WA2000"
SWEP.Category = "Classic CoD"
SWEP.SubCategory = "Sniper Rifles"
SWEP.Slot = 3
SWEP.Spawnable = true
SWEP.AdminSpawnable = true
SWEP.UseHands = true
SWEP.HoldType = "Rifle"
SWEP.IW4AnimType = "sniper"
SWEP.IW4WeaponClass = "sniper"

SWEP.VModel = Model("models/weapons/mwc/c_wa2000.mdl")
SWEP.WorldModel = Model("models/weapons/mwc/w_wa2000.mdl")

SWEP.Trigger = {
    Time = 0
}

SWEP.Primary.Sound = Sound("mwc_iw4s.weap_wa2000_fire_plr")
SWEP.SuppressedSound = Sound("mwc_iw4s.weap_snipersilenced_fire_plr")
SWEP.SuppressedTrailingSound = Sound("mwc_iw4.mech_layer_s")
SWEP.DryFire = {Game = "iw4", Kind = "rifle"}
SWEP.Primary.Ammo = "SniperPenetratedRound"
SWEP.Primary.ClipSize = 6
SWEP.Primary.DefaultClip = SWEP.Primary.ClipSize * 4
SWEP.Primary.MaxAmmo = 48
SWEP.Primary.Automatic = false
SWEP.Primary.BurstRounds = 1
SWEP.Primary.BurstDelay = 0
SWEP.Primary.RPM = 20 / 0.05
SWEP.CanChamberRound = false
SWEP.CanDisableAimReload = false
SWEP.ReloadRechambers = false
SWEP.MoveSpeedMultiplier = 1
SWEP.AdsMoveSpeedMultiplier = 1
SWEP.SprintDurationScale = 1

SWEP.Projectile = {
    Class = "mwc_bullet",
    Speed = 33071,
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
        Hip = {Pitch = {10, 65}, Yaw = {50, -55}, CenterSpeed = 825},
        Ads = {Pitch = {10, 65}, Yaw = {50, -55}, CenterSpeed = 825}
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
    [HITGROUP_GENERIC] = 1, [HITGROUP_HEAD] = 1.5,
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
        Pos = Vector(-4.1848, -7.7167, -0.3768)
    },
    Idle = {
        Angles = Angle(0, 0, 0),
        Pos = Vector(0, 0, 0)
    }
}

SWEP.UniversalSightMounts = {
    att_iw4_scope = {AimPos = Vector(0.00333, 1.6145, 0.00209), AimAngles = Angle(0, 0, 0)},
    att_iw4_thermal = {AimPos = Vector(0.00333, -0.21515, 0.69761)},
    att_iw4_acog = {AimPos = Vector(0.00162, 3.47958, 0.54797)},
    att_ghosts_cqt = {
        Bone = "tag_acog_2",
        Position = Vector(-0.207574, 0, 0.467),
        Angles = Angle(0, 0, 0),
        Bodygroups = {},
        AimPos = Vector(0.00333, 1.69938, 0.21498),
        WorldPosition = Vector(-0.207574, 0, 0.467)
    },
    att_iw4_reddot = {
        Bone = "tag_acog_2",
        Position = Vector(0, 0, -0.0601),
        Angles = Angle(0, 0, 0),
        Bodygroups = {},
        AimPos = Vector(0.00333, -1.77332, 0.80748),
        ReticleLocal = Vector(1.3433, 0, 1.0156)
    },
    att_iw5_reddot = {
        Bone = "tag_acog_2",
        Position = Vector(0, -0.1886, -0.0178),
        Angles = Angle(0, 0, 0),
        Bodygroups = {},
        AimPos = Vector(0.00323, -1.37992, 0.76518),
        ReticleLocal = Vector(0.9499, -0.0001, 1.0579)
    },
    att_iw4_m200_scope = {
        Bone = "tag_acog_2",
        Position = Vector(0, 2.85013, 1.69861),
        Angles = Angle(0, 0, 0),
        Bodygroups = {},
        AimPos = Vector(0.00333, 1.16985, 0.33016)
    },
    att_iw4_barrett_scope = {
        Bone = "tag_acog_2",
        Position = Vector(0, 0.4223, -0.9582),
        Angles = Angle(0, 0, 0),
        Bodygroups = {},
        AimPos = Vector(0.03164, -0.02999, 0.36392)
    },
    att_iw4_m21ebr_scope = {
        Bone = "tag_acog_2",
        Position = Vector(0, -1.2002, 1.4114),
        Angles = Angle(0, 0, 0),
        Bodygroups = {},
        AimPos = Vector(0.00333, 0.72663, 0.55268)
    },
    att_iw5_eotech = {
        Bone = "tag_acog_2",
        Position = Vector(-0.0, 0.0, 0.0),
        WorldPosition = Vector(-0.0, 0.0, 0.0),
        Angles = Angle(0, 0, 0),
        Bodygroups = {},
        AimPos = Vector(0.0016, 2.2387, 0.387)
    },
    att_iw5_acog = {AimPos = Vector(0.0016, 3.4796, 0.548), Bodygroups = {}},
    att_iw5_thermal = {AimPos = Vector(0.0033, -0.2152, 0.6976), Bodygroups = {}},
    att_iw5_hybrid = {
        Bone = "tag_acog_2",
        Position = Vector(-0.0, 0.0, 0.0),
        WorldPosition = Vector(-0.0, 0.0, 0.0),
        Angles = Angle(0, 0, 0),
        Bodygroups = {},
        AimPos = Vector(0.0016, 0.0367, 0.3772)
    },
    att_iw5_hamr = {
        Bone = "tag_acog_2",
        Position = Vector(-0.0, 0.0, 0.1357),
        WorldPosition = Vector(-0.0, 0.0, 0.1357),
        Angles = Angle(0, 0, 0),
        Bodygroups = {},
        AimPos = Vector(0.0016, 3.319, 0.724)
    },
    att_iw5_as50_scope = {
        Bone = "tag_acog_2",
        Position = Vector(-0.0, 0.0, -0.2246),
        WorldPosition = Vector(-0.0, 0.0, -0.2246),
        Angles = Angle(0, 0, 0),
        Bodygroups = {},
        AimPos = Vector(-0.0515, 2.2638, 0.1951)
    },
    att_iw5_barrett_scope = {
        Bone = "tag_acog_2",
        Position = Vector(-0.0, -1.8157, -0.1449),
        WorldPosition = Vector(-0.0, -1.8157, -0.1449),
        Angles = Angle(0, 0, 0),
        Bodygroups = {},
        AimPos = Vector(-0.0148, 3.2805, 0.0998)
    },
    att_iw5_l118a_scope = {
        Bone = "tag_acog_2",
        Position = Vector(-0.0, 3.0665, 2.3676),
        WorldPosition = Vector(-0.0, 3.0665, 2.3676),
        Angles = Angle(0, 0, 0),
        Bodygroups = {},
        AimPos = Vector(-0.0005, 2.2351, 0.3001)
    },
    att_iw5_msr_scope = {
        Bone = "tag_acog_2",
        Position = Vector(-0.0, 1.3953, 2.4047),
        WorldPosition = Vector(-0.0, 1.3953, 2.4047),
        Angles = Angle(0, 0, 0),
        Bodygroups = {},
        AimPos = Vector(-0.0004, 2.3065, 0.1153)
    },
    att_iw5_rsass_scope = {
        Bone = "tag_acog_2",
        Position = Vector(-0.0, 3.0687, 2.4899),
        WorldPosition = Vector(-0.0, 3.0687, 2.4899),
        Angles = Angle(0, 0, 0),
        Bodygroups = {},
        AimPos = Vector(-0.0004, 1.8069, 0.27)
    },
}

SWEP.IW4Scope = {
    Model = Model("models/weapons/mwc/c_wa2000_scope.mdl"),
    WorldModel = Model("models/weapons/mwc/w_wa2000_scope.mdl"),
    HideModel = Model("models/weapons/mwc/c_wa2000_scope_hide.mdl"),
    LensMaterial = Material("models/mwc/wa2000/lens_rt"),
    FOV = 15,
    Size = 5562,
    AimPos = Vector(0.00333, 1.6145, 0.00209),
    Icon = Material("mwc/icons/mw2_wa2000/weapon")
}

SWEP.Shell = "mwc_shelleject_338"
SWEP.ShellEject = {View = "iw4:shellejects/rifle_view", World = "iw4:shellejects/rifle"}
SWEP.EjectPoints = {eject = Vector(-6.1, -0.95, 0.35)}
SWEP.EjectAngles = {eject = Angle(-30, -90, 0)}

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
    OpticRail = {Height = 0.126, Forward = 0},
    Families = {barrelrange = true, flashsuppress = true, fmj = true, silencer = true, xmags = true},
    Mounts = {muzzle = {Bone = "tag_silencer", Position = Vector(), Angles = Angle()},
        att_iw4_silencer = {Bonemerge = true}}
})

if SERVER then return end

SWEP.WepSelectIcon = surface.GetTextureID("mwc/icons/mw2_wa2000/weapon")
SWEP.IW4Icon = {Material("mwc/icons/mw2_wa2000/weapon"), 6, 2, 293, 152}
killicon.Add("mwc_wa2000", "mwc/icons/mw2_wa2000/kill", Color(255, 80, 0, 255))
