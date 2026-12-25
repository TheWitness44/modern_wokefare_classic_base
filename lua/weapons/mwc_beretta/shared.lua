AddCSLuaFile()

include("animations.lua")
include("ads_motion.lua")
include("customization.lua")
include("akimbo.lua")

SWEP.Base = "mwc_base"

SWEP.PrintName = "M9"
SWEP.Category = "Classic CoD"
SWEP.SubCategory = "Pistols"
SWEP.Slot = 1
SWEP.Spawnable = true
SWEP.AdminSpawnable = true
SWEP.UseHands = true
SWEP.HoldType = "Pistol"

SWEP.VModel = Model("models/weapons/mwc/c_beretta.mdl")
SWEP.WorldModel = Model("models/weapons/mwc/w_beretta.mdl")

SWEP.Trigger = {
    Time = 0
}

SWEP.Primary.Sound = Sound("mwc_beretta.fire")
SWEP.Primary.TrailingSound = Sound("mwc_iw4.mech_layer_s")
SWEP.SuppressedSound = Sound("mwc_beretta.fire_silenced")
SWEP.SuppressedTrailingSound = Sound("mwc_iw4.mech_layer_s")
SWEP.AkimboSound = Sound("mwc_beretta.fire_akimbo")
SWEP.AkimboSuppressedSound = Sound("mwc_beretta.fire_silenced_akimbo")
SWEP.DryFire = {Game = "iw4", Kind = "pistol"}
SWEP.Primary.Ammo = "pistol"
SWEP.Primary.ClipSize = 15
SWEP.Primary.DefaultClip = SWEP.Primary.ClipSize * 4
SWEP.Primary.MaxAmmo = 90
SWEP.Primary.Automatic = false
SWEP.Primary.BurstRounds = 1
SWEP.Primary.BurstDelay = 0
SWEP.Primary.RPM = 60 / 0.079
SWEP.CanChamberRound = false
SWEP.CanDisableAimReload = false
SWEP.ReloadRechambers = false

SWEP.Projectile = {
    Class = "mwc_bullet",
    Speed = 15000,
    Gravity = 8,
    Penetrate = true
}

SWEP.ParticleEffects = {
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
SWEP.AdsMoveSpeedMultiplier = 2
SWEP.Cone = {Hip = 0.6, Ads = 0, Increase = 0.012, AdsMultiplier = 0, Max = 1.2, DecaySpeed = 0.8}
SWEP.AkimboStats = {
    IWSpread = {Stand = {4, 7}, Ducked = {3.5, 6}, Prone = {3, 5}},
    MaxAmmo = 180,
    IWMotion = {DuckedOfs = {0, 0, 0}, ProneOfs = {2, 0, -1.6}}
}

SWEP.Tactical = false
SWEP.QuickKnifeOwn = false
local tacticalAimed = SWEP.AdsMotions.tactical.In[#SWEP.AdsMotions.tactical.In]
SWEP.TacticalStats = {
    Aim = {Pos = tacticalAimed.Pos, Angles = tacticalAimed.Angles},
    Melee = {Animation = "Tactical_Melee", ChargeAnimation = "Tactical_Melee", SwipeDelay = 0.079,
        ChargeDelay = 0.079, SwipeTime = 0.529, ChargeTime = 0.529}
}

SWEP.Recoil = {
    ViewKick = {
        Hip = {Pitch = {25, 45}, Yaw = {55, -55}, CenterSpeed = 750},
        Ads = {Pitch = {25, 45}, Yaw = {55, -55}, CenterSpeed = 750}
    },
    GunKick = {
        Hip = {Pitch = {-30, -35}, Yaw = {-2, 18}, Accel = 1000, SpeedMax = 1200, SpeedDecay = 100, StaticDecay = 2},
        Ads = {Pitch = {0, 0}, Yaw = {0, 0}, Accel = 0, SpeedMax = 2000, SpeedDecay = 25, StaticDecay = 50},
        MaxPitch = 2,
        MaxYaw = 8
    },
    Shake = 0.3, AdsShakeMultiplier = 0.5
}

SWEP.Bullet = {
    Damage = {40, 25},
    DropOffStartRange = 550 * 0.0254,
    EffectiveRange = (800 - 550) * 0.0254,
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
        Angles = Angle(2.1894, -0.0524, 0.001),
        Pos = Vector(-2.123, 0.5523, 1.7584)
    },
    Idle = {
        Angles = Angle(0, 0, 0),
        Pos = Vector(0, 0, 0)
    }
}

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
    Hip = {Amount = 15, Speed = 5}, Ads = {Amount = 28, Speed = 1},
    CrouchFactor = 0.8, ProneFactor = 0.6, MW2 = true
}
SWEP.IWSway = {
    Hip = {MaxAngle = 20, LerpSpeed = 4, PitchScale = -1, YawScale = -1, HorizScale = 0.3, VertScale = 0.1},
    Ads = {MaxAngle = 6, LerpSpeed = 6, PitchScale = 0.1, YawScale = 0.1, HorizScale = 0.25, VertScale = 0.25}
}

