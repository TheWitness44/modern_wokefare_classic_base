require("mwc_utils")
require("mwc_scopes")
require("mwc_thermal")
ATTACHMENT.Base = "att_sight_reticle"

local cvScopeGlint = CreateConVar("mgbase_sv_scope_glint", "1", {FCVAR_ARCHIVE, FCVAR_REPLICATED, FCVAR_NOTIFY},
    "Enable light-responsive scope glint on optics aimed toward you.")

if (SERVER) then
    return
end

ATTACHMENT._RTTexture = GetRenderTarget("mw19_rt", 512, 512)

local BaseClass = MWC_GetAttachmentBaseClass(ATTACHMENT.Base)
function ATTACHMENT:Init(weapon)
    BaseClass.Init(self, weapon)

    self.hideModel = ClientsideModel(self.Optic.HideModel, weapon.RenderGroup)
    self.hideModel:SetMoveType(MOVETYPE_NONE)
    self.hideModel:SetNoDraw(true)
end

function ATTACHMENT:OnRemove(weapon)
    BaseClass.OnRemove(self, weapon)

    if (IsValid(self.hideModel)) then
        self.hideModel:Remove()
    end
end

--https://github.com/Lexicality/stencil-tutorial/blob/master/lua/stencil_tutorial/06_cutting_holes_in_props.lua
function ATTACHMENT:Render(weapon, model)
    --fork: mwc_scopes decides when the lens opens; reloading closes it back to glass (paired with the HideWeapon
    --unhide in cl_render), so ADS reloads are watchable instead of playing behind the scope overlay
    local bCanRemoveBodygroup = mwc_scopes.IsLensOpen(weapon, self)
    --fork: models without a lens bodygroup (MW3's MK14 scope) keep their glass; the stencil below never draws the
    --housing inside the lens window anyway
    local mdl = self.m_Model
    if not IsValid(mdl) then return end
    if mdl._cachedLensGroup == nil then
        mdl._cachedLensGroup = mdl:FindBodygroupByName(self.Optic.LensBodygroup or "lens")
    end
    local lensGroup = mdl._cachedLensGroup

    if lensGroup >= 0 then
        local targetBg = bCanRemoveBodygroup and 0 or 1
        if mdl._cachedLensBg ~= targetBg then
            mdl._cachedLensBg = targetBg
            mdl:SetBodygroup(lensGroup, targetBg)
        end
    end

    if (!bCanRemoveBodygroup) then
        self.m_Model:DrawModel()

        if (!self.m_bRemovedRT) then
            render.PushRenderTarget(self._RTTexture, 0, 0, 1024, 1024)
            render.PopRenderTarget()
            self.Optic.LensHideMaterial:SetTexture("$basetexture", self._RTTexture)
            self.m_bRemovedRT = true
        end

        return
    end

    self.m_bRemovedRT = false
    self:UpdateLens()

    render.SetStencilWriteMask(0xFF)
    render.SetStencilTestMask(0xFF)
    render.SetStencilReferenceValue(0)
    render.SetStencilPassOperation(STENCIL_KEEP)
    render.SetStencilZFailOperation(STENCIL_KEEP)
    render.ClearStencil()
    render.SetStencilEnable(true)
    render.SetStencilReferenceValue(MWC_STENCIL_REFVALUE + 2)
    render.SetStencilCompareFunction(STENCIL_NEVER)
    render.SetStencilFailOperation(STENCIL_REPLACE)

    --dirty and quick way to make it work with velements and bonemerged
    self.m_Model:SetupBones()
    self.m_Model:InvalidateBoneCache()
    local matrix = self.m_Model:GetBoneMatrix(0)

    self.hideModel:SetPos(matrix:GetTranslation())
    self.hideModel:SetAngles(matrix:GetAngles())

    self.hideModel:DrawModel()

    render.SetStencilCompareFunction(STENCIL_NOTEQUAL)
    render.SetStencilFailOperation(STENCIL_KEEP)

    self.m_Model:DrawModel()

    render.SetStencilCompareFunction(STENCIL_EQUAL)
    render.SetStencilFailOperation(STENCIL_KEEP)

    --fork: Optic.ThermalStyle "classic" (the default) is the white-hot CoD thermal, "iw7" Infinite Warfare's
    --(mwc_thermal); MW Base's own thermal is gone
    if (self.Optic.Thermal) then
        mwc_thermal.DrawLens(self.Optic.ThermalStyle)
    end

    --fork: an optic's own picture in the lens window (the Widowmaker scope's night vision)
    if (self.DrawLensView != nil) then
        self:DrawLensView(weapon)
    end

    render.SetStencilEnable(false)
    render.ClearStencil()

    self:DoReticleStencil(self.hideModel, self.Reticle, weapon)
