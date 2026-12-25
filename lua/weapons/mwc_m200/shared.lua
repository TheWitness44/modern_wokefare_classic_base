AddCSLuaFile()

include("animations.lua")
include("ads_motion.lua")
include("customization.lua")

SWEP.Base = "mwc_base"

SWEP.PrintName = "M200 Intervention"
SWEP.Category = "Classic CoD"
SWEP.SubCategory = "Sniper Rifles"
SWEP.Slot = 3
SWEP.Spawnable = true
SWEP.AdminSpawnable = true
SWEP.UseHands = true

SWEP.VModel = Model("models/weapons/mwc/c_m200.mdl")
SWEP.WorldModel = Model("models/weapons/mwc/w_m200.mdl")

SWEP.Trigger = {
    Time = 0
}

SWEP.HoldType = "BoltAction"

SWEP.Primary.Sound = Sound("mwc_m200.fire")
SWEP.SuppressedSound = Sound("mwc_m200.fire_silenced")
SWEP.SuppressedTrailingSound = Sound("mwc_iw4.mech_layer_s")
SWEP.DryFire = {Game = "iw4", Kind = "rifle"}
SWEP.Primary.Ammo = "SniperPenetratedRound"
SWEP.Primary.ClipSize = 7
SWEP.Primary.DefaultClip = SWEP.Primary.ClipSize * 4
SWEP.Primary.MaxAmmo = 40
SWEP.Primary.Automatic = false
SWEP.Primary.BurstRounds = 1
SWEP.Primary.BurstDelay = 0
SWEP.Primary.RPM = 1050
SWEP.CanChamberRound = false
SWEP.CanDisableAimReload = false
SWEP.ReloadRechambers = true

