AddCSLuaFile()

local function snd(name)
    return function(self) self:DoSound(Sound(name)) end
end

local FRAMES = {
    desert_eagle_ads_fire = 15, desert_eagle_fire = 15, desert_eagle_fire_l = 15, desert_eagle_fire_r = 15,
    desert_eagle_idle = 200, desert_eagle_idle_l = 200, desert_eagle_idle_r = 200, desert_eagle_pullout = 29,
    desert_eagle_pullout_l = 29, desert_eagle_pullout_r = 29, desert_eagle_putaway = 33,
    desert_eagle_putaway_l = 33, desert_eagle_putaway_r = 33, desert_eagle_reload = 58,
    desert_eagle_reload_empty = 62, desert_eagle_reload_empty_l = 62, desert_eagle_reload_empty_r = 62,
    desert_eagle_reload_l = 58, desert_eagle_reload_r = 58, desert_eagle_sprint_in = 10,
    desert_eagle_sprint_in_l = 10, desert_eagle_sprint_in_r = 10, desert_eagle_sprint_loop = 30,
    desert_eagle_sprint_loop_l = 30, desert_eagle_sprint_loop_r = 30, desert_eagle_sprint_out = 10,
    desert_eagle_sprint_out_l = 10, desert_eagle_sprint_out_r = 10, desert_eagle_tac_ads_fire = 15,
    desert_eagle_tac_fire = 15, desert_eagle_tac_idle = 300, desert_eagle_tac_melee_1 = 16,
    desert_eagle_tac_pullout = 29, desert_eagle_tac_putaway = 33, desert_eagle_tac_reload = 58,
    desert_eagle_tac_reload_empty = 62, desert_eagle_tac_sprint_in = 10, desert_eagle_tac_sprint_loop = 30,
    desert_eagle_tac_sprint_out = 10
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
    Idle = loop("desert_eagle_idle"),
    Inspect = still("desert_eagle_idle"),
    Draw = clip("desert_eagle_pullout", 0.55, {RAISE[1], RAISE[2]}),
    Equip = clip("desert_eagle_pullout", 0.25),
    Draw_Quick = clip("desert_eagle_pullout", 0.25, {RAISE[1], RAISE[2]}),
    Draw_Empty = clip("desert_eagle_pullout", 0.25, {RAISE[1], RAISE[2]}),
    Holster = clip("desert_eagle_putaway", 0.449),
    Holster_Quick = clip("desert_eagle_putaway", 0.25),
    Holster_Empty = clip("desert_eagle_putaway", 0.449),
    Holster_Quick_Empty = clip("desert_eagle_putaway", 0.25),
    Sprint_In = clip("desert_eagle_sprint_in", 0.3),
    Sprint_Loop = clip("desert_eagle_sprint_loop", 0.699),
    Sprint_Out = clip("desert_eagle_sprint_out", 0.3),
    Fire = clip("desert_eagle_fire", nil, {{0, flash}, {0, eject}}),
    Fire_Ads = clip("desert_eagle_ads_fire", nil, {{0, flash}, {0, eject}}),
    Reload = reload("desert_eagle_reload", 1.96, 1.429, {{0, snd("mwc_iw4s.weap_de50_clift_plr")}, {10, snd("mwc_iw4s.weap_de50_clipout_plr")}, {39, snd("mwc_iw4s.weap_de50_clipin_plr")}}),
    Reload_Empty = reload("desert_eagle_reload_empty", 2.099, 1.429, {{0, snd("mwc_iw4s.weap_de50_clift_plr")}, {10, snd("mwc_iw4s.weap_de50_clipout_plr")}, {39, snd("mwc_iw4s.weap_de50_clipin_plr")}, {47, snd("mwc_iw4s.weap_de50_chamber_plr")}})
})

