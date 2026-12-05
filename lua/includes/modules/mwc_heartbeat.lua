-- MW2's heartbeat sensor (iw4mp's motion tracker, client side as in MW2): the dvar defaults (registered at 0x498FD0),
-- the sweep and its pings (0x49A5B0, 0x49A400, 0x49A170) and the display (0x499CD0, 0x499830, 0x499BC0).
-- Every motionTrackerSweepInterval (3 s) the sensor pings (motiontracker_ping) and a ring sweeps out from the player at
-- motionTrackerSweepSpeed (2000 units/s). Whoever is in front of you (the half-plane ahead: motionTrackerSweepAngle 90)
-- gets a blip as the ring passes them, fixed where they were and fading over motionTrackerPingFadeTime (3 s); each
-- sweep's first enemy sounds motiontracker_pong, higher the nearer they are. The display is the sensor's screen
-- (c_iw4_heartbeat's screen_* corners): motiontracker_bg, the expanding sweep, then the blips (added), with the player
-- motionTrackerCenterY (0.37 of its height) below its centre and motionTrackerRange (1600) one screen height away.
-- MW2 counts friendlies too (their own blip, no pong): teammates, and NPCs that like you. Ninja
-- (specialty_heartbreaker) keeps a player off it, friend or foe (0x49A170). Only the server knows an
-- NPC's disposition, so it sends each sensor's holder the NPCs around them that do (D_LI); nextbots count as enemies.
AddCSLuaFile()
require("mwc_utils")
require("mwc_perks")
module("mwc_heartbeat", package.seeall)

local FRIENDLY_MESSAGE = "mwc_heartbeat_friendly"
-- how often the server tells a sensor's holder who likes them, how far it looks (past the display's far corner) and
-- how many it sends at most
local FRIENDLY_REFRESH = 0.5
local FRIENDLY_RANGE = 2000
local MAX_FRIENDLIES = 255

