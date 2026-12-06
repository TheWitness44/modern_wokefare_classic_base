AddCSLuaFile()

include("animations.lua")
include("ads_motion.lua")
include("customization.lua")
AddCSLuaFile("mwc_iw4/gun.lua")
include("mwc_iw4/gun.lua")
AddCSLuaFile("mwc_iw4/launcher.lua")
include("mwc_iw4/launcher.lua")
require("mwc_iw7_melee")

SWEP.Base = "mwc_base"

SWEP.PrintName = "AT4 HEAT"
SWEP.Category = "Classic CoD"
SWEP.SubCategory = "Launchers"
SWEP.Slot = 4
SWEP.Spawnable = true
SWEP.AdminSpawnable = true
SWEP.UseHands = true
SWEP.HoldType = "RPG"
SWEP.IW4AnimType = "rocketlauncher"
SWEP.IW4WeaponClass = "rocketlauncher"

SWEP.VModel = Model("models/weapons/mwc/c_at4.mdl")
SWEP.WorldModel = Model("models/weapons/mwc/w_at4.mdl")

SWEP.Trigger = {
    Time = 0
}

SWEP.Primary.Sound = Sound("mwc_iw4s.weap_at4_fire_plr")
SWEP.Primary.TrailingSound = Sound("mwc_iw4s.weap_rpg_fire_plr_layer")
SWEP.DryFire = {Game = "iw4", Kind = "smg", Player = false}
SWEP.Primary.Ammo = "RPG_Round"
SWEP.Primary.ClipSize = 1
SWEP.Primary.DefaultClip = 1
SWEP.Primary.MaxAmmo = 1
SWEP.Primary.Automatic = true
SWEP.Primary.BurstRounds = 1
SWEP.Primary.BurstDelay = 0
SWEP.Primary.RPM = 60 / 1.059
SWEP.CanChamberRound = false
SWEP.CanDisableAimReload = false
SWEP.ReloadRechambers = false
SWEP.MoveSpeedMultiplier = 1
SWEP.AdsMoveSpeedMultiplier = 1
SWEP.SprintDurationScale = 1

SWEP.Projectile = {Class = "mg_iw4_heat_missile"}
SWEP.IW4Missile = {
    Model = Model("models/weapons/mwc/projectile_at4.mdl"),
    Speed = 2500,
    Lifetime = 7,
    Guidance = "none",
    MaxSteeringAccel = 0,
    IgnitionDelay = 0,
    DestabilizationRateTime = 0,
    DestabilizationCurvatureMax = 0,
    DestabilizeDistance = 0,
    ImpactDamage = 1200,
    HeadshotMultiplier = 2,
    InnerDamage = 135,
    OuterDamage = 25,
    Radius = 180,
    ActivateDist = 0,
    LoopSound = "weap_rpg_loop",
    IgnitionSound = nil,
    ExplosionSound = nil,
    DudSound = nil,
    TrailEffect = "smoke/smoke_geotrail_rpg",
    IgnitionEffect = nil,
    ExplosionEffect = nil,
    DudEffect = nil
}

SWEP.ParticleEffects = {
    MuzzleFlash = "",
    MuzzleFlash_Suppressed = "mwb_suppressor_0",
    Ejection = "mwb_shell_eject"
}

SWEP.IW4FlashEffect = {View = "muzzleflashes/at4_flash", World = "muzzleflashes/at4_flash"}

local AT4_VMODEL = Model("models/weapons/mwc/c_at4.mdl")
local AT4_WMODEL = Model("models/weapons/mwc/w_at4.mdl")
local FISTS_VMODEL = Model("models/weapons/mwc/c_iw7_fists.mdl")

