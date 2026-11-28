-- Modern Warfare 2's offhand: grenades and equipment used without leaving the gun, from iw4mp.exe (x86 IDA,
-- CoDTools/RE/iw4mp.i64). PM_Weapon's offhand states, timed by the item's WeaponDef and the gun's quick drop / raise:
--   CheckForOffHand 0x478140  the lethal (FRAG) or tactical (OFFHAND) button pressed; not on a turret or in a vehicle
--                             (eFlags 0xC00 / 0x100000), not sprinting (pm_flags 0x4000: the press ends the sprint
--                             first, PM_SprintEndingButtons), not already in states 16-20; whatever else the gun is
--                             doing is cut (a reload, a melee). An item with nothing left but a detonator still starts
--                             (C4). Straight to PREPARE while the gun is coming back up (END), otherwise INIT.
--   throwback 0x4780F0        the lethal button held while a live grenade is under the cursor (MWC_OffhandThrowback):
--                             it's picked up (event 50, 0x51BBC0) with the fuse it has left, always through INIT
--   16 INIT 0x477F10          the gun's quickDropTime and quick drop anim (no gun: 100 ms), out of ADS; a throwing
--                             knife skips it
--   17 PREPARE 0x4765B0       iHoldFireTime and the pin pull (holdFireAnim, event 48); a thrown-back grenade plays
--                             altRaiseAnim; a detonator with nothing to throw goes to DETONATE instead
--   18 HOLD 0x4766D0          the fuse is set to fuseTime; held while either grenade button is down (0x478010)
--   19 FIRE 0x478010          iFireTime, the throw at iFireDelay (0x476720, event 49)
--   20 DETONATE               iDetonateTime, the trigger at iDetonateDelay
--   21 END 0x4767C0           the gun's quickRaiseTime and quick raise anim (no gun: the next frame)
-- The fuse in hand (grenadeTimeLeft, PM_Weapon's first call 0x476970) is set from HOLD (a thrown-back grenade's from its
-- pickup) to the throw. A cookOffHold item's burns whatever the state, the rest keep fuseTime. At 0 the holder dies
-- (event 93, sub_51BCA0: 100000 damage as a suicide, or the thrown-back grenade owner's kill) and the item is spent.
-- The throw (G_FireGrenade 0x54FD70, its fuse 0x535CB0) leaves with what's left and clears it. A death while it's set
-- (0x5264A0) drops the item from the origin + 40 up at crandom * 160 per axis with that fuse (-1 after a cook-off:
-- at once). No weapon change happens in states 16-21 (0x477CD0): a switch asked for then waits for the gun, except
-- that weapnext / weapprev cancel a cancelable item (semtex, knife, claymore, C4, TI) before its throw.
-- MW2 also empties the hand on ladders and mantles and throws from there; the IW4 Player Mechanics keep the gun out on
-- a ladder (INIT drops it as usual) and holster it for a mantle, which keeps the offhand out of a mantle.
-- The viewmodel (CG WeaponRunXModelAnims sub_4B2950, StartWeaponAnim sub_4B23C0, GetWeaponAnimRate sub_4B2340): in
-- PREPARE / HOLD / FIRE / DETONATE the item's own viewmodel replaces the gun's; HOLD_FIRE is time-scaled to
-- iHoldFireTime (a 0 time freezes it), ALT_RAISE to iAltRaiseTime, FIRE and DETONATE run at their own rate. The
-- player's c_hands (or MW rig gloves) ride it, as on the quick knife. The gun plays Holster_Quick / Draw_Quick in
-- INIT / END (the pack's MW2 guns time them to quickDropTime / quickRaiseTime).
--
-- Items come from add-ons (the Classic CoD loadout system): Register(name, def), and the MWC_OffhandItem hook answers
-- which item and how many sit in a player's lethal (1) and tactical (2) slot. Def fields: HoldFireTime, FireTime,
-- FireDelay, FuseTime, AltRaiseTime, DetonateTime, DetonateDelay (seconds), CookOffHold, HasDetonator, SkipDrop,
-- GroundOnly, HoldButtonToThrow, ViewModel, HideAfterRelease (the item's viewmodel isn't drawn once it has left the
-- hand: Ghosts' canister, whose throw clip parks it mid-air in view), Anims {HoldFire, Fire, AltRaise, Detonate},
-- Sounds {{anim, frame, sound}},
-- PullbackSound, FireSound, and the server's Release(ply, fuseLeft, throwback), CookOff(ply, owner, throwback),
-- Drop(ply, pos, vel, fuseLeft, owner), PickUp(ply, ent), Detonate(ply). Every state change runs the MWC_OffhandState
-- hook (ply, weapon, def, state) in the gun's predicted Think.
AddCSLuaFile()
require("mwc_hero_hands")
module("mwc_offhand", package.seeall)

STATE_NONE, STATE_INIT, STATE_PREPARE, STATE_HOLD, STATE_FIRE, STATE_DETONATE, STATE_END = 0, 16, 17, 18, 19, 20, 21
SLOT_LETHAL, SLOT_TACTICAL = 1, 2

-- MW2's INIT with no gun in hand
local NO_GUN_TIME = 0.1
local DROP_UP = 40
local DROP_SPEED = 160
local FPS = 30

local items, order = {}, {}

-- ---------------------------------------------------------------------------------------------------------------------
-- items

function Register(name, def)
    if items[name] == nil then
        order[#order + 1] = name
        def.Index = #order
    else
        def.Index = items[name].Index
    end
    def.Name = name
    items[name] = def
end

function Get(name)
    return items[name]
end

local function itemOf(weapon)
    local name = order[weapon:GetOffhandItem()]
    return name and items[name]
end

-- the item in a player's slot and how many: the MWC_OffhandItem hook (name, count)
local function slotItem(ply, slot)
    local name, count = hook.Run("MWC_OffhandItem", ply, slot)
    local def = name and items[name]
    if def == nil then return nil, 0 end
    return def, count or 0
end

-- ---------------------------------------------------------------------------------------------------------------------
-- state

function Uses(weapon)
    return weapon.GetOffhandState ~= nil
end

function GetState(weapon)
    return Uses(weapon) and weapon:GetOffhandState() or STATE_NONE
end

-- the item's viewmodel is on screen (MW2's offhand weapon flag, weapFlags 2)
function InHand(weapon)
    local state = GetState(weapon)
    return state == STATE_PREPARE or state == STATE_HOLD or state == STATE_FIRE or state == STATE_DETONATE
end

-- the player's item and state while an offhand is on (the IW4 anims play it as the weapon)
function PlayerItem(ply)
    local weapon = ply:GetActiveWeapon()
    if not IsValid(weapon) or not InHand(weapon) then return nil end
    return itemOf(weapon), weapon:GetOffhandState()
end

local function gunAnimLength(weapon, names)
    for _, name in ipairs(names) do
        if weapon:GetAnimation(name) ~= nil then return weapon:GetAnimLength(name), name end
    end
end

-- every state change, for the add-ons that follow it (the IW4 Player Mechanics play the throw on the body at FIRE)
local function notify(weapon, state)
    hook.Run("MWC_OffhandState", weapon:GetOwner(), weapon, itemOf(weapon), state)
end

local function setState(weapon, state, duration)
    local now = CurTime()
    weapon:SetOffhandState(state)
    weapon:SetOffhandStart(now)
    weapon:SetOffhandEnd(duration and now + duration or 0)
    notify(weapon, state)
end

local function playGun(weapon, name)
    if name == nil or weapon:GetAnimation(name) == nil then return end
    weapon:PlayViewModelAnimation(name)
end

local function busy(weapon, endTime)
    weapon:SetNextPrimaryFire(math.max(weapon:GetNextPrimaryFire(), endTime))
    weapon:SetNextSecondaryFire(math.max(weapon:GetNextSecondaryFire(), endTime))
end

-- the pullback (event 48), fire (event 49) and detonate sounds: the weapon file's sound for everyone else (the item's
-- PlayWorldSound, else a plain EmitSound), its *SoundPlayer for the holder (PlayPlayerSound), who also hears the
-- viewmodel's notetracks
local function emitWorld(weapon, def, sound, playerSound)
    if CLIENT then return end
    local ply = weapon:GetOwner()
    if playerSound ~= nil and def.PlayPlayerSound then def.PlayPlayerSound(ply, playerSound) end
    if sound == nil then return end
    if def.PlayWorldSound then
        def.PlayWorldSound(ply, sound)
        return
    end
    local filter = RecipientFilter()
    filter:AddPAS(ply:GetPos())
    filter:RemovePlayer(ply)
    weapon:EmitSound(sound, 75, 100, 1, CHAN_AUTO, 0, 0, filter)
end

-- grenadeTimeLeft is set: a live item is in the hand
local function fuseSet(weapon)
    return weapon:GetOffhandFuse() ~= 0
end

-- the fuse the item would leave the hand with: a cookOffHold item's burns, the rest keep the whole fuseTime
local function fuseLeft(weapon, def)
    if not def.CookOffHold then return def.FuseTime end
    return weapon:GetOffhandFuse() - CurTime()
end

local function enterPrepare(weapon, def)
    local throwback = weapon:GetOffhandThrowback()
    -- a detonator with nothing left to throw sets off what's out instead (C4)
    if not throwback and def.HasDetonator then
        local _, count = slotItem(weapon:GetOwner(), weapon:GetOffhandSlot())
        if count <= 0 then
            setState(weapon, STATE_DETONATE, def.DetonateTime)
            weapon:SetOffhandReleased(false)
            busy(weapon, CurTime() + def.DetonateTime)
            return
        end
    end
    setState(weapon, STATE_PREPARE, def.HoldFireTime)
    if not throwback then emitWorld(weapon, def, def.PullbackSound, def.PullbackSoundPlayer) end
    busy(weapon, CurTime() + def.HoldFireTime)
end

local function enterHold(weapon, def)
    setState(weapon, STATE_HOLD, nil)
    -- a thrown-back grenade keeps the fuse it was picked up with
    if not weapon:GetOffhandThrowback() then
        weapon:SetOffhandFuse(CurTime() + def.FuseTime)
    end
end

local function enterFire(weapon, def)
    setState(weapon, STATE_FIRE, def.FireTime)
    weapon:SetOffhandReleased(false)
    busy(weapon, CurTime() + def.FireTime)
end

local function enterEnd(weapon)
    local raise, name = gunAnimLength(weapon, {"Draw_Quick", "Draw"})
    setState(weapon, STATE_END, raise or 0)
    playGun(weapon, name)
    busy(weapon, CurTime() + (raise or 0))
end

-- ---------------------------------------------------------------------------------------------------------------------
-- start (the gun's Think, every tick: CheckForOffHand)

local function canStart(weapon, ply)
    if not ply:Alive() or ply:InVehicle() then return false end
    -- the IW4 Player Mechanics' sprint (MW2's pm_flags 0x4000)
    local iw4 = _G.IW4
    if iw4 and iw4.GetFlags and iw4.PMF and iw4.PMF.SPRINTING then
        if bit.band(iw4.GetFlags(ply), iw4.PMF.SPRINTING) ~= 0 then return false end
    end
    local state = GetState(weapon)
    if state ~= STATE_NONE and state ~= STATE_END then return false end
    return not weapon:HasFlag("Holstering") and not weapon:HasFlag("Customizing")
end

local function pressedSlot(ply)
    if ply:KeyPressed(IN_GRENADE1) then return SLOT_LETHAL end
    if ply:KeyPressed(IN_GRENADE2) then return SLOT_TACTICAL end
end

-- a weapon switch held back by the offhand (PlayerSwitchWeapon below), once the gun is back up
local function replaySwitch(weapon, ply)
    local switchTo = weapon.m_OffhandSwitch
    if switchTo == nil or GetState(weapon) ~= STATE_NONE then return end
    weapon.m_OffhandSwitch = nil
    if IsValid(switchTo) and switchTo ~= weapon and switchTo:GetOwner() == ply then
        ply:SelectWeapon(switchTo:GetClass())
    end
end

function Update(weapon)
    if not Uses(weapon) then return end
    local ply = weapon:GetOwner()
    if not IsValid(ply) or not ply:IsPlayer() then return end
    if SERVER then replaySwitch(weapon, ply) end
    local slot = pressedSlot(ply)
    local lethalHeld = ply:KeyDown(IN_GRENADE1)
    if (slot == nil and not lethalHeld) or not canStart(weapon, ply) then return end

    -- the lethal button held on a live grenade under the cursor throws it back (sub_4780F0)
    local throwback, owner, fuse, thrownItem
    if lethalHeld then
        throwback, owner, fuse, thrownItem = hook.Run("MWC_OffhandThrowback", ply)
    end
    local def, count
    if IsValid(throwback) then
        def = items[thrownItem or ""]
        count = 1
    end
    if def == nil then
        throwback = nil
        if slot == nil then return end
        def, count = slotItem(ply, slot)
    end
    if def == nil or (count <= 0 and not def.HasDetonator) then return end
    if def.GroundOnly and not ply:OnGround() then return end

    weapon.m_OffhandPending = {slot = slot or SLOT_LETHAL, item = def.Index, throwback = throwback, owner = owner,
        fuse = fuse}
    if GetState(weapon) == STATE_END then
        -- MW2 goes again straight from END: the running task takes the new item
        Start(weapon)
    else
        weapon:TrySetTask("Offhand")
    end
    weapon.m_OffhandPending = nil
end

-- the task's OnSet
function Start(weapon)
    local pending = weapon.m_OffhandPending or {}
    local def = order[pending.item or 0] and items[order[pending.item]]
    if def == nil then return end
    local ply = weapon:GetOwner()
    local resumed = GetState(weapon) == STATE_END
    local throwback = IsValid(pending.throwback)

    weapon:SetOffhandItem(def.Index)
    weapon:SetOffhandSlot(pending.slot or SLOT_LETHAL)
    weapon:SetOffhandThrowback(throwback)
    weapon:SetOffhandReleased(false)
    weapon:SetOffhandFuse(0)
    weapon.m_OffhandOwner = nil
    weapon.m_OffhandCookedOff = nil
    if throwback then
        -- picked up with the fuse it has left (0x51BBC0), burning on in the hand
        weapon:SetOffhandFuse(CurTime() + math.max(pending.fuse or 0, 0))
        weapon.m_OffhandOwner = pending.owner
        if SERVER and def.PickUp then def.PickUp(ply, pending.throwback) end
    end

    -- straight to PREPARE while the gun is still coming back up, or for a throwing knife
    if (resumed and not throwback) or def.SkipDrop then
        enterPrepare(weapon, def)
        return
    end
    local drop, name = gunAnimLength(weapon, {"Holster_Quick", "Holster"})
    setState(weapon, STATE_INIT, drop or NO_GUN_TIME)
    playGun(weapon, name)
    busy(weapon, CurTime() + (drop or NO_GUN_TIME) + def.HoldFireTime)
end

local function release(weapon, def)
    weapon:SetOffhandReleased(true)
    local fuse = fuseLeft(weapon, def)
    weapon:SetOffhandFuse(0)
    if CLIENT then return end
    emitWorld(weapon, def, def.FireSound, def.FireSoundPlayer)
    if def.Release then def.Release(weapon:GetOwner(), fuse, weapon:GetOffhandThrowback()) end
end

-- the fuse ran out in the hand (event 93): the holder dies, and the death drop sets the item off at once
-- MW2 handles event 93 after the player's move (G_ClientThink's events), not inside the weapon logic: the death (and
-- the gun dropped with it) waits for the end of this think. A holder who lives through it (god mode) has nothing left
-- in the hand to drop.
local function cookOff(weapon, def)
    weapon:SetOffhandFuse(CurTime() - 1)
    weapon.m_OffhandCookedOff = true
    if CLIENT or def.CookOff == nil then return end
    local ply, owner, throwback = weapon:GetOwner(), weapon.m_OffhandOwner, weapon:GetOffhandThrowback()
    timer.Simple(0, function()
        if not IsValid(ply) then return end
        def.CookOff(ply, owner, throwback)
        if IsValid(weapon) and ply:Alive() then weapon:SetOffhandFuse(0) end
    end)
end

-- the task's Think: true once the gun is back up
function Think(weapon)
    local def = itemOf(weapon)
    local state = weapon:GetOffhandState()
    if def == nil or state == STATE_NONE then return true end
    local ply = weapon:GetOwner()
    local now = CurTime()

    -- the fuse in hand burns whatever the state (once it has run out, 0x476970 only keeps the gun coming back up)
    if def.CookOffHold and fuseSet(weapon) and not weapon.m_OffhandCookedOff and fuseLeft(weapon, def) <= 0 then
        cookOff(weapon, def)
        enterEnd(weapon)
        return false
    end

    local ended = weapon:GetOffhandEnd() > 0 and now >= weapon:GetOffhandEnd()
    if state == STATE_INIT then
        if ended then enterPrepare(weapon, def) end
    elseif state == STATE_PREPARE then
        if ended then enterHold(weapon, def) end
    elseif state == STATE_HOLD then
        busy(weapon, now + def.FireTime)
        local held = ply:KeyDown(IN_GRENADE1) or ply:KeyDown(IN_GRENADE2)
        if not held or def.HoldButtonToThrow then enterFire(weapon, def) end
    elseif state == STATE_FIRE then
        if not weapon:GetOffhandReleased() and now >= weapon:GetOffhandStart() + def.FireDelay then release(weapon, def) end
        if ended then enterEnd(weapon) end
    elseif state == STATE_DETONATE then
        if not weapon:GetOffhandReleased() and now >= weapon:GetOffhandStart() + def.DetonateDelay then
            weapon:SetOffhandReleased(true)
            emitWorld(weapon, def, def.DetonateSound, def.DetonateSoundPlayer)
            if SERVER and def.Detonate then def.Detonate(ply) end
        end
        if ended then enterEnd(weapon) end
    elseif state == STATE_END then
        if ended then
            weapon:SetOffhandState(STATE_NONE)
            notify(weapon, STATE_NONE)
            return true
        end
    end
    return false
end

-- holstered, dead or otherwise cut off: whatever was in the hand is gone
function Stop(weapon)
    if not Uses(weapon) then return end
    local was = weapon:GetOffhandState()
    weapon:SetOffhandState(STATE_NONE)
    weapon:SetOffhandEnd(0)
    weapon:SetOffhandFuse(0)
    weapon.m_OffhandCookedOff = nil
    if was ~= STATE_NONE then notify(weapon, STATE_NONE) end
end

-- no weapon change in the offhand states (0x477CD0): the switch waits for the gun to be back up (replaySwitch). With
-- a cancelable item (offhandHoldIsCancelable) still in INIT / PREPARE / HOLD, weapnext / weapprev cancel it instead
-- (sub_4B54A0 sets the 0x200000 button and skips the weapon cycle; sub_476B20 / 0x478010 go to END and clear the fuse)
hook.Add("PlayerSwitchWeapon", "MWC_Offhand", function(ply, old, new)
    if not IsValid(old) or not Uses(old) or not old:HasFlag("Offhanding") or not ply:Alive() then return end
    local def, state = itemOf(old), GetState(old)
    if def ~= nil and def.HoldCancelable and (state == STATE_INIT or state == STATE_PREPARE or state == STATE_HOLD) then
        old:SetOffhandFuse(0)
        enterEnd(old)
        return true
    end
    if SERVER then old.m_OffhandSwitch = new end
    return true
end)

-- ---------------------------------------------------------------------------------------------------------------------
-- the crosshair (CG_DrawCrosshair 0x489AF0): with the item in hand (weapFlags 2: PREPARE to DETONATE) it's the item's
-- reticleCenter, reticleCenterSize 480-line units across (sub_4894D0); a cooking grenade's grows by
-- (grenadeTimeLeft % 1000) / 100 while the fuse burns in the hand, so it jumps out each second left and shrinks back.
-- The gun's own crosshair shows through INIT and END. The gun's crosshair code calls this and draws nothing else
-- when it returns true.

if CLIENT then
    local RETICLE_LINES = 480
    local PULSE_PERIOD, PULSE_SCALE = 1000, 100
    local reticles = {}

    function DrawReticle(weapon, x, y, color)
        if not Uses(weapon) or not InHand(weapon) then return false end
        local def = itemOf(weapon)
        if def == nil or def.Reticle == nil then return true end
        local material = reticles[def.Reticle]
        if material == nil then
            material = Material(def.Reticle, "smooth")
            reticles[def.Reticle] = material
        end
        local size = def.ReticleCenterSize or 32
        local fuse = weapon:GetOffhandFuse()
        if def.CookOffHold and fuse ~= 0 then
            local msec = math.floor((fuse - CurTime()) * 1000)
            size = size + math.fmod(msec, PULSE_PERIOD) / PULSE_SCALE
        end
        size = size * ScrH() / RETICLE_LINES
        surface.SetMaterial(material)
        surface.SetDrawColor(color.r, color.g, color.b, color.a or 255)
        surface.DrawTexturedRect(x - size * 0.5, y - size * 0.5, size, size)
        return true
    end
end

-- ---------------------------------------------------------------------------------------------------------------------
-- death with a live item in hand (0x5264A0)

if SERVER then
    local function crandom()
        return math.Rand(-1, 1)
    end

    hook.Add("DoPlayerDeath", "MWC_OffhandDeathDrop", function(ply)
        local weapon = ply:GetActiveWeapon()
        if not IsValid(weapon) or not Uses(weapon) or not fuseSet(weapon) then return end
        local def = itemOf(weapon)
        local fuse = def and fuseLeft(weapon, def)
        local owner = weapon.m_OffhandOwner
        Stop(weapon)
        if def == nil or def.Drop == nil then return end
        local pos = ply:GetPos() + Vector(0, 0, DROP_UP)
        local vel = Vector(crandom(), crandom(), crandom()) * DROP_SPEED
        def.Drop(ply, pos, vel, fuse, owner)
    end)
end

-- ---------------------------------------------------------------------------------------------------------------------
-- the viewmodel (client)

if CLIENT then
    local function bonemerged(model, parent)
        local ent = ClientsideModel(model, RENDERGROUP_VIEWMODEL)
        ent:SetNoDraw(true)
        ent:AddEffects(EF_BONEMERGE)
        ent:AddEffects(EF_BONEMERGE_FASTCULL)
        ent:SetParent(parent)
        return ent
    end

    -- the item's viewmodel; another item's replaces it, and the hands / gloves bonemerged on the old one go with it
    -- (left behind, they lose their parent and draw unmerged in front of the camera)
    local function itemRig(vm, def)
        local rig = vm.m_Offhand
        if rig and IsValid(rig.Model) and rig.Path == def.ViewModel then return rig end
        if rig then
            for _, key in ipairs({"Model", "Hands", "Rig", "Gloves"}) do
                if IsValid(rig[key]) then rig[key]:Remove() end
            end
        end
        local model = ClientsideModel(def.ViewModel, RENDERGROUP_VIEWMODEL)
        model:SetNoDraw(true)
        rig = {Path = def.ViewModel, Model = model, Camera = model:LookupBone("tag_camera")}
        vm.m_Offhand = rig
        return rig
    end

    function Remove(vm)
        local rig = vm.m_Offhand
        if not rig then return end
        for _, key in ipairs({"Model", "Hands", "Rig", "Gloves"}) do
            if IsValid(rig[key]) then rig[key]:Remove() end
        end
        vm.m_Offhand = nil
    end

    -- the clip on screen and its cycle now: HOLD_FIRE time-scaled to the hold fire time (frozen at a 0 time), ALT_RAISE
    -- to the alt raise time, FIRE / DETONATE at their own rate; HOLD keeps the hold fire clip's last frame
    local function currentClip(weapon, def, model, now)
        local state, t = weapon:GetOffhandState(), now - weapon:GetOffhandStart()
        local anim, time
        if state == STATE_FIRE then
            anim = def.Anims.Fire
        elseif state == STATE_DETONATE then
            anim = def.Anims.Detonate
        elseif weapon:GetOffhandThrowback() and def.Anims.AltRaise then
            anim, time = def.Anims.AltRaise, def.AltRaiseTime
        else
            anim, time = def.Anims.HoldFire, def.HoldFireTime
        end
        local seq = model:LookupSequence(anim or "")
        if seq < 0 then return nil end
        local length = math.max(model:SequenceDuration(seq), 0.001)
        local cycle
        if state == STATE_HOLD then
            cycle = 1
        elseif time == nil then
            cycle = t / length
        elseif time <= 0 then
            cycle = 0
        else
            cycle = t / time
        end
        return anim, seq, math.Clamp(cycle, 0, 1), length
    end

    -- the item's viewmodel notetrack sounds (the _plr aliases) the clip has passed since the last frame
    local function playNotetracks(rig, weapon, def, anim, cycle, length)
        local key = weapon:GetOffhandStart() .. anim
        if rig.SoundKey ~= key then
            rig.SoundKey, rig.SoundCycle = key, -1
        end
        for _, s in ipairs(def.Sounds or {}) do
            if s[1] == anim then
                local at = s[2] / FPS / length
                if rig.SoundCycle < at and cycle >= at then
                    if def.PlayLocalSound then def.PlayLocalSound(s[3]) else weapon:EmitSound(s[3]) end
                end
            end
        end
        rig.SoundCycle = cycle
    end

    -- SWEP:CalcView, like the quick knife: pose the item's viewmodel where the gun's is
    function UpdateViewModel(weapon, vm, pos, ang)
        if not Uses(weapon) or not InHand(weapon) then
            if vm.m_Offhand then vm.m_Offhand.Active = false end
            return
        end
        local def = itemOf(weapon)
        if def == nil or def.ViewModel == nil then return end
        local rig = itemRig(vm, def)
        local model = rig.Model
        local anim, seq, cycle, length = currentClip(weapon, def, model, CurTime())
        if seq == nil then
            rig.Active = false
            return
        end
        if model:GetSequence() ~= seq then model:ResetSequence(seq) end
        model:SetCycle(cycle)
        model:SetPlaybackRate(0)
        -- HOLD only keeps the pin pull's last frame: its notetracks played in PREPARE
        if weapon:GetOwner() == LocalPlayer() and weapon:GetOffhandState() ~= STATE_HOLD then
            playNotetracks(rig, weapon, def, anim, cycle, length)
        end

        model:SetRenderOrigin(pos)
        model:SetRenderAngles(ang)
        model:SetPos(pos)
        model:SetAngles(ang)
        model:InvalidateBoneCache()
        model:SetupBones()

        -- the rig's camera, the way mg_viewmodel reads the gun's (inverse tag_camera x the root)
        rig.CameraMatrix = nil
        local camera = rig.Camera and model:GetBoneMatrix(rig.Camera)
        local inverse = camera and camera:GetInverse()
        if inverse then
            local root = Matrix()
            root:SetTranslation(pos)
            root:SetAngles(ang)
            rig.CameraMatrix = inverse * root
        end
        rig.Active = true
    end

    -- mg_viewmodel:CalcView's camera while the item is in hand
    function Camera(vm)
        local rig = vm.m_Offhand
        if not rig or not rig.Active or not rig.CameraMatrix then return nil end
        local gun = vm.m_CameraAttachment
        return gun and gun * rig.CameraMatrix or rig.CameraMatrix
    end

    -- mg_viewmodel:Draw: true when the item is in hand, so the gun isn't drawn
    function HidesGun(vm, weapon)
        local rig = vm.m_Offhand
        return rig ~= nil and rig.Active and IsValid(rig.Model) and Uses(weapon) and InHand(weapon)
    end

    local function drawHands(rig, vm, flags)
        local model = rig.Model
        local ply = LocalPlayer()
        if IsValid(vm.m_CHands) and vm.m_CHands:CanDraw() then
            local source = ply:GetHands()
            if not IsValid(rig.Hands) then
                rig.Hands = bonemerged(source:GetModel(), model)
                function rig.Hands:GetPlayerColor()
                    return LocalPlayer():GetPlayerColor()
                end
            end
            local hands = rig.Hands
            -- the player's hands, or the hero's arms they chose as their rig (mwc_hero_hands)
            mwc_hero_hands.Dress(hands, source)
            hands:SetRenderOrigin(LocalToWorld(-hands:OBBCenter(), angle_zero, model:GetRenderOrigin(),
                model:GetRenderAngles()))
            hands:DrawModel(flags)
            return
        end
        if IsValid(vm.m_Gloves) and vm.m_Gloves:CanDraw() then
            local rigDef = MWC_RIGS[GetConVar("mgbase_rig"):GetString()]
            local gloves = MWC_GLOVES[GetConVar("mgbase_gloves"):GetString()]
            local arms = IsValid(rig.Rig) and rig.Rig or bonemerged(rigDef.Model, model)
            local hands = IsValid(rig.Gloves) and rig.Gloves or bonemerged(gloves.Model, arms)
            rig.Rig, rig.Gloves = arms, hands
            if arms:GetModel() ~= rigDef.Model then arms:SetModel(rigDef.Model) end
            if hands:GetModel() ~= gloves.Model then hands:SetModel(gloves.Model) end
            hands:SetSkin(GetConVar("mgbase_gloves_skin"):GetInt())
            arms:SetupBones()
            hands:DrawModel(flags)
        end
    end

    -- mg_viewmodel:Draw: the item and the arms holding it. MW2 has the view weapon be the offhand item until END
    -- (iw4mp sub_479560, weapFlags 2) and its throw clips park the thrown item just below the screen; Ghosts picks the
    -- view weapon the same way (iw6mp64 0x1407B2DD8) but its canister's throw clip parks the canister mid-air in view,
    -- where Ghosts never shows it: a HideAfterRelease item goes when it's released (the missile takes over), the
    -- hands (bonemerged on its model, whose bones UpdateViewModel set up) follow through empty
    function DrawViewModel(vm, weapon, flags)
        if not HidesGun(vm, weapon) then return end
        local rig = vm.m_Offhand
        local model = rig and rig.Model
        if not IsValid(model) then return end
        local def = itemOf(weapon)
        local gone = def ~= nil and def.HideAfterRelease and weapon:GetOffhandState() == STATE_FIRE
            and weapon:GetOffhandReleased()
        if not gone then model:DrawModel(flags) end
        drawHands(rig, vm, flags)
    end
end
