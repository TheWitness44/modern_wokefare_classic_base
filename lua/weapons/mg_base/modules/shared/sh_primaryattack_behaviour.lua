AddCSLuaFile()
require("mwc_recoil")
require("mwc_infmap")
require("mw_utils")
require("mwc_penetration")

function SWEP:CanRechamber()
    if !self:GetAnimation("Rechamber") then
        return false
    end
    
    if self:HasFlag("Rechambered") then
        return false
    end

    if self:GetOwner():GetInfoNum("mgbase_manualrechamber", 0) > 0 && self:GetOwner():KeyDown(IN_ATTACK) then
        return false
    end

    return true
end

function SWEP:IsEmpty()
    return (self:GetMaxClip1() < 0 && self:Ammo1() <= 0) || (self:GetMaxClip1() > 0 && self:Clip1() <= 0)
end

function SWEP:GetRecoilMultiplier()
    return self:HasFlag("BipodDeployed") && 0.1 || 1
end

function SWEP:ShakeCamera()
    local tbl = self.Recoil

    if self:HasFlag("UsingUnderbarrel") then
        tbl = self.Secondary.Recoil
    end

    --fork: Ghosts' kick (mwc_recoil) is the whole of an IW gun's recoil. None of those games shakes the camera, pushes
    --it back or widens the FOV on a shot, and that shake left the reticles and crosshairs, which sit on the point of aim,
    --shivering against the world after every shot. MW Base's shake stays for guns without the kick.
    if tbl.ViewKick ~= nil then
        self.Camera.Shake = 0
        return
    end

    self.Camera.Shake = tbl.Shake || 0
end

--fork: Ghosts' recoil (mwc_recoil), on the shooter's client: shot is the shot's number since the trigger went down, or
--"underbarrel" for the launcher's (CallOnClient passes strings)
function SWEP:KickRecoil(shot)
    if (shot == "underbarrel") then
        mwc_recoil.Kick(self, self.Secondary.Recoil, 1)
    else
        mwc_recoil.Kick(self, self.Recoil, tonumber(shot) || 1)
    end
end

function SWEP:MetersToHU(meters)
    return (meters * 100) / 2.54
end

-- Extended max hit range (in Hammer units) per weapon class; snipers hit infinitely across the map
-- (clamping to their minimum/max-range damage past dropoff).
local CLASS_MIN_RANGE_METERS = {
    ["Marksman Rifles"] = 450,
    ["Battle Rifles"] = 450,
    ["Light Machine Guns"] = 400,
    ["Assault Rifles"] = 350,
    ["Submachine Guns"] = 200,
    ["Machine Pistols"] = 150,
    ["Pistols"] = 150,
    ["Handguns"] = 150,
    ["Shotguns"] = 90
}

function SWEP:GetBulletMaxRange(tbl)
    tbl = tbl or self.Bullet
    local scale = GetConVar("mgbase_sv_range") and GetConVar("mgbase_sv_range"):GetFloat() or 1
    if scale <= 0 then return 0 end

    local sub = self.SubCategory
    if sub == "Sniper Rifles" or self.HoldType == "BoltAction" then
        return _G.InfMap and 1e7 or 56756
    end

    local baseMeters = (tbl and tbl.Range) or 200
    local minMeters = sub and CLASS_MIN_RANGE_METERS[sub]
    if not minMeters then
        local ht = self.HoldType
        if ht == "Shotgun" then
            minMeters = 90
        elseif ht == "Pistol" or ht == "Revolver" then
            minMeters = 150
        elseif ht == "RifleWithVerticalGrip" or ht == "TinyGun" then
            minMeters = 200
        elseif ht == "BigGun" or ht == "Bipod" or ht == "Saw" then
            minMeters = 400
        else
            minMeters = 350
        end
    end

    return self:MetersToHU(math.max(baseMeters, minMeters)) * scale
end

