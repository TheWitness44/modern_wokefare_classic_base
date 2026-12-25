AddCSLuaFile()

local function snd(name)
    return function(self) self:DoSound(Sound(name)) end
end

local FRAMES = {
    mp5_fire_l = 7, mp5_fire_r = 7, mp5_first_time_pullout_l = 40, mp5_first_time_pullout_r = 40,
    mp5_grip_ads_fire = 7, mp5_grip_fire = 7, mp5_grip_first_time_pullout = 40, mp5_grip_idle = 200,
    mp5_grip_pullout = 25, mp5_grip_putaway = 25, mp5_grip_reload = 75, mp5_grip_reload_empty = 90,
    mp5_grip_sprint_in = 10, mp5_grip_sprint_loop = 30, mp5_grip_sprint_out = 10, mp5_idle_l = 200,
    mp5_idle_r = 200, mp5_pullout_l = 25, mp5_pullout_r = 25, mp5_putaway_l = 25, mp5_putaway_r = 25,
    mp5_reload_empty_l = 90, mp5_reload_empty_r = 90, mp5_reload_l = 75, mp5_reload_r = 75, mp5_sprint_in_l = 10,
    mp5_sprint_in_r = 10, mp5_sprint_loop_l = 30, mp5_sprint_loop_r = 30, mp5_sprint_out_l = 10,
    mp5_sprint_out_r = 10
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
    Idle = loop("mp5_grip_idle"),
    Inspect = still("mp5_grip_idle"),
    Draw = clip("mp5_grip_pullout", 0.829, {RAISE[1], RAISE[2], {0, snd("mwc_iw4s.weap_mp5k_lift_plr")}}),
    Equip = clip("mp5_grip_first_time_pullout", 1.1, {{0, snd("mwc_iw4s.weap_mp5k_lift_plr")}, {17, snd("mwc_iw4s.weap_mp5k_hit_plr")}}),
    Draw_Quick = clip("mp5_grip_pullout", 0.75, {RAISE[1], RAISE[2], {0, snd("mwc_iw4s.weap_mp5k_lift_plr")}}),
    Draw_Empty = clip("mp5_grip_pullout", 0.829, {RAISE[1], RAISE[2], {0, snd("mwc_iw4s.weap_mp5k_lift_plr")}}),
    Holster = clip("mp5_grip_putaway", 0.5),
    Holster_Quick = clip("mp5_grip_putaway", 0.25),
    Holster_Empty = clip("mp5_grip_putaway", 0.5),
    Holster_Quick_Empty = clip("mp5_grip_putaway", 0.25),
    Sprint_In = clip("mp5_grip_sprint_in", 0.3),
    Sprint_Loop = clip("mp5_grip_sprint_loop", 0.699),
    Sprint_Out = clip("mp5_grip_sprint_out", 0.3),
    Fire = clip("mp5_grip_fire", nil, {{0, flash}, {0, eject}}),
    Fire_Ads = clip("mp5_grip_ads_fire", nil, {{0, flash}, {0, eject}}),
    Reload = reload("mp5_grip_reload", 2.529, 1.769, {{0, snd("mwc_iw4s.weap_mp5k_lift_plr")}, {15, snd("mwc_iw4s.weap_mp5k_clipout_plr")}, {52, snd("mwc_iw4s.weap_mp5k_clipin_plr")}}),
    Reload_Empty = reload("mp5_grip_reload_empty", 3.029, 1.769, {{0, snd("mwc_iw4s.weap_mp5k_lift_plr")}, {15, snd("mwc_iw4s.weap_mp5k_clipout_plr")}, {52, snd("mwc_iw4s.weap_mp5k_clipin_plr")}, {68, snd("mwc_iw4s.weap_mp5k_chamber_plr")}})
})

SWEP.GhostsAnimationSets = {}
SWEP.GhostsAnimationSets.iw4_akimbo = finish({
    Idle = loop("mp5_idle_r"),
    Inspect = still("mp5_idle_r"),
    Draw = clip("mp5_pullout_r", 0.829, {RAISE[1], RAISE[2], {0, snd("mwc_iw4s.weap_mp5k_lift_plr")}}),
    Equip = clip("mp5_first_time_pullout_r", 1.1, {{0, snd("mwc_iw4s.weap_mp5k_lift_plr")}}),
    Draw_Quick = clip("mp5_pullout_r", 0.75, {RAISE[1], RAISE[2], {0, snd("mwc_iw4s.weap_mp5k_lift_plr")}}),
    Draw_Empty = clip("mp5_pullout_r", 0.829, {RAISE[1], RAISE[2], {0, snd("mwc_iw4s.weap_mp5k_lift_plr")}}),
    Holster = clip("mp5_putaway_r", 0.5),
    Holster_Quick = clip("mp5_putaway_r", 0.25),
    Holster_Empty = clip("mp5_putaway_r", 0.5),
    Holster_Quick_Empty = clip("mp5_putaway_r", 0.25),
    Sprint_In = clip("mp5_sprint_in_r", 0.3),
    Sprint_Loop = clip("mp5_sprint_loop_r", 0.699),
    Sprint_Out = clip("mp5_sprint_out_r", 0.3),
    Fire = clip("mp5_fire_r", nil, {{0, flash}, {0, eject}}),
    Reload = reload("mp5_reload_r", 2.529, 1.769, {{0, snd("mwc_iw4s.weap_mp5k_lift_plr")}, {28, snd("mwc_iw4s.weap_mp5k_clipout_plr")}, {52, snd("mwc_iw4s.weap_mp5k_clipin_plr")}}),
    Reload_Empty = reload("mp5_reload_empty_r", 3.029, 1.769, {{0, snd("mwc_iw4s.weap_mp5k_lift_plr")}, {23, snd("mwc_iw4s.weap_mp5k_clipout_plr")}, {52, snd("mwc_iw4s.weap_mp5k_clipin_plr")}, {65, snd("mwc_iw4s.weap_mp5k_chamber_plr")}})
})

SWEP.AkimboLeft = {
    Fire = "mp5_fire_l",
    Idle = "mp5_idle_l",
    Reloads = {
        {Clip = "mp5_reload_l", Frames = 75, Add = 1.769, Time = 2.529, Anim = "Reload", Marks = {{28, "mwc_iw4s.weap_mp5k_clipout_plr"}, {52, "mwc_iw4s.weap_mp5k_clipin_plr"}}},
        {Clip = "mp5_reload_empty_l", Frames = 90, Add = 1.769, Time = 3.029, Anim = "Reload_Empty", Marks = {{0, "mwc_iw4s.weap_mp5k_lift_plr"}, {23, "mwc_iw4s.weap_mp5k_clipout_plr"}, {52, "mwc_iw4s.weap_mp5k_clipin_plr"}, {63, "mwc_iw4s.weap_mp5k_chamber_plr"}}}
    },
    Shared = {
        mp5_pullout_r = "mp5_pullout_l",
        mp5_putaway_r = "mp5_putaway_l",
        mp5_first_time_pullout_r = "mp5_first_time_pullout_l",
        mp5_sprint_in_r = "mp5_sprint_in_l",
        mp5_sprint_loop_r = "mp5_sprint_loop_l",
        mp5_sprint_out_r = "mp5_sprint_out_l"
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
    attachSwitchAnims(SWEP.Animations, "mp5_grip_")
end
-- END_MW3_SWITCH_ANIMS
