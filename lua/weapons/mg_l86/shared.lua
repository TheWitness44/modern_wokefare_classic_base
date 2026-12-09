AddCSLuaFile()

include("animations.lua")
include("ads_motion.lua")
include("customization.lua")
AddCSLuaFile("mwc_iw4/gun.lua")
include("mwc_iw4/gun.lua")

SWEP.Base = "mwc_base"

SWEP.PrintName = "L86 LSW"
SWEP.Category = "Classic CoD"
SWEP.SubCategory = "Light Machine Guns"
SWEP.Slot = 2
SWEP.Spawnable = true
SWEP.AdminSpawnable = true
SWEP.UseHands = true
SWEP.HoldType = "Saw"
SWEP.IW4AnimType = "autorifle"
SWEP.IW4WeaponClass = "mg"

SWEP.VModel = Model("models/weapons/mwc/c_l86.mdl")
SWEP.WorldModel = Model("models/weapons/mwc/w_l86.mdl")

SWEP.Trigger = {
    Time = 0
}

SWEP.Primary.Sound = Sound("mwc_iw4s.weap_sa80_fire_plr")
SWEP.Primary.TrailingSound = Sound("mwc_iw4.mech_layer_h")
SWEP.SuppressedSound = Sound("mwc_iw4s.weap_lmgsilenced_fire_plr")
SWEP.SuppressedTrailingSound = Sound("mwc_iw4.mech_layer_h")
SWEP.DryFire = {Game = "iw4", Kind = "smg"}
SWEP.Primary.Ammo = "ar2"
SWEP.Primary.ClipSize = 120
SWEP.Primary.DefaultClip = SWEP.Primary.ClipSize * 4
SWEP.Primary.MaxAmmo = 360
SWEP.Primary.Automatic = true
SWEP.Primary.BurstRounds = 1
SWEP.Primary.BurstDelay = 0
SWEP.Primary.RPM = 60 / 0.075
SWEP.CanChamberRound = false
SWEP.CanDisableAimReload = false
SWEP.ReloadRechambers = false
SWEP.MoveSpeedMultiplier = 1
SWEP.AdsMoveSpeedMultiplier = 1
SWEP.SprintDurationScale = 1

SWEP.Projectile = {
    Class = "mwc_bullet",
    Speed = 38189,
    Gravity = 8,
    Penetrate = true
}

SWEP.ParticleEffects = {
    MuzzleFlash = "mwb_muzzle_sr_0",
    MuzzleFlash_Suppressed = "mwb_suppressor_0",
    Ejection = "mwb_shell_eject"
}

SWEP.GhostsMuzzleFX = {Class = "lmg", ViewAttachment = "muzzle", WorldAttachment = "muzzle"}

SWEP.Firemodes = {
    {
        Name = "Automatic",
        OnSet = function(self)
            self.Primary.Automatic = true
            self.Primary.BurstRounds = 1
            self.Primary.BurstDelay = 0
            return "Firemode_Auto"
        end
    },
    {
        Name = "Semi Auto",
        OnSet = function(self)
            self.Primary.Automatic = false
            self.Primary.BurstRounds = 1
            self.Primary.BurstDelay = 0
            return "Firemode_Semi"
        end
    }
}

SWEP.IWSpread = {Stand = {4, 10}, Ducked = {3.5, 8}, Prone = {3, 6},
    DecayRate = 4, FireAdd = 0.6, TurnAdd = 0, MoveAdd = 5, DuckedDecay = 1.05, ProneDecay = 1.1,
    Ads = 0}
SWEP.Cone = {Hip = 0.6, Ads = 0, Increase = 0.012, AdsMultiplier = 0, Max = 1.4, DecaySpeed = 0.8}

