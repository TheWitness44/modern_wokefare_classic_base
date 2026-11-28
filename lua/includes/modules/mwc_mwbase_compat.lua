-- Workshop MW Base weapons on the Classic CoD base (USER 2026-10-20: "an auto conversion script for MWBase sweps to
-- make them compatible"). Each gun is converted as it registers (mw_loader.lua's PreRegisterSWEP), so a subscribed MW
-- Base gun works without a copy of its files and keeps working through its Workshop updates. Only what a gun lacks is
-- filled in, and only on MW Base guns (not the pack's "Classic CoD"):
-- * recoil: MW Base kicked the view with Source's ViewPunch each shot (SWEP:CalculateRecoil: Recoil.Vertical plus a
--   spray climb of VerticalKick a round, Horizontal, AdsMultiplier aimed, Punch of it kept). The fork's kick is Ghosts'
--   (mwc_recoil: a speed that slows at the centre speed), so each shot gets the speed that peaks where the punch did;
--   the gun kick is the pack's sniper one on a sniper, else its rifle one scaled to the gun's kick and
--   Recoil.ViewModel's multipliers. Rebuilt with the gun (OnBuildCustomizedGun), so its attachments' and firemodes'
--   recoil changes count;
-- * muzzle flash: Ghosts' for its kind of gun (mwc_ghostsfx; MW Base's particles were purged from the fork);
-- * shells: MW2's for its calibre (mwc_ghostsfx; MW Base's MW2019 shells were removed);
-- * methods of the newer MW Base the fork lacks (EnableGrip, EnableGrip2, DisableGrip, UpdateMagPoseParam): stand-ins
--   that do nothing, so a gun's animation events calling them don't error (its grip and magazine pose stay put).
-- * attachments: MW Base's stock MW2019 ones (their models gone with its assets) are hidden, and the gun's own built on
--   them; perks stay. Its other attachments, and other authors' injected ones, work as they are.
-- mwc_mwbase_compat_report lists the guns.
AddCSLuaFile()
module("mwc_mwbase_compat", package.seeall)

local recoilScaleConVar = CreateConVar("mwc_mwbase_recoil_scale", "1", {FCVAR_ARCHIVE, FCVAR_REPLICATED},
    "Recoil of converted MW Base weapons (applies when a gun is next built: spawned, customized or its firemode set).",
    0, 5)

-- Source's ViewPunch (velocity += 20 x the angle; DecayPunchAngle's spring 65 and damping 9, 66 tick) peaks at 1.31
-- times the punch
local PUNCH_PEAK = 1.31
-- the pack's rifles' centre speed (mg_m4a1, mg_ak47)
local CENTER_SPEED = 1500
-- MW Base's spray climb: VerticalKick (0.1 unset) for each round of the spray, counting the shot, up to a third of the
-- magazine (30 rounds tops). The spray ends once the trigger lets the fire delay pass (task_primaryfire), so a semi or
-- bolt gun's shots are all first shots; as one figure, its average over the climb
local SPRAY_KICK, SPRAY_SHARE, SPRAY_CAP = 0.1, 0.33, 30
-- a typical MW Base rifle's vertical kick, the pack rifle gun kick's strength
local REFERENCE_KICK = 0.6
local MIN_STRENGTH, MAX_STRENGTH = 0.5, 2
-- the pack's gun kicks: its rifles' (mg_m4a1), scaled to the gun, and its snipers' (mg_m200, mg_l115, mg_barrett)
local GUN_KICKS = {
    rifle = {
        Hip = {Pitch = {5, -15}, Yaw = {5, -5}, Accel = 800, SpeedMax = 2000, SpeedDecay = 16, StaticDecay = 20},
        Ads = {Pitch = {5, 15}, Yaw = {-5, 10}, Accel = 800, SpeedMax = 2000, SpeedDecay = 32, StaticDecay = 40},
        MaxPitch = 8, MaxYaw = 25, Scaled = true
    },
    sniper = {
        Hip = {Pitch = {80, 85}, Yaw = {-35, 35}, Accel = 1000, SpeedMax = 1200, SpeedDecay = 100, StaticDecay = 100},
        Ads = {Pitch = {0, 0}, Yaw = {0, 0}, Accel = 600, SpeedMax = 600, SpeedDecay = 100, StaticDecay = 100},
        MaxPitch = 30, MaxYaw = 15
    }
}

