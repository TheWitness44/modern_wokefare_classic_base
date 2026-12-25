require("mwc_scopes")
require("mwc_quick_knife")

local bSupportsPS2 = render.SupportsPixelShaders_2_0()
local CV = {}
local function getCVInt(name, default)
    local cv = CV[name]
    if cv == nil then
        cv = GetConVar(name)
        if cv ~= nil then
            CV[name] = cv
        else
            return default
        end
    end
    return cv:GetInt()
end

local function syncPoseParams(ent)
    local poseVals = ent.m_PoseValMap
    if not poseVals or next(poseVals) == nil then return end
    for id, val in pairs(poseVals) do
        ent:SetPoseParameter(id, val)
    end
    ent:InvalidateBoneCache()
end

local function getCachedChildren(ent)
    local kids = ent.m_CachedChildren
    if kids == nil or ent.m_ChildrenDirty then
        kids = ent:GetChildren()
        ent.m_CachedChildren = kids
        ent.m_ChildrenDirty = nil
        return kids
    end
    for i = 1, #kids do
        if not IsValid(kids[i]) then
            kids = ent:GetChildren()
            ent.m_CachedChildren = kids
            return kids
        end
    end
    return kids
end

local function drawModels(vm, ent, flags)
    --https://github.com/Facepunch/garrysmod-issues/issues/4821
    --i didn't need this before, but now i do :shrug:
    if not ent.m_bClearedPartitionFlag then
        ent.m_bClearedPartitionFlag = true
        if ent:IsEFlagSet(EFL_USE_PARTITION_WHEN_NOT_SOLID) then
            ent:RemoveEFlags(EFL_USE_PARTITION_WHEN_NOT_SOLID)
        end
    end

    local children = getCachedChildren(ent)
    local numChildren = #children

    if ent:IsEffectActive(EF_BONEMERGE) then
        if ent == vm.m_CHands then
            local mdl = ent:GetModel()
            if ent.m_CachedOBBModel ~= mdl then
                ent.m_CachedOBBModel = mdl
                ent.m_CachedNegOBBCenter = -ent:OBBCenter()
            end
            ent:SetRenderOrigin(LocalToWorld(ent.m_CachedNegOBBCenter, mwc_math.ZeroAngle, vm:GetRenderOrigin(), vm:GetRenderAngles()))
        else
            if ent:EntIndex() < 0 then
                ent:SetRenderOrigin(vm:GetRenderOrigin())
            end

            if numChildren > 0 then
                --some weird issue on windowed needs this
                ent:SetupBones()
            end
        end
    end

    if ent.m_IsHandsHelper then
        local drawHands = ent["DrawHandsDirect"]
        if drawHands then drawHands(ent, flags) end
    elseif (numChildren <= 0 or ent:EntIndex() > 0) and not ent.bAttachmentRenderOverride then
        ent:DrawModel(flags)
    end

    ent.CustomizationAnimationDelta = 0

    for c = 1, numChildren do
        drawModels(vm, children[c], flags)
    end
end

local function isCustomizing()
    return IsValid(MWC_CUSTOMIZEMENU)
end

local function drawCustomizationBackground()
    if (!isCustomizing()) then
        return
    end

    cam.Start2D()
        surface.SetDrawColor(0, 0, 0, MWC_CUSTOMIZEMENU.AlphaDelta * 200)
        surface.DrawRect(0, 0, ScrW(), ScrH())
    cam.End2D()
end

local function shouldDrawModel(model, children)
    for _, c in pairs(children) do
        if (!c:IsEffectActive(EF_BONEMERGE)) then
            return true
        end
    end

    return #children <= 0 || model:EntIndex() > 0
end

