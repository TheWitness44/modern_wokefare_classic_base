-- IW's stance and move weapon position: one routine in MW2 (iw4mp 0x47B760), MW3 (iw5mp 0x140054A80), Ghosts
-- (iw6mp64 0x140249090) and IW7 (iw7_ship 0x140755980), with each gun's fields from its own game's WeaponDef in
-- SWEP.IWMotion (CoDTools/iw_weapon_motion/extract_motion.py; the RE in CoDTools/RE/iw4_pmove_re.md).
-- Crouched or prone the gun takes DuckedOfs / ProneOfs. Moving faster than the stance's MoveMinSpeed it takes the
-- stance's Move and Rot, the rotation scaled out by ADS, plus StrafeMove / StrafeRot for the sideways speed; not on a
-- ladder or while reloading. It eases toward that at PosMoveRate / PosRotRate per second (the prone rates prone), and
-- the result fades out by half ADS. With MW2's and MW3's prone rates (25, 30) a crawling gun swings off screen;
-- Ghosts and IW7 set them to 0, so their guns hold still prone. Stance, ladder and the move speed come from IW4 Player
-- Mechanics when it runs the player.
-- World at War has no sprint animations: its sprint pose is code too (SWEP.T4Sprint; t4sp 0x465FF0 and 0x4664E0), run on
-- the same offset right after the move step. While the sprint raises, holds and drops, every frame pulls the offset
-- toward the gun's sprintOfs and sprintRot, so a full sprint replaces StandMove and StandRot rather than adding to them.
AddCSLuaFile()
module("mwc_iwmotion", package.seeall)
if SERVER then return end

-- the pack's viewmodels are IW's at this scale
local SCALE = 0.375
-- the WaW exports are in centimetres and its WeaponDef offsets in inches, so its guns take them 2.54 times larger
local T4_SCALE = SCALE * 2.54
-- a ladder climb drives the gun from half a second after a jump (BG_GetBobSpeed)
local LADDER_DELAY = 500
local STAND, CROUCH, PRONE = 0, 1, 2

local target, targetAng = Vector(), Vector()
local composeOfs, composeAng = Vector(), Angle()

local function stanceOf(p)
    if IW4 ~= nil and IW4.ShouldSimulate ~= nil and IW4.ShouldSimulate(p) then
        local flags = IW4.GetFlags(p)
        local ladder = bit.band(flags, IW4.PMF.LADDER) ~= 0
        if bit.band(flags, IW4.PMF.PRONE) ~= 0 then return PRONE, ladder end
        if bit.band(flags, IW4.PMF.DUCKED) ~= 0 then return CROUCH, ladder end
        return STAND, ladder
    end
    return p:Crouching() and CROUCH or STAND, p:GetMoveType() == MOVETYPE_LADDER
end

local function bobSpeed(p, vel, ladder)
    if not ladder then return math.sqrt(vel.x * vel.x + vel.y * vel.y) end
    if IW4 ~= nil and IW4.STATE_INT ~= nil and CurTime() * 1000 - p:GetDTInt(IW4.STATE_INT.jumpTime) < LADDER_DELAY then
        return 0
    end
    return vel.z
end

local function addScaled(v, values, scale)
    v.x = v.x + values[1] * scale
    v.y = v.y + values[2] * scale
    v.z = v.z + values[3] * scale
end

local function stanceFields(motion, stance)
    if stance == PRONE then
        return motion.ProneMoveMinSpeed, motion.ProneMove, motion.ProneRot
    elseif stance == CROUCH then
        return motion.DuckedMoveMinSpeed, motion.DuckedMove, motion.DuckedRot
    end
    return motion.StandMoveMinSpeed, motion.StandMove, motion.StandRot
end

-- either hand reloading, an akimbo gun's left one too (SWEP:GetLeftHandTask): MW2 checks both (0x47B490)
local function reloading(w)
    return w:HasFlag("Reloading") or w.GetLeftHandTask ~= nil and w:GetLeftHandTask() == "Reload"
end

local function targets(p, w, motion, stance, ladder, vel, eyeYaw, ads)
    target:SetUnpacked(0, 0, 0)
    targetAng:SetUnpacked(0, 0, 0)

    if stance ~= STAND then
        addScaled(target, stance == PRONE and motion.ProneOfs or motion.DuckedOfs, 1)
        if w.CanAim == nil or w:CanAim() then
            targetAng.x = targetAng.x + motion.AdsAimPitch * ads
        end
    end

    local minSpeed, move, rot = stanceFields(motion, stance)
    local bob = bobSpeed(p, vel, ladder)
    if bob <= minSpeed or ladder or reloading(w) then return end
    local walkSpeed = p:GetWalkSpeed()
    local iw4 = rawget(_G, "IW4")
    local speed = (iw4 ~= nil and iw4.ShouldSimulate ~= nil and iw4.ShouldSimulate(p))
        and p:GetNW2Float("IW4Speed", walkSpeed) or walkSpeed
    if speed <= minSpeed then return end

    local f = math.min((bob - minSpeed) / (speed - minSpeed), 1)
    local unaimed = 1 - ads
    addScaled(target, move, f)
    addScaled(targetAng, rot, f * unaimed)

    local yawRad = math.rad(eyeYaw or p:EyeAngles().y)
    -- Source Right = (sin(yaw), -cos(yaw), 0)
    local rx, ry = math.sin(yawRad), -math.cos(yawRad)
    local sideways = (vel.y * ry + rx * vel.x) * f / bob
    addScaled(target, motion.StrafeMove, sideways)
    addScaled(targetAng, motion.StrafeRot, sideways * unaimed)
