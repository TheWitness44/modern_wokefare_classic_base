AddCSLuaFile()

-- MW2's clips for the ACR (30 fps; CoDTools/mwc_mw2_batch_20261009). The plain rifle plays masada_mp's
-- viewmodel_masadahb_open_* set; with the M203 or the Masterkey fitted, MW2 plays that attachment's own set for the
-- rifle too (viewmodel_masada_gl_*, viewmodel_masada_shotgun_*), and the attachment's mode is its Underbarrel_* clips.
-- Those two sets are GhostsAnimationSets.iw4_m203 / iw4_masterkey, swapped in by
-- mwc_ghosts_attachments.ConfigureAnimations for att_iw4_m203 / att_iw4_masterkey.
-- A timed clip plays over the weapon's timer (masada_mp, gl_masada_mp, masada_shotgun_attach_mp: the raises and drops,
-- sprint, the reloads, the switch), faster or slower, as MW2 scales it (GetWeaponAnimRate, iw4mp 0x4B2340: clip length
-- / timer); shots and the pump play at their own rate. Foley sits on the clips' notetracks and the raise plays
-- weap_raise_plr. MagLength is when MW2 puts the rounds in: reloadAddTime, or the reload's own time where that's
-- shorter (0x4749C0; MW2 has no empty add time). The idles are MW2's single held frames. Melee is the pack's quick
-- knife; aiming is mg_base's (ads_motion.lua), so Ads_In and Ads_Out only time it. The Masterkey's segmented reload is
-- timed by its own task (att_iw4_masterkey). The empty and quick variants are picked in shared.lua
-- (GetTranslatedAnimIndex).

-- the last frame of each compiled sequence; the gl_ / shotgun_ rifle clips have the plain ones' lengths
local FRAMES = {
    fire = 7, ads_fire = 7, first_time_pullout = 36, pullout = 27, putaway = 20, reload = 56, reload_empty = 74,
    sprint_in = 10, sprint_loop = 30, sprint_out = 10,
    gl_bullet_2_grenade = 24, gl_grenade_2_bullet = 24, gl_grenade_fire = 10, gl_grenade_reload = 78,
    gl_grenade_pullout = 33, gl_grenade_putaway = 20, gl_grenade_quick_pullout = 24, gl_grenade_quick_putaway = 8,
    gl_grenade_sprint_in = 10, gl_grenade_sprint_loop = 30, gl_grenade_sprint_out = 10,
    shotgun_bullet_2_shotty = 25, shotgun_shotty_2_bullet = 22, shotgun_shotty_fire = 10,
    shotgun_shotty_rechamber = 15, shotgun_shotty_reload_start = 35, shotgun_shotty_reload_loop = 33,
    shotgun_shotty_reload_end = 50, shotgun_shotty_pullout = 25, shotgun_shotty_putaway = 25,
    shotgun_shotty_sprint_in = 10, shotgun_shotty_sprint_loop = 30, shotgun_shotty_sprint_out = 10
}
-- masada_mp (masada_gl_mp's and masada_shotgun_mp's are the same): raiseTime, firstRaiseTime, quickRaiseTime,
-- emptyRaiseTime, dropTime, quickDropTime, emptyDropTime, sprint, reloadTime, reloadEmptyTime, reloadAddTime
local TIMERS = {
    pullout = 0.75, first_time_pullout = 0.85, pullout_quick = 0.75, empty_raise = 0.75, putaway = 0.449,
    putaway_quick = 0.25, empty_drop = 0.449, sprint_in = 0.3, sprint_loop = 0.699, sprint_out = 0.3,
    reload = 2.029, reload_empty = 2.359, add = 1.1
}
-- gl_masada_mp: altRaiseTime, fireTime, reloadTime / reloadAddTime, raiseTime, dropTime, quickRaiseTime, quickDropTime,
-- emptyRaiseTime, emptyDropTime
local GL = {switch = 0.699, fire = 0.3, reload = 2.599, add = 1.5, raise = 0.6, drop = 0.6, quick_raise = 0.75,
    quick_drop = 0.25, empty_raise = 0.5, empty_drop = 0.5}