SWEP.UniversalSightMounts = {
    att_ghosts_cqt = {
        Bone = "tag_cheytac_scope",
        Position = Vector(-0.207574, 0, -1.42),
        Angles = Angle(0, 0, 0),
        Bodygroups = {},
        AimPos = Vector(0.01512, -0.70625, 0.23517),
        WorldPosition = Vector(-0.207574, 0, -1.25)
    },

    att_iw4_reddot = {
        Bone = "tag_cheytac_scope",
        Position = Vector(0, 0, -1.85),
        Angles = Angle(0, 0, 0),
        Bodygroups = {},
        AimPos = Vector(0.0112, -4.179, 0.7306),
        ReticleLocal = Vector(1.3433, 0, -0.7743)
    },

    att_iw5_reddot = {
        Bone = "tag_cheytac_scope",
        Position = Vector(0, -0.1886, -1.8077),
        Angles = Angle(0, 0, 0),
        Bodygroups = {},
        AimPos = Vector(0.015, -3.7856, 0.6883),
        ReticleLocal = Vector(0.9499, -0.0001, -0.732)
    },

    att_iw5_mk14_scope = {
        Bone = "tag_cheytac_scope",
        Position = Vector(0, 1.38272, -0.23745),
        Angles = Angle(0, 0, 0),
        Bodygroups = {},
        AimPos = Vector(0.0151, -0.0033, 0.3348)
    },

    att_iw4_acog = {
        Bone = "tag_cheytac_scope",
        Position = Vector(0, -1.35013, -1.84191),
        Angles = Angle(0, 0, 0),
        Bodygroups = {},
        AimPos = Vector(0.0105, 2.4036, 0.5205),
        WorldPosition = Vector(0, -2.7435, -2.24582)
    },

    att_iw4_barrett_scope = {
        Bone = "tag_cheytac_scope",
        Position = Vector(0, -3.92783, -2.85681),
        Angles = Angle(0, 0, 0),
        Bodygroups = {},
        AimPos = Vector(0.03951, 1.91446, 0.39576),
        WorldPosition = Vector(0, -5.01188, -3.13893)
    },

    att_iw4_m21ebr_scope = {
        Bone = "tag_cheytac_scope",
        Position = Vector(0, -4.05033, -0.43721),
        Angles = Angle(0, 0, 0),
        Bodygroups = {},
        AimPos = Vector(0.0112, 1.17108, 0.53452),
        WorldPosition = Vector(0, -5.29968, -1.00968)
    },

    att_iw4_wa2000_scope = {
        Bone = "tag_cheytac_scope",
        Position = Vector(0, 0.10847, -0.02031),
        Angles = Angle(0, 0, 0),
        Bodygroups = {},
        AimPos = Vector(0.0112, 1.08501, -0.02282),
        WorldPosition = Vector(0, -1.52305, -0.64281)
    },
    att_iw5_eotech = {
        Bone = "tag_cheytac_scope",
        Position = Vector(-0.0, -1.3501, -1.8419),
        WorldPosition = Vector(-0.0, -1.3501, -1.8419),
        Angles = Angle(0, 0, 0),
        Bodygroups = {},
        AimPos = Vector(0.0105, 1.1627, 0.3595)
    },
    att_iw5_acog = {
        Bone = "tag_cheytac_scope",
        Position = Vector(-0.0, -1.3501, -1.8419),
        WorldPosition = Vector(-0.0, -1.3501, -1.8419),
        Angles = Angle(0, 0, 0),
        Bodygroups = {},
        AimPos = Vector(0.0105, 2.4036, 0.5205)
    },
    att_iw5_thermal = {
        Bone = "tag_cheytac_scope",
        Position = Vector(-0.0, -1.3501, -1.8419),
        WorldPosition = Vector(-0.0, -1.3501, -1.8419),
        Angles = Angle(0, 0, 0),
        Bodygroups = {},
        AimPos = Vector(0.0105, -1.7864, 0.4716)
    },
    att_iw5_hybrid = {
        Bone = "tag_cheytac_scope",
        Position = Vector(-0.0, -1.3501, -1.8419),
        WorldPosition = Vector(-0.0, -1.3501, -1.8419),
        Angles = Angle(0, 0, 0),
        Bodygroups = {},
        AimPos = Vector(0.0105, -1.0393, 0.3497)
    },
    att_iw5_hamr = {
        Bone = "tag_cheytac_scope",
        Position = Vector(-0.0, -1.3501, -1.7062),
        WorldPosition = Vector(-0.0, -1.3501, -1.7062),
        Angles = Angle(0, 0, 0),
        Bodygroups = {},
        AimPos = Vector(0.0105, 2.243, 0.6965)
    },
    att_iw5_as50_scope = {
        Bone = "tag_cheytac_scope",
        Position = Vector(-0.0, -1.3414, -2.2285),
        WorldPosition = Vector(-0.0, -1.3414, -2.2285),
        Angles = Angle(0, 0, 0),
        Bodygroups = {},
        AimPos = Vector(-0.0426, 1.1791, 0.3296)
    },
    att_iw5_barrett_scope = {
        Bone = "tag_cheytac_scope",
        Position = Vector(-0.0, -3.2969, -2.1783),
        WorldPosition = Vector(-0.0, -3.2969, -2.1783),
        Angles = Angle(0, 0, 0),
        Bodygroups = {},
        AimPos = Vector(-0.0059, 2.3356, 0.2638)
    },
    att_iw5_l118a_scope = {
        Bone = "tag_cheytac_scope",
        Position = Vector(-0.0, -0.071, 0.4448),
        WorldPosition = Vector(-0.0, -0.071, 0.4448),
        Angles = Angle(0, 0, 0),
        Bodygroups = {},
        AimPos = Vector(0.0084, 2.9465, 0.3535)
    },
    att_iw5_msr_scope = {
        Bone = "tag_cheytac_scope",
        Position = Vector(-0.0, 0.0, 0.2464),
        WorldPosition = Vector(-0.0, 0.0, 0.2464),
        Angles = Angle(0, 0, 0),
        Bodygroups = {},
        AimPos = Vector(0.0085, 1.2757, 0.4042)
    },
    att_iw5_rsass_scope = {
        Bone = "tag_cheytac_scope",
        Position = Vector(-0.0, 0.729, 0.5876),
        WorldPosition = Vector(-0.0, 0.729, 0.5876),
        Angles = Angle(0, 0, 0),
        Bodygroups = {},
        AimPos = Vector(0.0085, 1.7205, 0.3029)
    },
}

