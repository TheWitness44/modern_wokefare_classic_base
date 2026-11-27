-- Weapon stat rows for the customize menu, and the before/after comparisons for attachments. Display only: nothing
-- here touches damage, random seeds or entities.
AddCSLuaFile()
require("mwc_ghosts_attachments")
require("mwc_penetration")
module("mwc_weapon_stats", package.seeall)

local INCHES_TO_METERS = 0.0254
local EPSILON = 1e-6
-- mg_base adds Cone.Increase * 10 to the hip cone per shot
local HIP_BLOOM_PER_SHOT = 10

local DAMAGE_SECTION = "Player damage: close / far"
local CONTROL_SECTION = "Control: standing, rested"
local BODY_ZONES = {
    {"Head", "Head", HITGROUP_HEAD}, {"Chest", "Upper torso", HITGROUP_CHEST},
    {"Stomach", "Lower torso", HITGROUP_STOMACH}
}
-- each limb pair is one row while both sides take the same damage (every IW table), else a row per side; the lower
-- halves (LowerArm, LowerLeg: mwc_hitreg.LowerLimb) show only for a gun whose location table splits its limbs
local LIMB_ZONES = {
    {Key = "Arms", Name = "Arms", SplitName = "Upper arms", Groups = {HITGROUP_LEFTARM, HITGROUP_RIGHTARM},
        Sides = {{"LeftArm", "Left arm"}, {"RightArm", "Right arm"}}},
    {Key = "LowerArms", Name = "Forearms and hands", Lower = "LowerArm", Groups = {HITGROUP_LEFTARM, HITGROUP_RIGHTARM},
        Sides = {{"LeftLowerArm", "Left forearm and hand"}, {"RightLowerArm", "Right forearm and hand"}}},
    {Key = "Legs", Name = "Legs", SplitName = "Thighs", Groups = {HITGROUP_LEFTLEG, HITGROUP_RIGHTLEG},
        Sides = {{"LeftLeg", "Left leg"}, {"RightLeg", "Right leg"}}},
    {Key = "LowerLegs", Name = "Calves and feet", Lower = "LowerLeg", Groups = {HITGROUP_LEFTLEG, HITGROUP_RIGHTLEG},
        Sides = {{"LeftLowerLeg", "Left calf and foot"}, {"RightLowerLeg", "Right calf and foot"}}}
}
local SPREADS = {{"Hip", "Hip spread"}, {"Ads", "ADS spread"}, {"Max", "Maximum spread"}}
local HANDLING = {
    {"Ads_In", "ADS in"}, {"Ads_Out", "ADS out"}, {"Sprint_Out", "Sprint to fire"}, {"Draw", "Draw"},
    {"Rechamber", "Bolt cycle"}
}
local LOOP_RELOADS = {
    {"Reload_Start", "Reload start"}, {"Reload_Loop", "Reload per insert"}, {"Reload_End", "Reload finish"}
}
local MAGAZINE_RELOADS = {{"Reload", "Tactical reload"}, {"Reload_Empty", "Empty reload"}}

local function convar(name, fallback)
    local cvar = GetConVar(name)
    return cvar and cvar:GetFloat() or fallback
end

local function number(value)
    if not isnumber(value) then return tostring(value or "N/A") end
    return (string.format("%.2f", value):gsub("0+$", ""):gsub("%.$", ""))
end

-- A value, or a list of values, with its unit
function Format(value, unit)
    if istable(value) then
        local parts = {}
        for i, v in ipairs(value) do parts[i] = number(v) end
        return table.concat(parts, " / ") .. (unit or "")
    end
    return number(value) .. (unit or "")
end

-- Health damage after the gamemode's own hit group scaling: the bullet callback cancels Source's head and limb
-- multipliers before applying IW's
local function locationMultiplier(bullet, group, lower)
    local locations = bullet.GhostsLocationDamage
    if locations then return lower and locations[lower] or locations[group] or locations[HITGROUP_GENERIC] or 1 end
    if group == HITGROUP_HEAD then return (bullet.HeadshotMultiplier or 1) * 2 end
    if group == HITGROUP_LEFTARM or group == HITGROUP_RIGHTARM then return 1 end
    if group == HITGROUP_LEFTLEG or group == HITGROUP_RIGHTLEG then return (bullet.LimbMultiplier or 1) * 0.75 end
    return bullet.TorsoMultiplier or 1
