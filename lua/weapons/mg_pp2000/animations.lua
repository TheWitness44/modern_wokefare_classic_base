AddCSLuaFile()

local function snd(name)
    return function(self) self:DoSound(Sound(name)) end
end

local FRAMES = {
    pp2000_ads_fire = 5, pp2000_fire = 5, pp2000_fire_l = 5, pp2000_fire_r = 5, pp2000_first_time_pullout = 32,
    pp2000_idle = 0, pp2000_idle_l = 200, pp2000_idle_r = 200, pp2000_pullout = 25, pp2000_pullout_l = 25,
    pp2000_pullout_r = 25, pp2000_putaway = 25, pp2000_putaway_l = 25, pp2000_putaway_r = 25, pp2000_reload = 61,
    pp2000_reload_empty = 82, pp2000_reload_empty_l = 82, pp2000_reload_empty_r = 82, pp2000_reload_l = 61,
    pp2000_reload_r = 61, pp2000_sprint_in = 10, pp2000_sprint_in_l = 10, pp2000_sprint_in_r = 10,
    pp2000_sprint_loop = 30, pp2000_sprint_loop_l = 30, pp2000_sprint_loop_r = 30, pp2000_sprint_out = 10,
    pp2000_sprint_out_l = 10, pp2000_sprint_out_r = 10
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
    Idle = still("pp2000_idle"),
    Inspect = still("pp2000_idle"),
    Draw = clip("pp2000_pullout", 0.8, {RAISE[1], RAISE[2], {0, snd("mwc_iw4s.weap_pp2000_lift_plr")}}),
    Equip = clip("pp2000_first_time_pullout", 1.1, {{0, snd("mwc_iw4s.weap_pp2000_first_lift_plr")}}),
    Draw_Quick = clip("pp2000_pullout", 0.55, {RAISE[1], RAISE[2], {0, snd("mwc_iw4s.weap_pp2000_lift_plr")}}),
    Draw_Empty = clip("pp2000_pullout", 0.8, {RAISE[1], RAISE[2], {0, snd("mwc_iw4s.weap_pp2000_lift_plr")}}),
    Holster = clip("pp2000_putaway", 0.419),
    Holster_Quick = clip("pp2000_putaway", 0.25),
    Holster_Empty = clip("pp2000_putaway", 0.419),
    Holster_Quick_Empty = clip("pp2000_putaway", 0.25),
    Sprint_In = clip("pp2000_sprint_in", 0.3),
    Sprint_Loop = clip("pp2000_sprint_loop", 0.699),
    Sprint_Out = clip("pp2000_sprint_out", 0.3),
    Fire = clip("pp2000_fire", nil, {{0, flash}, {0, eject}}),
    Fire_Ads = clip("pp2000_ads_fire", nil, {{0, flash}, {0, eject}}),
    Reload = reload("pp2000_reload", 1.85, 1.25, {{0, snd("mwc_iw4s.weap_pp2000_lift_plr")}, {12, snd("mwc_iw4s.weap_pp2000_clipout_plr")}, {39, snd("mwc_iw4s.weap_pp2000_clipin_plr")}}),
    Reload_Empty = reload("pp2000_reload_empty", 2.5, 1.25, {{0, snd("mwc_iw4s.weap_pp2000_lift_plr")}, {11, snd("mwc_iw4s.weap_pp2000_clipout_plr")}, {39, snd("mwc_iw4s.weap_pp2000_clipin_plr")}, {59, snd("mwc_iw4s.weap_pp2000_chamber_plr")}})
})

SWEP.GhostsAnimationSets = {}
SWEP.GhostsAnimationSets.iw4_akimbo = finish({
    Idle = loop("pp2000_idle_r"),
    Inspect = still("pp2000_idle_r"),
    Draw = clip("pp2000_pullout_r", 0.8, {RAISE[1], RAISE[2]}),
    Equip = clip("pp2000_pullout_r", 1.1),
    Draw_Quick = clip("pp2000_pullout_r", 0.55, {RAISE[1], RAISE[2]}),
    Draw_Empty = clip("pp2000_pullout_r", 0.8, {RAISE[1], RAISE[2]}),
    Holster = clip("pp2000_putaway_r", 0.419),
    Holster_Quick = clip("pp2000_putaway_r", 0.25),
    Holster_Empty = clip("pp2000_putaway_r", 0.419),
    Holster_Quick_Empty = clip("pp2000_putaway_r", 0.25),
    Sprint_In = clip("pp2000_sprint_in_r", 0.3),
    Sprint_Loop = clip("pp2000_sprint_loop_r", 0.699),
    Sprint_Out = clip("pp2000_sprint_out_r", 0.3),
    Fire = clip("pp2000_fire_r", nil, {{0, flash}, {0, eject}}),
    Reload = reload("pp2000_reload_r", 1.85, 1.25, {{0, snd("mwc_iw4s.weap_pp2000_lift_plr")}, {12, snd("mwc_iw4s.weap_pp2000_clipout_plr")}, {39, snd("mwc_iw4s.weap_pp2000_clipin_plr")}}),
    Reload_Empty = reload("pp2000_reload_empty_r", 2.5, 1.25, {{0, snd("mwc_iw4s.weap_pp2000_lift_plr")}, {11, snd("mwc_iw4s.weap_pp2000_clipout_plr")}, {39, snd("mwc_iw4s.weap_pp2000_clipin_plr")}, {59, snd("mwc_iw4s.weap_pp2000_chamber_plr")}})
})

SWEP.AkimboLeft = {
    Fire = "pp2000_fire_l",
    Idle = "pp2000_idle_l",
    Reloads = {
        {Clip = "pp2000_reload_l", Frames = 61, Add = 1.25, Time = 1.85, Anim = "Reload", Marks = {{0, "mwc_iw4s.weap_pp2000_lift_plr"}, {12, "mwc_iw4s.weap_pp2000_clipout_plr"}, {39, "mwc_iw4s.weap_pp2000_clipin_plr"}}},
        {Clip = "pp2000_reload_empty_l", Frames = 82, Add = 1.25, Time = 2.5, Anim = "Reload_Empty", Marks = {{0, "mwc_iw4s.weap_pp2000_lift_plr"}, {11, "mwc_iw4s.weap_pp2000_clipout_plr"}, {39, "mwc_iw4s.weap_pp2000_clipin_plr"}, {59, "mwc_iw4s.weap_pp2000_chamber_plr"}}}
    },
    Shared = {
        pp2000_pullout_r = "pp2000_pullout_l",
        pp2000_putaway_r = "pp2000_putaway_l",
        pp2000_sprint_in_r = "pp2000_sprint_in_l",
        pp2000_sprint_loop_r = "pp2000_sprint_loop_l",
        pp2000_sprint_out_r = "pp2000_sprint_out_l"
    }
}
