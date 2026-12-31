AddCSLuaFile()

-- Ghosts' underbarrel 40mm grenade (the "gl" attachment's projectile block, CoDTools/ghosts_fx_tools
-- weapons/attachment_gl.json): launched at 2400 units/s with 10 upward, armed past 300 units (the weapon passes that
-- as Projectile.ArmTime at its speed; before it, a hit is a dud doing the record's 120 impact damage), then a 300-unit
-- blast falling from 110 at the centre to 25 at the edge. The flight is MW Base's 40mm; the trail and a dud are
-- Ghosts' own (the record's projTrailEffect, projDudEffect and projDudSound), and so is the explosion's sound (for its
-- projExplosionType grenade with no projExplosionEffect or projExplosionSound, the surface's grenade_explode alias).
-- The explosion's effect is MW2's own grenade_explode impact row (USER: Ghosts' HDR flash was too jarring in GMod).
-- All of it plays the way MW2 plays it, through the Classic CoD loadout add-on's MW2 FX runtime and the IW4 Player
-- Mechanics' alias player; without those there's no trail or explosion effect, MW Base's explosion sound and its bounce
-- for a dud. Every CoD launcher's grenade (the M79's and M203's, the M320's) is this one; those pick their own game's
-- sounds.
DEFINE_BASECLASS("mwc_40mm")
ENT.Base = "mwc_40mm"
ENT.Spawnable = false
ENT.Model = Model("models/weapons/mwc/m320_grenade.mdl")
ENT.ExplosionRadius = 300
ENT.ImpactDamage = 120
-- the base's own blast is kept for its effects only; Ghosts' falloff is applied below
ENT.Damage = 0
-- the blast's damage at its centre and at its edge
ENT.InnerDamage = 110
ENT.OuterDamage = 25
-- the explosion's alias, the surface's name appended (Ghosts' set, which the loadout add-on registers under iw6_), and
-- the dud's: projDudSound, inline in the attachment record (common_core_mp, after its projectile block at 48255359),
-- and projDudEffect (export_ghosts_mw2rt.py GL_DUD)
ENT.ExplosionAliasPrefix = "iw6_grenade_explode_"
ENT.DudSound = "iw6_grenade_bounce_flesh"
ENT.DudEffect = "vfx/gameplay/explosions/weap/gre/vfx_exp_gre_dud"

if CLIENT then
    -- projTrailEffect, bolted on while the shell flies like MW2's CG_Missile (iw4mp 0x48DEB0) does: it follows the
    -- shell and stops spawning at the first hit (a dud) or in water; what's out plays out
    local TRAIL = "vfx/gameplay/smoke_trails/vfx_st_grenade_launcher"
    local TRAIL_TAG = "tag_fx"

    function ENT:StartTrail()
        local fx = _G.CoD_MW2FX
        self.m_Trail = fx and fx.PlayOnEntity and fx.PlayOnEntity(TRAIL, self, TRAIL_TAG)
    end

    function ENT:StopTrail()
        if self.m_Trail then
            local fx = _G.CoD_MW2FX
            if fx and fx.Stop then fx.Stop(self.m_Trail) end
            self.m_Trail = nil
        end
    end

    return
end

-- projectileSpeedUp
local SPEED_UP = 10
local FORCE_SCALE = 300
-- the explosion's impact row (MW2's grenade_explode, impact table row 12), how far off the surface it goes off (as
-- mwc_iw4_missile), how far the hit point is probed for the surface, how high above an underwater blast the water's
-- surface is looked for
local EXPLODE_ROW = "grenade_explode"
local LIFT = 1
local PROBE = 8
local WATER_DEPTH = 60

-- what a launcher can set on its own grenades, by the same names in its Projectile
local LAUNCHER_STATS = {"ImpactDamage", "InnerDamage", "OuterDamage", "ExplosionRadius"}

function ENT:Initialize()
    BaseClass.Initialize(self)
    local shot = self.Projectile
    for _, stat in ipairs(LAUNCHER_STATS) do
        if shot[stat] then self[stat] = shot[stat] end
    end
    local phys = self:GetPhysicsObject()
    if IsValid(phys) then
        phys:SetVelocityInstantaneous(self:GetAngles():Forward() * shot.Speed + Vector(0, 0, shot.SpeedUp or SPEED_UP))
    end
end

