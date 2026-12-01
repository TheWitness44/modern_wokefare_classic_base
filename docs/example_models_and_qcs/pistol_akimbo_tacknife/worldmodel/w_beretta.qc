$modelname "weapons/mwc/w_beretta.mdl"
$cdmaterials "models/mwc/beretta/"
$surfaceprop "weapon"
$contents "solid"
$body "studio" "w_beretta_lod0.smd"
$lod 20
{
    replacemodel "w_beretta_lod0.smd" "w_beretta_lod1.smd"
}
$sequence "idle" "w_beretta_lod0.smd" fps 30
$attachment "muzzle" "tag_flash" 0 0 0 rotate 0 0 0
$attachment "eject" "tag_brass" 0 0 0 rotate 0 0 0
$bonemerge "ValveBiped.Bip01_R_Hand"
$bonemerge "j_pistol_grip"
$bonemerge "tag_flash"
$bonemerge "tag_brass"
$bonemerge "tag_silencer"
$bonemerge "tag_flash_silenced"
$collisionmodel "w_beretta_phys.smd"
{
    $mass 1.0
}