end

local function damageAt(bullet, meters, group, multiplier, lower)
    local distance = math.Clamp((meters - (bullet.DropOffStartRange or 0)) / bullet.EffectiveRange, 0, 1)
    local damage = Lerp(distance, bullet.Damage[1], bullet.Damage[2])
    return math.max(damage / (bullet.NumBullets or 1), 1) * locationMultiplier(bullet, group, lower) * (multiplier or 1)
end

-- Resolves inherited animation entries without the player's magazine or underbarrel state
local function animation(weapon, name, seen)
    seen = seen or {}
    if seen[name] then return end
    seen[name] = true
    local entry = weapon.Animations and weapon.Animations[name]
    if not entry or not entry.Base then return entry end
    local result = table.Copy(animation(weapon, entry.Base, seen) or {})
    for k, value in pairs(entry) do result[k] = value end
    return result
end

local function animationTime(weapon, name)
    local entry = animation(weapon, name)
    if not entry or not isnumber(entry.Length) or not isnumber(entry.Fps) or entry.Fps <= 0 then return end
    return entry.Length * 30 / entry.Fps
end

-- The stats describe the primary weapon, even while an underbarrel launcher is raised
local function usesGhosts(weapon)
    return mwc_hitreg.CanUse({Bullet = weapon.Bullet, Projectile = weapon.Projectile, Explosive = weapon.Explosive,
        HasFlag = function() return false end})
end

-- A view kick range as the angle each end throws the view: a kick v (deg/s) slowing at the centre speed travels
-- v^2 / 2 x centre speed (mwc_recoil)
local function kickPeaks(range, centerSpeed, scale)
    local peaks = {}
    for i, speed in ipairs(range) do
        speed = speed * scale
        peaks[i] = speed * math.abs(speed) / (2 * centerSpeed)
    end
    return peaks
end

-- Spread half-angle in degrees: Ghosts hitscan (capped at 80) and mg_base projectiles use cone * 5, mg_base's own
-- bullets treat a tenth of the cone as a tangent
local function spreadDegrees(weapon, cone, ghosts)
    if ghosts then return math.Clamp(cone * 5, 0, 80) end
    if weapon.Projectile then return cone * 5 end
    return math.deg(math.atan(cone * 0.1))
end

