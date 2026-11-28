AddCSLuaFile()
include("animations.lua")
include("customization.lua")
require("mwc_iw7_melee")

SWEP.Base = "mwc_base"
SWEP.PrintName = "Classic Thrown Melee Template"
SWEP.Category = "Classic CoD"
SWEP.SubCategory = "Melee"
SWEP.IsMelee = true
SWEP.Spawnable = false
SWEP.AdminSpawnable = false
SWEP.Slot = 0
SWEP.HoldType = "IW7Melee"
SWEP.UseHands = true

SWEP.VModel = Model("models/weapons/mwc/c_thrown_melee_template.mdl")
SWEP.WorldModel = Model("models/weapons/mwc/w_thrown_melee_template.mdl")

local THROWN_ENTITY = "mwc_thrown_melee_template"

SWEP.Trigger = {Time = 0}
SWEP.Primary.Sound = Sound("")
SWEP.Primary.Ammo = "none"
SWEP.Primary.ClipSize = -1
SWEP.Primary.DefaultClip = 0
SWEP.Primary.MaxAmmo = 0
SWEP.Primary.Automatic = false
SWEP.Primary.BurstRounds = 1
SWEP.Primary.BurstDelay = 0
SWEP.Primary.RPM = 60
SWEP.CanChamberRound = false
SWEP.CanDisableAimReload = false
SWEP.ReloadRechambers = false
SWEP.Firemodes = {}
SWEP.QuickKnife = false

SWEP.MoveSpeedMultiplier = 1
SWEP.SprintDurationScale = 1

local WEAPON_MELEE = {
    Damage = 150, DamageType = DMG_SLASH, Decal = "ManhackCut",
    Range = {Stand = 84, Crouch = 54, Prone = 54},
    ChargeRange = {Stand = 128, Crouch = 54},
    ChargeHeight = 36,
    Width = 65, Height = 10,
    Region = {Width = 420, Height = 240},
    ViewLerp = 10, MaxYaw = 0, MaxPitch = 0,
    Interruptible = false,
    Primary = {
        Time = 1.0, ChargeTime = 1.0, Delay = 0.2,
        Variants = {{Swipe = "Melee_P1_Swipe", Hit = "Melee_P1_Hit", Fatal = "Melee_P1_Fatal", Miss = "Melee_P1_Miss"}}
    },
    Alt = {
        Time = 1.0, ChargeTime = 1.0, Delay = 0.2,
        Variants = {{Swipe = "Melee_P1_Swipe", Hit = "Melee_P1_Hit", Fatal = "Melee_P1_Fatal", Miss = "Melee_P1_Miss"}}
    },
    Sounds = {Swing = "mwc_thrown_template.swing", Hit = "mwc_thrown_template.hit", Env = "mwc_thrown_template.env"}
}

local FISTS_MELEE = {
    Damage = 50, DamageType = DMG_CLUB, Decal = nil,
    Range = {Stand = 54, Crouch = 54, Prone = 54},
    ChargeRange = {Stand = 128, Crouch = 54},
    ChargeHeight = 36,
    Width = 65, Height = 10,
    Region = {Width = 520, Height = 240},
    ViewLerp = 10, MaxYaw = 0, MaxPitch = 0,
    Interruptible = false,
    Primary = {
        Time = 0.6, ChargeTime = 0.6, Delay = 0.15,
        Variants = {{Swipe = "Fists_Melee_P1_Swipe", Hit = "Fists_Melee_P1_Hit", Fatal = "Fists_Melee_P1_Fatal", Miss = "Fists_Melee_P1_Miss"}}
    },
    Alt = {
        Time = 0.6, ChargeTime = 0.6, Delay = 0.15,
        Variants = {{Swipe = "Fists_Melee_A1_Swipe", Hit = "Fists_Melee_A1_Hit", Fatal = "Fists_Melee_A1_Fatal", Miss = "Fists_Melee_A1_Miss"}}
    },
    Sounds = {Swing = "mwc_thrown_template.fists_swing", Hit = "mwc_thrown_template.fists_hit", Env = "mwc_thrown_template.fists_env"}
}

