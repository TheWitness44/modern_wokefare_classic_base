require("mwc_utils")
require("mwc_scopes")
ATTACHMENT.Base = "att_sight"
ATTACHMENT.RenderOverride = true --allows you to control when to draw att's model

local BaseClass = MWC_GetAttachmentBaseClass(ATTACHMENT.Base)

function ATTACHMENT:Render(weapon)
    BaseClass.Render(self, weapon)
    self:DoReticleStencil(self.m_Model, self.Reticle, weapon)
end

function ATTACHMENT:DoReticleStencil(model, ret, weapon)
    if (IsValid(GetViewEntity())) then
        if (CurTime() < GetViewEntity():GetNWFloat("MW19_EMPEffect", CurTime())) then
            model:DrawModel()
            return
        end
    end

    render.SetStencilWriteMask(0xFF)
    render.SetStencilTestMask(0xFF)
    render.SetStencilReferenceValue(0)
    render.SetStencilCompareFunction(STENCIL_ALWAYS)
    render.SetStencilPassOperation(STENCIL_REPLACE)
    render.SetStencilFailOperation(STENCIL_KEEP)
    render.SetStencilZFailOperation(STENCIL_KEEP)
    render.SetStencilEnable(true)
    render.SetStencilReferenceValue(MWC_STENCIL_REFVALUE + 1)

    if (self.Reticle.Squash != nil) then
        model:ManipulateBoneScale(0, Vector(Lerp(weapon:GetAimDelta(), 1, self.Reticle.Squash), 1, 1))
    end

    model:DrawModel()
    render.SetStencilCompareFunction(STENCIL_EQUAL)

    --Source attachment, or a bone anchor for models compiled without one (mwc_scopes)
    local att = mwc_scopes.GetReticleAttachment(self)

    if (!att) then
        render.SetStencilEnable(false)
        render.ClearStencil()
        return
    end

    local size = ret.Size * weapon:GetViewModel().m_AdsFovMult
    local color = ret.Color
    render.SetMaterial(ret.Material)
    --i don't know which one is faster, but the second one has a roll option
    --render.DrawSprite(att.Pos + att.Ang:Forward() * 100, size * 0.01, size * 0.01, color)
    
    local offset = att.Ang:Forward() * 100
    
    if (ret.Offset != nil) then
        offset = offset + att.Ang:Right() * ret.Offset.x
        offset = offset + att.Ang:Up() * ret.Offset.y
    end

    if (mwc_scopes.IsEnabled(self) && mwc_scopes.IsLensOpen(weapon, self)) then
        mwc_scopes.DrawReticle(self, weapon, att, ret, size, offset)
    else
        render.DrawQuadEasy(att.Pos + offset, att.Ang:Forward():GetNegated(), size * 0.01, size * 0.01, color, -att.Ang.r + 180)
        --bullets follow this dot through the viewmodel's recoil
        mwc_scopes.TrackSightKick(self, weapon, att.Pos + offset)
    end

    render.SetStencilEnable(false)
    render.ClearStencil()
end
