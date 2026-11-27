AddCSLuaFile()

-- Sound aliases of the generated MW2 guns (gen_lua.py, CoDTools/mwc_mw2_batch_20261009): each MW2 alias the
-- guns play (their fire sounds and the clips' notetracks), its files and MW2's volume and pitch ranges
-- (Saluki's sndbanks). Shots go on CHAN_WEAPON (an akimbo pair's on CHAN_STATIC, the two overlap), Foley on
-- CHAN_STATIC: consecutive sounds have to overlap.

local function add(name, channel, volume, level, pitch, files)
    sound.Add({name = name, channel = channel, volume = volume, level = level, pitch = pitch, sound = files})
end

-- exp_javelin_armor_destroy
add("mwc_iw4s.exp_javelin_armor_destroy", CHAN_STATIC, 0.9207, 140, {85, 105}, {"mwc/iw4/exp_metal_armor_veh02.wav", "mwc/iw4/exp_metal_armor_veh03.wav", "mwc/iw4/exp_metal_armor_veh08.wav"})
-- exp_stinger_armor_destroy
add("mwc_iw4s.exp_stinger_armor_destroy", CHAN_STATIC, 0.93, 140, {95, 105}, {"mwc/iw4/mrk_building_big_explod_1b.wav", "mwc/iw4/mrk_building_big_explod_2b.wav", "mwc/iw4/mrk_building_big_explod_3b.wav"})
-- javelin_clu_aquiring_lock
add("mwc_iw4s.javelin_clu_aquiring_lock", CHAN_STATIC, 0.7458, 75, 100, "mwc/iw4/bomb_tick_digital1.wav")
-- javelin_clu_lock
add("mwc_iw4s.javelin_clu_lock", CHAN_STATIC, 0.7458, 75, 100, "mwc/iw4/weap_hellfire_lock.wav")
-- javelin_fire_plr
add("mwc_iw4s.javelin_fire_plr", CHAN_WEAPON, 0.6026, 140, 100, "mwc/iw4/weap_javelin_fire_v1.wav")
-- javelin_ignition
add("mwc_iw4s.javelin_ignition", CHAN_STATIC, 0.6026, 75, {95, 105}, "mwc/iw4/weap_javelin_ignition_v1.wav")
-- melee_knife_hit_shield
add("mwc_iw4s.melee_knife_hit_shield", CHAN_STATIC, 0.7156, 75, 100, "mwc/iw4/scn_cliff_price_icepick_hit1.wav")
-- melee_riotshield_impact_plr
add("mwc_iw4s.melee_riotshield_impact_plr", CHAN_STATIC, {0.8835, 0.9207}, 75, {110, 120}, {"mwc/iw4/riot_shield_impact01.wav", "mwc/iw4/riot_shield_impact02.wav", "mwc/iw4/riot_shield_impact03.wav", "mwc/iw4/riot_shield_impact04.wav"})
-- melee_riotshield_other_plr
add("mwc_iw4s.melee_riotshield_other_plr", CHAN_STATIC, {0.7156, 0.7458}, 75, {95, 105}, {"mwc/iw4/riot_shield_impact01.wav", "mwc/iw4/riot_shield_impact02.wav", "mwc/iw4/riot_shield_impact03.wav", "mwc/iw4/riot_shield_impact04.wav"})
-- melee_riotshield_swing
add("mwc_iw4s.melee_riotshield_swing", CHAN_STATIC, {0.5273, 0.565}, 75, {95, 105}, {"mwc/iw4/h2h_knife_swing1.wav", "mwc/iw4/h2h_knife_swing2.wav"})
-- melee_riotshield_swing_plr
add("mwc_iw4s.melee_riotshield_swing_plr", CHAN_STATIC, {0.5273, 0.565}, 75, {95, 105}, {"mwc/iw4/h2h_knife_swing1.wav", "mwc/iw4/h2h_knife_swing2.wav"})
-- move_javelin_proj_loop_flame
add("mwc_iw4s.move_javelin_proj_loop_flame", CHAN_STATIC, 0.9207, 85, 110, "mwc/iw4/weap_rpg_trail_loop_flamehiss2.wav")
-- riotshield_ricochet
add("mwc_iw4s.riotshield_ricochet", CHAN_STATIC, {0.6975, 0.7905}, 75, {80, 120}, {"mwc/iw4/mrk_rico_metal01.wav", "mwc/iw4/mrk_rico_metal02.wav", "mwc/iw4/mrk_rico_metal03.wav"})
-- rocket_explode_default
add("mwc_iw4s.rocket_explode_default", CHAN_STATIC, {0.6576, 0.7307}, 140, {90, 110}, {"mwc/iw4/grenade_explod_a10.wav", "mwc/iw4/grenade_explod_a12.wav", "mwc/iw4/grenade_explod_a14.wav", "mwc/iw4/grenade_explod_a15.wav"})
-- stinger_fire_plr
add("mwc_iw4s.stinger_fire_plr", CHAN_WEAPON, 0.6026, 140, 100, "mwc/iw4/weap_javelin_fire_v1.wav")
-- stinger_ignition
add("mwc_iw4s.stinger_ignition", CHAN_STATIC, 0.7458, 75, {95, 105}, "mwc/iw4/weap_javelin_ignition_v1.wav")
-- stinger_locked
add("mwc_iw4s.stinger_locked", CHAN_STATIC, 0.7458, 75, 100, "mwc/iw4/weap_hellfire_lock.wav")
-- stinger_locking
add("mwc_iw4s.stinger_locking", CHAN_STATIC, 0.7458, 75, 100, "mwc/iw4/bomb_tick_digital1.wav")
-- tv_shot_burst
add("mwc_iw4s.tv_shot_burst", CHAN_STATIC, 1, 75, 100, "mwc/iw4/null.wav")
-- weap_aa12_chamber_plr
add("mwc_iw4s.weap_aa12_chamber_plr", CHAN_STATIC, {0.4143, 0.452}, 75, 100, "mwc/iw4/wpfoly_aa12_reload_chamber_v1.wav")
-- weap_aa12_clipin_plr
add("mwc_iw4s.weap_aa12_clipin_plr", CHAN_STATIC, {0.4143, 0.452}, 75, 100, "mwc/iw4/wpfoly_aa12_reload_clipin_v1.wav")
-- weap_aa12_clipout_plr
add("mwc_iw4s.weap_aa12_clipout_plr", CHAN_STATIC, {0.4143, 0.452}, 75, 100, "mwc/iw4/wpfoly_aa12_reload_clipout_v1.wav")
-- weap_aa12_fire_plr
add("mwc_iw4s.weap_aa12_fire_plr", CHAN_WEAPON, {0.4892, 0.5255}, 140, {115, 125}, "mwc/iw4/weap_aa12_slst_1.wav")
-- weap_aa12_lift_plr
add("mwc_iw4s.weap_aa12_lift_plr", CHAN_STATIC, {0.4143, 0.452}, 75, 100, "mwc/iw4/wpfoly_aa12_reload_lift_v1.wav")
-- weap_aa12silenced_fire_plr
add("mwc_iw4s.weap_aa12silenced_fire_plr", CHAN_WEAPON, {0.453, 0.4832}, 95, {90, 100}, "mwc/iw4/weap_shotgunsilenced_slst_17.wav")
-- weap_ak47_chamber_plr
add("mwc_iw4s.weap_ak47_chamber_plr", CHAN_STATIC, {0.4143, 0.452}, 75, 100, "mwc/iw4/wpfoly_ak47_reload_chamber_v4.wav")
-- weap_ak47_clipin_plr
add("mwc_iw4s.weap_ak47_clipin_plr", CHAN_STATIC, {0.4143, 0.452}, 75, 100, "mwc/iw4/wpfoly_ak47_reload_clipin_v4.wav")
-- weap_ak47_clipout_plr
add("mwc_iw4s.weap_ak47_clipout_plr", CHAN_STATIC, {0.4143, 0.452}, 75, 100, "mwc/iw4/wpfoly_ak47_reload_clipout_v5.wav")
-- weap_ak47_fire_plr
add("mwc_iw4s.weap_ak47_fire_plr", CHAN_WEAPON, {0.3986, 0.4409}, 140, {90, 100}, "mwc/iw4/weap_ak47_slst_3.wav")
-- weap_ak47_lift_plr
add("mwc_iw4s.weap_ak47_lift_plr", CHAN_STATIC, {0.4143, 0.452}, 75, 100, "mwc/iw4/wpfoly_ak47_reload_lift_v4.wav")
-- weap_ak47_switch_back
add("mwc_iw4s.weap_ak47_switch_back", CHAN_STATIC, {0.0906, 0.1208}, 75, 90, "mwc/iw4/pu_weapon01.wav")
-- weap_ak47_switch_grenade
add("mwc_iw4s.weap_ak47_switch_grenade", CHAN_STATIC, {0.0906, 0.1208}, 75, 90, "mwc/iw4/pu_weapon01.wav")
-- weap_anaconda_fire_aki
add("mwc_iw4s.weap_anaconda_fire_aki", CHAN_STATIC, {0.4349, 0.4772}, 140, {85, 95}, "mwc/iw4/wpnfire_revolver_44mag.wav")
-- weap_anaconda_fire_plr
add("mwc_iw4s.weap_anaconda_fire_plr", CHAN_WEAPON, {0.4349, 0.4772}, 140, {90, 100}, "mwc/iw4/wpnfire_revolver_44mag.wav")
-- weap_at4_drop_plr
add("mwc_iw4s.weap_at4_drop_plr", CHAN_STATIC, {0.4143, 0.452}, 75, 100, "mwc/iw4/wpfoly_at4_drop_v1.wav")
-- weap_at4_fire_plr
add("mwc_iw4s.weap_at4_fire_plr", CHAN_WEAPON, {0.7998, 0.8463}, 140, {95, 105}, "mwc/iw4/weap_rpg_slmn_2.wav")
-- weap_at4_raise_first_plr
add("mwc_iw4s.weap_at4_raise_first_plr", CHAN_STATIC, {0.4143, 0.452}, 75, 100, "mwc/iw4/wpfoly_at4_raise_first_v1.wav")
-- weap_at4_raise_plr
add("mwc_iw4s.weap_at4_raise_plr", CHAN_STATIC, {0.4143, 0.452}, 75, 100, "mwc/iw4/wpfoly_at4_raise_v1.wav")
-- weap_aug_fire_plr
add("mwc_iw4s.weap_aug_fire_plr", CHAN_WEAPON, {0.4288, 0.4711}, 140, {85, 95}, "mwc/iw4/weap_aug_slst_2b.wav")
-- weap_barrett_fire_plr
add("mwc_iw4s.weap_barrett_fire_plr", CHAN_WEAPON, {0.8649, 0.8835}, 140, {100, 110}, "mwc/iw4/weap_barrett_slst_2b.wav")
-- weap_coltanaconda_chamber_plr
add("mwc_iw4s.weap_coltanaconda_chamber_plr", CHAN_STATIC, {0.4143, 0.452}, 75, 100, "mwc/iw4/wpfoly_anaconda_reload_chamber_v1.wav")
-- weap_coltanaconda_clipin_plr
add("mwc_iw4s.weap_coltanaconda_clipin_plr", CHAN_STATIC, {0.4143, 0.452}, 75, 100, "mwc/iw4/wpfoly_anaconda_reload_clipin_v1.wav")
-- weap_coltanaconda_clipout_plr
add("mwc_iw4s.weap_coltanaconda_clipout_plr", CHAN_STATIC, {0.4143, 0.452}, 75, 100, "mwc/iw4/wpfoly_anaconda_reload_clipout_v1.wav")
-- weap_coltanaconda_lift_plr
add("mwc_iw4s.weap_coltanaconda_lift_plr", CHAN_STATIC, {0.4143, 0.452}, 75, 100, "mwc/iw4/wpfoly_anaconda_reload_lift_v1.wav")
-- weap_de50_chamber_plr
add("mwc_iw4s.weap_de50_chamber_plr", CHAN_STATIC, {0.339, 0.3766}, 75, 100, "mwc/iw4/wpfoly_de50_reload_chamber_v1.wav")
-- weap_de50_clift_plr
add("mwc_iw4s.weap_de50_clift_plr", CHAN_STATIC, {0.339, 0.3766}, 75, 100, "mwc/iw4/wpfoly_colt1911_reload_lift_v1.wav")
-- weap_de50_clipin_plr
add("mwc_iw4s.weap_de50_clipin_plr", CHAN_STATIC, {0.339, 0.3766}, 75, 100, "mwc/iw4/wpfoly_de50_reload_clipin_v1.wav")
-- weap_de50_clipout_plr
add("mwc_iw4s.weap_de50_clipout_plr", CHAN_STATIC, {0.339, 0.3766}, 75, 100, "mwc/iw4/wpfoly_de50_reload_clipout_v1.wav")
-- weap_degtyarev_rpd_fire_plr
add("mwc_iw4s.weap_degtyarev_rpd_fire_plr", CHAN_WEAPON, {0.4832, 0.5315}, 140, {100, 110}, "mwc/iw4/wpnfire_rpd_v2.wav")
-- weap_deserteagle_fire_aki
add("mwc_iw4s.weap_deserteagle_fire_aki", CHAN_STATIC, {0.4349, 0.4772}, 140, {105, 115}, "mwc/iw4/weap_deserteagle_slst_2.wav")
-- weap_deserteagle_fire_plr
add("mwc_iw4s.weap_deserteagle_fire_plr", CHAN_STATIC, {0.4349, 0.4772}, 75, {110, 120}, "mwc/iw4/weap_deserteagle_slst_2.wav")
-- weap_famas_chamber_plr
add("mwc_iw4s.weap_famas_chamber_plr", CHAN_STATIC, {0.4143, 0.452}, 75, 100, "mwc/iw4/wpfoly_famas_reload_chamber_v1.wav")
-- weap_famas_clipin_plr
add("mwc_iw4s.weap_famas_clipin_plr", CHAN_STATIC, {0.4143, 0.452}, 75, 100, "mwc/iw4/wpfoly_famas_reload_clipin_v1.wav")
-- weap_famas_clipout_plr
add("mwc_iw4s.weap_famas_clipout_plr", CHAN_STATIC, {0.4143, 0.452}, 75, 100, "mwc/iw4/wpfoly_famas_reload_clipout_v1.wav")
-- weap_famas_fire_plr
add("mwc_iw4s.weap_famas_fire_plr", CHAN_WEAPON, {0.4953, 0.5376}, 140, {95, 105}, "mwc/iw4/weap_famas_slst_1.wav")
-- weap_fn2000_chamber_plr
add("mwc_iw4s.weap_fn2000_chamber_plr", CHAN_STATIC, {0.4143, 0.452}, 75, 100, "mwc/iw4/wpfoly_fn2000_reload_chamber_v1.wav")
-- weap_fn2000_clipin_plr
add("mwc_iw4s.weap_fn2000_clipin_plr", CHAN_STATIC, {0.4143, 0.452}, 75, 100, "mwc/iw4/wpfoly_fn2000_reload_clipin_v1.wav")
-- weap_fn2000_clipout_plr
add("mwc_iw4s.weap_fn2000_clipout_plr", CHAN_STATIC, {0.4143, 0.452}, 75, 100, "mwc/iw4/wpfoly_fn2000_reload_clipout_v1.wav")
-- weap_fn2000_fire_plr
add("mwc_iw4s.weap_fn2000_fire_plr", CHAN_WEAPON, {0.3684, 0.4107}, 140, {97, 107}, "mwc/iw4/weap_fn2000_slst_11.wav")
-- weap_fn2000_first_lift_chamber_plr
add("mwc_iw4s.weap_fn2000_first_lift_chamber_plr", CHAN_STATIC, {0.4143, 0.452}, 75, 100, "mwc/iw4/wpfoly_fn2000_reload_first_chamber_v1.wav")
-- weap_fn2000_first_lift_plr
add("mwc_iw4s.weap_fn2000_first_lift_plr", CHAN_STATIC, {0.4143, 0.452}, 75, 100, "mwc/iw4/wpfoly_fn2000_reload_first_lift_v1.wav")
-- weap_fn2000_lift_plr
add("mwc_iw4s.weap_fn2000_lift_plr", CHAN_STATIC, {0.4143, 0.452}, 75, 100, "mwc/iw4/wpfoly_fn2000_reload_lift_v1.wav")
-- weap_fnfal_chamber_plr
add("mwc_iw4s.weap_fnfal_chamber_plr", CHAN_STATIC, {0.4143, 0.452}, 75, 100, "mwc/iw4/wpfoly_fal_reload_chamber_v1.wav")
-- weap_fnfal_clipin_plr
add("mwc_iw4s.weap_fnfal_clipin_plr", CHAN_STATIC, {0.4143, 0.452}, 75, 100, "mwc/iw4/wpfoly_fal_reload_clipin_v1.wav")
-- weap_fnfal_clipout_plr
add("mwc_iw4s.weap_fnfal_clipout_plr", CHAN_STATIC, {0.4143, 0.452}, 75, 100, "mwc/iw4/wpfoly_fal_reload_clipout_v1.wav")
-- weap_fnfal_fire_plr
add("mwc_iw4s.weap_fnfal_fire_plr", CHAN_WEAPON, {0.4288, 0.4711}, 140, {110, 120}, "mwc/iw4/weap_fnfal_slst_01c.wav")
-- weap_fnfal_lift_plr
add("mwc_iw4s.weap_fnfal_lift_plr", CHAN_STATIC, {0.4143, 0.452}, 75, 100, "mwc/iw4/wpfoly_fal_reload_lift_v1.wav")
-- weap_fnp90_fire_aki
add("mwc_iw4s.weap_fnp90_fire_aki", CHAN_STATIC, {0.3564, 0.3986}, 140, {85, 95}, "mwc/iw4/weap_p90_slst_1.wav")
-- weap_fnp90_fire_plr
add("mwc_iw4s.weap_fnp90_fire_plr", CHAN_WEAPON, {0.3564, 0.3986}, 140, {90, 100}, "mwc/iw4/weap_p90_slst_1.wav")
-- weap_fnp90silenced_fire_aki
add("mwc_iw4s.weap_fnp90silenced_fire_aki", CHAN_STATIC, {0.302, 0.3322}, 140, {88, 98}, "mwc/iw4/weap_p90_silencer_slst_1.wav")
-- weap_fnp90silenced_fire_plr
add("mwc_iw4s.weap_fnp90silenced_fire_plr", CHAN_WEAPON, {0.302, 0.3322}, 95, {93, 103}, "mwc/iw4/weap_p90_silencer_slst_1.wav")
-- weap_glock_chamber_plr
add("mwc_iw4s.weap_glock_chamber_plr", CHAN_STATIC, {0.4143, 0.452}, 75, 100, "mwc/iw4/wpfoly_glock_reload_chamber_v1.wav")
-- weap_glock_clipin_plr
add("mwc_iw4s.weap_glock_clipin_plr", CHAN_STATIC, {0.4143, 0.452}, 75, 100, "mwc/iw4/wpfoly_glock_reload_clipin_v1.wav")
-- weap_glock_clipout_plr
add("mwc_iw4s.weap_glock_clipout_plr", CHAN_STATIC, {0.4143, 0.452}, 75, 100, "mwc/iw4/wpfoly_glock_reload_clipout_v1.wav")
-- weap_glock_fire_aki
add("mwc_iw4s.weap_glock_fire_aki", CHAN_STATIC, {0.4711, 0.5134}, 140, {100, 110}, "mwc/iw4/weap_glock_slst_1d2.wav")
-- weap_glock_fire_plr
add("mwc_iw4s.weap_glock_fire_plr", CHAN_WEAPON, {0.4711, 0.5134}, 140, {105, 115}, "mwc/iw4/weap_glock_slst_1d2.wav")
-- weap_glock_lift_plr
add("mwc_iw4s.weap_glock_lift_plr", CHAN_STATIC, {0.4143, 0.452}, 75, 100, "mwc/iw4/wpfoly_glock_reload_lift_v1.wav")
-- weap_gp25_chamber_plr
add("mwc_iw4s.weap_gp25_chamber_plr", CHAN_STATIC, {0.4143, 0.452}, 75, 100, "mwc/iw4/wpfoly_ak47gp25_grnd_chamber_v1.wav")
-- weap_gp25_fire_plr
add("mwc_iw4s.weap_gp25_fire_plr", CHAN_WEAPON, {0.5919, 0.598}, 140, {105, 115}, "mwc/iw4/weap_gp25_sl_1.wav")
-- weap_javelin_drop_plr
add("mwc_iw4s.weap_javelin_drop_plr", CHAN_STATIC, {0.4143, 0.452}, 75, 100, "mwc/iw4/wpfoly_at4_drop_v1.wav")
-- weap_javelin_first_cap_plr
add("mwc_iw4s.weap_javelin_first_cap_plr", CHAN_STATIC, {0.4143, 0.452}, 75, 100, "mwc/iw4/wpfoly_javelin_pickup_removecap_v1.wav")
-- weap_javelin_first_lift_plr
add("mwc_iw4s.weap_javelin_first_lift_plr", CHAN_STATIC, {0.4143, 0.452}, 75, 100, "mwc/iw4/wpfoly_javelin_pickup_lift_v1.wav")
-- weap_javelin_lift_plr
add("mwc_iw4s.weap_javelin_lift_plr", CHAN_STATIC, {0.4143, 0.452}, 75, 100, "mwc/iw4/wpfoly_javelin_reload_lift_v1.wav")
-- weap_javelin_raise_plr
add("mwc_iw4s.weap_javelin_raise_plr", CHAN_STATIC, {0.4143, 0.452}, 75, 100, "mwc/iw4/wpfoly_at4_raise_v1.wav")
-- weap_javelin_tube_plr
add("mwc_iw4s.weap_javelin_tube_plr", CHAN_STATIC, {0.4143, 0.452}, 75, 100, "mwc/iw4/wpfoly_javelin_reload_tube_v1.wav")
-- weap_kriss_chamber_plr
add("mwc_iw4s.weap_kriss_chamber_plr", CHAN_STATIC, {0.4143, 0.452}, 75, 100, "mwc/iw4/wpfoly_kriss_reload_chamber_v1.wav")
-- weap_kriss_clipin_plr
add("mwc_iw4s.weap_kriss_clipin_plr", CHAN_STATIC, {0.4143, 0.452}, 75, 100, "mwc/iw4/wpfoly_kriss_reload_clipin_v1.wav")
-- weap_kriss_clipout_plr
add("mwc_iw4s.weap_kriss_clipout_plr", CHAN_STATIC, {0.4143, 0.452}, 75, 100, "mwc/iw4/wpfoly_kriss_reload_clipout_v1.wav")
-- weap_kriss_fire_aki
add("mwc_iw4s.weap_kriss_fire_aki", CHAN_STATIC, {0.4288, 0.4711}, 140, {110, 120}, "mwc/iw4/wpnfire_kriss_v2_03.wav")
-- weap_kriss_fire_plr
add("mwc_iw4s.weap_kriss_fire_plr", CHAN_WEAPON, {0.4288, 0.4711}, 140, {115, 125}, "mwc/iw4/wpnfire_kriss_v2_03.wav")
-- weap_kriss_first_lift_plr
add("mwc_iw4s.weap_kriss_first_lift_plr", CHAN_STATIC, {0.4143, 0.452}, 75, 100, "mwc/iw4/wpfoly_kriss_reload_first_lift_v1.wav")
-- weap_kriss_lift_plr
add("mwc_iw4s.weap_kriss_lift_plr", CHAN_STATIC, {0.4143, 0.452}, 75, 100, "mwc/iw4/wpfoly_kriss_reload_lift_v1.wav")
-- weap_lmgsilenced_fire_plr
add("mwc_iw4s.weap_lmgsilenced_fire_plr", CHAN_WEAPON, {0.3926, 0.453}, 95, {100, 105}, "mwc/iw4/wpnfire_lmg_silenced_plyr.wav")
-- weap_m1014_fire_plr
add("mwc_iw4s.weap_m1014_fire_plr", CHAN_WEAPON, {0.4711, 0.5074}, 140, {90, 100}, "mwc/iw4/weap_m1014_slst_y1b.wav")
-- weap_m14sniper_clipout_plr
add("mwc_iw4s.weap_m14sniper_clipout_plr", CHAN_STATIC, {0.4143, 0.452}, 75, 100, "mwc/iw4/wpfoly_m14_reload_clipout_v1.wav")
-- weap_m14sniper_fire_plr
add("mwc_iw4s.weap_m14sniper_fire_plr", CHAN_WEAPON, {0.5496, 0.5678}, 140, {80, 90}, "mwc/iw4/weap_m14_slst_5.wav")
-- weap_m16_fire_plr
add("mwc_iw4s.weap_m16_fire_plr", CHAN_WEAPON, {0.4651, 0.5074}, 140, {80, 90}, "mwc/iw4/weap_m4_slst_1c4.wav")
-- weap_m1887_close_plr
add("mwc_iw4s.weap_m1887_close_plr", CHAN_STATIC, {0.4143, 0.452}, 75, 100, "mwc/iw4/wpfoly_m1887_reload_close_v1.wav")
-- weap_m1887_lift_plr
add("mwc_iw4s.weap_m1887_lift_plr", CHAN_STATIC, {0.4143, 0.452}, 75, 100, "mwc/iw4/wpfoly_m1887_reload_lift_v1.wav")
-- weap_m1887_loop_plr
add("mwc_iw4s.weap_m1887_loop_plr", CHAN_STATIC, {0.4143, 0.452}, 75, {95, 105}, "mwc/iw4/wpfoly_m1887_reload_shell_v1.wav")
-- weap_m1887_open_plr
add("mwc_iw4s.weap_m1887_open_plr", CHAN_STATIC, {0.4143, 0.452}, 75, 100, "mwc/iw4/wpfoly_m1887_reload_open_v1.wav")
-- weap_m203_chamber_close_plr
add("mwc_iw4s.weap_m203_chamber_close_plr", CHAN_STATIC, {0.4143, 0.452}, 75, 100, "mwc/iw4/wpfoly_m203_chamber_close_v12.wav")
-- weap_m203_chamber_open_plr
add("mwc_iw4s.weap_m203_chamber_open_plr", CHAN_STATIC, {0.4143, 0.452}, 75, 100, "mwc/iw4/wpfoly_m203_chamber_open_v12.wav")
-- weap_m203_load_plr
add("mwc_iw4s.weap_m203_load_plr", CHAN_STATIC, {0.4143, 0.452}, 75, 100, "mwc/iw4/wpfoly_m203_load_v12.wav")
-- weap_m240_fire_plr
add("mwc_iw4s.weap_m240_fire_plr", CHAN_WEAPON, {0.4892, 0.5315}, 140, {65, 75}, "mwc/iw4/weap_m240_slst_1e5.wav")
-- weap_m4benelli_end_plr
add("mwc_iw4s.weap_m4benelli_end_plr", CHAN_STATIC, {0.4143, 0.452}, 75, 100, "mwc/iw4/wpfoly_m4ben_reload_end_v1.wav")
-- weap_m4benelli_loop_plr
add("mwc_iw4s.weap_m4benelli_loop_plr", CHAN_STATIC, {0.4143, 0.452}, 75, {95, 105}, "mwc/iw4/wpfoly_m4ben_reload_loop_v1.wav")
-- weap_m4benelli_start_plr
add("mwc_iw4s.weap_m4benelli_start_plr", CHAN_STATIC, {0.4143, 0.452}, 75, 100, "mwc/iw4/wpfoly_m4ben_reload_lift_v1.wav")
-- weap_m4carbine_chamber_close_plr
add("mwc_iw4s.weap_m4carbine_chamber_close_plr", CHAN_STATIC, {0.4143, 0.452}, 75, 100, "mwc/iw4/wpfoly_m4reload_chamber_v10.wav")
-- weap_m4carbine_clipin_plr
add("mwc_iw4s.weap_m4carbine_clipin_plr", CHAN_STATIC, {0.4143, 0.452}, 75, 100, "mwc/iw4/wpfoly_m4reload_clipin_v10.wav")
-- weap_m4carbine_clipout_plr
add("mwc_iw4s.weap_m4carbine_clipout_plr", CHAN_STATIC, {0.4143, 0.452}, 75, 100, "mwc/iw4/wpfoly_m4reload_clipout_v10.wav")
-- weap_m4carbine_fire_plr
add("mwc_iw4s.weap_m4carbine_fire_plr", CHAN_WEAPON, {0.4953, 0.5376}, 140, {90, 100}, "mwc/iw4/weap_m4_slst_65dmp.wav")
-- weap_m4carbine_first_chamber_plr
add("mwc_iw4s.weap_m4carbine_first_chamber_plr", CHAN_STATIC, {0.4143, 0.452}, 75, 100, "mwc/iw4/wpfoly_ak47_reload_chamber_v4.wav")
-- weap_m4carbine_lift_plr
add("mwc_iw4s.weap_m4carbine_lift_plr", CHAN_STATIC, {0.4143, 0.452}, 75, 100, "mwc/iw4/wpfoly_m4reload_lift_v10.wav")
-- weap_m4m16_switch_back
add("mwc_iw4s.weap_m4m16_switch_back", CHAN_STATIC, {0.0906, 0.1208}, 75, 90, "mwc/iw4/pu_weapon01.wav")
-- weap_m4m16_switch_grenade
add("mwc_iw4s.weap_m4m16_switch_grenade", CHAN_STATIC, {0.0906, 0.1208}, 75, 90, "mwc/iw4/pu_weapon01.wav")
-- weap_m4silenced_fire_plr
add("mwc_iw4s.weap_m4silenced_fire_plr", CHAN_WEAPON, {0.453, 0.4832}, 95, {75, 85}, "mwc/iw4/weap_m4_silencer_slst_2b.wav")
-- weap_m79_chamber_plr
add("mwc_iw4s.weap_m79_chamber_plr", CHAN_STATIC, {0.4143, 0.452}, 75, 100, "mwc/iw4/wpfoly_m79_reload_chamber_v1.wav")
-- weap_m79_clipin_plr
add("mwc_iw4s.weap_m79_clipin_plr", CHAN_STATIC, {0.4143, 0.452}, 75, 100, "mwc/iw4/wpfoly_m79_reload_clipin_v1.wav")
-- weap_m79_clipout_plr
add("mwc_iw4s.weap_m79_clipout_plr", CHAN_STATIC, {0.4143, 0.452}, 75, 100, "mwc/iw4/wpfoly_m79_reload_clipout_v1.wav")
-- weap_m79_fire_plr
add("mwc_iw4s.weap_m79_fire_plr", CHAN_WEAPON, {0.744, 0.7812}, 140, {100, 110}, "mwc/iw4/weap_m79_sl_2d.wav")
-- weap_m79_first_lift_plr
add("mwc_iw4s.weap_m79_first_lift_plr", CHAN_STATIC, {0.4143, 0.452}, 75, 100, "mwc/iw4/wpfoly_m79_reload_pullout_v1.wav")
-- weap_m79_lift_plr
add("mwc_iw4s.weap_m79_lift_plr", CHAN_STATIC, {0.4143, 0.452}, 75, 100, "mwc/iw4/wpfoly_m79_reload_lift_v1.wav")
-- weap_m79_open_plr
add("mwc_iw4s.weap_m79_open_plr", CHAN_STATIC, {0.4143, 0.452}, 75, 100, "mwc/iw4/wpfoly_m79_reload_open_v1.wav")
-- weap_m79_putaway_plr
add("mwc_iw4s.weap_m79_putaway_plr", CHAN_STATIC, {0.4143, 0.452}, 75, 100, "mwc/iw4/wpfoly_m79_reload_putaway_v1.wav")
-- weap_m82_chamber_close_plr
add("mwc_iw4s.weap_m82_chamber_close_plr", CHAN_STATIC, {0.4143, 0.452}, 75, 100, "mwc/iw4/wpfoly_m82_reload_chamber_v1.wav")
-- weap_m82_clipin_plr
add("mwc_iw4s.weap_m82_clipin_plr", CHAN_STATIC, {0.4143, 0.452}, 75, 100, "mwc/iw4/wpfoly_m82_reload_clipin_v1.wav")
-- weap_m82_clipout_plr
add("mwc_iw4s.weap_m82_clipout_plr", CHAN_STATIC, {0.4143, 0.452}, 75, 100, "mwc/iw4/wpfoly_m82_reload_clipout_v1.wav")
-- weap_m82_lift_plr
add("mwc_iw4s.weap_m82_lift_plr", CHAN_STATIC, {0.4143, 0.452}, 75, 100, "mwc/iw4/wpfoly_m82_reload_lift_v1.wav")
-- weap_m9_chamber_plr
add("mwc_iw4s.weap_m9_chamber_plr", CHAN_STATIC, {0.4143, 0.452}, 75, 100, "mwc/iw4/wpfoly_beretta9mm_reload_chamber_v2.wav")
-- weap_m9_clipin_plr
add("mwc_iw4s.weap_m9_clipin_plr", CHAN_STATIC, {0.4143, 0.452}, 75, 100, "mwc/iw4/wpfoly_beretta9mm_reload_clipin_v2.wav")
-- weap_m9_clipout_plr
add("mwc_iw4s.weap_m9_clipout_plr", CHAN_STATIC, {0.4143, 0.452}, 75, 100, "mwc/iw4/wpfoly_beretta9mm_reload_clipout_v2.wav")
-- weap_m9_fire_aki
add("mwc_iw4s.weap_m9_fire_aki", CHAN_STATIC, {0.3745, 0.4047}, 140, {90, 100}, "mwc/iw4/weap_beretta_slst_3c.wav")
-- weap_m9_fire_plr
add("mwc_iw4s.weap_m9_fire_plr", CHAN_WEAPON, {0.3745, 0.4047}, 140, {95, 105}, "mwc/iw4/weap_beretta_slst_3c.wav")
-- weap_magpulsilenced_fire_aki
add("mwc_iw4s.weap_magpulsilenced_fire_aki", CHAN_STATIC, {0.2295, 0.2597}, 140, {88, 98}, "mwc/iw4/weap_magpulsilenced_slst_3d3.wav")
-- weap_magpulsilenced_fire_plr
add("mwc_iw4s.weap_magpulsilenced_fire_plr", CHAN_WEAPON, {0.2295, 0.2597}, 95, {83, 93}, "mwc/iw4/weap_magpulsilenced_slst_3d3.wav")
-- weap_mech_layer_l_plr
add("mwc_iw4s.weap_mech_layer_l_plr", CHAN_STATIC, {0.4832, 0.5436}, 75, {110, 120}, {"mwc/iw4/mech_layer_c1.wav", "mwc/iw4/mech_layer_c2.wav", "mwc/iw4/mech_layer_c3.wav", "mwc/iw4/mech_layer_c4.wav", "mwc/iw4/mech_layer_c5.wav", "mwc/iw4/mech_layer_c6.wav", "mwc/iw4/mech_layer_c7.wav", "mwc/iw4/mech_layer_c8.wav"})
-- weap_mech_layer_vl_plr
add("mwc_iw4s.weap_mech_layer_vl_plr", CHAN_STATIC, {0.0604, 0.1208}, 75, {110, 120}, {"mwc/iw4/mech_layer_c1.wav", "mwc/iw4/mech_layer_c2.wav", "mwc/iw4/mech_layer_c3.wav", "mwc/iw4/mech_layer_c4.wav", "mwc/iw4/mech_layer_c5.wav", "mwc/iw4/mech_layer_c6.wav", "mwc/iw4/mech_layer_c7.wav", "mwc/iw4/mech_layer_c8.wav"})
-- weap_mg4_chamber_plr
add("mwc_iw4s.weap_mg4_chamber_plr", CHAN_STATIC, {0.4896, 0.5273}, 75, 100, "mwc/iw4/wpfoly_mg4_reload_chamber_v1.wav")
-- weap_mg4_cliphit_plr
add("mwc_iw4s.weap_mg4_cliphit_plr", CHAN_STATIC, {0.4896, 0.5273}, 75, 100, "mwc/iw4/wpfoly_mg4_reload_hitclip_v1.wav")
-- weap_mg4_clipin_plr
add("mwc_iw4s.weap_mg4_clipin_plr", CHAN_STATIC, {0.4896, 0.5273}, 75, 100, "mwc/iw4/wpfoly_mg4_reload_clipin_v1.wav")
-- weap_mg4_clipout_plr
add("mwc_iw4s.weap_mg4_clipout_plr", CHAN_STATIC, {0.4896, 0.5273}, 75, 100, "mwc/iw4/wpfoly_mg4_reload_clipout_v1.wav")
-- weap_mg4_close_plr
add("mwc_iw4s.weap_mg4_close_plr", CHAN_STATIC, {0.4896, 0.5273}, 75, 100, "mwc/iw4/wpfoly_mg4_reload_close_v1.wav")
-- weap_mg4_fire_plr
add("mwc_iw4s.weap_mg4_fire_plr", CHAN_WEAPON, {0.4832, 0.5315}, 140, {100, 110}, "mwc/iw4/weap_m60_slst_1.wav")
-- weap_mg4_hit_plr
add("mwc_iw4s.weap_mg4_hit_plr", CHAN_STATIC, {0.4896, 0.5273}, 75, 100, "mwc/iw4/wpfoly_mg4_reload_hit_v1.wav")
-- weap_mg4_lift_plr
add("mwc_iw4s.weap_mg4_lift_plr", CHAN_STATIC, {0.4896, 0.5273}, 75, 100, "mwc/iw4/wpfoly_mg4_reload_lift_v1.wav")
-- weap_mg4_open_plr
add("mwc_iw4s.weap_mg4_open_plr", CHAN_STATIC, {0.4896, 0.5273}, 75, 100, "mwc/iw4/wpfoly_mg4_reload_open_v1.wav")
-- weap_miniuzi_chamber_plr
add("mwc_iw4s.weap_miniuzi_chamber_plr", CHAN_STATIC, {0.4143, 0.452}, 75, 100, "mwc/iw4/wpfoly_miniuzi_reload_chamber_v1.wav")
-- weap_miniuzi_clipin_plr
add("mwc_iw4s.weap_miniuzi_clipin_plr", CHAN_STATIC, {0.4143, 0.452}, 75, 100, "mwc/iw4/wpfoly_miniuzi_reload_clipin_v1.wav")
-- weap_miniuzi_clipout_plr
add("mwc_iw4s.weap_miniuzi_clipout_plr", CHAN_STATIC, {0.4143, 0.452}, 75, 100, "mwc/iw4/wpfoly_miniuzi_reload_clipout_v2.wav")
-- weap_miniuzi_fire_aki
add("mwc_iw4s.weap_miniuzi_fire_aki", CHAN_STATIC, {0.5013, 0.5376}, 140, {110, 120}, "mwc/iw4/weap_miniuzi_slst_9.wav")
-- weap_miniuzi_fire_plr
add("mwc_iw4s.weap_miniuzi_fire_plr", CHAN_WEAPON, {0.5013, 0.5376}, 140, {115, 125}, "mwc/iw4/weap_miniuzi_slst_9.wav")
-- weap_miniuzi_lift_plr
add("mwc_iw4s.weap_miniuzi_lift_plr", CHAN_STATIC, {0.4143, 0.452}, 75, 100, "mwc/iw4/wpfoly_miniuzi_reload_lift_v1.wav")
-- weap_miniuzisd_fire_aki
add("mwc_iw4s.weap_miniuzisd_fire_aki", CHAN_STATIC, {0.2416, 0.2537}, 140, {80, 90}, "mwc/iw4/weap_usp45sd_slst_y1.wav")
-- weap_miniuzisd_fire_plr
add("mwc_iw4s.weap_miniuzisd_fire_plr", CHAN_WEAPON, {0.2416, 0.2537}, 95, {85, 95}, "mwc/iw4/weap_usp45sd_slst_y1.wav")
-- weap_mp5_fire_aki
add("mwc_iw4s.weap_mp5_fire_aki", CHAN_STATIC, {0.4651, 0.5074}, 140, {100, 110}, "mwc/iw4/weap_mp5_slst_6m3.wav")
-- weap_mp5_fire_plr
add("mwc_iw4s.weap_mp5_fire_plr", CHAN_WEAPON, {0.4651, 0.5074}, 140, {105, 115}, "mwc/iw4/weap_mp5_slst_6m3.wav")
-- weap_mp5k_chamber_plr
add("mwc_iw4s.weap_mp5k_chamber_plr", CHAN_STATIC, {0.4143, 0.452}, 75, 100, "mwc/iw4/wpfoly_mp5k_reload_chamber_v1.wav")
-- weap_mp5k_clipin_plr
add("mwc_iw4s.weap_mp5k_clipin_plr", CHAN_STATIC, {0.4143, 0.452}, 75, 100, "mwc/iw4/wpfoly_mp5k_reload_clipin_v1.wav")
-- weap_mp5k_clipout_plr
add("mwc_iw4s.weap_mp5k_clipout_plr", CHAN_STATIC, {0.4143, 0.452}, 75, 100, "mwc/iw4/wpfoly_mp5k_reload_clipout_v1.wav")
-- weap_mp5k_hit_plr
add("mwc_iw4s.weap_mp5k_hit_plr", CHAN_STATIC, {0.4896, 0.5273}, 75, 100, "mwc/iw4/wpfoly_mp5k_reload_hit_v1.wav")
-- weap_mp5k_lift_plr
add("mwc_iw4s.weap_mp5k_lift_plr", CHAN_STATIC, {0.4143, 0.452}, 75, 100, "mwc/iw4/wpfoly_mp5k_reload_lift_v1.wav")
-- weap_mp5sd_fire_aki
add("mwc_iw4s.weap_mp5sd_fire_aki", CHAN_STATIC, {0.4349, 0.4772}, 140, {80, 90}, "mwc/iw4/weap_mp5_silencer_slst_2d.wav")
-- weap_mp5sd_fire_plr
add("mwc_iw4s.weap_mp5sd_fire_plr", CHAN_WEAPON, {0.3745, 0.4168}, 95, {85, 95}, "mwc/iw4/weap_mp5_silencer_slst_2d.wav")
-- weap_mp9_chamber_plr
add("mwc_iw4s.weap_mp9_chamber_plr", CHAN_STATIC, {0.4143, 0.452}, 75, 100, "mwc/iw4/wpfoly_mp9_reload_chamber_v1.wav")
-- weap_mp9_clipin_plr
add("mwc_iw4s.weap_mp9_clipin_plr", CHAN_STATIC, {0.4143, 0.452}, 75, 100, "mwc/iw4/wpfoly_mp9_reload_clipin_v1.wav")
-- weap_mp9_clipout_plr
add("mwc_iw4s.weap_mp9_clipout_plr", CHAN_STATIC, {0.4143, 0.452}, 75, 100, "mwc/iw4/wpfoly_mp9_reload_clipout_v1.wav")
-- weap_mp9_lift_plr
add("mwc_iw4s.weap_mp9_lift_plr", CHAN_STATIC, {0.4143, 0.452}, 75, 100, "mwc/iw4/wpfoly_mp9_reload_lift_v1.wav")
-- weap_p90_chamber_plr
add("mwc_iw4s.weap_p90_chamber_plr", CHAN_STATIC, {0.4143, 0.452}, 75, 100, "mwc/iw4/wpfoly_p90_reload_chamber_v1.wav")
-- weap_p90_clipin_plr
add("mwc_iw4s.weap_p90_clipin_plr", CHAN_STATIC, {0.4143, 0.452}, 75, 100, "mwc/iw4/wpfoly_p90_reload_clipin_v1.wav")
-- weap_p90_clipout_plr
add("mwc_iw4s.weap_p90_clipout_plr", CHAN_STATIC, {0.4143, 0.452}, 75, 100, "mwc/iw4/wpfoly_p90_reload_clipout_v1.wav")
-- weap_p90_first_chamber_plr
add("mwc_iw4s.weap_p90_first_chamber_plr", CHAN_STATIC, {0.4143, 0.452}, 75, 100, "mwc/iw4/wpfoly_p90_reload_chamber_v1.wav")
-- weap_p90_first_lift_plr
add("mwc_iw4s.weap_p90_first_lift_plr", CHAN_STATIC, {0.4143, 0.452}, 75, 100, "mwc/iw4/wpfoly_p90_pickup_lift_v1.wav")
-- weap_p90_hit_plr
add("mwc_iw4s.weap_p90_hit_plr", CHAN_STATIC, {0.4143, 0.452}, 75, 100, "mwc/iw4/wpfoly_p90_reload_hit_v1.wav")
-- weap_p90_lift_plr
add("mwc_iw4s.weap_p90_lift_plr", CHAN_STATIC, {0.4143, 0.452}, 75, 100, "mwc/iw4/wpfoly_p90_reload_lift_v1.wav")
-- weap_pp2000_chamber_plr
add("mwc_iw4s.weap_pp2000_chamber_plr", CHAN_STATIC, {0.4143, 0.452}, 75, 100, "mwc/iw4/wpfoly_pp2000_reload_chamber_v1.wav")
-- weap_pp2000_clipin_plr
add("mwc_iw4s.weap_pp2000_clipin_plr", CHAN_STATIC, {0.4143, 0.452}, 75, 100, "mwc/iw4/wpfoly_pp2000_reload_clipin_v1.wav")
-- weap_pp2000_clipout_plr
add("mwc_iw4s.weap_pp2000_clipout_plr", CHAN_STATIC, {0.4143, 0.452}, 75, 100, "mwc/iw4/wpfoly_pp2000_reload_clipout_v1.wav")
-- weap_pp2000_fire_aki
add("mwc_iw4s.weap_pp2000_fire_aki", CHAN_STATIC, {0.5013, 0.5376}, 140, {110, 120}, "mwc/iw4/weap_pp2000_slst_01c2.wav")
-- weap_pp2000_fire_plr
add("mwc_iw4s.weap_pp2000_fire_plr", CHAN_WEAPON, {0.5013, 0.5376}, 140, {115, 125}, "mwc/iw4/weap_pp2000_slst_01c2.wav")
-- weap_pp2000_first_lift_plr
add("mwc_iw4s.weap_pp2000_first_lift_plr", CHAN_STATIC, {0.4143, 0.452}, 75, 100, "mwc/iw4/wpfoly_pp2000_reload_first_lift_v1.wav")
-- weap_pp2000_lift_plr
add("mwc_iw4s.weap_pp2000_lift_plr", CHAN_STATIC, {0.4143, 0.452}, 75, 100, "mwc/iw4/wpfoly_pp2000_reload_lift_v1.wav")
-- weap_ranger_chamber_plr
add("mwc_iw4s.weap_ranger_chamber_plr", CHAN_STATIC, {0.4143, 0.452}, 75, 100, "mwc/iw4/wpfoly_ranger_reload_chamber_v1.wav")
-- weap_ranger_clipin_plr
add("mwc_iw4s.weap_ranger_clipin_plr", CHAN_STATIC, {0.4143, 0.452}, 75, 100, {"mwc/iw4/wpfoly_ranger_reload_clip1in_v1.wav", "mwc/iw4/wpfoly_ranger_reload_clip2in_v1.wav"})
-- weap_ranger_clipout_plr
add("mwc_iw4s.weap_ranger_clipout_plr", CHAN_STATIC, {0.4143, 0.452}, 75, 100, "mwc/iw4/wpfoly_ranger_reload_clipout_v1.wav")
-- weap_ranger_fire_aki
add("mwc_iw4s.weap_ranger_fire_aki", CHAN_STATIC, {0.4892, 0.5255}, 140, {100, 110}, "mwc/iw4/weap_sawshotgun_slst_1d4.wav")
-- weap_ranger_fire_plr
add("mwc_iw4s.weap_ranger_fire_plr", CHAN_WEAPON, {0.4892, 0.5255}, 140, {105, 115}, "mwc/iw4/weap_sawshotgun_slst_1d4.wav")
-- weap_ranger_lift_plr
add("mwc_iw4s.weap_ranger_lift_plr", CHAN_STATIC, {0.4143, 0.452}, 75, 100, "mwc/iw4/wpfoly_ranger_reload_lift_v1.wav")
-- weap_ranger_open_plr
add("mwc_iw4s.weap_ranger_open_plr", CHAN_STATIC, {0.4143, 0.452}, 75, 100, "mwc/iw4/wpfoly_ranger_reload_open_v1.wav")
-- weap_rpd_chamber_plr
add("mwc_iw4s.weap_rpd_chamber_plr", CHAN_STATIC, {0.4896, 0.5273}, 75, 100, "mwc/iw4/wpfoly_rpd_reload_chamber_v1.wav")
-- weap_rpd_clipin_plr
add("mwc_iw4s.weap_rpd_clipin_plr", CHAN_STATIC, {0.4896, 0.5273}, 75, 100, "mwc/iw4/wpfoly_rpd_reload_clipin_v1.wav")
-- weap_rpd_clipout_plr
add("mwc_iw4s.weap_rpd_clipout_plr", CHAN_STATIC, {0.4896, 0.5273}, 75, 100, "mwc/iw4/wpfoly_rpd_reload_clipout_v1.wav")
-- weap_rpd_close_plr
add("mwc_iw4s.weap_rpd_close_plr", CHAN_STATIC, {0.4896, 0.5273}, 75, 100, "mwc/iw4/wpfoly_rpd_reload_close_v1.wav")
-- weap_rpd_drop_plr
add("mwc_iw4s.weap_rpd_drop_plr", CHAN_STATIC, {0.4896, 0.5273}, 75, 100, "mwc/iw4/wpfoly_m60_reload_drop_v1.wav")
-- weap_rpd_hit_plr
add("mwc_iw4s.weap_rpd_hit_plr", CHAN_STATIC, {0.4896, 0.5273}, 75, 100, "mwc/iw4/wpfoly_rpd_reload_hit_v1.wav")
-- weap_rpd_lift_plr
add("mwc_iw4s.weap_rpd_lift_plr", CHAN_STATIC, {0.4896, 0.5273}, 75, 100, "mwc/iw4/wpfoly_rpd_reload_lift_v1.wav")
-- weap_rpd_open_plr
add("mwc_iw4s.weap_rpd_open_plr", CHAN_STATIC, {0.4896, 0.5273}, 75, 100, "mwc/iw4/wpfoly_rpd_reload_open_v1.wav")
-- weap_rpd_raise_plr
add("mwc_iw4s.weap_rpd_raise_plr", CHAN_STATIC, {0.4896, 0.5273}, 75, 100, "mwc/iw4/wpfoly_m60_reload_raise_v1.wav")
-- weap_rpg_fire_plr
add("mwc_iw4s.weap_rpg_fire_plr", CHAN_WEAPON, {0.7998, 0.8463}, 140, {95, 105}, "mwc/iw4/weap_rpg_slmn_2.wav")
-- weap_rpg_fire_plr_layer
add("mwc_iw4s.weap_rpg_fire_plr_layer", CHAN_STATIC, {0.5738, 0.598}, 75, {150, 160}, "mwc/iw4/weap_abrams120mm_fire1v6.wav")
-- weap_rpg_insert_plr
add("mwc_iw4s.weap_rpg_insert_plr", CHAN_STATIC, {0.4143, 0.452}, 75, 100, "mwc/iw4/wpfoly_rpg_reload_insert_v2.wav")
-- weap_rpg_lift_plr
add("mwc_iw4s.weap_rpg_lift_plr", CHAN_STATIC, {0.4143, 0.452}, 75, 100, "mwc/iw4/wpfoly_rpg_reload_lift_v1.wav")
-- weap_rpg_loop
add("mwc_iw4s.weap_rpg_loop", CHAN_STATIC, {0.5738, 0.604}, 85, {135, 145}, "mwc/iw4/weap_rpg7loop_sl_1.wav")
-- weap_rpg_raise_plr
add("mwc_iw4s.weap_rpg_raise_plr", CHAN_STATIC, {0.4143, 0.452}, 75, 100, "mwc/iw4/wpfoly_at4_raise_v1.wav")
-- weap_rpg_twist_plr
add("mwc_iw4s.weap_rpg_twist_plr", CHAN_STATIC, {0.4143, 0.452}, 75, 100, "mwc/iw4/wpfoly_rpg_reload_twist_v2.wav")
-- weap_sa80_chamber_plr
add("mwc_iw4s.weap_sa80_chamber_plr", CHAN_STATIC, {0.4143, 0.452}, 75, 100, "mwc/iw4/wpfoly_sa80_reload_chamber_v1.wav")
-- weap_sa80_clipin_plr
add("mwc_iw4s.weap_sa80_clipin_plr", CHAN_STATIC, {0.4143, 0.452}, 75, 100, "mwc/iw4/wpfoly_sa80_reload_clipin_v1.wav")
-- weap_sa80_clipout_plr
add("mwc_iw4s.weap_sa80_clipout_plr", CHAN_STATIC, {0.4143, 0.452}, 75, 100, "mwc/iw4/wpfoly_sa80_reload_clipout_v1.wav")
-- weap_sa80_fire_plr
add("mwc_iw4s.weap_sa80_fire_plr", CHAN_WEAPON, {0.5194, 0.5617}, 140, {95, 105}, "mwc/iw4/weap_sa80_slst_1b.wav")
-- weap_sa80_hit_plr
add("mwc_iw4s.weap_sa80_hit_plr", CHAN_STATIC, {0.4143, 0.452}, 75, 100, "mwc/iw4/wpfoly_sa80_reload_hit_v1.wav")
-- weap_sa80_lift_plr
add("mwc_iw4s.weap_sa80_lift_plr", CHAN_STATIC, {0.4143, 0.452}, 75, 100, "mwc/iw4/wpfoly_sa80_reload_lift_v1.wav")
-- weap_scar_chamber_plr
add("mwc_iw4s.weap_scar_chamber_plr", CHAN_STATIC, {0.4143, 0.452}, 75, 100, "mwc/iw4/wpfoly_scar_reload_chamber_v1.wav")
-- weap_scar_clipin_plr
add("mwc_iw4s.weap_scar_clipin_plr", CHAN_STATIC, {0.4143, 0.452}, 75, 100, "mwc/iw4/wpfoly_scar_reload_clipin_v1.wav")
-- weap_scar_clipout_plr
add("mwc_iw4s.weap_scar_clipout_plr", CHAN_STATIC, {0.4143, 0.452}, 75, 100, "mwc/iw4/wpfoly_scar_reload_clipout_v1.wav")
-- weap_scar_fire_plr
add("mwc_iw4s.weap_scar_fire_plr", CHAN_WEAPON, {0.5496, 0.5919}, 140, {95, 105}, "mwc/iw4/weap_scar_slst_06b4.wav")
-- weap_scar_hit_plr
add("mwc_iw4s.weap_scar_hit_plr", CHAN_STATIC, {0.4143, 0.452}, 75, 100, "mwc/iw4/wpfoly_scar_reload_hit_v1.wav")
-- weap_scar_lift_plr
add("mwc_iw4s.weap_scar_lift_plr", CHAN_STATIC, {0.4143, 0.452}, 75, 100, "mwc/iw4/wpfoly_scar_reload_lift_v1.wav")
-- weap_shotattach_chamber_plr
add("mwc_iw4s.weap_shotattach_chamber_plr", CHAN_STATIC, {0.4143, 0.452}, 75, 100, "mwc/iw4/wpfoly_winchester_reload_pump_v1.wav")
-- weap_shotattach_clipin_plr
add("mwc_iw4s.weap_shotattach_clipin_plr", CHAN_STATIC, {0.4143, 0.452}, 75, 100, {"mwc/iw4/wpfoly_shotattach_reload_clipin1_v1.wav", "mwc/iw4/wpfoly_shotattach_reload_clipin2_v1.wav"})
-- weap_shotattach_end_plr
add("mwc_iw4s.weap_shotattach_end_plr", CHAN_STATIC, {0.4143, 0.452}, 75, 100, "mwc/iw4/wpfoly_shotattach_reload_end_v1.wav")
-- weap_shotattach_lift_plr
add("mwc_iw4s.weap_shotattach_lift_plr", CHAN_STATIC, {0.4143, 0.452}, 75, 100, "mwc/iw4/wpfoly_shotattach_reload_lift_v1.wav")
-- weap_snipersilenced_fire_plr
add("mwc_iw4s.weap_snipersilenced_fire_plr", CHAN_WEAPON, {0.5074, 0.5376}, 95, {65, 70}, "mwc/iw4/weap_snipersilenced_slst_1.wav")
-- weap_spas12_close_plr
add("mwc_iw4s.weap_spas12_close_plr", CHAN_STATIC, {0.4143, 0.452}, 75, 100, "mwc/iw4/wpfoly_spas12_reload_close_v1.wav")
-- weap_spas12_lift_plr
add("mwc_iw4s.weap_spas12_lift_plr", CHAN_STATIC, {0.4143, 0.452}, 75, 100, "mwc/iw4/wpfoly_spas12_reload_lift_v1.wav")
-- weap_spas12_loop_plr
add("mwc_iw4s.weap_spas12_loop_plr", CHAN_STATIC, {0.4143, 0.452}, 75, {95, 105}, "mwc/iw4/wpfoly_spas12_reload_loop_v1.wav")
-- weap_spas12_open_plr
add("mwc_iw4s.weap_spas12_open_plr", CHAN_STATIC, {0.4143, 0.452}, 75, 100, "mwc/iw4/wpfoly_spas12_reload_open_v1.wav")
-- weap_stinger_lift_plr
add("mwc_iw4s.weap_stinger_lift_plr", CHAN_STATIC, {0.4143, 0.452}, 75, 100, "mwc/iw4/wpfoly_stinger_pickup_lift_v1.wav")
-- weap_stinger_open_plr
add("mwc_iw4s.weap_stinger_open_plr", CHAN_STATIC, {0.4143, 0.452}, 75, 100, "mwc/iw4/wpfoly_stinger_pickup_open_v1.wav")
-- weap_striker_chamber_plr
add("mwc_iw4s.weap_striker_chamber_plr", CHAN_STATIC, {0.4143, 0.452}, 75, 100, "mwc/iw4/wpfoly_striker_reload_button_v1.wav")
-- weap_striker_clipin_plr
add("mwc_iw4s.weap_striker_clipin_plr", CHAN_STATIC, {0.4143, 0.452}, 75, 100, "mwc/iw4/wpfoly_striker_reload_shell_v1.wav")
-- weap_striker_end_plr
add("mwc_iw4s.weap_striker_end_plr", CHAN_STATIC, {0.4143, 0.452}, 75, 100, "mwc/iw4/wpfoly_striker_reload_end_v1.wav")
-- weap_striker_lift_plr
add("mwc_iw4s.weap_striker_lift_plr", CHAN_STATIC, {0.4143, 0.452}, 75, 100, "mwc/iw4/wpfoly_striker_reload_lift_v1.wav")
-- weap_stryker_fire_plr
add("mwc_iw4s.weap_stryker_fire_plr", CHAN_WEAPON, {0.5496, 0.5859}, 140, {100, 110}, "mwc/iw4/weap_stryker_slst_1b2.wav")
-- weap_styaug_chamber_plr
add("mwc_iw4s.weap_styaug_chamber_plr", CHAN_STATIC, {0.4143, 0.452}, 75, 100, "mwc/iw4/wpfoly_styaug_reload_chamber_v1.wav")
-- weap_styaug_clipin_plr
add("mwc_iw4s.weap_styaug_clipin_plr", CHAN_STATIC, {0.4143, 0.452}, 75, 100, "mwc/iw4/wpfoly_styaug_reload_clipin_v1.wav")
-- weap_styaug_clipout_plr
add("mwc_iw4s.weap_styaug_clipout_plr", CHAN_STATIC, {0.4143, 0.452}, 75, 100, "mwc/iw4/wpfoly_styaug_reload_clipout_v1.wav")
-- weap_styaug_lift_plr
add("mwc_iw4s.weap_styaug_lift_plr", CHAN_STATIC, {0.4143, 0.452}, 75, 100, "mwc/iw4/wpfoly_styaug_reload_lift_v1.wav")
-- weap_tavor_chamber_plr
add("mwc_iw4s.weap_tavor_chamber_plr", CHAN_STATIC, {0.4143, 0.452}, 75, 100, "mwc/iw4/wpfoly_tavor_reload_chamber_v1.wav")
-- weap_tavor_clipin_plr
add("mwc_iw4s.weap_tavor_clipin_plr", CHAN_STATIC, {0.4143, 0.452}, 75, 100, "mwc/iw4/wpfoly_tavor_reload_clipin_v1.wav")
-- weap_tavor_clipout_plr
add("mwc_iw4s.weap_tavor_clipout_plr", CHAN_STATIC, {0.4143, 0.452}, 75, 100, "mwc/iw4/wpfoly_tavor_reload_clipout_v1.wav")
-- weap_tavor_fire_plr
add("mwc_iw4s.weap_tavor_fire_plr", CHAN_WEAPON, {0.5134, 0.5557}, 140, {105, 115}, "mwc/iw4/wpnfire_tavor_v2_01.wav")
-- weap_tavor_lift_plr
add("mwc_iw4s.weap_tavor_lift_plr", CHAN_STATIC, {0.4143, 0.452}, 75, 100, "mwc/iw4/wpfoly_tavor_reload_lift_v1.wav")
-- weap_ump45_chamber_plr
add("mwc_iw4s.weap_ump45_chamber_plr", CHAN_STATIC, {0.4143, 0.452}, 75, 100, "mwc/iw4/wpfoly_ump45_reload_chamber_v1.wav")
-- weap_ump45_clipin_plr
add("mwc_iw4s.weap_ump45_clipin_plr", CHAN_STATIC, {0.4143, 0.452}, 75, 100, "mwc/iw4/wpfoly_ump45_reload_clipin_v1.wav")
-- weap_ump45_clipout_plr
add("mwc_iw4s.weap_ump45_clipout_plr", CHAN_STATIC, {0.4143, 0.452}, 75, 100, "mwc/iw4/wpfoly_ump45_reload_clipout_v1.wav")
-- weap_ump45_fire_aki
add("mwc_iw4s.weap_ump45_fire_aki", CHAN_STATIC, {0.4349, 0.4772}, 140, {95, 105}, "mwc/iw4/weap_ump45_slst_10b.wav")
-- weap_ump45_fire_plr
add("mwc_iw4s.weap_ump45_fire_plr", CHAN_WEAPON, {0.4349, 0.4772}, 140, {100, 110}, "mwc/iw4/weap_ump45_slst_10b.wav")
-- weap_ump45_lift_plr
add("mwc_iw4s.weap_ump45_lift_plr", CHAN_STATIC, {0.4143, 0.452}, 75, 100, "mwc/iw4/wpfoly_ump45_reload_lift_v1.wav")
-- weap_usp45_clipin_plr
add("mwc_iw4s.weap_usp45_clipin_plr", CHAN_STATIC, {0.4143, 0.452}, 75, 100, "mwc/iw4/wpfoly_usp_reload_clipin_v1.wav")
-- weap_usp45_clipout_plr
add("mwc_iw4s.weap_usp45_clipout_plr", CHAN_STATIC, {0.4143, 0.452}, 75, 100, "mwc/iw4/wpfoly_usp_reload_clipout_v2.wav")
-- weap_usp45_fire_aki
add("mwc_iw4s.weap_usp45_fire_aki", CHAN_STATIC, {0.3926, 0.4349}, 140, {80, 90}, "mwc/iw4/weap_usp45_slst_y1b.wav")
-- weap_usp45_fire_plr
add("mwc_iw4s.weap_usp45_fire_plr", CHAN_WEAPON, {0.3926, 0.4349}, 140, {85, 95}, "mwc/iw4/weap_usp45_slst_y1b.wav")
-- weap_usp45_lift_plr
add("mwc_iw4s.weap_usp45_lift_plr", CHAN_STATIC, {0.4143, 0.452}, 75, 100, "mwc/iw4/wpfoly_usp_reload_lift_v1.wav")
-- weap_usp45sd_fire_aki
add("mwc_iw4s.weap_usp45sd_fire_aki", CHAN_STATIC, {0.2416, 0.2537}, 140, {70, 80}, "mwc/iw4/weap_usp45sd_slst_y1.wav")
-- weap_usp45sd_fire_plr
add("mwc_iw4s.weap_usp45sd_fire_plr", CHAN_WEAPON, {0.2416, 0.2537}, 95, {75, 85}, "mwc/iw4/weap_usp45sd_slst_y1.wav")
-- weap_wa2000_fire_plr
add("mwc_iw4s.weap_wa2000_fire_plr", CHAN_WEAPON, {0.5496, 0.5919}, 140, {90, 100}, "mwc/iw4/weap_wa2000_slst_2.wav")
-- weap_winch1200_fire_aki
add("mwc_iw4s.weap_winch1200_fire_aki", CHAN_STATIC, {0.4892, 0.5255}, 140, {90, 100}, "mwc/iw4/weap_win1200_slst_2.wav")
-- weap_winch1200_fire_plr
add("mwc_iw4s.weap_winch1200_fire_plr", CHAN_WEAPON, {0.4892, 0.5255}, 140, {95, 105}, "mwc/iw4/weap_win1200_slst_2.wav")
-- weap_winch1200_loop_plr
add("mwc_iw4s.weap_winch1200_loop_plr", CHAN_STATIC, {0.4143, 0.452}, 75, {95, 105}, "mwc/iw4/wpfoly_winchester_reload_loop_v1.wav")
-- weap_winch1200_pump_plr
add("mwc_iw4s.weap_winch1200_pump_plr", CHAN_STATIC, {0.4143, 0.452}, 75, 100, "mwc/iw4/wpfoly_winchester_reload_pump_v1.wav")
-- weap_winch1200_start_plr
add("mwc_iw4s.weap_winch1200_start_plr", CHAN_STATIC, {0.4143, 0.452}, 75, 100, "mwc/iw4/wpfoly_winchester_reload_lift_v1.wav")
