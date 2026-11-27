AddCSLuaFile()

local FRAMES = {
    idle = 60,
    pullout = 20,
    putaway = 15,
    sprint_in = 10,
    sprint_loop = 30,
    sprint_out = 10,
    melee_p1_swipe = 25,
    melee_p1_hit = 28,
    melee_p1_fatal = 30,
    melee_p1_miss = 25,
    melee_a1_swipe = 22,
    melee_a1_hit = 25,
    melee_a1_fatal = 28,
    melee_a1_miss = 22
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

    Melee_P1_Swipe = clip("melee_p1_swipe"),
    Melee_P1_Hit = clip("melee_p1_hit"),
    Melee_P1_Fatal = clip("melee_p1_fatal"),
    Melee_P1_Miss = clip("melee_p1_miss"),

    Melee_A1_Swipe = clip("melee_a1_swipe"),
    Melee_A1_Hit = clip("melee_a1_hit"),
    Melee_A1_Fatal = clip("melee_a1_fatal"),
    Melee_A1_Miss = clip("melee_a1_miss")
}

SWEP.Animations.Sprint_Loop.NextSequence = "Sprint_Loop"
for _, name in ipairs({"Draw", "Equip", "Draw_Quick", "Sprint_Out"}) do
    SWEP.Animations[name].NextSequence = "Idle"
end
