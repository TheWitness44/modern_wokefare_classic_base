AddCSLuaFile("cl_init.lua")
AddCSLuaFile("shared.lua")

include("shared.lua")
require("mwc_infmap")
require("mwc_nextbot_hits")

ENT.bCollided = false
ENT.Model = Model("models/Items/AR2_Grenade.mdl")
ENT.ExplosionRadius = 256
ENT.Damage = 150
ENT.ImpactDamage = 100
ENT.Sounds = {
    Default = Sound("MWC_Physics.Frag.Concrete"),
    [MAT_DIRT] = Sound("MWC_Physics.Frag.Dirt"),
    [MAT_GLASS] = Sound("MW_Physics.Frag.Glass"),
    [MAT_TILE] = Sound("MW_Physics.Frag.Glass"),
    [MAT_GRASS] = Sound("MWC_Physics.Frag.Grass"),
    [MAT_FOLIAGE] = Sound("MWC_Physics.Frag.Grass"),
    [MAT_SLOSH] = Sound("MWC_Physics.Frag.Mud"),
    [MAT_FLESH] = Sound("MWC_Physics.Frag.Mud"),
    [MAT_BLOODYFLESH] = Sound("MWC_Physics.Frag.Mud"),
    [MAT_ALIENFLESH] = Sound("MWC_Physics.Frag.Mud"),
    [MAT_EGGSHELL] = Sound("MWC_Physics.Frag.Mud"),
    [MAT_METAL] = Sound("MWC_Physics.Frag.Metal"),
    [MAT_COMPUTER] = Sound("MWC_Physics.Frag.Metal"),
    [MAT_GRATE] = Sound("MWC_Physics.Frag.MetalGrate"),
    [MAT_SAND] = Sound("MWC_Physics.Frag.Grass"),
    [MAT_SNOW] = Sound("MWC_Physics.Frag.Grass"),
    [MAT_VENT] = Sound("MWC_Physics.Frag.Metal"),
    [MAT_WOOD] = Sound("MWC_Physics.Frag.Wood")
}
--game.AddDecal("mw40mmpunt", {"decals/bigshot2model", "decals/bigshot4model", "decals/bigshot5model"})

--ENT.m_bTrailSpawned = false

function ENT:Initialize()
	self:SetModel(self.Model)
	self:PhysicsInit(SOLID_VPHYSICS)
	self:GetPhysicsObject():Wake()
	self:GetPhysicsObject():AddGameFlag(FVPHYSICS_NO_PLAYER_PICKUP)
	self:GetPhysicsObject():AddGameFlag(FVPHYSICS_NO_IMPACT_DMG)
	self:GetPhysicsObject():AddGameFlag(FVPHYSICS_HEAVY_OBJECT)
	self:GetPhysicsObject():EnableMotion(true)
	self:GetPhysicsObject():EnableDrag(false)
	self:GetPhysicsObject():SetMass(1000)
	self:SetSolid(SOLID_VPHYSICS)
	self:AddEFlags(EFL_NO_DAMAGE_FORCES)
	self:AddEFlags(EFL_DONTWALKON)
	self:AddEFlags(EFL_DONTBLOCKLOS)
	self:AddEFlags(EFL_NO_PHYSCANNON_INTERACTION)
	self:GetPhysicsObject():SetVelocityInstantaneous(self:GetAngles():Forward() * self.Projectile.Speed + Vector(0, 0, self.Projectile.Speed * 0.1))
	self:GetPhysicsObject():SetBuoyancyRatio(0)
	mwc_nextbot_hits.Watch(self)

	--[[hook.Add("OnEntityWaterLevelChanged", self, function(self, entity, old, new)
		if (new > 0 && !self.m_bTrailSpawned) then
			util.SpriteTrail(self, 0, Color(255, 255, 255, 255), false, 1, 0, 0.5, 0.5, "effects/beam001_white")
			self.m_bTrailSpawned = true
		end
	end)crashes the game]]
end

