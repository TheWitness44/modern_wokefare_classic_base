AddCSLuaFile()

local function snd(name)
    return function(self) self:DoSound(Sound(name)) end
end

local FRAMES = {
    m79_ads_fire = 15, m79_fire = 15, m79_idle = 1, m79_pullout = 25, m79_putaway = 25, m79_reload = 93,
    m79_sprint_in = 10, m79_sprint_loop = 30, m79_sprint_out = 10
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
    set.Ads_In = hold(0.4)
    set.Ads_Out = hold(0.4)
    set.Jog_Out = hold(1)
    set.Jump = hold(1)
    set.Land = hold(1)
    set.Super_Sprint_In = {Base = "Sprint_In"}
    set.Super_Sprint_Loop = {Base = "Sprint_Loop"}
    set.Super_Sprint_Out = {Base = "Sprint_Out"}
    return set
end

SWEP.Animations = finish({
    Idle = loop("m79_idle"),
    Inspect = still("m79_idle"),
    Draw = clip("m79_pullout", 0.829, {{0, snd("mwc_iw4s.weap_m79_first_lift_plr")}}),
    Equip = clip("m79_pullout", 0.829, {{0, snd("mwc_iw4s.weap_m79_first_lift_plr")}}),
    Draw_Quick = clip("m79_pullout", 0.75, {{0, snd("mwc_iw4s.weap_m79_first_lift_plr")}}),
    Draw_Empty = clip("m79_pullout", 0.829, {{0, snd("mwc_iw4s.weap_m79_first_lift_plr")}}),
    Holster = clip("m79_putaway", 0.829, {{0, snd("mwc_iw4s.weap_m79_putaway_plr")}}),
    Holster_Quick = clip("m79_putaway", 0.25, {{0, snd("mwc_iw4s.weap_m79_putaway_plr")}}),
    Holster_Empty = clip("m79_putaway", 0.829, {{0, snd("mwc_iw4s.weap_m79_putaway_plr")}}),
    Holster_Quick_Empty = clip("m79_putaway", 0.25, {{0, snd("mwc_iw4s.weap_m79_putaway_plr")}}),
    Sprint_In = clip("m79_sprint_in", 0.3),
    Sprint_Loop = clip("m79_sprint_loop", 0.699),
    Sprint_Out = clip("m79_sprint_out", 0.3),
    Fire = clip("m79_fire", nil, {{0, flash}, {0, eject}}),
    Fire_Ads = clip("m79_ads_fire", nil, {{0, flash}, {0, eject}}),
    Reload = reload("m79_reload", 2.599, 2.23, {{0, snd("mwc_iw4s.weap_m79_lift_plr")}, {5, snd("mwc_iw4s.weap_m79_open_plr")}, {28, snd("mwc_iw4s.weap_m79_clipout_plr")}, {58, snd("mwc_iw4s.weap_m79_clipin_plr")}, {80, snd("mwc_iw4s.weap_m79_chamber_plr")}})
})
