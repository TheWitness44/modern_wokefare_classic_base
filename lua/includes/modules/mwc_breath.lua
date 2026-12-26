-- IW's hold breath and aimed idle sway, as MW2 and Ghosts run them; MW3 and IW7 store the same fields and are taken to
-- run Ghosts' rules.
-- Hold breath (PM_UpdateHoldBreath: iw4mp 0x474180 with its dvar defaults, iw6mp64 0x140230240 with them hard-coded):
-- - At full ADS, with the hold key down and a gun that allows it (Zoom.CanHoldBreath: MW2's overlay scopes, the
--   canHoldBreath of Ghosts' guns and sights), a hold starts, but only once the breath timer is back at 0. Holding runs
--   the timer up; letting go or firing (iw4mp 0x4740B0, iw6mp64 0x1402337E0) ends the hold, and it runs back down at
--   the same pace.
-- - Past 4.5 s the breath runs out: the hold ends and the timer jumps to 5.5 s, a 1 s gasp on top. Steady Aim Pro
--   holds perk_extraBreath (5 s) longer, so 9.5 s and 10.5 s (mwc_perks).
-- - The breath scale eases (DiffTrack) to 0 while holding, at rate 1, and otherwise to 1 + 3.5 x timer / 5.5 at rate 6:
--   4.5 right after running out, back to 1 as the timer drains. The ADS fraction scales its distance from 1.
-- Aimed idle sway (iw4mp 0x47C690, 0x47C620, 0x47ADD0; iw6mp64 0x140248C50, 0x14024A650, 0x1402304E0, 0x14024A830):
-- - The idle clock runs while aiming, at the gun's idle speed eased from hip to aimed by the ADS fraction. On a scope it
--   runs at the breath scale, and Ghosts ticks it a second time at the damped scale (above 1, half the excess); other
--   sights run it at the damped scale. So holding breath stops it and a gasp speeds it up.
-- - A scope (an overlay sight; here a 3x+ optic or a weapon's own overlay, as in mwc_scopes) sways the view, pitch
--   sin(t) and yaw sin(0.7t), by the idle amount x the ADS fraction x the breath scale. Other sights sway the gun with
--   the weapon idle, pitch sin(t), yaw sin(0.7t) and roll sin(0.5t), by the aimed amount x the damped scale. Here the
--   aim carries both, so the bullets stay on the sights, and mg_viewmodel's hip idle carries the hip amount.
-- - The amount is 0.01 degrees a unit. MW2 eases it from the hip amount to the aimed one by the ADS fraction. Ghosts
--   holds it at 0 until full ADS, then ramps the aimed amount in over adsIdleLerpTime after adsIdleLerpStartTime.
-- - Crouched or prone it takes the gun's idleCrouchFactor or idleProneFactor, eased at 0.5 a second.
-- The client plays MW2's sniper breath sounds (iw4mp 0x4B40A0): breathing in as a hold starts (not within 1 s of the
-- last breath sound), the heartbeat once that's done, then breathing out, or a gasp if the breath ran out. MW2 also
-- turns the world's sound channels down while holding; GMod has no channel volumes, so that's left out.
--
-- SWEP.IWIdle = {Hip = {Amount, Speed}, Ads = {Amount, Speed}, CrouchFactor, ProneFactor, AdsLerp = {Start, Time},
-- MW2}: the game's WeaponDef values, MW2 = true for MW2's rules (no AdsLerp, one scope tick). Zoom.IdleSway scales the
-- amount: 1 on these guns, which attachments multiply.
AddCSLuaFile()
require("mwc_scopes")
require("mwc_perks")
module("mwc_breath", package.seeall)

local HOLD_TIME, GASP_TIME, GASP_SCALE = 4.5, 1, 4.5
local HOLD_LERP, GASP_LERP = 1, 6
local DIFF_SNAP = 0.001
local STANCE_RATE = 0.5
local AMOUNT_DEGREES = 0.01
-- the common period of sin(t), sin(0.7t) and sin(0.5t): wrapping there keeps float precision
local CLOCK_PERIOD = 20 * math.pi
-- the most a client runs a snapshot's clock on, so a lost update can't leave the sway running
local SNAPSHOT_LEAD = 0.05
-- the longest step the breath scale and the sway take, after a gap
local MAX_STEP = 0.1
-- the snapshot's curve
local CURVE_NONE, CURVE_WEAPON, CURVE_SCOPE = 0, 1, 2

sound.Add({name = "mwc_iw4_breath.in", channel = CHAN_STATIC, level = 0, volume = 0.4228, pitch = {95, 105},
    sound = "mwc/iw4_breath/mrk_breathin_01.wav"})
sound.Add({name = "mwc_iw4_breath.out", channel = CHAN_STATIC, level = 0, volume = 0.2416, pitch = {95, 105},
    sound = "mwc/iw4_breath/mrk_breathout_05.wav"})
sound.Add({name = "mwc_iw4_breath.gasp", channel = CHAN_STATIC, level = 0, volume = 0.302, pitch = {95, 105},
    sound = {"mwc/iw4_breath/mrk_breathout_03.wav", "mwc/iw4_breath/mrk_breathout_04.wav"}})
sound.Add({name = "mwc_iw4_breath.heartbeat", channel = CHAN_STATIC, level = 0, volume = 0.5436, pitch = {95, 105},
    sound = "mwc/iw4_breath/mrk_heartbeat_01.wav"})

-- DiffTrack (iw4mp 0x5B3590): rate x dt of the way, snapping when close or on overshoot
local function diffTrack(target, current, rate, dt)
    local diff = target - current
    if math.abs(diff) <= DIFF_SNAP then return target end
    local step = diff * rate * dt
    if math.abs(step) > math.abs(diff) then return target end
    return current + step
end

-- above 1, half the excess
local function damped(scale)
    return scale <= 1 and scale or 1 + (scale - 1) * 0.5
end

local function isProne(ply)
    return IW4Prone ~= nil and IW4Prone.IsProne ~= nil and IW4Prone.IsProne(ply) or false
end

-- The stance's idle factor, eased from current at IW's 0.5 a second
function EaseStance(current, ply, idle, dt)
    local target = 1
    if isProne(ply) then
        target = idle.ProneFactor
    elseif ply:Crouching() then
        target = idle.CrouchFactor
    end
    return math.Approach(current or target, target, dt * STANCE_RATE)
end

-- For attachments: Ghosts' idleSettingsScale multiplies the aimed amount and speed (iw6mp64 0x14023F050)
function ScaleAds(idle, scale)
    idle.Ads.Amount = idle.Ads.Amount * scale
    idle.Ads.Speed = idle.Ads.Speed * scale
end

-- Whether the gun's sight lets the player hold breath (a hybrid flipped to its other sight doesn't)
function CanHold(weapon)
    return weapon.Zoom.CanHoldBreath == true and weapon:HasFlag("Aiming")
        and weapon:GetAimModeDelta() <= weapon.m_hybridSwitchThreshold
