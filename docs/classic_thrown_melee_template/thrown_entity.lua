AddCSLuaFile()

-- Copy to lua/entities/mwc_thrown_<name>.lua and set WEAPON_CLASS to match your SWEP folder name.
ENT.Type = "anim"
ENT.Base = "base_anim"
ENT.PrintName = "Thrown Melee Template"
ENT.Spawnable = false

local WEAPON_CLASS = "mg_thrown_melee_template"
local MODEL = Model("models/weapons/mwc/w_thrown_melee_template.mdl")
local DAMAGE = 150
local GRAVITY = 800
local SPIN_RATE = 720
local PICKUP_RADIUS = 56
local LIFETIME = 60

function ENT:Initialize()
    self:SetModel(MODEL)
    self:SetMoveType(MOVETYPE_NONE)
    self:SetSolid(SOLID_NONE)
    if SERVER then
        self.m_SpawnTime = CurTime()
    end
end

if CLIENT then return end

function ENT:Launch(vel, dir)
    self.m_Vel = Vector(vel)
    self.m_Spin = 0
    self.m_Stuck = false
    self:SetAngles(dir:Angle())
end

local function tryPickup(self)
    local owner = self:GetOwner()
    if not IsValid(owner) or not owner:IsPlayer() or not owner:Alive() then return false end
    if owner:GetPos():DistToSqr(self:GetPos()) > PICKUP_RADIUS * PICKUP_RADIUS then return false end
    local wep = owner:GetWeapon(WEAPON_CLASS)
    if IsValid(wep) and wep.Rearm then
        wep:Rearm()
        self:Remove()
        return true
    end
    return false
end

function ENT:Think()
    local now = CurTime()
    if now - (self.m_SpawnTime or now) >= LIFETIME then
        self:Remove()
        return
    end

    if self.m_Stuck then
        tryPickup(self)
        self:NextThink(now + 0.05)
        return true
    end

    local dt = engine.TickInterval()
    local pos = self:GetPos()
    self.m_Vel.z = self.m_Vel.z - GRAVITY * dt
    local nextPos = pos + self.m_Vel * dt

    local tr = util.TraceLine({
        start = pos,
        endpos = nextPos,
        filter = {self, self:GetOwner()},
        mask = MASK_SHOT
    })

    if tr.Hit then
        self:SetPos(tr.HitPos)
        self.m_Stuck = true
        local ent = tr.Entity
        if IsValid(ent) and not ent:IsWorld() then
            local dmg = DamageInfo()
            dmg:SetAttacker(IsValid(self:GetOwner()) and self:GetOwner() or self)
            dmg:SetInflictor(self)
            dmg:SetDamage(DAMAGE)
            dmg:SetDamageType(DMG_SLASH)
            dmg:SetDamagePosition(tr.HitPos)
            dmg:SetDamageForce(self.m_Vel:GetNormalized() * DAMAGE * 100)
            ent:TakeDamageInfo(dmg)
            self:EmitSound("mwc_thrown_template.hit")
        else
            self:EmitSound("mwc_thrown_template.env")
        end
    else
        self:SetPos(nextPos)
        self.m_Spin = (self.m_Spin + SPIN_RATE * dt) % 360
        local ang = self.m_Vel:Angle()
        ang:RotateAroundAxis(ang:Right(), self.m_Spin)
        self:SetAngles(ang)
    end

    self:NextThink(now)
    return true
end
