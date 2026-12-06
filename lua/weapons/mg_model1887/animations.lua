AddCSLuaFile()

local function snd(name)
    return function(self) self:DoSound(Sound(name)) end
end

local FRAMES = {
    model1887_ads_fire = 12, model1887_ads_rechamber = 35, model1887_akimbo_fire_l = 12,
    model1887_akimbo_fire_r = 12, model1887_akimbo_first_time_pullout_l = 47,
    model1887_akimbo_first_time_pullout_r = 47, model1887_akimbo_idle_l = 0, model1887_akimbo_idle_r = 0,
    model1887_akimbo_pullout_l = 25, model1887_akimbo_pullout_r = 25, model1887_akimbo_putaway_l = 25,
    model1887_akimbo_putaway_r = 25, model1887_akimbo_rechamber_l = 35, model1887_akimbo_rechamber_r = 35,
    model1887_akimbo_reload_end_l = 41, model1887_akimbo_reload_end_r = 41, model1887_akimbo_reload_loop_l = 0,
    model1887_akimbo_reload_loop_r = 33, model1887_akimbo_reload_start_l = 59, model1887_akimbo_reload_start_r = 59,
    model1887_akimbo_sprint_in_l = 10, model1887_akimbo_sprint_in_r = 10, model1887_akimbo_sprint_loop_l = 30,
    model1887_akimbo_sprint_loop_r = 30, model1887_akimbo_sprint_out_l = 10, model1887_akimbo_sprint_out_r = 10,
    model1887_fire = 12, model1887_first_time_pullout = 47, model1887_idle = 0, model1887_pullout = 25,
    model1887_putaway = 25, model1887_rechamber = 35, model1887_reload_end = 41, model1887_reload_loop = 33,
    model1887_reload_start = 59, model1887_sprint_in = 10, model1887_sprint_loop = 30, model1887_sprint_out = 10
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
    Idle = still("model1887_idle"),
    Inspect = still("model1887_idle"),
    Draw = clip("model1887_pullout", 0.829, {RAISE[1], RAISE[2]}),
    Equip = clip("model1887_first_time_pullout", 1.559, {{0, snd("mwc_iw4s.weap_m1887_lift_plr")}, {12, snd("mwc_iw4s.weap_m1887_open_plr")}, {24, snd("mwc_iw4s.weap_m1887_close_plr")}}),
    Draw_Quick = clip("model1887_pullout", 0.75, {RAISE[1], RAISE[2]}),
    Draw_Empty = clip("model1887_pullout", 0.829, {RAISE[1], RAISE[2]}),
    Holster = clip("model1887_putaway", 0.75),
    Holster_Quick = clip("model1887_putaway", 0.25),
    Holster_Empty = clip("model1887_putaway", 0.75),
    Holster_Quick_Empty = clip("model1887_putaway", 0.25),
    Sprint_In = clip("model1887_sprint_in", 0.3),
    Sprint_Loop = clip("model1887_sprint_loop", 0.699),
    Sprint_Out = clip("model1887_sprint_out", 0.3),
    Fire = clip("model1887_fire", nil, {{0, flash}}),
    Fire_Ads = clip("model1887_ads_fire", nil, {{0, flash}}),
    Rechamber = rechamber("model1887_rechamber", 1, {{6, eject}, {0, snd("mwc_iw4s.weap_m1887_lift_plr")}, {6, snd("mwc_iw4s.weap_m1887_open_plr")}, {16, snd("mwc_iw4s.weap_m1887_close_plr")}}),
    Rechamber_Ads = rechamber("model1887_ads_rechamber", 1, {{6, eject}, {0, snd("mwc_iw4s.weap_m1887_lift_plr")}, {6, snd("mwc_iw4s.weap_m1887_open_plr")}, {16, snd("mwc_iw4s.weap_m1887_close_plr")}}),
    Reload_Start = segment("model1887_reload_start", 1.5, 1.45, {{0, snd("mwc_iw4s.weap_m1887_lift_plr")}, {8, snd("mwc_iw4s.weap_m1887_open_plr")}, {53, snd("mwc_iw4s.weap_m1887_loop_plr")}}),
    Reload_Loop = segment("model1887_reload_loop", 0.85, 0.6, {{27, snd("mwc_iw4s.weap_m1887_loop_plr")}}),
    Reload_End = segment("model1887_reload_end", 1.25, nil, {{15, snd("mwc_iw4s.weap_m1887_close_plr")}})
})

SWEP.IW4SegmentedReload = {
    Start = {Time = 1.5, Add = 1.45},
    Loop = {Time = 0.85, Add = 0.6},
    End = {Time = 1.25}
}