local function drawCustomizationHighlights(model, flags, refvalue)
    model.CustomizationAnimationDelta = (model.CustomizationAnimationDelta || 0) - (math.min(FrameTime(), 0.1) * 3)
    
    local children = model:GetChildren()

    if (shouldDrawModel(model, children)) then
        model:RemoveEFlags(EFL_USE_PARTITION_WHEN_NOT_SOLID)

        if (#children > 0) then
            --some weird issue on windowed needs this
            --fork: SetupBones rebuilds the bones, and the viewmodel's BuildBonePositions callback runs the weapon's own
            --pass (BuildViewModelBonePositions: the akimbo EMC's left gun) only while bRendering is set, as ENT:Draw
            --sets it; without it the menu left the left gun where the right hand's clip parks it (USER 2026-10-12)
            syncPoseParams(model)
            model.bRendering = true
            model:SetupBones()
            model.bRendering = false
        end

        render.SetStencilWriteMask(0xFF)
        render.SetStencilTestMask(0xFF)
        render.SetStencilReferenceValue(0)

        render.SetStencilCompareFunction(STENCIL_ALWAYS)
        render.SetStencilPassOperation(STENCIL_REPLACE)
        render.SetStencilFailOperation(STENCIL_KEEP)
        render.SetStencilZFailOperation(STENCIL_KEEP)
                
        render.SetStencilEnable(true)
        render.SetStencilReferenceValue(refvalue + 1)
            model:RemoveEFlags(EFL_USE_PARTITION_WHEN_NOT_SOLID)
            model:DrawModel(flags)
        render.SetStencilCompareFunction(STENCIL_EQUAL)

        if (model.CustomizationAnimationDelta > 0) then
            cam.Start2D()
                surface.SetDrawColor(model.CustomizationAnimationColor.r, model.CustomizationAnimationColor.g, model.CustomizationAnimationColor.b, model.CustomizationAnimationDelta * 200)
                surface.DrawRect(0, 0, ScrW(), ScrH())
            cam.End2D()
        end

        render.SetStencilEnable(false)
    end

    for i, c in pairs(children) do
        drawCustomizationHighlights(c, flags, refvalue + i + #c:GetChildren()) --this is gonna get out of hand eventually
    end
end

function ENT:Draw(flags)
    if bit.band(flags, STUDIO_SSAODEPTHTEXTURE) ~= 0 or bit.band(flags, STUDIO_SHADOWDEPTHTEXTURE) ~= 0 then
        return
    end
    local isDepthPass = false

    if getCVInt("mwc_debug_vmrender", 1) <= 0 then
        return
    end

    if (self.m_LastSequenceIndex == "INIT" || self:GetRenderOrigin() == nil) then
        --calcview / no anim called
        return
    end
    
    local w = self:GetOwner()

    if (!IsValid(w) || !w:IsCarriedByLocalPlayer()) then
        return
    end

    if (!self.m_bLocalVMReady && self.EnsureLocalViewModel) then
        self:EnsureLocalViewModel()
    end
    
    local ply = w:GetOwner()
    local bValidPly = IsValid(ply)
    if (bValidPly) then
        ply:DrawViewModel(false)
    end
    
    render.SetColorModulation(1, 1, 1)
    if !isDepthPass then
        drawCustomizationBackground()
    end

    if not self.m_ShadowDisabled then
        self:DrawShadow(false)
        self.m_ShadowDisabled = true
    end

    syncPoseParams(self)
    self.bRendering = true
    self:SetupBones() --makes velements and gcal work
    self.bRendering = false

    if not isDepthPass then
        local gcal = rawget(_G, "GCAL")
        if gcal ~= nil and istable(gcal.ActiveTracks) and next(gcal.ActiveTracks) ~= nil then
            local hooks = hook.GetTable()
            local pdph = hooks["PreDrawPlayerHands"]
            local renderHands = pdph and pdph["GCAL_RenderHands"]
            if isfunction(renderHands) then
                renderHands(self.m_CHands, self, LocalPlayer(), w, flags)
            else
                local pdvm = hooks["PostDrawViewModel"]
                local renderVM = pdvm and (pdvm["GCAL_RenderVM"] or pdvm["VManip"])
                if isfunction(renderVM) then
                    renderVM(self, LocalPlayer(), w, flags)
                end
            end
        end
    end

    if (!isCustomizing()) then
        self:SetNoDraw(false)

        --fork: optics with Optic.HideWeapon drop the weapon model (gun + hands) while their lens is
        --open: the MW2-style full-scope view where only the scope attachment (drawn by its own
        --Render below) remains. Reloading closes the lens, so ADS reloads play visibly.
        local sight = w:GetSight()
        local bHideWeapon = sight != nil && sight.Optic != nil && sight.Optic.HideWeapon && mwc_scopes.LensAlpha(w, sight) >= 0.85
        --fork: SWEP:HidesViewModel(), a weapon's own full-screen ADS view (MW2's Javelin CLU: mwc_iw4/launcher.lua)
        bHideWeapon = bHideWeapon or (w.HidesViewModel ~= nil and w:HidesViewModel())
        --fork: a 2D overlay scope up (mwc_scopes, mwc_cl_scope_2d) takes the gun and its attachments off the screen,
        --as MW2 does
        local bScope2D = mwc_scopes.Overlay2DUp ~= nil and mwc_scopes.Overlay2DUp(w)
        bHideWeapon = bHideWeapon or bScope2D

        --open lens: the weapon draws everywhere but the lens window (see mwc_scopes)
        local bMasked = !isDepthPass && mwc_scopes.BeginWeaponMask(w)

        --a dual render lens: the unzoomed world goes around it first, under the weapon, and over the whole screen until
        --the lens opens with the scope up (mwc_scopes)
        if bMasked or not isDepthPass and mwc_scopes.DualBlend(w) ~= nil then
            mwc_scopes.DrawDualWorld(w)
        end

        --fork: an MW2 offhand item in hand replaces the gun on screen (mwc_offhand)
        local bOffhand = mwc_offhand != nil && mwc_offhand.HidesGun(self, w)

        if (!bHideWeapon && !bOffhand) then
            drawModels(self, self, flags)
        end

        --fork: Ghosts' quick knife over the dropped gun (mwc_quick_knife)
        mwc_quick_knife.DrawViewModel(self, w, flags)
        if (bOffhand) then mwc_offhand.DrawViewModel(self, w, flags) end

        if not isDepthPass and next(self.m_Particles) ~= nil then
            for name, particleSystem in pairs(self.m_Particles) do
                if not particleSystem:IsValid() or particleSystem:IsFinished() then
                    self.m_Particles[name] = nil
                    continue
                end

                particleSystem:Render()
            end
        end

        mwc_scopes.EndWeaponMask(bMasked)

        --attachments
        --RenderWithoutModel: fork extension for attachments whose visuals are baked into the
        --weapon model (e.g. integral sniper scopes) but still need a Render pass (reticle etc.)
        if not bOffhand and not bScope2D then
            local rev = w.m_StatRevision or 0
            local roAtts = w.m_RenderOverrideAtts
            local rnAtts = w.m_RenderNormalAtts
            if w.m_RenderAttsRev ~= rev then
                roAtts, rnAtts = nil, nil
                local atts = w:GetAllAttachmentsInUse()
                if atts then
                    for slot = #atts, 1, -1 do
                        local att = atts[slot]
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
                end
                roAtts = roAtts or false
                rnAtts = rnAtts or false
                w.m_RenderOverrideAtts = roAtts
                w.m_RenderNormalAtts = rnAtts
                w.m_RenderAttsRev = rev
            end

            -- Draw optics (RenderOverride) before laser/flashlight shaders so custom screenspace_general
            -- laser passes cannot leak blend/depth state into opaque scope models and properly depth-test against them.
            if roAtts then
                for i = 1, #roAtts do
                    local att = roAtts[i]
                    if IsValid(att.m_Model) or att.RenderWithoutModel then
                        att:Render(w, att.m_Model, flags)
                    end
                end
            end
            if rnAtts then
                for i = 1, #rnAtts do
                    local att = rnAtts[i]
                    if IsValid(att.m_Model) or att.RenderWithoutModel then
                        att:Render(w, att.m_Model, flags)
                    end
                end
            end
        end

        --fork: a light's Render (a particle's Render, a projected texture's Update) leaves the bones stale, and the next
        --read rebuilds them without the akimbo pass (shared.lua's callback runs it only while bRendering): the left gun's
        --parts and muzzle flash drawn after would sit where the right hand's clip parks it
        if (w.IsAkimbo != nil && w:IsAkimbo()) then
            self:InvalidateBoneCache()
            self.bRendering = true
            self:SetupBones()
            self.bRendering = false
        end

        render.OverrideBlend(false)
        render.OverrideDepthEnable(false, false)
        render.SetBlend(1)
        render.SetColorModulation(1, 1, 1)

        --fork: SWEP:DrawViewModelOverlay(vm), the weapon's own pass in the viewmodel projection after the gun and its
        --attachments (mwc_rpr_evo: IW7's scope UI through the flip-up screen)
        if (!isDepthPass && w.DrawViewModelOverlay) then
            --fork: the gun's own pass, so not while an MW2 offhand item replaces it (mwc_offhand)
            if not bOffhand and not bScope2D then ProtectedCall(w.DrawViewModelOverlay, w, self) end
        end

        if !isDepthPass then
            self:SetNoDraw(true)
        end
    else
        local ch = self.m_CHands
        if ch ~= nil and IsValid(ch) then
            local drawHands = ch["DrawHandsDirect"]
            if drawHands then
                drawHands(ch, flags)
            else
                ch:DrawModel(flags)
            end
        end
        drawCustomizationHighlights(self, flags, MWC_STENCIL_REFVALUE + 17)

        --fork: SWEP:DrawViewModelCustomizing(vm), the weapon's own models in the menu (the akimbo EMC's left sight)
        if not isDepthPass and w.DrawViewModelCustomizing then
            ProtectedCall(w.DrawViewModelCustomizing, w, self)
        end
    end

    if next(self.m_Shells) ~= nil then
        for shell, _ in pairs(self.m_Shells) do
            if not IsValid(shell) then
                self.m_Shells[shell] = nil
                continue
            end

            shell:DrawModel(flags)
        end
    end

    --fork: the game's first-person shells in flight (mwc_ghostsfx), drawn here so they leave the gun in front of it
    if not isDepthPass and mwc_ghostsfx ~= nil and mwc_ghostsfx.DrawViewShells ~= nil then
        mwc_ghostsfx.DrawViewShells()
    end

    if !isDepthPass then
        self:ViewBlur()
    end

    if (bValidPly) then
        ply:DrawViewModel(true)
    end
end

local function drawBlurModels(model, flags)
    local children = model:GetChildren()

    --if (shouldDrawModel(model, children)) then
        model:RemoveEFlags(EFL_USE_PARTITION_WHEN_NOT_SOLID)
        model:DrawModel(flags)
    --end

    for i, c in pairs(children) do
        drawBlurModels(c, flags) --this is gonna get out of hand eventually
    end
end

local blurMaterial = Material("mwc/ui/customize/blur.vmt")
ENT.LerpBlur = 0
function ENT:ViewBlur()
    if not bSupportsPS2 then
        return
    end

    if getCVInt("mwc_fx_blur", 0) ~= 1 then return end

    local w = self:GetOwner()

    if not IsValid(w) then
        return
    end

    if (w.DisableReloadBlur && w:HasFlag("Reloading")) then return end

    --fork fix: the full-ADS optic blur stencil-masks via the sight's hideModel; an Optic sight
    --WITHOUT one (iw4 integral scopes) would mask nothing and blur the ENTIRE screen -- require it
    --fork: a dual render scope blurs only the world around its lens, under the gun (mwc_scopes), so this blur stays off
    local bOpticAim = (w:GetAimDelta() > 0 && w:GetSight() != nil && w:GetSight().Optic != nil && IsValid(w:GetSight().hideModel) && w:GetAimModeDelta() <= w.m_hybridSwitchThreshold)
        && !mwc_scopes.IsDualRender(w:GetSight()) && !(mwc_scopes.Is2DSight != nil && mwc_scopes.Is2DSight(w:GetSight()))
    local bCanBlur = w:HasFlag("Reloading") || w:HasFlag("Customizing") || bOpticAim || w:HasFlag("Inspecting")

    if (bCanBlur) then
        local delta = 1 - w:GetAimDelta()

        if (bOpticAim) then
            delta = w:GetAimDelta() 
        end

        self.LerpBlur = Lerp(5 * FrameTime(), self.LerpBlur, 5 * delta)

        render.SetStencilWriteMask(0xFF)
        render.SetStencilTestMask(0xFF)
        render.SetStencilReferenceValue(0)
        render.SetStencilPassOperation(STENCIL_KEEP)
        render.SetStencilZFailOperation(STENCIL_KEEP)
        render.ClearStencil()
        render.SetStencilEnable(true)
        render.SetStencilReferenceValue(MWC_STENCIL_REFVALUE + 13)
        render.SetStencilCompareFunction(STENCIL_NEVER)
        render.SetStencilFailOperation(STENCIL_REPLACE)
        render.SetBlend(0)

            if (w:GetAimDelta() < 1) then
                drawBlurModels(self, flags)
            elseif (w:GetSight() != nil && IsValid(w:GetSight().hideModel)) then
                w:GetSight().m_Model:SetupBones()
                w:GetSight().m_Model:InvalidateBoneCache()
                local matrix = w:GetSight().m_Model:GetBoneMatrix(0)

                w:GetSight().hideModel:SetPos(matrix:GetTranslation())
                w:GetSight().hideModel:SetAngles(matrix:GetAngles())

                w:GetSight().hideModel:DrawModel()
            end
        render.SetBlend(1)
        render.SetStencilCompareFunction(STENCIL_NOTEQUAL)
            cam.Start2D()
                for i = 1, self.LerpBlur, 1 do
                    render.UpdateScreenEffectTexture()
                    surface.SetMaterial(blurMaterial)
                    surface.SetDrawColor(255, 255, 255, 255)
                    surface.DrawTexturedRect(0, 0, ScrW(), ScrH())
                end
            cam.End2D()
        render.SetStencilEnable(false)
        render.ClearStencil()
    else
        self.LerpBlur = 0
    end
end
