AddCSLuaFile()

local function snd(name)
    return function(self) self:DoSound(Sound(name)) end
end

local FRAMES = {
    p90_ads_fire = 5, p90_fire = 5, p90_fire_l = 5, p90_fire_r = 5, p90_first_time_pullout = 34,
    p90_first_time_pullout_l = 34, p90_first_time_pullout_r = 34, p90_idle = 200, p90_idle_l = 200,
    p90_idle_r = 200, p90_pullout = 25, p90_pullout_l = 25, p90_pullout_r = 25, p90_putaway = 23,
    p90_putaway_l = 23, p90_putaway_r = 23, p90_quick_putaway = 8, p90_reload = 93, p90_reload_empty = 109,
    p90_reload_empty_l = 109, p90_reload_empty_r = 109, p90_reload_l = 93, p90_reload_r = 93, p90_sprint_in = 10,
    p90_sprint_in_l = 10, p90_sprint_in_r = 10, p90_sprint_loop = 30, p90_sprint_loop_l = 30,
    p90_sprint_loop_r = 30, p90_sprint_out = 10, p90_sprint_out_l = 10, p90_sprint_out_r = 10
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
    Idle = loop("p90_idle"),
    Inspect = still("p90_idle"),
    Draw = clip("p90_pullout", 0.759, {RAISE[1], RAISE[2]}),
    Equip = clip("p90_first_time_pullout", 1.1, {{0, snd("mwc_iw4s.weap_p90_first_lift_plr")}, {14, snd("mwc_iw4s.weap_p90_first_chamber_plr")}}),
    Draw_Quick = clip("p90_pullout", 0.75, {RAISE[1], RAISE[2]}),
    Draw_Empty = clip("p90_pullout", 0.759, {RAISE[1], RAISE[2]}),
    Holster = clip("p90_putaway", 0.8),
    Holster_Quick = clip("p90_quick_putaway", 0.25),
    Holster_Empty = clip("p90_putaway", 0.699),
    Holster_Quick_Empty = clip("p90_putaway", 0.25),
    Sprint_In = clip("p90_sprint_in", 0.3),
    Sprint_Loop = clip("p90_sprint_loop", 0.699),
    Sprint_Out = clip("p90_sprint_out", 0.3),
    Fire = clip("p90_fire", nil, {{0, flash}, {0, eject}}),
    Fire_Ads = clip("p90_ads_fire", nil, {{0, flash}, {0, eject}}),
    Reload = reload("p90_reload", 2.759, 1.769, {{0, snd("mwc_iw4s.weap_p90_lift_plr")}, {14, snd("mwc_iw4s.weap_p90_clipout_plr")}, {52, snd("mwc_iw4s.weap_p90_clipin_plr")}, {67, snd("mwc_iw4s.weap_p90_hit_plr")}}),
    Reload_Empty = reload("p90_reload_empty", 3.5, 1.769, {{0, snd("mwc_iw4s.weap_p90_lift_plr")}, {14, snd("mwc_iw4s.weap_p90_clipout_plr")}, {51, snd("mwc_iw4s.weap_p90_clipin_plr")}, {67, snd("mwc_iw4s.weap_p90_hit_plr")}, {90, snd("mwc_iw4s.weap_p90_chamber_plr")}})
})

