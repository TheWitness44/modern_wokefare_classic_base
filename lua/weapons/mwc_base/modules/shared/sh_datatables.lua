AddCSLuaFile()
require("mwc_utils")

--name, int
SWEP.NetworkedFlags = {}

--flag networking. using string literals as it's easier to add flags for custom functionality
--and lua takes care of them for us anyways
local function networkFlag(weapon, name)
    weapon.NetworkedFlags[name] = weapon.NetworkedFlags[name] || (2 ^ (table.Count(weapon.NetworkedFlags) % 31))
end

function SWEP:CustomNetworkVar(typ, name)
    if (typ == "Flag") then
        networkFlag(self, name)
        return
    end

    self:NetworkVar(typ, name)
end

--i've decided to not check if a flag name exists. if you're looking for a flag
--that doesn't exist i'd prefer if you checked your code when it errors
function SWEP:HasFlag(name)
    local flagValue = self.NetworkedFlags[name]
    if !flagValue then return end
    return bit.band(self:GetWeaponFlags(), flagValue) == flagValue
end

function SWEP:AddFlag(name)
    local flagValue = self.NetworkedFlags[name]
    if not flagValue then return end
    local cur = self:GetWeaponFlags()
    local nxt = bit.bor(cur, flagValue)
    if nxt ~= cur then
        self:SetWeaponFlags(nxt)
    end
end

function SWEP:RemoveFlag(name)
    local flagValue = self.NetworkedFlags[name]
    if not flagValue then return end
    local cur = self:GetWeaponFlags()
    local nxt = bit.band(cur, bit.bnot(flagValue))
    if nxt ~= cur then
        self:SetWeaponFlags(nxt)
    end
end

function SWEP:ToggleFlag(name)
    if (self:HasFlag(name)) then
        self:RemoveFlag(name)
    else
        self:AddFlag(name)
    end
end

--TODO: reconsider a lot of these vars, some probably dont need to be
function SWEP:SetupDataTables()
    self:CustomNetworkVar("Float", "AimDelta")
    self:CustomNetworkVar("Float", "Cone")
    self:CustomNetworkVar("Float", "AimModeDelta")
    self:CustomNetworkVar("Float", "TriggerDelta")
    

    self:CustomNetworkVar("Flag", "OnLadder")
    self:CustomNetworkVar("Flag", "FlashlightOn")
    self:CustomNetworkVar("Flag", "LaserOn") --fork: laser/light combo cycle state
    --fork: a PEQ's IR laser (seen only through night vision) and a night vision optic's tube (att LightModes, NightVision)
    self:CustomNetworkVar("Flag", "IRLaserOn")
    self:CustomNetworkVar("Flag", "NightVision")
    self:CustomNetworkVar("Flag", "BipodDeployed")
    self:CustomNetworkVar("Flag", "Aiming")
    self:CustomNetworkVar("Flag", "HoldingTrigger")
    self:CustomNetworkVar("Flag", "AutoFire")
    
    self:CustomNetworkVar("Entity", "ViewModel")
 
    self:CustomNetworkVar("Int", "SprayRounds")
    self:CustomNetworkVar("Int", "BurstRounds")
    self:CustomNetworkVar("Int", "AimMode")

    self:CustomNetworkVar("Angle", "BreathingAngle")
    --fork: IW's hip spread state and the view angles its turn growth compares against (mwc_spread)
    self:CustomNetworkVar("Float", "IWSpreadState")
    self:CustomNetworkVar("Angle", "IWSpreadAngles")
    --fork: Ghosts' lean fraction, -0.5 (left) to 0.5 (right) (mwc_lean)
    self:CustomNetworkVar("Float", "LeanFraction")
    --fork: the aimed idle sway's clock, amplitude and rate; its curve and the server time; and the breath (mwc_breath),
    --which clients evaluate between ticks; vectors keep sub-degree precision
    self:CustomNetworkVar("Vector", "ScopeIdleState")
    self:CustomNetworkVar("Vector", "ScopeIdleRates")
    self:CustomNetworkVar("Vector", "ScopeIdleMeta")
    --fork: the Ghosts walk bob (mwc_bob): cycle, rate and server time, and the ADS bob amplitudes
    self:CustomNetworkVar("Vector", "WalkBobState")
    self:CustomNetworkVar("Vector", "WalkBobAmp")

    --tasks
    self:CustomNetworkVar("Int", "CurrentTask")

    --tasks should use this to share same states ("reloading", "holstering", etc)
    --so outside code can just check for flags instead of looking inside tasks
    self:CustomNetworkVar("Int", "WeaponFlags")

    --let tasks also set their own dts
    for _, task in pairs(self.Tasks) do
        if (task.SetupDataTables != nil) then
            task:SetupDataTables(self)
        end
    end

    --input
    self:CustomNetworkVar("Int", "MWCButtons")
    self:CustomNetworkVar("Float", "MWCButtonPressTime")
    self:CustomNetworkVar("Int", "GhostsZoomLevel") --fork: the Ghosts variable zoom stage
end
