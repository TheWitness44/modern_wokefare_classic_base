-- MW2's Masterkey underbarrel shotgun (masada_shotgun_attach_mp), cut from MW2's ACR (Saluki: viewmodel /
-- weapon_magpul_masada_dust, the meshes on tag_shotgun; CoDTools/mwc_mw2_batch_20261009). It bonemerges onto the gun's
-- tag_shotgun, whose pump, loading gate and shell joints the gun's own clips move: its GhostsAnimationSets.iw4_masterkey
-- holds the rifle's shotgun clips while it's fitted, and the shotgun's own switch, shot, pump and reload.
-- masada_shotgun_attach_mp: 4 shells with 8 spare, 6 pellets of 25 out to 500", falling to 0 by 1750", every hit
-- zone 1x, a 5-7 degree spread, a 330 ms shot and a 430 ms pump (rechamberTime), and its own kick. Its reload is
-- segmented as MW2's: a start that loads a shell, a loop per shell and an end, and the trigger interrupts it the way
-- MW2's does (reloadTask).
ATTACHMENT.Base = "att_underbarrel_gl"
ATTACHMENT.Name = "Shotgun (MW2)"
ATTACHMENT.Description = "A Masterkey underbarrel pump shotgun. The underbarrel key switches to it."
ATTACHMENT.Model = Model("models/weapons/mwc/c_iw4_masterkey.mdl")
ATTACHMENT.WorldModel = Model("models/weapons/mwc/w_iw4_masterkey.mdl")
ATTACHMENT.Icon = Material("mwc/icons/mw2_shared/weapon_attachment_shotgun.png")
-- its clips exist only for MW2's guns
ATTACHMENT.SourceGame = "iw4"
ATTACHMENT.GameExclusive = true
ATTACHMENT.GhostsFamily = "iw4_masterkey"
ATTACHMENT.Bodygroups = {}
ATTACHMENT.AttachmentBodygroups = {}

local BaseClass = MWC_GetAttachmentBaseClass(ATTACHMENT.Base)

local AMMO, CLIP, SPARE = "Buckshot", 4, 8
-- fireTime + rechamberTime: the pump runs after every shot
local FIRE_TIME, RECHAMBER_TIME = 0.33, 0.43
local PELLETS = 6
local INCH = 0.0254
-- one mg_base cone unit is 5 degrees
local CONE_DEGREES = 5
-- MW Base's camera shake, between the rifle's and a launcher's
local SHAKE = 2
-- reloadStartTime / reloadStartAddTime, reloadTime / reloadAddTime, reloadEndTime
local START_TIME, START_ADD = 1, 0.6
local LOOP_TIME, LOOP_ADD = 0.75, 0.55
local END_TIME = 1.35
-- the share of the reload start that has to have run before a pull of the trigger interrupts it (iw4mp 0x6F6D50, read
-- by PM_Weapon_CheckForReload 0x4777B0)
local START_INTERRUPT_FRACTION = 0.4
-- the reload's phases (the gun's Underbarrel_Reload_* clips)
local START, LOOP, END = "Underbarrel_Reload_Start", "Underbarrel_Reload_Loop", "Underbarrel_Reload_End"
local RECOIL = {
    ViewKick = {
        Hip = {Pitch = {55, 65}, Yaw = {-35, 35}, CenterSpeed = 1400},
        Ads = {Pitch = {55, 65}, Yaw = {-35, 35}, CenterSpeed = 1400}
    },
    GunKick = {
        Hip = {Pitch = {50, 60}, Yaw = {-30, 30}, Accel = 1000, SpeedMax = 1200, SpeedDecay = 100, StaticDecay = 2},
        Ads = {Pitch = {0, 0}, Yaw = {0, 0}, Accel = 260, SpeedMax = 600, SpeedDecay = 50, StaticDecay = 10},
        MaxPitch = 80,
        MaxYaw = 15
    },
    Shake = SHAKE
}

