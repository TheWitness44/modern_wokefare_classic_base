AddCSLuaFile()

local function snd(name)
    return function(self) self:DoSound(Sound(name)) end
end

local FRAMES = {
    akimbo_usp_empty_idle_l = 1, akimbo_usp_empty_idle_r = 0, akimbo_usp_empty_pullout_l = 28,
    akimbo_usp_empty_pullout_r = 28, akimbo_usp_empty_putaway_l = 30, akimbo_usp_empty_putaway_r = 30,
    akimbo_usp_fire_l = 7, akimbo_usp_fire_r = 7, akimbo_usp_idle_l = 200, akimbo_usp_idle_r = 200,
    akimbo_usp_lastshot_l = 7, akimbo_usp_lastshot_r = 7, akimbo_usp_pullout_l = 28, akimbo_usp_pullout_r = 28,
    akimbo_usp_putaway_l = 30, akimbo_usp_putaway_r = 30, akimbo_usp_reload_empty_l = 46,
    akimbo_usp_reload_empty_r = 46, akimbo_usp_reload_l = 39, akimbo_usp_reload_r = 39, akimbo_usp_sprint_in_l = 10,
    akimbo_usp_sprint_in_r = 10, akimbo_usp_sprint_loop_l = 30, akimbo_usp_sprint_loop_r = 30,
    akimbo_usp_sprint_out_l = 10, akimbo_usp_sprint_out_r = 10, usp_fire = 7, usp_fire_ads = 7, usp_idle = 0,
    usp_lastfire = 7, usp_pullout1 = 28, usp_putaway = 30, usp_reload = 39, usp_reload_empty = 46,
    usp_sprint_in = 10, usp_sprint_loop = 30, usp_sprint_out = 10, uspmgs_ads_fire = 7, uspmgs_fire = 7,
    uspmgs_idle = 300, uspmgs_lastfire = 7, uspmgs_melee = 16, uspmgs_pullout = 28, uspmgs_putaway = 30,
    uspmgs_reload = 44, uspmgs_reload_empty = 46, uspmgs_sprint_in = 10, uspmgs_sprint_loop = 30,
    uspmgs_sprint_out = 10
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
    Idle = still("usp_idle"),
    Inspect = still("usp_idle"),
    Draw = clip("usp_pullout1", 0.55, {RAISE[1], RAISE[2]}),
    Equip = clip("usp_pullout1", 0.25),
    Draw_Quick = clip("usp_pullout1", 0.25, {RAISE[1], RAISE[2]}),
    Draw_Empty = clip("usp_pullout1", 0.25, {RAISE[1], RAISE[2]}),
    Holster = clip("usp_putaway", 0.449),
    Holster_Quick = clip("usp_putaway", 0.25),
    Holster_Empty = clip("usp_putaway", 0.449),
    Holster_Quick_Empty = clip("usp_putaway", 0.25),
    Sprint_In = clip("usp_sprint_in", 0.3),
    Sprint_Loop = clip("usp_sprint_loop", 0.699),
    Sprint_Out = clip("usp_sprint_out", 0.3),
    Fire = clip("usp_fire", nil, {{0, flash}, {0, eject}}),
    Fire_Last = clip("usp_lastfire", nil, {{0, flash}, {0, eject}}),
    Fire_Ads = clip("usp_fire_ads", nil, {{0, flash}, {0, eject}}),
    Fire_Last_Ads = clip("usp_lastfire", nil, {{0, flash}, {0, eject}}),
    Reload = reload("usp_reload", 1.625, 1.2, {{0, snd("mwc_iw4s.weap_usp45_lift_plr")}, {9, snd("mwc_iw4s.weap_usp45_clipout_plr")}, {27, snd("mwc_iw4s.weap_usp45_clipin_plr")}}),
    Reload_Empty = reload("usp_reload_empty", 1.917, 1.2, {{0, snd("mwc_iw4s.weap_usp45_lift_plr")}, {9, snd("mwc_iw4s.weap_usp45_clipout_plr")}, {27, snd("mwc_iw4s.weap_usp45_clipin_plr")}, {35, snd("mwc_iw4s.weap_m9_chamber_plr")}})
})

