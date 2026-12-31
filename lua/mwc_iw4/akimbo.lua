AddCSLuaFile()

-- MW2's akimbo for the generated MW2 guns (the M9's, mwc_beretta/akimbo.lua, made data-driven; the Akimbo attachment,
-- att_iw4_akimbo, sets SWEP.Akimbo). mg_base has no dual wield, so the gun carries its own, on MW2's rules (iw4mp.exe):
-- * MW2 draws dual wield as two whole viewmodels, each playing its hand's clip set (idleAnimR / idleAnimL ...) and
--   parking the other arm out of view. The viewmodel's "akimbo" bodygroup is a second gun on lgun_* bones (build_vm's
--   akimbo option). mg_base plays the right hand's set (GhostsAnimationSets.iw4_akimbo, swapped in by the attachment);
--   the left hand's runs on a hidden copy of the model, and its left side is copied over every frame. Each set moves
--   its own tag_torso (most of MW2's shift it towards their hand's side), so the left side is copied as it sits under
--   tag_view, which every clip holds still.
-- * Both hands raise, drop and sprint together on one timer (PM_Weapon_FinishWeaponChange 0x475140,
--   PM_BeginWeaponChange 0x474D40, the sprint raise 0x476C90), so the left clip follows the right one's cycle
--   (AkimboLeft.Shared: the right clip's left twin).
-- * Otherwise each hand runs its own state (PM_Weapon's per-hand timers, 0x4779F0). The left trigger is the aim button
--   (0x475A20; there is no aiming down sights), with its own magazine, fire timer and burst. A lever or bolt gun works
--   its action after each shot but the last, as the right hand's Rechamber task does: the clip from fireTime on, the
--   case out at the action's open note, the trigger free again at the gate.
-- * PM_Weapon_CheckForReload (0x4777B0) reloads a hand on the reload key when it has room and rounds to take
--   (0x475520). It also reloads a hand whose magazine is dry once that hand isn't firing or sprinting
--   (mwc_autoreload, as for the right gun). The rounds go in at reloadAddTime (0x4749C0), and the hand is free at
--   reloadTime, or reloadEmptyTime when its magazine is empty (0x474AE0); a segmented reload (the 1887's) loads a shell
--   a phase, as the right hand's (mwc_iw4/gun.lua). Sleight of Hand speeds both up, Double Tap the shots (mwc_perks).
-- * A sprint sends both hands to the sprint raise (0x476C90). A weapon change or an offhand throw gives the left hand
--   its drop timer (0x474D40, 0x477F10). Each of these ends a left reload, the sprint unless mg_base's sprint reloads
--   are on (mwc_sv_sprintreloads, as for the right gun). The right hand's reload is mg_base's own Reload task.
-- * MW2's pmove reads both hands' weapon states: SWEP:GetLeftHandTask gives IW4 Player Mechanics the left one's.
-- * The second world gun is the right one mirrored onto the left hand (holdtype duel).
--
-- The gun's data (animations.lua): SWEP.AkimboLeft = {Fire, Idle, Rechamber = {Clip, Frames, Gate, Eject, Marks},
-- Reloads = {{Clip, Frames, Add, Time, Anim, Marks = {{frame, sound}}}, empty} or Segmented = {Start, Loop, End =
-- {Clip, Frames, Time, Add, Marks}}, Shared = {[right sequence] = left sequence}}; SWEP.AkimboStats (shared.lua).

SWEP.Akimbo = false

-- what the left gun can't fire or start a reload through
local BLOCKING_FLAGS = {"Sprinting", "Drawing", "Holstering", "Customizing", "Inspecting", "Meleeing", "Lowered",
    "Offhanding"}
-- what ends a left reload that's running
local CANCELLING_FLAGS = {"Sprinting", "Drawing", "Holstering", "Offhanding", "Meleeing"}
-- IW's dry fire (mwc_dryfire): a pull on an empty magazine that won't be reloaded clicks, and the hand waits this long
local DRY_FIRE_REPEAT = 0.5
-- the clips' frame rate
local CLIP_FPS = 30
-- AkimboReloadKind for a segmented left reload's phases, MW2's weapon states (RELOADING, RELOADING_INTERUPT,
-- RELOAD_START, RELOAD_START_INTERUPT, RELOAD_END); a plain reload is 1, its empty one 2
local SEG_LOOP, SEG_LOOP_INTERRUPTED, SEG_START, SEG_START_INTERRUPTED, SEG_END = 8, 9, 10, 11, 12
-- each phase's data (AkimboLeft.Segmented), the animation whose perk rate it runs at, and its interrupted twin
local SEG_PHASES = {
    [SEG_START] = {Key = "Start", Anim = "Reload_Start", Interrupted = SEG_START_INTERRUPTED},
    [SEG_START_INTERRUPTED] = {Key = "Start", Anim = "Reload_Start"},
    [SEG_LOOP] = {Key = "Loop", Anim = "Reload_Loop", Interrupted = SEG_LOOP_INTERRUPTED},
    [SEG_LOOP_INTERRUPTED] = {Key = "Loop", Anim = "Reload_Loop"},
    [SEG_END] = {Key = "End", Anim = "Reload_End"}
}
-- a fresh pull interrupts the start only once this much of it has run
local START_INTERRUPT_FRACTION = 0.4

function SWEP:IsAkimbo()
    return self.Akimbo == true
end

function SWEP:SetupAkimboDataTables()
    self:CustomNetworkVar("Int", "AkimboClip")
    self:CustomNetworkVar("Float", "AkimboNextFire")
    self:CustomNetworkVar("Float", "AkimboShotTime")
    self:CustomNetworkVar("Float", "AkimboReloadStart")
    self:CustomNetworkVar("Int", "AkimboReloadKind")
    self:CustomNetworkVar("Bool", "AkimboLeftInserted")
    self:CustomNetworkVar("Bool", "AkimboReloading")
    self:CustomNetworkVar("Int", "AkimboBurst")
end

-- After each attachment is applied: the left gun shown, both guns on MW2's akimbo shot, and the left magazine loaded
-- the first time akimbo goes on (a spawned gun comes with both loaded). The shot is the akimbo file's
-- fireSoundPlayerAkimbo, suppressed or not. Idempotent: this runs once per attachment in use.
function SWEP:UpdateAkimbo()
    local akimbo = self:IsAkimbo()
    self:DoBodygroup("akimbo", akimbo and 1 or 0)
    if akimbo then
        local silenced = self.Primary.Sound == self.SuppressedSound
            or self.Primary.Sound == self.AkimboSuppressedSound
        self.Primary.Sound = silenced and self.AkimboSuppressedSound or self.AkimboSound
        if self.SourceGame ~= "iw6" then self.Primary.TrailingSound = nil end
    end
    if SERVER and akimbo and not self.m_bAkimboLoaded then
        self.m_bAkimboLoaded = true
        self:SetAkimboClip(self:GetMaxClip1())
    end
end

local function sprintReloads()
    local cv = GetConVar("mwc_sv_sprintreloads")
    return cv ~= nil and cv:GetBool()
end

-- whether one of the flags holds the left hand; with mg_base's sprint reloads a sprint doesn't stop a reload starting
-- or running
local function blocked(self, flags, forReload)
    local throughSprint = forReload and sprintReloads()
    for _, flag in ipairs(flags) do
        if self:HasFlag(flag) and not (throughSprint and flag == "Sprinting") then return true end
    end
    return false
end

local function infiniteReserve(self)
    return game.GetAmmoMax(self:GetPrimaryAmmoType()) == -2
end

-- BG_CanReload for the left hand (0x475520): rounds in reserve and room in its magazine
local function canReloadLeft(self)
    return (infiniteReserve(self) or self:Ammo1() > 0) and self:GetAkimboClip() < self:GetMaxClip1()
end

-- PM_Weapon_CheckForReload's pass for the left hand: the reload key with room and rounds, or its magazine dry once its
-- shot is done
local function wantsLeftReload(self, owner)
    if self:GetAkimboReloading() or blocked(self, BLOCKING_FLAGS, true) or not canReloadLeft(self) then return false end
    if owner:KeyDown(IN_RELOAD) then return true end
    return self:GetAkimboClip() <= 0 and CurTime() >= self:GetAkimboNextFire()
        and owner:GetInfoNum("mwc_autoreload", 1) >= 1
end

-- the left reload running: its clip data ({Clip, Frames, Time, Add, Marks}) and the animation whose perk rate it runs at
local function leftReload(self)
    local left, kind = self.AkimboLeft, self:GetAkimboReloadKind()
    local phase = SEG_PHASES[kind]
    if phase and left.Segmented then return left.Segmented[phase.Key], phase.Anim end
    local reload = left.Reloads and (left.Reloads[kind] or left.Reloads[1])
    return reload, reload and reload.Anim
end

-- the left reload's time so far, at Sleight of Hand's rate
local function leftReloadElapsed(self, anim)
    return (CurTime() - self:GetAkimboReloadStart()) * mwc_perks.AnimRate(self, anim)
end

-- A left clip's notetracks, the way mg_viewmodel runs an animation's Events: once per real start, delay seconds from
-- now, on timers that a new left reload or a cancelled one drops. marks: {{frame, sound}}; eject: the frame the case
-- leaves the left gun (the server sends it to the owner's viewmodel), or nil.
local function playLeftMarks(self, marks, secondsPerFrame, delay, eject)
    if not IsFirstTimePredicted() and not game.SinglePlayer() then return end
    self.m_AkimboFoleyBatch = (self.m_AkimboFoleyBatch or 0) + 1
    local batch = self.m_AkimboFoleyBatch
    -- the owner's client plays its own copy (SWEP:DoSound)
    local predicted = self:IsOwnerPredicted()

    local function at(frame, callback)
        local wait = delay + frame * secondsPerFrame
        if wait <= 0 then
            callback()
            return
        end
        timer.Simple(wait, function()
            if IsValid(self) and self.m_AkimboFoleyBatch == batch then callback() end
        end)
    end

    for _, mark in ipairs(marks) do
        local foley = Sound(mark[2])
        at(mark[1], function() self:DoSound(foley, predicted) end)
    end
    if eject ~= nil and SERVER and self.Shell then
        at(eject, function() self:DoEjection("eject_le") end)
    end
end

-- a left reload clip's Foley: the clip plays over the reload's time, as MW2 scales it (0x4B2340)
local function playLeftFoley(self, data, anim)
    if data.Frames <= 0 then return end
    playLeftMarks(self, data.Marks, data.Time / data.Frames / mwc_perks.AnimRate(self, anim), 0)
end

local function cancelLeftReload(self)
    self:SetAkimboReloading(false)
    self.m_AkimboFoleyBatch = (self.m_AkimboFoleyBatch or 0) + 1
end

-- a left reload, or a segmented one's next phase, starting
local function beginLeftReload(self, kind)
    self:SetAkimboReloadKind(kind)
    self:SetAkimboReloadStart(CurTime())
    self:SetAkimboLeftInserted(false)
    playLeftFoley(self, leftReload(self))
end

-- the left hand's reload starting: a segmented one's start, else the empty one if its magazine is (and the gun has
-- one). It works the action itself, so a shot's rechamber or burst ends with it.
local function startLeftReload(self)
    local left = self.AkimboLeft
    local kind = SEG_START
    if not left.Segmented then
        kind = self:GetAkimboClip() <= 0 and left.Reloads[2] ~= nil and 2 or 1
    end
    self:SetAkimboReloading(true)
    self:SetAkimboShotTime(0)
    self:SetAkimboBurst(0)
    beginLeftReload(self, kind)
    if not self:HasFlag("Reloading") then
        self:PlayerGesture(GESTURE_SLOT_ATTACK_AND_RELOAD, self.HoldTypes[self:GetCurrentHoldType()].Reload)
    end
end

local function insertLeft(self, owner)
    self:SetAkimboLeftInserted(true)
    local infinite = infiniteReserve(self)
    local need = self:GetMaxClip1() - self:GetAkimboClip()
    local rounds = infinite and need or math.min(need, self:Ammo1())
    if rounds <= 0 then return end
    self:SetAkimboClip(self:GetAkimboClip() + rounds)
    if not infinite then owner:SetAmmo(self:Ammo1() - rounds, self:GetPrimaryAmmoType()) end
end

-- a segmented reload's shell, when there's room and a round to take
local function loadLeftShell(self, owner)
    if not canReloadLeft(self) then return end
    self:SetAkimboClip(self:GetAkimboClip() + 1)
    if not infiniteReserve(self) then owner:SetAmmo(self:Ammo1() - 1, self:GetPrimaryAmmoType()) end
end

-- the left reload running: the rounds go in at the add time, the hand is free at the reload time
local function leftReloadThink(self, owner)
    local kind, anim = leftReload(self)
    if not kind then
        self:SetAkimboReloading(false)
        return
    end
    local elapsed = leftReloadElapsed(self, anim)
    if not self:GetAkimboLeftInserted() and elapsed >= kind.Add then insertLeft(self, owner) end
    if elapsed >= kind.Time then self:SetAkimboReloading(false) end
end

-- an empty left magazine with nothing the hand will reload from (mwc_dryfire's rule for the right gun)
local function leftDry(self, owner)
    return self:GetAkimboClip() <= 0 and (self:Ammo1() <= 0 or owner:GetInfoNum("mwc_autoreload", 1) < 1)
end

-- The left trigger's timer, run as mg_base's PrimaryFire task runs the right one's: for automatic/burst fire, a shot
-- due within this tick fires now and the next one counts from when this one was due, so a held trigger or a burst
-- keeps the gun's rate whatever the tick rate; semi-auto waits until CurTime() >= nextFire and counts from CurTime().
local function leftAutoFire(self)
    return self.Primary.Automatic or (self.Primary.BurstRounds or 1) > 1
end

local function leftDue(self)
    if leftAutoFire(self) then
        return math.max(self:GetAkimboNextFire(), CurTime()) <= CurTime() + FrameTime()
    end
    return CurTime() >= self:GetAkimboNextFire()
end

-- One shot from the left gun, the way mg_base's PrimaryFire task fires the right one. A burst gun's pull fires its
-- rounds a fire time apart, then waits its burst delay. A lever or bolt gun's shot with a round left behind it is
-- worked from fireTime (the left trigger waits for the gate on top), its case out at the action's open note; the last
-- round's case stays in for the reload, as the right gun's does.
local function fireLeft(self, owner)
    local clip = self:GetAkimboClip() - 1
    local rechamber = self.AkimboLeft.Rechamber
    local worked = rechamber ~= nil and clip > 0
    local delay, fireScale = self:GetPrimaryDelay(), mwc_perks.FireScale(owner)
    local baseTime = leftAutoFire(self) and math.max(self:GetAkimboNextFire(), CurTime()) or CurTime()
    local nextFire = baseTime + delay + (worked and rechamber.Gate * fireScale or 0)
    local burst, fired = self.Primary.BurstRounds or 1, 0
    if burst > 1 then
        fired = self:GetAkimboBurst() + 1
        if fired >= burst or clip <= 0 then
            nextFire = CurTime() + (self.Primary.BurstDelay and self.Primary.BurstDelay * fireScale or delay)
            fired = 0
        end
    end
    self:SetAkimboBurst(fired)
    self:SetAkimboClip(clip)
    self:SetAkimboNextFire(nextFire)
    self:SetAkimboShotTime(CurTime())
    -- the reload waits 0.2 s after either gun's shot
    self:SetLastShootTime(CurTime())
    if SERVER and not game.SinglePlayer() and self.BeginMPShotBatch ~= nil then
        self:BeginMPShotBatch()
    end
    self:PlayerGesture(GESTURE_SLOT_ATTACK_AND_RELOAD, self.HoldTypes[self:GetCurrentHoldType()].Attack)

    if self.Primary.Sound ~= nil and self.Primary.Sound ~= "" then
        self:EmitSound(self.Primary.Sound)
    end
    if self.Primary.TrailingSound then self:EmitSound(self.Primary.TrailingSound) end
    mwc_iw7_reflections.WeaponShot(self)

    -- the bullet's tracer starts at the left muzzle (mg_base GetTracerOrigin / FireTracer)
    self.m_AkimboLeftShot = true
    self:Bullets(nil, 1)
    self.m_AkimboLeftShot = nil
    mwc_ghostsfx.WeaponParticle(self, "MuzzleFlash", "muzzle_le", true)
    if worked then
        playLeftMarks(self, rechamber.Marks, fireScale / CLIP_FPS, delay, rechamber.Eject)
    elseif rechamber == nil and self.Shell then
        self:DoEjection("eject_le")
    end
    if SERVER and not game.SinglePlayer() and self.FlushMPShotBatch ~= nil then
        self:FlushMPShotBatch()
    end
    if clip > 0 and self.AkimboLeft.FireMarks then
        playLeftMarks(self, self.AkimboLeft.FireMarks, 1 / CLIP_FPS, 0)
    end

    self:SetCone(math.min(self:GetCone() + self.Cone.Increase * 10, self:GetConeMax()))
    mwc_spread.FireAdd(self, 1)
    -- the round that leaves no ammo at all clicks (EV_EMPTYCLIP)
    if clip <= 0 and self:Ammo1() <= 0 then mwc_dryfire.Play(self) end
    if CLIENT and IsFirstTimePredicted() then
        self:ShakeCamera()
        self:KickRecoil(1)
    elseif SERVER and game.SinglePlayer() then
        self:CallOnClient("ShakeCamera")
        self:CallOnClient("KickRecoil", "1")
    end
end

-- A segmented left reload, on the right hand's rules (mwc_iw4/gun.lua; PM_Weapon_CheckForReload 0x4777B0, the start's
-- and the loop's ends 0x4774C0 / 0x477630) with the left trigger:
-- * a fresh pull marks it interrupted, in the start only once 40% of it has run; a trigger held as the start or a loop
--   ends does too;
-- * the phase that's running finishes and loads its shell; an interrupted start goes to the end once a shell is in
--   (otherwise to a loop that's interrupted from the outset), an interrupted loop goes to the end;
-- * the end always plays out (it works the action), and a trigger still held as it finishes fires then.
local function leftSegmentThink(self, owner)
    local kind = self:GetAkimboReloadKind()
    local phase = SEG_PHASES[kind]
    local data = phase and self.AkimboLeft.Segmented[phase.Key]
    if not data then
        self:SetAkimboReloading(false)
        return
    end
    local elapsed = leftReloadElapsed(self, phase.Anim)
    if data.Add and not self:GetAkimboLeftInserted() and elapsed >= math.min(data.Add, data.Time) then
        self:SetAkimboLeftInserted(true)
        loadLeftShell(self, owner)
    end
    if phase.Interrupted and owner:KeyPressed(IN_ATTACK2)
        and (kind == SEG_LOOP or elapsed / data.Time > START_INTERRUPT_FRACTION) then
        kind, phase = phase.Interrupted, SEG_PHASES[phase.Interrupted]
        self:SetAkimboReloadKind(kind)
    end
    if elapsed < data.Time then return end

    if kind == SEG_END then
        self:SetAkimboReloading(false)
        if owner:KeyDown(IN_ATTACK2) and self:GetAkimboClip() > 0 and leftDue(self)
            and not blocked(self, BLOCKING_FLAGS, false) then
            fireLeft(self, owner)
        end
        return
    end
    if phase.Interrupted and owner:KeyDown(IN_ATTACK2) then kind = phase.Interrupted end
    local interrupted = kind == SEG_START_INTERRUPTED or kind == SEG_LOOP_INTERRUPTED
    local looping = kind == SEG_LOOP or kind == SEG_LOOP_INTERRUPTED
    if not canReloadLeft(self) or interrupted and (looping or self:GetAkimboClip() > 0) then
        beginLeftReload(self, SEG_END)
    else
        beginLeftReload(self, interrupted and SEG_LOOP_INTERRUPTED or SEG_LOOP)
    end
end

-- every tick (predicted): the left hand's reload, then the left trigger
function SWEP:AkimboThink()
    if not self:IsAkimbo() or not self.AkimboLeft then return end
    -- a gun given before this file last changed lacks its newer network vars until it's given again
    if self.GetAkimboBurst == nil then return end
    local owner = self:GetOwner()
    if not IsValid(owner) or not owner:IsPlayer() then return end
    if self:GetAkimboReloading() then
        if blocked(self, CANCELLING_FLAGS, true) then
            cancelLeftReload(self)
        elseif self.AkimboLeft.Segmented then
            leftSegmentThink(self, owner)
        else
            leftReloadThink(self, owner)
        end
    end
    if wantsLeftReload(self, owner) then startLeftReload(self) end

    -- a burst that something took the hand from ends there, as an interrupted PrimaryFire task's does
    local bursting = (self.Primary.BurstRounds or 1) > 1 and self:GetAkimboBurst() > 0
    if bursting and (self:GetAkimboReloading() or blocked(self, BLOCKING_FLAGS, false)) then
        self:SetAkimboBurst(0)
        bursting = false
    end
    local pull = bursting or self.Primary.Automatic and owner:KeyDown(IN_ATTACK2) or owner:KeyPressed(IN_ATTACK2)
    if not pull or not leftDue(self) or self:GetAkimboReloading()
        or blocked(self, BLOCKING_FLAGS, false) then
        return
    end
    if self:GetAkimboClip() > 0 then
        fireLeft(self, owner)
    elseif leftDry(self, owner) then
        self:SetAkimboNextFire(CurTime() + DRY_FIRE_REPEAT)
        mwc_dryfire.Play(self)
    end
end

-- whether the left hand's last shot (at shotTime) is being worked: fireLeft holds its trigger past the fire time by the
-- rechamber gate only then (half the gate to spare over the networked floats)
local function leftShotWorked(self, shotTime, delay)
    local rechamber = self.AkimboLeft.Rechamber
    return rechamber ~= nil and self:GetAkimboClip() > 0
        and self:GetAkimboNextFire() - shotTime > delay + rechamber.Gate * mwc_perks.FireScale(self:GetOwner()) * 0.5
end

-- The left hand's weapon state, named as the mg_base task the right hand would be running for it: its shot until the
-- fire time, its rechamber until the gate, its reload. IW4 Player Mechanics reads it beside the right hand's task, as
-- MW2's pmove reads both hands' weapon states (a shot stops a prone crawl, a reload keeps the gun's crawl position).
function SWEP:GetLeftHandTask()
    if not self:IsAkimbo() or not self.AkimboLeft then return end
    if self:GetAkimboReloading() then return "Reload" end
    local shotTime = self:GetAkimboShotTime()
    local since, delay = CurTime() - shotTime, self:GetPrimaryDelay()
    if since < 0 then return end
    if since < delay then return "PrimaryFire" end
    if CurTime() < self:GetAkimboNextFire() and leftShotWorked(self, shotTime, delay) then return "Rechamber" end
end

local function BaseClass()
    return weapons.GetStored("mwc_base")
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

if SERVER then return end

require("mwc_slidelock")

-- The left layer

-- each bone of the left side: the left arm's joints, its ValveBiped helpers and the left gun's bones, as {index,
-- reference} in bone order (parents first), per model. A bone is copied as it sits under its parent where that's on the
-- left side too, else as it sits under the root (tag_view): the two clip sets put tag_torso apart.
local leftBones = {}
-- the bone both hands' clips hold still (build_vm's root)
local ROOT_BONE = "tag_view"

local function leftSide(vm)
    local model = vm:GetModel()
    local list = leftBones[model]
    if list then return list end
    list = {}
    local isLeft = {}
    local root = vm:LookupBone(ROOT_BONE) or 0
    for i = 0, vm:GetBoneCount() - 1 do
        local name = vm:GetBoneName(i)
        if string.find(name, "_le$") or string.find(name, "_le_", 1, true) or string.sub(name, 1, 5) == "lgun_"
            or string.find(name, "^ValveBiped%.Bip01_L_") then
            local parent = vm:GetBoneParent(i)
            isLeft[i] = true
            list[#list + 1] = {i, isLeft[parent] and parent or root}
        end
    end
    leftBones[model] = list
    return list
end

local function layerModel(vm)
    local helper = vm.m_AkimboLeftLayer
    if IsValid(helper) and helper:GetModel() == vm:GetModel() then return helper end
    if IsValid(helper) then helper:Remove() end
    helper = ClientsideModel(vm:GetModel(), RENDERGROUP_OTHER)
    if not IsValid(helper) then return end
    helper:SetNoDraw(true)
    helper:DrawShadow(false)
    vm.m_AkimboLeftLayer = helper
    vm:CallOnRemove("mwc_akimbo_layer", function()
        if IsValid(helper) then helper:Remove() end
    end)
    return helper
end

-- The left hand's last shot and the lever or bolt that follows it; the shot's clip holds its last frame until the
-- rechamber starts. Returns the clip and cycle, or nil once both are done.
local function leftShot(self, helper, left)
    local shotTime = self:GetAkimboShotTime()
    local since = CurTime() - shotTime
    if since < 0 then return end
    local delay = self:GetPrimaryDelay()
    local worked = leftShotWorked(self, shotTime, delay)
    if worked and since >= delay then
        local cycle = (since - delay) / (left.Rechamber.Frames / CLIP_FPS * mwc_perks.FireScale(self:GetOwner()))
        if cycle < 1 then return left.Rechamber.Clip, cycle end
        return
    end
    local length = helper:SequenceDuration(helper:LookupSequence(left.Fire))
    if length > 0 and (since < length or worked) then return left.Fire, math.min(since / length, 1) end
end

-- the left hand's clip and cycle: its own reload (a segmented one's phase), else the right hand's raise, drop or sprint
-- at the same point, else its own last shot and rechamber, or its idle
local function leftClip(self, vm, helper)
    local left = self.AkimboLeft
    if self:GetAkimboReloading() then
        local data, anim = leftReload(self)
        if data then return data.Clip, math.min(leftReloadElapsed(self, anim) / data.Time, 1) end
    end
    local shared = left.Shared[vm:GetSequenceName(vm:GetSequence()) or ""]
    if shared then return shared, vm:GetCycle() end
    local clip, cycle = leftShot(self, helper, left)
    if clip then return clip, cycle end
    return left.Idle, 0
end

-- The left gun's attachments and the bones they sit on (build_vm: each "<name>_le" on its lgun_ bone, unrotated). The
-- engine's GetAttachment still reads them where the right hand's clip parks the left gun, so the flashes, tracers and
-- shells read these bones instead (mwc_utils.MovedAttachmentBone).
local LEFT_ATTACHMENT_BONES = {muzzle_le = "lgun_tag_flash", eject_le = "lgun_tag_brass", weapon_le = "lgun_j_gun"}

-- The left side from the left layer, as locals on the viewmodel's own bones (each one's reference: its left parent,
-- or the root), then the left gun's slide lock on its own magazine (mwc_slidelock). mg_viewmodel's BuildBonePositions
-- callback runs this through mwc_iw4/gun.lua's SWEP:BuildViewModelBonePositions.
function SWEP:BuildAkimboBonePositions(vm, numbones)
    if not self:IsAkimbo() or not self.AkimboLeft then return end
    vm.MWCAttachmentBones = LEFT_ATTACHMENT_BONES
    local helper = layerModel(vm)
    if not IsValid(helper) then return end
    local clip, cycle = leftClip(self, vm, helper)
    local seq = helper:LookupSequence(clip)
    if seq < 0 then return end
    if helper:GetSequence() ~= seq then helper:ResetSequence(seq) end
    helper:SetCycle(cycle)
    helper:InvalidateBoneCache()
    helper:SetupBones()
    for _, bone in ipairs(leftSide(vm)) do
        local own, reference = helper:GetBoneMatrix(bone[1]), helper:GetBoneMatrix(bone[2])
        local base = vm:GetBoneMatrix(bone[2])
        if own and reference and base then
            vm:SetBoneMatrix(bone[1], base * reference:GetInverseTR() * own)
        end
    end
    local lock = self.SlideLock
    if lock and lock.LeftBone then mwc_slidelock.Hold(vm, lock, lock.LeftBone, self:GetAkimboClip(), clip, cycle) end
end

-- The left world gun: MW2 hangs it on the holder's tag_weapon_left, unmirrored, as the right one on tag_weapon_right.
-- In every MW2 akimbo clip that tag sits still on the left wrist: in the stock skeleton's L_Hand frame it is LEFT_GUN
-- (CoDTools mwc_mw2_batch measure_akimbo_left.py: the retargeted IW4 player clips). A world model with MW2's tag_weapon
-- goes so that bone lands there; one without (an IW7 gun's j_gun) has its root where the right hand holds an MW2 gun's
-- (iw4_player_anims retarget.py HAND_TO_GUN), moved to that left grip: LEFT_ROOT. Drawn on its own, the model's bones
-- sit where its idle sequence puts them, studiomdl's default turn on the root included (USER 2026-10-20: the left gun
-- pointed up beside the head), so the bone's place in the drawn model is read from it once.
local LEFT_GUN = Matrix({{0.93993, 0.340809, 0.019503, 13.639176}, {-0.341074, 0.939956, 0.012274, -4.957559},
    {-0.014149, -0.018189, 0.999734, 2.777515}, {0, 0, 0, 1}})
local LEFT_ROOT = Matrix({{0.936043, -0.347663, 0.054347, -0.58765}, {-0.345922, -0.937453, -0.038999, -1.376027},
    {0.064506, 0.017705, -0.99776, -0.759269}, {0, 0, 0, 1}})
local WORLD_GUN_BONE = "tag_weapon"

-- the left world gun's place in the left hand's frame, read once per model
local function leftPlacement(gun)
    if gun.m_LeftPlacement then return gun.m_LeftPlacement end
    gun:SetPos(vector_origin)
    gun:SetAngles(angle_zero)
    gun:InvalidateBoneCache()
    gun:SetupBones()
    local tag = gun:LookupBone(WORLD_GUN_BONE)
    local tagMatrix = tag and gun:GetBoneMatrix(tag)
    local root = gun:GetBoneMatrix(0)
    local placement
    if tagMatrix then
        placement = LEFT_GUN * tagMatrix:GetInverseTR()
    else
        placement = LEFT_ROOT * (root and root:GetInverseTR() or Matrix())
    end
    gun.m_LeftPlacement = placement
    return placement
end

function SWEP:GetLeftWorldModel()
    return self.m_AkimboWorldLeft
end

-- the gun bone an attachment's model sits on: its mount's (the flash suppressor on tag_silencer), or for a bonemerged
-- one the tag it merges onto (MW2's silencer: GhostsAttachmentMounts att_iw4_silencer, on the muzzle mount's
-- tag_silencer)
local function partBone(self, attachment, source)
    if attachment.GhostsHiddenModel then return end
    if attachment.VElement then return attachment.VElement.Bone end
    local mounts = self.GhostsAttachmentMounts
    local own = mounts and mounts[attachment.ClassName]
    local kind = own and own.Bonemerge and attachment.GhostsMount and mounts[attachment.GhostsMount]
    if kind and kind.Bone then return kind.Bone end
    if IsValid(source) and source:IsEffectActive(EF_BONEMERGE) then
        local root = source:GetBoneName(0)
        if root and root ~= "" and root ~= "__INVALIDBONE__" then return root end
    end
end

-- Computes the target bone matrix on the left gun: uses lgun_<boneName> directly when present, or mirrors the right
-- gun's bone transform relative to j_gun onto lgun_j_gun (covers bonemerged/VElement sights without lgun_* tag twins).
local function resolveLeftMatrix(host, boneName, isViewModel)
    if not isViewModel then
        local bone = host:LookupBone(boneName)
        return bone and host:GetBoneMatrix(bone) or nil
    end
    local leftBone = host:LookupBone("lgun_" .. boneName)
    if leftBone then return host:GetBoneMatrix(leftBone) end
    local rightGun = host:LookupBone("j_gun")
    local leftGun = host:LookupBone("lgun_j_gun")
    local rightPart = host:LookupBone(boneName)
    if not rightGun or not leftGun or not rightPart then return nil end
    local mRightGun = host:GetBoneMatrix(rightGun)
    local mLeftGun = host:GetBoneMatrix(leftGun)
    local mRightPart = host:GetBoneMatrix(rightPart)
    if not mRightGun or not mLeftGun or not mRightPart then return nil end
    local inv = mRightGun:GetInverse()
    if not inv then return nil end
    return mLeftGun * (inv * mRightPart)
end

local function cleanupPartCopy(copy)
    if not IsValid(copy) then return end
    if IsValid(copy.mw_flashlightProjTexture) then copy.mw_flashlightProjTexture:Remove() end
    if IsValid(copy.mw_flashlightParticle) then copy.mw_flashlightParticle:StopEmissionAndDestroyImmediately() end
    copy:Remove()
end

-- A copy of one of the right gun's attachment models at the same place on the left gun: on the bone's lgun_ twin on
-- the viewmodel, on the left world gun's own bone in third person. key: which copy (per slot and view).
local function drawPartCopy(self, key, source, host, boneName, flags, isViewModel)
    local copies = self.m_AkimboLeftParts
    if not copies then
        copies = {}
        self.m_AkimboLeftParts = copies
        self:CallOnRemove("mwc_akimbo_parts", function()
            for _, copy in pairs(copies) do
                cleanupPartCopy(copy)
            end
        end)
    end
    local copy = copies[key]
    if not IsValid(source) or not boneName then
        cleanupPartCopy(copy)
        copies[key] = nil
        return nil
    end
    local matrix = resolveLeftMatrix(host, boneName, isViewModel)
    if not matrix then return nil end
    if not IsValid(copy) or copy:GetModel() ~= source:GetModel() then
        cleanupPartCopy(copy)
        copy = ClientsideModel(source:GetModel(), RENDERGROUP_VIEWMODEL)
        if not IsValid(copy) then return nil end
        copy:SetNoDraw(true)
        -- mg_base's attachment models' render mode: with the default one a copy failed the depth test against the gun
        -- it sits on (the EMC's, USER 2026-10-12)
        copy:SetRenderMode(RENDERMODE_ENVIROMENTAL)
        copies[key] = copy
    end
    copy:SetSkin(source:GetSkin())
    for i = 0, source:GetNumBodyGroups() - 1 do copy:SetBodygroup(i, source:GetBodygroup(i)) end
    -- a bonemerged part has its root on the bone: its local position is only where the engine parks the merged entity
    local pos, ang = matrix:GetTranslation(), matrix:GetAngles()
    if not source:IsEffectActive(EF_BONEMERGE) then
        pos, ang = LocalToWorld(source:GetLocalPos(), source:GetLocalAngles(), pos, ang)
    end
    copy:SetPos(pos)
    copy:SetAngles(ang)
    copy:InvalidateBoneCache()
    copy:SetupBones()
    copy:DrawModel(flags)
    return copy
end

-- the viewmodel's overlay pass (mg_viewmodel cl_render): the left gun's attachments
function SWEP:DrawAkimboViewModelParts(vm)
    local akimbo = self:IsAkimbo()
    for slot, attachment in pairs(self:GetAllAttachmentsInUse()) do
        local src = akimbo and attachment.m_Model or nil
        local bone = akimbo and partBone(self, attachment, src)
        local copy = drawPartCopy(self, "v" .. slot, src, vm, bone, nil, true)
        if akimbo and IsValid(copy) then
            if attachment.DoLaserRender then attachment:DoLaserRender(self, copy, true) end
            if attachment.DrawFlashlight then attachment:DrawFlashlight(self, copy, true) end
        end
    end
end

local cvWorldModel = GetConVar("mwc_debug_wmrender")

function SWEP:DrawAkimboWorldModel(flags)
    -- as mg_base draws the right one
    if not self:IsAkimbo() or cvWorldModel and cvWorldModel:GetInt() <= 0 then return end
    local owner = self:GetOwner()
    if not IsValid(owner) then return end
    local bone = owner:LookupBone("ValveBiped.Bip01_L_Hand")
    local hand = bone and owner:GetBoneMatrix(bone)
    if not hand then return end
    local gun = self.m_AkimboWorldLeft
    if not IsValid(gun) or gun:GetModel() ~= self.WorldModel then
        if IsValid(gun) then gun:Remove() end
        gun = ClientsideModel(self.WorldModel, RENDERGROUP_OPAQUE)
        if not IsValid(gun) then return end
        gun:SetNoDraw(true)
        self.m_AkimboWorldLeft = gun
        self:CallOnRemove("mwc_akimbo_world", function()
            if IsValid(gun) then gun:Remove() end
        end)
    end
    local placed = hand * leftPlacement(gun)
    gun:SetPos(placed:GetTranslation())
    gun:SetAngles(placed:GetAngles())
    gun:InvalidateBoneCache()
    gun:SetupBones()
    gun:DrawModel(flags)
    local isDepth = flags and (bit.band(flags, STUDIO_SSAODEPTHTEXTURE) ~= 0 or bit.band(flags, STUDIO_SHADOWDEPTHTEXTURE) ~= 0)
    for slot, attachment in pairs(self:GetAllAttachmentsInUse()) do
        local copy = drawPartCopy(self, "w" .. slot, attachment.m_TpModel, gun, partBone(self, attachment, attachment.m_TpModel), flags, false)
        if not isDepth and IsValid(copy) and attachment.DoLaserRender then
            attachment:DoLaserRender(self, copy, false)
        end
    end
end

-- GMod's HUD: the left magazine in the secondary ammo box
function SWEP:CustomAmmoDisplay()
    if not self:IsAkimbo() then return end
    return {Draw = true, PrimaryClip = self:Clip1(), PrimaryAmmo = self:Ammo1(), SecondaryAmmo = self:GetAkimboClip()}
end

-- the second gun in the left hand: its world gun, and its attachments on the viewmodel (mg_viewmodel's overlay pass,
-- after the gun and its own; in the customize menu too)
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