SWEP.Projectile = {
    Class = "mwc_bullet",
    Speed = 35827,
    Gravity = 8,
    Penetrate = true
}

SWEP.ParticleEffects = {
    MuzzleFlash = "mwb_muzzle_sr_0",
    MuzzleFlash_Suppressed = "mwb_suppressor_0",
    Ejection = "mwb_shell_eject"
}

SWEP.GhostsMuzzleFX = {Class = "snp", ViewAttachment = "muzzle", WorldAttachment = "muzzle"}

SWEP.Firemodes = {
    {
        Name = "Bolt-Action",
        OnSet = function(self)
            self.Primary.Automatic = false
            return "Idle"
        end
    }
}

SWEP.IWSpread = {Stand = {10, 15}, Ducked = {9.5, 14}, Prone = {9, 13},
    DecayRate = 5, FireAdd = 1, TurnAdd = 0, MoveAdd = 5, DuckedDecay = 1, ProneDecay = 1,
    Ads = 0}
SWEP.AdsMoveSpeedMultiplier = 1
SWEP.Cone = {
    Hip = 4.0,
    Ads = 0.0,
    Increase = 0.8,
    AdsMultiplier = 0.0,
    Max = 8,
    AdsTightenPoint = 0.85,
    DecaySpeed = 30
}

SWEP.Recoil = {
    ViewKick = {
        Hip = {Pitch = {80, 100}, Yaw = {-50, -55}, CenterSpeed = 500},
        Ads = {Pitch = {30, 85}, Yaw = {70, -75}, CenterSpeed = 500}
    },
    GunKick = {
        Hip = {Pitch = {80, 85}, Yaw = {-35, 35}, Accel = 1000, SpeedMax = 1200, SpeedDecay = 100, StaticDecay = 100},
        Ads = {Pitch = {0, 0}, Yaw = {0, 0}, Accel = 600, SpeedMax = 600, SpeedDecay = 100, StaticDecay = 100},
        MaxPitch = 30,
        MaxYaw = 15
    },
    Shake = 2.5, AdsShakeMultiplier = 0.8
}

SWEP.Bullet = {
    Damage = {70, 70},
    DropOffStartRange = 4000 * 0.0254,
    EffectiveRange = (5000 - 4000) * 0.0254,
    Range = 200,
    Tracer = true,
    NumBullets = 1,
    PhysicsMultiplier = 1,
    HeadshotMultiplier = 1.5 / 2,
    Penetration = {
        DamageMultiplier = 1,
        MaxCount = 2,
        Thickness = 20
    }
}

SWEP.GhostsRelativeLocationDamage = {
    [HITGROUP_GENERIC] = 1, [HITGROUP_HEAD] = 1.5,
    [HITGROUP_CHEST] = 1.5, [HITGROUP_STOMACH] = 1.5,
    [HITGROUP_LEFTARM] = 1.1, [HITGROUP_RIGHTARM] = 1.1,
    [HITGROUP_LEFTLEG] = 1, [HITGROUP_RIGHTLEG] = 1
}

SWEP.IWTracer = "iw4/sniper"
SWEP.IWTracerFMJ = "iw4/sniper_fmj_tracer"

SWEP.Zoom = {
    CanHoldBreath = true,
    IdleSway = 1,
    FovMultiplier = 0.9,
    ViewModelFovMultiplier = 1,
    BreathingMultiplier = 1,
    MovementMultiplier = 1,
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
        Pos = Vector(-4.1248, -6.6435, 0.5796)
    },
    Idle = {
        Angles = Angle(0, 0, 0),
        Pos = Vector(0, 0, 0)
    }
}

SWEP.Shell = "mwc_shelleject_338"
SWEP.ShellEject = {View = "iw4:shellejects/rifle_view", World = "iw4:shellejects/rifle"}

