require("mwc_math")
require("mwc_scopes")

local poseParamIdCache = {}

local function setFastPoseParam(vm, name, val)
    local mdl = vm:GetModel()
    if not mdl then return end
    if vm.m_PoseCacheModel ~= mdl then
        vm.m_PoseCacheModel = mdl
        local map = poseParamIdCache[mdl]
        if not map then
            map = {}
            poseParamIdCache[mdl] = map
        end
        vm.m_PoseIdMap = map
        vm.m_PoseValMap = {}
    end
    local map = vm.m_PoseIdMap
    local id = map[name]
    if id == nil then
        local looked = vm:LookupPoseParameter(name)
        id = (looked ~= nil and looked >= 0) and looked or false
        map[name] = id
    end
    if not id then return end
    vm.m_PoseValMap[id] = val
    vm:SetPoseParameter(id, val)
end

ENT.m_AimDeltaLerp = 0
ENT.m_LocomotionDeltaLerp = 0
ENT.m_CustomizationRateLerp = 0
ENT.m_SlowWalkMin = 0
ENT.m_bMoveStopped = true
ENT.m_bMoveStarted = false
ENT.m_bOnGround = true
ENT.m_LeftHandGripPoseParameter = nil
ENT.m_LeftHandGripTarget =  0
ENT.m_LeftHandGripLerp = 0
ENT.m_RightHandGripPoseParameter = nil
ENT.m_RightHandGripTarget = 0
ENT.m_RightHandGripLerp = 0
ENT.m_MiscGripPoseParameter = nil
ENT.m_MiscGripTarget =  0
ENT.m_MiscGripLerp = 0
ENT.m_LastSprayRounds = 0
ENT.m_InspectSpeed = 1
ENT.m_UpdateDelta = 0

local reloadDeltaLerp = 1

local function playIdleAnimation(vm, seqIndex)
    local w = vm:GetOwner()
    if w:HasFlag("Aiming") && !string.find(string.lower(seqIndex), "idle") then return end

    if w:HasFlag("UsingUnderbarrel") then
        if (w.Secondary.TranslateAnimations[seqIndex] != nil) then
            seqIndex = w.Secondary.TranslateAnimations[seqIndex]
        else
            return
        end
    end

    if w:GetCurrentTask() == 0 then
        vm:PlayAnimation(seqIndex, true)
    end
end

