AddCSLuaFile()

local function snd(name)
    return function(self) self:DoSound(Sound(name)) end
end

local FRAMES = {
    fal_fire = 5, fal_fire_ads = 5, fal_gun_to_m203 = 24, fal_idle = 100, fal_m203_attach_fire = 10,
    fal_m203_attach_idle = 0, fal_m203_attach_pullout = 30, fal_m203_attach_putaway = 18,
    fal_m203_attach_reload = 78, fal_m203_attach_sprint_in = 10, fal_m203_attach_sprint_loop = 30,
    fal_m203_attach_sprint_out = 10, fal_m203_fire = 5, fal_m203_fire_ads = 5, fal_m203_idle = 100,
    fal_m203_pullout = 36, fal_m203_putaway = 26, fal_m203_reload = 80, fal_m203_reload_empty = 98,
    fal_m203_sprint_in = 10, fal_m203_sprint_loop = 32, fal_m203_sprint_out = 10, fal_m203_to_gun = 24,
    fal_pullout = 35, fal_putaway = 25, fal_reload = 81, fal_reload_empty = 98, fal_shotgun_bullet_2_shotty = 25,
    fal_shotgun_fire = 5, fal_shotgun_fire_ads = 5, fal_shotgun_idle = 0, fal_shotgun_pullout = 36,
    fal_shotgun_putaway = 23, fal_shotgun_reload = 80, fal_shotgun_reload_empty = 98,
    fal_shotgun_shotty_2_bullet = 22, fal_shotgun_shotty_fire = 10, fal_shotgun_shotty_idle = 0,
    fal_shotgun_shotty_pullout = 25, fal_shotgun_shotty_putaway = 19, fal_shotgun_shotty_rechamber = 15,
    fal_shotgun_shotty_reload_end = 49, fal_shotgun_shotty_reload_loop = 33, fal_shotgun_shotty_reload_start = 35,
    fal_shotgun_shotty_sprint_in = 10, fal_shotgun_shotty_sprint_loop = 30, fal_shotgun_shotty_sprint_out = 10,
    fal_shotgun_sprint_in = 10, fal_shotgun_sprint_loop = 32, fal_shotgun_sprint_out = 10, fal_sprint_in = 10,
    fal_sprint_loop = 32, fal_sprint_out = 10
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
    Idle = loop("fal_idle"),
    Inspect = still("fal_idle"),
    Draw = clip("fal_pullout", 0.949, {RAISE[1], RAISE[2]}),
    Equip = clip("fal_pullout", 0.949),
    Draw_Quick = clip("fal_pullout", 0.75, {RAISE[1], RAISE[2]}),
    Draw_Empty = clip("fal_pullout", 0.949, {RAISE[1], RAISE[2]}),
    Holster = clip("fal_putaway", 0.6),
    Holster_Quick = clip("fal_putaway", 0.25),
    Holster_Empty = clip("fal_putaway", 0.6),
    Holster_Quick_Empty = clip("fal_putaway", 0.25),
    Sprint_In = clip("fal_sprint_in", 0.3),
    Sprint_Loop = clip("fal_sprint_loop", 0.699),
    Sprint_Out = clip("fal_sprint_out", 0.3),
    Fire = clip("fal_fire", nil, {{0, flash}, {0, eject}}),
    Fire_Ads = clip("fal_fire_ads", nil, {{0, flash}, {0, eject}}),
    Reload = reload("fal_reload", 2.7, 1.799, {{0, snd("mwc_iw4s.weap_fnfal_lift_plr")}, {29, snd("mwc_iw4s.weap_fnfal_clipout_plr")}, {47, snd("mwc_iw4s.weap_fnfal_clipin_plr")}}),
    Reload_Empty = reload("fal_reload_empty", 3.266, 1.799, {{0, snd("mwc_iw4s.weap_fnfal_lift_plr")}, {34, snd("mwc_iw4s.weap_fnfal_clipout_plr")}, {50, snd("mwc_iw4s.weap_fnfal_clipin_plr")}, {69, snd("mwc_iw4s.weap_fnfal_chamber_plr")}})
})

