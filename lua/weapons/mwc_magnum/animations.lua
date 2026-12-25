AddCSLuaFile()

local function snd(name)
    return function(self) self:DoSound(Sound(name)) end
end

local FRAMES = {
    coltanaconda_ads_fire = 12, coltanaconda_fire = 12, coltanaconda_fire_l = 12, coltanaconda_fire_r = 12,
    coltanaconda_idle = 200, coltanaconda_idle_l = 200, coltanaconda_idle_r = 200, coltanaconda_pullout = 29,
    coltanaconda_pullout_l = 29, coltanaconda_pullout_r = 29, coltanaconda_putaway = 33,
    coltanaconda_putaway_l = 27, coltanaconda_putaway_r = 27, coltanaconda_reload = 92, coltanaconda_reload_l = 92,
    coltanaconda_reload_r = 92, coltanaconda_sprint_in = 10, coltanaconda_sprint_in_l = 10,
    coltanaconda_sprint_in_r = 10, coltanaconda_sprint_loop = 30, coltanaconda_sprint_loop_l = 30,
    coltanaconda_sprint_loop_r = 30, coltanaconda_sprint_out = 10, coltanaconda_sprint_out_l = 10,
    coltanaconda_sprint_out_r = 10, coltanaconda_tac_ads_fire = 12, coltanaconda_tac_fire = 12,
    coltanaconda_tac_idle = 300, coltanaconda_tac_melee = 16, coltanaconda_tac_pullout = 29,
    coltanaconda_tac_putaway = 33, coltanaconda_tac_reload = 92, coltanaconda_tac_sprint_in = 10,
    coltanaconda_tac_sprint_loop = 30, coltanaconda_tac_sprint_out = 10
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
    set.Ads_In = hold(0.15)
    set.Ads_Out = hold(0.15)
    set.Jog_Out = hold(1)
    set.Jump = hold(1)
    set.Land = hold(1)
    set.Super_Sprint_In = {Base = "Sprint_In"}
    set.Super_Sprint_Loop = {Base = "Sprint_Loop"}
    set.Super_Sprint_Out = {Base = "Sprint_Out"}
    return set
end

SWEP.Animations = finish({
    Idle = loop("coltanaconda_idle"),
    Inspect = still("coltanaconda_idle"),
    Draw = clip("coltanaconda_pullout", 0.55, {RAISE[1], RAISE[2]}),
    Equip = clip("coltanaconda_pullout", 0.25),
    Draw_Quick = clip("coltanaconda_pullout", 0.25, {RAISE[1], RAISE[2]}),
    Draw_Empty = clip("coltanaconda_pullout", 0.25, {RAISE[1], RAISE[2]}),
    Holster = clip("coltanaconda_putaway", 0.449),
    Holster_Quick = clip("coltanaconda_putaway", 0.25),
    Holster_Empty = clip("coltanaconda_putaway", 0.449),
    Holster_Quick_Empty = clip("coltanaconda_putaway", 0.25),
    Sprint_In = clip("coltanaconda_sprint_in", 0.3),
    Sprint_Loop = clip("coltanaconda_sprint_loop", 0.699),
    Sprint_Out = clip("coltanaconda_sprint_out", 0.3),
    Fire = clip("coltanaconda_fire", nil, {{0, flash}, {0, eject}, {2, snd("mwc_iw4s.weap_deserteagle_fire_plr")}}),
    Fire_Ads = clip("coltanaconda_ads_fire", nil, {{0, flash}, {0, eject}, {2, snd("mwc_iw4s.weap_deserteagle_fire_plr")}}),
    Reload = reload("coltanaconda_reload", 3, 1.429, {{0, snd("mwc_iw4s.weap_coltanaconda_lift_plr")}, {20, snd("mwc_iw4s.weap_coltanaconda_clipout_plr")}, {50, snd("mwc_iw4s.weap_coltanaconda_clipin_plr")}, {66, snd("mwc_iw4s.weap_coltanaconda_chamber_plr")}})
})

SWEP.GhostsAnimationSets = {}
SWEP.GhostsAnimationSets.iw4_tactical = finish({
    Idle = loop("coltanaconda_tac_idle"),
    Inspect = still("coltanaconda_tac_idle"),
    Draw = clip("coltanaconda_tac_pullout", 0.55, {RAISE[1], RAISE[2]}),
    Equip = clip("coltanaconda_tac_pullout", 0.25),
    Draw_Quick = clip("coltanaconda_tac_pullout", 0.25, {RAISE[1], RAISE[2]}),
    Draw_Empty = clip("coltanaconda_tac_pullout", 0.25, {RAISE[1], RAISE[2]}),
    Holster = clip("coltanaconda_tac_putaway", 0.449),
    Holster_Quick = clip("coltanaconda_tac_putaway", 0.25),
    Holster_Empty = clip("coltanaconda_tac_putaway", 0.449),
    Holster_Quick_Empty = clip("coltanaconda_tac_putaway", 0.25),
    Sprint_In = clip("coltanaconda_tac_sprint_in", 0.3),
    Sprint_Loop = clip("coltanaconda_tac_sprint_loop", 0.699),
    Sprint_Out = clip("coltanaconda_tac_sprint_out", 0.3),
    Fire = clip("coltanaconda_tac_fire", nil, {{0, flash}, {0, eject}}),
    Fire_Ads = clip("coltanaconda_tac_ads_fire", nil, {{0, flash}, {0, eject}}),
    Reload = reload("coltanaconda_tac_reload", 3, 1.429, {{0, snd("mwc_iw4s.weap_coltanaconda_lift_plr")}, {20, snd("mwc_iw4s.weap_coltanaconda_clipout_plr")}, {50, snd("mwc_iw4s.weap_coltanaconda_clipin_plr")}, {67, snd("mwc_iw4s.weap_coltanaconda_chamber_plr")}}),
    Melee_Own = clip("coltanaconda_tac_melee", 0.529)
})

SWEP.GhostsAnimationSets.iw4_akimbo = finish({
    Idle = loop("coltanaconda_idle_r"),
    Inspect = still("coltanaconda_idle_r"),
    Draw = clip("coltanaconda_pullout_r", 0.55, {RAISE[1], RAISE[2]}),
    Equip = clip("coltanaconda_pullout_r", 0.25),
    Draw_Quick = clip("coltanaconda_pullout_r", 0.25, {RAISE[1], RAISE[2]}),
    Draw_Empty = clip("coltanaconda_pullout_r", 0.25, {RAISE[1], RAISE[2]}),
    Holster = clip("coltanaconda_putaway_r", 0.449),
    Holster_Quick = clip("coltanaconda_putaway_r", 0.25),
    Holster_Empty = clip("coltanaconda_putaway_r", 0.449),
    Holster_Quick_Empty = clip("coltanaconda_putaway_r", 0.25),
    Sprint_In = clip("coltanaconda_sprint_in_r", 0.3),
    Sprint_Loop = clip("coltanaconda_sprint_loop_r", 0.699),
    Sprint_Out = clip("coltanaconda_sprint_out_r", 0.3),
    Fire = clip("coltanaconda_fire_r", nil, {{0, flash}, {0, eject}}),
    Reload = reload("coltanaconda_reload_r", 3, 1.429, {{0, snd("mwc_iw4s.weap_coltanaconda_lift_plr")}, {20, snd("mwc_iw4s.weap_coltanaconda_clipout_plr")}, {50, snd("mwc_iw4s.weap_coltanaconda_clipin_plr")}, {71, snd("mwc_iw4s.weap_coltanaconda_chamber_plr")}})
})

SWEP.AkimboLeft = {
    Fire = "coltanaconda_fire_l",
    Idle = "coltanaconda_idle_l",
    Reloads = {
        {Clip = "coltanaconda_reload_l", Frames = 92, Add = 1.429, Time = 3, Anim = "Reload", Marks = {{0, "mwc_iw4s.weap_coltanaconda_lift_plr"}, {20, "mwc_iw4s.weap_coltanaconda_clipout_plr"}, {50, "mwc_iw4s.weap_coltanaconda_clipin_plr"}, {71, "mwc_iw4s.weap_coltanaconda_chamber_plr"}}},
        {Clip = "coltanaconda_reload_l", Frames = 92, Add = 1.429, Time = 3, Anim = "Reload_Empty", Marks = {{0, "mwc_iw4s.weap_coltanaconda_lift_plr"}, {20, "mwc_iw4s.weap_coltanaconda_clipout_plr"}, {50, "mwc_iw4s.weap_coltanaconda_clipin_plr"}, {71, "mwc_iw4s.weap_coltanaconda_chamber_plr"}}}
    },
    Shared = {
        coltanaconda_pullout_r = "coltanaconda_pullout_l",
        coltanaconda_putaway_r = "coltanaconda_putaway_l",
        coltanaconda_sprint_in_r = "coltanaconda_sprint_in_l",
        coltanaconda_sprint_loop_r = "coltanaconda_sprint_loop_l",
        coltanaconda_sprint_out_r = "coltanaconda_sprint_out_l"
    }
}
