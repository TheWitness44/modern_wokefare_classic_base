AddCSLuaFile()

include("animations.lua")
include("ads_motion.lua")
include("customization.lua")
AddCSLuaFile("mwc_iw4/gun.lua")
include("mwc_iw4/gun.lua")
AddCSLuaFile("mwc_iw4/akimbo.lua")
include("mwc_iw4/akimbo.lua")

SWEP.Base = "mwc_base"

SWEP.PrintName = "Vector"
SWEP.Category = "Classic CoD"
SWEP.SubCategory = "Submachine Guns"
SWEP.Slot = 2
SWEP.Spawnable = true
SWEP.AdminSpawnable = true
SWEP.UseHands = true
SWEP.HoldType = "Rifle"
SWEP.IW4AnimType = "smg"
SWEP.IW4WeaponClass = "smg"

SWEP.VModel = Model("models/weapons/mwc/c_vector.mdl")
SWEP.WorldModel = Model("models/weapons/mwc/w_vector.mdl")

SWEP.Trigger = {
    Time = 0
}

SWEP.Primary.Sound = Sound("mwc_iw4s.weap_kriss_fire_plr")
SWEP.Primary.TrailingSound = Sound("mwc_iw4.mech_layer_h")
SWEP.SuppressedSound = Sound("mwc_iw4s.weap_magpulsilenced_fire_plr")
SWEP.SuppressedTrailingSound = Sound("mwc_iw4.mech_layer_s")
SWEP.AkimboSound = Sound("mwc_iw4s.weap_kriss_fire_aki")
SWEP.AkimboSuppressedSound = Sound("mwc_iw4s.weap_magpulsilenced_fire_aki")
SWEP.DryFire = {Game = "iw4", Kind = "smg"}
SWEP.Primary.Ammo = "smg1"
SWEP.Primary.ClipSize = 30
SWEP.Primary.DefaultClip = SWEP.Primary.ClipSize * 4
SWEP.Primary.MaxAmmo = 180
SWEP.Primary.Automatic = true
SWEP.Primary.BurstRounds = 1
SWEP.Primary.BurstDelay = 0
SWEP.Primary.RPM = 120 / 0.1
SWEP.CanChamberRound = false
SWEP.CanDisableAimReload = false
SWEP.ReloadRechambers = false
SWEP.MoveSpeedMultiplier = 1
SWEP.AdsMoveSpeedMultiplier = 2
SWEP.SprintDurationScale = 1

SWEP.Projectile = {
    Class = "mwc_bullet",
    Speed = 10630,
    Gravity = 8,
    Penetrate = true
}

SWEP.ParticleEffects = {
    MuzzleFlash = "mwb_muzzle_sr_0",
    MuzzleFlash_Suppressed = "mwb_suppressor_0",
    Ejection = "mwb_shell_eject"
}

SWEP.GhostsMuzzleFX = {Class = "smg", ViewAttachment = "muzzle", WorldAttachment = "muzzle"}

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
        Name = "2-Round Burst",
        OnSet = function(self)
            self.Primary.Automatic = false
            self.Primary.BurstRounds = 2
            self.Primary.BurstDelay = 60 / 1200 + 0.15
            return "Firemode_Semi"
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

SWEP.IWSpread = {Stand = {2, 5}, Ducked = {1.75, 4.5}, Prone = {1.5, 4},
    DecayRate = 4, FireAdd = 0.52, TurnAdd = 0, MoveAdd = 4, DuckedDecay = 1, ProneDecay = 1,
    Ads = 0}
SWEP.Cone = {Hip = 0.6, Ads = 0, Increase = 0.012, AdsMultiplier = 0, Max = 1.4, DecaySpeed = 0.8}
SWEP.AkimboStats = {
    IWSpread = {Stand = {9, 12}, Ducked = {8.75, 11.5}, Prone = {8.5, 11}},
    MaxAmmo = 360,
    IWMotion = {DuckedOfs = {0, 0, 0}, ProneOfs = {0, 0, 0}}
}

