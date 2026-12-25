AddCSLuaFile()

-- MW2's M203 40mm grenade (gl_masada_mp's projectile block, gl_mp's): Ghosts' launcher grenade scheme with MW2's
-- numbers. Launched at 2400 units/s with 10 upward, armed past 375 units (the weapon passes that as
-- Projectile.ArmTime; before it, a hit is a dud doing 135), then a 300-unit blast falling from 155 at the centre to
-- 25 at the edge. MW2's shell is projectile_m203grenade, the model MW3 kept (models/weapons/mwc/m320_grenade.mdl).
ENT.Base = "mwc_ghosts_gl_grenade"
ENT.Spawnable = false
ENT.Model = Model("models/weapons/mwc/m320_grenade.mdl")
ENT.ExplosionRadius = 300
ENT.ImpactDamage = 135
ENT.InnerDamage = 155
ENT.OuterDamage = 25
-- MW2's sounds, from the IW4 Player Mechanics' alias table (RE/IW4-Dump-Files weapons/mp m79_mp, gl_mp): no
-- projExplosionSound, so the surface's grenade_explode alias; projDudSound grenade_bounce_flesh. The dud's effect stays
-- Ghosts', like the explosion's
ENT.ExplosionAliasPrefix = "grenade_explode_"
ENT.DudSound = "grenade_bounce_flesh"
