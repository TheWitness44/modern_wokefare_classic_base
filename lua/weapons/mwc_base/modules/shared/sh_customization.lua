AddCSLuaFile()
require("mwc_utils")
require("mwc_ghosts_attachments")
require("mwc_weapon_stats")

local cachedWeaponTemplates = {}

function MWC_ClearWeaponTemplateCache(cls)
    if cls ~= nil then
        cachedWeaponTemplates[cls] = nil
    else
        table.Empty(cachedWeaponTemplates)
    end
end

local function getWeaponTemplate(cls)
    local tpl = cachedWeaponTemplates[cls]
    if tpl == nil then
        tpl = weapons.Get(cls)
        cachedWeaponTemplates[cls] = tpl
    end
    return tpl
end

function SWEP:StopCustomizing()
    if (self:HasFlag("Customizing")) then
        self:Customize(false)
    end
end

function SWEP:GetCustomizationCount()
    if (!self.Customization) then
        return 0
    end

    return #self.Customization
end

function SWEP:GetAttachmentCount(slot)
    if (!self.Customization) then
        return 0
    end

   return #self.Customization[slot]
end

function SWEP:CanCustomize()
    return true
end

function SWEP:CanPlayInspectAfterCustomization() --people lagging could still be playing draws
    return !self:HasFlag("Drawing")
end

function SWEP:Attach(slot, attIndex)
    if (self.Customization[slot] == nil) then
        return
    end

    local attachmentClass = self.Customization[slot][attIndex]

    self:CreateAttachmentForUse(attachmentClass)

    --BUILD:
    local inspectAnim = self.Animations["Inspect"].Sequences[1]

    self:BuildCustomizedGun()

    --reset inspect animation (the vm can still be missing here; the deferred build covers that)
    if (CLIENT && IsValid(self:GetViewModel())) then
        local inspectDelta = self.FreezeInspectDelta || 0.15

        if (self:Clip1() <= 0 && self.EmptyFreezeInspectDelta) then
            inspectDelta = self.EmptyFreezeInspectDelta
        end

        if (self.Animations["Inspect"].Sequences[1] != inspectAnim || self:HasFlag("Drawing")) then
            self:GetViewModel():UpdateAnimation()
        end

        self:GetViewModel():SetCycle(inspectDelta)
    end
end

function SWEP:IsBodygroupAllowed(bgName)
    for slot, att in pairs(self:GetAllAttachmentsInUse()) do
        if (att.BlockedBodygroups != nil && table.HasValue(att.BlockedBodygroups, bgName)) then
            return false
        end
    end

    return true
end

local function doAttBodygroups(wep, model)
    for i = 0, model:GetNumBodyGroups(), 1 do
        model:SetBodygroup(i, 0)
    end

    for slot, att in pairs(wep:GetAllAttachmentsInUse()) do
        if (att.AttachmentBodygroups != nil) then
            for bodyGroupName, value in pairs(att.AttachmentBodygroups) do
                if (!wep:IsBodygroupAllowed(bodyGroupName)) then
                    continue
                end
                local id = model:FindBodygroupByName(bodyGroupName)
                if (id != -1) then
                    model:SetBodygroup(id, value)
                end
            end
        end
    end
end

local function doMaterialOverride(att, model, funcName)
    for i, mat in pairs(model:GetMaterials()) do
        local originalPath, originalName = string.GetPathFromFilename(mat), string.GetFileFromFilename(mat)
        local path, name = att[funcName](att, originalPath, originalName)
        if (path != originalPath || name != originalName) then
            local material = Material(path..name)
            if (!material:IsError()) then
                model:SetSubMaterial(i - 1, path..name)
                model.CustomizationAnimationDelta = 1
                model.CustomizationAnimationColor = att.UIColor || Color(255, 255, 255, 255)
            end
        end
    end
end

--fork: a broken attachment is reported once and skipped rather than aborting the build
local function warnOnce(attachment, key, message)
    if (attachment[key]) then
        return
    end

    attachment[key] = true
    ErrorNoHalt("[mwc_base] " .. tostring(attachment.ClassName) .. ": " .. message .. "\n")
end

