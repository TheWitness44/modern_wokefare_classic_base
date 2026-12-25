AddCSLuaFile()

MWC_Stealth = MWC_Stealth or {}

local INTEGRATED_HEAR_RANGE = 394 -- ~10m
local STANDARD_HEAR_RANGE = 787   -- ~20m
local INTEGRATED_SNDLVL = 58
local STANDARD_SNDLVL = 65
local DIRECT_SIGHT_RANGE_SQR = 1600 * 1600
local BUDDY_ALERT_RANGE_SQR = 450 * 450

local INTEGRATED_CLASSES = {
    mwc_iw6_honeybadger = true
}

local function isIntegratedSilencer(weapon)
    if not IsValid(weapon) then return false end
    if weapon.IntegratedSilencer == true then return true end
    if INTEGRATED_CLASSES[weapon:GetClass()] then return true end
    if weapon.GhostsMuzzleFX and weapon.GhostsMuzzleFX.Suppressed == true then return true end
    return false
end

local function hasAttachableSilencer(weapon)
    if not IsValid(weapon) then return false end
    local pe = weapon.ParticleEffects
    if pe and pe.MuzzleFlash_Suppressed and pe.MuzzleFlash_Suppressed ~= ""
        and pe.MuzzleFlash == pe.MuzzleFlash_Suppressed then
        return true
    end
    local prim = weapon.Primary
    if prim and prim.Sound then
        if weapon.SuppressedSound and prim.Sound == weapon.SuppressedSound then return true end
        if weapon.AkimboSuppressedSound and prim.Sound == weapon.AkimboSuppressedSound then return true end
    end
    if weapon.GetAllAttachmentsInUse then
        for _, att in pairs(weapon:GetAllAttachmentsInUse()) do
            if att.IW4Attachment == "silencer" or att.GhostsAttachment == "silencer" then
                return true
            end
            local cls = att.ClassName and att.ClassName:lower() or ""
            if cls:find("silencer", 1, true) or cls:find("suppressor", 1, true) then
                return true
            end
        end
    end
    return false
end

function MWC_Stealth.GetWeaponSilence(weapon)
    if not IsValid(weapon) then return false, false, 0, 75 end
    local rev = weapon.m_StatRevision or 0
    local prim = weapon.Primary
    local snd = prim and prim.Sound or nil
    local pe = weapon.ParticleEffects
    local fx = pe and pe.MuzzleFlash or nil
    if weapon.m_StealthRev == rev and weapon.m_StealthSnd == snd and weapon.m_StealthFX == fx then
        return weapon.m_StealthSilenced, weapon.m_StealthIntegrated, weapon.m_StealthRange, weapon.m_StealthLvl
    end
    local silenced, integrated, range, lvl = false, false, 0, 75
    if isIntegratedSilencer(weapon) then
        silenced, integrated, range, lvl = true, true, INTEGRATED_HEAR_RANGE, INTEGRATED_SNDLVL
    elseif hasAttachableSilencer(weapon) then
        silenced, integrated, range, lvl = true, false, STANDARD_HEAR_RANGE, STANDARD_SNDLVL
    end
    weapon.m_StealthRev = rev
    weapon.m_StealthSnd = snd
    weapon.m_StealthFX = fx
    weapon.m_StealthSilenced = silenced
    weapon.m_StealthIntegrated = integrated
    weapon.m_StealthRange = range
    weapon.m_StealthLvl = lvl
    return silenced, integrated, range, lvl
end

hook.Add("EntityEmitSound", "MWC_StealthSoundLevel", function(data)
    local ent = data.Entity
    if not IsValid(ent) then return end

    local weapon
    if ent:IsWeapon() then
        weapon = ent
    elseif ent:IsPlayer() or ent:IsNPC() then
        weapon = ent:GetActiveWeapon()
    end
    if not IsValid(weapon) or not (weapon.IsMWCBase or weapons.IsBasedOn(weapon:GetClass(), "mwc_base")) then return end

    local silenced, _, _, sndLvl = MWC_Stealth.GetWeaponSilence(weapon)
    if not silenced then return end

    local snd = data.OriginalSoundName or data.SoundName or ""
    local prim = weapon.Primary
    local isFireSound = prim and (snd == prim.Sound or snd == prim.TrailingSound or snd == prim.AdsSound)
    if not isFireSound then
        local lower = snd:lower()
        isFireSound = lower:find("silenced", 1, true) ~= nil
            or lower:find("silencer", 1, true) ~= nil
            or lower:find("honeybadger", 1, true) ~= nil
    end
    if not isFireSound then return end

    if data.SoundLevel > sndLvl then
        data.SoundLevel = sndLvl
        return true
    end
end)

