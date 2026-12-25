AddCSLuaFile()

include("animations.lua")
include("ads_motion.lua")
include("customization.lua")
AddCSLuaFile("mwc_iw4/gun.lua")
include("mwc_iw4/gun.lua")

SWEP.Base = "mwc_base"

SWEP.PrintName = "M240"
SWEP.Category = "Classic CoD"
SWEP.SubCategory = "Light Machine Guns"
SWEP.Slot = 2
SWEP.Spawnable = true
SWEP.AdminSpawnable = true
SWEP.UseHands = true
SWEP.HoldType = "Saw"
SWEP.IW4AnimType = "autorifle"
SWEP.IW4WeaponClass = "mg"

SWEP.VModel = Model("models/weapons/mwc/c_m240.mdl")
SWEP.WorldModel = Model("models/weapons/mwc/w_m240.mdl")

SWEP.Trigger = {
    Time = 0
}

SWEP.Primary.Sound = Sound("mwc_iw4s.weap_m240_fire_plr")
SWEP.Primary.TrailingSound = Sound("mwc_iw4.mech_layer_h")
SWEP.SuppressedSound = Sound("mwc_iw4s.weap_lmgsilenced_fire_plr")
SWEP.SuppressedTrailingSound = Sound("mwc_iw4.mech_layer_h")
SWEP.DryFire = {Game = "iw4", Kind = "smg"}
SWEP.Primary.Ammo = "ar2"
SWEP.Primary.ClipSize = 100
SWEP.Primary.DefaultClip = SWEP.Primary.ClipSize * 4
SWEP.Primary.MaxAmmo = 300
SWEP.Primary.Automatic = true
SWEP.Primary.BurstRounds = 1
SWEP.Primary.BurstDelay = 0
SWEP.Primary.RPM = 60 / 0.064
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

SWEP.GhostsMuzzleFX = {Class = "lmg", ViewAttachment = "muzzle", WorldAttachment = "muzzle"}

SWEP.Firemodes = {
    {
        Name = "Automatic",
        OnSet = function(self)
            self.Primary.Automatic = true
            return "Firemode_Auto"
        end
    }
}

SWEP.IWSpread = {Stand = {4, 10}, Ducked = {3.5, 8}, Prone = {3, 6},
    DecayRate = 4, FireAdd = 0.6, TurnAdd = 0, MoveAdd = 5, DuckedDecay = 1.05, ProneDecay = 1.1,
    Ads = 0}
SWEP.Cone = {Hip = 0.6, Ads = 0, Increase = 0.012, AdsMultiplier = 0, Max = 1.4, DecaySpeed = 0.8}

SWEP.Recoil = {
    ViewKick = {
        Hip = {Pitch = {-40, 60}, Yaw = {-70, 70}, CenterSpeed = 1700},
        Ads = {Pitch = {-40, 60}, Yaw = {-70, 70}, CenterSpeed = 1700}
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
    Damage = {30, 30},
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
        Angles = Angle(0.0455, 0, 0),
        Pos = Vector(-3.7253, -3.4875, 0.5716)
    },
    Idle = {
        Angles = Angle(0, 0, 0),
        Pos = Vector(0, 0, 0)
    }
}

SWEP.UniversalSightMounts = {
    att_iw4_reddot = {AimPos = Vector(0.00295, -1.7802, -0.48774)},
    att_iw4_thermal = {AimPos = Vector(0.00295, -3.74461, -0.56127)},
    att_iw4_acog = {AimPos = Vector(0, -0.35408, -0.67456)},
    att_iw4_eotech = {AimPos = Vector(0, -2.31174, -0.92728)},
    att_ghosts_cqt = {
        Bone = "tag_red_dot",
        Position = Vector(-0.207574, -0.1079, 0.6052),
        Angles = Angle(0, 0, 0),
        AimPos = Vector(0.00295, -2.11973, -1.15843),
        WorldPosition = Vector(-0.207574, -0.1079, 0.6052)
    },
    att_iw5_reddot = {AimPos = Vector(0.0029, -1.7802, -0.4877), Bodygroups = {}},
    att_iw5_eotech = {AimPos = Vector(0.0, -2.3117, -0.9273), Bodygroups = {}},
    att_iw5_acog = {AimPos = Vector(0.0, -0.3541, -0.6746), Bodygroups = {}},
    att_iw5_thermal = {AimPos = Vector(0.0029, -3.7446, -0.5613), Bodygroups = {}},
    att_iw5_hybrid = {
        Bone = "tag_acog_2",
        Position = Vector(-0.0, 0.0, 0.0),
        WorldPosition = Vector(-0.0, 0.0, 0.0),
        Angles = Angle(0, 0, 0),
        Bodygroups = {},
        AimPos = Vector(0.0, -3.797, -0.8539)
    },
    att_iw5_hamr = {
        Bone = "tag_acog_2",
        Position = Vector(-0.0, 0.0, 0.1357),
        WorldPosition = Vector(-0.0, 0.0, 0.1357),
        Angles = Angle(0, 0, 0),
        Bodygroups = {},
        AimPos = Vector(0.0, -0.5147, -0.4986)
    },
}

