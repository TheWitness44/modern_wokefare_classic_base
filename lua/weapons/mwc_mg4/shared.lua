AddCSLuaFile()

include("animations.lua")
include("ads_motion.lua")
include("customization.lua")
AddCSLuaFile("mwc_iw4/gun.lua")
include("mwc_iw4/gun.lua")

SWEP.Base = "mwc_base"

SWEP.PrintName = "MG4"
SWEP.Category = "Classic CoD"
SWEP.SubCategory = "Light Machine Guns"
SWEP.Slot = 2
SWEP.Spawnable = true
SWEP.AdminSpawnable = true
SWEP.UseHands = true
SWEP.HoldType = "Saw"
SWEP.IW4AnimType = "autorifle"
SWEP.IW4WeaponClass = "mg"

SWEP.VModel = Model("models/weapons/mwc/c_mg4.mdl")
SWEP.WorldModel = Model("models/weapons/mwc/w_mg4.mdl")

SWEP.Trigger = {
    Time = 0
}

SWEP.Primary.Sound = Sound("mwc_iw4s.weap_mg4_fire_plr")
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
SWEP.Primary.RPM = 60 / 0.07
SWEP.CanChamberRound = false
SWEP.CanDisableAimReload = false
SWEP.ReloadRechambers = false
SWEP.MoveSpeedMultiplier = 1
SWEP.AdsMoveSpeedMultiplier = 1
SWEP.SprintDurationScale = 1

SWEP.Projectile = {
    Class = "mwc_bullet",
    Speed = 36220,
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
        Hip = {Pitch = {-30, 50}, Yaw = {-60, 60}, CenterSpeed = 1700},
        Ads = {Pitch = {-30, 50}, Yaw = {-60, 60}, CenterSpeed = 1700}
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
        Angles = Angle(-0.6994, 0, 0),
        Pos = Vector(-3.9352, -2.8256, 1.277)
    },
    Idle = {
        Angles = Angle(0, 0, 0),
        Pos = Vector(0, 0, 0)
    }
}

SWEP.UniversalSightMounts = {
    att_iw4_reddot = {AimPos = Vector(0.01838, -2.2207, 0.35882)},
    att_iw4_thermal = {AimPos = Vector(0.01838, -2.7013, 0.28746)},
    att_iw4_acog = {AimPos = Vector(0.01476, 0.77701, 0.20973)},
    att_iw4_eotech = {AimPos = Vector(0.0181, -1.7435, -0.00792)},
    att_ghosts_cqt = {
        Bone = "tag_red_dot",
        Position = Vector(-0.207574, -0.465, 0.5592),
        Angles = Angle(0, 0, 0),
        Bodygroups = {sight_front_on = 1, sight_off = 1, sight_on = 1},
        AimPos = Vector(0.01838, -1.00852, -0.26585),
        WorldPosition = Vector(-0.207574, -0.465, 0.5592)
    },
    att_iw5_reddot = {AimPos = Vector(0.0184, -2.2207, 0.3588), Bodygroups = {sight_front_on = 1, sight_off = 1, sight_on = 1}},
    att_iw5_eotech = {AimPos = Vector(0.0181, -1.7435, -0.0079), Bodygroups = {sight_front_on = 1, sight_off = 1, sight_on = 1}},
    att_iw5_acog = {AimPos = Vector(0.0148, 0.777, 0.2097), Bodygroups = {sight_front_on = 1, sight_off = 1, sight_on = 1}},
    att_iw5_thermal = {AimPos = Vector(0.0184, -2.7013, 0.2875), Bodygroups = {sight_front_on = 1, sight_off = 1, sight_on = 1}},
    att_iw5_hybrid = {
        Bone = "tag_acog_2",
        Position = Vector(-0.0, 0.0, 0.0),
        WorldPosition = Vector(-0.0, 0.0, 0.0),
        Angles = Angle(0, 0, 0),
        Bodygroups = {sight_front_on = 1, sight_off = 1, sight_on = 1},
        AimPos = Vector(0.0148, -2.6659, 0.0304)
    },
    att_iw5_hamr = {
        Bone = "tag_acog_2",
        Position = Vector(-0.0, 0.0, 0.1357),
        WorldPosition = Vector(-0.0, 0.0, 0.1357),
        Angles = Angle(0, 0, 0),
        Bodygroups = {sight_front_on = 1, sight_off = 1, sight_on = 1},
        AimPos = Vector(0.0148, 0.6164, 0.3857)
    },
}

