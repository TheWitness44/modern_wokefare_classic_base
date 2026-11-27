-- IW's hip spread, as MW2, MW3 and Ghosts run it. The state is a 0..255 fraction of the way from the stance's minimum
-- spread to its maximum (ps+708 in MW2), grown or decayed every tick (BG_UpdateAimSpread, iw4mp 0x4743D0; Ghosts'
-- sub_14022E510 runs the same arithmetic) and raised by each shot fired short of full ADS (BG_SpreadFireAdd 0x475F00):
-- - growth per second: turnAdd x the view's turn in degrees x 0.01 / dt, plus moveAdd x speed / base speed while a
--   movement key is down and the player moves faster than 11 units/s, plus 2.56 in the air. A tick that grows
--   doesn't decay.
-- - decay per second: decayRate, x duckedDecay crouched or proneDecay prone, halved in the air. Full ADS only decays.
-- - the stance's minimum and maximum blend by eye height, prone (11) to crouched (40) to standing (60)
--   (BG_GetSpreadForWeapon 0x47A140), both x perk_weapSpreadMultiplier with Steady Aim (mwc_perks).
-- - the shot's spread (the fire code, 0x5505B0): min + (max - min) x state at the hip and through the raise; at full
--   ADS it runs from adsSpread toward max by the state instead.
-- The update runs at the start of the command (PmoveSingle 0x472531), so it sees the ground and velocity from before
-- the move (IW4 Player Mechanics' command start when it runs the player; on a ladder there's no ground either). The
-- state's other writers, in PmoveSingle's order after it:
-- - a jump (Jump_Start 0x465A70, ladder jumps included) adds 64.
-- - PM_Weapon (0x4787F2) pins it full while crawling (prone, the move keys still driving the crawl, short of full
--   ADS) or meleeing (weapon states 13-15).
-- - a weapon's raise after a switch sets it full; switching to the underbarrel and back only lifts it to half
--   (sub_475140: the alt switch keeps max(state, 128)).
-- Spreads are IW's half-angles in degrees; mg_base's cone unit is 5 degrees (mwc_hitreg). A gun opts in with
-- SWEP.IWSpread = {Stand = {min, max}, Ducked = {min, max}, Prone = {min, max}, DecayRate, FireAdd, TurnAdd, MoveAdd,
-- DuckedDecay, ProneDecay, Ads}, its game's own WeaponDef values.
AddCSLuaFile()
require("mwc_perks")
module("mwc_spread", package.seeall)

local FULL = 255
local CONE_DEGREES = 5
local MOVE_THRESHOLD = 11
local AIRBORNE_ADD = 2.56
local AIRBORNE_DECAY = 0.5
local TURN_SCALE = 0.01
local JUMP_ADD = 64
local ALT_SWITCH_FLOOR = 128
-- the stance blend's eye heights: IW4 Player Mechanics' prone eye is MW2's 11, and while prone it overrides the
-- standing and crouched offsets, so GMod's defaults stand in for them then
local PRONE_HEIGHT, STAND_HEIGHT, DUCK_HEIGHT = 11, 64, 28
local MOVE_KEYS = {IN_FORWARD, IN_BACK, IN_MOVELEFT, IN_MOVERIGHT}

local lastAngles = Angle()
local accuracy

-- A gun with IW's spread whose data tables carry its state (one spawned before they did keeps MW Base's cone)
function Uses(weapon)
    return weapon.IWSpread ~= nil and weapon.GetIWSpreadState ~= nil
end

local function isProne(ply)
    return IW4Prone ~= nil and IW4Prone.IsProne ~= nil and IW4Prone.IsProne(ply) or false
end

-- Whether the command started off the ground, and the velocity it started with
local function commandStart(ply)
    local pmove = IW4 ~= nil and IW4.Pmove or nil
    if pmove ~= nil and pmove.CommandStart ~= nil then
        local onGround, velocity = pmove.CommandStart(ply)
        if onGround ~= nil then return not onGround, velocity end
    end
    return not ply:IsOnGround() and ply:GetMoveType() == MOVETYPE_WALK, ply:GetVelocity()