SWEP.IW4Parts = {
    foregrip = {Base = false, grip = true}
}

SWEP.AmmoBelt = {
    Bones = {"j_ammo_01", "j_ammo_02", "j_ammo_03", "j_ammo_04", "j_ammo_05", "j_ammo_06", "j_ammo_07", "j_ammo_08",
        "j_ammo_09", "j_ammo_010", "j_ammo_011", "j_ammo_012", "j_ammo_013", "j_ammo_014"},
    Rounds = {1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1},
    Refill = {m240_grip_reload = 122 / 291, m240_hb_reload = 122 / 291}
}

SWEP.Shell = "mwc_shelleject_762"
SWEP.ShellEject = {View = "iw4:shellejects/saw_view", World = "iw4:shellejects/saw"}

SWEP.ProceduralMoveBob = true
SWEP.ProceduralIdleSway = true
SWEP.IdleSwayScale = 1
SWEP.IWMotion = {
    StandMove = {0, 0, -0.5}, StandRot = {0, 0, 0},
    StrafeMove = {0, 0.5, 0}, StrafeRot = {0, 0, 5},
    DuckedOfs = {0, 0.8, 0}, DuckedMove = {-0.5, 0, 0}, DuckedRot = {0, 0, 0},
    ProneOfs = {-2, 1.5, 0}, ProneMove = {-160, 3, -120}, ProneRot = {0, 300, -300},
    PosMoveRate = 6, PosProneMoveRate = 25, PosRotRate = 6, PosProneRotRate = 30,
    StandMoveMinSpeed = 0, DuckedMoveMinSpeed = 0, ProneMoveMinSpeed = 0,
    AdsAimPitch = 0
}
SWEP.IWIdle = {
    Hip = {Amount = 15, Speed = 5}, Ads = {Amount = 2, Speed = 0.8},
    CrouchFactor = 0.75, ProneFactor = 0.4, MW2 = true
}
SWEP.IWSway = {
    Hip = {MaxAngle = 20, LerpSpeed = 4, PitchScale = -1, YawScale = -1, HorizScale = 0.3, VertScale = 0.1},
    Ads = {MaxAngle = 2, LerpSpeed = 6, PitchScale = 0.1, YawScale = 0.3, HorizScale = 0.18, VertScale = 0.25}
}

SWEP.ClassicSprintLoop = true
SWEP.DisableTacStance = true

require("mwc_ghosts_attachments")
mwc_ghosts_attachments.ConfigureWeapon(SWEP, "iw4", "lmg", {
    Optics = true,
    OpticRail = {Height = 0.2642, Forward = 0},
    Families = {barrelrange = true, firetypeburst = true, firetypesingle = true, flashsuppress = true, fmj = true, grip = true, silencer = true, xmags = true},
    HiddenGrip = true,
    Mounts = {muzzle = {Bone = "tag_silencer", Position = Vector(), Angles = Angle()},
        att_iw4_silencer = {Bonemerge = true}}
})

if SERVER then return end

SWEP.WepSelectIcon = surface.GetTextureID("mwc/icons/mw2_m240/weapon")
SWEP.IW4Icon = {Material("mwc/icons/mw2_m240/weapon"), 4, 13, 297, 152}
killicon.Add("mwc_m240", "mwc/icons/mw2_m240/kill", Color(255, 80, 0, 255))
