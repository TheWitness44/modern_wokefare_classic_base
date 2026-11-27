AddCSLuaFile()

-- MW2's clips for the M200 (viewmodel_cheytac_*, 30 fps; CoDTools/mwc_mw2_batch_20261009). A timed clip plays over
-- cheytac_mp's timer (the raises and drops, sprint, the two reloads), faster or slower, as MW2 scales it
-- (GetWeaponAnimRate, iw4mp 0x4B2340: clip length / timer); the shots and the bolt play at their own rate. Foley sits
-- on the clips' weap_cheytac_*_plr notetracks and the raise plays weap_raise_plr. MagLength is when MW2 puts the rounds
-- in: reloadAddTime, or the reload's own time where that's shorter (0x4749C0; MW2 has no empty add time, so the empty
-- reload's rounds count in at 1.799 s, before its clipin notetrack). The idle is MW2's own breathing loop. Melee is the
-- pack's quick knife; aiming is mg_base's (ads_motion.lua), so Ads_In and Ads_Out only time it. The empty raise and
-- drops are picked in shared.lua (GetTranslatedAnimIndex).
--
-- The bolt (Rechamber, and Rechamber_Ads while aimed) runs after every shot. USER RULE: the next shot waits for the
-- right index finger to be back on the trigger, which in both of MW2's bolt clips is their last frame (28): measured
-- against j_gun from the compiled clips.

-- the last frame of each compiled sequence
local FRAMES = {
    idle = 100, fire = 7, fire_ads = 10, pullout = 39, pullout_quick = 20, putaway = 35, putaway_quick = 25,
    rechamber = 28, rechamber_ads = 28, reload = 68, reload_empty = 116, sprint_in = 10, sprint_loop = 29,
    sprint_out = 9
}
-- cheytac_mp: raiseTime (firstRaiseTime the same), quickRaiseTime, emptyRaiseTime, dropTime, quickDropTime,
-- emptyDropTime, sprintInTime, sprintLoopTime, sprintOutTime, reloadTime, reloadEmptyTime, reloadAddTime (seconds)
local TIMERS = {pullout = 1, pullout_quick = 0.25, empty_raise = 1, putaway = 1.2, putaway_quick = 0.25,
    empty_drop = 0.699, sprint_in = 0.3, sprint_loop = 0.699, sprint_out = 0.3, reload = 2.267, reload_empty = 3.867,
    add = 1.799}
-- adsTransInTime / adsTransOutTime
local ADS_IN, ADS_OUT = 0.4, 0.6

local function secs(seq)
    return FRAMES[seq] / 30
end

local function snd(name)
    return function(self) self:DoSound(Sound(name)) end
end

-- A clip played over its timer (length; none: its own rate), its events {frame, callback} on its frames. Length stays
-- the clip's own: mg_base divides it by the rate (GetAnimLength), and the event dispatcher (mg_viewmodel) scales the
-- events' times the same way.
local function clip(seq, length, marks)
    local natural = secs(seq)
    local events = {}
    for _, mark in ipairs(marks or {}) do
        table.insert(events, {Time = mark[1] / 30, Callback = mark[2]})
    end
    return {Sequences = {seq}, Fps = 30 * natural / (length or natural), Length = natural, Events = events}
end

-- a reload clip: its timer, and the rounds going in at MW2's add time (MagLength in the clip's own time, like Length)
local function reload(seq, length, marks)
    local animation = clip(seq, length, marks)
    animation.MagLength = math.min(length, TIMERS.add) * animation.Fps / 30
    return animation
end

local function muzzleFlash(self)
    self:DoParticle("MuzzleFlash", "muzzle")
end

local function eject(self)
    self:DoEjection("eject")
end

local function hold(length)
    return {Base = "Idle", Fps = 30, Length = length}
end

-- weap_raise_plr and its layer
local RAISE = {{0, snd("mwc_iw4.raise")}, {0, snd("mwc_iw4.raise_layer")}}

SWEP.Animations = {
    Idle = {Sequences = {"idle"}, Fps = 30},
    -- the customization menu reads Inspect's sequence directly, so it can't be a Base hold
    Inspect = {Sequences = {"idle"}, Fps = 30, Length = 1},
    Draw = clip("pullout", TIMERS.pullout, RAISE),
    Equip = clip("pullout", TIMERS.pullout, RAISE),
    Draw_Quick = clip("pullout_quick", TIMERS.pullout_quick, RAISE),
    -- emptyRaiseAnim / emptyDropAnim are the plain pullout and putaway
    Draw_Empty = clip("pullout", TIMERS.empty_raise, RAISE),
    Holster = clip("putaway", TIMERS.putaway),
    Holster_Quick = clip("putaway_quick", TIMERS.putaway_quick),
    Holster_Empty = clip("putaway", TIMERS.empty_drop),
    Holster_Quick_Empty = clip("putaway", TIMERS.putaway_quick),
    -- no shell here: the case comes out with the bolt
    Fire = clip("fire", nil, {{0, muzzleFlash}}),
    Fire_Ads = clip("fire_ads", nil, {{0, muzzleFlash}}),
    Rechamber = clip("rechamber", nil, {
        {3, snd("mwc_m200.bolt_unlock")}, {7, snd("mwc_m200.bolt_open")}, {7, eject}, {16, snd("mwc_m200.bolt_close")},
        {19, snd("mwc_m200.bolt_lock")}
    }),
    Rechamber_Ads = clip("rechamber_ads", nil, {
        {6, snd("mwc_m200.bolt_open")}, {6, eject}, {17, snd("mwc_m200.bolt_close")}
    }),
    Reload = reload("reload", TIMERS.reload, {
        {0, snd("mwc_m200.bolt_lift")}, {18, snd("mwc_m200.clipout")}, {47, snd("mwc_m200.clipin")}
    }),
    Reload_Empty = reload("reload_empty", TIMERS.reload_empty, {
        {0, snd("mwc_m200.bolt_lift")}, {13, snd("mwc_m200.bolt_unlock")}, {18, snd("mwc_m200.bolt_open")},
        {18, eject}, {54, snd("mwc_m200.clipout")}, {81, snd("mwc_m200.clipin")}, {99, snd("mwc_m200.bolt_close")},
        {103, snd("mwc_m200.bolt_lock")}
    }),
    Sprint_In = clip("sprint_in", TIMERS.sprint_in),
    Sprint_Loop = clip("sprint_loop", TIMERS.sprint_loop),
    Sprint_Out = clip("sprint_out", TIMERS.sprint_out),
    Super_Sprint_In = {Base = "Sprint_In"},
    Super_Sprint_Loop = {Base = "Sprint_Loop"},
    Super_Sprint_Out = {Base = "Sprint_Out"},
    Ads_In = hold(ADS_IN),
    Ads_Out = hold(ADS_OUT),
    Jog_Out = hold(1),
    Jump = hold(1),
    Land = hold(1)
}
SWEP.Animations.Sprint_Loop.NextSequence = "Sprint_Loop"
for _, name in ipairs({"Draw", "Equip", "Draw_Quick", "Draw_Empty", "Fire", "Fire_Ads", "Rechamber", "Rechamber_Ads",
    "Reload", "Reload_Empty", "Sprint_Out"}) do
    SWEP.Animations[name].NextSequence = "Idle"
end
