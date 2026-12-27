AddCSLuaFile()

-- The behaviour every generated MW2 gun shares (CoDTools/mwc_mw2_batch_20261009 gen_lua.py writes each gun's own data
-- and includes this into its SWEP): the clip choices mg_base doesn't make itself, the parts MW2 shows or hides with an
-- attachment, and the optics that ride the gun's own tags.
--
-- * Clips (GetTranslatedAnimIndex; mg_base translates more than once, so each answer translates to itself): aimed shots
--   play the ADS fire clips, an empty gun raises on emptyRaiseTime ahead of the first and quick raises
--   (PM_Weapon_FinishWeaponChange, iw4mp 0x475140) and drops with its empty drop clip (PM_BeginWeaponChange 0x474D40:
--   the empty clip even on a quick drop, which keeps quickDropTime). With an underbarrel up, the quick raise and drop
--   (an offhand throw's) are the underbarrel's own and keep it up (mg_base drops underbarrel mode for any clip its table
--   doesn't map), and an empty launcher raises and drops on its weapon's empty timers.
-- * Clip sets: MW2 swaps a gun's whole set for an underbarrel, a grip, akimbo or the tactical knife. The gun's
--   GhostsAnimationSets hold them by the attachment's family (mwc_ghosts_attachments.ConfigureAnimations); the names
--   stay mg_base's, so a viewmodel replaying the name it recorded gets the new set's clip.
-- * Parts (SWEP.IW4Parts): {bodygroup = {Base = shown, [MW2 attachment] = shown}}, from the weapon files' hideTags
--   (each attachment's delta against the base file). The pack's other optics count as MW2's red dot, and a gun's own
--   optic part (IW4Parts[...].Optic) shows only for the MW2 attachment that shows it. An attachment of the pack's own
--   goes by its IW4PartName (the FAMAS's Alternate Iron Sights: alt_irons).
-- * The MW2 optics bonemerge onto the gun's own tags (SWEP.UniversalSightMounts entries without a Position): their
--   entries set only the eye.

local cachedBaseClass
local function BaseClass()
    if not cachedBaseClass then
        cachedBaseClass = weapons.GetStored("mwc_base")
    end
    return cachedBaseClass
end

-- the pack's attachment classes as MW2's attachment names (the weapon files' <weapon>_<attachment>_mp)
local IW4_ATTACHMENTS = {
    att_iw4_reddot = "reflex", att_iw4_acog = "acog", att_iw4_eotech = "eotech", att_iw4_thermal = "thermal",
    att_iw4_m203 = "gl", att_iw4_masterkey = "shotgun", att_iw4_heartbeat = "heartbeat",
    att_iw4_silencer = "silencer", att_iw4_grip = "grip", att_iw4_akimbo = "akimbo", att_iw4_tactical = "tactical",
    att_iw4_fmj = "fmj", att_iw4_xmags = "xmags", att_iw4_rof = "rof"
}
-- an attachment that isn't MW2's but does an MW2 attachment's job, by its mount kind
local IW4_ROLES = {optic = "reflex", grip = "grip", muzzle = "silencer"}

local EMPTY = {Draw = "Draw_Empty", Equip = "Draw_Empty", Draw_Quick = "Draw_Empty", Holster = "Holster_Empty",
    Holster_Quick = "Holster_Quick_Empty"}
local AIMED = {Fire = "Fire_Ads", Fire_Last = "Fire_Last_Ads", Rechamber = "Rechamber_Ads"}
local UNDERBARREL_QUICK = {Draw_Quick = "Underbarrel_Draw_Quick", Holster_Quick = "Underbarrel_Holster_Quick"}
local UNDERBARREL_EMPTY = {
    Underbarrel_Idle = "Underbarrel_Idle_Empty", Underbarrel_Off = "Underbarrel_Off_Empty",
    Underbarrel_Sprint_In = "Underbarrel_Sprint_In_Empty", Underbarrel_Sprint_Loop = "Underbarrel_Sprint_Loop_Empty",
    Underbarrel_Sprint_Out = "Underbarrel_Sprint_Out_Empty",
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
        if empty and not (self.m_bInMeleeQuickRaise and index == "Underbarrel_Draw_Quick")
            and animations[empty] and self:Clip2() <= 0 then
            return empty
        end
        return index
    end
    local aimed = AIMED[index]
    if aimed and animations[aimed] and self:GetAimDelta() > 0.5 then index = aimed end
    local empty = EMPTY[index]
    if empty and not (self.m_bInMeleeQuickRaise and index == "Draw_Quick")
        and animations[empty] and self:Clip1() <= 0 then
        return empty
    end
    return index
end

-- No aiming down sights for a weapon file with aimDownSight 0 (the Ranger), and none for akimbo, which fires the
-- left gun on the aim button (mwc_iw4/akimbo.lua)
function SWEP:CanAim()
    if self.IW4NoAds or self.IsAkimbo ~= nil and self:IsAkimbo() then return false end
    if self.LauncherCanAim and not self:LauncherCanAim() then return false end
    return BaseClass().CanAim(self)
end

-- Whether the gun is in its underbarrel's clips, the raise and the putaway included (UsingUnderbarrel covers neither)
local function inUnderbarrelClips(weapon)
    if weapon:HasFlag("UsingUnderbarrel") then return true end
    local vm = weapon:GetViewModel()
    return IsValid(vm) and isstring(vm.m_LastSequenceIndex) and string.StartWith(vm.m_LastSequenceIndex, "Underbarrel_")
end

-- The ADS clip set: an optic's (mg_base's choice by the sight), else the one of an attachment that swaps the gun's
-- clips where its game gives it its own raise (the tactical knife's knife hand, a grip's, WaW's scopes, which are part
-- of the gun and carry no reticle to be a sight by), else the gun's own. WaW's rifle grenade has its clips made for the
-- plain rifle, so there the scope's set is left out.
function SWEP:GetAdsMotion()
    local sight, underbarrel = self:GetSight(), inUnderbarrelClips(self)
    if self.m_CachedAdsMotionValid and self.m_CachedAdsMotionSight == sight
        and self.m_CachedAdsMotionUnderbarrel == underbarrel then
        return self.m_CachedAdsMotion
    end

    local result
    local motions = self.AdsMotions
    if motions ~= nil and sight == nil then
        for _, attachment in pairs(self:GetAllAttachmentsInUse()) do
            local own = IW4_ATTACHMENTS[attachment.ClassName] or attachment.AdsMotion
            if own and motions[own] and not (underbarrel and attachment.Category == "Sights") then
                result = motions[own]
                break
            end
        end
    end
    if result == nil then
        result = BaseClass().GetAdsMotion(self)
    end

    self.m_CachedAdsMotionSight = sight
    self.m_CachedAdsMotionUnderbarrel = underbarrel
    self.m_CachedAdsMotionValid = true
    self.m_CachedAdsMotion = result
    return result
end

function SWEP:GetIdleAnimation()
    if self:HasFlag("Sprinting") then
        if self:HasFlag("UsingUnderbarrel") then return "Underbarrel_Sprint_Loop" end
        return "Sprint_Loop"
    end
    if self:HasFlag("UsingUnderbarrel") then return "Underbarrel_Idle" end
    return "Idle"
end

-- the MW2 attachments in use, as MW2's names ({reflex = true, gl = true, ...}), and whether one is a gun-own optic's
local function iw4Attachments(self)
    local out = {}
    for _, attachment in pairs(self:GetAllAttachmentsInUse()) do
        local name = IW4_ATTACHMENTS[attachment.ClassName] or attachment.IW4PartName
        if not name then
            name = attachment.Reticle ~= nil and "optic" or IW4_ROLES[attachment.GhostsMount or ""]
        end
        if name then out[name] = true end
    end
    return out
end

-- a part's visibility with these attachments: the base state, then each attachment's change (a part MW2 changes with
-- more than one attachment takes the last change; MW2's files never disagree there)
local function partShown(rule, fitted)
    local shown = rule.Base
    for name in pairs(fitted) do
        local own = rule[name]
        if name == "optic" then
            -- another game's optic: the irons fold and the rails show as for MW2's red dot, a gun's own optic stays off
            if rule.Optic then
                own = nil
            else
                own = rule.reflex
                if own == nil then own = rule.acog end
                if own == nil then own = rule.eotech end
            end
        end
        if own ~= nil then shown = own end
    end
    return shown
end

function SWEP:UpdateIW4Parts()
    local parts = self.IW4Parts
    if not parts then return end
    local fitted = iw4Attachments(self)
    for name, rule in pairs(parts) do
        self:DoBodygroup(name, partShown(rule, fitted) == rule.Base and 0 or 1)
    end
end

-- The clip set the attachments call for (a viewmodel posed from the old set is posed again when it changes)
function SWEP:IW4ClipSet()
    local families = {}
    for _, attachment in pairs(self:GetAllAttachmentsInUse()) do
        local family = attachment.GhostsFamily
        if family and self.GhostsAnimationSets and self.GhostsAnimationSets[family] then
            families[#families + 1] = family
        end
    end
    table.sort(families)
    return table.concat(families, "+")
end

-- After each attachment is applied (idempotent): the parts, the aim of the sight in use and the akimbo gun
function SWEP:PostAttachment(attachment)
    self.m_CachedAdsMotionValid = nil
    self:UpdateIW4Parts()
    if self.UpdateAkimbo then self:UpdateAkimbo() end
    -- the stored aim is the irons' (MW2's tilt at the end of the gun's own ads_up); an optic aims as its own raise ends
    -- (level for every MW2 optic clip), the gun's own optics from their mount entries
    if attachment.Reticle then
        local mount = self.UniversalSightMounts and self.UniversalSightMounts[attachment.ClassName]
        self.ViewModelOffsets.Aim.Angles = mount and mount.AimAngles and Angle(mount.AimAngles) or Angle()
    end
end

-- MW2 hides the weapon models a gun carries itself: an attachment whose model the gun has as its own part (the AK's
-- GP-25 for the launcher, a gun's own grip or optic) shows that part instead of its model
function SWEP:IW4OwnsPart(attachment)
    local own = self.IW4OwnParts
    return own ~= nil and own[attachment.ClassName] == true
end

function SWEP:SetupDataTables()
    BaseClass().SetupDataTables(self)
    -- the Masterkey's reload interrupt, predicted (att_iw4_masterkey's reload task), and the gun's own segmented
    -- reload's (below)
    self:CustomNetworkVar("Bool", "UnderbarrelInterrupt")
    self:CustomNetworkVar("Bool", "ReloadInterrupt")
    if self.SetupAkimboDataTables then self:SetupAkimboDataTables() end
    if self.SetupLauncherDataTables then self:SetupLauncherDataTables() end
end

-- MW2's segmented reload (a weapon file's segmentedReload: the SPAS-12, M1014, Model 1887 and Striker), in place of
-- mg_base's loop reload (same task name, so it replaces it): a start that loads a shell (reloadStartAdd, at
-- reloadStartAddTime), a loop per shell (reloadTime, the shell at reloadAddTime or the loop's end where that's
-- shorter: 0x4749C0) and an end (reloadEndTime, the action worked). The trigger interrupts it as MW2's does
-- (PM_Weapon_CheckForReload 0x4777B0, the start's and the loop's ends 0x4774C0 / 0x477630; the Masterkey's rules,
-- att_iw4_masterkey):
-- * a fresh pull marks it interrupted, in the start only once 40% of it has run; a trigger held as the start or a loop
--   ends does too;
-- * the phase that's running finishes and loads its shell; an interrupted start goes to the end once a shell is in
--   (otherwise to a loop that's interrupted from the outset), an interrupted loop goes to the end;
-- * the end always plays out, and a trigger still held as it finishes fires then (the end clears MW2's semi-automatic
--   release flag, 0x4779F0).
-- SWEP.IW4SegmentedReload = {Start = {Time, Add (nil: no shell)}, Loop = {Time, Add}, End = {Time}}
local START_INTERRUPT_FRACTION = 0.4
local START, LOOP, END = "Reload_Start", "Reload_Loop", "Reload_End"

local function infiniteReserve(wpn)
    return game.GetAmmoMax(wpn:GetPrimaryAmmoType()) == -2
end

local function canLoad(wpn)
    return wpn:Clip1() < wpn:GetMaxClip1() and (infiniteReserve(wpn) or wpn:Ammo1() > 0)
end

-- one phase: its clip, and when its shell goes in (nil: none). Sleight of Hand runs it faster (mwc_perks).
local function startPhase(wpn, seq, phase)
    local rate = mwc_perks.AnimRate(wpn, seq)
    wpn:PlayViewModelAnimation(seq)
    wpn:SetNextReloadSeq(seq)
    wpn:SetNextPrimaryFire(CurTime() + phase.Time / rate)
    if phase.Add then
        wpn:SetNextSecondaryFire(CurTime() + math.min(phase.Add, phase.Time) / rate)
        wpn:RemoveFlag("MagInserted")
    else
        wpn:AddFlag("MagInserted")
    end
end

local function startFraction(wpn, phase)
    return 1 - (wpn:GetNextPrimaryFire() - CurTime()) * mwc_perks.AnimRate(wpn, START) / phase.Time
end

local function segmentedReloadTask(phases)
    local task = {Name = "Reload", Flag = "Reloading", Priority = 4, bCanAim = true, bCanBipod = true}

    function task:CanBeSet(wpn)
        return canLoad(wpn) and CurTime() >= wpn:LastShootTime() + 0.2 and not wpn:HasFlag("Reloading")
    end

    function task:OnSet(wpn)
        wpn:PlayerGesture(GESTURE_SLOT_ATTACK_AND_RELOAD, wpn.HoldTypes[wpn:GetCurrentHoldType()].Reload)
        wpn:SetReloadInterrupt(false)
        startPhase(wpn, START, phases.Start)
    end

    function task:Think(wpn)
        local owner = wpn:GetOwner()
        if not wpn:HasFlag("MagInserted") and CurTime() >= wpn:GetNextSecondaryFire() then
            if canLoad(wpn) then
                wpn:SetClip1(wpn:Clip1() + 1)
                if not infiniteReserve(wpn) then owner:SetAmmo(wpn:Ammo1() - 1, wpn:GetPrimaryAmmoType()) end
            end
            wpn:AddFlag("MagInserted")
        end

        local phase = wpn:GetNextReloadSeq()
        if owner:KeyPressed(IN_ATTACK) and (phase == LOOP or phase == START
            and startFraction(wpn, phases.Start) > START_INTERRUPT_FRACTION) then
            wpn:SetReloadInterrupt(true)
        end

        if CurTime() < wpn:GetNextPrimaryFire() then return false end
        if phase == END then
            -- the end works the action: chambered
            wpn:AddFlag("Rechambered")
            wpn:SetRoundsUntilRechamber(0)
            if owner:KeyDown(IN_ATTACK) and wpn:Clip1() > 0 then
                -- while tasks tick, TrySetTask hands over without the priority check
                wpn:TrySetTask("PrimaryFire")
            end
            return true
        end
        if owner:KeyDown(IN_ATTACK) then wpn:SetReloadInterrupt(true) end
        if not canLoad(wpn) or wpn:GetReloadInterrupt() and (phase == LOOP or wpn:Clip1() > 0) then
            startPhase(wpn, END, phases.End)
        else
            startPhase(wpn, LOOP, phases.Loop)
        end
        return false
    end

    return task
end

-- After every build (BuildCustomizedGun's last step, after mwc_ghosts_attachments.ConfigureAnimations has swapped the
-- clip set in): the segmented reload (a build starts from the class's tasks, so it goes on each time), and a viewmodel
-- posed from the old clip set posed again from the new one (the customize menu)
function SWEP:IW4AfterBuild()
    if self.IW4SegmentedReload then
        self:RegisterTask(segmentedReloadTask(self.IW4SegmentedReload))
    end
    if self.LauncherAfterBuild then self:LauncherAfterBuild() end
    if SERVER then return end
    -- the weapon's first build runs from Initialize, where the networked viewmodel can be valid before its scripted
    -- side is up (no UpdateAnimation yet) and has posed nothing to redo
    local vm = self:GetViewModel()
    if not IsValid(vm) or vm.UpdateAnimation == nil or not isstring(vm.m_LastSequenceIndex) then return end
    local set = self:IW4ClipSet()
    if vm.m_IW4ClipSet ~= set then
        vm.m_IW4ClipSet = set
        vm:UpdateAnimation()
    end
end

SWEP.IW4Gun = true

hook.Add("OnBuildCustomizedGun", "MWC_IW4_Gun", function(weapon)
    if weapon.IW4Gun and weapon.IW4AfterBuild then weapon:IW4AfterBuild() end
end)

function SWEP:Think()
    BaseClass().Think(self)
    if self.AkimboThink then self:AkimboThink() end
    if self.LauncherThink then self:LauncherThink() end
end

if SERVER then return end

require("mwc_slidelock")

-- mg_viewmodel's BuildBonePositions callback, while the viewmodel draws: akimbo's left gun (mwc_iw4/akimbo.lua), then
-- the slide lock of a gun with SWEP.SlideLock (USER 2026-10-19: the slide locks back on an empty magazine, as a real
-- pistol's does; mwc_slidelock)
function SWEP:BuildViewModelBonePositions(vm, numbones)
    if self.BuildAkimboBonePositions then self:BuildAkimboBonePositions(vm, numbones) end
    local lock = self.SlideLock
    if not lock then return end
    mwc_slidelock.Hold(vm, lock, lock.Bone, self:Clip1(), vm:GetSequenceName(vm:GetSequence()), vm:GetCycle())
end

-- MW2 moves only the bones a clip keys, so a bone a clip leaves out stays where the last clip that keyed it put it: the
-- USP's slide locks back on its last shot and stays back through the idle, the raise and the sprint, which never key
-- it. Source plays every bone in every clip, so the gun holds them itself. SWEP.IW4HeldBones = {bone = {[sequence] =
-- the offset from rest it ends on}} lists the sequences that key each bone (gen_lua.py, from the casts); any other
-- sequence keeps the last offset. The viewmodel calls this once a frame. (A belt-fed gun's running-out belt is the
-- base's SWEP.AmmoBelt, mg_viewmodel.)
function SWEP:SetPoseParameters(vm)
    BaseClass().SetPoseParameters(self, vm)
    local held = self.IW4HeldBones
    if not held then return end
    local sequence = vm:GetSequenceName(vm:GetSequence())
    vm.m_IW4HeldBones = vm.m_IW4HeldBones or {}
    for bone, ends in pairs(held) do
        local index = vm:LookupBone(bone)
        if index then
            local offset = ends[sequence]
            if offset then vm.m_IW4HeldBones[bone] = offset end
            vm:ManipulateBonePosition(index, offset and vector_origin or vm.m_IW4HeldBones[bone] or vector_origin)
        end
    end
end

-- the 300x152 weapon art sits unscaled at the texture's top left; SWEP.IW4Icon = {material, x0, y0, x1, y1}
function SWEP:DrawWeaponSelection(x, y, width, height, alpha)
    local icon = self.IW4Icon
    if not icon then return end
    local u0, v0, u1, v1 = icon[2] / 512, icon[3] / 256, icon[4] / 512, icon[5] / 256
    local aspect = (icon[4] - icon[2]) / (icon[5] - icon[3])
    local w = math.min(width - 12, (height - 12) * aspect)
    local h = w / aspect
    surface.SetMaterial(icon[1])
    surface.SetDrawColor(255, 255, 255, alpha)
    surface.DrawTexturedRectUV(x + (width - w) * 0.5, y + (height - h) * 0.5, w, h, u0, v0, u1, v1)
end
