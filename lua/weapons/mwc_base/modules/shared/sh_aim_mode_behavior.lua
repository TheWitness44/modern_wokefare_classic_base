AddCSLuaFile()

function SWEP:CanChangeAimMode()
    return true
end

--fork: the zoom stages the Ghosts variable lens gives the equipped scope (mwc_ghosts_attachments)
function SWEP:GetVariableZoom()
    return self.m_GhostsVariableZoom
end

function SWEP:GetHybrid()
    if !self:GetSight() then
        return false
    end

    return self:GetVariableZoom() || self:GetSight().ReticleHybrid
end