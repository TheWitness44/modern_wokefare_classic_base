AddCSLuaFile("cl_init.lua")
AddCSLuaFile("shared.lua")

include("shared.lua")
require("mwc_debug_draw")

ENT.bCollided = false
ENT.Projectile = {
	Class = "mwc_bullet",
	Speed = 4000,
	Gravity = 1
}
ENT.Maxs = Vector(6, 6, 6)

local EARTH_GRAVITY_HU = 386.0886 -- 9.80665 m/s^2 in Hammer units (1 HU = 1 inch)
local DEFAULT_SV_GRAVITY = 600
local MAX_LIFETIME = 8

function ENT:Initialize()
	self:SetModel("models/weapons/ar2_grenade.mdl")
	self:SetMoveType(MOVETYPE_NONE)
	self:SetSolid(SOLID_NONE)
	self:SetNoDraw(false)
	self:DrawShadow(false)
	self:SetCollisionGroup(COLLISION_GROUP_IN_VEHICLE) --doesn't collide with anything, no traces
	self:AddEFlags(EFL_NO_DAMAGE_FORCES)
	self:AddEFlags(EFL_DONTWALKON)
	self:AddEFlags(EFL_DONTBLOCKLOS)
	self:AddEFlags(EFL_NO_PHYSCANNON_INTERACTION)

	local owner = self:GetOwner()
	local speed = (self.Projectile and self.Projectile.Speed) or 4000
	self.m_Pos = Vector(self:GetPos())
	self.m_NextPos = Vector()
	self.m_Vel = self:GetAngles():Forward() * speed
	self:SetBulletSpeed(speed)
	self.m_SpawnTime = CurTime()
	self.m_LastThink = self.m_SpawnTime
	self.LastPos = IsValid(owner) and owner:EyePos() or Vector(self.m_Pos)
	self.m_Filter = {owner, self}
	self.m_HullMins = Vector()
	self.m_HullMaxs = Vector()
	---@type table
	self.m_TraceOut = {}
	self.m_TraceData = {
		filter = self.m_Filter,
		mask = MASK_SHOT_PORTAL,
		collisiongroup = COLLISION_GROUP_PROJECTILE,
		output = self.m_TraceOut
	}
	self:NextThink(self.m_SpawnTime)
end

local cvProjectileNearMiss
local cvDebugProjectiles
local cvSvGravity
local SQRT3_X2 = math.sqrt(3) * 2