SWEP.GhostsAnimationSets = {}
SWEP.GhostsAnimationSets.iw4_tactical = finish({
    Idle = loop("desert_eagle_tac_idle"),
    Inspect = still("desert_eagle_tac_idle"),
    Draw = clip("desert_eagle_tac_pullout", 0.55, {RAISE[1], RAISE[2]}),
    Equip = clip("desert_eagle_tac_pullout", 0.25),
    Draw_Quick = clip("desert_eagle_tac_pullout", 0.25, {RAISE[1], RAISE[2]}),
    Draw_Empty = clip("desert_eagle_tac_pullout", 0.25, {RAISE[1], RAISE[2]}),
    Holster = clip("desert_eagle_tac_putaway", 0.449),
    Holster_Quick = clip("desert_eagle_tac_putaway", 0.25),
    Holster_Empty = clip("desert_eagle_tac_putaway", 0.449),
    Holster_Quick_Empty = clip("desert_eagle_tac_putaway", 0.25),
    Sprint_In = clip("desert_eagle_tac_sprint_in", 0.3),
    Sprint_Loop = clip("desert_eagle_tac_sprint_loop", 0.699),
    Sprint_Out = clip("desert_eagle_tac_sprint_out", 0.3),
    Fire = clip("desert_eagle_tac_fire", nil, {{0, flash}, {0, eject}}),
    Fire_Ads = clip("desert_eagle_tac_ads_fire", nil, {{0, flash}, {0, eject}}),
    Reload = reload("desert_eagle_tac_reload", 1.96, 1.429, {{0, snd("mwc_iw4s.weap_de50_clift_plr")}, {10, snd("mwc_iw4s.weap_de50_clipout_plr")}, {39, snd("mwc_iw4s.weap_de50_clipin_plr")}}),
    Reload_Empty = reload("desert_eagle_tac_reload_empty", 2.099, 1.429, {{0, snd("mwc_iw4s.weap_de50_clift_plr")}, {10, snd("mwc_iw4s.weap_de50_clipout_plr")}, {39, snd("mwc_iw4s.weap_de50_clipin_plr")}, {47, snd("mwc_iw4s.weap_de50_chamber_plr")}}),
    Melee_Own = clip("desert_eagle_tac_melee_1", 0.529)
})

SWEP.GhostsAnimationSets.iw4_akimbo = finish({
    Idle = loop("desert_eagle_idle_r"),
    Inspect = still("desert_eagle_idle_r"),
    Draw = clip("desert_eagle_pullout_r", 0.55, {RAISE[1], RAISE[2]}),
    Equip = clip("desert_eagle_pullout_r", 0.25),
    Draw_Quick = clip("desert_eagle_pullout_r", 0.25, {RAISE[1], RAISE[2]}),
    Draw_Empty = clip("desert_eagle_pullout_r", 0.25, {RAISE[1], RAISE[2]}),
    Holster = clip("desert_eagle_putaway_r", 0.449),
    Holster_Quick = clip("desert_eagle_putaway_r", 0.25),
    Holster_Empty = clip("desert_eagle_putaway_r", 0.449),
    Holster_Quick_Empty = clip("desert_eagle_putaway_r", 0.25),
    Sprint_In = clip("desert_eagle_sprint_in_r", 0.3),
    Sprint_Loop = clip("desert_eagle_sprint_loop_r", 0.699),
    Sprint_Out = clip("desert_eagle_sprint_out_r", 0.3),
    Fire = clip("desert_eagle_fire_r", nil, {{0, flash}, {0, eject}}),
    Reload = reload("desert_eagle_reload_r", 1.96, 1.429, {{0, snd("mwc_iw4s.weap_de50_clift_plr")}, {10, snd("mwc_iw4s.weap_de50_clipout_plr")}, {39, snd("mwc_iw4s.weap_de50_clipin_plr")}}),
    Reload_Empty = reload("desert_eagle_reload_empty_r", 2.099, 1.429, {{0, snd("mwc_iw4s.weap_de50_clift_plr")}, {10, snd("mwc_iw4s.weap_de50_clipout_plr")}, {39, snd("mwc_iw4s.weap_de50_clipin_plr")}, {48, snd("mwc_iw4s.weap_de50_chamber_plr")}})
})

SWEP.AkimboLeft = {
    Fire = "desert_eagle_fire_l",
    Idle = "desert_eagle_idle_l",
    Reloads = {
        {Clip = "desert_eagle_reload_l", Frames = 58, Add = 1.429, Time = 1.96, Anim = "Reload", Marks = {{0, "mwc_iw4s.weap_de50_clift_plr"}, {10, "mwc_iw4s.weap_de50_clipout_plr"}, {39, "mwc_iw4s.weap_de50_clipin_plr"}}},
        {Clip = "desert_eagle_reload_empty_l", Frames = 62, Add = 1.429, Time = 2.099, Anim = "Reload_Empty", Marks = {{0, "mwc_iw4s.weap_de50_clift_plr"}, {10, "mwc_iw4s.weap_de50_clipout_plr"}, {39, "mwc_iw4s.weap_de50_clipin_plr"}, {48, "mwc_iw4s.weap_de50_chamber_plr"}}}
    },
    Shared = {
        desert_eagle_pullout_r = "desert_eagle_pullout_l",
        desert_eagle_putaway_r = "desert_eagle_putaway_l",
        desert_eagle_sprint_in_r = "desert_eagle_sprint_in_l",
        desert_eagle_sprint_loop_r = "desert_eagle_sprint_loop_l",
        desert_eagle_sprint_out_r = "desert_eagle_sprint_out_l"
    }
}