local FISTS_MELEE = {
    Damage = 50,
    DamageType = DMG_CLUB,
    Decal = nil,
    Range = {Stand = 54, Crouch = 54, Prone = 54},
    ChargeRange = {Stand = 128, Crouch = 54},
    ChargeHeight = 36,
    Width = 65,
    Height = 10,
    Region = {Width = 520, Height = 240},
    ViewLerp = 10,
    MaxYaw = 0,
    MaxPitch = 0,
    Interruptible = false,
    Primary = {
        Time = 0.6,
        ChargeTime = 0.6,
        Delay = 0,
        Variants = {
            {Swipe = "Fists_Melee_P1_Swipe", Hit = "Fists_Melee_P1_Hit", Fatal = "Fists_Melee_P1_Fatal", Miss = "Fists_Melee_P1_Miss"}
        }
    },
    Alt = {
        Time = 0.6,
        ChargeTime = 0.6,
        Delay = 0,
        Variants = {
            {Swipe = "Fists_Melee_A1_Swipe", Hit = "Fists_Melee_A1_Hit", Fatal = "Fists_Melee_A1_Fatal", Miss = "Fists_Melee_A1_Miss"}
        }
    },
    Sounds = {
        Swing = "mwc_at4_fists.fists_swing",
        Hit = "mwc_at4_fists.fists_hit",
        Env = "mwc_at4_fists.fists_env"
    }
}

mwc_iw7_melee.AddSounds("mwc_at4_fists.", "mwc/fists/", {
    fists_swing = 6,
    fists_hit = 3,
    fists_env = 1
})

local MODE_AT4, MODE_FISTS = 1, 2

local function syncViewModel(self, mdl, anim)
    self.VModel = mdl
    if not self.GetViewModel then return end
    local vm = self:GetViewModel()
    if IsValid(vm) and vm:GetModel() ~= mdl then
        vm:SetModel(mdl)
        if CLIENT then
            vm:InvalidateBoneCache()
            if anim and vm.PlayAnimation ~= nil then
                vm:PlayAnimation(anim, true)
            end
        end
    end
end

SWEP.Firemodes = {
    [MODE_AT4] = {
        Name = "Disposable",
        OnSet = function(self)
            self.Primary.Automatic = true
            self.IW7Melee = nil
            self.QuickKnife = nil
            self.WorldModel = AT4_WMODEL
            syncViewModel(self, AT4_VMODEL, "Draw")
            return "Draw"
        end
    },
    [MODE_FISTS] = {
        Name = "Fists",
        OnSet = function(self)
            self.Primary.Automatic = false
            self.IW7Melee = FISTS_MELEE
            self.QuickKnife = false
            self.HipViewModelFOV = 85.44
            self.AimViewModelFOV = 64
            self.ViewModelOffsets = {
                Aim = {Angles = Angle(0, 0, 0), Pos = Vector(0, -5.79, 0)},
                Idle = {Angles = Angle(0, 0, 0), Pos = Vector(0, -5.79, 0)}
            }
            syncViewModel(self, FISTS_VMODEL, "Fists_Draw")
            return "Fists_Draw"
        end
    }
}

SWEP.IWSpread = {Stand = {5, 6}, Ducked = {3.5, 6}, Prone = {2, 6},
    DecayRate = 2.5, FireAdd = 0.4, TurnAdd = 0, MoveAdd = 2.3, DuckedDecay = 1.375, ProneDecay = 1.6,
    Ads = 1.7}
SWEP.Cone = {Hip = 0.6, Ads = 0, Increase = 0.012, AdsMultiplier = 0, Max = 1.4, DecaySpeed = 0.8}

SWEP.Recoil = {
    ViewKick = {
        Hip = {Pitch = {100, 150}, Yaw = {-50, -80}, CenterSpeed = 1500},
        Ads = {Pitch = {20, 95}, Yaw = {-10, 30}, CenterSpeed = 2500}
    },
    GunKick = {
        Hip = {Pitch = {-5, -3}, Yaw = {-15, 15}, Accel = 250, SpeedMax = 500, SpeedDecay = 15, StaticDecay = 1},
        Ads = {Pitch = {-30, -20}, Yaw = {-17, 17}, Accel = 250, SpeedMax = 1000, SpeedDecay = 10, StaticDecay = 1},
        MaxPitch = 30,
        MaxYaw = 30
    },
    Shake = 0.5, AdsShakeMultiplier = 0.5
}