SWEP.IW7Melee = WEAPON_MELEE
mwc_iw7_melee.AddSounds("mwc_thrown_template.", "mwc/thrown_template/", {
    swing = 3, hit = 3, env = 2, throw = 1,
    fists_swing = 3, fists_hit = 2, fists_env = 1
})

local MODE_WEAPON, MODE_FISTS = 1, 2
SWEP.Firemodes[MODE_WEAPON] = {Name = "Weapon", OnSet = function(self)
    self.IW7Melee = WEAPON_MELEE
    return "Draw"
end}
SWEP.Firemodes[MODE_FISTS] = {Name = "Fists", OnSet = function(self)
    self.IW7Melee = FISTS_MELEE
    return "Fists_Draw"
end}

SWEP.Projectile = nil
SWEP.ParticleEffects = {}
SWEP.Cone = {Hip = 0, Ads = 0, Increase = 0, AdsMultiplier = 0, Max = 0}
SWEP.Recoil = {
    ViewKick = {Hip = {Pitch = {0, 0}, Yaw = {0, 0}, CenterSpeed = 0}, Ads = {Pitch = {0, 0}, Yaw = {0, 0}, CenterSpeed = 0}},
    Shake = 0, AdsShakeMultiplier = 0
}
SWEP.Bullet = {
    Damage = {150, 150}, DropOffStartRange = 0, EffectiveRange = 0, Range = 1,
    Tracer = false, NumBullets = 1, PhysicsMultiplier = 1,
    Penetration = {DamageMultiplier = 1, MaxCount = 0, Thickness = 0}
}
SWEP.Zoom = {
    CanHoldBreath = false, IdleSway = 1, FovMultiplier = 1, ViewModelFovMultiplier = 1,
    BreathingMultiplier = 1, MovementMultiplier = 1, AdsZoomInFrac = 0.5, AdsZoomOutFrac = 0.4,
    Blur = {EyeFocusDistance = 10}
}

SWEP.ViewModelOffsets = {Aim = {Angles = Angle(0, 0, 0), Pos = Vector(0, 0, 0)}, Idle = {Angles = Angle(0, 0, 0), Pos = Vector(0, 0, 0)}}
SWEP.WorldModelOffsets = {Bone = "ValveBiped.Bip01_R_Hand", Angles = Angle(0, 0, 0), Pos = Vector(0, 0, 0)}

SWEP.ProceduralMoveBob = true
SWEP.ProceduralIdleSway = true
SWEP.IdleSwayScale = 1
SWEP.IWMotion = {
    StandMove = {0, 0, -0.5}, StandRot = {0, 0, 0},
    StrafeMove = {0, 0, 0}, StrafeRot = {0, 0, 0},
    DuckedOfs = {0, 0.8, 0}, DuckedMove = {-0.5, 0, 0}, DuckedRot = {0, 0, 0},
    ProneOfs = {-2, 1, -1}, ProneMove = {-160, 3, -120}, ProneRot = {0, 300, -300},
    PosMoveRate = 6, PosProneMoveRate = 0, PosRotRate = 6, PosProneRotRate = 0,
    StandMoveMinSpeed = 0, DuckedMoveMinSpeed = 0, ProneMoveMinSpeed = 0,
    AdsAimPitch = 0
}
SWEP.IWIdle = {Hip = {Amount = 15, Speed = 5}, Ads = {Amount = 25, Speed = 1}, CrouchFactor = 0.5, ProneFactor = 0.15, AdsLerp = {Start = 0, Time = 3}}
SWEP.IWSway = {
    Hip = {MaxAngle = 30, LerpSpeed = 6, PitchScale = 0.1, YawScale = 0.1, HorizScale = 0.1, VertScale = 0.1},
    Ads = {MaxAngle = 30, LerpSpeed = 6, PitchScale = 0.1, YawScale = 0.1, HorizScale = 0.1, VertScale = 0.1}
}
SWEP.ClassicSprintLoop = true
SWEP.DisableTacStance = true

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
local HOLDTYPE_MELEE = {
    Idle = {Crouching = "melee", Standing = "melee"},
    Aim = {Crouching = "melee", Standing = "melee"},
    Down = {Crouching = "melee", Standing = "passive"},
    Attack = ACT_HL2MP_GESTURE_RANGE_ATTACK_MELEE,
    Reload = ACT_HL2MP_GESTURE_RANGE_ATTACK_MELEE,
    Draw = ACT_HL2MP_GESTURE_RANGE_ATTACK_KNIFE,
    Deploy = ACT_GMOD_GESTURE_ITEM_PLACE,
    Melee = ACT_HL2MP_GESTURE_RANGE_ATTACK_MELEE
}

