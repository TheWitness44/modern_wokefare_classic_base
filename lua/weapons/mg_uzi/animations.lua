AddCSLuaFile()

local function snd(name)
    return function(self) self:DoSound(Sound(name)) end
end

local FRAMES = {
    miniuzi_ads_fire = 6, miniuzi_attachment_reload_empty = 101, miniuzi_fire = 6, miniuzi_fire_l = 6,
    miniuzi_fire_r = 6, miniuzi_idle = 200, miniuzi_idle_l = 200, miniuzi_idle_r = 200, miniuzi_pullout = 25,
    miniuzi_pullout_l = 25, miniuzi_pullout_r = 25, miniuzi_putaway = 13, miniuzi_putaway_l = 13,
    miniuzi_putaway_r = 13, miniuzi_reload = 75, miniuzi_reload_empty_l = 101, miniuzi_reload_empty_r = 101,
    miniuzi_reload_l = 75, miniuzi_reload_r = 75, miniuzi_sprint_in = 10, miniuzi_sprint_in_l = 10,
    miniuzi_sprint_in_r = 10, miniuzi_sprint_loop = 30, miniuzi_sprint_loop_l = 30, miniuzi_sprint_loop_r = 30,
    miniuzi_sprint_out = 10, miniuzi_sprint_out_l = 10, miniuzi_sprint_out_r = 10, miniuzi_unfolded_ads_fire = 6,
    miniuzi_unfolded_attachment_reload_empty = 101, miniuzi_unfolded_fire = 6, miniuzi_unfolded_idle = 200,
    miniuzi_unfolded_pullout = 25, miniuzi_unfolded_putaway = 13, miniuzi_unfolded_reload = 75,
    miniuzi_unfolded_sprint_in = 10, miniuzi_unfolded_sprint_loop = 30, miniuzi_unfolded_sprint_out = 10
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
    Idle = loop("miniuzi_idle"),
    Inspect = still("miniuzi_idle"),
    Draw = clip("miniuzi_pullout", 0.8, {RAISE[1], RAISE[2]}),
    Equip = clip("miniuzi_pullout", 0.8),
    Draw_Quick = clip("miniuzi_pullout", 0.55, {RAISE[1], RAISE[2]}),
    Draw_Empty = clip("miniuzi_pullout", 0.5, {RAISE[1], RAISE[2]}),
    Holster = clip("miniuzi_putaway", 0.419),
    Holster_Quick = clip("miniuzi_putaway", 0.25),
    Holster_Empty = clip("miniuzi_putaway", 0.5),
    Holster_Quick_Empty = clip("miniuzi_putaway", 0.25),
    Sprint_In = clip("miniuzi_sprint_in", 0.3),
    Sprint_Loop = clip("miniuzi_sprint_loop", 0.699),
    Sprint_Out = clip("miniuzi_sprint_out", 0.3),
    Fire = clip("miniuzi_fire", nil, {{0, flash}, {0, eject}}),
    Fire_Ads = clip("miniuzi_ads_fire", nil, {{0, flash}, {0, eject}}),
    Reload = reload("miniuzi_reload", 2.4, 2.2, {{0, snd("mwc_iw4s.weap_miniuzi_lift_plr")}, {15, snd("mwc_iw4s.weap_miniuzi_clipout_plr")}, {56, snd("mwc_iw4s.weap_miniuzi_clipin_plr")}}),
    Reload_Empty = reload("miniuzi_attachment_reload_empty", 3.5, 2.2, {{0, snd("mwc_iw4s.weap_miniuzi_lift_plr")}, {15, snd("mwc_iw4s.weap_miniuzi_clipout_plr")}, {56, snd("mwc_iw4s.weap_miniuzi_clipin_plr")}, {76, snd("mwc_iw4s.weap_miniuzi_chamber_plr")}})
})

SWEP.GhostsAnimationSets = {}
SWEP.GhostsAnimationSets.iw4_akimbo = finish({
    Idle = loop("miniuzi_idle_r"),
    Inspect = still("miniuzi_idle_r"),
    Draw = clip("miniuzi_pullout_r", 0.8, {RAISE[1], RAISE[2]}),
    Equip = clip("miniuzi_pullout_r", 0.8),
    Draw_Quick = clip("miniuzi_pullout_r", 0.55, {RAISE[1], RAISE[2]}),
    Draw_Empty = clip("miniuzi_pullout_r", 0.5, {RAISE[1], RAISE[2]}),
    Holster = clip("miniuzi_putaway_r", 0.419),
    Holster_Quick = clip("miniuzi_putaway_r", 0.25),
    Holster_Empty = clip("miniuzi_putaway_r", 0.5),
    Holster_Quick_Empty = clip("miniuzi_putaway_r", 0.25),
    Sprint_In = clip("miniuzi_sprint_in_r", 0.3),
    Sprint_Loop = clip("miniuzi_sprint_loop_r", 0.699),
    Sprint_Out = clip("miniuzi_sprint_out_r", 0.3),
    Fire = clip("miniuzi_fire_r", nil, {{0, flash}, {0, eject}}),
    Reload = reload("miniuzi_reload_r", 2.4, 2.2, {{0, snd("mwc_iw4s.weap_miniuzi_lift_plr")}, {15, snd("mwc_iw4s.weap_miniuzi_clipout_plr")}, {56, snd("mwc_iw4s.weap_miniuzi_clipin_plr")}}),
    Reload_Empty = reload("miniuzi_reload_empty_r", 3.5, 2.2, {{0, snd("mwc_iw4s.weap_miniuzi_lift_plr")}, {19, snd("mwc_iw4s.weap_miniuzi_clipout_plr")}, {56, snd("mwc_iw4s.weap_miniuzi_clipin_plr")}, {76, snd("mwc_iw4s.weap_miniuzi_chamber_plr")}})
})

