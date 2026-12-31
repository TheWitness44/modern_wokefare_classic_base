AddCSLuaFile()

function SWEP:CanAim()
    if (self:GetCurrentTask() > 0 && !self.Tasks[self:GetCurrentTask()].bCanAim) then
        return false
    end

    return !self:HasFlag("UsingUnderbarrel")
end

local cvToggleAimCL
local cvSensAds, cvSensTac

local function isToggleAimEnabled(owner)
    if CLIENT and owner == LocalPlayer() then
        cvToggleAimCL = cvToggleAimCL or GetConVar("mwc_toggleaim")
        return cvToggleAimCL ~= nil and cvToggleAimCL:GetInt() >= 1
    end
    local now = CurTime()
    if now >= (owner.m_MWCToggleAimPoll or 0) then
        owner.m_MWCToggleAimPoll = now + 0.5
        owner.m_MWCToggleAimVal = owner:GetInfoNum("mwc_toggleaim", 0) >= 1
    end
    return owner.m_MWCToggleAimVal == true
end

function SWEP:AimLogic()
    local owner = self:GetOwner()
    local bAimFlag = self:HasFlag("Aiming")

    if self:CanAim() then
        if isToggleAimEnabled(owner) then
            if owner:KeyPressed(IN_ATTACK2) then
                self:ToggleFlag("Aiming")
            end
        else
            if owner:KeyDown(IN_ATTACK2) or (self.UseLauncherLogic and owner:KeyDown(IN_ATTACK)) then
                self:AddFlag("Aiming")
                if self.UseLauncherLogic and self:GetAimDelta() == 1 and owner:KeyDown(IN_ATTACK) then
                    self:TrySetTask("PrimaryFire")
                end
            else
                self:RemoveFlag("Aiming")
            end
        end
    else
        self:RemoveFlag("Aiming")
    end

    local nowAiming = self:HasFlag("Aiming")
    local curAim = self:GetAimDelta()

    if nowAiming then
        if not bAimFlag and self:GetCurrentTask() == 0 then
            self:PlayViewModelAnimation("Ads_In")
        end

        if curAim < 1 then
            local iw4 = rawget(_G, "IW4")
            local thirdPerson = iw4 and iw4.ThirdPerson
            local adsScale = (thirdPerson and thirdPerson.Active(owner, self)) and thirdPerson.ADS_TIME_SCALE or 1
            adsScale = adsScale * mwc_perks.AdsScale(owner)
            local speed = adsScale / self:GetAnimLength("Ads_In")
            self:SetAimDelta(math.min(curAim + speed * FrameTime(), 1))
        end
    else
        if bAimFlag and self:GetCurrentTask() == 0 then
            self:PlayViewModelAnimation("Ads_Out")
        end

        if curAim > 0 then
            local iw4 = rawget(_G, "IW4")
            local thirdPerson = iw4 and iw4.ThirdPerson
            local adsScale = (thirdPerson and thirdPerson.Active(owner, self)) and thirdPerson.ADS_TIME_SCALE or 1
            adsScale = adsScale * mwc_perks.AdsScale(owner)
            local speed = adsScale / self:GetAnimLength("Ads_Out")
            self:SetAimDelta(math.max(curAim - speed * FrameTime(), 0))
        end
    end

    --breathe
    self:BreathingModule()
    self:TrackingModule()
end

