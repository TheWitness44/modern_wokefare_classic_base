AddCSLuaFile()
module("mwc_math", package.seeall)

--globals
--ik zero_vector and zero_angle exist, i'm just making sure i'm managing my own
mwc_math.ZeroVector = Vector(0, 0, 0)
mwc_math.ZeroAngle = Angle(0, 0, 0)

local cachedSquareRoots = {}

function mwc_math.SquareRoot(val)
    val = math.floor(val)
    cachedSquareRoots[val] = cachedSquareRoots[val] || math.sqrt(val)
    return cachedSquareRoots[val]
end

function mwc_math.CosineInterp(rate, current, target)
    rate = (1 - math.cos(rate * math.pi)) * 0.5
    return current * (1 - rate) + target * rate
end

--lerp
local clamp = math.Clamp
local lerp = Lerp
local realFrameTime = RealFrameTime

function mwc_math.SafeLerp(rate, current, target)
    --[[if (math.abs(current - target) < 0.001) then
        return target
    end

    return Lerp(math.Clamp(rate, 0, 1), current, target)]]

    return lerp(clamp(rate, 0, 1), current, target)
end

function mwc_math.SafeLerpVector(rate, current, target)
    current.x = SafeLerp(rate, current.x, target.x)
    current.y = SafeLerp(rate, current.y, target.y)
    current.z = SafeLerp(rate, current.z, target.z)
end

function mwc_math.SafeLerpAngle(rate, current, target)
    current.p = SafeLerp(rate, current.p, target.p)
    current.y = SafeLerp(rate, current.y, target.y)
    current.r = SafeLerp(rate, current.r, target.r)
end

--add and mul
function mwc_math.VectorAddAndMul(current, add, mul)
    current.x = current.x + (add.x * mul)
    current.y = current.y + (add.y * mul)
    current.z = current.z + (add.z * mul)
end

function mwc_math.AngleAddAndMul(current, add, mul)
    current.p = current.p + (add.p * mul)
    current.y = current.y + (add.y * mul)
    current.r = current.r + (add.r * mul)
end

--spring
local math_abs = math.abs
local math_sqrt = math.sqrt

local function springSetTarget(s, target)
    s.target = target
end

local function springGetValue(s)
    return s.lerp
end

local function springDecay(s, springConst, wobbleConst, dtOverride)
    local rft = dtOverride or clamp(realFrameTime(), 0, 0.034)
    local useSc = springConst or s.sc
    local useDamp = s.damp
    if springConst or wobbleConst or not useDamp then
        useDamp = -(wobbleConst or s.wc) * mwc_math.SquareRoot(useSc)
    end
    local diff = s.target - s.lerp
    local vel = s.vel
    if math_abs(diff) < 1e-6 and math_abs(vel) < 1e-6 then
        s.lerp = s.target
        s.vel = 0
        return
    end
    local force = diff * useSc + vel * useDamp
    vel = vel + force * rft
    s.vel = vel
    s.lerp = s.lerp + vel * rft
end

function mwc_math.CreateSpring(springConstant, wobbleConstant)
    local sc = springConstant
    local wc = wobbleConstant
    return {
        target = 0,
        lerp = 0,
        vel = 0,
        sc = sc,
        wc = wc,
        damp = -wc * math_sqrt(sc),
        SetTarget = springSetTarget,
        Decay = springDecay,
        GetValue = springGetValue
    }
end

local function vecSpringDecay(s, springConst, wobbleConst, dtOverride)
    local rft = dtOverride or clamp(realFrameTime(), 0, 0.034)
    local useSc = springConst or s.sc
    local useDamp = s.damp
    if springConst or wobbleConst or not useDamp then
        useDamp = -(wobbleConst or s.wc) * mwc_math.SquareRoot(useSc)
    end
    local t, l, v = s.target, s.lerp, s.vel
    local dx, dy, dz = t.x - l.x, t.y - l.y, t.z - l.z
    local vx, vy, vz = v.x, v.y, v.z
    if math_abs(dx) < 1e-6 and math_abs(dy) < 1e-6 and math_abs(dz) < 1e-6
        and math_abs(vx) < 1e-6 and math_abs(vy) < 1e-6 and math_abs(vz) < 1e-6 then
        l:Set(t)
        v:SetUnpacked(0, 0, 0)
        return
    end
    vx = vx + (dx * useSc + vx * useDamp) * rft
    vy = vy + (dy * useSc + vy * useDamp) * rft
    vz = vz + (dz * useSc + vz * useDamp) * rft
    v:SetUnpacked(vx, vy, vz)
    l:SetUnpacked(l.x + vx * rft, l.y + vy * rft, l.z + vz * rft)
end

