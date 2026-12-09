AddCSLuaFile()

include("animations.lua")
include("ads_motion.lua")
include("customization.lua")

SWEP.Base = "mwc_base"

SWEP.PrintName = "Masada"
SWEP.Category = "Classic CoD"
SWEP.SubCategory = "Assault Rifles"
SWEP.Slot = 2
SWEP.Spawnable = true
SWEP.AdminSpawnable = true
SWEP.UseHands = true
SWEP.HoldType = "Rifle"

SWEP.VModel = Model("models/weapons/mwc/c_acr.mdl")
SWEP.WorldModel = Model("models/weapons/mwc/w_acr.mdl")

SWEP.Trigger = {
    Time = 0
}

SWEP.Primary.Sound = Sound("mwc_acr.fire")
SWEP.Primary.TrailingSound = Sound("mwc_iw4.mech_layer_h")
SWEP.SuppressedSound = Sound("mwc_acr.fire_silenced")
SWEP.SuppressedTrailingSound = Sound("mwc_iw4.mech_layer_s")
SWEP.DryFire = {Game = "iw4", Kind = "smg"}
SWEP.Primary.Ammo = "ar2"
SWEP.Primary.ClipSize = 30
SWEP.Primary.DefaultClip = SWEP.Primary.ClipSize * 4
SWEP.Primary.MaxAmmo = 180
SWEP.Primary.Automatic = true
SWEP.Primary.BurstRounds = 1
SWEP.Primary.BurstDelay = 0
SWEP.Primary.RPM = 78 / 0.1
SWEP.CanChamberRound = false
SWEP.CanDisableAimReload = false
SWEP.ReloadRechambers = false

SWEP.Secondary.ClipSize = 1
SWEP.Secondary.DefaultClip = 0
SWEP.Secondary.Automatic = false

SWEP.Projectile = {
    Class = "mwc_bullet",
    Speed = 34646,
    Gravity = 8,
    Penetrate = true
}

