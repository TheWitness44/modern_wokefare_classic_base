-- The Ghosts attachment library the pack's guns share. A gun declares its game, Ghosts weapon class, mounts and
-- allowed families with ConfigureWeapon; each shared attachment then takes its stats from its IW6 record
-- (data_static/mwc_ghosts/attachments.json), resolved to the variant Ghosts uses on that weapon class. Where an
-- attachment comes from (SourceGame) and whether its animations fit a gun are separate questions.
AddCSLuaFile()
require("mwc_recoil")
require("mwc_spread")
require("mwc_breath")
require("mwc_sight_mounts")
module("mwc_ghosts_attachments", package.seeall)

local source = file.Read("data_static/mwc_ghosts/attachments.json", "GAME")
local records = source and util.JSONToTable(source) or {}

-- the record Ghosts uses for a family on each weapon class
local VARIANTS = {
    smg = {firetypeburst = "firetypeburstlight", firetypesingle = "firetypesinglelight", acog = "acogsmg",
        reflex = "reflexsmg", eotech = "eotechsmg", thermal = "thermalsmg"},
    lmg = {reflex = "reflexlmg", eotech = "eotechlmg"},
    dmr = {firetypeburst = "firetypeburstdmr", silencer = "silencer03", barrelrange = "barrelrange03",
        flashsuppress = "flashsuppress03"},
    sniper = {acog = "acogsniper", thermal = "thermalsniper", silencer = "silencer03sniper",
        flashsuppress = "flashsuppress03"},
    shotgun = {reflex = "reflexshotgun", eotech = "eotechshotgun", silencer = "silencer03",
        barrelrange = "barrelrange03", flashsuppress = "flashsuppress03"},
    pistol = {acog = "acogpistol", silencer = "silencer02", barrelrange = "barrelrange02",
        flashsuppress = "flashsuppress02"}
}

local MIN_SCOPE_MAGNIFICATION = 3
local ZOOM_STAGE_TIME = 0.167
-- Ghosts' default cg_fov, which its ADS FOVs are relative to
local DEFAULT_FOV = 65
local BURST_DELAY = 0.2
local PLAYER_HEALTH = 100

local function resolve(weapon, family)
    local overrides = weapon.GhostsAttachmentVariants or {}
    local class = VARIANTS[weapon.GhostsAttachmentClass] or {}
    return overrides[family] or class[family] or family
end

local function findSlot(weapon, category)
    for _, slot in ipairs(weapon.Customization) do
        if slot[1] == category then return slot end
    end
end

-- an attachment is offered only while its class is loaded: the content packs (Ghosts, Infinite Warfare, MW3)
-- bring their own, and the rows below name them all
local function loaded(name)
    return MWC_ATTS == nil or MWC_ATTS[name] ~= nil
end

