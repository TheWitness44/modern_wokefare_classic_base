$modelname "weapons/mwc/w_riotshield.mdl"
$cdmaterials "models/mwc/riotshield/"
$surfaceprop "weapon"
$contents "solid"
$body "studio" "w_riotshield_lod0.smd"
$lod 20
{
    replacemodel "w_riotshield_lod0.smd" "w_riotshield_lod1.smd"
}
$sequence "idle" "w_riotshield_lod0.smd" fps 30
$attachment "muzzle" "tag_flash" 0 0 0 rotate 0 0 0
$attachment "eject" "tag_brass" 0 0 0 rotate 0 0 0
$bonemerge "ValveBiped.Bip01_L_Hand"
$bonemerge "tag_riot_shield"
$bonemerge "tag_brass"
$bonemerge "tag_flash"
$collisionmodel "w_riotshield_phys.smd"
{
    $mass 8.0
}
