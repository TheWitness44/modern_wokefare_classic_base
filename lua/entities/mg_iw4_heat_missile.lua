AddCSLuaFile()

-- AT4 HEAT shaped-charge warhead: smaller, focused blast radius; direct vehicle hits deal massive anti-armor damage
-- and kill occupants inside the vehicle via shaped-charge penetration.
ENT.Type = "anim"
ENT.Base = "mg_iw4_missile"
ENT.PrintName = "HEAT"
ENT.Spawnable = false
ENT.AutomaticFrameAdvance = false
ENT.IW4Explosive = {shake = "grenade"}

if CLIENT then return end

local function getBase()
    local stored = scripted_ents.GetStored("mg_iw4_missile")
    return stored and stored.t
end

local AIR_CLASSES = {npc_helicopter = true, npc_combinegunship = true, npc_combinedropship = true, npc_strider = true}
local VEHICLE_DAMAGE = 1500
local OCCUPANT_DAMAGE = 1000
local MAX_WALL_THICKNESS = 56 -- ~3.5 ft max penetrable cover (handles thick concrete & angled hits)
local WALL_STEP = 4
local SPALL_LETHAL_DIST = 72  -- ~4.5 ft behind exit: lethal
local SPALL_MAX_DIST = 112    -- ~7 ft behind exit: max spall reach
local SPALL_MIN_DOT = math.cos(math.rad(32)) -- focused spall cone (~64 deg total)

local function isVehicleRoot(ent)
    if not IsValid(ent) then return false end
    if AIR_CLASSES[ent:GetClass()] or ent.IW4AirTarget or ent.isWacAircraft then return true end
    if ent.IsGlideVehicle or ent.IsSimfphyscar or ent.IsScar or ent.LVS then return true end
    if ent:IsVehicle() and ent:GetClass() ~= "prop_vehicle_prisoner_pod" then return true end
    return false
end

local function findVehicleRoot(ent)
    local cur = ent
    for _ = 1, 6 do
        if not IsValid(cur) then return nil end
        if isVehicleRoot(cur) then return cur end
        cur = cur:GetParent()
    end
    return nil
end

local function damageOccupant(victim, attacker, inflictor, pos)
    if not IsValid(victim) then return end
    if victim:IsPlayer() and not victim:Alive() then return end
    local info = DamageInfo()
    info:SetAttacker(attacker)
    info:SetInflictor(inflictor)
    info:SetDamage(OCCUPANT_DAMAGE)
    info:SetDamageType(bit.bor(DMG_BLAST, DMG_DIRECT))
    info:SetDamagePosition(pos)
    victim:TakeDamageInfo(info)
end

local function penetrateVehicle(self, veh, pos)
    local owner = self.m_Owner
    local attacker = IsValid(owner) and owner or self
    local inflictor = self.GetKillInflictor and self:GetKillInflictor() or self

    -- Kill all occupants seated inside the vehicle (Glide, LVS, Simfphys, standard seats)
    local hitOccupants = {}
    local function killSeat(seat)
        if not IsValid(seat) or not seat.GetDriver then return end
        local drv = seat:GetDriver()
        if IsValid(drv) and not hitOccupants[drv] then
            hitOccupants[drv] = true
            damageOccupant(drv, attacker, inflictor, pos)
        end
    end

    killSeat(veh)
    if veh.seats and istable(veh.seats) then
        for _, seat in pairs(veh.seats) do killSeat(seat) end
    end
    if veh.pSeats and istable(veh.pSeats) then
        for _, seat in pairs(veh.pSeats) do killSeat(seat) end
    end
    if veh.GetPassengerSeats then
        local seats = veh:GetPassengerSeats()
        if istable(seats) then
            for _, seat in pairs(seats) do killSeat(seat) end
        end
    end
    for _, ply in player.Iterator() do
        if not hitOccupants[ply] and ply:Alive() then
            local pVeh = ply.GlideGetVehicle and ply:GlideGetVehicle()
            local seat = ply:GetVehicle()
            if pVeh == veh or seat == veh or (IsValid(seat) and findVehicleRoot(seat) == veh) then
                hitOccupants[ply] = true
                damageOccupant(ply, attacker, inflictor, pos)
            end
        end
    end

    -- Massive anti-armor damage to the vehicle itself
    local info = DamageInfo()
    info:SetAttacker(attacker)
    info:SetInflictor(inflictor)
    info:SetDamage(VEHICLE_DAMAGE)
    info:SetDamageType(veh:GetClass() == "npc_strider" and DMG_GENERIC or bit.bor(DMG_BLAST, DMG_AIRBOAT, DMG_DIRECT))
    info:SetDamagePosition(pos)
    if self.m_Vel then
        info:SetDamageForce(self.m_Vel:GetNormalized() * VEHICLE_DAMAGE * 40)
    end
    veh:TakeDamageInfo(info)
end

local function isPointSolid(pos, filter)
    local tr = util.TraceLine({
        start = pos,
        endpos = pos,
        filter = filter,
        mask = MASK_SOLID
    })
    return tr.StartSolid
end

