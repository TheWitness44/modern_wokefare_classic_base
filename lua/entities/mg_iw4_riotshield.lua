AddCSLuaFile()

-- MW2's riot shield as shots meet it. maps/mp/gametypes/_class.gsc trackRiotShield attaches weapon_riot_shield_mp
-- (AttachShieldModel) on the holder's tag_weapon_left while it's in hand and moves it to tag_shield_back once they
-- switch away; a bullet or a knife that reaches it hits the shield (hit location riotshield) and the holder takes
-- nothing. This is that shield's box (SWEP.IW4RiotShield, fitted to the world model): rays hit it, hulls (movement,
-- physics) pass through it, and the holder's own rays (they start inside the holder) pass it too. It rides the world
-- model's place on the right hand, or the back (mwc_iw4/riotshield.lua places it). It draws nothing itself.

ENT.Type = "anim"
ENT.Base = "base_anim"
ENT.PrintName = "MW2 Riot Shield"
ENT.Spawnable = false
ENT.PhysgunDisabled = true
ENT.DoNotDuplicate = true

-- how far outside the holder's box a ray may start and still be theirs
local OWNER_MARGIN = 16
-- a ray hitting it sounds the shield's ricochet
local RICOCHET = "mwc_iw4s.riotshield_ricochet"

function ENT:SetupDataTables()
    self:NetworkVar("Vector", 0, "Extents")
end

function ENT:Initialize()
    self:DrawShadow(false)
    self:SetNoDraw(true)
    local ext = self:GetExtents()
    self:SetCollisionBounds(-ext, ext)
    if SERVER then
        self:SetSolid(SOLID_OBB)
        self:SetMoveType(MOVETYPE_NONE)
        self:AddSolidFlags(bit.bor(FSOLID_CUSTOMRAYTEST, FSOLID_CUSTOMBOXTEST))
        self:AddEFlags(EFL_DONTBLOCKLOS)
        self:AddFlags(FL_NOTARGET)
        self:SetCollisionGroup(COLLISION_GROUP_WEAPON)
    end
end

local function ownersRay(owner, start)
    if not IsValid(owner) then return false end
    local mins, maxs = owner:WorldSpaceAABB()
    local m = Vector(OWNER_MARGIN, OWNER_MARGIN, OWNER_MARGIN)
    return start:WithinAABox(mins - m, maxs + m)
end

function ENT:TestCollision(start, delta, isbox, extents, mask)
    if isbox then return end
    -- Let NPC visibility / LOS traces (MASK_BLOCKLOS, MASK_OPAQUE, MASK_SHOT_HULL) pass through so NPCs still
    -- see and fire at the shield bearer, while intercepting actual weapon/projectile/melee rays (MASK_SHOT).
    if mask and bit.band(mask, CONTENTS_HITBOX) == 0 then return end
    if ownersRay(self:GetOwner(), start) then return end
    local ext = self:GetExtents()
    local pos, normal, fraction = util.IntersectRayWithOBB(start, delta, self:GetPos(), self:GetAngles(), -ext, ext)
    if not pos then return end
    return {HitPos = pos, Normal = normal, Fraction = fraction}
end

if CLIENT then
    function ENT:Draw()
    end
    return
end

-- a bullet or a blade on the shield: MW2's ricochet off it, and nothing reaches the holder
function ENT:OnTakeDamage(dmg)
    local pos = dmg:GetDamagePosition()
    if dmg:IsBulletDamage() or dmg:IsDamageType(DMG_CLUB) or dmg:IsDamageType(DMG_SLASH) then
        local data = EffectData()
        data:SetOrigin(pos)
        data:SetNormal(self:GetAngles():Forward())
        data:SetMagnitude(1)
        data:SetScale(1)
        util.Effect("MetalSpark", data)
        EmitSound(dmg:IsBulletDamage() and RICOCHET or "mwc_iw4s.melee_riotshield_impact_plr", pos, self:EntIndex(), CHAN_STATIC)
    end
end

function ENT:UpdateTransmitState()
    return TRANSMIT_PVS
end
