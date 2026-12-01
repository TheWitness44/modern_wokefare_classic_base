$modelname "weapons/mwc/w_iw4_acog.mdl"
$cdmaterials "models/mwc/iw4_acog/"
$scale 0.375
// the frame pair: the root bone carries the -90 yaw, as in every model of the pack
$origin 0 0 0 -90
$definebone "tag_acog_2" "" 0 0 0 0 -90 0 0 0 0 0 0 0
$surfaceprop "metal"
$body "w_iw4_acog" "w_iw4_acog.smd"
$sequence "idle" "w_iw4_acog.smd" fps 30