SWEP.FireSurfaces = {
    MAT_ANTLION, MAT_BLOODYFLESH, MAT_EGGSHELL, MAT_FLESH, MAT_ALIENFLESH, MAT_PLASTIC, MAT_FOLIAGE, MAT_SLOSH, MAT_GRASS, MAT_WOOD, MAT_DIRT
}

function SWEP:MakeLight(pos, color, brightness, dieTime)
    if (SERVER && game.SinglePlayer()) then
        --fork: in the client's frame on InfMap maps (mwc_infmap)
        pos = mwc_infmap.ClientPosition(pos, self:GetOwner())
        if (!pos) then return end
        local args = "Vector("..pos.x..", "..pos.y..", "..pos.z.."), Color("..color.r..", "..color.g..", "..color.b.."), "..brightness..", "..dieTime
        self:GetOwner():SendLua("local e = Entity("..self:EntIndex()..") if (IsValid(e)) then e:MakeLight("..args..") end")
    end

    if (CLIENT) then
        local dlight = DynamicLight(-1)
        if (dlight) then
            dlight.pos = pos
            dlight.r = color.r
            dlight.g = color.g
            dlight.b = color.b
            dlight.brightness = brightness
            dlight.Decay = 1000
            dlight.Size = 256
            dlight.DieTime = dieTime
        end
    end
end

local function drawHitDebug(self, tr, damage, dist, effectiveRange, dropoffStart)
    RunConsoleCommand("clear_debug_overlays")

    timer.Simple(0, function()
        local original = weapons.Get(self:GetClass())
        local ang = tr.HitNormal:Angle()
        debugoverlay.EntityTextAtPosition(tr.HitPos, 0, "°", 5, Color(0, 255, 0, 255))

        --check if we have any atts that change range
        if (self.Bullet.EffectiveRange != original.Bullet.EffectiveRange
            || self.Bullet.DropOffStartRange != original.Bullet.DropOffStartRange
            || self.Bullet.Damage[1] != original.Bullet.Damage[1]
            || self.Bullet.Damage[2] != original.Bullet.Damage[2]) then
            debugoverlay.ScreenText(0.55, 0.51, "You have attachments that modify range values!", 5, Color(255, 100, 50, 255))
        end

        debugoverlay.ScreenText(0.55, 0.52, math.Round(dist - dropoffStart).." / "..math.Round(effectiveRange).." units ("..self.Bullet.EffectiveRange.."m)", 5, Color(0, 200, 50, 255))
        debugoverlay.ScreenText(0.55, 0.53, math.floor(damage).." damage (raw)", 5, Color(255, 200, 0, 255))
    end)
end

