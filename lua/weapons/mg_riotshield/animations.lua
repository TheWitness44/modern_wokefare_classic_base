AddCSLuaFile()

local function snd(name)
    return function(self) self:DoSound(Sound(name)) end
end

local FRAMES = {
    riotshield_idle = 0, riotshield_melee = 40, riotshield_pullout = 45, riotshield_putaway = 61,
    riotshield_sprint_in = 10, riotshield_sprint_loop = 30, riotshield_sprint_out = 10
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

local RAISE = {{0, snd("mwc_iw4.raise")}, {0, snd("mwc_iw4.raise_layer")}}

local function finish(set, idle)
    if set.Sprint_Loop then set.Sprint_Loop.NextSequence = "Sprint_Loop" end
    for _, name in ipairs({"Draw", "Equip", "Draw_Quick", "Draw_Empty", "Fire", "Fire_Last", "Fire_Ads", "Fire_Last_Ads", "Reload", "Reload_Empty", "Sprint_Out", "Rechamber", "Rechamber_Ads"}) do
        if set[name] then set[name].NextSequence = "Idle" end
    end
    set.Ads_In = hold(0.1)
    set.Ads_Out = hold(0.1)
    set.Jog_Out = hold(1)
    set.Jump = hold(1)
    set.Land = hold(1)
    set.Super_Sprint_In = {Base = "Sprint_In"}
    set.Super_Sprint_Loop = {Base = "Sprint_Loop"}
    set.Super_Sprint_Out = {Base = "Sprint_Out"}
    return set
end

SWEP.Animations = finish({
    Idle = still("riotshield_idle"),
    Inspect = still("riotshield_idle"),
    Draw = clip("riotshield_pullout", 0.75, {RAISE[1], RAISE[2]}),
    Equip = clip("riotshield_pullout", 0.75),
    Draw_Quick = clip("riotshield_pullout", 0.3, {RAISE[1], RAISE[2]}),
    Draw_Empty = clip("riotshield_pullout", 0.75, {RAISE[1], RAISE[2]}),
    Holster = clip("riotshield_putaway", 0.6),
    Holster_Quick = clip("riotshield_putaway", 0.3),
    Holster_Empty = clip("riotshield_putaway", 0.6),
    Holster_Quick_Empty = clip("riotshield_putaway", 0.3),
    Sprint_In = clip("riotshield_sprint_in", 0.3),
    Sprint_Loop = clip("riotshield_sprint_loop", 0.699),
    Sprint_Out = clip("riotshield_sprint_out", 0.3),
    Fire = clip("riotshield_idle", nil, {{0, flash}, {0, eject}}),
    Reload = reload("riotshield_idle", 0, 0, {}),
    Melee_Own = clip("riotshield_melee", 1.36)
})
