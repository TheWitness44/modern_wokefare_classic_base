require("mwc_math")
require("mwc_utils")
require("mwc_scopes")
require("mwc_bob")
require("mwc_breath")
require("mwc_lean")
require("mwc_recoil")
require("mwc_quick_knife")
require("mwc_hybrid_tilt")
require("mwc_iwmotion")
require("mwc_prone_motion")

local lerp = Lerp
local clamp = math.Clamp
local safeLerp = mwc_math.SafeLerp
local realFrameTime = RealFrameTime
local isSinglePlayer = game.SinglePlayer()
local math_sin, math_cos, math_rad = math.sin, math.cos, math.rad

local axisScratch = Vector()

-- Adds (right * rx + forward * fy + up * uz) to `pos` from `ang` without allocating 3 temporary Vectors via ang:Right()/Forward()/Up()
local function addLocalOffset(pos, ang, rx, fy, uz)
    if rx == 0 and fy == 0 and uz == 0 then return end
    local pr, yr, rr = math_rad(ang.p), math_rad(ang.y), math_rad(ang.r)
    local sp, cp = math_sin(pr), math_cos(pr)
    local sy, cy = math_sin(yr), math_cos(yr)
    local sr, cr = math_sin(rr), math_cos(rr)

    local fx, ffy, fz = cp * cy, cp * sy, -sp
    local rrx = -1 * sr * sp * cy + -1 * cr * -sy
    local rry = -1 * sr * sp * sy + -1 * cr * cy
    local rrz = -1 * sr * cp
    local ux = cr * sp * cy + -sr * -sy
    local uy = cr * sp * sy + -sr * cy
    local uzv = cr * cp

    pos:SetUnpacked(
        pos.x + rrx * rx + fx * fy + ux * uz,
        pos.y + rry * rx + ffy * fy + uy * uz,
        pos.z + rrz * rx + fz * fy + uzv * uz
    )
end

local function rotatePYR(ang, dp, dy, dr)
    if dp ~= 0 then
        local pr, yr, rr = math_rad(ang.p), math_rad(ang.y), math_rad(ang.r)
        local sp, cp = math_sin(pr), math_cos(pr)
        local sy, cy = math_sin(yr), math_cos(yr)
        local sr, cr = math_sin(rr), math_cos(rr)
        axisScratch:SetUnpacked(-sr * sp * cy + cr * sy, -sr * sp * sy - cr * cy, -sr * cp)
        ang:RotateAroundAxis(axisScratch, dp)
    end
    if dy ~= 0 then
        local pr, yr, rr = math_rad(ang.p), math_rad(ang.y), math_rad(ang.r)
        local sp, cp = math_sin(pr), math_cos(pr)
        local sy, cy = math_sin(yr), math_cos(yr)
        local sr, cr = math_sin(rr), math_cos(rr)
        axisScratch:SetUnpacked(cr * sp * cy + sr * sy, cr * sp * sy - sr * cy, cr * cp)
        ang:RotateAroundAxis(axisScratch, dy)
    end
    if dr ~= 0 then
        local pr, yr = math_rad(ang.p), math_rad(ang.y)
        local sp, cp = math_sin(pr), math_cos(pr)
        axisScratch:SetUnpacked(cp * math_cos(yr), cp * math_sin(yr), -sp)
        ang:RotateAroundAxis(axisScratch, dr)
    end
end

local CACHE = {
    cv = {},
    eyePos = Vector(),
    eyeAng = Angle(),
    cPos = Vector(),
    cAng = Angle(),
    hookPos = Vector(),
    hookAng = Angle(),
    defaultTacPos = Vector(-2, 0, 0),
    defaultTacAng = Angle(-0.3, 0.05, -45),
    baseVmFov = nil
}

local function getCV(name)
    local cv = CACHE.cv[name]
    if cv == nil then
        cv = GetConVar(name)
        if cv ~= nil then
            CACHE.cv[name] = cv
        end
    end
    return cv
end

local function getCVBool(name, default)
    local cv = getCV(name)
    if cv ~= nil then return cv:GetBool() end
    return default
end

local function getCVFloat(name, default)
    local cv = getCV(name)
    return cv ~= nil and cv:GetFloat() or default
end

ENT.m_AimDelta = 0
ENT.m_AimModeDelta = 0
ENT.m_AdsFovMult = 1
ENT.m_CameraAttachment = nil

local function getSightCompensate(w)
    return w:GetSight() && 0.5*w.Zoom.FovMultiplier || 1
end

function ENT:CalcView(origin, angles)
    --fork: the quick knife's anim moves the camera too (mwc_quick_knife), and so does an offhand item's (mwc_offhand)
    --fork: MW2 turns the view by its guns' tag_camera too (reloads, raises, melees: the showcase footage follows the
    --clips' curves), its Glock's sprint loop included, which drifts the view 0.72 degrees left and back each loop. A
    --gun's IW4CameraStill clips leave the view still (USER 2026-10-19).
    local w = self:GetOwner()
    mwc_prone_motion.ApplyCamera(self, w, angles)
    if not self:GetRenderOrigin() then return end

    local extCam = (mwc_offhand and mwc_offhand.Camera(self)) or mwc_quick_knife.Camera(self)
    local camPos, camAng
    if extCam then
        camPos, camAng = extCam:GetTranslation(), extCam:GetAngles()
    elseif self.m_CamHasOffset then
        local still = IsValid(w) and w.IW4CameraStill
        if still and still[self:GetSequenceName(self:GetSequence())] then return end
        camPos, camAng = self.m_CamPos, self.m_CamAng
    elseif self.m_CamHasOffset == nil and self.m_CameraAttachment then
        local still = IsValid(w) and w.IW4CameraStill
        if still and still[self:GetSequenceName(self:GetSequence())] then return end
        camPos, camAng = self.m_CameraAttachment:GetTranslation(), self.m_CameraAttachment:GetAngles()
    else
        return
    end

    if camAng.r ~= 0 then
        local pr, yr = math_rad(angles.p), math_rad(angles.y)
        local cp = math_cos(pr)
        axisScratch:SetUnpacked(cp * math_cos(yr), cp * math_sin(yr), -math_sin(pr))
        angles:RotateAroundAxis(axisScratch, camAng.r)
    end
    if camAng.y ~= 0 or camAng.p ~= 0 then
        rotatePYR(angles, camAng.p, -camAng.y, 0)
    end

    addLocalOffset(origin, angles, camPos.y, -camPos.x, -camPos.z)