end

local function curvePYR(clock, scoped)
    if scoped then return math.sin(clock), math.sin(clock * 0.7), 0 end
    return math.sin(clock), math.sin(clock * 0.7), math.sin(clock * 0.5)
end

local function curve(clock, scoped)
    return Angle(curvePYR(clock, scoped))
end

if SERVER then
    local function breathState(ply)
        ply.m_IWBreath = ply.m_IWBreath or {timer = 0, holding = false, scale = 1, last = CurTime()}
        return ply.m_IWBreath
    end

    -- The player's breath this tick. The timer drains for the whole time since the last update, a spell with another
    -- weapon out included.
    local function updateBreath(ply, weapon, wantHold)
        local breath = breathState(ply)
        local now = CurTime()
        local elapsed = math.max(now - breath.last, 0)
        breath.last = now
        local dt = math.min(elapsed, MAX_STEP)
        local aim = weapon:GetAimDelta()

        if wantHold and aim >= 1 and CanHold(weapon) then
            if breath.timer == 0 then breath.holding = true end
        else
            breath.holding = false
        end
        breath.timer = breath.holding and breath.timer + dt or math.max(breath.timer - elapsed, 0)
        local holdTime = HOLD_TIME + mwc_perks.ExtraBreath(ply)
        if breath.holding and breath.timer > holdTime then
            breath.timer = holdTime + GASP_TIME
            breath.holding = false
        end

        local target, rate = 0, HOLD_LERP
        if not breath.holding then
            target, rate = 1 + (GASP_SCALE - 1) * breath.timer / (holdTime + GASP_TIME), GASP_LERP
        end
        breath.scale = diffTrack((target - 1) * aim + 1, breath.scale, rate, dt)
        return breath
    end

    -- the aimed amount before the breath and stance: Ghosts' ramps in after full ADS
    local function rampedAmount(weapon, idle, aim)
        if aim < 1 then
            weapon.m_IdleFullAdsTime = nil
            return 0
        end
        local now = CurTime()
        weapon.m_IdleFullAdsTime = weapon.m_IdleFullAdsTime or now
        local lerp = idle.AdsLerp
        if not lerp or lerp.Time <= 0 then return idle.Ads.Amount end
        return idle.Ads.Amount * math.Clamp((now - weapon.m_IdleFullAdsTime - lerp.Start) / lerp.Time, 0, 1)
    end

    local idleStateScratch, idleMetaScratch, idleRatesScratch = Vector(), Vector(), Vector()
    local idleSwayScratch = Angle()

    -- The snapshot clients evaluate the sway from (nil for none): the clock, the amplitude and the clock's rate; the
    -- curve and the server time; and the breath, as timer, holding and scale.
    function Publish(weapon, clock, amplitude, rate, scoped, breath)
        if not clock then
            if weapon.m_LastIdleCurve ~= CURVE_NONE then
                idleMetaScratch:SetUnpacked(CURVE_NONE, CurTime(), 0)
                idleRatesScratch:SetUnpacked(0, 0, 0)
                weapon:SetScopeIdleMeta(idleMetaScratch)
                weapon:SetScopeIdleRates(idleRatesScratch)
                weapon.m_LastIdleCurve = CURVE_NONE
            end
            return
        end
        local curveId = scoped and CURVE_SCOPE or CURVE_WEAPON
        local holdFlag = breath.holding and 1 or 0
        if rate ~= 0 or amplitude ~= 0 or weapon.m_LastIdleAmp ~= 0 or weapon.m_LastIdleRate ~= 0
            or weapon.m_LastIdleCurve ~= curveId then
            idleStateScratch:SetUnpacked(clock, amplitude, rate)
            idleMetaScratch:SetUnpacked(curveId, CurTime(), 0)
            weapon:SetScopeIdleState(idleStateScratch)
            weapon:SetScopeIdleMeta(idleMetaScratch)
            weapon.m_LastIdleAmp = amplitude
            weapon.m_LastIdleRate = rate
            weapon.m_LastIdleCurve = curveId
        end
        if weapon.m_LastBreathTimer ~= breath.timer or weapon.m_LastBreathHold ~= holdFlag
            or weapon.m_LastBreathScale ~= breath.scale then
            idleRatesScratch:SetUnpacked(breath.timer, holdFlag, breath.scale)
            weapon:SetScopeIdleRates(idleRatesScratch)
            weapon.m_LastBreathTimer = breath.timer
            weapon.m_LastBreathHold = holdFlag
            weapon.m_LastBreathScale = breath.scale
        end
    end

    -- One tick of the breath and the aimed sway; returns the sway angle. dt is the weapon's time since its last tick.
    function Update(weapon, ply, wantHold, dt)
        local idle = weapon.IWIdle
        if not idle or not ply:IsPlayer() then
            Publish(weapon)
            idleSwayScratch:SetUnpacked(0, 0, 0)
            return idleSwayScratch
        end
        local breath = updateBreath(ply, weapon, wantHold)
        local scale, aim = breath.scale, weapon:GetAimDelta()
        local scoped = mwc_scopes.IsEnabled(weapon:GetSight()) or mwc_scopes.HasOwnOverlay(weapon)

        local rate = 0
        if aim > 0 then
            local ticks = scoped and (idle.MW2 and scale or scale + damped(scale)) or damped(scale)
            rate = Lerp(aim, idle.Hip.Speed, idle.Ads.Speed) * ticks
            weapon.m_IdleClock = ((weapon.m_IdleClock or 0) + dt * rate) % CLOCK_PERIOD
        end

        local amount
        if idle.MW2 then
            amount = scoped and Lerp(aim, idle.Hip.Amount, idle.Ads.Amount) * aim or idle.Ads.Amount * aim
        else
            amount = rampedAmount(weapon, idle, aim)
        end
        weapon.m_IdleStance = EaseStance(weapon.m_IdleStance, ply, idle, dt)
        local amplitude = amount * (scoped and scale or damped(scale)) * weapon.m_IdleStance * AMOUNT_DEGREES
            * weapon.Zoom.IdleSway

        local clock = weapon.m_IdleClock or 0
        Publish(weapon, clock, amplitude, rate, scoped, breath)
        if amplitude == 0 then
            idleSwayScratch:SetUnpacked(0, 0, 0)
            return idleSwayScratch
        end
        local sp, sy, sr = curvePYR(clock, scoped)
        idleSwayScratch:SetUnpacked(sp * amplitude, sy * amplitude, sr * amplitude)
        return idleSwayScratch
    end

    -- A shot ends the hold; player_breath_fire_delay (0) adds nothing to the timer
    function Fired(weapon)
        local ply = weapon:GetOwner()
        if IsValid(ply) and ply.m_IWBreath then ply.m_IWBreath.holding = false end
    end
    return
