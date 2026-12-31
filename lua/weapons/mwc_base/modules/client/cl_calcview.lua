AddCSLuaFile()

require("mwc_utils")
require("mwc_math")
require("mwc_scopes")
require("mwc_ghosts_attachments")
require("mwc_recoil")
require("mwc_flinch")
require("mwc_lean")
require("mwc_quick_knife")

local CV = {}
local function getCVInt(name, default)
    local cv = CV[name]
    if cv == nil then
        cv = GetConVar(name)
        if cv ~= nil then
            CV[name] = cv
        else
            return default
        end
    end
    return cv:GetInt()
end

local scratchVPos, scratchVAng = Vector(), Angle()

function SWEP:CalcView(ply, pos, ang, fov)
    --fork: Ghosts' lean rolls the camera, and the gun with it (mwc_lean); the leaned eye is already in pos
    ang.r = ang.r + mwc_lean.ViewRoll(self)
    --fork: one breathing sample per frame, taken before the viewmodel, drives the model, reticle and lens
    mwc_scopes.SampleBreathing(self)
    --fork: and whether a dual render lens is open (mwc_scopes)
    mwc_scopes.UpdateDualRender(self)
    --do vm first
    local vm = self:GetViewModel()
    
    if IsValid(vm) and getCVInt("mwc_debug_vmrender", 1) >= 1 then
        vm:AdvanceAnimation()
        scratchVPos:Set(pos)
        scratchVAng:Set(ang)

        if getCVInt("mwc_debug_freeview", 0) <= 0 then
            vm:CalcViewModelView(scratchVPos, scratchVAng)
            --fork: Ghosts' quick knife: its arms take the gun's place, the gun drops under the view (mwc_quick_knife)
            mwc_quick_knife.UpdateViewModel(self, vm, scratchVPos, scratchVAng)
            --fork: MW2's offhand: the item's own viewmodel in the gun's place while it's in hand (mwc_offhand)
            if (mwc_offhand) then mwc_offhand.UpdateViewModel(self, vm, scratchVPos, scratchVAng) end
            vm:SetRenderOrigin(scratchVPos)
            vm:SetRenderAngles(scratchVAng)
        end

        vm:CalcView(pos, ang)
        vm:SetNoDraw(false)
    end

    ang.p = math.Clamp(ang.p, -89, 89)

    local ft = FrameTime()
    local rpm = math.Clamp(self.Primary.RPM / 10, 55, 90)
    local rate = 60 / (rpm * 10)
    rate = 20 - (rate * 100)
    self.Camera.Shake = mwc_math.SafeLerp(rate * ft, self.Camera.Shake, 0)

    local shake = self.Camera.Shake
    if (shake > 0.0001) then
        local aimDelta = self:GetAimDelta()
        local phase = CurTime() * rpm
        local pitch = (math.cos(phase) * (shake * 0.5)) * mwc_math.SafeLerp(aimDelta, 1, 0.4)
        local shakeMul = shake * Lerp(aimDelta, 1, self.Recoil.AdsShakeMultiplier || 1)
        ang.p = ang.p + pitch * shakeMul
        ang.r = ang.r + math.sin(phase) * shakeMul
    end

    --fork: Ghosts' recoil replaces MW Base's punch: its view kick is in the aim, all but the roll, which is only drawn
    --(mwc_recoil)
    local _, _, kickRoll = mwc_recoil.ViewKick()
    ang.r = ang.r + kickRoll
    --fork: and IW's flinch, whose roll is also only drawn (mwc_flinch)
    ang.r = ang.r + mwc_flinch.ViewRoll()

    --breathing
    --fork: the networked angle already eases in and out of a hold, and another filter here would trail the bullets;
    --pitch and yaw only, as the weapon idle's roll belongs to the gun
    local breath, breathScale = self.Camera.LerpBreathing, mwc_scopes.CameraBreathScale(self)
    ang.p = ang.p + breath.p * breathScale
    ang.y = ang.y + breath.y * breathScale
        
    --end breathing

    if shake > 0.0001 then
        local pr, yr = math.rad(ang.p), math.rad(ang.y)
        local cp = math.cos(pr)
        pos.x = pos.x - cp * math.cos(yr) * shake
        pos.y = pos.y - cp * math.sin(yr) * shake
        pos.z = pos.z + math.sin(pr) * shake
    end

    if (self.Cone.DecreaseEveryShot != nil && self.Cone.MinDecreaseEveryShot != nil) then
        local mul = self:GetConeDecreaseEveryShotMultiplier()
        local delta = 1 - mul
        self.Camera.SprayEffect = mwc_math.SafeLerp(10 * ft, self.Camera.SprayEffect, delta * 10)
    end

    --fork: the zoom fraction (GetZoomDelta); a 2D overlay scope's is instant, not eased (mwc_scopes, Javelin CLU)
    if self.IW4AdsOverlay == true or (mwc_scopes.Is2DSight ~= nil and mwc_scopes.Is2DSight(self:GetSight())) then
        self.Camera.AimDelta = self:GetZoomDelta()
    else
        self.Camera.AimDelta = mwc_math.SafeLerp(20 * ft, self.Camera.AimDelta, self:GetZoomDelta())
    end
    self.Camera.AimModeDelta = mwc_math.SafeLerp(20 * ft, self.Camera.AimModeDelta || 0, self:GetAimModeDelta())

    local diff = self:HasFlag("Reloading") && 0.05 || 0

    self.Camera.FovAdditive = mwc_math.SafeLerp(10 * ft, self.Camera.FovAdditive, diff)
    
    local zoom = Lerp(self.Camera.AimModeDelta, self.Zoom.FovMultiplier, 0.9)
    --fork: Ghosts ADS FOVs, and the variable zoom's stages, are absolute FOVs rather than multipliers
    local nativeFov = self.Zoom.GhostsADSFOV
    --fork: a Ghosts hybrid's flipped sight has an FOV of its own (the thermal hybrid's red dot)
    if (nativeFov && self.Zoom.GhostsADSFOVAlt) then
        nativeFov = Lerp(self.Camera.AimModeDelta, nativeFov, self.Zoom.GhostsADSFOVAlt)
    end
    local variable = self:GetVariableZoom()
    if variable then
        nativeFov = mwc_ghosts_attachments.VariableZoomFOV(variable, self:GetGhostsZoomLevel(), 65)
    end
    if nativeFov then
        self.Camera.GhostsNativeFOV = mwc_math.SafeLerp(15 * ft, self.Camera.GhostsNativeFOV or nativeFov,
            nativeFov)
        zoom = self.Camera.GhostsNativeFOV / 65
    else
        self.Camera.GhostsNativeFOV = nil
    end
    local fovMultiplier = mwc_math.SafeLerp(self.Camera.AimDelta, 1, zoom + self.Camera.FovAdditive)
    --fork: Ghosts' dual render (mwc_scopes) takes the scope's full zoom at once when the lens opens, and none before;
    --the world around the lens is drawn at the unzoomed FOV
    if (mwc_scopes.UsesDualRender(self)) then
        fovMultiplier = mwc_scopes.DualBlend(self) != nil && (zoom + self.Camera.FovAdditive) || 1
    end

    local spray = Lerp(self.Camera.AimDelta, self.Camera.SprayEffect, 0)
    self.Camera.DualFov = fov + (shake * 1.5) - spray
    fov = (fov * fovMultiplier) + (shake * 1.5)
    fov = fov - spray
    self.Camera.Fov = fov

    --fork: the viewmodel ran before this frame's FOV was known, and the engine offsets the gun's FOV by the view's.
    --Its compensation (mg_viewmodel) is redone with this FOV, as a dual render lens changes it within one frame.
    if (IsValid(vm) && vm.m_ViewModelFovFrame == FrameNumber()) then
        self.ViewModelFOV = vm.m_ViewModelFovBase - (fov - GetViewEntity():GetFOV())
    end

    --customization
    local bCustomizing = self:HasFlag("Customizing")

    self.Camera.LerpCustomization = mwc_math.SafeLerp(5 * ft, self.Camera.LerpCustomization, mwc_math.btn(bCustomizing))

    local lerp = self.Camera.LerpCustomization
    if lerp > 0.0001 then
        local dist = lerp * -3
        local pr, yr = math.rad(ang.p), math.rad(ang.y)
        local cp = math.cos(pr)
        pos.x = pos.x + cp * math.cos(yr) * dist
        pos.y = pos.y + cp * math.sin(yr) * dist
        pos.z = pos.z - math.sin(pr) * dist
    end

    return pos, ang, fov
end

function SWEP:PostDrawViewModel(viewmodel, player, weapon) end --ignore me