SWEP.IW4Parts = {
    foregrip = {Base = false, grip = true},
    sight_front_on = {Base = true, acog = false, eotech = false, reflex = false, thermal = false},
    sight_off = {Base = false, acog = true, eotech = true, reflex = true, thermal = true},
    sight_on = {Base = true, acog = false, eotech = false, reflex = false, thermal = false}
}

SWEP.AmmoBelt = {
    Bones = {"j_bullet_01", "j_bullet_02", "j_bullet_03", "j_bullet_04", "j_bullet_05", "j_bullet_06", "j_bullet_07",
        "j_bullet_08", "j_bullet_09", "j_bullet_010", "j_bullet_011"},
    Rounds = {1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1},
    Refill = {mg4_grip_reload = 127 / 291, mg4_reload = 127 / 291}
}

SWEP.Shell = "mwc_shelleject_556"
SWEP.ShellEject = {View = "iw4:shellejects/saw_view", World = "iw4:shellejects/saw"}

SWEP.ProceduralMoveBob = true
SWEP.ProceduralIdleSway = true
SWEP.IdleSwayScale = 1
SWEP.IWMotion = {
    StandMove = {0, 0, -0.5}, StandRot = {0, 0, 0},
    StrafeMove = {0, 0.5, 0}, StrafeRot = {0, 0, 5},
    DuckedOfs = {0, 0.8, 0}, DuckedMove = {-0.5, 0, 0}, DuckedRot = {0, 0, 0},
    ProneOfs = {0, 1.5, 0}, ProneMove = {-160, 3, -120}, ProneRot = {0, 300, -300},
    PosMoveRate = 6, PosProneMoveRate = 25, PosRotRate = 6, PosProneRotRate = 30,
    StandMoveMinSpeed = 0, DuckedMoveMinSpeed = 0, ProneMoveMinSpeed = 0,
    AdsAimPitch = 0
}
SWEP.IWIdle = {
    Hip = {Amount = 15, Speed = 5}, Ads = {Amount = 5, Speed = 5},
    CrouchFactor = 0.75, ProneFactor = 0.4, MW2 = true
}
SWEP.IWSway = {
    Hip = {MaxAngle = 20, LerpSpeed = 4, PitchScale = -1, YawScale = -1, HorizScale = 0.3, VertScale = 0.1},
    Ads = {MaxAngle = 2, LerpSpeed = 6, PitchScale = 0.1, YawScale = 0.1, HorizScale = 0.3, VertScale = 0.25}
}

SWEP.ClassicSprintLoop = true
SWEP.DisableTacStance = true

require("mwc_ghosts_attachments")
mwc_ghosts_attachments.ConfigureWeapon(SWEP, "iw4", "lmg", {
    Optics = true,
    OpticRail = {Height = 0.2182, Forward = 0, Bodygroups = {default = {sight_front_on = 1, sight_off = 1, sight_on = 1}}},
    Families = {barrelrange = true, firetypeburst = true, firetypesingle = true, flashsuppress = true, fmj = true, grip = true, silencer = true, xmags = true},
    HiddenGrip = true,
    Mounts = {muzzle = {Bone = "tag_silencer", Position = Vector(), Angles = Angle()},
        att_iw4_silencer = {Bonemerge = true}}
})

if SERVER then return end

SWEP.WepSelectIcon = surface.GetTextureID("mwc/icons/mw2_mg4/weapon")
SWEP.IW4Icon = {Material("mwc/icons/mw2_mg4/weapon"), 4, 10, 300, 150}
killicon.Add("mwc_mg4", "mwc/icons/mw2_mg4/kill", Color(255, 80, 0, 255))