SWEP.Recoil = {
    ViewKick = {
        Hip = {Pitch = {-40, 55}, Yaw = {60, -60}, CenterSpeed = 1700},
        Ads = {Pitch = {-40, 55}, Yaw = {60, -60}, CenterSpeed = 1700}
    },
    GunKick = {
        Hip = {Pitch = {35, 40}, Yaw = {-25, 25}, Accel = 1000, SpeedMax = 1200, SpeedDecay = 100, StaticDecay = 100},
        Ads = {Pitch = {5, 15}, Yaw = {-5, 10}, Accel = 700, SpeedMax = 2000, SpeedDecay = 35, StaticDecay = 10},
        MaxPitch = 6,
        MaxYaw = 6
    },
    Shake = 0.5, AdsShakeMultiplier = 0.5
}

SWEP.Bullet = {
    Damage = {34, 20},
    DropOffStartRange = 750 * 0.0254,
    EffectiveRange = (1000 - 750) * 0.0254,
    Range = 200,
    Tracer = true,
    NumBullets = 1,
    PhysicsMultiplier = 1,
    HeadshotMultiplier = 1.4 / 2,
    Penetration = {
        DamageMultiplier = 1,
        MaxCount = 2,
        Thickness = 12
    }
}

SWEP.GhostsRelativeLocationDamage = {
    [HITGROUP_GENERIC] = 1, [HITGROUP_HEAD] = 1.4,
    [HITGROUP_CHEST] = 1, [HITGROUP_STOMACH] = 1,
    [HITGROUP_LEFTARM] = 1, [HITGROUP_RIGHTARM] = 1,
    [HITGROUP_LEFTLEG] = 1, [HITGROUP_RIGHTLEG] = 1,
    LowerArm = 0.95, LowerLeg = 0.95
}

SWEP.IWTracer = "iw4/smg"
SWEP.IWTracerFMJ = "iw4/fmj_tracer"

SWEP.Zoom = {
    CanHoldBreath = false,
    IdleSway = 1,
    FovMultiplier = 55 / 65,
    ViewModelFovMultiplier = 1,
    BreathingMultiplier = 1,
    MovementMultiplier = 1,
    AdsZoomInFrac = 0.7,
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
        Pos = Vector(-2.7228, -2.7082, 0.5871)
    },
    Idle = {
        Angles = Angle(0, 0, 0),
        Pos = Vector(0, 0, 0)
    }
}

SWEP.UniversalSightMounts = {
    att_iw4_reddot = {AimPos = Vector(0.0001, -0.9714, 0.30689)},
    att_iw4_thermal = {AimPos = Vector(0.0001, -2.94155, 0.23783)},
    att_iw4_acog = {AimPos = Vector(-0.00238, 0.58283, 0.15811)},
    att_iw4_eotech = {AimPos = Vector(-0.00238, -0.14164, -0.08725)},
    att_ghosts_cqt = {
        Bone = "tag_red_dot",
        Position = Vector(-0.207574, 0.951, 0.559),
        Angles = Angle(0, 0, 0),
        Bodygroups = {sight_off = 1, sight_on = 1},
        AimPos = Vector(0.0001, -1.16594, -0.31752),
        WorldPosition = Vector(-0.207574, 0.951, 0.559)
    },
    att_iw5_reddot = {AimPos = Vector(0.0001, -0.9714, 0.3069), Bodygroups = {sight_off = 1, sight_on = 1}},
    att_iw5_eotech = {AimPos = Vector(-0.0024, -0.1416, -0.0872), Bodygroups = {sight_off = 1, sight_on = 1}},
    att_iw5_acog = {AimPos = Vector(-0.0024, 0.5828, 0.1581), Bodygroups = {sight_off = 1, sight_on = 1}},
    att_iw5_thermal = {AimPos = Vector(0.0001, -2.9415, 0.2378), Bodygroups = {sight_off = 1, sight_on = 1}},
    att_iw5_hybrid = {
        Bone = "tag_acog_2",
        Position = Vector(-0.0, 0.0, 0.0),
        WorldPosition = Vector(-0.0, 0.0, 0.0),
        Angles = Angle(0, 0, 0),
        Bodygroups = {sight_off = 1, sight_on = 1},
        AimPos = Vector(-0.0024, -2.8601, -0.0212)
    },
    att_iw5_hamr = {
        Bone = "tag_acog_2",
        Position = Vector(-0.0, 0.0, 0.1357),
        WorldPosition = Vector(-0.0, 0.0, 0.1357),
        Angles = Angle(0, 0, 0),
        Bodygroups = {sight_off = 1, sight_on = 1},
        AimPos = Vector(-0.0024, 0.4222, 0.3341)
    },
}

