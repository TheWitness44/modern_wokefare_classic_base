-- The classic pack's quick melee in place of MW Base's bash: every gun in the "Classic CoD" category, and any other
-- mg_base gun that sets SWEP.QuickKnife = true (false opts a gun out). The knife isn't a weapon. The server's
-- mwc_sv_quickmelee picks the game: Call of Duty: Ghosts' knife (0), Modern Warfare 2's (1), and World at War's
-- KA-BAR (2) and Bowie Knife (3), which the World at War pack registers (RegisterStyle).
--
-- GHOSTS (iw6mp64_ship, IDA; meleeOverrideValues is false on MP guns, so engine defaults apply):
--   start 0x140234A40        standing lunge target picks stab (MELEE_STAND_HIT) or crouched-victim stab
--                            (MELEE_CROUCH_HIT); contact at the anim's "contact" notetrack (floored at 200 ms),
--                            swing duration meleeChargeTime (1160 ms). Otherwise MELEE_SWIPE traces immediately on
--                            frame 0 (EV_FIRE_MELEE_SWIPE 47) and runs iMeleeTime (800 ms; 530/533 ms for Tactical
--                            Knife animOverrides). specialty_fastermelee scales meleeTime, meleeChargeTime, and
--                            meleeChargeDelay by 0.65 (0x14023FCE0 / 0x140240040).
--   end 0x1402347D0          when MELEE_FIRE finishes on any weapon with knifeModel != NULL, enters WEAPON_MELEE_END
--                            (15), playing WEAP_QUICK_RAISE (Draw_Quick, blend 0.0) while keeping firing, ADS, reload,
--                            weapon switch, and re-melee locked for min(quickRaiseTime, 350 ms) (0x14022E360).
--   target 0x14013BFD0/FBB0  automelee range is 100 standing, 60 crouched or prone (0x14023FBB0), full 640x480 screen;
--                            lunge valid (0x140234EA0) requires standing attacker on ground, non-prone target within
--                            128 dist and 36 height, clear trace at +18 z.
--   lunge 0x140222B40/DC0    velocity leads target to 30 units short at up to 600 u/s (upward <= 50); stops within 30
--                            or if target dies; missed lunge zeroes horizontal velocity at contact (0x1403DB130) and
--                            switches to MELEE_MISS (0x140234DE0).
--   view 0x14013BB70/BD70    DiffTrackAngle (0x1404E02E0) toward target spine (j_spine4) at 10x/s during MELEE_INIT
--                            and MELEE_FIRE up to the "start_ragdoll" notetrack (0x1402195A0, or first 350 ms of a
--                            crouched automelee swipe); stops immediately on miss or WEAPON_MELEE_END.
--   trace 0x1403DAB90        from 10 units behind eye, 128 on lunge, 54 on swipe; centre ray first, then 8-ray fan to
--                            12x12 box. 135 + rand % 5 damage (0x1403DB440), EV_MELEE_BLOOD on tag_knife_fx.
--
-- MW2 (iw4mp, Steam build, IDA):
--   target 0x4608B0          nearest-to-crosshair enemy in front of view with j_head visible, within 128 origin-to-
--                            origin (176 with Commando), screen box overlapping zoom-scaled centre 320x240 of 640x480.
--   start 0x470370/0x470400  ANY target with dist > 30 (chargeDist = floor(dist - 30) in 1..255) on ground and not
--         0x476290           mantling sets PMF_MELEE_CHARGE and lunges chargeDist! If chargeDist <= 64 (dist 31..94),
--                            it plays slice (79 ms delay, 800 ms swing) and lunges chargeDist over 79 ms (0x470400).
--                            If chargeDist > 64 (dist > 94), it plays stab (100 ms delay, 1159 ms swing) and lunges
--                            chargeDist over 100 ms.
--   end 0x477E90             when MELEE_FIRE finishes on any weapon with knifeModel != NULL, enters WEAPON_MELEE_END
--                            (15), playing WEAP_QUICK_RAISE (0x14 = Draw_Quick, even when magazine is empty!) for the
--                            full quickRaiseTime while keeping fire/ADS/reload/switch/melee locked.
--   view 0x4608B0/0x4607A0   DiffTrackAngle toward j_spine4 at 40x/s ONLY during MELEE_INIT (13, before contact) and
--                            WEAPON_MELEE_END (15, during quickRaiseTime) — NOT during MELEE_FIRE (14).
--   trace 0x54F780           from 10 units behind eye, 64 long, 9 rays to 10x10 box; 135 + rand % 5 damage (0x54FAA0),
--                            EV_MELEE_BLOOD (53 -> 0x4B6A60) on tag_knife_fx, melee_knife_hit_shield on riot shields.
--
-- WORLD AT WAR (t4sp, IDA; the zombies guns' weapon files):
--   target 0x4022D0/0x402660 the same aim list as MW2: nearest to the crosshair within 128, box overlapping the centre
--                            320x240 of 640x480.
--   start 0x403580/0x420E70  a target 64 or more away sets the charge: stab, contact at 150 ms, 1000 ms swing. Nearer, or
--                            with no target: slash, contact at 50 ms, 500 ms swing. The clips are fitted to those times
--                            (0x464080), and the quick raise follows.
--   lunge 0x419FC0/0x413620  starts at sqrt(2 * 1200 * dist) along the target's yaw, in the air too, and slows by 1200 u/s
--                            a second until it runs out, with forward held (0x41A350), so not below a run.
--   view 0x4032C0            toward the target at 40x/s before contact only.
--   trace 0x54F980           from the eye, 64 long: the centre ray, then the corners of a 20x20 box, then across that box's
--                            top and bottom. The first thing hit is it, walls too.
--   damage 0x54FF60          meleeDamage (150 on the zombies guns) + rand % 5. With the Bowie (specialty_altmelee)
--                            perk_altMeleeDamage in its place, which Der Riese sets to 1000, and the Bowie's own clips.
AddCSLuaFile()
require("mwc_hitreg")
require("mwc_perks")
require("mwc_hand_rigs")
require("mwc_iw7_melee")
module("mwc_quick_knife", package.seeall)

local styleConVar = CreateConVar("mwc_sv_quickmelee", "0", {FCVAR_ARCHIVE, FCVAR_REPLICATED, FCVAR_NOTIFY},
    "The classic pack's quick melee: 0 Ghosts' knife, 1 Modern Warfare 2's knife, 2 World at War's knife, 3 World at " ..
    "War's Bowie Knife. The last two need the World at War pack.", 0, 3)
local insaneConVar = CreateConVar("mwc_sv_insane_commando_lunge", "0", {FCVAR_ARCHIVE, FCVAR_REPLICATED, FCVAR_NOTIFY},
    "Meme: with Commando, the quick melee teleports to whoever the crosshair is on, at any distance, and lunges.", 0, 1)

STYLE_GHOSTS, STYLE_MW2, STYLE_WAW, STYLE_WAW_BOWIE = 0, 1, 2, 3
MODE_NONE, MODE_SWIPE, MODE_UPPER, MODE_LOWER = 0, 1, 2, 3
RESULT_PENDING, RESULT_MISS, RESULT_HIT = 0, 1, 2

local FPS = 30
local DAMAGE_FORCE = 100
local DAMAGE_ROLL = 4
local TRACE_BACK = 10
local FASTER_MELEE_SCALE = 0.65
local SHIELD_CLASS = "mwc_iw4_riotshield"

local SMALL_SWING = {["Submachine Guns"] = true, ["Pistols"] = true, ["Machine Pistols"] = true}

local GHOSTS = {
    Name = "Call of Duty: Ghosts",
    Model = "models/weapons/mwc/c_quick_knife_iw6.mdl",
    Damage = 135,
    SwipeTime = 0.8,
    ChargeTime = 1.16,
    ContactFloor = 0.2,
    MaxQuickRaise = 0.35,
    SwipeTurnRemain = 0.45,
    RangeCharge = 128,
    RangeSwipe = 54,
    Spread = 12,
    TargetRange = 100,
    TargetRangeLow = 60,
    TargetMaxHeight = 36,
    TargetLineHeight = 18,
    LungeSpeed = 600,
    LungeMaxUp = 50,
    LungeStop = 30,
    ViewTurnRate = 10,
    Anims = {
        slice = {Frames = 23},
        stab = {Frames = 30, TotalFrames = 30, Contact = 5, BladeHide = 4, BladeShow = 23, EndTurn = 25,
            Sounds = {{14, "MWC_Ghosts.Knife.PushUpper"}, {18, "MWC_Ghosts.Knife.PulloutUpper"}}},
        stab_miss = {Frames = 12, Contact = 5},
        stab_crouched_hit = {Frames = 35, TotalFrames = 35, Contact = 5, BladeHide = 7, BladeShow = 23, EndTurn = 30,
            Sounds = {{22, "MWC_Ghosts.Knife.PulloutLower"}}},
        stab_crouched_miss = {Frames = 35, Contact = 5},
        stab_prone_hit = {Frames = 30, TotalFrames = 30, Contact = 5, BladeHide = 4, BladeShow = 23, EndTurn = 25,
            Sounds = {{14, "MWC_Ghosts.Knife.PushUpper"}, {18, "MWC_Ghosts.Knife.PulloutUpper"}}},
        stab_prone_miss = {Frames = 12, Contact = 5}
    }
}

local MW2 = {
    Name = "Modern Warfare 2",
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
    Region = 0.5,
    GoneDrop = Vector(-200, 0, -200),
    Anims = {
        slice = {Frames = 23},
        stab = {Frames = 35, Sounds = {{0, "mwc_iw4.melee.knife_stab"}}}
    },
    Sounds = {
        Swing = "mwc_iw4.melee.swing_plr",
        SwingSmall = "mwc_iw4.melee.swing_plr",
        SwingOthers = "mwc_iw4.melee.swing_large",
        SwingSmallOthers = "mwc_iw4.melee.swing_small",
        HitBody = "mwc_iw4.melee.knife_hit_body",
        HitOther = "mwc_iw4.melee.knife_hit_other"
    },
    SmallSwing = SMALL_SWING
}

-- World at War's rules, under each knife RegisterStyle adds
local WAW = {
    SwipeDelay = 0.05,
    ChargeDelay = 0.15,
    SwipeTime = 0.5,
    ChargeTime = 1,
    Range = 64,
    Spread = 10,
    TargetRange = 128,
    MaxChargeDist = 255,
    ChargeFriction = 1200,
    ChargeRunSpeed = 190,
    ChargeRunAccel = 1710,
    ViewTurnRate = 40,
    Region = 0.5
}

local STYLES = {[STYLE_GHOSTS] = GHOSTS, [STYLE_MW2] = MW2}

-- A quick melee with World at War's rules, one of the server's choices: Name (the menu's), Model, Damage, Sounds and
-- SmallSwing (as MW2's above) and Anims (slice and stab, each with Seq, the model's sequence, Frames at 30 fps, and
-- Sounds at those frames). Any rule can be given too.
function RegisterStyle(style, def)
    STYLES[style] = setmetatable(def, {__index = WAW})
end

function Styles()
    return STYLES
end

-- a client without the pack a style came with sees MW2's knife
local function dataOf(style)
    return STYLES[style] or MW2
end

-- The server's choice, or Ghosts' knife when the pack it came with isn't there. A shared MWC_QuickMeleeStyle hook can
-- return another style in its place (a gamemode's own).
local function chosenStyle()
    local style = styleConVar:GetInt()
    if not STYLES[style] then style = STYLE_GHOSTS end
    local override = hook.Run("MWC_QuickMeleeStyle", style)
    return STYLES[override] and override or style
end

local function usesWaWRules(style)
    return dataOf(style).ChargeFriction ~= nil
end

local HERO_MODEL = "models/weapons/mwc/c_iw7_hero_melee.mdl"
local HERO_SOUND = "mwc_iw7_hero_melee."

local function heroSounds(id, swing, fatal)
    return {Swing = HERO_SOUND .. (swing or "swing"), Hit = HERO_SOUND .. id .. "_hit",
        Fatal = HERO_SOUND .. id .. (fatal == false and "_hit" or "_fatal"), Env = HERO_SOUND .. id .. "_env"}
end

local HERO_PROPS = {"bottle", "spoon", "knuckles", "combat_knife", "drumstick", "glowstick", "microphone",
    "hockey_stick", "lipstick_knife", "elvira_dagger", "beaker"}
local HERO_PROP_INDEX = {}
for i, prop in ipairs(HERO_PROPS) do
    HERO_PROP_INDEX[prop] = i
end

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
    {Id = "grunge", Name = "Grunge", Prop = "drumstick", Slice = {"grunge_melee_slice"}, Fatal = {"grunge_melee_fatal"},
        Sounds = heroSounds("grunge")},
    {Id = "raver", Name = "Raver", Prop = "glowstick", Slice = {"raver_melee_slice"}, Fatal = {"raver_melee_fatal"},
        Miss = {"raver_melee_miss"}, Sounds = heroSounds("raver")},
    {Id = "hiphop", Name = "Hip Hop", Prop = "microphone", Slice = {"zmb_hiphop_melee_1"},
        Fatal = {"zmb_hiphop_melee_1_fatal"}, Sounds = heroSounds("hiphop")},
    {Id = "kevin_smith", Name = "Kevin Smith", Prop = "hockey_stick", Slice = {"kevin_smith_melee_cross_check"},
        Sounds = heroSounds("kevin_smith")},
    {Id = "chola", Name = "Chola", Prop = "lipstick_knife", Slice = {"chola_melee_slice"},
        Fatal = {"chola_melee_fatal"}, Sounds = heroSounds("chola", nil, false)},
    {Id = "rebel", Name = "Rebel", Slice = {"rebel_melee"}, Sounds = heroSounds("rapper")},
    {Id = "schoolgirl", Name = "Schoolgirl", Slice = {"schoolgirl_melee"}, Sounds = heroSounds("nerd", "swing_zm")},
    {Id = "elvira", Name = "Elvira", Prop = "elvira_dagger", Slice = {"elvira_melee_slice"},
        Sounds = heroSounds("valley_girl", "soldier_swing")},
    {Id = "scientist", Name = "Scientist", Prop = "beaker", Slice = {"knifemelee_swipe"}, Sounds = heroSounds("jock")}
}

mwc_iw7_melee.AddSounds(HERO_SOUND, "mwc/iw7/melee/hero_melee/", {swing = 6, swing_zm = 6,
    valley_girl_hit = 4, valley_girl_fatal = 4, valley_girl_env = 1, nerd_hit = 3, nerd_fatal = 3, nerd_env = 1,
    hoff_hit = 3, hoff_fatal = 4, hoff_env = 1, jock_hit = 4, jock_fatal = 4, jock_env = 1,
    rapper_hit = 4, rapper_fatal = 4, rapper_env = 1, soldier_swing = 1,
    grunge_hit = 3, grunge_fatal = 3, grunge_env = 1, raver_hit = 3, raver_fatal = 3, raver_env = 1,
    hiphop_hit = 3, hiphop_fatal = 3, hiphop_env = 1, kevin_smith_hit = 4, kevin_smith_fatal = 4, kevin_smith_env = 1,
    chola_hit = 3, chola_env = 1})

local HERO_FRAMES = {
    hoff_melee_slice = 25, hoff_melee_fatal = 17, jock_melee_slice = 17, nerd_melee_slice = 17, nerd_melee_fatal = 17,
    rapper_melee_slice = 17, rapper_melee_fatal = 17, soldier_melee_slice = 17, valley_girl_melee_slice = 29,
    valley_girl_melee_slice_alt = 29, valley_girl_melee_fatal = 29, valley_girl_melee_fatal_alt = 29,
    valley_girl_melee_miss = 29, grunge_melee_slice = 17, grunge_melee_fatal = 17, raver_melee_slice = 17,
    raver_melee_fatal = 17, raver_melee_miss = 17, zmb_hiphop_melee_1 = 17, zmb_hiphop_melee_1_fatal = 17,
    kevin_smith_melee_cross_check = 17, chola_melee_slice = 17, chola_melee_fatal = 17,
    rebel_melee = 17, schoolgirl_melee = 17, elvira_melee_slice = 17, knifemelee_swipe = 18
}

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

function HeroCosmetics()
    return HEROES
end

local function heroOf(ply)
    if not IsValid(ply) or not ply:IsPlayer() then return end
    local id
    if CLIENT then
        if ply ~= LocalPlayer() then return end
        local cv = GetConVar("mwc_quickmelee_hero")
        id = cv and cv:GetString()
    else
        id = ply:GetInfo("mwc_quickmelee_hero")
    end
    return HERO_BY_ID[id or ""]
end

local INSANE = {
    Reach = 32768,
    Gap = 2,
    Turns = {0, 45, -45, 90, -90, 135, -135, 180},
    StepOut = 8,
    Steps = 4,
    Lift = 18,
    Drop = 64
}

local FAN = {{0.5, 0}, {-0.5, 0}, {0, 0.5}, {0, -0.5}, {1, 1}, {-1, 1}, {1, -1}, {-1, -1}}

local frictionConVar = GetConVar("sv_friction")
local stopSpeedConVar = GetConVar("sv_stopspeed")

-- ---------------------------------------------------------------------------------------------------------------------
-- state: one networked int per weapon:
--   mode (0..3) + 4 * prone + 8 * result (0..3) + 32 * style (0..3) + 128 * insane + 256 * own + 512 * raised
--   + 1024 * bleed

local function readState(weapon)
    local s = weapon:GetQuickKnifeState()
    return s % 4,
        math.floor(s / 4) % 2 == 1,
        math.floor(s / 8) % 4,
        math.floor(s / 32) % 4,
        math.floor(s / 128) % 2 == 1,
        math.floor(s / 256) % 2 == 1,
        math.floor(s / 512) % 2 == 1,
        math.floor(s / 1024) % 2 == 1
end

local function writeState(weapon, mode, prone, result, style, insane, own, raised, bleed)
    weapon:SetQuickKnifeState(
        mode
        + (prone and 4 or 0)
        + result * 8
        + style * 32
        + (insane and 128 or 0)
        + (own and 256 or 0)
        + (raised and 512 or 0)
        + (bleed and 1024 or 0)
    )
end

local function nwFloat(weapon, getter)
    local fn = rawget(weapon:GetTable(), getter)
    return fn and fn(weapon) or 0
end

local function setNwFloat(weapon, setter, val)
    local fn = rawget(weapon:GetTable(), setter)
    if fn then fn(weapon, val) end
end

local function swingEndOf(weapon)
    local s = nwFloat(weapon, "GetQuickKnifeSwingEnd")
    if s > 0 then return s end
    return nwFloat(weapon, "GetQuickKnifeEnd")
end

local function ownMelee(weapon)
    local own = weapon.QuickKnifeOwn
    if istable(own) then return own end
    return nil
end

local function effectiveStyle(weapon)
    if istable(weapon.QuickKnifeGhosts) then return STYLE_GHOSTS end
    local own = ownMelee(weapon)
    if own ~= nil then
        if weapon.GhostsTactical and styleConVar:GetInt() == STYLE_GHOSTS then
            return STYLE_GHOSTS
        end
        return STYLE_MW2
    end
    return chosenStyle()
end

function Uses(weapon)
    if weapon.GetQuickKnifeState == nil then return false end
    if weapon.QuickKnife ~= nil then return weapon.QuickKnife == true end
    return weapon.Category == "Classic CoD"
end

-- WEAPON_MELEE_END (15): WEAP_QUICK_RAISE (Draw_Quick, never Draw_Empty) on any weapon with knifeModel != NULL.
-- MW2 (iw4mp 0x477E90) and World at War run the full quickRaiseTime; Ghosts caps WEAPON_MELEE_END at 350 ms
-- (iw6mp64 0x1402347D0).
local function postMeleeQuickRaise(weapon, style, ownTable)
    if ownTable and ownTable.NoQuickRaise then return nil, 0 end
    local getAnim = weapon.GetAnimation
    if not getAnim then return nil, 0 end

    weapon.m_bInMeleeQuickRaise = true
    local drawAnim
    if getAnim(weapon, "Draw_Quick") ~= nil then
        drawAnim = "Draw_Quick"
    elseif getAnim(weapon, "Draw") ~= nil then
        drawAnim = "Draw"
    end
    local len = 0
    if drawAnim and weapon.GetAnimLength then
        local translated = weapon.GetTranslatedAnimIndex and weapon:GetTranslatedAnimIndex(drawAnim) or drawAnim
        if getAnim(weapon, translated) ~= nil then
            len = weapon:GetAnimLength(drawAnim) or 0
        end
    end
    weapon.m_bInMeleeQuickRaise = nil

    if not drawAnim or len <= 0 then return nil, 0 end
    if style == STYLE_GHOSTS then
        return drawAnim, math.min(len, GHOSTS.MaxQuickRaise)
    end
    return drawAnim, len
end

local function triggerQuickRaiseAnim(weapon, style, ownTable)
    local drawAnim = postMeleeQuickRaise(weapon, style, ownTable)
    if not drawAnim then return end
    weapon.m_bInMeleeQuickRaise = true
    if weapon:HasFlag("UsingUnderbarrel") then
        weapon:PlayUnderbarrelAnimation(drawAnim, true)
    else
        weapon:PlayViewModelAnimation(drawAnim, nil, true)
    end
    weapon.m_bInMeleeQuickRaise = nil
end

-- True while the knife swing or its WEAPON_MELEE_END quick-raise lockout is active
function IsActive(weapon)
    if weapon.GetQuickKnifeState == nil or weapon:GetQuickKnifeState() % 4 == MODE_NONE then return false end
    return CurTime() < weapon:GetQuickKnifeEnd()
end

-- True only during MELEE_INIT + MELEE_FIRE (while the knife rig itself is on screen)
function IsSwinging(weapon)
    if weapon.GetQuickKnifeState == nil or weapon:GetQuickKnifeState() % 4 == MODE_NONE then return false end
    return CurTime() < swingEndOf(weapon)
end

-- CoD melee start gates:
-- * Cannot re-melee during MELEE_INIT (13), MELEE_FIRE (14), or WEAPON_MELEE_END (15).
-- * MW2 (0x476420) and World at War (0x421110): blocked whenever fWeaponPosFrac > 0 on a 2D overlay scope
--   (IW4AdsOverlay).
-- * Ghosts (0x140231DA0): blocked at full ADS (fWeaponPosFrac == 1.0) on a 2D overlay scope without canMeleeWithScope.
function CanStart(weapon)
    if IsActive(weapon) then return false end
    local style = effectiveStyle(weapon)
    if weapon.IW4AdsOverlay == true then
        local aim = weapon.GetAimDelta and weapon:GetAimDelta() or 0
        if style == STYLE_GHOSTS then
            if aim >= 1 and not weapon.CanMeleeWithScope then return false end
        else
            if aim > 0 then return false end
        end
    end
    return true
end

-- How long World at War's lunge lasts: until its friction has used up its speed
local function waWLungeTime(weapon, style)
    return math.sqrt(2 * weapon:GetQuickKnifeDist() / dataOf(style).ChargeFriction)
end

-- A lunge drives the player's velocity (SetupMove), so movement add-ons leave it alone meanwhile.
-- In MW2, ANY target with chargeDist > 0 sets PMF_MELEE_CHARGE (both 31..94u slice lunges and >94u stab lunges!).
function IsLunging(weapon)
    if weapon.GetQuickKnifeState == nil then return false end
    local mode, _, result, style = readState(weapon)
    if mode == MODE_NONE then return false end
    local now, contact = CurTime(), weapon:GetQuickKnifeContact()
    if usesWaWRules(style) then
        return now < weapon:GetQuickKnifeStart() + waWLungeTime(weapon, style)
    end
    if style == STYLE_MW2 then
        if weapon:GetQuickKnifeDist() <= 0 then return false end
        return now < contact + engine.TickInterval()
    end
    if mode ~= MODE_UPPER and mode ~= MODE_LOWER then return false end
    if result == RESULT_MISS then return now >= contact and now < contact + engine.TickInterval() end
    return result == RESULT_PENDING and now < contact and contact - now <= GHOSTS.ChargeTime
end

local function isProne(ply)
    if not IsValid(ply) or not ply:IsPlayer() then return false end
    if IW4Prone and IW4Prone.IsProne then return IW4Prone.IsProne(ply) == true end
    return ply.IsProne ~= nil and ply:IsProne() == true
end

local function isAlive(ent)
    if ent:IsPlayer() then return ent:Alive() end
    return ent:Health() > 0
end

local function isCrouchedVictim(ent)
    if not IsValid(ent) or isProne(ent) then return false end
    if ent:IsPlayer() then return ent:Crouching() end
    if ent.IsCrouching and ent:IsCrouching() then return true end
    local _, maxs = ent:GetCollisionBounds()
    if maxs and maxs.z > 20 and maxs.z <= 48 then return true end
    return false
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
    if SERVER and ent:IsNPC() and ent:Disposition(ply) == D_LI then return false end
    return true
end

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

local function isOnScreen(ply, ent)
    local loX, hiX, loY, hiY = screenBox(ply, ent)
    return loX ~= nil and hiX >= -1 and loX <= 1 and hiY >= -1 and loY <= 1
end

local function bonePos(ent, name)
    local bone = ent:LookupBone(name)
    local pos = bone and ent:GetBonePosition(bone)
    if pos and pos.x == pos.x and pos.y == pos.y and pos.z == pos.z then
        return pos
    end
    return nil
end

local SPINE_BONES = {"ValveBiped.Bip01_Spine4", "ValveBiped.Bip01_Spine2", "j_spine4", "j_spineupper"}

local function spinePos(ent)
    for _, name in ipairs(SPINE_BONES) do
        local pos = bonePos(ent, name)
        if pos then return pos end
    end
    return ent:WorldSpaceCenter()
end

local function headPos(ent)
    if ent:IsPlayer() then
        return bonePos(ent, "ValveBiped.Bip01_Head1") or ent:EyePos()
    end
    return bonePos(ent, "ValveBiped.Bip01_Head1") or bonePos(ent, "j_head") or ent:EyePos()
end

-- Ghosts PM_ShouldMeleeCharge (0x140234EA0): standing attacker (sub_140221150 == 0), on ground, non-prone victim,
-- |dz| <= 36, dist <= 128, clear trace at +18 z
local function isLungeValid(ply, ent)
    if ply:Crouching() or isProne(ply) then return false end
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

-- Ghosts automelee target (0x14013BFD0 + 0x14023FBB0):
--   range = 60 when crouched/prone, 100 when standing; skipped when leaning (0x14013BB70: ps->leanf != 0).
--   Returns (lungeTarget, autoTarget): lungeTarget is non-nil only when 0x140234EA0 approves a standing lunge stab;
--   autoTarget is non-nil for crouched automelee swipes so 0x1402195A0 view-turn still assists for 350 ms.
local function ghostsTargets(ply, weapon)
    if not ply:IsOnGround() or ply:GetMoveType() ~= MOVETYPE_WALK then return nil, nil end
    if weapon and weapon.GetLeanFraction and weapon:GetLeanFraction() ~= 0 then return nil, nil end
    local lowStance = ply:Crouching() or isProne(ply)
    local range = lowStance and GHOSTS.TargetRangeLow or GHOSTS.TargetRange
    local origin = ply:GetPos()
    local best, bestKey
    for _, ent in ipairs(ents.FindInSphere(origin, range)) do
        local dist = origin:Distance(ent:GetPos())
        if isCandidate(ply, ent) and dist <= range then
            local loX, hiX, loY, hiY = screenBox(ply, ent)
            if loX ~= nil and hiX >= -1 and loX <= 1 and hiY >= -1 and loY <= 1 then
                local cx, cy = (loX + hiX) * 0.5, (loY + hiY) * 0.5
                local key = cx * cx + cy * cy
                if best == nil or key < bestKey then
                    best, bestKey = ent, key
                end
            end
        end
    end
    if not IsValid(best) then return nil, nil end
    if isLungeValid(ply, best) then
        return best, best
    end
    -- 0x14013BFD0: prone attackers don't set meleeChargeDist; crouched attackers do
    if not isProne(ply) then
        return nil, best
    end
    return nil, nil
end

local function headVisible(ply, ent)
    local tr = util.TraceLine({start = ply:EyePos(), endpos = headPos(ent), filter = ply, mask = MASK_SHOT})
    return tr.Fraction >= 1 or tr.Entity == ent
end

-- MW2 (0x4608B0) and World at War (0x402660): the aim-assist target nearest the crosshair whose box overlaps the
-- centre 320x240 region, and how far away it is
local function regionTarget(ply, data)
    local movetype = ply:GetMoveType()
    if movetype == MOVETYPE_NOCLIP or movetype == MOVETYPE_OBSERVER then return nil end
    local range = mwc_perks.Has(ply, "specialty_extendedmelee") and data.TargetRangeCommando or data.TargetRange
    local desired = ply:IsPlayer() and ply.GetInfoNum and ply:GetInfoNum("fov_desired", 75) or 75
    local current = ply:GetFOV()
    if current <= 1 then current = desired end
    local region = data.Region * math.tan(math.rad(desired * 0.5)) / math.tan(math.rad(current * 0.5))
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
    local style = chosenStyle()
    if style ~= STYLE_GHOSTS then return (regionTarget(ply, dataOf(style))) end
    local lungeTarget = ghostsTargets(ply, IsValid(ply) and ply:GetActiveWeapon() or nil)
    return lungeTarget
end

-- ---------------------------------------------------------------------------------------------------------------------
-- sounds

local function emit(weapon, name)
    if CLIENT then
        if IsFirstTimePredicted() then weapon:EmitSound(name) end
    elseif game.SinglePlayer() then
        weapon:EmitSound(name)
    else
        weapon:EmitSound(name .. "NPC")
    end
end

local function emitSwipe(weapon, data)
    local own = istable(weapon.QuickKnifeOwn) and weapon.QuickKnifeOwn or nil
    local sounds, small = data.Sounds, data.SmallSwing[weapon.SubCategory]
    local mine = own and own.SwingSound or small and sounds.SwingSmall or sounds.Swing
    if CLIENT then
        if IsFirstTimePredicted() then weapon:EmitSound(mine) end
    elseif game.SinglePlayer() then
        weapon:EmitSound(mine)
    elseif own and own.SwingSoundOthers then
        weapon:EmitSound(own.SwingSoundOthers)
    else
        weapon:EmitSound(small and sounds.SwingSmallOthers or sounds.SwingOthers)
    end
end

local function emitOnce(weapon, name)
    if CLIENT and not IsFirstTimePredicted() then return end
    weapon:EmitSound(name)
end

local FLESH = {[MAT_FLESH] = true, [MAT_BLOODYFLESH] = true, [MAT_ALIENFLESH] = true, [MAT_ANTLION] = true}

local function isShieldEntity(ent)
    return IsValid(ent) and ent:GetClass() == SHIELD_CLASS
end

local function impactSound(style, tr, living, own, hitShield)
    if own and own.HitSound then
        if hitShield then return own.MissSound or own.HitSound end
        return (living or FLESH[tr.MatType]) and own.HitSound or own.MissSound or own.HitSound
    end
    if hitShield then
        return "mwc_iw4s.melee_knife_hit_shield"
    end
    if style ~= STYLE_GHOSTS then
        local sounds = dataOf(style).Sounds
        return (living or FLESH[tr.MatType]) and sounds.HitBody or sounds.HitOther
    end
    if living or FLESH[tr.MatType] then return "MWC_Ghosts.Knife.HitBody" end
    if tr.MatType == MAT_SLOSH then return "MWC_Ghosts.Knife.HitWater" end
    return "MWC_Ghosts.Knife.HitOther"
end

-- ---------------------------------------------------------------------------------------------------------------------
-- start, contact, end (tasks/task_quickknife.lua)

local function isActor(ent)
    return IsValid(ent) and (ent:IsPlayer() or ent:IsNPC() or ent:IsNextBot())
end

local function traceRay(ply, context, from, to)
    local tr = context and mwc_hitreg.TraceMelee(context, from, to)
        or util.TraceLine({start = from, endpos = to, filter = ply, mask = MASK_SHOT})
    if tr.Hit and not tr.HitSky then return tr end
    return nil
end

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

local function waWTrace(ply, context, data)
    local ang = ply:EyeAngles()
    local eye = ply:EyePos()
    local reach = eye + ang:Forward() * data.Range
    local side, up = ang:Right() * data.Spread, ang:Up() * data.Spread
    local topLeft, topRight = reach - side + up, reach + side + up
    local bottomLeft, bottomRight = reach - side - up, reach + side - up
    return traceRay(ply, context, eye, reach)
        or traceRay(ply, context, eye, topLeft)
        or traceRay(ply, context, eye, topRight)
        or traceRay(ply, context, eye, bottomLeft)
        or traceRay(ply, context, eye, bottomRight)
        or traceRay(ply, context, topLeft, topRight)
        or traceRay(ply, context, bottomLeft, bottomRight)
end

local function stopVictim(ent)
    if ent:IsPlayer() then
        ent:SetVelocity(-ent:GetVelocity())
    elseif ent:IsNPC() then
        ent:SetLocalVelocity(vector_origin)
    end
end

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

local function hurt(weapon, ply, tr, lunge, style, useOwn)
    local ent = tr.Entity
    local data = dataOf(style)
    local own = useOwn and ownMelee(weapon) or nil
    local gknife = istable(weapon.QuickKnifeGhosts) and weapon.QuickKnifeGhosts or nil
    local damage = (own and own.Damage or gknife and gknife.Damage or data.Damage) + math.random(0, DAMAGE_ROLL)
    local living = isActor(ent) and isAlive(ent)
    if living then
        if style == STYLE_GHOSTS then
            stopVictim(ent)
            if lunge then faceAttacker(ent, ply, damage) end
        end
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

-- MWC_MeleeSwing (server): the swing's middle line, for what stands in its way without stopping a trace (map glass)
local function announceSwing(ply, tr, range)
    local eye = ply:EyePos()
    hook.Run("MWC_MeleeSwing", ply, eye, tr and tr.HitPos or eye + ply:EyeAngles():Forward() * range)
end

local function resolve(weapon)
    local ply = weapon:GetOwner()
    local mode, prone, _, style, insane, own, raised = readState(weapon)
    local lunge = mode == MODE_UPPER or mode == MODE_LOWER

    local context = mwc_hitreg.MeleeContext(ply)
    local lagCompensate = SERVER and context == nil
    if lagCompensate then ply:LagCompensation(true) end
    local tr
    if usesWaWRules(style) then
        tr = waWTrace(ply, context, dataOf(style))
    elseif style == STYLE_MW2 then
        tr = mw2Trace(ply, context)
    else
        tr = ghostsTrace(ply, lunge and GHOSTS.RangeCharge or GHOSTS.RangeSwipe, context)
    end
    if lagCompensate then ply:LagCompensation(false) end
    if SERVER then
        announceSwing(ply, tr, dataOf(style).Range or lunge and GHOSTS.RangeCharge or GHOSTS.RangeSwipe)
    end

    local hitEnt = tr ~= nil and tr.Entity or nil
    local hitShield = hitEnt ~= nil and isShieldEntity(hitEnt)
    local living = hitEnt ~= nil and not hitShield and isActor(hitEnt) and isAlive(hitEnt)
    local ownTable = own and ownMelee(weapon) or nil
    local bleed = hitEnt ~= nil and living and not (ownTable and ownTable.NoKnifeBlood) and hitEnt:GetBloodColor() ~= DONT_BLEED

    writeState(weapon, mode, prone, tr and RESULT_HIT or RESULT_MISS, style, insane, own, raised, bleed)
    if tr == nil then return end

    local hero = not own and heroOf(ply)
    if hero then
        local sounds = hero.Sounds
        emitOnce(weapon, (living or FLESH[tr.MatType]) and (lunge and sounds.Fatal or sounds.Hit) or sounds.Env)
    else
        if lunge and style == STYLE_GHOSTS and not hitShield then
            emit(weapon, mode == MODE_LOWER and "MWC_Ghosts.Knife.HitLower" or "MWC_Ghosts.Knife.HitUpper")
        end
        emitOnce(weapon, impactSound(style, tr, living, ownTable, hitShield))
    end
    if SERVER then
        hurt(weapon, ply, tr, lunge, style, own)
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

-- Both MW2 (0x473DB0) and Ghosts (0x14022FD40) instantly zero fWeaponPosFrac on melee start and hold it at 0 through
-- WEAPON_MELEE_END (15), so the knife never spawns shifted to the gun's iron-sight/scope offset or zoomed VM FOV.
local function snapOutOfAds(weapon)
    weapon:RemoveFlag("Aiming")
    weapon:SetAimDelta(0)
    if CLIENT then
        if weapon.Camera then
            weapon.Camera.AimDelta = 0
        end
        local vm = weapon.GetViewModel and weapon:GetViewModel()
        if IsValid(vm) then
            vm.m_AimDelta = 0
            vm.m_ZoomDelta = 0
        end
    end
end

-- Ghosts (0x140234A40 + 0x14023FCE0 + 0x140240040):
--   * standing lunge target -> stab / stab_crouched_hit (1160 ms, contact >= 200 ms), two-handed knifeModel rig even
--     when Tactical Knife is equipped (0x14023B890 only overrides type 9 MELEE_SWIPE!).
--   * otherwise -> swipe (0 ms contact EV_FIRE_MELEE_SWIPE; 530/533 ms gun Melee_Own with Tactical Knife, 800 ms plain).
--   * specialty_fastermelee scales meleeTime, meleeChargeTime, and meleeChargeDelay by 0.65.
local function startGhosts(weapon, ply, now)
    local lungeTarget, autoTarget = ghostsTargets(ply, weapon)
    local prone = isProne(ply)
    local gknife = istable(weapon.QuickKnifeGhosts) and weapon.QuickKnifeGhosts or nil
    local perkScale = mwc_perks.Has(ply, "specialty_fastermelee") and FASTER_MELEE_SCALE or 1
    local tacOwn = weapon.GhostsTactical and ownMelee(weapon) or nil

    if gknife and gknife.Fast then
        local target = IsValid(autoTarget) and autoTarget or NULL
        local swipeTime = (gknife.SwipeTime or 0.5) * perkScale
        return target, MODE_SWIPE, prone, now, now + swipeTime, false
    end

    if IsValid(lungeTarget) then
        local mode = isCrouchedVictim(lungeTarget) and MODE_LOWER or MODE_UPPER
        local animContact = (GHOSTS.Anims[hitAnim(mode, prone)].Contact / FPS) * perkScale
        local contact = now + math.max(animContact, GHOSTS.ContactFloor)
        local swingEnd = now + GHOSTS.ChargeTime * perkScale
        return lungeTarget, mode, prone, contact, swingEnd, false
    end

    local target = IsValid(autoTarget) and autoTarget or NULL
    if tacOwn then
        local swipeTime = (tacOwn.SwipeTime or 0.53) * perkScale
        return target, MODE_SWIPE, prone, now, now + swipeTime, true
    end
    return target, MODE_SWIPE, prone, now, now + GHOSTS.SwipeTime * perkScale, false
end

local function isMantling(ply)
    return ply.IW4IsMantling ~= nil and ply:IW4IsMantling() == true
end

-- MW2 (0x4608B0 + 0x470370 + 0x470400 + 0x476290):
--   * ANY valid target with chargeDist = floor(dist - 30) > 0 (on ground, not mantling) sets QuickKnifeDist and lunges!
--   * 0 < chargeDist <= 64 (dist 31..94): plays slice (SwipeDelay 79 ms, SwipeTime 800 ms) and lunges over 79 ms!
--   * chargeDist > 64 (dist > 94): plays stab (ChargeDelay 100 ms, ChargeTime 1159 ms) and lunges over 100 ms!
local function startMW2(weapon, ply, now, timers, useOwn)
    local target, dist = regionTarget(ply, MW2)
    local mode = MODE_SWIPE
    weapon:SetQuickKnifeDist(0)
    weapon:SetQuickKnifeYaw(0)
    if IsValid(target) then
        local chargeDist = math.min(math.floor(dist - MW2.ChargeOffset), MW2.MaxChargeDist)
        local spine = spinePos(target)
        weapon:SetQuickKnifeYaw((spine - ply:EyePos()):Angle().y)
        local onGround = ply:IsOnGround() and ply:GetMoveType() == MOVETYPE_WALK
        if chargeDist > 0 and onGround and not isMantling(ply) then
            weapon:SetQuickKnifeDist(chargeDist)
            if chargeDist > MW2.Range then
                mode = MODE_UPPER
            end
        end
    else
        target = NULL
    end
    if mode == MODE_UPPER then
        return target, mode, false, now + timers.ChargeDelay, now + timers.ChargeTime, useOwn
    end
    return target, mode, false, now + timers.SwipeDelay, now + timers.SwipeTime, useOwn
end

-- World at War (0x403580 + 0x420E70): a target at arm's length or nearer gets the slash; a farther one the stab and a
-- lunge the whole way to it
local function startWaW(weapon, ply, now, data)
    local target, dist = regionTarget(ply, data)
    weapon:SetQuickKnifeDist(0)
    weapon:SetQuickKnifeYaw(0)
    if target == nil or dist < data.Range or isProne(ply) then
        return target or NULL, MODE_SWIPE, false, now + data.SwipeDelay, now + data.SwipeTime, false
    end
    if ply:GetMoveType() == MOVETYPE_WALK and not isMantling(ply) then
        weapon:SetQuickKnifeYaw((spinePos(target) - ply:EyePos()):Angle().y)
        weapon:SetQuickKnifeDist(math.min(math.floor(dist), data.MaxChargeDist))
    end
    return target, MODE_UPPER, false, now + data.ChargeDelay, now + data.ChargeTime, false
end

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

local function hullRadius(mins, maxs)
    return math.max(-mins.x, maxs.x, -mins.y, maxs.y)
end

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

local function startInsane(weapon, ply, now, style, timers, useOwn)
    if insaneConVar:GetInt() == 0 or not mwc_perks.Has(ply, "specialty_extendedmelee") then return nil end
    if weapon.SetQuickKnifeWarp == nil then return nil end
    if ply:GetMoveType() ~= MOVETYPE_WALK then return nil end
    local target = insaneTarget(ply)
    if target == nil then return nil end
    local land = insaneLanding(ply, target)
    if land == nil then return nil end
    weapon:SetQuickKnifeWarp(land)

    if style ~= STYLE_GHOSTS then
        local dist = land:Distance(target:GetPos())
        local spine = spinePos(target)
        weapon:SetQuickKnifeYaw((spine - land):Angle().y)
        weapon:SetQuickKnifeDist(math.max(math.floor(dist - MW2.ChargeOffset), 0))
        return target, MODE_UPPER, false, now + timers.ChargeDelay, now + timers.ChargeTime, useOwn
    end
    local prone = isProne(ply)
    local mode = isCrouchedVictim(target) and MODE_LOWER or MODE_UPPER
    local perkScale = mwc_perks.Has(ply, "specialty_fastermelee") and FASTER_MELEE_SCALE or 1
    local contact = now + math.max((GHOSTS.Anims[hitAnim(mode, prone)].Contact / FPS) * perkScale, GHOSTS.ContactFloor)
    return target, mode, prone, contact, now + GHOSTS.ChargeTime * perkScale, false
end

function Start(weapon)
    local ply = weapon:GetOwner()
    local now = CurTime()
    snapOutOfAds(weapon)

    local own = ownMelee(weapon)
    local style = effectiveStyle(weapon)
    local defaultOwn = own ~= nil and style == STYLE_MW2
    local data = dataOf(style)
    local timers = defaultOwn and own or data

    local target, mode, prone, contact, swingEnd, useOwn = startInsane(weapon, ply, now, style, timers, defaultOwn)
    local insane = target ~= nil
    if not insane then
        if usesWaWRules(style) then
            target, mode, prone, contact, swingEnd, useOwn = startWaW(weapon, ply, now, data)
        elseif style == STYLE_MW2 then
            target, mode, prone, contact, swingEnd, useOwn = startMW2(weapon, ply, now, timers, defaultOwn)
        else
            target, mode, prone, contact, swingEnd, useOwn = startGhosts(weapon, ply, now)
        end
    end

    local speed = weapon.MeleeSpeedMultiplier
    if isnumber(speed) and speed > 0 and speed ~= 1 then
        contact = now + (contact - now) / speed
        swingEnd = now + (swingEnd - now) / speed
    end

    local activeOwn = useOwn and own or nil
    local _, quickRaise = postMeleeQuickRaise(weapon, style, activeOwn)
    local finish = swingEnd + quickRaise

    weapon:SetQuickKnifeTarget(target)
    weapon:SetQuickKnifeStart(now)
    weapon:SetQuickKnifeContact(contact)
    if weapon.SetQuickKnifeSwingEnd then
        weapon:SetQuickKnifeSwingEnd(swingEnd)
    end
    weapon:SetQuickKnifeEnd(finish)
    writeState(weapon, mode, prone, RESULT_PENDING, style, insane, useOwn, quickRaise <= 0, false)
    weapon:SetNextPrimaryFire(finish)
    weapon:SetNextSecondaryFire(finish)

    if activeOwn then
        weapon:PlayViewModelAnimation(mode == MODE_SWIPE and activeOwn.Animation or activeOwn.ChargeAnimation or activeOwn.Animation)
    else
        idleGun(weapon)
    end
    local holdType = weapon.HoldTypes and weapon.HoldTypes[weapon:GetCurrentHoldType()]
    if holdType and holdType.Melee then
        weapon:PlayerGesture(GESTURE_SLOT_ATTACK_AND_RELOAD, holdType.Melee)
    end

    local gknife = istable(weapon.QuickKnifeGhosts) and weapon.QuickKnifeGhosts or nil
    local hero = not useOwn and not gknife and heroOf(ply)
    if hero then
        emitOnce(weapon, hero.Sounds.Swing)
        if style == STYLE_GHOSTS and mode == MODE_SWIPE then resolve(weapon) end
    elseif style ~= STYLE_GHOSTS then
        emitSwipe(weapon, data)
    elseif mode == MODE_SWIPE then
        emit(weapon, "MWC_Ghosts.Knife.Swing")
        if contact <= now then resolve(weapon) end
    else
        emit(weapon, mode == MODE_LOWER and "MWC_Ghosts.Knife.StartLower" or "MWC_Ghosts.Knife.StartUpper")
    end
end

-- Task Think:
--   1. At contact: runs melee trace & damage (MELEE_INIT -> MELEE_FIRE).
--   2. At swingEnd: hides knifeModel and triggers silent Draw_Quick (MELEE_FIRE -> WEAPON_MELEE_END 15), while keeping
--      the QuickKnife task active so fire/ADS/reload/switch/re-melee stay locked for quickRaiseTime (MW2) or
--      min(quickRaiseTime, 350 ms) (Ghosts).
--   3. At QuickKnifeEnd: unlocks the weapon.
function Think(weapon)
    if weapon:GetAimDelta() > 0 or weapon:HasFlag("Aiming") then
        snapOutOfAds(weapon)
    end

    local now = CurTime()
    local mode, prone, result, style, insane, own, raised, bleed = readState(weapon)
    if mode ~= MODE_NONE and result == RESULT_PENDING and now >= weapon:GetQuickKnifeContact() then
        resolve(weapon)
        mode, prone, result, style, insane, own, raised, bleed = readState(weapon)
    end

    local swingEnd = swingEndOf(weapon)
    if mode ~= MODE_NONE and not raised and now >= swingEnd then
        raised = true
        writeState(weapon, mode, prone, result, style, insane, own, true, bleed)
        triggerQuickRaiseAnim(weapon, style, own and ownMelee(weapon) or nil)
    end

    if now >= weapon:GetQuickKnifeEnd() then
        return true
    end
    return false
end

function Stop(weapon)
    local _, _, _, style = readState(weapon)
    writeState(weapon, MODE_NONE, false, RESULT_PENDING, style, false, false, false, false)
    setNwFloat(weapon, "SetQuickKnifeSwingEnd", 0)
    setNwFloat(weapon, "SetQuickKnifeEnd", 0)
    setNwFloat(weapon, "SetQuickKnifeDist", 0)
end

-- ---------------------------------------------------------------------------------------------------------------------
-- the lunge (predicted movement)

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

    if dist > GHOSTS.LungeStop and t > 1e-4 then
        awayX, awayY = awayX / dist, awayY / dist
        local lead = target:GetVelocity()
        vx = (goal.x + awayX * GHOSTS.LungeStop - origin.x + lead.x * t) / t
        vy = (goal.y + awayY * GHOSTS.LungeStop - origin.y + lead.y * t) / t
        local speed = math.sqrt(vx * vx + vy * vy)
        if speed > GHOSTS.LungeSpeed then
            vx, vy = vx * GHOSTS.LungeSpeed / speed, vy * GHOSTS.LungeSpeed / speed
        end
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

-- MW2 PM_MeleeChargeUpdate (0x470400 / 0x470510): runs for ANY chargeDist > 0 (both 79 ms slice lunges at 31..94u and
-- 100 ms stab lunges at >94u), covering chargeDist linearly-decelerating and stopping dead on completion.
local function mw2Lunge(ply, mv, weapon, contact, now)
    local chargeDist = weapon:GetQuickKnifeDist()
    if chargeDist <= 0 then return end
    local start = weapon:GetQuickKnifeStart()
    local duration = contact - start
    if duration <= 1e-4 then return end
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
    local speed = 2 * chargeDist / duration * (1 - mid / duration)
    local dir = Angle(0, weapon:GetQuickKnifeYaw(), 0):Forward()
    vel.x, vel.y = precompensate(ply, dir.x * speed, dir.y * speed)
    mv:SetVelocity(vel)
    mv:SetForwardSpeed(0)
    mv:SetSideSpeed(0)
    mv:SetUpSpeed(0)
end

-- World at War (0x419FC0, 0x413620): off at the speed its friction uses up over the distance, down to a run
local function waWLunge(ply, mv, weapon, style, now)
    local data = dataOf(style)
    local elapsed = now - weapon:GetQuickKnifeStart()
    if elapsed >= waWLungeTime(weapon, style) then return end
    local dir = Angle(0, weapon:GetQuickKnifeYaw(), 0):Forward()
    local vel, dt = mv:GetVelocity(), FrameTime()
    local speed
    if elapsed < dt * 1.5 then
        speed = math.sqrt(2 * data.ChargeFriction * weapon:GetQuickKnifeDist())
    else
        -- from the speed it has, so whatever it ran into has stopped it
        speed = math.max(vel.x * dir.x + vel.y * dir.y - data.ChargeFriction * dt, 0)
        if speed < data.ChargeRunSpeed then
            speed = math.min(speed + data.ChargeRunAccel * dt, data.ChargeRunSpeed)
        end
    end
    vel.x, vel.y = precompensate(ply, dir.x * speed, dir.y * speed)
    mv:SetVelocity(vel)
    mv:SetForwardSpeed(0)
    mv:SetSideSpeed(0)
    mv:SetUpSpeed(0)
end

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
    if mode == MODE_NONE then return end
    if insane and (mode == MODE_UPPER or mode == MODE_LOWER) then warp(mv, weapon) end
    local now, contact = CurTime(), weapon:GetQuickKnifeContact()
    if usesWaWRules(style) then
        waWLunge(ply, mv, weapon, style, now)
    elseif style == STYLE_MW2 then
        if weapon:GetQuickKnifeDist() > 0 then
            mw2Lunge(ply, mv, weapon, contact, now)
        end
    elseif mode == MODE_UPPER or mode == MODE_LOWER then
        ghostsLunge(ply, mv, weapon, result, contact, now)
    end
end)

if SERVER then return end

-- ---------------------------------------------------------------------------------------------------------------------
-- the view turns toward the target (client aim assist)

-- CoD DiffTrackAngle (iw4mp 0x5B3610 / iw6mp64 0x1404E02E0): closes angle gap at rate * dt, snapping on overshoot
local function diffTrackAngle(target, current, rate, dt)
    local gap = math.AngleDifference(target, current)
    local step = gap * rate * dt
    if math.abs(gap) <= 0.001 or math.abs(step) > math.abs(gap) then return math.NormalizeAngle(target) end
    return math.NormalizeAngle(current + step)
end

-- Ghosts BG_IsMeleeTurning (0x1402195A0) + AimAssist_UpdateAutoMelee (0x14013BB70):
--   * Never turns in WEAPON_MELEE_END (15) (now >= swingEnd).
--   * Stops immediately on a missed lunge once MELEE_FIRE (14) starts (now >= contact).
--   * On a crouched automelee swipe (MODE_SWIPE), turns while remaining swing time > 450 ms.
--   * On a lunge stab, turns until the anim's "start_ragdoll" notetrack (EndTurn / TotalFrames).
local function ghostsShouldTurnView(mode, prone, result, start, contact, swingEnd, now)
    if now >= swingEnd then return false end
    if mode == MODE_SWIPE then
        return (swingEnd - now) > GHOSTS.SwipeTurnRemain
    end
    if mode ~= MODE_UPPER and mode ~= MODE_LOWER then return false end
    if result == RESULT_MISS and now >= contact then return false end
    local anim = GHOSTS.Anims[hitAnim(mode, prone)]
    local duration = swingEnd - start
    if anim and anim.EndTurn and anim.TotalFrames and duration > 0 then
        local stopAt = start + duration * (anim.EndTurn / anim.TotalFrames)
        if now >= stopAt then return false end
    end
    return true
end

hook.Add("CreateMove", "MWCQuickKnife_ViewTurn", function(cmd)
    local ply = LocalPlayer()
    if not IsValid(ply) or not ply:Alive() then return end
    local weapon = ply:GetActiveWeapon()
    if not IsValid(weapon) or weapon.GetQuickKnifeState == nil then return end
    local mode, prone, result, style, insane = readState(weapon)
    local now = CurTime()
    if mode == MODE_NONE or now >= nwFloat(weapon, "GetQuickKnifeEnd") then return end
    local target = rawget(weapon:GetTable(), "GetQuickKnifeTarget")
    target = target and target(weapon) or NULL
    if not IsValid(target) or not isAlive(target) then return end

    local start = nwFloat(weapon, "GetQuickKnifeStart")
    local contact = nwFloat(weapon, "GetQuickKnifeContact")
    local swingEnd = swingEndOf(weapon)

    local eye = ply:EyePos()
    local ang = cmd:GetViewAngles()
    ang.p = math.Clamp(math.NormalizeAngle(ang.p), -89, 89)
    ang.y = math.NormalizeAngle(ang.y)

    if insane and now < contact then
        local delta = spinePos(target) - eye
        if delta:LengthSqr() < 1e-4 then return end
        local want = delta:Angle()
        ang.p = math.Clamp(math.NormalizeAngle(want.p), -89, 89)
        ang.y = math.NormalizeAngle(want.y)
    elseif style ~= STYLE_GHOSTS then
        -- iw4mp 0x4608B0: view tracks ONLY during MELEE_INIT (13: now < contact) and WEAPON_MELEE_END
        -- (15: now >= swingEnd and now < finish), NEVER during MELEE_FIRE (14: contact <= now < swingEnd)!
        -- World at War (t4sp 0x4032C0): only during MELEE_INIT.
        if now >= contact and (now < swingEnd or usesWaWRules(style)) then return end
        local delta = spinePos(target) - eye
        if delta:LengthSqr() < 1e-4 then return end
        local want = delta:Angle()
        local wantP = math.Clamp(math.NormalizeAngle(want.p), -89, 89)
        local dt = FrameTime()
        local rate = dataOf(style).ViewTurnRate
        ang.p = math.Clamp(diffTrackAngle(wantP, ang.p, rate, dt), -89, 89)
        ang.y = diffTrackAngle(want.y, ang.y, rate, dt)
    else
        if not ghostsShouldTurnView(mode, prone, result, start, contact, swingEnd, now) then return end
        local delta = spinePos(target) - eye
        if delta:LengthSqr() < 1e-4 then return end
        local want = delta:Angle()
        local wantP = math.Clamp(math.NormalizeAngle(want.p), -89, 89)
        local dt = FrameTime()
        ang.p = math.Clamp(diffTrackAngle(wantP, ang.p, GHOSTS.ViewTurnRate, dt), -89, 89)
        ang.y = diffTrackAngle(want.y, ang.y, GHOSTS.ViewTurnRate, dt)
    end
    if ang.p ~= ang.p or ang.y ~= ang.y then return end
    ang.r = 0
    cmd:SetViewAngles(ang)
end)

-- ---------------------------------------------------------------------------------------------------------------------
-- the viewmodel & first-person knife blood FX (EV_MELEE_BLOOD -> impacts/flesh_hit on tag_knife_fx)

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

local function knifeRig(vm, data)
    local knife = vm.m_QuickKnife
    if knife and IsValid(knife.Model) and knife.Path == data.Model then return knife end
    if knife then Remove(vm) end
    knife = {Path = data.Model}
    knife.Model = ClientsideModel(data.Model, RENDERGROUP_VIEWMODEL)
    knife.Model:SetNoDraw(true)
    knife.Blade = knife.Model:LookupBone("tag_blade_off")
    knife.Camera = knife.Model:LookupBone("tag_camera")
    knife.PropGroup = knife.Model:FindBodygroupByName("prop")
    vm.m_QuickKnife = knife
    return knife
end

local function playFirstPersonKnifeBlood(ent)
    if not CoD_MW2FX or not CoD_MW2FX.PlayOnEntity or not IsValid(ent) then return end
    local tag = "knife_fx"
    if ent:LookupAttachment(tag) <= 0 then
        if ent:LookupAttachment("knife") > 0 then
            tag = "knife"
        elseif ent:LookupBone("tag_knife_fx") then
            tag = "tag_knife_fx"
        elseif ent:LookupBone("tag_blade_off") then
            tag = "tag_blade_off"
        elseif ent:LookupBone("tag_knife_attach") then
            tag = "tag_knife_attach"
        else
            return
        end
    end
    CoD_MW2FX.PlayOnEntity("impacts/flesh_hit", ent, tag, true)
end

local heroConVar = CreateClientConVar("mwc_quickmelee_hero", "", true, true,
    "The quick melee's look: an IW Zombies hero's (rapper, jock, nerd, valley_girl, hoff, soldier, grunge, raver, " ..
    "hiphop, kevin_smith, chola, rebel, schoolgirl, elvira, scientist), or the knife.")
local HERO_RIG = {Model = HERO_MODEL}

local function heroCosmetic()
    return HERO_BY_ID[heroConVar:GetString()]
end

local function heroClip(hero, weapon, now)
    local mode, _, result = readState(weapon)
    local clips = hero.Slice
    if mode ~= MODE_SWIPE then
        if result == RESULT_MISS and now >= nwFloat(weapon, "GetQuickKnifeContact") then
            clips = hero.Miss or hero.Slice
        else
            clips = hero.Fatal or hero.Slice
        end
    end
    local start = nwFloat(weapon, "GetQuickKnifeStart")
    return clips[math.floor(start * 10) % #clips + 1], now - start
end

local function currentAnim(weapon, now, style)
    local mode, prone, result = readState(weapon)
    local start = nwFloat(weapon, "GetQuickKnifeStart")
    local t = now - start
    if mode == MODE_SWIPE then return "slice", t, false end
    if style ~= STYLE_GHOSTS then return "stab", t, true end
    local contact = nwFloat(weapon, "GetQuickKnifeContact") - start
    if result == RESULT_MISS and t >= contact then
        local miss = missAnim(mode, prone)
        return miss, GHOSTS.Anims[miss].Contact / FPS + t - contact, false
    end
    return hitAnim(mode, prone), t, true
end

local function playNotetracks(knife, weapon, anim, name, t, rateScale)
    local key = nwFloat(weapon, "GetQuickKnifeStart") .. name
    if knife.SoundKey ~= key then
        knife.SoundKey, knife.SoundTime = key, -1
    end
    for _, s in ipairs(anim.Sounds or {}) do
        local at = (s[1] / FPS) / rateScale
        if knife.SoundTime < at and t >= at then
            weapon:EmitSound(s[2])
        end
    end
    knife.SoundTime = t
end

-- SWEP:CalcView, between vm:CalcViewModelView and vm:SetRenderOrigin:
--   * During MELEE_INIT + MELEE_FIRE (now < swingEnd): poses the knife rig at the hip viewmodel origin (0.0 blend,
--     matching iw4mp 0x4B2950 and iw6mp64 0x1402B3810) and parks the gun out of sight.
--   * At WEAPON_MELEE_END (now >= swingEnd): hides the knife rig and immediately shows the gun playing Draw_Quick!
function UpdateViewModel(weapon, vm, pos, ang)
    local mode, _, result, style, _, own, _, bleed = readState(weapon)
    local now = CurTime()
    local start = nwFloat(weapon, "GetQuickKnifeStart")
    local swingEnd = swingEndOf(weapon)

    if mode ~= MODE_NONE and now < nwFloat(weapon, "GetQuickKnifeEnd") then
        vm.m_AimDelta = 0
        vm.m_ZoomDelta = 0
    end

    if own then
        if vm.m_QuickKnife then
            vm.m_QuickKnife.Active = false
            vm.m_QuickKnife.PendingDrawStart = nil
        end
        if mode ~= MODE_NONE and bleed and result == RESULT_HIT and vm.m_QuickKnifeOwnBloodKey ~= start then
            vm.m_QuickKnifeOwnBloodKey = start
            playFirstPersonKnifeBlood(vm)
        end
        return
    end

    if mode == MODE_NONE or now >= swingEnd then
        local knife = vm.m_QuickKnife
        if knife then
            knife.Active = false
            -- In singleplayer, net "mwc_viewmodelanim" for Draw_Quick arrives on the next client frame after server
            -- Think hits swingEnd; keep the old parked idle hidden for that 1 frame until Draw_Quick starts.
            if knife.PendingDrawStart ~= nil then
                if start == knife.PendingDrawStart and now < (knife.PendingDrawEnd or 0) + 0.08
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

    local data = dataOf(style)
    local gknife = istable(weapon.QuickKnifeGhosts) and weapon.QuickKnifeGhosts or nil
    local hero = not gknife and heroCosmetic()
    local rigData = hero and (hero._Rig or HERO_RIG) or (gknife and gknife.Model and {Model = gknife.Model} or data)
    local knife = knifeRig(vm, rigData)
    local model = knife.Model
    local name, t, hit = currentAnim(weapon, now, style)
    local anim = data.Anims[name]
    local swingDuration = math.max(swingEnd - start, 0.05)
    local baseDuration = (mode == MODE_SWIPE) and data.SwipeTime or data.ChargeTime
    local rateScale = baseDuration / swingDuration

    local seqName, seqTime, frames = anim.Seq or name, t * rateScale, anim.Frames
    if hero then
        local rawSeq, rawTime = heroClip(hero, weapon, now)
        seqName, seqTime = rawSeq, rawTime * rateScale
        frames = (hero.Frames and hero.Frames[seqName]) or HERO_FRAMES[seqName] or 18
    end
    local seq = model:LookupSequence(seqName)
    if model:GetSequence() ~= seq then model:ResetSequence(seq) end
    model:SetCycle(math.Clamp(seqTime / (frames / FPS), 0, 1))

    local frame = t * rateScale * FPS
    local hidden = not hero and hit and anim.BladeHide ~= nil and frame >= anim.BladeHide and frame < anim.BladeShow
    if knife.Blade then
        model:ManipulateBoneScale(knife.Blade, hidden and ZERO_SCALE or ONE_SCALE)
    end
    if hero and knife.PropGroup and knife.PropGroup >= 0 then
        model:SetBodygroup(knife.PropGroup, hero.Bodygroup or HERO_PROP_INDEX[hero.Prop] or 0)
    end
    if not hero then
        playNotetracks(knife, weapon, anim, name, t, rateScale)
    end

    model:SetRenderOrigin(pos)
    model:SetRenderAngles(ang)
    model:SetPos(pos)
    model:SetAngles(ang)
    model:InvalidateBoneCache()
    model:SetupBones()

    if not hero and bleed and result == RESULT_HIT and knife.BloodKey ~= start then
        knife.BloodKey = start
        playFirstPersonKnifeBlood(model)
    end

    knife.CameraMatrix = nil
    local camera = knife.Camera and model:GetBoneMatrix(knife.Camera)
    local inverse = camera and camera:GetInverse()
    if inverse then
        local root = Matrix()
        root:SetTranslation(pos)
        root:SetAngles(ang)
        knife.CameraMatrix = inverse * root
    end

    knife.Weight = 1
    knife.Active = true
    local ownTable = own and ownMelee(weapon) or nil
    local hasPostDraw = postMeleeQuickRaise(weapon, style, ownTable) ~= nil
    if hasPostDraw then
        knife.PendingDrawStart = start
        knife.PendingDrawEnd = swingEnd
        knife.ParkedSeq = vm.m_LastSequenceIndex
    else
        knife.PendingDrawStart = nil
    end
    local dropPos, dropAng = LocalToWorld(MW2.GoneDrop, angle_zero, pos, ang)
    pos:Set(dropPos)
    ang:Set(dropAng)
end

function Camera(vm)
    local knife = vm.m_QuickKnife
    if not knife or not knife.Active or not knife.CameraMatrix then return nil end
    local motion = knife.CameraMatrix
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
        mwc_hand_rigs.Dress(hands, source)
        hands:SetRenderOrigin(LocalToWorld(-hands:OBBCenter(), angle_zero, model:GetRenderOrigin(), model:GetRenderAngles()))
        hands:DrawModel(flags)
        return
    end

    if IsValid(vm.m_Gloves) and vm.m_Gloves:CanDraw() then
        local rig = MWC_RIGS[GetConVar("mwc_rig"):GetString()]
        local gloves = MWC_GLOVES[GetConVar("mwc_gloves"):GetString()]
        if not IsValid(knife.Rig) then knife.Rig = bonemerged(rig.Model, model) end
        if not IsValid(knife.Gloves) then knife.Gloves = bonemerged(gloves.Model, knife.Rig) end
        if knife.Rig:GetModel() ~= rig.Model then knife.Rig:SetModel(rig.Model) end
        if knife.Gloves:GetModel() ~= gloves.Model then knife.Gloves:SetModel(gloves.Model) end
        knife.Gloves:SetSkin(GetConVar("mwc_gloves_skin"):GetInt())
        knife.Rig:SetupBones()
        knife.Gloves:DrawModel(flags)
    end
end

function DrawViewModel(vm, weapon, flags)
    local knife = vm.m_QuickKnife
    if not knife or not knife.Active or not IsValid(knife.Model) or not IsSwinging(weapon) then return end
    knife.Model:DrawModel(flags)
    drawHands(knife, vm, flags)
end
