AddCSLuaFile()

-- Heat-seeking missile for the AT4-HS: homes onto the closest land or air vehicle in its forward seeker cone,
-- or flies straight as a free-fire rocket against personnel and structures.
ENT.Type = "anim"
ENT.Base = "mwc_iw4_missile"
ENT.PrintName = "HS Missile"
ENT.Spawnable = false
ENT.AutomaticFrameAdvance = false
ENT.IW4Explosive = {shake = "grenade"}

if CLIENT then return end

local function getBase()
    local stored = scripted_ents.GetStored("mwc_iw4_missile")
    return stored and stored.t
end

local SEEK_RANGE = 6000
local SEEK_RANGE_SQR = SEEK_RANGE * SEEK_RANGE
local SEEK_MIN_DOT = math.cos(math.rad(35))
local AIR_CLASSES = {npc_helicopter = true, npc_combinegunship = true, npc_combinedropship = true}

local function isVehicleTarget(ent)
    if not IsValid(ent) or ent.hasExploded or ent.IsGlideSeat or IsValid(ent:GetParent()) then return false end
    if AIR_CLASSES[ent:GetClass()] or ent.IW4AirTarget or ent.isWacAircraft then return true end
    if ent.IsGlideVehicle or ent.IsSimfphyscar or ent.IsScar or ent.LVS then return true end
    if ent:IsVehicle() and ent:GetClass() ~= "prop_vehicle_prisoner_pod" then return true end
    return false
end

local function isFriendly(owner, ent)
    if not GAMEMODE.TeamBased or not IsValid(owner) or not owner:IsPlayer() then return false end
    local driver = ent.GetDriver and ent:GetDriver()
    return IsValid(driver) and driver:IsPlayer() and driver ~= owner and driver:Team() == owner:Team()
end

local function findClosestVehicle(self, origin, forward)
    local owner = self.m_Owner
    local riding = IsValid(owner) and owner:IsPlayer() and owner.GlideGetVehicle and owner:GlideGetVehicle()
    local ownerVeh = IsValid(owner) and owner:IsPlayer() and owner:GetVehicle()
    local best, bestDistSqr

    for _, ent in ents.Iterator() do
        if ent ~= ownerVeh and ent ~= riding and isVehicleTarget(ent) and not isFriendly(owner, ent) then
            local targetPos = ent:WorldSpaceCenter()
            local delta = targetPos - origin
            local distSqr = delta:LengthSqr()
            if distSqr > 1 and distSqr <= SEEK_RANGE_SQR and (bestDistSqr == nil or distSqr < bestDistSqr) then
                local dir = delta / math.sqrt(distSqr)
                if forward:Dot(dir) >= SEEK_MIN_DOT then
                    local tr = util.TraceLine({
                        start = origin,
                        endpos = targetPos,
                        filter = {self, owner, ent},
                        mask = MASK_SOLID
                    })
                    if not tr.Hit then
                        best, bestDistSqr = ent, distSqr
                    end
                end
            end
        end
    end

    return best
end

function ENT:Launch(owner, start, dir, lock)
    self.m_Owner = owner
    if lock == nil or not lock.Locked then
        local target = findClosestVehicle(self, start, dir)
        if IsValid(target) then
            lock = {
                Locked = true,
                Entity = target,
                Offset = target:OBBCenter(),
                Point = target:WorldSpaceCenter(),
                TopAttack = false
            }
        end
    end
    local base = getBase()
    if base and base.Launch then base.Launch(self, owner, start, dir, lock) end
end

function ENT:Step(now)
    if not IsValid(self.m_TargetEnt) and self.m_Pos and self.m_Vel and self.m_Vel:LengthSqr() > 1 then
        local target = findClosestVehicle(self, self.m_Pos, self.m_Vel:GetNormalized())
        if IsValid(target) then
            self.m_TargetEnt = target
            self.m_TargetOffset = target:OBBCenter()
            self.m_TargetPos = target:WorldSpaceCenter()
            self.m_Flags = bit.bor(self.m_Flags or 0, 6) -- FLAG_TARGET + FLAG_TARGET_ENTITY
            self.m_Flags = bit.band(self.m_Flags, bit.bnot(8)) -- clear FLAG_DUMB
        end
    end
    local base = getBase()
    if base and base.Step then base.Step(self, now) end
end
