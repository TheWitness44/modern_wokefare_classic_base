AddCSLuaFile()

local function snd(name)
    return function(self) self:DoSound(Sound(name)) end
end

local FRAMES = {
    tmp_ads_fire = 6, tmp_akimbo_l_fire = 6, tmp_akimbo_l_idle = 0, tmp_akimbo_l_pullout = 25,
    tmp_akimbo_l_putaway = 13, tmp_akimbo_l_reload = 78, tmp_akimbo_l_reload_empty = 100,
    tmp_akimbo_l_sprint_in = 10, tmp_akimbo_l_sprint_loop = 30, tmp_akimbo_l_sprint_out = 10, tmp_akimbo_r_fire = 6,
    tmp_akimbo_r_idle = 0, tmp_akimbo_r_pullout = 25, tmp_akimbo_r_putaway = 13, tmp_akimbo_r_reload = 100,
    tmp_akimbo_r_reload_empty = 78, tmp_akimbo_r_sprint_in = 10, tmp_akimbo_r_sprint_loop = 30,
    tmp_akimbo_r_sprint_out = 10, tmp_fire = 6, tmp_idle = 0, tmp_pullout = 25, tmp_putaway = 13, tmp_reload = 63,
    tmp_reload_empty = 88, tmp_sprint_in = 10, tmp_sprint_loop = 30, tmp_sprint_out = 10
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
    Idle = still("tmp_idle"),
    Inspect = still("tmp_idle"),
    Draw = clip("tmp_pullout", 0.8, {RAISE[1], RAISE[2]}),
    Equip = clip("tmp_pullout", 0.8),
    Draw_Quick = clip("tmp_pullout", 0.55, {RAISE[1], RAISE[2]}),
    Draw_Empty = clip("tmp_pullout", 0.5, {RAISE[1], RAISE[2]}),
    Holster = clip("tmp_putaway", 0.419),
    Holster_Quick = clip("tmp_putaway", 0.25),
    Holster_Empty = clip("tmp_putaway", 0.5),
    Holster_Quick_Empty = clip("tmp_putaway", 0.25),
    Sprint_In = clip("tmp_sprint_in", 0.3),
    Sprint_Loop = clip("tmp_sprint_loop", 0.699),
    Sprint_Out = clip("tmp_sprint_out", 0.3),
    Fire = clip("tmp_fire", nil, {{0, flash}, {0, eject}}),
    Fire_Ads = clip("tmp_ads_fire", nil, {{0, flash}, {0, eject}}),
    Reload = reload("tmp_reload", 2.099, 1.33, {{0, snd("mwc_iw4s.weap_mp9_lift_plr")}, {10, snd("mwc_iw4s.weap_mp9_clipout_plr")}, {32, snd("mwc_iw4s.weap_mp9_clipin_plr")}}),
    Reload_Empty = reload("tmp_reload_empty", 2.933, 1.33, {{0, snd("mwc_iw4s.weap_miniuzi_lift_plr")}, {9, snd("mwc_iw4s.weap_mp9_clipout_plr")}, {32, snd("mwc_iw4s.weap_mp9_clipin_plr")}, {59, snd("mwc_iw4s.weap_mp9_chamber_plr")}})
})

SWEP.GhostsAnimationSets = {}
SWEP.GhostsAnimationSets.iw4_akimbo = finish({
    Idle = still("tmp_akimbo_r_idle"),
    Inspect = still("tmp_akimbo_r_idle"),
    Draw = clip("tmp_akimbo_r_pullout", 0.8, {RAISE[1], RAISE[2]}),
    Equip = clip("tmp_akimbo_r_pullout", 0.8),
    Draw_Quick = clip("tmp_akimbo_r_pullout", 0.55, {RAISE[1], RAISE[2]}),
    Draw_Empty = clip("tmp_akimbo_r_pullout", 0.5, {RAISE[1], RAISE[2]}),
    Holster = clip("tmp_akimbo_r_putaway", 0.419),
    Holster_Quick = clip("tmp_akimbo_r_putaway", 0.25),
    Holster_Empty = clip("tmp_akimbo_r_putaway", 0.5),
    Holster_Quick_Empty = clip("tmp_akimbo_r_putaway", 0.25),
    Sprint_In = clip("tmp_akimbo_r_sprint_in", 0.3),
    Sprint_Loop = clip("tmp_akimbo_r_sprint_loop", 0.699),
    Sprint_Out = clip("tmp_akimbo_r_sprint_out", 0.3),
    Fire = clip("tmp_akimbo_r_fire", nil, {{0, flash}, {0, eject}}),
    Reload = reload("tmp_akimbo_r_reload", 2.099, 1.33, {{0, snd("mwc_iw4s.weap_mp9_lift_plr")}, {7, snd("mwc_iw4s.weap_mp9_clipout_plr")}, {40, snd("mwc_iw4s.weap_mp9_clipin_plr")}, {65, snd("mwc_iw4s.weap_mp9_chamber_plr")}, {79, snd("mwc_iw4s.weap_mp9_lift_plr")}, {100, snd("mwc_iw4s.weap_mp9_lift_plr")}}),
    Reload_Empty = reload("tmp_akimbo_r_reload_empty", 2.933, 1.33, {{0, snd("mwc_iw4s.weap_mp9_lift_plr")}, {13, snd("mwc_iw4s.weap_mp9_clipout_plr")}, {40, snd("mwc_iw4s.weap_mp9_clipin_plr")}, {55, snd("mwc_iw4s.weap_mp9_lift_plr")}})
})

SWEP.AkimboLeft = {
    Fire = "tmp_akimbo_l_fire",
    Idle = "tmp_akimbo_l_idle",
    Reloads = {
        {Clip = "tmp_akimbo_l_reload", Frames = 78, Add = 1.33, Time = 2.099, Anim = "Reload", Marks = {{0, "mwc_iw4s.weap_mp9_lift_plr"}, {20, "mwc_iw4s.weap_mp9_clipout_plr"}, {52, "mwc_iw4s.weap_mp9_clipin_plr"}, {61, "mwc_iw4s.weap_mp9_lift_plr"}}},
        {Clip = "tmp_akimbo_l_reload_empty", Frames = 100, Add = 1.33, Time = 2.933, Anim = "Reload_Empty", Marks = {{0, "mwc_iw4s.weap_mp9_lift_plr"}, {12, "mwc_iw4s.weap_mp9_clipout_plr"}, {42, "mwc_iw4s.weap_miniuzi_clipin_plr"}, {61, "mwc_iw4s.weap_mp9_chamber_plr"}, {80, "mwc_iw4s.weap_mp9_lift_plr"}, {100, "mwc_iw4s.weap_mp9_lift_plr"}}}
    },
    Shared = {
        tmp_akimbo_r_pullout = "tmp_akimbo_l_pullout",
        tmp_akimbo_r_putaway = "tmp_akimbo_l_putaway",
        tmp_akimbo_r_sprint_in = "tmp_akimbo_l_sprint_in",
        tmp_akimbo_r_sprint_loop = "tmp_akimbo_l_sprint_loop",
        tmp_akimbo_r_sprint_out = "tmp_akimbo_l_sprint_out"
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
    end
    attachSwitchAnims(SWEP.Animations, "tmp_")
end
-- END_MW3_SWITCH_ANIMS
