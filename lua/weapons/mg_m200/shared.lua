AddCSLuaFile()

-- Call of Duty: Modern Warfare 2's M200 Intervention (cheytac_mp), built from MW2's own assets (Saluki):
-- viewmodel_cheytac on MW2's viewhands with its viewmodel_cheytac_* clips, weapon_cheytac in third person, MW2's
-- textures, sounds and HUD art (CoDTools/mwc_mw2_batch_20261009). It's a bolt-action: mg_base's Rechamber animation
-- works the bolt after every shot. Its scope (att_iw4_m200_scope) and laser unit (att_mwc_m200_laser) are MW2's own
-- meshes as attachment models; the scope bonemerges onto tag_cheytac_scope.
-- MW2's own numbers here: the kick, the zoom and the timers (animations.lua). The magazine, damage and cone are the
-- pack's sniper profile (MW2's cheytac_mp: 5 rounds, 70 damage flat out to 4000 units).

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
-- MW2's weapon_cheytac, rooted at the player's right hand with the viewmodel idle's grip
SWEP.WorldModel = Model("models/weapons/mwc/w_m200.mdl")

-- no Trigger.PressedSound: mg_base plays it on every fresh pull, empty ones included
SWEP.Trigger = {
    Time = 0
}

SWEP.HoldType = "BoltAction"

-- weap_cheytac_fire_plr
SWEP.Primary.Sound = Sound("mwc_m200.fire")
-- suppressed: cheytac_silencer_mp's weap_snipersilenced_fire_plr and its layer weap_mech_layer_s_plr (MW2's silencer)
SWEP.SuppressedSound = Sound("mwc_m200.fire_silenced")
SWEP.SuppressedTrailingSound = Sound("mwc_iw4.mech_layer_s")
-- the empty trigger's click: MW2's cheytac_mp, weap_dryfire_rifle (mwc_dryfire)
SWEP.DryFire = {Game = "iw4", Kind = "rifle"}
SWEP.Primary.Ammo = "SniperPenetratedRound"
SWEP.Primary.ClipSize = 7
SWEP.Primary.DefaultClip = SWEP.Primary.ClipSize * 4 -- the loaded magazine and 3 spares (mg_base LoadoutOwnReserve)
-- MW2's cheytac_mp maxAmmo: Scavenger Pro's reserve (mg_base Equip)
SWEP.Primary.MaxAmmo = 40
SWEP.Primary.Automatic = false
SWEP.Primary.BurstRounds = 1
SWEP.Primary.BurstDelay = 0
-- the raw delay only: the bolt (Rechamber) sets the real fire rate
SWEP.Primary.RPM = 1050
SWEP.CanChamberRound = false
SWEP.CanDisableAimReload = false
-- every reload works the bolt, so the rifle is always chambered after one
SWEP.ReloadRechambers = true

-- The other games' sights, by attachment class (none for the CheyTac scope, which bonemerges). Position is in the
-- bone's frame: x right, y forward, z up. Each AimPos keeps the eye where the previous viewmodel (MW2's rig at the same
-- scale) put it, against this one's aim (the end of viewmodel_cheytac_ads_up).
SWEP.UniversalSightMounts = {
    att_ghosts_cqt = {
        Bone = "tag_cheytac_scope",
        Position = Vector(-0.207574, 0, -1.42),
        Angles = Angle(0, 0, 0),
        Bodygroups = {},
        AimPos = Vector(0.01512, -0.70625, 0.23517),
        -- MW2's world model is 0.88 the viewmodel's size about the scope tag
        WorldPosition = Vector(-0.207574, 0, -1.25)
    },

    -- MW2's red dot clamps to the rail 1.85 under the scope tag; ReticleLocal is its tag_reticle_red_dot on
    -- tag_cheytac_scope, the eye 6 behind it (the pack's MW2 red dot rule)
    att_iw4_reddot = {
        Bone = "tag_cheytac_scope",
        Position = Vector(0, 0, -1.85),
        Angles = Angle(0, 0, 0),
        Bodygroups = {},
        AimPos = Vector(0.0112, -4.179, 0.7306),
        ReticleLocal = Vector(1.3433, 0, -0.7743)
    },

    -- MW3's red dot: it clamps to the rail where the MW2 dot does. ReticleLocal is its tag_reticle_attach on
    -- tag_cheytac_scope, the eye 6 behind it, as for the MW2 dot.
    att_iw5_reddot = {
        Bone = "tag_cheytac_scope",
        Position = Vector(0, -0.1886, -1.8077),
        Angles = Angle(0, 0, 0),
        Bodygroups = {},
        AimPos = Vector(0.015, -3.7856, 0.6883),
        ReticleLocal = Vector(0.9499, -0.0001, -0.732)
    },

    -- MW3's MK14 scope: placed as on the MK14 relative to the MW3 red dot, raised so the rings clear the rail, its feet
    -- 0.21 below the rail crown as on the MK14's own rail. AimPos keeps the eyepiece 4 units ahead of the eye, like the
    -- CheyTac scope.
    att_iw5_mk14_scope = {
        Bone = "tag_cheytac_scope",
        Position = Vector(0, 1.38272, -0.23745),
        Angles = Angle(0, 0, 0),
        Bodygroups = {},
        AimPos = Vector(0.0151, -0.0033, 0.3348)
    },

    -- MW2's ACOG where MW2's CheyTac carries it: its tag_acog_2 (which c_m200 and w_m200 drop) on tag_cheytac_scope, in
    -- viewmodel_cheytac and in weapon_cheytac; the eye where viewmodel_cheytac_acog_ads_up ends
    att_iw4_acog = {
        Bone = "tag_cheytac_scope",
        Position = Vector(0, -1.35013, -1.84191),
        Angles = Angle(0, 0, 0),
        Bodygroups = {},
        AimPos = Vector(0.0105, 2.4036, 0.5205),
        WorldPosition = Vector(0, -2.7435, -2.24582)
    },

    -- Other MW2 sniper scopes seated relative to the M200's tag_acog_2 rail position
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
        Position = Vector(0, -1.36553, -0.02031),
        Angles = Angle(0, 0, 0),
        Bodygroups = {},
        AimPos = Vector(0.0112, 2.55901, -0.02282),
        WorldPosition = Vector(0, -2.99705, -0.64281)
    }
}