function Snapshot(weapon)
    local rows = {}
    local function add(key, name, value, unit, better, section)
        if value == nil then return end
        rows[#rows + 1] = {Key = key, Name = name, Value = value, Unit = unit or "", MoreIsBetter = better,
            Section = section or "Ballistics"}
    end

    local bullet, primary, projectile = weapon.Bullet, weapon.Primary or {}, weapon.Projectile
    local modifiers = weapon.GetStatPrimaryModifiers and weapon:GetStatPrimaryModifiers() or {}
    local pvp, pve = convar("mgbase_sv_pvpdamage", 1), convar("mgbase_sv_pvedamage", 1)
    local ghosts = usesGhosts(weapon)

    if bullet and bullet.Damage and not weapon.Explosive then
        local b = table.Copy(bullet)
        b.DropOffStartRange = (b.DropOffStartRange or 0) * (modifiers.Range or 1)
        b.EffectiveRange = b.EffectiveRange * (modifiers.Range or 1)
        local finish = b.DropOffStartRange + b.EffectiveRange
        local locations = b.GhostsLocationDamage
        local split = locations and (locations.LowerArm ~= nil or locations.LowerLeg ~= nil)
        local function damages(group, lower)
            return {damageAt(b, 0, group, pvp, lower), damageAt(b, finish, group, pvp, lower)}
        end
        for _, zone in ipairs(BODY_ZONES) do
            add(zone[1], zone[2], damages(zone[3]), "", true, DAMAGE_SECTION)
        end
        for _, limb in ipairs(LIMB_ZONES) do
            if split or not limb.Lower then
                local left, right = damages(limb.Groups[1], limb.Lower), damages(limb.Groups[2], limb.Lower)
                if left[1] == right[1] and left[2] == right[2] then
                    add(limb.Key, split and limb.SplitName or limb.Name, left, "", true, DAMAGE_SECTION)
                else
                    add(limb.Sides[1][1], limb.Sides[1][2], left, "", true, DAMAGE_SECTION)
                    add(limb.Sides[2][1], limb.Sides[2][2], right, "", true, DAMAGE_SECTION)
                end
            end
        end
        add("Pellets", "Pellets per shot", b.NumBullets or 1, "")
        add("FalloffStart", "Falloff starts", b.DropOffStartRange, " m", true)
        add("FalloffEnd", "Falloff ends", finish, " m", true)
        -- Bullet.Range limits how far a traced round travels, not the damage curve; physical rounds have their own
        -- lifetime instead
        if not projectile or ghosts then
            add("TraceRange", "Maximum bullet travel", b.Range and b.Range * convar("mgbase_sv_range", 1), " m", true)
        end
        add("StreakBonus", "Damage vs streaks bonus", ((b.GhostsStreakDamageMultiplier or 1) - 1) * 100, "%", true)
        -- MW2 / Ghosts / IW7 penetration (mwc_penetration): how much concrete and how much body a round gets through
        -- at full energy, the multiplier (FMJ, Armor Piercing, Deep Impact) included
        local concrete, flesh = mwc_penetration.StatDepths(weapon)
        add("PenetrationConcrete", "Penetration through concrete", concrete and concrete * INCHES_TO_METERS, " m", true)
        add("PenetrationFlesh", "Penetration through bodies", flesh and flesh * INCHES_TO_METERS, " m", true)
    elseif weapon.Explosive and bullet and bullet.Damage then
        -- the explosive entity decides blast and direct hit damage, so only the raw payload is shown
        local radius = weapon.Explosive.BlastRadius
        add("BlastDamage", "Blast payload (maximum)", bullet.Damage[1], "", true)
        add("BlastRadius", "Blast radius", radius and radius * INCHES_TO_METERS, " m", true)
    end

    local rpm = primary.RPM and primary.RPM / (modifiers.FireDelay or 1)
    add("RPM", "Cyclic fire rate", rpm, " RPM", true)
    local burst = primary.BurstRounds or 1
    if burst > 1 and rpm and rpm > 0 then
        local delay = primary.BurstDelay or 60 / rpm
        add("BurstRounds", "Rounds per burst", burst, "")
        add("BurstDelay", "Delay after burst", delay, " s", false)
        add("BurstRPM", "Rate including burst delay", 60 * burst / ((burst - 1) * 60 / rpm + delay), " RPM", true)
    end
    local clip = primary.ClipSize
    add("ClipSize", "Magazine capacity", clip and (clip < 0 and "Reserve-fed" or clip), "", true)
    if weapon.CanChamberRound then add("Chamber", "Additional chambered round", 1, "") end
    local speed = projectile and projectile.Speed
    add("ProjectileSpeed", "Projectile launch speed", speed and speed * INCHES_TO_METERS, " m/s", true)

    local cone, recoil = weapon.Cone or {}, weapon.Recoil or {}
    local accuracy = convar("mgbase_sv_accuracy", 1)
    local iw = weapon.IWSpread
    if accuracy > 0 and iw then
        -- IW's hip spread (mwc_spread), standing: its range, the aimed floor and one shot's bloom
        local min, max = iw.Stand[1] / accuracy, iw.Stand[2] / accuracy
        add("HipSpread", "Hip spread (half-angle)", min, " deg", false, CONTROL_SECTION)
        add("AdsSpread", "ADS spread (half-angle)", (iw.Ads or 0) / accuracy, " deg", false, CONTROL_SECTION)
        add("MaxSpread", "Maximum spread (half-angle)", max, " deg", false, CONTROL_SECTION)
        add("Bloom", "Hip spread after first shot", math.min(min + iw.FireAdd * (max - min), max), " deg", false,
            CONTROL_SECTION)
    elseif accuracy > 0 then
        for _, spread in ipairs(SPREADS) do
            local value = cone[spread[1]]
            if value then
                add(spread[1] .. "Spread", spread[2] .. " (half-angle)", spreadDegrees(weapon, value / accuracy, ghosts),
                    " deg", false, CONTROL_SECTION)
            end
        end
        if cone.Hip and cone.Increase and cone.Max then
            local bloom = math.min(cone.Hip / accuracy + cone.Increase * HIP_BLOOM_PER_SHOT, cone.Max / accuracy)
            add("Bloom", "Hip spread after first shot", spreadDegrees(weapon, bloom, ghosts), " deg", false,
                CONTROL_SECTION)
        end
    end
    -- the menu's recoil rows are the aimed kick, or the hip one on guns that can't aim
    local viewKick, recoilScale = recoil.ViewKick, convar("mgbase_sv_recoil", 1)
    if viewKick then
        local kicks = {{"", viewKick.Ads and "Aimed view kick" or "View kick", viewKick.Ads or viewKick.Hip}}
        if viewKick.Ads then kicks[2] = {"Hip", "Hip view kick", viewKick.Hip} end
        for _, kick in ipairs(kicks) do
            local prefix, name, state = kick[1], kick[2], kick[3]
            add(prefix .. "VerticalRecoil", name .. ", vertical (per shot, up positive)",
                kickPeaks(state.Pitch, state.CenterSpeed, recoilScale), " deg", false, CONTROL_SECTION)
            add(prefix .. "HorizontalRecoil", name .. ", horizontal (per shot, left positive)",
                kickPeaks(state.Yaw, state.CenterSpeed, recoilScale), " deg", false, CONTROL_SECTION)
        end
    end
    -- IW's aimed idle sway (mwc_breath): the aimed amount in degrees; MW Base's scale on other guns
    local idle = weapon.IWIdle
    if idle then
        add("IdleSway", "Idle sway, aimed", idle.Ads.Amount * 0.01 * (weapon.Zoom.IdleSway or 1), " deg", false,
            CONTROL_SECTION)
    else
        add("IdleSway", "Idle sway scale", weapon.Zoom and weapon.Zoom.IdleSway, "x", false, CONTROL_SECTION)
    end

    -- tactical and empty reloads are shown separately
    local reloads = animation(weapon, "Reload_Loop") and LOOP_RELOADS or MAGAZINE_RELOADS
    for _, list in ipairs({HANDLING, reloads}) do
        for _, pair in ipairs(list) do
            add(pair[1], pair[2], animationTime(weapon, pair[1]), " s", false, "Handling")
        end
    end
    add("MoveSpeed", "Movement speed multiplier", (weapon.MoveSpeedMultiplier or 1) * 100, "%", true, "Handling")
    -- IW's walk while aiming (mwc_weapon_movespeed): 0.4 x the gun's adsMoveSpeedScale
    local adsSpeed = weapon.GetAdsMoveSpeedMultiplier and weapon:GetAdsMoveSpeedMultiplier()
        or weapon.AdsMoveSpeedMultiplier
    add("AdsMoveSpeed", "Movement speed aiming", adsSpeed and adsSpeed * 40, "%", true, "Handling")

    return {Rows = rows, Context = modifiers.Label or "Primary weapon",
        Note = "Unarmored players; damage per pellet; no penetration",
        Scaling = "Player damage x" .. number(pvp) .. " | NPC damage x" .. number(pve)}
