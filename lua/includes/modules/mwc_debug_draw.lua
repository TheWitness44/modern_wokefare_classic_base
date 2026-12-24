AddCSLuaFile()
module("mwc_debug_draw", package.seeall)

local NET_RANGE = "mwc_dbg_range"
local NET_PROJ = "mwc_dbg_proj"

local cvRange
local cvProj

local function getRangeCV()
    cvRange = cvRange or GetConVar("mwc_debug_range")
    return cvRange
end

local function getProjCV()
    cvProj = cvProj or GetConVar("mwc_debug_projectiles")
    return cvProj
end

if SERVER then
    util.AddNetworkString(NET_RANGE)
    util.AddNetworkString(NET_PROJ)

    function SendRangeHit(owner, hitPos, dist, dropoffStart, dropoffEnd, rawDamage, finalDamage, hitGroup, modified, hitLiving)
        local cv = getRangeCV()
        if not cv or cv:GetInt() <= 0 then return end
        if not IsValid(owner) or not owner:IsPlayer() then return end

        net.Start(NET_RANGE, true)
        net.WriteVector(hitPos)
        net.WriteFloat(dist)
        net.WriteFloat(dropoffStart)
        net.WriteFloat(dropoffEnd)
        net.WriteFloat(rawDamage)
        net.WriteFloat(finalDamage)
        net.WriteUInt(math.Clamp(hitGroup or 0, 0, 15), 4)
        net.WriteBool(modified == true)
        net.WriteBool(hitLiving == true)
        net.Send(owner)
    end

    function SendProjectileSegment(owner, p1, p2, kind, hull, speed)
        local cv = getProjCV()
        if not cv or cv:GetInt() <= 0 then return end
        if not IsValid(owner) or not owner:IsPlayer() then return end

        net.Start(NET_PROJ, true)
        net.WriteVector(p1)
        net.WriteVector(p2)
        net.WriteUInt(math.Clamp(kind or 0, 0, 3), 2)
        net.WriteFloat(hull or 0)
        net.WriteFloat(speed or 0)
        net.Send(owner)
    end

    return
end

local HITGROUP_NAMES = {
    [HITGROUP_GENERIC] = "generic",
    [HITGROUP_HEAD] = "head",
    [HITGROUP_CHEST] = "chest",
    [HITGROUP_STOMACH] = "stomach",
    [HITGROUP_LEFTARM] = "l_arm",
    [HITGROUP_RIGHTARM] = "r_arm",
    [HITGROUP_LEFTLEG] = "l_leg",
    [HITGROUP_RIGHTLEG] = "r_leg",
    [HITGROUP_GEAR] = "gear"
}

local RANGE_LIFETIME = 5.0
local PROJ_LIFETIME = 3.5
local MAX_SEGMENTS = 256
local HU_PER_METER = 100 / 2.54

local lastRange = nil
local segments = {}
local segHead = 0

local colShadow = Color(0, 0, 0, 210)
local colRangeText = Color(110, 240, 130, 240)
local colDamageText = Color(255, 220, 90, 240)
local colModText = Color(255, 135, 80, 240)
local colDim = Color(205, 205, 205, 220)
local colRangeCross = Color(0, 255, 90, 255)
local colProjFlight = Color(255, 55, 55, 255)
local colProjImpact = Color(255, 230, 60, 255)
local colHitscan = Color(255, 140, 40, 255)
local colPen = Color(60, 210, 255, 255)
local colHull = Color(40, 225, 100, 140)
local tmpColor = Color(255, 255, 255, 255)
local tmpMins = Vector()
local tmpMaxs = Vector()

net.Receive(NET_RANGE, function()
    local hitPos = net.ReadVector()
    local dist = net.ReadFloat()
    local dropoffStart = net.ReadFloat()
    local dropoffEnd = net.ReadFloat()
    local rawDamage = net.ReadFloat()
    local finalDamage = net.ReadFloat()
    local hitGroup = net.ReadUInt(4)
    local modified = net.ReadBool()
    local hitLiving = net.ReadBool()

    lastRange = {
        pos = hitPos,
        dist = dist,
        dropStart = dropoffStart,
        dropEnd = dropoffEnd,
        raw = rawDamage,
        final = finalDamage,
        hitGroup = hitGroup,
        modified = modified,
        hitLiving = hitLiving,
        die = CurTime() + RANGE_LIFETIME
    }
end)

net.Receive(NET_PROJ, function()
    local p1 = net.ReadVector()
    local p2 = net.ReadVector()
    local kind = net.ReadUInt(2)
    local hull = net.ReadFloat()
    local speed = net.ReadFloat()

    segHead = (segHead % MAX_SEGMENTS) + 1
    segments[segHead] = {
        p1 = p1,
        p2 = p2,
        kind = kind,
        hull = hull,
        speed = speed,
        die = CurTime() + PROJ_LIFETIME
    }
end)

