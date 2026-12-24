AddCSLuaFile()

require("mwc_math")
require("mwc_utils")

local cvDebugWMRender
local WM_ATT_LOD_SQR = 1200 * 1200

local function hasChildAttachmentModel(ent)
    for _, child in ipairs(ent:GetChildren()) do
        if (IsValid(child) and child:GetClass() ~= "manipulate_bone") then
            return true
        end
    end
    return false
end

function SWEP:RenderOverride(flags)
    if (IsValid(self.SpawnEffect)) then
        self.SpawnEffect.ParentEntity = nil
        --https://github.com/Facepunch/garrysmod-issues/issues/5345
    end

    cvDebugWMRender = cvDebugWMRender or GetConVar("mwc_debug_wmrender")
    if (cvDebugWMRender and cvDebugWMRender:GetInt() <= 0) then
        return
    end

    local bone = mwc_utils.LookupBoneCached(self, self.WorldModelOffsets.Bone)

    if (bone ~= nil and bone > 0) then
        local hasOwner = IsValid(self:GetOwner())
        local rev = self.m_StatRevision or 0
        if (self.m_WMOffAppliedOwner ~= hasOwner or self.m_WMOffAppliedBone ~= bone or self.m_WMOffAppliedRev ~= rev) then
            if (hasOwner) then
                self:ManipulateBoneAngles(bone, self.WorldModelOffsets.Angles)
                self:ManipulateBonePosition(bone, self.WorldModelOffsets.Pos)
            else
                self:ManipulateBoneAngles(bone, mwc_math.ZeroAngle)
                self:ManipulateBonePosition(bone, mwc_math.ZeroVector)
            end
            self.m_WMOffAppliedOwner = hasOwner
            self.m_WMOffAppliedBone = bone
            self.m_WMOffAppliedRev = rev
            self:SetupBones()
        end
    end

    self:DrawModel(flags)

    local drawAttModels = EyePos():DistToSqr(self:GetPos()) <= WM_ATT_LOD_SQR
    local parentBonesReady = false
    for _, att in pairs(self:GetAllAttachmentsInUse()) do
        local tp = att.m_TpModel
        if (drawAttModels and IsValid(tp) and not hasChildAttachmentModel(tp) and not att.DisableWorldModelRender) then
            if (not parentBonesReady) then
                self:SetupBones()
                parentBonesReady = true
            end

            ---@diagnostic disable-next-line: param-type-mismatch
            if (tp:IsEFlagSet(EFL_USE_PARTITION_WHEN_NOT_SOLID)) then
                ---@diagnostic disable-next-line: param-type-mismatch
                tp:RemoveEFlags(EFL_USE_PARTITION_WHEN_NOT_SOLID)
            end

            if (att.VElement ~= nil) then
                local bName = att.VElement.WorldBone or att.VElement.Bone
                local bId = bName and mwc_utils.LookupBoneCached(self, bName)
                local bMat = (bId and bId >= 0) and self:GetBoneMatrix(bId)
                if (bMat ~= nil) then
                    local wPos, wAng = LocalToWorld(tp:GetLocalPos(), tp:GetLocalAngles(), bMat:GetTranslation(), bMat:GetAngles())
                    tp:SetRenderOrigin(wPos)
                    tp:SetRenderAngles(wAng)
                else
                    tp:SetRenderOrigin(self:GetPos())
                end
            else
                tp:SetRenderOrigin(self:GetPos())
            end

            if (att.PreWorldModelRender ~= nil) then
                att:PreWorldModelRender(self, tp)
            else
                tp:SetupBones()
            end

            tp:DrawModel(flags)

            if ((not att.RenderOverride and att.Render ~= nil) or att.WorldModelRender ~= nil) then
                if (att.WorldModelRender ~= nil) then
                    att:WorldModelRender(self)
                else
                    att:Render(self, att.m_TpModel)
                end
            end
        elseif att.WorldRender ~= nil and not IsValid(att.m_TpModel) then
            --fork: an attachment without a model that still draws in third person (a gun's own laser: att.WorldRender)
            att:WorldRender(self, flags)
        end
    end
end

function SWEP:DrawWorldModel(flags)
    self:DrawModel(flags)
end

function SWEP:DrawWorldModelTranslucent(flags)
    self:DrawWorldModel(flags)
end