function SWEP:CreateAttachmentModel(attachment)
    if (SERVER) then
        return
    end

    local isLocalOwner = (self:GetOwner() == LocalPlayer())
    local vm = isLocalOwner and self:GetViewModel() or NULL

    if (isLocalOwner and IsValid(vm)) then
        doMaterialOverride(attachment, vm, "OverrideWeaponMaterial")
    end

    doMaterialOverride(attachment, self, "OverrideWeaponMaterial")

    for slot, att in pairs(self:GetAllAttachmentsInUse()) do
        if (att == attachment) then
            continue
        end

        if (isLocalOwner and IsValid(att.m_Model)) then
            doMaterialOverride(attachment, att.m_Model, "OverrideAttachmentsMaterial")
        end

        if (IsValid(att.m_TpModel)) then
            doMaterialOverride(attachment, att.m_TpModel, "OverrideAttachmentsMaterial")
        end
    end

    if (attachment.Model == nil || attachment.GhostsHiddenModel) then
        return
    end

    if (isLocalOwner and not IsValid(attachment.m_Model) and IsValid(vm)) then
        attachment.m_Model = ClientsideModel(attachment.Model, RENDERGROUP_VIEWMODEL)

        if (not IsValid(attachment.m_Model)) then
            attachment.m_Model = nil
            warnOnce(attachment, "m_bWarnedBadModel", "can't load model " .. tostring(attachment.Model))
        else
            local m = attachment.m_Model
            m:SetRenderMode(RENDERMODE_ENVIROMENTAL)
            m:SetNoDraw(true)
            m:SetMoveType(MOVETYPE_NONE)
            m:SetSolid(SOLID_NONE)
            m:SetNotSolid(true)
            m:SetOwner(vm)
            m.bAttachmentRenderOverride = attachment.RenderOverride
            ---@diagnostic disable-next-line: param-type-mismatch
            m:AddEffects(EF_PARENT_ANIMATES)
            ---@diagnostic disable-next-line: param-type-mismatch
            m:RemoveEFlags(EFL_USE_PARTITION_WHEN_NOT_SOLID)
            mwc_utils.DealWithFullUpdate(m)

            m.CustomizationAnimationDelta = 0
            m.CustomizationAnimationColor = Color(255, 255, 255, 255)

            --this is for the highlight effect on the attachments
            if (attachment.Index > 1) then
                m.CustomizationAnimationDelta = 1
                m.CustomizationAnimationColor = attachment.UIColor or m.CustomizationAnimationColor
            end
        end
    end

    --fork: parenting is applied on every build, not just when the model is made: m_Model is reused across rebuilds, and
    --a FollowBone made while the vm wasn't ready would otherwise stay on the wrong bone
    local vmAttModel = isLocalOwner and attachment.m_Model or nil
    if (IsValid(vmAttModel) and IsValid(vm)) then
        vm.m_ChildrenDirty = true
        if (attachment.VElement == nil) then
            ---@diagnostic disable-next-line: param-type-mismatch
            vmAttModel:AddEffects(EF_BONEMERGE)
            ---@diagnostic disable-next-line: param-type-mismatch
            vmAttModel:AddEffects(EF_BONEMERGE_FASTCULL)
            vmAttModel:SetParent(vm)
        else
            local boneId = mwc_utils.LookupBoneCached(vm, attachment.VElement.Bone)

            if (boneId ~= nil and boneId >= 0) then
                vmAttModel:FollowBone(vm, boneId)
            else
                warnOnce(attachment, "m_bWarnedBadMountBone", "no bone " .. tostring(attachment.VElement.Bone)
                    .. " on " .. tostring(vm:GetModel()))
            end
        end
    end

    if (attachment.VElement ~= nil and IsValid(vm) and IsValid(vmAttModel)) then
        self:MoveVElement(vm, attachment)
    end

    if (not IsValid(attachment.m_TpModel)) then
        attachment.m_TpModel = ClientsideModel(attachment.Model, self.RenderGroup)

        if (not IsValid(attachment.m_TpModel)) then
            attachment.m_TpModel = nil
            warnOnce(attachment, "m_bWarnedBadModel", "can't load model " .. tostring(attachment.Model))
        else
            local tp = attachment.m_TpModel
            tp:SetRenderMode(self.RenderMode)
            tp:SetMoveType(MOVETYPE_NONE)
            tp:SetSolid(SOLID_NONE)
            tp:SetNotSolid(true)
            tp:SetOwner(self)
            tp:SetNoDraw(true) --perf
            tp:DrawShadow(false)
            tp:DestroyShadow()
            tp.ShowOnWorldModel = attachment.ShowOnWorldModel
            ---@diagnostic disable-next-line: param-type-mismatch
            tp:AddEffects(EF_PARENT_ANIMATES)
            ---@diagnostic disable-next-line: param-type-mismatch
            tp:RemoveEFlags(EFL_USE_PARTITION_WHEN_NOT_SOLID)
            mwc_utils.DealWithFullUpdate(tp)

            attachment:PostInitModels(self)
        end
    end

    --the world model's parenting too, every build
    local tpModel = attachment.m_TpModel
    if (IsValid(tpModel)) then
        if (attachment.VElement == nil) then
            ---@diagnostic disable-next-line: param-type-mismatch
            tpModel:AddEffects(EF_BONEMERGE)
            ---@diagnostic disable-next-line: param-type-mismatch
            tpModel:AddEffects(EF_BONEMERGE_FASTCULL)
            tpModel:SetParent(self)
        else
            local tpBoneId = mwc_utils.LookupBoneCached(self, attachment.VElement.WorldBone or attachment.VElement.Bone)

            if (tpBoneId ~= nil and tpBoneId >= 0) then
                tpModel:FollowBone(self, tpBoneId)
            end
        end
    end

    if (attachment.VElement ~= nil and IsValid(tpModel)) then
        self:MoveVElement(self, attachment)
    end

    if (IsValid(vmAttModel)) then
        doAttBodygroups(self, vmAttModel)
        doMaterialOverride(attachment, vmAttModel, "OverrideMaterial")
    end

    if (IsValid(tpModel)) then
        doAttBodygroups(self, tpModel)
        doMaterialOverride(attachment, tpModel, "OverrideMaterial")
    end
