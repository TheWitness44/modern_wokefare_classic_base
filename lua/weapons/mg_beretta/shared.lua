AddCSLuaFile()

-- Call of Duty: Modern Warfare 2's M9 (beretta_mp), built from MW2's own assets (CoDTools/mwc_mw2_batch_20261009):
-- viewmodel_beretta on MW2's viewhands with the viewmodel_beretta_* clips beretta_mp plays, its tritium sights,
-- weapon_beretta in third person (read from MW2's common_mp zone), MW2's textures, sounds and HUD art. MW2's own
-- numbers throughout: damage and range, rate, magazine, spread, kick, sway, zoom and the timers (animations.lua). It is
-- also Last Stand's pistol for a class without one (the Classic CoD loadout system, MW2's beretta_mp fallback).
-- beretta_akimbo_mp is its Akimbo attachment (akimbo.lua) and beretta_tactical_mp its Tactical Knife: the bolo knife
-- in the left hand (the viewmodel's "knife" bodygroup on tag_knife), its own clips, ADS set and melee.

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
-- MW2's weapon_beretta, rooted at the player's right hand with the viewmodel idle's grip
SWEP.WorldModel = Model("models/weapons/mwc/w_beretta.mdl")

SWEP.Trigger = {
    Time = 0
}

-- weap_m9_fire_plr, with its layer weap_mech_layer_s_plr
SWEP.Primary.Sound = Sound("mwc_beretta.fire")
SWEP.Primary.TrailingSound = Sound("mwc_iw4.mech_layer_s")
-- suppressed (beretta_silencer_mp): weap_miniuzisd_fire_plr and the same layer
SWEP.SuppressedSound = Sound("mwc_beretta.fire_silenced")
SWEP.SuppressedTrailingSound = Sound("mwc_iw4.mech_layer_s")
-- akimbo, both guns (fireSoundPlayerAkimbo): weap_m9_fire_aki, and beretta_akimbo_silencer_mp's
-- weap_miniuzisd_fire_aki
SWEP.AkimboSound = Sound("mwc_beretta.fire_akimbo")
SWEP.AkimboSuppressedSound = Sound("mwc_beretta.fire_silenced_akimbo")
-- the empty trigger's click: weap_dryfire_pistol (mwc_dryfire)
SWEP.DryFire = {Game = "iw4", Kind = "pistol"}
SWEP.Primary.Ammo = "pistol"
-- clipSize (startAmmo 45, maxAmmo 90)
SWEP.Primary.ClipSize = 15
SWEP.Primary.DefaultClip = SWEP.Primary.ClipSize * 4 -- the loaded magazine and 3 spares (mg_base LoadoutOwnReserve)
-- beretta_mp's maxAmmo: Scavenger Pro's reserve (mg_base Equip) and Last Stand's giveMaxAmmo
SWEP.Primary.MaxAmmo = 90
SWEP.Primary.Automatic = false
SWEP.Primary.BurstRounds = 1
SWEP.Primary.BurstDelay = 0
-- fireTime 0.079
SWEP.Primary.RPM = 60 / 0.079
SWEP.CanChamberRound = false
SWEP.CanDisableAimReload = false
SWEP.ReloadRechambers = false

SWEP.Projectile = {
    Class = "mwc_bullet",
    Speed = 30000,
    Gravity = 8,
    Penetrate = true
}

SWEP.ParticleEffects = {
    Ejection = "mwb_shell_eject"
}

-- Ghosts' muzzle effects (mwc_ghostsfx; its extracted set has no pistol class, the SMG's is the nearest)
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

-- IW's hip spread, beretta_mp's (mwc_spread): degrees standing, crouched and prone, its recovery, a shot's bloom (a
-- share of the range) and movement growth. Cone below is MW Base's own, kept for the base's bookkeeping.
SWEP.IWSpread = {Stand = {3, 6}, Ducked = {2.5, 5}, Prone = {2, 4},
    DecayRate = 4, FireAdd = 1, TurnAdd = 0, MoveAdd = 4.5, DuckedDecay = 1, ProneDecay = 1,
    Ads = 0}
