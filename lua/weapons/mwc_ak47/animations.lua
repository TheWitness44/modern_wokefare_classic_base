AddCSLuaFile()

local function snd(name)
    return function(self) self:DoSound(Sound(name)) end
end

local FRAMES = {
    ak47_grenadier_ads_fire = 5, ak47_grenadier_fire = 5, ak47_grenadier_first_time_pullout = 45,
    ak47_grenadier_fromgrenade = 24, ak47_grenadier_gren_quick_pullout = 24, ak47_grenadier_gren_quick_putaway = 8,
    ak47_grenadier_grenade_fire = 10, ak47_grenadier_grenade_idle = 0, ak47_grenadier_grenade_pullout = 29,
    ak47_grenadier_grenade_putaway = 25, ak47_grenadier_grenade_reload = 94, ak47_grenadier_grenade_sprint_in = 10,
    ak47_grenadier_grenade_sprint_out = 10, ak47_grenadier_idle = 0, ak47_grenadier_pullout = 29,
    ak47_grenadier_putaway = 25, ak47_grenadier_quick_pullout = 24, ak47_grenadier_quick_putaway = 8,
    ak47_grenadier_reload = 83, ak47_grenadier_reload_empty = 106, ak47_grenadier_sprint_in = 10,
    ak47_grenadier_sprint_loop = 30, ak47_grenadier_sprint_out = 10, ak47_grenadier_togrenade = 24,
    ak47_shotgun_ads_fire = 5, ak47_shotgun_bullet_2_shotty = 25, ak47_shotgun_fire = 5,
    ak47_shotgun_first_time_pullout = 45, ak47_shotgun_idle = 0, ak47_shotgun_pullout = 29,
    ak47_shotgun_pullout_quick = 24, ak47_shotgun_putaway = 25, ak47_shotgun_putaway_quick = 8,
    ak47_shotgun_reload = 83, ak47_shotgun_reload_empty = 106, ak47_shotgun_shotty_2_bullet = 22,
    ak47_shotgun_shotty_fire = 10, ak47_shotgun_shotty_idle = 0, ak47_shotgun_shotty_pullout = 25,
    ak47_shotgun_shotty_putaway = 25, ak47_shotgun_shotty_rechamber = 15, ak47_shotgun_shotty_reload_end = 50,
    ak47_shotgun_shotty_reload_loop = 33, ak47_shotgun_shotty_reload_start = 35, ak47_shotgun_shotty_sprint_in = 10,
    ak47_shotgun_shotty_sprint_loop = 30, ak47_shotgun_shotty_sprint_out = 10, ak47_shotgun_sprint_in = 10,
    ak47_shotgun_sprint_loop = 30, ak47_shotgun_sprint_out = 10, ak47_tac_ads_fire = 5, ak47_tac_fire = 5,
    ak47_tac_first_time_pullout = 45, ak47_tac_idle = 0, ak47_tac_pullout = 29, ak47_tac_pullout_quick = 24,
    ak47_tac_putaway = 25, ak47_tac_putaway_quick = 8, ak47_tac_reload = 83, ak47_tac_reload_empty = 106,
    ak47_tac_sprint_in = 10, ak47_tac_sprint_loop = 30, ak47_tac_sprint_out = 10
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
    Idle = still("ak47_tac_idle"),
    Inspect = still("ak47_tac_idle"),
    Draw = clip("ak47_tac_pullout", 0.949, {RAISE[1], RAISE[2]}),
    Equip = clip("ak47_tac_first_time_pullout", 1.399, {{18, snd("mwc_iw4s.weap_ak47_chamber_plr")}}),
    Draw_Quick = clip("ak47_tac_pullout_quick", 0.75, {RAISE[1], RAISE[2]}),
    Draw_Empty = clip("ak47_tac_pullout", 0.949, {RAISE[1], RAISE[2]}),
    Holster = clip("ak47_tac_putaway", 0.6),
    Holster_Quick = clip("ak47_tac_putaway_quick", 0.25),
    Holster_Empty = clip("ak47_tac_putaway", 0.6),
    Holster_Quick_Empty = clip("ak47_tac_putaway", 0.25),
    Sprint_In = clip("ak47_tac_sprint_in", 0.3),
    Sprint_Loop = clip("ak47_tac_sprint_loop", 0.699),
    Sprint_Out = clip("ak47_tac_sprint_out", 0.3),
    Fire = clip("ak47_tac_fire", nil, {{0, flash}, {0, eject}}),
    Fire_Ads = clip("ak47_tac_ads_fire", nil, {{0, flash}, {0, eject}}),
    Reload = reload("ak47_tac_reload", 2.5, 1.75, {{0, snd("mwc_iw4s.weap_ak47_lift_plr")}, {19, snd("mwc_iw4s.weap_ak47_clipout_plr")}, {57, snd("mwc_iw4s.weap_ak47_clipin_plr")}}),
    Reload_Empty = reload("ak47_tac_reload_empty", 3.25, 1.75, {{0, snd("mwc_iw4s.weap_ak47_lift_plr")}, {19, snd("mwc_iw4s.weap_ak47_clipout_plr")}, {56, snd("mwc_iw4s.weap_ak47_clipin_plr")}, {77, snd("mwc_iw4s.weap_ak47_chamber_plr")}})
})

