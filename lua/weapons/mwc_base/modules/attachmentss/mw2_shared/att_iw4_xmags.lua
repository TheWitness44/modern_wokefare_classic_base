-- MW2's Extended Mags: the magazine as MW2 enlarges it (x1.5 for most guns, x2 for its LMGs and some shotguns and
-- snipers), with no other cost.
require("mwc_iw4_attachments")
ATTACHMENT.Base = "att_ghosts_magazines"
ATTACHMENT.Name = "Extended Mags (MW2)"
ATTACHMENT.Description = "Extended magazines."
ATTACHMENT.Icon = Material("mwc/icons/mw2_shared/weapon_attachment_mags.png")
mwc_iw4_attachments.MakeShared(ATTACHMENT, "xmags", "xmags")
