-- The classic pack's quick melee in place of MW Base's bash: every gun in the "Classic CoD" category, and any other
-- mg_base gun that sets SWEP.QuickKnife = true (false opts a gun out). The knife isn't a weapon. Two games' knives, by
-- the server's mgbase_sv_quickmelee: Call of Duty: Ghosts' (0) or Modern Warfare 2's (1).
--
-- GHOSTS (iw6mp64_ship, IDA; the IA-2's WeaponDef; meleeOverrideValues is false, so the engine defaults apply). A melee
-- press with an enemy close and on screen lunges at them and stabs; without one it slices.
--   melee start 0x140234A40  a lunge target picks the stab (MELEE_HIT) or, for a crouched target, the low stab; its
--                            contact comes at the anim's "contact" notetrack, no sooner than 200 ms, and the whole
--                            charge takes meleeChargeTime (1160 ms). Otherwise the slice (MELEE_SWIPE) traces at once
--                            and takes iMeleeTime (800 ms).
--   lunge valid 0x140234EA0  the aim-assist melee target (within 100 of the player, on screen) not prone, within 36
--                            units of height, within 128, and a clear line at +18 units.
--   lunge 0x140222B40/DC0    until contact the velocity heads for a point 30 units short of the target, leading its
--                            velocity, at up to 600 u/s (upward 50 at most); it stops within 30, and stops dead if the
--                            target is gone. A miss zeroes it (0x1403DB130).
--   contact 0x140234960/DE0  a miss switches to the miss anim (MELEE_MISS); a hit keeps the stab.
--   trace 0x1403DAB90        from 10 units behind the eye, 128 long with a lunge target, 54 without: the centre ray
--                            alone first, and what it hits is the hit; past nothing, 8 more rays fanned to the
--                            12x12 melee box (half and full offsets), where an actor any of them reaches wins and
--                            otherwise the closest hit. 135-139 damage (iMeleeDamage + rand % 5, 0x1403DB440). A hit
--                            stops the victim; a lunge also turns them to face the attacker.
--   view 0x14013BD70         during a lunge the view turns toward the target, 10x the gap per second.
--
-- MW2 (iw4mp, Steam build; CoDTools/RE/iw4_melee_re.md; every MW2 gun's file: meleeAnim viewmodel_knife_melee_slice,
-- meleeChargeAnim viewmodel_knife_melee_stab, knifeModel viewmodel_knife, meleeDamage 135).
--   target 0x4608B0          on the press, the aim-assist target nearest the crosshair: a living enemy in front of the
--                            view whose head the eye can see, within 128 units origin to origin (176 with Commando),
--                            its screen box overlapping the centre 320x240 of the 640x480 screen (scaled for zoom).
--   start 0x470370/0x476290  past 94 units (charge distance = distance - 30 beyond player_meleeRange 64), on the
--                            ground and off ladders, it's the stab: contact after meleeChargeDelay (100 ms), done after
--                            meleeChargeTime (1159 ms). Otherwise the slice: contact after meleeDelay (79 ms), done
--                            after meleeTime (800 ms).
--   lunge 0x470400/0x470510  toward the target's yaw at 2 x distance / 100 ms, slowing evenly to a stop at 100 ms: it
--                            covers the charge distance exactly.
--   view 0x4607A0            with a target, slice or stab, the view tracks its spine (j_spine4) before the hit and
--                            after it, closing the gap at 40x per second (DiffTrack, snapping when it would overshoot).
--   trace 0x54F780           from 10 units behind the eye, 64 long, the 9 rays to the 10x10 melee box at once; any of
--                            them reaching an actor wins, else the closest hit. 135-139 damage (0x54FAA0).
--   sound / anims            the swipe (EV_MELEE_SWIPE: the gun's own melee_*_swing_plr for its owner, melee_swing_large
--                            or _small for the rest); melee_knife_hit_body / _other at the hit (EV_MELEE_HIT / MISS);
--                            the stab's melee_knife_stab notetrack. Every viewmodel anim switch is instant (blend 0,
--                            0x4B2950) and both knife anims hold the gun out of view, so the gun is gone for the
--                            whole melee.
--   knife model 0x4B3750     viewmodel_knife goes on tag_weapon_left (0x4B3290; tag_weapon_right on the right gun
--                            of a pair) while the weapon anim is the slice or the charge (8 / 9, 0x476290).
--
-- A GUN'S OWN MELEE (SWEP.QuickKnifeOwn; MW2's Tactical Knife M9, beretta_tactical_mp): its weapon file names its own
-- clip for meleeAnim and meleeChargeAnim, played on the gun's own viewmodel over meleeTime / meleeChargeTime, and its
-- own meleeDelay / meleeChargeDelay; the rest is MW2's melee above, whatever the server's knife. The knife MW2 puts on
-- tag_weapon_left then sits exactly on the gun's own knife (tag_knife, the same bolo; every frame of the clip), so the
-- pack's knife rig stays away.
--
-- INSANE COMMANDO LUNGE (a meme modifier, neither game's; mgbase_sv_insane_commando_lunge): with Commando, a press
-- with the crosshair on a living enemy, at any distance, takes the player to them (on their near side, facing them)
-- and plays the style's lunge stab. With no one on the crosshair, or nowhere to stand, the knife is the game's own.
--
-- The viewmodels: c_quick_knife_iw6.mdl (CoDTools/ghosts_fx_tools/quick_knife: Ghosts' arms rig with the knife on
-- tag_weapon_right, where Ghosts attaches it, 0x1402AEDE0) and c_quick_knife_iw4.mdl (CoDTools/mwc_mw2_equipment_20261015
-- "quickknife": MW2's viewhands with viewmodel_knife on tag_weapon_left, where MW2 attaches it), played over the gun,
-- whose viewmodel goes out of sight. The player's own c_hands (or MW rig gloves) ride the knife rig.
AddCSLuaFile()
require("mwc_hitreg")
require("mwc_perks")
-- the heroes' hands as Rig choices (also sends the module to clients)
require("mwc_hand_rigs")
require("mwc_iw7_melee")
module("mwc_quick_knife", package.seeall)

local styleConVar = CreateConVar("mgbase_sv_quickmelee", "0", {FCVAR_ARCHIVE, FCVAR_REPLICATED, FCVAR_NOTIFY},
    "The classic pack's quick melee: 0 Ghosts' knife, 1 Modern Warfare 2's knife.", 0, 1)
local insaneConVar = CreateConVar("mgbase_sv_insane_commando_lunge", "0", {FCVAR_ARCHIVE, FCVAR_REPLICATED, FCVAR_NOTIFY},
    "Meme: with Commando, the quick melee teleports to whoever the crosshair is on, at any distance, and lunges.", 0, 1)

STYLE_GHOSTS, STYLE_MW2 = 0, 1
MODE_NONE, MODE_SWIPE, MODE_UPPER, MODE_LOWER = 0, 1, 2, 3
RESULT_PENDING, RESULT_MISS, RESULT_HIT = 0, 1, 2

local FPS = 30
-- MW Base's bash pushes ragdolls with 100 force per damage point
local DAMAGE_FORCE = 100
local DAMAGE_ROLL = 4
local TRACE_BACK = 10

-- Ghosts: frames at 30 fps; Contact = the "contact" notetrack; BladeHide/BladeShow = the notetracks that hide the blade
-- while it's in the victim (the knife's tag_blade_off bone); Sounds = the viewmodel's push / pullout notetracks
local GHOSTS = {
    Model = "models/weapons/mwc/c_quick_knife_iw6.mdl",
    Damage = 135,
    SwipeTime = 0.8,
    ChargeTime = 1.16,
    ContactFloor = 0.2,
    RangeCharge = 128,
    RangeSwipe = 54,
    Spread = 12,
    TargetRange = 100,
    TargetMaxHeight = 36,
    TargetLineHeight = 18,
    LungeSpeed = 600,
    LungeMaxUp = 50,
    LungeStop = 30,
    ViewTurnRate = 10,
    -- where the knife anims hold tag_weapon, relative to its bind pose, in the view's frame (forward, left, up): nose
    -- down 82.9 degrees, the grip about 19 units under the eye. Identical in all seven anims.
    DropPos = Vector(2.737, -0.234, -8.603),
    DropAng = Angle(82.87, 0, 0),
    -- Ghosts blends between viewmodel anims; this is how long the gun takes to drop and come back (not from the game)
    DropBlend = 0.1,
    Anims = {
        slice = {Frames = 23},
        stab = {Frames = 30, Contact = 5, BladeHide = 4, BladeShow = 23,
            Sounds = {{14, "MWC_Ghosts.Knife.PushUpper"}, {18, "MWC_Ghosts.Knife.PulloutUpper"}}},
        stab_miss = {Frames = 12, Contact = 5},
        stab_crouched_hit = {Frames = 35, Contact = 5, BladeHide = 7, BladeShow = 23,
            Sounds = {{22, "MWC_Ghosts.Knife.PulloutLower"}}},
        stab_crouched_miss = {Frames = 35, Contact = 5},
        stab_prone_hit = {Frames = 30, Contact = 5, BladeHide = 4, BladeShow = 23,
            Sounds = {{14, "MWC_Ghosts.Knife.PushUpper"}, {18, "MWC_Ghosts.Knife.PulloutUpper"}}},
        stab_prone_miss = {Frames = 12, Contact = 5}
    }
}

-- MW2: the weapon file timers (meleeDelay / meleeChargeDelay / meleeTime / meleeChargeTime), player_meleeRange /
-- Width / Height, the hard-coded aim-assist melee range, its Commando range and the charge offset
local MW2 = {
    Model = "models/weapons/mwc/c_quick_knife_iw4.mdl",
    Damage = 135,
    SwipeDelay = 0.079,
    ChargeDelay = 0.1,
    SwipeTime = 0.8,
    ChargeTime = 1.159,
    Range = 64,
    Spread = 10,
    TargetRange = 128,
    TargetRangeCommando = 176,
    ChargeOffset = 30,
    MaxChargeDist = 255,
    ViewTurnRate = 40,
    -- the centre 320x240 of the 640x480 screen, as half-extents of the view
    Region = 0.5,
    -- a quarter of the screen beyond the gun's own place: wherever the anims hold it, the gun isn't in view
    GoneDrop = Vector(-200, 0, -200),
    Anims = {
        slice = {Frames = 23},
        stab = {Frames = 35, Sounds = {{0, "mwc_iw4.melee.knife_stab"}}}
    }
}

local STYLES = {[STYLE_GHOSTS] = GHOSTS, [STYLE_MW2] = MW2}

-- The IW Zombies heroes' quick melees as the knife's look (USER 2026-10-17: cosmetic, the Viewmodel panel under Rig;
-- mgbase_quickmelee_hero): their clips on IW7's viewhands (c_iw7_hero_melee.mdl, CoDTools/mwc_iw7_melee_20261017) in
-- place of the style's knife rig, swung with the player's own hands (USER: "I want the anims to still use C-Hands"; the
-- heroes' arms are Rig choices instead, mwc_hero_hands), each holding its own prop (USER 2026-10-19: the model's "prop"
-- bodygroup). Zombies in Spaceland's heroes and Rave in the Redwoods' (USER 2026-10-19). Timing, lunge and damage stay
-- the style's. As IW7's knife package plays them: the swipe the hero's slice, a lunge the fatal clip (the knife's lunge
-- kills in one) or the slice where the hero has none, a missed lunge the miss clip where the hero has one; a hero with
-- two of a clip takes turns. Hoff punches and the Nerd slaps: nothing in their hands.
-- The hero's own sounds replace the style's (USER 2026-10-17): the zombies characters' swing as the swing starts, and
-- at contact the hero's hit, its fatal take on a lunge (the knife's lunge kills in one, as the fatal clip says), or its
-- take for anything not alive. IW7 picks them by meleeImpactType; build_sounds.py names each hero's from the export's
-- files (INFERRED: IW7's alias tables aren't in it), except Attack of the Radioactive Thing's, READ from cp_town
-- (its knives' meleeImpactType user1-6 and the map bank's melee_user<N> aliases): other heroes' takes, each one's
-- below.
local HERO_MODEL = "models/weapons/mwc/c_iw7_hero_melee.mdl"
local HERO_SOUND = "mwc_iw7_hero_melee."

