-- Ghosts (IW6 MP) first-person walk bob, from the game's code. The bob cycle (a byte, 256 per step pair) advances by
-- speed fraction * bobmove * msec. At hip the gun turns with the cycle (the stand and crouch amplitudes carry 1 - ADS);
-- at ADS the view swings instead, by the view bob amplitudes * the weapon's adsViewBobMult. Here the ADS bob rides the
-- server-owned sway angle, so the gun and sight move while the camera stays steady, and the bullets follow the sight.
-- IW units are inches like Source's, so speeds and amplitudes carry over unchanged.
AddCSLuaFile()
module("mwc_bob", package.seeall)

local TWO_PI = math.pi * 2
local CYCLE = 256
local AMP_MAX = 8
-- gun bob amplitude per unit of speed
local GUN_BASE = 0.16
local GUN_PHASE, ROLL_PHASE = math.pi * 0.25, math.pi * 0.15
-- standing below this speed counts as walking; a standing sprint uses its own cadence from SPRINT_SPEED
local WALK_SPEED, SPRINT_SPEED, SPRINT_BOBMOVE = 60, 185, 0.5
-- adsViewBobMult is per weapon in Ghosts; weapons without one use this
local DEFAULT_ADS_VIEW_BOB = 0.5
-- how far the client extrapolates the server's cycle (s)
local SNAPSHOT_LEAD = 0.5

-- Ghosts' waveforms, scaled to what the game shows in hip-walking footage: a step every 0.47-0.49 s (1.02-1.06 cycles
-- a second, where the constants give 1.31), and the gun bobs 0.2-0.4 degrees a step, sways 0.40 a cycle and rolls up
-- to 1-1.4, where the constants give 0.57, 1.67 and 2.5
local CADENCE_SCALE = 0.8
local GUN_PITCH_SCALE, GUN_YAW_SCALE, GUN_ROLL_SCALE = 0.65, 0.24, 0.55

-- 6x+ optics magnify the ADS bob along with the view, which is disorienting, so it's cut to about what a 1x sight
-- shows: HIGH_ZOOM_BOB / magnification (0.25 at 6x, 0.15 at 10x)
local HIGH_ZOOM_MIN, HIGH_ZOOM_BOB = 6, 1.5

-- bobmove[stance] = {forward run, forward walk, backwards run, backwards walk}
local BOBMOVE = {
    stand = {0.335, 0.305, 0.36, 0.325},
    crouch = {0.34, 0.315, 0.34, 0.315},
    prone = {0.25, 0.24, 0.25, 0.24}
}

-- {horizontal, vertical} amplitude per unit of speed
local GUN_AMPS = {prone = {0.02, 0.005}, crouch = {0.045, 0.025}, sprint = {0.02, 0.014}, stand = {0.055, 0.025}}
-- World at War's sprint (SWEP.T4Sprint; t4sp 0x465A30): the same waveforms unscaled, on the view's sprint amplitudes
-- times the gun's own sprintBob, which the roll ignores. A WaW sprint never passes 1.5 times its 190 run.
local T4_AMP_MAX, T4_SPRINT_SPEED = 10, 285
local VIEW_AMPS = {prone = {0.02, 0.005}, crouch = {0.0075, 0.0075}, sprint = {0.02, 0.014}, stand = {0.007, 0.007}}

local function stanceOf(ply)
    if ply.IW4IsProne and ply:IW4IsProne() then return "prone" end
    if ply:Crouching() then return "crouch" end
    return "stand"
end

local function isSprinting(ply, weapon)
    if weapon:HasFlag("Sprinting") then return true end
    return IW4Sprint and IW4Sprint.IsActive and IW4Sprint.IsActive(ply) or false
end

-- The bob's inputs this tick: stance, sprinting, and speed (0 off the ground)
function State(ply, weapon, onGroundOverride, velOverride)
    local onGround = onGroundOverride
    if onGround == nil then onGround = ply:OnGround() end
    local speed = 0
    if onGround then
        local vel = velOverride or ply:GetVelocity()
        speed = math.sqrt(vel.x * vel.x + vel.y * vel.y)
    end
    local stance = stanceOf(ply)
    return stance, stance == "stand" and isSprinting(ply, weapon), speed
end

-- bob cycle units per second
local function cycleRate(ply, weapon, stance, sprinting, speed)
    if speed < 1 then return 0 end
    local bobmove = SPRINT_BOBMOVE
    if not sprinting or speed < SPRINT_SPEED then
        local walking = weapon:HasFlag("Aiming") or ply:KeyDown(IN_WALK) or stance == "stand" and speed <= WALK_SPEED
        local backwards = ply:GetVelocity():Dot(ply:GetForward()) < 0
        bobmove = BOBMOVE[stance][(backwards and 3 or 1) + (walking and 1 or 0)]
    end
    -- the fraction of the current top speed, as Ghosts does
    local maxSpeed = sprinting and ply:GetRunSpeed() or ply:GetWalkSpeed()
    if stance ~= "stand" then maxSpeed = maxSpeed * ply:GetCrouchedWalkSpeed() end
    -- a WaW sprint strides at the gun's own sprintScale (t4sp 0x417B40)
    local cadence = sprinting and weapon.T4Sprint ~= nil and weapon.T4Sprint.Scale or CADENCE_SCALE
    return math.min(speed / math.max(maxSpeed, 1), 1) * bobmove * 1000 * cadence
end

local function vertical(cycle, amp)
    return (math.sin(cycle * 4 + math.pi * 0.5) * 0.2 + math.sin(cycle * 2)) * 0.75 * amp
end

local function toRadians(cycle)
    return cycle / (CYCLE - 1) * TWO_PI
