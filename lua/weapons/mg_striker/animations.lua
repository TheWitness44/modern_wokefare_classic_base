AddCSLuaFile()

local function snd(name)
    return function(self) self:DoSound(Sound(name)) end
end

local FRAMES = {
    striker_fire = 10, striker_fire_ads = 10, striker_idle = 100, striker_pullout = 26, striker_pullout_quick = 5,
    striker_putaway = 25, striker_putaway_quick = 6, striker_reload_intro = 43, striker_reload_loop = 26,
    striker_reload_out = 13, striker_sprint_in = 10, striker_sprint_loop = 30, striker_sprint_out = 10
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
    Idle = loop("striker_idle"),
    Inspect = still("striker_idle"),
    Draw = clip("striker_pullout", 1, {RAISE[1], RAISE[2]}),
    Equip = clip("striker_pullout", 1),
    Draw_Quick = clip("striker_pullout_quick", 0.25, {RAISE[1], RAISE[2]}),
    Draw_Empty = clip("striker_pullout", 0.75, {RAISE[1], RAISE[2]}),
    Holster = clip("striker_putaway", 0.829),
    Holster_Quick = clip("striker_putaway_quick", 0.25),
    Holster_Empty = clip("striker_putaway", 0.43),
    Holster_Quick_Empty = clip("striker_putaway", 0.25),
    Sprint_In = clip("striker_sprint_in", 0.3),
    Sprint_Loop = clip("striker_sprint_loop", 0.699),
    Sprint_Out = clip("striker_sprint_out", 0.3),
    Fire = clip("striker_fire", nil, {{0, flash}, {0, eject}}),
    Fire_Ads = clip("striker_fire_ads", nil, {{0, flash}, {0, eject}}),
    Reload_Start = segment("striker_reload_intro", 1.146, 0.85, {{0, snd("mwc_iw4s.weap_striker_lift_plr")}, {20, snd("mwc_iw4s.weap_striker_clipin_plr")}, {36, snd("mwc_iw4s.weap_striker_chamber_plr")}}),
    Reload_Loop = segment("striker_reload_loop", 0.666, 0.3, {{3, snd("mwc_iw4s.weap_striker_clipin_plr")}, {19, snd("mwc_iw4s.weap_striker_chamber_plr")}}),
    Reload_End = segment("striker_reload_out", 0.432, nil, {{0, snd("mwc_iw4s.weap_striker_end_plr")}})
})

SWEP.IW4SegmentedReload = {
    Start = {Time = 1.146, Add = 0.85},
    Loop = {Time = 0.666, Add = 0.3},
    End = {Time = 0.432}
}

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
        tbl.Hamr_Switch_On = mw3Switch(pfx .. "hamr_reflex_switch_on", 39, {{0, "mwc_iw5.nt.weap_hybrid_scope_lift_plr"}, {12, "mwc_iw5.nt.weap_hybrid_scope_on_plr"}})
        tbl.Hamr_Switch_Off = mw3Switch(pfx .. "hamr_reflex_switch_off", 39, {{0, "mwc_iw5.nt.weap_hybrid_scope_lift_plr"}, {12, "mwc_iw5.nt.weap_hybrid_scope_off_plr"}})
    end
    attachSwitchAnims(SWEP.Animations, "striker_")
end
-- END_MW3_SWITCH_ANIMS