SWEP.SlideLock = {
    Bone = "j_bolt", LeftBone = "lgun_j_bolt", Back = -2.9391,
    SetBack = {tactical_ = -3.9578, akimbo_r_ = -3.824, akimbo_l_ = -4.2136},
    Clips = {
        fire = 1 / 7, fire_ads = 1 / 14, lastfire = 1 / 7, tactical_fire = 1 / 7, tactical_fire_ads = 1 / 7,
        akimbo_r_fire = 1 / 5, akimbo_l_fire = 1 / 5, reload_empty2 = false, tactical_reload_empty = false,
        akimbo_r_reload_empty = false, akimbo_l_reload_empty = false
    }
}

SWEP.IW4CameraStill = {akimbo_r_sprint_loop = true}

SWEP.ClassicSprintLoop = true
SWEP.DisableTacStance = true

local function BaseClass()
    return weapons.GetStored("mwc_base")
end

local EMPTY = {Draw = "Draw_Empty", Equip = "Draw_Empty", Draw_Quick = "Draw_Empty", Holster = "Holster_Empty",
    Holster_Quick = "Holster_Quick_Empty"}

local TACTICAL = {
    Idle = "Tactical_Idle", Fire = "Tactical_Fire", Fire_Last = "Tactical_Fire", Fire_Ads = "Tactical_Fire_Ads",
    Fire_Last_Ads = "Tactical_Fire_Ads", Reload = "Tactical_Reload", Reload_Empty = "Tactical_Reload_Empty",
    Equip = "Tactical_Equip", Draw = "Tactical_Draw", Draw_Quick = "Tactical_Draw_Quick",
    Draw_Empty = "Tactical_Draw_Empty", Holster = "Tactical_Holster", Holster_Quick = "Tactical_Holster_Quick",
    Holster_Empty = "Tactical_Holster_Empty", Holster_Quick_Empty = "Tactical_Holster_Quick",
    Sprint_In = "Tactical_Sprint_In", Sprint_Loop = "Tactical_Sprint_Loop", Sprint_Out = "Tactical_Sprint_Out",
    Super_Sprint_In = "Tactical_Sprint_In", Super_Sprint_Loop = "Tactical_Sprint_Loop",
    Super_Sprint_Out = "Tactical_Sprint_Out", Inspect = "Tactical_Inspect", Ads_In = "Tactical_Ads_In",
    Ads_Out = "Tactical_Ads_Out", Jog_Out = "Tactical_Hold", Jump = "Tactical_Hold", Land = "Tactical_Hold"
}

local PLAIN = {}
for plain, own in SortedPairs(TACTICAL) do
    PLAIN[own] = PLAIN[own] or plain
end
for plain, own in SortedPairs(SWEP.AkimboAnimations) do
    PLAIN[own] = PLAIN[own] or plain
end

function SWEP:GetTranslatedAnimIndex(index)
    index = BaseClass().GetTranslatedAnimIndex(self, index)
    index = PLAIN[index] or index
    if self:IsAkimbo() then return self:GetAkimboAnimation(index) end
    if self:GetAimDelta() > 0.5 then
        if index == "Fire" then index = "Fire_Ads" elseif index == "Fire_Last" then index = "Fire_Last_Ads" end
    end
    if EMPTY[index] and not (self.m_bInMeleeQuickRaise and index == "Draw_Quick") and self:Clip1() <= 0 then
        index = EMPTY[index]
    end
    if self.Tactical then return TACTICAL[index] or index end
    return index
