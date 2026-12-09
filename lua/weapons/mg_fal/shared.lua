AddCSLuaFile()

include("animations.lua")
include("ads_motion.lua")
include("customization.lua")
AddCSLuaFile("mwc_iw4/gun.lua")
include("mwc_iw4/gun.lua")

SWEP.Base = "mwc_base"

SWEP.PrintName = "FAL"
SWEP.Category = "Classic CoD"
SWEP.SubCategory = "Battle Rifles"
SWEP.Slot = 2
SWEP.Spawnable = true
SWEP.AdminSpawnable = true
SWEP.UseHands = true
SWEP.HoldType = "Rifle"
SWEP.IW4AnimType = "autorifle"
SWEP.IW4WeaponClass = "rifle"

SWEP.VModel = Model("models/weapons/mwc/c_fal.mdl")
SWEP.WorldModel = Model("models/weapons/mwc/w_fal.mdl")

SWEP.Trigger = {
    Time = 0
}

SWEP.Primary.Sound = Sound("mwc_iw4s.weap_fnfal_fire_plr")
SWEP.Primary.TrailingSound = Sound("mwc_iw4.mech_layer_h")
SWEP.SuppressedSound = Sound("mwc_iw4s.weap_magpulsilenced_fire_plr")
SWEP.SuppressedTrailingSound = Sound("mwc_iw4.mech_layer_s")
SWEP.DryFire = {Game = "iw4", Kind = "smg"}
SWEP.Primary.Ammo = "ar2"
SWEP.Primary.ClipSize = 30
SWEP.Primary.DefaultClip = SWEP.Primary.ClipSize * 4
SWEP.Primary.MaxAmmo = 180
SWEP.Primary.Automatic = true
SWEP.Primary.BurstRounds = 1
SWEP.Primary.BurstDelay = 0
SWEP.Primary.RPM = 700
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
    Speed = 33071,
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
            self.Primary.RPM = 700
            if not self.Recoil.AutoKick then
                mwc_recoil.ScaleViewKick(self, 0.9)
                self.Recoil.AutoKick = true
            end
            return "Firemode_Auto"
        end
    },
    {
        Name = "Semi Auto",
        OnSet = function(self)
            self.Primary.Automatic = false
            self.Primary.BurstRounds = 1
            self.Primary.BurstDelay = 0
            self.Primary.RPM = 60 / 0.079
            self.Bullet.Damage = {55, 35}
            return "Firemode_Semi"
        end
    }
}

SWEP.IWSpread = {Stand = {5, 9}, Ducked = {4.5, 8}, Prone = {4, 7},
    DecayRate = 4, FireAdd = 0.6, TurnAdd = 0, MoveAdd = 5, DuckedDecay = 1.05, ProneDecay = 1.1,
    Ads = 0}
SWEP.Cone = {Hip = 0.6, Ads = 0, Increase = 0.012, AdsMultiplier = 0, Max = 1.4, DecaySpeed = 0.8}

SWEP.Recoil = {
    ViewKick = {
        Hip = {Pitch = {-20, 70}, Yaw = {50, -50}, CenterSpeed = 1400},
        Ads = {Pitch = {-20, 70}, Yaw = {50, -50}, CenterSpeed = 1400}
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
    Damage = {40, 35},
    DropOffStartRange = 1000 * 0.0254,
    EffectiveRange = (1500 - 1000) * 0.0254,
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
        Angles = Angle(0.8428, 0, 0),
        Pos = Vector(-2.8115, -2.73, 1.1753)
    },
    Idle = {
        Angles = Angle(0, 0, 0),
        Pos = Vector(0, 0, 0)
    }
}

