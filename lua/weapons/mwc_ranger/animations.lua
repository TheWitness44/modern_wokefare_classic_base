AddCSLuaFile()

local function snd(name)
    return function(self) self:DoSound(Sound(name)) end
end

local FRAMES = {
    ranger_akimbo_l_fire = 15, ranger_akimbo_l_idle = 0, ranger_akimbo_l_pullout = 12, ranger_akimbo_l_putaway = 23,
    ranger_akimbo_l_reload_mp = 120, ranger_akimbo_l_sprint_in = 10, ranger_akimbo_l_sprint_loop = 30,
    ranger_akimbo_l_sprint_out = 10, ranger_akimbo_r_fire = 14, ranger_akimbo_r_idle = 0,
    ranger_akimbo_r_pullout = 12, ranger_akimbo_r_putaway = 23, ranger_akimbo_r_reload_mp = 120,
    ranger_akimbo_r_sprint_in = 10, ranger_akimbo_r_sprint_loop = 30, ranger_akimbo_r_sprint_out = 10,
    ranger_fire = 14, ranger_idle = 100, ranger_pullout = 24, ranger_putaway = 17, ranger_reload = 76,
    ranger_sprint_in = 10, ranger_sprint_loop = 30, ranger_sprint_out = 10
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
    Idle = loop("ranger_idle"),
    Inspect = still("ranger_idle"),
    Draw = clip("ranger_pullout", 0.625, {RAISE[1], RAISE[2]}),
    Equip = clip("ranger_pullout", 0.625),
    Draw_Quick = clip("ranger_pullout", 0.75, {RAISE[1], RAISE[2]}),
    Draw_Empty = clip("ranger_pullout", 0.649, {RAISE[1], RAISE[2]}),
    Holster = clip("ranger_putaway", 0.33),
    Holster_Quick = clip("ranger_putaway", 0.25),
    Holster_Empty = clip("ranger_putaway", 0.33),
    Holster_Quick_Empty = clip("ranger_putaway", 0.25),
    Sprint_In = clip("ranger_sprint_in", 0.3),
    Sprint_Loop = clip("ranger_sprint_loop", 0.699),
    Sprint_Out = clip("ranger_sprint_out", 0.3),
    Fire = clip("ranger_fire", nil, {{0, flash}, {0, eject}}),
    Reload = reload("ranger_reload", 2.529, 1.549, {{0, snd("mwc_iw4s.weap_ranger_lift_plr")}, {7, snd("mwc_iw4s.weap_ranger_open_plr")}, {13, snd("mwc_iw4s.weap_ranger_clipout_plr")}, {30, snd("mwc_iw4s.weap_ranger_clipin_plr")}, {41, snd("mwc_iw4s.weap_ranger_clipin_plr")}, {63, snd("mwc_iw4s.weap_ranger_chamber_plr")}})
})

SWEP.GhostsAnimationSets = {}
SWEP.GhostsAnimationSets.iw4_akimbo = finish({
    Idle = still("ranger_akimbo_r_idle"),
    Inspect = still("ranger_akimbo_r_idle"),
    Draw = clip("ranger_akimbo_r_pullout", 0.625, {RAISE[1], RAISE[2]}),
    Equip = clip("ranger_akimbo_r_pullout", 0.625),
    Draw_Quick = clip("ranger_akimbo_r_pullout", 0.75, {RAISE[1], RAISE[2]}),
    Draw_Empty = clip("ranger_akimbo_r_pullout", 0.649, {RAISE[1], RAISE[2]}),
    Holster = clip("ranger_akimbo_r_putaway", 0.33),
    Holster_Quick = clip("ranger_akimbo_r_putaway", 0.25),
    Holster_Empty = clip("ranger_akimbo_r_putaway", 0.33),
    Holster_Quick_Empty = clip("ranger_akimbo_r_putaway", 0.25),
    Sprint_In = clip("ranger_akimbo_r_sprint_in", 0.3),
    Sprint_Loop = clip("ranger_akimbo_r_sprint_loop", 0.699),
    Sprint_Out = clip("ranger_akimbo_r_sprint_out", 0.3),
    Fire = clip("ranger_akimbo_r_fire", nil, {{0, flash}, {0, eject}}),
    Reload = reload("ranger_akimbo_r_reload_mp", 2.529, 1.549, {{0, snd("mwc_iw4s.weap_ranger_lift_plr")}, {12, snd("mwc_iw4s.weap_ranger_clipout_plr")}, {53, snd("mwc_iw4s.weap_ranger_clipin_plr")}, {70, snd("mwc_iw4s.weap_ranger_clipin_plr")}, {106, snd("mwc_iw4s.weap_ranger_chamber_plr")}})
})

SWEP.AkimboLeft = {
    Fire = "ranger_akimbo_l_fire",
    Idle = "ranger_akimbo_l_idle",
    Reloads = {
        {Clip = "ranger_akimbo_l_reload_mp", Frames = 120, Add = 1.549, Time = 2.529, Anim = "Reload", Marks = {{0, "mwc_iw4s.weap_ranger_lift_plr"}, {11, "mwc_iw4s.weap_ranger_open_plr"}, {51, "mwc_iw4s.weap_ranger_clipin_plr"}, {69, "mwc_iw4s.weap_ranger_clipin_plr"}, {106, "mwc_iw4s.weap_ranger_chamber_plr"}}},
        {Clip = "ranger_akimbo_l_reload_mp", Frames = 120, Add = 1.549, Time = 2.529, Anim = "Reload_Empty", Marks = {{0, "mwc_iw4s.weap_ranger_lift_plr"}, {11, "mwc_iw4s.weap_ranger_open_plr"}, {51, "mwc_iw4s.weap_ranger_clipin_plr"}, {69, "mwc_iw4s.weap_ranger_clipin_plr"}, {106, "mwc_iw4s.weap_ranger_chamber_plr"}}}
    },
    Shared = {
        ranger_akimbo_r_pullout = "ranger_akimbo_l_pullout",
        ranger_akimbo_r_putaway = "ranger_akimbo_l_putaway",
        ranger_akimbo_r_sprint_in = "ranger_akimbo_l_sprint_in",
        ranger_akimbo_r_sprint_loop = "ranger_akimbo_l_sprint_loop",
        ranger_akimbo_r_sprint_out = "ranger_akimbo_l_sprint_out"
    }
}
