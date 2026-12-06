AddCSLuaFile()

local function snd(name)
    return function(self) self:DoSound(Sound(name)) end
end

local FRAMES = {
    glock_ads_fire = 5, glock_akimbo_fire_l = 5, glock_akimbo_fire_r = 5, glock_akimbo_idle_l = 200,
    glock_akimbo_idle_r = 200, glock_akimbo_pullout_l = 25, glock_akimbo_pullout_r = 25,
    glock_akimbo_putaway_l = 25, glock_akimbo_putaway_r = 25, glock_akimbo_reload_empty_l = 88,
    glock_akimbo_reload_empty_r = 88, glock_akimbo_reload_l = 69, glock_akimbo_reload_r = 69,
    glock_akimbo_sprint_in_l = 10, glock_akimbo_sprint_in_r = 10, glock_akimbo_sprint_loop_l = 30,
    glock_akimbo_sprint_loop_r = 30, glock_akimbo_sprint_out_l = 10, glock_akimbo_sprint_out_r = 10, glock_fire = 5,
    glock_idle = 200, glock_pullout = 25, glock_putaway = 25, glock_reload = 69, glock_reload_empty = 88,
    glock_sprint_in = 10, glock_sprint_loop = 30, glock_sprint_out = 10
}

local function secs(seq)
    return FRAMES[seq] / 30
end

local function clip(seq, length, marks)
    local natural = secs(seq)
    local events = {}
    for _, mark in ipairs(marks or {}) do
        table.insert(events, {Time = mark[1] / 30, Callback = mark[2]})
    end
    return {Sequences = {seq}, Fps = 30 * natural / (length or natural), Length = natural, Events = events}
end

local function reload(seq, length, add, marks)
    local animation = clip(seq, length, marks)
    animation.MagLength = math.min(length, add > 0 and add or length) * animation.Fps / 30
    return animation
end

local function segment(seq, length, add, marks)
    local animation = clip(seq, length, marks)
    if add ~= nil and add > 0 then animation.MagLength = math.min(length, add) * animation.Fps / 30 end
    return animation
end

local function still(seq)
    return {Sequences = {seq}, Fps = 30, Length = 1}
end

local function loop(seq)
    local animation = clip(seq)
    animation.Continue = true
    return animation
end

local function hold(length, base)
    return {Base = base or "Idle", Fps = 30, Length = length}
end

local function thenPlay(anim, name)
    anim.NextSequence = name
    return anim
end

local function flash(self)
    self:DoParticle("MuzzleFlash", "muzzle")
end

local function eject(self)
    self:DoEjection("eject")
end

local function rechamber(seq, gate, marks)
    local animation = clip(seq, nil, marks)
    animation.Length = gate
    return animation
end

local function pump(self)
    if self:HasFlag("UsingUnderbarrel") and self:Clip2() > 0 then
        self:PlayUnderbarrelAnimation("Underbarrel_Rechamber")
    end
end

local RAISE = {{0, snd("mwc_iw4.raise")}, {0, snd("mwc_iw4.raise_layer")}}

local function finish(set, idle)
    if set.Sprint_Loop then set.Sprint_Loop.NextSequence = "Sprint_Loop" end
    for _, name in ipairs({"Draw", "Equip", "Draw_Quick", "Draw_Empty", "Fire", "Fire_Last", "Fire_Ads", "Fire_Last_Ads", "Reload", "Reload_Empty", "Sprint_Out", "Rechamber", "Rechamber_Ads"}) do
        if set[name] then set[name].NextSequence = "Idle" end
    end
    set.Ads_In = hold(0.2)
    set.Ads_Out = hold(0.2)
    set.Jog_Out = hold(1)
    set.Jump = hold(1)
    set.Land = hold(1)
    set.Super_Sprint_In = {Base = "Sprint_In"}
    set.Super_Sprint_Loop = {Base = "Sprint_Loop"}
    set.Super_Sprint_Out = {Base = "Sprint_Out"}
    return set
end