SWEP.IW4Parts = {
    sight_off = {Base = false, acog = true, eotech = true, reflex = true, thermal = true},
    sight_on = {Base = true, acog = false, eotech = false, reflex = false, thermal = false}
}

SWEP.Shell = "mwc_shelleject_45"
SWEP.ShellEject = {View = "iw4:shellejects/pistol_view", World = "iw4:shellejects/pistol"}

SWEP.ProceduralMoveBob = true
SWEP.ProceduralIdleSway = true
SWEP.IdleSwayScale = 1
SWEP.IWMotion = {
    StandMove = {0, 0, -0.5}, StandRot = {0, 0, 0},
    StrafeMove = {0, 0.5, 0}, StrafeRot = {0, 0, 5},
    DuckedOfs = {0, 0.8, 0}, DuckedMove = {-0.5, 0, 0}, DuckedRot = {0, 0, 0},
    ProneOfs = {0, 1.5, 0}, ProneMove = {-50, 3, -105}, ProneRot = {0, 280, -300},
    PosMoveRate = 6, PosProneMoveRate = 25, PosRotRate = 6, PosProneRotRate = 30,
    StandMoveMinSpeed = 0, DuckedMoveMinSpeed = 0, ProneMoveMinSpeed = 0,
    AdsAimPitch = 0
}
SWEP.IWIdle = {
    Hip = {Amount = 15, Speed = 5}, Ads = {Amount = 2, Speed = 0.9},
    CrouchFactor = 0.75, ProneFactor = 0.4, MW2 = true
}
SWEP.IWSway = {
    Hip = {MaxAngle = 20, LerpSpeed = 4, PitchScale = -1, YawScale = -1, HorizScale = 0.3, VertScale = 0.1},
    Ads = {MaxAngle = 2, LerpSpeed = 6, PitchScale = 0.1, YawScale = 0.1, HorizScale = 0.15, VertScale = 0.2}
}

SWEP.ClassicSprintLoop = true
SWEP.DisableTacStance = true

require("mwc_ghosts_attachments")
mwc_ghosts_attachments.ConfigureWeapon(SWEP, "iw4", "smg", {
    Optics = true,
    OpticRail = {Height = 0.218, Forward = 0, Bodygroups = {default = {sight_off = 1, sight_on = 1}}},
    Families = {barrelrange = true, firetypeburst = true, firetypesingle = true, flashsuppress = true, fmj = true, rof = true, silencer = true, xmags = true},
    Mounts = {muzzle = {Bone = "tag_silencer", Position = Vector(), Angles = Angle()},
        att_iw4_silencer = {Bonemerge = true}}
})
table.insert(SWEP.Customization, {"att_iw4_none_akimbo", "att_iw4_akimbo"})

if SERVER then return end

SWEP.WepSelectIcon = surface.GetTextureID("mwc/icons/mw2_vector/weapon")
SWEP.IW4Icon = {Material("mwc/icons/mw2_vector/weapon"), 11, 3, 297, 152}
killicon.Add("mg_vector", "mwc/icons/mw2_vector/kill", Color(255, 80, 0, 255))
