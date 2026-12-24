include("client/cl_animation.lua")
include("client/cl_calcview.lua")
include("client/cl_render.lua")
include("client/cl_events.lua")
include("shared.lua")
require("mwc_utils")
--fork: selectable ValveBiped c_arms rigs (mwc_hand_rigs), drawn the C_Hands' way
require("mwc_hand_rigs")

ENT.m_Particles = {}
ENT.m_Shells = {}

local CV = {}
local function getCV(name)
    local cv = CV[name]
    if cv == nil then
        cv = GetConVar(name)
        if cv ~= nil then
            CV[name] = cv
        end
    end
    return cv
end

local function getCVString(name, default)
    local cv = getCV(name)
    return cv ~= nil and cv:GetString() or default
end

local function getCVInt(name, default)
    local cv = getCV(name)
    return cv ~= nil and cv:GetInt() or default
end

function ENT:CreateRig()
    if (table.IsEmpty(MWC_RIGS)) then
        return
    end

    local k, v = next(MWC_RIGS)

    if (v == nil) then
        return
    end

    self.m_Rig = ClientsideModel(v.Model, self.RenderGroup)
    self.m_Rig:SetRenderMode(self.RenderMode)
    self.m_Rig:SetNoDraw(true)
    self.m_Rig:AddEffects(EF_BONEMERGE)
    self.m_Rig:AddEffects(EF_BONEMERGE_FASTCULL)
    self.m_Rig:AddEffects(EF_PARENT_ANIMATES)
    self.m_Rig:SetParent(self)
    self.m_Rig.m_IsHandsHelper = true

    function self.m_Rig:CanDraw()
        if gmod.GetGamemode().ForcePlayerHands then
            return false
        end

        local rig = MWC_RIGS[getCVString("mwc_rig", "chands")]

        if rig == nil then
            return false
        end

        return true
    end

    function self.m_Rig:DrawHandsDirect(flags)
        if not self:CanDraw() then
            return
        end

        local mdl = MWC_RIGS[getCVString("mwc_rig", "chands")].Model
        if self.m_CachedModel ~= mdl then
            self.m_CachedModel = mdl
            self:SetModel(mdl)
        end

        local skin = getCVInt("mwc_rig_skin", 0)
        if self.m_CachedSkin ~= skin then
            self.m_CachedSkin = skin
            self:SetSkin(skin)
        end
        --gloves draw the arms as well
    end

    mwc_utils.DealWithFullUpdate(self.m_Rig)
end

function ENT:CreateGloves()
    if (table.IsEmpty(MWC_GLOVES)) then
        return
    end

    local k, v = next(MWC_GLOVES)

    if (v == nil) then
        return
    end

    self.m_Gloves = ClientsideModel(v.Model, self.RenderGroup)
    self.m_Gloves:SetRenderMode(self.RenderMode)
    self.m_Gloves:SetNoDraw(true)
    self.m_Gloves:AddEffects(EF_BONEMERGE)
    self.m_Gloves:AddEffects(EF_BONEMERGE_FASTCULL)
    self.m_Gloves:AddEffects(EF_PARENT_ANIMATES)
    self.m_Gloves:SetParent(self.m_Rig)
    self.m_Gloves.m_IsHandsHelper = true
    if IsValid(self.m_Rig) then self.m_Rig.m_ChildrenDirty = true end

    function self.m_Gloves:CanDraw()
        if gmod.GetGamemode().ForcePlayerHands then
            return false
        end

        local rig = MWC_RIGS[getCVString("mwc_rig", "chands")]
        local gloves = MWC_GLOVES[getCVString("mwc_gloves", "")]

        if gloves == nil or rig == nil then
            --checks rig as well since it draws it
            return false
        end

        return true
    end

    function self.m_Gloves:DrawHandsDirect(flags)
        if not self:CanDraw() then
            return
        end

        local mdl = MWC_GLOVES[getCVString("mwc_gloves", "")].Model
        if self.m_CachedModel ~= mdl then
            self.m_CachedModel = mdl
            self:SetModel(mdl)
        end

        local skin = getCVInt("mwc_gloves_skin", 0)
        if self.m_CachedSkin ~= skin then
            self.m_CachedSkin = skin
            self:SetSkin(skin)
        end
        self:DrawModel(flags)
    end

    mwc_utils.DealWithFullUpdate(self.m_Gloves)
end