SWEP.Animations = finish({
    Idle = loop("glock_idle"),
    Inspect = still("glock_idle"),
    Draw = clip("glock_pullout", 0.55, {RAISE[1], RAISE[2]}),
    Equip = clip("glock_pullout", 0.25),
    Draw_Quick = clip("glock_pullout", 0.25, {RAISE[1], RAISE[2]}),
    Draw_Empty = clip("glock_pullout", 0.25, {RAISE[1], RAISE[2]}),
    Holster = clip("glock_putaway", 0.5),
    Holster_Quick = clip("glock_putaway", 0.25),
    Holster_Empty = clip("glock_putaway", 0.5),
    Holster_Quick_Empty = clip("glock_putaway", 0.25),
    Sprint_In = clip("glock_sprint_in", 0.3),
    Sprint_Loop = clip("glock_sprint_loop", 0.699),
    Sprint_Out = clip("glock_sprint_out", 0.3),
    Fire = clip("glock_fire", nil, {{0, flash}, {0, eject}}),
    Fire_Ads = clip("glock_ads_fire", nil, {{0, flash}, {0, eject}}),
    Reload = reload("glock_reload", 2.299, 1.83, {{0, snd("mwc_iw4s.weap_glock_lift_plr")}, {13, snd("mwc_iw4s.weap_glock_clipout_plr")}, {51, snd("mwc_iw4s.weap_glock_clipin_plr")}}),
    Reload_Empty = reload("glock_reload_empty", 2.759, 1.83, {{0, snd("mwc_iw4s.weap_glock_lift_plr")}, {12, snd("mwc_iw4s.weap_glock_clipout_plr")}, {51, snd("mwc_iw4s.weap_glock_clipin_plr")}, {68, snd("mwc_iw4s.weap_glock_chamber_plr")}})
})

SWEP.GhostsAnimationSets = {}
SWEP.GhostsAnimationSets.iw4_akimbo = finish({
    Idle = loop("glock_akimbo_idle_r"),
    Inspect = still("glock_akimbo_idle_r"),
    Draw = clip("glock_akimbo_pullout_r", 0.55, {RAISE[1], RAISE[2]}),
    Equip = clip("glock_akimbo_pullout_r", 0.25),
    Draw_Quick = clip("glock_akimbo_pullout_r", 0.25, {RAISE[1], RAISE[2]}),
    Draw_Empty = clip("glock_akimbo_pullout_r", 0.25, {RAISE[1], RAISE[2]}),
    Holster = clip("glock_akimbo_putaway_r", 0.5),
    Holster_Quick = clip("glock_akimbo_putaway_r", 0.25),
    Holster_Empty = clip("glock_akimbo_putaway_r", 0.5),
    Holster_Quick_Empty = clip("glock_akimbo_putaway_r", 0.25),
    Sprint_In = clip("glock_akimbo_sprint_in_r", 0.3),
    Sprint_Loop = clip("glock_akimbo_sprint_loop_r", 0.699),
    Sprint_Out = clip("glock_akimbo_sprint_out_r", 0.3),
    Fire = clip("glock_akimbo_fire_r", nil, {{0, flash}, {0, eject}}),
    Reload = reload("glock_akimbo_reload_r", 2.299, 1.83, {{0, snd("mwc_iw4s.weap_glock_lift_plr")}, {13, snd("mwc_iw4s.weap_glock_clipout_plr")}, {49, snd("mwc_iw4s.weap_glock_clipin_plr")}}),
    Reload_Empty = reload("glock_akimbo_reload_empty_r", 2.759, 1.83, {{0, snd("mwc_iw4s.weap_glock_lift_plr")}, {12, snd("mwc_iw4s.weap_glock_clipout_plr")}, {49, snd("mwc_iw4s.weap_glock_clipin_plr")}, {68, snd("mwc_iw4s.weap_glock_chamber_plr")}})
})

SWEP.AkimboLeft = {
    Fire = "glock_akimbo_fire_l",
    Idle = "glock_akimbo_idle_l",
    Reloads = {
        {Clip = "glock_akimbo_reload_l", Frames = 69, Add = 1.83, Time = 2.299, Anim = "Reload", Marks = {{0, "mwc_iw4s.weap_glock_lift_plr"}, {13, "mwc_iw4s.weap_glock_clipout_plr"}, {49, "mwc_iw4s.weap_glock_clipin_plr"}}},
        {Clip = "glock_akimbo_reload_empty_l", Frames = 88, Add = 1.83, Time = 2.759, Anim = "Reload_Empty", Marks = {{0, "mwc_iw4s.weap_glock_lift_plr"}, {12, "mwc_iw4s.weap_glock_clipout_plr"}, {49, "mwc_iw4s.weap_glock_clipin_plr"}, {68, "mwc_iw4s.weap_glock_chamber_plr"}}}
    },
    Shared = {
        glock_akimbo_pullout_r = "glock_akimbo_pullout_l",
        glock_akimbo_putaway_r = "glock_akimbo_putaway_l",
        glock_akimbo_sprint_in_r = "glock_akimbo_sprint_in_l",
        glock_akimbo_sprint_loop_r = "glock_akimbo_sprint_loop_l",
        glock_akimbo_sprint_out_r = "glock_akimbo_sprint_out_l"
    }
}