--fork: Infinite Warfare's damage profile, stepped (iw7 0x140746A10): the damage of the first range the distance is
--under, else the last step's. Bullet.DamageSteps = {{Range = units, Damage = n}, ..., {Damage = n}}; attachments scale
--the ranges with Bullet.DamageStepRangeScale.
function SWEP:GetSteppedDamage(tbl, dist)
    local steps = tbl.DamageSteps
    local scale = tbl.DamageStepRangeScale || 1
    for i = 1, #steps - 1 do
        if (dist < steps[i].Range * scale) then return steps[i].Damage end
    end
    return steps[#steps].Damage
end

function SWEP:BulletCallbackInternal(tbl, attacker, tr, dmgInfo)
    tbl = tbl || self.Bullet
    local dist = tr.MWCGhostsDistance or tr.HitPos:Distance(self:GetOwner():GetShootPos())
    local effectiveRange = self:MetersToHU(tbl.EffectiveRange)
    local dropoffStart = tbl.DropOffStartRange && self:MetersToHU(tbl.DropOffStartRange) || 0

    local damage
    if (tbl.DamageSteps && !self.Explosive) then
        damage = math.max(self:GetSteppedDamage(tbl, dist) / tbl.NumBullets, 1)
    elseif !self.Explosive then --regular hitscan damage
        local frac = effectiveRange > 0 and math.Clamp((dist - dropoffStart) / effectiveRange, 0, 1) or (dist > dropoffStart and 1 or 0)
        damage = Lerp(frac, tbl.Damage[1], tbl.Damage[2])
        damage = math.max(damage / tbl.NumBullets, 1)
    else --launcher damage
        damage = tbl.Damage[1] / self.Explosive.ImpactBlastRatio
    end

    if (SERVER && GetConVar("mgbase_debug_range"):GetInt() > 0) then
        drawHitDebug(self, tr, damage, dist, effectiveRange, dropoffStart)
    end

    if (tr.Entity:IsPlayer()) then
        damage = damage * GetConVar("mgbase_sv_pvpdamage"):GetFloat()
    elseif (tr.Entity:IsNPC() || tr.Entity:IsNextBot()) then
        damage = damage * GetConVar("mgbase_sv_pvedamage"):GetFloat()
    end

    local hsDmg = (tbl.HeadshotMultiplier || 1) * 2
    local leDmg = (tbl.LimbMultiplier || 1) * 0.75

    local bGenericButHead = tr.Entity:EyePos() != tr.Entity:GetPos() && tr.HitGroup == HITGROUP_GENERIC && tr.HitPos.z > tr.Entity:EyePos().z
    --fork: Ghosts' per-zone damage (GhostsLocationDamage) replaces the stock multipliers, with Source's own hit group
    --scaling cancelled out
    local ghostGroups = tbl.GhostsLocationDamage
    if ghostGroups then
        local group = bGenericButHead && HITGROUP_HEAD || tr.HitGroup
        local multiplier = ghostGroups[group] || ghostGroups[HITGROUP_GENERIC] || 1
        --fork: a forearm or hand, calf or foot takes the table's own lower-limb value where it has one
        local lower = mwc_hitreg.LowerLimb(tr)
        if lower and ghostGroups[lower] then multiplier = ghostGroups[lower] end
        damage = damage * multiplier / mwc_hitreg.SourceHitgroupScale(tr.HitGroup)
        if group == HITGROUP_HEAD then dmgInfo:SetDamageCustom(1) end
    elseif bGenericButHead then
        damage = damage * hsDmg
    elseif tr.HitGroup == HITGROUP_HEAD then
        dmgInfo:SetDamageCustom(1)
        damage = (damage * 0.5) * hsDmg
    elseif tr.HitGroup == HITGROUP_LEFTARM || tr.HitGroup == HITGROUP_RIGHTARM then
        damage = damage * 4
    elseif tr.HitGroup == HITGROUP_LEFTLEG || tr.HitGroup == HITGROUP_RIGHTLEG then
        damage = (damage * 4) * leDmg
    else
        damage = damage * (tbl.TorsoMultiplier || 1)
    end

    dmgInfo:SetDamage(damage * (tr.MWCGhostsEnergy or 1))

    if (self.Projectile == nil || tr.MWCGhosts) then
        dmgInfo:SetDamageType(DMG_BULLET)
    end

    dmgInfo:SetDamageForce(tr.Normal * (tbl.Damage[2] * tbl.PhysicsMultiplier * 200) / tbl.NumBullets)

    local bInWater = bit.band(util.PointContents(tr.HitPos), CONTENTS_WATER) == CONTENTS_WATER

    if (!bInWater) then
        for _, att in pairs(self:GetAllAttachmentsInUse()) do
            if (att.OnImpact != nil) then
                att:OnImpact(self, dmgInfo, tr)
            end
        end
    end

    --fork: Ghosts hit registration (mwc_hitreg) penetrates against the rewound hitboxes itself; the stock FireBullets
    --recursion would add Source's rewind on top
    if (tr.MWCGhosts) then return end

    --fork: Infinite Warfare's ricochet rounds bounce instead of penetrating (SWEP:IWRicochet)
    if (tbl.IWRicochet) then
        self:IWRicochet(tbl, tr)
        return
    end

    local bCanRicochet = !tr.bFromRicochet && !bWater && (tr.Entity:IsWorld() || tr.Entity:Health() <= 0) && !tr.Entity:IsNPC() && !tr.Entity:IsPlayer() && !tr.Entity:IsNextBot()
    math.randomseed(self:Clip1() + self:Ammo1())

    if (tbl.Ricochet && bCanRicochet && math.random(1, math.Clamp(self:GetMaxClip1() / 10, 2, 4)) == 1) then
        local finalDir = tr.HitNormal + VectorRand()

        if (IsFirstTimePredicted()) then
            for _, e in pairs(ents.FindInSphere(tr.HitPos, 1024)) do
                if (e == self:GetOwner()) then
                    continue
                end
                
                if (!e:IsNPC() && !e:IsPlayer() && !e:IsNextBot()) then
                    continue
                end

                if (e:Health() <= 0) then
                    continue
                end

                local dir = (e:WorldSpaceCenter() - tr.HitPos):GetNormalized()
                local dot = tr.HitNormal:Dot(dir)

                if (dot < 0.5) then
                    continue
                end

                if (!e:IsLineOfSightClear(tr.HitPos)) then
                    continue
                end

                local bCanTarget = (e:IsNPC() || e:IsNextBot()) 
                    || (e:IsPlayer() && (GetConVar("sbox_playershurtplayers"):GetInt() > 0  || e:Team() != self:GetOwner():Team()))

                if (bCanTarget) then
                    finalDir = dir + (VectorRand() * 0.01)
                    break
                end
            end
        end

        if (SERVER) then
            sound.Play("^viper/shared/blt_ricco_0"..math.random(1, 6)..".wav", tr.HitPos, 85, math.random(95, 105), 1)
        end --i was forced, suppresshostevents does nothing like always

        --fire forward
        self:GetOwner():FireBullets({
            Attacker = self:GetOwner(),
            Inflictor = self,
            Src = tr.HitPos,
            Dir = finalDir,
            Num = 1,
            Tracer = 0,
            Callback = function(attacker, tr, dmgInfo)
                tr.bFromRicochet = true
                
                if (IsFirstTimePredicted()) then
                    local ed = EffectData()
                    ed:SetScale(5000) --speed
                    ed:SetStart(tr.StartPos)
                    ed:SetOrigin(tr.HitPos)
                    ed:SetNormal(finalDir)
                    ed:SetEntity(self)
                    util.Effect("Tracer", ed)

                    ed = EffectData()
                    ed:SetOrigin(tr.StartPos)
                    ed:SetMagnitude(1)
                    ed:SetScale(1)
                    ed:SetNormal(tr.HitNormal)
                    ed:SetRadius(2)
                    util.Effect("Sparks", ed)

                    --[[if (CLIENT) then
                        local dlight = DynamicLight(self:EntIndex())
                        if (dlight) then
                            dlight.pos = tr.StartPos
                            dlight.r = 255
                            dlight.g = 75
                            dlight.b = 0
                            dlight.brightness = 5
                            dlight.Decay = 500
                            dlight.Size = 8
                            dlight.DieTime = CurTime()
                        end
                    end]]
                end

                self:BulletCallback(attacker, tr, dmgInfo)
                return mwc_bullet_fx.BulletCallback(self, self:GetOwner(), tr)
            end
        })

        return --stop penetration
    end

    --fork: MW2 / Ghosts / IW7 penetration (mwc_penetration): through walls and bodies alike, up to five, the round
    --losing energy to each (USER 2026-10-20); replaces MW Base's, which only every other round of a magazine did
    mwc_penetration.Continue(self, tbl, tr)
end

--fork: Infinite Warfare's ricochet rounds (penetrateType RICOCHET): in IW7's bullet loop (iw7 0x140AE6473, the weapon
--check 0x140751A70) a round that hits the world or a prop rather than a character reflects off the surface,
--d - 2(d.n)n, and goes on from just off it with what's left of its range, until it has bounced (int)penetrateMultiplier
--times: Bullet.IWRicochet = {Max = n}. Energy rounds ricochet unless IW7's disable_energy_bullet_ricochet is set. Its
--damage takes the whole path's length. mwc_hitreg's rounds bounce the same way in its own trace (mwc_hitreg.Fire).
local RICOCHET_LIFT = 0.5

function SWEP:IWRicochet(tbl, tr)
    local count = tr.MWCRicochets || 0
    local ent = tr.Entity
    if (count >= tbl.IWRicochet.Max || !tr.Hit || tr.HitSky || tr.HitNoDraw || tr.StartSolid) then return end
    if (IsValid(ent) && (ent:IsPlayer() || ent:IsNPC() || ent:IsNextBot())) then return end

    local travelled = (tr.MWCRicochetStart || 0) + tr.HitPos:Distance(tr.StartPos)
    local remaining = self:MetersToHU(tbl.Range) * GetConVar("mgbase_sv_range"):GetFloat() - travelled
    if (remaining <= RICOCHET_LIFT) then return end

    local normal = tr.HitNormal
    local dir = tr.Normal - normal * (2 * tr.Normal:Dot(normal))
    local src = tr.HitPos + normal * RICOCHET_LIFT
    local owner = self:GetOwner()
    if (SERVER) then mwc_bullet_fx.PlayAt("MWC_IW7.EnergyImpact.ricochet", tr.HitPos) end

    owner:FireBullets({
        Attacker = owner,
        Inflictor = self,
        Src = src,
        Dir = dir,
        Spread = vector_origin,
        Num = 1,
        Tracer = 0,
        Damage = tbl.Damage[1],
        Distance = remaining,
        IgnoreEntity = IsValid(ent) && !ent:IsWorld() && ent || nil,
        Callback = function(attacker, leg, dmgInfo)
            leg.MWCRicochets = count + 1
            leg.MWCRicochetStart = travelled
            leg.MWCGhostsDistance = travelled + leg.HitPos:Distance(src)
            self:BulletCallback(attacker, leg, dmgInfo)
            if (IsFirstTimePredicted() || game.SinglePlayer() || SERVER) then
                mwc_iw7vfx.TracerSegment(self, src, leg.HitPos, mwc_bullet_fx.ExcludedShooter(owner))
            end
            if (SERVER) then mwc_bullet_fx.Whizby(owner, src, leg.HitPos, self) end
            return mwc_bullet_fx.BulletCallback(self, owner, leg)
        end
    })
end

function SWEP:BulletCallback(attacker, tr, dmgInfo)
    local tbl = self:HasFlag("UsingUnderbarrel") && self.Secondary.Bullet || self.Bullet
    self:BulletCallbackInternal(tbl, attacker, tr, dmgInfo)
    if !self.Explosive && mwc_hitreg.PrepareDamage(tbl, tr, dmgInfo) && !tr.MWCGhosts then
        --fork: FireBullets and projectile callbacks can't replace DispatchTraceAttack, so a strider's hit is
        --delivered once here and the engine bullet cancelled
        mwc_hitreg.DeliverStrider(tr.Entity, dmgInfo)
        dmgInfo:SetDamage(0)
    end
end

function SWEP:Bullets(hitpos, shotIndex)
    if (mwc_hitreg.Fire(self, hitpos, shotIndex)) then return end
    local tbl = self:HasFlag("UsingUnderbarrel") && self.Secondary.Bullet || self.Bullet


    local breath = self:GetBreathingSwayAngle()
    local punch = self:GetFireViewPunchAngles()
    local cone = self:GetEffectiveCone()
    local spread = Vector(cone, cone) * 0.1
    --fork: at ADS the bullets follow the sight through the viewmodel's recoil (mwc_scopes sight kick)
    local dir = (self:GetFireEyeAngles() + punch + breath + mwc_scopes.SightKick(self)):Forward()

    if (hitpos != nil && isvector(hitpos)) then
        dir = (hitpos - self:GetOwner():EyePos()):GetNormalized()
        spread = Vector()
    end
    
    local bCanAssist = self:GetAimDelta() > 0.5 && self:GetOwner():GetInfoNum("mgbase_aimassist", 1) > 0 && GetConVar("mgbase_sv_aimassist"):GetInt() > 0
    bCanAssist = tbl.NumBullets > 1 || bCanAssist
    
    self:GetOwner():FireBullets({
        Attacker = self:GetOwner(),
        Inflictor = self,
        Src = self:GetOwner():EyePos(),
        Dir = dir,
        Spread = spread,
        Num = tbl.NumBullets,
        Damage = tbl.Damage[1], --for some fucking bullet mod or something idk
        HullSize = bCanAssist && 1 || 0,
        --Force = (tbl.Damage[1] * tbl.PhysicsMultiplier) * 0.01,
        Distance = self:GetBulletMaxRange(tbl),
        Tracer = tbl.Tracer && 1 || 0,
        Callback = function(attacker, tr, dmgInfo)
            self:BulletCallback(attacker, tr, dmgInfo, bFromServer)

            if (IsFirstTimePredicted() || game.SinglePlayer()) then
                self:FireTracer(tr.HitPos)
            end

            return mwc_bullet_fx.BulletCallback(self, self:GetOwner(), tr)
        end
    })
end

local function tracerAttachmentPosition(ent, name, children)
    if (!IsValid(ent)) then return end
    local attEnt, attId = ent, nil
    if (children && ent.FindAttachment) then
        attEnt, attId = ent:FindAttachment(name)
    else
        attId = ent:LookupAttachment(name)
    end
    if (!IsValid(attEnt) || !isnumber(attId) || attId <= 0) then return end
    --fork: a muzzle on a bone a BuildBonePositions callback moves (the akimbo EMC's left gun) is read from the bone
    local bone, offset = mw_utils.MovedAttachmentBone(attEnt, name)
    local pos = bone && mw_utils.MovedAttachmentPoint(attEnt, bone, offset)
    if (pos) then return pos end
    local att = attEnt:GetAttachment(attId)
    if (att && isvector(att.Pos)) then return att.Pos end
end

function SWEP:GetTracerOrigin()
    local cfg = self.GhostsMuzzleFX || {}
    local owner = self:GetOwner()
    --fork: an akimbo weapon's left gun shot (mg_emc) starts at the viewmodel's "muzzle_le", or the left world gun's
    --muzzle
    local left = self.m_AkimboLeftShot || self.m_AkimboLeftTracer
    --fork: confirmed tracers can arrive before the viewmodel and its attachments exist, or after a holster; some ported
    --models name their muzzle "1" (GhostsMuzzleFX.ViewAttachment)
    if (CLIENT && self:IsCarriedByLocalPlayer() && IsValid(owner)
        && owner:GetActiveWeapon() == self && !owner:ShouldDrawLocalPlayer()) then
        local name = left && "muzzle_le" || cfg.ViewAttachment || "muzzle"
        local pos = tracerAttachmentPosition(self:GetViewModel(), name, true)
        if (pos) then return pos end
    end
    local worldGun = left && self.GetLeftWorldModel && self:GetLeftWorldModel() || self
    local pos = tracerAttachmentPosition(worldGun, cfg.WorldAttachment || "muzzle", false)
    if (pos) then return pos end
    return IsValid(owner) && owner:GetShootPos() || self:GetPos()
end
 
function SWEP:GetConeDecreaseEveryShotMultiplier()
    local recoilGlobalMul = 1

    if self.Cone.DecreaseEveryShot then
        recoilGlobalMul = 1 - (self:GetSprayRounds() * self.Cone.DecreaseEveryShot)
        recoilGlobalMul = math.max(recoilGlobalMul, self.Cone.MinDecreaseEveryShot || 0)
    end

    return recoilGlobalMul
end

function SWEP:GetConeMax()
    local max = (self:HasFlag("UsingUnderbarrel") && self.Secondary.Cone != nil) && self.Secondary.Cone.Max || self.Cone.Max
    local cone = (max * self:GetConeDecreaseEveryShotMultiplier()) / GetConVar("mgbase_sv_accuracy"):GetFloat() 

    if self:HasFlag("BipodDeployed") then
        cone = cone * 0.25
    end

    return cone
end

function SWEP:GetConeMin()
    local min = (self:HasFlag("UsingUnderbarrel") && self.Secondary.Cone != nil) && self.Secondary.Cone.Hip || self.Cone.Hip
    local tacMultiplier = Lerp(self:GetTacStanceDelta(), self.Cone.Ads, self.Cone.TacStance || 1)

    --fork: Cone.AdsTightenPoint finishes the hip to ADS accuracy blend early in the raise (0.85: full ADS accuracy just
    --before an optic's lens opens at 0.9) instead of across all of it
    local aimDelta = self:GetAimDelta()

    if (self.Cone.AdsTightenPoint) then
        aimDelta = math.min(aimDelta / self.Cone.AdsTightenPoint, 1)
    end

    local cone = (Lerp(aimDelta, min, tacMultiplier) * self:GetConeDecreaseEveryShotMultiplier()) / GetConVar("mgbase_sv_accuracy"):GetFloat()

    if self:HasFlag("BipodDeployed") then
        cone = cone * 0.25
    end
    
    return cone
end


-- Converge non-FireBullets paths (mg_bullet projectiles and mwc_hitreg) onto IW4 Player Mechanics' third-person
-- crosshair ray; EntityFireBullets already gets this adjustment from IW4_ThirdPersonAim.
function SWEP:ApplyThirdPersonAim(src, baseAngles)
    local owner = self:GetOwner()
    local iw4 = _G.IW4
    local tp = iw4 and iw4.ThirdPerson
    local iw4Weps = iw4 and iw4.Weapons
    if not tp or not iw4Weps or not tp.Active(owner, self) then return baseAngles end

    local eye = owner:EyePos()
    local eyeAng = owner:EyeAngles()
    local ads = iw4Weps.AimFraction(self)
    local cameraPos, forward = tp.Camera(owner, eye, eyeAng, ads, tp.Side(owner), iw4Weps.HasScopeOverlay(self))
    local pitch, yaw = tp.GunAngles(owner, src, eyeAng, cameraPos, forward)
    if pitch == 0 and yaw == 0 then return baseAngles end

    local adjusted = Angle(baseAngles)
    adjusted.p = adjusted.p + pitch
    adjusted.y = adjusted.y + yaw
    return adjusted
end

function SWEP:Projectiles(shotIndex)
    if mwc_hitreg.Fire(self, nil, shotIndex) then return end
    if CLIENT then
        return
    end

    local bUnderbarrel = self:HasFlag("UsingUnderbarrel")
    local tbl = bUnderbarrel and self.Secondary.Projectile or self.Projectile
    local bulletTbl = bUnderbarrel and self.Secondary.Bullet or self.Bullet
    local numPellets = (tbl.Class == "mg_bullet" and bulletTbl and bulletTbl.NumBullets)
        and math.max(1, bulletTbl.NumBullets) or 1

    --fork: projectiles follow the breathing sway like the hitscan path (:362) -- without this
    --the scope sway was purely cosmetic on projectile weapons (the visible drift of the aim
    --point never reached the bullet)
    local breath = self:GetBreathingSwayAngle()
    local punch = self:GetFireViewPunchAngles()
    local baseAngles = self:GetFireEyeAngles() + punch + breath + mwc_scopes.SightKick(self)
    local owner = self:GetOwner()
    local src = LerpVector(self:GetAimDelta(), owner:EyePos() + baseAngles:Up() * -3 + baseAngles:Right() * 3, owner:EyePos())
    baseAngles = self:ApplyThirdPersonAim(src, baseAngles)
    local cone = self:GetEffectiveCone()

    for _ = 1, numPellets do
        local angles = Angle(baseAngles)
        local spreadRight, spreadUp
        if numPellets > 1 then
            local theta = math.Rand(0, math.pi * 2)
            local radius = math.sqrt(math.Rand(0, 1)) * cone * 5
            spreadRight = math.cos(theta) * radius
            spreadUp = math.sin(theta) * radius
        else
            spreadRight = math.Rand(-cone, cone) * 5
            spreadUp = math.Rand(-cone, cone) * 5
        end

        angles:RotateAroundAxis(angles:Right(), spreadRight)
        angles:RotateAroundAxis(angles:Up(), spreadUp)

        local proj = ents.Create(tbl.Class)
        proj.Weapon = self
        proj.Projectile = table.Copy(tbl)

        proj:SetPos(src)
        proj:SetAngles(angles)
        proj:SetOwner(owner)
        proj:Spawn()

        if tbl.Velocity ~= nil then
            proj:SetVelocity(angles:Forward() * tbl.Velocity)
        end
    end
end

local function doTracer(wep, hitpos)
    if (!IsValid(wep) || !wep.Bullet || !wep.GetTracerOrigin) then
        return
    end

    --fork: rounds that show no tracer (Bullet.Tracer false: the EMC's suppressor, whose IW7 TracerDef "silenced" has
    --every colour stop at intensity 0)
    if (wep.Bullet.Tracer == false) then
        return
    end

    --fork: an Infinite Warfare TracerDef (SWEP.IW7Tracer, mwc_iw7vfx)
    if (wep.IW7Tracer) then
        mwc_iw7vfx.Tracer(wep.IW7Tracer, wep:GetTracerOrigin(), hitpos, wep)
        return
    end

    --fork: an MW2 / Ghosts TracerDef (SWEP.IWTracer, mwc_iw_tracers; mw_loader gives every gun one)
    if (wep.IWTracer) then
        mwc_iw_tracers.Tracer(wep.IWTracer, wep:GetTracerOrigin(), hitpos, wep)
    end
end

function SWEP:FireTracer(pos, confirmed, excludeOwner) 
    if (self.Projectile != nil && !confirmed) then 
        return 
    end

    if (CLIENT) then
        doTracer(self, pos)
        return
    end

    --fork: one message per client, with the hit in that client's frame on InfMap maps (mwc_infmap). Confirmed
    --tracers go to everyone unless the shooter drew its own; singleplayer's only client is the shooter.
    local owner = self:GetOwner()
    local everyone = confirmed && !excludeOwner
    for _, ply in player.Iterator() do
        local clientPos = (everyone || game.SinglePlayer() || ply != owner) && mwc_infmap.ClientPosition(pos, ply)
        if (clientPos) then
            net.Start("mgbase_fire_tracer", false)
                net.WriteEntity(self)
                net.WriteVector(clientPos)
                --fork: an akimbo weapon's left gun shot (mg_emc), so the client starts the tracer at that muzzle
                net.WriteBool(self.m_AkimboLeftShot == true)
            net.Send(ply)
        end
    end
end

net.Receive("mgbase_fire_tracer", function()
    local wep = net.ReadEntity()
    local hitpos = net.ReadVector()
    local left = net.ReadBool()
    if (!IsValid(wep)) then return end
    wep.m_AkimboLeftTracer = left
    doTracer(wep, hitpos)
    wep.m_AkimboLeftTracer = nil
end)
