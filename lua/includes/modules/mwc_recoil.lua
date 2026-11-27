-- Call of Duty: Ghosts' recoil (iw6mp64), run by every gun in the pack with its own game's numbers: MW2, MW3 and IW7
-- store the same fields. Each shot, BG_CalcWeaponKick (0x1402472A0) picks a view kick and a gun kick, one uniform pick
-- per axis from the gun's ranges, scaled down for the first few shots (ReducedKick) and lengthened to a minimum
-- (MagMin). Then every frame:
-- * The view kick is a velocity that slows at the gun's centre speed, eases back at 6% of its pace and stops at
--   10 degrees (0x1402428C0). It offsets the aim itself: Ghosts adds it to the angles every user command sends
--   (0x1402C0450), so the bullets follow it. Here the client turns its view by that offset in CreateMove, and the
--   server gets it with the aim. Its roll, half the yaw the other way, is only drawn.
-- * The gun kick only turns the viewmodel: a spring with friction, clamped to the gun's max pitch and yaw
--   (0x140249B00, 0x140249DE0), its constants eased from hip to aimed by the ADS fraction.
-- The aimed view kick is picked only at full ADS, the aimed gun kick at any ADS and the aimed centre speed past half.
-- Ghosts and IW7 also give some full-auto guns a recoil animation, a drift of the whole viewmodel over sustained hip
-- fire with a settle clip after it (RecoilDrift).
--
-- SWEP.Recoil (and Secondary.Recoil, for an underbarrel), with values as the games store them:
--   ViewKick = {Hip = view, Ads = view}
--     view: Pitch = {min, max}, Yaw = {min, max} (deg/s, up and left positive), CenterSpeed (deg/s^2), MagMin
--   GunKick = {Hip = gun, Ads = gun, MaxPitch, MaxYaw}, absent on guns that can't aim
--     gun: Pitch, Yaw (down and left positive), Accel, SpeedMax, SpeedDecay, StaticDecay, MagMin,
--          ReducedKick = {Bullets, Percent} (for both kicks)
AddCSLuaFile()
module("mwc_recoil", package.seeall)

-- the active kick table: the underbarrel's while it's in use
function ActiveRecoil(weapon)
    local secondary = weapon:HasFlag("UsingUnderbarrel") and weapon.Secondary.Recoil
    return secondary or weapon.Recoil
end

-- For attachments: scales a gun's view kick, hip and aimed. MagMin only follows a uniform scale.
function ScaleViewKick(weapon, pitch, yaw)
    yaw = yaw or pitch
    for _, view in pairs(weapon.Recoil.ViewKick or {}) do
        view.Pitch[1], view.Pitch[2] = view.Pitch[1] * pitch, view.Pitch[2] * pitch
        view.Yaw[1], view.Yaw[2] = view.Yaw[1] * yaw, view.Yaw[2] * yaw
        if view.MagMin and pitch == yaw then view.MagMin = view.MagMin * pitch end
    end
end

if SERVER then return end

-- both kicks advance in steps of at most 5 ms
local STEP = 0.005
-- the centre speed with no weapon
local DEFAULT_CENTER_SPEED = 2400
local RETURN_PACE = 0.06
local MAX_VIEW_KICK = 10
-- a gun kick axis this close to rest stops
local REST_ANGLE, REST_SPEED = 0.25, 1
local MIN_KICK_SQUARED = 1e-6

-- IW angles: pitch down, yaw left, roll
local view = {angle = {0, 0, 0}, speed = {0, 0, 0}, applied = {0, 0}, frame = -1}
local physics = {}

local function pick(range)
    return range[1] + (range[2] - range[1]) * math.random()
end

-- a kick shorter than magMin is lengthened to it, keeping its direction
local function atLeast(pitch, yaw, magMin)
    local squared = pitch * pitch + yaw * yaw
    if not magMin or squared <= MIN_KICK_SQUARED or squared >= magMin * magMin then return pitch, yaw end
    local grow = magMin / math.sqrt(squared)
    return pitch * grow, yaw * grow
end

local function gunState(vm)
    vm.m_GunKick = vm.m_GunKick or {pitch = 0, yaw = 0, pitchSpeed = 0, yawSpeed = 0, frame = -1}
    return vm.m_GunKick
end

-- firing lasts the fire time after a shot; this allows for frame and network timing
local FIRE_GRACE = 0.05

local function driftState(vm)
    vm.m_RecoilDrift = vm.m_RecoilDrift
        or {start = 0, last = -math.huge, weight = 0, time = 0, firing = false, frame = -1}
    return vm.m_RecoilDrift
end

-- a primary shot: one after the firing has lapsed starts a new burst
local function noteShot(vm, weapon)
    local state, now = driftState(vm), CurTime()
    if now - state.last > weapon:GetPrimaryDelay() + FIRE_GRACE then state.start = now end
    state.last = now
end

