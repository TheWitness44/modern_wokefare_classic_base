AddCSLuaFile()

-- MW2's rockets (rpg_mp, at4_mp, stinger_mp, javelin_mp), flown as iw4mp flies them (x86 build, CoDTools/RE; the
-- launcher's SWEP.IW4Missile holds the weapon file's numbers, mwc_iw4/launcher.lua fires it):
--   launch   Weapon_RocketLauncher_Fire 0x550290 / G_FireRocket 0x535ED0: from the eye along the aim through the shot's
--            spread (drawn from the launcher's muzzle at first: the client part), velocity = dir * projectileSpeed with
--            each component truncated to whole units. A player's rocket
--            holds still for clamp(85 - 35 * speed / 600, 20, 50) ms before it flies on its own path, and it lives
--            projectileLifetime (60 s at most), then goes off where it is (G_ExplodeMissile, its think).
--   flight   G_RunMissile 0x534F40, one 50 ms server frame at a time: the new position (0x534D00) is traced from the old
--            one (a point trace that passes the owner); a straight rocket moves base + velocity * t.
--   wobble   an unguided rocket (guidedMissileType None: the RPG-7) destabilizes (0x533CF0) once it has flown
--            destabilizeDistance: every destabilizationRateTime it picks a turn rate of up to
--            destabilizationCurvatureMax degrees a second per axis (the first anywhere in [-max, max]; after that in
--            [0, max], pitch turning against the old yaw rate's sign and yaw with the old pitch rate's, which winds the
--            corkscrew) and turns at it, flying on at projectileSpeed. The AT4 and the Stinger are Sidewinders and never
--            wobble, locked or not.
--   homing   only with a lock. Sidewinder (0x5349A0, 0x533F70, 0x534150): across, the turn that meets the target on a
--            circle tangent to the flight, 2 v^2 / R (up to maxSteeringAccel; none while the target sits inside the
--            tightest turn, projectileSpeed^2 / maxSteeringAccel; full turn toward it once it's behind and that circle
--            is 60 wider), and up or down to the climb that arrives with the closing speed; the steering adds to the
--            velocity. Javelin (0x5347D0): pops out on a gravity arc at +0.3 up and 2.5 to the right, ignites after
--            projIgnitionDelay, climbs toward a point above the target (missileJav dvars: 10000 up and 700 back toward
--            the shooter in direct mode, 15000 up in top attack) until it's over the ceiling (0 / 3000 above the target)
--            and the target is within the climb angle of straight down (85 / 50 degrees) or 400 away across, then dives;
--            it turns at missileJavTurnRate (60 / 100 a second, on IW's angle measure) by quaternion slerp and
--            speeds up 300 a second climbing (to 1000) or 4500 diving (to 2500) while it's turning less than 30.
--            Either stops steering once it's within 200 (the Javelin 300) and flying away from the target.
--   impact   G_MissileImpact 0x5321B0: the thing hit takes the weapon's damage plus explosionInnerDamage (a dud just the
--            damage), then the blast (G_RadiusDamage, without the thing hit) from 1 unit off the surface; a rocket
--            that hits the sky is gone. projectileActivateDist (the arming distance) makes a dud short of it.
--   sounds   CG_Missile 0x48DEB0: projectileSound loops from the start, projIgnitionSound plays once it's lit, and a
--            weapon with missileConeSoundEnabled (the Javelin) is heard coming inside a cone ahead of it (0x4B7C40);
--            projExplosionSound plays where it goes off. MW2's aliases where the pack's alias player has them
--            (mwc_iw4_sound: their falloff curves, delays and secondary layers), else the IW4 Player Mechanics' or the
--            sound scripts.

require("mwc_iw4_sound")

ENT.Type = "anim"
ENT.Base = "base_anim"
ENT.PrintName = "MW2 Rocket"
ENT.Spawnable = false
ENT.AutomaticFrameAdvance = false
-- MW2's explosion earthquake and dirt (the IW4 Player Mechanics' "grenade" profile, as every missile's)
ENT.IW4Explosive = {shake = "grenade"}

function ENT:SetupDataTables()
    self:NetworkVar("String", 0, "WeaponClass")
    -- when the trail, the ignition effect and its sound start (the Javelin's after its ignition delay)
    self:NetworkVar("Float", 0, "IgnitionTime")
end

-- the launcher's SWEP.IW4Missile
function ENT:Def()
    local stored = weapons.GetStored(self:GetWeaponClass())
    return stored and stored.IW4Missile
end

if CLIENT then
    -- The rocket leaves the launcher on screen. MW2 fires it from the eye (G_FireRocket), and so does the server here,
    -- so the shooter would see it come out of the camera: the client draws it from the launcher's muzzle instead,
    -- easing onto its real path over its first LAUNCH_BLEND units (USER 2026-10-18; a visual choice, not MW2's: the
    -- flight, its hits and its sounds keep the eye's path). The trail rides the drawn rocket (the MW2 effects runtime
    -- reads ENT:MW2FXOffset).
    local LAUNCH_BLEND = 512
    -- the room the render bounds keep for the drawn rocket's offset
    local LAUNCH_ROOM = Vector(48, 48, 48)
    -- the c_ and w_ models' attachment on tag_flash
    local MUZZLE = "muzzle"
    -- how long (s) the client keeps looking for the shooter before it gives up on the offset
    local LAUNCH_WAIT = 0.25

    -- the launcher's muzzle as the shooter sees it: the viewmodel's, moved out of the viewmodel's FOV to the world
    -- point that shows at the same spot on screen (as the MW2 effects runtime places the view flash), else the world
    -- model's
    local function launcherMuzzle(owner)
        local weapon = owner:GetActiveWeapon()
        if not IsValid(weapon) then return nil end
        if owner ~= LocalPlayer() or owner:ShouldDrawLocalPlayer() then
            local id = weapon:LookupAttachment(MUZZLE)
            local attachment = id and id > 0 and weapon:GetAttachment(id)
            return attachment and attachment.Pos or nil
        end
        -- the Javelin's CLU hides the gun: its missile leaves from the eye, as in MW2
        if weapon.HidesViewModel and weapon:HidesViewModel() then return nil end
        local vm = weapon.GetViewModel and weapon:GetViewModel()
        if not IsValid(vm) then return nil end
        local id = vm:LookupAttachment(MUZZLE)
        local attachment = id and id > 0 and vm:GetAttachment(id)
        if not attachment then return nil end
        local setup = render.GetViewSetup()
        if not setup.angles or not setup.origin then return nil end
        local k = math.tan(math.rad(setup.fov * 0.5)) / math.tan(math.rad((setup.fovviewmodel or setup.fov) * 0.5))
        local forward = setup.angles:Forward()
        local rel = attachment.Pos - setup.origin
        local along = forward * rel:Dot(forward)
        return setup.origin + along + (rel - along) * k
    end

    -- the drawn rocket's offset from its networked (MW2) position, or nil: from the launcher's muzzle at the shot, gone
    -- after LAUNCH_BLEND units of flight (smoothstep)
    function ENT:LaunchOffset()
        if not self.m_LaunchSettled then
            local owner = self:GetOwner()
            if IsValid(owner) and owner:IsPlayer() then
                self.m_LaunchSettled = true
                local muzzle = launcherMuzzle(owner)
                if muzzle then
                    local from = self:GetPos()
                    self.m_LaunchFrom, self.m_LaunchGap = from, muzzle - from
                end
            else
                self.m_LaunchSeen = self.m_LaunchSeen or CurTime()
                self.m_LaunchSettled = CurTime() - self.m_LaunchSeen > LAUNCH_WAIT
            end
        end
        local from = self.m_LaunchFrom
        if not from then return nil end
        local f = self:GetPos():Distance(from) / LAUNCH_BLEND
        if f >= 1 then return nil end
        return self.m_LaunchGap * (1 - f * f * (3 - 2 * f))
    end

    ENT.MW2FXOffset = ENT.LaunchOffset

    -- CG_Missile 0x48DEB0: the projectileSound loops from the start; the trail, the beacon, the ignition effect and its
    -- sound start once the rocket has ignited (at once but for the Javelin)
    function ENT:Initialize()
        self.m_Lit = false
        self:LaunchOffset()
    end

    local function playLoop(self, alias)
        if mwc_iw4_sound.Has(alias) then
            self.m_SoundLoop = mwc_iw4_sound.Loop(self, alias)
            return
        end
        local iw4 = IW4
        if iw4 and iw4.SOUND_ALIASES and iw4.SOUND_ALIASES[alias] and iw4.PlayAliasLoopOn then
            self.m_Loop = iw4.PlayAliasLoopOn(self, alias)
            return
        end
        local snd = sound.GetProperties(alias) and alias or ("mwc_iw4s." .. alias)
        self.m_LoopSound = CreateSound(self, snd)
        self.m_LoopSound:Play()
    end

    local function playOnce(self, alias)
        if mwc_iw4_sound.Has(alias) then
            mwc_iw4_sound.PlayOn(self, alias)
            return
        end
        local iw4 = IW4
        if iw4 and iw4.SOUND_ALIASES and iw4.SOUND_ALIASES[alias] and iw4.PlayAliasOn then
            iw4.PlayAliasOn(self, alias)
            return
        end
        local snd = sound.GetProperties(alias) and alias or ("mwc_iw4s." .. alias)
        self:EmitSound(snd)
    end

    -- sub_4B7BF0: x's share of the way from one bound to the other, 0 before it and 1 past it
    local function ramp(x, from, to)
        if from > x then return 0 end
        if to < x then return 1 end
        if to == from then return 0 end
        return (x - from) / (to - from)
    end

    -- the loudness under which a cone layer isn't kept up
    local CONE_SILENT = 0.001

    -- The cone sound (0x4B7C40): heard by a listener inside the cone along the missile's flight, from OriginOffset
    -- along it (its origin, where the sound plays from) out to Height, RadiusAtTop wide there and RadiusAtBase at
    -- Height (and on past it, that wide). Full loudness out to CoreSize of the way to its edge, then down to
    -- VolumeAtEdge; its pitch from Pitch.Top at the origin to Pitch.Bottom at Height, and Alias crossfading into
    -- AliasAtBase over the same way (MW2 plays the two as separate loops when they can't share a voice: the
    -- Javelin's are on two channels).
    local function coneSound(self, cone)
        if cone.Height == 0 or not mwc_iw4_sound.Has(cone.Alias) then return end
        local listener = mwc_iw4_sound.Listener()
        local forward = self:GetAngles():Forward()
        local origin = self:GetPos() + forward * cone.OriginOffset
        local along = (listener - origin):Dot(forward)
        local height = along / cone.Height
        if height < 0 then return end
        height = math.min(height, 1)
        local radius = (cone.RadiusAtBase - cone.RadiusAtTop) * height + cone.RadiusAtTop
        local across = listener:Distance(origin + forward * along) / radius
        if across > 1 then return end

        local volume = cone.VolumeAtCore + (cone.VolumeAtEdge - cone.VolumeAtCore) * ramp(across, cone.CoreSize, 1)
        local pitch = 1
        local shift = cone.Pitch
        if shift then
            pitch = shift.Top + (shift.Bottom - shift.Top) * ramp(height, shift.TopSize, 1 - shift.BottomSize)
        end
        local base = 0
        local fade = cone.Crossfade
        if fade and mwc_iw4_sound.Has(cone.AliasAtBase) then
            base = ramp(height, fade.TopSize, 1 - fade.BottomSize)
        end

        if (1 - base) * volume > CONE_SILENT then
            local top = self.m_ConeTop or mwc_iw4_sound.Loop(self, cone.Alias)
            self.m_ConeTop = top
            if top then top:Keep(origin, (1 - base) * volume, pitch) end
        end
        if base * volume > CONE_SILENT then
            local atBase = self.m_ConeBase or mwc_iw4_sound.Loop(self, cone.AliasAtBase)
            self.m_ConeBase = atBase
            if atBase then atBase:Keep(origin, base * volume, pitch) end
        end
    end

    local function fx(name, self)
        local mw2fx = CoD_MW2FX
        return name and mw2fx and mw2fx.PlayOnEntity and mw2fx.PlayOnEntity(name, self, "tag_fx")
    end

    function ENT:Think()
        local def = self:Def()
        if not def then return end
        if not self.m_RoomMade and self:GetModel() then
            self.m_RoomMade = true
            local mins, maxs = self:GetModelBounds()
            self:SetRenderBounds(mins - LAUNCH_ROOM, maxs + LAUNCH_ROOM)
        end
        if not self.m_LoopStarted and def.LoopSound then
            self.m_LoopStarted = true
            playLoop(self, def.LoopSound)
        end
        if self.m_SoundLoop then self.m_SoundLoop:Keep() end
        if def.ConeSound then coneSound(self, def.ConeSound) end
        if self.m_Lit or CurTime() < self:GetIgnitionTime() then return end
        self.m_Lit = true
        self.m_Trail = fx(def.TrailEffect, self)
        fx(def.IgnitionEffect, self)
        if def.IgnitionSound then playOnce(self, def.IgnitionSound) end
    end

    function ENT:OnRemove()
        if self.m_SoundLoop then self.m_SoundLoop:Stop() end
        if self.m_ConeTop then self.m_ConeTop:Stop() end
        if self.m_ConeBase then self.m_ConeBase:Stop() end
        if self.m_Loop then self.m_Loop:Stop() end
        if self.m_LoopSound then self.m_LoopSound:Stop() end
    end

    -- off its networked position while it leaves the launcher (render.Model leaves the entity's own bones alone, so
    -- tag_fx stays on the real path and the effects runtime adds the same offset)
    function ENT:Draw()
        local offset = self:LaunchOffset()
        if offset then
            render.Model({model = self:GetModel(), pos = self:GetPos() + offset, angle = self:GetAngles()})
            return
        end
        self:DrawModel()
    end

    return
end

-- MW2's server frame
local STEP_MS = 50
local STEP = STEP_MS / 1000
local TR_INTERPOLATE, TR_LINEAR, TR_GRAVITY = 1, 2, 5
local GRAVITY = 800
local FLAG_DESTABILIZING, FLAG_TARGET, FLAG_TARGET_ENTITY, FLAG_DUMB, FLAG_STEERED = 1, 2, 4, 8, 0x10
-- the missile dvars (sub_530660: MP never changes them)
local JAV = {
    ClimbHeightDirect = 10000, ClimbHeightTop = 15000, ClimbAngleDirect = 85, ClimbAngleTop = 50,
    ClimbCeilingDirect = 0, ClimbCeilingTop = 3000, TurnRateDirect = 60, TurnRateTop = 100, AccelClimb = 300,
    AccelDescend = 4500, SpeedLimitClimb = 1000, SpeedLimitDescend = 2500, TurnDecel = 0.05, ClimbToOwner = 700
}
-- the Javelin's launch: up tilt and the step to the shooter's right (flt_6F8A58, flt_6F8A54), the aim point with no
-- lock (G_FireRocket)
local JAV_TILT, JAV_SIDE, JAV_AIM_AHEAD = 0.3, 2.5, 10000
-- the steering's stop: within this squared distance and flying away (dot under -0.2) from the target
local PASSED_RADIUS_SQR, PASSED_RADIUS_SQR_JAVELIN, PASSED_DOT = 40000, 90000, -0.2
local SIDEWINDER_BEHIND_MARGIN = 60
local CLIMB_NEAR = 400
local FLT_MAX = 3.4028235e38
-- a player's rocket holds before its own path: clamp(85 - 35 * speed / 600, 20, 50) ms
local HOLD_BASE, HOLD_SLOPE, HOLD_MIN, HOLD_MAX = 85, -35 / 600, 20, 50
local LIFETIME_CAP = 60000
-- G_MissileImpact: the blast sits this far off the surface (missileExplosionLiftDistance is for bigExplosion only),
-- and the water a blast under the surface looks up through (missileWaterMaxDepth)
local LIFT = 1
local WATER_DEPTH = 60
local IMPACT_FORCE = 300

local function trunc(v)
    return v >= 0 and math.floor(v) or math.ceil(v)
end

local function clamp(v, lo, hi)
    if v < lo then return lo end
    if v > hi then return hi end
    return v
end

-- Vec2Normalize (0x5B3B90): the length, and the unit vector (a zero vector stays zero)
local function normalize2(x, y)
    local len = math.sqrt(x * x + y * y)
    local inv = 1 / (len > 0 and len or 1)
    return len, x * inv, y * inv
end

-- IW's quaternions (x, y, z, w): AnglesToAxis 0x5B7580 rows (forward, left, up), AxisToQuat 0x5B6750,
-- QuatSlerp 0x5B5AE0 and the forward row 0x5B59E0
local function axisToQuat(f, l, u)
    local a = {f.x, f.y, f.z, l.x, l.y, l.z, u.x, u.y, u.z}
    local v9, v10, v11 = a[6] - a[8], a[7] - a[3], a[2] - a[4]
    local v12 = a[5] + a[1] + a[9] + 1
    local q = {v9, v10, v11, v12}
    local len = v12 * v12 + v10 * v10 + v9 * v9 + v11 * v11
    if len < 1 then
        local v13, v14 = a[7] + a[3], a[8] + a[6]
        local v15 = a[9] - a[5] - a[1] + 1
        q = {v13, v14, v15, v11}
        len = v11 * v11 + v15 * v15 + v13 * v13 + v14 * v14
        if len < 1 then
            local v17 = a[1] - a[5] - a[9] + 1
            local v18 = a[4] + a[2]
            q = {v17, v18, v13, v9}
            len = v9 * v9 + v13 * v13 + v17 * v17 + v18 * v18
            if len < 1 then
                local v22 = a[5] - a[1] - a[9] + 1
                q = {v18, v22, v14, v10}
                len = v14 * v14 + v18 * v18 + v22 * v22 + v10 * v10
            end
        end
    end
    local inv = 1 / math.sqrt(len)
    return {q[1] * inv, q[2] * inv, q[3] * inv, q[4] * inv}
end

local function dirQuat(dir)
    local ang = dir:Angle()
    ang.r = 0
    return axisToQuat(ang:Forward(), -ang:Right(), ang:Up())
end

local function slerp(a, b, t)
    local dot = a[1] * b[1] + a[2] * b[2] + a[3] * b[3] + a[4] * b[4]
    local sign = dot < 0 and -1 or 1
    local cosine = dot * sign
    local wa, wb
    if cosine <= 0.95 then
        local theta = math.acos(cosine)
        wa = math.sin(theta - t * theta)
        wb = math.sin(t * theta)
    else
        wa, wb = 1 - t, t
    end
    wb = wb * sign
    local q = {b[1] * wb + a[1] * wa, b[2] * wb + a[2] * wa, b[3] * wb + a[3] * wa, b[4] * wb + a[4] * wa}
    local inv = 1 / math.sqrt(q[1] * q[1] + q[2] * q[2] + q[3] * q[3] + q[4] * q[4])
    return {q[1] * inv, q[2] * inv, q[3] * inv, q[4] * inv}
end

local function quatForward(q)
    local x, y, z, w = q[1], q[2], q[3], q[4]
    return Vector(1 - (z * z + y * y) * 2, (y * x + w * z) * 2, (x * z - y * w) * 2)
end

function ENT:Initialize()
    local def = self:Def()
    self:SetModel(def and def.Model or "models/weapons/mwc/m320_grenade.mdl")
    self:SetMoveType(MOVETYPE_NONE)
    self:SetSolid(SOLID_NONE)
    self:SetNotSolid(true)
end

-- the launch (G_FireRocket); lock = {Locked, Entity, Offset, Point, TopAttack} from the launcher's lock-on, or nil
function ENT:Launch(owner, start, dir, lock)
    local def = self:Def()
    self.m_Def = def
    self.m_Owner = owner
    self:SetOwner(owner)
    local speed = def.Speed
    dir = dir:GetNormalized()
    self.m_Now = 0
    self.m_Start = CurTime()
    self.m_LaunchTime = 0
    if IsValid(owner) and owner:IsPlayer() then
        self.m_LaunchTime = clamp(trunc(HOLD_BASE + HOLD_SLOPE * speed), HOLD_MIN, HOLD_MAX)
    end
    self.m_DieTime = math.min(trunc(def.Lifetime * 1000), LIFETIME_CAP)
    self.m_Travelled = 0
    self.m_Flags = 0
    self.m_TargetOffset = Vector()
    if lock == nil or not lock.Locked then
        if def.Guidance == "javelin" then
            self.m_Flags = FLAG_TARGET + FLAG_DUMB
            self.m_TargetPos = start + dir * JAV_AIM_AHEAD
        end
    else
        self.m_Flags = FLAG_TARGET
        if IsValid(lock.Entity) then
            self.m_Flags = self.m_Flags + FLAG_TARGET_ENTITY
            self.m_TargetEnt = lock.Entity
            self.m_TargetOffset = Vector(lock.Offset or vector_origin)
            self.m_TargetPos = lock.Entity:GetPos()
        else
            self.m_TargetPos = Vector(lock.Point)
        end
    end
    if def.Guidance == "javelin" then
        dir.z = dir.z + JAV_TILT
        dir:Normalize()
        start = start + (IsValid(owner) and owner:EyeAngles():Right() or vector_origin) * JAV_SIDE
        if self.m_TargetPos then
            local targetDist = start:Distance(self.m_TargetPos)
            local neededMs = trunc((targetDist / 1500 + 30) * 1000)
            if neededMs > self.m_DieTime then
                self.m_DieTime = math.min(neededMs, 300000)
            end
        end
    end

    self.m_TrType = TR_LINEAR
    self.m_TrTime = 0
    self.m_TrBase = Vector(start)
    local vel = dir * speed
    self.m_Vel = Vector(trunc(vel.x), trunc(vel.y), trunc(vel.z))
    self.m_Pos = Vector(start)
    self.m_Angles = dir:Angle()
    self.m_SteerAngles = false
    if def.Guidance ~= "none" then
        self.m_TrType = TR_INTERPOLATE
        self.m_SteerAngles = true
        if def.Guidance == "javelin" then
            self.m_TrType = TR_GRAVITY
            self.m_JavStage = 0
            self.m_JavDirect = lock == nil or not lock.TopAttack
        end
    end
    self.m_DestabTimer = def.DestabilizeDistance / speed * 1000
    self.m_Wobbles = def.Guidance == "none" and (def.DestabilizationRateTime or 0) ~= 0
    self.m_Curve = Vector()
    self.m_PrevPos = Vector(start)

    self:SetIgnitionTime(self.m_Start + (def.Guidance == "javelin" and (self.m_LaunchTime + def.IgnitionDelay) / 1000 or 0))
    self:SetPos(start)
    self:SetAngles(self.m_Angles)
end

-- BG_EvaluateTrajectory for the kinds a rocket uses
function ENT:Evaluate(now)
    local t = (now - self.m_TrTime) / 1000
    if self.m_TrType == TR_LINEAR then return self.m_TrBase + self.m_Vel * t end
    if self.m_TrType == TR_GRAVITY then
        local pos = self.m_TrBase + self.m_Vel * t
        pos.z = pos.z - 0.5 * GRAVITY * t * t
        return pos
    end
    return Vector(self.m_TrBase)
end

-- the target's position now (0x534330): an entity's, with the lock's offset turned by its angles
function ENT:UpdateTarget()
    if bit.band(self.m_Flags, FLAG_TARGET_ENTITY) == 0 then return end
    local ent = self.m_TargetEnt
    if not IsValid(ent) then
        self.m_Flags = bit.band(self.m_Flags, bit.bnot(FLAG_TARGET_ENTITY))
        return
    end
    self.m_TargetPos = LocalToWorld(self.m_TargetOffset, angle_zero, ent:GetPos(), ent:GetAngles())
end

function ENT:PassedTarget()
    local radius = self.m_Def.Guidance == "javelin" and PASSED_RADIUS_SQR_JAVELIN or PASSED_RADIUS_SQR
    local delta = self.m_TargetPos - self.m_TrBase
    if delta:LengthSqr() > radius then return false end
    delta:Normalize()
    return self.m_Angles:Forward():Dot(delta) < PASSED_DOT
end

-- Sidewinder steering, across (0x533F70) and up (0x534150 / 0x5340C0)
function ENT:SteerSidewinder()
    local def = self.m_Def
    local vel = self.m_Vel
    local maxAccel = def.MaxSteeringAccel
    local hspeed, hx, hy = normalize2(vel.x, vel.y)
    local px, py = hy, -hx
    local d = self.m_TargetPos - self.m_TrBase
    local lx = d.y * hy + d.x * hx
    -- the target across the flight: its offset dotted with the heading's perpendicular (0x5349A0)
    local ly = d.x * px + d.y * py
    local lz = d.z
    local ax, ay, az = 0, 0, 0

    local radius = ly == 0 and FLT_MAX or (ly * ly + lx * lx) / (ly * 2)
    local tightest = def.Speed * def.Speed / maxAccel
    local across
    if lx <= 0 then
        if tightest + SIDEWINDER_BEHIND_MARGIN <= math.abs(radius) then
            across = ly <= 0 and -maxAccel or maxAccel
        end
    elseif ly ~= 0 and tightest <= math.abs(radius) then
        across = clamp(2 * hspeed * hspeed / radius, -maxAccel, maxAccel)
    end
    if across then ax, ay = px * across, py * across end

    local dist, nx = normalize2(lx, ly)
    if dist ~= 0 and nx >= 0 then
        local closing = math.abs(nx * hspeed)
        az = clamp((closing * lz / dist - vel.z) * 20, -maxAccel, maxAccel)
    end
    self.m_Vel = vel + Vector(ax, ay, az) * STEP
end

-- the Javelin's climb point (0x534490)
function ENT:ClimbPoint(target)
    if self.m_JavDirect then
        target.z = target.z + JAV.ClimbHeightDirect
        local owner = self.m_Owner
        local from = IsValid(owner) and owner:GetPos() or vector_origin
        local _, x, y = normalize2(from.x - target.x, from.y - target.y)
        target.x = target.x + x * JAV.ClimbToOwner
        target.y = target.y + y * JAV.ClimbToOwner
    else
        target.z = target.z + JAV.ClimbHeightTop
    end
end

-- 0x5343D0: the target within the climb angle of straight down, measured along the flight
function ENT:WithinClimbAngle(target)
    local limit = self.m_JavDirect and JAV.ClimbAngleDirect or JAV.ClimbAngleTop
    local _, hx, hy = normalize2(self.m_Vel.x, self.m_Vel.y)
    local d = target - self.m_TrBase
    local degrees = math.abs(math.deg(math.atan((hx * d.x + hy * d.y) / d.z)))
    return limit > degrees
end

-- 0x534750: whether to dive at the target
function ENT:ShouldDive(target)
    if bit.band(self.m_Flags, FLAG_DUMB) ~= 0 then return true end
    local ceiling = self.m_JavDirect and JAV.ClimbCeilingDirect or JAV.ClimbCeilingTop
    if ceiling >= self.m_TrBase.z - target.z then return false end
    local base = self.m_TrBase
    local across = math.sqrt((target.x - base.x) ^ 2 + (target.y - base.y) ^ 2)
    if not self:WithinClimbAngle(target) and across >= CLIMB_NEAR then return false end
    return true
end

-- 0x534670 / 0x534540: turn toward dir at the turn rate and speed up or slow down
function ENT:SteerJavelin(dir)
    local vel = self.m_Vel
    local speed = vel:Length()
    local current = vel * (1 / (speed > 0 and speed or 1))
    local rate = self.m_JavDirect and JAV.TurnRateDirect or JAV.TurnRateTop
    local angle = (1 - (current:Dot(dir) + 1) * 0.5) * 180
    local out
    if angle <= 0.1 or rate > angle / STEP then
        out, angle = dir, 0
    else
        out = quatForward(slerp(dirQuat(current), dirQuat(dir), rate / (angle / STEP)))
    end
    if angle < 30 then
        local accel, limit = JAV.AccelDescend, JAV.SpeedLimitDescend
        if self.m_JavStage == 1 or vel.z > 0 then accel, limit = JAV.AccelClimb, JAV.SpeedLimitClimb end
        speed = math.min(speed + accel * STEP, limit)
    end
    speed = (1 - angle / 180 * JAV.TurnDecel) * speed
    self.m_Vel = out * speed
end

-- 0x5347D0
function ENT:GuideJavelin(now)
    if self.m_JavStage == 0 then
        if now - self.m_LaunchTime < self.m_Def.IgnitionDelay then return end
        self.m_JavStage = 1
        self.m_TrType = TR_INTERPOLATE
        self.m_TrBase = Vector(self.m_Pos)
    end
    local target = Vector(self.m_TargetPos)
    if self.m_JavStage == 1 then
        if self:ShouldDive(target) then
            self.m_JavStage = 2
        else
            self:ClimbPoint(target)
        end
    end
    local dir = target - self.m_TrBase
    dir:Normalize()
    self:SteerJavelin(dir)
end

-- SACLOS / laser-guided steering (Ghosts MAAWS: follows the shooter's live aim point while the launcher stays out)
function ENT:SteerLaser()
    local owner = self.m_Owner
    if not IsValid(owner) or not owner:IsPlayer() or not owner:Alive() then return end
    local active = owner:GetActiveWeapon()
    if not IsValid(active) or active:GetClass() ~= self:GetWeaponClass() then return end

    local shootPos = owner:GetShootPos()
    local aimDir = owner:GetAimVector()
    local tr = util.TraceLine({
        start = shootPos,
        endpos = shootPos + aimDir * 16384,
        filter = {owner, self},
        mask = MASK_SHOT
    })
    local toTarget = tr.HitPos - self.m_TrBase
    if toTarget:LengthSqr() < 16 then return end
    toTarget:Normalize()

    local def = self.m_Def
    local speed = def.Speed
    local maxDelta = (def.MaxSteeringAccel or 3500) * STEP
    local delta = toTarget * speed - self.m_Vel
    local len = delta:Length()
    if len > maxDelta then
        delta = delta * (maxDelta / len)
    end
    local newVel = self.m_Vel + delta
    if newVel:LengthSqr() > 1 then
        newVel:Normalize()
        self.m_Vel = newVel * speed
    end
end

-- 0x5349A0: steering, with a lock (or continuous laser guidance)
function ENT:Guide(now)
    local def = self.m_Def
    if def.Guidance == "laser" then
        self:SteerLaser()
        return
    end
    if def.Guidance == "none" or bit.band(self.m_Flags, FLAG_TARGET) == 0 then return end
    if bit.band(self.m_Flags, FLAG_STEERED) ~= 0 then return end
    self:UpdateTarget()
    if self:PassedTarget() then
        self.m_Flags = bit.bor(self.m_Flags, FLAG_STEERED)
    elseif def.Guidance == "javelin" then
        self:GuideJavelin(now)
    else
        self:SteerSidewinder()
    end
end

-- 0x534D00: where the rocket is this frame
function ENT:Trajectory(now)
    if now <= self.m_LaunchTime or self.m_TrType == TR_LINEAR then return self:Evaluate(now) end
    self:Guide(now)
    local pos
    if self.m_Def.Guidance ~= "javelin" or self.m_JavStage ~= 0 then
        self.m_TrBase = self.m_TrBase + self.m_Vel * STEP
        pos = Vector(self.m_TrBase)
    else
        pos = self:Evaluate(now)
    end
    if self.m_SteerAngles then self.m_Angles = self.m_Vel:Angle() end
    return pos
end

-- 0x533CF0
function ENT:Destabilize(now)
    local def = self.m_Def
    local wobbling = bit.band(self.m_Flags, FLAG_DESTABILIZING) ~= 0
    if self.m_TrTime + trunc(self.m_DestabTimer) >= now then
        if not wobbling then return end
    else
        local max = def.DestabilizationCurvatureMax
        local curve
        if wobbling then
            curve = Vector(math.Rand(0, 1) * max, math.Rand(0, 1) * max, math.Rand(0, 1) * max)
            if self.m_Curve.y < 0 then curve.x = -curve.x end
            if self.m_Curve.x > 0 then curve.y = -curve.y end
        else
            curve = Vector(math.Rand(-1, 1) * max, math.Rand(-1, 1) * max, math.Rand(-1, 1) * max)
        end
        self.m_Curve = curve
        self.m_TrTime = now
        self.m_Flags = bit.bor(self.m_Flags, FLAG_DESTABILIZING)
        self.m_DestabTimer = def.DestabilizationRateTime * 1000
    end
    local curve = self.m_Curve
    self.m_Angles = Angle(self.m_Angles.p + curve.x * STEP, self.m_Angles.y + curve.y * STEP,
        self.m_Angles.r + curve.z * STEP)
    self.m_Vel = self.m_Angles:Forward() * def.Speed
    self.m_TrBase = Vector(self.m_Pos)
    self.m_TrType = TR_INTERPOLATE
    self.m_SteerAngles = true
end

-- what the thing hit can take
local function takesDamage(ent)
    if not IsValid(ent) or ent:IsWorld() then return false end
    if ent:IsPlayer() then return ent:Alive() end
    return true
end

-- the MW2 surface the rocket hit (the explosion event's surface type), through the IW4 Player Mechanics' table
local function blastSurface(tr, pos)
    local iw4 = IW4
    local footsteps = iw4 and iw4.Footsteps
    if footsteps and footsteps.TraceSurface and footsteps.SURFACE_NAMES then
        return footsteps.SURFACE_NAMES[footsteps.TraceSurface(tr, pos)] or "default"
    end
    return "default"
end

local ARMOR_KILL_RADIUS = 260
local ARMOR_KILL_DAMAGE = 25000
local VEHICLE_AIR_CLASSES = {npc_helicopter = true, npc_combinegunship = true, npc_combinedropship = true, npc_strider = true}

-- HL2's npc_helicopter requires DMG_AIRBOAT; npc_strider ignores custom-inflictor DMG_BLAST and requires DMG_GENERIC.
local function blastDamageType(ent)
    if IsValid(ent) and ent:GetClass() == "npc_strider" then return DMG_GENERIC end
    return bit.bor(DMG_BLAST, DMG_AIRBOAT)
end

local function isVehicleEnt(ent)
    if not IsValid(ent) then return false end
    if ent.IsGlideVehicle then return true end
    if ent.IsSimfphyscar or ent.LVS or ent.IsScar or ent.isWacAircraft then return true end
    if ent:IsVehicle() and ent:GetClass() ~= "prop_vehicle_prisoner_pod" then return true end
    return VEHICLE_AIR_CLASSES[ent:GetClass()] == true
end

local function boxDistToPos(ent, pos)
    local mins, maxs = ent:WorldSpaceAABB()
    local dx = math.max(mins.x - pos.x, 0, pos.x - maxs.x)
    local dy = math.max(mins.y - pos.y, 0, pos.y - maxs.y)
    local dz = math.max(mins.z - pos.z, 0, pos.z - maxs.z)
    return math.sqrt(dx * dx + dy * dy + dz * dz)
end

local function destroyVehicle(ent, attacker, inflictor, pos)
    if not IsValid(ent) then return end
    if ent.IsGlideVehicle then
        if not ent.hasExploded and isfunction(ent.Explode) then
            ent:Explode(attacker, inflictor)
        end
        return
    end
    local info = DamageInfo()
    info:SetAttacker(attacker)
    info:SetInflictor(inflictor)
    info:SetDamage(ARMOR_KILL_DAMAGE)
    info:SetDamageType(blastDamageType(ent))
    info:SetDamagePosition(pos)
    ent:TakeDamageInfo(info)
end

-- Resolve the firing launcher SWEP so killfeed icons credit the launcher (RPG-7, AT4, Stinger, Javelin)
function ENT:GetKillInflictor()
    if IsValid(self.m_Weapon) then return self.m_Weapon end
    local owner = self.m_Owner
    if IsValid(owner) and owner:IsPlayer() then
        local cls = self:GetWeaponClass()
        if isstring(cls) and cls ~= "" then
            local wep = owner:GetWeapon(cls)
            if IsValid(wep) then return wep end
        end
    end
    return self
end

-- the explosion: the effect and sound for the surface (or the weapon's own), the earthquake, the blast
function ENT:Explode(pos, normal, surface, ignore)
    if self.m_Exploded then return end
    self.m_Exploded = true
    -- the IW4 Player Mechanics' blast watcher would shake for it again
    self.IW4Exploded = true
    local def = self.m_Def
    local owner = self.m_Owner
    local attacker = IsValid(owner) and owner or self
    local inflictor = self:GetKillInflictor()

    -- (a runtime without Has / HasImpact predates the check: it's trusted to have them)
    local mw2fx = CoD_MW2FX
    if mw2fx and def.ExplosionEffect and (mw2fx.Has == nil or mw2fx.Has(def.ExplosionEffect)) then
        mw2fx.Play(def.ExplosionEffect, pos, normal)
    elseif mw2fx and mw2fx.PlayImpact and (mw2fx.HasImpact == nil or mw2fx.HasImpact("rocket_explode", surface)) then
        mw2fx.PlayImpact("rocket_explode", surface, pos, normal)
    end

    -- MW2's alias (its distance falloff and its layers) through the pack's alias player or the IW4 Player Mechanics'
    -- when one has it, else the sound script
    local alias = def.ExplosionSound or ("rocket_explode_" .. surface)
    local iw4 = IW4
    if mwc_iw4_sound.Has(alias) then
        mwc_iw4_sound.PlayAt(alias, pos, self)
    elseif iw4 and iw4.SOUND_ALIASES and iw4.SOUND_ALIASES[alias] and iw4.PlayAliasAt then
        iw4.PlayAliasAt(alias, pos, self)
    else
        EmitSound("mwc_iw4s." .. (def.ExplosionSound or "rocket_explode_default"), pos, 0, CHAN_STATIC)
    end
    local explosions = iw4 and iw4.Explosions
    if explosions and explosions.Explode then explosions.Explode(pos, "grenade") end

    if def.DestroyArmor then
        local lockedTarget = self.m_TargetEnt
        for _, ent in ipairs(ents.FindInSphere(pos, math.max(def.Radius, ARMOR_KILL_RADIUS) * 1.42)) do
            if isVehicleEnt(ent) then
                local bdist = boxDistToPos(ent, pos)
                if bdist <= ARMOR_KILL_RADIUS or (ent == lockedTarget and bdist <= def.Radius) then
                    destroyVehicle(ent, attacker, inflictor, pos)
                end
            end
        end
    end

    local grenades = CoD_GrenadeMW2
    if grenades and grenades.RadiusDamage then
        grenades.RadiusDamage(pos, inflictor, attacker, def.InnerDamage, def.OuterDamage, def.Radius, 180, nil, ignore)
    else
        local info = DamageInfo()
        info:SetAttacker(attacker)
        info:SetInflictor(inflictor)
        info:SetDamage(def.InnerDamage)
        info:SetDamageType(bit.bor(DMG_BLAST, DMG_AIRBOAT))
        util.BlastDamageInfo(info, pos, def.Radius)

        -- npc_strider ignores util.BlastDamageInfo from custom inflictors; deliver scaled DMG_GENERIC directly
        for _, ent in ipairs(ents.FindInSphere(pos, def.Radius * 1.42)) do
            if ent ~= ignore and IsValid(ent) and ent:GetClass() == "npc_strider" then
                local dist = boxDistToPos(ent, pos)
                if dist < def.Radius then
                    local amt = math.floor(Lerp(dist / math.max(def.Radius, 1), def.InnerDamage, def.OuterDamage))
                    if amt > 0 then
                        local si = DamageInfo()
                        si:SetAttacker(attacker)
                        si:SetInflictor(inflictor)
                        si:SetDamage(amt)
                        si:SetDamageType(DMG_GENERIC)
                        si:SetDamagePosition(pos)
                        ent:TakeDamageInfo(si)
                    end
                end
            end
        end
    end
    self:Remove()
end

-- G_MissileImpact
function ENT:Impact(tr)
    local def = self.m_Def
    local hit = tr.Entity
    local dud = (def.ActivateDist or 0) > 0 and def.ActivateDist > self.m_Travelled
    local explodes = not dud
    local owner = self.m_Owner
    local attacker = IsValid(owner) and owner or self
    local inflictor = self:GetKillInflictor()
    if takesDamage(hit) and def.ImpactDamage > 0 then
        if explodes and def.DestroyArmor and isVehicleEnt(hit) then
            destroyVehicle(hit, attacker, inflictor, tr.HitPos)
        else
            local headMult = (tr.HitGroup == HITGROUP_HEAD and def.HeadshotMultiplier) or 1
            local impactDmg = def.ImpactDamage * headMult
            local info = DamageInfo()
            info:SetAttacker(attacker)
            info:SetInflictor(inflictor)
            info:SetDamage(explodes and impactDmg + def.InnerDamage or impactDmg)
            info:SetDamageType(explodes and blastDamageType(hit) or DMG_CLUB)
            info:SetDamagePosition(tr.HitPos)
            local push = self.m_Vel:GetNormalized()
            info:SetDamageForce(push * info:GetDamage() * IMPACT_FORCE)
            hit:TakeDamageInfo(info)
        end
    end
    if not explodes then
        -- a dud (short of the arming distance): projDudEffect / projDudSound, nothing more
        local mw2fx = CoD_MW2FX
        if def.DudEffect and mw2fx then mw2fx.Play(def.DudEffect, tr.HitPos, tr.HitNormal) end
        if def.DudSound then
            local iw4 = IW4
            if iw4 and iw4.SOUND_ALIASES and iw4.SOUND_ALIASES[def.DudSound] and iw4.PlayAliasAt then
                iw4.PlayAliasAt(def.DudSound, tr.HitPos, self)
            else
                EmitSound("mwc_iw4s." .. def.DudSound, tr.HitPos, 0, CHAN_STATIC)
            end
        end
        self:Remove()
        return
    end

    local pos = tr.HitPos + tr.HitNormal * LIFT
    local normal = tr.HitNormal
    local surface = blastSurface(tr, pos)
    if bit.band(util.PointContents(pos), CONTENTS_WATER) ~= 0 then
        local water = util.TraceLine({start = pos + Vector(0, 0, WATER_DEPTH), endpos = pos, mask = MASK_WATER})
        if water.Hit and not water.StartSolid then
            pos, normal, surface = water.HitPos, water.HitNormal, "water"
        end
    end
    -- the Javelin's top attack on its own target goes off facing up
    if def.Guidance == "javelin" and not self.m_JavDirect and IsValid(hit) and hit == self.m_TargetEnt then
        normal = vector_up
    end
    self:Explode(pos, normal, surface, IsValid(hit) and hit or nil)
end

-- one 50 ms frame of G_RunMissile
function ENT:Step(now)
    local def = self.m_Def
    local old = Vector(self.m_Pos)
    local new = self:Trajectory(now)
    local tr = util.TraceLine({start = old, endpos = new, filter = {self, self.m_Owner}, mask = MASK_SHOT})
    self.m_Pos = tr.Hit and tr.HitPos or new
    if (def.ActivateDist or 0) > 0 then self.m_Travelled = self.m_Travelled + old:Distance(self.m_Pos) end
    if not tr.Hit then
        if self.m_Wobbles and self.m_Vel:LengthSqr() ~= 0 then self:Destabilize(now) end
        if now >= self.m_DieTime then
            local surface, normal = "default", vector_up
            self:Explode(self.m_Pos, normal, surface, nil)
        end
        return
    end
    if tr.HitSky then
        self:Remove()
        return
    end
    self:Impact(tr)
end

function ENT:Think()
    if not self.m_Def then
        self:Remove()
        return
    end
    local elapsed = (CurTime() - self.m_Start) * 1000
    while self.m_Now + STEP_MS <= elapsed and not self.m_Exploded and IsValid(self) do
        self.m_PrevPos = Vector(self.m_Pos)
        self.m_Now = self.m_Now + STEP_MS
        self:Step(self.m_Now)
    end
    if self.m_Exploded or not IsValid(self) then return end
    -- shown between the last two frames, as MW2's clients interpolate its snapshots
    local frac = clamp((elapsed - (self.m_Now - STEP_MS)) / STEP_MS, 0, 1)
    if self.m_Now == 0 then frac = 1 end
    self:SetPos(LerpVector(frac, self.m_PrevPos, self.m_Pos))
    self:SetAngles(self.m_Angles)
    self:NextThink(CurTime())
    return true
end