end

ENT.m_LastZVel = 0
ENT.m_LandTarget = 0
ENT.m_Movement = {
    x = mwc_math.CreateSpring(150, 0.9),
    y = mwc_math.CreateSpring(150, 0.9),
    z = mwc_math.CreateSpring(150, 0.9),
}

local function movementInertia(vm, w, p, vel, onGround, eyeYaw, rft, clampedRft, pos, ang)
    if not IsValid(p) then return end

    -- vertical movement
    if not onGround then
        vm.m_LastZVel = clamp(vel.z * 0.003, -1, 1) * 2
        vm.m_LandTarget = 0
    else
        if vm.m_LastZVel ~= 0 then
            vm.m_LandTarget = -vm.m_LastZVel * 5
            vm.m_LastZVel = 0
        end

        if vm.m_LandTarget ~= 0 then
            vm.m_LandTarget = safeLerp(20 * FrameTime(), vm.m_LandTarget, 0)
        end
    end

    vm.m_Movement.z:SetTarget(vm.m_LastZVel + vm.m_LandTarget)
    vm.m_Movement.z:Decay(nil, nil, clampedRft)

    -- horizontal movement
    local dotY = 0
    local dotX = 0
    if (vel.x ~= 0 or vel.y ~= 0) and not w:HasFlag("Sprinting") then
        local invWalk = 1 / p:GetWalkSpeed()
        local vx, vy = vel.x * invWalk, vel.y * invWalk
        local yawRad = math_rad(eyeYaw)
        local cy, sy = math_cos(yawRad), math_sin(yawRad)
        dotY = clamp(-(cy * vx + sy * vy), -1.25, 1.25)
        dotX = clamp(-(sy * vx - cy * vy), -1.25, 1.25)
    end

    vm.m_Movement.x:SetTarget(dotX)
    vm.m_Movement.y:SetTarget(dotY)
    vm.m_Movement.x:Decay(nil, nil, clampedRft)
    vm.m_Movement.y:Decay(nil, nil, clampedRft)

    local aimingMult = safeLerp(vm.m_AimDelta, 1, 0.1)
    local mvX = vm.m_Movement.x:GetValue()
    local mvY = vm.m_Movement.y:GetValue()
    local mvZ = vm.m_Movement.z:GetValue()
    local x = mvX * aimingMult
    local y = mvY * aimingMult
    local z = mvZ * aimingMult

    aimingMult = safeLerp(vm.m_AimDelta, 1, 0.2 * getSightCompensate(w))
    local pi = mvZ * aimingMult
    local ya = mvX * aimingMult

    pos:SetUnpacked(pos.x + x, pos.y + y, pos.z - z)
    ang:SetUnpacked(ang.p + pi, ang.y + ya, ang.r)
end

--fork: Ghosts walk bob (gun). The gun turns with the walk cycle, its amplitudes from speed and stance (mwc_bob); the
--stand and crouch amplitudes fade with ADS, where the bob is part of the aim instead (mwc_bob.UpdateAdsBob through the
--breathing angle), so the sight never leaves the bullets. The cycle is the server's, shared with the ADS bob so the
--two stay in phase. Opt in per weapon with SWEP.ProceduralMoveBob.
local BOB_SPEED_SMOOTH = 12 -- /s: jumps and landings ease the amplitude instead of snapping it

ENT.m_BobSpeed = 0

ENT.m_T4SprintBob = Angle()

local function moveBob(vm, w, p, onGround, vel, rft, pos, ang)
    if not w.ProceduralMoveBob or not IsValid(p) then return end

    local ft = math.min(rft, 1 / 30)
    local stance, sprinting, speed = mwc_bob.State(p, w, onGround, vel)
    vm.m_BobSpeed = safeLerp(BOB_SPEED_SMOOTH * ft, vm.m_BobSpeed, speed)
    if vm.m_BobSpeed < 0.001 then
        vm.m_BobSpeed = 0
        vm.m_T4SprintBob:SetUnpacked(0, 0, 0)
        return
    end

    local cycle = mwc_bob.ReadCycle(w)
    local pitch, yaw, roll = mwc_bob.GunAngles(stance, sprinting, cycle, vm.m_BobSpeed, vm.m_AimDelta)
    --fork: World at War's own sprint bob, as far as its sprint pose is in (mwc_iwmotion)
    local blend = w.T4Sprint ~= nil and vm.m_T4SprintBlend or 0
    if blend > 0 then
        local p4, y4, r4 = mwc_bob.T4SprintAngles(w.T4Sprint, cycle, vm.m_BobSpeed)
        vm.m_T4SprintBob:SetUnpacked(p4 * blend, y4 * blend, r4 * blend)
        pitch, yaw, roll = lerp(blend, pitch, p4), lerp(blend, yaw, y4), lerp(blend, roll, r4)
    else
        vm.m_T4SprintBob:SetUnpacked(0, 0, 0)
    end
    -- 6x+ optics cut it at ADS like the aim bob
    local scale = lerp(vm.m_AimDelta, 1, mwc_bob.ZoomScale(w))
    -- Ghosts' weapon pitch is nose-down and cAng's nose-up; yaw (left) and roll (clockwise) already agree
    ang.p = ang.p - pitch * scale
    ang.y = ang.y + yaw * scale
    ang.r = ang.r + roll * scale