end

local function ampKey(stance, sprinting)
    return stance == "stand" and sprinting and "sprint" or stance
end

-- Gun (viewmodel) bob in degrees: pitch, yaw, roll in Ghosts' axes (pitch down, yaw left, roll clockwise). ads is 0-1.
function GunAngles(stance, sprinting, cycle, speed, ads)
    local key = ampKey(stance, sprinting)
    -- standing and crouched bob fade out with ADS
    local fade = (key == "stand" or key == "crouch") and 1 - ads or 1
    local horizontal, vert = GUN_AMPS[key][1] * fade, GUN_AMPS[key][2] * fade
    local base = speed * GUN_BASE
    local c = toRadians(cycle) + GUN_PHASE
    local pitch = -vertical(c, math.min(base * vert, AMP_MAX))
    local yaw = -math.sin(c) * math.min(base * horizontal, AMP_MAX)
    local roll = math.min(math.sin(c - ROLL_PHASE) * math.min(base * 1.5 * horizontal, AMP_MAX), 0)
    return pitch * GUN_PITCH_SCALE, yaw * GUN_YAW_SCALE, roll * GUN_ROLL_SCALE
end

-- A WaW gun's sprint bob, in GunAngles' axes
function T4SprintAngles(sprint, cycle, speed)
    local c = toRadians(cycle) + GUN_PHASE
    local base = math.min(speed, T4_SPRINT_SPEED) * GUN_BASE
    local horizontal, vert = base * VIEW_AMPS.sprint[1], base * VIEW_AMPS.sprint[2]
    local pitch = -vertical(c, math.min(vert * sprint.BobV, T4_AMP_MAX))
    local yaw = -math.sin(c) * math.min(horizontal * sprint.BobH, T4_AMP_MAX)
    local roll = math.min(math.sin(c - ROLL_PHASE) * math.min(horizontal * 1.5, T4_AMP_MAX), 0)
    return pitch, yaw, roll
end

local function viewAnglesXY(cycle, vert, horizontal)
    if vert == 0 and horizontal == 0 then return 0, 0 end
    local c = toRadians(cycle)
    return -vertical(c, vert), -math.sin(c) * horizontal
end

local function viewAngles(cycle, vert, horizontal)
    local p, y = viewAnglesXY(cycle, vert, horizontal)
    return Angle(p, y, 0)
end

-- The ADS bob scale for the sight in use: 1 below 6x, easing back to 1 as the weapon switches to an alternate or
-- canted sight. Shared, so the aim and the model agree.
function ZoomScale(weapon)
    local sight = weapon.GetSight and weapon:GetSight()
    local mag = sight and sight.Magnification
    if not isnumber(mag) or mag < HIGH_ZOOM_MIN then return 1 end
    local scoped = 1 - weapon:GetAimModeDelta()
    return Lerp(scoped, 1, HIGH_ZOOM_BOB / mag)
end

local bobStateScratch, bobAmpScratch, bobAngScratch = Vector(), Vector(), Angle()

-- Server: advances the weapon's bob cycle once per tick, publishes it, and returns the ADS bob angle for the aim. The
-- cycle keeps running at hip, so ADS never starts with a jump.
function UpdateAdsBob(weapon, ply, dt)
    local stance, sprinting, speed = State(ply, weapon)
    local rate = cycleRate(ply, weapon, stance, sprinting, speed)
    local cycle = ((weapon.m_WalkBobCycle or 0) + rate * dt) % CYCLE
    weapon.m_WalkBobCycle = cycle

    local amps = VIEW_AMPS[ampKey(stance, sprinting)]
    local zoom = weapon.Zoom and weapon.Zoom.AdsViewBobMult or DEFAULT_ADS_VIEW_BOB
    local mult = zoom * weapon:GetAimDelta() * ZoomScale(weapon)
    local vert = math.min(speed * amps[2], AMP_MAX) * mult
    local horizontal = math.min(speed * amps[1], AMP_MAX) * mult

    if rate ~= 0 or weapon.m_LastBobRate ~= 0 or weapon.m_LastBobCycle ~= cycle then
        bobStateScratch:SetUnpacked(cycle, rate, CurTime())
        weapon:SetWalkBobState(bobStateScratch)
        weapon.m_LastBobRate = rate
        weapon.m_LastBobCycle = cycle
    end
    if weapon.m_LastBobVert ~= vert or weapon.m_LastBobHoriz ~= horizontal then
        bobAmpScratch:SetUnpacked(vert, horizontal, 0)
        weapon:SetWalkBobAmp(bobAmpScratch)
        weapon.m_LastBobVert = vert
        weapon.m_LastBobHoriz = horizontal
    end
    local p, y = viewAnglesXY(cycle, vert, horizontal)
    bobAngScratch:SetUnpacked(p, y, 0)
    return bobAngScratch
end

-- Client: the server's bob cycle, extrapolated from its last snapshot
function ReadCycle(weapon)
    local state = weapon:GetWalkBobState()
    if state.y == 0 then return state.x end
    return (state.x + state.y * math.Clamp(CurTime() - state.z, 0, SNAPSHOT_LEAD)) % CYCLE
end

function ReadAdsBob(weapon)
    local amp = weapon:GetWalkBobAmp()
    return viewAngles(ReadCycle(weapon), amp.x, amp.y)
end

function AddAdsBobInto(weapon, outAng)
    local amp = weapon:GetWalkBobAmp()
    if amp.x == 0 and amp.y == 0 then return end
    local p, y = viewAnglesXY(ReadCycle(weapon), amp.x, amp.y)
    outAng.p = outAng.p + p
    outAng.y = outAng.y + y
end