local function bullet()
    return {
        -- mg_base's damage is the whole shot's
        Damage = {25 * PELLETS, 0}, NumBullets = PELLETS,
        DropOffStartRange = 500 * INCH, EffectiveRange = (1750 - 500) * INCH,
        Range = 200, Tracer = true, PhysicsMultiplier = 1, HeadshotMultiplier = 0.5,
        -- penetrateType small; mg_base never penetrates with pellets
        Penetration = {DamageMultiplier = 1, MaxCount = 1, Thickness = 8},
        GhostsLocationDamage = {
            [HITGROUP_GENERIC] = 1, [HITGROUP_HEAD] = 1, [HITGROUP_CHEST] = 1, [HITGROUP_STOMACH] = 1,
            [HITGROUP_LEFTARM] = 1, [HITGROUP_RIGHTARM] = 1, [HITGROUP_LEFTLEG] = 1, [HITGROUP_RIGHTLEG] = 1,
            -- USER 2026-10-19: forearms and hands, calves and feet take one more pellet to kill than the upper arm and
            -- thigh (25 a pellet: 4 -> 5; mwc_hitreg.LowerLimb, gen_lua.lower_limb)
            LowerArm = 0.95, LowerLeg = 0.95
        }
    }
end

function ATTACHMENT:Stats(weapon)
    weapon.Secondary.Automatic = false
    weapon.Secondary.Ammo = AMMO
    weapon.Secondary.ClipSize = CLIP
    weapon.Secondary.RPM = 60 / (FIRE_TIME + RECHAMBER_TIME)
    weapon.Secondary.Sound = Sound("mwc_iw4.masterkey.fire")
    weapon.Secondary.GhostsCrosshair = "gun"
end

-- One phase of the reload: its clip, and when its shell goes in (nil for the end). PlayUnderbarrelAnimation keeps the
-- shotgun up: mg_base's PlayViewModelAnimation drops underbarrel mode for any clip its translation table doesn't map.
local function startPhase(weapon, seq, length, add)
    -- Sleight of Hand runs the phase faster, its clip with it (mwc_perks)
    local rate = mwc_perks.AnimRate(weapon, seq)
    weapon:PlayUnderbarrelAnimation(seq)
    weapon:SetNextReloadSeq(seq)
    weapon:SetNextPrimaryFire(CurTime() + length / rate)
    if add then
        weapon:SetNextSecondaryFire(CurTime() + add / rate)
        weapon:RemoveFlag("MagInserted")
    else
        weapon:AddFlag("MagInserted")
    end
end

-- Whether the reload has been interrupted: the host gun's predicted UnderbarrelInterrupt (mwc_acr's SetupDataTables),
-- else a plain field
local function interrupted(wpn)
    if wpn.GetUnderbarrelInterrupt then return wpn:GetUnderbarrelInterrupt() end
    return wpn.m_UnderbarrelInterrupt == true
end

local function setInterrupted(wpn, on)
    if wpn.SetUnderbarrelInterrupt then
        wpn:SetUnderbarrelInterrupt(on)
    else
        wpn.m_UnderbarrelInterrupt = on
    end
end