function ENT:CreateCHands()
    self.m_CHands = ClientsideModel(Model("models/weapons/c_arms_hev.mdl"), self.RenderGroup)
    self.m_CHands:SetRenderMode(self.RenderMode)
    self.m_CHands:SetNoDraw(true)
    self.m_CHands:AddEffects(EF_BONEMERGE)
    self.m_CHands:AddEffects(EF_BONEMERGE_FASTCULL)
    self.m_CHands:AddEffects(EF_PARENT_ANIMATES)
    self.m_CHands:SetParent(self)
    self.m_CHands.m_IsHandsHelper = true

    function self.m_CHands:CanDraw()
        local rig = getCVString("mwc_rig", "chands")

        if rig ~= "chands" and mwc_hand_rigs.Get(rig) == nil and not gmod.GetGamemode().ForcePlayerHands then
            return false
        end

        return IsValid(LocalPlayer():GetHands())
    end

    function self.m_CHands:GetPlayerColor()
        return LocalPlayer():GetPlayerColor()
    end

    function self.m_CHands:DrawHandsDirect(flags)
        if not self:CanDraw() then
            return
        end

        --fork: the chosen selectable c_arms rig, or the player's own hands (mwc_hand_rigs)
        mwc_hand_rigs.Dress(self, LocalPlayer():GetHands())

        self:DrawModel(flags)
    end

    mwc_utils.DealWithFullUpdate(self.m_CHands)
end 

ENT.m_LastAnim = -1

function ENT:PlaySequence(anim, rate, cycle)
    rate = rate || 1
    cycle = cycle || 0
    
    if (self.m_LastAnim != anim) then
        self.m_MiscGripTarget = 1
        self.m_RightHandGripTarget = 1
        self.m_LeftHandGripTarget = 1
    end

    self.m_LastAnim = anim
    self:ResetSequence(anim)
    self:SetPlaybackRate(rate)
    self:SetCycle(cycle)
end

----------------------------------------------------