function mwc_math.CreateVectorSpring(springConstant, wobbleConstant)
    return {
        target = Vector(),
        lerp = Vector(),
        vel = Vector(),
        sc = springConstant,
        wc = wobbleConstant,
        damp = -wobbleConstant * math_sqrt(springConstant),
        SetTarget = springSetTarget,
        Decay = vecSpringDecay,
        GetValue = springGetValue
    }
end

function mwc_math.CreateAngleSpring(springConstant, wobbleConstant)
    local spring = {
        target = Angle(),
        lerp = Angle(),
        vel = Angle(),
        sc = springConstant,
        wc = wobbleConstant,

        SetTarget = springSetTarget,

        Decay = function(s, springConst, wobbleConst)
            mwc_math.AngleDecay(s.target, s.lerp, s.vel, s.sc or springConst, s.wc or wobbleConst)
        end,

        GetValue = springGetValue
    }

    return spring
end

function mwc_math.DecaySprings(s1, s2, s3, s4, s5, s6)
    local rft = clamp(realFrameTime(), 0, 0.034)
    if s1 then s1:Decay(nil, nil, rft) end
    if s2 then s2:Decay(nil, nil, rft) end
    if s3 then s3:Decay(nil, nil, rft) end
    if s4 then s4:Decay(nil, nil, rft) end
    if s5 then s5:Decay(nil, nil, rft) end
    if s6 then s6:Decay(nil, nil, rft) end
end

local gcVec = Vector()
local gcVecForce = Vector()
function mwc_math.VectorDecay(target, lerp, vel, springConstant, wobbleConstant)
    gcVec.x = (target.x - lerp.x) * springConstant
    gcVec.y = (target.y - lerp.y) * springConstant
    gcVec.z = (target.z - lerp.z) * springConstant

    local sq = SquareRoot(springConstant)

    gcVecForce.x = (-vel.x * wobbleConstant) * sq
    gcVecForce.y = (-vel.y * wobbleConstant) * sq 
    gcVecForce.z = (-vel.z * wobbleConstant) * sq

    gcVec.x = gcVec.x + gcVecForce.x
    gcVec.y = gcVec.y + gcVecForce.y
    gcVec.z = gcVec.z + gcVecForce.z

    local rft = clamp(realFrameTime(), 0, 0.034)
    VectorAddAndMul(vel, gcVec, rft)
    VectorAddAndMul(lerp, vel, rft)
end

local gcAng = Angle()
local gcAngForce = Angle()
function mwc_math.AngleDecay(target, lerp, vel, springConstant, wobbleConstant)
    gcAng.p = (target.p - lerp.p) * springConstant
    gcAng.y = (target.y - lerp.y) * springConstant
    gcAng.r = (target.r - lerp.r) * springConstant

    local sq = SquareRoot(springConstant)

    gcAngForce.p = (-vel.p * wobbleConstant) * sq
    gcAngForce.y = (-vel.y * wobbleConstant) * sq
    gcAngForce.r = (-vel.r * wobbleConstant) * sq

    gcAng.p = gcAng.p + gcAngForce.p
    gcAng.y = gcAng.y + gcAngForce.y
    gcAng.r = gcAng.r + gcAngForce.r

    local rft = clamp(realFrameTime(), 0, 0.034)
    AngleAddAndMul(vel, gcAng, rft)
    AngleAddAndMul(lerp, vel, rft)
end

function mwc_math.NumberDecay(target, lerp, vel, springConstant, wobbleConstant)
    local currentToTarget = (target - lerp) * springConstant
    local dampingForce = (-vel * wobbleConstant) * mwc_math.SquareRoot(springConstant)

    currentToTarget = currentToTarget + dampingForce

    local rft = clamp(realFrameTime(), 0, 0.034)
    vel = vel + (currentToTarget * rft)
    lerp = lerp + (vel * rft)

    return lerp, vel
end

--bool to number
local boolToNumber = {[false] = 0, [true] = 1}
function mwc_math.btn(bool)
    return boolToNumber[bool]
end

local direction = {[false] = -1, [true] = 1}
local minmax = {[false] = math.max, [true] = math.min}
function mwc_math.Approach(current, target, rate)
    local what = current < target
    rate = rate * direction[what]
    return minmax[what](current + rate, -target, target)
end

local angleDifference = math.AngleDifference
function mwc_math.ApproachAngle(current, target, rate)
    local diff = angleDifference(target, current)
    return mwc_math.Approach(current, current + diff, rate)
end

function mwc_math.PackRGB(r, g, b)
    return r * 65536 + g * 256 + b
end

function mwc_math.UnpackRGB(color)
    local r = math.floor(color / 65536) % 256
    local g = math.floor(color / 256) % 256
    local b = color % 256
    
    return r, g, b
end