function SWEP:IsFists()
    return self:GetFiremode() == MODE_FISTS
end

function SWEP:GetCurrentHoldType()
    self.HoldTypes.IW7Melee = self.HoldTypes.IW7Melee or HOLDTYPE_MELEE
    self.HoldTypes.IW7Fists = self.HoldTypes.IW7Fists or HOLDTYPE_FISTS
    return self:IsFists() and "IW7Fists" or "IW7Melee"
end

local FISTS_ANIMS = {
    Idle = true, Equip = true, Draw = true, Draw_Quick = true, Holster = true, Holster_Quick = true,
    Sprint_In = true, Sprint_Loop = true, Sprint_Out = true,
    Super_Sprint_In = true, Super_Sprint_Loop = true, Super_Sprint_Out = true
}

function SWEP:GetTranslatedAnimIndex(index)
    index = BaseClass().GetTranslatedAnimIndex(self, index)
    if FISTS_ANIMS[index] and self.GetFiremode and self:IsFists() then return "Fists_" .. index end
    return index
end

function SWEP:CanAim()
    return false
end

local THROW_NONE, THROW_WIND, THROW_HOLD, THROW_OUT, THROW_GONE = 0, 1, 2, 3, 4
local WIND_TIME = 7 / 30
local RELEASE_TIME = 3 / 30
local OUT_TIME = 7 / 30
local THROW_SPEED = 2000
local THROW_SPEED_UP = 45
local THROW_BUTTON = IN_ATTACK2

function SWEP:GetIdleAnimation()
    local throw = self.GetMeleeThrow and self:GetMeleeThrow() or THROW_NONE
    if throw == THROW_WIND or throw == THROW_HOLD then return "Throw_Loop" end
    if self:HasFlag("Sprinting") then
        return self:HasFlag("SuperSprint") and "Super_Sprint_Loop" or "Sprint_Loop"
    end
    return "Idle"
end

function SWEP:SetupDataTables()
    BaseClass().SetupDataTables(self)
    self:CustomNetworkVar("Int", "MeleeThrow")
    self:CustomNetworkVar("Float", "MeleeThrowTime")
    self:CustomNetworkVar("Bool", "MeleeThrown")
end

function SWEP:TrySetTask(name, ...)
    if name == "Firemode" then return end
    return BaseClass().TrySetTask(self, name, ...)
end

function SWEP:BuildCustomizedGun()
    local melee = self.IW7Melee
    self.IW7Melee = nil
    BaseClass().BuildCustomizedGun(self)
    self.IW7Melee = melee or WEAPON_MELEE
end

function SWEP:CanMelee()
    if self:GetMeleeThrow() ~= THROW_NONE then return false end
    return BaseClass().CanMelee(self)
end

local function canThrow(self)
    if mwc_iw7_melee.IsSwinging(self) then return false end
    for _, flag in ipairs({"Drawing", "Holstering", "Sprinting", "Meleeing", "Customizing", "OnLadder"}) do
        if self:HasFlag(flag) then return false end
    end
    return true
end

local function setThrow(self, state, now, anim)
    self:SetMeleeThrow(state)
    self:SetMeleeThrowTime(now)
    if anim then self:PlayViewModelAnimation(anim) end
end

