-- MW2's grip, the vertical foregrip of its LMGs and shotguns (viewmodel_m240's tag_foregrip mesh, the same on the
-- AA-12, MG4 and L86 LSW; CoDTools/mwc_mw2_attachments_20261014). No MW2 world model carries one, so the view model
-- serves third person too. Stats: the gun's <weapon>_grip_mp (faster kick centring: +400 on the LMGs, +500 on the
-- shotguns), else its MW2 class's median.
require("mwc_iw4_attachments")
ATTACHMENT.Base = "att_grip"
ATTACHMENT.Name = "Grip (MW2)"
ATTACHMENT.Description = "Vertical foregrip for reduced recoil."
ATTACHMENT.Model = Model("models/weapons/mwc/c_iw4_grip.mdl")
ATTACHMENT.Icon = Material("mwc/icons/mw2_shared/weapon_attachment_grip.png")
mwc_iw4_attachments.MakeShared(ATTACHMENT, "grip", "grip", "grip")
