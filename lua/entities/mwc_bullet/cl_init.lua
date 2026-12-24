include("shared.lua")

ENT.RenderGroup = RENDERGROUP_TRANSLUCENT
ENT.bWhizz = false

local flareMaterial = Material("sprites/orangecore1_gmod")
local cvBulletDLight = CreateClientConVar("mwc_fx_bullet_dlight", "0", true, false,
	"Enable per-bullet dynamic lights (expensive on shotguns and full-auto).", 0, 1)

function ENT:DrawTranslucent(flags)
	if not self.m_ShadowDestroyed then
		self:DestroyShadow()
		self.m_ShadowDestroyed = true
	end

	local speed = self.GetBulletSpeed and self:GetBulletSpeed() or self:GetVelocity():Length()
	if speed <= 1 then
		return
	end
	
	if cvBulletDLight:GetBool() then
		self:DrawLight()
	end
	self:DrawTracer()
	self:DrawBullet()
end

function ENT:DrawLight()
	local dlight = DynamicLight(self:EntIndex())
	if dlight then
		dlight.pos = self:GetPos()
		dlight.r = 255
		dlight.g = 155
		dlight.b = 0
		dlight.brightness = 2
		dlight.Decay = 500
		dlight.Size = 128
		dlight.DieTime = CurTime() + 0.1
	end
end

function ENT:DrawBullet()
	local pos = self:GetPos()
	local dist = math.min(pos:Distance(EyePos()), 300)
	local size = dist * 0.0128

	render.SetMaterial(flareMaterial)
	render.DrawSprite(pos, size, size, color_white)
end

function ENT:DrawTracer()
	local pos = self:GetPos()
	local back = pos - self:GetAngles():Forward() * 76.8

	render.SetMaterial(flareMaterial)
	render.DrawBeam(back, pos, 0.9, 0, 0.5, color_white)
end

function ENT:Think()
	if (!IsValid(GetViewEntity())) then
		return
	end

	if (self.bWhizz || self:GetOwner() == GetViewEntity()) then
		return
	end

	--fork: Ghosts' whizby (mwc_bullet_fx) at the round's closest point to the eye, once it's within the far radius
	local speed = self.GetBulletSpeed and self:GetBulletSpeed() or self:GetVelocity():Length()
	if speed <= 1 then
		return
	end

	local dir = self:GetAngles():Forward()
	local eye = EyePos()
	local ahead = (eye - self:GetPos()):Dot(dir)
	-- only as the round arrives (a tenth of a second out), not when its line first lines up with the eye
	if (ahead > speed * 0.1) then
		return
	end

	local closest = self:GetPos() + dir * math.max(ahead, 0)
	local dist = eye:Distance(closest)

	if (dist <= 160) then
		mwc_bullet_fx.PlayWhizby(closest, dir, dist)
		self.bWhizz = true
	end
end