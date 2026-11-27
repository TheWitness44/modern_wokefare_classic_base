AddCSLuaFile()

-- the grenade bounces moved to mwc_ghosts_sfx.lua (Ghosts); the rocket explosion's debris rattle stays MW Base's
local debrisVolume = 1

sound.Add({
    name =          "MW_Physics.Frag.Debris.Wood",
    channel =       CHAN_BODY, 
    volume =        debrisVolume,
    level =   80,
    sound = {"viper/shared/frag_physics/debris/expl_debris_wood_03.wav", "viper/shared/frag_physics/debris/expl_debris_wood_04.wav", "viper/shared/frag_physics/debris/expl_debris_wood_05.wav"}
})

sound.Add({
    name =          "MW_Physics.Frag.Debris.Concrete",
    channel =       CHAN_BODY, 
    volume =        debrisVolume,
    level =   80,
    sound = {"viper/shared/frag_physics/debris/expl_debris_concrete_01.wav", "viper/shared/frag_physics/debris/expl_debris_concrete_02.wav", "viper/shared/frag_physics/debris/expl_debris_concrete_05.wav"}
})

sound.Add({
    name =          "MW_Physics.Frag.Debris.Metal",
    channel =       CHAN_BODY, 
    volume =        debrisVolume,
    level =   80,
    sound = {"viper/shared/frag_physics/debris/expl_debris_mtl_01.wav", "viper/shared/frag_physics/debris/expl_debris_mtl_02.wav", "viper/shared/frag_physics/debris/expl_debris_mtl_03.wav"}
})

sound.Add({
    name =          "MW_Physics.Frag.Debris.Sand",
    channel =       CHAN_BODY, 
    volume =        debrisVolume,
    level =   80,
    sound = {"viper/shared/frag_physics/debris/expl_debris_sand_01.wav", "viper/shared/frag_physics/debris/expl_debris_sand_02.wav", "viper/shared/frag_physics/debris/expl_debris_sand_03.wav"}
})

sound.Add({
    name =          "MW_Physics.Frag.Debris.Dirt",
    channel =       CHAN_BODY, 
    volume =        debrisVolume,
    level =   80,
    sound = {"viper/shared/frag_physics/debris/expl_debris_dirt_01.wav", "viper/shared/frag_physics/debris/expl_debris_dirt_02.wav", "viper/shared/frag_physics/debris/expl_debris_dirt_03.wav"}
})

sound.Add({
    name =          "MW_Physics.Frag.Debris.Glass",
    channel =       CHAN_BODY, 
    volume =        debrisVolume,
    level =   80,
    sound = "viper/shared/frag_physics/debris/expl_debris_glass_01.wav"
})
