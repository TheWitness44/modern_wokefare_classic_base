-- MW2's engine perks on a player (iw4mp.exe). A player's perks are the NW2 bools "IW4Perk_<specialty>" that the Classic
-- CoD loadout sets from the class (IW4 Player Mechanics reads the same ones for the movement and footstep perks). The
-- values are Perk_RegisterDvars' defaults (0x46B5E0); every MW2 weapon inherits perks (inheritsPerks), so every gun here
-- does:
-- - Sleight of Hand (specialty_fastreload): the reload states (reloading, reload start and end, their interrupts) count
--   their timers down at 1 / perk_weapReloadMultiplier (0x4758F0) and the viewmodel plays their clips at that rate
--   (0x4B23C0), so the whole reload takes half the time, the moment the rounds go in included.
-- - Sleight of Hand Pro (specialty_quickdraw): the ADS raise and drop step x perk_quickDrawSpeedScale (0x473DB0).
-- - Lightweight Pro (specialty_fastsprintrecovery): the sprint drop lasts sprintOutTime x
--   perk_sprintRecoveryMultiplierActual (0x476D60), its clip runs at 1 / perk_sprintRecoveryMultiplierVisual (0x4B23C0).
-- - Steady Aim (specialty_bulletaccuracy): the hip spread's minimum and maximum x perk_weapSpreadMultiplier
--   (BG_GetSpreadForWeapon 0x47A140); the aimed spread blooms toward that maximum too.
-- - Steady Aim Pro (specialty_holdbreath): perk_extraBreath more seconds of held breath (PM_UpdateHoldBreath 0x474180).
-- One is older, MW2 having dropped it:
-- - Double Tap (specialty_rof, CoD4 to Black Ops): the time between shots, the bolt or pump worked between them and the
--   pause after a burst take perk_weapRateMultiplier as long.
AddCSLuaFile()
module("mwc_perks", package.seeall)

RELOAD_MULTIPLIER = 0.5
QUICKDRAW_SCALE = 1.5
SPRINT_RECOVERY_MULTIPLIER = 0.6
SPREAD_MULTIPLIER = 0.65
EXTRA_BREATH = 5
FIRE_MULTIPLIER = 0.75

local RELOAD, SPRINT_DROP, RECHAMBER = 1, 2, 3
local kinds = {}

function Has(ply, perk)
    return IsValid(ply) and ply:IsPlayer() and ply:GetNW2Bool("IW4Perk_" .. perk, false)
end

-- Which of MW2's sped-up weapon states an mg_base animation plays: the reloads (Reload_*, Akimbo_Reload_*,
-- Underbarrel_Reload_*), the sprint drops (Sprint_Out, Super_Sprint_Out) and the bolt or pump (Rechamber)
local function kindOf(seqIndex)
    local kind = kinds[seqIndex]
    if kind ~= nil then return kind end

    local name = string.lower(seqIndex)
    if string.find(name, "reload", 1, true) then
        kind = RELOAD
    elseif string.EndsWith(name, "sprint_out") then
        kind = SPRINT_DROP
    elseif string.StartsWith(name, "rechamber") then
        kind = RECHAMBER
    else
        kind = false
    end
    kinds[seqIndex] = kind
    return kind
end

function ReloadRate(ply)
    return Has(ply, "specialty_fastreload") and 1 / RELOAD_MULTIPLIER or 1
end

-- How much of its time a shot takes
function FireScale(ply)
    return Has(ply, "specialty_rof") and FIRE_MULTIPLIER or 1
end

-- The rate a weapon's animation, and the timers it sets, run at for its owner's perks
function AnimRate(weapon, seqIndex)
    if not isstring(seqIndex) then return 1 end
    local kind = kindOf(seqIndex)
    if kind == RELOAD then return ReloadRate(weapon:GetOwner()) end
    if kind == RECHAMBER then return 1 / FireScale(weapon:GetOwner()) end
    if kind == SPRINT_DROP and Has(weapon:GetOwner(), "specialty_fastsprintrecovery") then
        return 1 / SPRINT_RECOVERY_MULTIPLIER
    end
    return 1
end

function AdsScale(ply)
    return Has(ply, "specialty_quickdraw") and QUICKDRAW_SCALE or 1
end

function SpreadScale(ply)
    return Has(ply, "specialty_bulletaccuracy") and SPREAD_MULTIPLIER or 1
end

function ExtraBreath(ply)
    return Has(ply, "specialty_holdbreath") and EXTRA_BREATH or 0
end