SWEP.Bullet = {
    Damage = {1000, 0},
    DropOffStartRange = 999999 * 0.0254,
    EffectiveRange = (999999 - 999999) * 0.0254,
    Range = 200,
    Tracer = false,
    NumBullets = 1,
    PhysicsMultiplier = 1,
    HeadshotMultiplier = 2 / 2,
    Penetration = {
        DamageMultiplier = 1,
        MaxCount = 2,
        Thickness = 0
    }
}

SWEP.Zoom = {
    CanHoldBreath = false,
    IdleSway = 1,
    FovMultiplier = 55 / 65,
    ViewModelFovMultiplier = 1,
    BreathingMultiplier = 1,
    MovementMultiplier = 1,
    AdsZoomInFrac = 0.5,
    AdsZoomOutFrac = 0.1,
    AdsViewBobMult = 0,
    Blur = {EyeFocusDistance = 10}
}

SWEP.WorldModelOffsets = {
    Bone = "ValveBiped.Bip01_R_Hand",
    Angles = Angle(0, 0, 0),
    Pos = Vector(0, 0, 0)
}

SWEP.ViewModelOffsets = {
    Aim = {
        Angles = Angle(-11.3372, -12.275, 8.7319),
        Pos = Vector(-0.7061, -8.8594, 0.7986)
    },
    Idle = {
        Angles = Angle(0, 0, 0),
        Pos = Vector(0, 0, 0)
    }
}

SWEP.ProceduralMoveBob = true
SWEP.ProceduralIdleSway = true
SWEP.IdleSwayScale = 1
SWEP.IWMotion = {
    StandMove = {0, 0, -0.5}, StandRot = {0, 0, 0},
    StrafeMove = {0, 0, 0}, StrafeRot = {0, 0, 0},
    DuckedOfs = {0, 0.8, 0}, DuckedMove = {-0.5, 0, 0}, DuckedRot = {0, 0, 0},
    ProneOfs = {-2, 1.5, 0.8}, ProneMove = {-160, 3, -100}, ProneRot = {0, 300, -300},
    PosMoveRate = 6, PosProneMoveRate = 25, PosRotRate = 6, PosProneRotRate = 30,
    StandMoveMinSpeed = 0, DuckedMoveMinSpeed = 0, ProneMoveMinSpeed = 0,
    AdsAimPitch = 0
}
SWEP.IWIdle = {
    Hip = {Amount = 15, Speed = 5}, Ads = {Amount = 25, Speed = 1},
    CrouchFactor = 0.5, ProneFactor = 0.15, MW2 = true
}
SWEP.IWSway = {
    Hip = {MaxAngle = 30, LerpSpeed = 6, PitchScale = 0.1, YawScale = 0.1, HorizScale = 0.1, VertScale = 0.1},
    Ads = {MaxAngle = 30, LerpSpeed = 6, PitchScale = 0.1, YawScale = 0.1, HorizScale = 0.1, VertScale = 0.1}
}

SWEP.ClassicSprintLoop = true
SWEP.DisableTacStance = true

require("mwc_ghosts_attachments")
mwc_ghosts_attachments.ConfigureWeapon(SWEP, "iw4", "launcher", {
})

local function BaseClass()
    return weapons.GetStored("mwc_base")
end

local HOLDTYPE_FISTS = {
    Idle = {Crouching = "fist", Standing = "fist"},
    Aim = {Crouching = "fist", Standing = "fist"},
    Down = {Crouching = "fist", Standing = "normal"},
    Attack = ACT_HL2MP_GESTURE_RANGE_ATTACK_FIST,
    Reload = ACT_HL2MP_GESTURE_RANGE_ATTACK_FIST,
    Draw = ACT_HL2MP_GESTURE_RANGE_ATTACK_FIST,
    Deploy = ACT_GMOD_GESTURE_ITEM_PLACE,
    Melee = ACT_HL2MP_GESTURE_RANGE_ATTACK_FIST
}

