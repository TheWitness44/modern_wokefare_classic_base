-- IW's dry fire: the click of a trigger pulled on an empty gun (MW2: PM 0x475D90 and 0x4750F0 raise EV_EMPTYCLIP,
-- CG_EntityEvent 0x48FD20 plays it).
-- - A pull on an empty magazine with nothing to reload from clicks, then the gun waits 500 ms (weaponTime). Held,
--   an automatic gun clicks again each time that runs out. With spare ammo IW reloads instead; here a gun only does
--   that with mgbase_autoreload on, so with it off the empty magazine clicks too.
-- - The shot that leaves no ammo at all clicks as well.
-- - The shooter hears the gun's emptyFireSoundPlayer and everyone else its emptyFireSound. A gun with segmented
--   (shell-by-shell) reloads never clicks.
-- Every IW game shares three clicks, weap_dryfire_pistol, _rifle and _smg, each with _plr and _npc aliases at the
-- game's own volumes (Saluki sound-bank exports; MW2 and MW3 share files, Ghosts and IW7 share theirs). A gun opts in
-- with SWEP.DryFire = {Game = "iw4" | "iw5" | "iw6" | "iw7", Kind = "pistol" | "rifle" | "smg"}, its game's alias;
-- Player = false when its shooter hears none (an empty emptyFireSoundPlayer: MW2's launchers), everyone else still
-- hearing its emptyFireSound.
AddCSLuaFile()
module("mwc_dryfire", package.seeall)

local REPEAT = 0.5
local LEVEL = 75
local PLAYER_PITCH, WORLD_PITCH = 100, 95

-- the files and alias volumes, {player, world}; IW7's alias volumes weren't readable (its sound banks keep hashed
-- names), so it takes Ghosts', whose files it shares
local GAMES = {
    iw4 = {Folder = "iw4", Player = {0.452, 0.4896}, World = {0.3291, 0.3703}},
    iw5 = {Folder = "iw4", Player = {0.6, 0.65}, World = {0.4, 0.45}},
    iw6 = {Folder = "iw6", Player = {0.2122, 0.2298}, World = {0.1414, 0.1591}},
    iw7 = {Folder = "iw6", Player = {0.2122, 0.2298}, World = {0.1414, 0.1591}}
}
local KINDS = {"pistol", "rifle", "smg"}

for game, info in pairs(GAMES) do
    for _, kind in ipairs(KINDS) do
        local file = "mwc/dryfire/" .. info.Folder .. "/weap_dryfire_" .. kind .. ".wav"
        local name = "mwc_dryfire." .. game .. "_" .. kind
        sound.Add({name = name .. "_plr", channel = CHAN_STATIC, level = LEVEL, volume = info.Player,
            pitch = PLAYER_PITCH, sound = file})
        sound.Add({name = name .. "_npc", channel = CHAN_STATIC, level = LEVEL, volume = info.World,
            pitch = WORLD_PITCH, sound = file})
    end
end

local function alias(weapon)
    local info = weapon.DryFire
    if not info or not GAMES[info.Game] or weapon:GetAnimation("Reload_Loop") then return end
    return "mwc_dryfire." .. info.Game .. "_" .. info.Kind
end

-- The click: the shooter's alias for them, the world's for everyone else
function Play(weapon)
    local name = alias(weapon)
    if not name then return end
    local shooterHears = weapon.DryFire.Player ~= false
    if CLIENT then
        if shooterHears and IsFirstTimePredicted() then weapon:EmitSound(name .. "_plr") end
        return
    end

    local owner = weapon:GetOwner()
    local others = RecipientFilter()
    others:AddPAS(weapon:GetPos())
    if IsValid(owner) and owner:IsPlayer() then
        others:RemovePlayer(owner)
        -- singleplayer runs no client prediction, so the shooter's click comes from here
        if shooterHears and game.SinglePlayer() then
            local shooter = RecipientFilter()
            shooter:AddPlayer(owner)
            weapon:EmitSound(name .. "_plr", nil, nil, nil, nil, nil, nil, shooter)
        end
    end
    weapon:EmitSound(name .. "_npc", nil, nil, nil, nil, nil, nil, others)
end

-- an empty magazine with nothing the gun will reload from
local function dry(weapon)
    if not weapon:IsEmpty() then return false end
    if weapon:Ammo1() <= 0 then return true end
    local owner = weapon:GetOwner()
    return IsValid(owner) and owner:IsPlayer() and owner:GetInfoNum("mgbase_autoreload", 1) < 1
end

-- The trigger, held: a fresh pull, or an automatic gun's next try, clicks a dry gun
function Trigger(weapon)
    if CurTime() < weapon:GetNextPrimaryFire() or weapon:GetCurrentTask() > 0 then return end
    local owner = weapon:GetOwner()
    if not IsValid(owner) or not (owner:KeyPressed(IN_ATTACK) or weapon.Primary.Automatic) then return end
    if not dry(weapon) then return end
    weapon:SetNextPrimaryFire(CurTime() + REPEAT)
    Play(weapon)
end

-- After a shot: the last round clicks (EV_EMPTYCLIP from 0x4750F0)
function Fired(weapon)
    if weapon:Clip1() <= 0 and weapon:Ammo1() <= 0 then Play(weapon) end
end
