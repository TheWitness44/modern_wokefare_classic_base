AddCSLuaFile()

include("animations.lua")
include("ads_motion.lua")
include("customization.lua")
AddCSLuaFile("mwc_iw4/gun.lua")
include("mwc_iw4/gun.lua")
AddCSLuaFile("mwc_iw4/akimbo.lua")
include("mwc_iw4/akimbo.lua")

SWEP.Base = "mwc_base"

SWEP.PrintName = "USP .45"
SWEP.Category = "Classic CoD"
SWEP.SubCategory = "Pistols"
SWEP.Slot = 1
SWEP.Spawnable = true
SWEP.AdminSpawnable = true
SWEP.UseHands = true
SWEP.HoldType = "Pistol"
SWEP.IW4AnimType = "pistol"
SWEP.IW4WeaponClass = "pistol"

SWEP.VModel = Model("models/weapons/mwc/c_usp.mdl")
SWEP.WorldModel = Model("models/weapons/mwc/w_usp.mdl")

SWEP.Trigger = {
    Time = 0
}

SWEP.Primary.Sound = Sound("mwc_iw4s.weap_usp45_fire_plr")
SWEP.Primary.TrailingSound = Sound("mwc_iw4.mech_layer_s")
SWEP.SuppressedSound = Sound("mwc_iw4s.weap_usp45sd_fire_plr")
SWEP.SuppressedTrailingSound = Sound("mwc_iw4.mech_layer_s")
SWEP.AkimboSound = Sound("mwc_iw4s.weap_usp45_fire_aki")
SWEP.AkimboSuppressedSound = Sound("mwc_iw4s.weap_usp45sd_fire_aki")
SWEP.DryFire = {Game = "iw4", Kind = "pistol"}
SWEP.Primary.Ammo = "pistol"
SWEP.Primary.ClipSize = 12
SWEP.Primary.DefaultClip = SWEP.Primary.ClipSize * 4
SWEP.Primary.MaxAmmo = 72
SWEP.Primary.Automatic = false
SWEP.Primary.BurstRounds = 1
SWEP.Primary.BurstDelay = 0
SWEP.Primary.RPM = 60 / 0.079
SWEP.CanChamberRound = false
SWEP.CanDisableAimReload = false
SWEP.ReloadRechambers = false
SWEP.MoveSpeedMultiplier = 1
SWEP.AdsMoveSpeedMultiplier = 2
SWEP.SprintDurationScale = 1

SWEP.Projectile = {
    Class = "mwc_bullet",
    Speed = 10236,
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

SWEP.IWSpread = {Stand = {3, 6}, Ducked = {2.5, 5}, Prone = {2, 4},
    DecayRate = 4, FireAdd = 1, TurnAdd = 0, MoveAdd = 4.5, DuckedDecay = 1, ProneDecay = 1,
    Ads = 0}
SWEP.Cone = {Hip = 0.6, Ads = 0, Increase = 0.012, AdsMultiplier = 0, Max = 1.4, DecaySpeed = 0.8}
SWEP.AkimboStats = {
    IWSpread = {Stand = {4, 7}, Ducked = {3.5, 6}, Prone = {3, 5}},
    MaxAmmo = 144,
    IWMotion = {DuckedOfs = {0, 0, 0}, ProneOfs = {2, 0, -1.6}}
}

SWEP.Tactical = false
SWEP.QuickKnifeOwn = false
SWEP.TacticalStats = {
    Aim = {Pos = Vector(-1.8009, -2.18, 0.1847), Angles = Angle(0, 0, 0)},
    Melee = {Animation = "Melee_Own", ChargeAnimation = "Melee_Own", SwipeDelay = 0.079, ChargeDelay = 0.079, SwipeTime = 0.529, ChargeTime = 0.529}
}

SWEP.Recoil = {
    ViewKick = {
        Hip = {Pitch = {25, 45}, Yaw = {55, -55}, CenterSpeed = 750},
        Ads = {Pitch = {25, 45}, Yaw = {55, -55}, CenterSpeed = 750}
    },
    GunKick = {
        Hip = {Pitch = {0, 0}, Yaw = {0, 0}, Accel = 1000, SpeedMax = 1200, SpeedDecay = 100, StaticDecay = 2},
        Ads = {Pitch = {0, 0}, Yaw = {0, 0}, Accel = 0, SpeedMax = 0, SpeedDecay = 25, StaticDecay = 50},
        MaxPitch = 2,
        MaxYaw = 8
    },
    Shake = 0.5, AdsShakeMultiplier = 0.5
}

SWEP.Bullet = {
    Damage = {40, 25},
    DropOffStartRange = 450 * 0.0254,
    EffectiveRange = (1000 - 450) * 0.0254,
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
        Angles = Angle(1.5248, -0.0979, 0.0013),
        Pos = Vector(-1.9432, 2.35, 1.4718)
    },
    Idle = {
        Angles = Angle(0, 0, 0),
        Pos = Vector(0, 0, 0)
    }
}

