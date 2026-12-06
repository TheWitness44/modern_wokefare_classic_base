AddCSLuaFile()

local function snd(name)
    return function(self) self:DoSound(Sound(name)) end
end

local FRAMES = {
    beretta393_fire = 8, beretta393_fire_ads = 6, beretta393_fire_ads_last = 5, beretta393_idle = 0,
    beretta393_pullout = 28, beretta393_putaway = 30, beretta393_reload = 53, beretta393_reload_empty = 58,
    beretta393_sprint_in = 10, beretta393_sprint_loop = 30, beretta393_sprint_out = 10, beretta_akimbo_l_fire = 5,
    beretta_akimbo_l_fire_last = 5, beretta_akimbo_l_idle = 0, beretta_akimbo_l_pullout = 30,
    beretta_akimbo_l_putaway = 20, beretta_akimbo_l_reload = 69, beretta_akimbo_l_reload_empty = 88,
    beretta_akimbo_l_sprint_in = 10, beretta_akimbo_l_sprint_loop = 30, beretta_akimbo_l_sprint_out = 10,
    beretta_akimbo_r_fire = 5, beretta_akimbo_r_fire_last = 5, beretta_akimbo_r_idle = 0,
    beretta_akimbo_r_pullout = 25, beretta_akimbo_r_putaway = 25, beretta_akimbo_r_reload = 69,
    beretta_akimbo_r_reload_empty = 88, beretta_akimbo_r_sprint_in = 10, beretta_akimbo_r_sprint_loop = 30,
    beretta_akimbo_r_sprint_out = 10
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
    Idle = still("beretta393_idle"),
    Inspect = still("beretta393_idle"),
    Draw = clip("beretta393_pullout", 0.55, {RAISE[1], RAISE[2]}),
    Equip = clip("beretta393_pullout", 0.55),
    Draw_Quick = clip("beretta393_pullout", 0.55, {RAISE[1], RAISE[2]}),
    Draw_Empty = clip("beretta393_pullout", 0.55, {RAISE[1], RAISE[2]}),
    Holster = clip("beretta393_putaway", 0.449),
    Holster_Quick = clip("beretta393_putaway", 0.25),
    Holster_Empty = clip("beretta393_putaway", 0.449),
    Holster_Quick_Empty = clip("beretta393_putaway", 0.25),
    Sprint_In = clip("beretta393_sprint_in", 0.3),
    Sprint_Loop = clip("beretta393_sprint_loop", 0.699),
    Sprint_Out = clip("beretta393_sprint_out", 0.3),
    Fire = clip("beretta393_fire", nil, {{0, flash}, {0, eject}}),
    Fire_Ads = clip("beretta393_fire_ads", nil, {{0, flash}, {0, eject}}),
    Fire_Last_Ads = clip("beretta393_fire_ads_last", nil, {{0, flash}, {0, eject}}),
    Reload = reload("beretta393_reload", 1.759, 1.2, {{6, snd("mwc_iw4s.weap_m9_clipout_plr")}, {27, snd("mwc_iw4s.weap_m9_clipin_plr")}}),
    Reload_Empty = reload("beretta393_reload_empty", 1.929, 1.2, {{4, snd("mwc_iw4s.weap_m9_clipout_plr")}, {29, snd("mwc_iw4s.weap_m9_clipin_plr")}, {44, snd("mwc_iw4s.weap_m9_chamber_plr")}})
})

SWEP.GhostsAnimationSets = {}
SWEP.GhostsAnimationSets.iw4_akimbo = finish({
    Idle = still("beretta_akimbo_r_idle"),
    Inspect = still("beretta_akimbo_r_idle"),
    Draw = clip("beretta_akimbo_r_pullout", 0.55, {RAISE[1], RAISE[2]}),
    Equip = clip("beretta_akimbo_r_pullout", 0.55),
    Draw_Quick = clip("beretta_akimbo_r_pullout", 0.55, {RAISE[1], RAISE[2]}),
    Draw_Empty = clip("beretta_akimbo_r_pullout", 0.55, {RAISE[1], RAISE[2]}),
    Holster = clip("beretta_akimbo_r_putaway", 0.449),
    Holster_Quick = clip("beretta_akimbo_r_putaway", 0.25),
    Holster_Empty = clip("beretta_akimbo_r_putaway", 0.449),
    Holster_Quick_Empty = clip("beretta_akimbo_r_putaway", 0.25),
    Sprint_In = clip("beretta_akimbo_r_sprint_in", 0.3),
    Sprint_Loop = clip("beretta_akimbo_r_sprint_loop", 0.699),
    Sprint_Out = clip("beretta_akimbo_r_sprint_out", 0.3),
    Fire = clip("beretta_akimbo_r_fire", nil, {{0, flash}, {0, eject}}),
    Fire_Last = clip("beretta_akimbo_r_fire_last", nil, {{0, flash}, {0, eject}}),
    Reload = reload("beretta_akimbo_r_reload", 1.759, 1.2, {{4, snd("mwc_iw4s.weap_m9_clipout_plr")}, {39, snd("mwc_iw4s.weap_m9_clipin_plr")}}),
    Reload_Empty = reload("beretta_akimbo_r_reload_empty", 1.929, 1.2, {{4, snd("mwc_iw4s.weap_m9_clipout_plr")}, {45, snd("mwc_iw4s.weap_m9_clipin_plr")}, {65, snd("mwc_iw4s.weap_m9_chamber_plr")}})
})

SWEP.AkimboLeft = {
    Fire = "beretta_akimbo_l_fire",
    Idle = "beretta_akimbo_l_idle",
    Reloads = {
        {Clip = "beretta_akimbo_l_reload", Frames = 69, Add = 1.2, Time = 1.759, Anim = "Reload", Marks = {{4, "mwc_iw4s.weap_m9_clipout_plr"}, {36, "mwc_iw4s.weap_m9_clipin_plr"}}},
        {Clip = "beretta_akimbo_l_reload_empty", Frames = 88, Add = 1.2, Time = 1.929, Anim = "Reload_Empty", Marks = {{4, "mwc_iw4s.weap_m9_clipout_plr"}, {42, "mwc_iw4s.weap_m9_clipin_plr"}, {67, "mwc_iw4s.weap_m9_chamber_plr"}}}
    },
    Shared = {
        beretta_akimbo_r_pullout = "beretta_akimbo_l_pullout",
        beretta_akimbo_r_putaway = "beretta_akimbo_l_putaway",
        beretta_akimbo_r_sprint_in = "beretta_akimbo_l_sprint_in",
        beretta_akimbo_r_sprint_loop = "beretta_akimbo_l_sprint_loop",
        beretta_akimbo_r_sprint_out = "beretta_akimbo_l_sprint_out"
    }
}
