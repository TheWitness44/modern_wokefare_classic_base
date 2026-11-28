AddCSLuaFile()

-- MW2's clips for the M9 (viewmodel_beretta_*, 30 fps; CoDTools/mwc_mw2_batch_20261009). A timed clip plays over
-- beretta_mp's timer (raise, first raise, the quick and empty raises and drops, sprint, the two reloads), faster or
-- slower, as MW2 scales it (GetWeaponAnimRate, iw4mp 0x4B2340: clip length / timer); the shots play at their own rate.
-- Foley sits on the clips' weap_m9_*_plr notetracks and the raises play weap_raise_plr. MagLength is when MW2 puts the
-- rounds in: reloadAddTime, or the reload's own time where that's shorter (0x4749C0; MW2 has no empty add time). The
-- idle is MW2's single held frame. Melee is the pack's quick knife (the Tactical Knife's is its own clip); aiming is
-- mg_base's (ads_motion.lua), so Ads_In and Ads_Out only time it. The empty variants and the aimed shots are picked in
-- shared.lua (GetTranslatedAnimIndex), and so is beretta_akimbo_mp's set (Akimbo_*: the right hand's clips; akimbo.lua
-- plays the left hand's) and beretta_tactical_mp's (Tactical_*: the knife in the left hand).

-- the last frame of each compiled sequence
local FRAMES = {
    idle = 0, fire = 7, fire_ads = 14, lastfire = 7, pullout = 29, pullout_empty = 29, putaway = 30, putaway_empty = 28,
    reload = 49, reload_empty2 = 58, sprint_in = 10, sprint_loop = 20, sprint_out = 10,
    akimbo_r_idle = 0, akimbo_r_fire = 5, akimbo_r_pullout = 25, akimbo_r_putaway = 25, akimbo_r_reload = 69,
    akimbo_r_reload_empty = 88, akimbo_r_sprint_in = 10, akimbo_r_sprint_loop = 30, akimbo_r_sprint_out = 10,
    tactical_idle = 300, tactical_fire = 7, tactical_fire_ads = 7, tactical_melee = 15, tactical_pullout = 28,
    tactical_putaway = 30, tactical_reload = 44, tactical_reload_empty = 46, tactical_sprint_in = 10,
    tactical_sprint_loop = 30, tactical_sprint_out = 10
}
-- beretta_mp: raiseTime, firstRaiseTime, quickRaiseTime, emptyRaiseTime, dropTime, quickDropTime, emptyDropTime,
-- sprint, reloadTime, reloadEmptyTime (beretta_akimbo_mp's are the same)
local TIMERS = {
    raise = 0.55, first_raise = 0.25, quick_raise = 0.25, empty_raise = 0.25, drop = 0.449, quick_drop = 0.25,
    empty_drop = 0.449, sprint_in = 0.3, sprint_loop = 0.5, sprint_out = 0.3, reload = 1.629, reload_empty = 1.917
}
-- where beretta_tactical_mp's timers differ: reloadTime, sprintLoopTime, and meleeTime = meleeChargeTime
local TACTICAL = {reload = 1.625, sprint_loop = 0.699, melee = 0.529}
-- reloadAddTime
local ADD_TIME = 1.2
-- adsTransInTime / adsTransOutTime
local ADS_IN, ADS_OUT = 0.1, 0.1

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
    animation.MagLength = math.min(length, ADD_TIME) * animation.Fps / 30
    return animation
end

local function still(seq)
    return {Sequences = {seq}, Fps = 30, Length = 1}
end

local function shot(self)
    self:DoParticle("MuzzleFlash", "muzzle")
    self:DoEjection("eject")
end

-- an idle-based hold: the base's ADS, movement and inspect clips, played on the set's idle (base: "Idle" unless given)
local function hold(length, base)
    return {Base = base or "Idle", Fps = 30, Length = length}
end

-- a looping idle that keeps its place when it's played again (mg_viewmodel's Continue): MW2 never restarts its idle
-- for aiming, jumps or landings, and the loop runs on through its last frame instead of being replayed just short of it
local function loop(seq)
    local animation = clip(seq)
    animation.Continue = true
    return animation
end

-- weap_raise_plr and its layer
local RAISE = {{0, snd("mwc_iw4.raise")}, {0, snd("mwc_iw4.raise_layer")}}

local CLIPOUT, CLIPIN, CHAMBER = snd("mwc_beretta.clipout"), snd("mwc_beretta.clipin"), snd("mwc_beretta.chamber")

SWEP.Animations = {
    Idle = still("idle"),
    -- the customization menu reads Inspect's sequence directly, so it can't be a Base hold
    Inspect = still("idle"),
    Draw = clip("pullout", TIMERS.raise, RAISE),
    Draw_Empty = clip("pullout_empty", TIMERS.empty_raise, RAISE),
    Equip = clip("pullout", TIMERS.first_raise, RAISE),
    Draw_Quick = clip("pullout", TIMERS.quick_raise, RAISE),
    Holster = clip("putaway", TIMERS.drop),
    Holster_Empty = clip("putaway_empty", TIMERS.empty_drop),
    Holster_Quick = clip("putaway", TIMERS.quick_drop),
    Holster_Quick_Empty = clip("putaway_empty", TIMERS.quick_drop),
    Fire = clip("fire", nil, {{0, shot}}),
    Fire_Last = clip("fire", nil, {{0, shot}}),
    Fire_Ads = clip("fire_ads", nil, {{0, shot}}),
    Fire_Last_Ads = clip("lastfire", nil, {{0, shot}}),
    Reload = reload("reload", TIMERS.reload, {{9, CLIPOUT}, {32, CLIPIN}}),
    Reload_Empty = reload("reload_empty2", TIMERS.reload_empty, {{7, CLIPOUT}, {32, CLIPIN}, {44, CHAMBER}}),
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
    Land = hold(1),

    -- Akimbo (beretta_akimbo_mp): the right hand's clips (akimbo_r_*) on the same timers; the left hand's play on its
    -- own layer (akimbo.lua). The empty raise and drop are the plain pullout and putaway (emptyRaiseAnimR /
    -- emptyDropAnimR) on the empty timers.
    Akimbo_Idle = still("akimbo_r_idle"),
    Akimbo_Still = still("akimbo_r_idle"),
    Akimbo_Fire = clip("akimbo_r_fire", nil, {{0, shot}}),
    Akimbo_Draw = clip("akimbo_r_pullout", TIMERS.raise, RAISE),
    Akimbo_Draw_Empty = clip("akimbo_r_pullout", TIMERS.empty_raise, RAISE),
    Akimbo_Equip = clip("akimbo_r_pullout", TIMERS.first_raise, RAISE),
    Akimbo_Draw_Quick = clip("akimbo_r_pullout", TIMERS.quick_raise, RAISE),
    Akimbo_Holster = clip("akimbo_r_putaway", TIMERS.drop),
    Akimbo_Holster_Empty = clip("akimbo_r_putaway", TIMERS.empty_drop),
    Akimbo_Holster_Quick = clip("akimbo_r_putaway", TIMERS.quick_drop),
    Akimbo_Reload = reload("akimbo_r_reload", TIMERS.reload, {{4, CLIPOUT}, {39, CLIPIN}}),
    Akimbo_Reload_Empty = reload("akimbo_r_reload_empty", TIMERS.reload_empty,
        {{4, CLIPOUT}, {45, CLIPIN}, {65, CHAMBER}}),
    Akimbo_Sprint_In = clip("akimbo_r_sprint_in", TIMERS.sprint_in),
    Akimbo_Sprint_Loop = clip("akimbo_r_sprint_loop", TIMERS.sprint_loop),
    Akimbo_Sprint_Out = clip("akimbo_r_sprint_out", TIMERS.sprint_out),

    -- Tactical Knife (beretta_tactical_mp): every raise is its pullout and every drop its putaway (emptyRaiseAnim and
    -- emptyDropAnim too) on beretta_mp's timers, the last shots are its plain shots (lastShotAnim / adsLastShotAnim),
    -- and its reload, sprint loop and melee take its own timers. The idle loops, the knife turning in the hand; the
    -- holds and the inspect carry on with it, timed like the plain ones.
    Tactical_Idle = loop("tactical_idle"),
    Tactical_Inspect = hold(1, "Tactical_Idle"),
    Tactical_Fire = clip("tactical_fire", nil, {{0, shot}}),
    Tactical_Fire_Ads = clip("tactical_fire_ads", nil, {{0, shot}}),
    Tactical_Draw = clip("tactical_pullout", TIMERS.raise, RAISE),
    Tactical_Draw_Empty = clip("tactical_pullout", TIMERS.empty_raise, RAISE),
    Tactical_Equip = clip("tactical_pullout", TIMERS.first_raise, RAISE),
    Tactical_Draw_Quick = clip("tactical_pullout", TIMERS.quick_raise, RAISE),
    Tactical_Holster = clip("tactical_putaway", TIMERS.drop),
    Tactical_Holster_Empty = clip("tactical_putaway", TIMERS.empty_drop),
    Tactical_Holster_Quick = clip("tactical_putaway", TIMERS.quick_drop),
    Tactical_Reload = reload("tactical_reload", TACTICAL.reload, {{2, CLIPOUT}, {20, CLIPIN}}),
    Tactical_Reload_Empty = reload("tactical_reload_empty", TIMERS.reload_empty,
        {{2, CLIPOUT}, {21, CLIPIN}, {36, CHAMBER}}),
    Tactical_Sprint_In = clip("tactical_sprint_in", TIMERS.sprint_in),
    Tactical_Sprint_Loop = clip("tactical_sprint_loop", TACTICAL.sprint_loop),
    Tactical_Sprint_Out = clip("tactical_sprint_out", TIMERS.sprint_out),
    -- meleeAnim and meleeChargeAnim both, played by mwc_quick_knife's own-melee path (shared.lua's TacticalStats)
    Tactical_Melee = clip("tactical_melee", TACTICAL.melee),
    Tactical_Ads_In = hold(ADS_IN, "Tactical_Idle"),
    Tactical_Ads_Out = hold(ADS_OUT, "Tactical_Idle"),
    Tactical_Hold = hold(1, "Tactical_Idle")
}
SWEP.Animations.Sprint_Loop.NextSequence = "Sprint_Loop"
for _, name in ipairs({"Draw", "Draw_Empty", "Equip", "Draw_Quick", "Fire", "Fire_Last", "Fire_Ads", "Fire_Last_Ads",
    "Reload", "Reload_Empty", "Sprint_Out"}) do
    SWEP.Animations[name].NextSequence = "Idle"
end
