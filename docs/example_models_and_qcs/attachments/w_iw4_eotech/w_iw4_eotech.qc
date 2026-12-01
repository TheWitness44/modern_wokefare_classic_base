$modelname "weapons/mwc/w_iw4_eotech.mdl"
$cdmaterials "models/mwc/iw4_eotech/"
$scale 0.375
// the frame pair: the root bone carries the -90 yaw, as in every model of the pack
$origin 0 0 0 -90
$definebone "tag_eotech" "" 0 0 0 0 -90 0 0 0 0 0 0 0
$surfaceprop "metal"
$body "w_iw4_eotech" "w_iw4_eotech.smd"
$sequence "idle" "w_iw4_eotech.smd" fps 30