end

--fork: Ghosts hip idle sway (gun). One idle clock turns the gun about the eye: pitch sin(t), yaw sin(0.7t), roll
--sin(0.5t), at the speed and amplitudes fitted to Ghosts hip footage, a quick, small tremble rather than a slow drift.
--Movement doesn't gate it; ADS fades it, as mg_base's ADS sway (GetBreathingSwayAngle) takes over. Crouched or prone
--it takes the gun's idle stance factor (SWEP.IWIdle, mwc_breath). Ghosts' axes are pitch down, yaw left, roll
--clockwise, and cAng's pitch is nose-up, hence the one negative. Opt in per weapon with SWEP.ProceduralIdleSway;
--SWEP.IdleSwayScale scales it.
local HIP_IDLE_SPEED = 5 -- rad/s of the idle clock
local HIP_IDLE_PERIOD = 20 * math.pi -- common period of all three terms: wrapping keeps precision
local HIP_IDLE_PITCH = -0.113 -- deg
local HIP_IDLE_YAW = 0.096
local HIP_IDLE_ROLL = 0.144

ENT.m_IdleSwayTime = 0

local function idleSway(vm, w, owner, rft, pos, ang)
    if not w.ProceduralIdleSway then return end
    if not getCVBool("mwc_sv_breathing", true) then return end

    local ft = math.min(rft, 1 / 30)
    vm.m_IdleSwayTime = (vm.m_IdleSwayTime + ft * HIP_IDLE_SPEED) % HIP_IDLE_PERIOD

    local amount = (1 - vm.m_AimDelta) * (w.IdleSwayScale or 1)
    if w.IWIdle and IsValid(owner) and owner:IsPlayer() then
        vm.m_IdleStance = mwc_breath.EaseStance(vm.m_IdleStance, owner, w.IWIdle, ft)
        amount = amount * vm.m_IdleStance
    end
    if amount <= 0.001 then return end

    local t = vm.m_IdleSwayTime
    ang.p = ang.p + math_sin(t) * HIP_IDLE_PITCH * amount
    ang.y = ang.y + math_sin(t * 0.7) * HIP_IDLE_YAW * amount
    ang.r = ang.r + math_sin(t * 0.5) * HIP_IDLE_ROLL * amount
end

--fork: Ghosts' lean (mwc_lean): the camera's roll turns the gun with it, which counter-rolls a little and, short of full
--ADS, shifts toward the lean
local function leanGun(vm, w, pos, ang)
    if not w.GetLeanFraction then return end
    local frac = w:GetLeanFraction()
    if frac == 0 then return end
    local roll, shift = mwc_lean.GunOffsets(w, vm.m_AimDelta)
    ang.r = ang.r + roll
    pos.x = pos.x + shift
end

--fork: look sway, IW's own: MW2's BG_WeaponSway (iw4mp 0x47B8B0), which Ghosts (iw6mp64 0x140249F00) and IW7
--(0x140756A40) keep. Each frame the view's turn, in degrees per 60 Hz frame and capped at MaxAngle, sets targets the gun
--eases toward at LerpSpeed: a turn (PitchScale and YawScale times the view's) and a shift (HorizScale times the yaw turn,
--to the right, and VertScale times the pitch turn, up). The gun turns by minus the first and shifts by the second. MW2
--to Ghosts ease every value from hip to aimed by the ADS fraction. IW7 switches to the aimed values once aiming starts,
--easing at the aimed TransLerpSpeed (its unnamed WeaponDef field) until the gun is fully aimed with its turn inside the
--aimed cap. Not ported: the shell shock scale, Ghosts' and IW7's steady aim cap, and the overlay scopes' freeze (the
--pack draws its scopes on the gun).
--Opt in per weapon with SWEP.IWSway = {Hip = values, Ads = values}, the gun's own WeaponDef numbers: MaxAngle,
--LerpSpeed, PitchScale, YawScale, HorizScale, VertScale (swayMaxAngle .. swayVertScale and their adsSway twins), plus
--Ads.TransLerpSpeed on IW7 guns. A gun without Ads keeps its hip values.
local IW_FRAME_RATE = 60
local IW_UNITS = 0.375 -- the viewmodels' compile scale, for the shift
local IW_SWAY_KEYS = {"MaxAngle", "LerpSpeed", "PitchScale", "YawScale", "HorizScale", "VertScale"}

ENT.m_IWSwayFrame = nil
ENT.m_IWSwayLastEye = nil
ENT.m_IWSwayAngles = nil -- pitch, yaw: IW's, down and left
ENT.m_IWSwayShift = nil -- x right, z up, in IW units

-- DiffTrack (iw4mp 0x5B3590): rate * dt of the way to the target, snapping to it once within 0.001 or past it
local function diffTrack(target, current, rate, dt)
    local delta = target - current
    local step = delta * rate * dt
    if math.abs(delta) > 0.001 && math.abs(step) <= math.abs(delta) then
        return current + step
    end

    return target
end

-- DiffTrackAngle (0x5B3610): the same the shorter way round, wrapped
local function diffTrackAngle(target, current, rate, dt)
    return math.NormalizeAngle(diffTrack(current + math.AngleDifference(target, current), current, rate, dt))
end

local iwSwayValues = {}

