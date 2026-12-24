-- Infinite Warfare's gun reflections, for every gun in the pack (USER 2026-10-17). The rules are iw7_ship's (read
-- from the unpacked executable, notes and data in CoDTools/mwc_iw7_reflections_20261017):
-- * Six probes ring the listener, one traced per frame in turn (0x140CBA0A0): level, out to 5000 units, at the view's
--   yaw plus 315, 45, 270, 90, 225 and 135 degrees. Each keeps where it hit and how far it got.
-- * Only your own shots reflect (0x140CBA7D0, called when the shot's fire sound plays). Each probe takes the weapon
--   reflection preset of the space it reached. Nearer than the preset's Close_Med_Threshold it plays a close take
--   after distance / Speed_Of_Sound_Close; nearer than Med_Far_Threshold a medium one after
--   distance / Speed_Of_Sound_Med, pitched on the preset's curve between the two thresholds (0x140CBA600). The rest
--   are far: each, in probe order, a level lower (far_lvl4 .. far_lvl0) after Far_Initial_Delay_Time + k *
--   Far_Delay_Time, on the last probe's preset (0x140CBAB90).
-- * A take is the weapon class's alias for that tier and space (wex_<class>_<tier>_<space>_plr_default, 0x140CBA4A0),
--   played where its probe hit, at the alias's volume and pitch, down its falloff curve.
-- * Takes due 300 ms or later wait in a queue (0x140CBACD0), and the next shot drops the ones still waiting and stops
--   the ones playing (0x140CBA7D0). Sooner ones start at once on their delay and play out.
-- * The takes' channels hold few voices (SndGlobals' entchannel table): the close takes' spear_refl_close_unres_3d_lim
--   3, the medium and far takes' spear_refl_unres_3d_lim 4. A take past that replaces the oldest.
-- The class is the weapon's IW7 one (SWEP.IW7ReflectionClass), else its category's (IW7's own guns of that kind), with
-- "sup" added while it's suppressed. IW7 reads the preset from the map's sound zones, which GMod maps don't have, so
-- here the space at each probe is ESTIMATED: open sky above it is outside (an alley when both sides are close),
-- otherwise a room sized by how far the probes reach. An alias's take is picked at random (IW7's pick rule wasn't
-- read), and a shot reflects at most every 50 ms.
AddCSLuaFile()
AddCSLuaFile("mwc_iw7/reflection_data.lua")
module("mwc_iw7_reflections", package.seeall)

local NET_SHOT = "MWC_IW7_Reflections"

if SERVER then
    util.AddNetworkString(NET_SHOT)
end

local onShot

-- A weapon's shot (SWEP shot code, both realms; secondary: an underbarrel's). The shooting client plays its own; in
-- singleplayer the client runs no shot code, so the server tells the owner.
function WeaponShot(weapon, secondary)
    if SERVER then
        if not game.SinglePlayer() then return end
        local owner = weapon:GetOwner()
        if not IsValid(owner) or not owner:IsPlayer() then return end
        net.Start(NET_SHOT, true)
        net.WriteEntity(weapon)
        net.WriteBool(secondary == true)
        net.Send(owner)
        return
    end
    if game.SinglePlayer() or not IsFirstTimePredicted() then return end
    if weapon:GetOwner() ~= LocalPlayer() then return end
    onShot(weapon, secondary == true)
end

if SERVER then return end

local DATA = include("mwc_iw7/reflection_data.lua")
local PRESETS, CURVES, FILES, CLASSES = DATA.Presets, DATA.Curves, DATA.Files, DATA.Classes

local cvEnable = CreateClientConVar("mwc_reflections", "1", true, false, "Infinite Warfare's gun reflections")
local cvVolume = CreateClientConVar("mwc_reflections_volume", "1", true, false,
    "Infinite Warfare's gun reflections: volume scale", 0, 4)

