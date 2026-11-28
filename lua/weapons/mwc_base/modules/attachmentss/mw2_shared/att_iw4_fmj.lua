-- MW2's FMJ: double bullet penetration (every MW2 weapon's <weapon>_fmj_mp: penetrateMultiplier 1 -> 2).
require("mwc_iw4_attachments")
ATTACHMENT.Base = "att_ghosts_ammunition"
ATTACHMENT.Name = "FMJ (MW2)"
ATTACHMENT.Description = "Increased bullet penetration."
ATTACHMENT.Icon = Material("mwc/icons/mw2_shared/weapon_attachment_fmj.png")
mwc_iw4_attachments.MakeShared(ATTACHMENT, "fmj", "fmj")
