-- Server side of MW2's effects (cl_cod_mw2fx.lua plays them): an effect, or the impact table's entry for a surface,
-- goes to every player in the PVS of where it plays.

util.AddNetworkString("CoD_MW2FX_Play")

CoD_MW2FX = CoD_MW2FX or {}
local FX = CoD_MW2FX

local KIND_NAMED, KIND_IMPACT = 0, 1
-- the furthest a position can be from a client's chunk and still be sent (net.WriteVector holds +-16384)
local REACH = 16383

-- InfMap maps (gm_infmap_*): the server works in world positions, each client inside its own chunk, so a position goes
-- to each client moved into that client's chunk (as the classic base's mwc_infmap.ClientPosition); nil when it's out of
-- that client's reach. Off InfMap, pos itself
local function ClientPosition(pos, ply)
    local infmap = _G.InfMap
    if not infmap or not ply.CHUNK_OFFSET then return pos end
    local moved = infmap.unlocalize_vector(pos, -ply.CHUNK_OFFSET)
    if math.abs(moved.x) > REACH or math.abs(moved.y) > REACH or math.abs(moved.z) > REACH then return end
    return moved
end

local function Send(kind, name, surface, pos, normal)
    local targets
    if _G.InfMap then
        targets = player.GetAll()
    else
        local filter = RecipientFilter()
        filter:AddPVS(pos)
        targets = filter:GetPlayers()
    end
    for _, ply in ipairs(targets) do
        local at = ClientPosition(pos, ply)
        if at then
            net.Start("CoD_MW2FX_Play")
            net.WriteUInt(kind, 2)
            net.WriteString(name)
            if kind == KIND_IMPACT then net.WriteString(surface) end
            net.WriteVector(at)
            net.WriteNormal(normal or vector_up)
            net.Send(ply)
        end
    end
end

-- an effect by name (e.g. "explosions/flashbang"), its forward axis along normal; one with sight-blocking elems
-- (the smoke) is also kept here for the AI (sv_cod_mw2fx_sight.lua)
function FX.Play(name, pos, normal)
    Send(KIND_NAMED, name, nil, pos, normal)
    if FX.Sight and FX.Sight.Track then FX.Sight.Track(name, pos, normal) end
end

-- the impact table row's effect for an MW2 surface name (row "grenade_explode": explosions/grenadeexp_<surface>)
function FX.PlayImpact(row, surface, pos, normal)
    Send(KIND_IMPACT, row, surface or "default", pos, normal)
end

-- What the clients' effect data holds (data_static/cod_mw2fx: fx.json and ghosts.json, as cl_cod_mw2fx.lua reads
-- them), for a caller with a fallback of its own (mwc_iw4_missile while MW2's rocket effects aren't exported)
local known

local function knownData()
    if known then return known end
    known = {fx = {}, impact = {}}
    for _, path in ipairs({"data_static/cod_mw2fx/fx.json", "data_static/cod_mw2fx/ghosts.json"}) do
        local raw = file.Read(path, "GAME")
        local decoded = raw and util.JSONToTable(raw)
        if decoded then
            for name in pairs(decoded.fx or {}) do known.fx[name] = true end
            for row, entries in pairs(decoded.impact or {}) do known.impact[row] = entries end
        end
    end
    return known
end

function FX.Has(name)
    return knownData().fx[name] == true
end

function FX.HasImpact(row, surface)
    local entries = knownData().impact[row]
    return entries ~= nil and (entries[surface or "default"] or entries.none) ~= nil
end
