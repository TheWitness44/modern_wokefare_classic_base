ATTACHMENT.Base = "att_optic"

local BaseClass = MWC_GetAttachmentBaseClass(ATTACHMENT.Base)
function ATTACHMENT:Render(weapon)
    if (weapon:GetAimModeDelta() > 0.3) then
        self.m_Model:SetBodygroup(
            self.m_Model:FindBodygroupByName(self.Optic.LensBodygroup), 
            1
        )
        self:DoReticleStencil(self.m_Model, self.ReticleHybrid, weapon)
    else
        BaseClass.Render(self, weapon)
    end
end
--fork: its host animations exist only for MW19's guns
ATTACHMENT.SourceGame = "iw8"
ATTACHMENT.GameExclusive = true