SWEP.GhostsAnimationSets = {}
SWEP.GhostsAnimationSets.iw4_akimbo = finish({
    Idle = loop("p90_idle_r"),
    Inspect = still("p90_idle_r"),
    Draw = clip("p90_pullout_r", 0.759, {RAISE[1], RAISE[2]}),
    Equip = clip("p90_first_time_pullout_r", 1.1),
    Draw_Quick = clip("p90_pullout_r", 0.75, {RAISE[1], RAISE[2]}),
    Draw_Empty = clip("p90_pullout_r", 0.759, {RAISE[1], RAISE[2]}),
    Holster = clip("p90_putaway_r", 0.8),
    Holster_Quick = clip("p90_putaway_r", 0.25),
    Holster_Empty = clip("p90_putaway_r", 0.699),
    Holster_Quick_Empty = clip("p90_putaway_r", 0.25),
    Sprint_In = clip("p90_sprint_in_r", 0.3),
    Sprint_Loop = clip("p90_sprint_loop_r", 0.699),
    Sprint_Out = clip("p90_sprint_out_r", 0.3),
    Fire = clip("p90_fire_r", nil, {{0, flash}, {0, eject}}),
    Reload = reload("p90_reload_r", 2.759, 1.769, {{0, snd("mwc_iw4s.weap_p90_lift_plr")}, {25, snd("mwc_iw4s.weap_p90_clipout_plr")}, {52, snd("mwc_iw4s.weap_p90_clipin_plr")}, {67, snd("mwc_iw4s.weap_p90_hit_plr")}}),
    Reload_Empty = reload("p90_reload_empty_r", 3.5, 1.769, {{0, snd("mwc_iw4s.weap_p90_lift_plr")}, {35, snd("mwc_iw4s.weap_p90_clipout_plr")}, {51, snd("mwc_iw4s.weap_p90_clipin_plr")}, {67, snd("mwc_iw4s.weap_p90_hit_plr")}, {80, snd("mwc_iw4s.weap_p90_chamber_plr")}})
})

SWEP.AkimboLeft = {
    Fire = "p90_fire_l",
    Idle = "p90_idle_l",
    Reloads = {
        {Clip = "p90_reload_l", Frames = 93, Add = 1.769, Time = 2.759, Anim = "Reload", Marks = {{0, "mwc_iw4s.weap_p90_lift_plr"}, {25, "mwc_iw4s.weap_p90_clipout_plr"}, {52, "mwc_iw4s.weap_p90_clipin_plr"}, {67, "mwc_iw4s.weap_p90_hit_plr"}}},
        {Clip = "p90_reload_empty_l", Frames = 109, Add = 1.769, Time = 3.5, Anim = "Reload_Empty", Marks = {{0, "mwc_iw4s.weap_p90_lift_plr"}, {35, "mwc_iw4s.weap_p90_clipout_plr"}, {51, "mwc_iw4s.weap_p90_clipin_plr"}, {67, "mwc_iw4s.weap_p90_hit_plr"}, {80, "mwc_iw4s.weap_p90_chamber_plr"}}}
    },
    Shared = {
        p90_pullout_r = "p90_pullout_l",
        p90_putaway_r = "p90_putaway_l",
        p90_first_time_pullout_r = "p90_first_time_pullout_l",
        p90_sprint_in_r = "p90_sprint_in_l",
        p90_sprint_loop_r = "p90_sprint_loop_l",
        p90_sprint_out_r = "p90_sprint_out_l"
    }
}

-- BEGIN_MW3_SWITCH_ANIMS
do
    local function mw3Switch(seq, frames, marks)
        local events = {}
        for _, mark in ipairs(marks or {}) do
            table.insert(events, {Time = mark[1] / 30, Callback = snd(mark[2])})
        end
        return {Sequences = {seq}, Fps = 30, Length = frames / 30, NextSequence = "Idle", Events = events}
    end
    local function attachSwitchAnims(tbl, pfx)
        if not tbl then return end
        tbl.Hybrid_Scope_Up = mw3Switch(pfx .. "hybrid_scope_up", 44, {{0, "mwc_iw5.nt.weap_hybrid_flip_scope_lift_plr"}, {20, "mwc_iw5.nt.weap_hybrid_flip_scope_on_plr"}})
        tbl.Hybrid_Scope_Down = mw3Switch(pfx .. "hybrid_scope_down", 33, {{0, "mwc_iw5.nt.weap_hybrid_flip_scope_lift_plr"}, {11, "mwc_iw5.nt.weap_hybrid_flip_scope_off_plr"}})
        tbl.Hamr_Switch_On = mw3Switch(pfx .. "hamr_reflex_switch_on", 39, {{0, "mwc_iw5.nt.weap_hybrid_scope_lift_plr"}, {12, "mwc_iw5.nt.weap_hybrid_scope_on_plr"}})
        tbl.Hamr_Switch_Off = mw3Switch(pfx .. "hamr_reflex_switch_off", 39, {{0, "mwc_iw5.nt.weap_hybrid_scope_lift_plr"}, {12, "mwc_iw5.nt.weap_hybrid_scope_off_plr"}})
    end
    attachSwitchAnims(SWEP.Animations, "p90_")
end
-- END_MW3_SWITCH_ANIMS