SWEP.Projectile = {
    Class = "mwc_bullet",
    Speed = 30000,
    Gravity = 8,
    Penetrate = true
}

SWEP.ParticleEffects = {
    MuzzleFlash = "mwb_muzzle_sr_0",
    MuzzleFlash_Suppressed = "mwb_suppressor_0",
    Ejection = "mwb_shell_eject"
}

-- Ghosts' sniper muzzle effects (mwc_ghostsfx)
SWEP.GhostsMuzzleFX = {Class = "snp", ViewAttachment = "muzzle", WorldAttachment = "muzzle"}

-- a single fire mode, so the fire mode task never runs and OnSet's return goes unused
SWEP.Firemodes = {
    {
        Name = "Bolt-Action",
        OnSet = function(self)
            self.Primary.Automatic = false
            return "Idle"
        end
    }
}

-- IW's hip spread, MW2's cheytac_mp's (mwc_spread): degrees standing, crouched and prone, its recovery,
-- a shot's bloom (a share of the range) and movement growth. Bullets and the crosshair follow it; Cone below
-- is MW Base's own, kept for the base's bookkeeping.
SWEP.IWSpread = {Stand = {10, 15}, Ducked = {9.5, 14}, Prone = {9, 13},
    DecayRate = 5, FireAdd = 1, TurnAdd = 0, MoveAdd = 5, DuckedDecay = 1, ProneDecay = 1,
    Ads = 0}
-- MW2's cheytac_mp's adsMoveSpeedScale: aiming, IW's 0.4 walk takes this in place of the hip scale
-- (mwc_weapon_movespeed)
SWEP.AdsMoveSpeedMultiplier = 1
SWEP.Cone = {
    Hip = 4.0,
    Ads = 0.0,
    Increase = 0.8,
    AdsMultiplier = 0.0,
    Max = 8,
    -- full ADS accuracy at 85% of the raise, just before the lens opens at 0.9, so a quickscope is true the moment
    -- the scope shows
    AdsTightenPoint = 0.85,
    -- and the cone closes within the raise (the stock 5/s would take 1.2 s from the hip)
    DecaySpeed = 30
}

-- cheytac_mp's kick (mwc_recoil). The hip kick always throws the view right.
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
    -- MW Base's camera shake
    Shake = 2.5, AdsShakeMultiplier = 0.8
}

SWEP.Bullet = {
    -- cheytac_mp: 70 out to 4000", falling to 70 by 5000". MW2's hit table is GhostsRelativeLocationDamage (below).
    Damage = {70, 70},
    DropOffStartRange = 4000 * 0.0254,
    EffectiveRange = (5000 - 4000) * 0.0254,
    Range = 200,
    Tracer = true,
    NumBullets = 1,
    PhysicsMultiplier = 1,
    HeadshotMultiplier = 1.5 / 2,
    -- penetrateType large
    Penetration = {
        DamageMultiplier = 1,
        MaxCount = 2,
        Thickness = 20
    }
}

-- MW2's hit-location multipliers (cheytac_mp: locHead, locTorsoUpper, locTorsoLower, the arms' and legs'; its
-- helmet matches the head, its neck the upper torso). mwc_ghosts_attachments makes this the bullet's
-- GhostsLocationDamage, which takes the place of mg_base's own multipliers (HeadshotMultiplier included)
SWEP.GhostsRelativeLocationDamage = {
    [HITGROUP_GENERIC] = 1, [HITGROUP_HEAD] = 1.5,
    [HITGROUP_CHEST] = 1.5, [HITGROUP_STOMACH] = 1.1,
    [HITGROUP_LEFTARM] = 1, [HITGROUP_RIGHTARM] = 1,
    [HITGROUP_LEFTLEG] = 1, [HITGROUP_RIGHTLEG] = 1
}