end

-- Prone with the move keys still crawling: IW4 Player Mechanics zeroes them while firing or aiming pins you
local function isCrawling(ply)
    return IW4Prone ~= nil and IW4Prone.HasCrawlInput ~= nil and IW4Prone.HasCrawlInput(ply) or false
end

local function isMoving(ply)
    for _, key in ipairs(MOVE_KEYS) do
        if ply:KeyDown(key) then return true end
    end
    return false
end

-- IW4 Player Mechanics runs MW2's own stance heights (60 / 40 / 11) and keeps both GMod offsets on the current eye
local function eyeHeights(ply)
    if IW4 ~= nil and IW4.ShouldSimulate ~= nil and IW4.ShouldSimulate(ply) then
        return IW4.VIEW_HEIGHT.STAND, IW4.VIEW_HEIGHT.CROUCH
    end
    if isProne(ply) then return STAND_HEIGHT, DUCK_HEIGHT end
    return ply:GetViewOffset().z, ply:GetViewOffsetDucked().z
end

-- The stance's minimum and maximum, blended by eye height as IW does
local function stanceRange(spread, ply)
    if not IsValid(ply) or not ply:IsPlayer() then return spread.Stand[1], spread.Stand[2] end
    local stand, duck = eyeHeights(ply)
    local height = ply:GetCurrentViewOffset().z
    local low, high, frac
    if height >= duck then
        low, high = spread.Ducked, spread.Stand
        frac = (height - duck) / math.max(stand - duck, 1)
    else
        low, high = spread.Prone, spread.Ducked
        frac = (height - PRONE_HEIGHT) / math.max(duck - PRONE_HEIGHT, 1)
    end
    frac = math.Clamp(frac, 0, 1)
    return Lerp(frac, low[1], high[1]), Lerp(frac, low[2], high[2])
end

local function growthRate(spread, ply, velocity, eyeAngles, last, dt, airborne)
    local rate = 0
    if spread.TurnAdd ~= 0 and dt > 0 then
        local turn = math.abs(math.AngleDifference(eyeAngles.p, last.p))
            + math.abs(math.AngleDifference(eyeAngles.y, last.y))
        rate = rate + turn * TURN_SCALE * spread.TurnAdd / dt
    end
    if spread.MoveAdd ~= 0 and isMoving(ply) then
        local speed = math.sqrt(velocity.x * velocity.x + velocity.y * velocity.y)
        local baseSpeed = ply:GetWalkSpeed()
        if speed > MOVE_THRESHOLD and baseSpeed > 0 then
            rate = rate + speed * spread.MoveAdd / baseSpeed
        end
    end
    if airborne then rate = rate + AIRBORNE_ADD end
    return rate
end

local function tick(weapon, spread, ply, eyeAngles)
    -- no decay rate: IW drops the state outright
    if spread.DecayRate == 0 then return 0 end

    local dt = FrameTime()
    local airborne, velocity = commandStart(ply)
    local decay = spread.DecayRate
    if airborne then
        decay = decay * AIRBORNE_DECAY
    elseif isProne(ply) then
        decay = decay * spread.ProneDecay
    elseif ply:Crouching() then
        decay = decay * spread.DuckedDecay
    end

    local state = weapon:GetIWSpreadState()
    local aim = math.Clamp(weapon:GetAimDelta(), 0, 1)
    local aiming = weapon.HasFlag and weapon:HasFlag("Aiming")
    local growth = (not aiming and aim < 1)
        and growthRate(spread, ply, velocity, eyeAngles, lastAngles, dt, airborne) * dt * (1 - aim) or 0
    if growth > 0 then
        state = state + growth * FULL
    else
        state = state - decay * dt * FULL
    end
    return math.Clamp(state, 0, FULL)
end

