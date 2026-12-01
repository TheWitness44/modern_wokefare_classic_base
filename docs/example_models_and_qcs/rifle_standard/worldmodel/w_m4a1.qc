$modelname "weapons/mwc/w_m4a1.mdl"
$cdmaterials "models/mwc/m4a1/"
$surfaceprop "weapon"
$contents "solid"
$body "studio" "w_m4a1_lod0.smd"
$bodygroup "foregrip"
{
    studio "w_m4a1_foregrip_lod0.smd"
    blank
}
$bodygroup "sight_off"
{
    blank
    studio "w_m4a1_sight_off_lod0.smd"
}
$bodygroup "sight_on"
{
    studio "w_m4a1_sight_on_lod0.smd"
    blank
}
$lod 20
{
    replacemodel "w_m4a1_lod0.smd" "w_m4a1_lod1.smd"
    replacemodel "w_m4a1_foregrip_lod0.smd" "w_m4a1_foregrip_lod1.smd"
    replacemodel "w_m4a1_sight_off_lod0.smd" "w_m4a1_sight_off_lod1.smd"
    replacemodel "w_m4a1_sight_on_lod0.smd" "w_m4a1_sight_on_lod1.smd"
}
$sequence "idle" "w_m4a1_lod0.smd" fps 30
$attachment "muzzle" "tag_flash" 0 0 0 rotate 0 0 0
$attachment "eject" "tag_brass" 0 0 0 rotate 0 0 0
$bonemerge "ValveBiped.Bip01_R_Hand"
$bonemerge "tag_acog_2"
$bonemerge "tag_eotech"
$bonemerge "tag_foregrip"
$bonemerge "tag_heartbeat"
$bonemerge "tag_m203"
$bonemerge "tag_red_dot"
$bonemerge "tag_shotgun"
$bonemerge "tag_silencer"
$bonemerge "tag_brass"
$bonemerge "tag_clip"
$bonemerge "tag_flash"
$bonemerge "tag_laser"
$bonemerge "tag_sight_off"
$bonemerge "tag_sight_on"
$bonemerge "tag_thermal_scope"
$bonemerge "tag_flash_silenced"
$collisionmodel "w_m4a1_phys.smd"
{
    $mass 3.5
}
