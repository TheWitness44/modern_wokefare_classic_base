$modelname "weapons/mwc/c_riotshield.mdl"
$include "riotshield_rig.qci"

// $origin -90 and the -90 yaw on tag_view's definebone go together (cod-vm-port frame pair);
// both must precede the body and sequences, like $scale.
$origin 0 0 0 -90
$scale 0.375

$body "studio" "smd/gun.smd"

$cdmaterials "models/mwc/riotshield/"
$surfaceprop "weapon"
$contents "solid"

$sequence "riotshield_idle" "anims/riotshield_idle.smd" fps 30 snap loop
$sequence "riotshield_melee" "anims/riotshield_melee.smd" fps 30 snap
$sequence "riotshield_pullout" "anims/riotshield_pullout.smd" fps 30 snap
$sequence "riotshield_putaway" "anims/riotshield_putaway.smd" fps 30 snap
$sequence "riotshield_sprint_in" "anims/riotshield_sprint_in.smd" fps 30 snap
$sequence "riotshield_sprint_loop" "anims/riotshield_sprint_loop.smd" fps 30 snap loop
$sequence "riotshield_sprint_out" "anims/riotshield_sprint_out.smd" fps 30

$attachment "muzzle" "tag_flash" 0 0 0 rotate 0 0 0
$attachment "eject" "tag_brass" 0 0 0 rotate 0 0 0
$attachment "camera" "tag_camera" 0 0 0 rotate 0 0 0
$attachment "weapon" "j_gun" 0 0 0 rotate 0 0 0