-- masada_shotgun_attach_mp: altRaiseTime, fireTime, rechamberTime, reloadStartTime, reloadTime, reloadEndTime,
-- raiseTime / dropTime (and the empty ones), quickRaiseTime, quickDropTime
local SHOTGUN = {switch = 0.73, fire = 0.33, rechamber = 0.43, reload_start = 1, reload_loop = 0.75, reload_end = 1.35,
    raise = 0.829, drop = 0.829, quick_raise = 0.75, quick_drop = 0.25}
-- the empty reload's clipin notetrack
local CLIPIN_EMPTY = 32
-- adsTransInTime / adsTransOutTime
local ADS_IN, ADS_OUT = 0.25, 0.25

local function secs(seq)
    return (FRAMES[seq] or FRAMES[seq:gsub("^%a+_", "", 1)]) / 30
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
local function reload(seq, length, add, marks)
    local animation = clip(seq, length, marks)
    animation.MagLength = math.min(length, add) * animation.Fps / 30
    return animation
end

local function still(seq)
    return {Sequences = {seq}, Fps = 30, Length = 1}
end

local function thenPlay(anim, name)
    anim.NextSequence = name
    return anim
end

local function shot(self)
    self:DoParticle("MuzzleFlash", "muzzle")
    self:DoEjection("eject")
end

local function hold(length)
    return {Base = "Idle", Fps = 30, Length = length}
end

-- The Masterkey's pump after a shot, MW2's rechamber clip. mg_base never follows NextSequence, so the shot clip starts
-- it when MW2's fire state ends (fireTime); the last shell isn't pumped, as in MW2.
local function pump(self)
    if self:HasFlag("UsingUnderbarrel") and self:Clip2() > 0 then
        self:PlayUnderbarrelAnimation("Underbarrel_Rechamber")
    end
end

-- weap_raise_plr and its layer
local RAISE = {{0, snd("mwc_iw4.raise")}, {0, snd("mwc_iw4.raise_layer")}}

-- the rifle's clips from one set (prefix "", "gl_" or "shotgun_"): the same roles, notetracks and timers in each
local function rifle(prefix)
    local set = {
        Idle = still(prefix .. "idle"),
        -- the customization menu reads Inspect's sequence directly, so it can't be a Base hold
        Inspect = still(prefix .. "idle"),
        Draw = clip(prefix .. "pullout", TIMERS.pullout, RAISE),
        -- the first raise works the charging handle; it plays masada_mp's firstRaiseSoundPlayer, which is empty, not
        -- weap_raise_plr (CG_EntityEvent 0x48FD20: EV_FIRST_RAISE_WEAPON)
        Equip = clip(prefix .. "first_time_pullout", TIMERS.first_time_pullout, {
            {0, snd("mwc_acr.lift")}, {15, snd("mwc_acr.chamber")}
        }),
        Draw_Quick = clip(prefix .. "pullout", TIMERS.pullout_quick, RAISE),
        -- emptyRaiseAnim / emptyDropAnim are the plain pullout and putaway
        Draw_Empty = clip(prefix .. "pullout", TIMERS.empty_raise, RAISE),
        Holster = clip(prefix .. "putaway", TIMERS.putaway),
        Holster_Quick = clip(prefix .. "putaway", TIMERS.putaway_quick),
        Holster_Empty = clip(prefix .. "putaway", TIMERS.empty_drop),
        Holster_Quick_Empty = clip(prefix .. "putaway", TIMERS.putaway_quick),
        Fire = clip(prefix .. "fire", nil, {{0, shot}}),
        Fire_Ads = clip(prefix .. "ads_fire", nil, {{0, shot}}),
        Reload = reload(prefix .. "reload", TIMERS.reload, TIMERS.add, {
            {0, snd("mwc_acr.lift")}, {10, snd("mwc_acr.clipout")}, {32, snd("mwc_acr.clipin")}
        }),
        Reload_Empty = reload(prefix .. "reload_empty", TIMERS.reload_empty, TIMERS.add, {
            {0, snd("mwc_acr.lift")}, {10, snd("mwc_acr.clipout")}, {CLIPIN_EMPTY, snd("mwc_acr.clipin")},
            {52, snd("mwc_acr.chamber")}
        }),
        Sprint_In = clip(prefix .. "sprint_in", TIMERS.sprint_in),
        Sprint_Loop = clip(prefix .. "sprint_loop", TIMERS.sprint_loop),
        Sprint_Out = clip(prefix .. "sprint_out", TIMERS.sprint_out)
    }
    set.Sprint_Loop.NextSequence = "Sprint_Loop"
    for _, name in ipairs({"Draw", "Equip", "Draw_Quick", "Draw_Empty", "Fire", "Fire_Ads", "Reload", "Reload_Empty",
        "Sprint_Out"}) do
        set[name].NextSequence = "Idle"
    end
    return set
