ATTACHMENT.Base = "att_sight_reticle"

local BaseClass = MWC_GetAttachmentBaseClass(ATTACHMENT.Base)

function ATTACHMENT:Stats(weapon)
    BaseClass.Stats(self, weapon)
    weapon.Zoom.ViewModelFovMultiplier = weapon.Zoom.ViewModelFovMultiplier * 0.85
    weapon.Zoom.GhostsADSFOV = 50
    weapon.Zoom.FovMultiplier = 50 / 65
    weapon.Zoom.CanHoldBreath = false
end