local PROBE_YAWS = {315, 45, 270, 90, 225, 135}
local PROBE_RANGE = 5000
local PROBE_RIGHT, PROBE_LEFT = 3, 4
-- IW7 queues a take due this late; sooner ones start at once with their delay
local QUEUE_MS = 300
local TIER_CLOSE, TIER_MED, TIER_FAR = 1, 2, 3
local TIER_LAST = 7
local FILE, VOL_MIN, VOL_MAX, PITCH_MIN, PITCH_MAX, START_DELAY = 1, 2, 3, 4, 5, 7
-- the pack's IW7 shots are IW7's alias volumes times this one gain (the EMC's fire mix, CoDTools/mwc_iw7_emc_20261010
-- build_sounds.py); IW7 puts its reflections and the player's shots on equal volume mods (wpn_reflections* and wpn_plr,
-- 0.5 each), so the takes play at their alias volume times the same gain
local GAIN = 0.72
-- loud enough that Source's own distance fade stays out of the way inside the probes' 5000 units: the alias's curve
-- sets the volume
local SOUND_LEVEL = 140
local MAX_PITCH_PERCENT = 255

-- the estimate of the space (not IW7's: its maps have authored sound zones)
local SKY_RANGE = 8192
-- how far short of a probe's hit the space above is checked, and how far out for a probe that hit nothing near
local SKY_PULL, SKY_SAMPLE_MAX = 16, 512
-- outside with both sides nearer than this is an alley; narrower than ALLEY_NARROW (both sides together) a small one
local ALLEY_SIDE, ALLEY_NARROW = 512, 384
-- a room by the probes' mean reach
local ROOM_SMALL, ROOM_MEDIUM = 256, 640

-- the weapon categories' IW7 classes, from IW7's own guns of each kind (their WeaponSFXPackage
-- szWeapSndReflectionClass): its machine pistol and magnum are "pistol", its DMR "sniper", its launchers "sniper"
local CATEGORY_CLASS = {
    ["Assault Rifles"] = "ar", ["Carbines"] = "ar", ["Battle Rifles"] = "ar", ["Submachine Guns"] = "smg", ["Machine Pistols"] = "pistol",
    ["Pistols"] = "pistol", ["Light Machine Guns"] = "lmg", ["Specials"] = "lmg", ["Shotguns"] = "shotgun",
    ["Sniper Rifles"] = "sniper", ["Marksman Rifles"] = "sniper", ["Launchers"] = "sniper"
}
-- an underbarrel launcher fires like IW7's launchers, an underbarrel shotgun like its shotguns
local UNDERBARREL_LAUNCHER, UNDERBARREL_SHOTGUN = "sniper", "shotgun"
local SUPPRESSORS = {att_suppressor = true, att_iw7_emc_suppressor = true}
local MAX_BASE_DEPTH = 8

-- not IW7's: a cap on how often a shot reflects (its guns stay under it; the BO2 minigun would start some 200 takes a
-- second)
local MIN_SHOT_INTERVAL = 0.05

local listener, listenerYaw = Vector(), 0
local nextShot = 0
local precached = {}
local durations = {}
local warmState = {queue = {}, queued = {}, classes = {}, nextAt = 0, interval = 0.1, lastWeapon = nil}
local probes = {}
for i = 1, #PROBE_YAWS do probes[i] = {pos = Vector(), dist = PROBE_RANGE, outside = true} end
local nextProbe = 1
local queue = {}
-- IW7's voices for the takes (entchannel maxVoices; limitBehavior 2, replace the oldest), each on its own channel of
-- the world's, so a take replacing one takes over its channel and a shot can stop a queued one there. Played with
-- sound.Play and never limited, a full-auto burst stacked some hundred, past Source's 64 static channels: they drowned
-- the shot, and every other static sound (Foley, impacts, the hit marker) failed to start (USER 2026-10-20).
local CLOSE_VOICES, OTHER_VOICES = 3, 4
local WORLD = 0
local CHANNEL_BASE = CHAN_USER_BASE + 64
local voices = {}

local skyStart, skyEnd = Vector(), Vector()
local skyResult = {}
local skyTrace = {start = skyStart, endpos = skyEnd, mask = MASK_SOLID_BRUSHONLY, output = skyResult}
local probeEnd = Vector()
local probeResult = {}
local probeTrace = {start = listener, endpos = probeEnd, mask = MASK_SOLID_BRUSHONLY, output = probeResult}

hook.Add("RenderScene", "MWC_IW7_Reflections_Listener", function(origin, angles)
    listener:Set(origin)
    listenerYaw = angles.y
end)