end

function Fired() end

-- The sway from the server's last snapshot, or nil without one
function ReadSway(weapon)
    local meta = weapon:GetScopeIdleMeta()
    if meta.x < CURVE_WEAPON - 0.5 then return end
    local state = weapon:GetScopeIdleState()
    if state.y == 0 then return Angle(0, 0, 0) end
    local dt = math.Clamp(CurTime() - meta.y, 0, SNAPSHOT_LEAD)
    local sway = curve(state.x + state.z * dt, meta.x > CURVE_SCOPE - 0.5)
    sway:Mul(state.y)
    return sway
end

function ReadSwayInto(weapon, outAng)
    local meta = weapon:GetScopeIdleMeta()
    if meta.x < CURVE_WEAPON - 0.5 then return false end
    local state = weapon:GetScopeIdleState()
    local amp = state.y
    if amp == 0 then
        outAng:SetUnpacked(0, 0, 0)
        return true
    end
    local dt = math.Clamp(CurTime() - meta.y, 0, SNAPSHOT_LEAD)
    local sp, sy, sr = curvePYR(state.x + state.z * dt, meta.x > CURVE_SCOPE - 0.5)
    outAng:SetUnpacked(sp * amp, sy * amp, sr * amp)
    return true
end

-- The server's breath on the weapon: timer, holding, scale
function ReadBreath(weapon)
    local rates = weapon:GetScopeIdleRates()
    return rates.x, rates.y > 0.5, rates.z
