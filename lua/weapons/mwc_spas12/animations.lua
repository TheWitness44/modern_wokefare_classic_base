AddCSLuaFile()

local function snd(name)
    return function(self) self:DoSound(Sound(name)) end
end

local FRAMES = {
    spas12_grip_ads_fire = 12, spas12_grip_ads_rechamber = 28, spas12_grip_fire = 12, spas12_grip_idle = 100,
    spas12_grip_pullout = 32, spas12_grip_pullout_quick = 18, spas12_grip_putaway = 26,
    spas12_grip_putaway_quick = 8, spas12_grip_rechamber = 28, spas12_grip_reload_in = 40,
    spas12_grip_reload_loop = 26, spas12_grip_reload_out = 30, spas12_grip_sprint_in = 10,
    spas12_grip_sprint_loop = 30, spas12_grip_sprint_out = 10, spas12_hb_ads_fire = 12,
    spas12_hb_ads_rechamber = 28, spas12_hb_fire = 12, spas12_hb_idle = 100, spas12_hb_pullout = 32,
    spas12_hb_pullout_quick = 18, spas12_hb_putaway = 26, spas12_hb_putaway_quick = 8, spas12_hb_rechamber = 28,
    spas12_hb_reload_in = 40, spas12_hb_reload_loop = 26, spas12_hb_reload_out = 30, spas12_hb_sprint_in = 10,
    spas12_hb_sprint_loop = 30, spas12_hb_sprint_out = 10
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

local function ejectSemi(self)
    if self.RoundsUntilRechamber == -1 then
        self:DoEjection("eject")
    end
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
    Idle = loop("spas12_hb_idle"),
    Inspect = still("spas12_hb_idle"),
    Draw = clip("spas12_hb_pullout", 1.075, {RAISE[1], RAISE[2]}),
    Equip = clip("spas12_hb_pullout", 1.075),
    Draw_Quick = clip("spas12_hb_pullout_quick", 0.75, {RAISE[1], RAISE[2]}),
    Draw_Empty = clip("spas12_hb_pullout", 1.075, {RAISE[1], RAISE[2]}),
    Holster = clip("spas12_hb_putaway", 0.829),
    Holster_Quick = clip("spas12_hb_putaway_quick", 0.25),
    Holster_Empty = clip("spas12_hb_putaway", 0.829),
    Holster_Quick_Empty = clip("spas12_hb_putaway", 0.25),
    Sprint_In = clip("spas12_hb_sprint_in", 0.3),
    Sprint_Loop = clip("spas12_hb_sprint_loop", 0.699),
    Sprint_Out = clip("spas12_hb_sprint_out", 0.3),
    Fire = clip("spas12_hb_fire", nil, {{0, flash}, {2, ejectSemi}}),
    Fire_Ads = clip("spas12_hb_ads_fire", nil, {{0, flash}, {2, ejectSemi}}),
    Rechamber = rechamber("spas12_hb_rechamber", 0.6667, {{4, eject}, {0, snd("mwc_iw4s.weap_spas12_lift_plr")}, {4, snd("mwc_iw4s.weap_spas12_open_plr")}, {10, snd("mwc_iw4s.weap_spas12_close_plr")}}),
    Rechamber_Ads = rechamber("spas12_hb_ads_rechamber", 0.467, {{1, eject}, {1, snd("mwc_iw4s.weap_spas12_open_plr")}, {8, snd("mwc_iw4s.weap_spas12_close_plr")}}),
    Reload_Start = segment("spas12_hb_reload_in", 1, 0.6, {{0, snd("mwc_iw4s.weap_spas12_lift_plr")}, {24, snd("mwc_iw4s.weap_spas12_loop_plr")}}),
    Reload_Loop = segment("spas12_hb_reload_loop", 0.666, 1, {{10, snd("mwc_iw4s.weap_spas12_loop_plr")}}),
    Reload_End = segment("spas12_hb_reload_out", 1, nil, {{6, snd("mwc_iw4s.weap_spas12_open_plr")}, {12, snd("mwc_iw4s.weap_spas12_close_plr")}})
})

SWEP.IW4SegmentedReload = {
    Start = {Time = 1, Add = 0.6},
    Loop = {Time = 0.666, Add = 1},
    End = {Time = 1}
}

SWEP.GhostsAnimationSets = {}
SWEP.GhostsAnimationSets.grip = finish({
    Idle = loop("spas12_grip_idle"),
    Inspect = still("spas12_grip_idle"),
    Draw = clip("spas12_grip_pullout", 1.075, {RAISE[1], RAISE[2]}),
    Equip = clip("spas12_grip_pullout", 1.075),
    Draw_Quick = clip("spas12_grip_pullout_quick", 0.75, {RAISE[1], RAISE[2]}),
    Draw_Empty = clip("spas12_grip_pullout", 1.075, {RAISE[1], RAISE[2]}),
    Holster = clip("spas12_grip_putaway", 0.829),
    Holster_Quick = clip("spas12_grip_putaway_quick", 0.25),
    Holster_Empty = clip("spas12_grip_putaway", 0.829),
    Holster_Quick_Empty = clip("spas12_grip_putaway", 0.25),
    Sprint_In = clip("spas12_grip_sprint_in", 0.3),
    Sprint_Loop = clip("spas12_grip_sprint_loop", 0.699),
    Sprint_Out = clip("spas12_grip_sprint_out", 0.3),
    Fire = clip("spas12_grip_fire", nil, {{0, flash}, {2, ejectSemi}}),
    Fire_Ads = clip("spas12_grip_ads_fire", nil, {{0, flash}, {2, ejectSemi}}),
    Rechamber = rechamber("spas12_grip_rechamber", 0.6667, {{4, eject}, {0, snd("mwc_iw4s.weap_spas12_lift_plr")}, {4, snd("mwc_iw4s.weap_spas12_open_plr")}, {10, snd("mwc_iw4s.weap_spas12_close_plr")}}),
    Rechamber_Ads = rechamber("spas12_grip_ads_rechamber", 0.467, {{1, eject}, {1, snd("mwc_iw4s.weap_spas12_open_plr")}, {7, snd("mwc_iw4s.weap_spas12_close_plr")}}),
    Reload_Start = segment("spas12_grip_reload_in", 1, 0.6, {{0, snd("mwc_iw4s.weap_spas12_lift_plr")}, {24, snd("mwc_iw4s.weap_spas12_loop_plr")}}),
    Reload_Loop = segment("spas12_grip_reload_loop", 0.666, 1, {{10, snd("mwc_iw4s.weap_spas12_loop_plr")}}),
    Reload_End = segment("spas12_grip_reload_out", 1, nil, {{6, snd("mwc_iw4s.weap_spas12_open_plr")}, {12, snd("mwc_iw4s.weap_spas12_close_plr")}})
})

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
    attachSwitchAnims(SWEP.Animations, "spas12_hb_")
    attachSwitchAnims(SWEP.GhostsAnimationSets and SWEP.GhostsAnimationSets.grip, "spas12_grip_")
end
-- END_MW3_SWITCH_ANIMS