end

local function attachmentCopy(weapon, name, index)
    local att = table.Copy(weapon:GetStoredAttachment(name))
    att.ClassName, att.Index = name, index
    return att
end

-- Attachment previews rebuild only the stat tables, in the gun's own order. Init and PostProcess are never called:
-- they can create models, play sounds or give ammo.
function Preview(weapon, replacement, defaults)
    local p = {}
    weapon:DeepObjectCopy(weapons.Get(weapon:GetClass()), p)
    -- weapons.Get leaves a BaseClass key in every table it merges with the base class's one (a Pack-a-Punch class
    -- has its own Customization over its original gun's): strip them, as BuildCustomizedGun does, so only slots
    -- are walked
    if p.Customization then clearBaseClass(p.Customization) end
    local selected, slot = {}, nil
    local inUse = weapon:GetAllAttachmentsInUse()
    for index, choices in pairs(p.Customization or {}) do
        local live = inUse[index]
        local name = defaults and choices[1] or live and live.ClassName or choices[1]
        if weapon:GetStoredAttachment(name) then
            local position = 1
            for i, choice in ipairs(choices) do
                if choice == name then position = i end
                if replacement and choice == replacement.ClassName then slot = index end
            end
            selected[index] = attachmentCopy(weapon, name, position)
        end
    end
    if replacement and slot then selected[slot] = table.Copy(replacement) end

    p.GetClass = function() return weapon:GetClass() end
    p.GetAllAttachmentsInUse = function() return selected end
    p.GetOwner = function() return weapon:GetOwner() end
    p.GetAslt = function() return weapon.GetAslt and weapon:GetAslt() or false end
    p.HasFlag = function(_, flag) return weapon:HasFlag(flag) end
    local mode = weapon:GetFiremode()
    p.GetFiremode = function() return mode end
    p.SetFiremode = function(_, value) mode = value end

    -- a blocked pick falls back to the slot's default
    for index, att in pairs(selected) do
        if not mwc_ghosts_attachments.IsAllowed(p, att) or weapon.GetBlockerAttachment(p, att) then
            selected[index] = attachmentCopy(weapon, p.Customization[index][1], 1)
        end
    end
    for _, att in pairs(selected) do
        if att.Stats then att:Stats(p) end
    end
    mwc_ghosts_attachments.ApplyFinalStats(p)
    mwc_ghosts_attachments.ConfigureFireControl(p)
    local firemode = p.Firemodes and (p.Firemodes[mode] or p.Firemodes[1])
    if firemode and firemode.OnSet then firemode.OnSet(p) end
    return p
