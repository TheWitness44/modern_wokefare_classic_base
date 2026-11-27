AddCSLuaFile()

local function snd(name)
    return function(self) self:DoSound(Sound(name)) end
end

-- Replace with the last frame index of each compiled sequence at 30 fps
local FRAMES = {
    idle = 100,
    fire = 5,
    ads_fire = 5,
    pullout = 30,
    first_time_pullout = 37,
    quick_pullout = 20,
    putaway = 20,
    quick_putaway = 8,
    sprint_in = 10,
    sprint_loop = 30,
    sprint_out = 10,
    reload = 60,
    reload_empty = 70
}

local function secs(seq)
    return FRAMES[seq] / 30
end

local function clip(seq, length, marks)
    local natural = secs(seq)
    local events = {}
    for _, mark in ipairs(marks or {}) do
        events[#events + 1] = {Time = mark[1] / 30, Callback = mark[2]}
    end
    return {Sequences = {seq}, Fps = 30 * natural / (length or natural), Length = natural, Events = events}
end

local function reload(seq, length, add, marks)
    local anim = clip(seq, length, marks)
    anim.MagLength = math.min(length, add > 0 and add or length) * anim.Fps / 30
    return anim
end

local function still(seq)
    return {Sequences = {seq}, Fps = 30, Length = 1}
end

local function loop(seq)
    local anim = clip(seq)
    anim.Continue = true
    return anim
end

local function hold(length, base)
    return {Base = base or "Idle", Fps = 30, Length = length}
end

local function flash(self)
    self:DoParticle("MuzzleFlash", "muzzle")
end

local function eject(self)
    self:DoEjection("eject")
end

local RAISE = {{0, snd("mwc_iw4.raise")}, {0, snd("mwc_iw4.raise_layer")}}

local function finish(set)
    if set.Sprint_Loop then set.Sprint_Loop.NextSequence = "Sprint_Loop" end
    for _, name in ipairs({"Draw", "Equip", "Draw_Quick", "Draw_Empty", "Fire", "Fire_Last", "Fire_Ads", "Fire_Last_Ads", "Reload", "Reload_Empty", "Sprint_Out", "Rechamber", "Rechamber_Ads"}) do
        if set[name] then set[name].NextSequence = "Idle" end
    end
    set.Ads_In = hold(0.25)
    set.Ads_Out = hold(0.25)
    set.Jog_Out = hold(1)
    set.Jump = hold(1)
    set.Land = hold(1)
    set.Super_Sprint_In = {Base = "Sprint_In"}
    set.Super_Sprint_Loop = {Base = "Sprint_Loop"}
    set.Super_Sprint_Out = {Base = "Sprint_Out"}
    return set
end

SWEP.Animations = finish({
    Idle = loop("idle"),
    Inspect = still("idle"),
    Draw = clip("pullout", 0.75, {RAISE[1], RAISE[2]}),
    Equip = clip("first_time_pullout", 0.85, {RAISE[1], RAISE[2]}),
    Draw_Quick = clip("quick_pullout", 0.5, {RAISE[1], RAISE[2]}),
    Draw_Empty = clip("pullout", 0.75, {RAISE[1], RAISE[2]}),
    Holster = clip("putaway", 0.45),
    Holster_Quick = clip("quick_putaway", 0.25),
    Holster_Empty = clip("putaway", 0.45),
    Holster_Quick_Empty = clip("quick_putaway", 0.25),
    Sprint_In = clip("sprint_in", 0.3),
    Sprint_Loop = clip("sprint_loop", 0.7),
    Sprint_Out = clip("sprint_out", 0.3),
    Fire = clip("fire", nil, {{0, flash}, {0, eject}}),
    Fire_Ads = clip("ads_fire", nil, {{0, flash}, {0, eject}}),
    Reload = reload("reload", 2.0, 1.1, {
        {11, snd("mwc_iw4s.weap_m4carbine_clipout_plr")},
        {37, snd("mwc_iw4s.weap_m4carbine_clipin_plr")}
    }),
    Reload_Empty = reload("reload_empty", 2.35, 1.1, {
        {11, snd("mwc_iw4s.weap_m4carbine_clipout_plr")},
        {37, snd("mwc_iw4s.weap_m4carbine_clipin_plr")},
        {52, snd("mwc_iw4s.weap_m4carbine_chamber_close_plr")}
    })
})