local function iwSwayParams(sway, adsFrac, swayYaw)
    local hip, ads = sway.Hip, sway.Ads or sway.Hip
    if ads.TransLerpSpeed then
        if adsFrac <= 0 then return hip end

        iwSwayValues.MaxAngle = ads.MaxAngle
        iwSwayValues.PitchScale = ads.PitchScale
        iwSwayValues.YawScale = ads.YawScale
        iwSwayValues.HorizScale = ads.HorizScale
        iwSwayValues.VertScale = ads.VertScale
        local settled = adsFrac >= 1 and math.abs(swayYaw) <= ads.MaxAngle
        iwSwayValues.LerpSpeed = settled and ads.LerpSpeed or ads.TransLerpSpeed
        return iwSwayValues
    end

    if adsFrac <= 0 then return hip end
    if adsFrac >= 1 then return ads end

    iwSwayValues.MaxAngle = lerp(adsFrac, hip.MaxAngle, ads.MaxAngle)
    iwSwayValues.LerpSpeed = lerp(adsFrac, hip.LerpSpeed, ads.LerpSpeed)
    iwSwayValues.PitchScale = lerp(adsFrac, hip.PitchScale, ads.PitchScale)
    iwSwayValues.YawScale = lerp(adsFrac, hip.YawScale, ads.YawScale)
    iwSwayValues.HorizScale = lerp(adsFrac, hip.HorizScale, ads.HorizScale)
    iwSwayValues.VertScale = lerp(adsFrac, hip.VertScale, ads.VertScale)
    return iwSwayValues
end

local function advanceIWSway(vm, w, eye, dt)
    if not vm.m_IWSwayLastEye then
        vm.m_IWSwayLastEye = Angle(eye)
        vm.m_IWSwayAngles = Angle()
        vm.m_IWSwayShift = Vector()
        return
    end

    if dt <= 0 then return end

    local angles, shift = vm.m_IWSwayAngles, vm.m_IWSwayShift
    local params = iwSwayParams(w.IWSway, w:GetAimDelta(), angles.y)
    local maxAngle = params.MaxAngle
    -- Source's angles turn the same ways as IW's: pitch down, yaw left
    local perFrame = 1 / (dt * IW_FRAME_RATE)
    local turnPitch = clamp(math.AngleDifference(eye.p, vm.m_IWSwayLastEye.p) * perFrame, -maxAngle, maxAngle)
    local turnYaw = clamp(math.AngleDifference(eye.y, vm.m_IWSwayLastEye.y) * perFrame, -maxAngle, maxAngle)
    vm.m_IWSwayLastEye:Set(eye)

    local rate = params.LerpSpeed
    shift.x = diffTrack(turnYaw * params.HorizScale, shift.x, rate, dt)
    shift.z = diffTrack(turnPitch * params.VertScale, shift.z, rate, dt)
    angles.p = diffTrackAngle(turnPitch * params.PitchScale, angles.p, rate, dt)
    angles.y = diffTrackAngle(turnYaw * params.YawScale, angles.y, rate, dt)
end

