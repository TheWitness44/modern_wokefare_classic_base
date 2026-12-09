AddCSLuaFile()

include("animations.lua")
include("ads_motion.lua")
include("customization.lua")
AddCSLuaFile("mwc_iw4/gun.lua")
include("mwc_iw4/gun.lua")
AddCSLuaFile("mwc_iw4/akimbo.lua")
include("mwc_iw4/akimbo.lua")

SWEP.Base = "mwc_base"

SWEP.PrintName = "G17 Auto"
SWEP.Category = "Classic CoD"
SWEP.SubCategory = "Machine Pistols"
SWEP.Slot = 1
SWEP.Spawnable = true
SWEP.AdminSpawnable = true
SWEP.UseHands = true
SWEP.HoldType = "Pistol"
SWEP.IW4AnimType = "pistol"
SWEP.IW4WeaponClass = "smg"

SWEP.VModel = Model("models/weapons/mwc/c_g18.mdl")
SWEP.WorldModel = Model("models/weapons/mwc/w_g18.mdl")

SWEP.Trigger = {
    Time = 0
}

SWEP.Primary.Sound = Sound("mwc_iw4s.weap_glock_fire_plr")
SWEP.Primary.TrailingSound = Sound("mwc_iw4s.weap_mech_layer_l_plr")
SWEP.SuppressedSound = Sound("mwc_iw4s.weap_usp45sd_fire_plr")
SWEP.SuppressedTrailingSound = Sound("mwc_iw4.mech_layer_s")
SWEP.AkimboSound = Sound("mwc_iw4s.weap_glock_fire_aki")
SWEP.AkimboSuppressedSound = Sound("mwc_iw4s.weap_usp45sd_fire_aki")
SWEP.DryFire = {Game = "iw4", Kind = "pistol"}
SWEP.Primary.Ammo = "pistol"
SWEP.Primary.ClipSize = 33
SWEP.Primary.DefaultClip = SWEP.Primary.ClipSize * 4
SWEP.Primary.MaxAmmo = 198
SWEP.Primary.Automatic = true
SWEP.Primary.BurstRounds = 1
SWEP.Primary.BurstDelay = 0
SWEP.Primary.RPM = 60 / 0.054
SWEP.CanChamberRound = false
SWEP.CanDisableAimReload = false
SWEP.ReloadRechambers = false
SWEP.MoveSpeedMultiplier = 1
SWEP.AdsMoveSpeedMultiplier = 2
SWEP.SprintDurationScale = 1

SWEP.Projectile = {
    Class = "mwc_bullet",
    Speed = 14764,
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
    IWSpread = {Stand = {3, 4}, Ducked = {2.75, 3.5}, Prone = {2.5, 3}},
    MaxAmmo = 396,
    IWMotion = {DuckedOfs = {0, 0, 0}, ProneOfs = {0, 0, 0}}
}

SWEP.Recoil = {
    ViewKick = {
        Hip = {Pitch = {25, 65}, Yaw = {70, -70}, CenterSpeed = 1500},
        Ads = {Pitch = {25, 65}, Yaw = {70, -70}, CenterSpeed = 1500}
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
    Damage = {30, 20},
    DropOffStartRange = 300 * 0.0254,
    EffectiveRange = (500 - 300) * 0.0254,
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
    LowerArm = 0.8, LowerLeg = 0.8
}

SWEP.IWTracer = "iw4/pistol"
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
        Pos = Vector(-3.0232, 4.7634, 0.6772)
    },
    Idle = {
        Angles = Angle(0, 0, 0),
        Pos = Vector(0, 0, 0)
    }
}

