$modelname "weapons/mwc/c_iw4_grip.mdl"
$cdmaterials "models/mwc/iw4_grip/"
$scale 0.375
// the frame pair: the root bone carries the -90 yaw, as in every model of the pack
$origin 0 0 0 -90
$definebone "tag_foregrip" "" 0 0 0 0 -90 0 0 0 0 0 0 0
$surfaceprop "metal"
$body "c_iw4_grip" "c_iw4_grip.smd"
$sequence "idle" "c_iw4_grip.smd" fps 30