function SWEP:TriggerLogic()
    local owner = self:GetOwner()
    local state, now = self:GetMeleeThrow(), CurTime()
    self.IW7Melee = self:IsFists() and FISTS_MELEE or WEAPON_MELEE

    if self:IsFists() and state == THROW_NONE then
        if owner:KeyPressed(IN_ATTACK) then
            mwc_iw7_melee.Press(self, false)
        elseif owner:KeyPressed(IN_ATTACK2) then
            mwc_iw7_melee.Press(self, true)
        end
        return
    end

    if state == THROW_NONE then
        if owner:KeyPressed(IN_ATTACK) then
            mwc_iw7_melee.Press(self, false)
        elseif owner:KeyPressed(THROW_BUTTON) and canThrow(self) then
            setThrow(self, THROW_WIND, now, "Throw_In")
        end
        return
    end

    local t = now - self:GetMeleeThrowTime()
    if state == THROW_WIND and t >= WIND_TIME then
        if owner:KeyDown(THROW_BUTTON) then
            setThrow(self, THROW_HOLD, now, "Throw_Loop")
        else
            setThrow(self, THROW_OUT, now, "Throw_Out")
        end
    elseif state == THROW_HOLD and not owner:KeyDown(THROW_BUTTON) then
        setThrow(self, THROW_OUT, now, "Throw_Out")
    elseif state == THROW_OUT and t >= RELEASE_TIME then
        setThrow(self, THROW_GONE, self:GetMeleeThrowTime())
        self:SetMeleeThrown(true)
        owner:AnimRestartGesture(GESTURE_SLOT_ATTACK_AND_RELOAD, ACT_GMOD_GESTURE_ITEM_THROW, true)
        if SERVER then self:LaunchThrownMelee() end
    elseif state == THROW_GONE and t >= OUT_TIME then
        setThrow(self, THROW_NONE, now)
        local anim = self:ApplyFiremode(MODE_FISTS)
        self:PlayViewModelAnimation(anim)
        self:SetNextPrimaryFire(now + self:GetAnimLength(anim))
    end
end

function SWEP:Rearm()
    self:SetMeleeThrown(false)
    if not self:IsFists() then return end
    local anim = self:ApplyFiremode(MODE_WEAPON)
    local owner = self:GetOwner()
    if IsValid(owner) and owner:GetActiveWeapon() == self then
        self:PlayViewModelAnimation(anim)
        self:SetNextPrimaryFire(CurTime() + self:GetAnimLength(anim))
    end
end

function SWEP:IW7MeleeImpact(result)
    mwc_iw7_melee.PlayImpact(self, result)
end

if SERVER then
    function SWEP:LaunchThrownMelee()
        local owner = self:GetOwner()
        local proj = ents.Create(THROWN_ENTITY)
        if not IsValid(proj) then return end
        local aim = owner:GetAimVector()
        proj:SetPos(owner:EyePos())
        proj:SetOwner(owner)
        proj:Spawn()
        proj:Launch(aim * THROW_SPEED + Vector(0, 0, THROW_SPEED_UP) + owner:GetVelocity(), aim)
    end
    return
end

local THROW_RETICLE = Material("mwc/crosshairs/iw7/throwingknifesiphon_reticle.png", "smooth")
local THROW_RETICLE_SIZE = 32
local SHOWN, HIDDEN = Vector(1, 1, 1), Vector(0, 0, 0)

function SWEP:GetMeleeReticle()
    local state = self:GetMeleeThrow()
    if not self:IsFists() and (state == THROW_WIND or state == THROW_HOLD) then
        return THROW_RETICLE, THROW_RETICLE_SIZE
    end
end

function SWEP:DrawFiremode() end

local function weaponGone(self)
    return self:IsFists() or self:GetMeleeThrow() == THROW_GONE
end

function SWEP:CalcView(ply, pos, ang, fov)
    local vm = self:GetViewModel()
    local bone = IsValid(vm) and vm:LookupBone("j_gun")
    if bone then
        local gone = weaponGone(self)
        if vm.m_ThrownGone ~= gone then
            vm:ManipulateBoneScale(bone, gone and HIDDEN or SHOWN)
            vm.m_ThrownGone = gone
        end
    end
    return BaseClass().CalcView(self, ply, pos, ang, fov)
end

function SWEP:DrawWorldModel(flags)
    if weaponGone(self) then return end
    BaseClass().DrawWorldModel(self, flags)
end

function SWEP:DrawWorldModelTranslucent(flags)
    if weaponGone(self) then return end
    BaseClass().DrawWorldModelTranslucent(self, flags)
end