-- the kind of gun (Ghosts' muzzle flash classes), by its spawn menu subcategory, first match
local KINDS = {
    {"sniper", "snp"}, {"marksman", "dmr"}, {"battle", "dmr"}, {"dmr", "dmr"},
    {"submachine", "smg"}, {"pdw", "smg"}, {"personal defense", "smg"}, {"pistol", "smg"}, {"handgun", "smg"},
    {"machine gun", "lmg"}, {"lmg", "lmg"},
    {"shotgun", "ar"}, {"assault", "ar"}, {"rifle", "ar"}
}
-- else by its ammo
local AMMO_KINDS = {["357"] = "snp", sniperround = "snp", sniperpenetratedround = "snp", smg1 = "smg", pistol = "smg"}

-- MW2's shells (the pack's MW2 guns')
local SHELLS = {
    rifle = {View = "iw4:shellejects/rifle_view", World = "iw4:shellejects/rifle"},
    pistol = {View = "iw4:shellejects/pistol_view", World = "iw4:shellejects/pistol"},
    shotgun = {View = "iw4:shellejects/shotgun_view", World = "iw4:shellejects/shotgun"},
    saw = {View = "iw4:shellejects/saw_view", World = "iw4:shellejects/saw"}
}
local SHOTGUN_WORDS = {"12g", "shot", "buck", "slug", "gauge"}

-- class -> what was converted (mwc_mwbase_compat_report)
Converted = Converted or {}

local function speed(degrees, peak)
    local v = math.sqrt(2 * CENTER_SPEED * peak * math.abs(degrees))
    return degrees < 0 and -v or v
end

local function range(t)
    return istable(t) and tonumber(t[1]) ~= nil and tonumber(t[2]) ~= nil
end

local function scaledGunKick(kick, vertical, horizontal)
    return {Pitch = {kick.Pitch[1] * vertical, kick.Pitch[2] * vertical},
        Yaw = {kick.Yaw[1] * horizontal, kick.Yaw[2] * horizontal},
        Accel = kick.Accel, SpeedMax = kick.SpeedMax, SpeedDecay = kick.SpeedDecay, StaticDecay = kick.StaticDecay}
end

-- the average round count of a spray, for Primary or Secondary
local function sprayRounds(fire)
    local clip = tonumber(fire.ClipSize) or -1
    local cap = clip >= 0 and math.min(clip * SPRAY_SHARE, SPRAY_CAP) or SPRAY_CAP
    local burst = tonumber(fire.BurstRounds) or 1
    if not fire.Automatic then cap = burst > 1 and math.min(burst, cap) or 1 end
    return (1 + math.max(cap, 1)) * 0.5
end

-- MW Base's recoil table to Ghosts' kicks, in place, with the named pack gun kick; false when it has them already
-- (unless rebuilding them) or isn't MW Base's. fire is the Primary or Secondary table it kicks for.
local function convertRecoil(recoil, fire, gunKick, rebuild)
    if not istable(recoil) or not range(recoil.Vertical) or not range(recoil.Horizontal) then return false end
    if recoil.ViewKick ~= nil and not rebuild then return false end
    local peak = (PUNCH_PEAK + (tonumber(recoil.Punch) or 0)) * recoilScaleConVar:GetFloat()
    local climb = (tonumber(recoil.VerticalKick) or SPRAY_KICK) * sprayRounds(fire)
    local v1, v2 = recoil.Vertical[1] + climb, recoil.Vertical[2] + climb
    local h1, h2 = recoil.Horizontal[1], recoil.Horizontal[2]

    -- a shot's peak goes with the square of the speed: a share of it is the root of that share in speed
    local function view(share)
        local m = math.sqrt(math.max(share, 0))
        return {Pitch = {speed(v1, peak) * m, speed(v2, peak) * m}, Yaw = {speed(h1, peak) * m, speed(h2, peak) * m},
            CenterSpeed = CENTER_SPEED}
    end
    recoil.ViewKick = {Hip = view(1), Ads = view(tonumber(recoil.AdsMultiplier) or 1)}

    local template = GUN_KICKS[gunKick]
    local vertical, horizontal = 1, 1
    if template.Scaled then
        local kick = (math.abs(recoil.Vertical[1]) + math.abs(recoil.Vertical[2])) * 0.5
        local strength = math.Clamp(kick / REFERENCE_KICK, MIN_STRENGTH, MAX_STRENGTH)
        local vm = istable(recoil.ViewModel) and recoil.ViewModel or {}
        vertical = (tonumber(vm.VerticalMultiplier) or 1) * strength
        horizontal = (tonumber(vm.HorizontalMultiplier) or 1) * strength
    end
    recoil.GunKick = {Hip = scaledGunKick(template.Hip, vertical, horizontal),
        Ads = scaledGunKick(template.Ads, vertical, horizontal),
        MaxPitch = template.MaxPitch * math.max(vertical, 1), MaxYaw = template.MaxYaw * math.max(horizontal, 1)}
    return true
end

local function gunKind(swep)
    local category = string.lower(swep.SubCategory or "")
    for _, pair in ipairs(KINDS) do
        if string.find(category, pair[1], 1, true) then return pair[2] end
    end
    local ammo = string.lower(swep.Primary and swep.Primary.Ammo or "")
    return AMMO_KINDS[ammo] or "ar"
end

local function shellKind(swep, kind)
    local shell = istable(swep.Shell) and swep.Shell[1] or swep.Shell
    local name = string.lower(tostring(shell or ""))
    local ammo = string.lower(swep.Primary and swep.Primary.Ammo or "")
    if ammo == "buckshot" then return "shotgun" end
    for _, word in ipairs(SHOTGUN_WORDS) do
        if string.find(name, word, 1, true) then return "shotgun" end
    end
    if kind == "lmg" then return "saw" end
    if kind == "smg" then return "pistol" end
    return "rifle"
end

local function fires(swep)
    local primary = swep.Primary or {}
    return not swep.IsMelee and primary.Ammo ~= nil and primary.Ammo ~= "none" and primary.Ammo ~= ""
end

-- the newer MW Base's methods, as stand-ins on mg_base itself
local function addStandIns(swep)
    swep.EnableGrip = swep.EnableGrip or function() end
    swep.EnableGrip2 = swep.EnableGrip2 or function() end
    swep.DisableGrip = swep.DisableGrip or function() end
    swep.UpdateMagPoseParam = swep.UpdateMagPoseParam or function() end
end

-- an MW Base gun, on mg_base itself or on a pack's own base under it (an MW Base customization and animation table)
local function isMWBaseGun(swep)
    if swep.Category == "Classic CoD" then return false end
    return swep.Base == "mg_base" or istable(swep.Customization) and istable(swep.Animations)
end

-- MW Base's muzzle flash came from the model's own particle events, its MW2019 effects (gone from the fork; cl_events
-- skips them on a gun with the pack's flash). The pack's flash plays from the shot clips' Lua events, as on its guns.
local function flashEvent(weapon)
    weapon:DoParticle("MuzzleFlash", "muzzle")
end

local function addFlashEvents(animations)
    if not istable(animations) then return end
    for name, animation in pairs(animations) do
        local shot = isstring(name) and string.sub(name, 1, 4) == "Fire" and string.sub(name, 1, 8) ~= "Firemode"
        -- a clip on another (Base) without its own events takes that one's
        if shot and istable(animation) and (animation.Base == nil or animation.Events ~= nil) then
            animation.Events = animation.Events or {}
            table.insert(animation.Events, 1, {Time = 0, Callback = flashEvent})
        end
    end
end

-- MW Base's own attachments, its stock MW2019 ones (the original's attachments with a model), lost their models and
-- icons with its MW2019 assets (2026-10-20). A converted gun hides them, and its own built on them (USER 2026-10-20:
-- the Kastov's grips are MW2019 foregrips under its own names); perks stay (the pack's own icons for them to come).
-- By name: Workshop MW2019 packs ship their own models under the same models/viper paths.
local STOCK_ATTACHMENTS = {}
for name in string.gmatch([[
    att_vm_2x_west01 att_vm_2x_west02 att_vm_2x_west02_holo att_vm_45rnd_mag_eastern att_vm_4x_east01
    att_vm_4x_east01_tall att_vm_4x_west01 att_vm_4x_west01_tall att_vm_4x_west02 att_vm_4x_west02_tall att_vm_50rnd_mag
    att_vm_60rnd_mag att_vm_angledgrip01 att_vm_angledgrip01_smg att_vm_angledgrip02 att_vm_bipodgrip att_vm_breacher01
    att_vm_breacher02 att_vm_breacher02_shgn att_vm_compensator01 att_vm_compensator01_pstl att_vm_compensator02
    att_vm_compensator_shgn01 att_vm_compensator_shgn02 att_vm_flashhider01 att_vm_flashhider01_pstl
    att_vm_flashhider01_shgn att_vm_flashhider02 att_vm_flashhider03 att_vm_flashhider04 att_vm_holo_east01
    att_vm_holo_west01 att_vm_holo_west02 att_vm_hybrid_eastern02 att_vm_hybrid_west01 att_vm_hybrid_west02
    att_vm_hybrid_west03 att_vm_laser01 att_vm_laser01_cylinder att_vm_laser01_pstl att_vm_laser02
    att_vm_laser02_cylinder att_vm_laser02_pstl att_vm_laser03 att_vm_laser03_cylinder att_vm_laser03_pstl
    att_vm_minireddot01 att_vm_minireddot01_tall att_vm_minireddot02 att_vm_minireddot02_tall att_vm_minireddot03
    att_vm_minireddot03_tall att_vm_muzzlebrake01 att_vm_muzzlebrake01_pstl att_vm_muzzlebrake02 att_vm_muzzlebrake03
    att_vm_muzzlebrake04 att_vm_muzzlebrake_shgn01 att_vm_oil_filter_suppressor att_vm_reflex_02 att_vm_reflex_east01
    att_vm_reflex_east02 att_vm_reflex_east02_tall att_vm_reflex_west02 att_vm_reflex_west02_tall att_vm_reflex_west03
    att_vm_reflex_west04 att_vm_scope_mike14 att_vm_scope_vz att_vm_silencer01 att_vm_silencer01_pstl att_vm_silencer02
    att_vm_silencer02_pstl att_vm_silencer03 att_vm_silencer04 att_vm_silencer04_pstl att_vm_silencer05
    att_vm_silencer06 att_vm_stock_heavy01 att_vm_stock_heavy02 att_vm_stock_light01 att_vm_stock_medium01
    att_vm_stock_no att_vm_stubbygrip01 att_vm_stubbygrip02 att_vm_thermal_east01 att_vm_thermal_east01_hybrid
    att_vm_thermal_west01 att_vm_ubgl_gpapa25 att_vm_vertgrip01 att_vm_vertgrip02 att_vm_vertgrip03
    attachment_vm_sh_oscar12_silencer02 attachment_vm_sh_oscar12_silencer03 attachment_vm_sh_oscar12_suppressor
]], "%S+") do
    STOCK_ATTACHMENTS[name] = true
end
-- the longest Base chain followed (a chain that loops back on itself never ends)
local MAX_CHAIN = 32

local function stockAttachment(class)
    if mwc_utils.IsAttachmentBasedOn(class, "att_perk") then return false end
    local att = MWC_ATTS[class]
    if att and isstring(att.Model) and att.Model ~= "" and file.Exists(att.Model, "GAME") then
        return false
    end
    local current = class
    for _ = 1, MAX_CHAIN do
        if current == nil then return false end
        if STOCK_ATTACHMENTS[current] then return true end
        current = MWC_ATTS[current] and MWC_ATTS[current].Base
    end
    return false
end

-- out of the gun's customization slots, in place (mw_loader then drops a slot left empty); the classes hidden
local function hideStockAttachments(customization)
    local hidden = {}
    if not istable(customization) or not istable(MWC_ATTS) then return hidden end
    for _, atts in pairs(customization) do
        if istable(atts) then
            for i = #atts, 1, -1 do
                if isstring(atts[i]) and stockAttachment(atts[i]) then
                    table.insert(hidden, 1, table.remove(atts, i))
                end
            end
        end
    end
    return hidden
end

-- The pack's scope rules (mwc_scopes: the lens opening at full ADS, the reticle and sight kick, variable zoom) run an
-- optic with a Magnification. The fork gave MW Base's optic bases theirs (att_optic_4x...); a Workshop optic built
-- straight on att_optic takes its power from its name or a base's, MW Base's naming (mw_scope_6x: 6). nil: it has one
-- already, isn't an optic, or its names give none (MW Base's own scope view then).
local function opticMagnification(class)
    local optic, power = false, nil
    local current = class
    for _ = 1, MAX_CHAIN do
        local att = current and MWC_ATTS[current]
        if not att then break end
        if isnumber(att.Magnification) then return nil end
        optic = optic or istable(att.Optic)
        power = power or tonumber(string.match(current, "_(%d+)x$") or string.match(current, "_(%d+)x_"))
        current = att.Base
    end
    return optic and power or nil