local function append(list, name)
    if not table.HasValue(list, name) then list[#list + 1] = name end
end

local OPTICS

-- the OPTICS rows whose attachment is loaded
local function loadedOptics()
    local rows = {}
    for _, optic in ipairs(OPTICS) do
        if loaded(optic[1]) then rows[#rows + 1] = optic end
    end
    return rows
end

-- Variable zoom

-- Reads the equipped slots rather than GetSight(): BuildCustomizedGun clears its cached reticle before it validates
-- the loadout. This also catches a switch to a 1x sight or a hybrid.
local function eligibleZoomScope(weapon)
    for _, sight in pairs(weapon:GetAllAttachmentsInUse() or {}) do
        -- a hybrid's aim mode key flips its sight, so it takes no zoom stages
        if sight.Reticle and not sight.ReticleHybrid and isnumber(sight.Magnification)
            and sight.Magnification >= MIN_SCOPE_MAGNIFICATION then
            return sight
        end
    end
end

-- Above 6x the stages are IW6's sniper FOVs; 3-6x optics drop by 2x
local function variableZoomRecipe(magnification)
    if not isnumber(magnification) or magnification < MIN_SCOPE_MAGNIFICATION then return end
    if magnification > 6 then return {FOVs = {25, 15, 8}, Time = ZOOM_STAGE_TIME} end
    return {Magnifications = {magnification, magnification - 2}, Time = ZOOM_STAGE_TIME}
end

function VariableZoomFOV(zoom, level, baseFov)
    local levels = zoom.FOVs or zoom.Magnifications
    local value = levels[(level % #levels) + 1]
    if zoom.FOVs then return value end
    -- angular magnification: 1x is the player's normal FOV, whatever the aspect ratio or preference, and dividing
    -- degrees wouldn't give a true zoom
    return math.deg(2 * math.atan(math.tan(math.rad(baseFov * 0.5)) / value))
end

-- The variable lens (an attachment of its own) gives the equipped 3x+ scope zoom stages: native sniper scopes bring
-- their Ghosts FOVs, other optics use the magnification recipe
function ConfigureVariableZoom(weapon)
    weapon.m_GhostsVariableZoom = nil
    local sight = eligibleZoomScope(weapon)
    if not sight then return end
    for _, attachment in pairs(weapon:GetAllAttachmentsInUse()) do
        if attachment.GhostsVariableLens then
            weapon.m_GhostsVariableZoom = sight.GhostsVariableZoomFOVs
                and {FOVs = table.Copy(sight.GhostsVariableZoomFOVs), Time = ZOOM_STAGE_TIME}
                or variableZoomRecipe(sight.Magnification)
            return
        end
    end
end

-- Compatibility

-- families whose attachments bring their own animations, so they only fit guns from their own game
local ANIMATED_FAMILIES = {gl = true, glarx160 = true, shotgun = true}

function IsAllowed(weapon, attachment)
    if attachment.GhostsVariableLens then return eligibleZoomScope(weapon) ~= nil end
    local family = attachment.GhostsFamily
    local record = family and records[resolve(weapon, family)]
    local parameters = record and record.parameters
    -- a hybrid that flips itself (its model's own hinge, the gun's tilt in Lua: mwc_hybrid_tilt) needs no gun clips
    local hybrid = parameters and parameters.adsOverlay and parameters.adsOverlay.hybridToggle
        and not (parameters.sight and parameters.sight.canVariableZoom)
        and not (attachment.ReticleHybrid and attachment.ReticleHybrid.ToggleTilt)
    local animated = attachment.GameExclusive or ANIMATED_FAMILIES[family] or hybrid
    if animated and (not attachment.SourceGame or attachment.SourceGame ~= weapon.SourceGame) then return false end
    if not attachment.GhostsShared then return true end

    local families = weapon.GhostsAttachmentFamilies
    if not families or not families[family] then return false end
    local mount = attachment.GhostsMount
    if mount == "optic" then
        return weapon.UniversalSightMounts and weapon.UniversalSightMounts[attachment.ClassName] ~= nil
    end
    if mount == "grip" and weapon.GhostsGripHidden then return true end
    if mount then return weapon.GhostsAttachmentMounts and weapon.GhostsAttachmentMounts[mount] ~= nil end
    return true
end

-- Stats

local CHROME_LINED_DAMAGE, SEMI_AUTO_DAMAGE, BURST_DAMAGE = 1.2, 1.5, 1.1
-- a DMR on full auto does this close-range damage to every body zone; another gun on full auto, its damage times the
-- conversion record's body multiplier
local DMR_AUTO_DAMAGE = 40
local FULL_AUTO_DAMAGE = 0.9
-- the IA-2's full auto goes from 545 to 615 RPM; other DMRs get the same proportional increase
local DMR_AUTO_RPM = 615 / 545
local DMR_AUTO_RECOIL, DMR_BURST_RECOIL = 1.2, 1.1
local FLASH_SUPPRESSOR_HORIZONTAL = 0.9
-- the ADS viewmodel FOV multiplier for magnified optics and for other sights
local OPTIC_VIEWMODEL_FOV, SIGHT_VIEWMODEL_FOV = 0.55, 0.85
local XMAGS_ADS_SPEED = 0.88
local FMJ_STREAK_DAMAGE = 1.05
-- IW6's perk_bulletPenetrationMultiplier
local FMJ_PENETRATION = 2

-- a record value of 0 or nil means unchanged
local function scale(value) return isnumber(value) and value ~= 0 and value or 1 end

-- Damage effects scale the base damage, keeping the gun's hit-zone ratios; they never swap its head multiplier for the
-- record's location table
local function scaleDamage(weapon, multiplier)
    for i, damage in ipairs(weapon.Bullet.Damage) do
        weapon.Bullet.Damage[i] = damage * multiplier
    end
end

local function applyDamageEffect(family, weapon)
    local bullet = weapon.Bullet
    if family == "barrelbored" then
        scaleDamage(weapon, CHROME_LINED_DAMAGE)
    elseif family == "firetypeauto" and weapon.GhostsAttachmentClass == "dmr" then
        -- calibrated against the untouched profile, so Chrome Lined stacks in either slot order
        scaleDamage(weapon, weapon.GhostsFullAutoDamageScale or DMR_AUTO_DAMAGE / bullet.Damage[1])
        local groups = bullet.GhostsLocationDamage
        local head = groups and groups[HITGROUP_HEAD] or (bullet.HeadshotMultiplier or 1) * 2
        bullet.GhostsLocationDamage = {
            [HITGROUP_GENERIC] = 1, [HITGROUP_HEAD] = head,
            [HITGROUP_CHEST] = 1, [HITGROUP_STOMACH] = 1,
            [HITGROUP_LEFTARM] = 1, [HITGROUP_RIGHTARM] = 1,
            [HITGROUP_LEFTLEG] = 1, [HITGROUP_RIGHTLEG] = 1
        }
    elseif family == "firetypeauto" then
        -- any other gun made full-auto takes the conversion's body damage (its location table's 0.9) on its own hit
        -- table, head ratio kept: the M16's 37 to a 4-shot kill (USER 2026-10-20; the whole table had stacked its head)
        scaleDamage(weapon, FULL_AUTO_DAMAGE)
    elseif family == "firetypesingle" and (weapon.Primary.Automatic or (weapon.Primary.BurstRounds or 1) > 1) then
        -- a full-auto or burst gun made semi-automatic (USER 2026-10-19: the M16's burst counts)
        scaleDamage(weapon, SEMI_AUTO_DAMAGE)
    elseif family == "firetypeburst" and weapon.GhostsAttachmentClass ~= "dmr" and weapon.Primary.Automatic then
        -- the bonus mustn't take a gun whose torso hit needs three shots across the two-shot line; one scale for the
        -- whole falloff curve, so damage never rises with distance
        local groups = bullet.GhostsLocationDamage
        local torso = groups and math.max(groups[HITGROUP_CHEST] or 1, groups[HITGROUP_STOMACH] or 1)
            or bullet.TorsoMultiplier or 1
        local high = bullet.Damage[1] * torso
        local multiplier = BURST_DAMAGE
        if high >= PLAYER_HEALTH / 3 and high < PLAYER_HEALTH / 2 then
            multiplier = math.min(multiplier, (PLAYER_HEALTH / 2 - 1) / high)
        end
        scaleDamage(weapon, math.max(multiplier, 1))
    end
end

local function applySilencer(weapon)
    local class = weapon.GhostsAttachmentClass
    local soundClass = weapon.GhostsSuppressedSoundClass or (class == "sniper" or class == "dmr") and class or "ar"
    -- a gun with its own game's suppressed shot (SWEP.SuppressedSound, SuppressedTrailingSound) keeps it
    weapon.Primary.Sound = weapon.SuppressedSound or "mwc_ghosts_attachment.silenced_" .. soundClass
    weapon.Primary.AdsSound = weapon.Primary.Sound
    weapon.Primary.TrailingSound = weapon.SuppressedTrailingSound or "mwc_ghosts_attachment.mechanical_" .. soundClass
    weapon.ParticleEffects.MuzzleFlash = weapon.ParticleEffects.MuzzleFlash_Suppressed
end
-- MW2's silencer (mwc_iw4_attachments) silences the same way
ApplySilencer = applySilencer

-- each lower limb's hit group, for a gun profile that doesn't split the limb
local LOWER_LIMB_GROUPS = {LowerArm = HITGROUP_LEFTARM, LowerLeg = HITGROUP_LEFTLEG}

function ApplyStats(attachment, weapon)
    local family = attachment.GhostsFamily
    local record = records[resolve(weapon, family)]
    if not record then return end
    local h, p = record.header, record.parameters
    local bullet, zoom = weapon.Bullet, weapon.Zoom
    local dmr = weapon.GhostsAttachmentClass == "dmr"
    local dmrBurst = family == "firetypeburst" and dmr
    local dmrAuto = family == "firetypeauto" and dmr
    -- these set their own damage, which the record's location table mustn't replace. Full auto's table is a DMR
    -- conversion's (head 1.4, the rest 0.9): a DMR gets its own flat one (applyDamageEffect), any other gun keeps its
    -- own (on top of an MW2 profile it multiplied the M16's 1.4 head to 1.96)
    local ownDamage = family == "barrelbored" or family == "firetypesingle" or family == "firetypeburst"
        or family == "firetypeauto"
    applyDamageEffect(family, weapon)

    -- a DMR burst keeps its whole damage curve, falloff distances included
    if not dmrBurst then
        bullet.DropOffStartRange = bullet.DropOffStartRange * scale(h.damageScale)
        bullet.EffectiveRange = bullet.EffectiveRange * scale(h.damageScaleMin)
    end
    if h.ammunitionScale and h.ammunitionScale > 0 then
        weapon.Primary.ClipSize = math.floor(weapon.Primary.ClipSize * h.ammunitionScale)
    end
    weapon.Primary.RPM = weapon.Primary.RPM * (dmrAuto and DMR_AUTO_RPM or 1 / scale(h.fireTimersScale))

    mwc_recoil.ScaleViewKick(weapon,
        dmrAuto and DMR_AUTO_RECOIL or dmrBurst and DMR_BURST_RECOIL or scale(h.viewKickScale))
    if family == "flashsuppress" then mwc_recoil.ScaleViewKick(weapon, 1, FLASH_SUPPRESSOR_HORIZONTAL) end
    if weapon.IWIdle then
        mwc_breath.ScaleAds(weapon.IWIdle, scale(h.idleSettingsScale))
    else
        zoom.IdleSway = zoom.IdleSway * scale(h.idleSettingsScale)
    end
    for _, key in ipairs({"Hip", "Max", "Increase"}) do
        weapon.Cone[key] = weapon.Cone[key] * scale(h.hipSpreadScale)
    end
    if weapon.IWSpread then mwc_spread.Scale(weapon.IWSpread, scale(h.hipSpreadScale)) end

    if attachment.GhostsMount == "optic" then
        local ads = p.adsSettingsMain or p.adsSettings
        if ads then
            for anim, seconds in pairs({Ads_In = ads.adsTransInTime, Ads_Out = ads.adsTransOutTime}) do
                local entry = weapon.Animations[anim]
                if entry and seconds and seconds > 0 then entry.Fps = 30 * entry.Length / seconds end
            end
            zoom.GhostsADSFOV = ads.adsZoomFov
            zoom.FovMultiplier = ads.adsZoomFov / DEFAULT_FOV
            zoom.AdsViewBobMult = ads.adsViewBobMult
            weapon.Cone.Ads = ads.adsSpread
            if weapon.IWSpread then weapon.IWSpread.Ads = ads.adsSpread end
            if p.sight then zoom.CanHoldBreath = p.sight.canHoldBreath end
            -- a hybrid's flipped sight (the thermal hybrid's red dot) has its own FOV: adsSettings beside the main
            -- sight's adsSettingsMain, blended by the aim mode in mg_base's cl_calcview
            local overlay = p.adsOverlay
            if overlay and overlay.hybridToggle and p.adsSettingsMain and p.adsSettings then
                zoom.GhostsADSFOVAlt = p.adsSettings.adsZoomFov
            end
        end
        zoom.ViewModelFovMultiplier = attachment.ViewModelFovMultiplier
            or (attachment.Optic and OPTIC_VIEWMODEL_FOV or SIGHT_VIEWMODEL_FOV)
    end

    -- an MW2 gun keeps its own MW2 hit table under every Ghosts attachment (USER 2026-10-19): a record's table is
    -- Ghosts' whole one, and multiplied onto MW2's it raised the sniper silencer's head 1.1 to the Barrett's 2.2
    local keepsMW2Table = weapon.SourceGame == "iw4" and weapon.GhostsRelativeLocationDamage ~= nil
    if p.locationDamage and not ownDamage and not keepsMW2Table then
        -- Source has fewer hit groups than IW6: each group gets an explicit value, and BulletCallbackInternal cancels
        -- Source's stock multipliers
        local l = p.locationDamage
        bullet.GhostsLocationDamage = {
            [HITGROUP_GENERIC] = l.locNone, [HITGROUP_HEAD] = l.locHead,
            [HITGROUP_CHEST] = l.locTorsoUpper, [HITGROUP_STOMACH] = l.locTorsoLower,
            [HITGROUP_LEFTARM] = l.locLeftArmUpper, [HITGROUP_RIGHTARM] = l.locRightArmUpper,
            [HITGROUP_LEFTLEG] = l.locLeftLegUpper, [HITGROUP_RIGHTLEG] = l.locRightLegUpper,
            -- the forearms and hands, calves and feet (mwc_hitreg.LowerLimb)
            LowerArm = l.locLeftArmLower or l.locLeftArmUpper, LowerLeg = l.locLeftLegLower or l.locLeftLegUpper
        }
        -- a gun with its own hit-zone profile keeps it: the record's multipliers act on that profile (a profile
        -- without lower limbs gives them its arms' and legs')
        local relative = weapon.GhostsRelativeLocationDamage
        if relative then
            for group, multiplier in pairs(bullet.GhostsLocationDamage) do
                local own = relative[group] or relative[LOWER_LIMB_GROUPS[group]] or 1
                bullet.GhostsLocationDamage[group] = multiplier * own
            end
        end
    end

    if family == "xmags" then
        zoom.GhostsADSSpeedMultiplier = (zoom.GhostsADSSpeedMultiplier or 1) * XMAGS_ADS_SPEED
    elseif family == "fmj" then
        bullet.GhostsStreakDamageMultiplier = (bullet.GhostsStreakDamageMultiplier or 1) * FMJ_STREAK_DAMAGE
        bullet.GhostsPenetrationMultiplier = (bullet.GhostsPenetrationMultiplier or 1) * FMJ_PENETRATION
    elseif family == "flashsuppress" then
        weapon.GhostsHideMuzzleFlash = true
    elseif family == "silencer" then
        applySilencer(weapon)
    end
end

-- Runs once on the freshly rebuilt stats, after every attachment has set its timing, so the magazine's ADS penalty
-- doesn't depend on the optic's slot order. GhostsADSOutSpeedMultiplier does the same for the way out (IW7's
-- Quickdraw speeds up both).
function ApplyFinalStats(weapon)
    local zoom = weapon.Zoom
    local multipliers = {ads_in = zoom and zoom.GhostsADSSpeedMultiplier or 1,
        ads_out = zoom and zoom.GhostsADSOutSpeedMultiplier or 1}
    if multipliers.ads_in == 1 and multipliers.ads_out == 1 then return end
    for name, animation in pairs(weapon.Animations) do
        name = string.lower(name)
        for prefix, multiplier in pairs(multipliers) do
            -- entries without an Fps of their own inherit the already scaled base animation
            if multiplier ~= 1 and (name == prefix or string.sub(name, 1, #prefix + 1) == prefix .. "_")
                and animation.Fps then
                animation.Fps = animation.Fps * multiplier
            end
        end
    end
end

local FIRE_FAMILIES = {firetypeburst = true, firetypesingle = true, firetypeauto = true}

-- A fire-type attachment replaces the gun's fire modes with its IW6 fireType: 0 automatic, 2-4 a burst of that many
-- rounds, anything else semi-automatic. A gun's own conversion kit (an attachment with a Firemodes list, such as the
-- Widowmaker's) brings its modes instead.
function ConfigureFireControl(weapon)
    if not weapon.GhostsAttachmentClass then return end
    weapon.Firemodes = table.Copy(weapons.GetStored(weapon:GetClass()).Firemodes)
    for _, attachment in pairs(weapon:GetAllAttachmentsInUse()) do
        if attachment.Firemodes then
            weapon.Firemodes = table.Copy(attachment.Firemodes)
            if weapon:GetFiremode() ~= 1 then weapon:SetFiremode(1) end
            return
        end
        local family = attachment.GhostsFamily
        if not FIRE_FAMILIES[family] then continue end
        local record = records[resolve(weapon, family)]
        local ammo = record and record.parameters.ammogeneral
        if not ammo then return end
        local fireType = ammo.fireType
        local auto = fireType == 0
        local burst = fireType >= 2 and fireType <= 4 and fireType or 1
        local name = auto and "Automatic" or burst > 1 and burst .. "-Round Burst" or "Semi-Automatic"
        weapon.Firemodes = {{Name = name, OnSet = function(self)
            self.Primary.Automatic = auto
            self.Primary.BurstRounds = burst
            self.Primary.BurstDelay = burst > 1 and BURST_DELAY or 0
            return auto and "Firemode_Auto" or "Firemode_Semi"
        end}}
        if weapon:GetFiremode() ~= 1 then weapon:SetFiremode(1) end
        return
    end
end

-- Animations

-- A gun's clips for its Ghosts attachments: SWEP.GhostsAnimationSets maps a family (or "family+family", as IW6's
-- anim overrides pair two attachments) to animations that replace the gun's own while it's fitted. The pairs go on
-- after the single families. Runs on every rebuild, after the stats.
function ConfigureAnimations(weapon)
    local sets = weapon.GhostsAnimationSets
    if not sets then return end
    local equipped = {}
    for _, attachment in pairs(weapon:GetAllAttachmentsInUse()) do
        if attachment.GhostsFamily then equipped[attachment.GhostsFamily] = true end
    end
    local pairsToApply = {}
    for key, set in SortedPairs(sets) do
        local first, second = string.match(key, "^([^+]+)%+([^+]+)$")
        if first then
            if equipped[first] and equipped[second] then pairsToApply[#pairsToApply + 1] = set end
        elseif equipped[key] then
            for name, animation in pairs(set) do weapon.Animations[name] = table.Copy(animation) end
        end
    end
    for _, set in ipairs(pairsToApply) do
        for name, animation in pairs(set) do weapon.Animations[name] = table.Copy(animation) end
    end
end

-- Mounts

local function initMount(attachment, weapon)
    local hiddenGrip = attachment.GhostsMount == "grip" and weapon.GhostsGripHidden
    -- an explicit flag: BuildCustomizedGun inherits nil fields from the class again, which would bring back a hidden
    -- variant's Model = nil
    attachment.GhostsHiddenModel = hiddenGrip or false
    if hiddenGrip then return end
    -- a gun's mount for this very attachment (GhostsAttachmentMounts[class]) wins over the one for its kind
    local mounts = weapon.GhostsAttachmentMounts
    local sightMount = attachment.GhostsMount == "optic" and mwc_sight_mounts.Find(weapon, attachment)
    local mount = sightMount or mounts and (mounts[attachment.ClassName] or mounts[attachment.GhostsMount])
    if not mount then return end
    if attachment.GhostsModels then
        attachment.Model = attachment.GhostsModels[weapon.GhostsAttachmentClass] or attachment.Model
    end
    -- {Bonemerge = true}: the gun carries the attachment's own tag (an MW2 gun's tag_silencer for MW2's silencer)
    if mount.Bonemerge then return end
    -- mg_base has already applied a sight's own row
    if not sightMount then mwc_sight_mounts.Apply(attachment, mount) end
    if mount.GripPose then weapon:SetGripPoseParameter(mount.GripPose) end
end

-- Makes an attachment file a shared Ghosts attachment on top of its mg_base base (set ATTACHMENT.Base first): the
-- gun's mount places it, and its IW6 record supplies its stats. Optics take their fit from the mount too, so their
-- automatic alignment is off.
function MakeShared(attachment, family, mount)
    attachment.SourceGame = "iw6"
    attachment.GhostsShared = true
    attachment.GhostsFamily = family
    attachment.GhostsMount = mount
    attachment.Bodygroups = {}
    attachment.AttachmentBodygroups = {}
    if mount == "optic" then attachment.AimPos = Vector() end

    local BaseClass = MWC_GetAttachmentBaseClass(attachment.Base)
    function attachment:Init(weapon)
        initMount(self, weapon)
        BaseClass.Init(self, weapon)
    end
    function attachment:Stats(weapon)
        ApplyStats(self, weapon)
    end
end

-- The Ghosts optics, placed from the CQT mount each gun already has: {attachment, family, reticle X, reticle Z,
-- eye-relief addition, INNER clamp contact height, and optionally how far along the rail from the CQT's origin}. The
-- low side jaws reach below the rail crown, so their lowest point isn't the seat. A pack's rows only count while its
-- attachment is loaded (loadedOptics).
OPTICS = {
    {"att_ghosts_reflex", "reflex", 1.449769, 1.630898, 4, 0.25987},
    {"att_ghosts_eotech", "eotech", -1.254787, 1.292878, 4, 0.08},
    {"att_ghosts_acog", "acog", -2.2875, 1.388158, 3, 0.20615},
    -- the thermal hybrid: Ghosts' only thermal model (the sniper and marksman thermal is the same mesh), so the old
    -- fixed thermal scope's fit
    {"att_ghosts_thermal_hybrid", "thermal", -1.330736, 1.540247, 3, 0.2951},
    -- two units closer to the eye at ADS; the rail placement is separate
    {"att_ghosts_variable_zoom", "l115a3vzscope", -6.084447, 0.00187, 2, -1.2447},
    -- MW2's thermal (att_iw4_thermal: the pack's own, no IW6 family): its display is the reticle, the eye 4 behind it
    -- as for the pack's scopes, its origin 0.0167 under the rail's crown as MW2 seats it on the ACR (the side jaws
    -- reach down past the crown)
    {"att_iw4_thermal", nil, -2.04375, 0.9225, 0, 0.0167},
    -- IW7's Reflex, ELO, Trojan, Scout Hybrid and Thermal (the pack's own, no IW6 family; mwc_iw7_attachments). Their
    -- clamp is where IW7 seats them on its own guns: the flat underside of the base on the rail's tooth tops (the same
    -- within 0.006 on the EMC and the Evo), the recoil lugs and jaws reaching down into the rail as IW7 models them.
    -- Seated on the lugs instead, every base floated 0.2 to 0.5 above the teeth (USER 2026-10-12: "you're not fitting
    -- the sights onto the rails properly"). Measured on the game's own meshes (CoDTools att_probe/railfit seats.py and
    -- evaluate.py); the Ghosts rows are their bases' flats the same way. Guns whose OpticRail Height isn't their tooth
    -- tops give these their real crown. Along the rail, where IW7 puts them relative to its Reflex (the EMC's tags; the
    -- Evo's for the scopes, attachments/scope_fit.py). The eye: the rail optics' IW7's own (7.70 / 9.09 / 7.41 behind
    -- the reticle), the Scout's as far behind its screen as the Ghosts ACOG's is (7.0), the Thermal's 4 behind its
    -- screen, the pack's scopes' eye relief. The IW7 guns put them on their own sight tags with IW7's own eye (their
    -- UniversalSightMounts; attachments/native_mounts.py).
    {"att_iw7_reflex", nil, 0.0419, 0.8392, 3.6985, 0.1182, 0.47238},
    {"att_iw7_elo", nil, 1.8412, 1.8402, 5.096, 0.5195, -1.25927},
    {"att_iw7_phase", nil, 2.1288, 1.664, 3.4176, 0.6718, -1.35261},
    {"att_iw7_scout", nil, -2.4803, 0.9087, 3.0005, 0.2075, 0.4009},
    {"att_iw7_thermal", nil, -1.3697, 0.8639, 0.0005, 0.2383, -0.11824},
    -- MW2's ACOG and holographic sight (mwc_iw4_attachments; the pack's own, no IW6 family). The eye is where MW2 puts
    -- it on the ACR (the ends of its acog / eotech ads_up clips: 9.908 and 7.381 behind the reticle tag), so their Z is
    -- MW2's eye height in the sight's frame. The base's flat sits on the tooth tops (MW2 itself sinks both 0.07 into
    -- the ACR's teeth), and along the rail they go where MW2 puts them against tag_acog_2, where the ACR's CQ-T sits
    -- (CoDTools/mwc_mw2_attachments_20261014 attachments/mounts.py, research/base_flat.py).
    {"att_iw4_acog", nil, -0.160579, 1.263993, 5.90785, 0.1972},
    {"att_iw4_eotech", nil, -0.594166, 1.476106, 3.381, 0.1182, 0.07704}
}
-- the CQT's own reticle X and Z, and its clamp contact height
local CQT_RETICLE_X, CQT_RETICLE_Z, CQT_CLAMP_HEIGHT = 4.1294, 1.1411, 0.422186
-- the Ghosts optic models sit this far to the side of the CQT
local OPTIC_SIDE_OFFSET = 0.207574

-- category, then the {attachment, family} pairs a gun gets for each family it allows. MW2's (mwc_iw4_attachments)
-- come after the Ghosts ones, so saved slot indices keep their attachments.
local SLOTS = {
    {"att_muzzle", {"att_ghosts_silencer", "silencer"}, {"att_ghosts_muzzle_brake", "barrelrange"},
        {"att_ghosts_flash_suppressor", "flashsuppress"}, {"att_iw4_silencer", "silencer"}},
    {"att_grip", {"att_ghosts_grip", "grip"}, {"att_iw4_grip", "grip"}},
    {"att_ghosts_magazines", {"att_ghosts_extended_mags", "xmags"}, {"att_iw4_xmags", "xmags"}},
    {"att_ghosts_ammunition", {"att_ghosts_armor_piercing", "fmj"}, {"att_iw4_fmj", "fmj"}},
    {"att_ghosts_fire_control", {"att_ghosts_rapid_fire", "rof"}, {"att_ghosts_burst_fire", "firetypeburst"},
        {"att_ghosts_semi_auto", "firetypesingle"}, {"att_ghosts_full_auto", "firetypeauto"}, {"att_iw4_rof", "rof"}},
    {"att_ghosts_barrel", {"att_ghosts_chrome_lined", "barrelbored"}}
}

local function copyMount(reference)
    local mount = table.Copy(reference)
    -- vectors and angles are userdata, which table.Copy leaves shared
    for _, field in ipairs({"Position", "WorldPosition", "AimPos"}) do
        if reference[field] then mount[field] = Vector(reference[field]) end
    end
    for _, field in ipairs({"Angles", "AimAng"}) do
        if reference[field] then mount[field] = Angle(reference[field]) end
    end
    return mount
end

-- Each optic's mount is the CQT's, moved to the optic's reticle height and eye relief, with its clamp seated on the
-- rail crown (GhostsOpticRail, measured in the mount bone's frame) while the sight line stays put. The rail's Height,
-- Forward and Bodygroups may be per-optic tables ({default = ..., [optic] = ...}); World = {Height, Forward} gives the
-- third-person fit its own values (the viewmodel's by default).
local function addOpticMounts(weapon)
    local reference = weapon.UniversalSightMounts.att_ghosts_cqt
    local rail = weapon.GhostsOpticRail
    local optics = loadedOptics()
    for _, optic in ipairs(optics) do
        local name, reticleX, reticleZ, relief, clamp = optic[1], optic[3], optic[4], optic[5], optic[6]
        -- a gun's own placement wins (the ACR bonemerges MW2's thermal onto its tag)
        if weapon.UniversalSightMounts[name] then continue end
        local function pick(value)
            if istable(value) then return value[name] or value.default end
            return value
        end

        local mount = copyMount(reference)
        mount.AimPos = mount.AimPos + Vector(0, -(reticleX + CQT_RETICLE_X) + relief, -(reticleZ - CQT_RETICLE_Z))
        mount.Position.x = mount.Position.x + OPTIC_SIDE_OFFSET
        if mount.WorldPosition then mount.WorldPosition.x = mount.WorldPosition.x + OPTIC_SIDE_OFFSET end
        if rail.Bodygroups then mount.Bodygroups = table.Copy(pick(rail.Bodygroups) or {}) end

        if clamp then
            local originalZ = mount.Position.z
            local lift = (pick(rail.Height) or originalZ - CQT_CLAMP_HEIGHT) - clamp - originalZ
            local along = optic[7] or 0
            local forward = (pick(rail.Forward) or 0) + along
            local world = rail.World or {}
            local worldHeight = pick(world.Height)
            local worldLift = worldHeight and worldHeight - clamp - originalZ or lift
            local worldForward = (pick(world.Forward) or pick(rail.Forward) or 0) + along
            mount.Position.y, mount.Position.z = mount.Position.y + forward, mount.Position.z + lift
            local worldPosition = mount.WorldPosition
            if worldPosition then
                worldPosition.y, worldPosition.z = worldPosition.y + worldForward, worldPosition.z + worldLift
            end
            mount.AimPos.y, mount.AimPos.z = mount.AimPos.y - forward, mount.AimPos.z - lift
        end
        weapon.UniversalSightMounts[name] = mount
    end

    for _, optic in ipairs(optics) do
        append(weapon.Customization[1], optic[1])
        if optic[2] then weapon.GhostsAttachmentFamilies[optic[2]] = true end
    end
end

local function opticRow(name)
    for _, optic in ipairs(OPTICS) do
        if optic[1] == name then return optic end
    end
end

-- For guns that place their optics themselves (the Honey Badger, on Ghosts' own tags): the OPTICS optics named, each
-- derived from the mount the gun gives another of them (reference), with the same rail seat and eye relief relative
-- to it as addOpticMounts gives them relative to the CQ-T. Appends them to the sight slot. shifts (optional, by name)
-- moves some further along the rail, where it's too short for their clamp.
function AddDerivedOptics(weapon, reference, names, shifts)
    -- the reference's pack, and each named optic's, must be installed
    if not loaded(reference) then return end
    local available = {}
    for _, name in ipairs(names) do
        if loaded(name) then available[#available + 1] = name end
    end
    local from = opticRow(reference)
    local base = weapon.UniversalSightMounts[reference]
    for _, name in ipairs(available) do
        local to = opticRow(name)
        if not weapon.UniversalSightMounts[name] then
            local mount = copyMount(base)
            local forward = (to[7] or 0) - (from[7] or 0) + (shifts and shifts[name] or 0)
            local lift = from[6] - to[6]
            mount.Position.y, mount.Position.z = mount.Position.y + forward, mount.Position.z + lift
            if mount.WorldPosition then
                mount.WorldPosition.y = mount.WorldPosition.y + forward
                mount.WorldPosition.z = mount.WorldPosition.z + lift
            end
            mount.AimPos = mount.AimPos + Vector(0, -(to[3] - from[3]) + (to[5] - from[5]) - forward,
                -(to[4] - from[4]) - lift)
            mount.ReticleOffset = nil
            weapon.UniversalSightMounts[name] = mount
        end
        append(weapon.Customization[1], name)
    end
end

local function addSlots(weapon)
    for _, category in ipairs(SLOTS) do
        local names = {}
        for i = 2, #category do
            local pair = category[i]
            if weapon.GhostsAttachmentFamilies[pair[2]] and loaded(pair[1]) then
                append(names, pair[1])
            end
        end
        if #names > 0 then
            -- the grip shares a gun's underbarrel slot where it has one: Ghosts' grip, launcher and shotgun exclude
            -- each other
            local slot = findSlot(weapon, category[1])
                or category[1] == "att_grip" and findSlot(weapon, "att_underbarrel")
            if slot then
                for _, name in ipairs(names) do append(slot, name) end
            else
                table.insert(weapon.Customization, {category[1], unpack(names)})
            end
        end
    end
end

-- Sets a gun up for the library: its game ("iw6", "iw5", ...), its Ghosts weapon class ("ar", "smg", "dmr",
-- "sniper", ...) and options: Families (the attachment families it allows), Variants, Mounts, HiddenGrip, OpticRail,
-- SoundClass, and Optics, which adds the Ghosts optics and the variable lens.
function ConfigureWeapon(weapon, game, class, options)
    options = options or {}
    -- a gun's own list may name a pack's attachment (the CQ-T): without that pack it's left out quietly, and a slot
    -- left with only its default goes (a slot of one from the start, a gun's own part such as the M200's laser unit,
    -- stays)
    for i = #weapon.Customization, 1, -1 do
        local slot = weapon.Customization[i]
        local count = #slot
        for j = #slot, 2, -1 do
            if not loaded(slot[j]) then table.remove(slot, j) end
        end
        if not loaded(slot[1]) or #slot < 2 and count > 1 then table.remove(weapon.Customization, i) end
    end
    weapon.SourceGame, weapon.GhostsAttachmentClass = game, class
    weapon.GhostsAttachmentFamilies = table.Copy(options.Families or {})
    weapon.GhostsAttachmentVariants = table.Copy(options.Variants or {})
    weapon.GhostsAttachmentMounts = table.Copy(options.Mounts or {})
    weapon.GhostsGripHidden = options.HiddenGrip or false
    weapon.GhostsOpticRail = table.Copy(options.OpticRail or {})
    weapon.GhostsSuppressedSoundClass = options.SoundClass

    -- explicit defaults (false rather than nil) for every field the attachments change, so each rebuild starts there
    weapon.GhostsHideMuzzleFlash = false
    weapon.Zoom.GhostsADSFOV = false
    weapon.Zoom.GhostsADSFOVAlt = false
    weapon.Zoom.GhostsADSSpeedMultiplier = 1
    weapon.Zoom.GhostsADSOutSpeedMultiplier = 1
    weapon.Zoom.AdsViewBobMult = weapon.Zoom.AdsViewBobMult or false
    weapon.Bullet.GhostsLocationDamage = weapon.GhostsRelativeLocationDamage
        and table.Copy(weapon.GhostsRelativeLocationDamage) or false
    weapon.Bullet.GhostsPenetrationMultiplier = 1
    weapon.Bullet.GhostsStreakDamageMultiplier = 1
    weapon.GhostsFullAutoDamageScale = class == "dmr" and DMR_AUTO_DAMAGE / weapon.Bullet.Damage[1] or 1
    weapon.Primary.AdsSound = weapon.Primary.AdsSound or weapon.Primary.Sound
    weapon.Primary.TrailingSound = weapon.Primary.TrailingSound or false

    if options.Optics and weapon.UniversalSightMounts and weapon.UniversalSightMounts.att_ghosts_cqt then
        addOpticMounts(weapon)
    end
    addSlots(weapon)
    -- appended after the existing categories, so saved loadouts keep their slot indices
    if options.Optics and loaded("att_ghosts_variable_lens") and not findSlot(weapon, "att_ghosts_scope_lens") then
        table.insert(weapon.Customization, {"att_ghosts_scope_lens", "att_ghosts_variable_lens"})
    end
    if (game == "iw4" or game == "iw5") and not findSlot(weapon, "att_camo") then
        local camos = {"att_camo"}
        local iw5List = {
            "att_iw5_camo_classic", "att_iw5_camo_snow", "att_iw5_camo_multi",
            "att_iw5_camo_d_urban", "att_iw5_camo_hex", "att_iw5_camo_choco",
            "att_iw5_camo_snake", "att_iw5_camo_blue", "att_iw5_camo_red",
            "att_iw5_camo_autumn", "att_iw5_camo_gold", "att_iw5_camo_marine",
            "att_iw5_camo_winter"
        }
        local iw4List = {
            "att_iw4_camo_desert", "att_iw4_camo_arctic", "att_iw4_camo_woodland",
            "att_iw4_camo_digital", "att_iw4_camo_urban", "att_iw4_camo_bluetiger",
            "att_iw4_camo_redtiger", "att_iw4_camo_fall"
        }
        local first = game == "iw5" and iw5List or iw4List
        local second = game == "iw5" and iw4List or iw5List
        for _, att in ipairs(first) do
            if loaded(att) then table.insert(camos, att) end
        end
        for _, att in ipairs(second) do
            if loaded(att) then table.insert(camos, att) end
        end
        if #camos > 1 then
            table.insert(weapon.Customization, camos)
        end
    end
end

-- Icons

-- The artwork's bounds in each icon: x0, y0, x1, y1, then the image width and height. Several IW6 icons are 512x256
-- with the art in the middle.
local ICON_BOUNDS = {
    ["mwc/icons/ghosts_shared/armor_piercing_360.png"] = {153, 18, 347, 239, 512, 256},
    ["mwc/icons/ghosts_shared/burst_fire_360.png"] = {134, 24, 386, 232, 512, 256},
    ["mwc/icons/ghosts_shared/chrome_lined_360.png"] = {70, 73, 462, 191, 512, 256},
    ["mwc/icons/ghosts_shared/extended_mags_360.png"] = {161, 14, 335, 256, 512, 256},
    ["mwc/icons/ghosts_shared/full_auto_360.png"] = {133, 23, 378, 226, 512, 256},
    ["mwc/icons/ghosts_shared/mod_foregrip_360.png"] = {201, 0, 312, 256, 512, 256},
    ["mwc/icons/ghosts_shared/mod_silencer_360.png"] = {97, 64, 430, 206, 512, 256},
    ["mwc/icons/ghosts_shared/muzzle_break_360.png"] = {99, 66, 427, 216, 512, 256},
    ["mwc/icons/ghosts_shared/single_fire_360.png"] = {134, 24, 376, 232, 512, 256},
    ["mwc/icons/ghosts_shared/variable_zoom_360.png"] = {148, 26, 377, 239, 512, 256},
    ["mwc/icons/ghosts_shared/weapon_attachment_shotgun_360.png"] = {0, 18, 64, 55, 64, 64},
    ["mwc/icons/ghosts_shared/weapon_attachment_acog_360.png"] = {0, 11, 64, 52, 64, 64},
    ["mwc/icons/ghosts_shared/weapon_attachment_eotech_360.png"] = {0, 10, 64, 52, 64, 64},
    ["mwc/icons/ghosts_shared/weapon_attachment_flashsuppress_360.png"] = {0, 17, 64, 51, 64, 64},
    ["mwc/icons/ghosts_shared/weapon_attachment_reflex_360.png"] = {0, 7, 64, 57, 64, 64},
    ["mwc/icons/ghosts_shared/weapon_attachment_thermal_360.png"] = {0, 7, 64, 57, 64, 64},
    ["mwc/icons/ghosts_shared/weapon_glauncher_360.png"] = {46, 26, 479, 231, 512, 256},
    ["mwc/icons/ghosts_shared/weapon_rapidfire_sm.png"] = {3, 4, 58, 60, 64, 64},
    ["mwc/icons/ghosts_l115/weapon"] = {2, 47, 511, 176, 512, 256},
    ["mwc/icons/mw2_shared/weapon_attachment_reflex.png"] = {8, 23, 122, 112, 128, 128},
    ["mwc/icons/mw3_shared/weapon_attachment_reflex_iw5.png"] = {3, 19, 125, 103, 128, 128},
    ["mwc/icons/iw5_attach_m320.png"] = {6, 36, 124, 115, 128, 128},
    ["mwc/icons/iw5_attach_scope.png"] = {3, 37, 126, 82, 128, 128},
    ["mwc/icons/mw2_m200/weapon"] = {0, 13, 293, 135, 512, 256},
    ["mwc/icons/mw2_barrett/weapon"] = {2, 11, 302, 141, 512, 256},
    ["mwc/icons/mw2_m21ebr/weapon"] = {0, 3, 300, 135, 512, 256},
    ["mwc/icons/mw2_wa2000/weapon"] = {6, 2, 299, 154, 512, 256},
    ["mwc/icons/mw2_shared/weapon_attachment_m203.png"] = {3, 42, 125, 103, 128, 128},
    ["mwc/icons/mw2_shared/weapon_attachment_shotgun.png"] = {1, 40, 127, 103, 128, 128},
    ["mwc/icons/mw2_shared/weapon_attachment_heartbeat.png"] = {1, 21, 123, 124, 128, 128},
    ["mwc/icons/mw2_shared/weapon_attachment_thermal.png"] = {3, 33, 121, 111, 128, 128},
    ["mwc/icons/mw2_shared/weapon_attachment_fmj.png"] = {0, 10, 128, 120, 128, 128},
    ["mwc/icons/mw2_shared/weapon_attachment_mags.png"] = {6, 7, 123, 127, 128, 128},
    ["mwc/icons/mw2_shared/weapon_attachment_dtap.png"] = {1, 14, 118, 119, 128, 128},
    ["mwc/icons/mw2_shared/weapon_attachment_acog.png"] = {5, 21, 127, 112, 128, 128},
    ["mwc/icons/mw2_shared/weapon_attachment_eotech.png"] = {4, 8, 119, 123, 128, 128},
    ["mwc/icons/mw2_shared/weapon_attachment_suppressor.png"] = {1, 44, 124, 103, 128, 128},
    ["mwc/icons/mw2_shared/weapon_attachment_grip.png"] = {43, 10, 100, 128, 128, 128},
    -- the FAMAS's Alternate Iron Sights (a render of its Troy sights, mwc_mw2_batch_20261009 render_famas_irons_icon.py)
    ["mwc/icons/mw2_famas/weapon_attachment_alt_irons.png"] = {25, 13, 105, 122, 128, 128},
    -- Infinite Warfare's attachment art (attachment_icon_showcase_*, mwc_iw7_emc_20261010/build_attachment_icons.py)
    ["mwc/icons/iw7_shared/akimbo.png"] = {2, 54, 256, 209, 256, 256},
    ["mwc/icons/iw7_shared/automaticfire.png"] = {3, 80, 254, 168, 256, 256},
    ["mwc/icons/iw7_shared/elosight.png"] = {1, 34, 256, 222, 256, 256},
    ["mwc/icons/iw7_shared/overload.png"] = {0, 49, 255, 227, 256, 256},
    ["mwc/icons/iw7_shared/lasersight.png"] = {3, 37, 252, 202, 256, 256},
    ["mwc/icons/iw7_shared/particleboost.png"] = {1, 59, 255, 199, 256, 256},
    ["mwc/icons/iw7_shared/quickdraw.png"] = {28, 42, 223, 222, 256, 256},
    ["mwc/icons/iw7_shared/recharge.png"] = {3, 39, 252, 228, 256, 256},
    ["mwc/icons/iw7_shared/reflex.png"] = {0, 45, 256, 220, 256, 256},
    ["mwc/icons/iw7_shared/ricochet.png"] = {11, 57, 253, 212, 256, 256},
    ["mwc/icons/iw7_shared/stock.png"] = {1, 55, 253, 212, 256, 256},
    ["mwc/icons/iw7_shared/supressore.png"] = {1, 61, 255, 210, 256, 256},
    ["mwc/icons/iw7_shared/trojan.png"] = {1, 28, 255, 221, 256, 256},
    ["mwc/icons/iw7_shared/acog.png"] = {1, 21, 253, 238, 256, 256},
    ["mwc/icons/iw7_shared/thermal.png"] = {1, 65, 255, 210, 256, 256}
}

if CLIENT then
    -- Draws an attachment icon with its artwork fitted to the box
    function DrawIcon(material, x, y, width, height)
        local name = material:GetName()
        local b = ICON_BOUNDS[name] or ICON_BOUNDS[name .. ".png"]
        surface.SetMaterial(material)
        if not b then
            surface.DrawTexturedRectUV(x, y, width, height, 0, 0, 1, 1)
            return
        end
        local artWidth, artHeight = b[3] - b[1], b[4] - b[2]
        local fit = math.min(width / artWidth, height / artHeight)
        local w, h = artWidth * fit, artHeight * fit
        surface.DrawTexturedRectUV(x + (width - w) * 0.5, y + (height - h) * 0.5, w, h, b[1] / b[5], b[2] / b[6],
            b[3] / b[5], b[4] / b[6])
    end
end