end

function SWEP:GetAdsMotion()
    if self.Tactical then return self.AdsMotions.tactical end
    return BaseClass().GetAdsMotion(self)
end

function SWEP:GetIdleAnimation()
    if self:HasFlag("Sprinting") then
        return self:HasFlag("SuperSprint") and "Super_Sprint_Loop" or "Sprint_Loop"
    end
    return "Idle"
end

function SWEP:SetupDataTables()
    BaseClass().SetupDataTables(self)
    self:SetupAkimboDataTables()
end

function SWEP:Think()
    BaseClass().Think(self)
    self:AkimboThink()
end

function SWEP:CanAim()
    if self:IsAkimbo() then return false end
    return BaseClass().CanAim(self)
end

local AKIMBO_HOLDTYPE = {
    Idle = {Crouching = "duel", Standing = "duel"},
    Aim = {Crouching = "duel", Standing = "duel"},
    Down = {Crouching = "normal", Standing = "passive"},
    Attack = ACT_HL2MP_GESTURE_RANGE_ATTACK_DUEL,
    Reload = ACT_HL2MP_GESTURE_RELOAD_DUEL,
    Draw = ACT_HL2MP_GESTURE_RANGE_ATTACK_KNIFE,
    Melee = ACT_HL2MP_GESTURE_RANGE_ATTACK_MELEE
}

function SWEP:GetCurrentHoldType()
    if self:IsAkimbo() then
        self.HoldTypes.Akimbo = self.HoldTypes.Akimbo or AKIMBO_HOLDTYPE
        return "Akimbo"
    end
    return BaseClass().GetCurrentHoldType(self)
end

local function clipSet(self)
    if self:IsAkimbo() then return "akimbo" end
    return self.Tactical and "tactical" or "plain"
end

function SWEP:PostAttachment(attachment)
    self:UpdateAkimbo()
    self:DoBodygroup("knife", self.Tactical and 1 or 0)
    if SERVER then return end
    local vm = self:GetViewModel()
    if not IsValid(vm) or vm.UpdateAnimation == nil or not isstring(vm.m_LastSequenceIndex) then return end
    local set = clipSet(self)
    if vm.m_BerettaClipSet ~= set then
        vm.m_BerettaClipSet = set
        vm:UpdateAnimation()
    end
end

require("mwc_ghosts_attachments")
mwc_ghosts_attachments.ConfigureWeapon(SWEP, "iw4", "pistol", {
    Families = {silencer = true, barrelrange = true, flashsuppress = true, xmags = true, fmj = true},
    Mounts = {muzzle = {Bone = "tag_silencer", Position = Vector(), Angles = Angle()},
        att_iw4_silencer = {Bonemerge = true}}
})
table.insert(SWEP.Customization, {"att_iw4_none_akimbo", "att_iw4_akimbo", "att_iw4_tactical"})

if SERVER then return end

function SWEP:RenderOverride(flags)
    BaseClass().RenderOverride(self, flags)
    self:DrawAkimboWorldModel(flags)
end

function SWEP:DrawViewModelOverlay(vm)
    self:DrawAkimboViewModelParts(vm)
end

function SWEP:DrawViewModelCustomizing(vm)
    self:DrawAkimboViewModelParts(vm)
end

local icon = Material("mwc/icons/mw2_beretta/weapon")
SWEP.WepSelectIcon = surface.GetTextureID("mwc/icons/mw2_beretta/weapon")
killicon.Add("mwc_beretta", "mwc/icons/mw2_beretta/kill", Color(255, 80, 0, 255))

local ICON_U0, ICON_V0, ICON_U1, ICON_V1 = 122 / 512, 21 / 256, 279 / 512, 147 / 256
local ICON_ASPECT = 157 / 126

function SWEP:DrawWeaponSelection(x, y, width, height, alpha)
    local w = math.min(width - 12, (height - 12) * ICON_ASPECT)
    local h = w / ICON_ASPECT
    surface.SetMaterial(icon)
    surface.SetDrawColor(255, 255, 255, alpha)
    surface.DrawTexturedRectUV(x + (width - w) * 0.5, y + (height - h) * 0.5, w, h, ICON_U0, ICON_V0, ICON_U1,
        ICON_V1)
end