SWEP.GhostsAnimationSets = {}
SWEP.GhostsAnimationSets.iw4_akimbo = finish({
    Idle = still("model1887_akimbo_idle_r"),
    Inspect = still("model1887_akimbo_idle_r"),
    Draw = clip("model1887_akimbo_pullout_r", 0.829, {RAISE[1], RAISE[2]}),
    Equip = clip("model1887_akimbo_first_time_pullout_r", 1.559, {{0, snd("mwc_iw4s.weap_m1887_lift_plr")}, {7, snd("mwc_iw4s.weap_m1887_open_plr")}, {23, snd("mwc_iw4s.weap_m1887_close_plr")}}),
    Draw_Quick = clip("model1887_akimbo_pullout_r", 0.75, {RAISE[1], RAISE[2]}),
    Draw_Empty = clip("model1887_akimbo_pullout_r", 0.829, {RAISE[1], RAISE[2]}),
    Holster = clip("model1887_akimbo_putaway_r", 0.75),
    Holster_Quick = clip("model1887_akimbo_putaway_r", 0.25),
    Holster_Empty = clip("model1887_akimbo_putaway_r", 0.75),
    Holster_Quick_Empty = clip("model1887_akimbo_putaway_r", 0.25),
    Sprint_In = clip("model1887_akimbo_sprint_in_r", 0.3),
    Sprint_Loop = clip("model1887_akimbo_sprint_loop_r", 0.699),
    Sprint_Out = clip("model1887_akimbo_sprint_out_r", 0.3),
    Fire = clip("model1887_akimbo_fire_r", nil, {{0, flash}}),
    Rechamber = rechamber("model1887_akimbo_rechamber_r", 1, {{6, eject}, {0, snd("mwc_iw4s.weap_m1887_lift_plr")}, {6, snd("mwc_iw4s.weap_m1887_open_plr")}, {16, snd("mwc_iw4s.weap_m1887_close_plr")}}),
    Reload_Start = segment("model1887_akimbo_reload_start_r", 1.5, 1.45, {{0, snd("mwc_iw4s.weap_m1887_lift_plr")}, {14, snd("mwc_iw4s.weap_m1887_open_plr")}, {54, snd("mwc_iw4s.weap_m1887_loop_plr")}}),
    Reload_Loop = segment("model1887_akimbo_reload_loop_r", 0.85, 0.6, {{18, snd("mwc_iw4s.weap_m1887_loop_plr")}}),
    Reload_End = segment("model1887_akimbo_reload_end_r", 1.25, nil, {{15, snd("mwc_iw4s.weap_m1887_close_plr")}})
})

SWEP.AkimboLeft = {
    Fire = "model1887_akimbo_fire_l",
    Idle = "model1887_akimbo_idle_l",
    Rechamber = {Clip = "model1887_akimbo_rechamber_l", Frames = 35, Gate = 1, Eject = 6, Marks = {{0, "mwc_iw4s.weap_m1887_lift_plr"}, {6, "mwc_iw4s.weap_m1887_open_plr"}, {16, "mwc_iw4s.weap_m1887_close_plr"}}},
    Segmented = {
        Start = {Clip = "model1887_akimbo_reload_start_l", Frames = 59, Time = 1.5, Add = 1.45, Marks = {{0, "mwc_iw4s.weap_m1887_lift_plr"}, {14, "mwc_iw4s.weap_m1887_open_plr"}, {54, "mwc_iw4s.weap_m1887_loop_plr"}}},
        Loop = {Clip = "model1887_akimbo_reload_loop_l", Frames = 33, Time = 0.85, Add = 0.6, Marks = {{18, "mwc_iw4s.weap_m1887_loop_plr"}}},
        End = {Clip = "model1887_akimbo_reload_end_l", Frames = 41, Time = 1.25, Marks = {{15, "mwc_iw4s.weap_m1887_close_plr"}}}
    },
    Shared = {
        model1887_akimbo_pullout_r = "model1887_akimbo_pullout_l",
        model1887_akimbo_putaway_r = "model1887_akimbo_putaway_l",
        model1887_akimbo_first_time_pullout_r = "model1887_akimbo_first_time_pullout_l",
        model1887_akimbo_sprint_in_r = "model1887_akimbo_sprint_in_l",
        model1887_akimbo_sprint_loop_r = "model1887_akimbo_sprint_loop_l",
        model1887_akimbo_sprint_out_r = "model1887_akimbo_sprint_out_l"
    }
}