end

-- the gun's optics without a Magnification, given one; the classes and powers
local function convertOptics(customization)
    local converted = {}
    if not istable(customization) or not istable(MWC_ATTS) then return converted end
    for _, atts in pairs(customization) do
        for _, attClass in ipairs(istable(atts) and atts or {}) do
            local power = isstring(attClass) and opticMagnification(attClass)
            if power then
                MWC_ATTS[attClass].Magnification = power
                table.insert(converted, attClass .. " " .. power .. "x")
            end
        end
    end
    return converted
end

-- PreRegisterSWEP (mw_loader.lua): one gun's table as it registers
function Convert(swep, class)
    if class == "mg_base" then
        addStandIns(swep)
        return
    end
    -- every gun: an explicit penetration multiplier (mwc_penetration) for each rebuild to start from, so FMJ and the
    -- like never stack across rebuilds (mg_base's copy back only resets the fields the registered table has)
    for _, data in ipairs({swep, swep.Secondary}) do
        if istable(data) and istable(data.Bullet) and data.Bullet.GhostsPenetrationMultiplier == nil then
            data.Bullet.GhostsPenetrationMultiplier = 1
        end
    end
    if not isMWBaseGun(swep) then return end

    local done = {}
    local kind = gunKind(swep)
    local gunKick = kind == "snp" and "sniper" or "rifle"
    if convertRecoil(swep.Recoil, swep.Primary or {}, gunKick) then done.Recoil = gunKick end
    -- an underbarrel (a launcher or a shotgun) kicks like a rifle
    if swep.Secondary and convertRecoil(swep.Secondary.Recoil, swep.Secondary, "rifle") then
        done.UnderbarrelRecoil = "rifle"
    end
    if fires(swep) then
        if swep.GhostsMuzzleFX == nil and swep.IW7MuzzleFX == nil and swep.IW4FlashEffect == nil then
            swep.GhostsMuzzleFX = {Class = kind, ViewAttachment = "muzzle", WorldAttachment = "muzzle"}
            addFlashEvents(swep.Animations)
            done.Muzzle = kind
        end
        if swep.ShellEject == nil and swep.Shell ~= nil then
            local shell = shellKind(swep, kind)
            swep.ShellEject = table.Copy(SHELLS[shell])
            done.Shell = shell
        end
    end
    local hidden = hideStockAttachments(swep.Customization)
    if #hidden > 0 then done.Hidden = hidden end
    local optics = convertOptics(swep.Customization)
    if #optics > 0 then done.Optics = optics end
    if next(done) ~= nil then
        swep.MWCConverted = done
        Converted[class] = done
    end
end

-- A gun's own attachments and firemodes change its MW Base recoil (Recoil.Vertical, AdsMultiplier, ClipSize...) as
-- it's built: its kicks follow
hook.Add("OnBuildCustomizedGun", "MWC_MWBaseCompat", function(weapon)
    local done = weapon.MWCConverted
    if not done then return end
    if done.Recoil then convertRecoil(weapon.Recoil, weapon.Primary, done.Recoil, true) end
    if done.UnderbarrelRecoil and weapon.Secondary then
        convertRecoil(weapon.Secondary.Recoil, weapon.Secondary, done.UnderbarrelRecoil, true)
    end
end)

concommand.Add("mwc_mwbase_compat_report", function()
    local classes = table.GetKeys(Converted)
    table.sort(classes)
    print(string.format("MW Base weapons converted for the Classic CoD base (%s): %d", SERVER and "server" or "client",
        #classes))
    for _, class in ipairs(classes) do
        local done = Converted[class]
        local stored = weapons.GetStored(class)
        local kick = stored and stored.Recoil and stored.Recoil.ViewKick
        local pitch = kick and string.format("hip pitch %.0f..%.0f deg/s", kick.Hip.Pitch[1], kick.Hip.Pitch[2]) or "-"
        print(string.format("  %-28s recoil %-6s %-28s flash %-4s shell %-7s hidden %d", class, done.Recoil or "-",
            pitch, done.Muzzle or "-", done.Shell or "-", done.Hidden and #done.Hidden or 0))
        if done.Hidden then print("    hidden: " .. table.concat(done.Hidden, ", ")) end
        if done.Optics then print("    optics given a magnification: " .. table.concat(done.Optics, ", ")) end
    end
end)