end

local function equal(a, b)
    if istable(a) and istable(b) then
        if #a ~= #b then return false end
        for i, value in ipairs(a) do
            if not equal(value, b[i]) then return false end
        end
        return true
    end
    if isnumber(a) and isnumber(b) then return math.abs(a - b) < EPSILON end
    return a == b
end

-- Whether a stat change is an improvement: nil when unchanged, unrated, or (for value pairs) a mixed tradeoff
function Better(before, after, more)
    if more == nil then return nil end
    if istable(before) and istable(after) then
        local up, down = false, false
        for i, value in ipairs(before) do
            local delta = math.abs(after[i]) - math.abs(value)
            up = up or delta > EPSILON
            down = down or delta < -EPSILON
        end
        if up == down then return nil end
        return more and up or not more and down
    end
    if not isnumber(before) or not isnumber(after) or equal(before, after) then return nil end
    return more and after > before or not more and after < before
end

-- The stat rows an attachment changes: from the current build to the build with it, or for an equipped attachment,
-- from the slot's default to the current build
function AttachmentChanges(weapon, attachment, snapshot)
    snapshot = snapshot or Snapshot
    local equippedSlot
    for slot, att in pairs(weapon:GetAllAttachmentsInUse()) do
        if att.ClassName == attachment.ClassName then equippedSlot = slot end
    end

    local old, new, context
    if equippedSlot then
        old = Preview(weapon, attachmentCopy(weapon, weapon.Customization[equippedSlot][1], 1))
        new, context = weapon, "Default in this slot -> equipped build"
    else
        if not weapon:IsAttachmentAllowed(attachment) then return {}, "Blocked by this loadout" end
        old, new, context = weapon, Preview(weapon, attachment), "Current build -> with attachment"
    end

    local originals, changes = {}, {}
    for _, row in ipairs(snapshot(old).Rows) do originals[row.Key] = row end
    for _, row in ipairs(snapshot(new).Rows) do
        local before = originals[row.Key]
        if not before or not equal(before.Value, row.Value) then
            changes[#changes + 1] = {Name = row.Name, CurrentText = Format(row.Value, row.Unit),
                OriginalText = before and Format(before.Value, before.Unit) or "N/A",
                Positive = before and Better(before.Value, row.Value, row.MoreIsBetter)}
        end
        originals[row.Key] = nil
    end
    for _, row in pairs(originals) do
        changes[#changes + 1] = {Name = row.Name, OriginalText = Format(row.Value, row.Unit), CurrentText = "N/A"}
    end
    return changes, context
end
