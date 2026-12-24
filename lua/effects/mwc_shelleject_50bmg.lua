AddCSLuaFile()

EFFECT.Model = Model("models/viper/mw/shells/vfx_rifle_shell_lod0.mdl")
EFFECT.Scale = 2
EFFECT.Force = 100
EFFECT.Offset = Vector()
EFFECT.Sounds = {
    Default = Sound("MWC_Casings.50bmg.cement"),
    Water = Sound("MWC_Casings.50bmg.water"), 
    [MAT_DIRT] = Sound("MWC_Casings.50bmg.dirt"),
    [MAT_GLASS] = Sound("MWC_Casings.50bmg.glass"),
    [MAT_TILE] = Sound("MWC_Casings.50bmg.glass"),
    [MAT_GRASS] = Sound("MWC_Casings.50bmg.grass"),
    [MAT_FOLIAGE] = Sound("MWC_Casings.50bmg.grass"),
    [MAT_SLOSH] = Sound("MWC_Casings.50bmg.mud"),
    [MAT_FLESH] = Sound("MWC_Casings.50bmg.mud"),
    [MAT_BLOODYFLESH] = Sound("MWC_Casings.50bmg.mud"),
    [MAT_ALIENFLESH] = Sound("MWC_Casings.50bmg.mud"),
    [MAT_EGGSHELL] = Sound("MWC_Casings.50bmg.mud"),
    [MAT_METAL] = Sound("MWC_Casings.50bmg.metal"),
    [MAT_COMPUTER] = Sound("MWC_Casings.50bmg.metal"),
    [MAT_GRATE] = Sound("MWC_Casings.50bmg.metal"),
    [MAT_SAND] = Sound("MWC_Casings.50bmg.sand"),
    [MAT_SNOW] = Sound("MWC_Casings.50bmg.sand"),
    [MAT_VENT] = Sound("MWC_Casings.50bmg.metal"),
    [MAT_WOOD] = Sound("MWC_Casings.50bmg.wood_hollow")
}

include("mwc_shelleject.lua") 