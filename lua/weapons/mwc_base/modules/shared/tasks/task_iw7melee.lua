AddCSLuaFile()
require("mwc_iw7_melee")

--fork: Infinite Warfare's melee weapons (SWEP.IW7Melee): a swing from the attack button or, the alternate set, the melee
--bind (mwc_iw7_melee)
local task = {}
task.Name = "IW7Melee"
task.Priority = 254
task.Flag = "Meleeing"

function task:CanBeSet(weapon)
    return mwc_iw7_melee.CanStart(weapon)
end

function task:OnSet(weapon)
    mwc_iw7_melee.Start(weapon)
end

function task:Think(weapon)
    return mwc_iw7_melee.Think(weapon)
end

function task:OnInterrupted(weapon, nextTask)
    mwc_iw7_melee.Stop(weapon)
end

function task:SetupDataTables(weapon)
    if weapon.IW7Melee == nil then return end
    mwc_iw7_melee.SetupDataTables(weapon)
end

SWEP:RegisterTask(task)