-- beretta_mp's adsMoveSpeedScale: aiming, IW's 0.4 walk takes this in place of the hip scale (mwc_weapon_movespeed)
SWEP.AdsMoveSpeedMultiplier = 2
SWEP.Cone = {Hip = 0.6, Ads = 0, Increase = 0.012, AdsMultiplier = 0, Max = 1.2, DecaySpeed = 0.8}
-- What beretta_akimbo_mp changes on every M9 variant (att_iw4_akimbo applies it): the hip spread a degree wider at
-- both ends in every stance, twice the ammo, and no sideways weapon offset crouched or prone (duckedOfsR and
-- proneOfsR 0)
SWEP.AkimboStats = {
    IWSpread = {Stand = {4, 7}, Ducked = {3.5, 6}, Prone = {3, 5}},
    MaxAmmo = 180,
    IWMotion = {DuckedOfs = {0, 0, 0}, ProneOfs = {2, 0, -1.6}}
}

-- the Tactical Knife's switches (att_iw4_tactical sets them); false here, so a rebuild without it turns them off
SWEP.Tactical = false
SWEP.QuickKnifeOwn = false
-- What beretta_tactical_mp changes on the M9 (att_iw4_tactical applies it): the sight line its knife hand aims down
-- (the last key of viewmodel_beretta_tactical_ads_up, ads_motion.lua's tactical set), and its melee, the gun's own
-- clip (meleeAnim and meleeChargeAnim) in place of the pack's knife (mwc_quick_knife), on its weapon file's
-- meleeDelay, meleeChargeDelay, meleeTime and meleeChargeTime
local tacticalAimed = SWEP.AdsMotions.tactical.In[#SWEP.AdsMotions.tactical.In]
SWEP.TacticalStats = {
    Aim = {Pos = tacticalAimed.Pos, Angles = tacticalAimed.Angles},
    Melee = {Animation = "Tactical_Melee", ChargeAnimation = "Tactical_Melee", SwipeDelay = 0.079,
        ChargeDelay = 0.079, SwipeTime = 0.529, ChargeTime = 0.529}
}

-- beretta_mp's kick (mwc_recoil). Aimed it has no gun kick (its adsGunKick pitch, yaw and accel are 0).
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
    -- MW Base's camera shake
    Shake = 0.3, AdsShakeMultiplier = 0.5
}

SWEP.Bullet = {
    -- 40 out to 550", falling to 25 by 800". MW2's hit table is GhostsRelativeLocationDamage (below).
    Damage = {40, 25},
    DropOffStartRange = 550 * 0.0254,
    EffectiveRange = (800 - 550) * 0.0254,
    Range = 200,
    Tracer = true,
    NumBullets = 1,
    PhysicsMultiplier = 1,
    HeadshotMultiplier = 1.4 / 2,
    -- penetrateType small (mwc_hitreg reads it from the pistol ammo)
    Penetration = {
        DamageMultiplier = 1,
        MaxCount = 2,
        Thickness = 12
    }
}

-- MW2's hit-location multipliers (beretta_mp: locHead, locTorsoUpper, locTorsoLower, the arms' and legs'; its
-- helmet matches the head, its neck the upper torso). mwc_ghosts_attachments makes this the bullet's
-- GhostsLocationDamage, which takes the place of mg_base's own multipliers (HeadshotMultiplier included)
SWEP.GhostsRelativeLocationDamage = {
    [HITGROUP_GENERIC] = 1, [HITGROUP_HEAD] = 1.4,
    [HITGROUP_CHEST] = 1, [HITGROUP_STOMACH] = 1,
    [HITGROUP_LEFTARM] = 1, [HITGROUP_RIGHTARM] = 1,
    [HITGROUP_LEFTLEG] = 1, [HITGROUP_RIGHTLEG] = 1,
    -- USER 2026-10-19: forearms and hands, calves and feet take 1 more hit to kill than the upper
    -- arm and thigh (close and far where one value fits both; mwc_hitreg.LowerLimb)
    LowerArm = 0.8, LowerLeg = 0.8
}