SWEP.Recoil = {
    ViewKick = {
        Hip = {Pitch = {20, 65}, Yaw = {-80, 80}, CenterSpeed = 1700},
        Ads = {Pitch = {20, 65}, Yaw = {-80, 80}, CenterSpeed = 1700}
    },
    GunKick = {
        Hip = {Pitch = {5, 15}, Yaw = {5, -5}, Accel = 800, SpeedMax = 2000, SpeedDecay = 16, StaticDecay = 20},
        Ads = {Pitch = {5, 15}, Yaw = {-5, 10}, Accel = 800, SpeedMax = 2000, SpeedDecay = 32, StaticDecay = 40},
        MaxPitch = 8,
        MaxYaw = 25
    },
    Shake = 0.5, AdsShakeMultiplier = 0.5
}

SWEP.Bullet = {
    Damage = {40, 40},
    DropOffStartRange = 1500 * 0.0254,
    EffectiveRange = (2000 - 1500) * 0.0254,
    Range = 200,
    Tracer = true,
    NumBullets = 1,
    PhysicsMultiplier = 1,
    HeadshotMultiplier = 1.4 / 2,
    Penetration = {
        DamageMultiplier = 1,
        MaxCount = 2,
        Thickness = 20
    }
}

SWEP.GhostsRelativeLocationDamage = {
    [HITGROUP_GENERIC] = 1, [HITGROUP_HEAD] = 1.4,
    [HITGROUP_CHEST] = 1, [HITGROUP_STOMACH] = 1,
    [HITGROUP_LEFTARM] = 1, [HITGROUP_RIGHTARM] = 1,
    [HITGROUP_LEFTLEG] = 1, [HITGROUP_RIGHTLEG] = 1,
    LowerArm = 0.8, LowerLeg = 0.8
}

SWEP.IWTracer = "iw4/lmg"
SWEP.IWTracerFMJ = "iw4/fmj_tracer"

SWEP.Zoom = {
    CanHoldBreath = false,
    IdleSway = 1,
    FovMultiplier = 50 / 65,
    ViewModelFovMultiplier = 1,
    BreathingMultiplier = 1,
    MovementMultiplier = 1,
    AdsZoomInFrac = 0.75,
    AdsZoomOutFrac = 0.4,
    AdsViewBobMult = 0.2,
    Blur = {EyeFocusDistance = 10}
}

SWEP.WorldModelOffsets = {
    Bone = "ValveBiped.Bip01_R_Hand",
    Angles = Angle(0, 0, 0),
    Pos = Vector(0, 0, 0)
}

SWEP.ViewModelOffsets = {
    Aim = {
        Angles = Angle(-1.1926, 0, 0),
        Pos = Vector(-2.6228, -2.2655, 0.9616)
    },
    Idle = {
        Angles = Angle(0, 0, 0),
        Pos = Vector(0, 0, 0)
    }
}

SWEP.UniversalSightMounts = {
    att_iw4_reddot = {AimPos = Vector(-0.00236, 0.5128, -0.04249)},
    att_iw4_thermal = {AimPos = Vector(-0.00236, -0.04841, -0.09522)},
    att_iw4_eotech = {AimPos = Vector(-0.00562, 1.20644, -0.41302)},
    att_iw4_acog = {AimPos = Vector(-0.00095, 5.54394, -0.947)},
    att_ghosts_cqt = {
        Bone = "tag_red_dot",
        Position = Vector(-0.207574, -0.4568, 0.5622),
        Angles = Angle(0, 0, 0),
        Bodygroups = {iron_sight = 1},
        AimPos = Vector(-0.00236, 1.65216, -0.67015),
        WorldPosition = Vector(-0.207574, -0.4568, 0.5622)
    },
    att_iw5_reddot = {AimPos = Vector(-0.0024, 0.5128, -0.0425), Bodygroups = {iron_sight = 1}},
    att_iw5_eotech = {AimPos = Vector(-0.0056, 1.2064, -0.413), Bodygroups = {iron_sight = 1}},
    att_iw5_acog = {AimPos = Vector(-0.0024, 3.5128, -0.1926), Bodygroups = {iron_sight = 1}},
    att_iw5_thermal = {AimPos = Vector(-0.0024, -0.0484, -0.0952), Bodygroups = {iron_sight = 1}},
    att_iw5_hybrid = {
        Bone = "tag_acog_2",
        Position = Vector(-0.0, 0.0, 0.0),
        WorldPosition = Vector(-0.0, 0.0, 0.0),
        Angles = Angle(0, 0, 0),
        Bodygroups = {iron_sight = 1},
        AimPos = Vector(-0.0024, 0.0699, -0.3719)
    },
    att_iw5_hamr = {
        Bone = "tag_acog_2",
        Position = Vector(-0.0, 0.0, 0.1357),
        WorldPosition = Vector(-0.0, 0.0, 0.1357),
        Angles = Angle(0, 0, 0),
        Bodygroups = {iron_sight = 1},
        AimPos = Vector(-0.0024, 3.3522, -0.0166)
    },
}