SWEP.GhostsAnimationSets = {}
SWEP.GhostsAnimationSets.iw4_m203 = finish({
    Idle = loop("fal_m203_idle"),
    Inspect = still("fal_m203_idle"),
    Draw = clip("fal_m203_pullout", 0.949, {RAISE[1], RAISE[2]}),
    Equip = clip("fal_m203_pullout", 0.949),
    Draw_Quick = clip("fal_m203_pullout", 0.75, {RAISE[1], RAISE[2]}),
    Draw_Empty = clip("fal_m203_pullout", 0.949, {RAISE[1], RAISE[2]}),
    Holster = clip("fal_m203_putaway", 0.6),
    Holster_Quick = clip("fal_m203_putaway", 0.25),
    Holster_Empty = clip("fal_m203_putaway", 0.6),
    Holster_Quick_Empty = clip("fal_m203_putaway", 0.25),
    Sprint_In = clip("fal_m203_sprint_in", 0.3),
    Sprint_Loop = clip("fal_m203_sprint_loop", 0.699),
    Sprint_Out = clip("fal_m203_sprint_out", 0.3),
    Fire = clip("fal_m203_fire", nil, {{0, flash}, {0, eject}}),
    Fire_Ads = clip("fal_m203_fire_ads", nil, {{0, flash}, {0, eject}}),
    Reload = reload("fal_m203_reload", 2.7, 1.799, {{0, snd("mwc_iw4s.weap_fnfal_lift_plr")}, {34, snd("mwc_iw4s.weap_fnfal_clipout_plr")}, {51, snd("mwc_iw4s.weap_fnfal_clipin_plr")}}),
    Reload_Empty = reload("fal_m203_reload_empty", 3.266, 1.799, {{0, snd("mwc_iw4s.weap_fnfal_lift_plr")}, {34, snd("mwc_iw4s.weap_fnfal_clipout_plr")}, {50, snd("mwc_iw4s.weap_fnfal_clipin_plr")}, {69, snd("mwc_iw4s.weap_fnfal_chamber_plr")}}),
    Underbarrel_On = clip("fal_gun_to_m203", 0.699),
    Underbarrel_Off = clip("fal_m203_to_gun", 0.699),
    Underbarrel_Idle = still("fal_m203_attach_idle"),
    Underbarrel_Fire = clip("fal_m203_attach_fire"),
    Underbarrel_Reload = reload("fal_m203_attach_reload", 2.599, 1.5, {{12, snd("mwc_iw4s.weap_m203_chamber_open_plr")}, {39, snd("mwc_iw4s.weap_m203_load_plr")}, {61, snd("mwc_iw4s.weap_m203_chamber_close_plr")}}),
    Underbarrel_Draw = clip("fal_m203_attach_pullout", 0.6, {RAISE[1], RAISE[2]}),
    Underbarrel_Draw_Quick = clip("fal_m203_attach_pullout", 0.75, {RAISE[1], RAISE[2]}),
    Underbarrel_Draw_Empty = clip("fal_m203_attach_pullout", 0.5, {RAISE[1], RAISE[2]}),
    Underbarrel_Holster = clip("fal_m203_attach_putaway", 0.6),
    Underbarrel_Holster_Quick = clip("fal_m203_attach_putaway", 0.25),
    Underbarrel_Holster_Empty = clip("fal_m203_attach_putaway", 0.5),
    Underbarrel_Holster_Quick_Empty = clip("fal_m203_attach_putaway", 0.25),
    Underbarrel_Sprint_In = clip("fal_m203_attach_sprint_in", 0.3),
    Underbarrel_Sprint_Loop = clip("fal_m203_attach_sprint_loop", 0.699),
    Underbarrel_Sprint_Out = clip("fal_m203_attach_sprint_out", 0.3)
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
    Idle = still("fal_shotgun_idle"),
    Inspect = still("fal_shotgun_idle"),
    Draw = clip("fal_shotgun_pullout", 0.949, {RAISE[1], RAISE[2]}),
    Equip = clip("fal_shotgun_pullout", 0.949),
    Draw_Quick = clip("fal_shotgun_pullout", 0.75, {RAISE[1], RAISE[2]}),
    Draw_Empty = clip("fal_shotgun_pullout", 0.949, {RAISE[1], RAISE[2]}),
    Holster = clip("fal_shotgun_putaway", 0.6),
    Holster_Quick = clip("fal_shotgun_putaway", 0.25),
    Holster_Empty = clip("fal_shotgun_putaway", 0.6),
    Holster_Quick_Empty = clip("fal_shotgun_putaway", 0.25),
    Sprint_In = clip("fal_shotgun_sprint_in", 0.3),
    Sprint_Loop = clip("fal_shotgun_sprint_loop", 0.699),
    Sprint_Out = clip("fal_shotgun_sprint_out", 0.3),
    Fire = clip("fal_shotgun_fire", nil, {{0, flash}, {0, eject}}),
    Fire_Ads = clip("fal_shotgun_fire_ads", nil, {{0, flash}, {0, eject}}),
    Reload = reload("fal_shotgun_reload", 2.7, 1.799, {{0, snd("mwc_iw4s.weap_fnfal_lift_plr")}, {33, snd("mwc_iw4s.weap_fnfal_clipout_plr")}, {49, snd("mwc_iw4s.weap_fnfal_clipin_plr")}}),
    Reload_Empty = reload("fal_shotgun_reload_empty", 3.266, 1.799, {{0, snd("mwc_iw4s.weap_fnfal_lift_plr")}, {34, snd("mwc_iw4s.weap_fnfal_clipout_plr")}, {50, snd("mwc_iw4s.weap_fnfal_clipin_plr")}, {68, snd("mwc_iw4s.weap_fnfal_chamber_plr")}}),
    Underbarrel_On = clip("fal_shotgun_bullet_2_shotty", 0.73, {{0, snd("mwc_iw4s.weap_shotattach_lift_plr")}, {15, snd("mwc_iw4s.weap_shotattach_chamber_plr")}}),
    Underbarrel_Off = clip("fal_shotgun_shotty_2_bullet", 0.73),
    Underbarrel_Idle = still("fal_shotgun_shotty_idle"),
    Underbarrel_Fire = clip("fal_shotgun_shotty_fire", nil, {{9.9, pump}}),
    Underbarrel_Fire_Last = clip("fal_shotgun_shotty_fire"),
    Underbarrel_Rechamber = clip("fal_shotgun_shotty_rechamber", nil, {{0, snd("mwc_iw4s.weap_shotattach_chamber_plr")}}),
    Underbarrel_Reload_Start = clip("fal_shotgun_shotty_reload_start", 1, {{0, snd("mwc_iw4s.weap_shotattach_lift_plr")}, {25, snd("mwc_iw4s.weap_shotattach_clipin_plr")}}),
    Underbarrel_Reload_Loop = clip("fal_shotgun_shotty_reload_loop", 0.75, {{23, snd("mwc_iw4s.weap_shotattach_clipin_plr")}}),
    Underbarrel_Reload_End = clip("fal_shotgun_shotty_reload_end", 1.35, {{20, snd("mwc_iw4s.weap_shotattach_chamber_plr")}, {33, snd("mwc_iw4s.weap_shotattach_end_plr")}}),
    Underbarrel_Draw = clip("fal_shotgun_shotty_pullout", 0.829, {RAISE[1], RAISE[2]}),
    Underbarrel_Draw_Quick = clip("fal_shotgun_shotty_pullout", 0.75, {RAISE[1], RAISE[2]}),
    Underbarrel_Holster = clip("fal_shotgun_shotty_putaway", 0.829),
    Underbarrel_Holster_Quick = clip("fal_shotgun_shotty_putaway", 0.25),
    Underbarrel_Sprint_In = clip("fal_shotgun_shotty_sprint_in", 0.3),
    Underbarrel_Sprint_Loop = clip("fal_shotgun_shotty_sprint_loop", 0.699),
    Underbarrel_Sprint_Out = clip("fal_shotgun_shotty_sprint_out", 0.3)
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
    attachSwitchAnims(SWEP.Animations, "fal_")
    attachSwitchAnims(SWEP.GhostsAnimationSets and SWEP.GhostsAnimationSets.iw4_m203, "fal_m203_")
    attachSwitchAnims(SWEP.GhostsAnimationSets and SWEP.GhostsAnimationSets.iw4_masterkey, "fal_shotgun_")
end
-- END_MW3_SWITCH_ANIMS
