AddCSLuaFile()

local function snd(name)
    return function(self) self:DoSound(Sound(name)) end
end

local FRAMES = {
    rpd_ads_fire = 13, rpd_attachment_reload = 291, rpd_fire = 9, rpd_grip_ads_fire = 13,
    rpd_grip_attachment_reload = 291, rpd_grip_fire = 9, rpd_grip_idle = 200, rpd_grip_pullout = 41,
    rpd_grip_putaway = 18, rpd_grip_sprint_in = 10, rpd_grip_sprint_loop = 30, rpd_grip_sprint_out = 10,
    rpd_idle = 200, rpd_pullout = 41, rpd_putaway = 18, rpd_sprint_in = 10, rpd_sprint_loop = 30,
    rpd_sprint_out = 10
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
    set.Ads_In = hold(0.349)
    set.Ads_Out = hold(0.349)
    set.Jog_Out = hold(1)
    set.Jump = hold(1)
    set.Land = hold(1)
    set.Super_Sprint_In = {Base = "Sprint_In"}
    set.Super_Sprint_Loop = {Base = "Sprint_Loop"}
    set.Super_Sprint_Out = {Base = "Sprint_Out"}
    return set
end

SWEP.Animations = finish({
    Idle = loop("rpd_idle"),
    Inspect = still("rpd_idle"),
    Draw = clip("rpd_pullout", 1.25, {RAISE[1], RAISE[2], {0, snd("mwc_iw4s.weap_rpd_raise_plr")}}),
    Equip = clip("rpd_pullout", 1.25, {{0, snd("mwc_iw4s.weap_rpd_raise_plr")}}),
    Draw_Quick = clip("rpd_pullout", 0.949, {RAISE[1], RAISE[2], {0, snd("mwc_iw4s.weap_rpd_raise_plr")}}),
    Draw_Empty = clip("rpd_pullout", 1.25, {RAISE[1], RAISE[2], {0, snd("mwc_iw4s.weap_rpd_raise_plr")}}),
    Holster = clip("rpd_putaway", 0.6, {{0, snd("mwc_iw4s.weap_rpd_drop_plr")}}),
    Holster_Quick = clip("rpd_putaway", 0.4, {{0, snd("mwc_iw4s.weap_rpd_drop_plr")}}),
    Holster_Empty = clip("rpd_putaway", 0.6, {{0, snd("mwc_iw4s.weap_rpd_drop_plr")}}),
    Holster_Quick_Empty = clip("rpd_putaway", 0.4, {{0, snd("mwc_iw4s.weap_rpd_drop_plr")}}),
    Sprint_In = clip("rpd_sprint_in", 0.3),
    Sprint_Loop = clip("rpd_sprint_loop", 0.649),
    Sprint_Out = clip("rpd_sprint_out", 0.3),
    Fire = clip("rpd_fire", nil, {{0, flash}, {0, eject}}),
    Fire_Ads = clip("rpd_ads_fire", nil, {{0, flash}, {0, eject}}),
    Reload = reload("rpd_attachment_reload", 9.699, 7.13, {{0, snd("mwc_iw4s.weap_rpd_lift_plr")}, {16, snd("mwc_iw4s.weap_rpd_chamber_plr")}, {79, snd("mwc_iw4s.weap_rpd_open_plr")}, {104, snd("mwc_iw4s.weap_rpd_clipout_plr")}, {148, snd("mwc_iw4s.weap_rpd_clipin_plr")}, {209, snd("mwc_iw4s.weap_rpd_close_plr")}, {225, snd("mwc_iw4s.weap_rpd_hit_plr")}})
})

SWEP.GhostsAnimationSets = {}
SWEP.GhostsAnimationSets.grip = finish({
    Idle = loop("rpd_grip_idle"),
    Inspect = still("rpd_grip_idle"),
    Draw = clip("rpd_grip_pullout", 1.25, {RAISE[1], RAISE[2], {0, snd("mwc_iw4s.weap_rpd_raise_plr")}}),
    Equip = clip("rpd_grip_pullout", 1.25, {{0, snd("mwc_iw4s.weap_rpd_raise_plr")}}),
    Draw_Quick = clip("rpd_grip_pullout", 0.949, {RAISE[1], RAISE[2], {0, snd("mwc_iw4s.weap_rpd_raise_plr")}}),
    Draw_Empty = clip("rpd_grip_pullout", 1.25, {RAISE[1], RAISE[2], {0, snd("mwc_iw4s.weap_rpd_raise_plr")}}),
    Holster = clip("rpd_grip_putaway", 0.6, {{0, snd("mwc_iw4s.weap_rpd_drop_plr")}}),
    Holster_Quick = clip("rpd_grip_putaway", 0.4, {{0, snd("mwc_iw4s.weap_rpd_drop_plr")}}),
    Holster_Empty = clip("rpd_grip_putaway", 0.6, {{0, snd("mwc_iw4s.weap_rpd_drop_plr")}}),
    Holster_Quick_Empty = clip("rpd_grip_putaway", 0.4, {{0, snd("mwc_iw4s.weap_rpd_drop_plr")}}),
    Sprint_In = clip("rpd_grip_sprint_in", 0.3),
    Sprint_Loop = clip("rpd_grip_sprint_loop", 0.649),
    Sprint_Out = clip("rpd_grip_sprint_out", 0.3),
    Fire = clip("rpd_grip_fire", nil, {{0, flash}, {0, eject}}),
    Fire_Ads = clip("rpd_grip_ads_fire", nil, {{0, flash}, {0, eject}}),
    Reload = reload("rpd_grip_attachment_reload", 9.699, 7.13, {{0, snd("mwc_iw4s.weap_rpd_lift_plr")}, {16, snd("mwc_iw4s.weap_rpd_chamber_plr")}, {79, snd("mwc_iw4s.weap_rpd_open_plr")}, {104, snd("mwc_iw4s.weap_rpd_clipout_plr")}, {148, snd("mwc_iw4s.weap_rpd_clipin_plr")}, {209, snd("mwc_iw4s.weap_rpd_close_plr")}, {225, snd("mwc_iw4s.weap_rpd_hit_plr")}})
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
    attachSwitchAnims(SWEP.Animations, "rpd_")
    attachSwitchAnims(SWEP.GhostsAnimationSets and SWEP.GhostsAnimationSets.grip, "rpd_grip_")
end
-- END_MW3_SWITCH_ANIMS
