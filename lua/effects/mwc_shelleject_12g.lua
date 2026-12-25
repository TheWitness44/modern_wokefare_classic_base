AddCSLuaFile()

EFFECT.Model = Model("models/mwc/shells/iw4/fx_shotgun_shell.mdl")
EFFECT.Scale = 1.35
EFFECT.Force = 100 
EFFECT.Offset = Vector()
EFFECT.Sounds = {
    Default = Sound("MWC_Casings.shotgun.cement"),
    Water = Sound("MWC_Casings.50bmg.water"),
    [MAT_DIRT] = Sound("MWC_Casings.shotgun.dirt"),
    [MAT_GLASS] = Sound("MWC_Casings.shotgun.glass"),
    [MAT_TILE] = Sound("MWC_Casings.shotgun.glass"),
    [MAT_GRASS] = Sound("MWC_Casings.shotgun.grass"),
    [MAT_FOLIAGE] = Sound("MWC_Casings.shotgun.grass"),
    [MAT_SLOSH] = Sound("MWC_Casings.shotgun.mud"), 
    [MAT_FLESH] = Sound("MWC_Casings.shotgun.mud"),
    [MAT_BLOODYFLESH] = Sound("MWC_Casings.shotgun.mud"),
    [MAT_ALIENFLESH] = Sound("MWC_Casings.shotgun.mud"),
    [MAT_EGGSHELL] = Sound("MWC_Casings.shotgun.mud"),
    [MAT_METAL] = Sound("MWC_Casings.shotgun.metal"),
    [MAT_COMPUTER] = Sound("MWC_Casings.shotgun.metal"),
    [MAT_GRATE] = Sound("MWC_Casings.shotgun.metal"),
    [MAT_SAND] = Sound("MWC_Casings.shotgun.sand"),
    [MAT_SNOW] = Sound("MWC_Casings.shotgun.sand"),
    [MAT_VENT] = Sound("MWC_Casings.shotgun.metal"),
    [MAT_WOOD] = Sound("MWC_Casings.shotgun.wood_hollow")
}

include("mwc_shelleject.lua")     