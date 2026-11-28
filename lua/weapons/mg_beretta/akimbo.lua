AddCSLuaFile()

-- MW2's akimbo M9 (beretta_akimbo_mp; the Akimbo attachment, att_iw4_akimbo, sets SWEP.Akimbo). mg_base has no dual
-- wield, so the M9 carries its own, built like the EMC's (mg_emc/akimbo.lua) on MW2's rules (iw4mp.exe):
-- * MW2 draws dual wield as two whole viewmodels, each playing its hand's clip set (idleAnimR / idleAnimL ...) and
--   parking the other arm out of view. The viewmodel's "akimbo" bodygroup is a second M9 on lgun_* bones (CoDTools
--   mwc_mw2_batch_20261009, build_vm's akimbo option). mg_base plays the right hand's set through the animation table
--   (Akimbo_*); the left hand's (akimbo_l_*) runs on a hidden copy of the model, and its left side is copied over
--   every frame. Both sets hold tag_torso still, so the left arm keeps its own clip's pose.
-- * Both hands raise, drop and sprint together on one timer (PM_Weapon_FinishWeaponChange 0x475140,
--   PM_BeginWeaponChange 0x474D40, the sprint raise 0x476C90), so the left clip follows the right one's cycle.
-- * Otherwise each hand runs its own state (PM_Weapon's per-hand timers, 0x4779F0). The left trigger is the aim button
--   (0x475A20; there is no aiming down sights), with its own magazine and fire timer.
-- * PM_Weapon_CheckForReload (0x4777B0) reloads a hand on the reload key when it has room and rounds to take
--   (0x475520). It also reloads a hand whose magazine is dry once that hand isn't firing or sprinting
--   (mgbase_autoreload, as for the right gun). The rounds go in at reloadAddTime (0x4749C0), and the hand is free at
--   reloadTime, or reloadEmptyTime when its magazine is empty (0x474AE0). Sleight of Hand speeds both up (mwc_perks).
-- * A sprint sends both hands to the sprint raise (0x476C90). A weapon change or an offhand throw gives the left hand
--   its drop timer (0x474D40, 0x477F10). Each of these ends a left reload. The right hand's reload is mg_base's own
--   Reload task.
-- * The second world gun is the right one mirrored onto the left hand (holdtype duel).
--
-- SWEP fields and network vars are set up here; mg_beretta/shared.lua calls the hooks (SetupDataTables, Think,
-- PostAttachment, the animation translation and the draw passes).

SWEP.Akimbo = false

-- mg_base's animation names -> the akimbo set (animations.lua). Idempotent: translated names map to themselves.
-- beretta_akimbo_mp's last shot is the plain fire clip (lastShotAnimR).
SWEP.AkimboAnimations = {
    Idle = "Akimbo_Idle", Fire = "Akimbo_Fire", Fire_Last = "Akimbo_Fire",
    Reload = "Akimbo_Reload", Reload_Empty = "Akimbo_Reload_Empty",
    Equip = "Akimbo_Equip", Draw = "Akimbo_Draw", Draw_Quick = "Akimbo_Draw_Quick",
    Holster = "Akimbo_Holster", Holster_Quick = "Akimbo_Holster_Quick",
    Sprint_In = "Akimbo_Sprint_In", Sprint_Loop = "Akimbo_Sprint_Loop", Sprint_Out = "Akimbo_Sprint_Out",
    Super_Sprint_In = "Akimbo_Sprint_In", Super_Sprint_Loop = "Akimbo_Sprint_Loop",
    Super_Sprint_Out = "Akimbo_Sprint_Out",
    Inspect = "Akimbo_Still", Jog_Out = "Akimbo_Still", Jump = "Akimbo_Still", Land = "Akimbo_Still",
    Ads_In = "Akimbo_Still", Ads_Out = "Akimbo_Still"
}

-- With the right gun's magazine empty, MW2 raises on emptyRaiseTime ahead of the first and quick raises (0x475140),
-- and a drop that isn't quick takes emptyDropTime (0x474D40).
local AKIMBO_EMPTY = {Akimbo_Draw = "Akimbo_Draw_Empty", Akimbo_Equip = "Akimbo_Draw_Empty",
    Akimbo_Draw_Quick = "Akimbo_Draw_Empty", Akimbo_Holster = "Akimbo_Holster_Empty"}

-- The left hand's reload, by AkimboReloadKind: its clip and frame count; when the rounds go in and when the hand is
-- free (beretta_akimbo_mp's reloadAddTime and reloadTime / reloadEmptyTime, in seconds); the right hand's animation
-- whose perk rate it shares; and its Foley, the clip's weap_m9_*_plr notetracks as {frame, sound}.
local LEFT_RELOADS = {
    {clip = "akimbo_l_reload", frames = 69, add = 1.2, time = 1.629, anim = "Akimbo_Reload",
        marks = {{4, "clipout"}, {36, "clipin"}}},
    {clip = "akimbo_l_reload_empty", frames = 88, add = 1.2, time = 1.917, anim = "Akimbo_Reload_Empty",
        marks = {{4, "clipout"}, {42, "clipin"}, {67, "chamber"}}}
}

-- what the left gun can't fire or start a reload through
local BLOCKING_FLAGS = {"Sprinting", "Drawing", "Holstering", "Customizing", "Inspecting", "Meleeing", "Lowered",
    "Offhanding"}
-- what ends a left reload that's running
local CANCELLING_FLAGS = {"Sprinting", "Drawing", "Holstering", "Offhanding"}
-- IW's dry fire (mwc_dryfire): a pull on an empty magazine that won't be reloaded clicks, and the hand waits this long
local DRY_FIRE_REPEAT = 0.5

function SWEP:IsAkimbo()
    return self.Akimbo == true
end

function SWEP:GetAkimboAnimation(index)
    index = self.AkimboAnimations[index] or index
    if AKIMBO_EMPTY[index] and self:Clip1() <= 0 then return AKIMBO_EMPTY[index] end
    return index
end

function SWEP:SetupAkimboDataTables()
    self:CustomNetworkVar("Int", "AkimboClip")
    self:CustomNetworkVar("Float", "AkimboNextFire")
    self:CustomNetworkVar("Float", "AkimboShotTime")
    self:CustomNetworkVar("Float", "AkimboReloadStart")
    self:CustomNetworkVar("Int", "AkimboReloadKind")
    self:CustomNetworkVar("Bool", "AkimboLeftInserted")
    self:CustomNetworkVar("Bool", "AkimboReloading")
end

-- After each attachment is applied: the left gun shown, both guns on MW2's akimbo shot, and the left magazine loaded
-- the first time akimbo goes on (a spawned gun comes with both loaded). The shot is beretta_akimbo_mp's
-- fireSoundPlayerAkimbo, suppressed or not: the single gun's take pitched lower, without its mechanism layer.
-- Idempotent: this runs once per attachment in use.
function SWEP:UpdateAkimbo()
    local akimbo = self:IsAkimbo()
    self:DoBodygroup("akimbo", akimbo and 1 or 0)
    if akimbo then
        local silenced = self.Primary.Sound == self.SuppressedSound
            or self.Primary.Sound == self.AkimboSuppressedSound
        self.Primary.Sound = silenced and self.AkimboSuppressedSound or self.AkimboSound
        self.Primary.TrailingSound = nil
    end
    if SERVER and akimbo and not self.m_bAkimboLoaded then
        self.m_bAkimboLoaded = true
        self:SetAkimboClip(self:GetMaxClip1())
    end
end

-- whether one of the flags holds the left hand; with mg_base's sprint reloads (mgbase_sv_sprintreloads, as for the
-- right gun) a sprint doesn't stop a reload starting or running
local function hasAny(self, flags, forReload)
    local sprintReloads = GetConVar("mgbase_sv_sprintreloads")
    local throughSprint = forReload and sprintReloads ~= nil and sprintReloads:GetBool()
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
    if self:GetAkimboReloading() or hasAny(self, BLOCKING_FLAGS, true) or not canReloadLeft(self) then return false end
    if owner:KeyDown(IN_RELOAD) then return true end
    return self:GetAkimboClip() <= 0 and CurTime() >= self:GetAkimboNextFire()
        and owner:GetInfoNum("mgbase_autoreload", 1) >= 1
end

-- the left reload's time so far, at Sleight of Hand's rate
local function leftReloadElapsed(self, kind)
    return (CurTime() - self:GetAkimboReloadStart()) * mwc_perks.AnimRate(self, kind.anim)
end

-- The left reload's Foley, the way mg_viewmodel runs an animation's Events: once per real start, on timers that a new
-- or cancelled left reload drops. The clip plays over the reload's time, as MW2 scales it (0x4B2340).
local function playLeftFoley(self, kind)
    if not IsFirstTimePredicted() and not game.SinglePlayer() then return end
    self.m_AkimboFoleyBatch = (self.m_AkimboFoleyBatch or 0) + 1
    local batch = self.m_AkimboFoleyBatch
    -- the owner's client plays its own copy (SWEP:DoSound)
    local predicted = self:IsOwnerPredicted()
    local secondsPerFrame = kind.time / kind.frames / mwc_perks.AnimRate(self, kind.anim)
    for _, mark in ipairs(kind.marks) do
        local foley = Sound("mwc_beretta." .. mark[2])
        local delay = mark[1] * secondsPerFrame
        if delay <= 0 then
            self:DoSound(foley, predicted)
        else
            timer.Simple(delay, function()
                if IsValid(self) and self.m_AkimboFoleyBatch == batch then self:DoSound(foley, predicted) end
            end)
        end
    end
end

local function cancelLeftReload(self)
    self:SetAkimboReloading(false)
    self.m_AkimboFoleyBatch = (self.m_AkimboFoleyBatch or 0) + 1
end

-- the left hand's reload starting: the empty one if its magazine is
local function startLeftReload(self)
    local kindIndex = self:GetAkimboClip() <= 0 and 2 or 1
    self:SetAkimboReloadKind(kindIndex)
    self:SetAkimboReloadStart(CurTime())
    self:SetAkimboLeftInserted(false)
    self:SetAkimboReloading(true)
    playLeftFoley(self, LEFT_RELOADS[kindIndex])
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

-- the left reload running: the rounds go in at the add time, the hand is free at the reload time
local function leftReloadThink(self, owner)
    local kind = LEFT_RELOADS[self:GetAkimboReloadKind()]
    if not kind then
        self:SetAkimboReloading(false)
        return
    end
    local elapsed = leftReloadElapsed(self, kind)
    if not self:GetAkimboLeftInserted() and elapsed >= kind.add then insertLeft(self, owner) end
    if elapsed >= kind.time then self:SetAkimboReloading(false) end
end

-- an empty left magazine with nothing the hand will reload from (mwc_dryfire's rule for the right gun)
local function leftDry(self, owner)
    return self:GetAkimboClip() <= 0 and (self:Ammo1() <= 0 or owner:GetInfoNum("mgbase_autoreload", 1) < 1)
end

-- one round from the left gun, the way mg_base's PrimaryFire task fires the right one
local function fireLeft(self, owner)
    local clip = self:GetAkimboClip() - 1
    self:SetAkimboClip(clip)
    self:SetAkimboNextFire(CurTime() + self:GetPrimaryDelay())
    self:SetAkimboShotTime(CurTime())
    -- the reload waits 0.2 s after either gun's shot
    self:SetLastShootTime(CurTime())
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
    self:DoEjection("eject_le")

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

-- every tick (predicted): the left hand's reload, then the left trigger
function SWEP:AkimboThink()
    if not self:IsAkimbo() then return end
    local owner = self:GetOwner()
    if not IsValid(owner) or not owner:IsPlayer() then return end
    if self:GetAkimboReloading() then
        if hasAny(self, CANCELLING_FLAGS, true) then
            cancelLeftReload(self)
        else
            leftReloadThink(self, owner)
        end
    end
    if wantsLeftReload(self, owner) then startLeftReload(self) end

    local pull = self.Primary.Automatic and owner:KeyDown(IN_ATTACK2) or owner:KeyPressed(IN_ATTACK2)
    if not pull or CurTime() < self:GetAkimboNextFire() or self:GetAkimboReloading()
        or hasAny(self, BLOCKING_FLAGS) then
        return
    end
    if self:GetAkimboClip() > 0 then
        fireLeft(self, owner)
    elseif leftDry(self, owner) then
        self:SetAkimboNextFire(CurTime() + DRY_FIRE_REPEAT)
        mwc_dryfire.Play(self)
    end
end

-- The left hand's weapon state, named as the mg_base task the right hand would be running for it: its shot until the
-- fire time, its reload. IW4 Player Mechanics reads it beside the right hand's task, as MW2's pmove reads both hands'
-- weapon states (a shot stops a prone crawl, a reload keeps the gun's crawl position).
function SWEP:GetLeftHandTask()
    if not self:IsAkimbo() then return end
    if self:GetAkimboReloading() then return "Reload" end
    local since = CurTime() - self:GetAkimboShotTime()
    if since >= 0 and since < self:GetPrimaryDelay() then return "PrimaryFire" end
end

if SERVER then return end

require("mwc_slidelock")

-- The left layer

-- each bone of the left side: the left arm's joints, its ValveBiped helpers and the left gun's bones, as {index,
-- parent} in bone order (parents first), per model
local leftBones = {}
-- the clips the left hand plays at the right hand's cycle: both hands raise, drop and sprint on one timer
local SHARED = {pullout = true, putaway = true, sprint_in = true, sprint_loop = true, sprint_out = true}
-- the left shot's clip (lastShotAnimL is the same one); shots play at their own rate
local LEFT_FIRE = "akimbo_l_fire"

local function leftSide(vm)
    local model = vm:GetModel()
    local list = leftBones[model]
    if list then return list end
    list = {}
    for i = 0, vm:GetBoneCount() - 1 do
        local name = vm:GetBoneName(i)
        if string.find(name, "_le$") or string.find(name, "_le_", 1, true) or string.sub(name, 1, 5) == "lgun_"
            or string.find(name, "^ValveBiped%.Bip01_L_") then
            list[#list + 1] = {i, vm:GetBoneParent(i)}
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

-- the left hand's clip and cycle: its own reload, else the right hand's raise, drop or sprint at the same point, else
-- its own last shot or its idle
local function leftClip(self, vm, helper)
    if self:GetAkimboReloading() then
        local kind = LEFT_RELOADS[self:GetAkimboReloadKind()] or LEFT_RELOADS[1]
        return kind.clip, math.min(leftReloadElapsed(self, kind) / kind.time, 1)
    end
    local action = string.match(vm:GetSequenceName(vm:GetSequence()) or "", "^akimbo_r_(.+)$")
    if not action then return "akimbo_l_idle", 0 end
    if SHARED[action] then return "akimbo_l_" .. action, vm:GetCycle() end
    local length = helper:SequenceDuration(helper:LookupSequence(LEFT_FIRE))
    local since = CurTime() - self:GetAkimboShotTime()
    if since >= 0 and length > 0 and since < length then return LEFT_FIRE, since / length end
    return "akimbo_l_idle", 0
end

-- The left gun's attachments and the bones they sit on (build_vm: each "<name>_le" on its lgun_ bone, unrotated). The
-- engine's GetAttachment still reads them where the right hand's clip parks the left gun, so the flashes, tracers and
-- shells read these bones instead (mwc_utils.MovedAttachmentBone).
local LEFT_ATTACHMENT_BONES = {muzzle_le = "lgun_tag_flash", eject_le = "lgun_tag_brass", weapon_le = "lgun_j_gun"}

-- the left side from the left layer, as locals on the viewmodel's parents, then the left gun's slide lock on its own
-- magazine (mwc_slidelock)
local function buildLeftSide(self, vm)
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
        local own, parent = helper:GetBoneMatrix(bone[1]), helper:GetBoneMatrix(bone[2])
        local base = vm:GetBoneMatrix(bone[2])
        if own and parent and base then
            vm:SetBoneMatrix(bone[1], base * parent:GetInverseTR() * own)
        end
    end
    mwc_slidelock.Hold(vm, self.SlideLock, self.SlideLock.LeftBone, self:GetAkimboClip(), clip, cycle)
end

-- mg_viewmodel's BuildBonePositions callback, while the viewmodel draws: akimbo's left side, then the right (or only)
-- gun's slide lock (USER 2026-10-19: the slide locks back on an empty magazine, as a real pistol's does)
function SWEP:BuildViewModelBonePositions(vm, numbones)
    if self:IsAkimbo() then buildLeftSide(self, vm) end
    local lock = self.SlideLock
    mwc_slidelock.Hold(vm, lock, lock.Bone, self:Clip1(), vm:GetSequenceName(vm:GetSequence()), vm:GetCycle())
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

-- A copy of one of the right gun's attachment models at the same place on the left gun: on the bone's lgun_ twin on
-- the viewmodel, on the left world gun's own bone in third person. key: which copy (per slot and view).
local function drawPartCopy(self, key, source, host, boneName, flags, isViewModel)
    local copies = self.m_AkimboLeftParts
    if not copies then
        copies = {}
        self.m_AkimboLeftParts = copies
        self:CallOnRemove("mwc_akimbo_parts", function()
            for _, copy in pairs(copies) do
                if IsValid(copy) then copy:Remove() end
            end
        end)
    end
    local copy = copies[key]
    if not IsValid(source) or not boneName then
        if IsValid(copy) then copy:Remove() end
        copies[key] = nil
        return
    end
    local matrix = resolveLeftMatrix(host, boneName, isViewModel)
    if not matrix then return end
    if not IsValid(copy) or copy:GetModel() ~= source:GetModel() then
        if IsValid(copy) then copy:Remove() end
        copy = ClientsideModel(source:GetModel(), RENDERGROUP_VIEWMODEL)
        if not IsValid(copy) then return end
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
end

-- the viewmodel's overlay pass (mg_viewmodel cl_render): the left gun's attachments
function SWEP:DrawAkimboViewModelParts(vm)
    local akimbo = self:IsAkimbo()
    for slot, attachment in pairs(self:GetAllAttachmentsInUse()) do
        local src = akimbo and attachment.m_Model or nil
        local bone = akimbo and partBone(self, attachment, src)
        drawPartCopy(self, "v" .. slot, src, vm, bone, nil, true)
    end
end

local cvWorldModel = GetConVar("mgbase_debug_wmrender")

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
    for slot, attachment in pairs(self:GetAllAttachmentsInUse()) do
        drawPartCopy(self, "w" .. slot, attachment.m_TpModel, gun, partBone(self, attachment, attachment.m_TpModel), flags, false)
    end
end

-- GMod's HUD: the left magazine in the secondary ammo box
function SWEP:CustomAmmoDisplay()
    if not self:IsAkimbo() then return end
    return {Draw = true, PrimaryClip = self:Clip1(), PrimaryAmmo = self:Ammo1(), SecondaryAmmo = self:GetAkimboClip()}
end
