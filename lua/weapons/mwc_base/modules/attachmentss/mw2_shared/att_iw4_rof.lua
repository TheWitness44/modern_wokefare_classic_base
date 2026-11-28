-- MW2's Rapid Fire (an SMG attachment there): a shorter fire time and slower kick centring (its SMGs' <weapon>_rof_mp:
-- fire time about x0.79, kick centring speed -400).
require("mwc_iw4_attachments")
ATTACHMENT.Base = "att_ghosts_fire_control"
ATTACHMENT.Name = "Rapid Fire (MW2)"
ATTACHMENT.Description = "Increased fire rate."
ATTACHMENT.Icon = Material("mwc/icons/mw2_shared/weapon_attachment_dtap.png")
mwc_iw4_attachments.MakeShared(ATTACHMENT, "rof", "rof")
