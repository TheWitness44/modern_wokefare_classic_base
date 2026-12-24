AddCSLuaFile()

function SWEP:CanMelee()
    if self:HasFlag("Holstering") or self:HasFlag("Drawing") or self:HasFlag("Offhanding") or self:HasFlag("Customizing") then
        return false
    end
    if self.UsesQuickKnife and self:UsesQuickKnife() and mwc_quick_knife and mwc_quick_knife.CanStart then
        return mwc_quick_knife.CanStart(self)
    end
    return true
end

--fork: Ghosts' quick knife in place of the bash (mwc_quick_knife: the "Classic CoD" guns, or SWEP.QuickKnife)
function SWEP:UsesQuickKnife()
    return mwc_quick_knife.Uses(self)
end
