$modelname "weapons/mwc/c_m4a1.mdl"
$include "m4a1_rig.qci"

// $origin -90 and the -90 yaw on tag_view's definebone go together (cod-vm-port frame pair);
// both must precede the body and sequences, like $scale.
$origin 0 0 0 -90
$scale 0.375

$body "studio" "smd/gun.smd"
$bodygroup "foregrip"
{
    studio "smd/foregrip.smd"
    blank
}
$bodygroup "sight_off"
{
    blank
    studio "smd/sight_off.smd"
}
$bodygroup "sight_on"
{
    studio "smd/sight_on.smd"
    blank
}

$cdmaterials "models/mwc/m4a1/"
$surfaceprop "weapon"
$contents "solid"

$sequence "m4_idle" "anims/m4_idle.smd" fps 30 snap loop
$sequence "m4_ads_fire" "anims/m4_ads_fire.smd" fps 30 snap
$sequence "m4_fire" "anims/m4_fire.smd" fps 30 snap
$sequence "m4_first_time_pullout" "anims/m4_first_time_pullout.smd" fps 30 snap
$sequence "m4_pullout" "anims/m4_pullout.smd" fps 30 snap
$sequence "m4_putaway" "anims/m4_putaway.smd" fps 30 snap
$sequence "m4_quick_pullout" "anims/m4_quick_pullout.smd" fps 30 snap
$sequence "m4_quick_putaway" "anims/m4_quick_putaway.smd" fps 30 snap
$sequence "m4_reload" "anims/m4_reload.smd" fps 30 snap
$sequence "m4_reload_empty" "anims/m4_reload_empty.smd" fps 30 snap
$sequence "m4_shotgun_ads_fire" "anims/m4_shotgun_ads_fire.smd" fps 30 snap
$sequence "m4_shotgun_bullet_2_shotty" "anims/m4_shotgun_bullet_2_shotty.smd" fps 30 snap
$sequence "m4_shotgun_fire" "anims/m4_shotgun_fire.smd" fps 30 snap
$sequence "m4_shotgun_first_time_pullout" "anims/m4_shotgun_first_time_pullout.smd" fps 30 snap
$sequence "m4_shotgun_idle" "anims/m4_shotgun_idle.smd" fps 30 snap loop
$sequence "m4_shotgun_pullout" "anims/m4_shotgun_pullout.smd" fps 30 snap
$sequence "m4_shotgun_putaway" "anims/m4_shotgun_putaway.smd" fps 30 snap
$sequence "m4_shotgun_quick_pullout" "anims/m4_shotgun_quick_pullout.smd" fps 30 snap
$sequence "m4_shotgun_quick_putaway" "anims/m4_shotgun_quick_putaway.smd" fps 30 snap
$sequence "m4_shotgun_reload" "anims/m4_shotgun_reload.smd" fps 30 snap
$sequence "m4_shotgun_reload_empty" "anims/m4_shotgun_reload_empty.smd" fps 30 snap
$sequence "m4_shotgun_shotty_2_bullet" "anims/m4_shotgun_shotty_2_bullet.smd" fps 30 snap
$sequence "m4_shotgun_shotty_fire" "anims/m4_shotgun_shotty_fire.smd" fps 30 snap
$sequence "m4_shotgun_shotty_idle" "anims/m4_shotgun_shotty_idle.smd" fps 30 snap loop
$sequence "m4_shotgun_shotty_pullout" "anims/m4_shotgun_shotty_pullout.smd" fps 30 snap
$sequence "m4_shotgun_shotty_putaway" "anims/m4_shotgun_shotty_putaway.smd" fps 30 snap
$sequence "m4_shotgun_shotty_rechamber" "anims/m4_shotgun_shotty_rechamber.smd" fps 30 snap
$sequence "m4_shotgun_shotty_reload_end" "anims/m4_shotgun_shotty_reload_end.smd" fps 30 snap
$sequence "m4_shotgun_shotty_reload_loop" "anims/m4_shotgun_shotty_reload_loop.smd" fps 30 snap
$sequence "m4_shotgun_shotty_reload_start" "anims/m4_shotgun_shotty_reload_start.smd" fps 30 snap
$sequence "m4_shotgun_shotty_sprint_in" "anims/m4_shotgun_shotty_sprint_in.smd" fps 30 snap
$sequence "m4_shotgun_shotty_sprint_loop" "anims/m4_shotgun_shotty_sprint_loop.smd" fps 30 snap loop
$sequence "m4_shotgun_shotty_sprint_out" "anims/m4_shotgun_shotty_sprint_out.smd" fps 30
$sequence "m4_shotgun_sprint_in" "anims/m4_shotgun_sprint_in.smd" fps 30 snap
$sequence "m4_shotgun_sprint_loop" "anims/m4_shotgun_sprint_loop.smd" fps 30 snap loop
$sequence "m4_shotgun_sprint_out" "anims/m4_shotgun_sprint_out.smd" fps 30
$sequence "m4_sprint_in" "anims/m4_sprint_in.smd" fps 30 snap
$sequence "m4_sprint_loop" "anims/m4_sprint_loop.smd" fps 30 snap loop
$sequence "m4_sprint_out" "anims/m4_sprint_out.smd" fps 30
$sequence "m4m203_ads_fire" "anims/m4m203_ads_fire.smd" fps 30 snap
$sequence "m4m203_bullet_2_grenade" "anims/m4m203_bullet_2_grenade.smd" fps 30 snap
$sequence "m4m203_fire" "anims/m4m203_fire.smd" fps 30 snap
$sequence "m4m203_first_time_pullout" "anims/m4m203_first_time_pullout.smd" fps 30 snap
$sequence "m4m203_grenade_2_bullet" "anims/m4m203_grenade_2_bullet.smd" fps 30 snap
$sequence "m4m203_grenade_fire" "anims/m4m203_grenade_fire.smd" fps 30 snap
$sequence "m4m203_grenade_idle" "anims/m4m203_grenade_idle.smd" fps 30 snap loop
$sequence "m4m203_grenade_pullout" "anims/m4m203_grenade_pullout.smd" fps 30 snap
$sequence "m4m203_grenade_putaway" "anims/m4m203_grenade_putaway.smd" fps 30 snap
$sequence "m4m203_grenade_quick_pullout" "anims/m4m203_grenade_quick_pullout.smd" fps 30 snap
$sequence "m4m203_grenade_quick_putaway" "anims/m4m203_grenade_quick_putaway.smd" fps 30 snap
$sequence "m4m203_grenade_reload" "anims/m4m203_grenade_reload.smd" fps 30 snap
$sequence "m4m203_grenade_sprint_in" "anims/m4m203_grenade_sprint_in.smd" fps 30 snap
$sequence "m4m203_grenade_sprint_loop" "anims/m4m203_grenade_sprint_loop.smd" fps 30 snap loop
$sequence "m4m203_grenade_sprint_out" "anims/m4m203_grenade_sprint_out.smd" fps 30
$sequence "m4m203_idle" "anims/m4m203_idle.smd" fps 30 snap loop
$sequence "m4m203_pullout" "anims/m4m203_pullout.smd" fps 30 snap
$sequence "m4m203_putaway" "anims/m4m203_putaway.smd" fps 30 snap
$sequence "m4m203_quick_pullout" "anims/m4m203_quick_pullout.smd" fps 30 snap
$sequence "m4m203_quick_putaway" "anims/m4m203_quick_putaway.smd" fps 30 snap
$sequence "m4m203_reload" "anims/m4m203_reload.smd" fps 30 snap
$sequence "m4m203_reload_empty" "anims/m4m203_reload_empty.smd" fps 30 snap
$sequence "m4m203_sprint_in" "anims/m4m203_sprint_in.smd" fps 30 snap
$sequence "m4m203_sprint_loop" "anims/m4m203_sprint_loop.smd" fps 30 snap loop
$sequence "m4m203_sprint_out" "anims/m4m203_sprint_out.smd" fps 30

$attachment "muzzle" "tag_flash" 0 0 0 rotate 0 0 0
$attachment "eject" "tag_brass" 0 0 0 rotate 0 0 0
$attachment "camera" "tag_camera" 0 0 0 rotate 0 0 0
$attachment "weapon" "j_gun" 0 0 0 rotate 0 0 0