SWEP.UniversalSightMounts = {
    att_iw4_reddot = {AimPos = Vector(-0.00242, 0.5552, -0.88764)},
    att_iw4_thermal = {AimPos = Vector(-0.00242, -0.71976, -0.94414)},
    att_iw4_acog = {AimPos = Vector(-0.0061, 1.88677, -1.0437)},
    att_iw4_eotech = {AimPos = Vector(-0.00667, 1.13648, -1.27928)},
    att_ghosts_cqt = {
        Bone = "tag_red_dot",
        Position = Vector(-0.207574, 0.4709, 0.5628),
        Angles = Angle(0, 0, 0),
        Bodygroups = {sight_on = 1},
        AimPos = Vector(-0.00242, 0.55374, -1.51584),
        WorldPosition = Vector(-0.207574, 0.4709, 0.5628)
    },
    att_iw5_reddot = {AimPos = Vector(-0.0024, 0.5552, -0.8876), Bodygroups = {sight_on = 1}},
    att_iw5_eotech = {AimPos = Vector(-0.0067, 1.1365, -1.2793), Bodygroups = {sight_on = 1}},
    att_iw5_acog = {
        Bone = "tag_acog_2",
        Position = Vector(-0.0, -1.3041, 0.0),
        WorldPosition = Vector(-0.0, -1.3041, 0.0),
        Angles = Angle(0, 0, 0),
        Bodygroups = {sight_on = 1},
        AimPos = Vector(-0.0061, 3.1909, -1.0437)
    },
    att_iw5_thermal = {AimPos = Vector(-0.0024, -0.7198, -0.9441), Bodygroups = {sight_on = 1}},
    att_iw5_hybrid = {
        Bone = "tag_acog_2",
        Position = Vector(-0.0, -2.2831, 0.0),
        WorldPosition = Vector(-0.0, -2.2831, 0.0),
        Angles = Angle(0, 0, 0),
        Bodygroups = {sight_on = 1},
        AimPos = Vector(-0.0061, 0.727, -1.223)
    },
    att_iw5_hamr = {
        Bone = "tag_acog_2",
        Position = Vector(-0.0, -0.9198, 0.1357),
        WorldPosition = Vector(-0.0, -0.9198, 0.1357),
        Angles = Angle(0, 0, 0),
        Bodygroups = {sight_on = 1},
        AimPos = Vector(-0.0061, 2.646, -0.8677)
    },
}

SWEP.IW4Parts = {
    sight_on = {Base = true, acog = false, eotech = false, reflex = false}
}

SWEP.Shell = "mwc_shelleject_308"
SWEP.ShellEject = {View = "iw4:shellejects/rifle_view", World = "iw4:shellejects/rifle"}

SWEP.ProceduralMoveBob = true
SWEP.ProceduralIdleSway = true
SWEP.IdleSwayScale = 1
SWEP.IWMotion = {
    StandMove = {0, 0, -0.5}, StandRot = {0, 0, 0},
    StrafeMove = {0, 0.5, 0}, StrafeRot = {0, 0, 5},
    DuckedOfs = {0, 0.35, 0}, DuckedMove = {-0.5, 0, 0}, DuckedRot = {0, 0, 0},
    ProneOfs = {-2, 0.65, 0}, ProneMove = {-160, 3, -120}, ProneRot = {0, 300, -300},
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
    Ads = {MaxAngle = 2, LerpSpeed = 6, PitchScale = 0.1, YawScale = 0.1, HorizScale = 0.12, VertScale = 0.25}
}

SWEP.ClassicSprintLoop = true
SWEP.DisableTacStance = true

require("mwc_ghosts_attachments")
mwc_ghosts_attachments.ConfigureWeapon(SWEP, "iw4", "ar", {
    Optics = true,
    OpticRail = {Height = 0.2218, Forward = 0, Bodygroups = {default = {sight_on = 1}}},
    Families = {barrelrange = true, firetypeburst = true, firetypesingle = true, flashsuppress = true, fmj = true, silencer = true, xmags = true},
    Mounts = {muzzle = {Bone = "tag_silencer", Position = Vector(), Angles = Angle()},
        att_iw4_silencer = {Bonemerge = true}}
})

if SERVER then return end

SWEP.WepSelectIcon = surface.GetTextureID("mwc/icons/mw2_fal/weapon")
SWEP.IW4Icon = {Material("mwc/icons/mw2_fal/weapon"), 1, 27, 300, 147}
killicon.Add("mg_fal", "mwc/icons/mw2_fal/kill", Color(255, 80, 0, 255))
