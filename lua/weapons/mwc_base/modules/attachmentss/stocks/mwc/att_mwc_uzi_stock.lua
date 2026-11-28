-- The Mini-Uzi's stock, unfolded (USER 2026-10-19). The gun carries its stock folded and is held in both hands, the
-- left one on the folded stock (its own clips); unfolded, it goes back to MW2's one-handed hold with the G17's sprint
-- (GhostsAnimationSets.mwc_uzi_stock), the world model shows the stock out (IW4Parts stock) and the shouldered gun kicks
-- 20% less (the USER's pick). Akimbo holds two folded guns, so the two don't go together. No model: the stock is part
-- of the gun. MW2 has no such attachment; the icon is a render of the world model's stock (CoDTools/
-- mwc_mw2_batch_20261009 render_uzi_stock_icon.py).
ATTACHMENT.Base = "att_stock"
ATTACHMENT.Name = "Unfolded Stock"
ATTACHMENT.Description = "The stock swung out to the shoulder for less view kick."
ATTACHMENT.Icon = Material("mwc/icons/mw2_uzi/weapon_attachment_stock.png")
ATTACHMENT.GhostsFamily = "mwc_uzi_stock"
-- its part rule in the gun's IW4Parts
ATTACHMENT.IW4PartName = "uzi_stock"
ATTACHMENT.ExcludedAttachments = {"att_iw4_akimbo"}
ATTACHMENT.ExcludedByAttachments = {"att_iw4_akimbo"}

local VIEW_KICK = 0.8

local BaseClass = MWC_GetAttachmentBaseClass(ATTACHMENT.Base)

function ATTACHMENT:Stats(weapon)
    BaseClass.Stats(self, weapon)
    mwc_recoil.ScaleViewKick(weapon, VIEW_KICK)
end
