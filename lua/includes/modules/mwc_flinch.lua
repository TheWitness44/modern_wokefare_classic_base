-- IW's flinch: getting hurt knocks the aim off for half a second, the same in MW2 and Ghosts.
-- - The server sums each frame's damage (P_DamageFeedback, iw4mp 0x51B4E0, iw6mp64 0x140385CF0). Its percent of max
--   health (at most 127) sets a kick of 0.2 degrees a percent, kept between 5 and 90 (bg_viewKickScale, bg_viewKickMin,
--   bg_viewKickMax; Ghosts hard-codes them and multiplies by a per-player scale, which its Focus perk sets to 0.5 with
--   a sniper rifle and 0.25 otherwise). The percent also goes into the hip spread state (mwc_spread.DamageAdd).
-- - Damage from the world kicks the view straight up. Otherwise the pitch is the kick times how far the damage travels
--   along the view (a hit from the front pitches it up, one from behind down), and the roll the kick times how far it
--   travels to the right (the view rolls away from the shooter).
-- - Every frame (iw4mp 0x47C4E0, iw6mp64 0x140248AE0) the offset eases in over 100 ms, x(2 - x), and back out over
--   400 ms, (1 - x)^2. Aiming scales it by 1 - adsFrac / 2, and a scope (an overlay sight; here a 3x+ optic) by
--   1 + adsFrac / 2 on top: half the kick aimed, three quarters through a scope. A new hit starts it over from nothing.
-- - The server adds it to the angles it fires along (0x550440), so the bullets follow it. Here the client turns its
--   view by the offset in CreateMove, as the recoil's view kick does (mwc_recoil), and the server gets it with the
--   aim; the roll is only drawn (mg_base's CalcView).
-- Players flinch while holding a gun from this base. mgbase_sv_flinch scales the kick, as Ghosts' per-player scale
-- does; 0 turns it off.
AddCSLuaFile()
require("mwc_spread")
require("mwc_scopes")
module("mwc_flinch", package.seeall)

local MESSAGE = "mwc_flinch"
local MAX_PERCENT = 127
local PERCENT_BITS = 7

local flinchScale = CreateConVar("mgbase_sv_flinch", "1", {FCVAR_ARCHIVE, FCVAR_REPLICATED},
    "Flinch multiplier: how far getting hurt knocks the aim (IW's damage view kick); 0 turns it off", 0, 10)

local function isClassicWeapon(weapon)
    return IsValid(weapon) and weapon.GetAimDelta ~= nil
end

if SERVER then
    util.AddNetworkString(MESSAGE)

    -- this frame's damage per player, and the last hit's direction (none for the world's)
    local pending = {}

    -- the way the damage travels: along the bullet, away from the blast; nil for a fall or the world
    local function damageDirection(ply, dmg)
        if dmg:IsFallDamage() then return end
        local force = dmg:GetDamageForce()
        if force:LengthSqr() > 0 then return force:GetNormalized() end

        local source = dmg:GetInflictor()
        if not IsValid(source) or source:IsWorld() then source = dmg:GetAttacker() end
        if not IsValid(source) or source:IsWorld() then return end
        local direction = ply:WorldSpaceCenter() - source:WorldSpaceCenter()
        if direction:LengthSqr() == 0 then return end
        direction:Normalize()
        return direction
    end

    hook.Add("PostEntityTakeDamage", "MWC_Flinch", function(ent, dmg, took)
        if not took or not ent:IsPlayer() then return end
        local damage = dmg:GetDamage()
        if damage <= 0 then return end

        local hit = pending[ent]
        if not hit then
            hit = {damage = 0}
            pending[ent] = hit
        end
        hit.damage = hit.damage + damage
        hit.direction = damageDirection(ent, dmg)
    end)

    local function feedback(ply, hit)
        local weapon, maxHealth = ply:GetActiveWeapon(), ply:GetMaxHealth()
        if not ply:Alive() or not isClassicWeapon(weapon) or maxHealth <= 0 then return end
        local percent = math.min(math.floor(100 * hit.damage / maxHealth), MAX_PERCENT)
        mwc_spread.DamageAdd(weapon, percent)
        if ply:IsBot() then return end

        net.Start(MESSAGE)
        net.WriteUInt(percent, PERCENT_BITS)
        net.WriteBool(hit.direction ~= nil)
        if hit.direction then net.WriteNormal(hit.direction) end
        net.Send(ply)
    end

    -- once the frame's hits are in, as IW gives its feedback at the end of the player's frame
    hook.Add("Tick", "MWC_Flinch", function()
        if next(pending) == nil then return end
        for ply, hit in pairs(pending) do
            if IsValid(ply) then feedback(ply, hit) end
        end
        table.Empty(pending)
    end)
    return
end

local KICK_SCALE, KICK_MIN, KICK_MAX = 0.2, 5, 90
local DEFLECT_TIME, RETURN_TIME = 0.1, 0.4
local ADS_SCALE = 0.5

-- the latest hit's kick (pitch down, roll right), this frame's offset, and how much of it the aim has taken
local flinch = {start = -math.huge, pitch = 0, roll = 0, offsetPitch = 0, offsetRoll = 0, applied = 0, frame = -1,
    moveFrame = -1}

net.Receive(MESSAGE, function()
    local percent = net.ReadUInt(PERCENT_BITS)
    local direction = net.ReadBool() and net.ReadNormal()
    local kick = math.Clamp(percent * KICK_SCALE, KICK_MIN, KICK_MAX) * flinchScale:GetFloat()
    if direction then
        local eyes = LocalPlayer():EyeAngles()
        flinch.pitch = kick * direction:Dot(eyes:Forward())
        flinch.roll = kick * direction:Dot(eyes:Right())
    else
        flinch.pitch, flinch.roll = -kick, 0
    end
    flinch.start = UnPredictedCurTime()
end)

-- x(2 - |x|), IW's ease (iw4mp 0x5C2950)
local function ease(x)
    return x * (2 - math.abs(x))
end

-- the share of the kick in the view, t seconds after the hit
local function ramp(t)
    if t < DEFLECT_TIME then return ease(t / DEFLECT_TIME) end
    local back = (t - DEFLECT_TIME) / RETURN_TIME
    if back >= 1 then return 0 end
    return 1 - ease(back)
end

-- aiming halves the kick, but a scope takes only a quarter off
local function aimScale(weapon)
    if not isClassicWeapon(weapon) then return 1 end
    local aim = weapon:GetAimDelta()
    local scale = 1 - aim * ADS_SCALE
    if aim > 0 and mwc_scopes.IsEnabled(weapon:GetSight()) then scale = scale * (1 + aim * ADS_SCALE) end
    if weapon.FlinchMultiplier then scale = scale * weapon.FlinchMultiplier end
    return scale
end

local function update()
    if flinch.frame == FrameNumber() then return end
    flinch.frame = FrameNumber()

    local ply = LocalPlayer()
    if not IsValid(ply) or not ply:Alive() then
        flinch.start, flinch.offsetPitch, flinch.offsetRoll, flinch.applied = -math.huge, 0, 0, 0
        return
    end
    local share = ramp(UnPredictedCurTime() - flinch.start) * aimScale(ply:GetActiveWeapon())
    flinch.offsetPitch, flinch.offsetRoll = flinch.pitch * share, flinch.roll * share
end

-- this frame's roll, which the view only draws
function ViewRoll()
    update()
    return flinch.offsetRoll
end

-- CreateMove runs for every mouse sample as well as every command, so the aim turns once a frame, by however much the
-- offset moved
hook.Add("CreateMove", "MWC_Flinch", function(cmd)
    if flinch.moveFrame == FrameNumber() then return end
    flinch.moveFrame = FrameNumber()
    update()

    local turn = flinch.offsetPitch - flinch.applied
    if turn == 0 then return end
    local aim = cmd:GetViewAngles()
    local pitch = math.Clamp(aim.p + turn, -89, 89)
    -- only what the clamp let through counts, so the way back gives back no more than the kick took
    flinch.applied = flinch.applied + pitch - aim.p
    aim.p = pitch
    cmd:SetViewAngles(aim)
end)
