AddCSLuaFile()

require("mwc_math")
require("mwc_utils")

function SWEP:RenderOverride(flags)
    if (IsValid(self.SpawnEffect)) then
        self.SpawnEffect.ParentEntity = nil
        --https://github.com/Facepunch/garrysmod-issues/issues/5345
    end

    if (GetConVar("mgbase_debug_wmrender"):GetInt() <= 0) then
        return
    end

    local bone = mwc_utils.LookupBoneCached(self, self.WorldModelOffsets.Bone)

    if (bone != nil && bone > 0) then
        if (IsValid(self:GetOwner())) then
            self:ManipulateBoneAngles(bone, self.WorldModelOffsets.Angles)
            self:ManipulateBonePosition(bone, self.WorldModelOffsets.Pos)
        else
            self:ManipulateBoneAngles(bone, mwc_math.ZeroAngle)
            self:ManipulateBonePosition(bone, mwc_math.ZeroVector)
        end
    end

    --self:InvalidateBoneCache()
    self:SetupBones()

    self:DrawModel(flags)

    for _, att in pairs(self:GetAllAttachmentsInUse()) do
        if (IsValid(att.m_TpModel) && #att.m_TpModel:GetChildren() <= 0 && !att.DisableWorldModelRender) then
            att.m_TpModel:DrawModel(flags)

            if ((!att.RenderOverride && att.Render != nil) || att.WorldModelRender != nil) then
                if (att.WorldModelRender != nil) then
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