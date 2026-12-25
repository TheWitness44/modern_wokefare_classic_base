--fork: the owner's perks' animation rates
require("mwc_perks")

ENT.Base = "base_entity"
ENT.Type = "anim"
ENT.RenderGroup = RENDERGROUP_VIEWMODEL
ENT.RenderMode = RENDERMODE_ENVIROMENTAL
--ENT.AutomaticFrameAdvance = true

function ENT:Initialize()
    if (!IsValid(self:GetOwner())) then
        error("Invalid weapon for viewmodel!")
    end

    self:AddEFlags(EFL_KEEP_ON_RECREATE_ENTITIES)
    self:AddEFlags(EFL_FORCE_CHECK_TRANSMIT)
    self:AddEFlags(EFL_NO_THINK_FUNCTION)
    self:AddEFlags(EFL_NO_GAME_PHYSICS_SIMULATION)
    self:AddEFlags(EFL_DONTBLOCKLOS)
    self:AddEFlags(EFL_DONTWALKON)
    self:AddEFlags(EFL_NO_DISSOLVE)
    self:AddEFlags(EFL_NO_PHYSCANNON_INTERACTION)
    self:AddEFlags(EFL_NO_DAMAGE_FORCES)
    self:AddEffects(EF_NOINTERP)
    self:AddFlags(FL_NOTARGET)
    self:AddFlags(FL_DONTTOUCH)
    self:AddFlags(FL_STEPMOVEMENT)

    self:SetMoveType(MOVETYPE_NONE)
    self:SetSolid(SOLID_NONE)
    self:SetNotSolid(true)
    self:SetRenderMode(self.RenderMode)
    self:DrawShadow(false)
    --self:SetNoDraw(true)
    self:UseClientSideAnimation()

    local weapon = self:GetOwner()

    if (CLIENT) then
        self:DestroyShadow()
        self:InvalidateBoneCache()

        self:ResetSequence(0)
        self:SetCycle(0)
        self:SetPlaybackRate(1)

        if (weapon.IsCarriedByLocalPlayer && weapon:IsCarriedByLocalPlayer()) then
            self:EnsureLocalViewModel()
        end

        --fork: finishes a customization build the weapon put off because this entity didn't exist on the client yet,
        --including when the weapon initializes after it
        local identifier = "mwc_vmbuild_fixup" .. self:EntIndex()

        timer.Create(identifier, 0.1, 50, function()
            if (!IsValid(self) || !IsValid(weapon)) then
                timer.Remove(identifier)
                return
            end

            if (weapon.TryFinishPendingBuild != nil) then
                weapon:TryFinishPendingBuild()

                if (weapon.m_bInitialized && !weapon.m_bPendingBuild) then
                    timer.Remove(identifier)
                end
            end
        end)
    end

    self.m_LastSequenceIndex = "INIT"
    self.m_Tick = 0
    
    --old compatibility
    --weapon.m_ViewModel = self
end

