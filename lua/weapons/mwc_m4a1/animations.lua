AddCSLuaFile()

local function snd(name)
    return function(self) self:DoSound(Sound(name)) end
end

local FRAMES = {
    m4_ads_fire = 5, m4_fire = 5, m4_first_time_pullout = 37, m4_idle = 100, m4_pullout = 33, m4_putaway = 20,
    m4_quick_pullout = 23, m4_quick_putaway = 8, m4_reload = 61, m4_reload_empty = 70, m4_shotgun_ads_fire = 5,
    m4_shotgun_bullet_2_shotty = 25, m4_shotgun_fire = 5, m4_shotgun_first_time_pullout = 37, m4_shotgun_idle = 100,
    m4_shotgun_pullout = 33, m4_shotgun_putaway = 20, m4_shotgun_quick_pullout = 23, m4_shotgun_quick_putaway = 8,
    m4_shotgun_reload = 61, m4_shotgun_reload_empty = 70, m4_shotgun_shotty_2_bullet = 22,
    m4_shotgun_shotty_fire = 10, m4_shotgun_shotty_idle = 100, m4_shotgun_shotty_pullout = 25,
    m4_shotgun_shotty_putaway = 25, m4_shotgun_shotty_rechamber = 15, m4_shotgun_shotty_reload_end = 50,
    m4_shotgun_shotty_reload_loop = 33, m4_shotgun_shotty_reload_start = 35, m4_shotgun_shotty_sprint_in = 10,
    m4_shotgun_shotty_sprint_loop = 30, m4_shotgun_shotty_sprint_out = 10, m4_shotgun_sprint_in = 10,
    m4_shotgun_sprint_loop = 30, m4_shotgun_sprint_out = 10, m4_sprint_in = 10, m4_sprint_loop = 30,
    m4_sprint_out = 10, m4m203_ads_fire = 5, m4m203_bullet_2_grenade = 24, m4m203_fire = 5,
    m4m203_first_time_pullout = 37, m4m203_grenade_2_bullet = 24, m4m203_grenade_fire = 10,
    m4m203_grenade_idle = 100, m4m203_grenade_pullout = 33, m4m203_grenade_putaway = 20,
    m4m203_grenade_quick_pullout = 26, m4m203_grenade_quick_putaway = 8, m4m203_grenade_reload = 78,
    m4m203_grenade_sprint_in = 10, m4m203_grenade_sprint_loop = 30, m4m203_grenade_sprint_out = 10,
    m4m203_idle = 100, m4m203_pullout = 33, m4m203_putaway = 25, m4m203_quick_pullout = 23,
    m4m203_quick_putaway = 8, m4m203_reload = 61, m4m203_reload_empty = 70, m4m203_sprint_in = 10,
    m4m203_sprint_loop = 30, m4m203_sprint_out = 10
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
    set.Ads_In = hold(0.25)
    set.Ads_Out = hold(0.25)
    set.Jog_Out = hold(1)
    set.Jump = hold(1)
    set.Land = hold(1)
    set.Super_Sprint_In = {Base = "Sprint_In"}
    set.Super_Sprint_Loop = {Base = "Sprint_Loop"}
    set.Super_Sprint_Out = {Base = "Sprint_Out"}
    return set
end

SWEP.Animations = finish({
    Idle = loop("m4_idle"),
    Inspect = still("m4_idle"),
    Draw = clip("m4_pullout", 0.75, {RAISE[1], RAISE[2], {0, snd("mwc_iw4s.weap_m4carbine_lift_plr")}}),
    Equip = clip("m4_first_time_pullout", 0.85, {{11, snd("mwc_iw4s.weap_m4carbine_first_chamber_plr")}}),
    Draw_Quick = clip("m4_quick_pullout", 0.75, {RAISE[1], RAISE[2]}),
    Draw_Empty = clip("m4_pullout", 0.75, {RAISE[1], RAISE[2], {0, snd("mwc_iw4s.weap_m4carbine_lift_plr")}}),
    Holster = clip("m4_putaway", 0.449, {{0, snd("mwc_iw4s.weap_m4carbine_lift_plr")}}),
    Holster_Quick = clip("m4_quick_putaway", 0.25),
    Holster_Empty = clip("m4_putaway", 0.449, {{0, snd("mwc_iw4s.weap_m4carbine_lift_plr")}}),
    Holster_Quick_Empty = clip("m4_putaway", 0.25, {{0, snd("mwc_iw4s.weap_m4carbine_lift_plr")}}),
    Sprint_In = clip("m4_sprint_in", 0.3),
    Sprint_Loop = clip("m4_sprint_loop", 0.699),
    Sprint_Out = clip("m4_sprint_out", 0.3),
    Fire = clip("m4_fire", nil, {{0, flash}, {0, eject}}),
    Fire_Ads = clip("m4_ads_fire", nil, {{0, flash}, {0, eject}}),
    Reload = reload("m4_reload", 2.029, 1.1, {{11, snd("mwc_iw4s.weap_m4carbine_clipout_plr")}, {37, snd("mwc_iw4s.weap_m4carbine_clipin_plr")}}),
    Reload_Empty = reload("m4_reload_empty", 2.359, 1.1, {{11, snd("mwc_iw4s.weap_m4carbine_clipout_plr")}, {37, snd("mwc_iw4s.weap_m4carbine_clipin_plr")}, {52, snd("mwc_iw4s.weap_m4carbine_chamber_close_plr")}})
})

SWEP.GhostsAnimationSets = {}
SWEP.GhostsAnimationSets.iw4_m203 = finish({
    Idle = loop("m4m203_idle"),
    Inspect = still("m4m203_idle"),
    Draw = clip("m4m203_pullout", 0.75, {RAISE[1], RAISE[2]}),
    Equip = clip("m4m203_first_time_pullout", 0.85, {{11, snd("mwc_iw4s.weap_m4carbine_first_chamber_plr")}}),
    Draw_Quick = clip("m4m203_quick_pullout", 0.75, {RAISE[1], RAISE[2]}),
    Draw_Empty = clip("m4m203_pullout", 0.75, {RAISE[1], RAISE[2]}),
    Holster = clip("m4m203_putaway", 0.449),
    Holster_Quick = clip("m4m203_quick_putaway", 0.25),
    Holster_Empty = clip("m4m203_putaway", 0.449),
    Holster_Quick_Empty = clip("m4m203_putaway", 0.25),
    Sprint_In = clip("m4m203_sprint_in", 0.3),
    Sprint_Loop = clip("m4m203_sprint_loop", 0.699),
    Sprint_Out = clip("m4m203_sprint_out", 0.3),
    Fire = clip("m4m203_fire", nil, {{0, flash}, {0, eject}}),
    Fire_Ads = clip("m4m203_ads_fire", nil, {{0, flash}, {0, eject}}),
    Reload = reload("m4m203_reload", 2.029, 1.1, {{11, snd("mwc_iw4s.weap_m4carbine_clipout_plr")}, {37, snd("mwc_iw4s.weap_m4carbine_clipin_plr")}}),
    Reload_Empty = reload("m4m203_reload_empty", 2.359, 1.1, {{11, snd("mwc_iw4s.weap_m4carbine_clipout_plr")}, {37, snd("mwc_iw4s.weap_m4carbine_clipin_plr")}, {52, snd("mwc_iw4s.weap_m4carbine_chamber_close_plr")}}),
    Underbarrel_On = clip("m4m203_bullet_2_grenade", 0.699, {{0, snd("mwc_iw4s.weap_m4m16_switch_grenade")}}),
    Underbarrel_Off = clip("m4m203_grenade_2_bullet", 0.699, {{0, snd("mwc_iw4s.weap_m4m16_switch_back")}}),
    Underbarrel_Idle = still("m4m203_grenade_idle"),
    Underbarrel_Fire = clip("m4m203_grenade_fire"),
    Underbarrel_Reload = reload("m4m203_grenade_reload", 2.599, 1.5, {{12, snd("mwc_iw4s.weap_m203_chamber_open_plr")}, {39, snd("mwc_iw4s.weap_m203_load_plr")}, {60, snd("mwc_iw4s.weap_m203_chamber_close_plr")}}),
    Underbarrel_Draw = clip("m4m203_grenade_pullout", 0.6, {RAISE[1], RAISE[2]}),
    Underbarrel_Draw_Quick = clip("m4m203_grenade_quick_pullout", 0.75, {RAISE[1], RAISE[2]}),
    Underbarrel_Draw_Empty = clip("m4m203_grenade_pullout", 0.5, {RAISE[1], RAISE[2]}),
    Underbarrel_Holster = clip("m4m203_grenade_putaway", 0.6),
    Underbarrel_Holster_Quick = clip("m4m203_grenade_quick_putaway", 0.25),
    Underbarrel_Holster_Empty = clip("m4m203_grenade_putaway", 0.5),
    Underbarrel_Holster_Quick_Empty = clip("m4m203_grenade_putaway", 0.25),
    Underbarrel_Sprint_In = clip("m4m203_grenade_sprint_in", 0.3),
    Underbarrel_Sprint_Loop = clip("m4m203_grenade_sprint_loop", 0.699),
    Underbarrel_Sprint_Out = clip("m4m203_grenade_sprint_out", 0.3)
})
do
    local set = SWEP.GhostsAnimationSets.iw4_m203
    set.Underbarrel_On.NextSequence = "Underbarrel_Idle"
    set.Underbarrel_Fire.NextSequence = "Underbarrel_Idle"
    set.Underbarrel_Reload.NextSequence = "Underbarrel_Idle"
    set.Underbarrel_Draw.NextSequence = "Underbarrel_Idle"
    set.Underbarrel_Draw_Quick.NextSequence = "Underbarrel_Idle"
    set.Underbarrel_Draw_Empty.NextSequence = "Underbarrel_Idle"
    set.Underbarrel_Sprint_Out.NextSequence = "Underbarrel_Idle"
    set.Underbarrel_Off.NextSequence = "Idle"
    set.Underbarrel_Sprint_Loop.NextSequence = "Underbarrel_Sprint_Loop"
end
SWEP.GhostsAnimationSets.iw4_masterkey = finish({
    Idle = loop("m4_shotgun_idle"),
    Inspect = still("m4_shotgun_idle"),
    Draw = clip("m4_shotgun_pullout", 0.75, {RAISE[1], RAISE[2], {0, snd("mwc_iw4s.weap_m4carbine_lift_plr")}}),
    Equip = clip("m4_shotgun_first_time_pullout", 0.85, {{11, snd("mwc_iw4s.weap_m4carbine_first_chamber_plr")}}),
    Draw_Quick = clip("m4_shotgun_quick_pullout", 0.75, {RAISE[1], RAISE[2]}),
    Draw_Empty = clip("m4_shotgun_pullout", 0.75, {RAISE[1], RAISE[2], {0, snd("mwc_iw4s.weap_m4carbine_lift_plr")}}),
    Holster = clip("m4_shotgun_putaway", 0.449),
    Holster_Quick = clip("m4_shotgun_quick_putaway", 0.25),
    Holster_Empty = clip("m4_shotgun_putaway", 0.449),
    Holster_Quick_Empty = clip("m4_shotgun_putaway", 0.25),
    Sprint_In = clip("m4_shotgun_sprint_in", 0.3),
    Sprint_Loop = clip("m4_shotgun_sprint_loop", 0.699),
    Sprint_Out = clip("m4_shotgun_sprint_out", 0.3),
    Fire = clip("m4_shotgun_fire", nil, {{0, flash}, {0, eject}}),
    Fire_Ads = clip("m4_shotgun_ads_fire", nil, {{0, flash}, {0, eject}}),
    Reload = reload("m4_shotgun_reload", 2.029, 1.1, {{11, snd("mwc_iw4s.weap_m4carbine_clipout_plr")}, {37, snd("mwc_iw4s.weap_m4carbine_clipin_plr")}}),
    Reload_Empty = reload("m4_shotgun_reload_empty", 2.359, 1.1, {{11, snd("mwc_iw4s.weap_m4carbine_clipout_plr")}, {37, snd("mwc_iw4s.weap_m4carbine_clipin_plr")}, {52, snd("mwc_iw4s.weap_m4carbine_chamber_close_plr")}}),
    Underbarrel_On = clip("m4_shotgun_bullet_2_shotty", 0.73, {{0, snd("mwc_iw4s.weap_m4m16_switch_grenade")}, {15, snd("mwc_iw4s.weap_shotattach_chamber_plr")}}),
    Underbarrel_Off = clip("m4_shotgun_shotty_2_bullet", 0.73, {{0, snd("mwc_iw4s.weap_m4m16_switch_back")}}),
    Underbarrel_Idle = still("m4_shotgun_shotty_idle"),
    Underbarrel_Fire = clip("m4_shotgun_shotty_fire", nil, {{9.9, pump}}),
    Underbarrel_Fire_Last = clip("m4_shotgun_shotty_fire"),
    Underbarrel_Rechamber = clip("m4_shotgun_shotty_rechamber", nil, {{3, snd("mwc_iw4s.weap_shotattach_chamber_plr")}}),
    Underbarrel_Reload_Start = clip("m4_shotgun_shotty_reload_start", 1, {{0, snd("mwc_iw4s.weap_shotattach_lift_plr")}, {35, snd("mwc_iw4s.weap_shotattach_clipin_plr")}}),
    Underbarrel_Reload_Loop = clip("m4_shotgun_shotty_reload_loop", 0.75, {{0, snd("mwc_iw4s.weap_shotattach_clipin_plr")}, {33, snd("mwc_iw4s.weap_shotattach_end_plr")}}),
    Underbarrel_Reload_End = clip("m4_shotgun_shotty_reload_end", 1.35, {{0, snd("mwc_iw4s.weap_shotattach_end_plr")}, {22, snd("mwc_iw4s.weap_shotattach_chamber_plr")}}),
    Underbarrel_Draw = clip("m4_shotgun_shotty_pullout", 0.829, {RAISE[1], RAISE[2], {0, snd("mwc_iw4s.weap_m4carbine_lift_plr")}}),
    Underbarrel_Draw_Quick = clip("m4_shotgun_shotty_pullout", 0.75, {RAISE[1], RAISE[2], {0, snd("mwc_iw4s.weap_m4carbine_lift_plr")}}),
    Underbarrel_Holster = clip("m4_shotgun_shotty_putaway", 0.829),
    Underbarrel_Holster_Quick = clip("m4_shotgun_shotty_putaway", 0.25),
    Underbarrel_Sprint_In = clip("m4_shotgun_shotty_sprint_in", 0.3),
    Underbarrel_Sprint_Loop = clip("m4_shotgun_shotty_sprint_loop", 0.699),
    Underbarrel_Sprint_Out = clip("m4_shotgun_shotty_sprint_out", 0.3)
})
do
    local set = SWEP.GhostsAnimationSets.iw4_masterkey
    set.Underbarrel_On.NextSequence = "Underbarrel_Idle"
    set.Underbarrel_Rechamber.NextSequence = "Underbarrel_Idle"
    set.Underbarrel_Reload_End.NextSequence = "Underbarrel_Idle"
    set.Underbarrel_Draw.NextSequence = "Underbarrel_Idle"
    set.Underbarrel_Draw_Quick.NextSequence = "Underbarrel_Idle"
    set.Underbarrel_Sprint_Out.NextSequence = "Underbarrel_Idle"
    set.Underbarrel_Off.NextSequence = "Idle"
    set.Underbarrel_Sprint_Loop.NextSequence = "Underbarrel_Sprint_Loop"
end

SWEP.GhostsUnderbarrelFireTime = {iw4_m203 = 0.3}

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
        tbl.Hamr_Switch_On = mw3Switch(pfx .. "hamr_reflex_switch_on", 39, {{0, "mwc_iw5.nt.weap_hybrid_scope_lift_plr"}, {12, "mwc_iw5.nt.weap_hybrid_scope_on_plr"}})
        tbl.Hamr_Switch_Off = mw3Switch(pfx .. "hamr_reflex_switch_off", 39, {{0, "mwc_iw5.nt.weap_hybrid_scope_lift_plr"}, {12, "mwc_iw5.nt.weap_hybrid_scope_off_plr"}})
    end
    attachSwitchAnims(SWEP.Animations, "m4_")
    attachSwitchAnims(SWEP.GhostsAnimationSets and SWEP.GhostsAnimationSets.iw4_m203, "m4m203_")
    attachSwitchAnims(SWEP.GhostsAnimationSets and SWEP.GhostsAnimationSets.iw4_masterkey, "m4_shotgun_")
end
-- END_MW3_SWITCH_ANIMS
