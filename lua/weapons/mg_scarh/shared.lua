AddCSLuaFile()

include("animations.lua")
include("ads_motion.lua")
include("customization.lua")
AddCSLuaFile("mwc_iw4/gun.lua")
include("mwc_iw4/gun.lua")

SWEP.Base = "mwc_base"

SWEP.PrintName = "SCAR-H"
SWEP.Category = "Classic CoD"
SWEP.SubCategory = "Battle Rifles"
SWEP.Slot = 2
SWEP.Spawnable = true
SWEP.AdminSpawnable = true
SWEP.UseHands = true
SWEP.HoldType = "Rifle"
SWEP.IW4AnimType = "autorifle"
SWEP.IW4WeaponClass = "rifle"

SWEP.VModel = Model("models/weapons/mwc/c_scarh.mdl")
SWEP.WorldModel = Model("models/weapons/mwc/w_scarh.mdl")

SWEP.Trigger = {
    Time = 0
}

SWEP.Primary.Sound = Sound("mwc_iw4s.weap_scar_fire_plr")
SWEP.Primary.TrailingSound = Sound("mwc_iw4.mech_layer_h")
SWEP.SuppressedSound = Sound("mwc_iw4s.weap_magpulsilenced_fire_plr")
SWEP.SuppressedTrailingSound = Sound("mwc_iw4.mech_layer_s")
SWEP.DryFire = {Game = "iw4", Kind = "smg"}
SWEP.Primary.Ammo = "ar2"
SWEP.Primary.ClipSize = 20
SWEP.Primary.DefaultClip = SWEP.Primary.ClipSize * 4
SWEP.Primary.MaxAmmo = 120
SWEP.Primary.Automatic = true
SWEP.Primary.BurstRounds = 1
SWEP.Primary.BurstDelay = 0
SWEP.Primary.RPM = 55 / 0.1
SWEP.CanChamberRound = false
SWEP.CanDisableAimReload = false
SWEP.ReloadRechambers = false
SWEP.MoveSpeedMultiplier = 1
SWEP.AdsMoveSpeedMultiplier = 1
SWEP.SprintDurationScale = 1

SWEP.Secondary.ClipSize = 1
SWEP.Secondary.DefaultClip = 0
SWEP.Secondary.Automatic = false

SWEP.Projectile = {
    Class = "mwc_bullet",
    Speed = 28110,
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

SWEP.IWSpread = {Stand = {3, 7}, Ducked = {2.5, 6}, Prone = {2, 5},
    DecayRate = 4, FireAdd = 0.6, TurnAdd = 0, MoveAdd = 5, DuckedDecay = 1.05, ProneDecay = 1.1,
    Ads = 0}
SWEP.Cone = {Hip = 0.6, Ads = 0, Increase = 0.012, AdsMultiplier = 0, Max = 1.4, DecaySpeed = 0.8}

SWEP.Recoil = {
    ViewKick = {
        Hip = {Pitch = {-30, 55}, Yaw = {50, -50}, CenterSpeed = 1500},
        Ads = {Pitch = {-30, 55}, Yaw = {50, -50}, CenterSpeed = 1500}
    },
    GunKick = {
        Hip = {Pitch = {5, -15}, Yaw = {5, -5}, Accel = 800, SpeedMax = 2000, SpeedDecay = 16, StaticDecay = 20},
        Ads = {Pitch = {5, 15}, Yaw = {-5, 10}, Accel = 800, SpeedMax = 2000, SpeedDecay = 32, StaticDecay = 40},
        MaxPitch = 8,
        MaxYaw = 25
    },
    Shake = 0.5, AdsShakeMultiplier = 0.5
}

SWEP.Bullet = {
    Damage = {45, 35},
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
        Thickness = 16
    }
}

SWEP.GhostsRelativeLocationDamage = {
    [HITGROUP_GENERIC] = 1, [HITGROUP_HEAD] = 1.4,
    [HITGROUP_CHEST] = 1, [HITGROUP_STOMACH] = 1,
    [HITGROUP_LEFTARM] = 1, [HITGROUP_RIGHTARM] = 1,
    [HITGROUP_LEFTLEG] = 1, [HITGROUP_RIGHTLEG] = 1,
    LowerArm = 0.8, LowerLeg = 0.8
}

SWEP.IWTracer = "iw4/assaultrifle"
SWEP.IWTracerFMJ = "iw4/fmj_tracer"

SWEP.Zoom = {
    CanHoldBreath = false,
    IdleSway = 1,
    FovMultiplier = 50 / 65,
    ViewModelFovMultiplier = 1,
    BreathingMultiplier = 1,
    MovementMultiplier = 1,
    AdsZoomInFrac = 0.5,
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
        Angles = Angle(-0.3602, 0, 0),
        Pos = Vector(-2.7463, -2.3682, 0.1552)
    },
    Idle = {
        Angles = Angle(0, 0, 0),
        Pos = Vector(0, 0, 0)
    }
}