SWEP.GhostsAnimationSets.mwc_uzi_stock = finish({
    Idle = loop("miniuzi_unfolded_idle"),
    Inspect = still("miniuzi_unfolded_idle"),
    Draw = clip("miniuzi_unfolded_pullout", 0.8, {RAISE[1], RAISE[2]}),
    Equip = clip("miniuzi_unfolded_pullout", 0.8),
    Draw_Quick = clip("miniuzi_unfolded_pullout", 0.55, {RAISE[1], RAISE[2]}),
    Draw_Empty = clip("miniuzi_unfolded_pullout", 0.5, {RAISE[1], RAISE[2]}),
    Holster = clip("miniuzi_unfolded_putaway", 0.419),
    Holster_Quick = clip("miniuzi_unfolded_putaway", 0.25),
    Holster_Empty = clip("miniuzi_unfolded_putaway", 0.5),
    Holster_Quick_Empty = clip("miniuzi_unfolded_putaway", 0.25),
    Sprint_In = clip("miniuzi_unfolded_sprint_in", 0.3),
    Sprint_Loop = clip("miniuzi_unfolded_sprint_loop", 0.699),
    Sprint_Out = clip("miniuzi_unfolded_sprint_out", 0.3),
    Fire = clip("miniuzi_unfolded_fire", nil, {{0, flash}, {0, eject}}),
    Fire_Ads = clip("miniuzi_unfolded_ads_fire", nil, {{0, flash}, {0, eject}}),
    Reload = reload("miniuzi_unfolded_reload", 2.4, 2.2, {{0, snd("mwc_iw4s.weap_miniuzi_lift_plr")}, {15, snd("mwc_iw4s.weap_miniuzi_clipout_plr")}, {56, snd("mwc_iw4s.weap_miniuzi_clipin_plr")}}),
    Reload_Empty = reload("miniuzi_unfolded_attachment_reload_empty", 3.5, 2.2, {{0, snd("mwc_iw4s.weap_miniuzi_lift_plr")}, {15, snd("mwc_iw4s.weap_miniuzi_clipout_plr")}, {56, snd("mwc_iw4s.weap_miniuzi_clipin_plr")}, {76, snd("mwc_iw4s.weap_miniuzi_chamber_plr")}})
})

SWEP.AkimboLeft = {
    Fire = "miniuzi_fire_l",
    Idle = "miniuzi_idle_l",
    Reloads = {
        {Clip = "miniuzi_reload_l", Frames = 75, Add = 2.2, Time = 2.4, Anim = "Reload", Marks = {{0, "mwc_iw4s.weap_miniuzi_lift_plr"}, {15, "mwc_iw4s.weap_miniuzi_clipout_plr"}, {56, "mwc_iw4s.weap_miniuzi_clipin_plr"}}},
        {Clip = "miniuzi_reload_empty_l", Frames = 101, Add = 2.2, Time = 3.5, Anim = "Reload_Empty", Marks = {{0, "mwc_iw4s.weap_miniuzi_lift_plr"}, {19, "mwc_iw4s.weap_miniuzi_clipout_plr"}, {56, "mwc_iw4s.weap_miniuzi_clipin_plr"}, {76, "mwc_iw4s.weap_miniuzi_chamber_plr"}}}
    },
    Shared = {
        miniuzi_pullout_r = "miniuzi_pullout_l",
        miniuzi_putaway_r = "miniuzi_putaway_l",
        miniuzi_sprint_in_r = "miniuzi_sprint_in_l",
        miniuzi_sprint_loop_r = "miniuzi_sprint_loop_l",
        miniuzi_sprint_out_r = "miniuzi_sprint_out_l"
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
    attachSwitchAnims(SWEP.Animations, "miniuzi_")
    attachSwitchAnims(SWEP.GhostsAnimationSets and SWEP.GhostsAnimationSets.mwc_uzi_stock, "miniuzi_unfolded_")
end
-- END_MW3_SWITCH_ANIMS