local function findWallExit(hitPos, dir, filter)
    -- Step through solid geometry (world brushes, func_brush, static/physics props) along flight direction
    local sawSolid = false
    for dist = 2, MAX_WALL_THICKNESS, WALL_STEP do
        local probe = hitPos + dir * dist
        if isPointSolid(probe, filter) then
            sawSolid = true
        elseif sawSolid or dist >= WALL_STEP then
            local backTr = util.TraceLine({
                start = probe,
                endpos = hitPos + dir * 1,
                filter = filter,
                mask = MASK_SOLID
            })
            if backTr.Hit and not backTr.StartSolid then
                return backTr.HitPos + backTr.HitNormal * 4, backTr.HitNormal
            end
            return probe, dir
        end
    end
    return nil
end

local function penetrateWall(self, tr)
    if not self.m_Vel or self.m_Vel:LengthSqr() < 1 then return end
    local dir = self.m_Vel:GetNormalized()
    local owner = self.m_Owner
    local attacker = IsValid(owner) and owner or self
    local exitPos, exitNormal = findWallExit(tr.HitPos, dir, {self, owner})
    if not exitPos then return end

    -- Spall exit sparks and scorch mark on the back side of the wall
    local fx = EffectData()
    fx:SetOrigin(exitPos)
    fx:SetNormal(exitNormal or dir)
    fx:SetMagnitude(2)
    fx:SetScale(1.5)
    util.Effect("ManhackSparks", fx, true, true)
    util.Decal("Scorch", exitPos + dir * 4, exitPos - dir * 12)

    for _, ent in ipairs(ents.FindInSphere(exitPos, SPALL_MAX_DIST + 24)) do
        if IsValid(ent) and (ent:IsPlayer() or ent:IsNPC() or ent:IsNextBot()) and not (ent:IsPlayer() and not ent:Alive()) then
            local center = ent:WorldSpaceCenter()
            local nearest = ent:NearestPoint(exitPos)
            local dist = nearest:Distance(exitPos)
            if dist <= SPALL_MAX_DIST then
                local delta = center - exitPos
                local centerDist = delta:Length()
                local toEnt = centerDist > 0.1 and (delta / centerDist) or dir
                local nearDelta = nearest - exitPos
                local toNear = dist > 0.1 and (nearDelta / dist) or dir
                if dist <= 24 or dir:Dot(toEnt) >= SPALL_MIN_DOT or dir:Dot(toNear) >= SPALL_MIN_DOT then
                    local los = util.TraceLine({
                        start = exitPos,
                        endpos = center,
                        filter = {self, owner, ent},
                        mask = MASK_SOLID
                    })
                    if not los.Hit then
                        local dmg = 150
                        if dist > SPALL_LETHAL_DIST then
                            local frac = (dist - SPALL_LETHAL_DIST) / (SPALL_MAX_DIST - SPALL_LETHAL_DIST)
                            dmg = Lerp(frac, 150, 45)
                        end
                        local info = DamageInfo()
                        info:SetAttacker(attacker)
                        info:SetInflictor(self.GetKillInflictor and self:GetKillInflictor() or self)
                        info:SetDamage(dmg)
                        info:SetDamageType(bit.bor(DMG_BLAST, DMG_DIRECT))
                        info:SetDamagePosition(center)
                        info:SetDamageForce(dir * dmg * 80)
                        ent:TakeDamageInfo(info)
                    end
                end
            end
        end
    end
end

function ENT:Impact(tr)
    local hit = tr.Entity
    local owner = self.m_Owner
    local attacker = IsValid(owner) and owner or self

    -- Direct impact on a Riot Shield (or shield holder) punches straight through and kills the holder
    local shieldVictim
    if IsValid(hit) then
        if hit:GetClass() == "mg_iw4_riotshield" then
            shieldVictim = hit:GetOwner()
        elseif hit:IsPlayer() and IsValid(hit:GetActiveWeapon()) and hit:GetActiveWeapon():GetClass() == "mg_riotshield" then
            shieldVictim = hit
        end
    end
    if IsValid(shieldVictim) and (shieldVictim:IsPlayer() or shieldVictim:IsNPC() or shieldVictim:IsNextBot()) then
        local fx = EffectData()
        fx:SetOrigin(tr.HitPos)
        fx:SetNormal(tr.HitNormal)
        fx:SetMagnitude(2)
        fx:SetScale(1.5)
        util.Effect("ManhackSparks", fx, true, true)

        local info = DamageInfo()
        info:SetAttacker(attacker)
        info:SetInflictor(self.GetKillInflictor and self:GetKillInflictor() or self)
        info:SetDamage(OCCUPANT_DAMAGE)
        info:SetDamageType(bit.bor(DMG_BLAST, DMG_DIRECT))
        info:SetDamagePosition(tr.HitPos)
        if self.m_Vel then
            info:SetDamageForce(self.m_Vel:GetNormalized() * OCCUPANT_DAMAGE * 60)
        end
        shieldVictim:TakeDamageInfo(info)
        local base = getBase()
        if base and base.Impact then base.Impact(self, tr) end
        return
    end

    local veh = findVehicleRoot(hit)
    if not IsValid(veh) then
        for _, ent in ipairs(ents.FindInSphere(tr.HitPos, 48)) do
            veh = findVehicleRoot(ent)
            if IsValid(veh) then break end
        end
    end
    if IsValid(veh) then
        penetrateVehicle(self, veh, tr.HitPos)
    elseif tr.HitWorld or (IsValid(hit) and not hit:IsPlayer() and not hit:IsNPC() and not hit:IsNextBot()) then
        penetrateWall(self, tr)
    end
    local base = getBase()
    if base and base.Impact then base.Impact(self, tr) end
end
