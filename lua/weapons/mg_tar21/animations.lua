AddCSLuaFile()

local function snd(name)
    return function(self) self:DoSound(Sound(name)) end
end

local FRAMES = {
    tavor_gl_bullet_2_grenade = 24, tavor_gl_grenade_2_bullet = 24, tavor_gl_grenade_fire = 10,
    tavor_gl_grenade_idle = 0, tavor_gl_grenade_pullout = 33, tavor_gl_grenade_putaway = 20,
    tavor_gl_grenade_quick_pullout = 24, tavor_gl_grenade_quick_putaway = 8, tavor_gl_grenade_reload = 78,
    tavor_gl_grenade_sprint_in = 10, tavor_gl_grenade_sprint_loop = 30, tavor_gl_grenade_sprint_out = 10,
    tavor_hb_open_ads_fire = 6, tavor_hb_open_fire = 6, tavor_hb_open_first_time_pullout = 33,
    tavor_hb_open_idle = 0, tavor_hb_open_pullout = 29, tavor_hb_open_putaway = 25, tavor_hb_open_reload = 71,
    tavor_hb_open_sprint_in = 10, tavor_hb_open_sprint_loop = 30, tavor_hb_open_sprint_out = 10,
    tavor_reload_empty = 87, tavor_shotgun_ads_fire = 6, tavor_shotgun_bullet_2_shotty = 25, tavor_shotgun_fire = 6,
    tavor_shotgun_first_time_pullout = 33, tavor_shotgun_idle = 0, tavor_shotgun_pullout = 29,
    tavor_shotgun_putaway = 25, tavor_shotgun_reload = 71, tavor_shotgun_reload_empty = 87,
    tavor_shotgun_shotty_2_bullet = 22, tavor_shotgun_shotty_fire = 10, tavor_shotgun_shotty_idle = 0,
    tavor_shotgun_shotty_pullout = 25, tavor_shotgun_shotty_putaway = 25, tavor_shotgun_shotty_rechamber = 15,
    tavor_shotgun_shotty_reload_end = 50, tavor_shotgun_shotty_reload_loop = 33,
    tavor_shotgun_shotty_reload_start = 35, tavor_shotgun_shotty_sprint_in = 10,
    tavor_shotgun_shotty_sprint_loop = 30, tavor_shotgun_shotty_sprint_out = 10, tavor_shotgun_sprint_in = 10,
    tavor_shotgun_sprint_loop = 30, tavor_shotgun_sprint_out = 10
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
    Idle = still("tavor_hb_open_idle"),
    Inspect = still("tavor_hb_open_idle"),
    Draw = clip("tavor_hb_open_pullout", 0.829, {RAISE[1], RAISE[2]}),
    Equip = clip("tavor_hb_open_first_time_pullout", 1.1, {{11, snd("mwc_iw4s.weap_tavor_chamber_plr")}}),
    Draw_Quick = clip("tavor_hb_open_pullout", 0.75, {RAISE[1], RAISE[2]}),
    Draw_Empty = clip("tavor_hb_open_pullout", 0.829, {RAISE[1], RAISE[2]}),
    Holster = clip("tavor_hb_open_putaway", 0.55),
    Holster_Quick = clip("tavor_hb_open_putaway", 0.25),
    Holster_Empty = clip("tavor_hb_open_putaway", 0.55),
    Holster_Quick_Empty = clip("tavor_hb_open_putaway", 0.25),
    Sprint_In = clip("tavor_hb_open_sprint_in", 0.3),
    Sprint_Loop = clip("tavor_hb_open_sprint_loop", 0.699),
    Sprint_Out = clip("tavor_hb_open_sprint_out", 0.3),
    Fire = clip("tavor_hb_open_fire", nil, {{0, flash}, {0, eject}}),
    Fire_Ads = clip("tavor_hb_open_ads_fire", nil, {{0, flash}, {0, eject}}),
    Reload = reload("tavor_hb_open_reload", 2.5, 1.7, {{0, snd("mwc_iw4s.weap_tavor_lift_plr")}, {12, snd("mwc_iw4s.weap_tavor_clipout_plr")}, {47, snd("mwc_iw4s.weap_tavor_clipin_plr")}}),
    Reload_Empty = reload("tavor_reload_empty", 2.93, 1.7, {{0, snd("mwc_iw4s.weap_tavor_lift_plr")}, {13, snd("mwc_iw4s.weap_tavor_clipout_plr")}, {46, snd("mwc_iw4s.weap_tavor_clipin_plr")}, {66, snd("mwc_iw4s.weap_tavor_chamber_plr")}})
})