SWEP.IW4OwnOptics = {
    att_iw4_acog = {
        Model = Model("models/weapons/mwc/c_l86_optic.mdl"),
        WorldModel = Model("models/weapons/mwc/w_l86_optic.mdl"),
        MountBone = "tag_sa80_scope",
        LocalOffset = Vector(-2.4291, 0, 1.1399)
    }
}

SWEP.IW4Parts = {
    foregrip = {Base = false, grip = true},
    iron_sight = {Base = true, acog = false, eotech = false, reflex = false, thermal = false}
}

SWEP.Shell = "mwc_shelleject_556"
SWEP.ShellEject = {View = "iw4:shellejects/rifle_view", World = "iw4:shellejects/rifle"}

SWEP.ProceduralMoveBob = true
SWEP.ProceduralIdleSway = true
SWEP.IdleSwayScale = 1
SWEP.IWMotion = {
    StandMove = {0, 0, -0.5}, StandRot = {0, 0, 0},
    StrafeMove = {0, 0.5, 0}, StrafeRot = {0, 0, 5},
    DuckedOfs = {0, 0.8, 0}, DuckedMove = {-0.5, 0, 0}, DuckedRot = {0, 0, 0},
    ProneOfs = {-2, 1, 0}, ProneMove = {-160, 3, -120}, ProneRot = {0, 300, -300},
    PosMoveRate = 6, PosProneMoveRate = 25, PosRotRate = 6, PosProneRotRate = 30,
    StandMoveMinSpeed = 0, DuckedMoveMinSpeed = 0, ProneMoveMinSpeed = 0,
    AdsAimPitch = 0
}
SWEP.IWIdle = {
    Hip = {Amount = 15, Speed = 5}, Ads = {Amount = 2, Speed = 0.8},
    CrouchFactor = 0.75, ProneFactor = 0.4, MW2 = true
}
SWEP.IWSway = {
    Hip = {MaxAngle = 20, LerpSpeed = 4, PitchScale = -1, YawScale = -1, HorizScale = 0, VertScale = 0.1},
    Ads = {MaxAngle = 2, LerpSpeed = 6, PitchScale = 0.1, YawScale = 0.1, HorizScale = 0.3, VertScale = 0.25}
}

SWEP.ClassicSprintLoop = true
SWEP.DisableTacStance = true

require("mwc_ghosts_attachments")
mwc_ghosts_attachments.ConfigureWeapon(SWEP, "iw4", "lmg", {
    Optics = true,
    OpticRail = {Height = 0.2212, Forward = 0, Bodygroups = {default = {iron_sight = 1}}},
    Families = {barrelrange = true, firetypeburst = true, firetypesingle = true, flashsuppress = true, fmj = true, grip = true, silencer = true, xmags = true},
    HiddenGrip = true,
    Mounts = {muzzle = {Bone = "tag_silencer", Position = Vector(), Angles = Angle()},
        att_iw4_silencer = {Bonemerge = true}}
})

if SERVER then return end

SWEP.WepSelectIcon = surface.GetTextureID("mwc/icons/mw2_l86/weapon")
SWEP.IW4Icon = {Material("mwc/icons/mw2_l86/weapon"), 1, 11, 299, 149}
killicon.Add("mg_l86", "mwc/icons/mw2_l86/kill", Color(255, 80, 0, 255))