if (CLIENT) then
    -- Only build rig/glove/c_hands clientside models, bone callbacks, and GCAL hooks when this viewmodel actually
    -- belongs to the local player (foreign players' and bots' viewmodels never draw locally).
    function ENT:EnsureLocalViewModel()
        if (self.m_bLocalVMReady) then
            return
        end
        self.m_bLocalVMReady = true

        self:SetupBones()
        self:CreateRig()
        self:CreateGloves()
        self:CreateCHands()
        self.m_ChildrenDirty = true

        local camMatrix = Matrix()
        self.m_CamPos = Vector()
        self.m_CamAng = Angle()
        self.m_CamHasOffset = false
        self:AddCallback("BuildBonePositions", function(vm, numbones)
            if not vm.bRendering then
                return
            end

            local owner = vm:GetOwner()
            local hasOwnerBoneCb = IsValid(owner) and owner.BuildViewModelBonePositions ~= nil
            if hasOwnerBoneCb then
                owner:BuildViewModelBonePositions(vm, numbones)
            end

            if vm.ClampCHandsShoulders then vm:ClampCHandsShoulders() end

            local mdl = vm:GetModel()
            if vm.m_CachedCamBoneModel ~= mdl then
                vm.m_CachedCamBoneModel = mdl
                local id = mdl and vm:LookupBone("tag_camera") or nil
                vm.m_CachedCamBone = (id ~= nil and id >= 0) and id or -1
            end

            local camBone = vm.m_CachedCamBone
            if camBone ~= nil and camBone >= 0 then
                local matrix = vm:GetBoneMatrix(camBone)
                if matrix ~= nil then
                    local bPos, bAng = matrix:GetTranslation(), matrix:GetAngles()
                    local vPos, vAng = vm:GetPos(), vm:GetAngles()
                    if bPos:DistToSqr(vPos) < 1e-8
                        and math.abs(math.AngleDifference(bAng.p, vAng.p)) < 1e-4
                        and math.abs(math.AngleDifference(bAng.y, vAng.y)) < 1e-4
                        and math.abs(math.AngleDifference(bAng.r, vAng.r)) < 1e-4 then
                        self.m_CamHasOffset = false
                        self.m_CamPos:SetUnpacked(0, 0, 0)
                        self.m_CamAng:SetUnpacked(0, 0, 0)
                    else
                        local relPos, relAng = WorldToLocal(vPos, vAng, bPos, bAng)
                        local active = (math.abs(relPos.x) > 1e-4 or math.abs(relPos.y) > 1e-4 or math.abs(relPos.z) > 1e-4
                            or math.abs(relAng.p) > 1e-4 or math.abs(relAng.y) > 1e-4 or math.abs(relAng.r) > 1e-4)
                        self.m_CamHasOffset = active
                        self.m_CamPos:Set(relPos)
                        self.m_CamAng:Set(relAng)
                        if active then
                            camMatrix:Identity()
                            camMatrix:SetTranslation(relPos)
                            camMatrix:SetAngles(relAng)
                            self.m_CameraAttachment = camMatrix
                        end
                    end
                end
            else
                self.m_CamHasOffset = false
            end
        end)

        hook.Add("GCALTrackStarted", self, function(self, trackID, name)
            self:GCALTrackStarted(trackID, name)
        end)

        hook.Add("GCALHoldQuit", self, function(self, trackID, name)
            self:GCALHoldQuit(trackID, name)
        end)

        hook.Add("GCALTrackStopped", self, function(self, trackID, name)
            self:GCALTrackStopped(trackID, name)
        end)
    end
end

local function ensureAnimIDCache(vm)
    local owner = vm:GetOwner()
    local anims = IsValid(owner) and owner.Animations or nil
    if (!anims) then
        return nil, nil
    end

    local rev = owner.m_StatRevision
    if (vm.m_AnimIDSource != anims || vm.m_AnimIDRevision != rev) then
        local nameToID = {}
        local idToName = {}
        local id = 0
        for index, _ in SortedPairs(anims) do
            id = id + 1
            nameToID[string.lower(index)] = id
            idToName[id] = index
        end
        vm.m_AnimIDSource = anims
        vm.m_AnimIDRevision = rev
        vm.m_AnimNameToID = nameToID
        vm.m_AnimIDToName = idToName
    end

    return vm.m_AnimNameToID, vm.m_AnimIDToName
end

function ENT:GetAnimID(weaponSequenceIndex)
    local nameToID = ensureAnimIDCache(self)
    if (!nameToID || !weaponSequenceIndex) then
        return -1
    end

    return nameToID[string.lower(weaponSequenceIndex)] || -1
end

function ENT:GetSequenceIndexByID(animId)
    local _, idToName = ensureAnimIDCache(self)
    return idToName && idToName[animId] || nil
end

function ENT:GetPlayerOwner()
    if (IsValid(self:GetOwner())) then
        return self:GetOwner():GetOwner()
    end

    return NULL
end

function ENT:GetWeaponOwner()
    return self:GetOwner()
end

function ENT:OnRemove()
    if (IsValid(self.m_Rig)) then self.m_Rig:Remove() end
    if (IsValid(self.m_Gloves)) then self.m_Gloves:Remove() end
    if (IsValid(self.m_CHands)) then self.m_CHands:Remove() end
    --fork: the quick knife's arms (mwc_quick_knife)
    if (CLIENT && mwc_quick_knife) then mwc_quick_knife.Remove(self) end
    --fork: an MW2 offhand item's viewmodel and arms (mwc_offhand)
    if (CLIENT && mwc_offhand) then mwc_offhand.Remove(self) end
end

--fork: one event, marked for SWEP:DoSound when the owner's client runs it too
local function runEvent(weapon, callback, predicted)
    weapon.m_bPredictedEvent = predicted
    if CLIENT and not game.SinglePlayer() then
        weapon.m_bClientEvent = true
    end
    ProtectedCall(callback, weapon)
    weapon.m_bPredictedEvent = nil
    weapon.m_bClientEvent = nil
