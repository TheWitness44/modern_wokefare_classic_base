AddCSLuaFile()

local function snd(name)
    return function(self) self:DoSound(Sound(name)) end
end

local FRAMES = {
    javelin_idle = 0, javelin_pullout = 42, javelin_pullout_first = 68, javelin_putaway = 23,
    javelin_putaway_fast = 7, javelin_reload = 135, javelin_sprint_in = 10, javelin_sprint_loop = 30,
    javelin_sprint_out = 10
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
    set.Ads_In = hold(0.8)
    set.Ads_Out = hold(0.66)
    set.Jog_Out = hold(1)
    set.Jump = hold(1)
    set.Land = hold(1)
    set.Super_Sprint_In = {Base = "Sprint_In"}
    set.Super_Sprint_Loop = {Base = "Sprint_Loop"}
    set.Super_Sprint_Out = {Base = "Sprint_Out"}
    return set
end

SWEP.Animations = finish({
    Idle = still("javelin_idle"),
    Inspect = still("javelin_idle"),
    Draw = clip("javelin_pullout", 1.399, {{5, snd("mwc_iw4s.weap_javelin_raise_plr")}}),
    Equip = clip("javelin_pullout_first", 2.299, {{0, snd("mwc_iw4s.weap_javelin_first_lift_plr")}, {28, snd("mwc_iw4s.weap_javelin_first_cap_plr")}, {46, snd("mwc_iw4s.weap_javelin_raise_plr")}}),
    Draw_Quick = clip("javelin_pullout", 1.33, {{5, snd("mwc_iw4s.weap_javelin_raise_plr")}}),
    Draw_Empty = clip("javelin_pullout", 1.399, {{5, snd("mwc_iw4s.weap_javelin_raise_plr")}}),
    Holster = clip("javelin_putaway", 0.75, {{3, snd("mwc_iw4s.weap_javelin_drop_plr")}}),
    Holster_Quick = clip("javelin_putaway_fast", 0.349),
    Holster_Empty = clip("javelin_putaway", 0.75, {{3, snd("mwc_iw4s.weap_javelin_drop_plr")}}),
    Holster_Quick_Empty = clip("javelin_putaway", 0.349, {{3, snd("mwc_iw4s.weap_javelin_drop_plr")}}),
    Sprint_In = clip("javelin_sprint_in", 0.3),
    Sprint_Loop = clip("javelin_sprint_loop", 0.699),
    Sprint_Out = clip("javelin_sprint_out", 0.3),
    Fire = clip("javelin_idle", nil, {{0, flash}, {0, eject}}),
    Reload = reload("javelin_reload", 3, 2.5, {{0, snd("mwc_iw4s.weap_javelin_lift_plr")}, {37, snd("mwc_iw4s.weap_javelin_tube_plr")}, {84, snd("mwc_iw4s.weap_javelin_tube_plr")}, {105, snd("mwc_iw4s.weap_javelin_raise_plr")}})
})
