AddCSLuaFile()

local function snd(name)
    return function(self) self:DoSound(Sound(name)) end
end

local FRAMES = {
    at4_ads_fire = 30, at4_fire = 32, at4_first_time_pullout = 62, at4_idle = 0, at4_pullout = 20, at4_putaway = 20,
    at4_quick_pullout = 24, at4_quick_putaway = 8, at4_reload = 90, at4_sprint_in = 10, at4_sprint_loop = 30,
    at4_sprint_out = 10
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

local function finish(set, idle)
    if set.Sprint_Loop then set.Sprint_Loop.NextSequence = "Sprint_Loop" end
    for _, name in ipairs({"Draw", "Equip", "Draw_Quick", "Draw_Empty", "Fire", "Fire_Last", "Fire_Ads", "Fire_Last_Ads", "Reload", "Reload_Empty", "Sprint_Out", "Rechamber", "Rechamber_Ads"}) do
        if set[name] then set[name].NextSequence = "Idle" end
    end
    set.Ads_In = hold(0.5)
    set.Ads_Out = hold(0.5)
    set.Jog_Out = hold(1)
    set.Jump = hold(1)
    set.Land = hold(1)
    set.Super_Sprint_In = {Base = "Sprint_In"}
    set.Super_Sprint_Loop = {Base = "Sprint_Loop"}
    set.Super_Sprint_Out = {Base = "Sprint_Out"}
    return set
end

local function fistsClip(seq, last, length, extra)
    local anim = {Sequences = {seq}, Fps = 30, Length = length or last / 30}
    for k, v in pairs(extra or {}) do
        anim[k] = v
    end
    return anim
end

SWEP.Animations = finish({
    Idle = still("at4_idle"),
    Inspect = still("at4_idle"),
    Draw = clip("at4_pullout", 0.66, {{0, snd("mwc_iw4s.weap_at4_raise_plr")}}),
    Equip = clip("at4_first_time_pullout", 1.85, {{0, snd("mwc_iw4s.weap_at4_raise_first_plr")}}),
    Draw_Quick = clip("at4_quick_pullout", 0.75),
    Draw_Empty = clip("at4_first_time_pullout", 1.85, {{0, snd("mwc_iw4s.weap_at4_raise_first_plr")}}),
    Holster = clip("at4_putaway", 0.66, {{0, snd("mwc_iw4s.weap_at4_drop_plr")}}),
    Holster_Quick = clip("at4_quick_putaway", 0.25),
    Holster_Empty = clip("at4_putaway", 0.66, {{0, snd("mwc_iw4s.weap_at4_drop_plr")}}),
    Holster_Quick_Empty = clip("at4_putaway", 0.25, {{0, snd("mwc_iw4s.weap_at4_drop_plr")}}),
    Sprint_In = clip("at4_sprint_in", 0.3),
    Sprint_Loop = clip("at4_sprint_loop", 0.699),
    Sprint_Out = clip("at4_sprint_out", 0.3),
    Fire = clip("at4_fire", nil, {{0, flash}, {0, eject}}),
    Fire_Ads = clip("at4_ads_fire", nil, {{0, flash}, {0, eject}}),
    Reload = reload("at4_reload", 3, 2.299, {
        {0, snd("mwc_iw4s.weap_at4_drop_plr")},
        {18, snd("mwc_iw4s.weap_javelin_tube_plr")},
        {45, snd("mwc_iw4s.weap_at4_raise_plr")}
    }),

    Fists_Idle = fistsClip("fistsonly_idle", 144, nil, {Continue = true}),
    Fists_Inspect = fistsClip("fistsonly_idle", 144, nil, {Continue = true}),
    Fists_Equip = fistsClip("fistsonly_raise", 20, 0.7, {NextSequence = "Fists_Idle"}),
    Fists_Draw = fistsClip("fistsonly_raise", 20, 0.7, {NextSequence = "Fists_Idle"}),
    Fists_Draw_Quick = fistsClip("fistsonly_quick_raise", 6, 0.23, {NextSequence = "Fists_Idle"}),
    Fists_Draw_Empty = fistsClip("fistsonly_raise", 20, 0.7, {NextSequence = "Fists_Idle"}),
    Fists_Holster = fistsClip("fistsonly_drop", 10, 0.3),
    Fists_Holster_Quick = fistsClip("fistsonly_quick_drop", 5, 0.1),
    Fists_Holster_Empty = fistsClip("fistsonly_drop", 10, 0.3),
    Fists_Holster_Quick_Empty = fistsClip("fistsonly_quick_drop", 5, 0.1),
    Fists_Sprint_In = fistsClip("fistsonly_sprint_in", 5, 0.2),
    Fists_Sprint_Loop = fistsClip("fistsonly_sprint_loop", 20, nil, {Continue = true, NextSequence = "Fists_Sprint_Loop"}),
    Fists_Sprint_Out = fistsClip("fistsonly_sprint_out", 8, 0.3, {NextSequence = "Fists_Idle"}),
    Fists_Super_Sprint_In = {Base = "Fists_Sprint_In"},
    Fists_Super_Sprint_Loop = {Base = "Fists_Sprint_Loop"},
    Fists_Super_Sprint_Out = {Base = "Fists_Sprint_Out"},

    Fists_Melee_P1_Swipe = fistsClip("fistsonly_swipe", 17),
    Fists_Melee_P1_Hit = fistsClip("fistsonly_swipe", 17),
    Fists_Melee_P1_Fatal = fistsClip("fistsonly_swipe", 17),
    Fists_Melee_P1_Miss = fistsClip("fistsonly_swipe", 17),

    Fists_Melee_A1_Swipe = fistsClip("fistsonly_stab", 17),
    Fists_Melee_A1_Hit = fistsClip("fistsonly_stab", 17),
    Fists_Melee_A1_Fatal = fistsClip("fistsonly_stab", 17),
    Fists_Melee_A1_Miss = fistsClip("fistsonly_stab", 17)
})