local FISTS_ANIMS = {
    Idle = true, Inspect = true, Equip = true, Draw = true, Draw_Quick = true, Draw_Empty = true,
    Holster = true, Holster_Quick = true, Holster_Empty = true, Holster_Quick_Empty = true,
    Sprint_In = true, Sprint_Loop = true, Sprint_Out = true,
    Super_Sprint_In = true, Super_Sprint_Loop = true, Super_Sprint_Out = true
}

function SWEP:IsFists()
    local tbl = self:GetTable()
    local fn = tbl and rawget(tbl, "GetFiremode")
    return fn ~= nil and fn(self) == MODE_FISTS
end

function SWEP:GetCurrentHoldType()
    if self:IsFists() then
        self.HoldTypes.IW7Fists = self.HoldTypes.IW7Fists or HOLDTYPE_FISTS
        return "IW7Fists"
    end
    return "RPG"
end

local baseSetupDataTables = SWEP.SetupDataTables
function SWEP:SetupDataTables()
    if baseSetupDataTables then baseSetupDataTables(self) end
    mwc_iw7_melee.SetupDataTables(self)
end

function SWEP:BuildCustomizedGun()
    self.IW7Melee = nil
    BaseClass().BuildCustomizedGun(self)
end

function SWEP:CanChangeFiremode()
    return false
end

function SWEP:TrySetTask(name, ...)
    if name == "Firemode" then return end
    if self:IsFists() and (name == "PrimaryFire" or name == "Reload" or name == "Customize") then return end
    return BaseClass().TrySetTask(self, name, ...)
end

local baseCanAim = SWEP.CanAim
function SWEP:CanAim()
    if self:IsFists() then return false end
    if baseCanAim then return baseCanAim(self) end
    return BaseClass().CanAim(self)
end

function SWEP:CanCustomize()
    if self:IsFists() then return false end
    return BaseClass().CanCustomize(self)
end

local baseGetTranslatedAnimIndex = SWEP.GetTranslatedAnimIndex
function SWEP:GetTranslatedAnimIndex(index)
    if self:IsFists() then
        index = BaseClass().GetTranslatedAnimIndex(self, index)
        if FISTS_ANIMS[index] then return "Fists_" .. index end
        return index
    end
    if baseGetTranslatedAnimIndex then return baseGetTranslatedAnimIndex(self, index) end
    return BaseClass().GetTranslatedAnimIndex(self, index)
end

local baseGetIdleAnimation = SWEP.GetIdleAnimation
function SWEP:GetIdleAnimation()
    if self:IsFists() then
        if self:HasFlag("Sprinting") then
            return self:HasFlag("SuperSprint") and "Super_Sprint_Loop" or "Sprint_Loop"
        end
        return "Idle"
    end
    if baseGetIdleAnimation then return baseGetIdleAnimation(self) end
    return BaseClass().GetIdleAnimation(self)
end

function SWEP:TriggerLogic()
    if self:IsFists() then
        local owner = self:GetOwner()
        if not IsValid(owner) or not owner:IsPlayer() then return end
        self.IW7Melee = FISTS_MELEE
        if owner:KeyPressed(IN_ATTACK) then
            mwc_iw7_melee.Press(self, false)
        elseif owner:KeyPressed(IN_ATTACK2) then
            mwc_iw7_melee.Press(self, true)
        end
        return
    end
    BaseClass().TriggerLogic(self)
end

function SWEP:IW7MeleeImpact(result)
    mwc_iw7_melee.PlayImpact(self, result)
end

local function spawnSpentTube(weapon, owner)
    if not SERVER or not IsValid(weapon) or not IsValid(owner) or not owner:IsPlayer() or not owner:Alive() then return end
    local tube = ents.Create("prop_physics")
    if not IsValid(tube) then return end
    local ang = owner:EyeAngles()
    local fwd, right, up = ang:Forward(), ang:Right(), ang:Up()
    tube:SetModel("models/weapons/mwc/w_at4.mdl")
    tube:SetPos(owner:EyePos() + right * 14 + fwd * 10 - up * 8)
    tube:SetAngles(ang)
    tube:SetCollisionGroup(COLLISION_GROUP_DEBRIS)
    tube:Spawn()
    local phys = tube:GetPhysicsObject()
    if IsValid(phys) then
        phys:Wake()
        phys:SetVelocity(owner:GetVelocity() + right * 95 + fwd * 70 - up * 25)
        phys:AddAngleVelocity(Vector(math.Rand(-120, 120), math.Rand(-180, 180), math.Rand(-90, 90)))
    end
    local nextSound = 0
    tube:AddCallback("PhysicsCollide", function(ent, data)
        if data.Speed < 60 or CurTime() < nextSound then return end
        nextSound = CurTime() + 0.18
        ent:EmitSound("mwc_iw4s.weap_javelin_tube_plr", 75, math.random(92, 108), math.Clamp(data.Speed / 260, 0.35, 1))
    end)
    SafeRemoveEntityDelayed(tube, 20)
