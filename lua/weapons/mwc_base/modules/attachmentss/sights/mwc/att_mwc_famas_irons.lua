-- The FAMAS's Troy irons as an attachment (USER 2026-10-18). MW2 welds a rail over the F1's carry handle and aims
-- through Troy flip-up sights on it, above the F1's own rear notch and front post. The gun now aims through its own
-- irons (SWEP.ViewModelOffsets.Irons, added in mg_viewmodel cl_calcview while no sight is fitted) and shows the rail
-- and the Troy sights only with this (IW4Parts rail / sight_on, mwc_iw4/gun.lua). No model: both are the gun's own
-- parts. MW2 has no such attachment; the icon is a render of the gun's Troy sights (CoDTools/mwc_mw2_batch_20261009
-- render_famas_irons_icon.py).
ATTACHMENT.Base = "att_sight"
ATTACHMENT.Name = "Alternate Iron Sights"
ATTACHMENT.Description = "Troy flip-up sights on a rail over the carry handle."
ATTACHMENT.Icon = Material("mwc/icons/mw2_famas/weapon_attachment_alt_irons.png")
-- its part rules in the gun's IW4Parts
ATTACHMENT.IW4PartName = "alt_irons"

local BaseClass = MWC_GetAttachmentBaseClass(ATTACHMENT.Base)

-- the aim stays on the Troy sights' line, MW2's own (each build copies the gun's stored offset back first, so this
-- holds only while it's fitted)
function ATTACHMENT:Stats(weapon)
    BaseClass.Stats(self, weapon)
    local irons = weapon.ViewModelOffsets.Irons
    if irons then
        irons.Pos = Vector()
        irons.Angles = Angle()
    end
end
