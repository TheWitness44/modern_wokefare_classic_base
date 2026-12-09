AddCSLuaFile()

include("animations.lua")
include("ads_motion.lua")
include("customization.lua")
AddCSLuaFile("mwc_iw4/gun.lua")
include("mwc_iw4/gun.lua")

SWEP.Base = "mwc_base"

SWEP.PrintName = "FAMAS F1"
SWEP.Category = "Classic CoD"
SWEP.SubCategory = "Assault Rifles"
SWEP.Slot = 2
SWEP.Spawnable = true
SWEP.AdminSpawnable = true
SWEP.UseHands = true
SWEP.HoldType = "Rifle"
SWEP.IW4AnimType = "autorifle"
SWEP.IW4WeaponClass = "rifle"

SWEP.VModel = Model("models/weapons/mwc/c_famas.mdl")
SWEP.WorldModel = Model("models/weapons/mwc/w_famas.mdl")

SWEP.Trigger = {
    Time = 0
}

SWEP.Primary.Sound = Sound("mwc_iw4s.weap_famas_fire_plr")
SWEP.Primary.TrailingSound = Sound("mwc_iw4.mech_layer_h")
SWEP.SuppressedSound = Sound("mwc_iw4s.weap_magpulsilenced_fire_plr")
SWEP.SuppressedTrailingSound = Sound("mwc_iw4.mech_layer_s")
SWEP.DryFire = {Game = "iw4", Kind = "smg"}
SWEP.Primary.Ammo = "ar2"
SWEP.Primary.ClipSize = 25
SWEP.Primary.DefaultClip = SWEP.Primary.ClipSize * 4
SWEP.Primary.MaxAmmo = 150
SWEP.Primary.Automatic = true
SWEP.Primary.BurstRounds = 1
SWEP.Primary.BurstDelay = 0
SWEP.Primary.RPM = 900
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
    Speed = 37795,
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
            self.Primary.RPM = 900
            return "Firemode_Auto"
        end
    },
    {
        Name = "3-Round Burst",
        OnSet = function(self)
            self.Primary.Automatic = false
            self.Primary.BurstRounds = 3
            self.Primary.RPM = 1100
            self.Primary.BurstDelay = 60 / 1100 + 0.2
            self.Bullet.Damage = {40, 30}
            self.Bullet.GhostsLocationDamage = {
                [HITGROUP_GENERIC] = 1, [HITGROUP_HEAD] = 1.4,
                [HITGROUP_CHEST] = 1, [HITGROUP_STOMACH] = 1,
                [HITGROUP_LEFTARM] = 1, [HITGROUP_RIGHTARM] = 1,
                [HITGROUP_LEFTLEG] = 0.75, [HITGROUP_RIGHTLEG] = 0.75,
                LowerArm = 0.75, LowerLeg = 0.75
            }
            return "Firemode_Semi"
        end
    },
    {
        Name = "Semi Auto",
        OnSet = function(self)
            self.Primary.Automatic = false
            self.Primary.BurstRounds = 1
            self.Primary.BurstDelay = 0
            self.Primary.RPM = 900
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
        Hip = {Pitch = {-30, 50}, Yaw = {35, -35}, CenterSpeed = 1200},
        Ads = {Pitch = {-30, 50}, Yaw = {35, -35}, CenterSpeed = 1200}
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
    Damage = {33, 27},
    DropOffStartRange = 2000 * 0.0254,
    EffectiveRange = (2500 - 2000) * 0.0254,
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
        Angles = Angle(0, 0, 0),
        Pos = Vector(-3.309, -5.3043, -0.2083)
    },
    Irons = {
        Angles = Angle(-0.7802, 0, 0),
        Pos = Vector(0.0012, -0.015, 1.3354)
    },
    Idle = {
        Angles = Angle(0, 0, 0),
        Pos = Vector(0, 0, 0)
    }
}