end

function SWEP:EnterFists()
    if self:IsFists() then return end
    local anim = self:ApplyFiremode(MODE_FISTS)
    local owner = self:GetOwner()
    if IsValid(owner) and owner:GetActiveWeapon() == self then
        self:PlayViewModelAnimation(anim)
        self:SetNextPrimaryFire(CurTime() + self:GetAnimLength(anim))
    end
    self:SetShouldHoldType(true)
end

function SWEP:RearmAT4()
    if not self:IsFists() then return end
    local anim = self:ApplyFiremode(MODE_AT4)
    local owner = self:GetOwner()
    if IsValid(owner) and owner:GetActiveWeapon() == self then
        self:PlayViewModelAnimation(anim)
        self:SetNextPrimaryFire(CurTime() + self:GetAnimLength(anim))
    end
    self:SetShouldHoldType(true)
end

local MAX_AT4_RESERVE = 1

local function hasOtherRPGLauncher(ply, self)
    for _, w in ipairs(ply:GetWeapons()) do
        if w ~= self and IsValid(w) and w:GetPrimaryAmmoType() == self:GetPrimaryAmmoType() then
            return true
        end
    end
    return false
end

local function clampAT4Reserve(ply, self)
    if not IsValid(ply) or not ply:IsPlayer() or not IsValid(self) then return end
    local ammoType = self:GetPrimaryAmmoType()
    if ammoType < 0 then return end
    if ply:GetAmmoCount(ammoType) > MAX_AT4_RESERVE and not hasOtherRPGLauncher(ply, self) then
        ply:SetAmmo(MAX_AT4_RESERVE, ammoType)
    end
end

if SERVER then
    function SWEP:Equip(owner)
        BaseClass().Equip(self, owner)
        if IsValid(owner) and owner:IsPlayer() then
            clampAT4Reserve(owner, self)
            timer.Simple(0, function()
                clampAT4Reserve(owner, self)
            end)
        end
    end

    function SWEP:EquipAmmo(ply)
        if not IsValid(ply) or not ply:IsPlayer() then return end
        local ammoType = self:GetPrimaryAmmoType()
        if ammoType < 0 then return end
        local at4 = ply:GetWeapon("mg_at4")
        local checkWep = IsValid(at4) and at4 or self
        local before = ply:GetAmmoCount(ammoType)
        timer.Simple(0, function()
            if not IsValid(ply) or not ply:IsPlayer() then return end
            local limit = hasOtherRPGLauncher(ply, checkWep) and math.max(before, MAX_AT4_RESERVE) or MAX_AT4_RESERVE
            if ply:GetAmmoCount(ammoType) > limit then
                ply:SetAmmo(limit, ammoType)
            end
        end)
    end

    hook.Add("PlayerPostThink", "MWC_AT4_Resupply", function(ply)
        local at4 = ply:GetWeapon("mg_at4")
        if not IsValid(at4) then return end
        clampAT4Reserve(ply, at4)
        if not at4:IsFists() then return end
        if at4:Clip1() > 0 then
            at4:RearmAT4()
            return
        end
        local ammoType = at4:GetPrimaryAmmoType()
        if ammoType >= 0 and ply:GetAmmoCount(ammoType) > 0 then
            at4:SetClip1(1)
            ply:RemoveAmmo(1, ammoType)
            at4:RearmAT4()
        end
    end)