SWEP.GhostsAnimationSets = {}
SWEP.GhostsAnimationSets.iw4_m203 = finish({
    Idle = still("ak47_grenadier_idle"),
    Inspect = still("ak47_grenadier_idle"),
    Draw = clip("ak47_grenadier_pullout", 0.949, {RAISE[1], RAISE[2]}),
    Equip = clip("ak47_grenadier_first_time_pullout", 1.399, {{18, snd("mwc_iw4s.weap_ak47_chamber_plr")}}),
    Draw_Quick = clip("ak47_grenadier_quick_pullout", 0.75, {RAISE[1], RAISE[2]}),
    Draw_Empty = clip("ak47_grenadier_pullout", 0.949, {RAISE[1], RAISE[2]}),
    Holster = clip("ak47_grenadier_putaway", 0.6),
    Holster_Quick = clip("ak47_grenadier_quick_putaway", 0.25),
    Holster_Empty = clip("ak47_grenadier_putaway", 0.6),
    Holster_Quick_Empty = clip("ak47_grenadier_putaway", 0.25),
    Sprint_In = clip("ak47_grenadier_sprint_in", 0.3),
    Sprint_Loop = clip("ak47_grenadier_sprint_loop", 0.699),
    Sprint_Out = clip("ak47_grenadier_sprint_out", 0.3),
    Fire = clip("ak47_grenadier_fire", nil, {{0, flash}, {0, eject}}),
    Fire_Ads = clip("ak47_grenadier_ads_fire", nil, {{0, flash}, {0, eject}}),
    Reload = reload("ak47_grenadier_reload", 2.5, 1.75, {{0, snd("mwc_iw4s.weap_ak47_lift_plr")}, {19, snd("mwc_iw4s.weap_ak47_clipout_plr")}, {57, snd("mwc_iw4s.weap_ak47_clipin_plr")}}),
    Reload_Empty = reload("ak47_grenadier_reload_empty", 3.25, 1.75, {{0, snd("mwc_iw4s.weap_ak47_lift_plr")}, {19, snd("mwc_iw4s.weap_ak47_clipout_plr")}, {56, snd("mwc_iw4s.weap_ak47_clipin_plr")}, {77, snd("mwc_iw4s.weap_ak47_chamber_plr")}}),
    Underbarrel_On = clip("ak47_grenadier_togrenade", 0.3, {{0, snd("mwc_iw4s.weap_ak47_switch_grenade")}}),
    Underbarrel_Off = clip("ak47_grenadier_fromgrenade", 0.349, {{0, snd("mwc_iw4s.weap_ak47_switch_back")}}),
    Underbarrel_Idle = still("ak47_grenadier_grenade_idle"),
    Underbarrel_Fire = clip("ak47_grenadier_grenade_fire"),
    Underbarrel_Reload = reload("ak47_grenadier_grenade_reload", 3.13, 2, {{15, snd("mwc_iw4s.weap_m79_clipout_plr")}, {53, snd("mwc_iw4s.weap_gp25_chamber_plr")}}),
    Underbarrel_Draw = clip("ak47_grenadier_grenade_pullout", 0.949, {RAISE[1], RAISE[2]}),
    Underbarrel_Draw_Quick = clip("ak47_grenadier_gren_quick_pullout", 0.75, {RAISE[1], RAISE[2]}),
    Underbarrel_Draw_Empty = clip("ak47_grenadier_grenade_pullout", 0.949, {RAISE[1], RAISE[2]}),
    Underbarrel_Holster = clip("ak47_grenadier_grenade_putaway", 0.6),
    Underbarrel_Holster_Quick = clip("ak47_grenadier_gren_quick_putaway", 0.25),
    Underbarrel_Holster_Empty = clip("ak47_grenadier_grenade_putaway", 0.6),
    Underbarrel_Holster_Quick_Empty = clip("ak47_grenadier_grenade_putaway", 0.25),
    Underbarrel_Sprint_In = clip("ak47_grenadier_grenade_sprint_in", 0.3),
    Underbarrel_Sprint_Loop = clip("ak47_grenadier_sprint_loop", 0.699),
    Underbarrel_Sprint_Out = clip("ak47_grenadier_grenade_sprint_out", 0.3)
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
    Idle = still("ak47_shotgun_idle"),
    Inspect = still("ak47_shotgun_idle"),
    Draw = clip("ak47_shotgun_pullout", 0.949, {RAISE[1], RAISE[2]}),
    Equip = clip("ak47_shotgun_first_time_pullout", 1.399, {{18, snd("mwc_iw4s.weap_ak47_chamber_plr")}}),
    Draw_Quick = clip("ak47_shotgun_pullout_quick", 0.75, {RAISE[1], RAISE[2]}),
    Draw_Empty = clip("ak47_shotgun_pullout", 0.949, {RAISE[1], RAISE[2]}),
    Holster = clip("ak47_shotgun_putaway", 0.6),
    Holster_Quick = clip("ak47_shotgun_putaway_quick", 0.25),
    Holster_Empty = clip("ak47_shotgun_putaway", 0.6),
    Holster_Quick_Empty = clip("ak47_shotgun_putaway", 0.25),
    Sprint_In = clip("ak47_shotgun_sprint_in", 0.3),
    Sprint_Loop = clip("ak47_shotgun_sprint_loop", 0.699),
    Sprint_Out = clip("ak47_shotgun_sprint_out", 0.3),
    Fire = clip("ak47_shotgun_fire", nil, {{0, flash}, {0, eject}}),
    Fire_Ads = clip("ak47_shotgun_ads_fire", nil, {{0, flash}, {0, eject}}),
    Reload = reload("ak47_shotgun_reload", 2.5, 1.75, {{0, snd("mwc_iw4s.weap_ak47_lift_plr")}, {19, snd("mwc_iw4s.weap_ak47_clipout_plr")}, {57, snd("mwc_iw4s.weap_ak47_clipin_plr")}}),
    Reload_Empty = reload("ak47_shotgun_reload_empty", 3.25, 1.75, {{0, snd("mwc_iw4s.weap_ak47_lift_plr")}, {19, snd("mwc_iw4s.weap_ak47_clipout_plr")}, {56, snd("mwc_iw4s.weap_ak47_clipin_plr")}, {77, snd("mwc_iw4s.weap_ak47_chamber_plr")}}),
    Underbarrel_On = clip("ak47_shotgun_bullet_2_shotty", 0.73, {{0, snd("mwc_iw4s.weap_ak47_switch_grenade")}, {16, snd("mwc_iw4s.weap_shotattach_chamber_plr")}}),
    Underbarrel_Off = clip("ak47_shotgun_shotty_2_bullet", 0.73, {{0, snd("mwc_iw4s.weap_ak47_switch_back")}}),
    Underbarrel_Idle = still("ak47_shotgun_shotty_idle"),
    Underbarrel_Fire = clip("ak47_shotgun_shotty_fire", nil, {{9.9, pump}}),
    Underbarrel_Fire_Last = clip("ak47_shotgun_shotty_fire"),
    Underbarrel_Rechamber = clip("ak47_shotgun_shotty_rechamber", nil, {{2, snd("mwc_iw4s.weap_shotattach_chamber_plr")}}),
    Underbarrel_Reload_Start = clip("ak47_shotgun_shotty_reload_start", 1, {{0, snd("mwc_iw4s.weap_shotattach_lift_plr")}, {35, snd("mwc_iw4s.weap_shotattach_clipin_plr")}}),
    Underbarrel_Reload_Loop = clip("ak47_shotgun_shotty_reload_loop", 0.75, {{0, snd("mwc_iw4s.weap_shotattach_clipin_plr")}, {33, snd("mwc_iw4s.weap_shotattach_end_plr")}}),
    Underbarrel_Reload_End = clip("ak47_shotgun_shotty_reload_end", 1.35, {{0, snd("mwc_iw4s.weap_shotattach_end_plr")}, {21, snd("mwc_iw4s.weap_shotattach_chamber_plr")}}),
    Underbarrel_Draw = clip("ak47_shotgun_shotty_pullout", 0.829, {RAISE[1], RAISE[2]}),
    Underbarrel_Draw_Quick = clip("ak47_shotgun_shotty_pullout", 0.75, {RAISE[1], RAISE[2]}),
    Underbarrel_Holster = clip("ak47_shotgun_shotty_putaway", 0.829),
    Underbarrel_Holster_Quick = clip("ak47_shotgun_shotty_putaway", 0.25),
    Underbarrel_Sprint_In = clip("ak47_shotgun_shotty_sprint_in", 0.3),
    Underbarrel_Sprint_Loop = clip("ak47_shotgun_shotty_sprint_loop", 0.699),
    Underbarrel_Sprint_Out = clip("ak47_shotgun_shotty_sprint_out", 0.3)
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

SWEP.GhostsUnderbarrelFireTime = {iw4_m203 = 0.5}
SWEP.IW4UnderbarrelSounds = {iw4_m203 = "mwc_iw4s.weap_gp25_fire_plr"}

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
    attachSwitchAnims(SWEP.Animations, "ak47_tac_")
    attachSwitchAnims(SWEP.GhostsAnimationSets and SWEP.GhostsAnimationSets.iw4_m203, "ak47_grenadier_")
    attachSwitchAnims(SWEP.GhostsAnimationSets and SWEP.GhostsAnimationSets.iw4_masterkey, "ak47_shotgun_")
end
-- END_MW3_SWITCH_ANIMS
