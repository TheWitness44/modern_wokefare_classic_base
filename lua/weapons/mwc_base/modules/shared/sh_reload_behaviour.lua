AddCSLuaFile()

function SWEP:GetMaxClip1WithChamber()
    local maxClip = self:GetMaxClip1()
    if maxClip <= 0 then return maxClip end

    local debugMag = self.GetDebugMagSize and self:GetDebugMagSize() or 0
    if debugMag > 0 then
        return debugMag
    end

    if self.CanChamberRound and self:HasFlag("Rechambered") then
        return maxClip + 1
    end

    return maxClip
end

function SWEP:IsLoopReload()
    return not self.DisableLoopReload and self:GetAnimation("Reload_Loop") ~= nil
end

function SWEP:ChooseReloadAnim()
    if self:IsLoopReload() then
        if self:GetAnimation("Reload_Empty_Chamber") and self:Clip1() <= 0 then
            return "Reload_Empty_Chamber"
        end

        if self:GetAnimation("Reload_Start_Empty") and self:Clip1() <= 0 then
            return "Reload_Start_Empty"
        end

        if self:GetAnimation("Reload_Start") then
            return "Reload_Start"
        end
    end

    if self:GetAnimation("Rechamber") and self:GetAnimation("Reload_Empty") and not self:HasFlag("Rechambered") then
        return "Reload_Empty"
    end

    if self:GetAnimation("Reload_Empty") and self:Clip1() <= 0 then
        return "Reload_Empty"
    end

    return "Reload"
end

function SWEP:ChooseReloadLoopAnim()
    local emptyVariant = self:HasFlag("ReloadEmptyVariant")

    if self:GetNextReloadSeq() == "Reload_Empty_Chamber" then
        if emptyVariant and self:GetAnimation("Reload_Start_Empty") then
            return "Reload_Start_Empty"
        end
        return "Reload_Start"
    end

    if emptyVariant and self:GetAnimation("Reload_Loop_Empty") then
        return "Reload_Loop_Empty"
    end

    return "Reload_Loop"
end

function SWEP:ChooseReloadEndAnim()
    local emptyVariant = self:GetAnimation("Reload_End_Empty") and (not self:HasFlag("Rechambered") or self:HasFlag("ReloadEmptyVariant"))

    return emptyVariant and "Reload_End_Empty" or "Reload_End"
end