-- One command of the state, from the weapon's Think: the update, then a jump, then PM_Weapon's pin
function Update(weapon)
    local spread, ply = weapon.IWSpread, weapon:GetOwner()
    if not Uses(weapon) or not IsValid(ply) or not ply:IsPlayer() then return end
    local eyeAngles = ply:EyeAngles()
    lastAngles:Set(weapon:GetIWSpreadAngles())
    weapon:SetIWSpreadAngles(eyeAngles)

    local state = tick(weapon, spread, ply, eyeAngles)
    if weapon.m_IWSpreadJumped then
        weapon.m_IWSpreadJumped = nil
        state = math.min(state + JUMP_ADD, FULL)
    end
    if (isCrawling(ply) and weapon:GetAimDelta() < 1) or weapon:HasFlag("Meleeing") then
        state = FULL
    end
    weapon:SetIWSpreadState(state)
end

-- IW4 Player Mechanics' jumps, read back by the same command's Update (the jump comes first in the command)
hook.Add("IW4_JumpStart", "mwc_spread", function(ply)
    local weapon = ply:GetActiveWeapon()
    if IsValid(weapon) and Uses(weapon) then weapon.m_IWSpreadJumped = true end
end)

-- A weapon's raise: full after a switch, at least half after switching to or from the underbarrel
function Raise(weapon, altSwitch)
    if not Uses(weapon) then return end
    if altSwitch then
        weapon:SetIWSpreadState(math.max(weapon:GetIWSpreadState(), ALT_SWITCH_FLOOR))
    else
        weapon:SetIWSpreadState(FULL)
    end
end

-- A shot's bloom, tapering smoothly as the sights come up
function FireAdd(weapon, shots)
    local spread = weapon.IWSpread
    if not Uses(weapon) then return end
    local aim = math.Clamp(weapon:GetAimDelta(), 0, 1)
    if aim >= 1 then return end
    weapon:SetIWSpreadState(math.min(weapon:GetIWSpreadState() + spread.FireAdd * FULL * (shots or 1) * (1 - aim), FULL))
end

-- A hit's bloom (mwc_flinch): P_DamageFeedback (iw4mp 0x51B4E0, iw6mp64 0x140385CF0) adds the hit's percent of max
-- health to the state twice, clamping after each, aimed or not
function DamageAdd(weapon, percent)
    if not Uses(weapon) then return end
    weapon:SetIWSpreadState(math.min(weapon:GetIWSpreadState() + percent * 2, FULL))
end

-- The shot's spread as an mg_base cone, tightening smoothly from hip to ADS over the raise
function Cone(weapon)
    local spread, owner = weapon.IWSpread, weapon:GetOwner()
    local min, max = stanceRange(spread, owner)
    local perkScale = mwc_perks.SpreadScale(owner)
    min, max = min * perkScale, max * perkScale
    local state = weapon:GetIWSpreadState() / FULL
    local aim = math.Clamp(weapon:GetAimDelta(), 0, 1)
    local tighten = weapon.Cone and weapon.Cone.AdsTightenPoint
    if tighten and tighten > 0 then
        aim = math.min(aim / tighten, 1)
    end
    local ads = spread.Ads or 0
    local hipDeg = min + (max - min) * state
    local degrees = Lerp(aim, hipDeg, ads)
    accuracy = accuracy or GetConVar("mgbase_sv_accuracy")
    local scale = accuracy and accuracy:GetFloat() or 1
    return degrees / CONE_DEGREES / (scale > 0 and scale or 1)
end

-- Ghosts' attachments scale every hip spread value but the shot's bloom (sub_14023F460)
function Scale(spread, scale)
    for _, stance in ipairs({"Stand", "Ducked", "Prone"}) do
        spread[stance][1] = spread[stance][1] * scale
        spread[stance][2] = spread[stance][2] * scale
    end
    for _, key in ipairs({"DecayRate", "TurnAdd", "MoveAdd", "DuckedDecay", "ProneDecay"}) do
        spread[key] = spread[key] * scale
    end
end
