AddCSLuaFile()

EFFECT.Model = Model("models/viper/mw/shells/vfx_shell_ar_lod0.mdl")
EFFECT.Scale = 0.7
EFFECT.Force = 100
EFFECT.Offset = Vector()
EFFECT.Sounds = {
    Default = Sound("MWC_Casings.556.cement"),
    Water = Sound("MWC_Casings.556.water"),
    [MAT_DIRT] = Sound("MWC_Casings.556.dirt"),
    [MAT_GLASS] = Sound("MWC_Casings.556.glass"),
    [MAT_TILE] = Sound("MWC_Casings.556.glass"),
    [MAT_GRASS] = Sound("MWC_Casings.556.grass"),
    [MAT_FOLIAGE] = Sound("MWC_Casings.556.grass"),
    [MAT_SLOSH] = Sound("MWC_Casings.556.mud"),
    [MAT_FLESH] = Sound("MWC_Casings.556.mud"),
    [MAT_BLOODYFLESH] = Sound("MWC_Casings.556.mud"),
    [MAT_ALIENFLESH] = Sound("MWC_Casings.556.mud"),
    [MAT_EGGSHELL] = Sound("MWC_Casings.556.mud"),
    [MAT_METAL] = Sound("MWC_Casings.556.metal"), 
    [MAT_COMPUTER] = Sound("MWC_Casings.556.metal"),
    [MAT_GRATE] = Sound("MWC_Casings.556.metal"), 
    [MAT_SAND] = Sound("MWC_Casings.556.sand"), 
    [MAT_SNOW] = Sound("MWC_Casings.556.sand"),
    [MAT_VENT] = Sound("MWC_Casings.556.metal"),
    [MAT_WOOD] = Sound("MWC_Casings.556.wood_hollow")
}
    
include("mwc_shelleject.lua")           