SWEP.GhostsAnimationSets = {}
SWEP.GhostsAnimationSets.iw4_m203 = finish({
    Idle = still("tavor_shotgun_idle"),
    Inspect = still("tavor_shotgun_idle"),
    Draw = clip("tavor_shotgun_pullout", 0.829, {RAISE[1], RAISE[2]}),
    Equip = clip("tavor_shotgun_first_time_pullout", 1.1, {{11, snd("mwc_iw4s.weap_tavor_chamber_plr")}}),
    Draw_Quick = clip("tavor_shotgun_pullout", 0.75, {RAISE[1], RAISE[2]}),
    Draw_Empty = clip("tavor_shotgun_pullout", 0.829, {RAISE[1], RAISE[2]}),
    Holster = clip("tavor_shotgun_putaway", 0.55),
    Holster_Quick = clip("tavor_shotgun_putaway", 0.25),
    Holster_Empty = clip("tavor_shotgun_putaway", 0.55),
    Holster_Quick_Empty = clip("tavor_shotgun_putaway", 0.25),
    Sprint_In = clip("tavor_shotgun_sprint_in", 0.3),
    Sprint_Loop = clip("tavor_shotgun_sprint_loop", 0.699),
    Sprint_Out = clip("tavor_shotgun_sprint_out", 0.3),
    Fire = clip("tavor_shotgun_fire", nil, {{0, flash}, {0, eject}}),
    Fire_Ads = clip("tavor_shotgun_ads_fire", nil, {{0, flash}, {0, eject}}),
    Reload = reload("tavor_shotgun_reload", 2.5, 1.7, {{0, snd("mwc_iw4s.weap_tavor_lift_plr")}, {12, snd("mwc_iw4s.weap_tavor_clipout_plr")}, {47, snd("mwc_iw4s.weap_tavor_clipin_plr")}}),
    Reload_Empty = reload("tavor_shotgun_reload_empty", 2.93, 1.7, {{0, snd("mwc_iw4s.weap_tavor_lift_plr")}, {13, snd("mwc_iw4s.weap_tavor_clipout_plr")}, {46, snd("mwc_iw4s.weap_tavor_clipin_plr")}, {66, snd("mwc_iw4s.weap_tavor_chamber_plr")}}),
    Underbarrel_On = clip("tavor_gl_bullet_2_grenade", 0.699, {{0, snd("mwc_iw4s.weap_m4m16_switch_grenade")}}),
    Underbarrel_Off = clip("tavor_gl_grenade_2_bullet", 0.699, {{0, snd("mwc_iw4s.weap_m4m16_switch_back")}}),
    Underbarrel_Idle = still("tavor_gl_grenade_idle"),
    Underbarrel_Fire = clip("tavor_gl_grenade_fire"),
    Underbarrel_Reload = reload("tavor_gl_grenade_reload", 2.599, 1.5, {{12, snd("mwc_iw4s.weap_m203_chamber_open_plr")}, {40, snd("mwc_iw4s.weap_m203_load_plr")}, {61, snd("mwc_iw4s.weap_m203_chamber_close_plr")}}),
    Underbarrel_Draw = clip("tavor_gl_grenade_pullout", 0.6, {RAISE[1], RAISE[2]}),
    Underbarrel_Draw_Quick = clip("tavor_gl_grenade_quick_pullout", 0.75, {RAISE[1], RAISE[2]}),
    Underbarrel_Draw_Empty = clip("tavor_gl_grenade_pullout", 0.5, {RAISE[1], RAISE[2]}),
    Underbarrel_Holster = clip("tavor_gl_grenade_putaway", 0.6),
    Underbarrel_Holster_Quick = clip("tavor_gl_grenade_quick_putaway", 0.25),
    Underbarrel_Holster_Empty = clip("tavor_gl_grenade_putaway", 0.5),
    Underbarrel_Holster_Quick_Empty = clip("tavor_gl_grenade_putaway", 0.25),
    Underbarrel_Sprint_In = clip("tavor_gl_grenade_sprint_in", 0.3),
    Underbarrel_Sprint_Loop = clip("tavor_gl_grenade_sprint_loop", 0.699),
    Underbarrel_Sprint_Out = clip("tavor_gl_grenade_sprint_out", 0.3)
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
    Idle = still("tavor_shotgun_idle"),
    Inspect = still("tavor_shotgun_idle"),
    Draw = clip("tavor_shotgun_pullout", 0.829, {RAISE[1], RAISE[2]}),
    Equip = clip("tavor_shotgun_first_time_pullout", 1.1, {{11, snd("mwc_iw4s.weap_tavor_chamber_plr")}}),
    Draw_Quick = clip("tavor_shotgun_pullout", 0.75, {RAISE[1], RAISE[2]}),
    Draw_Empty = clip("tavor_shotgun_pullout", 0.829, {RAISE[1], RAISE[2]}),
    Holster = clip("tavor_shotgun_putaway", 0.55),
    Holster_Quick = clip("tavor_shotgun_putaway", 0.25),
    Holster_Empty = clip("tavor_shotgun_putaway", 0.55),
    Holster_Quick_Empty = clip("tavor_shotgun_putaway", 0.25),
    Sprint_In = clip("tavor_shotgun_sprint_in", 0.3),
    Sprint_Loop = clip("tavor_shotgun_sprint_loop", 0.699),
    Sprint_Out = clip("tavor_shotgun_sprint_out", 0.3),
    Fire = clip("tavor_shotgun_fire", nil, {{0, flash}, {0, eject}}),
    Fire_Ads = clip("tavor_shotgun_ads_fire", nil, {{0, flash}, {0, eject}}),
    Reload = reload("tavor_shotgun_reload", 2.5, 1.7, {{0, snd("mwc_iw4s.weap_tavor_lift_plr")}, {12, snd("mwc_iw4s.weap_tavor_clipout_plr")}, {47, snd("mwc_iw4s.weap_tavor_clipin_plr")}}),
    Reload_Empty = reload("tavor_shotgun_reload_empty", 2.93, 1.7, {{0, snd("mwc_iw4s.weap_tavor_lift_plr")}, {13, snd("mwc_iw4s.weap_tavor_clipout_plr")}, {46, snd("mwc_iw4s.weap_tavor_clipin_plr")}, {66, snd("mwc_iw4s.weap_tavor_chamber_plr")}}),
    Underbarrel_On = clip("tavor_shotgun_bullet_2_shotty", 0.73, {{0, snd("mwc_iw4s.weap_m4m16_switch_grenade")}, {15, snd("mwc_iw4s.weap_shotattach_chamber_plr")}}),
    Underbarrel_Off = clip("tavor_shotgun_shotty_2_bullet", 0.73),
    Underbarrel_Idle = still("tavor_shotgun_shotty_idle"),
    Underbarrel_Fire = clip("tavor_shotgun_shotty_fire", nil, {{9.9, pump}}),
    Underbarrel_Fire_Last = clip("tavor_shotgun_shotty_fire"),
    Underbarrel_Rechamber = clip("tavor_shotgun_shotty_rechamber", nil, {{2, snd("mwc_iw4s.weap_shotattach_chamber_plr")}}),
    Underbarrel_Reload_Start = clip("tavor_shotgun_shotty_reload_start", 1, {{0, snd("mwc_iw4s.weap_shotattach_lift_plr")}, {28, snd("mwc_iw4s.weap_shotattach_clipin_plr")}}),
    Underbarrel_Reload_Loop = clip("tavor_shotgun_shotty_reload_loop", 0.75, {{26, snd("mwc_iw4s.weap_shotattach_clipin_plr")}, {33, snd("mwc_iw4s.weap_shotattach_end_plr")}}),
    Underbarrel_Reload_End = clip("tavor_shotgun_shotty_reload_end", 1.35, {{0, snd("mwc_iw4s.weap_shotattach_end_plr")}, {21, snd("mwc_iw4s.weap_shotattach_chamber_plr")}}),
    Underbarrel_Draw = clip("tavor_shotgun_shotty_pullout", 0.829, {RAISE[1], RAISE[2]}),
    Underbarrel_Draw_Quick = clip("tavor_shotgun_shotty_pullout", 0.75, {RAISE[1], RAISE[2]}),
    Underbarrel_Holster = clip("tavor_shotgun_shotty_putaway", 0.829),
    Underbarrel_Holster_Quick = clip("tavor_shotgun_shotty_putaway", 0.25),
    Underbarrel_Sprint_In = clip("tavor_shotgun_shotty_sprint_in", 0.3),
    Underbarrel_Sprint_Loop = clip("tavor_shotgun_shotty_sprint_loop", 0.699),
    Underbarrel_Sprint_Out = clip("tavor_shotgun_shotty_sprint_out", 0.3)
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
    attachSwitchAnims(SWEP.Animations, "tavor_hb_open_")
    attachSwitchAnims(SWEP.GhostsAnimationSets and SWEP.GhostsAnimationSets.iw4_m203, "tavor_shotgun_")
    attachSwitchAnims(SWEP.GhostsAnimationSets and SWEP.GhostsAnimationSets.iw4_masterkey, "tavor_shotgun_")
end
-- END_MW3_SWITCH_ANIMS