--fork: the classic CoD guns have no locomotion clips (MW2 plays none): their Jog_Out, Jump, Land and reshoulder only
--play the idle, which cut whatever clip was still running (a sprint out, USER 2026-10-18) back to the idle the moment
--the player slowed down, landed or ended a burst. A one-shot that is just the gun's idle is left out; a gun with a
--real one still plays it.
local function playLocomotionAnimation(vm, seqIndex)
    local w = vm:GetOwner()
    local name = seqIndex

    if w:HasFlag("UsingUnderbarrel") then
        name = w.Secondary.TranslateAnimations[seqIndex]
        if name == nil then return end
    end

    local oneShot, idle = w:GetAnimation(name), w:GetAnimation(w:GetIdleAnimation())
    --an animation that only stands in for one the weapon lacks (Standin: the IW7 melee weapons' idle holds) never cuts
    --what's playing; comparing it with the idle missed while the sprint out still reads as sprinting, and a combo
    --weapon's step idles (USER 2026-10-20: the melees snapped from the sprint out to the idle)
    if oneShot and oneShot.Standin then return end
    if oneShot and idle and oneShot.Sequences and idle.Sequences and oneShot.Sequences[1] == idle.Sequences[1] then
        return
    end

    playIdleAnimation(vm, seqIndex)
end

local function locomotion(vm)
    local w = vm:GetOwner()
    local p = w:GetOwner()
    if !IsValid(p) || !p:IsPlayer() then return end
    
    local fovAimMult = math.Clamp(w.Zoom.FovMultiplier, 0.5, 1)
    local aimDelta = Lerp(vm.m_AimDeltaLerp, 1, 0.03 * fovAimMult * (w.Zoom.MovementMultiplier || 1))
    local lerpSpeed = w:HasFlag("Reloading") && -1 || 1
    reloadDeltaLerp = math.Clamp(reloadDeltaLerp + lerpSpeed*FrameTime(), 0, 1)

    local vel = p:GetVelocity()
    local len = math.max(math.sqrt(vel.x * vel.x + vel.y * vel.y), 0.01)
    local onGround = p:IsOnGround()
    local walkSpeed = p:GetWalkSpeed()
    local rft = RealFrameTime()

    if !onGround || (p.GetSliding && p:GetSliding()) then
        vm.m_LocomotionDeltaLerp = mwc_math.SafeLerp(6 * rft, vm.m_LocomotionDeltaLerp, 0)
    else
        vm.m_LocomotionDeltaLerp = mwc_math.SafeLerp(4 * rft, vm.m_LocomotionDeltaLerp, len / walkSpeed)
    end

    --jogging and walking
    local slowWalkPoint = p:GetSlowWalkSpeed() / walkSpeed
    local slowWalkDelta = 1 - math.abs(slowWalkPoint - vm.m_LocomotionDeltaLerp) / slowWalkPoint
    slowWalkDelta = math.max(slowWalkDelta, vm.m_SlowWalkMin)
    local jogDelta = vm.m_LocomotionDeltaLerp - slowWalkDelta

    --when we stop jogging
    if jogDelta <= 0.5 && !vm.m_bMoveStopped then
        if onGround then
            playLocomotionAnimation(vm, "Jog_Out")
        end

        vm.m_bMoveStopped = true
    elseif jogDelta > 0.5 then
        vm.m_bMoveStopped = false
    end

    --when we start moving
    if vm.m_LocomotionDeltaLerp > 0.1 && !vm.m_bMoveStarted then
        if onGround then
            playLocomotionAnimation(vm, "Land")
        end

        vm.m_bMoveStarted = true
    elseif vm.m_LocomotionDeltaLerp <= 0.1 then
        vm.m_bMoveStarted = false
    end
	
    setFastPoseParam(vm, "jog_loop", math.min(jogDelta * aimDelta, aimDelta))
    setFastPoseParam(vm, "walk_loop", math.min(slowWalkDelta * aimDelta, aimDelta))

    --fork: the hip to ADS blend for models with an "ads" pose parameter (the held-aim hand pose)
    setFastPoseParam(vm, "ads", vm.m_AimDeltaLerp)

    --freefall loop
    local z = math.min(vel.z, 0)
    local delta = math.min(math.min(z + 500, 0) / -1100, 1)
    setFastPoseParam(vm, "freefall_loop", delta * Lerp(vm.m_AimDeltaLerp, 1, 0.1))

    --jumping and landing
    if vm.m_bOnGround != onGround then
        if !onGround then
            playLocomotionAnimation(vm, "Jump")
        else
            playLocomotionAnimation(vm, "Land")
        end

        vm.m_bOnGround = onGround
    end

    --sprint
    local sprintPoint = p:GetRunSpeed() / walkSpeed
    local sprintDelta = (vm.m_LocomotionDeltaLerp - 1) / (sprintPoint - 1)
    local spVal = math.min(sprintDelta, aimDelta) * aimDelta * reloadDeltaLerp
    setFastPoseParam(vm, "sprint_loop", spVal)

    --the offset when moving in general
    local offsetDelta = mwc_math.CosineInterp(vm.m_LocomotionDeltaLerp * math.Clamp(1 - sprintDelta, 0, 1), 0, 1)
    offsetDelta = offsetDelta * (1 - math.Clamp(vm.m_AimDeltaLerp * 2, 0, 1))
    setFastPoseParam(vm, "jog_offset", offsetDelta)

    --after fire reshoulder
    if vm.m_LastSprayRounds != w:GetSprayRounds() && !w:HasFlag("BipodDeployed") then
        if w:GetSprayRounds() == 0 && vm.m_LastSprayRounds >= 5 then
            if !string.find(string.lower(vm.m_LastSequenceIndex), "fire") then
                local anim = math.random(1, 2) == 1 && "Land" || "Jog_Out"

                if w.Animations.SprayEnd then
                    anim = "SprayEnd"
                end

                playLocomotionAnimation(vm, anim)
                vm.m_LastSprayRounds = w:GetSprayRounds()
            end
        else
            vm.m_LastSprayRounds = w:GetSprayRounds()
        end
    end
end

local function inspection(vm)
    if vm.m_LastInspectSeq ~= vm.m_LastSequenceIndex then
        vm.m_LastInspectSeq = vm.m_LastSequenceIndex
        vm.m_bIsInspectSeq = string.find(string.lower(vm.m_LastSequenceIndex), "inspect") ~= nil
    end

    if not vm.m_bIsInspectSeq then
        vm.m_InspectSpeed = 1
        return
    end

    local w = vm:GetOwner()

    local ct = CurTime()
    local randomness = math.sin(ct * 2) * 0.05 + math.sin(ct * 3) * 0.05
    local inspectDelta = w.FreezeInspectDelta or 0.15

    if w:Clip1() <= 0 and w.EmptyFreezeInspectDelta then
        inspectDelta = w.EmptyFreezeInspectDelta
    end

    local bStop = w:HasFlag("StoppedInspectAnimation") or (w:HasFlag("Customizing") and vm:GetCycle() > inspectDelta)
    vm.m_InspectSpeed = mwc_math.SafeLerp(5 * RealFrameTime(), vm.m_InspectSpeed, Lerp(mwc_math.btn(bStop), 1, randomness))

    vm:SetPlaybackRate(vm.m_InspectSpeed)
end

local function grips(vm)
    local w = vm:GetOwner()

    if w.GripPoseParameters then
        for _, pp in pairs(w.GripPoseParameters) do
            if pp ~= vm.m_LeftHandGripPoseParameter then
                setFastPoseParam(vm, pp, 0)
            end
        end

        vm.m_LeftHandGripLerp = math.Approach(vm.m_LeftHandGripLerp, vm.m_LeftHandGripTarget, 10 * RealFrameTime())

        if vm.m_LeftHandGripPoseParameter then
            setFastPoseParam(vm, vm.m_LeftHandGripPoseParameter, vm.m_LeftHandGripLerp)
        end
    end

    if w.GripPoseParameters2 then
        for _, pp in pairs(w.GripPoseParameters2) do
            if pp ~= vm.m_RightHandGripPoseParameter then
                setFastPoseParam(vm, pp, 0)
            end
        end

        vm.m_RightHandGripLerp = math.Approach(vm.m_RightHandGripLerp, vm.m_RightHandGripTarget, 10 * RealFrameTime())

        if vm.m_RightHandGripPoseParameter then
            setFastPoseParam(vm, vm.m_RightHandGripPoseParameter, vm.m_RightHandGripLerp)
        end
    end

    if w.GripPoseParameters3 then
        for _, pp in pairs(w.GripPoseParameters3) do
            if pp ~= vm.m_MiscGripPoseParameter then
                setFastPoseParam(vm, pp, 0)
            end
        end

        vm.m_MiscGripLerp = math.Approach(vm.m_MiscGripLerp, vm.m_MiscGripTarget, 10 * RealFrameTime())

        if vm.m_MiscGripPoseParameter then
            setFastPoseParam(vm, vm.m_MiscGripPoseParameter, vm.m_MiscGripLerp)
        end
    end
end

--fork: a 3x+ scope up with its lens open holds the gun still, as Ghosts' scopes and the WA2000's do (their idles
--don't move the gun). MW2's other sniper idles (the Barrett's, the CheyTac's, the M14 EBR's) breathe the gun in the
--hands, which MW2's 2D overlay hid; through the pack's 3D scope the eyepiece's housing wandered about the screen (USER
--2026-10-19). The idle pauses where it is, so nothing jumps, and plays on when the sight comes down.
local function holdScopedIdle(vm)
    local w = vm:GetOwner()
    if w:GetAimDelta() < 1 then
        if vm.m_ScopedIdleHeld then
            vm.m_ScopedIdleHeld = nil
            local idle = w:GetTranslatedAnimIndex(w:GetIdleAnimation())
            if vm.m_LastSequenceIndex == idle then vm:SetPlaybackRate(1) end
        end
        return
    end
    local sight = w:GetSight()
    local idle = w:GetTranslatedAnimIndex(w:GetIdleAnimation())
    local hold = vm.m_LastSequenceIndex == idle and mwc_scopes.IsEnabled(sight)
        and mwc_scopes.IsLensOpen(w, sight)

    if hold then
        if not vm.m_ScopedIdleHeld then
            vm:SetPlaybackRate(0)
            vm.m_ScopedIdleHeld = true
        end
    elseif vm.m_ScopedIdleHeld then
        vm.m_ScopedIdleHeld = nil
        if vm.m_LastSequenceIndex == idle then vm:SetPlaybackRate(1) end
    end
end

--fork: a belt that runs out as the weapon fires (USER 2026-10-19). Any mg_base weapon whose viewmodel carries its belt
--on bones (one bone per round, each parented to the one before it) declares:
--
--    SWEP.AmmoBelt = {
--        -- the belt's bones, from the feed tray out
--        Bones = {"j_bullet1", "j_bullet2", "j_bullet3", "j_bullet4"},
--        -- the rounds on each bone (0 for a bone with none, such as one inside the feed tray)
--        Rounds = {0, 1, 1, 1},
--        -- per reload sequence (the model's own sequence name), the cycle from which the full belt shows: when the
--        -- new box comes out
--        Refill = {my_gun_reload = 0.42}
--    }
--
--The rounds left in the magazine (Clip1) stay nearest the feed tray and every bone past them is scaled to nothing; a
--reload shows what was left of the old belt until its Refill cycle. Each bone is scaled on its own: a bone's scale
--doesn't reach the bones parented to it. The MW2 LMGs (mwc_rpd, mwc_m240, mwc_mg4) are worked examples.
local BELT_HIDDEN, BELT_SHOWN = Vector(0, 0, 0), Vector(1, 1, 1)
local BELT_FULL = math.huge

local function beltCut(belt, rounds)
    local shown = 0
    for i, carried in ipairs(belt.Rounds) do
        if shown >= rounds then return i end
        shown = shown + carried
    end
    return BELT_FULL
end

local function holdAmmoBelt(vm, w)
    local belt = w.AmmoBelt
    if not belt then return end
    local rounds = w:Clip1()
    local refill = belt.Refill and belt.Refill[vm:GetSequenceName(vm:GetSequence())]
    if refill and vm:GetCycle() >= refill then rounds = BELT_FULL end
    local cut = beltCut(belt, rounds)
    if vm.m_AmmoBeltCut == cut then return end
    vm.m_AmmoBeltCut = cut
    for i, name in ipairs(belt.Bones) do
        local bone = vm:LookupBone(name)
        if bone then vm:ManipulateBoneScale(bone, i >= cut and BELT_HIDDEN or BELT_SHOWN) end
    end
end

function ENT:SetPoseParameters()
    local w = self:GetOwner()

    setFastPoseParam(self, "aim_offset", self.m_AimDeltaLerp)
    setFastPoseParam(self, "hybrid_offset", w:GetAimMode())
    setFastPoseParam(self, "firemode_offset", w:GetFiremode() - 1)
    setFastPoseParam(self, "empty_offset", mwc_math.btn(w:Clip1() <= 0 or not w:HasFlag("Rechambered")))
    setFastPoseParam(self, "bipod", mwc_math.btn(w:HasFlag("BipodDeployed")))

    w:SetPoseParameters(self)
    holdAmmoBelt(self, w)
end

--fork: the clip changes that come from the server or from a clip ending. SWEP:CalcView runs this before it places the
--gun, since the offset can go with the clip (SWEP:GetAdsMotion): changed in Think, which comes after the view, a clip
--was drawn for one frame with the last one's offset. Think runs it too, for a gun no view is drawn for.
function ENT:AdvanceAnimation()
    self:ReconcileServerAnims()

    local w = self:GetOwner()
    if self.m_LastSequenceIndex == "INIT" || !w:IsCarriedByLocalPlayer() || !IsValid(w:GetOwner())
        || w != w:GetOwner():GetActiveWeapon() then
        return
    end

    --we play idle a bit earlier if ads in
    local targetCycle = self.m_LastSequenceIndex == "Ads_In" && 0.5 || 0.98
    if self:GetCycle() < targetCycle then return end

    local curAnim = w:GetAnimation(self.m_LastSequenceIndex)
    if curAnim and curAnim.SettleAnimation and not w:HasFlag("Aiming") and not w:HasFlag("UsingUnderbarrel") and w:GetCurrentTask() == 0 then
        self:PlayAnimation(curAnim.SettleAnimation, true)
    else
        playIdleAnimation(self, w:GetIdleAnimation())
    end
end

function ENT:Think()
    local w = self:GetOwner()
    if !IsValid(w) then return end
    
    self:AdvanceAnimation()

    if !w:IsCarriedByLocalPlayer() || !IsValid(w:GetOwner()) || w != w:GetOwner():GetActiveWeapon() then
        return
    end

    if self.m_UpdateDelta <= 0.2 then
        self:UpdateAnimation(self.m_LastSequenceIndex)
        self.m_UpdateDelta = self.m_UpdateDelta + FrameTime()
        --WAKE UP GODDAMN IT
    end
    
    if self.m_LastSequenceIndex != "INIT" then
        self.m_AimDeltaLerp = mwc_math.SafeLerp(30 * RealFrameTime(), self.m_AimDeltaLerp, w:GetAimDelta())
        
        self:SetPoseParameters()

        --states
        locomotion(self)
        inspection(self)
        grips(self)
        holdScopedIdle(self)
    end
end

function ENT:ReconcileServerAnims()
    if !self.m_AnimFromServer then return end

    local weapon = self:GetOwner()
    if !IsValid(weapon) || !istable(weapon.Animations) then return end

    local tick = self.m_AnimFromServer.Tick
    local animId = self.m_AnimFromServer.AnimID
    local rate = self.m_AnimFromServer.Rate
    local timeDifference = self.m_AnimFromServer.TimeDifference
    self.m_AnimFromServer = nil

    local seqIndex = self:GetSequenceIndexByID(animId)
    if !seqIndex then return end

    local currentTick = self.m_Tick || 0
    if tick < currentTick || (tick == currentTick && self.m_LastSequenceIndex == seqIndex) then
        return
    end

    --fork: like PlayAnimation, so animations based on another (Base) get its sequence list
    local animation = weapon:GetAnimation(seqIndex)
    local sequences = animation && animation.Sequences
    if !istable(sequences) || #sequences == 0 then return end

    local sequence = sequences[math.random(1, #sequences)]
    if !isstring(sequence) || sequence == "" then return end
    local seqId = self:LookupSequence(sequence)
    if seqId < 0 then return end
    local length = self:SequenceDuration(seqId)

    --the duration of the variant picked, and no invalid cycle from a late or zero-length update
    local cycle = length > 0 && math.Clamp(timeDifference * rate / length, 0, 1) || 0
    --fork: a Continue animation keeps its place (ContinuedCycle)
    cycle = self:ContinuedCycle(animation, sequence) or cycle
    self:PlaySequence(sequence, rate, cycle)

    self.m_LastSequenceIndex = seqIndex
    self.m_Tick = tick
end

function ENT:GCALTrackStarted(trackID, name)
    if trackID == "legs" then return end
    playIdleAnimation(self, "Jog_Out")
end

function ENT:GCALHoldQuit(trackID, name)
    if trackID == "legs" then return end
    playIdleAnimation(self, "Land")
end

function ENT:GCALTrackStopped(trackID, name)
    if trackID == "legs" then return end
    playIdleAnimation(self, "Jog_Out")
end
