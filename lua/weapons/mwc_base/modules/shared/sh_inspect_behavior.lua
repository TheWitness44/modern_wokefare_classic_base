AddCSLuaFile()

local function hasRealInspectAnimation(weapon)
    local inspIndex = (weapon:Clip1() <= 0 and weapon:GetAnimation("Inspect_Empty") ~= nil) and "Inspect_Empty" or "Inspect"
    local translatedInspect = weapon:GetTranslatedAnimIndex(inspIndex)
    local inspAnim = weapon:GetAnimation(translatedInspect)
    if not istable(inspAnim) or not istable(inspAnim.Sequences) or #inspAnim.Sequences == 0 then
        return false
    end

    local idleIndex = weapon:GetIdleAnimation()
    local translatedIdle = weapon:GetTranslatedAnimIndex(idleIndex)
    if translatedInspect == translatedIdle then
        return false
    end

    local idleAnim = weapon:GetAnimation(translatedIdle)
    if istable(idleAnim) and istable(idleAnim.Sequences) and #idleAnim.Sequences > 0 then
        if inspAnim.Sequences[1] == idleAnim.Sequences[1] then
            return false
        end
    end

    return true
end

function SWEP:CanInspect()
    return hasRealInspectAnimation(self)
end
