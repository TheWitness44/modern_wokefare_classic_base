AddCSLuaFile()

local FRAMES = {
    idle = 60,
    pullout = 20,
    putaway = 15,
    sprint_in = 10,
    sprint_loop = 30,
    sprint_out = 10,
    throw_in = 7,
    throw_loop = 30,
    throw_out = 7,
    melee_p1_swipe = 30,
    melee_p1_hit = 30,
    melee_p1_fatal = 30,
    melee_p1_miss = 30,
    fists_idle = 60,
    fists_pullout = 18,
    fists_putaway = 15,
    fists_sprint_in = 10,
    fists_sprint_loop = 30,
    fists_sprint_out = 10,
    fists_p1 = 18,
    fists_a1 = 18
}

local function clip(seq, length)
    local natural = FRAMES[seq] / 30
    return {Sequences = {seq}, Fps = 30 * natural / (length or natural), Length = natural}
end

local function loop(seq)
    local anim = clip(seq)
    anim.Continue = true
    return anim
end

local function still(length)
    return {Base = "Idle", Fps = 30, Length = length}
end

SWEP.Animations = {
    Idle = loop("idle"),
    Inspect = still(1),
    Draw = clip("pullout", 0.5),
    Equip = clip("pullout", 0.5),
    Draw_Quick = clip("pullout", 0.35),
    Holster = clip("putaway", 0.35),
    Holster_Quick = clip("putaway", 0.2),
    Sprint_In = clip("sprint_in", 0.25),
    Sprint_Loop = clip("sprint_loop", 0.7),
    Sprint_Out = clip("sprint_out", 0.25),
    Super_Sprint_In = {Base = "Sprint_In"},
    Super_Sprint_Loop = {Base = "Sprint_Loop"},
    Super_Sprint_Out = {Base = "Sprint_Out"},
    Ads_In = still(0.1),
    Ads_Out = still(0.1),
    Jog_Out = still(1),
    Jump = still(1),
    Land = still(1),

    Throw_In = clip("throw_in"),
    Throw_Loop = loop("throw_loop"),
    Throw_Out = clip("throw_out"),

    Melee_P1_Swipe = clip("melee_p1_swipe"),
    Melee_P1_Hit = clip("melee_p1_hit"),
    Melee_P1_Fatal = clip("melee_p1_fatal"),
    Melee_P1_Miss = clip("melee_p1_miss"),

    Fists_Idle = loop("fists_idle"),
    Fists_Draw = clip("fists_pullout", 0.45),
    Fists_Equip = clip("fists_pullout", 0.45),
    Fists_Draw_Quick = clip("fists_pullout", 0.3),
    Fists_Holster = clip("fists_putaway", 0.3),
    Fists_Holster_Quick = clip("fists_putaway", 0.2),
    Fists_Sprint_In = clip("fists_sprint_in", 0.25),
    Fists_Sprint_Loop = clip("fists_sprint_loop", 0.7),
    Fists_Sprint_Out = clip("fists_sprint_out", 0.25),
    Fists_Super_Sprint_In = {Base = "Fists_Sprint_In"},
    Fists_Super_Sprint_Loop = {Base = "Fists_Sprint_Loop"},
    Fists_Super_Sprint_Out = {Base = "Fists_Sprint_Out"},

    Fists_Melee_P1_Swipe = clip("fists_p1"),
    Fists_Melee_P1_Hit = clip("fists_p1"),
    Fists_Melee_P1_Fatal = clip("fists_p1"),
    Fists_Melee_P1_Miss = clip("fists_p1"),
    Fists_Melee_A1_Swipe = clip("fists_a1"),
    Fists_Melee_A1_Hit = clip("fists_a1"),
    Fists_Melee_A1_Fatal = clip("fists_a1"),
    Fists_Melee_A1_Miss = clip("fists_a1")
}

SWEP.Animations.Sprint_Loop.NextSequence = "Sprint_Loop"
SWEP.Animations.Fists_Sprint_Loop.NextSequence = "Fists_Sprint_Loop"
for _, name in ipairs({"Draw", "Equip", "Draw_Quick", "Sprint_Out"}) do
    SWEP.Animations[name].NextSequence = "Idle"
    SWEP.Animations["Fists_" .. name].NextSequence = "Fists_Idle"
end
