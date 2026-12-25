AddCSLuaFile()

include("animations.lua")
include("ads_motion.lua")
include("customization.lua")
AddCSLuaFile("mwc_iw4/gun.lua")
include("mwc_iw4/gun.lua")
AddCSLuaFile("mwc_iw4/akimbo.lua")
include("mwc_iw4/akimbo.lua")

SWEP.Base = "mwc_base"

SWEP.PrintName = "Desert Eagle"
SWEP.Category = "Classic CoD"
SWEP.SubCategory = "Pistols"
SWEP.Slot = 1
SWEP.Spawnable = true
SWEP.AdminSpawnable = true
SWEP.UseHands = true
SWEP.HoldType = "Pistol"
SWEP.IW4AnimType = "pistol"
SWEP.IW4WeaponClass = "pistol"

SWEP.VModel = Model("models/weapons/mwc/c_deagle.mdl")
SWEP.WorldModel = Model("models/weapons/mwc/w_deagle.mdl")

SWEP.Trigger = {
    Time = 0
}

SWEP.Primary.Sound = Sound("mwc_iw4s.weap_deserteagle_fire_plr")
SWEP.Primary.TrailingSound = Sound("mwc_iw4.mech_layer_s")
SWEP.AkimboSound = Sound("mwc_iw4s.weap_deserteagle_fire_aki")
SWEP.DryFire = {Game = "iw4", Kind = "pistol"}
SWEP.Primary.Ammo = "357"
SWEP.Primary.ClipSize = 7
SWEP.Primary.DefaultClip = SWEP.Primary.ClipSize * 4
SWEP.Primary.MaxAmmo = 42
SWEP.Primary.Automatic = false
SWEP.Primary.BurstRounds = 1
SWEP.Primary.BurstDelay = 0
SWEP.Primary.RPM = 30 / 0.079
SWEP.CanChamberRound = false
SWEP.CanDisableAimReload = false
SWEP.ReloadRechambers = false
SWEP.MoveSpeedMultiplier = 1
SWEP.AdsMoveSpeedMultiplier = 2
SWEP.SprintDurationScale = 1

SWEP.Projectile = {
    Class = "mwc_bullet",
    Speed = 18504,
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
        Name = "Semi Auto",
        OnSet = function(self)
            self.Primary.Automatic = false
            return "Firemode_Semi"
        end
    }
}

SWEP.IWSpread = {Stand = {2, 4}, Ducked = {1.5, 3}, Prone = {1, 2},
    DecayRate = 4, FireAdd = 1, TurnAdd = 0, MoveAdd = 4.5, DuckedDecay = 1, ProneDecay = 1,
    Ads = 0}
SWEP.Cone = {Hip = 0.6, Ads = 0, Increase = 0.012, AdsMultiplier = 0, Max = 1.4, DecaySpeed = 0.8}
SWEP.AkimboStats = {
    IWSpread = {Stand = {3, 5}, Ducked = {2.5, 4}, Prone = {2, 3}},
    MaxAmmo = 84,
    IWMotion = {DuckedOfs = {0, 0, 0}, ProneOfs = {2, 0, -1.6}}
}

SWEP.Tactical = false
SWEP.QuickKnifeOwn = false
SWEP.TacticalStats = {
    Aim = {Pos = Vector(-1.8505, 2.7543, -0.287), Angles = Angle(0, 0, 0)},
    Melee = {Animation = "Melee_Own", ChargeAnimation = "Melee_Own", SwipeDelay = 0.079, ChargeDelay = 0.079, SwipeTime = 0.529, ChargeTime = 0.529}
}

SWEP.Recoil = {
    ViewKick = {
        Hip = {Pitch = {60, 80}, Yaw = {-40, -50}, CenterSpeed = 600},
        Ads = {Pitch = {60, 80}, Yaw = {-40, -50}, CenterSpeed = 600}
    },
    GunKick = {
        Hip = {Pitch = {-30, -35}, Yaw = {-2, 18}, Accel = 1000, SpeedMax = 1200, SpeedDecay = 100, StaticDecay = 2},
        Ads = {Pitch = {0, 0}, Yaw = {0, 0}, Accel = 0, SpeedMax = 2000, SpeedDecay = 25, StaticDecay = 50},
        MaxPitch = 2,
        MaxYaw = 8
    },
    Shake = 0.5, AdsShakeMultiplier = 0.5
}

SWEP.Bullet = {
    Damage = {50, 30},
    DropOffStartRange = 350 * 0.0254,
    EffectiveRange = (1200 - 350) * 0.0254,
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

SWEP.IWTracer = "iw4/pistol"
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
        Angles = Angle(0, 0, 0),
        Pos = Vector(-1.8187, 2.7543, 0.8516)
    },
    Idle = {
        Angles = Angle(0, 0, 0),
        Pos = Vector(0, 0, 0)
    }
}

SWEP.IW4Parts = {
    knife = {Base = false, tactical = true}
}

SWEP.SlideLock = {
    Bone = "j_bolt", LeftBone = "lgun_j_bolt", Back = -4.0929,
    Clips = {
        desert_eagle_ads_fire = 2 / 15, desert_eagle_fire = 2 / 15, desert_eagle_fire_l = 2 / 15,
        desert_eagle_fire_r = 2 / 15, desert_eagle_reload_empty = false, desert_eagle_reload_empty_l = false,
        desert_eagle_reload_empty_r = false, desert_eagle_tac_ads_fire = 2 / 15, desert_eagle_tac_fire = 2 / 15,
        desert_eagle_tac_reload_empty = false
    }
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
    ProneOfs = {2, 2, -1.6}, ProneMove = {-20, -25, -95}, ProneRot = {0, 270, -300},
    PosMoveRate = 6, PosProneMoveRate = 25, PosRotRate = 6, PosProneRotRate = 30,
    StandMoveMinSpeed = 0, DuckedMoveMinSpeed = 0, ProneMoveMinSpeed = 0,
    AdsAimPitch = 0
}
SWEP.IWIdle = {
    Hip = {Amount = 15, Speed = 5}, Ads = {Amount = 28, Speed = 1},
    CrouchFactor = 0.8, ProneFactor = 0.6, MW2 = true
}
SWEP.IWSway = {
    Hip = {MaxAngle = 20, LerpSpeed = 4, PitchScale = -1, YawScale = -1, HorizScale = 0.3, VertScale = 0.1},
    Ads = {MaxAngle = 6, LerpSpeed = 6, PitchScale = 0.1, YawScale = 0.1, HorizScale = 0.16, VertScale = 0.25}
}

SWEP.ClassicSprintLoop = true
SWEP.DisableTacStance = true

require("mwc_ghosts_attachments")
mwc_ghosts_attachments.ConfigureWeapon(SWEP, "iw4", "pistol", {
    Families = {fmj = true}
})
table.insert(SWEP.Customization, {"att_iw4_none_akimbo", "att_iw4_akimbo", "att_iw4_tactical"})

if SERVER then return end

SWEP.WepSelectIcon = surface.GetTextureID("mwc/icons/mw2_deagle/weapon")
SWEP.IW4Icon = {Material("mwc/icons/mw2_deagle/weapon"), 93, 14, 285, 151}
killicon.Add("mwc_mw2_deagle", "mwc/icons/mw2_deagle/kill", Color(255, 80, 0, 255))
