$modelname "weapons/mwc/c_iw4_silencer.mdl"
$cdmaterials "models/mwc/iw4_silencer/"
$scale 0.375
// the frame pair: the root bone carries the -90 yaw, as in every model of the pack
$origin 0 0 0 -90
$definebone "tag_silencer" "" 0 0 0 0 -90 0 0 0 0 0 0 0
$surfaceprop "metal"
$body "c_iw4_silencer" "c_iw4_silencer.smd"
$sequence "idle" "c_iw4_silencer.smd" fps 30