end

local baseLauncherThink = SWEP.LauncherThink
function SWEP:LauncherThink()
    if baseLauncherThink then baseLauncherThink(self) end
    local reloading = self:HasFlag("Reloading")
    local clip = self:Clip1()
    if not SERVER then return end
    local owner = self:GetOwner()
    if reloading and not self.m_AT4WasReloading then
        timer.Simple(0.6, function()
            spawnSpentTube(self, owner)
        end)
    end
    if self.m_AT4LastClip and self.m_AT4LastClip > 0 and clip <= 0 and IsValid(owner) and owner:IsPlayer() then
        if owner:GetAmmoCount(self:GetPrimaryAmmoType()) <= 0 then
            self:EmitSound("mwc_iw4s.weap_at4_drop_plr")
            timer.Simple(0.75, function()
                if not IsValid(self) or not IsValid(owner) then return end
                if self:Clip1() <= 0 and owner:GetAmmoCount(self:GetPrimaryAmmoType()) <= 0 then
                    spawnSpentTube(self, owner)
                    self:EnterFists()
                end
            end)
        end
    end
    self.m_AT4WasReloading = reloading
    self.m_AT4LastClip = clip
end

local baseDeploy = SWEP.Deploy
function SWEP:Deploy()
    if SERVER then
        local owner = self:GetOwner()
        if IsValid(owner) and owner:IsPlayer() then
            if self:Clip1() <= 0 then
                local ammoType = self:GetPrimaryAmmoType()
                if ammoType >= 0 and owner:GetAmmoCount(ammoType) > 0 then
                    if self:IsFists() then
                        self:SetClip1(1)
                        owner:RemoveAmmo(1, ammoType)
                        self:ApplyFiremode(MODE_AT4)
                    end
                elseif not self:IsFists() then
                    self:ApplyFiremode(MODE_FISTS)
                end
            elseif self:IsFists() then
                self:ApplyFiremode(MODE_AT4)
            end
        end
    end
    if baseDeploy then return baseDeploy(self) end
    return BaseClass().Deploy(self)
end

if SERVER then return end

SWEP.WepSelectIcon = surface.GetTextureID("mwc/icons/mw2_at4/weapon")
SWEP.IW4Icon = {Material("mwc/icons/mw2_at4/weapon"), 0, 43, 298, 119}
killicon.Add("mg_at4", "mwc/icons/mw2_at4/kill", Color(255, 80, 0, 255))

local mwbWhite = Color(255, 255, 255, 200)
local mwbShadow = Color(0, 0, 0, 90)

function SWEP:DrawFiremode()
    if self:HasFlag("Holstering") or self:IsFists() then return end
    local x, y = ScrW() * 0.5, ScrH() * 0.8
    local text = self:HasFlag("Lowered") and "LOWERED" or "DISPOSABLE"
    draw.SimpleText(text, "mgbase_firemode", x + 1, y + 1, mwbShadow, TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)
    draw.SimpleText(text, "mgbase_firemode", x, y, mwbWhite, TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)
end

function SWEP:Crosshair()
    if self:IsFists() then return end
    BaseClass().Crosshair(self)
end

function SWEP:CalcView(ply, pos, ang, fov)
    local vm = self:GetViewModel()
    if IsValid(vm) then
        local fists = self:IsFists()
        local want = fists and FISTS_VMODEL or AT4_VMODEL
        if vm:GetModel() ~= want then
            vm:SetModel(want)
            vm:InvalidateBoneCache()
            if vm.PlayAnimation ~= nil then
                vm:PlayAnimation(fists and "Fists_Idle" or "Idle", true)
            end
        end
    end
    local rPos, rAng, rFov = BaseClass().CalcView(self, ply, pos, ang, fov)
    return rPos, rAng, rFov
end

function SWEP:DrawWorldModel(flags)
    if self:IsFists() then return end
    BaseClass().DrawWorldModel(self, flags)
end

function SWEP:DrawWorldModelTranslucent(flags)
    if self:IsFists() then return end
    BaseClass().DrawWorldModelTranslucent(self, flags)
end
