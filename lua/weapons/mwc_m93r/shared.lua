AddCSLuaFile()

include("animations.lua")
include("ads_motion.lua")
include("customization.lua")
AddCSLuaFile("mwc_iw4/gun.lua")
include("mwc_iw4/gun.lua")
AddCSLuaFile("mwc_iw4/akimbo.lua")
include("mwc_iw4/akimbo.lua")

SWEP.Base = "mwc_base"

SWEP.PrintName = "M93 Raffica"
SWEP.Category = "Classic CoD"
SWEP.SubCategory = "Machine Pistols"
SWEP.Slot = 1
SWEP.Spawnable = true
SWEP.AdminSpawnable = true
SWEP.UseHands = true
SWEP.HoldType = "Pistol"
SWEP.IW4AnimType = "pistol"
SWEP.IW4WeaponClass = "pistol"

SWEP.VModel = Model("models/weapons/mwc/c_m93r.mdl")
SWEP.WorldModel = Model("models/weapons/mwc/w_m93r.mdl")

SWEP.Trigger = {
    Time = 0
}

SWEP.Primary.Sound = Sound("mwc_iw4s.weap_m9_fire_plr")
SWEP.Primary.TrailingSound = Sound("mwc_iw4.mech_layer_s")
SWEP.SuppressedSound = Sound("mwc_iw4s.weap_miniuzisd_fire_plr")
SWEP.SuppressedTrailingSound = Sound("mwc_iw4.mech_layer_s")
SWEP.AkimboSound = Sound("mwc_iw4s.weap_m9_fire_aki")
SWEP.AkimboSuppressedSound = Sound("mwc_iw4s.weap_miniuzisd_fire_aki")
SWEP.DryFire = {Game = "iw4", Kind = "pistol"}
SWEP.Primary.Ammo = "pistol"
SWEP.Primary.ClipSize = 20
SWEP.Primary.DefaultClip = SWEP.Primary.ClipSize * 4
SWEP.Primary.MaxAmmo = 120
SWEP.Primary.Automatic = false
SWEP.Primary.BurstRounds = 3
SWEP.Primary.BurstDelay = 0.064 + 0.2
SWEP.Primary.RPM = 60 / 0.064
SWEP.CanChamberRound = false
SWEP.CanDisableAimReload = false
SWEP.ReloadRechambers = false
SWEP.MoveSpeedMultiplier = 1
SWEP.AdsMoveSpeedMultiplier = 2
SWEP.SprintDurationScale = 1