end

--fork: runs a weapon animation's Events ({Time = seconds, Callback = function(weapon)}), the ported weapons' foley and
--shell ejection (stock MW19 models bake their sound events into the QC instead). A new animation cancels the previous
--one's pending events, so a cancelled reload stops its remaining foley. The rate is the clip's, perks included.
--startTime: seconds into the clip it starts at (an IW7 melee's lunge result, mwc_iw7_melee): earlier events are past
function ENT:DispatchAnimationEvents(weapon, weaponSequence, rate, startTime)
    self.m_EventBatch = (self.m_EventBatch || 0) + 1

    if (weaponSequence.Events == nil) then
        return
    end

    local batch = self.m_EventBatch
    local predicted = weapon.IsOwnerPredicted ~= nil and weapon:IsOwnerPredicted()
    rate = rate or (weaponSequence.Fps or 30) / 30
    local into = (startTime or 0) * rate

    for _, ev in ipairs(weaponSequence.Events) do
        local at = ev.Time or 0
        local delay = (at - into) / rate

        if (at < into) then
            --already past
        elseif (delay <= 0) then
            runEvent(weapon, ev.Callback, predicted)
        else
            timer.Simple(delay, function()
                if (IsValid(self) && IsValid(weapon) && self.m_EventBatch == batch) then
                    runEvent(weapon, ev.Callback, predicted)
                end
            end)
        end
    end
end

--fork: startTime, seconds into the clip to start at (0 or nil: from the start); bSilent skips sound/anim events
function ENT:PlayAnimation(weaponSequenceIndex, bNoTick, startTime, bSilent) --"Holster", "Draw", ...
    local weapon = self:GetOwner()
    self.m_LastSequenceIndex = weaponSequenceIndex

    if (!bNoTick) then
        self.m_Tick = self.m_Tick + 1
    end

    local weaponSequence = weapon:GetAnimation(weaponSequenceIndex)--self:GetOwner().Animations[weaponSequenceIndex]
    if !weaponSequence then
        return
    end

    --fork: the owner's perks speed up the reloads and the sprint drop (mwc_perks), their events with them
    local rate = weaponSequence.Fps / 30 * mwc_perks.AnimRate(weapon, weaponSequenceIndex)

    if (!bNoTick) then
        if bSilent then
            self.m_EventBatch = (self.m_EventBatch or 0) + 1
        else
            self:DispatchAnimationEvents(weapon, weaponSequence, rate, startTime)
        end
    end

    local animId = self:GetAnimID(weaponSequenceIndex)

    if (CLIENT) then
        local anims = weaponSequence.Sequences
        local sequence = anims[math.random(1, #anims)]
        --fork: a Continue animation keeps its place (ContinuedCycle); one started part way in, from there
        local cycle = self:ContinuedCycle(weaponSequence, sequence)
        if cycle == nil and startTime ~= nil and startTime > 0 then
            local length = self:SequenceDuration(self:LookupSequence(sequence))
            cycle = length > 0 and math.Clamp(startTime * rate / length, 0, 1) or 0
        end
        self:PlaySequence(sequence, rate, cycle)
    end

    if (SERVER) then
        local ply = weapon:GetOwner()
        if (IsValid(ply) && ply:IsPlayer() && !ply:IsBot()) then
            net.Start("mwc_viewmodelanim", true)
                net.WriteEntity(self)
                net.WriteFloat(rate)
                net.WriteUInt(animId, 16)
                net.WriteUInt(self.m_Tick, 16)
                net.WriteFloat(startTime or 0)
            net.Send(ply)
        end
    end
end

--fork: an animation marked Continue (a looping idle and the holds based on it: mwc_beretta's Tactical Knife) picks up
--where its sequence already is instead of restarting it, so the base's ADS, movement and idle replays don't snap the
--loop back to its start, and a looping sequence wraps on its own; nil otherwise (from the start)
function ENT:ContinuedCycle(weaponSequence, sequence)
    if (weaponSequence.Continue and self.m_LastAnim == sequence) then
        return self:GetCycle()
    end
end

function ENT:UpdateAnimation()
    local cycle = self:GetCycle()
    self:PlayAnimation(self.m_LastSequenceIndex, true)
    self:SetCycle(cycle)
end
