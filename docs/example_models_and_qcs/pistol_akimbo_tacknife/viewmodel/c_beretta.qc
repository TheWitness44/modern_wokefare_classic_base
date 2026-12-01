$modelname "weapons/mwc/c_beretta.mdl"
$include "beretta_rig.qci"

// $origin -90 and the -90 yaw on tag_view's definebone go together (cod-vm-port frame pair);
// both must precede the body and sequences, like $scale.
$origin 0 0 0 -90
$scale 0.375

$body "studio" "smd/gun.smd"
$bodygroup "akimbo"
{
    blank
    studio "smd/lgun.smd"
}
$bodygroup "knife"
{
    blank
    studio "smd/knife.smd"
}

$cdmaterials "models/mwc/beretta/"
$surfaceprop "weapon"
$contents "solid"

$sequence "idle" "anims/idle.smd" fps 30 snap loop
$sequence "akimbo_l_fire" "anims/akimbo_l_fire.smd" fps 30 snap
$sequence "akimbo_l_idle" "anims/akimbo_l_idle.smd" fps 30 snap loop
$sequence "akimbo_l_pullout" "anims/akimbo_l_pullout.smd" fps 30 snap
$sequence "akimbo_l_putaway" "anims/akimbo_l_putaway.smd" fps 30 snap
$sequence "akimbo_l_reload" "anims/akimbo_l_reload.smd" fps 30 snap
$sequence "akimbo_l_reload_empty" "anims/akimbo_l_reload_empty.smd" fps 30 snap
$sequence "akimbo_l_sprint_in" "anims/akimbo_l_sprint_in.smd" fps 30 snap
$sequence "akimbo_l_sprint_loop" "anims/akimbo_l_sprint_loop.smd" fps 30 snap loop
$sequence "akimbo_l_sprint_out" "anims/akimbo_l_sprint_out.smd" fps 30
$sequence "akimbo_r_fire" "anims/akimbo_r_fire.smd" fps 30 snap
$sequence "akimbo_r_idle" "anims/akimbo_r_idle.smd" fps 30 snap loop
$sequence "akimbo_r_pullout" "anims/akimbo_r_pullout.smd" fps 30 snap
$sequence "akimbo_r_putaway" "anims/akimbo_r_putaway.smd" fps 30 snap
$sequence "akimbo_r_reload" "anims/akimbo_r_reload.smd" fps 30 snap
$sequence "akimbo_r_reload_empty" "anims/akimbo_r_reload_empty.smd" fps 30 snap
$sequence "akimbo_r_sprint_in" "anims/akimbo_r_sprint_in.smd" fps 30 snap
$sequence "akimbo_r_sprint_loop" "anims/akimbo_r_sprint_loop.smd" fps 30 snap loop
$sequence "akimbo_r_sprint_out" "anims/akimbo_r_sprint_out.smd" fps 30
$sequence "fire" "anims/fire.smd" fps 30 snap
$sequence "fire_ads" "anims/fire_ads.smd" fps 30 snap
$sequence "lastfire" "anims/lastfire.smd" fps 30 snap
$sequence "pullout" "anims/pullout.smd" fps 30 snap
$sequence "pullout_empty" "anims/pullout_empty.smd" fps 30 snap
$sequence "putaway" "anims/putaway.smd" fps 30 snap
$sequence "putaway_empty" "anims/putaway_empty.smd" fps 30 snap
$sequence "reload" "anims/reload.smd" fps 30 snap
$sequence "reload_empty2" "anims/reload_empty2.smd" fps 30 snap
$sequence "sprint_in" "anims/sprint_in.smd" fps 30 snap
$sequence "sprint_loop" "anims/sprint_loop.smd" fps 30 snap loop
$sequence "sprint_out" "anims/sprint_out.smd" fps 30
$sequence "tactical_fire" "anims/tactical_fire.smd" fps 30 snap
$sequence "tactical_fire_ads" "anims/tactical_fire_ads.smd" fps 30 snap
$sequence "tactical_idle" "anims/tactical_idle.smd" fps 30 snap loop
$sequence "tactical_melee" "anims/tactical_melee.smd" fps 30 snap
$sequence "tactical_pullout" "anims/tactical_pullout.smd" fps 30 snap
$sequence "tactical_putaway" "anims/tactical_putaway.smd" fps 30 snap
$sequence "tactical_reload" "anims/tactical_reload.smd" fps 30 snap
$sequence "tactical_reload_empty" "anims/tactical_reload_empty.smd" fps 30 snap
$sequence "tactical_sprint_in" "anims/tactical_sprint_in.smd" fps 30 snap
$sequence "tactical_sprint_loop" "anims/tactical_sprint_loop.smd" fps 30 snap loop
$sequence "tactical_sprint_out" "anims/tactical_sprint_out.smd" fps 30

$attachment "muzzle" "tag_flash" 0 0 0 rotate 0 0 0
$attachment "eject" "tag_brass" 0 0 0 rotate 0 0 0
$attachment "camera" "tag_camera" 0 0 0 rotate 0 0 0
$attachment "weapon" "j_gun" 0 0 0 rotate 0 0 0
$attachment "muzzle_le" "lgun_tag_flash" 0 0 0 rotate 0 0 0
$attachment "eject_le" "lgun_tag_brass" 0 0 0 rotate 0 0 0
$attachment "weapon_le" "lgun_j_gun" 0 0 0 rotate 0 0 0
