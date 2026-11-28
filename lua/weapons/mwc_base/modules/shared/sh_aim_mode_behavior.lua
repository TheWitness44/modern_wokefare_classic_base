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

--fork: SWEP.DisableTacStance keeps a weapon out of Tac Stance (the classic CoD ports; the
--feature stays for weapons that give Cone.TacStance)
function SWEP:CanTacStance()
    return !self.DisableTacStance
        && self.Cone.TacStance
        && GetConVar("mgbase_sv_tacstance"):GetBool()
        && self:HasFlag("Aiming")
        && !self:GetHybrid()
        && !self:HasFlag("UsingUnderbarrel")
end

function SWEP:TacStance()
    if !self:CanTacStance() then return end
    
    if self:HasFlag("TacStance") then
        self:RemoveFlag("TacStance")
        self:EmitSound("Canted.On")
    else
        self:AddFlag("TacStance")
        self:EmitSound("Canted.Off")
    end
end

function SWEP:TacStanceLogic()
    if (self.DisableTacStance && self:HasFlag("TacStance")) then
        self:RemoveFlag("TacStance")
    end

    local speed = 1 / self:GetAnimLength("Ads_Out");

    if self:HasFlag("TacStance") then
        self:SetTacStanceDelta(math.min(self:GetTacStanceDelta() + speed * FrameTime(), 1))
    else
        self:SetTacStanceDelta(math.max(self:GetTacStanceDelta() - speed * FrameTime(), 0))
    end
end