AddCSLuaFile()

local function clip(seq, last, length, extra)
    local anim = {Sequences = {seq}, Fps = 30, Length = length or last / 30}
    for k, v in pairs(extra or {}) do
        anim[k] = v
    end
    return anim
end

local function still(length)
    return {Sequences = {"fistsonly_idle"}, Fps = 30, Length = length, Standin = true}
end

SWEP.Animations = {
    Idle = clip("fistsonly_idle", 144, nil, {Continue = true}),
    Equip = clip("fistsonly_raise", 20, 0.7),
    Draw = clip("fistsonly_raise", 20, 0.7),
    Draw_Quick = clip("fistsonly_quick_raise", 6, 0.23),
    Holster = clip("fistsonly_drop", 10, 0.3),
    Holster_Quick = clip("fistsonly_quick_drop", 5, 0.1),
    Sprint_In = clip("fistsonly_sprint_in", 5, 0.2),
    Sprint_Loop = clip("fistsonly_sprint_loop", 20, nil, {Continue = true}),
    Sprint_Out = clip("fistsonly_sprint_out", 8, 0.3),
    Super_Sprint_In = {Base = "Sprint_In"},
    Super_Sprint_Loop = {Base = "Sprint_Loop"},
    Super_Sprint_Out = {Base = "Sprint_Out"},
    Ads_In = still(0.1),
    Ads_Out = still(0.1),
    Fire = still(0.1),
    Jog_Out = still(0.1),
    Jump = still(0.1),
    Land = still(0.1),

    Melee_P1_Swipe = clip("fistsonly_swipe", 17),
    Melee_P1_Hit = clip("fistsonly_swipe", 17),
    Melee_P1_Fatal = clip("fistsonly_swipe", 17),
    Melee_P1_Miss = clip("fistsonly_swipe", 17),

    Melee_A1_Swipe = clip("fistsonly_stab", 17),
    Melee_A1_Hit = clip("fistsonly_stab", 17),
    Melee_A1_Fatal = clip("fistsonly_stab", 17),
    Melee_A1_Miss = clip("fistsonly_stab", 17)
}