end

--fork: the lens window is clear glass, as in the games (MW2019's refraction tint and parallax shadow are gone); the
--lens plug only needs a transparent texture to mark the window for the reticle stencil
function ATTACHMENT:UpdateLens()
    if (mwc_scopes.GetReticleAttachment(self) == nil) then
        return
    end

    render.PushRenderTarget(self._RTTexture, 0, 0, 1024, 1024)
    render.Clear(0, 0, 0, 0)
    render.PopRenderTarget()
    self.Optic.LensHideMaterial:SetTexture("$basetexture", self._RTTexture)
end

local glintMaterial = Material("sprites/glow04_noz")
local glintColor = Color(255, 255, 255, 255)
local glintOffset = Vector()
local glintToEye = Vector()

function ATTACHMENT:WorldModelRender(weapon)
    if cvScopeGlint and not cvScopeGlint:GetBool() then
        return
    end

    if weapon:IsCarriedByLocalPlayer() then
        return
    end

    local tpModel = self.m_TpModel
    if not IsValid(tpModel) then
        return
    end

    local pos, ang = tpModel:GetBonePosition(0)
    if not pos or not ang then
        return
    end

    local fwd = ang:Forward()
    local up = ang:Up()
    glintOffset:SetUnpacked(
        pos.x + fwd.x * 10 + up.x * 2,
        pos.y + fwd.y * 10 + up.y * 2,
        pos.z + fwd.z * 10 + up.z * 2
    )

    local eyePos = EyePos()
    local dx = eyePos.x - glintOffset.x
    local dy = eyePos.y - glintOffset.y
    local dz = eyePos.z - glintOffset.z
    local dist = math.sqrt(dx * dx + dy * dy + dz * dz)

    if dist < 384 then
        return
    end

    local invDist = 1 / dist
    glintToEye:SetUnpacked(dx * invDist, dy * invDist, dz * invDist)

    local facing = fwd:Dot(glintToEye)
    if facing <= 0.55 then
        return
    end

    local angleFactor = (facing - 0.55) / 0.45
    angleFactor = angleFactor * angleFactor

    local worldL = render.GetLightColor(glintOffset)
    local faceL = render.ComputeLighting(glintOffset, fwd)
    local dynL = render.ComputeDynamicLighting(glintOffset, fwd)
    local lr = faceL.x + dynL.x + worldL.x * 0.35
    local lg = faceL.y + dynL.y + worldL.y * 0.35
    local lb = faceL.z + dynL.z + worldL.z * 0.35

    local lum = lr * 0.2126 + lg * 0.7152 + lb * 0.0722
    local normLight = math.Clamp((lum - 0.12) / 0.88, 0, 1.25)
    local lightIntensity = normLight * normLight * normLight
    if lightIntensity <= 0.005 then
        return
    end

    local distFade = math.Clamp((dist - 384) / 768, 0, 1)
    local intensity = math.Clamp(lightIntensity * angleFactor * distFade, 0, 1)
    if intensity <= 0.005 then
        return
    end

    local maxC = math.max(lr, lg, lb, 0.001)
    local tr = 0.65 + 0.35 * (lr / maxC)
    local tg = 0.65 + 0.35 * (lg / maxC)
    local tb = 0.65 + 0.35 * (lb / maxC)
    glintColor.r = math.Clamp(math.floor(tr * 255), 0, 255)
    glintColor.g = math.Clamp(math.floor(tg * 255), 0, 255)
    glintColor.b = math.Clamp(math.floor(tb * 255), 0, 255)
    glintColor.a = math.Clamp(math.floor(intensity * 255), 0, 255)

    local fovMult = weapon.Zoom and weapon.Zoom.FovMultiplier or 0.5
    local zoomWeight = math.max(0.5 - fovMult, 0.08)
    local sizeFactor = (dist * 0.01) * (0.4 + 0.6 * intensity)
    local scale = 6 * zoomWeight * sizeFactor
    local randomSize = math.Rand(0, 1.5) * sizeFactor

    render.SetMaterial(glintMaterial)
    render.DrawSprite(glintOffset, scale + (randomSize * 2), (scale * 0.5) + randomSize, glintColor)
end
