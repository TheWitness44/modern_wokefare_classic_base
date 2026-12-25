AddCSLuaFile()

local function snd(name)
    return function(self) self:DoSound(Sound(name)) end
end

local FRAMES = {
    kriss_ads_fire = 7, kriss_akimbo_l_fire = 7, kriss_akimbo_l_idle = 200, kriss_akimbo_l_pullout = 20,
    kriss_akimbo_l_putaway = 12, kriss_akimbo_l_reload = 66, kriss_akimbo_l_reload_empty = 83,
    kriss_akimbo_l_sprint_in = 10, kriss_akimbo_l_sprint_loop = 30, kriss_akimbo_l_sprint_out = 10,
    kriss_akimbo_r_fire = 7, kriss_akimbo_r_idle = 200, kriss_akimbo_r_pullout = 22, kriss_akimbo_r_putaway = 14,
    kriss_akimbo_r_reload = 66, kriss_akimbo_r_reload_empty = 83, kriss_akimbo_r_sprint_in = 10,
    kriss_akimbo_r_sprint_loop = 30, kriss_akimbo_r_sprint_out = 10, kriss_fire = 7, kriss_first_time_pullout = 31,
    kriss_idle = 0, kriss_pullout = 22, kriss_putaway = 14, kriss_reload = 66, kriss_reload_empty = 83,
    kriss_sprint_in = 10, kriss_sprint_loop = 30, kriss_sprint_out = 10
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
    Idle = still("kriss_idle"),
    Inspect = still("kriss_idle"),
    Draw = clip("kriss_pullout", 0.75, {RAISE[1], RAISE[2]}),
    Equip = clip("kriss_first_time_pullout", 1.149, {{0, snd("mwc_iw4s.weap_kriss_first_lift_plr")}}),
    Draw_Quick = clip("kriss_pullout", 0.5, {RAISE[1], RAISE[2]}),
    Draw_Empty = clip("kriss_pullout", 0.75, {RAISE[1], RAISE[2]}),
    Holster = clip("kriss_putaway", 0.5),
    Holster_Quick = clip("kriss_putaway", 0.259),
    Holster_Empty = clip("kriss_putaway", 0.5),
    Holster_Quick_Empty = clip("kriss_putaway", 0.259),
    Sprint_In = clip("kriss_sprint_in", 0.3),
    Sprint_Loop = clip("kriss_sprint_loop", 0.699),
    Sprint_Out = clip("kriss_sprint_out", 0.3),
    Fire = clip("kriss_fire", nil, {{0, flash}, {0, eject}}),
    Fire_Ads = clip("kriss_ads_fire", nil, {{0, flash}, {0, eject}}),
    Reload = reload("kriss_reload", 2.2, 1.399, {{0, snd("mwc_iw4s.weap_kriss_lift_plr")}, {10, snd("mwc_iw4s.weap_kriss_clipout_plr")}, {40, snd("mwc_iw4s.weap_kriss_clipin_plr")}}),
    Reload_Empty = reload("kriss_reload_empty", 2.759, 1.399, {{0, snd("mwc_iw4s.weap_kriss_lift_plr")}, {10, snd("mwc_iw4s.weap_kriss_clipout_plr")}, {40, snd("mwc_iw4s.weap_kriss_clipin_plr")}, {55, snd("mwc_iw4s.weap_kriss_chamber_plr")}})
})

SWEP.GhostsAnimationSets = {}
SWEP.GhostsAnimationSets.iw4_akimbo = finish({
    Idle = loop("kriss_akimbo_r_idle"),
    Inspect = still("kriss_akimbo_r_idle"),
    Draw = clip("kriss_akimbo_r_pullout", 0.75, {RAISE[1], RAISE[2]}),
    Equip = clip("kriss_akimbo_r_pullout", 1.149),
    Draw_Quick = clip("kriss_akimbo_r_pullout", 0.5, {RAISE[1], RAISE[2]}),
    Draw_Empty = clip("kriss_akimbo_r_pullout", 0.75, {RAISE[1], RAISE[2]}),
    Holster = clip("kriss_akimbo_r_putaway", 0.5),
    Holster_Quick = clip("kriss_akimbo_r_putaway", 0.259),
    Holster_Empty = clip("kriss_akimbo_r_putaway", 0.5),
    Holster_Quick_Empty = clip("kriss_akimbo_r_putaway", 0.259),
    Sprint_In = clip("kriss_akimbo_r_sprint_in", 0.3),
    Sprint_Loop = clip("kriss_akimbo_r_sprint_loop", 0.699),
    Sprint_Out = clip("kriss_akimbo_r_sprint_out", 0.3),
    Fire = clip("kriss_akimbo_r_fire", nil, {{0, flash}, {0, eject}}),
    Reload = reload("kriss_akimbo_r_reload", 2.2, 1.399, {{0, snd("mwc_iw4s.weap_kriss_lift_plr")}, {10, snd("mwc_iw4s.weap_kriss_clipout_plr")}, {40, snd("mwc_iw4s.weap_kriss_clipin_plr")}}),
    Reload_Empty = reload("kriss_akimbo_r_reload_empty", 2.759, 1.399, {{0, snd("mwc_iw4s.weap_kriss_lift_plr")}, {10, snd("mwc_iw4s.weap_kriss_clipout_plr")}, {40, snd("mwc_iw4s.weap_kriss_clipin_plr")}, {55, snd("mwc_iw4s.weap_kriss_chamber_plr")}})
})

SWEP.AkimboLeft = {
    Fire = "kriss_akimbo_l_fire",
    Idle = "kriss_akimbo_l_idle",
    Reloads = {
        {Clip = "kriss_akimbo_l_reload", Frames = 66, Add = 1.399, Time = 2.2, Anim = "Reload", Marks = {{0, "mwc_iw4s.weap_kriss_lift_plr"}, {10, "mwc_iw4s.weap_kriss_clipout_plr"}, {40, "mwc_iw4s.weap_kriss_clipin_plr"}}},
        {Clip = "kriss_akimbo_l_reload_empty", Frames = 83, Add = 1.399, Time = 2.759, Anim = "Reload_Empty", Marks = {{0, "mwc_iw4s.weap_kriss_lift_plr"}, {10, "mwc_iw4s.weap_kriss_clipout_plr"}, {40, "mwc_iw4s.weap_kriss_clipin_plr"}, {55, "mwc_iw4s.weap_kriss_chamber_plr"}}}
    },
    Shared = {
        kriss_akimbo_r_pullout = "kriss_akimbo_l_pullout",
        kriss_akimbo_r_putaway = "kriss_akimbo_l_putaway",
        kriss_akimbo_r_sprint_in = "kriss_akimbo_l_sprint_in",
        kriss_akimbo_r_sprint_loop = "kriss_akimbo_l_sprint_loop",
        kriss_akimbo_r_sprint_out = "kriss_akimbo_l_sprint_out"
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
    attachSwitchAnims(SWEP.Animations, "kriss_")
end
-- END_MW3_SWITCH_ANIMS