end

SWEP.Animations = rifle("")
for name, anim in pairs({
    Super_Sprint_In = {Base = "Sprint_In"},
    Super_Sprint_Loop = {Base = "Sprint_Loop"},
    Super_Sprint_Out = {Base = "Sprint_Out"},
    Ads_In = hold(ADS_IN),
    Ads_Out = hold(ADS_OUT),
    Jog_Out = hold(1),
    Jump = hold(1),
    Land = hold(1)
}) do
    SWEP.Animations[name] = anim
end

-- The M203 (gl_masada_mp): the switch to it (weap_m4m16_switch_grenade) and back (_back), its shot, its reload
-- (weap_m203_chamber_open / load / chamber_close), raises, drops and sprint
local m203 = rifle("gl_")
m203.Underbarrel_On = thenPlay(clip("gl_bullet_2_grenade", GL.switch, {{0, snd("mwc_iw4.switch")}}),
    "Underbarrel_Idle")
m203.Underbarrel_Off = thenPlay(clip("gl_grenade_2_bullet", GL.switch, {{0, snd("mwc_iw4.switch")}}), "Idle")
m203.Underbarrel_Idle = still("gl_grenade_idle")
m203.Underbarrel_Fire = thenPlay(clip("gl_grenade_fire"), "Underbarrel_Idle")
m203.Underbarrel_Reload = thenPlay(reload("gl_grenade_reload", GL.reload, GL.add, {
    {12, snd("mwc_iw4.m203.open")}, {39, snd("mwc_iw4.m203.load")}, {60, snd("mwc_iw4.m203.close")}
}), "Underbarrel_Idle")
m203.Underbarrel_Draw = thenPlay(clip("gl_grenade_pullout", GL.raise, RAISE), "Underbarrel_Idle")
m203.Underbarrel_Draw_Quick = thenPlay(clip("gl_grenade_quick_pullout", GL.quick_raise, RAISE), "Underbarrel_Idle")
m203.Underbarrel_Draw_Empty = thenPlay(clip("gl_grenade_pullout", GL.empty_raise, RAISE), "Underbarrel_Idle")
m203.Underbarrel_Holster = clip("gl_grenade_putaway", GL.drop)
m203.Underbarrel_Holster_Quick = clip("gl_grenade_quick_putaway", GL.quick_drop)
m203.Underbarrel_Holster_Empty = clip("gl_grenade_putaway", GL.empty_drop)
m203.Underbarrel_Holster_Quick_Empty = clip("gl_grenade_putaway", GL.quick_drop)
m203.Underbarrel_Sprint_In = clip("gl_grenade_sprint_in", TIMERS.sprint_in)
m203.Underbarrel_Sprint_Loop = clip("gl_grenade_sprint_loop", TIMERS.sprint_loop)
m203.Underbarrel_Sprint_Loop.NextSequence = "Underbarrel_Sprint_Loop"
m203.Underbarrel_Sprint_Out = thenPlay(clip("gl_grenade_sprint_out", TIMERS.sprint_out), "Underbarrel_Idle")