end

function SWEP:ShouldInvalidateBoneCache()
    for _, att in pairs(self:GetAllAttachmentsInUse()) do
        if (!IsValid(att.m_Model) || !att.m_Model:IsEffectActive(EF_FOLLOWBONE)) then
            continue
        end

        if (att.m_Model:GetAttachments() != nil) then
            return true
        end
    end

    return false
end

function SWEP:GetAttachmentInUseForSlot(slot)
    return self.m_CustomizationInUse[slot]
end

function SWEP:GetAttachmentInUseByCategory(cat)
    for _, att in pairs(self:GetAllAttachmentsInUse()) do
        if (att.Category == cat) then
            return att
        end
    end

    return nil
end

function SWEP:GetAllAttachmentsInUse()
    return self.m_CustomizationInUse
end

function SWEP:BuildCustomizedGun()
    local isLocalClient = CLIENT and (self:GetOwner() == LocalPlayer())

    --fork: the client can't build local viewmodel attachment models or bodygroups before the networked
    --mg_viewmodel arrives, so the build waits for it (TryFinishPendingBuild). Remote players' weapons
    --never draw their viewmodel on our screen, so they can build their worldmodel immediately.
    if (isLocalClient and not IsValid(self:GetViewModel())) then
        self.m_bPendingBuild = true
        return
    end

    self.m_bPendingBuild = nil
    if CLIENT then
        self.m_bNeedsLocalModels = not isLocalClient or nil
    end

    --this resets gun to defaults, but keeps the internal variables (cached template avoids weapons.Get deep-copy)
    local cls = self:GetClass()
    self:DeepObjectCopy(getWeaponTemplate(cls), self)

    local vm = (SERVER or isLocalClient) and self:GetViewModel() or NULL
    local oldSkin = IsValid(vm) && vm:GetSkin() || 0
    self:ResetBodygroups()

    self:SetBurstRounds(0)
    self:SetSprayRounds(0)

    self.reticle = nil
    self.flashlight = nil
    self.laser = nil
    self.bipod = nil
    self.underbarrel = nil

    if (self.Customization == nil) then
        self.m_StatRevision = (self.m_StatRevision or 0) + 1
        self.m_ImpactAtts = false
        self.m_ImpactAttsRev = self.m_StatRevision
        self.m_RenderOverrideAtts = false
        self.m_RenderNormalAtts = false
        self.m_RenderAttsRev = self.m_StatRevision
        return
    end
    
    clearBaseClass(self.Customization)

    --conversions can add attachments, base doesnt know what is new or not so we restore customization to original
    local stored = weapons.GetStored(cls)
    self.Customization = table.Copy(stored.Customization)
    if (SERVER or isLocalClient) then
        self.Animations = table.Copy(stored.Animations)
        clearBaseClass(self.Animations)
    end

    local vmspeed = 1

    if (IsValid(vm)) then
        vmspeed = vm:GetPlaybackRate()
        vm:SetPlaybackRate(0)
        vm:SetModel(self.VModel)
    end

    self:SetModel(self.WorldModel)

    if (CLIENT) then
        if (isLocalClient and IsValid(vm)) then
            vm:SetSubMaterial()
            vm.m_LeftHandGripPoseParameter = nil
            vm.m_RightHandGripPoseParameter = nil
            vm.m_MiscGripPoseParameter = nil
        end
        
        for slot, att in pairs(self:GetAllAttachmentsInUse()) do
            if (att.Model != nil) then
                if (IsValid(att.m_TpModel)) then
                    att.m_TpModel:SetSubMaterial()
                end

                if (isLocalClient and IsValid(att.m_Model)) then
                    att.m_Model:SetSubMaterial()
                end
            end
        end
        self:SetSubMaterial()
    end 

    --check if atts are allowed
    for slot, att in pairs(self:GetAllAttachmentsInUse()) do
        if (att == nil || !self:IsAttachmentAllowed(att)) then
            self:CreateAttachmentForUse(self.Customization[slot][1])
        end
    end

    --this is needed for level transitions
    for slot, att in pairs(self:GetAllAttachmentsInUse()) do
        table.Inherit(att, self:GetStoredAttachment(att.ClassName))
    end
    
    self:PreAttachments()

    local stats = {}
    self:DeepObjectCopy(self:GetTable(), stats)

    stats.SetViewModel = function(self, vm)
        mwc_utils.ErrorPrint("SetViewModel: Don't call this in Stats!")
    end

    local c = 0

    for slot, attachment in pairs(self:GetAllAttachmentsInUse()) do
        if (attachment.Flashlight != nil) then
            self.flashlight = attachment
        end

        if (attachment.Laser != nil) then
            self.laser = attachment
        end

        if (attachment.Reticle != nil) then
            self.reticle = attachment
        end
        
        if (attachment.Bipod) then
            self.bipod = attachment
        end

        local base = attachment.Base

        while (base != nil && self.underbarrel == nil) do
            if (base == "att_underbarrel") then
                self.underbarrel = attachment
            end

            base = MWC_ATTS[base].Base
        end
        
        attachment:Stats(stats)

        attachment.Breadcrumbs = nil -- previews are rebuilt from the completed loadout on hover
    end

    --check if customization changed
    local bChanged = false
    for slot, att in pairs(self:GetAllAttachmentsInUse()) do
        if (stats.Customization[slot] == nil) then
            mwc_utils.DevPrint("BuildCustomizedGun: Slot "..slot.." got removed!")
            self:RemoveAttachment(att)
            --fork: RemoveAttachment leaves the slot filled, and every rebuild would find it again (a gun that lost a slot
            --while held, e.g. on an autorefresh, rebuilt until the stack overflowed)
            self.m_CustomizationInUse[slot] = nil
            bChanged = true
            continue
        end

        if (att.ClassName != stats.Customization[slot][att.Index]) then
            local classToChangeTo = stats.Customization[slot][att.Index] != nil && stats.Customization[slot][att.Index] || stats.Customization[slot][1]

            mwc_utils.DevPrint("BuildCustomizedGun: "..att.ClassName.." changed to "..classToChangeTo)
            local newAtt = self:CreateAttachmentForUse(classToChangeTo, stats.Customization)

            if (CLIENT) then
                if (newAtt.Base == att.ClassName || att.Base == newAtt.ClassName) then
                    if (mwc_utils.IsAssetFavorite(self:GetClass(), att.ClassName)) then
                        mwc_utils.FavoriteAsset(self:GetClass(), newAtt.ClassName)
                    else
                        mwc_utils.UnfavoriteAsset(self:GetClass(), newAtt.ClassName)
                    end
                end
            end
            
            bChanged = true
        end
    end
    
    if (bChanged) then
        mwc_utils.DevPrint("BuildCustomizedGun: Customization changed! Redoing...")
        self:BuildCustomizedGun()
        return
    end

    mwc_ghosts_attachments.ApplyFinalStats(stats)
    clearBaseClass(stats)
    self:DeepObjectCopy(stats, self)

    local oldVm = self.SetViewModel
    self.SetViewModel = function(self, vm) 
        self.VModel = vm
    end

    for slot, att in pairs(self:GetAllAttachmentsInUse()) do
        local oldModel = self.VModel
        att:PostProcess(self)

        if (self.VModel != oldModel && IsValid(self:GetViewModel())) then
            self:GetViewModel().CustomizationAnimationColor = att.UIColor || Color(255, 255, 255, 255)
            self:GetViewModel().CustomizationAnimationDelta = 1
        end
    end

    self.SetViewModel = oldVm

    if (IsValid(self:GetViewModel())) then
        self:GetViewModel():SetModel(self.VModel)
    end

    self:SetModel(self.WorldModel)
    
    for slot, att in pairs(self:GetAllAttachmentsInUse()) do
        self:PostAttachment(att) --letting all atts do their thing and then run ours
    end

    --check magazine:
    if (IsValid(self:GetOwner())) then
        if (self:GetUnderbarrel() == nil) then
            self:SetClip2(0) --reset
        end

        local maxClip = self:GetMaxClip1WithChamber()
        if (!self:HasFlag("PlayFirstDraw")) then
            if (self:Clip1() > maxClip) then
                local diff = self:Clip1() - maxClip
                self:SetClip1(self:Clip1() - diff)
                if self:GetOwner():IsPlayer() then
                    self:GetOwner():SetAmmo(self:GetOwner():GetAmmoCount(self:GetPrimaryAmmoType()) + diff, self:GetPrimaryAmmoType())
                end
            end
        else
            self:SetClip1(maxClip)
            self:SetClip2(self.Secondary.ClipSize)
        end
    end

    mwc_ghosts_attachments.ConfigureVariableZoom(self)

    --check if we can keep aim mode
    --if ((self:GetSight() == nil || self:GetSight().ReticleHybrid == nil) && (self:GetLaser() == nil || self:GetAimMode() == 0)) then
    self:SetGhostsZoomLevel(0)
    self:SetAimMode(0)
    self:SetAimModeDelta(0)
    --end

    --create models:
    for slot, att in pairs(self:GetAllAttachmentsInUse()) do
        self:CreateAttachmentModel(att)
    end

    --bodygroups:
    for slot, att in pairs(self:GetAllAttachmentsInUse()) do
        if (att.Bodygroups != nil) then
            for bg, v in pairs(att.Bodygroups) do
                if (!self:IsBodygroupAllowed(bg)) then
                    continue
                end
                self:DoBodygroup(bg, v)
            end
        end
    end

    if (self.IsAkimbo ~= nil and self:IsAkimbo()) then
        local vm = self:GetViewModel()
        if (IsValid(vm)) then
            local sightBg = vm:FindBodygroupByName("sight")
            if (sightBg >= 0) then
                self:DoBodygroup("akimbo_sight", vm:GetBodygroup(sightBg) + 1)
            end
        end
    end

    self:SetBonemergeParents()
    self:GenerateAimOffset()

    if (CLIENT) then
        local curSkin = isLocalClient and IsValid(vm) and vm:GetSkin() or 0
        local skinCount = isLocalClient and IsValid(vm) and vm:SkinCount() or 0

        for slot, att in pairs(self:GetAllAttachmentsInUse()) do
            if (isLocalClient and IsValid(vm)) then
                att:Appearance(vm, "Weapon")
                if (curSkin ~= oldSkin and curSkin > 0 and curSkin <= skinCount) then
                    vm.CustomizationAnimationColor = att.UIColor or Color(255, 255, 255, 255)
                    vm.CustomizationAnimationDelta = 1
                end
            end

            att:Appearance(self, "Weapon")

            for _, att2 in pairs(self:GetAllAttachmentsInUse()) do
                if (att2.Model ~= nil) then
                    if (isLocalClient and IsValid(att2.m_Model)) then
                        att:Appearance(att2.m_Model, att2.Category)

                        if (att2.m_Model:GetSkin() ~= oldSkin and att2.m_Model:GetSkin() > 0 and att2.m_Model:GetSkin() <= att2.m_Model:SkinCount()) then
                            att2.m_Model.CustomizationAnimationColor = att.UIColor or Color(255, 255, 255, 255)
                            att2.m_Model.CustomizationAnimationDelta = 1
                        end
                    end

                    if (IsValid(att2.m_TpModel)) then
                        att:Appearance(att2.m_TpModel, att2.Category)
                    end
                end
            end
        end
    end

    --meme marine
    self:SetHoldType("camera")
    timer.Simple(0, function()
        if !IsValid(self) then return end
        self:SetShouldHoldType(true)
    end)
    
    --fork: a gun's clips for its fitted Ghosts attachments (GhostsAnimationSets)
    if (SERVER or isLocalClient) then
        mwc_ghosts_attachments.ConfigureAnimations(self)
    end
    mwc_ghosts_attachments.ConfigureFireControl(self)

    --apply firemode first while resetting defaults:
    if !self.Firemodes[self:GetFiremode()] then
        self:ApplyFiremode(1)
    else
        self:ApplyFiremodeStats()
    end
    

    --shadowdark was here
    --this hook passes the swep object after stats are built, allowing for custom 3rd party stat scaling
    self.m_StatRevision = (self.m_StatRevision or 0) + 1
    local impactAtts = nil
    local roAtts, rnAtts = nil, nil
    local attsInUse = self:GetAllAttachmentsInUse()
    for _, att in pairs(attsInUse) do
        if att.OnImpact ~= nil then
            impactAtts = impactAtts or {}
            impactAtts[#impactAtts + 1] = att
        end
    end
    for slot = #attsInUse, 1, -1 do
        local att = attsInUse[slot]
        if att and (att.Model ~= nil or att.RenderWithoutModel) then
            if att.RenderOverride then
                roAtts = roAtts or {}
                roAtts[#roAtts + 1] = att
            else
                rnAtts = rnAtts or {}
                rnAtts[#rnAtts + 1] = att
            end
        end
    end
    self.m_ImpactAtts = impactAtts or false
    self.m_ImpactAttsRev = self.m_StatRevision
    self.m_RenderOverrideAtts = roAtts or false
    self.m_RenderNormalAtts = rnAtts or false
    self.m_RenderAttsRev = self.m_StatRevision
    if CLIENT and IsValid(self:GetViewModel()) then
        self:GetViewModel().m_ChildrenDirty = true
    end
    hook.Call("OnBuildCustomizedGun", nil, self)

    if (IsValid(self:GetViewModel())) then
        self:GetViewModel():SetPlaybackRate(vmspeed)
    end
end

--fork: finishes a client build BuildCustomizedGun put off until the networked mg_viewmodel existed (called from the
--vm's clientside Initialize and the Think fallback)
function SWEP:TryFinishPendingBuild()
    if (!CLIENT || !self.m_bPendingBuild) then
        return
    end

    if (!self.m_bInitialized || self.m_CustomizationInUse == nil) then
        return
    end

    if (!IsValid(self:GetViewModel())) then
        return
    end

    self:BuildCustomizedGun()

    --the build sets the vm's model, which can reset the playing sequence: resume it, so a build landing mid-draw
    --doesn't snap the animation
    local vm = self:GetViewModel()

    if (self.m_bPendingBuild == nil && vm.m_LastSequenceIndex != nil && vm.m_LastSequenceIndex != "INIT") then
        vm:UpdateAnimation()
    end
end

--fork: the stat changes an attachment makes, from mwc_weapon_stats
function SWEP:MakeBreadcrumbsForAttachment(attachment)
    attachment.Breadcrumbs = mwc_weapon_stats.AttachmentChanges(self, attachment)
end

function SWEP:SetBonemergeParents()
    if (SERVER) then
        return
    end
    
    for slot, attachment in pairs(self:GetAllAttachmentsInUse()) do
        if (attachment.Model == nil || !IsValid(attachment.m_Model)) then
            continue
        end

        if (attachment.VElement == nil) then
            for slot, attParent in pairs(self:GetAllAttachmentsInUse()) do
                if (attParent.Model == nil || !IsValid(attParent.m_Model)) then
                    continue
                end

                if (attParent == attachment) then
                    continue
                end

                if (attachment.BonemergeToCategory != nil && table.HasValue(attachment.BonemergeToCategory, attParent.Category)) then
                    attachment.m_Model:SetParent(attParent.m_Model)
                    attParent.m_Model.m_ChildrenDirty = true
                    if IsValid(self:GetViewModel()) then self:GetViewModel().m_ChildrenDirty = true end
                    attachment.m_TpModel:SetParent(attParent.m_TpModel)
                    
                    attachment.m_Model:SetupBones()
                    attParent.m_Model:SetupBones()

                    if (!mwc_utils.CheckMatchingBones(attachment.m_Model, attParent.m_Model)) then
                        attachment.m_Model:SetParent(self:GetViewModel())
                        attachment.m_TpModel:SetParent(self)
                    else
                        break
                    end
                end

                if (attachment.BonemergeToAttachment != nil && table.HasValue(attachment.BonemergeToAttachment, attParent.ClassName)) then
                    if (mwc_utils.CheckMatchingBones(attachment.m_Model, attParent.m_Model)) then
                        attachment.m_Model:SetParent(attParent.m_Model)
                        attachment.m_TpModel:SetParent(attParent.m_TpModel)
                        break
                    end
                end
            end
        end
    end
end

local function getModelAttachmentData(model, attachmentName)
    local id = model:LookupAttachment(attachmentName)

    if (id == nil || id <= 0) then
        return nil
    end

    return model:GetAttachment(id)
end

function SWEP:GenerateAimOffset()
    if (SERVER) then
        return
    end

    --a deferred build runs this again once the vm exists
    if (!IsValid(self:GetViewModel())) then
        return
    end

    for _, attachment in pairs(self:GetAllAttachmentsInUse()) do
        if (attachment.Model == nil || !IsValid(attachment.m_Model)) then
            continue
        end

        --fork: an attachment with its own class AimPos skips the auto-align (ported models often lack the align and
        --reticle attachments it needs)
        if (self:GetStoredAttachment(attachment.ClassName).AimPos != nil) then
            continue
        end

        if (attachment.Reticle != nil) then
            self:GetViewModel():SetPoseParameter("hybrid_offset", 0)
            self:GetViewModel():InvalidateBoneCache()
            self:GetViewModel():SetupBones()

            local alignAttachmentId = mwc_utils.LookupAttachmentCached(self:GetViewModel(), self.ViewModelOffsets.Aim.AlignAttachment || "align")

            if (alignAttachmentId != nil) then
                attachment.m_Model:InvalidateBoneCache()
                attachment.m_Model:SetupBones() --shaky otherwise

                if (IsValid(attachment.m_Model:GetParent())) then
                    attachment.m_Model:GetParent():InvalidateBoneCache()
                    attachment.m_Model:GetParent():SetupBones()
                end

                local data = self:GetViewModel():GetAttachment(alignAttachmentId)
                local reticleData = getModelAttachmentData(attachment.m_Model, attachment.Reticle.Attachment)

                if (data == nil || reticleData == nil) then
                    warnOnce(attachment, "m_bWarnedAimAlign", "no align or reticle attachment on "
                        .. tostring(attachment.Model) .. " to aim with")
                    continue
                end

                local localPos, localAng = WorldToLocal(data.Pos, data.Ang, reticleData.Pos, reticleData.Ang)
                attachment.AimPos = Vector(-localPos.y, localPos.x + 4, localPos.z) --converted from stupid cod forward
                attachment.AimAng = Angle(localAng.p, localAng.y, -localAng.r) --shouldnt need to change aim angles

                --fork: AimPosOffset nudges the auto-aligned position (a class AimPos would replace it)
                if (attachment.AimPosOffset != nil) then
                    attachment.AimPos = attachment.AimPos + attachment.AimPosOffset
                end

                if (attachment.ReticleHybrid != nil) then
                    local reticle2Data = getModelAttachmentData(attachment.m_Model, attachment.ReticleHybrid.Attachment)

                    if (reticle2Data != nil) then
                        localPos, localAng = WorldToLocal(reticle2Data.Pos, reticle2Data.Ang, reticleData.Pos, reticleData.Ang)
                        attachment.HybridAimPos = attachment.AimPos + Vector(localPos.y, -localPos.x, -localPos.z)
                        attachment.HybridAimAng = attachment.AimAng + Angle(localAng.p, localAng.y, -localAng.r)
                    end
                end
            end
        end
    end
end

function SWEP:MoveVElement(model, attachment)
    local attModel = model == self:GetViewModel() && attachment.m_Model || attachment.m_TpModel
    local ve = attachment.VElement
    local bone = mwc_utils.LookupBoneCached(model, ve.Bone)
    local oPos, oAng = self:GetTotalAttachmentOffset(attachment)
    --fork: a world model's own fit, where it differs from the viewmodel's
    local position = model == self && ve.WorldPosition || ve.Position

    local ang = Angle()
    ang:RotateAroundAxis(ang:Forward(), ve.Angles.r + oAng.r)
    ang:RotateAroundAxis(ang:Right(), ve.Angles.y + oAng.y)
    ang:RotateAroundAxis(ang:Up(), ve.Angles.p + oAng.p)

    local pos = Vector()
    mwc_math.VectorAddAndMul(pos, ang:Forward(), position.y + oPos.y)
    mwc_math.VectorAddAndMul(pos, ang:Right(), position.x + oPos.x)
    mwc_math.VectorAddAndMul(pos, ang:Up(), position.z + oPos.z)

    attModel:SetLocalPos(pos)
    attModel:SetLocalAngles(ang)
end

function SWEP:GetTotalAttachmentOffset(currentAttachment)
    local pos = Vector()
    local ang = Angle()

    local offsets = currentAttachment.VElement.Offsets

    if offsets != nil then
        for slot, attachment in pairs(self:GetAllAttachmentsInUse()) do
            if (offsets[attachment.ClassName] != nil) then
                pos:Add(offsets[attachment.ClassName][1])
                ang:Add(offsets[attachment.ClassName][2])
            end
        end
    end

    return pos, ang
end

function SWEP:DoBodygroup(name, value)
    local vm = self:GetViewModel()

    if (IsValid(vm)) then
        local ind = vm:FindBodygroupByName(name)

        if (ind != -1) then
            vm:SetBodygroup(ind, value)
        end
    end

    --the world model always: remote players' weapons have no local vm but still need their bodygroups
    local ind = self:FindBodygroupByName(name)

    if (ind != -1) then
        self:SetBodygroup(ind, value)
    end
end

function SWEP:ResetBodygroups()
    if (IsValid(self:GetViewModel())) then
        self:GetViewModel():SetSkin(0)

        for b = 0, self:GetViewModel():GetNumBodyGroups() do
            self:GetViewModel():SetBodygroup(b, 0)
        end
    end

    if (IsValid(self)) then
        self:SetSkin(0)

        for b = 0, self:GetNumBodyGroups() do
            self:SetBodygroup(b, 0)
        end
    end
end

function SWEP:GetAttachmentModels(slot)
    return self.m_CustomizationInUse[slot].m_Model, self.m_CustomizationInUse[slot].m_TpModel
end

function SWEP:GetSight()
    return self.reticle
end

function SWEP:GetLaser()
    return self.laser
end

function SWEP:GetFlashlightAttachment()
    return self.flashlight
end

function SWEP:GetBipod()
    return self.bipod
end

function SWEP:GetUnderbarrel()
    return self.underbarrel
end

hook.Add("PlayerSwitchFlashlight", "MWC_PlayerSwitchFlashlight", function(ply, enabled)
    local w = ply:GetActiveWeapon()
    if (ply:CanUseFlashlight() && !ply:FlashlightIsOn() && IsValid(w) && weapons.IsBasedOn(w:GetClass(), "mwc_base")) then
        local att = w:GetFlashlightAttachment()

        if (att != nil) then
            --fork: a light that does something else on the key (att:OnLightKey(weapon, ply): the Ghosts Vector's strobe
            --flash) has it instead of a switch
            if (att.OnLightKey != nil) then
                att:OnLightKey(w, ply)
                return false
            end

            ply:EmitSound("MW.Flashlight")

            --fork: a unit with its own selector (att.LightModes: lists of flags, a PEQ-15's VIS, IR, IR + illuminator,
            --illuminator) steps through them and back to off
            if (att.LightModes != nil) then
                local current = 0

                for i, mode in ipairs(att.LightModes) do
                    local matches = true

                    for _, flag in ipairs(att.LightFlags) do
                        if (table.HasValue(mode, flag) != w:HasFlag(flag)) then
                            matches = false
                            break
                        end
                    end

                    if (matches) then
                        current = i
                        break
                    end
                end

                local nextMode = att.LightModes[current + 1] || {}

                for _, flag in ipairs(att.LightFlags) do
                    if (table.HasValue(nextMode, flag)) then
                        w:AddFlag(flag)
                    else
                        w:RemoveFlag(flag)
                    end
                end
            elseif (att.Laser != nil) then
                --fork: laser and light combo units cycle off, flashlight, laser, both
                local state = (w:HasFlag("FlashlightOn") && 1 || 0) + (w:HasFlag("LaserOn") && 2 || 0)
                state = (state + 1) % 4

                if ((bit.band(state, 1) != 0) != w:HasFlag("FlashlightOn")) then
                    w:ToggleFlag("FlashlightOn")
                end

                if ((bit.band(state, 2) != 0) != w:HasFlag("LaserOn")) then
                    w:ToggleFlag("LaserOn")
                end
            else
                w:ToggleFlag("FlashlightOn")
            end

            return false
        end
    end
end)

function SWEP:HasAttachment(class)
    if (self.Customization == nil) then
        return false
    end

    if (self.m_CustomizationInUse == nil) then
        return false
    end
    
    for slot, att in pairs(self:GetAllAttachmentsInUse()) do
        if (att.ClassName == class) then
            return true
        end
    end

    return false
end

function SWEP:GetBlockerAttachment(attachment)
    for slot, attachmentInUseInSlot in pairs(self:GetAllAttachmentsInUse()) do
        --by class name (very specific)
        if (attachmentInUseInSlot.ExcludedAttachments != nil) then
            if (table.HasValue(attachmentInUseInSlot.ExcludedAttachments, attachment.ClassName)) then
                return attachmentInUseInSlot
            end
        end

        --by category name (broad for more attachments)
        if (attachmentInUseInSlot.ExcludedCategories != nil) then
            if (table.HasValue(attachmentInUseInSlot.ExcludedCategories, attachment.Category)) then
                return attachmentInUseInSlot
            end

            if (table.HasValue(attachmentInUseInSlot.ExcludedCategories, attachment.CategoryAliases || {})) then
                return attachmentInUseInSlot
            end
        end

        if (attachment.ExcludedByAttachments != nil && table.HasValue(attachment.ExcludedByAttachments, attachmentInUseInSlot.ClassName)) then
            return attachmentInUseInSlot
        end

        if (attachment.ExcludedByCategories != nil && table.HasValue(attachment.ExcludedByCategories, attachmentInUseInSlot.Category) && attachmentInUseInSlot.Index > 1) then
            return attachmentInUseInSlot
        end
    end

    return nil
end

function SWEP:IsAttachmentAllowed(attachment)
    if !mwc_ghosts_attachments.IsAllowed(self, attachment) then return false end
    if (attachment.Index == nil || attachment.Index > 1) then
        if (!attachment.CosmeticChange) then
            local attLimit = GetConVar("mwc_sv_customization_limit"):GetInt()
            local currentCount = 0

            for slot, attachmentInUseInSlot in pairs(self:GetAllAttachmentsInUse()) do
                if (attachment != attachmentInUseInSlot && attachmentInUseInSlot.Index > 1 && !attachmentInUseInSlot.CosmeticChange) then
                    currentCount = currentCount + 1
                end
            end

            if (attLimit > 0 && currentCount >= attLimit) then
                return false
            end
        end

        if (hook.Run("MWC_AllowAttachment", self, attachment) == false) then
            return false
        end

        if (self:GetBlockerAttachment(attachment) != nil) then
            return false
        end
    end

    return true
end

function SWEP:SetGripPoseParameter(value)
    if (CLIENT) then
        if (self.GripPoseParameters == nil) then
            mwc_utils.ErrorPrint("SetGripPoseParameter: No left hand grip pose parameters have been defined!")
            return
        end

        if (!table.HasValue(self.GripPoseParameters, value)) then
            mwc_utils.ErrorPrint("SetGripPoseParameter: Left hand grip pose parameter " ..value.. " was not defined in GripPoseParameters!")
            return
        end

        self:GetViewModel().m_LeftHandGripPoseParameter = value
    end
end

function SWEP:SetGripPoseParameter2(value)
    if (CLIENT) then
        if (self.GripPoseParameters2 == nil) then
            mwc_utils.ErrorPrint("SetGripPoseParameter2: No right hand grip pose parameters have been defined!")
            return 
        end

        if (!table.HasValue(self.GripPoseParameters2, value)) then
            mwc_utils.ErrorPrint("SetGripPoseParameter2: Right hand grip pose parameter " ..value.. " was not defined in GripPoseParameters2!")
            return
        end

        self:GetViewModel().m_RightHandGripPoseParameter = value
    end
end

function SWEP:SetGripPoseParameter3(value)
    if (CLIENT) then
        if (self.GripPoseParameters3 == nil) then
            mwc_utils.ErrorPrint("SetGripPoseParameter3: No misc grip pose parameters have been defined!")
            return 
        end

        if (!table.HasValue(self.GripPoseParameters3, value)) then
            mwc_utils.ErrorPrint("SetGripPoseParameter3: Misc grip pose parameter " ..value.. " was not defined in GripPoseParameters3!")
            return
        end

        self:GetViewModel().m_MiscGripPoseParameter = value
    end
end

function SWEP:SetWorldModel(path)
   self:SetModel(path)
   self.WorldModel = path
end