local function drawCross3D(pos, size, col)
    render.DrawLine(pos + Vector(-size, 0, 0), pos + Vector(size, 0, 0), col, true)
    render.DrawLine(pos + Vector(0, -size, 0), pos + Vector(0, size, 0), col, true)
    render.DrawLine(pos + Vector(0, 0, -size), pos + Vector(0, 0, size), col, true)
end

local function drawDbgLine(x, y, text, col)
    draw.SimpleTextOutlined(text, "DebugFixed", x, y, col, TEXT_ALIGN_LEFT, TEXT_ALIGN_TOP, 1, colShadow)
end

hook.Add("PostDrawTranslucentRenderables", "MWC_DebugDraw3D", function(bDepth, bSkybox)
    if bSkybox then return end

    local now = CurTime()
    local rcv = getRangeCV()
    local pcv = getProjCV()
    local showRange = rcv and rcv:GetInt() > 0 and lastRange and lastRange.die > now
    local showProj = pcv and pcv:GetInt() > 0 and #segments > 0

    if not showRange and not showProj then return end

    render.SetColorMaterial()

    if showRange then
        local frac = math.Clamp((lastRange.die - now) / RANGE_LIFETIME, 0, 1)
        tmpColor.r, tmpColor.g, tmpColor.b, tmpColor.a = colRangeCross.r, colRangeCross.g, colRangeCross.b, math.floor(255 * frac)
        drawCross3D(lastRange.pos, 6, tmpColor)
    end

    if showProj then
        local alive = 0
        for i = 1, #segments do
            local s = segments[i]
            if s and s.die > now then
                alive = alive + 1
                local frac = math.Clamp((s.die - now) / PROJ_LIFETIME, 0, 1)
                local baseCol = s.kind == 3 and colPen or (s.kind == 2 and colHitscan or colProjFlight)
                tmpColor.r, tmpColor.g, tmpColor.b, tmpColor.a = baseCol.r, baseCol.g, baseCol.b, math.floor(255 * frac)
                render.DrawLine(s.p1, s.p2, tmpColor, true)

                if s.hull > 0 then
                    tmpMins:SetUnpacked(-s.hull, -s.hull, -s.hull)
                    tmpMaxs:SetUnpacked(s.hull, s.hull, s.hull)
                    tmpColor.r, tmpColor.g, tmpColor.b, tmpColor.a = colHull.r, colHull.g, colHull.b, math.floor(colHull.a * frac)
                    render.DrawWireframeBox(s.p2, angle_zero, tmpMins, tmpMaxs, tmpColor, true)
                end

                if s.kind >= 1 then
                    tmpColor.r, tmpColor.g, tmpColor.b, tmpColor.a = colProjImpact.r, colProjImpact.g, colProjImpact.b, math.floor(255 * frac)
                    drawCross3D(s.p2, 4, tmpColor)
                end
            end
        end
        if alive == 0 then
            segments = {}
            segHead = 0
        end
    end
end)

hook.Add("HUDPaint", "MWC_DebugDraw2D", function()
    local now = CurTime()
    local rcv = getRangeCV()
    if not rcv or rcv:GetInt() <= 0 then return end
    if not lastRange or lastRange.die <= now then return end

    local sw, sh = ScrW(), ScrH()
    local x, y, step = math.floor(sw * 0.53), math.floor(sh * 0.40), 15

    local distM = lastRange.dist / HU_PER_METER
    local startM = lastRange.dropStart / HU_PER_METER
    local endM = lastRange.dropEnd / HU_PER_METER

    local zone
    if lastRange.dropEnd <= lastRange.dropStart then
        zone = lastRange.dist <= lastRange.dropStart and "max dmg" or "min dmg"
    elseif lastRange.dist <= lastRange.dropStart then
        zone = "max dmg"
    elseif lastRange.dist >= lastRange.dropEnd then
        zone = "min dmg"
    else
        local pct = math.Round(((lastRange.dist - lastRange.dropStart) / (lastRange.dropEnd - lastRange.dropStart)) * 100)
        zone = "falloff " .. pct .. "%"
    end

    drawDbgLine(x, y, string.format("dist:   %.1f m (%d u)  [%s]", distM, math.Round(lastRange.dist), zone), colRangeText)
    y = y + step
    drawDbgLine(x, y, string.format("range:  %.1f - %.1f m", startM, endM), colDim)
    y = y + step

    if lastRange.hitLiving then
        local hg = HITGROUP_NAMES[lastRange.hitGroup] or ("hg_" .. tostring(lastRange.hitGroup))
        drawDbgLine(x, y, string.format("damage: %.1f raw -> %.1f final (%s)", lastRange.raw, lastRange.final, hg), colDamageText)
    else
        drawDbgLine(x, y, string.format("damage: %.1f raw", lastRange.raw), colDamageText)
    end
    y = y + step

    if lastRange.modified then
        drawDbgLine(x, y, "(modified by attachments)", colModText)
    end
end)
