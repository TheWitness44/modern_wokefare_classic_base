ENT.Base = "base_entity"
ENT.Type = "anim"
ENT.Spawnable = false
ENT.AdminOnly = false

--fork: set once the shell first hits something, so the client ends a trail the server can't stop for it
function ENT:SetupDataTables()
	self:NetworkVar("Bool", 0, "Collided")
end