-- MW2's tracers (mwc_iw_tracers): cheytac_mp's tracerType, cheytac_fmj_mp's with FMJ
SWEP.IWTracer = "iw4/sniper"
SWEP.IWTracerFMJ = "iw4/sniper_fmj_tracer"

SWEP.Zoom = {
    CanHoldBreath = true,
    IdleSway = 1,
    -- the scope sets the real zoom in its Stats; this is only the base value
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
    -- the last tag_ads of viewmodel_cheytac_ads_up, at Source scale (MW2's eye at the CheyTac scope)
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
-- spent shells: cheytac_mp's view/worldShellEjectEffect (MW2's effects, mwc_ghostsfx; SWEP.Shell is
-- the fallback without them)
SWEP.ShellEject = {View = "iw4:shellejects/rifle_view", World = "iw4:shellejects/rifle"}

-- MW2's models have no locomotion pose parameters, like the MK14's
SWEP.ProceduralMoveBob = true
SWEP.ProceduralIdleSway = true
SWEP.IdleSwayScale = 1
-- IW's stance and move weapon position (mwc_iwmotion): MW2's cheytac_mp WeaponDef, offsets (forward, left,
-- up) and (pitch, yaw, roll)
SWEP.IWMotion = {
    StandMove = {0, 0, -0.5}, StandRot = {0, 0, 0},
    StrafeMove = {0, 0.5, 0}, StrafeRot = {0, 0, 5},
    DuckedOfs = {0, 0.8, 0}, DuckedMove = {-0.5, 0, 0}, DuckedRot = {0, 0, 0},
    ProneOfs = {-2, 1.5, 0.8}, ProneMove = {-55, 3, -250}, ProneRot = {0, 220, -200},
    PosMoveRate = 6, PosProneMoveRate = 25, PosRotRate = 6, PosProneRotRate = 30,
    StandMoveMinSpeed = 0, DuckedMoveMinSpeed = 0, ProneMoveMinSpeed = 0,
    AdsAimPitch = 0
}
-- MW2's cheytac_mp idle (mwc_breath): the hip and aimed amounts (0.01 degrees) and speeds, and the crouched and
-- prone factors; MW2's rules
SWEP.IWIdle = {
    Hip = {Amount = 15, Speed = 5}, Ads = {Amount = 60, Speed = 1.5},
    CrouchFactor = 1, ProneFactor = 1, MW2 = true
}
-- look sway: cheytac_mp's sway block (MW2)
SWEP.IWSway = {
    Hip = {MaxAngle = 20, LerpSpeed = 4, PitchScale = -1, YawScale = -1, HorizScale = 0.3, VertScale = 0.1},
    Ads = {MaxAngle = 2, LerpSpeed = 6, PitchScale = 0, YawScale = 0, HorizScale = 0, VertScale = 0}
}

-- the sprint loop is a real sequence, which mg_base's classic sprint driver replays
SWEP.ClassicSprintLoop = true
-- classic CoD has no tactical stance
SWEP.DisableTacStance = true

local function BaseClass()
    return weapons.GetStored("mwc_base")
end

-- Aimed, MW2 plays the shot and the bolt from its ADS clips. An empty gun raises with the plain pullout on
-- emptyRaiseTime ahead of the first and quick raises (PM_Weapon_FinishWeaponChange 0x475140: the quick raise's 0.25 s
-- doesn't apply), and drops with the plain putaway, on emptyDropTime (0.699 s, not dropTime's 1.2) or a quick drop's
-- quickDropTime (PM_BeginWeaponChange 0x474D40). The base translates more than once, so this has to give the same
-- answer for its own output.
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

-- the shared Ghosts attachments; each fit stays explicit per gun
require("mwc_ghosts_attachments")
mwc_ghosts_attachments.ConfigureWeapon(SWEP, "iw4", "sniper", {
    Optics = true,
    OpticRail = {Height = -1.68, Forward = 0},
    Families = {barrelbored = true, silencer = true, barrelrange = true, flashsuppress = true, xmags = true, fmj = true},
    -- MW2's own silencer bonemerges onto MW2's tag_silencer, behind the muzzle brake it covers
    Mounts = {muzzle = {Bone = "tag_flash", Position = Vector(), Angles = Angle()},
        att_iw4_silencer = {Bonemerge = true}}
})

if SERVER then return end

-- MW2's weapon_cheytac_scope (weapon select) and hud_cheytac (kill feed)
local icon = Material("mwc/icons/mw2_m200/weapon")
SWEP.WepSelectIcon = surface.GetTextureID("mwc/icons/mw2_m200/weapon")
killicon.Add("mg_m200", "mwc/icons/mw2_m200/kill", Color(255, 80, 0, 255))

-- the 300x152 art sits unscaled at the texture's top left: draw its (0, 13)-(293, 135) bounds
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
