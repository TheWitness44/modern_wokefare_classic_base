AddCSLuaFile("cl_init.lua")
AddCSLuaFile("shared.lua")

include("shared.lua")

ENT.bCollided = false
ENT.Projectile = {
	Class = "mwc_bullet",
	Speed = 4000,
	Gravity = 1
}
ENT.Maxs = Vector(6, 6, 6)

function ENT:Initialize()
	self:SetModel("models/weapons/ar2_grenade.mdl")
	self:PhysicsInitBox(Vector(-1, -1, -1), Vector(1, 1, 1))
	self:GetPhysicsObject():Wake()
	self:GetPhysicsObject():SetMaterial("default_silent")
	self:GetPhysicsObject():AddGameFlag(FVPHYSICS_NO_PLAYER_PICKUP)
	self:GetPhysicsObject():AddGameFlag(FVPHYSICS_NO_IMPACT_DMG)
	self:GetPhysicsObject():AddGameFlag(FVPHYSICS_HEAVY_OBJECT)
	self:GetPhysicsObject():EnableMotion(true)
	self:GetPhysicsObject():EnableDrag(false)
	self:GetPhysicsObject():SetMass(1000)
	self:SetSolid(SOLID_VPHYSICS)
	self:SetCollisionGroup(COLLISION_GROUP_IN_VEHICLE) --doesn't collide with anything, no traces
	self:AddEFlags(EFL_NO_DAMAGE_FORCES)
	self:AddEFlags(EFL_DONTWALKON)
	self:AddEFlags(EFL_DONTBLOCKLOS)
	self:AddEFlags(EFL_NO_PHYSCANNON_INTERACTION)
	
	self:GetPhysicsObject():SetVelocityInstantaneous(self:GetAngles():Forward() * self.Projectile.Speed)
	self.LastPos = self:GetOwner():EyePos()
end

function ENT:Think()
	if (self.bCollided && IsValid(self)) then
		self:Remove()
	end
end

local cvProjectileNearMiss
local cvDebugProjectiles

function ENT:PhysicsUpdate(phys)
	phys:AddVelocity(Vector(0, 0, self.Projectile.Gravity))
	
	if (!self.bCollided) then
		cvProjectileNearMiss = cvProjectileNearMiss or GetConVar("mgbase_sv_projectile_nearmiss")
		cvDebugProjectiles = cvDebugProjectiles or GetConVar("mgbase_debug_projectiles")

		local nm = cvProjectileNearMiss and math.Clamp(cvProjectileNearMiss:GetFloat(), 0, 6) or 6
		local debugProj = cvDebugProjectiles and cvDebugProjectiles:GetInt() > 0

		local trData = {
			start = self.LastPos,
			endpos = phys:GetPos(),
			filter = {self:GetOwner(), self},
			mask = MASK_SHOT_PORTAL,
			collisiongroup = COLLISION_GROUP_PROJECTILE
		}

		--Aim assist / near-miss hull trace
		if (nm > 0) then
			local maxs = Vector(nm, nm, nm)
			if (debugProj) then
				debugoverlay.Box(phys:GetPos(), -maxs, maxs, 0, Color(0, 200, 50, 10))
			end

			trData.mins = -maxs
			trData.maxs = maxs

			local tr = util.TraceHull(trData)
			if (tr.Hit && (tr.Entity:IsPlayer() || tr.Entity:IsNPC())) then
				self:Impact(tr, phys, maxs:Length() * 2)
				return
			end
		end

		--Normal hitscan
		if (debugProj) then
			debugoverlay.Line(self.LastPos, phys:GetPos(), 1, Color(255, 0, 0, 1))
		end

		local tr = util.TraceLine(trData)
		if (tr.Hit) then
			self:Impact(tr, phys, 0)
			return
		end
	end

	self.LastPos = phys:GetPos()
end

function ENT:Impact(tr, phys, hullSize) 
	if (IsValid(self.Weapon)) then
		local owner = self:GetOwner()
		local dir = (phys:GetPos() - self.LastPos):GetNormalized()
		hullSize = hullSize or 0
		self:FireBullets({
			Attacker = owner,
			Num = 1,
			Tracer = 0,
			Src = self.LastPos,
			Dir = dir,
			HullSize = hullSize,
			IgnoreEntity = self,
			Callback = function(attacker, tr, dmgInfo)
				dmgInfo:SetInflictor(self.Weapon)
				dmgInfo:SetDamageType(DMG_DIRECT + self:GetDamageType())
				self.Weapon:BulletCallback(attacker, tr, dmgInfo)
				if (IsValid(owner) && owner:IsPlayer()) then
					hook.Run("PostEntityFireBullets", owner, {
						Attacker = owner,
						Inflictor = self.Weapon,
						AmmoType = "",
						Damage = dmgInfo:GetDamage(),
						Force = 1,
						Distance = tr.StartPos:Distance(tr.HitPos),
						HullSize = hullSize,
						Num = 1,
						Tracer = 0,
						TracerName = "Tracer",
						Src = tr.StartPos,
						Dir = dir,
						Spread = vector_origin,
						IgnoreEntity = self,
						Trace = tr
					})
				end
				return mwc_bullet_fx.BulletCallback(self.Weapon, owner, tr)
			end
		})
	end
	
	self:Kill()
end

function ENT:Kill()
	self.bCollided = true
	self:SetNoDraw(true)
	self:GetPhysicsObject():EnableMotion(false)
end

function ENT:GetDamageType()
	return DMG_BULLET
end