-- One shot's kick, on the shooter's client. shot is the shot's number since the trigger went down.
function Kick(weapon, recoil, shot)
    local viewKick = recoil and recoil.ViewKick
    if not viewKick then return end
    local aim = weapon:GetAimDelta()
    local gunKick = recoil.GunKick
    local scale = GetConVar("mgbase_sv_recoil"):GetFloat() * weapon:GetRecoilMultiplier()
    local reduced = gunKick and (aim >= 1 and gunKick.Ads or gunKick.Hip).ReducedKick
    if reduced and shot <= reduced.Bullets then scale = scale * reduced.Percent * 0.01 end

    -- the shot sets the view's velocity
    local kick = aim >= 1 and viewKick.Ads or viewKick.Hip
    local pitch, yaw = atLeast(pick(kick.Pitch) * scale, pick(kick.Yaw) * scale, kick.MagMin and kick.MagMin * scale)
    view.speed[1], view.speed[2], view.speed[3] = -pitch, yaw, yaw * -0.5

    local vm = weapon:GetViewModel()
    if not IsValid(vm) then return end
    if recoil == weapon.Recoil then noteShot(vm, weapon) end

    -- and adds to the gun's
    if not gunKick then return end
    kick = aim > 0 and gunKick.Ads or gunKick.Hip
    pitch, yaw = atLeast(pick(kick.Pitch) * scale, pick(kick.Yaw) * scale, kick.MagMin and kick.MagMin * scale)
    local state = gunState(vm)
    state.pitchSpeed, state.yawSpeed = state.pitchSpeed + pitch, state.yawSpeed + yaw
    -- the sight kick (mwc_scopes) measures the sight's motion from here
    vm.m_RecoilKickTime = RealTime()
end

-- View kick

local function viewAxis(angle, speed, dt, centerSpeed)
    if angle == 0 and speed == 0 then return 0, 0 end
    if angle ~= 0 then speed = speed + (angle > 0 and -centerSpeed or centerSpeed) * dt end
    local move = speed * dt
    if angle * move < 0 then move = move * RETURN_PACE end
    local moved = angle + move
    -- it stops dead at the centre and at the limit
    if moved * angle < 0 or moved == 0 then return 0, 0 end
    if math.abs(moved) > MAX_VIEW_KICK then return math.Clamp(moved, -MAX_VIEW_KICK, MAX_VIEW_KICK), 0 end
    return moved, speed
end

local function centerSpeed(weapon)
    if not IsValid(weapon) or not weapon.HasFlag then return DEFAULT_CENTER_SPEED end
    local recoil = ActiveRecoil(weapon)
    local viewKick = recoil and recoil.ViewKick
    if not viewKick then return DEFAULT_CENTER_SPEED end
    return (weapon:GetAimDelta() > 0.5 and viewKick.Ads or viewKick.Hip).CenterSpeed
end

local function resetView()
    for axis = 1, 3 do view.angle[axis], view.speed[axis] = 0, 0 end
    view.applied[1], view.applied[2] = 0, 0
end

-- the view kick's current offset: pitch, yaw, roll
function ViewKick()
    return view.angle[1], view.angle[2], view.angle[3]
end

-- CreateMove runs for every mouse sample as well as every command, so the kick moves once per frame, and turns the
-- view by however much it moved
hook.Add("CreateMove", "MWC_GhostsRecoil", function(cmd)
    if view.frame == FrameNumber() then return end
    view.frame = FrameNumber()

    local angle, speed = view.angle, view.speed
    if angle[1] == 0 and speed[1] == 0 and angle[2] == 0 and speed[2] == 0
        and angle[3] == 0 and speed[3] == 0 and view.applied[1] == 0 and view.applied[2] == 0 then
        return
    end

    local ply = LocalPlayer()
    if not ply:Alive() then
        resetView()
        return
    end

    local center = centerSpeed(ply:GetActiveWeapon())
    local remaining = FrameTime()
    while remaining > 0 do
        local dt = math.min(remaining, STEP)
        remaining = remaining - dt
        for axis = 1, 3 do
            angle[axis], speed[axis] = viewAxis(angle[axis], speed[axis], dt, center)
        end
    end

    local pitch, yaw = angle[1] - view.applied[1], angle[2] - view.applied[2]
    view.applied[1], view.applied[2] = angle[1], angle[2]
    if pitch == 0 and yaw == 0 then return end
    local aim = cmd:GetViewAngles()
    aim.p = math.Clamp(aim.p + pitch, -89, 89)
    aim.y = aim.y + yaw
    cmd:SetViewAngles(aim)
end)

-- Gun kick

local function gunAxis(angle, speed, dt, maxAngle)
    if math.abs(angle) < REST_ANGLE and math.abs(speed) < REST_SPEED then return 0, 0, true end
    angle = angle + dt * speed
    if angle > maxAngle then
        angle = maxAngle
        if speed > 0 then speed = 0 end
    elseif angle < -maxAngle then
        angle = -maxAngle
        if speed < 0 then speed = 0 end
    end
    if angle > 0 then
        speed = speed - dt * physics.accel
    elseif angle < 0 then
        speed = speed + dt * physics.accel
    end
    speed = speed - speed * physics.speedDecay * dt
    -- static friction stops it rather than reversing it
    if speed > 0 then
        speed = math.max(speed - dt * physics.staticDecay, 0)
    else
        speed = math.min(speed + dt * physics.staticDecay, 0)
    end
    return angle, math.Clamp(speed, -physics.speedMax, physics.speedMax), false
