-- MW2's Tactical Knife (MPUI_TACTICAL, PERKS_DESC_TACTICAL): a knife in the left hand under the pistol, with the
-- gun's own clips and melee (MW2's <weapon>_tactical_mp). The gun does the work (mwc_beretta: its Tactical_* set, ADS set
-- and knife bodygroup); this turns it on with what the gun lists in SWEP.TacticalStats: the knife hand's sight line,
-- and the melee mwc_quick_knife plays as the gun's own (SWEP.QuickKnifeOwn).
ATTACHMENT.Base = "att_iw4_none_akimbo"
ATTACHMENT.Name = "Tactical Knife"
ATTACHMENT.Description = "Faster melee attack"
ATTACHMENT.Icon = Material("mwc/icons/mw2_shared/weapon_attachment_tactical.png")
-- the generated MW2 guns keep their tactical clips as GhostsAnimationSets.iw4_tactical (mwc_iw4/gun.lua)
ATTACHMENT.GhostsFamily = "iw4_tactical"

local BaseClass = MWC_GetAttachmentBaseClass(ATTACHMENT.Base)

function ATTACHMENT:Stats(weapon)
    BaseClass.Stats(self, weapon)
    weapon.Tactical = true
    weapon.GhostsTactical = self.ClassName == "att_ghosts_tactical"
    local tactical = weapon.TacticalStats
    if not tactical then return end
    if tactical.Aim then
        weapon.ViewModelOffsets.Aim.Pos = Vector(tactical.Aim.Pos)
        weapon.ViewModelOffsets.Aim.Angles = Angle(tactical.Aim.Angles)
    end
    if tactical.Melee then
        weapon.QuickKnifeOwn = table.Copy(tactical.Melee)
    end
end