--fork: the IW engines' ADS zoom timing. Zoom.AdsZoomInFrac and AdsZoomOutFrac (the WeaponDef's fAdsZoomInFrac and
--fAdsZoomOutFrac) zoom the view over only the last part of the raise and the first part of the drop:
--clamp((aim - (1 - frac)) / frac, 0, 1), where a frac of 0 holds the hip view until full ADS. Unset, it's the aim
--fraction. A 2D overlay scope (mwc_scopes, the client's mwc_cl_scope_2d) zooms at full ADS and drops the zoom as
--soon as the aim does, as MW2's snipers' 0 fracs do (USER 2026-10-19: instant, the M200's too).
function SWEP:GetZoomDelta()
    local aimDelta = self:GetAimDelta()
    if aimDelta <= 0 then return 0 end
    if aimDelta >= 1 then return 1 end

    local frac = self.Zoom.AdsZoomInFrac
    local instant = self.IW4AdsOverlay == true
        or (mwc_scopes ~= nil and mwc_scopes.Is2DSight ~= nil and mwc_scopes.Is2DSight(self:GetSight()))
    if frac == nil and not instant then return aimDelta end

    if not self:HasFlag("Aiming") then
        frac = self.Zoom.AdsZoomOutFrac or frac
    end

    if instant or frac <= 0 then return 0 end

    return math.Clamp((aimDelta - (1 - frac)) / frac, 0, 1)
end

--fork: the game's own ADS motion for mg_viewmodel (SWEP.AdsMotions, generated into each gun's ads_motion.lua): the
--set for the kind of sight mounted when the gun's game has a clip for it, else the gun's own ("Default"). Without one,
--mg_viewmodel springs to the aim offset. A sight can name its kind itself (AdsMotion, then AdsMotionFallback: IW7's ELO
--plays the EMC's ELO clip, or a gun's red dot clip).
local ADS_MOTION_SIGHTS = {
    att_ghosts_reflex = "reflex", att_iw5_reddot = "reflex", att_iw4_reddot = "reflex",
    att_ghosts_eotech = "eotech",
    att_ghosts_acog = "acog",
    att_ghosts_thermal_hybrid = "thermal", att_iw4_thermal = "thermal",
    att_ghosts_variable_zoom = "scope", att_iw5_mk14_scope = "scope", att_iw4_m200_scope = "scope",
    att_iw4_barrett_scope = "scope", att_iw4_m21ebr_scope = "scope", att_iw4_wa2000_scope = "scope"
}

function SWEP:GetAdsMotion()
    local motions = self.AdsMotions
    if (motions == nil) then return end

    local sight = self:GetSight()
    if (sight == nil) then return motions.Default end

    local kind = sight.AdsMotion || ADS_MOTION_SIGHTS[sight.ClassName]
    local fallback = sight.AdsMotionFallback
    return kind && motions[kind] || fallback && motions[fallback] || motions.Default
end

--fork: the server advances the breathing every tick, between shots too; clients read its networked angle
function SWEP:BreathingModule()
    self:GetBreathingSwayAngle()
end

function SWEP:CalcAngleDifference(AngA, AngB) 
    local difference = 0

    difference = difference + math.abs(math.AngleDifference(AngA.p, AngB.p))
    difference = difference + math.abs(math.AngleDifference(AngA.r, AngB.r))
    difference = difference + math.abs(math.AngleDifference(AngA.y, AngB.y))

    return difference
end

function SWEP:TrackingModule() 

    if !self.TrackingInfo then return end
    if CLIENT then return end

    if self:GetTrackedEntity() != NULL && !self:GetTrackedEntity():IsValid() then 
        self:StopTrackingEntity()
        self:StopPingingEntity()
    end

    if self:GetPingedEntity() != NULL && !self:GetPingedEntity():IsValid() then 
        self:StopTrackingEntity()
        self:StopPingingEntity()
    end

    local angleForgiveness = 3.5

    local dir
    if self:GetPingedEntity():IsValid() then
        dir = self:GetPingedEntity():WorldSpaceCenter() - self:GetOwner():GetShootPos()
        dir = dir:Angle() 
    end


    if self:GetAimDelta() <= 0.8 then 
        if self:GetTrackedEntity():IsValid() || self:GetPingedEntity():IsValid() then
            self:StopPingingEntity()
            self:StopTrackingEntity() 
        end
    else

        local tr = self:GetOwner():GetEyeTrace()

        if self:GetPingedEntity():IsValid() && self:CalcAngleDifference(self:GetOwner():EyeAngles(), dir) < angleForgiveness then 
            if !self:GetTrackedEntity():IsValid() then
                if CurTime() >= self.PingData.TrackTime then 
                    self:StartTrackingEntity(self:GetPingedEntity())
                else 
                    for k, v in pairs(self.PingData.Pings) do 
                        if !v.WasActivated && CurTime() >= v.Time then 
                            self:EmitSound(self.TrackingInfo.PingSound)
                            v.WasActivated = true
                        end
                    end 
                end

            end
        elseif self:CanTrackEntity(tr.Entity) then 
            if !self.PingData then 
                self:StartPingingEntity(tr.Entity)
            end
        elseif tr.HitWorld || !self:CanTrackEntity(tr.Entity) then 

            if self:GetPingedEntity():IsValid() then
                local dir = self:GetPingedEntity():WorldSpaceAABB() - self:GetOwner():WorldSpaceAABB()
                dir = dir:Angle()
                if self:CalcAngleDifference(self:GetOwner():EyeAngles(), dir) > angleForgiveness then 
                    self:StopPingingEntity()
                    self:StopTrackingEntity()
                end
            end

            if self.TrackingInfo.TrackWorldPositions && !self:GetPingedEntity() then
                self.TrackedPosition = tr.HitPos
                self:SetTrackedEntity(NULL) 
            end
        else 
            self:StopTrackingEntity()
        end 

    end
end

function SWEP:StartTrackingEntity(ent) 
    if !self:CanTrackEntity(ent) then return end
    self:SetTrackedEntity(ent)
    self:StopPingingEntity()
    self.TrackedEntity = ent
    self.TrackingSound = self:StartLoopingSound(self.TrackingInfo.Sound) --self.TrackingInfo.Sound
end

function SWEP:StopTrackingEntity() 
    self:SetTrackedEntity(NULL)
    self.TrackedEntity = NULL
    self:GetOwner():SendLua("LocalPlayer():GetActiveWeapon():SetTrackedEntity(nil)")
    if self.TrackingSound then
        self:StopLoopingSound(self.TrackingSound) 
    end
end

function SWEP:StartPingingEntity(ent) 
    if !self:CanTrackEntity(ent) then return end
    self:SetPingedEntity(ent)
    self.PingData = {
        TrackTime = CurTime() + self.TrackingInfo.PingTime * (self.TrackingInfo.PingCount + 1) - self.TrackingInfo.PingTime,
        Pings = {}
    }

    for i = 1, self.TrackingInfo.PingCount, 1 do 
        self.PingData.Pings[i] = {
            Time = (CurTime() + self.TrackingInfo.PingTime * i) - self.TrackingInfo.PingTime,
            WasActivated = false,
        }
    end
end

function SWEP:StopPingingEntity() 
    self:SetPingedEntity(nil)
    self:GetOwner():SendLua("LocalPlayer():GetActiveWeapon():SetPingedEntity(nil)")
    self.PingData = nil
end

function SWEP:GetPingedEntity() 
    return self:GetNWEntity("f_PingedEntity", nil)
end

function SWEP:SetPingedEntity(ent) 
    self:SetNWEntity("f_PingedEntity", ent)
end

function SWEP:GetTrackedEntity() 
    return self:GetNWEntity("f_TrackedEntity", nil)
end

function SWEP:SetTrackedEntity(ent) 
    self:SetNWEntity("f_TrackedEntity", ent)
end

function SWEP:CanTrackEntity(ent) 
    return ent:IsNPC() 
    || ent:IsNextBot() 
    || ent:IsVehicle() 
    || ent:IsPlayer()
    || ent.IS_DRONE --drones rewrite
    || ent.LVS --LVS
end

local cvSensitivityAds = CLIENT and GetConVar("mwc_sensitivity_ads") or nil

function SWEP:AdjustMouseSensitivity()
    if not cvSensitivityAds then
        cvSensitivityAds = GetConVar("mwc_sensitivity_ads")
    end
    local mul = cvSensitivityAds and cvSensitivityAds:GetFloat() or 1
    local zoom = self.Zoom.FovMultiplier
    if self.Camera and self.Camera.GhostsNativeFOV then
        zoom = self.Camera.GhostsNativeFOV / 65
    end

    if self:GetAimModeDelta() < 0.9 then
        mul = mul * zoom
    end

    local delta = self:GetZoomDelta()
    if mwc_scopes ~= nil and mwc_scopes.UsesDualRender ~= nil and mwc_scopes.UsesDualRender(self) then
        delta = mwc_scopes.DualBlend(self) ~= nil and 1 or 0
    end

    return Lerp(delta, 1, mul)
end