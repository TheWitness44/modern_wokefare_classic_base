AddCSLuaFile()

-- Sound aliases for the pack's own weapons, attachments and killstreaks, and first-person foley centring.
-- Volumes, levels and pitch ranges are the source games' own (Saluki sound-bank exports). Animation foley uses
-- CHAN_STATIC: consecutive sounds have to overlap, and a single-slot channel cuts the previous one off.

local FIRE = CHAN_USER_BASE + 10

local function add(name, channel, volume, level, pitch, path)
    sound.Add({name = name, channel = channel, volume = volume, level = level, pitch = pitch, sound = path})
end

-- path_0.wav .. path_<count - 1>.wav (or another extension)
local function variants(path, count, extension)
    local files = {}
    for i = 0, count - 1 do
        files[#files + 1] = path .. "_" .. i .. "." .. (extension or "wav")
    end
    return files
end

local function foley(prefix, folder, volume, level, names)
    for _, name in ipairs(names) do
        add(prefix .. name, CHAN_STATIC, volume, level, 100, folder .. name .. ".wav")
    end
end

-- M200 Intervention (MW2): weap_cheytac_fire_plr, cheytac_silencer_mp's weap_snipersilenced_fire_plr and the
-- weap_cheytac_*_plr foley, at MW2's mid volumes
add("mwc_m200.fire", CHAN_WEAPON, 0.8045, 140, {100, 110}, "mwc/m200/fire.wav")
add("mwc_m200.fire_silenced", CHAN_WEAPON, 0.5225, 95, {65, 70}, "mwc/m200/fire_silenced.wav")
for name, file in pairs({
    bolt_lift = "lift", bolt_unlock = "boltunlock", bolt_open = "boltopen", bolt_close = "boltclose",
    bolt_lock = "boltlock", clipout = "clipout", clipin = "clipin"
}) do
    add("mwc_m200." .. name, CHAN_STATIC, 0.4331, 75, 100, "mwc/m200/wpfoly_cheytech_reload_" .. file .. "_v1.wav")
end
-- MW2's weap_raise_plr (misc/wpnarm_2) and its layer (misc/pu_weapon01, 02, 04), MW2's own exports
add("mwc_iw4.raise", CHAN_STATIC, 0.2869, 75, {90, 120}, "mwc/iw4/common/raise.wav")
add("mwc_iw4.raise_layer", CHAN_STATIC, 0.1661, 75, 90, variants("mwc/iw4/common/raise_layer", 3))
-- MW2's mechanism layer, a gun's fire alias's secondary (weapons/mechanism/weap_mech_layer_c1..c8, one a shot):
-- weap_mech_layer_h_plr for the open shot, weap_mech_layer_s_plr for the suppressed one
local mechLayer = {}
for n = 1, 8 do
    mechLayer[n] = "mwc/iw4/mech_layer_c" .. n .. ".wav"
end
add("mwc_iw4.mech_layer_h", CHAN_STATIC, 0.5436, 75, {90, 100}, mechLayer)
add("mwc_iw4.mech_layer_s", CHAN_STATIC, 0.2718, 75, {120, 130}, mechLayer)

-- ACR (MW2): weap_magpul_fire_plr, weap_magpulsilenced_fire_plr and the weap_masada_*_plr foley, at MW2's mid volumes
add("mwc_acr.fire", CHAN_WEAPON, 0.5708, 140, {95, 105}, "mwc/acr/fire.wav")
add("mwc_acr.fire_silenced", CHAN_WEAPON, 0.2446, 95, {83, 93}, "mwc/acr/fire_silenced.wav")
for _, name in ipairs({"lift", "clipout", "clipin", "chamber"}) do
    add("mwc_acr." .. name, CHAN_STATIC, 0.4331, 75, 100, "mwc/acr/wpfoly_masada_reload_" .. name .. "_v1.wav")
end
-- M9 (MW2): weap_m9_fire_plr, beretta_silencer_mp's weap_miniuzisd_fire_plr and the weap_m9_*_plr foley, at MW2's
-- mid volumes (both shots layer weap_mech_layer_s_plr)
add("mwc_beretta.fire", CHAN_WEAPON, 0.3896, 140, {95, 105}, "mwc/beretta/fire.wav")
add("mwc_beretta.fire_silenced", CHAN_WEAPON, 0.2476, 95, {85, 95}, "mwc/beretta/fire_silenced.wav")
for _, name in ipairs({"clipout", "clipin", "chamber"}) do
    add("mwc_beretta." .. name, CHAN_STATIC, 0.4331, 75, 100,
        "mwc/beretta/wpfoly_beretta9mm_reload_" .. name .. "_v2.wav")
end
-- M9 akimbo (beretta_akimbo_mp's fireSoundPlayerAkimbo): weap_m9_fire_aki and weap_miniuzisd_fire_aki, the same takes
-- pitched lower without the mechanism layer, on the static channel so the two guns don't cut each other's shots off
add("mwc_beretta.fire_akimbo", CHAN_STATIC, 0.3896, 140, {90, 100}, "mwc/beretta/fire.wav")
add("mwc_beretta.fire_silenced_akimbo", CHAN_STATIC, 0.2476, 95, {80, 90}, "mwc/beretta/fire_silenced.wav")
-- MW2's underbarrel switch (weap_m4m16_switch_grenade and _back share misc/pu_weapon01)
add("mwc_iw4.switch", CHAN_STATIC, 0.1057, 75, 90, "mwc/iw4/switch.wav")
-- MW2's M203 (gl_masada_mp): weap_m203_fire_plr and its weap_m203_*_plr foley
add("mwc_iw4.m203.fire", CHAN_WEAPON, 0.5949, 140, {95, 105}, "mwc/iw4_m203/fire.wav")
for name, file in pairs({open = "chamber_open", load = "load", close = "chamber_close"}) do
    add("mwc_iw4.m203." .. name, CHAN_STATIC, 0.4331, 75, 100, "mwc/iw4_m203/wpfoly_m203_" .. file .. "_v12.wav")
end
-- MW2's Masterkey (masada_shotgun_attach_mp): weap_shotgunattach_fire_plr and the weap_shotattach_*_plr foley (two
-- clipin variants; its chamber is the Winchester's pump)
add("mwc_iw4.masterkey.fire", CHAN_WEAPON, 0.5496, 140, {95, 105}, "mwc/iw4_masterkey/fire.wav")
add("mwc_iw4.masterkey.lift", CHAN_STATIC, 0.4331, 75, 100, "mwc/iw4_masterkey/wpfoly_shotattach_reload_lift_v1.wav")
add("mwc_iw4.masterkey.clipin", CHAN_STATIC, 0.4331, 75, 100, {
    "mwc/iw4_masterkey/wpfoly_shotattach_reload_clipin1_v1.wav", "mwc/iw4_masterkey/wpfoly_shotattach_reload_clipin2_v1.wav"
})
add("mwc_iw4.masterkey.end", CHAN_STATIC, 0.4331, 75, 100, "mwc/iw4_masterkey/wpfoly_shotattach_reload_end_v1.wav")
add("mwc_iw4.masterkey.chamber", CHAN_STATIC, 0.4331, 75, 100, "mwc/iw4_masterkey/wpfoly_winchester_reload_pump_v1.wav")
-- MW2's gun melee (mwc_quick_knife's MW2 knife): the owner's melee_*_swing_plr (every gun's is h2h_knife_swing),
-- everyone else's melee_swing_large / _small, the stab's melee_knife_stab notetrack and the hits' melee_knife_hit_body
-- / _other, at MW2's mid volumes
add("mwc_iw4.melee.swing_plr", CHAN_STATIC, 0.5461, 75, {95, 105}, variants("mwc/iw4_melee/h2h_knife_swing", 2))
add("mwc_iw4.melee.swing_large", CHAN_STATIC, 0.58, 75, {90, 95}, variants("mwc/iw4_melee/melee_swing", 2))
add("mwc_iw4.melee.swing_small", CHAN_STATIC, 0.4896, 75, {105, 110}, variants("mwc/iw4_melee/melee_swing", 2))
add("mwc_iw4.melee.knife_stab", CHAN_STATIC, 0.6968, 75, 100, variants("mwc/iw4_melee/h2h_knife_stab", 2))
add("mwc_iw4.melee.knife_hit_body", CHAN_STATIC, 0.6591, 75, {95, 105}, variants("mwc/iw4_melee/h2h_knife_slice", 2))
add("mwc_iw4.melee.knife_hit_other", CHAN_STATIC, 0.6591, 75, {95, 105},
    variants("mwc/iw4_melee/h2h_knife_impact_other", 3))

if SERVER then return end

local LocalPlayer = LocalPlayer
local IsValid = IsValid

-- CoD plays your own weapon's handling sounds (reload, draw, toggles) centred. mg_base emits them from the weapon and
-- its mg_viewmodel, so they would pan as you turn: give them SNDLVL_NONE. Fire sounds stay
-- positional. Other players' foley is untouched, since each client only centres its own weapon's.
local function isFireSound(w, name)
    local primary, secondary = w.Primary, w.Secondary
    if primary and name == primary.Sound then return true end
    return secondary ~= nil and name == secondary.Sound
end

hook.Add("EntityEmitSound", "MWC_CenterOwnWeaponFoley", function(data)
    local ply = LocalPlayer()
    if not IsValid(ply) then return end

    local w = ply:GetActiveWeapon()
    if not IsValid(w) or w.Base ~= "mwc_base" then return end

    local ent = data.Entity
    if ent ~= w and ent ~= w:GetViewModel() then return end
    if isFireSound(w, data.OriginalSoundName or data.SoundName) then return end

    data.SoundLevel = 0
    return true
end)
