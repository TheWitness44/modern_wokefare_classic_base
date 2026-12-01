$modelname "weapons/mwc/c_iw4_eotech.mdl"
$cdmaterials "models/mwc/iw4_eotech/"
$scale 0.375
// the frame pair: the root bone carries the -90 yaw, as in every model of the pack
$origin 0 0 0 -90
$definebone "tag_eotech" "" 0 0 0 0 -90 0 0 0 0 0 0 0
$surfaceprop "metal"
$body "c_iw4_eotech" "c_iw4_eotech.smd"
$sequence "idle" "c_iw4_eotech.smd" fps 30
$attachment "reticle" "tag_eotech_reticle" 0.0000 0.0000 0.0000 rotate 0 0 0
$bonemerge "tag_eotech"
$bonemerge "tag_eotech_reticle"
