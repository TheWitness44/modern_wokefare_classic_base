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
        CV[name] = cv
    end
    return cv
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
    self.m_Rig:AddEffects(EF_BONEMERGE)
    self.m_Rig:AddEffects(EF_BONEMERGE_FASTCULL)
    self.m_Rig:AddEffects(EF_PARENT_ANIMATES)
    self.m_Rig:SetParent(self)

    function self.m_Rig:CanDraw()
        if (self:GetNoDraw()) then
            return false
        end

        if (gmod.GetGamemode().ForcePlayerHands) then
            return false
        end

        local rig = MWC_RIGS[getCV("mgbase_rig"):GetString()]

        if (rig == nil) then
            return false
        end

        return true
    end

    function self.m_Rig:RenderOverride(flags)
        if not self:CanDraw() then
            return
        end

        local mdl = MWC_RIGS[getCV("mgbase_rig"):GetString()].Model
        if self.m_CachedModel ~= mdl then
            self.m_CachedModel = mdl
            self:SetModel(mdl)
        end

        local skin = getCV("mgbase_rig_skin"):GetInt()
        if self.m_CachedSkin ~= skin then
            self.m_CachedSkin = skin
            self:SetSkin(skin)
        end
        --self:DrawModel(flags)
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
    self.m_Gloves:AddEffects(EF_BONEMERGE)
    self.m_Gloves:AddEffects(EF_BONEMERGE_FASTCULL)
    self.m_Gloves:AddEffects(EF_PARENT_ANIMATES)
    self.m_Gloves:SetParent(self.m_Rig)

    function self.m_Gloves:CanDraw()
        if (self:GetNoDraw()) then
            return false
        end

        if (gmod.GetGamemode().ForcePlayerHands) then
            return false
        end
        
        local rig = MWC_RIGS[getCV("mgbase_rig"):GetString()]
        local gloves = MWC_GLOVES[getCV("mgbase_gloves"):GetString()]
        
        if (gloves == nil || rig == nil) then
            --checks rig as well since it draws it
            return false
        end

        return true
    end

    function self.m_Gloves:RenderOverride(flags)
        if not self:CanDraw() then
            return
        end

        local mdl = MWC_GLOVES[getCV("mgbase_gloves"):GetString()].Model
        if self.m_CachedModel ~= mdl then
            self.m_CachedModel = mdl
            self:SetModel(mdl)
        end

        local skin = getCV("mgbase_gloves_skin"):GetInt()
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
    self.m_CHands:AddEffects(EF_BONEMERGE)
    self.m_CHands:AddEffects(EF_BONEMERGE_FASTCULL)
    self.m_CHands:AddEffects(EF_PARENT_ANIMATES)
    self.m_CHands:SetParent(self)

    function self.m_CHands:CanDraw()
        if (self:GetNoDraw()) then
            return false
        end

        local rig = getCV("mgbase_rig"):GetString()

        if (rig ~= "chands" and mwc_hand_rigs.Get(rig) == nil and not gmod.GetGamemode().ForcePlayerHands) then
            return false
        end
        
        return IsValid(LocalPlayer():GetHands())
    end

    function self.m_CHands:GetPlayerColor()
        return LocalPlayer():GetPlayerColor()
    end

    function self.m_CHands:RenderOverride(flags)
        if (!self:CanDraw()) then
            return
        end
        
        local p = LocalPlayer()
        local gcal = rawget(_G, "GCAL")
        if gcal ~= nil and istable(gcal.ActiveTracks) and next(gcal.ActiveTracks) ~= nil then
            local hands = p:GetHands()
            if IsValid(hands) then
                hands:SetParent(self:GetParent())
                hands:DrawModel(flags)
                return
            end
        end
        
        --fork: the chosen selectable c_arms rig, or the player's own hands (mwc_hand_rigs)
        mwc_hand_rigs.Dress(self, p:GetHands())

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
    return IsValid(w) and (w.Base == "mwc_base" or weapons.IsBasedOn(w:GetClass(), "mwc_base"))
end

local function CanPlayGCALOnMWC(weapon)
    if not IsMWCWeapon(weapon) then return true end
    local currentTask = weapon.Tasks and weapon.Tasks[weapon:GetCurrentTask()]
    local cvSprint = GetConVar("mgbase_sv_sprintgcal")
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