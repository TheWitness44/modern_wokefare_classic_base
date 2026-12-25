AddCSLuaFile()

local function snd(name)
    return function(self) self:DoSound(Sound(name)) end
end

local FRAMES = {
    ump45_akimbo_l_fire = 5, ump45_akimbo_l_idle = 0, ump45_akimbo_l_pullout = 25, ump45_akimbo_l_putaway = 22,
    ump45_akimbo_l_reload = 78, ump45_akimbo_l_reload_empty = 95, ump45_akimbo_l_sprint_in = 10,
    ump45_akimbo_l_sprint_loop = 30, ump45_akimbo_l_sprint_out = 10, ump45_akimbo_r_fire = 5,
    ump45_akimbo_r_idle = 0, ump45_akimbo_r_pullout = 19, ump45_akimbo_r_putaway = 23, ump45_akimbo_r_reload = 78,
    ump45_akimbo_r_reload_empty = 95, ump45_akimbo_r_sprint_in = 10, ump45_akimbo_r_sprint_loop = 30,
    ump45_akimbo_r_sprint_out = 10, ump45_fire = 4, ump45_fire_ads = 5, ump45_idle = 0, ump45_pullout = 25,
    ump45_putaway = 23, ump45_reload = 75, ump45_reload_empty = 91, ump45_sprint_in = 10, ump45_sprint_loop = 30,
    ump45_sprint_out = 10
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
    Idle = still("ump45_idle"),
    Inspect = still("ump45_idle"),
    Draw = clip("ump45_pullout", 0.759, {RAISE[1], RAISE[2]}),
    Equip = clip("ump45_pullout", 0.759),
    Draw_Quick = clip("ump45_pullout", 0.55, {RAISE[1], RAISE[2]}),
    Draw_Empty = clip("ump45_pullout", 0.5, {RAISE[1], RAISE[2]}),
    Holster = clip("ump45_putaway", 0.8),
    Holster_Quick = clip("ump45_putaway", 0.25),
    Holster_Empty = clip("ump45_putaway", 0.5),
    Holster_Quick_Empty = clip("ump45_putaway", 0.25),
    Sprint_In = clip("ump45_sprint_in", 0.3),
    Sprint_Loop = clip("ump45_sprint_loop", 0.699),
    Sprint_Out = clip("ump45_sprint_out", 0.3),
    Fire = clip("ump45_fire", nil, {{0, flash}, {0, eject}}),
    Fire_Ads = clip("ump45_fire_ads", nil, {{0, flash}, {0, eject}}),
    Reload = reload("ump45_reload", 2.5, 1.799, {{0, snd("mwc_iw4s.weap_ump45_lift_plr")}, {15, snd("mwc_iw4s.weap_ump45_clipout_plr")}, {54, snd("mwc_iw4s.weap_ump45_clipin_plr")}}),
    Reload_Empty = reload("ump45_reload_empty", 3.029, 1.799, {{0, snd("mwc_iw4s.weap_ump45_lift_plr")}, {20, snd("mwc_iw4s.weap_ump45_clipout_plr")}, {52, snd("mwc_iw4s.weap_ump45_clipin_plr")}, {68, snd("mwc_iw4s.weap_ump45_chamber_plr")}})
})

SWEP.GhostsAnimationSets = {}
SWEP.GhostsAnimationSets.iw4_akimbo = finish({
    Idle = still("ump45_akimbo_r_idle"),
    Inspect = still("ump45_akimbo_r_idle"),
    Draw = clip("ump45_akimbo_r_pullout", 0.759, {RAISE[1], RAISE[2]}),
    Equip = clip("ump45_akimbo_r_pullout", 0.759),
    Draw_Quick = clip("ump45_akimbo_r_pullout", 0.55, {RAISE[1], RAISE[2]}),
    Draw_Empty = clip("ump45_akimbo_r_pullout", 0.5, {RAISE[1], RAISE[2]}),
    Holster = clip("ump45_akimbo_r_putaway", 0.8),
    Holster_Quick = clip("ump45_akimbo_r_putaway", 0.25),
    Holster_Empty = clip("ump45_akimbo_r_putaway", 0.5),
    Holster_Quick_Empty = clip("ump45_akimbo_r_putaway", 0.25),
    Sprint_In = clip("ump45_akimbo_r_sprint_in", 0.3),
    Sprint_Loop = clip("ump45_akimbo_r_sprint_loop", 0.699),
    Sprint_Out = clip("ump45_akimbo_r_sprint_out", 0.3),
    Fire = clip("ump45_akimbo_r_fire", nil, {{0, flash}, {0, eject}}),
    Reload = reload("ump45_akimbo_r_reload", 2.5, 1.799, {{0, snd("mwc_iw4s.weap_ump45_lift_plr")}, {7, snd("mwc_iw4s.weap_ump45_clipout_plr")}, {38, snd("mwc_iw4s.weap_ump45_clipin_plr")}}),
    Reload_Empty = reload("ump45_akimbo_r_reload_empty", 3.029, 1.799, {{0, snd("mwc_iw4s.weap_ump45_lift_plr")}, {7, snd("mwc_iw4s.weap_ump45_clipout_plr")}, {40, snd("mwc_iw4s.weap_ump45_clipin_plr")}, {64, snd("mwc_iw4s.weap_ump45_chamber_plr")}})
})

SWEP.AkimboLeft = {
    Fire = "ump45_akimbo_l_fire",
    Idle = "ump45_akimbo_l_idle",
    Reloads = {
        {Clip = "ump45_akimbo_l_reload", Frames = 78, Add = 1.799, Time = 2.5, Anim = "Reload", Marks = {{0, "mwc_iw4s.weap_ump45_lift_plr"}, {5, "mwc_iw4s.weap_ump45_clipout_plr"}, {48, "mwc_iw4s.weap_ump45_clipin_plr"}}},
        {Clip = "ump45_akimbo_l_reload_empty", Frames = 95, Add = 1.799, Time = 3.029, Anim = "Reload_Empty", Marks = {{0, "mwc_iw4s.weap_ump45_lift_plr"}, {5, "mwc_iw4s.weap_ump45_clipout_plr"}, {40, "mwc_iw4s.weap_ump45_clipin_plr"}, {59, "mwc_iw4s.weap_ump45_chamber_plr"}}}
    },
    Shared = {
        ump45_akimbo_r_pullout = "ump45_akimbo_l_pullout",
        ump45_akimbo_r_putaway = "ump45_akimbo_l_putaway",
        ump45_akimbo_r_sprint_in = "ump45_akimbo_l_sprint_in",
        ump45_akimbo_r_sprint_loop = "ump45_akimbo_l_sprint_loop",
        ump45_akimbo_r_sprint_out = "ump45_akimbo_l_sprint_out"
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
    attachSwitchAnims(SWEP.Animations, "ump45_")
end
-- END_MW3_SWITCH_ANIMS