SWEP.Projectile = {
    Class = "mwc_bullet",
    Speed = 14961,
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
        Name = "3-Round Burst",
        OnSet = function(self)
            self.Primary.Automatic = false
            self.Primary.BurstRounds = 3
            self.Primary.BurstDelay = 0.064 + 0.2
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

SWEP.IWSpread = {Stand = {3, 6}, Ducked = {2.5, 5}, Prone = {2, 4},
    DecayRate = 4, FireAdd = 1, TurnAdd = 0, MoveAdd = 4.5, DuckedDecay = 1, ProneDecay = 1,
    Ads = 0}
SWEP.Cone = {Hip = 0.6, Ads = 0, Increase = 0.012, AdsMultiplier = 0, Max = 1.4, DecaySpeed = 0.8}
SWEP.AkimboStats = {
    IWSpread = {Stand = {4, 7}, Ducked = {3.5, 6}, Prone = {3, 5}},
    MaxAmmo = 240,
    IWMotion = {DuckedOfs = {0, 0, 0}, ProneOfs = {2, 0, -1.6}}
}

SWEP.Recoil = {
    ViewKick = {
        Hip = {Pitch = {-30, 60}, Yaw = {45, -45}, CenterSpeed = 1500},
        Ads = {Pitch = {-30, 60}, Yaw = {45, -45}, CenterSpeed = 1500}
    },
    GunKick = {
        Hip = {Pitch = {5, -15}, Yaw = {5, -5}, Accel = 800, SpeedMax = 2000, SpeedDecay = 16, StaticDecay = 20},
        Ads = {Pitch = {5, 15}, Yaw = {-5, 10}, Accel = 800, SpeedMax = 2000, SpeedDecay = 32, StaticDecay = 40},
        MaxPitch = 2,
        MaxYaw = 8
    },
    Shake = 0.5, AdsShakeMultiplier = 0.5
}

SWEP.Bullet = {
    Damage = {40, 30},
    DropOffStartRange = 500 * 0.0254,
    EffectiveRange = (750 - 500) * 0.0254,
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

SWEP.IWTracer = "iw4/defaulttracer"
SWEP.IWTracerFMJ = "iw4/fmj_tracer"

SWEP.Zoom = {
    CanHoldBreath = false,
    IdleSway = 1,
    FovMultiplier = 65 / 65,
    ViewModelFovMultiplier = 1,
    BreathingMultiplier = 1,
    MovementMultiplier = 1,
    AdsZoomInFrac = 0.42,
    AdsZoomOutFrac = 0.08,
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
        Angles = Angle(0.8009, -0.0385, 0.0003),
        Pos = Vector(-2.1732, 0.5991, 1.4536)
    },
    Idle = {
        Angles = Angle(0, 0, 0),
        Pos = Vector(0, 0, 0)
    }
}

SWEP.UniversalSightMounts = {
    att_iw4_reddot = {AimPos = Vector(0.08037, -5.4625, -1.41355)},
    att_iw4_eotech = {AimPos = Vector(0.02384, -5.11673, -1.70302)},
    att_ghosts_cqt = {
        Bone = "tag_red_dot",
        Position = Vector(-0.207574, 0, 0.5271),
        Angles = Angle(0, 0, 0),
        Bodygroups = {rail = 1},
        AimPos = Vector(0.07978, -4.94338, -2.00904),
        WorldPosition = Vector(-0.207574, 0, 0.5271)
    },
    att_iw5_reddot = {AimPos = Vector(0.0804, -5.4625, -1.4136), Bodygroups = {rail = 1}},
    att_iw5_eotech = {AimPos = Vector(0.0238, -5.1167, -1.703), Bodygroups = {rail = 1}},
    att_iw5_acog = {
        Bone = "tag_eotech",
        Position = Vector(-0.0, -0.3731, 0.0),
        WorldPosition = Vector(-0.0, -0.3731, 0.0),
        Angles = Angle(0, 0, 0),
        Bodygroups = {rail = 1},
        AimPos = Vector(0.0238, -2.5736, -1.542)
    },
}

SWEP.IW4Parts = {
    rail = {Base = false, eotech = true, reflex = true}
}

SWEP.SlideLock = {
    Bone = "j_bolt", LeftBone = "lgun_j_bolt", Back = -3.316,
    SetBack = {beretta_akimbo_l_ = -4.2136, beretta_akimbo_r_ = -3.824},
    Clips = {
        beretta393_fire = 1 / 8, beretta393_fire_ads = 1 / 6, beretta393_fire_ads_last = 2 / 5,
        beretta393_reload_empty = false, beretta_akimbo_l_fire = 1 / 5, beretta_akimbo_l_fire_last = 2 / 5,
        beretta_akimbo_l_reload_empty = false, beretta_akimbo_r_fire = 1 / 5, beretta_akimbo_r_fire_last = 1 / 5,
        beretta_akimbo_r_reload_empty = false
    }
}

SWEP.IW4CameraStill = {beretta_akimbo_r_sprint_loop = true}

SWEP.Shell = "mwc_shelleject_9mm"
SWEP.ShellEject = {View = "iw4:shellejects/pistol_view", World = "iw4:shellejects/pistol"}

SWEP.ProceduralMoveBob = true
SWEP.ProceduralIdleSway = true
SWEP.IdleSwayScale = 1
SWEP.IWMotion = {
    StandMove = {0, 0, -0.5}, StandRot = {0, 0, 0},
    StrafeMove = {0, 0.5, 0}, StrafeRot = {0, 0, 5},
    DuckedOfs = {0, 0.8, 0}, DuckedMove = {-0.5, 0, 0}, DuckedRot = {0, 0, 0},
    ProneOfs = {2, 2, -1.6}, ProneMove = {-20, -25, -95}, ProneRot = {0, 270, -300},
    PosMoveRate = 6, PosProneMoveRate = 25, PosRotRate = 6, PosProneRotRate = 30,
    StandMoveMinSpeed = 0, DuckedMoveMinSpeed = 0, ProneMoveMinSpeed = 0,
    AdsAimPitch = 0
}
SWEP.IWIdle = {
    Hip = {Amount = 15, Speed = 5}, Ads = {Amount = 2, Speed = 1},
    CrouchFactor = 0.8, ProneFactor = 0.6, MW2 = true
}
SWEP.IWSway = {
    Hip = {MaxAngle = 20, LerpSpeed = 4, PitchScale = -1, YawScale = -1, HorizScale = 0.3, VertScale = 0.1},
    Ads = {MaxAngle = 6, LerpSpeed = 6, PitchScale = 0.1, YawScale = 0.1, HorizScale = 0.25, VertScale = 0.25}
}

SWEP.ClassicSprintLoop = true
SWEP.DisableTacStance = true

require("mwc_ghosts_attachments")
mwc_ghosts_attachments.ConfigureWeapon(SWEP, "iw4", "smg", {
    Optics = true,
    OpticRail = {Height = 0.1861, Forward = 0, Bodygroups = {default = {rail = 1}}},
    Families = {barrelrange = true, flashsuppress = true, fmj = true, silencer = true, xmags = true},
    Mounts = {muzzle = {Bone = "tag_silencer", Position = Vector(), Angles = Angle()},
        att_iw4_silencer = {Bonemerge = true}}
})
table.insert(SWEP.Customization, {"att_iw4_none_akimbo", "att_iw4_akimbo"})

if SERVER then return end

SWEP.WepSelectIcon = surface.GetTextureID("mwc/icons/mw2_m93r/weapon")
SWEP.IW4Icon = {Material("mwc/icons/mw2_m93r/weapon"), 66, 14, 295, 146}
killicon.Add("mwc_m93r", "mwc/icons/mw2_m93r/kill", Color(255, 80, 0, 255))
