$modelname "weapons/mwc/c_iw4_acog.mdl"
$cdmaterials "models/mwc/iw4_acog/"
$scale 0.375
// the frame pair: the root bone carries the -90 yaw, as in every model of the pack
$origin 0 0 0 -90
$definebone "tag_acog_2" "" 0 0 0 0 -90 0 0 0 0 0 0 0
$surfaceprop "metal"
$body "c_iw4_acog" "c_iw4_acog.smd"
$sequence "idle" "c_iw4_acog.smd" fps 30
$attachment "reticle" "tag_reticle_acog" 0.0000 0.0000 0.0000 rotate 0 0 0
$bonemerge "tag_acog_2"
$bonemerge "tag_reticle_acog"