function ENT:Think()
	if self.bCollided then
		if IsValid(self) then
			self:Remove()
		end
		return
	end

	local now = CurTime()
	if now - self.m_SpawnTime >= MAX_LIFETIME then
		self:Kill()
		return
	end

	local dt = math.Clamp(now - self.m_LastThink, 0, 0.1)
	self.m_LastThink = now

	if dt > 0 then
		cvSvGravity = cvSvGravity or GetConVar("sv_gravity")
		cvProjectileNearMiss = cvProjectileNearMiss or GetConVar("mwc_sv_projectile_nearmiss")
		cvDebugProjectiles = cvDebugProjectiles or GetConVar("mwc_debug_projectiles")

		local svGrav = cvSvGravity and cvSvGravity:GetFloat() or DEFAULT_SV_GRAVITY
		local gravScale = (self.Projectile and self.Projectile.GravityScale) or 1
		local gravAccel = EARTH_GRAVITY_HU * (svGrav / DEFAULT_SV_GRAVITY) * gravScale

		local pos = self.m_Pos
		local vel = self.m_Vel
		local nextPos = self.m_NextPos
		local halfDtSq = 0.5 * dt * dt
		nextPos:SetUnpacked(
			pos.x + vel.x * dt,
			pos.y + vel.y * dt,
			pos.z + vel.z * dt - gravAccel * halfDtSq
		)
		vel.z = vel.z - gravAccel * dt

		local nm = cvProjectileNearMiss and math.Clamp(cvProjectileNearMiss:GetFloat(), 0, 6) or 6
		local debugProj = cvDebugProjectiles and cvDebugProjectiles:GetInt() > 0

		local trData = self.m_TraceData
		local tr = self.m_TraceOut
		self.m_Filter[1] = self:GetOwner()
		self.m_Filter[2] = self
		trData.start = self.LastPos
		trData.endpos = nextPos

		--Aim assist / near-miss hull trace
		if nm > 0 then
			local mins, maxs = self.m_HullMins, self.m_HullMaxs
			mins:SetUnpacked(-nm, -nm, -nm)
			maxs:SetUnpacked(nm, nm, nm)

			trData.mins = mins
			trData.maxs = maxs

			---@diagnostic disable-next-line: param-type-mismatch
			util.TraceHull(trData)
			local hitEnt = tr["Entity"]
			if tr.Hit and hitEnt ~= nil and IsValid(hitEnt) and (hitEnt:IsPlayer() or hitEnt:IsNPC()) then
				if debugProj then
					mwc_debug_draw.SendProjectileSegment(self:GetOwner(), self.LastPos, tr["HitPos"], 1, nm, vel:Length())
				end
				self:Impact(tr, nextPos, nm * SQRT3_X2)
				return
			end
		end

		---@diagnostic disable-next-line: param-type-mismatch
		util.TraceLine(trData)
		if tr.Hit then
			if tr.HitSky then
				if debugProj then
					mwc_debug_draw.SendProjectileSegment(self:GetOwner(), self.LastPos, tr["HitPos"], 0, nm, vel:Length())
				end
				self:Kill()
				return
			end

			if debugProj then
				mwc_debug_draw.SendProjectileSegment(self:GetOwner(), self.LastPos, tr["HitPos"], 1, nm, vel:Length())
			end
			self:Impact(tr, nextPos, 0)
			return
		end

		if debugProj then
			mwc_debug_draw.SendProjectileSegment(self:GetOwner(), self.LastPos, nextPos, 0, nm, vel:Length())
		end

		pos:Set(nextPos)
		self.LastPos:Set(nextPos)
		self:SetPos(nextPos)
		if vel:LengthSqr() > 1 then
			self:SetAngles(vel:Angle())
		end
	end

	self:NextThink(now)
	return true
end

function ENT:Impact(tr, endPos, hullSize)
	if IsValid(self.Weapon) then
		local owner = self:GetOwner()
		local dir = (endPos - self.LastPos):GetNormalized()
		if dir:LengthSqr() < 0.0001 then
			dir = self.m_Vel:GetNormalized()
		end
		hullSize = hullSize or 0
		self:FireBullets({
			Attacker = owner,
			Num = 1,
			Tracer = 0,
			Src = self.LastPos,
			Dir = dir,
			HullSize = hullSize,
			IgnoreEntity = self,
			Callback = function(attacker, bulletTr, dmgInfo)
				dmgInfo:SetInflictor(self.Weapon)
				dmgInfo:SetDamageType(DMG_DIRECT + self:GetDamageType())
				self.Weapon:BulletCallback(attacker, bulletTr, dmgInfo)
				if IsValid(owner) and owner:IsPlayer() then
					local startPos = bulletTr.StartPos or self.LastPos
					local hitPos = bulletTr.HitPos or startPos
					hook.Run("PostEntityFireBullets", owner, {
						Attacker = owner,
						Inflictor = self.Weapon,
						AmmoType = "",
						Damage = dmgInfo:GetDamage(),
						Force = 1,
						Distance = startPos:Distance(hitPos),
						HullSize = hullSize,
						Num = 1,
						Tracer = 0,
						TracerName = "Tracer",
						Src = startPos,
						Dir = dir,
						Spread = vector_origin,
						IgnoreEntity = self,
						Trace = bulletTr
					})
				end
				return mwc_bullet_fx.BulletCallback(self.Weapon, owner, bulletTr)
			end
		})
	end

	self:Kill()
end

function ENT:Kill()
	self.bCollided = true
	self:SetNoDraw(true)
	if IsValid(self) then
		self:Remove()
	end
end

function ENT:GetDamageType()
	return DMG_BULLET
end