local function skyAbove(x, y, z)
    skyStart:SetUnpacked(x, y, z)
    skyEnd:SetUnpacked(x, y, z + SKY_RANGE)
    local tr = util.TraceLine(skyTrace)
    return tr.HitSky or not tr.Hit
end

-- 0x140CBA0A0: the next probe, level from the listener at its yaw off the view's
local function traceProbe(index)
    local probe = probes[index]
    local yaw = math.rad(listenerYaw + PROBE_YAWS[index])
    local dx, dy = math.cos(yaw), math.sin(yaw)
    local lx, ly, lz = listener:Unpack()
    probeEnd:SetUnpacked(lx + dx * PROBE_RANGE, ly + dy * PROBE_RANGE, lz)
    probeTrace.filter = LocalPlayer()
    local tr = util.TraceLine(probeTrace)
    local dist = tr.Hit and tr.Fraction * PROBE_RANGE or PROBE_RANGE
    probe.pos:Set(tr.HitPos)
    probe.dist = dist
    local pull = math.max(0, math.min(dist - SKY_PULL, SKY_SAMPLE_MAX))
    probe.outside = skyAbove(lx + dx * pull, ly + dy * pull, lz)
end

-- the estimated preset of the space a probe reached
local function presetFor(probe)
    if probe.outside then
        local right, left = probes[PROBE_RIGHT].dist, probes[PROBE_LEFT].dist
        if right < ALLEY_SIDE and left < ALLEY_SIDE then
            return PRESETS[right + left < ALLEY_NARROW and "exterior_alley_sm" or "exterior_alley_lg"]
        end
        return PRESETS.exterior
    end
    local reach = 0
    for i = 1, #probes do reach = reach + probes[i].dist end
    reach = reach / #probes
    if reach < ROOM_SMALL then return PRESETS.interior_sm end
    if reach < ROOM_MEDIUM then return PRESETS.interior_md end
    return PRESETS.interior_lg
end

-- 0x140CBA600: the pitch between the preset's close and far pitch, t the probe's share of the way from a to b
local function reflectionPitch(preset, dist, a, b)
    local t = math.Clamp((dist - a) / (b - a), 0, 1)
    local close, far = preset.PitchClose, preset.PitchFar
    local u = 1 - t
    local curve = preset.PitchCurve
    if curve == 1 then return u * close + t * far end
    -- cubic Beziers from close to far: 2 bends straight to far, 3 holds close, 4 eases, 5 swings
    local p1, p2
    if curve == 2 then
        p1, p2 = far, far
    elseif curve == 3 then
        p1, p2 = close, close
    elseif curve == 4 then
        p1, p2 = close, far
    elseif curve == 5 then
        p1, p2 = far, close
    else
        return 1
    end
    return u * u * u * close + 3 * t * u * u * p1 + 3 * t * t * u * p2 + t * t * t * far
end

-- the alias's falloff curve over the listener's distance past distMin
local function falloff(slot, distance)
    local range = slot.Distance
    local excess = distance - range[1]
    if excess <= 0 then return 1 end
    local fraction = excess / (range[2] - range[1])
    if fraction >= 1 then return 0 end
    local curve = CURVES[slot.Curve]
    for i = 2, #curve do
        local knot = curve[i]
        if knot[1] >= fraction then
            local last = curve[i - 1]
            return last[2] + (knot[2] - last[2]) * (fraction - last[1]) / (knot[1] - last[1])
        end
    end
    return 0
end

-- a free voice of the take's channel, else its oldest
local function voiceFor(tier, now)
    local first, count = 1, CLOSE_VOICES
    if tier ~= TIER_CLOSE then first, count = CLOSE_VOICES + 1, OTHER_VOICES end
    local oldest
    for index = first, first + count - 1 do
        local voice = voices[index]
        if voice == nil or voice.ends <= now then return index end
        if oldest == nil or voice.started < voices[oldest].started then oldest = index end
    end
    return oldest
end

local function soundDuration(path)
    local dur = durations[path]
    if dur == nil then
        dur = SoundDuration(path)
        durations[path] = dur
    end
    return dur
end