-- MW2's tracers (mwc_iw_tracers): beretta_mp's tracerType, beretta_fmj_mp's with FMJ
SWEP.IWTracer = "iw4/pistol"
SWEP.IWTracerFMJ = "iw4/fmj_tracer"

SWEP.Zoom = {
    CanHoldBreath = false,
    IdleSway = 1,
    -- adsZoomFov 65: MW2's pistols don't zoom
    FovMultiplier = 65 / 65,
    ViewModelFovMultiplier = 1,
    BreathingMultiplier = 1,
    MovementMultiplier = 1,
    -- adsZoomInFrac and adsZoomOutFrac (GetZoomDelta)
    AdsZoomInFrac = 0.42,
    AdsZoomOutFrac = 0.08,
    -- adsViewBobMult (mwc_bob)
    AdsViewBobMult = 0.25,
    Blur = {EyeFocusDistance = 10}
}

SWEP.WorldModelOffsets = {
    Bone = "ValveBiped.Bip01_R_Hand",
    Angles = Angle(0, 0, 0),
    Pos = Vector(0, 0, 0)
}

SWEP.ViewModelOffsets = {
    -- the last tag_ads of viewmodel_beretta_ads_up, at Source scale: MW2's raise ends 2.19 degrees nose up, which lines
    -- the tritium dots up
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
-- spent shells: beretta_mp's view/worldShellEjectEffect (MW2's effects, mwc_ghostsfx; SWEP.Shell is
-- the fallback without them)
SWEP.ShellEject = {View = "iw4:shellejects/pistol_view", World = "iw4:shellejects/pistol"}

-- MW2's models have no locomotion pose parameters and the idle is one held frame, so the gun gets the procedural bob,
-- idle sway and look sway (mg_base's own breathing sway is ADS only)
SWEP.ProceduralMoveBob = true
SWEP.ProceduralIdleSway = true
SWEP.IdleSwayScale = 1
-- IW's stance and move weapon position (mwc_iwmotion): beretta_mp's WeaponDef, offsets (forward, left, up) and (pitch,
-- yaw, roll)
SWEP.IWMotion = {
    StandMove = {0, 0, -0.5}, StandRot = {0, 0, 0},
    StrafeMove = {0, 0.5, 0}, StrafeRot = {0, 0, 5},
    DuckedOfs = {0, 0.8, 0}, DuckedMove = {-0.5, 0, 0}, DuckedRot = {0, 0, 0},
    ProneOfs = {2, 2, -1.6}, ProneMove = {-20, -25, -95}, ProneRot = {0, 270, -300},
    PosMoveRate = 6, PosProneMoveRate = 25, PosRotRate = 6, PosProneRotRate = 30,
    StandMoveMinSpeed = 0, DuckedMoveMinSpeed = 0, ProneMoveMinSpeed = 0,
    AdsAimPitch = 0
}
-- beretta_mp's idle (mwc_breath): the hip and aimed amounts (0.01 degrees) and speeds, and the crouched and prone
-- factors; MW2's rules
SWEP.IWIdle = {
    Hip = {Amount = 15, Speed = 5}, Ads = {Amount = 28, Speed = 1},
    CrouchFactor = 0.8, ProneFactor = 0.6, MW2 = true
}
-- look sway: beretta_mp's sway block (MW2)
SWEP.IWSway = {
    Hip = {MaxAngle = 20, LerpSpeed = 4, PitchScale = -1, YawScale = -1, HorizScale = 0.3, VertScale = 0.1},
    Ads = {MaxAngle = 6, LerpSpeed = 6, PitchScale = 0.1, YawScale = 0.1, HorizScale = 0.25, VertScale = 0.25}
}

-- USER 2026-10-19: the slide locks back on an empty magazine, as a real pistol's does (MW2's last shots, fire and
-- lastfire, run it home; mwc_slidelock, applied in akimbo.lua's BuildViewModelBonePositions): its x under j_gun when
-- locked (Source units), where each clip set's empty reload starts (MW2's own slide-back pose: reload_empty2,
-- tactical_reload_empty and the akimbo hands' akimbo_r_ / akimbo_l_reload_empty), and the clips that move it: the cycle
-- a shot's recoil peaks at, from which the slide stop catches it, or false for an empty reload, which releases it. The
-- empty raise and drop (pullout_empty, putaway_empty) move it too, never behind the lock, so it stays locked through them.
SWEP.SlideLock = {
    Bone = "j_bolt", LeftBone = "lgun_j_bolt", Back = -2.9391,
    SetBack = {tactical_ = -3.9578, akimbo_r_ = -3.824, akimbo_l_ = -4.2136},
    Clips = {
        fire = 1 / 7, fire_ads = 1 / 14, lastfire = 1 / 7, tactical_fire = 1 / 7, tactical_fire_ads = 1 / 7,
        akimbo_r_fire = 1 / 5, akimbo_l_fire = 1 / 5, reload_empty2 = false, tactical_reload_empty = false,
        akimbo_r_reload_empty = false, akimbo_l_reload_empty = false
    }
}

-- USER 2026-10-19: the clips whose tag_camera the view ignores (mg_viewmodel cl_calcview): akimbo's sprint loop, which
-- drifts it 0.72 degrees left and back each loop in MW2's own data (as the G17 Auto's does)
SWEP.IW4CameraStill = {akimbo_r_sprint_loop = true}