if CLIENT then return end

local function npcCanDirectlySee(npc, target)
    if not IsValid(npc) or not IsValid(target) then return false end
    local npcPos = npc:EyePos()
    local tgtPos = target:WorldSpaceCenter()
    local dx, dy, dz = tgtPos.x - npcPos.x, tgtPos.y - npcPos.y, tgtPos.z - npcPos.z
    local distSqr = dx * dx + dy * dy + dz * dz
    if distSqr > DIRECT_SIGHT_RANGE_SQR or distSqr <= 0 then return false end
    local aim = npc:GetAimVector()
    if (aim.x * dx + aim.y * dy + aim.z * dz) < 0.45 * math.sqrt(distSqr) then return false end
    return npc:Visible(target)
end

local function snapshotUnawareNPCs(attacker)
    local now = CurTime()
    if attacker.m_MWCStealthSnapTime == now and attacker.m_MWCStealthSnap then
        return attacker.m_MWCStealthSnap
    end
    local unaware = {}
    for _, ent in ents.Iterator() do
        if IsValid(ent) and ent:IsNPC() and ent ~= attacker and ent:GetEnemy() ~= attacker then
            unaware[#unaware + 1] = ent
        end
    end
    attacker.m_MWCStealthSnapTime = now
    attacker.m_MWCStealthSnap = unaware
    return unaware
end

local function suppressAlerts(unaware, attacker, hearRange, victimPos)
    if not IsValid(attacker) then return end
    local attPos = attacker:GetPos()
    local hearSqr = hearRange * hearRange

    local function scrub()
        if not IsValid(attacker) then return end
        for _, npc in ipairs(unaware) do
            if IsValid(npc) and npc:Health() > 0 then
                local npcPos = npc:GetPos()
                if npcPos:DistToSqr(attPos) > hearSqr and not npcCanDirectlySee(npc, attacker) then
                    npc:ClearEnemyMemory(attacker)
                    if npc:GetEnemy() == attacker then
                        npc:SetEnemy(NULL)
                        npc:ClearSchedule()
                        if victimPos and npcPos:DistToSqr(victimPos) <= BUDDY_ALERT_RANGE_SQR then
                            npc:SetNPCState(NPC_STATE_ALERT)
                        end
                    end
                end
            end
        end
    end

    -- Run next tick and 0.1s later to catch delayed Source squad memory sharing.
    timer.Simple(0, scrub)
    timer.Simple(0.1, scrub)
end

function MWC_Stealth.OnWeaponFired(attacker, weapon)
    if not IsValid(attacker) or not IsValid(weapon) then return end
    local silenced, _, hearRange = MWC_Stealth.GetWeaponSilence(weapon)
    if not silenced then return end

    local unaware = snapshotUnawareNPCs(attacker)
    if #unaware == 0 then return end
    suppressAlerts(unaware, attacker, hearRange, nil)
end

hook.Add("EntityTakeDamage", "MWC_StealthDamage", function(victim, dmginfo)
    if not IsValid(victim) or not victim:IsNPC() then return end
    local attacker = dmginfo:GetAttacker()
    if not IsValid(attacker) or not (attacker:IsPlayer() or attacker:IsNPC()) then return end

    local weapon = dmginfo:GetInflictor()
    if not IsValid(weapon) or not weapon:IsWeapon() then
        weapon = attacker:GetActiveWeapon()
    end
    if not IsValid(weapon) then return end

    local silenced, _, hearRange = MWC_Stealth.GetWeaponSilence(weapon)
    if not silenced then return end

    local unaware = snapshotUnawareNPCs(attacker)
    local victimPos = victim:GetPos()
    victim.m_MWCStealthKill = {
        attacker = attacker,
        hearRange = hearRange,
        unaware = unaware,
        pos = victimPos,
        time = CurTime()
    }
    suppressAlerts(unaware, attacker, hearRange, victimPos)
end)

hook.Add("OnNPCKilled", "MWC_StealthKill", function(victim, attacker)
    if not IsValid(victim) then return end
    local info = victim.m_MWCStealthKill
    if not info or CurTime() - info.time > 0.25 then return end
    victim.m_MWCStealthKill = nil
    suppressAlerts(info.unaware, info.attacker or attacker, info.hearRange, info.pos)
end)