SWEP.GhostsAnimationSets = {}
SWEP.GhostsAnimationSets.iw4_tactical = finish({
    Idle = loop("uspmgs_idle"),
    Inspect = still("uspmgs_idle"),
    Draw = clip("uspmgs_pullout", 0.55, {RAISE[1], RAISE[2], {0, snd("mwc_iw4s.weap_usp45_lift_plr")}}),
    Equip = clip("uspmgs_pullout", 0.25, {{0, snd("mwc_iw4s.weap_usp45_lift_plr")}}),
    Draw_Quick = clip("uspmgs_pullout", 0.25, {RAISE[1], RAISE[2], {0, snd("mwc_iw4s.weap_usp45_lift_plr")}}),
    Draw_Empty = clip("uspmgs_pullout", 0.25, {RAISE[1], RAISE[2], {0, snd("mwc_iw4s.weap_usp45_lift_plr")}}),
    Holster = clip("uspmgs_putaway", 0.449),
    Holster_Quick = clip("uspmgs_putaway", 0.25),
    Holster_Empty = clip("uspmgs_putaway", 0.449),
    Holster_Quick_Empty = clip("uspmgs_putaway", 0.25),
    Sprint_In = clip("uspmgs_sprint_in", 0.3),
    Sprint_Loop = clip("uspmgs_sprint_loop", 0.699),
    Sprint_Out = clip("uspmgs_sprint_out", 0.3),
    Fire = clip("uspmgs_fire", nil, {{0, flash}, {0, eject}}),
    Fire_Last = clip("uspmgs_lastfire", nil, {{0, flash}, {0, eject}}),
    Fire_Ads = clip("uspmgs_ads_fire", nil, {{0, flash}, {0, eject}}),
    Fire_Last_Ads = clip("uspmgs_lastfire", nil, {{0, flash}, {0, eject}}),
    Reload = reload("uspmgs_reload", 1.625, 1.2, {{0, snd("mwc_iw4s.weap_usp45_lift_plr")}, {7, snd("mwc_iw4s.weap_usp45_clipout_plr")}, {25, snd("mwc_iw4s.weap_usp45_clipin_plr")}}),
    Reload_Empty = reload("uspmgs_reload_empty", 1.917, 1.2, {{0, snd("mwc_iw4s.weap_usp45_lift_plr")}, {6, snd("mwc_iw4s.weap_usp45_clipout_plr")}, {25, snd("mwc_iw4s.weap_usp45_clipin_plr")}, {37, snd("mwc_iw4s.weap_m9_chamber_plr")}}),
    Melee_Own = clip("uspmgs_melee", 0.529)
})

SWEP.GhostsAnimationSets.iw4_akimbo = finish({
    Idle = loop("akimbo_usp_idle_r"),
    Inspect = still("akimbo_usp_idle_r"),
    Draw = clip("akimbo_usp_pullout_r", 0.55, {RAISE[1], RAISE[2], {0, snd("mwc_iw4s.weap_usp45_lift_plr")}}),
    Equip = clip("akimbo_usp_pullout_r", 0.25, {{0, snd("mwc_iw4s.weap_usp45_lift_plr")}}),
    Draw_Quick = clip("akimbo_usp_pullout_r", 0.25, {RAISE[1], RAISE[2], {0, snd("mwc_iw4s.weap_usp45_lift_plr")}}),
    Draw_Empty = clip("akimbo_usp_empty_pullout_r", 0.25, {RAISE[1], RAISE[2]}),
    Holster = clip("akimbo_usp_putaway_r", 0.449),
    Holster_Quick = clip("akimbo_usp_putaway_r", 0.25),
    Holster_Empty = clip("akimbo_usp_empty_putaway_r", 0.449),
    Holster_Quick_Empty = clip("akimbo_usp_empty_putaway_r", 0.25),
    Sprint_In = clip("akimbo_usp_sprint_in_r", 0.3),
    Sprint_Loop = clip("akimbo_usp_sprint_loop_r", 0.699),
    Sprint_Out = clip("akimbo_usp_sprint_out_r", 0.3),
    Fire = clip("akimbo_usp_fire_r", nil, {{0, flash}, {0, eject}}),
    Fire_Last = clip("akimbo_usp_lastshot_r", nil, {{0, flash}, {0, eject}}),
    Fire_Last_Ads = clip("akimbo_usp_lastshot_r", nil, {{0, flash}, {0, eject}}),
    Reload = reload("akimbo_usp_reload_r", 1.625, 1.2, {{7, snd("mwc_iw4s.weap_usp45_clipout_plr")}, {26, snd("mwc_iw4s.weap_usp45_clipin_plr")}}),
    Reload_Empty = reload("akimbo_usp_reload_empty_r", 1.917, 1.2, {{6, snd("mwc_iw4s.weap_usp45_clipout_plr")}, {26, snd("mwc_iw4s.weap_usp45_clipin_plr")}, {40, snd("mwc_iw4s.weap_m9_chamber_plr")}})
})

SWEP.AkimboLeft = {
    Fire = "akimbo_usp_fire_l",
    Idle = "akimbo_usp_idle_l",
    Reloads = {
        {Clip = "akimbo_usp_reload_l", Frames = 39, Add = 1.2, Time = 1.625, Anim = "Reload", Marks = {{0, "mwc_iw4s.weap_usp45_lift_plr"}, {7, "mwc_iw4s.weap_usp45_clipout_plr"}, {26, "mwc_iw4s.weap_usp45_clipin_plr"}}},
        {Clip = "akimbo_usp_reload_empty_l", Frames = 46, Add = 1.2, Time = 1.917, Anim = "Reload_Empty", Marks = {{0, "mwc_iw4s.weap_usp45_lift_plr"}, {6, "mwc_iw4s.weap_usp45_clipout_plr"}, {26, "mwc_iw4s.weap_usp45_clipin_plr"}, {40, "mwc_iw4s.weap_m9_chamber_plr"}}}
    },
    Shared = {
        akimbo_usp_pullout_r = "akimbo_usp_pullout_l",
        akimbo_usp_putaway_r = "akimbo_usp_putaway_l",
        akimbo_usp_empty_pullout_r = "akimbo_usp_empty_pullout_l",
        akimbo_usp_empty_putaway_r = "akimbo_usp_empty_putaway_l",
        akimbo_usp_sprint_in_r = "akimbo_usp_sprint_in_l",
        akimbo_usp_sprint_loop_r = "akimbo_usp_sprint_loop_l",
        akimbo_usp_sprint_out_r = "akimbo_usp_sprint_out_l"
    }
}