SWEP.UniversalSightMounts = {
    att_iw4_reddot = {AimPos = Vector(0.00343, -13.3384, -1.33014)},
    att_iw4_eotech = {AimPos = Vector(0, -12.33059, -1.35065)},
    att_ghosts_cqt = {
        Bone = "tag_red_dot",
        Position = Vector(-0.207574, 0, 0.5271),
        Angles = Angle(0, 0, 0),
        Bodygroups = {rail = 1},
        AimPos = Vector(0.00343, -12.57665, -1.92268),
        WorldPosition = Vector(-0.207574, 0, 0.5271)
    },
    att_iw5_reddot = {AimPos = Vector(0.0034, -13.3384, -1.3301), Bodygroups = {rail = 1}},
    att_iw5_eotech = {
        Bone = "tag_eotech",
        Position = Vector(-0.0, 0.0, 0.4245),
        WorldPosition = Vector(-0.0, 0.0, 0.4245),
        Angles = Angle(0, 0, 0),
        Bodygroups = {rail = 1},
        AimPos = Vector(0.0, -12.3306, -1.7752)
    },
    att_iw5_acog = {
        Bone = "tag_eotech",
        Position = Vector(-0.0, -0.3825, 0.4098),
        WorldPosition = Vector(-0.0, -0.3825, 0.4098),
        Angles = Angle(0, 0, 0),
        Bodygroups = {rail = 1},
        AimPos = Vector(0.0, -9.7781, -1.5994)
    },
}

SWEP.IW4Parts = {
    rail = {Base = false, eotech = true, reflex = true}
}

SWEP.SlideLock = {
    Bone = "j_bolt", LeftBone = "lgun_j_bolt", Back = -2.8994,
    Clips = {
        glock_ads_fire = 1 / 5, glock_akimbo_fire_l = 1 / 5, glock_akimbo_fire_r = 1 / 5,
        glock_akimbo_reload_empty_l = false, glock_akimbo_reload_empty_r = false, glock_fire = 1 / 5,
        glock_reload_empty = false
    }
}

SWEP.IW4CameraStill = {glock_sprint_loop = true, glock_akimbo_sprint_loop_r = true}

SWEP.Shell = "mwc_shelleject_9mm"
SWEP.ShellEject = {View = "iw4:shellejects/pistol_view", World = "iw4:shellejects/pistol"}

SWEP.ProceduralMoveBob = true
SWEP.ProceduralIdleSway = true
SWEP.IdleSwayScale = 1
SWEP.IWMotion = {
    StandMove = {0, 0, -0.5}, StandRot = {0, 0, 0},
    StrafeMove = {0, 0.5, 0}, StrafeRot = {0, 0, 5},
    DuckedOfs = {0, 0.8, 0}, DuckedMove = {-0.5, 0, 0}, DuckedRot = {0, 0, 0},
    ProneOfs = {0, 2, 0}, ProneMove = {-50, 3, -105}, ProneRot = {0, 280, -300},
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
    Ads = {MaxAngle = 2, LerpSpeed = 6, PitchScale = 0.1, YawScale = 0.1, HorizScale = 0.3, VertScale = 0.2}
}

SWEP.ClassicSprintLoop = true
SWEP.DisableTacStance = true

require("mwc_ghosts_attachments")
mwc_ghosts_attachments.ConfigureWeapon(SWEP, "iw4", "smg", {
    Optics = true,
    OpticRail = {Height = 0.1861, Forward = 0, Bodygroups = {default = {rail = 1}}},
    Families = {barrelrange = true, firetypeburst = true, firetypesingle = true, flashsuppress = true, fmj = true, silencer = true, xmags = true},
    Mounts = {muzzle = {Bone = "tag_silencer", Position = Vector(), Angles = Angle()},
        att_iw4_silencer = {Bonemerge = true}}
})
table.insert(SWEP.Customization, {"att_iw4_none_akimbo", "att_iw4_akimbo"})

if SERVER then return end

SWEP.WepSelectIcon = surface.GetTextureID("mwc/icons/mw2_g18/weapon")
SWEP.IW4Icon = {Material("mwc/icons/mw2_g18/weapon"), 118, 17, 279, 150}
killicon.Add("mg_g18", "mwc/icons/mw2_g18/kill", Color(255, 80, 0, 255))
