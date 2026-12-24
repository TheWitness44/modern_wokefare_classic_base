require("mwc_utils")
require("mwc_scopes")
ATTACHMENT.Base = "att_sight"
ATTACHMENT.RenderOverride = true --allows you to control when to draw att's model

local BaseClass = MWC_GetAttachmentBaseClass(ATTACHMENT.Base)

function ATTACHMENT:Render(weapon)
    BaseClass.Render(self, weapon)
    self:DoReticleStencil(self.m_Model, self.Reticle, weapon)
end

local reticleBoneScaleScratch = Vector(1, 1, 1)

function ATTACHMENT:DoReticleStencil(model, ret, weapon, bStencilOnly)
    local ve = GetViewEntity()
    if IsValid(ve) then
        local now = CurTime()
        if now >= (ve.m_MWCEMPPollAt or 0) then
            ve.m_MWCEMPPollAt = now + 0.25
            ve.m_MWCEMPUntil = ve:GetNWFloat("MW19_EMPEffect", 0)
        end
        if now < (ve.m_MWCEMPUntil or 0) then
            if not bStencilOnly then
                model:DrawModel()
            end
            return
        end
    end

    render.SetStencilWriteMask(0xFF)
    render.SetStencilTestMask(0xFF)
    render.SetStencilReferenceValue(0)
    if bStencilOnly then
        ---@diagnostic disable-next-line: param-type-mismatch
        render.SetStencilCompareFunction(STENCIL_NEVER)
        ---@diagnostic disable-next-line: param-type-mismatch
        render.SetStencilPassOperation(STENCIL_KEEP)
        ---@diagnostic disable-next-line: param-type-mismatch
        render.SetStencilFailOperation(STENCIL_REPLACE)
    else
        ---@diagnostic disable-next-line: param-type-mismatch
        render.SetStencilCompareFunction(STENCIL_ALWAYS)
        ---@diagnostic disable-next-line: param-type-mismatch
        render.SetStencilPassOperation(STENCIL_REPLACE)
        ---@diagnostic disable-next-line: param-type-mismatch
        render.SetStencilFailOperation(STENCIL_KEEP)
    end
    ---@diagnostic disable-next-line: param-type-mismatch
    render.SetStencilZFailOperation(STENCIL_KEEP)
    render.SetStencilEnable(true)
    render.SetStencilReferenceValue(MWC_STENCIL_REFVALUE + 1)

    if self.Reticle.Squash ~= nil then
        local sq = Lerp(weapon:GetAimDelta(), 1, self.Reticle.Squash)
        if model.m_LastReticleSquash ~= sq then
            model.m_LastReticleSquash = sq
            reticleBoneScaleScratch:SetUnpacked(sq, 1, 1)
            model:ManipulateBoneScale(0, reticleBoneScaleScratch)
        end
    end

    model:DrawModel()
    ---@diagnostic disable-next-line: param-type-mismatch
    render.SetStencilCompareFunction(STENCIL_EQUAL)
    ---@diagnostic disable-next-line: param-type-mismatch
    render.SetStencilFailOperation(STENCIL_KEEP)

    --Source attachment, or a bone anchor for models compiled without one (mwc_scopes)
    local att = mwc_scopes.GetReticleAttachment(self)

    if not att then
        render.SetStencilEnable(false)
        return
    end

    local size = ret.Size * weapon:GetViewModel().m_AdsFovMult
    local color = ret.Color
    render.SetMaterial(ret.Material)

    local fwd = att.Ang:Forward()
    local offset = fwd * 100

    if ret.Offset ~= nil then
        offset:Add(att.Ang:Right() * ret.Offset.x)
        offset:Add(att.Ang:Up() * ret.Offset.y)
    end

    if mwc_scopes.IsEnabled(self) and mwc_scopes.IsLensOpen(weapon, self) then
        mwc_scopes.DrawReticle(self, weapon, att, ret, size, offset)
    else
        local dotPos = att.Pos + offset
        fwd:Negate()
        render.DrawQuadEasy(dotPos, fwd, size * 0.01, size * 0.01, color, -att.Ang.r + 180)
        --bullets follow this dot through the viewmodel's recoil
        mwc_scopes.TrackSightKick(self, weapon, dotPos)
    end

    render.SetStencilEnable(false)
end
