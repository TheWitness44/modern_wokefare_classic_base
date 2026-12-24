-- Call of Duty: Ghosts' contextual lean (iw6mp64). The client decides and the movement leans:
-- - Contextual lean (0x14025AAB0, every command). A ray from the eye 42 units along the view looks for cover facing
--   the player. Then, on the side the cover's face turns toward first, a point 24 units out must see 100 units ahead
--   with a clear path from the eye. The first side that does is open: its arrow shows beside the crosshair until the
--   sight comes up. Aiming then presses that side's lean button, if the player started aiming facing cover. It holds
--   while they stay within 10 units of where the lean began, and lets go once that side closes for good.
-- - The lean (PM_UpdateLean, 0x140223D60) eases the lean fraction toward 0.5 (0.25 prone) over the gun's ADS-in time,
--   and back over its ADS-out time. A box of +-8 from the eye to the leaned eye stops it short of walls: the allowed
--   fraction is 1 - sqrt(1 - the trace's fraction).
-- - The eye (0x140218D50, AddLeanToPosition 0x1404F5DC0) moves 20 x f(2 - |f|) units along the right vector of a view
--   rolled by 16 x f(2 - |f|) degrees: 15 units at a full lean. The camera rolls by 12 x f (0x14025B2E0), and the gun
--   counter-rolls by 2 x f(2 - |f|) and, short of full ADS, shifts 1.6 x that to the side (0x14024A910, 0x1402486C0).
-- Here the lean buttons are IN_ALT1 (left) and IN_ALT2 (right). The leaned eye is the player's view offset, so the
-- camera, the viewmodel, the bullets and the hit checks all take it; the view offset only gets the sideways part,
-- since the engine owns its height. Other players see the upper body bend so the head moves as far as the eye
-- (ValveBiped spine bones, solved against the reference skeleton), with the neck taking back part of the tilt.
-- Ghosts turns contextual lean off with a profile option; here that's mwc_cl_contextual_lean.
AddCSLuaFile()
module("mwc_lean", package.seeall)

local LEFT_KEY, RIGHT_KEY = IN_ALT1, IN_ALT2
local MAX_LEAN, PRONE_MAX_LEAN = 0.5, 0.25
local EYE_DISTANCE, EYE_ROLL = 20, 16
local VIEW_ROLL = 12
local GUN_ROLL, GUN_SHIFT = 2, 1.6
-- the viewmodels' $scale, as in the look sway
local GUN_SCALE = 0.375
local CLAMP_HULL = 8
local MIN_ADS_TIME = 0.05

local contextual = CLIENT and CreateClientConVar("mwc_cl_contextual_lean", "1", true, false,
    "Ghosts' contextual lean: aiming at the edge of cover leans out around it", 0, 1)

local function isProne(ply)
    return IW4Prone ~= nil and IW4Prone.IsProne ~= nil and IW4Prone.IsProne(ply) or false
end

-- GetLeanFraction (iw6mp64 0x1404F6380)
local function eased(fraction)
    return fraction * (2 - math.abs(fraction))
end

-- The leaned eye's offset from the eye, for a view yaw and a lean fraction (AddLeanToPosition)
function EyeOffset(yaw, fraction)
    if fraction == 0 then return Vector() end
    local k = eased(fraction)
    local offset = Angle(0, yaw, k * EYE_ROLL):Right()
    offset:Mul(k * EYE_DISTANCE)
    return offset
end

local function canLean(ply)
    return ply:Alive() and not ply:InVehicle() and not ply:IsFrozen() and ply:GetMoveType() == MOVETYPE_WALK
end

local function adsTime(weapon, animation)
    return math.max(weapon:GetAnimLength(animation) or 0, MIN_ADS_TIME)
end

-- the sideways part of the leaned eye goes in the view offset; the engine keeps its height
local function applyEye(ply, fraction)
    local view = ply:GetCurrentViewOffset()
    local offset = EyeOffset(ply:EyeAngles().y, fraction)
    view.x, view.y = offset.x, offset.y
    ply:SetCurrentViewOffset(view)
end

-- Third person: the four spine bones bend so the head moves as far sideways as the eye, and the neck takes the head's
-- tilt back to 48 x the fraction. {spine pitch each, neck pitch} for fractions 0 to 0.5 in steps of 0.05, solved on
-- the ValveBiped reference skeleton (kleiner.mdl); pitch turns these bones about their forward axis.
local BODY_STEP = 0.05
local BODY = {{0, 0}, {2.17, 6.66}, {4.24, 12.93}, {6.23, 18.9}, {8.14, 24.63}, {10, 30.18}, {11.8, 35.6},
    {13.57, 40.94}, {15.31, 46.23}, {17.02, 51.52}, {18.73, 56.9}}
local SPINE_BONES = {"ValveBiped.Bip01_Spine", "ValveBiped.Bip01_Spine1", "ValveBiped.Bip01_Spine2",
    "ValveBiped.Bip01_Spine4"}
local NECK_BONE = "ValveBiped.Bip01_Neck1"
-- the body only follows a change this big, so a held lean doesn't network every tick
local BODY_EPSILON = 0.005

local function bodyAngles(fraction)
    local f = math.min(math.abs(fraction), MAX_LEAN) / BODY_STEP
    local i = math.min(math.floor(f), #BODY - 2)
    local a, b, t = BODY[i + 1], BODY[i + 2], f - i
    local sign = fraction < 0 and -1 or 1
    return Lerp(t, a[1], b[1]) * sign, Lerp(t, a[2], b[2]) * sign
end

local function applyBody(ply, fraction)
    --fork: IW4 Player Mechanics' MW2 animations lean the body with MW2's own controllers (BG_Player_DoControllers)
    if IW4 and IW4.Anim and IW4.Anim.Drives and IW4.Anim.Drives(ply) then fraction = 0 end
    if math.abs(fraction - (ply.m_MWCLeanBody or 0)) < BODY_EPSILON and (fraction ~= 0 or not ply.m_MWCLeanBody) then
        return
    end
    ply.m_MWCLeanBody = fraction ~= 0 and fraction or nil
    local spine, neck = bodyAngles(fraction)
    for _, name in ipairs(SPINE_BONES) do
        local bone = ply:LookupBone(name)
        if bone then ply:ManipulateBoneAngles(bone, Angle(spine, 0, 0)) end
    end
    local bone = ply:LookupBone(NECK_BONE)
    if bone then ply:ManipulateBoneAngles(bone, Angle(neck, 0, 0)) end
end

-- Takes the lean off the player: their eye and, on the server, their body
function Reset(ply)
    if not IsValid(ply) or not ply.m_MWCLeaning then return end
    ply.m_MWCLeaning = nil
    applyEye(ply, 0)
    if SERVER then applyBody(ply, 0) end
end

-- One tick of the lean, from the weapon's Think before it fires (PM_UpdateLean)
function Update(weapon)
    local ply = weapon:GetOwner()
    if not IsValid(ply) or not ply:IsPlayer() then return end
    local fraction = weapon:GetLeanFraction()
    local direction = 0
    if canLean(ply) then
        if ply:KeyDown(LEFT_KEY) then direction = direction - 1 end
        if ply:KeyDown(RIGHT_KEY) then direction = direction + 1 end
    end

    local limit = isProne(ply) and PRONE_MAX_LEAN or MAX_LEAN
    local dt = FrameTime()
    if direction ~= 0 then
        fraction = math.Approach(fraction, direction * limit, dt / adsTime(weapon, "Ads_In") * limit)
    elseif fraction ~= 0 then
        fraction = math.Approach(fraction, 0, dt / adsTime(weapon, "Ads_Out") * limit)
    else
        if ply.m_MWCLeaning then
            ply.m_MWCLeaning = nil
            applyEye(ply, 0)
            if SERVER then applyBody(ply, 0) end
        end
        return
    end

    -- stopped short of walls
    if fraction ~= 0 then
        local eye = ply:GetPos()
        eye.z = eye.z + ply:GetCurrentViewOffset().z
        local trace = util.TraceHull({
            start = eye, endpos = eye + EyeOffset(ply:EyeAngles().y, fraction), filter = ply, mask = MASK_PLAYERSOLID,
            mins = Vector(-CLAMP_HULL, -CLAMP_HULL, -CLAMP_HULL), maxs = Vector(CLAMP_HULL, CLAMP_HULL, CLAMP_HULL)
        })
        local allowed = 1 - math.sqrt(1 - trace.Fraction)
        if math.abs(fraction) > allowed then fraction = (fraction < 0 and -1 or 1) * allowed end
    end

    weapon:SetLeanFraction(fraction)
    if fraction == 0 and not ply.m_MWCLeaning then return end
    ply.m_MWCLeaning = fraction ~= 0 or nil
    applyEye(ply, fraction)
    if SERVER then applyBody(ply, fraction) end
end

-- The camera's lean roll, in degrees
function ViewRoll(weapon)
    return VIEW_ROLL * weapon:GetLeanFraction()
end

-- The gun's counter-roll and its sideways shift (mg_viewmodel offsets: roll, right)
function GunOffsets(weapon, aim)
    local k = eased(weapon:GetLeanFraction())
    return -GUN_ROLL * k, GUN_SHIFT * k * (1 - aim) * GUN_SCALE
end

-- a lean held by a gun that's gone, or by a dead player, comes off
hook.Add("SetupMove", "MWC_Lean", function(ply)
    if not ply.m_MWCLeaning then return end
    local weapon = ply:GetActiveWeapon()
    if ply:Alive() and IsValid(weapon) and weapon.GetLeanFraction and weapon:GetLeanFraction() ~= 0 then return end
    Reset(ply)
end)

if SERVER then
    hook.Add("PlayerDeath", "MWC_Lean", Reset)
    hook.Add("PlayerSpawn", "MWC_Lean", Reset)
    return
end

-- Contextual lean (client)

local PROBE_DISTANCE = 42
local SIDE_DISTANCE = 24
local CLEAR_DISTANCE = 100
local FACING_DOT = 0.01
local ANCHOR_RADIUS_SQR = 10 * 10
-- the re-check of a closed side, from a little ahead of the eye
local RECHECK_AHEAD = 7.5
-- cover: what blocks shots short of bodies
local MASK_COVER = bit.bor(CONTENTS_SOLID, CONTENTS_MOVEABLE, CONTENTS_WINDOW, CONTENTS_GRATE)

local state = {adsNoLean = false, leaning = false, leanLeft = false, facedAtAds = false, anchor = nil,
    canLeft = false, canRight = false, left = false, right = false, frame = -1}

local traceOut = {}
local traceCfg = {output = traceOut}
local scratchEnd, scratchPoint, scratchStart = Vector(), Vector(), Vector()

local function trace(start, endpos, mask, ply)
    traceCfg.start = start
    traceCfg.endpos = endpos
    traceCfg.mask = mask
    traceCfg.filter = ply
    return util.TraceLine(traceCfg)
end

local function sideOpen(ply, eye, forward, right, sign)
    local sd = SIDE_DISTANCE * sign
    scratchPoint:SetUnpacked(eye.x + right.x * sd, eye.y + right.y * sd, eye.z + right.z * sd)
    scratchEnd:SetUnpacked(
        scratchPoint.x + forward.x * CLEAR_DISTANCE,
        scratchPoint.y + forward.y * CLEAR_DISTANCE,
        scratchPoint.z + forward.z * CLEAR_DISTANCE
    )
    if trace(scratchPoint, scratchEnd, MASK_COVER, ply).Fraction < 1 then return false end
    return trace(eye, scratchPoint, MASK_PLAYERSOLID, ply).Fraction >= 1
end

-- Whether cover is ahead, and the side a lean would clear it on
local function probe(ply, eye, forward, right)
    scratchEnd:SetUnpacked(
        eye.x + forward.x * PROBE_DISTANCE,
        eye.y + forward.y * PROBE_DISTANCE,
        eye.z + forward.z * PROBE_DISTANCE
    )
    local hit = trace(eye, scratchEnd, MASK_COVER, ply)
    if hit.Fraction >= 1 then return false, false, false end
    local into = -hit.HitNormal
    into.z = 0
    into:Normalize()
    if into:Dot(forward) <= FACING_DOT then return true, false, false end

    local first = into:Dot(right) < 0 and 1 or -1
    if sideOpen(ply, eye, forward, right, first) then return true, first < 0, first > 0 end
    local second = -first
    if sideOpen(ply, eye, forward, right, second) then return true, second < 0, second > 0 end
    return true, false, false
end

local function releaseLean()
    state.left, state.right = false, false
end

-- the side closed: a lean holds on unless a short path that way is now blocked
local function sideBlocked(ply, eye, forward, right)
    scratchStart:SetUnpacked(
        eye.x + forward.x * RECHECK_AHEAD,
        eye.y + forward.y * RECHECK_AHEAD,
        eye.z + forward.z * RECHECK_AHEAD
    )
    local sd = state.leanLeft and -SIDE_DISTANCE or SIDE_DISTANCE
    scratchEnd:SetUnpacked(
        scratchStart.x + right.x * sd,
        scratchStart.y + right.y * sd,
        scratchStart.z + right.z * sd
    )
    return trace(scratchStart, scratchEnd, MASK_PLAYERSOLID, ply).Fraction < 1
end

local scratchEye, scratchFwd, scratchRight = Vector(), Vector(), Vector()

local function think(ply, weapon)
    releaseLean()
    state.canLeft, state.canRight = false, false
    local enabled = contextual:GetBool() and weapon.GetLeanFraction ~= nil and canLean(ply) and not isProne(ply)
    local aiming = enabled and weapon:HasFlag("Aiming")

    local facing = false
    if enabled then
        local pos = ply:GetPos()
        scratchEye:SetUnpacked(pos.x, pos.y, pos.z + ply:GetCurrentViewOffset().z)
        local angles = ply:EyeAngles()
        local pRad, yRad = math.rad(angles.p), math.rad(angles.y)
        local cp, sp = math.cos(pRad), math.sin(pRad)
        local cy, sy = math.cos(yRad), math.sin(yRad)
        scratchFwd:SetUnpacked(cp * cy, cp * sy, -sp)
        scratchRight:SetUnpacked(sy, -cy, 0)
        facing, state.canLeft, state.canRight = probe(ply, scratchEye, scratchFwd, scratchRight)
    end

    if not aiming then
        state.adsNoLean, state.leaning, state.facedAtAds, state.anchor = false, false, false, nil
        return
    end
    -- a lean starts only while facing the cover the sight came up on
    if facing then
        if not state.adsNoLean then state.facedAtAds = true end
    else
        state.facedAtAds = false
    end

    local origin = ply:GetPos()
    if not state.anchor or origin:DistToSqr(state.anchor) >= ANCHOR_RADIUS_SQR then
        if state.adsNoLean and not state.facedAtAds then
            state.anchor = nil
            return
        end
        -- only one side is ever open; a lean already under way doesn't switch sides
        if state.canLeft and (not state.leaning or state.leanLeft) then
            state.left, state.leanLeft = true, true
        elseif state.canRight and (not state.leaning or not state.leanLeft) then
            state.right, state.leanLeft = true, false
        end
        if state.left or state.right then
            state.adsNoLean, state.leaning = false, true
            state.anchor = state.anchor or origin
        else
            state.adsNoLean = true
        end
        return
    end

    if (not state.canLeft and state.leanLeft) or (not state.canRight and not state.leanLeft) then
        if sideBlocked(ply, scratchEye, scratchFwd, scratchRight) then
            state.adsNoLean, state.leaning, state.facedAtAds = true, false, false
            return
        end
    end
    state.left, state.right = state.leanLeft, not state.leanLeft
end

-- CreateMove runs for every mouse sample as well as every command, so the decision is made once a frame
hook.Add("CreateMove", "MWC_ContextualLean", function(cmd)
    local ply = LocalPlayer()
    if state.frame ~= FrameNumber() then
        state.frame = FrameNumber()
        local weapon = ply:GetActiveWeapon()
        if IsValid(weapon) then
            think(ply, weapon)
        else
            releaseLean()
            state.canLeft, state.canRight, state.leaning, state.anchor = false, false, false, nil
        end
    end
    -- only this module leans
    cmd:RemoveKey(LEFT_KEY)
    cmd:RemoveKey(RIGHT_KEY)
    if state.left then cmd:AddKey(LEFT_KEY) end
    if state.right then cmd:AddKey(RIGHT_KEY) end
end)

-- The sides the arrows show, at the hip (reticle_lean_hint, iw6mp64 0x14025A9C0)
function Hint(weapon)
    if state.frame < FrameNumber() - 1 or weapon:HasFlag("Aiming") then return false, false end
    return state.canLeft, state.canRight
end