end

-- how far into the sprint pose the gun is (0-1), linear over the gun's own sprintInTime and sprintOutTime
local function sprintBlend(vm, w, sprint, dt)
    local blend = vm.m_T4SprintBlend or 0
    if w:HasFlag("Sprinting") then
        blend = math.min(blend + dt / sprint.InTime, 1)
    else
        blend = math.max(blend - dt / sprint.OutTime, 0)
    end
    vm.m_T4SprintBlend = blend
    return blend
end

local function pullToward(v, values, blend)
    v:SetUnpacked((values[1] * blend - v.x) * blend + v.x, (values[2] * blend - v.y) * blend + v.y,
        (values[3] * blend - v.z) * blend + v.z)
end

-- Places a WaW gun from the movement pass's sums the way the game does (t4sp 0x466EE0, 0x4672F0): the bob turns the
-- offset, and the angles are one summed euler in view space. The sequential turns of rotatePYR only match that for small
-- angles, and a sprint is 55 degrees of yaw on 20 of pitch.
function ComposeT4(vm, pos, ang, ofs, ofsAng)
    composeOfs:SetUnpacked(ofs.y, -ofs.x, ofs.z)
    if vm.m_T4SprintBob ~= nil then composeOfs:Rotate(vm.m_T4SprintBob) end
    composeAng:SetUnpacked(-ofsAng.p, ofsAng.y, ofsAng.r)
    local worldPos, worldAng = LocalToWorld(composeOfs, composeAng, pos, ang)
    pos:Set(worldPos)
    ang:Set(worldAng)
end

-- Adds the gun's offset to mg_viewmodel's movement pass: pos is (right, forward, up), ang (pitch up, yaw, roll).
function Apply(vm, w, pos, ang, pOverride, velOverride, eyeYawOverride, rftOverride)
    local motion = IsValid(w) and w.IWMotion
    if not motion then return end
    local p = pOverride or vm:GetPlayerOwner()
    if not IsValid(p) then return end

    vm.m_IWMotionPos = vm.m_IWMotionPos or Vector()
    vm.m_IWMotionAng = vm.m_IWMotionAng or Vector()
    local cur, curAng = vm.m_IWMotionPos, vm.m_IWMotionAng

    local ads = w:GetAimDelta()
    local stance, ladder = stanceOf(p)
    local vel = velOverride or p:GetVelocity()
    targets(p, w, motion, stance, ladder, vel, eyeYawOverride, ads)

    local dt = math.max(rftOverride or RealFrameTime(), 0)
    local sprint = w.T4Sprint
    local blend = sprint ~= nil and dt > 0 and sprintBlend(vm, w, sprint, dt) or 0

    if blend == 0 and target.x == 0 and target.y == 0 and target.z == 0
        and targetAng.x == 0 and targetAng.y == 0 and targetAng.z == 0
        and math.abs(cur.x) < 1e-5 and math.abs(cur.y) < 1e-5 and math.abs(cur.z) < 1e-5
        and math.abs(curAng.x) < 1e-5 and math.abs(curAng.y) < 1e-5 and math.abs(curAng.z) < 1e-5 then
        return
    end

    local posRate = math.min(dt * (stance == PRONE and motion.PosProneMoveRate or motion.PosMoveRate), 1)
    local rotRate = math.min(dt * (stance == PRONE and motion.PosProneRotRate or motion.PosRotRate), 1)
    cur:SetUnpacked((target.x - cur.x) * posRate + cur.x, (target.y - cur.y) * posRate + cur.y,
        (target.z - cur.z) * posRate + cur.z)
    curAng:SetUnpacked((targetAng.x - curAng.x) * rotRate + curAng.x, (targetAng.y - curAng.y) * rotRate + curAng.y,
        (targetAng.z - curAng.z) * rotRate + curAng.z)
    if blend > 0 then
        pullToward(cur, sprint.Ofs, blend)
        pullToward(curAng, sprint.Rot, blend)
    end

    local fade = 1 - (ads + ads)
    if fade <= 0 then return end
    -- IW's offset is (forward, left, up) and (pitch down, yaw left, roll clockwise)
    local scale = fade * (sprint ~= nil and T4_SCALE or SCALE)
    pos.x = pos.x - cur.y * scale
    pos.y = pos.y + cur.x * scale
    pos.z = pos.z + cur.z * scale
    ang.p = ang.p - curAng.x * fade
    ang.y = ang.y + curAng.y * fade
    ang.r = ang.r + curAng.z * fade
end
