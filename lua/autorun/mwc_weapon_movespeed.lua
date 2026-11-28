AddCSLuaFile()
if not MWC_BASE then return end
require("mwc_perks")

-- SWEP.MoveSpeedMultiplier scales all movement through the predicted Move hook. mg_base declares it as 1, so
-- BuildCustomizedGun's reset restores it before attachments multiply it in their Stats; player speeds themselves are
-- never touched, so switching weapons restores them at once.
-- IW's walk while aiming (PM_CmdScale, iw4mp 0x470BA0; Ghosts' sub_14021FE10 is the same): from the moment the sight
-- starts to come up (the ADS flag with a raise fraction above 0) the wish speed takes 0.4, and the gun's
-- adsMoveSpeedScale stands in for its hip scale (an SMG's 2 walks at 0.8). IW7 runs the same rule, and an attachment's
-- movement block can override the gun's scales there (the getter 0x140740EF0). A gun opts in with
-- SWEP.AdsMoveSpeedMultiplier, its game's value; one whose value changes with its state (the RPR Evo's modes) gives
-- SWEP:GetAdsMoveSpeedMultiplier(). MW3's Stalker (specialty_stalker, perk bit 20) is a walk that never starts:
-- iw5mp sub_1400386D0 only sets the walk flag while aiming without it (Ghosts' sub_1402240E0 the same), so the
-- hip scale stays.
local ADS_SPEED_SCALE = 0.4

-- the weapon's movement scale this tick
local function moveScale(w, ply)
    local ads = w.GetAdsMoveSpeedMultiplier and w:GetAdsMoveSpeedMultiplier() or w.AdsMoveSpeedMultiplier
    if ads and w.HasFlag and w:HasFlag("Aiming") and w:GetAimDelta() > 0
        and not mwc_perks.Has(ply, "specialty_stalker") then
        return ADS_SPEED_SCALE * ads
    end
    return w.MoveSpeedMultiplier or 1
end

hook.Add("Move", "MWC_WeaponMoveSpeed", function(ply, mv)
    local w = ply:GetActiveWeapon()
    if not IsValid(w) then return end
    local mult = moveScale(w, ply)
    if mult == 1 then return end

    mv:SetMaxClientSpeed(mv:GetMaxClientSpeed() * mult)
    mv:SetMaxSpeed(mv:GetMaxSpeed() * mult)
end)

-- No sprinting at ADS, as in CoD. SprintIn won't start while aiming, but Source runs on IN_SPEED by itself, so the key
-- comes out of the command in both predicted realms. A sprint key held through ADS stays out until it's released, so
-- letting go of ADS doesn't break straight into a sprint. Hold breath has its own bind (mw_input "holdbreath").
hook.Add("StartCommand", "MWC_NoSprintWhileAiming", function(ply, cmd)
    if not cmd:KeyDown(IN_SPEED) then
        ply.m_bMWCSprintBlocked = nil
        return
    end

    if ply:GetMoveType() ~= MOVETYPE_WALK or ply:InVehicle() then return end

    if not ply.m_bMWCSprintBlocked then
        local w = ply:GetActiveWeapon()
        if not IsValid(w) or not w.HasFlag or not w.GetBreathingSwayAngle then return end   -- mg_base weapons only
        if not w:HasFlag("Aiming") and not cmd:KeyDown(IN_ATTACK2) then return end

        ply.m_bMWCSprintBlocked = true
    end

    cmd:RemoveKey(IN_SPEED)
end)