SWEP.ParticleEffects = {
    MuzzleFlash = "mwb_muzzle_sr_0",
    MuzzleFlash_Suppressed = "mwb_suppressor_0",
    Ejection = "mwb_shell_eject",
    Overheating = "AC_muzzle_pistol_smoke_barrel"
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

SWEP.BarrelSmoke = {
    Particle = "AC_muzzle_minigun_smoke_barrel",
    Attachment = "muzzle",
    ShotTemperatureIncrease = 8,
    TemperatureThreshold = 100,
    TemperatureCooldown = 65
}

SWEP.IWSpread = {Stand = {3, 7}, Ducked = {2.5, 6}, Prone = {2, 5},
    DecayRate = 4, FireAdd = 0.6, TurnAdd = 0, MoveAdd = 5, DuckedDecay = 1.05, ProneDecay = 1.1,
    Ads = 0}
SWEP.AdsMoveSpeedMultiplier = 1
SWEP.Cone = {Hip = 0.6, Ads = 0, Increase = 0.012, AdsMultiplier = 0, Max = 1.4, DecaySpeed = 0.8}

SWEP.Recoil = {
    ViewKick = {
        Hip = {Pitch = {-20, 40}, Yaw = {30, -30}, CenterSpeed = 1500},
        Ads = {Pitch = {-20, 40}, Yaw = {30, -30}, CenterSpeed = 1500}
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
    Damage = {30, 20},
    DropOffStartRange = 1800 * 0.0254,
    EffectiveRange = (2300 - 1800) * 0.0254,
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
        Pos = Vector(-3.371, -3.8152, 0.1934)
    },
    Idle = {
        Angles = Angle(0, 0, 0),
        Pos = Vector(0, 0, 0)
    }
}

local IRON_AIM_PITCH = 0.2063

SWEP.UniversalSightMounts = {
    att_iw4_reddot = {AimPos = Vector(0.00086, -0.9462, 0.15218)},
    att_iw4_thermal = {AimPos = Vector(0.00086, -1.26872, 0.13599), Bodygroups = {sight = 1}},
    att_iw4_acog = {AimPos = Vector(-0.0014, 2.1682, 0.0471)},
    att_iw4_eotech = {AimPos = Vector(-0.0014, -0.0021, -0.2503)},
    att_ghosts_cqt = {
        Bone = "tag_red_dot",
        Position = Vector(-0.207574, -0.45, 0.5271),
        Angles = Angle(0, 0, 0),
        Bodygroups = {sight = 1},
        AimPos = Vector(0.00084, 0.22946, -0.44032),
        WorldPosition = Vector(-0.207574, -0.155, 0.4957)
    },
    att_iw5_reddot = {AimPos = Vector(0.0008, -3.1112, 0.1522), Bodygroups = {sight = 1}},
    att_iw5_eotech = {AimPos = Vector(-0.0014, -0.0021, -0.2503), Bodygroups = {sight = 1}},
    att_iw5_acog = {AimPos = Vector(-0.0014, 2.1682, 0.0471), Bodygroups = {sight = 1}},
    att_iw5_thermal = {AimPos = Vector(0.0009, -1.2687, 0.136), Bodygroups = {sight = 1}},
    att_iw5_hybrid = {
        Bone = "tag_acog_2",
        Position = Vector(-0.0, 0.0, 0.0),
        WorldPosition = Vector(-0.0, 0.0, 0.0),
        Angles = Angle(0, 0, 0),
        Bodygroups = {sight = 1},
        AimPos = Vector(-0.0014, -1.2747, -0.1322)
    },
    att_iw5_hamr = {
        Bone = "tag_acog_2",
        Position = Vector(-0.0, 0.0, 0.1357),
        WorldPosition = Vector(-0.0, 0.0, 0.1357),
        Angles = Angle(0, 0, 0),
        Bodygroups = {sight = 1},
        AimPos = Vector(-0.0014, 2.0076, 0.2231)
    },
}

SWEP.Shell = "mwc_shelleject_556"
SWEP.ShellEject = {View = "iw4:shellejects/rifle_view", World = "iw4:shellejects/rifle"}
SWEP.EjectPoints = {eject = Vector(6.4, -0.65, 1.6)}

SWEP.ProceduralMoveBob = true
SWEP.ProceduralIdleSway = true
SWEP.IdleSwayScale = 1
SWEP.IWMotion = {
    StandMove = {0, 0, -0.5}, StandRot = {0, 0, 0},
    StrafeMove = {0, 0.5, 0}, StrafeRot = {0, 0, 5},
    DuckedOfs = {0, 0.8, 0}, DuckedMove = {-0.5, 0, 0}, DuckedRot = {0, 0, 0},
    ProneOfs = {-2, 1.5, 0}, ProneMove = {-160, 3, -120}, ProneRot = {0, 300, -300},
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
    Ads = {MaxAngle = 0, LerpSpeed = 6, PitchScale = 0.1, YawScale = 0.1, HorizScale = 0.14, VertScale = 0.25}
}

SWEP.ClassicSprintLoop = true
SWEP.DisableTacStance = true

local function BaseClass()
    return weapons.GetStored("mwc_base")
end

local EMPTY = {Draw = "Draw_Empty", Equip = "Draw_Empty", Draw_Quick = "Draw_Empty", Holster = "Holster_Empty",
    Holster_Quick = "Holster_Quick_Empty"}
local UNDERBARREL_QUICK = {Draw_Quick = "Underbarrel_Draw_Quick", Holster_Quick = "Underbarrel_Holster_Quick"}
local UNDERBARREL_EMPTY = {
    Underbarrel_Draw = "Underbarrel_Draw_Empty", Underbarrel_Draw_Quick = "Underbarrel_Draw_Empty",
    Underbarrel_Holster = "Underbarrel_Holster_Empty", Underbarrel_Holster_Quick = "Underbarrel_Holster_Quick_Empty"
}

function SWEP:GetTranslatedAnimIndex(index)
    index = BaseClass().GetTranslatedAnimIndex(self, index)
    local animations = self.Animations
    if self:HasFlag("UsingUnderbarrel") then
        local quick = UNDERBARREL_QUICK[index]
        if quick and animations[quick] then index = quick end
        local empty = UNDERBARREL_EMPTY[index]
        if empty and animations[empty] and self:Clip2() <= 0 then return empty end
        return index
    end
    if self:GetAimDelta() > 0.5 and index == "Fire" then
        return "Fire_Ads"
    end
    if EMPTY[index] and animations[EMPTY[index]] and self:Clip1() <= 0 then return EMPTY[index] end
    return index
end

function SWEP:GetIdleAnimation()
    if self:HasFlag("Sprinting") then
        if self:HasFlag("UsingUnderbarrel") then return "Underbarrel_Sprint_Loop" end
        return self:HasFlag("SuperSprint") and "Super_Sprint_Loop" or "Sprint_Loop"
    end
    if self:HasFlag("UsingUnderbarrel") then return "Underbarrel_Idle" end
    return "Idle"
end

function SWEP:SetupDataTables()
    BaseClass().SetupDataTables(self)
    self:CustomNetworkVar("Bool", "UnderbarrelInterrupt")
end

function SWEP:PostAttachment(attachment)
    if attachment.Slot ~= 1 then return end
    self:DoBodygroup("sight", attachment.Reticle and 1 or 0)
    if not attachment.Reticle then
        self.ViewModelOffsets.Aim.Angles = Angle(IRON_AIM_PITCH, 0, 0)
    end
end

require("mwc_ghosts_attachments")
mwc_ghosts_attachments.ConfigureWeapon(SWEP, "iw4", "ar", {
    Optics = true,
    OpticRail = {Height = 0.1861, Forward = 0, Bodygroups = {default = {sight = 1}}},
    Families = {silencer = true, barrelrange = true, flashsuppress = true, xmags = true, fmj = true,
        firetypeburst = true, firetypesingle = true},
    Mounts = {muzzle = {Bone = "tag_silencer", Position = Vector(), Angles = Angle()},
        att_iw4_silencer = {Bonemerge = true}}
})

if SERVER then return end

local icon = Material("mwc/icons/mw2_acr/weapon")
SWEP.WepSelectIcon = surface.GetTextureID("mwc/icons/mw2_acr/weapon")
killicon.Add("mg_acr", "mwc/icons/mw2_acr/kill", Color(255, 80, 0, 255))

local ICON_U0, ICON_V0, ICON_U1, ICON_V1 = 1 / 512, 3 / 256, 296 / 512, 152 / 256
local ICON_ASPECT = 295 / 149

function SWEP:DrawWeaponSelection(x, y, width, height, alpha)
    local w = math.min(width - 12, (height - 12) * ICON_ASPECT)
    local h = w / ICON_ASPECT
    surface.SetMaterial(icon)
    surface.SetDrawColor(255, 255, 255, alpha)
    surface.DrawTexturedRectUV(x + (width - w) * 0.5, y + (height - h) * 0.5, w, h, ICON_U0, ICON_V0, ICON_U1,
        ICON_V1)
end
