AddCSLuaFile()

local function snd(name)
    return function(self) self:DoSound(Sound(name)) end
end

local FRAMES = {
    mg4_ads_fire = 13, mg4_fire = 9, mg4_grip_ads_fire = 13, mg4_grip_fire = 9, mg4_grip_idle = 100,
    mg4_grip_pullout = 41, mg4_grip_putaway = 18, mg4_grip_reload = 291, mg4_grip_sprint_in = 10,
    mg4_grip_sprint_loop = 29, mg4_grip_sprint_out = 10, mg4_idle = 100, mg4_pullout = 41, mg4_putaway = 18,
    mg4_reload = 291, mg4_sprint_in = 10, mg4_sprint_loop = 29, mg4_sprint_out = 10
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
    Idle = loop("mg4_idle"),
    Inspect = still("mg4_idle"),
    Draw = clip("mg4_pullout", 1.25, {RAISE[1], RAISE[2]}),
    Equip = clip("mg4_pullout", 1.25),
    Draw_Quick = clip("mg4_pullout", 0.949, {RAISE[1], RAISE[2]}),
    Draw_Empty = clip("mg4_pullout", 1.25, {RAISE[1], RAISE[2]}),
    Holster = clip("mg4_putaway", 0.6),
    Holster_Quick = clip("mg4_putaway", 0.4),
    Holster_Empty = clip("mg4_putaway", 0.6),
    Holster_Quick_Empty = clip("mg4_putaway", 0.4),
    Sprint_In = clip("mg4_sprint_in", 0.3),
    Sprint_Loop = clip("mg4_sprint_loop", 0.649),
    Sprint_Out = clip("mg4_sprint_out", 0.3),
    Fire = clip("mg4_fire", nil, {{0, flash}, {0, eject}}),
    Fire_Ads = clip("mg4_ads_fire", nil, {{0, flash}, {0, eject}}),
    Reload = reload("mg4_reload", 9.699, 7.13, {{0, snd("mwc_iw4s.weap_mg4_lift_plr")}, {18, snd("mwc_iw4s.weap_mg4_chamber_plr")}, {80, snd("mwc_iw4s.weap_mg4_open_plr")}, {103, snd("mwc_iw4s.weap_mg4_clipout_plr")}, {152, snd("mwc_iw4s.weap_mg4_clipin_plr")}, {175, snd("mwc_iw4s.weap_mg4_cliphit_plr")}, {192, snd("mwc_iw4s.weap_mg4_lift_plr")}, {212, snd("mwc_iw4s.weap_mg4_close_plr")}, {225, snd("mwc_iw4s.weap_mg4_hit_plr")}})
})

SWEP.GhostsAnimationSets = {}
SWEP.GhostsAnimationSets.grip = finish({
    Idle = loop("mg4_grip_idle"),
    Inspect = still("mg4_grip_idle"),
    Draw = clip("mg4_grip_pullout", 1.25, {RAISE[1], RAISE[2]}),
    Equip = clip("mg4_grip_pullout", 1.25),
    Draw_Quick = clip("mg4_grip_pullout", 0.949, {RAISE[1], RAISE[2]}),
    Draw_Empty = clip("mg4_grip_pullout", 1.25, {RAISE[1], RAISE[2]}),
    Holster = clip("mg4_grip_putaway", 0.6),
    Holster_Quick = clip("mg4_grip_putaway", 0.4),
    Holster_Empty = clip("mg4_grip_putaway", 0.6),
    Holster_Quick_Empty = clip("mg4_grip_putaway", 0.4),
    Sprint_In = clip("mg4_grip_sprint_in", 0.3),
    Sprint_Loop = clip("mg4_grip_sprint_loop", 0.649),
    Sprint_Out = clip("mg4_grip_sprint_out", 0.3),
    Fire = clip("mg4_grip_fire", nil, {{0, flash}, {0, eject}}),
    Fire_Ads = clip("mg4_grip_ads_fire", nil, {{0, flash}, {0, eject}}),
    Reload = reload("mg4_grip_reload", 9.699, 7.13, {{0, snd("mwc_iw4s.weap_mg4_lift_plr")}, {18, snd("mwc_iw4s.weap_mg4_chamber_plr")}, {80, snd("mwc_iw4s.weap_mg4_open_plr")}, {102, snd("mwc_iw4s.weap_rpd_clipout_plr")}, {103, snd("mwc_iw4s.weap_mg4_clipout_plr")}, {151, snd("mwc_iw4s.weap_rpd_clipin_plr")}, {152, snd("mwc_iw4s.weap_mg4_clipin_plr")}, {175, snd("mwc_iw4s.weap_mg4_cliphit_plr")}, {192, snd("mwc_iw4s.weap_mg4_lift_plr")}, {210, snd("mwc_iw4s.weap_rpd_close_plr")}, {212, snd("mwc_iw4s.weap_mg4_close_plr")}, {225, snd("mwc_iw4s.weap_mg4_hit_plr")}})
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
    attachSwitchAnims(SWEP.Animations, "mg4_")
    attachSwitchAnims(SWEP.GhostsAnimationSets and SWEP.GhostsAnimationSets.grip, "mg4_grip_")
end
-- END_MW3_SWITCH_ANIMS
