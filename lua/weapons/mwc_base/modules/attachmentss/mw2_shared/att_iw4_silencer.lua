-- MW2's silencer, cut from MW2's guns (the meshes on tag_silencer; CoDTools/mwc_mw2_attachments_20261014). MW2 sizes
-- it by class: the rifles' and SMGs' (the ACR's), a larger one on every sniper, LMG and shotgun (the CheyTac's) and a
-- smaller one on the pistols (the M9's), each with MW2's own world model. MW2's guns bonemerge it onto their own
-- tag_silencer (their GhostsAttachmentMounts att_iw4_silencer); the others take it on their muzzle mount like the
-- Ghosts silencer. Stats: the gun's
-- <weapon>_silencer_mp, else its MW2 class's median (the ACR's falloff starts at 0.36 and ends at 0.52 of the range).
require("mwc_iw4_attachments")
ATTACHMENT.Base = "att_suppressor"
ATTACHMENT.Name = "Silencer (MW2)"
ATTACHMENT.Description = "Invisible on radar when firing."
ATTACHMENT.Model = Model("models/weapons/mwc/c_iw4_silencer.mdl")
ATTACHMENT.GhostsModels = {
    sniper = Model("models/weapons/mwc/c_iw4_silencer_large.mdl"),
    dmr = Model("models/weapons/mwc/c_iw4_silencer_large.mdl"),
    lmg = Model("models/weapons/mwc/c_iw4_silencer_large.mdl"),
    shotgun = Model("models/weapons/mwc/c_iw4_silencer_large.mdl"),
    pistol = Model("models/weapons/mwc/c_iw4_silencer_pistol.mdl")
}
ATTACHMENT.IW4WorldModels = {
    default = Model("models/weapons/mwc/w_iw4_silencer.mdl"),
    sniper = Model("models/weapons/mwc/w_iw4_silencer_large.mdl"),
    dmr = Model("models/weapons/mwc/w_iw4_silencer_large.mdl"),
    lmg = Model("models/weapons/mwc/w_iw4_silencer_large.mdl"),
    shotgun = Model("models/weapons/mwc/w_iw4_silencer_large.mdl"),
    pistol = Model("models/weapons/mwc/w_iw4_silencer_pistol.mdl")
}
ATTACHMENT.Icon = Material("mwc/icons/mw2_shared/weapon_attachment_suppressor.png")
mwc_iw4_attachments.MakeShared(ATTACHMENT, "silencer", "silencer", "muzzle")