net.Receive("mwc_viewmodelanim", function(len)
    local ent = net.ReadEntity()
    local rate = net.ReadFloat() 
    local animId = net.ReadUInt(16)
    local tick = net.ReadUInt(16)
    --fork: seconds into the clip the server started it at (mg_viewmodel PlayAnimation's startTime)
    local startTime = net.ReadFloat()

    if (!IsValid(ent)) then
        return 
    end

    ent.m_AnimFromServer = {
        Rate = rate,
        Tick = tick,
        AnimID = animId,
        TimeDifference = (ent:GetOwner():IsCarriedByLocalPlayer() and LocalPlayer():Ping() / 1000 or 0) + startTime
    }
end) 

local function IsMWCWeapon(w)
    return IsValid(w) and (w.IsMWCBase == true or w.Base == "mwc_base" or weapons.IsBasedOn(w:GetClass(), "mwc_base"))
end

local function CanPlayGCALOnMWC(weapon)
    if not IsMWCWeapon(weapon) then return true end
    local currentTask = weapon.Tasks and weapon.Tasks[weapon:GetCurrentTask()]
    local cvSprint = GetConVar("mwc_sv_sprintgcal")
    local allowSprint = cvSprint ~= nil and cvSprint:GetBool()
    local inOkayTask = (not currentTask) or (allowSprint and currentTask.Flag == "Sprinting")
    local vm = weapon.GetViewModel and weapon:GetViewModel()
    local canDrawHands = IsValid(vm) and IsValid(vm.m_CHands) and vm.m_CHands:CanDraw()
    return inOkayTask and canDrawHands
end

local gcalStrategyRegistered = false
local function RegisterMWCGCALStrategy()
    if gcalStrategyRegistered then return end
    local gcal = rawget(_G, "GCAL")
    if gcal == nil or not isfunction(gcal.RegisterWeaponBaseStrategy) then return end
    gcalStrategyRegistered = true

    gcal:RegisterWeaponBaseStrategy("mwc_base", {
        detect = function(_, weapon)
            return IsMWCWeapon(weapon)
        end,
        resolveViewModel = function(_, weapon, vm)
            local mwcVM = weapon.GetViewModel and weapon:GetViewModel()
            return IsValid(mwcVM) and mwcVM or vm
        end,
        resolveLegsViewModel = function(_, weapon, vm)
            local mwcVM = weapon.GetViewModel and weapon:GetViewModel()
            return IsValid(mwcVM) and mwcVM or vm
        end,
        resolveArmTarget = function(_, weapon, vm, handsEnt, targetBones)
            local mwcVM = weapon.GetViewModel and weapon:GetViewModel()
            local targetVM = IsValid(mwcVM) and mwcVM or vm
            local targetHands = (IsValid(mwcVM) and IsValid(mwcVM.m_CHands)) and mwcVM.m_CHands or handsEnt
            return gcal:FindArmTarget(targetVM, targetHands, targetBones)
        end,
        prePlayAnim = function(_, weapon)
            if not CanPlayGCALOnMWC(weapon) then return false end
        end,
        preActCheck = function(_, weapon)
            if IsMWCWeapon(weapon) then return true end
        end,
    })
end

RegisterMWCGCALStrategy()
hook.Add("InitPostEntity", "MWC_RegisterGCALStrategy", RegisterMWCGCALStrategy)
hook.Add("PostGamemodeLoaded", "MWC_RegisterGCALStrategy", RegisterMWCGCALStrategy)

-- Keep ValveBiped c_hands shoulders/clavicles behind and below the camera plane so bulky or
-- short-sleeved Workshop c_arms never poke into the lower screen corners on CoD animations
-- that push j_shoulder forward (and during the customization camera pullback). Forearm and
-- hand matrices stay untouched so grip alignment and animations are unaffected.
local SHOULDER_MAX_FWD = -5.5
local SHOULDER_MAX_UP = -8.5
local SHOULDER_Z_RAMP_START = -12.0
local SHOULDER_Z_RAMP_SPAN = 6.0
local SHOULDER_MAX_STRETCH = 2.5

local shoulderScratchScale = Vector(1, 1, 1)
local shoulderScratchPos = Vector()
local shoulderScratchOldVec = Vector()
local shoulderScratchNewVec = Vector()
local shoulderScratchAxis = Vector()
local shoulderScratchMat = Matrix()
local shoulderZeroAng = Angle(0, 0, 0)

local function cacheShoulderBones(vm, mdl)
    vm.m_CachedShoulderModel = mdl
    vm.m_CachedShoulderBones = {
        {
            clav = mdl and (vm:LookupBone("ValveBiped.Bip01_L_Clavicle") or -1) or -1,
            upper = mdl and (vm:LookupBone("ValveBiped.Bip01_L_UpperArm") or -1) or -1,
            fore = mdl and (vm:LookupBone("ValveBiped.Bip01_L_Forearm") or -1) or -1
        },
        {
            clav = mdl and (vm:LookupBone("ValveBiped.Bip01_R_Clavicle") or -1) or -1,
            upper = mdl and (vm:LookupBone("ValveBiped.Bip01_R_UpperArm") or -1) or -1,
            fore = mdl and (vm:LookupBone("ValveBiped.Bip01_R_Forearm") or -1) or -1
        }
    }
end

function ENT:ClampCHandsShoulders()
    local ch = self.m_CHands
    if not IsValid(ch) or not ch:CanDraw() then return end

    local mdl = self:GetModel()
    if self.m_CachedShoulderModel ~= mdl then
        cacheShoulderBones(self, mdl)
    end

    local bones = self.m_CachedShoulderBones
    if not bones then return end

    local eyePos, eyeAng = EyePos(), EyeAngles()
    for i = 1, 2 do
        local b = bones[i]
        local bUp, bFo = b.upper, b.fore
        if bUp >= 0 and bFo >= 0 then
            local mUp = self:GetBoneMatrix(bUp)
            local mFo = self:GetBoneMatrix(bFo)
            if mUp and mFo then
                local pUp = mUp:GetTranslation()
                local pFo = mFo:GetTranslation()
                shoulderScratchOldVec:SetUnpacked(pFo.x - pUp.x, pFo.y - pUp.y, pFo.z - pUp.z)
                local oldLen = shoulderScratchOldVec:Length()
                if oldLen >= 2 then
                    local lpUp = WorldToLocal(pUp, shoulderZeroAng, eyePos, eyeAng)
                    local lpFo = WorldToLocal(pFo, shoulderZeroAng, eyePos, eyeAng)

                    local targetX = lpUp.x > SHOULDER_MAX_FWD and SHOULDER_MAX_FWD or lpUp.x
                    if targetX > lpFo.x - 2 then
                        targetX = math.min(lpUp.x, lpFo.x - 2)
                    end

                    local zWeight = math.Clamp((lpUp.x - SHOULDER_Z_RAMP_START) / SHOULDER_Z_RAMP_SPAN, 0, 1)
                    local targetZ = (lpUp.z > SHOULDER_MAX_UP and zWeight > 0)
                        and Lerp(zWeight, lpUp.z, SHOULDER_MAX_UP) or lpUp.z

                    if math.abs(targetX - lpUp.x) > 0.01 or math.abs(targetZ - lpUp.z) > 0.01 then
                        shoulderScratchPos:SetUnpacked(targetX, lpUp.y, targetZ)
                        local pUpNew = LocalToWorld(shoulderScratchPos, shoulderZeroAng, eyePos, eyeAng)
                        shoulderScratchNewVec:SetUnpacked(pFo.x - pUpNew.x, pFo.y - pUpNew.y, pFo.z - pUpNew.z)
                        local newLen = shoulderScratchNewVec:Length()
                        if newLen > 2 then
                            local maxLen = oldLen * SHOULDER_MAX_STRETCH
                            if newLen > maxLen then
                                local s = maxLen / newLen
                                pUpNew:SetUnpacked(
                                    pFo.x - shoulderScratchNewVec.x * s,
                                    pFo.y - shoulderScratchNewVec.y * s,
                                    pFo.z - shoulderScratchNewVec.z * s
                                )
                                shoulderScratchNewVec:Mul(s)
                                newLen = maxLen
                            end

                            local invOld = 1 / oldLen
                            local invNew = 1 / newLen
                            local ox = shoulderScratchOldVec.x * invOld
                            local oy = shoulderScratchOldVec.y * invOld
                            local oz = shoulderScratchOldVec.z * invOld
                            local nx = shoulderScratchNewVec.x * invNew
                            local ny = shoulderScratchNewVec.y * invNew
                            local nz = shoulderScratchNewVec.z * invNew

                            local angUp = mUp:GetAngles()
                            local dot = math.Clamp(ox * nx + oy * ny + oz * nz, -1, 1)
                            if dot < 0.9999 then
                                local cx = oy * nz - oz * ny
                                local cy = oz * nx - ox * nz
                                local cz = ox * ny - oy * nx
                                local clen = math.sqrt(cx * cx + cy * cy + cz * cz)
                                if clen > 1e-5 then
                                    local invC = 1 / clen
                                    shoulderScratchAxis:SetUnpacked(cx * invC, cy * invC, cz * invC)
                                    angUp:RotateAroundAxis(shoulderScratchAxis, math.deg(math.acos(dot)))
                                end
                            end

                            shoulderScratchMat:Identity()
                            shoulderScratchMat:SetTranslation(pUpNew)
                            shoulderScratchMat:SetAngles(angUp)
                            shoulderScratchScale:SetUnpacked(newLen * invOld, 1, 1)
                            shoulderScratchMat:Scale(shoulderScratchScale)
                            self:SetBoneMatrix(bUp, shoulderScratchMat)

                            local bCl = b.clav
                            if bCl >= 0 then
                                local mCl = self:GetBoneMatrix(bCl)
                                if mCl then
                                    local lpCl = WorldToLocal(mCl:GetTranslation(), shoulderZeroAng, eyePos, eyeAng)
                                    shoulderScratchPos:SetUnpacked(math.min(lpCl.x, targetX - 2), lpCl.y, math.min(lpCl.z, targetZ))
                                    mCl:SetTranslation(LocalToWorld(shoulderScratchPos, shoulderZeroAng, eyePos, eyeAng))
                                    self:SetBoneMatrix(bCl, mCl)
                                end
                            end
                        end
                    else
                        local bCl = b.clav
                        if bCl >= 0 then
                            local mCl = self:GetBoneMatrix(bCl)
                            if mCl then
                                local lpCl = WorldToLocal(mCl:GetTranslation(), shoulderZeroAng, eyePos, eyeAng)
                                if lpCl.x > SHOULDER_MAX_FWD then
                                    shoulderScratchPos:SetUnpacked(SHOULDER_MAX_FWD, lpCl.y, math.min(lpCl.z, SHOULDER_MAX_UP))
                                    mCl:SetTranslation(LocalToWorld(shoulderScratchPos, shoulderZeroAng, eyePos, eyeAng))
                                    self:SetBoneMatrix(bCl, mCl)
                                end
                            end
                        end
                    end
                end
            end
        end
    end
end