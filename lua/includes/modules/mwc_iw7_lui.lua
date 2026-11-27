-- Infinite Warfare's LUI reticle widgets, run the way IW7 runs them, for its optics (the Reflex, ELO and Trojan rail
-- optics and the Scout Hybrid). The
-- widgets themselves are IW7's (mwc_iw7_lui_widgets, generated from its decompiled ui/ingame scripts); this is their
-- engine, every rule read from iw7_ship's unpacked dump or IW7's own LUI library (CoDTools mwc_iw7_emc_20261010):
-- * Layout: SetAnchorsAndPosition's left and top anchors are fractions from the parent's left and top, the right and
--   bottom ones from its right and bottom, then the offsets in 1080p units. SetScale(s) scales the element and its
--   children by 1 + s about its centre. Colours and alphas multiply down the tree; elements draw in addElement order.
-- * Animation (luielement.lua): each track of a sequence runs its keyframes in turn, a keyframe animating one property
--   from its value at that moment. AnimateLoop restarts tracks of two or more keyframes. Each property runs one track
--   at a time, so a new one replaces it while the element's other properties keep animating (the Trojan's bars keep
--   pulsing through ADSIN).
-- * Placement (the anchored element's update, 0x1404ccac0): a widget is centred on tag_reticle_attach and drawn as a
--   plane in the tag's orientation (IW7 turns the tag's angles into the element's X, Y and Z rotation). The scope
--   reticle (ReticleDef lockReticleToTag 0) slides from the tag to the point straight down the view at the tag's
--   distance over the last quarter of the raise (0x1406cf2a0: k = (posFrac - 0.75) * 4). Its scale is
--   clamp(naturalDistance / distance from the eye, min, max) (0x1404cb3e8). LUI units are screen units: one is the
--   view's height / 1080, at IW7's FOV (cg_fov 65 at the hip, the optic's adsZoomFov aimed: 50 for the rail optics).
--   A hybrid's alternate sight has its own ReticleDef (altReticles[0]) on tag_reticle_attach2.
-- * ScopeReticleSpacer (0x1400d6ea0) sets its parent's offsets to +-size / 2 raw LUI units (1.5 1080p units each),
--   size = lerp(spread, lerp(ads, minSizeHip, minSizeADS), lerp(ads, maxSizeHip, maxSizeADS)), spread being
--   aimSpreadScale / 255: the reticle opens and closes with the hip spread, as the crosshair does.
-- The widgets' PostLoadFunc logic (their ADS thresholds) is ported by hand below (LOGIC).
AddCSLuaFile()
require("mwc_iw7_lui_widgets")
module("mwc_iw7_lui", package.seeall)

if SERVER then return end

local WIDGETS = mwc_iw7_lui_widgets.W

-- one raw LUI unit (IW7's LUI space is 1280x720) in 1080p units
local RAW_UNIT = 1.5
-- the anchored reticle's slide onto the view axis (0x1406cf2a0) and IW7's FOVs (cg_fov, the optics' adsZoomFov)
local SLIDE_START, SLIDE_RATE = 0.75, 4
local HIP_FOV, ADS_FOV = 65, 50
-- IW7's cg_fov is a 4:3 horizontal FOV
local FOV_ASPECT = 0.75
local LUI_HEIGHT = 1080
-- IW units to GMod's (the pack's model scale)
local IW_SCALE = 0.375
-- a widget that wasn't drawn for this long is rebuilt, as IW7 builds them on a weapon switch
local REBUILD_GAP = 0.5
-- mwc_spread's full state (IW's aimSpreadScale)
local SPREAD_FULL = 255

local EASING = {
    linear = function(t) return t end,
    outQuadratic = function(t) return 1 - (1 - t) * (1 - t) end,
    inQuadratic = function(t) return t * t end
}

-- The images, white with the shape in alpha (CoDTools attachments/build_lui_images.py)
local IMAGE_PATH = "mwc/iw7_lui/"
local WHITE = "vgui/white"
local materials = {}

local function luiMaterial(image, blend)
    local key = image .. "_" .. blend
    local mat = materials[key]
    if mat then return mat end
    mat = CreateMaterial("mwc_iw7_lui_" .. key, "UnlitGeneric", {
        ["$basetexture"] = image == "ui_default_white" and WHITE or IMAGE_PATH .. image,
        [blend == "add" and "$additive" or "$translucent"] = "1",
        ["$vertexcolor"] = "1",
        ["$vertexalpha"] = "1",
        ["$nocull"] = "1"
    })
    materials[key] = mat
    return mat
end

-- FONTS.EquipmentFont (ChangelingNeo-Regular.ttf, shipped in resource/fonts): a crisp face for the counter and a
-- blurred one for the styled text's shadow band, each blended and additive
local FONT_SIZE = 64
-- Changeling Neo's digits stand this share of a GMod font's size; IW7's stand 14.25 of AmmoCounterYellow's 22.4
-- units (16 x 1.4) at widget scale 1 (the user's ELO capture, 19 px at 1440p)
local GMOD_DIGIT_SHARE = 0.552
local IW7_DIGIT_SHARE = 14.25 / 22.4
local SHADOW_BLUR = 4
local FONTS = {}
for _, variant in ipairs({{"crisp", 0, false}, {"crisp_add", 0, true}, {"blur", SHADOW_BLUR, false},
        {"blur_add", SHADOW_BLUR, true}}) do
    local name = "mwc_iw7_lui_" .. variant[1]
    surface.CreateFont(name, {font = "Changeling Neo", size = FONT_SIZE, weight = 400, antialias = true,
        blursize = variant[2], additive = variant[3]})
    FONTS[variant[1]] = name
end

-- Instances

local function copyValue(v)
    if istable(v) then
        local out = {}
        for i, x in ipairs(v) do out[i] = x end
        return out
    end
    return v
end

local DEFAULT_RECT = {0, 0, 0, 0, 0, 0, 0, 0}
local WHITE_RGB = {1, 1, 1}

local function newInstance(name, host)
    local def = WIDGETS[name]
    assert(def, "unknown IW7 widget " .. tostring(name))
    local inst = {Name = name, Def = def, Elements = {}, ById = {}, Host = host}
    for _, d in ipairs(def.Elements) do
        local el = {
            Id = d.Id, Kind = d.Kind, Def = d, Tracks = {},
            image = d.image, blend = d.blend or "blend",
            rgb = copyValue(d.rgb or WHITE_RGB), alpha = d.alpha or 1, scale = d.scale or 0, zrot = d.zrot or 0,
            rect = copyValue(d.rect or DEFAULT_RECT),
            fontSize = d.fontSize, shadowRgb = d.shadowRgb, shadowMin = d.shadowMin, shadowMax = d.shadowMax,
            bind = d.bind
        }
        if d.Kind == "widget" then
            el.Inst = newInstance(d.Widget, el)
            -- the parent's setters on the nested widget's elements (AmmoCounterYellow on AmmoCounterBase's)
            for childId, props in pairs(d.Overrides or {}) do
                local child = el.Inst.ById[childId]
                for prop, value in pairs(props) do child[prop] = copyValue(value) end
            end
        end
        inst.Elements[#inst.Elements + 1] = el
        inst.ById[d.Id] = el
    end
    return inst
end

-- Animation

local function startKey(el, track, now)
    local key = track.Keys[track.Index]
    track.From = copyValue(el[key[1]])
    track.Start = now
end

-- Plays one element's entry of a sequence: its tracks, each taking over its property
local function playEntry(el, entry, now)
    for _, keys in ipairs(entry.Tracks) do
        local track = {Keys = keys, Index = 1, Loop = entry.Loop and #keys > 1}
        el.Tracks[keys[1][1]] = track
        startKey(el, track, now)
    end
end

-- ACTIONS.AnimateSequence(widget, name): every element the widget's sequence names
function Play(inst, name, now)
    local seq = inst.Def.Sequences[name]
    if not seq then return end
    for id, entry in pairs(seq) do
        local el = inst.ById[id]
        if el and #entry.Tracks > 0 then playEntry(el, entry, now) end
    end
end

-- ACTIONS.AnimateSequenceByElement: a nested widget's own sequence
local function playChild(inst, id, name, now)
    local el = inst.ById[id]
    if el and el.Inst then Play(el.Inst, name, now) end
end

local function lerpValue(from, to, f)
    if istable(to) then
        local out = {}
        for i = 1, #to do out[i] = from[i] + (to[i] - from[i]) * f end
        return out
    end
    return from + (to - from) * f
end

local function stepTrack(el, prop, track, now)
    -- a guard against keyframes of no length looping forever
    for _ = 1, 64 do
        local key = track.Keys[track.Index]
        local duration = key[3] / 1000
        local t = duration > 0 and (now - track.Start) / duration or 1
        if prop == "image" then
            el.image = key[2]
        elseif t < 1 then
            el[prop] = lerpValue(track.From, key[2], EASING[key[4]](math.max(t, 0)))
            return
        else
            el[prop] = copyValue(key[2])
        end
        local finished = track.Start + duration
        track.Index = track.Index + 1
        if track.Index > #track.Keys then
            if not track.Loop then
                el.Tracks[prop] = nil
                return
            end
            track.Index = 1
        end
        startKey(el, track, finished)
        if finished >= now and track.Keys[track.Index][3] > 0 then return end
    end
end

local function stepInstance(inst, now)
    for _, el in ipairs(inst.Elements) do
        for prop, track in pairs(el.Tracks) do stepTrack(el, prop, track, now) end
        if el.Inst then stepInstance(el.Inst, now) end
    end
end

-- The widgets' PostLoadFunc logic. ctx: Ads (posFrac), InAds, Spread (0..1), Clip.
local LOGIC = {}

-- RedDot: the dot (additive) fades in from 75% ADS and out below it
LOGIC.RedDot = {
    Build = function(inst) inst.ById.Dot.blend = "add" end,
    Update = function(inst, ctx, now)
        if not inst.Visible and ctx.Ads >= 0.75 then
            Play(inst, "ADSIN", now)
            inst.Visible = true
        elseif inst.Visible and ctx.Ads < 0.75 then
            Play(inst, "ADSOUT", now)
            inst.Visible = false
        end
    end
}

-- ReticleCrosshairEloYellow: aimed from 75% (StaticOff, full alpha), the flickering static look below it
LOGIC.ReticleCrosshairEloYellow = {
    Update = function(inst, ctx, now)
        if inst.Visible ~= true and ctx.Ads >= 0.75 then
            Play(inst, "ADSIN", now)
            playChild(inst, "ReticleCrosshair", "StaticOff", now)
            inst.Visible = true
        elseif inst.Visible ~= false and ctx.Ads < 0.75 then
            Play(inst, "ADSOUT", now)
            playChild(inst, "ReticleCrosshair", "StaticOn", now)
            inst.Visible = false
        end
    end
}

-- ReticlePhase: from half ADS the base grows 1.5x and brightens; below it, it flickers
LOGIC.ReticlePhase = {
    Update = function(inst, ctx, now)
        if inst.Visible ~= true and ctx.Ads >= 0.5 then
            Play(inst, "ADSIN", now)
            inst.Visible = true
        elseif inst.Visible ~= false and ctx.Ads < 0.5 then
            Play(inst, "ADSOUT", now)
            inst.Visible = false
        end
    end
}

-- ReticlePhaseBase: the caret and the aimed stadia from half ADS
LOGIC.ReticlePhaseBase = {
    Update = function(inst, ctx, now)
        if not inst.Visible and ctx.Ads >= 0.5 then
            Play(inst, "ADSIN", now)
            inst.Visible = true
        elseif inst.Visible and ctx.Ads < 0.5 then
            Play(inst, "ADSOUT", now)
            inst.Visible = false
        end
    end
}

-- AmmoCounterYellow: shown from 95% ADS, hidden from 94% down, retriggered whenever the ADS fraction changes (its
-- subscription has no state)
LOGIC.AmmoCounterYellow = {
    Update = function(inst, ctx, now)
        if inst.LastAds == ctx.Ads then return end
        inst.LastAds = ctx.Ads
        if ctx.Ads >= 0.95 then Play(inst, "ADSIN", now) end
        if ctx.Ads <= 0.94 then Play(inst, "ADSOUT", now) end
    end
}

-- ReticleACOGNotchedMeters (the Scout Hybrid's scope): the ring, dot and meters from 90% ADS. Its build takes the
-- state the ADS fraction is in at once, as the first update does here.
LOGIC.ReticleACOGNotchedMeters = {
    Update = function(inst, ctx, now)
        if inst.Visible ~= true and ctx.Ads >= 0.9 then
            Play(inst, "ADSIN", now)
            inst.Visible = true
        elseif inst.Visible ~= false and ctx.Ads < 0.9 then
            Play(inst, "ADSOUT", now)
            inst.Visible = false
        end
    end
}

-- AmmoCounterBlue (the Scout Hybrid's counter): its AmmoCounterBase's alpha is Lerp(ads, 0, 0.8)
LOGIC.AmmoCounterBlue = {
    Update = function(inst, ctx)
        inst.ById.AmmoCounterBase.alpha = Lerp(ctx.Ads, 0, 0.8)
    end
}

-- ReticleThermal: the lines fade in over the second half of ADS (2 * ads - 1); the shadow's alpha,
-- (Lerp(ads, -1, 0.6) - 1) * 2, never rises above zero
LOGIC.ReticleThermal = {
    Update = function(inst, ctx)
        inst.ById.ThermalShadow.alpha = (Lerp(ctx.Ads, -1, 0.6) - 1) * 2
        inst.ById.Thermal.alpha = ctx.Ads * 2 - 1
    end
}

-- AmmoCounterBase: the additive glow while the player is in ADS
LOGIC.AmmoCounterBase = {
    Build = function(inst) inst.ById.AmmoCounter.blend = "add" end,
    Update = function(inst, ctx, now)
        if inst.LastInAds == ctx.InAds then return end
        inst.LastInAds = ctx.InAds
        Play(inst, ctx.InAds and "Glow" or "NoGlow", now)
    end
}

local function buildLogic(inst, now)
    local logic = LOGIC[inst.Name]
    if logic and logic.Build then logic.Build(inst) end
    for _, el in ipairs(inst.Elements) do
        if el.Inst then buildLogic(el.Inst, now) end
    end
    for _, start in ipairs(inst.Def.OnBuild) do
        if start[1] then playChild(inst, start[1], start[2], now) else Play(inst, start[2], now) end
    end
end

local function updateLogic(inst, ctx, now)
    local logic = LOGIC[inst.Name]
    if logic and logic.Update then logic.Update(inst, ctx, now) end
    for _, el in ipairs(inst.Elements) do
        if el.Inst then updateLogic(el.Inst, ctx, now) end
    end
end

-- ScopeReticleSpacer: the widget's host element (its parent) takes +-size/2
local function updateSpacers(inst, ctx)
    for _, el in ipairs(inst.Elements) do
        if el.Kind == "spacer" and inst.Host then
            local s, a = el.Def.Spacer, ctx.Ads
            local low = Lerp(a, s.minSizeHip, s.minSizeADS)
            local high = Lerp(a, s.maxSizeHip, s.maxSizeADS)
            local half = Lerp(ctx.Spread, low, high) * 0.5 * RAW_UNIT
            local rect = inst.Host.rect
            if s.adjustLeft then rect[5] = -half end
            if s.adjustRight then rect[6] = half end
            if s.adjustTop then rect[7] = -half end
            if s.adjustBottom then rect[8] = half end
        elseif el.Inst then
            updateSpacers(el.Inst, ctx)
        end
    end
end

-- A widget instance, built now (its OnBuild sequences start, as when IW7 builds it on a weapon switch)
function New(name, now)
    local inst = newInstance(name)
    buildLogic(inst, now)
    return inst
end

-- One frame of a widget's logic and animation
function Update(inst, ctx, now)
    updateLogic(inst, ctx, now)
    stepInstance(inst, now)
    updateSpacers(inst, ctx)
end

-- Drawing (in a cam.Start3D2D whose units are the widget's 1080p units, centred on the anchor)

local poly = {{}, {}, {}, {}}
local UV = {{0, 0}, {1, 0}, {1, 1}, {0, 1}}

-- 2D affine transforms {a, b, c, d, e, f}: x' = a x + c y + e, y' = b x + d y + f
local function compose(m, cx, cy, k, degrees)
    local r = math.rad(degrees)
    local cs, sn = math.cos(r) * k, math.sin(r) * k
    -- local: about (cx, cy), scale k, rotation r
    local la, lb, lc, ld = cs, -sn, sn, cs
    local le, lf = cx - (la * cx + lc * cy), cy - (lb * cx + ld * cy)
    return {
        m[1] * la + m[3] * lb, m[2] * la + m[4] * lb,
        m[1] * lc + m[3] * ld, m[2] * lc + m[4] * ld,
        m[1] * le + m[3] * lf + m[5], m[2] * le + m[4] * lf + m[6]
    }
end

local function apply(m, x, y)
    return m[1] * x + m[3] * y + m[5], m[2] * x + m[4] * y + m[6]
end

local function drawImage(el, m, x0, y0, x1, y1, r, g, b, a)
    local corners = {{x0, y0}, {x1, y0}, {x1, y1}, {x0, y1}}
    for i = 1, 4 do
        local v = poly[i]
        v.x, v.y = apply(m, corners[i][1], corners[i][2])
        v.u, v.v = UV[i][1], UV[i][2]
    end
    surface.SetMaterial(luiMaterial(el.image, el.blend))
    surface.SetDrawColor(r * 255, g * 255, b * 255, a * 255)
    surface.DrawPoly(poly)
end

local function drawList(inst, x0, y0, x1, y1, m, pr, pg, pb, pa, texts, ctx)
    local w, h = x1 - x0, y1 - y0
    for _, el in ipairs(inst.Elements) do
        local alpha = pa * el.alpha
        if alpha > 0.002 and el.Kind ~= "spacer" then
            local rc = el.rect
            local ex0, ex1 = x0 + rc[1] * w + rc[5], x1 - rc[2] * w + rc[6]
            local ey0, ey1 = y0 + rc[3] * h + rc[7], y1 - rc[4] * h + rc[8]
            local me = compose(m, (ex0 + ex1) * 0.5, (ey0 + ey1) * 0.5, 1 + el.scale, el.zrot)
            local r, g, b = pr * el.rgb[1], pg * el.rgb[2], pb * el.rgb[3]
            if el.Kind == "image" and el.image then
                drawImage(el, me, ex0, ey0, ex1, ey1, r, g, b, alpha)
            elseif el.Kind == "text" then
                local cx, cy = apply(me, (ex0 + ex1) * 0.5, (ey0 + ey1) * 0.5)
                texts[#texts + 1] = {El = el, X = cx, Y = cy, K = math.sqrt(me[1] * me[1] + me[2] * me[2]),
                    R = r, G = g, B = b, A = alpha, Text = tostring(math.max(ctx.Clip or 0, 0))}
            elseif el.Inst then
                drawList(el.Inst, ex0, ey0, ex1, ey1, me, r, g, b, alpha, texts, ctx)
            end
        end
    end
end

local IDENTITY = {1, 0, 0, 1, 0, 0}
local textOrigin = Vector()

-- AmmoCounterBase's styled text: a blended copy with its shadow band, then the additive glow (IW7's UIStyledText
-- shadow is a distance-field band; a blurred face stands in for it)
local function drawTexts(texts, frame)
    for _, t in ipairs(texts) do
        local el = t.El
        local digits = el.fontSize * IW7_DIGIT_SHARE * t.K
        local glyph = digits / (FONT_SIZE * GMOD_DIGIT_SHARE)
        textOrigin:Set(frame.Origin)
        textOrigin:Add(frame.Angles:Forward() * (t.X * frame.Unit))
        textOrigin:Add(frame.Angles:Right() * (t.Y * frame.Unit))
        cam.Start3D2D(textOrigin, frame.Angles, frame.Unit * glyph)
            local add = el.blend == "add"
            local shadow = el.shadowRgb
            if shadow and (el.shadowMin or 0) < 0 then
                surface.SetFont(FONTS[add and "blur_add" or "blur"])
                local tw, th = surface.GetTextSize(t.Text)
                surface.SetTextColor(shadow[1] * 255 * t.R, shadow[2] * 255 * t.G, shadow[3] * 255 * t.B, t.A * 255)
                surface.SetTextPos(-tw * 0.5, -th * 0.5)
                surface.DrawText(t.Text)
            end
            surface.SetFont(FONTS[add and "crisp_add" or "crisp"])
            local tw, th = surface.GetTextSize(t.Text)
            surface.SetTextColor(t.R * 255, t.G * 255, t.B * 255, t.A * 255)
            surface.SetTextPos(-tw * 0.5, -th * 0.5)
            surface.DrawText(t.Text)
        cam.End3D2D()
    end
end

-- Draws a widget on its plane. frame: Origin (the anchor), Angles (Forward = the widget's right, Right = its down,
-- Up = towards the eye) and Unit (world units per 1080p unit).
function Draw(inst, frame, ctx)
    local size = inst.Def.Size or {16, 16}
    local hw, hh = size[1] * 0.5, size[2] * 0.5
    local texts = {}
    cam.Start3D2D(frame.Origin, frame.Angles, frame.Unit)
        drawList(inst, -hw, -hh, hw, hh, IDENTITY, 1, 1, 1, 1, texts, ctx)
    cam.End3D2D()
    if #texts > 0 then drawTexts(texts, frame) end
end

-- Placement

-- IW7's vertical half FOV at a zoom fraction (cg_fov is a 4:3 horizontal FOV), towards the optic's adsZoomFov
local function halfFov(zoom, adsFov)
    local fov = Lerp(zoom, HIP_FOV, adsFov or ADS_FOV)
    return math.atan(FOV_ASPECT * math.tan(math.rad(fov * 0.5)))
end

-- The tag's axes in the view (forward down the barrel, up, right), from the attachment's angles: CoD tags don't share
-- one convention, so the axes are matched to the view's once per sight and reused
local function tagAxes(cache, ang, eyeAng)
    local axes = {ang:Forward(), ang:Right(), ang:Up()}
    if not cache.Forward then
        local function best(dir, skip)
            local bi, bd = 1, 0
            for i, axis in ipairs(axes) do
                local d = axis:Dot(dir)
                if i ~= skip and math.abs(d) > math.abs(bd) then bi, bd = i, d end
            end
            return bi, bd >= 0 and 1 or -1
        end
        cache.Forward, cache.ForwardSign = best(eyeAng:Forward())
        cache.Up, cache.UpSign = best(eyeAng:Up(), cache.Forward)
    end
    local forward = axes[cache.Forward] * cache.ForwardSign
    local up = axes[cache.Up] * cache.UpSign
    return forward, up, forward:Cross(up)
end

-- The frame a widget draws in. lockedToTag false = the scope reticle's slide onto the view axis. naturalDistance,
-- minScale and maxScale as the ReticleDef (IW units); adsFov the optic's adsZoomFov (50 if nil). Returns the frame and
-- the anchor.
function Frame(tagPos, tagAng, axisCache, eyePos, eyeAng, ads, zoom, lockedToTag, naturalDistance, minScale, maxScale,
        adsFov)
    local forward, up, right = tagAxes(axisCache, tagAng, eyeAng)
    local pos = tagPos
    if not lockedToTag and ads >= SLIDE_START then
        local k = math.min((ads - SLIDE_START) * SLIDE_RATE, 1)
        local onAxis = eyePos + eyeAng:Forward() * tagPos:Distance(eyePos)
        pos = LerpVector(k, tagPos, onAxis)
    end
    local distance = pos:Distance(eyePos)
    local scale = maxScale
    if distance > 0 then
        scale = math.Clamp(naturalDistance * IW_SCALE / distance, minScale, maxScale)
    end
    -- a LUI unit is 1/1080 of the view's height at IW7's FOV, at the anchor's depth
    local depth = math.max((pos - eyePos):Dot(eyeAng:Forward()), 0.01)
    local unit = scale * 2 * math.tan(halfFov(zoom, adsFov)) / LUI_HEIGHT * depth
    local angles = right:AngleEx(-forward)
    return {Origin = pos, Angles = angles, Unit = unit}, pos
end

-- How far the gun's spread has bloomed (IW's aimSpreadScale / 255; mg_base's cone otherwise)
function Spread(weapon)
    if mwc_spread and mwc_spread.Uses and mwc_spread.Uses(weapon) then
        return weapon:GetIWSpreadState() / SPREAD_FULL
    end
    if not weapon.GetCone or not weapon.GetConeMin or not weapon.GetConeMax then return 0 end
    local min, max = weapon:GetConeMin(), weapon:GetConeMax()
    if max <= min then return 0 end
    return math.Clamp((weapon:GetCone() - min) / (max - min), 0, 1)
end

-- The widget sets live here, keyed weakly by the sight, never on the attachment table itself: mg_base deep-copies
-- weapon and attachment tables (SWEP:DeepObjectCopy follows every table), and an instance's nested widgets point back
-- at their host element, a cycle that copy would follow forever (USER 2026-10-11: stack overflow in DeepObjectCopy)
local sets = setmetatable({}, {__mode = "k"})

-- A sight's widget set (sight.IW7Lui = {Reticle = widget, AltReticle = a hybrid's alternate one, Info = widget}),
-- rebuilt after a pause in drawing. Each tag keeps its own axis match.
function Instances(sight, now)
    local set = sets[sight]
    if not set or now - set.LastDraw > REBUILD_GAP then
        local spec = sight.IW7Lui
        set = {
            Reticle = spec.Reticle and New(spec.Reticle, now),
            AltReticle = spec.AltReticle and New(spec.AltReticle, now),
            Info = spec.Info and New(spec.Info, now),
            Axes = {}, AltAxes = {}
        }
        sets[sight] = set
    end
    set.LastDraw = now
    return set
end
