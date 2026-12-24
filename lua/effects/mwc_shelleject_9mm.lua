AddCSLuaFile()

EFFECT.Model = Model("models/viper/mw/shells/fx_pistol_shell_lod0.mdl")
EFFECT.Scale = 0.75
EFFECT.Force = 100
EFFECT.Offset = Vector()
EFFECT.Sounds = {
    Default = Sound("MWC_Casings.9mm.cement"),
    Water = Sound("MWC_Casings.9mm.water"),
    [MAT_DIRT] = Sound("MWC_Casings.9mm.dirt"),
    [MAT_GLASS] = Sound("MWC_Casings.9mm.glass"),
    [MAT_TILE] = Sound("MWC_Casings.9mm.glass"),
    [MAT_GRASS] = Sound("MWC_Casings.9mm.grass"),
    [MAT_FOLIAGE] = Sound("MWC_Casings.9mm.grass"),
    [MAT_SLOSH] = Sound("MWC_Casings.9mm.mud"),
    [MAT_FLESH] = Sound("MWC_Casings.9mm.mud"),
    [MAT_BLOODYFLESH] = Sound("MWC_Casings.9mm.mud"),
    [MAT_ALIENFLESH] = Sound("MWC_Casings.9mm.mud"),
    [MAT_EGGSHELL] = Sound("MWC_Casings.9mm.mud"),
    [MAT_METAL] = Sound("MWC_Casings.9mm.metal"),
    [MAT_COMPUTER] = Sound("MWC_Casings.9mm.metal"),
    [MAT_GRATE] = Sound("MWC_Casings.9mm.metal"),
    [MAT_SAND] = Sound("MWC_Casings.9mm.sand"),
    [MAT_SNOW] = Sound("MWC_Casings.9mm.sand"),
    [MAT_VENT] = Sound("MWC_Casings.9mm.metal"),
    [MAT_WOOD] = Sound("MWC_Casings.9mm.wood_hollow")
}

include("mwc_shelleject.lua") 