end

-- This frame's gun kick, pitch down and yaw left positive. It advances once a frame, however often it's asked.
function GunKick(vm, weapon)
    local state = gunState(vm)
    if state.frame == FrameNumber() then return state.pitch, state.yaw end
    state.frame = FrameNumber()

    if state.pitch == 0 and state.pitchSpeed == 0 and state.yaw == 0 and state.yawSpeed == 0 then
        return 0, 0
    end

    local recoil = IsValid(weapon) and ActiveRecoil(weapon)
    local gunKick = recoil and recoil.GunKick
    if not gunKick then
        state.pitch, state.yaw, state.pitchSpeed, state.yawSpeed = 0, 0, 0, 0
        return 0, 0
    end

    local aim, hip, ads = weapon:GetAimDelta(), gunKick.Hip, gunKick.Ads
    physics.accel, physics.speedMax = Lerp(aim, hip.Accel, ads.Accel), Lerp(aim, hip.SpeedMax, ads.SpeedMax)
    physics.speedDecay = Lerp(aim, hip.SpeedDecay, ads.SpeedDecay)
    physics.staticDecay = Lerp(aim, hip.StaticDecay, ads.StaticDecay)
    local remaining = FrameTime()
    while remaining > 0 do
        local dt = math.min(remaining, STEP)
        remaining = remaining - dt
        local pitchRests, yawRests
        state.pitch, state.pitchSpeed, pitchRests = gunAxis(state.pitch, state.pitchSpeed, dt, gunKick.MaxPitch)
        state.yaw, state.yawSpeed, yawRests = gunAxis(state.yaw, state.yawSpeed, dt, gunKick.MaxYaw)
        if pitchRests and yawRests then break end
    end
    return state.pitch, state.yaw
end

-- Recoil animation
--
-- A gun with a recoil clip (SWEP.RecoilMotions, recoil_motion.lua; or SWEP:GetRecoilMotion per mode) drifts the whole
-- viewmodel along it over sustained hip fire. Its time is how long the trigger has been held, over one magazine dump of
-- Shots rounds (iw6mp64 0x1402B29C0, iw7 0x140969A02). It eases in toward full weight with a 0.15 s time constant and
-- out linearly over 0.15 s once the firing stops or the sight comes up. A burst that ends at the hip with the drift
-- still in plays the gun's Recoil_Settle animation, as the games crossfade to the settle clip out of the fire clip.
local DRIFT_BLEND = 0.15
local SETTLE_WEIGHT = 0.001
local driftPos, driftAng = Vector(), Angle()

local function recoilMotion(weapon)
    if weapon.GetRecoilMotion then return weapon:GetRecoilMotion() end
    return weapon.RecoilMotions and weapon.RecoilMotions.Default
end

local function advanceDrift(vm, weapon, state, motion)
    local now, dt, delay = CurTime(), FrameTime(), weapon:GetPrimaryDelay()
    local firing = now - state.last <= delay + FIRE_GRACE
    local hip = not weapon:HasFlag("Aiming")
    if firing and hip then
        state.time = math.Clamp((now - state.start) / (delay * motion.Shots), 0, 1)
        state.weight = state.weight + (1 - state.weight) * math.min(dt / DRIFT_BLEND, 1)
    else
        local ended = state.firing and not firing and hip and state.weight > SETTLE_WEIGHT
        if ended and weapon:GetCurrentTask() == 0 and weapon:GetAnimation("Recoil_Settle") then
            vm:PlayAnimation("Recoil_Settle", true)
        end
        state.weight = math.max(state.weight - dt / DRIFT_BLEND, 0)
    end
    state.firing = firing
end

-- This frame's drift as mg_viewmodel offsets (Pos right / forward / up, Angles), or nil. It advances once a frame.
function RecoilDrift(vm, weapon)
    local motion = recoilMotion(weapon)
    if not motion then return end
    local state = driftState(vm)
    if state.frame ~= FrameNumber() then
        state.frame = FrameNumber()
        advanceDrift(vm, weapon, state, motion)
    end
    local weight = state.weight
    if weight <= 0 then return end

    local keys = motion.Keys
    local f = state.time * (#keys - 1) + 1
    local i = math.min(math.floor(f), #keys - 1)
    local a, b, k = keys[i], keys[i + 1], f - i
    driftPos:SetUnpacked(Lerp(k, a.Pos.x, b.Pos.x) * weight, Lerp(k, a.Pos.y, b.Pos.y) * weight,
        Lerp(k, a.Pos.z, b.Pos.z) * weight)
    driftAng:SetUnpacked(Lerp(k, a.Angles.p, b.Angles.p) * weight, Lerp(k, a.Angles.y, b.Angles.y) * weight,
        Lerp(k, a.Angles.r, b.Angles.r) * weight)
    return driftPos, driftAng
end