function ENT:Explode(colData)
    local attacker = IsValid(self:GetOwner()) and self:GetOwner() or self
    local dmgInfo = DamageInfo()
    dmgInfo:SetAttacker(attacker)
    dmgInfo:SetDamage(self.Damage)
    dmgInfo:SetDamageType(DMG_BLAST + DMG_AIRBOAT)
    dmgInfo:SetInflictor(IsValid(self.Weapon) and self.Weapon or self)
    util.BlastDamageInfo(dmgInfo, self:GetPos(), self.ExplosionRadius)

    if (!self.m_CustomBlast) then
        local origin = self:GetPos()
        local radius = math.max(self.ExplosionRadius or 1, 1)
        for _, target in ipairs(ents.FindInSphere(origin, radius)) do
            if (IsValid(target) && target:GetClass() == "npc_strider") then
                local point = target:NearestPoint(origin)
                local dist = origin:Distance(point)
                if (dist < radius) then
                    local si = DamageInfo()
                    si:SetAttacker(attacker)
                    si:SetInflictor(IsValid(self.Weapon) and self.Weapon or self)
                    si:SetDamage(Lerp(dist / radius, self.Damage, 0))
                    si:SetDamageType(DMG_GENERIC)
                    si:SetDamagePosition(point)
                    target:TakeDamageInfo(si)
                end
            end
        end
    end

	local tr = util.TraceLine( {
		start = self:GetPos(),
		endpos = colData.HitPos,
		filter = self
	} )

	tr.Entity = colData.HitEntity or game.GetWorld()

	if (IsValid(self.Weapon)) then
		local wepOwner = self.Weapon:GetOwner()
		self.Weapon:BulletCallback(IsValid(wepOwner) and wepOwner or self:GetOwner(), tr, dmgInfo)
	end

	self:ExplosionEvent(colData)

	timer.Simple(0, function() self:Remove() end)
end

--fork: the explosion's sound and effect, overridden by grenades with their game's own (MW Base's MW19 explosion
--particles are gone)
function ENT:ExplosionEvent(colData)
	sound.Play("MWC.ExplosionGrenade", self:GetPos())
end

function ENT:PhysicsCollide(colData, collider)
	--fork: the contact point in world coordinates on InfMap maps, like GetPos() and the traces it's used with
	colData.HitPos = mwc_infmap.WorldPosition(self, colData.HitPos)

	if (!self.bCollided) then
		self:SetCollided(true)

		if (CurTime() - self:GetCreationTime() > (self.Projectile.ArmTime || 0.2)) then
			self:Explode(colData)
		else
			self:Dud(colData)
		end

		dmgInfo = DamageInfo()
		dmgInfo:SetAttacker(IsValid(self:GetOwner()) and self:GetOwner() or self)
		dmgInfo:SetDamage(self.ImpactDamage)
		dmgInfo:SetDamageType(DMG_CLUB + DMG_DIRECT)
		dmgInfo:SetInflictor(IsValid(self.Weapon) and self.Weapon or self)
		dmgInfo:SetDamageForce(self:GetAngles():Forward() * (dmgInfo:GetDamage() * 100))
		dmgInfo:SetDamagePosition(colData.HitPos)
		colData.HitEntity:TakeDamageInfo(dmgInfo)

		timer.Simple(2, function()
			if (IsValid(self)) then
				self:Remove()
			end
		end)
	end

	self.bCollided = true
end

--fork: a hit short of the arming time bounces off, overridden by grenades with their game's own dud
function ENT:Dud(colData)
	timer.Simple(0, function() self:SetCollisionGroup(COLLISION_GROUP_DEBRIS) end)
	self:EmitSound(self.Sounds[util.GetSurfaceData(colData.TheirSurfaceProps).material] || self.Sounds.Default)
	self:GetPhysicsObject():SetVelocityInstantaneous(self:GetVelocity() * -0.1 + Vector(math.Rand(-30, 30), math.Rand(-30, 30), math.Rand(160, 250)))
	self:GetPhysicsObject():SetAngleVelocityInstantaneous(VectorRand() * 1300)

	self:FireBullets({
		Attacker = self,
		Damage = 0,
		Src = self:GetPos(),
		Dir = (colData.HitPos - self:GetPos()):GetNormalized(),
		HullSize = 10,
		Dist = 8,
		IgnoreEntity = self,
		Force = 0,
		Callback = function(attacker, tr, dmgInfo)
			return {
				effects = tr.Entity == colData.HitEntity,
				damage = false
			}
		end
	})
end

function ENT:GetDamageType()
	return DMG_BLAST + DMG_DIRECT
end