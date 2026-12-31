-- A projectile that finds its hits by physics contact flies straight through a NextBot, which has no physics object.
-- Watch(ent) sweeps its path each tick for one and hands the hit to its PhysicsCollide, like any other contact.
if CLIENT then return end
module("mwc_nextbot_hits", package.seeall)

require("mwc_infmap")

local HOOK = "MWC_NextbotHits"
local HULL = Vector(2, 2, 2)
-- each watched projectile's position at the last tick
local watched = {}

local function hitNextbot(ent, tr, velocity)
    ent:SetPos(tr.HitPos)
    ent:PhysicsCollide({
        HitPos = mwc_infmap.EnginePosition(ent, tr.HitPos),
        HitNormal = velocity:GetNormalized(),
        HitEntity = tr.Entity,
        Speed = velocity:Length(),
        OurOldVelocity = velocity,
        TheirSurfaceProps = tr.SurfaceProps,
        PhysObject = ent:GetPhysicsObject()
    }, ent:GetPhysicsObject())
end

local function sweep(ent, from)
    local to = ent:GetPos()
    local owner = ent:GetOwner()
    watched[ent] = to
    local tr = util.TraceHull({
        start = from,
        endpos = to,
        mins = -HULL,
        maxs = HULL,
        mask = MASK_SHOT,
        filter = function(other) return other:IsNextBot() and other ~= owner end
    })
    if IsValid(tr.Entity) then
        watched[ent] = nil
        hitNextbot(ent, tr, (to - from) / engine.TickInterval())
    end
end

local function sweepAll()
    for ent, from in pairs(watched) do
        if IsValid(ent) then sweep(ent, from) else watched[ent] = nil end
    end
    if not next(watched) then hook.Remove("Tick", HOOK) end
end

-- Until its first NextBot. A projectile that already hit something else keeps its own guard against a second contact.
function Watch(ent)
    watched[ent] = ent:GetPos()
    hook.Add("Tick", HOOK, sweepAll)
end