SWEP.UniversalSightMounts = {
    att_iw4_reddot = {AimPos = Vector(0.00443, -1.8026, 0.71175)},
    att_iw4_thermal = {AimPos = Vector(0.00443, -2.50437, 0.63682)},
    att_iw4_acog = {AimPos = Vector(0.00381, 1.17074, 0.54072)},
    att_iw4_eotech = {AimPos = Vector(0.00381, -1.08602, 0.32841)},
    att_ghosts_cqt = {
        Bone = "tag_red_dot",
        Position = Vector(-0.207574, -0.4746, 0.5879),
        Angles = Angle(0, 0, 0),
        Bodygroups = {sight_off = 1, sight_on = 1},
        AimPos = Vector(0.00443, -0.5784, 0.05839),
        WorldPosition = Vector(-0.207574, -0.4746, 0.5879)
    },
    att_iw5_reddot = {AimPos = Vector(0.0044, -1.8026, 0.7117), Bodygroups = {sight_off = 1, sight_on = 1}},
    att_iw5_eotech = {AimPos = Vector(0.0038, -1.086, 0.3284), Bodygroups = {sight_off = 1, sight_on = 1}},
    att_iw5_acog = {AimPos = Vector(0.0038, 1.1707, 0.5407), Bodygroups = {sight_off = 1, sight_on = 1}},
    att_iw5_thermal = {
        Bone = "tag_thermal_scope",
        Position = Vector(-0.0, 0.7902, 0.0),
        WorldPosition = Vector(-0.0, 0.7902, 0.0),
        Angles = Angle(0, 0, 0),
        Bodygroups = {sight_off = 1, sight_on = 1},
        AimPos = Vector(0.0044, -3.2946, 0.6368)
    },
    att_iw5_hybrid = {
        Bone = "tag_acog_2",
        Position = Vector(-0.0, 0.0, 0.0),
        WorldPosition = Vector(-0.0, 0.0, 0.0),
        Angles = Angle(0, 0, 0),
        Bodygroups = {sight_off = 1, sight_on = 1},
        AimPos = Vector(0.0038, -2.2722, 0.3614)
    },
    att_iw5_hamr = {
        Bone = "tag_acog_2",
        Position = Vector(-0.0, 1.2226, 0.1357),
        WorldPosition = Vector(-0.0, 1.2226, 0.1357),
        Angles = Angle(0, 0, 0),
        Bodygroups = {sight_off = 1, sight_on = 1},
        AimPos = Vector(0.0038, -0.2125, 0.7167)
    },
}

SWEP.IW4Parts = {
    sight_off = {Base = false, acog = true, eotech = true, reflex = true, thermal = true},
    sight_on = {Base = true, acog = false, eotech = false, reflex = false, thermal = false}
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
    ProneOfs = {0, 1.5, 0}, ProneMove = {-160, 3, -120}, ProneRot = {0, 300, -300},
    PosMoveRate = 6, PosProneMoveRate = 25, PosRotRate = 6, PosProneRotRate = 30,
    StandMoveMinSpeed = 0, DuckedMoveMinSpeed = 0, ProneMoveMinSpeed = 0,
    AdsAimPitch = 0
}
SWEP.IWIdle = {
    Hip = {Amount = 15, Speed = 5}, Ads = {Amount = 2, Speed = 0.8},
    CrouchFactor = 1, ProneFactor = 0.4, MW2 = true
}
SWEP.IWSway = {
    Hip = {MaxAngle = 20, LerpSpeed = 4, PitchScale = -1, YawScale = -1, HorizScale = 0.3, VertScale = 0.1},
    Ads = {MaxAngle = 2, LerpSpeed = 6, PitchScale = 0.1, YawScale = 0.1, HorizScale = 0.14, VertScale = 0.25}
}

SWEP.ClassicSprintLoop = true
SWEP.DisableTacStance = true

require("mwc_ghosts_attachments")
mwc_ghosts_attachments.ConfigureWeapon(SWEP, "iw4", "ar", {
    Optics = true,
    OpticRail = {Height = 0.2469, Forward = 0, Bodygroups = {default = {sight_off = 1, sight_on = 1}}},
    Families = {barrelrange = true, firetypeburst = true, firetypesingle = true, flashsuppress = true, fmj = true, silencer = true, xmags = true},
    Mounts = {muzzle = {Bone = "tag_silencer", Position = Vector(), Angles = Angle()},
        att_iw4_silencer = {Bonemerge = true}}
})

if SERVER then return end

SWEP.WepSelectIcon = surface.GetTextureID("mwc/icons/mw2_scarh/weapon")
SWEP.IW4Icon = {Material("mwc/icons/mw2_scarh/weapon"), 1, 5, 296, 148}
killicon.Add("mg_scarh", "mwc/icons/mw2_scarh/kill", Color(255, 80, 0, 255))