SWEP.UniversalSightMounts = {
    att_iw4_reddot = {AimPos = Vector(0.00114, 0.9501, 0.11278)},
    att_iw4_thermal = {AimPos = Vector(0.00114, -0.5603, 0.04426)},
    att_iw4_acog = {AimPos = Vector(0.01162, 3.82734, -0.04594)},
    att_iw4_eotech = {AimPos = Vector(-0.00238, 1.96377, -0.27676)},
    att_ghosts_cqt = {
        Bone = "tag_red_dot",
        Position = Vector(-0.207574, -0.4595, 0.5587),
        Angles = Angle(0, 0, 0),
        Bodygroups = {sight_off = 1, rail = 1},
        AimPos = Vector(0.00114, 2.12827, -0.5114),
        WorldPosition = Vector(-0.207574, -0.4595, 0.5587)
    },
    att_iw5_reddot = {AimPos = Vector(0.0011, 0.9501, 0.1128), Bodygroups = {sight_off = 1, rail = 1}},
    att_iw5_eotech = {AimPos = Vector(-0.0024, 1.9638, -0.2768), Bodygroups = {sight_off = 1, rail = 1}},
    att_iw5_acog = {
        Bone = "tag_acog_2",
        Position = Vector(-0.0, 0.3527, 0.0),
        WorldPosition = Vector(-0.0, 0.3527, 0.0),
        Angles = Angle(0, 0, 0),
        Bodygroups = {sight_off = 1, rail = 1},
        AimPos = Vector(0.0116, 3.4746, -0.0459)
    },
    att_iw5_thermal = {AimPos = Vector(0.0011, -0.5603, 0.0443), Bodygroups = {sight_off = 1, rail = 1}},
    att_iw5_hybrid = {
        Bone = "tag_acog_2",
        Position = Vector(-0.0, 0.0, 0.0),
        WorldPosition = Vector(-0.0, 0.0, 0.0),
        Angles = Angle(0, 0, 0),
        Bodygroups = {sight_off = 1, rail = 1},
        AimPos = Vector(0.0116, 0.3844, -0.2252)
    },
    att_iw5_hamr = {
        Bone = "tag_acog_2",
        Position = Vector(-0.0, 0.9119, 0.1357),
        WorldPosition = Vector(-0.0, 0.9119, 0.1357),
        Angles = Angle(0, 0, 0),
        Bodygroups = {sight_off = 1, rail = 1},
        AimPos = Vector(0.0116, 2.7548, 0.1301)
    },
}

SWEP.IW4Parts = {
    sight_off = {Base = false, acog = true, eotech = true, reflex = true, thermal = true},
    sight_on = {Base = false, alt_irons = true},
    rail = {Base = false, acog = true, alt_irons = true, eotech = true, reflex = true, thermal = true}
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
    ProneOfs = {-2, 1.5, 0.5}, ProneMove = {-160, 3, -120}, ProneRot = {0, 300, -300},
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
    Ads = {MaxAngle = 2, LerpSpeed = 6, PitchScale = 0.1, YawScale = 0.1, HorizScale = 0.14, VertScale = 0.25}
}

SWEP.ClassicSprintLoop = true
SWEP.DisableTacStance = true

require("mwc_ghosts_attachments")
mwc_ghosts_attachments.ConfigureWeapon(SWEP, "iw4", "ar", {
    Optics = true,
    OpticRail = {Height = 0.2177, Forward = 0, Bodygroups = {default = {sight_off = 1, rail = 1}}},
    Families = {barrelrange = true, firetypeburst = true, firetypesingle = true, flashsuppress = true, fmj = true, silencer = true, xmags = true},
    Mounts = {muzzle = {Bone = "tag_silencer", Position = Vector(), Angles = Angle()},
        att_iw4_silencer = {Bonemerge = true}}
})

if SERVER then return end

SWEP.WepSelectIcon = surface.GetTextureID("mwc/icons/mw2_famas/weapon")
SWEP.IW4Icon = {Material("mwc/icons/mw2_famas/weapon"), 31, 2, 286, 150}
killicon.Add("mg_famas", "mwc/icons/mw2_famas/kill", Color(255, 80, 0, 255))
