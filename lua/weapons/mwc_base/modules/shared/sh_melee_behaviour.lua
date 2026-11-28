AddCSLuaFile()

function SWEP:CanMelee()
    return true
end

--fork: Ghosts' quick knife in place of the bash (mwc_quick_knife: the "Classic CoD" guns, or SWEP.QuickKnife)
function SWEP:UsesQuickKnife()
    return mwc_quick_knife.Uses(self)
end