SWEP.ProceduralMoveBob = true
SWEP.ProceduralIdleSway = true
SWEP.IdleSwayScale = 1
SWEP.IWMotion = {
    StandMove = {0, 0, -0.5}, StandRot = {0, 0, 0},
    StrafeMove = {0, 0.5, 0}, StrafeRot = {0, 0, 5},
    DuckedOfs = {0, 0.8, 0}, DuckedMove = {-0.5, 0, 0}, DuckedRot = {0, 0, 0},
    ProneOfs = {-2, 1.5, 0.8}, ProneMove = {-55, 3, -250}, ProneRot = {0, 220, -200},
    PosMoveRate = 6, PosProneMoveRate = 25, PosRotRate = 6, PosProneRotRate = 30,
    StandMoveMinSpeed = 0, DuckedMoveMinSpeed = 0, ProneMoveMinSpeed = 0,
    AdsAimPitch = 0
}
SWEP.IWIdle = {
    Hip = {Amount = 15, Speed = 5}, Ads = {Amount = 60, Speed = 1.5},
    CrouchFactor = 1, ProneFactor = 1, MW2 = true
}
SWEP.IWSway = {
    Hip = {MaxAngle = 20, LerpSpeed = 4, PitchScale = -1, YawScale = -1, HorizScale = 0.3, VertScale = 0.1},
    Ads = {MaxAngle = 2, LerpSpeed = 6, PitchScale = 0, YawScale = 0, HorizScale = 0, VertScale = 0}
}

SWEP.ClassicSprintLoop = true
SWEP.DisableTacStance = true

local function BaseClass()
    return weapons.GetStored("mwc_base")
end

local ADS_ANIMATIONS = {Fire = "Fire_Ads", Fire_Last = "Fire_Ads", Rechamber = "Rechamber_Ads"}
local EMPTY = {Draw = "Draw_Empty", Equip = "Draw_Empty", Draw_Quick = "Draw_Empty", Holster = "Holster_Empty",
    Holster_Quick = "Holster_Quick_Empty"}

function SWEP:GetTranslatedAnimIndex(index)
    index = BaseClass().GetTranslatedAnimIndex(self, index)
    if self:GetAimDelta() > 0.5 and ADS_ANIMATIONS[index] then
        return ADS_ANIMATIONS[index]
    end
    if EMPTY[index] and self:Clip1() <= 0 then return EMPTY[index] end
    return index
end

function SWEP:GetIdleAnimation()
    if self:HasFlag("Sprinting") then
        return self:HasFlag("SuperSprint") and "Super_Sprint_Loop" or "Sprint_Loop"
    end
    return "Idle"
end

require("mwc_ghosts_attachments")
mwc_ghosts_attachments.ConfigureWeapon(SWEP, "iw4", "sniper", {
    Optics = true,
    OpticRail = {Height = -1.68, Forward = 0},
    Families = {barrelbored = true, silencer = true, barrelrange = true, flashsuppress = true, xmags = true, fmj = true},
    Mounts = {muzzle = {Bone = "tag_flash", Position = Vector(), Angles = Angle()},
        att_iw4_silencer = {Bonemerge = true}}
})

if SERVER then return end

local icon = Material("mwc/icons/mw2_m200/weapon")
SWEP.WepSelectIcon = surface.GetTextureID("mwc/icons/mw2_m200/weapon")
killicon.Add("mwc_m200", "mwc/icons/mw2_m200/kill", Color(255, 80, 0, 255))

local ICON_U0, ICON_V0, ICON_U1, ICON_V1 = 0 / 512, 13 / 256, 293 / 512, 135 / 256
local ICON_ASPECT = 293 / 122

function SWEP:DrawWeaponSelection(x, y, width, height, alpha)
    local w = math.min(width - 12, (height - 12) * ICON_ASPECT)
    local h = w / ICON_ASPECT
    surface.SetMaterial(icon)
    surface.SetDrawColor(255, 255, 255, alpha)
    surface.DrawTexturedRectUV(x + (width - w) * 0.5, y + (height - h) * 0.5, w, h, ICON_U0, ICON_V0, ICON_U1,
        ICON_V1)
end