-- the sprint loop is a real sequence, which mg_base's classic sprint driver replays
SWEP.ClassicSprintLoop = true
-- classic CoD has no tactical stance
SWEP.DisableTacStance = true

local function BaseClass()
    return weapons.GetStored("mwc_base")
end

-- MW2's choices mg_base doesn't make itself (it translates more than once, so each answer translates to itself):
-- aimed shots play fire_ads and the aimed last shot lastfire (the hip last shot is the plain fire clip). An empty
-- gun raises with pullout_empty on emptyRaiseTime, ahead of the first and quick raises (PM_Weapon_FinishWeaponChange
-- 0x475140), and drops with putaway_empty (PM_BeginWeaponChange 0x474D40: the empty drop clip even on a quick drop,
-- which keeps quickDropTime). Akimbo plays its own set (akimbo.lua), and so does the Tactical Knife (TACTICAL).
local EMPTY = {Draw = "Draw_Empty", Equip = "Draw_Empty", Draw_Quick = "Draw_Empty", Holster = "Holster_Empty",
    Holster_Quick = "Holster_Quick_Empty"}

-- beretta_tactical_mp's set (animations.lua), after the choices above: every raise its pullout and every drop its
-- putaway (the empty quick drop on quickDropTime), the last shots its plain shots, and the base's holds and inspect on
-- its looping idle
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

-- each set's names back to mg_base's: the viewmodel replays the name it recorded (UpdateAnimation), which can belong
-- to the set the left hand had before the customize menu changed it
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
    if EMPTY[index] and self:Clip1() <= 0 then index = EMPTY[index] end
    if self.Tactical then return TACTICAL[index] or index end
    return index
end

-- the Tactical Knife aims down its knife hand's sight line (ads_motion.lua's tactical set)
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

-- akimbo fires the left gun on the aim button: no aiming down sights
function SWEP:CanAim()
    if self:IsAkimbo() then return false end
    return BaseClass().CanAim(self)
end