end

-- Whether to show the hold hint: a gun that can hold, with the breath back (iw6mp64 0x140278D70)
function ShowHint(weapon)
    if not CanHold(weapon) then return false end
    local timer, holding = ReadBreath(weapon)
    return timer <= 0 and not holding
end

-- Breath sounds

local SOUND_DELAY = 1
local sounds = {holdTime = -1, delay = 0, inhale = 0, nextBeat = 0}
local soundLengths = {}

local function length(name, file)
    soundLengths[name] = soundLengths[name] or SoundDuration(file)
    return soundLengths[name]
end

hook.Add("Think", "MWC_BreathSounds", function()
    local ply = LocalPlayer()
    if not IsValid(ply) then return end
    local weapon = ply:GetActiveWeapon()
    local tracked = ply:Alive() and IsValid(weapon) and weapon.GetScopeIdleRates ~= nil
    local timer, holding = 0, false
    if tracked then timer, holding = ReadBreath(weapon) end
    local dt, now = FrameTime(), RealTime()
    sounds.delay = sounds.delay - dt

    if not holding then
        if sounds.holdTime >= 0 then
            if timer > HOLD_TIME + mwc_perks.ExtraBreath(ply) then
                ply:EmitSound("mwc_iw4_breath.gasp")
            elseif sounds.delay <= 0 then
                ply:EmitSound("mwc_iw4_breath.out")
                sounds.delay = SOUND_DELAY
            end
        end
        sounds.holdTime = -1
        return
    end

    if sounds.holdTime < 0 then
        sounds.holdTime, sounds.inhale, sounds.nextBeat = 0, 0, now
        -- a breath sound under a second ago: straight to the heartbeat
        if sounds.delay <= 0 then
            ply:EmitSound("mwc_iw4_breath.in")
            sounds.inhale = length("in", "mwc/iw4_breath/mrk_breathin_01.wav")
            sounds.delay = SOUND_DELAY
        end
    elseif sounds.holdTime > sounds.inhale and now >= sounds.nextBeat then
        ply:EmitSound("mwc_iw4_breath.heartbeat")
        sounds.nextBeat = now + length("heartbeat", "mwc/iw4_breath/mrk_heartbeat_01.wav")
    end
    sounds.holdTime = sounds.holdTime + dt
end)