if SERVER then
    util.AddNetworkString(FRIENDLY_MESSAGE)

    local function hasSensor(weapon)
        if not IsValid(weapon) or not weapon.GetAllAttachmentsInUse then return false end
        for _, attachment in pairs(weapon:GetAllAttachmentsInUse()) do
            if attachment.ClassName == "att_iw4_heartbeat" or attachment.ClassName == "att_iw5_heartbeat" then return true end
        end
        return false
    end

    timer.Create("mwc_heartbeat_friendly", FRIENDLY_REFRESH, 0, function()
        for _, ply in player.Iterator() do
            if not hasSensor(ply:GetActiveWeapon()) then continue end
            local friendly = {}
            for _, ent in ipairs(ents.FindInSphere(ply:GetPos(), FRIENDLY_RANGE)) do
                if ent:IsNPC() and ent:Disposition(ply) == D_LI then
                    friendly[#friendly + 1] = ent:EntIndex()
                    if #friendly >= MAX_FRIENDLIES then break end
                end
            end
            net.Start(FRIENDLY_MESSAGE)
            net.WriteUInt(#friendly, 8)
            for _, index in ipairs(friendly) do
                net.WriteUInt(index, MAX_EDICT_BITS)
            end
            net.Send(ply)
        end
    end)
    return
end

-- the NPCs that like the local player, by entity index (the server's latest word)
local friendlyNpcs = {}

net.Receive(FRIENDLY_MESSAGE, function()
    local set = {}
    for _ = 1, net.ReadUInt(8) do
        set[net.ReadUInt(MAX_EDICT_BITS)] = true
    end
    friendlyNpcs = set
end)

local RANGE = 1600
local SWEEP_INTERVAL = 3
local SWEEP_SPEED = 2000
local SWEEP_COS = math.cos(math.rad(90))
local PING_FADE = 3
local PING_SIZE = 0.2
local CENTER_X, CENTER_Y = 0, -0.37
local PITCH_BASE, PITCH_NEARBY = 1, 2
-- the display fades in over 500 ms when the sensor comes up, a blip over its first 100 ms
local DISPLAY_FADE_IN, BLIP_FADE_IN = 0.5, 0.1
-- the previous sweep fades out over the first quarter of the next
local SWEEP_TAIL = 0.25
-- motiontracker_ping / _pong: their volumes and the pong's alias pitch
local PING_SOUND, PING_VOLUME = "mwc/iw4_heartbeat/ping.wav", 0.565
local PONG_SOUND, PONG_VOLUME, PONG_PITCH = "mwc/iw4_heartbeat/pong.wav", 0.188, 0.75
-- the display sits this far off the corner tags' plane, toward the eye: the screen glass is 0.026 in front of it
local SURFACE_LIFT = 0.05
-- who can show up: refreshed this often, not every frame
local CANDIDATE_REFRESH = 0.25

local MAT_BG = Material("mwc/iw4_heartbeat/bg")
local MAT_SWEEP = Material("mwc/iw4_heartbeat/sweep")
local MAT_ENEMY = Material("mwc/iw4_heartbeat/ping_enemy")
local MAT_FRIENDLY = Material("mwc/iw4_heartbeat/ping_friendly")

local candidates, candidatesTime = {}, 0

local function isAlive(ent)
    if ent:IsPlayer() then return ent:Alive() end
    return ent:Health() > 0
end

local function refreshCandidates(owner)
    if CurTime() - candidatesTime < CANDIDATE_REFRESH and CurTime() >= candidatesTime then return end
    candidatesTime = CurTime()
    candidates = {}
    for _, ent in ents.Iterator() do
        if ent ~= owner and (ent:IsPlayer() or ent:IsNPC() or ent:IsNextBot()) then
            candidates[#candidates + 1] = ent
        end
    end
end

local function isFriendly(owner, ent)
    if ent:IsNPC() then return friendlyNpcs[ent:EntIndex()] == true end
    if not ent:IsPlayer() or not GAMEMODE.TeamBased then return false end
    local t = owner:Team()
    return t == ent:Team() and t ~= TEAM_UNASSIGNED and t ~= TEAM_SPECTATOR
end

local function newState()
    return {frac = 0, blips = {}, pong = false, frame = -1, lastDraw = 0, shownAt = 0, aspect = 1}
end

-- the pong's pitch: from PITCH_NEARBY at the player to PITCH_BASE at the display's far corner
local function pongPitch(state, dist)
    local corner = math.sqrt((0.5 + math.abs(CENTER_Y)) ^ 2 + ((0.5 + math.abs(CENTER_X)) * state.aspect) ^ 2)
    local t = math.Clamp(dist / (corner * RANGE), 0, 1)
    return t * PITCH_BASE + (1 - t) * PITCH_NEARBY
end

local function ping(state, owner, ent, offset, dist)
    local enemy = not isFriendly(owner, ent)
    local angle = math.NormalizeAngle(math.deg(math.atan2(offset.y, offset.x)) - owner:EyeAngles().y)
    -- MW2 keeps a target's last two pings
    local slots = state.blips[ent] or {}
    state.blips[ent] = slots
    table.insert(slots, 1, {dist = dist, angle = angle, time = CurTime(), enemy = enemy})
    slots[3] = nil
    if enemy and not state.pong then
        state.pong = true
        sound.Play(PONG_SOUND, owner:EyePos(), 75, 100 * PONG_PITCH * pongPitch(state, dist), PONG_VOLUME)
    end
end

local function update(state, owner)
    local previous = state.frac
    state.frac = state.frac + FrameTime() / SWEEP_INTERVAL
    local wrapped = state.frac >= 1
    if wrapped then
        state.frac = state.frac - math.floor(state.frac)
        state.pong = false
        sound.Play(PING_SOUND, owner:EyePos(), 75, 100, PING_VOLUME)
    end

    -- the ring swept this frame
    local inner = previous * SWEEP_SPEED * SWEEP_INTERVAL
    local outer = state.frac * SWEEP_SPEED * SWEEP_INTERVAL
    local origin = owner:GetPos()
    local forward = Angle(0, owner:EyeAngles().y, 0):Forward()
    refreshCandidates(owner)
    for _, ent in ipairs(candidates) do
        if not IsValid(ent) or ent:IsDormant() or not isAlive(ent)
            or (ent:IsPlayer() and mwc_perks.Has(ent, "specialty_heartbreaker")) then continue end
        local offset = ent:GetPos() - origin
        offset.z = 0
        local dist2 = offset:LengthSqr()
        if dist2 > outer * outer or not wrapped and dist2 <= inner * inner then continue end
        local dist = math.sqrt(dist2)
        if dist > 0 and forward:Dot(offset / dist) < SWEEP_COS then continue end
        ping(state, owner, ent, offset, dist)
    end

    for ent, slots in pairs(state.blips) do
        if not IsValid(ent) or CurTime() - slots[1].time > PING_FADE then state.blips[ent] = nil end
    end
end

-- A quad in display coordinates (x, y in [-0.5, 0.5], y up) clipped to the display, its texture clipped with it
local function drawQuad(frame, x0, y0, x1, y1, alpha)
    local cx0, cy0 = math.max(x0, -0.5), math.max(y0, -0.5)
    local cx1, cy1 = math.min(x1, 0.5), math.min(y1, 0.5)
    if cx0 >= cx1 or cy0 >= cy1 or alpha <= 0 then return end
    local u0, u1 = (cx0 - x0) / (x1 - x0), (cx1 - x0) / (x1 - x0)
    local v0, v1 = (y1 - cy1) / (y1 - y0), (y1 - cy0) / (y1 - y0)
    local a = math.Clamp(alpha, 0, 1) * 255
    mesh.Begin(MATERIAL_QUADS, 1)
    for _, corner in ipairs({{cx0, cy1, u0, v0}, {cx1, cy1, u1, v0}, {cx1, cy0, u1, v1}, {cx0, cy0, u0, v1}}) do
        mesh.Position(frame.origin + frame.right * corner[1] + frame.up * corner[2])
        mesh.TexCoord(0, corner[3], corner[4])
        mesh.Color(255, 255, 255, a)
        mesh.AdvanceVertex()
    end
    mesh.End()
end

-- A screen corner as it is this frame. Not mwc_utils.GetFastAttachment: that caches the corner's offset from the root
-- once, and the screen swings on the sensor's swivel joints.
local function corner(model, name)
    model.m_HeartbeatCorners = model.m_HeartbeatCorners or {}
    local id = model.m_HeartbeatCorners[name]
    if not id then
        id = model:LookupAttachment(name)
        model.m_HeartbeatCorners[name] = id
    end
    return id > 0 and model:GetAttachment(id) or nil
end

-- the display's frame from the screen corners: its centre, and its full width and height as vectors
local function screenFrame(model)
    local tl, bl, br = corner(model, "screen_tl"), corner(model, "screen_bl"), corner(model, "screen_br")
    if not tl or not bl or not br then return end
    local up, right = tl.Pos - bl.Pos, br.Pos - bl.Pos
    local normal = right:Cross(up)
    normal:Normalize()
    local centre = (tl.Pos + br.Pos) * 0.5
    if normal:Dot(EyePos() - centre) < 0 then normal = -normal end
    return {origin = centre + normal * SURFACE_LIFT, right = right, up = up, width = right:Length(),
        height = up:Length()}
end

-- a sweep: a half-disc rising from the player, frac of the way through its interval
local function drawSweep(frame, state, frac, alpha)
    local radius = SWEEP_SPEED * frac * SWEEP_INTERVAL / RANGE
    local halfWidth = radius / state.aspect
    drawQuad(frame, CENTER_X - halfWidth, CENTER_Y, CENTER_X + halfWidth, CENTER_Y + radius, alpha)
end

-- The sensor's display, in the viewmodel pass (att_iw4_heartbeat's Render)
function Draw(attachment, weapon, model, flags)
    if not IsValid(model) or model ~= attachment.m_Model then return end
    if flags and bit.band(flags, STUDIO_SSAODEPTHTEXTURE + STUDIO_SHADOWDEPTHTEXTURE) ~= 0 then return end
    local owner = weapon:GetOwner()
    if owner ~= LocalPlayer() then return end

    local state = weapon.m_Heartbeat or newState()
    weapon.m_Heartbeat = state
    if state.frame ~= FrameNumber() then
        state.frame = FrameNumber()
        if CurTime() - state.lastDraw > DISPLAY_FADE_IN then state.shownAt = CurTime() end
        state.lastDraw = CurTime()
        update(state, owner)
    end

    local frame = screenFrame(model)
    if not frame or frame.height <= 0 then return end
    state.aspect = frame.width / frame.height
    local fade = math.min((CurTime() - state.shownAt) / DISPLAY_FADE_IN, 1)

    render.SetMaterial(MAT_BG)
    drawQuad(frame, -0.5, -0.5, 0.5, 0.5, fade)

    -- the sweep, the last one still fading as the next starts
    render.SetMaterial(MAT_SWEEP)
    if state.frac < SWEEP_TAIL then drawSweep(frame, state, state.frac + 1, (1 - state.frac / SWEEP_TAIL) * fade) end
    drawSweep(frame, state, state.frac, fade)

    local halfX, halfY = PING_SIZE * 0.5 / state.aspect, PING_SIZE * 0.5
    for _, slots in pairs(state.blips) do
        for _, blip in ipairs(slots) do
            local age = CurTime() - blip.time
            if age >= PING_FADE then continue end
            local alpha = (1 - age / PING_FADE) * fade
            if age < BLIP_FADE_IN then alpha = alpha * age / BLIP_FADE_IN end
            local rad = math.rad(blip.angle)
            local x = -math.sin(rad) * blip.dist / RANGE / state.aspect + CENTER_X
            local y = math.cos(rad) * blip.dist / RANGE + CENTER_Y
            render.SetMaterial(blip.enemy and MAT_ENEMY or MAT_FRIENDLY)
            drawQuad(frame, x - halfX, y - halfY, x + halfX, y + halfY, alpha)
        end
    end
end