-- the dual pistols' player animations for akimbo (the IW4 Player Mechanics read IsAkimbo for their own)
local AKIMBO_HOLDTYPE = {
    Idle = {Crouching = "duel", Standing = "duel"},
    Aim = {Crouching = "duel", Standing = "duel"},
    Down = {Crouching = "normal", Standing = "passive"},
    Attack = ACT_HL2MP_GESTURE_RANGE_ATTACK_DUEL,
    Reload = ACT_HL2MP_GESTURE_RELOAD_DUEL,
    Draw = ACT_HL2MP_GESTURE_RANGE_ATTACK_KNIFE,
    Melee = ACT_HL2MP_GESTURE_RANGE_ATTACK_MELEE
}

-- Added to the table the weapon already holds, never a new one: mg_base reads self.HoldTypes before it calls this
-- (self.HoldTypes[self:GetCurrentHoldType()]), so a swapped table would come too late (as the EMC found)
function SWEP:GetCurrentHoldType()
    if self:IsAkimbo() then
        self.HoldTypes.Akimbo = self.HoldTypes.Akimbo or AKIMBO_HOLDTYPE
        return "Akimbo"
    end
    return BaseClass().GetCurrentHoldType(self)
end

-- the clip set the left hand calls for
local function clipSet(self)
    if self:IsAkimbo() then return "akimbo" end
    return self.Tactical and "tactical" or "plain"
end

-- After each attachment is applied (idempotent): the akimbo gun, and the Tactical Knife's knife, which the plain and
-- akimbo clips park behind the camera (MW2 relies on that alone; a wider view than MW2's can catch it). When the set
-- changes under a posed viewmodel (the customize menu), it's posed again from the new set.
function SWEP:PostAttachment(attachment)
    self:UpdateAkimbo()
    self:DoBodygroup("knife", self.Tactical and 1 or 0)
    if SERVER then return end
    -- the weapon's first build runs from Initialize, where the networked viewmodel can be valid before its scripted
    -- side is up (no UpdateAnimation yet) and has posed nothing to redo
    local vm = self:GetViewModel()
    if not IsValid(vm) or vm.UpdateAnimation == nil or not isstring(vm.m_LastSequenceIndex) then return end
    local set = clipSet(self)
    if vm.m_BerettaClipSet ~= set then
        vm.m_BerettaClipSet = set
        vm:UpdateAnimation()
    end
end

-- the shared Ghosts attachments; each fit stays explicit per gun. MW2's M9 takes no optic (it has no rail), and Ghosts
-- has no chrome-lined barrel for pistols (its pistol variants: acogpistol, silencer02, barrelrange02, flashsuppress02).
require("mwc_ghosts_attachments")
mwc_ghosts_attachments.ConfigureWeapon(SWEP, "iw4", "pistol", {
    Families = {silencer = true, barrelrange = true, flashsuppress = true, xmags = true, fmj = true},
    -- MW2's tag_silencer, on the barrel's centre line at the muzzle; MW2's own pistol silencer bonemerges onto it
    Mounts = {muzzle = {Bone = "tag_silencer", Position = Vector(), Angles = Angle()},
        att_iw4_silencer = {Bonemerge = true}}
})
-- beretta_akimbo_mp and beretta_tactical_mp: the left hand's slot, the second M9 (akimbo.lua) or the knife; MW2 has
-- no M9 with both
table.insert(SWEP.Customization, {"att_iw4_none_akimbo", "att_iw4_akimbo", "att_iw4_tactical"})

if SERVER then return end

-- the second M9 in the left hand (akimbo.lua): its world gun, and its attachments on the viewmodel (mg_viewmodel's
-- overlay pass, after the gun and its own; in the customize menu too)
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

-- MW2's weapon_m9beretta (Create-a-Class art) and hud_m9beretta (hud_icon_m9beretta, the kill feed)
local icon = Material("mwc/icons/mw2_beretta/weapon")
SWEP.WepSelectIcon = surface.GetTextureID("mwc/icons/mw2_beretta/weapon")
killicon.Add("mg_beretta", "mwc/icons/mw2_beretta/kill", Color(255, 80, 0, 255))

-- the 300x152 art sits unscaled at the texture's top left, the pistol right-aligned: draw its (122, 21)-(279, 147)
-- bounds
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
