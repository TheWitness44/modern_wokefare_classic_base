AddCSLuaFile()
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

-- Direction scale of PM_CmdScale (iw3mp 0x40DCB0, iw4mp 0x470BA0, iw5mp 0x1400356E0, all the same): the wish speed
-- takes the largest of forward (x player_backSpeedScale 0.7 when backwards) and side (x player_strafeSpeedScale 0.8),
-- over the largest raw input, so W+D runs full speed, pure strafe 0.8, backpedal 0.7, back-diagonal 0.8. It sits
-- under the hip and ADS scales above. While sprinting the side input first takes player_sprintStrafeSpeedScale 0.667
-- (iw3mp 0x40E410, iw4mp 0x471020), which only bends the direction. IW4 Player Mechanics runs its own CmdScale, so
-- this steps aside for any player it simulates.
local STRAFE_SPEED_SCALE, BACK_SPEED_SCALE, SPRINT_STRAFE_SPEED_SCALE = 0.8, 0.7, 0.667

local function directionScale(ply, mv)
    if IW4 and IW4.ShouldSimulate and IW4.ShouldSimulate(ply) then return 1 end
    local fmove, smove = mv:GetForwardSpeed(), mv:GetSideSpeed()
    if smove ~= 0 and fmove > 0 and mv:KeyDown(IN_SPEED) then
        smove = smove * SPRINT_STRAFE_SPEED_SCALE
        mv:SetSideSpeed(smove)
    end
    local forward, side = math.abs(fmove), math.abs(smove)
    local largest = math.max(forward, side)
    if largest == 0 then return 1 end
    if fmove < 0 then forward = forward * BACK_SPEED_SCALE end
    return math.max(forward, side * STRAFE_SPEED_SCALE) / largest
end

hook.Add("Move", "MWC_WeaponMoveSpeed", function(ply, mv)
    local w = ply:GetActiveWeapon()
    if not IsValid(w) or not weapons.IsBasedOn(w:GetClass(), "mwc_base") then return end   -- MWC weapons only
    local mult = moveScale(w, ply)
    -- ground only: CoD's air move (PM_AirMove) takes no direction scale
    if ply:GetMoveType() == MOVETYPE_WALK and ply:OnGround() and not ply:InVehicle() then
        mult = mult * directionScale(ply, mv)
    end
    if mult == 1 then return end

    mv:SetMaxClientSpeed(mv:GetMaxClientSpeed() * mult)
    mv:SetMaxSpeed(mv:GetMaxSpeed() * mult)
end)

-- No sprinting at ADS, as in CoD. SprintIn won't start while aiming, but Source runs on IN_SPEED by itself, so the key
-- comes out of the command in both predicted realms. A sprint key held through ADS stays out until it's released, so
-- letting go of ADS doesn't break straight into a sprint. Hold breath has its own bind (mwc_input "holdbreath").
hook.Add("StartCommand", "MWC_NoSprintWhileAiming", function(ply, cmd)
    if not cmd:KeyDown(IN_SPEED) then
        ply.m_bMWCSprintBlocked = nil
        return
    end

    if ply:GetMoveType() ~= MOVETYPE_WALK or ply:InVehicle() then return end

    if not ply.m_bMWCSprintBlocked then
        local w = ply:GetActiveWeapon()
        if not IsValid(w) or not weapons.IsBasedOn(w:GetClass(), "mwc_base") then return end   -- MWC weapons only
        if not w.BlocksSprint and not w:HasFlag("Aiming") and not cmd:KeyDown(IN_ATTACK2) then return end

        ply.m_bMWCSprintBlocked = true
    end

    cmd:RemoveKey(IN_SPEED)
end)