-- IW6 radius damage: linear from the inner damage at the centre to the outer at the edge, for whatever the blast can
-- see
local function blast(grenade)
    local origin = grenade:GetPos()
    local radius = grenade.ExplosionRadius
    local attacker = IsValid(grenade:GetOwner()) and grenade:GetOwner() or grenade
    for _, target in ipairs(ents.FindInSphere(origin, radius)) do
        if target == grenade or not IsValid(target) then continue end
        local point = target:NearestPoint(origin)
        local tr = util.TraceLine({start = origin, endpos = target:WorldSpaceCenter(), filter = grenade,
            mask = MASK_SHOT})
        if tr.Hit and tr.Entity ~= target then
            local trNear = util.TraceLine({start = origin, endpos = point, filter = grenade, mask = MASK_SHOT})
            if trNear.Hit and trNear.Entity ~= target then continue end
        end
        local damage = Lerp(math.min(origin:Distance(point) / radius, 1), grenade.InnerDamage, grenade.OuterDamage)
        local info = DamageInfo()
        info:SetAttacker(attacker)
        info:SetInflictor(IsValid(grenade.Weapon) and grenade.Weapon or grenade)
        info:SetDamage(damage)
        info:SetDamageType(target:GetClass() == "npc_strider" and DMG_GENERIC or bit.bor(DMG_BLAST, DMG_AIRBOAT))
        info:SetDamagePosition(point)
        local push = point - origin
        push:Normalize()
        info:SetDamageForce(push * damage * FORCE_SCALE)
        target:TakeDamageInfo(info)
    end
end

function ENT:Explode(colData)
    self.m_CustomBlast = true
    blast(self)
    BaseClass.Explode(self, colData)
end

-- the IW surface name of what the shell hit, through the IW4 Player Mechanics' table (concrete for any solid without
-- it, as that table falls back)
local function impactSurface(tr, pos)
    local iw4 = _G.IW4
    local footsteps = iw4 and iw4.Footsteps
    if footsteps and footsteps.TraceSurface and footsteps.SURFACE_NAMES then
        return footsteps.SURFACE_NAMES[footsteps.TraceSurface(tr, pos)] or "default"
    end
    return tr.Hit and "concrete" or "default"
end

-- where the shell hit: the surface's point, its normal and its IW surface name; in water, the water's surface
local function impactPoint(grenade, colData)
    -- colData.HitNormal points from the shell into what it hit
    local into = colData.HitNormal
    local tr = util.TraceLine({start = colData.HitPos - into * PROBE, endpos = colData.HitPos + into * PROBE,
        filter = grenade, mask = MASK_SHOT})
    local pos, normal
    if tr.Hit and not tr.StartSolid then
        pos, normal = tr.HitPos + tr.HitNormal * LIFT, tr.HitNormal
    else
        pos, normal = colData.HitPos - into * LIFT, -into
    end
    local surface = impactSurface(tr, pos)
    if bit.band(util.PointContents(pos), CONTENTS_WATER) ~= 0 then
        local water = util.TraceLine({start = pos + Vector(0, 0, WATER_DEPTH), endpos = pos, mask = MASK_WATER})
        if water.Hit and not water.StartSolid then
            pos, normal, surface = water.HitPos, water.HitNormal, "water"
        end
    end
    return pos, normal, surface
end

-- an alias of the IW4 Player Mechanics' table, played where the shell was; false when the table hasn't got it
local function playAlias(name, pos, grenade)
    local iw4 = _G.IW4
    local aliases = iw4 and iw4.SOUND_ALIASES
    if not aliases or not aliases[name] or not iw4.PlayAliasAt then return false end
    iw4.PlayAliasAt(name, pos, grenade)
    return true
end

-- the explosion event as MW2's client game plays it (the impact lookup, iw4mp 0x4B5ED0): the row's effect for the
-- surface hit, its forward along that surface's normal, and the surface's alias (the default one's for a surface
-- without its own)
function ENT:ExplosionEvent(colData)
    local pos, normal, surface = impactPoint(self, colData)
    local fx = _G.CoD_MW2FX
    if fx and fx.PlayImpact and (fx.HasImpact == nil or fx.HasImpact(EXPLODE_ROW, surface)) then
        fx.PlayImpact(EXPLODE_ROW, surface, pos, normal)
    end
    local prefix = self.ExplosionAliasPrefix
    if not playAlias(prefix .. surface, pos, self) and not playAlias(prefix .. "default", pos, self) then
        sound.Play("MWC.ExplosionGrenade", self:GetPos())
    end
end

-- a dud, a hit short of the arming distance: G_MissileImpact (iw4mp 0x5321B0) turns it into a dud event with the
-- surface's normal and frees the shell, and the client plays projDudEffect (the round stuck in the surface for 10 s)
-- and projDudSound there. The hit's impact damage still lands (mg_40mm). Without the effect the shell bounces off
function ENT:Dud(colData)
    local fx = _G.CoD_MW2FX
    if not fx or not fx.Play or (fx.Has and not fx.Has(self.DudEffect)) then
        BaseClass.Dud(self, colData)
        return
    end
    local pos, normal = impactPoint(self, colData)
    fx.Play(self.DudEffect, pos, normal)
    playAlias(self.DudSound, pos, self)
    self:SetNoDraw(true)
    timer.Simple(0, function()
        if IsValid(self) then self:Remove() end
    end)
end
