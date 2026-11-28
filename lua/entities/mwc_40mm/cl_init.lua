include("shared.lua")

ENT.RenderGroup = RENDERGROUP_TRANSLUCENT
ENT.m_bStartedParticle = false

function ENT:IsMoving()
	return self:GetVelocity():LengthSqr() > 0
end

function ENT:DrawTranslucent(flags)
	if (self:IsMoving()) then
		self:DrawModel(flags)
	end
end

--fork: the flight's trail, which grenades of a game with one play (MW Base's MW19 40mm_trail is gone)
function ENT:StartTrail()
end

function ENT:StopTrail()
end

function ENT:Think()
	if self:WaterLevel() > 0 or self:GetCollided() then
		self:StopTrail()
		self.m_bStartedParticle = true
	end

	if self:IsMoving() and not self.m_bStartedParticle then
		self:StartTrail()
		self.m_bStartedParticle = true
	end
end