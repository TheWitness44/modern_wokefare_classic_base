AddCSLuaFile()

-- MW2's riot shield (riotshield_mp; gen_lua.py includes this into mwc_riotshield):
-- * The shield: maps/mp/gametypes/_class.gsc trackRiotShield attaches weapon_riot_shield_mp to the holder's hand while
--   it's out and moves it to their back once they switch away (MoveShieldModel), until the weapon is gone. A bullet or a
--   knife that reaches it hits the shield and the holder takes nothing: mwc_iw4_riotshield, the shield's box
--   (SWEP.IW4RiotShield), rides the world model's place on the left hand (USER 2026-10-20: on the right hand it
--   rode over the head and left the holder open), or the back. The stowed shield draws there.
-- * Blasts: G_RadiusDamage (iw4mp 0x528100) takes a share away for a shield facing the blast (0x550CB0 / 0x550B70: the
--   shield's forward against the direction from it to the blast): shieldBlastDamageProtection_30 0.95 inside 15
--   degrees, _60 0.8 inside 30, _120 0.55 inside 60, _180 0.15 inside 90 (SWEP.IW4RiotShield.BlastProtection).
-- * blocksProne: no prone with it out (the IW4 Player Mechanics reads SWEP.BlocksProne).
-- The trigger only clicks (no rounds) and the melee button bashes (QuickKnifeOwn, in shared.lua).

SWEP.BlocksProne = true

function SWEP:TriggerLogic()
    local owner = self:GetOwner()
    if not IsValid(owner) or not owner:IsPlayer() then return end
    if self:HasFlag("Holstering") then return end

    if owner:KeyPressed(IN_ATTACK) or owner:KeyPressed(IN_ATTACK2) then
        self:TrySetTask("QuickKnife")
    end
end

local BLOCKER = "mwc_iw4_riotshield"
local NW_BACK = "MWC_IW4_ShieldBack"
local NW_BACK_CLASS = "MWC_IW4_ShieldBackClass"
local HAND = "ValveBiped.Bip01_L_Hand"

local function findShieldWeapon(ply)
    if not IsValid(ply) or not ply:Alive() then return nil end
    local active = ply:GetActiveWeapon()
    if IsValid(active) and active.IW4RiotShield then return active end
    for _, w in ipairs(ply:GetWeapons()) do
        if IsValid(w) and w.IW4RiotShield then return w end
    end
    return nil
end
-- the stowed shield: MW2 puts it on tag_shield_back, a tag on j_spine4. On the stock skeleton's Spine4 its box sits
-- here (CoDTools mwc_mw2_batch measure_shield_back.py: the retargeted IW4 clips, where the tag never moves on the
-- spine), so it leans and crouches with the back (USER 2026-10-20: a fixed offset from the origin left it in the body)
local BACK_BONE = "ValveBiped.Bip01_Spine4"
local BACK_BOX_POS = Vector(-2.681, -9.9184, 0.8402)
local BACK_BOX_ANGLES = Angle(0.0943, -85.5185, -90.2878)
-- a playermodel without that bone: the box behind and above the origin (standing, crouched), its face out of the back
local BACK_STAND = Vector(-9, 0, 42)
local BACK_CROUCH = Vector(-9, 0, 28)
local BACK_ANGLES = Angle(0, 180, 0)

local function backPos(ply)
    return ply:Crouching() and BACK_CROUCH or BACK_STAND
end

if SERVER then
    local blockers = {}

    local function spawnBlocker(ply, def, mode)
        local blocker = ents.Create(BLOCKER)
        if not IsValid(blocker) then return end
        blocker:SetExtents(def.Extents)
        blocker:SetOwner(ply)
        if mode == "hand" then
            blocker:FollowBone(ply, ply:LookupBone(HAND) or 0)
            blocker:SetLocalPos(def.Center)
            blocker:SetLocalAngles(def.Angles)
        else
            local spine = ply:LookupBone(BACK_BONE)
            if spine then
                blocker:FollowBone(ply, spine)
                blocker:SetLocalPos(BACK_BOX_POS)
                blocker:SetLocalAngles(BACK_BOX_ANGLES)
            else
                blocker:SetParent(ply)
                blocker:SetLocalPos(backPos(ply))
                blocker:SetLocalAngles(BACK_ANGLES)
                blocker.m_FixedBack = true
            end
        end
        blocker:Spawn()
        blocker.m_Mode = mode
        return blocker
    end

    local function clear(ply)
        local blocker = blockers[ply]
        if IsValid(blocker) then blocker:Remove() end
        blockers[ply] = nil
        if IsValid(ply) then
            if ply:GetNW2Bool(NW_BACK) then ply:SetNW2Bool(NW_BACK, false) end
            if ply:GetNW2String(NW_BACK_CLASS, "") ~= "" then ply:SetNW2String(NW_BACK_CLASS, "") end
        end
    end

    -- a holder's shield on the hand or the back, as trackRiotShield moves it
    local function track(ply, wep)
        local mode = ply:GetActiveWeapon() == wep and "hand" or "back"
        local cls = wep:GetClass()
        local blocker = blockers[ply]
        if not IsValid(blocker) or blocker.m_Mode ~= mode or blocker.m_ShieldClass ~= cls then
            if IsValid(blocker) then blocker:Remove() end
            blocker = spawnBlocker(ply, wep.IW4RiotShield, mode)
            if IsValid(blocker) then
                blocker.m_ShieldClass = cls
                blocker.m_BlastProtection = wep.IW4RiotShield.BlastProtection
            end
            blockers[ply] = blocker
        elseif blocker.m_FixedBack then
            blocker:SetLocalPos(backPos(ply))
        end
        local stowed = mode == "back"
        if ply:GetNW2Bool(NW_BACK) ~= stowed then ply:SetNW2Bool(NW_BACK, stowed) end
        local backCls = stowed and cls or ""
        if ply:GetNW2String(NW_BACK_CLASS, "") ~= backCls then ply:SetNW2String(NW_BACK_CLASS, backCls) end
    end

    hook.Add("Think", "MWC_IW4_RiotShield", function()
        for _, ply in player.Iterator() do
            local wep = findShieldWeapon(ply)
            if IsValid(wep) and wep.IW4RiotShield then
                track(ply, wep)
            elseif blockers[ply] ~= nil then
                clear(ply)
            end
        end
    end)

    hook.Add("PlayerDisconnected", "MWC_IW4_RiotShield", clear)

    -- melee and blast protection for a player carrying the riot shield
    hook.Add("EntityTakeDamage", "MWC_IW4_RiotShield", function(target, dmg)
        local blocker = target:IsPlayer() and blockers[target]
        if not IsValid(blocker) then return end

        local inflictor = dmg:GetInflictor()
        -- AT4 HEAT direct impact completely counters and penetrates the riot shield
        local infClass = IsValid(inflictor) and inflictor:GetClass()
        if (infClass == "mwc_iw4_heat_missile" or infClass == "mwc_at4") and dmg:IsDamageType(DMG_DIRECT) then
            return
        end

        -- Block melee attacks when the riot shield is out in hand
        local attacker = dmg:GetAttacker()
        local isMelee = dmg:IsDamageType(DMG_CLUB) or dmg:IsDamageType(DMG_SLASH)
        if isMelee and blocker.m_Mode == "hand" and attacker ~= target then
            local blocked = true
            local hitPos = dmg:GetDamagePosition()
            local srcPos = (not hitPos:IsZero() and hitPos) or (IsValid(attacker) and attacker:WorldSpaceCenter())
            if srcPos then
                local fwd = target:GetAimVector()
                fwd.z = 0
                local toSrc = srcPos - target:WorldSpaceCenter()
                toSrc.z = 0
                if fwd:LengthSqr() > 0.001 and toSrc:LengthSqr() > 0.001 then
                    fwd:Normalize()
                    toSrc:Normalize()
                    blocked = fwd:Dot(toSrc) >= -0.15
                end
            end
            if blocked then
                local fxPos = not hitPos:IsZero() and hitPos or blocker:GetPos()
                local data = EffectData()
                data:SetOrigin(fxPos)
                data:SetNormal(target:GetAimVector())
                data:SetMagnitude(1)
                data:SetScale(1)
                util.Effect("MetalSpark", data)
                EmitSound("mwc_iw4s.melee_riotshield_impact_plr", fxPos, blocker:EntIndex(), CHAN_STATIC)
                dmg:SetDamage(0)
                return true
            end
        end

        if not dmg:IsExplosionDamage() then return end
        local steps = blocker.m_BlastProtection
        if not steps then return end
        local blast = dmg:GetDamagePosition()
        if blast:IsZero() and IsValid(inflictor) then blast = inflictor:GetPos() end
        local dir = blast - blocker:GetPos()
        dir:Normalize()
        local facing = blocker:GetAngles():Forward():Dot(dir)
        for _, step in ipairs(steps) do
            if facing > step[1] then
                dmg:ScaleDamage(1 - step[2])
                return
            end
        end
    end)

    return
end

-- the stowed shield on the back: the world model, placed so its box lands on the back's. Drawn on its own rather than
-- bonemerged, its root bone (the left hand it hangs off) sits where its idle sequence puts it, studiomdl's default turn
-- included (USER 2026-10-20: it stood edge-on through the body), so it's placed through that root, read once
local backModels = {}
local BACK_BOX = Matrix()
BACK_BOX:SetTranslation(BACK_BOX_POS)
BACK_BOX:SetAngles(BACK_BOX_ANGLES)

local function backBox(ply)
    local spine = ply:LookupBone(BACK_BONE)
    local bone = spine and ply:GetBoneMatrix(spine)
    if bone then return bone * BACK_BOX end
    local yaw = Angle(0, ply:GetAngles().y, 0)
    local box = Matrix()
    box:SetTranslation(LocalToWorld(backPos(ply), angle_zero, ply:GetPos(), yaw))
    box:SetAngles(yaw + BACK_ANGLES)
    return box
end

hook.Add("PostPlayerDraw", "MWC_IW4_RiotShield", function(ply)
    if not ply:GetNW2Bool(NW_BACK) or not ply:Alive() then return end
    local cls = ply:GetNW2String(NW_BACK_CLASS, "")
    if cls == "" then cls = "mwc_riotshield" end
    local stored = weapons.GetStored(cls)
    local def = stored and stored.IW4RiotShield
    if not def then return end
    local entry = backModels[cls]
    if not entry or not IsValid(entry.mdl) then
        local mdl = ClientsideModel(stored.WorldModel, RENDERGROUP_OPAQUE)
        if not IsValid(mdl) then return end
        mdl:SetNoDraw(true)
        mdl:SetPos(vector_origin)
        mdl:SetAngles(angle_zero)
        mdl:SetupBones()
        local root = mdl:GetBoneMatrix(0)
        entry = {mdl = mdl, rootInModel = root and root:GetInverseTR() or Matrix()}
        backModels[cls] = entry
    end
    local backModel = entry.mdl
    local inModel = Matrix()
    inModel:SetTranslation(def.Center)
    inModel:SetAngles(def.Angles)
    local placed = backBox(ply) * inModel:GetInverseTR() * entry.rootInModel
    backModel:SetPos(placed:GetTranslation())
    backModel:SetAngles(placed:GetAngles())
    backModel:SetSubMaterial()
    local wep = ply:GetWeapon(cls)
    if IsValid(wep) then
        for i = 0, #(backModel:GetMaterials() or {}) - 1 do
            local sub = wep:GetSubMaterial(i)
            if sub and sub ~= "" then backModel:SetSubMaterial(i, sub) end
        end
    end
    backModel:SetupBones()
    backModel:DrawModel()
end)
