-- Ghosts' gold camo. Every weapon material with a "<name>_gold" sibling swaps to it; the rest (the IA-2's bipod,
-- attachments) keep their normal look, as in Ghosts. A weapon offers it by listing it after "att_camo" in a
-- Customization slot.
ATTACHMENT.Base = "att_camo"
ATTACHMENT.Name = "Gold"
ATTACHMENT.Icon = Material("mwc/icons/ghosts_camo_gold.png", "smooth")

function ATTACHMENT:OverrideWeaponMaterial(path, mat)
    return path, mat .. "_gold"
end