-- The Masterkey (masada_shotgun_attach_mp): the switch to it (weap_m4m16_switch_grenade, then the pump) and back, its
-- shot and pump (weap_shotattach_chamber_plr, the last shell's shot without it), its segmented reload (lift, a shell
-- per clipin, the end and the pump), raises, drops and sprint
local masterkey = rifle("shotgun_")
masterkey.Underbarrel_On = thenPlay(clip("shotgun_bullet_2_shotty", SHOTGUN.switch, {
    {0, snd("mwc_iw4.switch")}, {15, snd("mwc_iw4.masterkey.chamber")}
}), "Underbarrel_Idle")
masterkey.Underbarrel_Off = thenPlay(clip("shotgun_shotty_2_bullet", SHOTGUN.switch, {{0, snd("mwc_iw4.switch")}}),
    "Idle")
masterkey.Underbarrel_Idle = still("shotgun_shotty_idle")
masterkey.Underbarrel_Fire = clip("shotgun_shotty_fire", nil, {{SHOTGUN.fire * 30, pump}})
masterkey.Underbarrel_Fire_Last = clip("shotgun_shotty_fire")
masterkey.Underbarrel_Rechamber = thenPlay(clip("shotgun_shotty_rechamber", nil, {
    {2, snd("mwc_iw4.masterkey.chamber")}
}), "Underbarrel_Idle")
masterkey.Underbarrel_Reload_Start = clip("shotgun_shotty_reload_start", SHOTGUN.reload_start, {
    {0, snd("mwc_iw4.masterkey.lift")}, {31, snd("mwc_iw4.masterkey.clipin")}
})
masterkey.Underbarrel_Reload_Loop = clip("shotgun_shotty_reload_loop", SHOTGUN.reload_loop, {
    {30, snd("mwc_iw4.masterkey.clipin")}, {33, snd("mwc_iw4.masterkey.end")}
})
masterkey.Underbarrel_Reload_End = thenPlay(clip("shotgun_shotty_reload_end", SHOTGUN.reload_end, {
    {0, snd("mwc_iw4.masterkey.end")}, {21, snd("mwc_iw4.masterkey.chamber")}
}), "Underbarrel_Idle")
masterkey.Underbarrel_Draw = thenPlay(clip("shotgun_shotty_pullout", SHOTGUN.raise, RAISE), "Underbarrel_Idle")
masterkey.Underbarrel_Draw_Quick = thenPlay(clip("shotgun_shotty_pullout", SHOTGUN.quick_raise, RAISE),
    "Underbarrel_Idle")
masterkey.Underbarrel_Holster = clip("shotgun_shotty_putaway", SHOTGUN.drop)
masterkey.Underbarrel_Holster_Quick = clip("shotgun_shotty_putaway", SHOTGUN.quick_drop)
masterkey.Underbarrel_Sprint_In = clip("shotgun_shotty_sprint_in", TIMERS.sprint_in)
masterkey.Underbarrel_Sprint_Loop = clip("shotgun_shotty_sprint_loop", TIMERS.sprint_loop)
masterkey.Underbarrel_Sprint_Loop.NextSequence = "Underbarrel_Sprint_Loop"
masterkey.Underbarrel_Sprint_Out = thenPlay(clip("shotgun_shotty_sprint_out", TIMERS.sprint_out), "Underbarrel_Idle")

SWEP.GhostsAnimationSets = {iw4_m203 = m203, iw4_masterkey = masterkey}

-- the underbarrels' shot timing (att_iw4_m203)
SWEP.GhostsUnderbarrelFireTime = {iw4_m203 = GL.fire}
