AddCSLuaFile()

-- Call of Duty: Modern Warfare 2's ACR (masada_mp), built from MW2's own assets (Saluki): viewmodel_magpul_masada_dust
-- on MW2's viewhands with the viewmodel_masadahb_open_* clips masada_mp plays, weapon_magpul_masada_dust in third
-- person, MW2's textures, sounds and HUD art (CoDTools/mwc_mw2_batch_20261009). Its iron sights are the "sight"
-- bodygroup on both models: the standing front sight and the rear sight with no optic, the folded front sight under
-- one, as masada_mp's variants hide them. MW2's own numbers throughout: damage and range, rate, magazine, spread,
-- kick, sway, zoom and the timers (animations.lua).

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
-- MW2's weapon_magpul_masada_dust, rooted at the player's right hand with the viewmodel idle's grip
SWEP.WorldModel = Model("models/weapons/mwc/w_acr.mdl")

-- no Trigger.PressedSound: mg_base plays it on every fresh pull, empty ones included
SWEP.Trigger = {
    Time = 0
}

-- weap_magpul_fire_plr, with its layer weap_mech_layer_h_plr (one of MW2's eight mechanism clicks a shot)
SWEP.Primary.Sound = Sound("mwc_acr.fire")
SWEP.Primary.TrailingSound = Sound("mwc_iw4.mech_layer_h")
-- suppressed: weap_magpulsilenced_fire_plr and weap_mech_layer_s_plr (mwc_ghosts_attachments' silencer)
SWEP.SuppressedSound = Sound("mwc_acr.fire_silenced")
SWEP.SuppressedTrailingSound = Sound("mwc_iw4.mech_layer_s")
-- the empty trigger's click: MW2's masada_mp, weap_dryfire_smg (mwc_dryfire)
SWEP.DryFire = {Game = "iw4", Kind = "smg"}
SWEP.Primary.Ammo = "ar2"
-- clipSize (startAmmo 90, maxAmmo 180)
SWEP.Primary.ClipSize = 30
SWEP.Primary.DefaultClip = SWEP.Primary.ClipSize * 4 -- the loaded magazine and 3 spares (mg_base LoadoutOwnReserve)
-- MW2's masada_mp maxAmmo: Scavenger Pro's reserve (mg_base Equip)
SWEP.Primary.MaxAmmo = 180
SWEP.Primary.Automatic = true
SWEP.Primary.BurstRounds = 1
SWEP.Primary.BurstDelay = 0
-- fireTime 0.076
SWEP.Primary.RPM = 78 / 0.1
SWEP.CanChamberRound = false
SWEP.CanDisableAimReload = false
SWEP.ReloadRechambers = false

-- For the M203: the engine takes GetMaxClip2() from Secondary.ClipSize when the weapon spawns, so it's set here rather
-- than by the attachment (at the default 0 the launcher could never reload). The Masterkey's own reload counts its
-- four shells itself. Without an underbarrel fitted the toggle is blocked anyway.
SWEP.Secondary.ClipSize = 1
SWEP.Secondary.DefaultClip = 0
SWEP.Secondary.Automatic = false

SWEP.Projectile = {
    Class = "mwc_bullet",
    Speed = 30000,
    Gravity = 8,
    Penetrate = true
}

SWEP.ParticleEffects = {
    MuzzleFlash = "mwb_muzzle_sr_0",
    MuzzleFlash_Suppressed = "mwb_suppressor_0",
    Ejection = "mwb_shell_eject",
    Overheating = "AC_muzzle_pistol_smoke_barrel"
}

-- Ghosts' assault rifle muzzle effects (mwc_ghostsfx)
SWEP.GhostsMuzzleFX = {Class = "ar", ViewAttachment = "muzzle", WorldAttachment = "muzzle"}

-- a single fire mode, so the fire mode task never runs and OnSet's return goes unused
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

-- IW's hip spread, MW2's masada_mp's (mwc_spread): degrees standing, crouched and prone, its recovery,
-- a shot's bloom (a share of the range) and movement growth. Bullets and the crosshair follow it; Cone below
-- is MW Base's own, kept for the base's bookkeeping.
SWEP.IWSpread = {Stand = {3, 7}, Ducked = {2.5, 6}, Prone = {2, 5},
    DecayRate = 4, FireAdd = 0.6, TurnAdd = 0, MoveAdd = 5, DuckedDecay = 1.05, ProneDecay = 1.1,
    Ads = 0}
-- MW2's masada_mp's adsMoveSpeedScale: aiming, IW's 0.4 walk takes this in place of the hip scale
-- (mwc_weapon_movespeed)
SWEP.AdsMoveSpeedMultiplier = 1
SWEP.Cone = {Hip = 0.6, Ads = 0, Increase = 0.012, AdsMultiplier = 0, Max = 1.4, DecaySpeed = 0.8}

-- masada_mp's kick (mwc_recoil). Its aimed reduced kick is off (adsGunKickReducedKickBullets 0).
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
    -- MW Base's camera shake
    Shake = 0.5, AdsShakeMultiplier = 0.5
}

SWEP.Bullet = {
    -- 30 out to 1800", falling to 20 by 2300". MW2's hit table is GhostsRelativeLocationDamage (below).
    Damage = {30, 20},
    DropOffStartRange = 1800 * 0.0254,
    EffectiveRange = (2300 - 1800) * 0.0254,
    Range = 200,
    Tracer = true,
    NumBullets = 1,
    PhysicsMultiplier = 1,
    HeadshotMultiplier = 1.4 / 2,
    -- penetrateType medium
    Penetration = {
        DamageMultiplier = 1,
        MaxCount = 2,
        Thickness = 16
    }
}

-- MW2's hit-location multipliers (masada_mp: locHead, locTorsoUpper, locTorsoLower, the arms' and legs'; its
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

-- MW2's tracers (mwc_iw_tracers): masada_mp's tracerType, masada_fmj_mp's with FMJ
SWEP.IWTracer = "iw4/assaultrifle"
SWEP.IWTracerFMJ = "iw4/fmj_tracer"

SWEP.Zoom = {
    CanHoldBreath = false,
    IdleSway = 1,
    -- adsZoomFov 50
    FovMultiplier = 50 / 65,
    ViewModelFovMultiplier = 1,
    BreathingMultiplier = 1,
    MovementMultiplier = 1,
    -- adsZoomInFrac and adsZoomOutFrac (GetZoomDelta)
    AdsZoomInFrac = 0.5,
    AdsZoomOutFrac = 0.4,
    -- adsViewBobMult (mwc_bob)
    AdsViewBobMult = 0.2,
    Blur = {EyeFocusDistance = 10}
}

SWEP.WorldModelOffsets = {
    Bone = "ValveBiped.Bip01_R_Hand",
    Angles = Angle(0, 0, 0),
    Pos = Vector(0, 0, 0)
}

SWEP.ViewModelOffsets = {
    -- the last tag_ads of viewmodel_masadahb_open_ads_up, at Source scale (through the iron sights; IRON_AIM_PITCH
    -- below)
    Aim = {
        Angles = Angle(0, 0, 0),
        Pos = Vector(-3.371, -3.8152, 0.1934)
    },
    Idle = {
        Angles = Angle(0, 0, 0),
        Pos = Vector(0, 0, 0)
    }
}

-- MW2's iron sight raise ends pitched 0.2063 degrees nose down, which puts the front post's tip in the rear aperture's
-- centre (the optics' raises end level)
local IRON_AIM_PITCH = 0.2063

-- The sights, in tag_red_dot's frame (x right, y forward, z up). The red dots bonemerge onto the ACR's own tag_red_dot
-- (MW2's dot was cut from this gun), so their entries only set the eye: 6 units behind the reticle, the pack's red dot
-- rule (MW2's own reflex raise puts it 8.75 behind). The CQ-T sits where MW2 puts its ACOG (tag_acog_2), seated on the
-- rail crown 0.1861 above tag_red_dot by its base's underside (0.341 below its origin), the eye 4 behind its reticle as
-- on the MK14. The world model's tag_red_dot is 0.295 further back and 0.0314 higher on the gun than the viewmodel's.
-- MW2's thermal bonemerges onto the ACR's own tag_thermal_scope, the eye 4 behind its display as for the pack's scopes.
-- MW2's ACOG and holographic sight bonemerge onto its tag_acog_2 and tag_eotech, the eye where MW2's own raises end
-- (the ends of viewmodel_masada_ads_acog_up / _eotech_up less the irons' raise, ads_motion.lua).
SWEP.UniversalSightMounts = {
    att_iw4_reddot = {AimPos = Vector(0.00086, -0.9462, 0.15218)},
    att_iw5_reddot = {AimPos = Vector(0.00076, -3.11124, 0.15218)},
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
    }
}

SWEP.Shell = "mwc_shelleject_556"
-- spent shells: masada_mp's view/worldShellEjectEffect (MW2's effects, mwc_ghostsfx; SWEP.Shell is
-- the fallback without them)
SWEP.ShellEject = {View = "iw4:shellejects/rifle_view", World = "iw4:shellejects/rifle"}
-- The case leaves the ejection port above the magazine (the right one of the receiver's two slots, x 4.7 to 8.1 and
-- z 1.4 to 1.8 on j_gun), just inside its face; MW2's tag_brass sits under the rear sight (USER 2026-10-12)
SWEP.EjectPoints = {eject = Vector(6.4, -0.65, 1.6)}

-- MW2's models have no locomotion pose parameters and the idle is one held frame, so the gun gets the procedural bob,
-- idle sway and look sway (mg_base's own breathing sway is ADS only)
SWEP.ProceduralMoveBob = true
SWEP.ProceduralIdleSway = true
SWEP.IdleSwayScale = 1
-- IW's stance and move weapon position (mwc_iwmotion): MW2's masada_mp WeaponDef, offsets (forward, left,
-- up) and (pitch, yaw, roll)
SWEP.IWMotion = {
    StandMove = {0, 0, -0.5}, StandRot = {0, 0, 0},
    StrafeMove = {0, 0.5, 0}, StrafeRot = {0, 0, 5},
    DuckedOfs = {0, 0.8, 0}, DuckedMove = {-0.5, 0, 0}, DuckedRot = {0, 0, 0},
    ProneOfs = {-2, 1.5, 0}, ProneMove = {-160, 3, -120}, ProneRot = {0, 300, -300},
    PosMoveRate = 6, PosProneMoveRate = 25, PosRotRate = 6, PosProneRotRate = 30,
    StandMoveMinSpeed = 0, DuckedMoveMinSpeed = 0, ProneMoveMinSpeed = 0,
    AdsAimPitch = 0
}
-- MW2's masada_mp idle (mwc_breath): the hip and aimed amounts (0.01 degrees) and speeds, and the crouched and
-- prone factors; MW2's rules
SWEP.IWIdle = {
    Hip = {Amount = 15, Speed = 5}, Ads = {Amount = 2, Speed = 0.8},
    CrouchFactor = 1, ProneFactor = 0.4, MW2 = true
}
-- look sway: masada_mp's sway block (MW2); its aimed cap is 0, so none at full ADS
SWEP.IWSway = {
    Hip = {MaxAngle = 20, LerpSpeed = 4, PitchScale = -1, YawScale = -1, HorizScale = 0.3, VertScale = 0.1},
    Ads = {MaxAngle = 0, LerpSpeed = 6, PitchScale = 0.1, YawScale = 0.1, HorizScale = 0.14, VertScale = 0.25}
}

-- the sprint loop is a real sequence, which mg_base's classic sprint driver replays
SWEP.ClassicSprintLoop = true
-- classic CoD has no tactical stance
SWEP.DisableTacStance = true

local function BaseClass()
    return weapons.GetStored("mwc_base")
end

-- MW2's choices mg_base doesn't make itself (it translates more than once, so each answer translates to itself):
-- aimed shots play ADS_fire, and an empty gun raises on emptyRaiseTime ahead of the first and quick raises
-- (PM_Weapon_FinishWeaponChange 0x475140) and drops on emptyDropTime unless it's a quick drop (PM_BeginWeaponChange
-- 0x474D40). With the launcher or the Masterkey up, the quick raise and drop (an offhand throw's) are that weapon's own
-- and keep it up (mg_base drops underbarrel mode for any clip its table doesn't map), and an empty launcher raises and
-- drops on gl_masada_mp's empty timers.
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

-- the Masterkey's reload interrupt, predicted (att_iw4_masterkey's reload task)
function SWEP:SetupDataTables()
    BaseClass().SetupDataTables(self)
    self:CustomNetworkVar("Bool", "UnderbarrelInterrupt")
end

-- The sight slot: the irons stand with no optic and fold under one, and the irons' aim keeps MW2's pitch (the stats
-- are rebuilt from the class each time, so it never stacks).
function SWEP:PostAttachment(attachment)
    if attachment.Slot ~= 1 then return end
    self:DoBodygroup("sight", attachment.Reticle and 1 or 0)
    if not attachment.Reticle then
        self.ViewModelOffsets.Aim.Angles = Angle(IRON_AIM_PITCH, 0, 0)
    end
end

-- the shared Ghosts attachments; each fit stays explicit per gun
require("mwc_ghosts_attachments")
mwc_ghosts_attachments.ConfigureWeapon(SWEP, "iw4", "ar", {
    Optics = true,
    -- the rail crown in tag_red_dot's frame; the optics fold the front sight like the CQ-T
    OpticRail = {Height = 0.1861, Forward = 0, Bodygroups = {default = {sight = 1}}},
    -- the fire mods: burst and semi-automatic (USER: no rapid fire; it's automatic already)
    Families = {silencer = true, barrelrange = true, flashsuppress = true, xmags = true, fmj = true,
        firetypeburst = true, firetypesingle = true},
    -- MW2's tag_silencer, on the barrel's centre line at the flash hider's base; MW2's own silencer bonemerges onto it
    Mounts = {muzzle = {Bone = "tag_silencer", Position = Vector(), Angles = Angle()},
        att_iw4_silencer = {Bonemerge = true}}
})

if SERVER then return end

-- MW2's weapon_masada (weapon select: weapon_masada_iron) and hud_icon_masada (kill feed)
local icon = Material("mwc/icons/mw2_acr/weapon")
SWEP.WepSelectIcon = surface.GetTextureID("mwc/icons/mw2_acr/weapon")
killicon.Add("mg_acr", "mwc/icons/mw2_acr/kill", Color(255, 80, 0, 255))

-- the 300x152 art sits unscaled at the texture's top left: draw its (1, 3)-(296, 152) bounds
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