local function heroSounds(id, swing, fatal)
    return {Swing = HERO_SOUND .. (swing or "swing"), Hit = HERO_SOUND .. id .. "_hit",
        Fatal = HERO_SOUND .. id .. (fatal == false and "_hit" or "_fatal"), Env = HERO_SOUND .. id .. "_env"}
end

-- the hero rig's "prop" bodygroup, after its blank (melee_config.HERO_PROPS)
local HERO_PROPS = {"bottle", "spoon", "knuckles", "combat_knife", "drumstick", "glowstick", "microphone",
    "hockey_stick", "lipstick_knife", "elvira_dagger", "beaker"}
local HERO_PROP_INDEX = {}
for i, prop in ipairs(HERO_PROPS) do
    HERO_PROP_INDEX[prop] = i
end

-- each hero's prop (USER 10-17: "Jock's glass bottle, Valley girl's utensils, Soldier's reverse grip knife"), the rest
-- paired by the clips: the Rapper's punching fist wears the knuckles
local HEROES = {
    {Id = "rapper", Name = "Rapper", Prop = "knuckles", Slice = {"rapper_melee_slice"}, Fatal = {"rapper_melee_fatal"},
        Sounds = heroSounds("rapper")},
    {Id = "jock", Name = "Jock", Prop = "bottle", Slice = {"jock_melee_slice"}, Sounds = heroSounds("jock")},
    {Id = "nerd", Name = "Nerd", Slice = {"nerd_melee_slice"}, Fatal = {"nerd_melee_fatal"}, Sounds = heroSounds("nerd")},
    {Id = "valley_girl", Name = "Valley Girl", Prop = "spoon",
        Slice = {"valley_girl_melee_slice", "valley_girl_melee_slice_alt"},
        Fatal = {"valley_girl_melee_fatal", "valley_girl_melee_fatal_alt"}, Miss = {"valley_girl_melee_miss"},
        Sounds = heroSounds("valley_girl")},
    {Id = "hoff", Name = "Hoff", Slice = {"hoff_melee_slice"}, Fatal = {"hoff_melee_fatal"}, Sounds = heroSounds("hoff")},
    {Id = "soldier", Name = "Soldier", Prop = "combat_knife", Slice = {"soldier_melee_slice"},
        Sounds = heroSounds("chola", "soldier_swing", false)},
    -- Rave in the Redwoods (the Grunge's drumstick rides tag_accessory_right; Kevin Smith's hockey stick sounds as
    -- the golf club, INFERRED: his takes aren't in the export)
    {Id = "grunge", Name = "Grunge", Prop = "drumstick", Slice = {"grunge_melee_slice"}, Fatal = {"grunge_melee_fatal"},
        Sounds = heroSounds("grunge")},
    {Id = "raver", Name = "Raver", Prop = "glowstick", Slice = {"raver_melee_slice"}, Fatal = {"raver_melee_fatal"},
        Miss = {"raver_melee_miss"}, Sounds = heroSounds("raver")},
    {Id = "hiphop", Name = "Hip Hop", Prop = "microphone", Slice = {"zmb_hiphop_melee_1"},
        Fatal = {"zmb_hiphop_melee_1_fatal"}, Sounds = heroSounds("hiphop")},
    {Id = "kevin_smith", Name = "Kevin Smith", Prop = "hockey_stick", Slice = {"kevin_smith_melee_cross_check"},
        Sounds = heroSounds("kevin_smith")},
    -- Sally as Chola: her lipstick knife, its blade held out as her clips key it (no fatal take in the export)
    {Id = "chola", Name = "Chola", Prop = "lipstick_knife", Slice = {"chola_melee_slice"},
        Fatal = {"chola_melee_fatal"}, Sounds = heroSounds("chola", nil, false)},
    -- Attack of the Radioactive Thing (cp_town's knife packages: one clip for the hit, the kill and the miss); the
    -- Rebel punches and the Schoolgirl slaps bare-handed. Their sounds as cp_town gives them: the Rebel the Rapper's
    -- (user4), the Schoolgirl the Nerd's with the plain zombies swing (user1), Elvira the Valley Girl's with the
    -- knife swing (user5); the Soldier above is user3, Chola's with the knife swing
    {Id = "rebel", Name = "Rebel", Slice = {"rebel_melee"}, Sounds = heroSounds("rapper")},
    {Id = "schoolgirl", Name = "Schoolgirl", Slice = {"schoolgirl_melee"}, Sounds = heroSounds("nerd", "swing_zm")},
    {Id = "elvira", Name = "Elvira", Prop = "elvira_dagger", Slice = {"elvira_melee_slice"},
        Sounds = heroSounds("valley_girl", "soldier_swing")},
    -- the Scientist's package plays the plain knife swipe for a swipe, and for a lunge a clip that keys tag_ads alone:
    -- the same swing either way (USER 2026-10-20), the beaker in hand; his sounds are user2, the Jock's
    {Id = "scientist", Name = "Scientist", Prop = "beaker", Slice = {"knifemelee_swipe"}, Sounds = heroSounds("jock")}
}
-- the takes of each sound (sound/mwc/iw7/melee/hero_melee/<name>[_<i>].wav)
mwc_iw7_melee.AddSounds(HERO_SOUND, "mwc/iw7/melee/hero_melee/", {swing = 6, swing_zm = 6,
    valley_girl_hit = 4, valley_girl_fatal = 4, valley_girl_env = 1, nerd_hit = 3, nerd_fatal = 3, nerd_env = 1,
    hoff_hit = 3, hoff_fatal = 4, hoff_env = 1, jock_hit = 4, jock_fatal = 4, jock_env = 1,
    rapper_hit = 4, rapper_fatal = 4, rapper_env = 1, soldier_swing = 1,
    grunge_hit = 3, grunge_fatal = 3, grunge_env = 1, raver_hit = 3, raver_fatal = 3, raver_env = 1,
    hiphop_hit = 3, hiphop_fatal = 3, hiphop_env = 1, kevin_smith_hit = 4, kevin_smith_fatal = 4, kevin_smith_env = 1,
    chola_hit = 3, chola_env = 1})
-- each clip's last frame (30 fps)
local HERO_FRAMES = {
    hoff_melee_slice = 25, hoff_melee_fatal = 17, jock_melee_slice = 17, nerd_melee_slice = 17, nerd_melee_fatal = 17,
    rapper_melee_slice = 17, rapper_melee_fatal = 17, soldier_melee_slice = 17, valley_girl_melee_slice = 29,
    valley_girl_melee_slice_alt = 29, valley_girl_melee_fatal = 29, valley_girl_melee_fatal_alt = 29,
    valley_girl_melee_miss = 29, grunge_melee_slice = 17, grunge_melee_fatal = 17, raver_melee_slice = 17,
    raver_melee_fatal = 17, raver_melee_miss = 17, zmb_hiphop_melee_1 = 17, zmb_hiphop_melee_1_fatal = 17,
    kevin_smith_melee_cross_check = 17, chola_melee_slice = 17, chola_melee_fatal = 17,
    rebel_melee = 17, schoolgirl_melee = 17, elvira_melee_slice = 17, knifemelee_swipe = 18
}
-- the heroes' rig and sounds ship with the Infinite Warfare pack: without it the style is the plain knife
if not file.Exists(HERO_MODEL, "GAME") then HEROES = {} end
local HERO_BY_ID = {}
for _, hero in ipairs(HEROES) do
    HERO_BY_ID[hero.Id] = hero
end

function RegisterCosmetic(def)
    if not istable(def) or not isstring(def.Id) or def.Id == "" then return end
    if def.Model and not file.Exists(def.Model, "GAME") then return end
    if def.Model then def._Rig = {Model = def.Model} end
    if HERO_BY_ID[def.Id] then
        for i, h in ipairs(HEROES) do
            if h.Id == def.Id then
                HEROES[i] = def
                break
            end
        end
    else
        HEROES[#HEROES + 1] = def
    end
    HERO_BY_ID[def.Id] = def
end

-- the heroes, for the Viewmodel panel
function HeroCosmetics()
    return HEROES
end

-- The hero a player's quick melee is dressed as (mgbase_quickmelee_hero): their own client reads its choice and the
-- server reads it as userinfo; nobody else's client knows it. nil for the knife.
local function heroOf(ply)
    if not IsValid(ply) or not ply:IsPlayer() then return end
    local id
    if CLIENT then
        if ply ~= LocalPlayer() then return end
        local cv = GetConVar("mgbase_quickmelee_hero")
        id = cv and cv:GetString()
    else
        id = ply:GetInfo("mgbase_quickmelee_hero")
    end
    return HERO_BY_ID[id or ""]
end

-- the Insane Commando Lunge: how far the crosshair reaches, the gap left between the two hulls on arrival, and the
-- landing search: all around the target from the player's side (degrees off the line toward the player), a few steps
-- out each way, level with the target and a stair step up, the floor looked for below
local INSANE = {
    Reach = 32768,
    Gap = 2,
    Turns = {0, 45, -45, 90, -90, 135, -135, 180},
    StepOut = 8,
    Steps = 4,
    Lift = 18,
    Drop = 64
}

-- the fan past the centre ray, in units of the melee box (Ghosts unk_140875090, MW2 flt_69BF98: the same nine)
local FAN = {{0.5, 0}, {-0.5, 0}, {0, 0.5}, {0, -0.5}, {1, 1}, {-1, 1}, {1, -1}, {-1, -1}}

-- the guns MW2 swipes melee_swing_small with (its SMGs, pistols and machine pistols); the rest melee_swing_large
local SMALL_SWING = {["Submachine Guns"] = true, ["Pistols"] = true, ["Machine Pistols"] = true}

local frictionConVar = GetConVar("sv_friction")
local stopSpeedConVar = GetConVar("sv_stopspeed")

-- ---------------------------------------------------------------------------------------------------------------------
-- state: one networked int per weapon, mode + 4 * prone + 8 * result + 32 * style + 64 * insane (an Insane Commando
-- Lunge) + 128 * own (the gun's own melee)

local function readState(weapon)
    local s = weapon:GetQuickKnifeState()
    return s % 4, math.floor(s / 4) % 2 == 1, math.floor(s / 8) % 4, math.floor(s / 32) % 2, math.floor(s / 64) % 2 == 1,
        math.floor(s / 128) % 2 == 1
end

local function writeState(weapon, mode, prone, result, style, insane, own)
    weapon:SetQuickKnifeState(mode + (prone and 4 or 0) + result * 8 + style * 32 + (insane and 64 or 0)
        + (own and 128 or 0))
end

local function styleOf(weapon)
    local _, _, _, style = readState(weapon)
    return style, STYLES[style]
end

function Uses(weapon)
    if weapon.GetQuickKnifeState == nil then return false end
    if weapon.QuickKnife ~= nil then return weapon.QuickKnife == true end
    return weapon.Category == "Classic CoD"
end

-- the knife on screen (or its gun coming back up) for this weapon now
function IsActive(weapon)
    if weapon.GetQuickKnifeState == nil or weapon:GetQuickKnifeState() % 4 == MODE_NONE then return false end
    local _, data = styleOf(weapon)
    return CurTime() < weapon:GetQuickKnifeEnd() + (data.DropBlend or 0)
end

-- a lunge drives the player's velocity (the SetupMove hook below), so movement add-ons leave it alone meanwhile
function IsLunging(weapon)
    if weapon.GetQuickKnifeState == nil then return false end
    local mode, _, result, style = readState(weapon)
    if mode ~= MODE_UPPER and mode ~= MODE_LOWER then return false end
    local now, contact = CurTime(), weapon:GetQuickKnifeContact()
    if style == STYLE_MW2 then
        return now < contact + engine.TickInterval()
    end
    if result == RESULT_MISS then return now >= contact and now < contact + engine.TickInterval() end
    return result == RESULT_PENDING and now < contact and contact - now <= GHOSTS.ChargeTime
end

local function isProne(ply)
    if not ply:IsPlayer() then return false end
    if IW4Prone and IW4Prone.IsProne then return IW4Prone.IsProne(ply) == true end
    return ply.IsProne ~= nil and ply:IsProne() == true
end

local function isAlive(ent)
    if ent:IsPlayer() then return ent:Alive() end
    return ent:Health() > 0
end

local function hitAnim(mode, prone)
    if mode == MODE_SWIPE then return "slice" end
    if mode == MODE_LOWER then return "stab_crouched_hit" end
    return prone and "stab_prone_hit" or "stab"
end

local function missAnim(mode, prone)
    if mode == MODE_LOWER then return "stab_crouched_miss" end
    return prone and "stab_prone_miss" or "stab_miss"
end

-- ---------------------------------------------------------------------------------------------------------------------
-- the lunge target

local function isCandidate(ply, ent)
    if ent == ply or not isAlive(ent) then return false end
    if ent:IsPlayer() then
        return not (GAMEMODE.TeamBased and ent:Team() == ply:Team())
    end
    if not (ent:IsNPC() or ent:IsNextBot()) then return false end
    if ent:GetOwner() == ply or (ent.GetDogOwner ~= nil and ent:GetDogOwner() == ply) then return false end
    -- dispositions are server-side; the server's pick overrides a client that lunged at a friend
    if SERVER and ent:IsNPC() and ent:Disposition(ply) == D_LI then return false end
    return true
end

-- the target's box on screen as the view's tangent plane (x right, y up), nil when it's wholly behind: the FOV is the
-- 4:3 one, the screen assumed 16:9 (a player with no FOV set reads 0: Source's 90)
local function screenBox(ply, ent)
    local eye, ang = ply:EyePos(), ply:EyeAngles()
    local fwd, right, up = ang:Forward(), ang:Right(), ang:Up()
    local fov = ply:GetFOV()
    if fov <= 1 then fov = 90 end
    local tanY = math.tan(math.rad(fov * 0.5)) * 0.75
    local tanX = tanY * 16 / 9
    local mins, maxs = ent:WorldSpaceAABB()
    local loX, hiX, loY, hiY = math.huge, -math.huge, math.huge, -math.huge
    local inFront = false
    for i = 0, 7 do
        local corner = Vector(i % 2 == 0 and mins.x or maxs.x, i % 4 < 2 and mins.y or maxs.y, i < 4 and mins.z or maxs.z)
        local d = corner - eye
        local depth = d:Dot(fwd)
        if depth > 1 then
            inFront = true
            local x, y = d:Dot(right) / depth, d:Dot(up) / depth
            loX, hiX, loY, hiY = math.min(loX, x), math.max(hiX, x), math.min(loY, y), math.max(hiY, y)
        end
    end
    if not inFront then return nil end
    return loX / tanX, hiX / tanX, loY / tanY, hiY / tanY
end

-- Ghosts: the automelee region is the whole 640x480 screen
local function isOnScreen(ply, ent)
    local loX, hiX, loY, hiY = screenBox(ply, ent)
    return loX ~= nil and hiX >= -1 and loX <= 1 and hiY >= -1 and loY <= 1
end

local function isLungeValid(ply, ent)
    if isProne(ent) then return false end
    local from, to = ply:GetPos(), ent:GetPos()
    if math.abs(from.z - to.z) > GHOSTS.TargetMaxHeight then return false end
    if from:Distance(to) > GHOSTS.RangeCharge then return false end
    local tr = util.TraceLine({
        start = from + Vector(0, 0, GHOSTS.TargetLineHeight),
        endpos = to + Vector(0, 0, GHOSTS.TargetLineHeight),
        filter = ply,
        mask = MASK_PLAYERSOLID
    })
    return not tr.StartSolid and (tr.Fraction >= 1 or tr.Entity == ent)
end

-- Ghosts: the nearest-to-crosshair enemy within 100 units that's on screen, if 0x140234EA0 agrees
local function ghostsTarget(ply)
    -- no lunge off the ground, on a ladder or in noclip (0x140223220)
    if not ply:IsOnGround() or ply:GetMoveType() ~= MOVETYPE_WALK then return nil end
    local origin, eye, aim = ply:GetPos(), ply:EyePos(), ply:GetAimVector()
    local best, bestDot
    for _, ent in ipairs(ents.FindInSphere(origin, GHOSTS.TargetRange)) do
        if isCandidate(ply, ent) and origin:Distance(ent:GetPos()) <= GHOSTS.TargetRange and isOnScreen(ply, ent)
            and isLungeValid(ply, ent) then
            local dot = aim:Dot((ent:WorldSpaceCenter() - eye):GetNormalized())
            if best == nil or dot > bestDot then
                best, bestDot = ent, dot
            end
        end
    end
    return best
end

local function bonePos(ent, name)
    local bone = ent:LookupBone(name)
    local pos = bone and ent:GetBonePosition(bone)
    if pos and pos.x == pos.x and pos.y == pos.y and pos.z == pos.z then
        return pos
    end
    return ent:WorldSpaceCenter()
end

-- MW2's aim targets see a candidate's head from the eye (0x461010)
local function headVisible(ply, ent)
    local head = ent:IsPlayer() and bonePos(ent, "ValveBiped.Bip01_Head1") or ent:EyePos()
    local tr = util.TraceLine({start = ply:EyePos(), endpos = head, filter = ply, mask = MASK_SHOT})
    return tr.Fraction >= 1 or tr.Entity == ent
end

-- MW2: the aim-assist target nearest the crosshair whose box overlaps the centre region; returns it and its distance
local function mw2Target(ply)
    local movetype = ply:GetMoveType()
    if movetype == MOVETYPE_NOCLIP or movetype == MOVETYPE_OBSERVER then return nil end
    local range = mwc_perks.Has(ply, "specialty_extendedmelee") and MW2.TargetRangeCommando or MW2.TargetRange
    -- zoomed in, the region keeps its size in the world (0x45FAB0: x tan(cg_fov / 2) / tan(fov / 2))
    local desired = ply:IsPlayer() and ply.GetInfoNum and ply:GetInfoNum("fov_desired", 75) or 75
    local current = ply:GetFOV()
    if current <= 1 then current = desired end
    local region = MW2.Region * math.tan(math.rad(desired * 0.5)) / math.tan(math.rad(current * 0.5))
    local origin, eye, fwd = ply:GetPos(), ply:EyePos(), ply:GetAimVector()
    local best, bestKey, bestDist
    for _, ent in ipairs(ents.FindInSphere(origin, range)) do
        local dist = origin:Distance(ent:GetPos())
        if isCandidate(ply, ent) and dist <= range and (ent:GetPos() - eye):Dot(fwd) + ent:BoundingRadius() >= 0 then
            local loX, hiX, loY, hiY = screenBox(ply, ent)
            if loX ~= nil and hiX >= -region and loX <= region and hiY >= -region and loY <= region
                and headVisible(ply, ent) then
                local cx, cy = (loX + hiX) * 0.5, (loY + hiY) * 0.5
                local key = cx * cx + cy * cy
                if best == nil or key < bestKey then
                    best, bestKey, bestDist = ent, key, dist
                end
            end
        end
    end
    return best, bestDist
end

function FindLungeTarget(ply)
    if styleConVar:GetInt() == STYLE_MW2 then return (mw2Target(ply)) end
    return ghostsTarget(ply)
end

-- ---------------------------------------------------------------------------------------------------------------------
-- sounds: the lunge's start and contact have the viewer's own take (_plr, on their client) and everyone else's (_npc:
-- a predicted weapon's server sounds skip its owner); single player has only the server

local function emit(weapon, name)
    if CLIENT then
        if IsFirstTimePredicted() then weapon:EmitSound(name) end
    elseif game.SinglePlayer() then
        weapon:EmitSound(name)
    else
        weapon:EmitSound(name .. "NPC")
    end
end

-- MW2's swipe: the owner hears their gun's _plr take, everyone else the class's. A gun's own melee can name its
-- weapon file's meleeSwipeSoundPlayer / meleeSwipeSound (QuickKnifeOwn.SwingSound / SwingSoundOthers: the riot
-- shield's)
local function emitSwipe(weapon)
    local own = istable(weapon.QuickKnifeOwn) and weapon.QuickKnifeOwn or nil
    local mine = own and own.SwingSound or "mwc_iw4.melee.swing_plr"
    if CLIENT then
        if IsFirstTimePredicted() then weapon:EmitSound(mine) end
    elseif game.SinglePlayer() then
        weapon:EmitSound(mine)
    elseif own and own.SwingSoundOthers then
        weapon:EmitSound(own.SwingSoundOthers)
    else
        weapon:EmitSound(SMALL_SWING[weapon.SubCategory] and "mwc_iw4.melee.swing_small" or "mwc_iw4.melee.swing_large")
    end
end

-- one take for every listener
local function emitOnce(weapon, name)
    if CLIENT and not IsFirstTimePredicted() then return end
    weapon:EmitSound(name)
end

-- the knife's impact: the body take on the living, otherwise the surface's
local FLESH = {[MAT_FLESH] = true, [MAT_BLOODYFLESH] = true, [MAT_ALIENFLESH] = true, [MAT_ANTLION] = true}

-- (a gun's own melee: its meleeHitSound / meleeMissSound, QuickKnifeOwn.HitSound / MissSound)
local function impactSound(style, tr, living, own)
    if own and own.HitSound then
        return (living or FLESH[tr.MatType]) and own.HitSound or own.MissSound or own.HitSound
    end
    if style == STYLE_MW2 then
        return (living or FLESH[tr.MatType]) and "mwc_iw4.melee.knife_hit_body" or "mwc_iw4.melee.knife_hit_other"
    end
    if living or FLESH[tr.MatType] then return "MWC_Ghosts.Knife.HitBody" end
    if tr.MatType == MAT_SLOSH then return "MWC_Ghosts.Knife.HitWater" end
    return "MWC_Ghosts.Knife.HitOther"
end

-- ---------------------------------------------------------------------------------------------------------------------
-- start, contact, end (the QuickKnife task: tasks/task_quickknife.lua)

local function isActor(ent)
    return IsValid(ent) and (ent:IsPlayer() or ent:IsNPC() or ent:IsNextBot())
end

-- one ray: through the Ghosts hit registration when it's on (context), else Source's own trace
local function traceRay(ply, context, from, to)
    local tr = context and mwc_hitreg.TraceMelee(context, from, to)
        or util.TraceLine({start = from, endpos = to, filter = ply, mask = MASK_SHOT})
    if tr.Hit and not tr.HitSky then return tr end
    return nil
end

-- Ghosts: the centre ray's hit wins; past nothing, the fan (an actor at once, else the closest)
local function ghostsTrace(ply, range, context)
    local ang = ply:EyeAngles()
    local fwd, right, up = ang:Forward(), ang:Right(), ang:Up()
    local start = ply:EyePos() - fwd * TRACE_BACK
    local reach = start + fwd * range
    local centre = traceRay(ply, context, start, reach)
    if centre then return centre end

    local closest
    for _, ray in ipairs(FAN) do
        local tr = traceRay(ply, context, start, reach + right * (ray[1] * GHOSTS.Spread) + up * (ray[2] * GHOSTS.Spread))
        if tr and isActor(tr.Entity) then return tr end
        if tr and (closest == nil or tr.Fraction < closest.Fraction) then closest = tr end
    end
    return closest
end

-- MW2: all nine rays, the centre among them, an actor at once and otherwise the closest hit
local function mw2Trace(ply, context)
    local ang = ply:EyeAngles()
    local fwd, right, up = ang:Forward(), ang:Right(), ang:Up()
    local eye = ply:EyePos()
    local start, reach = eye - fwd * TRACE_BACK, eye + fwd * MW2.Range
    local closest = traceRay(ply, context, start, reach)
    if closest and isActor(closest.Entity) then return closest end
    for _, ray in ipairs(FAN) do
        local tr = traceRay(ply, context, start, reach + right * (ray[1] * MW2.Spread) + up * (ray[2] * MW2.Spread))
        if tr and isActor(tr.Entity) then return tr end
        if tr and (closest == nil or tr.Fraction <= closest.Fraction) then closest = tr end
    end
    return closest
end

local function stopVictim(ent)
    if ent:IsPlayer() then
        ent:SetVelocity(-ent:GetVelocity())
    elseif ent:IsNPC() then
        ent:SetLocalVelocity(vector_origin)
    end
end

-- a Ghosts lunge turns its victim to face the attacker; a player only when the stab kills (their view isn't Ghosts' to
-- turn)
local function faceAttacker(ent, ply, damage)
    local yaw = math.NormalizeAngle((ply:GetPos() - ent:GetPos()):Angle().y)
    if ent:IsPlayer() then
        if ent:Health() <= damage then
            local p = math.Clamp(math.NormalizeAngle(ent:EyeAngles().p), -89, 89)
            ent:SetEyeAngles(Angle(p, yaw, 0))
        end
    elseif ent:IsNPC() or ent:IsNextBot() then
        ent:SetAngles(Angle(0, yaw, 0))
    end
end

local function hurt(weapon, ply, tr, lunge, style)
    local ent = tr.Entity
    local data = STYLES[style]
    -- a gun's own melee hits for its weapon file's meleeDamage (the riot shield's 50), + rand % 5 as every melee
    local own = istable(weapon.QuickKnifeOwn) and weapon.QuickKnifeOwn or nil
    local damage = (own and own.Damage or data.Damage) + math.random(0, DAMAGE_ROLL)
    local living = isActor(ent) and isAlive(ent)
    if living then
        -- Ghosts stops the victim (0x1403DB130); MW2 leaves them be
        if style == STYLE_GHOSTS then
            stopVictim(ent)
            if lunge then faceAttacker(ent, ply, damage) end
        end
        -- the victim's blood colour: GMod's EffectData starts at 50, not BLOOD_COLOR_RED, and BloodImpact bled purple
        local color = ent:GetBloodColor()
        if color ~= DONT_BLEED then
            local blood = EffectData()
            blood:SetOrigin(tr.HitPos)
            blood:SetNormal(tr.HitNormal)
            blood:SetEntity(ent)
            blood:SetColor(color)
            util.Effect("BloodImpact", blood)
        end
    elseif tr.HitWorld then
        util.Decal("ManhackCut", tr.HitPos + tr.HitNormal, tr.HitPos - tr.HitNormal)
    end
    if tr.HitWorld or not IsValid(ent) then return end

    local dmg = DamageInfo()
    dmg:SetDamage(damage)
    dmg:SetAttacker(ply)
    dmg:SetInflictor(weapon)
    dmg:SetDamageType(DMG_SLASH)
    dmg:SetDamagePosition(tr.HitPos)
    dmg:SetDamageForce(tr.Normal * damage * DAMAGE_FORCE)
    ent:TakeDamageInfo(dmg)
end

local function resolve(weapon)
    local ply = weapon:GetOwner()
    local mode, prone, _, style, insane, own = readState(weapon)
    local lunge = mode == MODE_UPPER or mode == MODE_LOWER

    -- the Ghosts hit registration rewinds hitboxes itself; Source's lag compensation is only for when it's off
    local context = mwc_hitreg.MeleeContext(ply)
    local lagCompensate = SERVER and context == nil
    if lagCompensate then ply:LagCompensation(true) end
    local tr
    if style == STYLE_MW2 then
        tr = mw2Trace(ply, context)
    else
        tr = ghostsTrace(ply, lunge and GHOSTS.RangeCharge or GHOSTS.RangeSwipe, context)
    end
    if lagCompensate then ply:LagCompensation(false) end

    writeState(weapon, mode, prone, tr and RESULT_HIT or RESULT_MISS, style, insane, own)
    if tr == nil then return end

    local living = isActor(tr.Entity)
    local hero = not own and heroOf(ply)
    if hero then
        local sounds = hero.Sounds
        emitOnce(weapon, (living or FLESH[tr.MatType]) and (lunge and sounds.Fatal or sounds.Hit) or sounds.Env)
    else
        if lunge and style == STYLE_GHOSTS then
            emit(weapon, mode == MODE_LOWER and "MWC_Ghosts.Knife.HitLower" or "MWC_Ghosts.Knife.HitUpper")
        end
        emitOnce(weapon, impactSound(style, tr, living, own and istable(weapon.QuickKnifeOwn) and weapon.QuickKnifeOwn))
    end
    if SERVER then
        hurt(weapon, ply, tr, lunge, style)
    end
end

local function idleGun(weapon)
    local idle = weapon:GetIdleAnimation()
    if weapon:GetAnimation(idle) == nil then return end
    if weapon:HasFlag("UsingUnderbarrel") then
        weapon:PlayUnderbarrelAnimation(idle)
    else
        weapon:PlayViewModelAnimation(idle)
    end
end

-- Ghosts: the stab (or the low stab) with a lunge target, else the slice that traces at once
local function startGhosts(weapon, ply, now)
    local target = ghostsTarget(ply)
    local prone = isProne(ply)
    local mode, contact, finish
    if IsValid(target) then
        mode = target:IsPlayer() and target:Crouching() and MODE_LOWER or MODE_UPPER
        contact = now + math.max(GHOSTS.Anims[hitAnim(mode, prone)].Contact / FPS, GHOSTS.ContactFloor)
        finish = now + GHOSTS.ChargeTime
    else
        target = NULL
        mode, contact, finish = MODE_SWIPE, now, now + GHOSTS.SwipeTime
    end
    return target, mode, prone, contact, finish
end

-- MW2: the stab past the charge range, on the ground and off ladders (0x470370, 0x476290), else the slice; either way
-- the target (if any) keeps the view. Timers: the weapon file's (MW2's, or a gun's own melee)
local function startMW2(weapon, ply, now, timers)
    local target, dist = mw2Target(ply)
    local mode = MODE_SWIPE
    weapon:SetQuickKnifeDist(0)
    weapon:SetQuickKnifeYaw(0)
    if IsValid(target) then
        local chargeDist = math.min(math.floor(dist - MW2.ChargeOffset), MW2.MaxChargeDist)
        local spine = bonePos(target, "ValveBiped.Bip01_Spine4")
        weapon:SetQuickKnifeYaw((spine - ply:EyePos()):Angle().y)
        local onGround = ply:IsOnGround() and ply:GetMoveType() == MOVETYPE_WALK
        local mantling = ply.IW4IsMantling ~= nil and ply:IW4IsMantling() == true
        if chargeDist > MW2.Range and onGround and not mantling then
            mode = MODE_UPPER
            weapon:SetQuickKnifeDist(chargeDist)
        end
    else
        target = NULL
    end
    if mode == MODE_UPPER then
        return target, mode, false, now + timers.ChargeDelay, now + timers.ChargeTime
    end
    return target, mode, false, now + timers.SwipeDelay, now + timers.SwipeTime
end

-- the Insane Commando Lunge's target: whoever the crosshair is on, at any distance (rewound like the knife's rays)
local function insaneTarget(ply)
    local eye = ply:EyePos()
    local context = mwc_hitreg.MeleeContext(ply)
    local lagCompensate = SERVER and context == nil
    if lagCompensate then ply:LagCompensation(true) end
    local tr = traceRay(ply, context, eye, eye + ply:GetAimVector() * INSANE.Reach)
    if lagCompensate then ply:LagCompensation(false) end
    if tr == nil or not isActor(tr.Entity) or not isCandidate(ply, tr.Entity) then return nil end
    return tr.Entity
end

-- the box's half-width on the ground plane
local function hullRadius(mins, maxs)
    return math.max(-mins.x, maxs.x, -mins.y, maxs.y)
end

-- where the player lands: around the target (their near side first), just clear of them, with the target in sight. A
-- spot with floor under it beats one in the air (past a prop's edge, say); nil when there's nowhere to stand
local function insaneLanding(ply, target)
    local goal, origin = target:GetPos(), ply:GetPos()
    local away = Vector(origin.x - goal.x, origin.y - goal.y, 0)
    if away:Length() < 1 then
        away = -ply:GetAimVector()
    end
    local nearYaw = away:Angle().y

    local crouched = ply:Crouching()
    local mins, maxs
    if crouched then
        mins, maxs = ply:GetHullDuck()
    else
        mins, maxs = ply:GetHull()
    end
    local standoff = math.max(hullRadius(mins, maxs) + hullRadius(target:OBBMins(), target:OBBMaxs()) + INSANE.Gap,
        GHOSTS.LungeStop)
    local view = crouched and ply:GetViewOffsetDucked() or ply:GetViewOffset()
    local aimAt = target:WorldSpaceCenter()
    local hull = {mins = mins, maxs = maxs, filter = ply, mask = MASK_PLAYERSOLID}
    local midair

    for _, turn in ipairs(INSANE.Turns) do
        local dir = Angle(0, nearYaw + turn, 0):Forward()
        for step = 0, INSANE.Steps - 1 do
            local spot = goal + dir * (standoff + step * INSANE.StepOut)
            -- level with the target, then a stair step up (a hull resting on a prop's top can read as inside it)
            for lift = 0, INSANE.Lift, INSANE.Lift do
                local from = spot + Vector(0, 0, lift)
                hull.start, hull.endpos = from, from
                if not util.TraceHull(hull).StartSolid then
                    hull.endpos = from - Vector(0, 0, INSANE.Drop)
                    local floor = util.TraceHull(hull)
                    local land = floor.HitPos
                    local sight = util.TraceLine({start = land + view, endpos = aimAt, filter = {ply, target},
                        mask = MASK_SOLID_BRUSHONLY})
                    if sight.Fraction >= 1 then
                        if floor.Hit then return land end
                        midair = midair or land
                    end
                end
            end
        end
    end
    return midair
end

-- the Insane Commando Lunge: the warp's landing, and the style's lunge from there (no aim-assist rules, the stab
-- whatever the distance; MW2's on the weapon file's timers)
local function startInsane(weapon, ply, now, style, timers)
    if insaneConVar:GetInt() == 0 or not mwc_perks.Has(ply, "specialty_extendedmelee") then return nil end
    -- a gun set up before the warp's network var existed (until the map reloads) keeps the game's knife
    if weapon.SetQuickKnifeWarp == nil then return nil end
    if ply:GetMoveType() ~= MOVETYPE_WALK then return nil end
    local target = insaneTarget(ply)
    if target == nil then return nil end
    local land = insaneLanding(ply, target)
    if land == nil then return nil end
    weapon:SetQuickKnifeWarp(land)

    if style == STYLE_MW2 then
        local dist = land:Distance(target:GetPos())
        local spine = bonePos(target, "ValveBiped.Bip01_Spine4")
        weapon:SetQuickKnifeYaw((spine - land):Angle().y)
        weapon:SetQuickKnifeDist(math.max(math.floor(dist - MW2.ChargeOffset), 0))
        return target, MODE_UPPER, false, now + timers.ChargeDelay, now + timers.ChargeTime
    end
    local prone = isProne(ply)
    local mode = target:IsPlayer() and target:Crouching() and MODE_LOWER or MODE_UPPER
    local contact = now + math.max(GHOSTS.Anims[hitAnim(mode, prone)].Contact / FPS, GHOSTS.ContactFloor)
    return target, mode, prone, contact, now + GHOSTS.ChargeTime
end

-- the gun's own melee (SWEP.QuickKnifeOwn: its clips and timers), or nil
local function ownMelee(weapon)
    local own = weapon.QuickKnifeOwn
    if istable(own) then return own end
    return nil
end

function Start(weapon)
    local ply = weapon:GetOwner()
    local now = CurTime()
    local own = ownMelee(weapon)
    local style = (own ~= nil or styleConVar:GetInt() == STYLE_MW2) and STYLE_MW2 or STYLE_GHOSTS
    local timers = own or MW2
    local target, mode, prone, contact, finish = startInsane(weapon, ply, now, style, timers)
    local insane = target ~= nil
    if not insane then
        if style == STYLE_MW2 then
            target, mode, prone, contact, finish = startMW2(weapon, ply, now, timers)
        else
            target, mode, prone, contact, finish = startGhosts(weapon, ply, now)
        end
    end

    local speed = weapon.MeleeSpeedMultiplier
    if isnumber(speed) and speed > 0 and speed ~= 1 then
        contact = now + (contact - now) / speed
        finish = now + (finish - now) / speed
    end

    weapon:SetQuickKnifeTarget(target)
    weapon:SetQuickKnifeStart(now)
    weapon:SetQuickKnifeContact(contact)
    weapon:SetQuickKnifeEnd(finish)
    writeState(weapon, mode, prone, RESULT_PENDING, style, insane, own ~= nil)
    weapon:SetNextPrimaryFire(finish)
    weapon:SetNextSecondaryFire(finish)

    if own then
        -- the gun's own clip, meleeAnim for the slice and meleeChargeAnim for the charge
        weapon:PlayViewModelAnimation(mode == MODE_SWIPE and own.Animation or own.ChargeAnimation or own.Animation)
    else
        -- the gun idles under the knife (an interrupted reload's foley stops with it)
        idleGun(weapon)
    end
    local holdType = weapon.HoldTypes and weapon.HoldTypes[weapon:GetCurrentHoldType()]
    if holdType and holdType.Melee then
        weapon:PlayerGesture(GESTURE_SLOT_ATTACK_AND_RELOAD, holdType.Melee)
    end

    local hero = not own and heroOf(weapon:GetOwner())
    if hero then
        emitOnce(weapon, hero.Sounds.Swing)
        if style ~= STYLE_MW2 and mode == MODE_SWIPE then resolve(weapon) end
    elseif style == STYLE_MW2 then
        emitSwipe(weapon)
    elseif mode == MODE_SWIPE then
        emit(weapon, "MWC_Ghosts.Knife.Swing")
        resolve(weapon)
    else
        -- the lunge's start sound (events 48/49). The anim's melee_knife_stab_*_plr notetrack names a pre-mix of this,
        -- the push and the pullout, so it isn't played on top
        emit(weapon, mode == MODE_LOWER and "MWC_Ghosts.Knife.StartLower" or "MWC_Ghosts.Knife.StartUpper")
    end
end

-- the raise clip MW2 plays silently when a quick melee (or tactical knife melee) finishes
local function postMeleeDrawAnim(weapon)
    local getAnim = rawget(weapon:GetTable(), "GetAnimation")
    if not getAnim then return nil end
    if getAnim(weapon, "Draw_Quick") ~= nil then return "Draw_Quick" end
    if weapon:Clip1() <= 0 and getAnim(weapon, "Draw_Empty") ~= nil then return "Draw_Empty" end
    if getAnim(weapon, "Draw") ~= nil then return "Draw" end
    return nil
end

-- the task's Think: true once the knife is done
function Think(weapon)
    local mode, _, result, style, _, own = readState(weapon)
    if mode ~= MODE_NONE and result == RESULT_PENDING and CurTime() >= weapon:GetQuickKnifeContact() then
        resolve(weapon)
    end
    if CurTime() >= weapon:GetQuickKnifeEnd() then
        if style == STYLE_MW2 and (not own or weapon.Tactical) then
            local drawAnim = postMeleeDrawAnim(weapon)
            if drawAnim then
                if weapon:HasFlag("UsingUnderbarrel") then
                    weapon:PlayUnderbarrelAnimation(drawAnim, true)
                else
                    weapon:PlayViewModelAnimation(drawAnim, nil, true)
                end
            end
        end
        return true
    end
    return false
end

-- holstered or otherwise cut off: no knife left on screen, no lunge
function Stop(weapon)
    local _, _, _, style = readState(weapon)
    writeState(weapon, MODE_NONE, false, RESULT_PENDING, style)
    weapon:SetQuickKnifeEnd(0)
end

-- ---------------------------------------------------------------------------------------------------------------------
-- the lunge (predicted movement)

-- Source's ground friction runs after the move hook; a speed meant to stand has to be raised to come out of it
local function precompensate(ply, vx, vy)
    local speed = math.sqrt(vx * vx + vy * vy)
    if speed <= 0 or not ply:IsOnGround() then return vx, vy end
    local k = frictionConVar:GetFloat() * FrameTime()
    local stop = stopSpeedConVar:GetFloat()
    local want = speed / (1 - k) >= stop and speed / (1 - k) or speed + stop * k
    return vx * want / speed, vy * want / speed
end

local function lungeVelocity(ply, mv, target, contact)
    local now = CurTime()
    local t = contact - now
    local vel = mv:GetVelocity()
    local origin, goal = mv:GetOrigin(), target:GetPos()
    local awayX, awayY = origin.x - goal.x, origin.y - goal.y
    local dist = math.sqrt(awayX * awayX + awayY * awayY)
    local vx, vy = 0, 0

    if dist > GHOSTS.LungeStop then
        awayX, awayY = awayX / dist, awayY / dist
        local lead = target:GetVelocity()
        vx = (goal.x + awayX * GHOSTS.LungeStop - origin.x + lead.x * t) / t
        vy = (goal.y + awayY * GHOSTS.LungeStop - origin.y + lead.y * t) / t
        local speed = math.sqrt(vx * vx + vy * vy)
        if speed > GHOSTS.LungeSpeed then
            vx, vy = vx * GHOSTS.LungeSpeed / speed, vy * GHOSTS.LungeSpeed / speed
        end
        -- about to come within 30: stop there
        local ft = FrameTime()
        local nx, ny = origin.x + vx * ft - goal.x, origin.y + vy * ft - goal.y
        if nx * nx + ny * ny <= GHOSTS.LungeStop * GHOSTS.LungeStop then
            vx, vy = 0, 0
        end
    end

    vel.x, vel.y = precompensate(ply, vx, vy)
    vel.z = math.min(vel.z, GHOSTS.LungeMaxUp)
    return vel
end

local function ghostsLunge(ply, mv, weapon, result, contact, now)
    if result == RESULT_MISS then
        -- a missed lunge stops dead, once
        if now >= contact and now < contact + engine.TickInterval() then
            local vel = mv:GetVelocity()
            vel.x, vel.y = 0, 0
            mv:SetVelocity(vel)
        end
        return
    end
    if result ~= RESULT_PENDING or now >= contact or contact - now > GHOSTS.ChargeTime then return end

    local target = weapon:GetQuickKnifeTarget()
    local vel
    if IsValid(target) and isAlive(target) then
        vel = lungeVelocity(ply, mv, target, contact)
    else
        vel = mv:GetVelocity()
        vel.x, vel.y = 0, 0
    end
    mv:SetVelocity(vel)
    mv:SetForwardSpeed(0)
    mv:SetSideSpeed(0)
    mv:SetUpSpeed(0)
end

-- MW2's charge: along the yaw at 2 x distance / T falling evenly to 0 at T; each tick moves at its average speed, so the
-- dash covers the distance; at T it stops dead
local function mw2Lunge(ply, mv, weapon, contact, now)
    local start = weapon:GetQuickKnifeStart()
    local duration = contact - start
    local vel = mv:GetVelocity()
    if now >= contact then
        if now < contact + engine.TickInterval() then
            vel.x, vel.y = 0, 0
            mv:SetVelocity(vel)
        end
        return
    end
    local t = now - start
    local mid = math.min(t + FrameTime() * 0.5, duration)
    local speed = 2 * weapon:GetQuickKnifeDist() / duration * (1 - mid / duration)
    local dir = Angle(0, weapon:GetQuickKnifeYaw(), 0):Forward()
    vel.x, vel.y = precompensate(ply, dir.x * speed, dir.y * speed)
    mv:SetVelocity(vel)
    mv:SetForwardSpeed(0)
    mv:SetSideSpeed(0)
    mv:SetUpSpeed(0)
end

-- the Insane Commando Lunge's jump, once, on the first move after the press (predicted like the lunge)
local function warp(mv, weapon)
    local land = weapon:GetQuickKnifeWarp()
    if land:IsZero() then return end
    weapon:SetQuickKnifeWarp(vector_origin)
    mv:SetOrigin(land)
    mv:SetVelocity(vector_origin)
end

hook.Add("SetupMove", "MWCQuickKnife_Lunge", function(ply, mv)
    local weapon = ply:GetActiveWeapon()
    if not IsValid(weapon) or weapon.GetQuickKnifeState == nil then return end
    local mode, _, result, style, insane = readState(weapon)
    if mode ~= MODE_UPPER and mode ~= MODE_LOWER then return end
    if insane then warp(mv, weapon) end
    local now, contact = CurTime(), weapon:GetQuickKnifeContact()
    if style == STYLE_MW2 then
        mw2Lunge(ply, mv, weapon, contact, now)
    else
        ghostsLunge(ply, mv, weapon, result, contact, now)
    end
end)

if SERVER then return end

-- ---------------------------------------------------------------------------------------------------------------------
-- the view turns toward the target (client aim assist)

-- MW2's DiffTrack on an angle (0x5B3610 / 0x5B3590): the gap closes at rate x dt, and a step past it snaps there
local function diffTrackAngle(target, current, rate, dt)
    local gap = math.AngleDifference(target, current)
    local step = gap * rate * dt
    if math.abs(gap) <= 0.001 or math.abs(step) > math.abs(gap) then return math.NormalizeAngle(target) end
    return math.NormalizeAngle(current + step)
end

hook.Add("CreateMove", "MWCQuickKnife_ViewTurn", function(cmd)
    local ply = LocalPlayer()
    if not IsValid(ply) or not ply:Alive() then return end
    local weapon = ply:GetActiveWeapon()
    if not IsValid(weapon) or weapon.GetQuickKnifeState == nil then return end
    local mode, _, _, style, insane = readState(weapon)
    local now = CurTime()
    if mode == MODE_NONE or now >= weapon:GetQuickKnifeEnd() then return end
    local target = weapon:GetQuickKnifeTarget()
    if not IsValid(target) or not isAlive(target) then return end

    local eye = ply:EyePos()
    local ang = cmd:GetViewAngles()
    ang.p = math.Clamp(math.NormalizeAngle(ang.p), -89, 89)
    ang.y = math.NormalizeAngle(ang.y)

    if insane and now < weapon:GetQuickKnifeContact() then
        -- the Insane Commando Lunge locks on until the stab lands
        local aimAt = style == STYLE_MW2 and bonePos(target, "ValveBiped.Bip01_Spine4") or target:WorldSpaceCenter()
        local delta = aimAt - eye
        if delta:LengthSqr() < 1e-4 then return end
        local want = delta:Angle()
        ang.p = math.Clamp(math.NormalizeAngle(want.p), -89, 89)
        ang.y = math.NormalizeAngle(want.y)
    elseif style == STYLE_MW2 then
        -- MELEE_INIT and MELEE_END, not the hit's own frame
        local contact = weapon:GetQuickKnifeContact()
        if now >= contact and now < contact + engine.TickInterval() then return end
        local delta = bonePos(target, "ValveBiped.Bip01_Spine4") - eye
        if delta:LengthSqr() < 1e-4 then return end
        local want = delta:Angle()
        local wantP = math.Clamp(math.NormalizeAngle(want.p), -89, 89)
        local dt = FrameTime()
        ang.p = math.Clamp(diffTrackAngle(wantP, ang.p, MW2.ViewTurnRate, dt), -89, 89)
        ang.y = diffTrackAngle(want.y, ang.y, MW2.ViewTurnRate, dt)
    else
        if mode ~= MODE_UPPER and mode ~= MODE_LOWER then return end
        local delta = target:WorldSpaceCenter() - eye
        if delta:LengthSqr() < 1e-4 then return end
        local want = delta:Angle()
        local wantP = math.Clamp(math.NormalizeAngle(want.p), -89, 89)
        local f = math.min(GHOSTS.ViewTurnRate * FrameTime(), 1)
        ang.p = math.Clamp(ang.p + math.AngleDifference(wantP, ang.p) * f, -89, 89)
        ang.y = math.NormalizeAngle(ang.y + math.AngleDifference(want.y, ang.y) * f)
    end
    if ang.p ~= ang.p or ang.y ~= ang.y then return end
    ang.r = 0
    cmd:SetViewAngles(ang)
end)

-- ---------------------------------------------------------------------------------------------------------------------
-- the viewmodel

local ZERO_SCALE, ONE_SCALE = Vector(0, 0, 0), Vector(1, 1, 1)

local function bonemerged(model, parent)
    local ent = ClientsideModel(model, RENDERGROUP_VIEWMODEL)
    ent:SetNoDraw(true)
    ent:AddEffects(EF_BONEMERGE)
    ent:AddEffects(EF_BONEMERGE_FASTCULL)
    ent:SetParent(parent)
    return ent
end

function Remove(vm)
    local knife = vm.m_QuickKnife
    if not knife then return end
    for _, key in ipairs({"Model", "Hands", "Rig", "Gloves"}) do
        if IsValid(knife[key]) then knife[key]:Remove() end
    end
    vm.m_QuickKnife = nil
end

-- the knife rig of this style (another style's rig is thrown away)
local function knifeRig(vm, data)
    local knife = vm.m_QuickKnife
    if knife and IsValid(knife.Model) and knife.Path == data.Model then return knife end
    if knife then Remove(vm) end
    knife = {Path = data.Model}
    knife.Model = ClientsideModel(data.Model, RENDERGROUP_VIEWMODEL)
    knife.Model:SetNoDraw(true)
    knife.Blade = knife.Model:LookupBone("tag_blade_off")
    knife.Camera = knife.Model:LookupBone("tag_camera")
    -- the hero rig's props (one shown by hero)
    knife.PropGroup = knife.Model:FindBodygroupByName("prop")
    vm.m_QuickKnife = knife
    return knife
end

-- userinfo: the server plays the hero's sounds (heroOf)
local heroConVar = CreateClientConVar("mgbase_quickmelee_hero", "", true, true,
    "The quick melee's look: an IW Zombies hero's (rapper, jock, nerd, valley_girl, hoff, soldier, grunge, raver, " ..
    "hiphop, kevin_smith, chola, rebel, schoolgirl, elvira, scientist), or the knife.")
local HERO_RIG = {Model = HERO_MODEL}

local function heroCosmetic()
    return HERO_BY_ID[heroConVar:GetString()]
end

-- the hero's clip for the knife now, and its time from the press; one of two takes turns by swing
local function heroClip(hero, weapon, now)
    local mode, _, result = readState(weapon)
    local clips = hero.Slice
    if mode ~= MODE_SWIPE then
        if result == RESULT_MISS and now >= weapon:GetQuickKnifeContact() then
            clips = hero.Miss or hero.Slice
        else
            clips = hero.Fatal or hero.Slice
        end
    end
    local start = weapon:GetQuickKnifeStart()
    return clips[math.floor(start * 10) % #clips + 1], now - start
end

-- the knife anim and its time now: Ghosts' charge stab, its miss anim from contact on, or the slice; MW2's stab plays
-- through, hit or miss
local function currentAnim(weapon, now, style)
    local mode, prone, result = readState(weapon)
    local t = now - weapon:GetQuickKnifeStart()
    if mode == MODE_SWIPE then return "slice", t, false end
    if style == STYLE_MW2 then return "stab", t, true end
    local contact = weapon:GetQuickKnifeContact() - weapon:GetQuickKnifeStart()
    if result == RESULT_MISS and t >= contact then
        -- Ghosts restarts the miss anim at contact and blends into it; with no blending here it enters at its own
        -- contact frame, the pose the blend passes through
        local miss = missAnim(mode, prone)
        return miss, GHOSTS.Anims[miss].Contact / FPS + t - contact, false
    end
    return hitAnim(mode, prone), t, true
end

-- the viewmodel's sound notetracks passed since the last frame
local function playNotetracks(knife, weapon, anim, name, t)
    local key = weapon:GetQuickKnifeStart() .. name
    if knife.SoundKey ~= key then
        knife.SoundKey, knife.SoundTime = key, -1
    end
    for _, s in ipairs(anim.Sounds or {}) do
        local at = s[1] / FPS
        if knife.SoundTime < at and t >= at then
            weapon:EmitSound(s[2])
        end
    end
    knife.SoundTime = t
end

-- how far the gun is out: Ghosts eases down/up; MW2 drops at once then eases back up over MW2.DropBlend
local function dropWeight(weapon, now, style)
    local tbl = weapon:GetTable()
    local getStart, getEnd = rawget(tbl, "GetQuickKnifeStart"), rawget(tbl, "GetQuickKnifeEnd")
    local start, finish = getStart and getStart(weapon) or 0, getEnd and getEnd(weapon) or 0
    local blend = STYLES[style].DropBlend or 0
    local w
    if style == STYLE_MW2 then
        if now < start then
            w = 0
        elseif now < finish then
            w = 1
        elseif blend > 0 then
            w = 1 - (now - finish) / blend
        else
            w = 0
        end
    elseif now < start + GHOSTS.DropBlend then
        w = (now - start) / GHOSTS.DropBlend
    elseif now < finish then
        w = 1
    else
        w = 1 - (now - finish) / GHOSTS.DropBlend
    end
    w = math.Clamp(w, 0, 1)
    return w * w * (3 - 2 * w)
end

-- the melee on now is the gun's own, on its own viewmodel
local function isOwn(weapon)
    local _, _, _, _, _, own = readState(weapon)
    return own
end

-- SWEP:CalcView, between the viewmodel's CalcViewModelView and SetRenderOrigin: poses the knife rig where the gun's
-- viewmodel is, then drops the gun (pos/ang are changed in place)
function UpdateViewModel(weapon, vm, pos, ang)
    if isOwn(weapon) then
        if vm.m_QuickKnife then
            vm.m_QuickKnife.Active = false
            vm.m_QuickKnife.PendingDrawStart = nil
        end
        return
    end
    if not IsActive(weapon) then
        local knife = vm.m_QuickKnife
        if knife then
            knife.Active = false
            if knife.PendingDrawStart ~= nil then
                local now = CurTime()
                local tbl = weapon:GetTable()
                local getStart = rawget(tbl, "GetQuickKnifeStart")
                local start = getStart and getStart(weapon) or 0
                if start == knife.PendingDrawStart and now < (knife.PendingDrawEnd or 0) + 0.15
                    and vm.m_LastSequenceIndex == knife.ParkedSeq then
                    local dropPos, dropAng = LocalToWorld(MW2.GoneDrop, angle_zero, pos, ang)
                    pos:Set(dropPos)
                    ang:Set(dropAng)
                    return
                end
                knife.PendingDrawStart = nil
            end
        end
        return
    end

    local _, _, _, style = readState(weapon)
    local data = STYLES[style]
    -- a hero's look in place of the style's knife (its sounds still follow the style's anims below)
    local hero = heroCosmetic()
    local knife = knifeRig(vm, hero and (hero._Rig or HERO_RIG) or data)
    local model = knife.Model
    local now = CurTime()
    local name, t, hit = currentAnim(weapon, now, style)
    local anim = data.Anims[name]
    local seqName, seqTime, frames = name, t, anim.Frames
    if hero then
        seqName, seqTime = heroClip(hero, weapon, now)
        frames = (hero.Frames and hero.Frames[seqName]) or HERO_FRAMES[seqName] or 18
    end
    local seq = model:LookupSequence(seqName)
    if model:GetSequence() ~= seq then model:ResetSequence(seq) end
    model:SetCycle(math.Clamp(seqTime / (frames / FPS), 0, 1))

    local frame = t * FPS
    local hidden = not hero and hit and anim.BladeHide ~= nil and frame >= anim.BladeHide and frame < anim.BladeShow
    if knife.Blade then
        model:ManipulateBoneScale(knife.Blade, hidden and ZERO_SCALE or ONE_SCALE)
    end
    if hero and knife.PropGroup and knife.PropGroup >= 0 then
        model:SetBodygroup(knife.PropGroup, hero.Bodygroup or HERO_PROP_INDEX[hero.Prop] or 0)
    end
    -- (a hero's own swing and impacts play instead of the knife's)
    if not hero and now < weapon:GetQuickKnifeEnd() then
        playNotetracks(knife, weapon, anim, name, t)
    end

    model:SetRenderOrigin(pos)
    model:SetRenderAngles(ang)
    model:SetPos(pos)
    model:SetAngles(ang)
    model:InvalidateBoneCache()
    model:SetupBones()

    -- the knife rig's camera, the way mg_viewmodel reads the gun's (inverse tag_camera x the root)
    knife.CameraMatrix = nil
    local camera = knife.Camera and model:GetBoneMatrix(knife.Camera)
    local inverse = camera and camera:GetInverse()
    if inverse then
        local root = Matrix()
        root:SetTranslation(pos)
        root:SetAngles(ang)
        knife.CameraMatrix = inverse * root
    end

    local w = dropWeight(weapon, now, style)
    knife.Weight = w
    knife.Active = true
    if w > 0 then
        local dropPos, dropAng
        if style == STYLE_MW2 and now < weapon:GetQuickKnifeEnd() then
            if postMeleeDrawAnim(weapon) ~= nil then
                local tbl = weapon:GetTable()
                local getStart, getEnd = rawget(tbl, "GetQuickKnifeStart"), rawget(tbl, "GetQuickKnifeEnd")
                knife.PendingDrawStart = getStart and getStart(weapon) or 0
                knife.PendingDrawEnd = getEnd and getEnd(weapon) or 0
                knife.ParkedSeq = vm.m_LastSequenceIndex
            else
                knife.PendingDrawStart = nil
            end
            dropPos, dropAng = LocalToWorld(MW2.GoneDrop, angle_zero, pos, ang)
        else
            knife.PendingDrawStart = nil
            dropPos, dropAng = LocalToWorld(GHOSTS.DropPos * w, GHOSTS.DropAng * w, pos, ang)
        end
        pos:Set(dropPos)
        ang:Set(dropAng)
    end
end

-- mg_viewmodel:CalcView's camera: the knife anim's camera motion on top of the gun's, faded in and out with the drop
-- (the knife rig's tag_camera rests where the guns' do, so its matrix is the motion itself)
function Camera(vm)
    local knife = vm.m_QuickKnife
    if not knife or not knife.Active or not knife.CameraMatrix then return nil end
    local motion = knife.CameraMatrix
    local w = knife.Weight or 0
    if w < 1 then
        motion = Matrix()
        motion:SetTranslation(knife.CameraMatrix:GetTranslation() * w)
        motion:SetAngles(knife.CameraMatrix:GetAngles() * w)
    end
    local gun = vm.m_CameraAttachment
    return gun and gun * motion or motion
end

local function drawHands(knife, vm, flags)
    local model = knife.Model
    local ply = LocalPlayer()

    if IsValid(vm.m_CHands) and vm.m_CHands:CanDraw() then
        local source = ply:GetHands()
        if not IsValid(knife.Hands) then
            knife.Hands = bonemerged(source:GetModel(), model)
            function knife.Hands:GetPlayerColor()
                return LocalPlayer():GetPlayerColor()
            end
        end
        local hands = knife.Hands
        -- the player's hands, or the selectable c_arms rig they chose
        mwc_hand_rigs.Dress(hands, source)
        hands:SetRenderOrigin(LocalToWorld(-hands:OBBCenter(), angle_zero, model:GetRenderOrigin(), model:GetRenderAngles()))
        hands:DrawModel(flags)
        return
    end

    -- MW rig gloves (mgbase_rig / mgbase_gloves), the way mg_viewmodel layers them: rig on the arms, gloves on the rig
    if IsValid(vm.m_Gloves) and vm.m_Gloves:CanDraw() then
        local rig = MWC_RIGS[GetConVar("mgbase_rig"):GetString()]
        local gloves = MWC_GLOVES[GetConVar("mgbase_gloves"):GetString()]
        if not IsValid(knife.Rig) then knife.Rig = bonemerged(rig.Model, model) end
        if not IsValid(knife.Gloves) then knife.Gloves = bonemerged(gloves.Model, knife.Rig) end
        if knife.Rig:GetModel() ~= rig.Model then knife.Rig:SetModel(rig.Model) end
        if knife.Gloves:GetModel() ~= gloves.Model then knife.Gloves:SetModel(gloves.Model) end
        knife.Gloves:SetSkin(GetConVar("mgbase_gloves_skin"):GetInt())
        knife.Rig:SetupBones()
        knife.Gloves:DrawModel(flags)
    end
end

-- mg_viewmodel:Draw, after the gun: the knife and the arms holding it
function DrawViewModel(vm, weapon, flags)
    local knife = vm.m_QuickKnife
    if not knife or not knife.Active or not IsValid(knife.Model) or not IsActive(weapon) then return end
    if CurTime() >= weapon:GetQuickKnifeEnd() then return end
    knife.Model:DrawModel(flags)
    drawHands(knife, vm, flags)
end
