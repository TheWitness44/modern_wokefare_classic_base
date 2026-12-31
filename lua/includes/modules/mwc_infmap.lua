-- InfMap maps (gm_infmap_*): the server works in world positions, but the engine and every client work inside one
-- chunk box. A position sent to a client must first move into that client's chunk. One too far from it can't be
-- sent (net.WriteVector holds +-16384), and it's too far away to see or hear anyway.
AddCSLuaFile()
module("mwc_infmap", package.seeall)

local REACH = 16383

-- Server: a position the engine gave in ent's chunk (PhysicsCollide's HitPos) as a world position, like every other
-- position on the server. Off InfMap, pos itself.
function WorldPosition(ent, pos)
    if not InfMap or not ent.CHUNK_OFFSET then return pos end
    return InfMap.unlocalize_vector(pos, ent.CHUNK_OFFSET)
end

-- Server: the reverse, a world position as the engine gives it in ent's chunk.
function EnginePosition(ent, pos)
    if not InfMap or not ent.CHUNK_OFFSET then return pos end
    return InfMap.unlocalize_vector(pos, -ent.CHUNK_OFFSET)
end

-- pos as ply's client sees it, or nil when it's out of that client's reach. Off InfMap, pos itself.
function ClientPosition(pos, ply)
    if not InfMap or not ply.CHUNK_OFFSET then return pos end
    local moved = InfMap.unlocalize_vector(pos, -ply.CHUNK_OFFSET)
    if math.abs(moved.x) > REACH or math.abs(moved.y) > REACH or math.abs(moved.z) > REACH then return end
    return moved
end