local function enqueueSoundScript(name)
    if not isstring(name) or name == "" then return end
    local props = sound.GetProperties(name)
    local snd = props and props.sound or name
    local q, queued = warmState.queue, warmState.queued
    local function addPath(p)
        if not isstring(p) then return end
        local clean = string.gsub(p, "^[%^%#%*%@%<%>%!]+", "")
        if not precached[clean] and not queued[clean] then
            queued[clean] = true
            table.insert(q, 1, clean)
        end
    end
    if istable(snd) then
        for i = 1, #snd do addPath(snd[i]) end
    else
        addPath(snd)
    end
end

local function enqueueWeaponSounds(weapon)
    local primary = weapon.Primary
    if primary then
        enqueueSoundScript(primary.Sound)
        enqueueSoundScript(primary.AdsSound)
        enqueueSoundScript(primary.TrailingSound)
    end
    local secondary = weapon.Secondary
    if secondary then
        enqueueSoundScript(secondary.Sound)
    end
end

local function enqueueClass(cls)
    if not cls or warmState.classes[cls] then return end
    local tiers = CLASSES[cls]
    if tiers == nil then return end
    warmState.classes[cls] = true
    local q, queued = warmState.queue, warmState.queued
    for tier = TIER_CLOSE, TIER_LAST do
        local spaces = tiers[tier]
        if spaces then
            for _, slot in pairs(spaces) do
                for i = 1, #slot do
                    local path = FILES[slot[i][FILE]]
                    if path and not precached[path] and not queued[path] then
                        queued[path] = true
                        q[#q + 1] = path
                    end
                end
            end
        end
    end
end

local function play(take)
    local slot = take.slot
    local entry = slot[math.random(#slot)]
    local distance = listener:Distance(take.pos)
    local volume = Lerp(math.random(), entry[VOL_MIN], entry[VOL_MAX]) * GAIN * falloff(slot, distance)
        * cvVolume:GetFloat()
    if volume <= 0 then return end
    local pitch = Lerp(math.random(), entry[PITCH_MIN], entry[PITCH_MAX]) * take.pitch
    local path = FILES[entry[FILE]]
    if not precached[path] then
        util.PrecacheSound(path)
        precached[path] = true
    end
    local percent = math.Clamp(math.Round(pitch * 100), 1, MAX_PITCH_PERCENT)
    local now = SysTime()
    local index = voiceFor(take.tier, now)
    EmitSound(path, take.pos, WORLD, CHANNEL_BASE + index, math.min(volume, 1), SOUND_LEVEL, 0, percent)
    voices[index] = {path = path, started = now, ends = now + soundDuration(path) * 100 / percent, queued = take.queued}
end

-- 0x140CBA7D0: the last shot's queued takes, playing or still waiting, end
local function stopQueued(now)
    for index, voice in pairs(voices) do
        if voice.queued and voice.ends > now then
            EmitSound(voice.path, vector_origin, WORLD, CHANNEL_BASE + index, 0, SOUND_LEVEL, SND_STOP)
            voices[index] = nil
        end
    end
    for i = #queue, 1, -1 do
        if queue[i].take.queued then
            table.remove(queue, i)
        end
    end
end

-- a take of the class's tier in the preset's space, due after delay ms (plus its entry's own start delay)
local function schedule(tiers, tier, preset, probe, delay, pitch, queued)
    local spaces = tiers[tier]
    local slot = spaces and spaces[preset.Space]
    if slot == nil or #slot == 0 then return end
    local take = {slot = slot, pos = Vector(probe.pos), pitch = pitch, tier = tier, queued = queued}
    local wait = delay + slot[1][START_DELAY]
    if wait <= 0 and not queued then
        play(take)
        return
    end
    queue[#queue + 1] = {take = take, at = SysTime() + wait / 1000}
end

local function suppressed(weapon)
    if not weapon.GetAllAttachmentsInUse then return false end
    local rev = weapon.m_StatRevision or 0
    if weapon.m_IW7ReflSupRev == rev then
        return weapon.m_IW7ReflSup
    end
    local res = false
    local inUse = weapon:GetAllAttachmentsInUse()
    if inUse then
        for _, att in pairs(inUse) do
            local cls = att
            for _ = 1, MAX_BASE_DEPTH do
                if not istable(cls) then break end
                if SUPPRESSORS[cls.ClassName] then
                    res = true
                    break
                end
                cls = cls.Base and MWC_ATTS and MWC_ATTS[cls.Base]
            end
            if res then break end
        end
    end
    weapon.m_IW7ReflSupRev = rev
    weapon.m_IW7ReflSup = res
    return res
end

local function classFor(weapon, secondary)
    if secondary then
        local sec = weapon.Secondary
        return sec.IW7ReflectionClass or (sec.Projectile and UNDERBARREL_LAUNCHER or UNDERBARREL_SHOTGUN)
    end
    local base = weapon.IW7ReflectionClass or CATEGORY_CLASS[weapon.SubCategory]
    if base == nil then return end
    if suppressed(weapon) and CLASSES[base .. "sup"] then return base .. "sup" end
    return base
end

-- 0x140CBA7D0 / 0x140CBAB90
function onShot(weapon, secondary)
    if not cvEnable:GetBool() then return end
    local tiers = CLASSES[classFor(weapon, secondary) or ""]
    if tiers == nil then return end
    local now = SysTime()
    if now < nextShot then return end
    nextShot = now + MIN_SHOT_INTERVAL
    stopQueued(now)
    local last
    local farCount = 0
    for i = 1, #probes do
        local probe = probes[i]
        local preset = presetFor(probe)
        last = preset
        local dist = probe.dist
        if dist < preset.CloseMed then
            -- an immediate close take keeps its pitch; a queued one is pitched over [0, Close_Med]
            local delay = math.floor(dist / preset.SpeedClose * 1000)
            local queued = delay >= QUEUE_MS
            schedule(tiers, TIER_CLOSE, preset, probe, delay,
                queued and reflectionPitch(preset, dist, 0, preset.CloseMed) or 1, queued)
        elseif dist < preset.MedFar then
            local delay = math.floor(dist / preset.SpeedMed * 1000)
            schedule(tiers, TIER_MED, preset, probe, delay,
                reflectionPitch(preset, dist, preset.CloseMed, preset.MedFar), delay >= QUEUE_MS)
        else
            farCount = farCount + 1
        end
    end
    if farCount == 0 then return end
    local tier = TIER_FAR
    for i = 1, #probes do
        local probe = probes[i]
        if last.MedFar < probe.dist then
            local k = tier - TIER_FAR
            schedule(tiers, math.min(tier, TIER_LAST), last, probe, last.FarInitial + last.FarDelay * k, 1, true)
            tier = tier + 1
        end
    end
end

net.Receive(NET_SHOT, function()
    local weapon = net.ReadEntity()
    local secondary = net.ReadBool()
    if IsValid(weapon) then onShot(weapon, secondary) end
end)

-- A probe a frame was two traces and a dozen Vectors at any frame rate; the echoes only need them kept roughly fresh
local PROBE_INTERVAL = 1 / 30
local nextProbeAt = 0

hook.Add("Think", "MWC_IW7_Reflections", function()
    if not cvEnable:GetBool() then return end
    local ply = LocalPlayer()
    if not IsValid(ply) then return end
    local now = SysTime()
    local weapon = ply:GetActiveWeapon()
    if weapon ~= warmState.lastWeapon then
        warmState.lastWeapon = weapon
        if IsValid(weapon) and weapon.Base == "mwc_base" then
            enqueueClass(classFor(weapon, false))
            enqueueWeaponSounds(weapon)
        end
    end
    local wq = warmState.queue
    if #wq > 0 and now >= warmState.nextAt and now >= nextShot + 0.5 then
        warmState.nextAt = now + warmState.interval
        local path = table.remove(wq, 1)
        warmState.queued[path] = nil
        if not precached[path] then
            util.PrecacheSound(path)
            precached[path] = true
        end
        soundDuration(path)
    end
    if now >= nextProbeAt then
        nextProbeAt = now + PROBE_INTERVAL
        traceProbe(nextProbe)
        nextProbe = nextProbe % #probes + 1
    end
    if #queue == 0 then return end
    local i = 1
    while i <= #queue do
        local item = queue[i]
        if item.at <= now then
            play(item.take)
            table.remove(queue, i)
        else
            i = i + 1
        end
    end
end)