SWEP.IW4Parts = {
    knife = {Base = false, tactical = true}
}

SWEP.IW4HeldBones = {
    j_bolt = {akimbo_usp_empty_idle_l = Vector(-1.8918, -0.0002, -0.0002), akimbo_usp_empty_idle_r = Vector(-1.8918, -0.0001, -0.0002), akimbo_usp_empty_pullout_l = Vector(-1.8917, -0.0001, -0.0002), akimbo_usp_empty_pullout_r = Vector(-1.8918, -0.0001, -0.0001), akimbo_usp_empty_putaway_l = Vector(-1.8918, -0.0001, -0.0001), akimbo_usp_empty_putaway_r = Vector(-1.8917, -0.0001, -0.0002), akimbo_usp_fire_l = Vector(0.0003, -0.0001, -0.0002), akimbo_usp_fire_r = Vector(0.0002, -0.0001, -0.0002), akimbo_usp_lastshot_l = Vector(-1.8918, -0.0002, -0.0002), akimbo_usp_lastshot_r = Vector(-1.8918, -0.0001, -0.0002), akimbo_usp_reload_empty_l = Vector(0.0002, -0.0001, -0.0002), akimbo_usp_reload_empty_r = Vector(0.0002, -0.0001, -0.0002), usp_fire = Vector(0.0002, -0.0001, -0.0002), usp_fire_ads = Vector(0.0001, -0.0001, -0.0002), usp_lastfire = Vector(-1.8919, 0, -0.0001), usp_reload_empty = Vector(0.0002, -0.0001, -0.0002), uspmgs_ads_fire = Vector(0.0002, -0.0001, -0.0001), uspmgs_fire = Vector(0.0002, -0.0001, -0.0001), uspmgs_lastfire = Vector(0.0002, -0.0001, -0.0001), uspmgs_reload_empty = Vector(0.0002, -0.0001, -0.0001)}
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
    Hip = {MaxAngle = 5, LerpSpeed = 4, PitchScale = 0.1, YawScale = 0.1, HorizScale = 0.3, VertScale = 0.5},
    Ads = {MaxAngle = 6, LerpSpeed = 6, PitchScale = 0.1, YawScale = 0.1, HorizScale = 0.1, VertScale = 0.25}
}

SWEP.ClassicSprintLoop = true
SWEP.DisableTacStance = true

require("mwc_ghosts_attachments")
mwc_ghosts_attachments.ConfigureWeapon(SWEP, "iw4", "pistol", {
    Families = {barrelrange = true, flashsuppress = true, fmj = true, silencer = true, xmags = true},
    Mounts = {muzzle = {Bone = "tag_silencer", Position = Vector(), Angles = Angle()},
        att_iw4_silencer = {Bonemerge = true}}
})
table.insert(SWEP.Customization, {"att_iw4_none_akimbo", "att_iw4_akimbo", "att_iw4_tactical"})

if SERVER then return end

SWEP.WepSelectIcon = surface.GetTextureID("mwc/icons/mw2_usp/weapon")
SWEP.IW4Icon = {Material("mwc/icons/mw2_usp/weapon"), 127, 16, 285, 150}
killicon.Add("mwc_mw2_usp", "mwc/icons/mw2_usp/kill", Color(255, 80, 0, 255))