-- how much of the reload start has run (MW2 counts its timer down at Sleight of Hand's rate)
local function startFraction(wpn)
    return 1 - (wpn:GetNextPrimaryFire() - CurTime()) * mwc_perks.AnimRate(wpn, START) / START_TIME
end

-- MW2's segmented reload in place of the base's one-clip launcher reload (same task name, so it replaces it). The
-- shells count against CLIP, not GetMaxClip2(), which the engine fixed when the weapon spawned. The trigger interrupts
-- it as MW2's does (PM_Weapon_CheckForReload 0x4777B0, the start's and the loop's ends 0x4774C0 / 0x477630):
-- * a fresh pull marks it interrupted, in the start only once 40% of it has run; a trigger held as the start or a
--   loop ends does too;
-- * the phase that's running finishes and loads its shell; an interrupted start goes to the end once a shell is in
--   (otherwise to a loop that's interrupted from the outset), an interrupted loop goes to the end;
-- * the end always plays out (it's where the pump is), and a trigger still held as it finishes fires then (the end
--   clears MW2's semi-automatic release flag, 0x4779F0).
local function reloadTask()
    local task = {Name = "UnderbarrelReload", Priority = 4, Flag = "Reloading"}

    function task:CanBeSet(wpn)
        return wpn:Ammo2() > 0 and wpn:Clip2() < CLIP and CurTime() >= wpn:GetNextSecondaryFire()
    end

    function task:OnSet(wpn)
        wpn:PlayerGesture(GESTURE_SLOT_ATTACK_AND_RELOAD, wpn.HoldTypes[wpn:GetCurrentHoldType()].Reload)
        setInterrupted(wpn, false)
        startPhase(wpn, START, START_TIME, START_ADD)
    end

    function task:Think(wpn)
        local owner = wpn:GetOwner()
        if not wpn:HasFlag("MagInserted") and CurTime() >= wpn:GetNextSecondaryFire() then
            if wpn:Ammo2() > 0 and wpn:Clip2() < CLIP then
                wpn:SetClip2(wpn:Clip2() + 1)
                owner:SetAmmo(wpn:Ammo2() - 1, wpn:GetSecondaryAmmoType())
            end
            wpn:AddFlag("MagInserted")
        end

        local phase = wpn:GetNextReloadSeq()
        if owner:KeyPressed(IN_ATTACK) and (phase == LOOP or phase == START
            and startFraction(wpn) > START_INTERRUPT_FRACTION) then
            setInterrupted(wpn, true)
        end

        if CurTime() < wpn:GetNextPrimaryFire() then return false end
        if phase == END then
            if owner:KeyDown(IN_ATTACK) and wpn:Clip2() > 0 then
                -- while tasks tick, TrySetTask hands over without the priority check
                wpn:TrySetTask("UnderbarrelPrimaryFire")
            end
            return true
        end
        if owner:KeyDown(IN_ATTACK) then setInterrupted(wpn, true) end
        local canLoad = wpn:Clip2() < CLIP and wpn:Ammo2() > 0
        if not canLoad or interrupted(wpn) and (phase == LOOP or wpn:Clip2() > 0) then
            startPhase(wpn, END, END_TIME)
        else
            startPhase(wpn, LOOP, LOOP_TIME, LOOP_ADD)
        end
        return false
    end

    return task
end

-- The tables go on whole, on the weapon itself: a rebuild merges the stats into the old tables, and a launcher's
-- projectile left behind would fire grenades
function ATTACHMENT:PostProcess(weapon)
    BaseClass.PostProcess(self, weapon)
    weapon:RegisterTask(reloadTask())
    local secondary = weapon.Secondary
    secondary.Projectile = nil
    secondary.Bullet = bullet()
    secondary.Cone = {Hip = 5 / CONE_DEGREES, Increase = 0, Max = 7 / CONE_DEGREES}
    secondary.Recoil = table.Copy(RECOIL)
    secondary.TranslateAnimations = {
        Holster = "Underbarrel_Holster", Draw = "Underbarrel_Draw", Equip = "Underbarrel_Draw",
        Inspect = "Underbarrel_Idle", Inspect_Empty = "Underbarrel_Idle",
        Sprint_In = "Underbarrel_Sprint_In", Sprint_Loop = "Underbarrel_Sprint_Loop",
        Sprint_Out = "Underbarrel_Sprint_Out", Underbarrel_Fire = "Underbarrel_Fire"
    }

    -- loaded when it's fitted (the other underbarrel's round doesn't carry over), with the spares once per weapon
    local owner = weapon:GetOwner()
    if SERVER and weapon.m_IW4Underbarrel ~= self.ClassName and IsValid(owner) and owner.GiveAmmo ~= nil then
        weapon.m_IW4Underbarrel = self.ClassName
        weapon:SetClip2(CLIP)
        if not weapon.m_MasterkeyAmmoGiven then
            owner:GiveAmmo(SPARE, AMMO)
            weapon.m_MasterkeyAmmoGiven = true
        end
    end
end

-- MW2 has separate view and world models, where mg_base reuses Model in third person
function ATTACHMENT:PostInitModels(weapon)
    if CLIENT and IsValid(self.m_TpModel) and self.WorldModel ~= nil then
        self.m_TpModel:SetModel(self.WorldModel)
    end
end