local function iwLookSway(vm, w, p, eyeAngles, rft, pos, ang)
    if not w.IWSway or not IsValid(p) then return end

    -- it advances once a frame, however often the viewmodel is placed
    local fn = FrameNumber()
    if vm.m_IWSwayFrame ~= fn then
        vm.m_IWSwayFrame = fn
        advanceIWSway(vm, w, eyeAngles, rft)
    end
    if not vm.m_IWSwayAngles then return end

    -- IW turns the gun by minus the angles (nose-down pitch, where cAng's is nose-up) and moves it left by minus the
    -- shift's x
    pos.x = pos.x + vm.m_IWSwayShift.x * IW_UNITS
    pos.z = pos.z + vm.m_IWSwayShift.z * IW_UNITS
    ang.p = ang.p + vm.m_IWSwayAngles.p
    ang.y = ang.y - vm.m_IWSwayAngles.y
end

local slowWalkLerp = 0

ENT.m_SwayAngle = nil
ENT.m_Sway = {
    p = mwc_math.CreateSpring(150, 0.75),
    ya = mwc_math.CreateSpring(120, 1),
    r = mwc_math.CreateSpring(60, 0.85),
    x = mwc_math.CreateSpring(145, 1),
    y = mwc_math.CreateSpring(100, 1),
    z = mwc_math.CreateSpring(150, 0.75)
}

local function sway(vm, w, rft, clampedRft, pos, ang, originalAng)
    if not vm.m_SwayAngle then
        vm.m_SwayAngle = Angle(originalAng)
    end

    local invRft = rft > 0 and (0.01 / rft) or 0
    local diffY = clamp(math.AngleDifference(vm.m_SwayAngle.y, originalAng.y) * invRft, -3, 3)
    local diffP = clamp(math.AngleDifference(vm.m_SwayAngle.p, originalAng.p) * invRft, -3, 3)

    -- character turning animation
    slowWalkLerp = math.abs(diffY * 0.5)
    vm.m_SlowWalkMin = safeLerp(5 * rft, vm.m_SlowWalkMin, slowWalkLerp)
    vm.m_SwayAngle:Set(originalAng)

    --fork: a gun on IW's look sway (iwLookSway) gets only that one; the turning animation above still runs
    if w.IWSway then return end

    vm.m_Sway.z:SetTarget(diffP * 0.75)
    vm.m_Sway.x:SetTarget(diffY)
    vm.m_Sway.y:SetTarget(diffY)
    vm.m_Sway.x:Decay(nil, nil, clampedRft)
    vm.m_Sway.y:Decay(nil, nil, clampedRft)
    vm.m_Sway.z:Decay(nil, nil, clampedRft)

    vm.m_Sway.p:SetTarget(diffP * 0.75)
    vm.m_Sway.ya:SetTarget(diffY)
    vm.m_Sway.r:SetTarget(diffY)
    vm.m_Sway.p:Decay(nil, nil, clampedRft)
    vm.m_Sway.ya:Decay(nil, nil, clampedRft)
    vm.m_Sway.r:Decay(nil, nil, clampedRft)
    
    local aimingMult = safeLerp(vm.m_AimDelta, 1, -0.1 * getSightCompensate(w))
    local p = vm.m_Sway.p:GetValue() * aimingMult
    local ya = vm.m_Sway.ya:GetValue() * aimingMult
    local r = vm.m_Sway.r:GetValue() * aimingMult
    
    aimingMult = safeLerp(vm.m_AimDelta, 0, -0.1)
    local x = vm.m_Sway.x:GetValue() * aimingMult * 0.5
    local y = vm.m_Sway.y:GetValue() * aimingMult * 0.5
    local z = vm.m_Sway.z:GetValue() * aimingMult * 0.5

    pos:SetUnpacked(pos.x + x, pos.y + y, pos.z + z)
    ang:SetUnpacked(ang.p - p, ang.y + ya, ang.r - r)
end

local defaultSprintAngle = Angle(0, 0, 0)
local defaultSprintPos = Vector(0, 0, 0)
local defaultGCALAngle = Angle(0, 2, -10)
local defaultGCALPos = Vector(1.5, 3, -1.5)
local defaultCrouchAngle = Angle(0, 0, -5)
local defaultCrouchPos = Vector(-1, -0.5, -1)
local defaultBipodAngle = Angle()
local defaultBipodPos = Vector(-1.5, 0, -1.5)

local function IsGCALArmActive()
    local gcal = rawget(_G, "GCAL")
    if gcal == nil or not istable(gcal.ActiveTracks) then return false end
    for trackID in pairs(gcal.ActiveTracks) do
        if trackID ~= "legs" and gcal:IsTrackActive(trackID) then
            return true
        end
    end
    return false
end

local offsetsPos = Vector()
local offsetsAng = Angle()
local sprintAng = Angle()
local sprintPos = Vector()
local alternateAimPos = Vector()
local alternateAimAng = Angle()
local aimPos = Vector()
local aimAng = Angle()
local bipodAng = Angle()
local bipodPos = Vector()
local crouchAng = Angle()
local crouchPos = Vector()

ENT.m_OffsetPos = mwc_math.CreateVectorSpring(150, 1.5)
ENT.m_OffsetAng = {
    p = mwc_math.CreateSpring(150, 0.75),
    ya = mwc_math.CreateSpring(120, 1),
    r = mwc_math.CreateSpring(100, 1.5)
}

--fork: SWEP:GetAdsMotion() (opt-in, e.g. mwc_rpr_evo) returns the game's own ADS path, the whole viewmodel relative to
--the camera as the ads_up / ads_down clips move it: {In = keys, Out = keys}, keys {Pos, Angles, Progress} in offset
--space, In sampled by the aim fraction and Out by its complement. The aim offset and the hip idle offset then ride
--that path directly (the gun FOV lerps on the same fraction) instead of springing to the aim offset.
local adsMotionPos = Vector()
local adsMotionAng = Angle()

local function adsMotion(vm, w, motion)
    local aiming = w:HasFlag("Aiming")
    local keys = aiming && motion.In || motion.Out
    local t = aiming && vm.m_AimDelta || 1 - vm.m_AimDelta
    --fork: a one-key path (a gun whose ads clips are a single frame: the Ranger, the riot shield) holds that key
    local count = #keys
    local f = math.Clamp(t, 0, 1) * math.max(count - 1, 0) + 1
    local i = math.max(math.min(math.floor(f), count - 1), 1)
    local a, b, k = keys[i], keys[math.min(i + 1, count)], f - i

    local progress = lerp(k, a.Progress, b.Progress)
    local aimed = motion.In[#motion.In]
    local idle = w.ViewModelOffsets.Idle

    -- the path ends on the gun's aim offset (its sight's included) and starts from its hip idle offset
    adsMotionPos:SetUnpacked(
        lerp(k, a.Pos.x, b.Pos.x) + (aimPos.x - aimed.Pos.x) * progress + idle.Pos.x * (1 - progress),
        lerp(k, a.Pos.y, b.Pos.y) + (aimPos.y - aimed.Pos.y) * progress + idle.Pos.y * (1 - progress),
        lerp(k, a.Pos.z, b.Pos.z) + (aimPos.z - aimed.Pos.z) * progress + idle.Pos.z * (1 - progress))
    adsMotionAng:SetUnpacked(
        lerp(k, a.Angles.p, b.Angles.p) + (aimAng.p - aimed.Angles.p) * progress + idle.Angles.p * (1 - progress),
        lerp(k, a.Angles.y, b.Angles.y) + (aimAng.y - aimed.Angles.y) * progress + idle.Angles.y * (1 - progress),
        lerp(k, a.Angles.r, b.Angles.r) + (aimAng.r - aimed.Angles.r) * progress + idle.Angles.r * (1 - progress))
end

local function offsets(vm, w, p, eyePitchDeg, clampedRft, pos, ang)
    local flags = w:GetWeaponFlags()
    local nf = w.NetworkedFlags
    local aiming = nf.Aiming ~= nil and bit.band(flags, nf.Aiming) == nf.Aiming
    local reloading = nf.Reloading ~= nil and bit.band(flags, nf.Reloading) == nf.Reloading
    local bipod = nf.BipodDeployed ~= nil and bit.band(flags, nf.BipodDeployed) == nf.BipodDeployed
    local sprinting = nf.Sprinting ~= nil and bit.band(flags, nf.Sprinting) == nf.Sprinting
    local aimMode = w:GetAimMode()
    local sight = w:GetSight()
    local vmOffsets = w.ViewModelOffsets

    offsetsPos:SetUnpacked(0, 0, 0)
    offsetsAng:SetUnpacked(0, 0, 0)

    -- aim offsets
    local hybridMotion = w.GetAdsMotion and w:GetHybrid()
    local motion = w.GetAdsMotion and (aimMode == 0 or hybridMotion) and w:GetAdsMotion()
    if motion or (aiming and aimMode == 0) then
        aimPos:Set(vmOffsets.Aim.Pos)
        aimAng:Set(vmOffsets.Aim.Angles)

        if sight then
            aimPos:Add(sight.AimPos or mwc_math.ZeroVector)
            aimAng:Add(sight.AimAng or mwc_math.ZeroAngle)
        elseif vmOffsets.Irons then
            --fork: a gun's own irons where its Aim is another sight's line (mwc_famas: the F1's irons under the Troy sights)
            aimPos:Add(vmOffsets.Irons.Pos)
            aimAng:Add(vmOffsets.Irons.Angles)
        end

        if motion and hybridMotion and vm.m_AimModeDelta > 0 then
            alternateAimPos:Set(vmOffsets.Aim.Pos)
            alternateAimAng:Set(vmOffsets.Aim.Angles)
            alternateAimPos:Add(sight.HybridAimPos or w.HybridAimPos or mwc_math.ZeroVector)
            alternateAimAng:Add(sight.HybridAimAng or w.HybridAimAngles or mwc_math.ZeroAngle)
            local m = vm.m_AimModeDelta
            aimPos:SetUnpacked(
                lerp(m, aimPos.x, alternateAimPos.x),
                lerp(m, aimPos.y, alternateAimPos.y),
                lerp(m, aimPos.z, alternateAimPos.z)
            )
            aimAng:SetUnpacked(
                lerp(m, aimAng.p, alternateAimAng.p),
                lerp(m, aimAng.y, alternateAimAng.y),
                lerp(m, aimAng.r, alternateAimAng.r)
            )
        end

        if motion then
            adsMotion(vm, w, motion)
        else
            offsetsPos:Add(aimPos)
            offsetsAng:Add(aimAng)
        end
    end

    -- canted aim offsets
    if aiming and not (w.DisableCantedReload and reloading) and aimMode > 0 and not (motion and hybridMotion) then
        if w:GetHybrid() then
            alternateAimPos:Set(vmOffsets.Aim.Pos)
            alternateAimAng:Set(vmOffsets.Aim.Angles)
            alternateAimPos:Add(sight.HybridAimPos or w.HybridAimPos or mwc_math.ZeroVector)
            alternateAimAng:Add(sight.HybridAimAng or w.HybridAimAngles or mwc_math.ZeroAngle)
        else
            local tacpos, tacang = CACHE.defaultTacPos, CACHE.defaultTacAng

            if w:GetLaser() and w.LaserAimAngles and w.LaserAimPos then
                tacpos = w.LaserAimPos
                tacang = w.LaserAimAngles
            end

            alternateAimPos:Set(tacpos)
            alternateAimAng:Set(tacang)

            if reloading then
                local reloadDelta = lerp(mwc_math.btn(CurTime() >= lerp(0.5, w:GetNextSecondaryFire(), w:GetNextPrimaryFire())), 0.5, 1)
                alternateAimAng:Mul(reloadDelta)
                alternateAimPos:Mul(reloadDelta)
            end
        end

        offsetsPos:Add(alternateAimPos)
        offsetsAng:Add(alternateAimAng)
    end

    -- sprinting offset
    if sprinting then
        local sp = vmOffsets.Sprint
        if sp then
            offsetsAng:Add(sp.Angles or defaultSprintAngle)
            offsetsPos:Add(sp.Pos or defaultSprintPos)
        else
            offsetsAng:Add(defaultSprintAngle)
            offsetsPos:Add(defaultSprintPos)
        end
    end

    -- idle offset
    if not aiming then
        local eyePitch = eyePitchDeg * (1 / 90)

        -- (an ADS path carries the idle offset itself)
        if not motion then
            offsetsAng:Add(vmOffsets.Idle.Angles)
            offsetsPos:Add(vmOffsets.Idle.Pos)
        end
        offsetsAng.r = offsetsAng.r + (eyePitch * 5)
        offsetsPos.y = offsetsPos.y + eyePitch
        if bipod then
            offsetsPos.z = offsetsPos.z + (math.min(eyePitch, 0.5) * 5)
        end
    end

    -- GCAL arm offset
    if not aiming and IsGCALArmActive() then
        local gcalO = vmOffsets.GCAL or vmOffsets.VManip
        if gcalO then
            offsetsAng:Add(gcalO.Angles or defaultGCALAngle)
            offsetsPos:Add(gcalO.Pos or defaultGCALPos)
        else
            offsetsAng:Add(defaultGCALAngle)
            offsetsPos:Add(defaultGCALPos)
        end
    end

    -- bipod offset
    if bipod and not aiming then
        local bp = vmOffsets.Bipod
        if bp then
            offsetsAng:Add(bp.Angles or defaultBipodAngle)
            offsetsPos:Add(bp.Pos or defaultBipodPos)
        else
            offsetsAng:Add(defaultBipodAngle)
            offsetsPos:Add(defaultBipodPos)
        end
    end

    -- crouching offset
    --fork: a gun with IW's stance offsets (SWEP.IWMotion, mwc_iwmotion) takes those instead
    if not bipod and IsValid(p) and p:IsFlagSet(4) and w.IWMotion == nil then
        local cr = vmOffsets.Crouch
        local cAng = (cr and cr.Angles) or defaultCrouchAngle
        local cPos = (cr and cr.Pos) or defaultCrouchPos
        if not aiming then
            offsetsPos:Add(cPos)
            offsetsAng:Add(cAng)
        else
            offsetsAng.r = offsetsAng.r + cAng.r * 0.5
        end
    end

    -- final result
    local offAng = vm.m_OffsetAng
    local sp, sya, sr = offAng.p, offAng.ya, offAng.r
    if not sp or not sya or not sr then return end
    vm.m_OffsetPos:SetTarget(offsetsPos)
    sp:SetTarget(offsetsAng.p)
    sya:SetTarget(offsetsAng.y)
    sr:SetTarget(offsetsAng.r)
    sp:Decay(nil, nil, clampedRft)
    sya:Decay(nil, nil, clampedRft)
    sr:Decay(nil, nil, clampedRft)
    vm.m_OffsetPos:Decay(nil, nil, clampedRft)

    local offVal = vm.m_OffsetPos:GetValue()
    local x, y, z = offVal.x, offVal.y, offVal.z
    local pi, ya, r = sp:GetValue(), sya:GetValue(), sr:GetValue()

    if (motion) then
        x, y, z = x + adsMotionPos.x, y + adsMotionPos.y, z + adsMotionPos.z
        pi, ya, r = pi + adsMotionAng.p, ya + adsMotionAng.y, r + adsMotionAng.r
    end

    --fork: Ghosts' and IW7's recoil animation, the whole viewmodel drifting over sustained hip fire (mwc_recoil)
    local driftPos, driftAng = mwc_recoil.RecoilDrift(vm, w)
    if (driftPos) then
        x, y, z = x + driftPos.x, y + driftPos.y, z + driftPos.z
        pi, ya, r = pi + driftAng.p, ya + driftAng.y, r + driftAng.r
    end

    pos:SetUnpacked(pos.x + x, pos.y + y, pos.z + z)
    ang:SetUnpacked(ang.p - pi, ang.y + ya, ang.r + r)
end

--fork: Ghosts' gun kick (mwc_recoil) in place of MW Base's recoil springs. It turns the gun only; IW's weapon pitch is
--down positive.
local function gunKick(vm, ang)
    local pitch, yaw = mwc_recoil.GunKick(vm, vm:GetOwner())
    ang.p = ang.p - pitch
    ang.y = ang.y + yaw
end

ENT.m_CamSwayLock = 0
ENT.m_ZoomDelta = 0

ENT.m_BreathingAng = {
    p = mwc_math.CreateSpring(100, 1),
    ya = mwc_math.CreateSpring(100, 1)
}

local function breathingSway(vm, w, clampedRft, pos, ang)
    local lb = w.Camera.LerpBreathing
    local scale = 0.25 * (1 - vm.m_CamSwayLock)

    vm.m_BreathingAng.p:SetTarget(lb.p * scale)
    vm.m_BreathingAng.ya:SetTarget(lb.ya ~= nil and (lb.ya * scale) or 0)
    vm.m_BreathingAng.p:Decay(nil, nil, clampedRft)
    vm.m_BreathingAng.ya:Decay(nil, nil, clampedRft)

    local x = vm.m_BreathingAng.ya:GetValue()
    local y = vm.m_BreathingAng.p:GetValue()
    if x == 0 and y == 0 then return end

    pos.x = pos.x + x * 0.5
    pos.z = pos.z + y * 0.5

    local sightComp = getSightCompensate(w)
    ang.p = ang.p - y * sightComp
    ang.ya = ang.ya + x * sightComp
end

function ENT:CalcViewModelView(pos, ang)
    if isSinglePlayer and gui.IsGameUIVisible() then return end

    local w = self:GetOwner()
    local p = w:GetOwner()
    local eyePos, eyeAng = CACHE.eyePos, CACHE.eyeAng
    local cPos, cAng = CACHE.cPos, CACHE.cAng
    eyePos:Set(pos)
    eyeAng:Set(ang)
    cPos:SetUnpacked(0, 0, 0)
    cAng:SetUnpacked(0, 0, 0)

    local cvmvHooks = hook.GetTable().CalcViewModelView
    if (cvmvHooks and next(cvmvHooks) ~= nil) or w.GetViewModelPosition ~= nil or w.CalcViewModelView ~= nil then
        local hookPos, hookAng = CACHE.hookPos, CACHE.hookAng
        hookPos:Set(pos)
        hookAng:Set(ang)
        local lpos, lang = hook.Run("CalcViewModelView", w, self, pos, ang, hookPos, hookAng)
        if lpos then pos:Set(lpos) end
        if lang then ang:Set(lang) end
    end

    local rft = realFrameTime()
    local clampedRft = clamp(rft, 0, 0.034)
    local bValidP = IsValid(p)
    local vel = bValidP and p:GetVelocity() or mwc_math.ZeroVector
    local pEye = bValidP and p:EyeAngles() or mwc_math.ZeroAngle
    local onGround = bValidP and p:IsOnGround() or true

    local sight = w:GetSight()
    local aimDeltaRaw = w:GetAimDelta()
    local zoomDeltaRaw = w:GetZoomDelta()
    local aimModeDelta = w:GetAimModeDelta()
    self.m_AimDelta = safeLerp(18 * rft, self.m_AimDelta, aimDeltaRaw)
    --fork: the IW engines draw the gun at the view's zoom, so the gun FOV follows the zoom fraction
    self.m_ZoomDelta = safeLerp(18 * rft, self.m_ZoomDelta, zoomDeltaRaw)
    --a 2D overlay scope's zoom is instant (mwc_scopes, Javelin CLU): the gun comes back at the unzoomed FOV
    local scope2D = w.IW4AdsOverlay == true or (mwc_scopes.Is2DSight ~= nil and mwc_scopes.Is2DSight(sight))
    if scope2D then self.m_ZoomDelta = zoomDeltaRaw end
    self.m_AimModeDelta = safeLerp(18 * rft, self.m_AimModeDelta, aimModeDelta)

    --fork: when the sight carries the sway (mwc_scopes), the camera sway spring is locked and the whole assembly turns
    --with the projection-corrected sway below instead
    local scopedWeight = mwc_scopes.PresentationWeight(w)
    local cameraSway = sight and sight.Optic and sight.Optic.CameraSway
    --a dual render scope's sway is all on the camera, and the gun turns with it to hold its place on screen (a
    --fullscreen overlay's too: mwc_scopes)
    local swaysView = mwc_scopes.CameraCarriesSway(w)
    self.m_CamSwayLock = self.m_AimDelta * ((cameraSway or swaysView) and 1 or scopedWeight)
    -- follow the camera's breathing, which carries no roll (mg_base CalcView)
    local camBreath = swaysView and mwc_scopes.CameraBreathScale(w) or (1 - scopedWeight) * (1 - self.m_CamSwayLock)
    local lb = w.Camera.LerpBreathing
    ang.p = ang.p + lb.p * camBreath
    ang.y = ang.y + lb.y * camBreath

    -- do all the stuff
    movementInertia(self, w, p, vel, onGround, pEye.y, rft, clampedRft, cPos, cAng)
    moveBob(self, w, p, onGround, vel, rft, cPos, cAng)
    sway(self, w, rft, clampedRft, cPos, cAng, ang)
    iwLookSway(self, w, p, pEye, rft, cPos, cAng)
    gunKick(self, cAng)
    breathingSway(self, w, clampedRft, cPos, cAng)
    idleSway(self, w, p, rft, cPos, cAng)
    leanGun(self, w, cPos, cAng)
    --fork: IW's stance and move weapon position, from each gun's WeaponDef (mwc_iwmotion)
    mwc_iwmotion.Apply(self, w, cPos, cAng, p, vel, pEye.y, rft)

    if rft <= (1 / 14) then
        if w.T4Sprint ~= nil then
            mwc_iwmotion.ComposeT4(self, pos, ang, cPos, cAng)
        else
            addLocalOffset(pos, ang, cPos.x, cPos.y, cPos.z)
            rotatePYR(ang, cAng.p, cAng.y, cAng.r)
        end
    end

    --we calculate offsets at the end so movements are aligned to original axis
    --regardless of offset
    cPos:SetUnpacked(0, 0, 0)
    cAng:SetUnpacked(0, 0, 0)
    offsets(self, w, p, pEye.p, clampedRft, cPos, cAng)

    rotatePYR(ang, cAng.p, cAng.y, cAng.r)
    addLocalOffset(pos, ang, cPos.x, cPos.y, cPos.z)

    --fork: CoD Ghosts prone drop & crawl viewmodel motions (mwc_prone_motion)
    mwc_prone_motion.ApplyViewModel(self, w, pos, ang)

    -- viewmodel Offset setting
    local aimingMult = 1 - self.m_AimDelta
    if aimingMult > 1e-5 then
        local xRaw = getCVFloat("mwc_fx_vmposx", 0)
        local yRaw = getCVFloat("mwc_fx_vmposy", 0)
        local zRaw = getCVFloat("mwc_fx_vmposz", 0)
        if xRaw ~= 0 or yRaw ~= 0 or zRaw ~= 0 then
            addLocalOffset(pos, ang, xRaw * aimingMult, zRaw * aimingMult, yRaw * aimingMult)
        end
    end

    -- viewmodel fov setting
    --fork: SWEP.HipViewModelFOV, a weapon's own hip viewmodel FOV (mwc_rpr_evo matches IW7's hip framing), and
    --SWEP.AimViewModelFOV, the FOV its aimed Zoom.ViewModelFovMultiplier acts on (the hip FOV by default), so a gun with
    --a wide hip FOV can still frame the shared sights the way the pack's other guns do
    local originalFov = w.HipViewModelFOV
    if not originalFov then
        if not CACHE.baseVmFov then
            CACHE.baseVmFov = weapons.GetStored("mwc_base").ViewModelFOV
        end
        originalFov = CACHE.baseVmFov
    end
    local aimedFov = w.AimViewModelFOV or originalFov
    local hipFovMul = getCVFloat("mwc_fx_vmfov", 1)
    self.m_AdsFovMult = getCVFloat("mwc_fx_vmfov_ads", 1)
    if sight and sight.Optic then
        self.m_AdsFovMult = math.max(self.m_AdsFovMult, lerp(self.m_AimModeDelta, 1, self.m_AdsFovMult))
    end

    --fork: a hybrid's alternate sight may frame the gun at its own FOV (IW7's Scout Hybrid: its canted dot's zoom)
    local alternateFovMul = w:GetHybrid() and sight.HybridViewModelFovMultiplier or 0.9
    w.ViewModelFOV = safeLerp(self.m_ZoomDelta, originalFov, aimedFov * lerp(self.m_AimModeDelta, w.Zoom.ViewModelFovMultiplier, alternateFovMul))
    w.ViewModelFOV = w.ViewModelFOV * lerp(self.m_ZoomDelta, hipFovMul, self.m_AdsFovMult)

    --fork: Ghosts' additive tilt while a hybrid sight flips (mwc_hybrid_tilt), in eye space
    mwc_hybrid_tilt.Apply(w, pos, ang, eyePos, eyeAng)

    mwc_scopes.ApplyViewModelSway(self, pos, ang, eyePos, eyeAng)

    local viewEntity = GetViewEntity()
    if viewEntity:IsPlayer() then
        --fork: kept uncompensated too, for the weapon's CalcView to compensate with this frame's FOV
        self.m_ViewModelFovBase, self.m_ViewModelFovFrame = w.ViewModelFOV, FrameNumber()
        w.ViewModelFOV = w.ViewModelFOV - (w.Camera.Fov - viewEntity:GetFOV())
    end
end
