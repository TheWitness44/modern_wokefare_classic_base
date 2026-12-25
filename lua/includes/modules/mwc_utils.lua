AddCSLuaFile()
module("mwc_utils", package.seeall)

local cachedBones = {}

function mwc_utils.LookupBoneCached(ent, boneName)
    local model = ent:GetModel()

    if (model == nil) then
        return nil
    end

    cachedBones[model] = cachedBones[model] || {}
    cachedBones[model][boneName] = cachedBones[model][boneName] || ent:LookupBone(boneName)

    return cachedBones[model][boneName]
end

local cachedAttachments = {}

function mwc_utils.LookupAttachmentCached(ent, attName)
    local model = ent:GetModel()
    
    if (model == nil) then
        return nil
    end

    cachedAttachments[model] = cachedAttachments[model] || {}
    cachedAttachments[model][attName] = cachedAttachments[model][attName] || ent:LookupAttachment(attName)

    return cachedAttachments[model][attName] > 0 && cachedAttachments[model][attName] || nil
end

--fork: GetAttachment reads the pose the engine set up before a BuildBonePositions callback moves bones, so an attachment
--on such a bone (mwc_emc's akimbo left gun, which the right-hand clip parks a metre away) comes out where the clip had
--it. An entity lists those attachments in ent.MWCAttachmentBones ({attachment name = bone name, or {bone name, offset}}
--for a point off the bone, each unrotated on its bone); this gives that bone's index and the offset in its frame (nil
--for none), so callers read its matrix instead, or nil for a normal attachment. A listed point needn't be a model
--attachment at all (the akimbo left gun's suppressor tip).
function mwc_utils.MovedAttachmentBone(ent, attName)
    local bones = ent.MWCAttachmentBones
    local entry = bones && bones[attName]
    if (entry == nil) then
        return nil
    end

    local boneName, offset = entry, nil
    if (istable(entry)) then
        boneName, offset = entry[1], entry[2]
    end

    local bone = mwc_utils.LookupBoneCached(ent, boneName)
    if (bone == nil || bone < 0) then
        return nil
    end

    return bone, offset
end

--fork: the world position and angles of a MovedAttachmentBone point (the bone's matrix, moved by the offset)
function mwc_utils.MovedAttachmentPoint(ent, bone, offset)
    local matrix = ent:GetBoneMatrix(bone)
    if (matrix == nil) then
        return nil
    end

    if (offset == nil) then
        return matrix:GetTranslation(), matrix:GetAngles()
    end

    return LocalToWorld(offset, angle_zero, matrix:GetTranslation(), matrix:GetAngles())
end

local function recmatch(table1, table2)
    for k, v in pairs(table2) do
        if (table1[k] == nil) then
            return false
        end

        if (istable(v)) then
            if (!recmatch(table1[k], v)) then
                return false
            end
        else
            if (v != table1[k]) then
                return false
            end
        end
    end
    for k, v in pairs(table1) do
        if (table2[k] == nil) then
            return false
        end

        if (istable(v)) then
            if (!recmatch(table2[k], v)) then
                return false
            end
        else
            if (v != table2[k]) then
                return false
            end
        end
    end

    return true
end
function mwc_utils.CheckMatchingTables(table1, table2)
    return recmatch(table1, table2)
end

function mwc_utils.CheckMatchingBones(model1, model2)
    for b = 0, model1:GetBoneCount(), 1 do
        if (mwc_utils.LookupBoneCached(model2, model1:GetBoneName(b))) != nil then
            return true
        end
    end

    return false
end

function mwc_utils.IsAttachmentBasedOn(current, base)
    while current != nil do
        if (current == base) then
            return true
        end

        if (MWC_ATTS[current] == nil) then
            return false
        end
        
        current = MWC_ATTS[current].Base
    end

    return false
end

--fork: how long a request whose model had no bones set up waits before asking again
local FAST_ATTACHMENT_RETRY = 0.2

local function requireAttachment(ent, attName)
    ent.m_AttachmentRequests = ent.m_AttachmentRequests || {}
    ent.m_AttachmentDeliveries = ent.m_AttachmentDeliveries || {}
    ent.m_AttachmentRetryAt = ent.m_AttachmentRetryAt or {}

    local attId = mwc_utils.LookupAttachmentCached(ent, attName)

    if (ent.m_AttachmentRequests[attId] == nil and CurTime() >= (ent.m_AttachmentRetryAt[attId] or 0)) then
        ent.m_AttachmentRequests[attId] = Matrix()

        timer.Simple(0, function()
            if (!IsValid(ent)) then
                return
            end

            local attData = ent:GetAttachment(attId)

            --fork: a model whose bones aren't set up yet (not drawn yet, or hidden while an offhand item replaces the
            --viewmodel) has a singular bone 0, with no inverse: the request goes and is asked again a moment later
            local worldMatrix = ent:GetBoneMatrix(0)
            local inverse = worldMatrix and worldMatrix:GetInverse()
            if attData == nil or inverse == nil then
                ent.m_AttachmentRequests[attId] = nil
                ent.m_AttachmentRetryAt[attId] = CurTime() + FAST_ATTACHMENT_RETRY
                return
            end

            local computeMatrix = Matrix()
            computeMatrix:SetTranslation(attData.Pos)
            computeMatrix:SetAngles(attData.Ang)

            computeMatrix = inverse * computeMatrix
            ent.m_AttachmentRequests[attId] = computeMatrix
        end)

        ent.m_AttachmentDeliveries[attId] = ent.m_AttachmentDeliveries[attId] or {Pos = Vector(), Ang = Angle()}
    end

    if (!ent.m_bFastAttachment) then
        if (ent.OnBuildFastAttachments == nil) then
            ent.OnBuildFastAttachments = function() end --to avoid if
        end

        ent:AddCallback("BuildBonePositions", function(ent, numbones)
            local matrix = ent:GetBoneMatrix(0)

            if (matrix == nil) then
                return
            end

            for attId, localMat in pairs(ent.m_AttachmentRequests) do
                local newMatrix = matrix * localMat

                ent.m_AttachmentDeliveries[attId].Pos = newMatrix:GetTranslation()
                ent.m_AttachmentDeliveries[attId].Ang = newMatrix:GetAngles()
                ent:OnBuildFastAttachments()
            end
        end)

        ent.m_bFastAttachment = true
    end
end

--this is only really good for static props
--it calculates local offset from root bone, so if the attachment isn't parented to that (or not static), it won't return
--good values
function mwc_utils.GetFastAttachment(ent, attName)
    requireAttachment(ent, attName)
    return ent.m_AttachmentDeliveries[mwc_utils.LookupAttachmentCached(ent, attName)]
end

local function isInjectorLoadingConversions(inj)
    if (!istable(inj.Attachment)) then
        if (MWC_ATTS[inj.Attachment] != nil) then
            return mwc_utils.IsAttachmentBasedOn(inj.Attachment, "att_conversion")
        end
    else
        for i, injatt in pairs(inj.Attachment) do
            if (MWC_ATTS[injatt] != nil) then
                if (mwc_utils.IsAttachmentBasedOn(injatt, "att_conversion")) then
                    return true
                end
            end
        end
    end

    return false
end

function mwc_utils.LoadInjectors(swep)
    if (swep.Customization == nil) then
        mwc_utils.ErrorPrint("LoadInjectors: Customization is nil! Are you loading before it?")
        return
    end

    local swepClass = string.GetFileFromFilename(swep.Folder)
    
    for className, inj in SortedPairs(MWC_ATT_INJECTORS) do
        if (inj.SWEPs != nil && table.HasValue(inj.SWEPs, swepClass)) then
            local slot = isInjectorLoadingConversions(inj) && SLOT_CONVERSIONS || math.max(inj.Slot, SLOT_CONVERSIONS + 1)
            swep.Customization[slot] = swep.Customization[slot] || {}

            if (!istable(inj.Attachment)) then
                if (MWC_ATTS[inj.Attachment] != nil && !table.HasValue(swep.Customization[slot], inj.Attachment)) then
                    table.insert(swep.Customization[slot], inj.Attachment)
                end
            else
                for i, injatt in pairs(inj.Attachment) do
                    if (MWC_ATTS[injatt] != nil && !table.HasValue(swep.Customization[slot], injatt)) then
                        table.insert(swep.Customization[slot], injatt)
                    end
                end
            end
        end
    end

    if MWC_ATTS ~= nil then
        local isIW5 = string.StartWith(swepClass, "mwc_iw5_") or swepClass == "mwc_mk14" or swepClass == "mwc_mk14_dmr"
        local isIW3 = string.StartWith(swepClass, "mwc_iw3_")
        local isIW6NoCamo = swepClass == "mwc_iw6_knife_gold"
            or swepClass == "mwc_iw6_pdw_gold"
        local isIW6 = not isIW6NoCamo and string.StartWith(swepClass, "mwc_iw6_")
        if isIW5 or isIW3 or isIW6 then
            local camoSlot = nil
            for _, slot in pairs(swep.Customization) do
                if istable(slot) and slot[1] == "att_camo" then
                    camoSlot = slot
                    break
                end
            end
            local iw6Camos = {
                "att_iw6_camo_snow", "att_iw6_camo_brush", "att_iw6_camo_autumn", "att_iw6_camo_ocean",
                "att_iw6_camo_tan", "att_iw6_camo_red", "att_iw6_camo_caustic", "att_iw6_camo_dark",
                "att_iw6_camo_green", "att_iw6_camo_net", "att_iw6_camo_trail", "att_iw6_camo_winter",
                "att_iw6_camo_gold",
                "att_iw6_camo_camo01", "att_iw6_camo_camo02", "att_iw6_camo_camo03",
                "att_iw6_camo_camo04", "att_iw6_camo_camo05", "att_iw6_camo_camo12",
                "att_iw6_camo_camo06", "att_iw6_camo_camo07", "att_iw6_camo_camo08", "att_iw6_camo_camo09",
                "att_iw6_camo_camo10", "att_iw6_camo_camo11", "att_iw6_camo_camo13", "att_iw6_camo_camo14",
                "att_iw6_camo_camo15", "att_iw6_camo_camo16", "att_iw6_camo_camo17", "att_iw6_camo_camo18",
                "att_iw6_camo_camo19", "att_iw6_camo_camo20", "att_iw6_camo_camo21", "att_iw6_camo_camo22",
                "att_iw6_camo_camo23", "att_iw6_camo_camo24", "att_iw6_camo_camo25", "att_iw6_camo_camo26",
                "att_iw6_camo_camo27", "att_iw6_camo_camo28", "att_iw6_camo_camo29", "att_iw6_camo_camo30",
                "att_iw6_camo_camo31", "att_iw6_camo_camo32", "att_iw6_camo_camo33"
            }
            local iw3Camos = {
                "att_iw3_camo_desert", "att_iw3_camo_woodland", "att_iw3_camo_digital",
                "att_iw3_camo_bluetiger", "att_iw3_camo_redtiger", "att_iw3_camo_gold"
            }
            local iw4Camos = {
                "att_iw4_camo_desert", "att_iw4_camo_arctic", "att_iw4_camo_woodland",
                "att_iw4_camo_digital", "att_iw4_camo_urban", "att_iw4_camo_bluetiger",
                "att_iw4_camo_redtiger", "att_iw4_camo_fall"
            }
            local iw5Camos = {
                "att_iw5_camo_classic", "att_iw5_camo_snow", "att_iw5_camo_multi",
                "att_iw5_camo_d_urban", "att_iw5_camo_hex", "att_iw5_camo_choco",
                "att_iw5_camo_snake", "att_iw5_camo_blue", "att_iw5_camo_red",
                "att_iw5_camo_autumn", "att_iw5_camo_gold", "att_iw5_camo_marine",
                "att_iw5_camo_winter"
            }
            local ordered
            if isIW6 then
                ordered = {iw6Camos, iw5Camos, iw4Camos, iw3Camos}
            elseif isIW3 then
                ordered = {iw3Camos, iw4Camos, iw5Camos, iw6Camos}
            else
                ordered = {iw5Camos, iw4Camos, iw3Camos, iw6Camos}
            end
            if camoSlot == nil then
                local camos = {"att_camo"}
                for _, grp in ipairs(ordered) do
                    for _, att in ipairs(grp) do
                        if MWC_ATTS[att] ~= nil then
                            table.insert(camos, att)
                        end
                    end
                end
                if #camos > 1 then
                    table.insert(swep.Customization, camos)
                end
            else
                for _, grp in ipairs(ordered) do
                    for _, att in ipairs(grp) do
                        if MWC_ATTS[att] ~= nil and not table.HasValue(camoSlot, att) then
                            table.insert(camoSlot, att)
                        end
                    end
                end
            end
        end
    end
end

--https://gist.github.com/jrus/3197011
local random = math.random
local function uuid()
    local template ='xxxxxxxx-xxxx-4xxx-yxxx-xxxxxxxxxxxx'
    return string.gsub(template, '[xy]', function (c)
        local v = (c == 'x') and random(0, 0xf) or random(8, 0xb)
        return string.format('%x', v)
    end)
end

function mwc_utils.DevPrint(message)
    if (GetConVar("developer"):GetInt() > 0) then
        local str = CLIENT && "Client" || "Server"
        MsgC(Color(120, 220, 100, 255), "(" .. str .. ") MW Base: ", Color(255, 255, 255, 255), message.."\n")
    end
end

function mwc_utils.ErrorPrint(message)
    if (GetConVar("developer"):GetInt() > 0) then
        local str = CLIENT && "Client" || "Server"
        MsgC(Color(220, 40, 80, 255), "(" .. str .. ") MW Base ERROR: ", Color(255, 235, 235, 255), message.."\n")
    end
end

function mwc_utils.LoadPreset(weapon, preset, bSkipSave)
    for slot, atts in SortedPairs(weapon.Customization) do
        local index = 1
        
        for i, att in SortedPairs(atts) do
            if (table.HasValue(preset.Attachments, att)) then
                index = i
            end
        end
        
        if (!weapon:HasAttachment(weapon.Customization[slot][index])) then --just sending what we need
            if (CLIENT) then
                mwc_utils.SendAttachmentToServer(weapon, slot, index, bSkipSave)
            else
                weapon:CreateAttachmentEntity(weapon.Customization[slot][index])
            end
        end
    end
end

function mwc_utils.ReloadAttachment(attachmentClass)
    if (GetConVar("sv_cheats"):GetInt() > 0 && GetConVar("developer"):GetInt() > 0) then
        local currentClass = attachmentClass
        while (currentClass != nil) do
            local folder = MWC_ATTS[currentClass].Folder
            MWC_ATTS[currentClass] = nil
            MWC_LoadAttachment(folder, currentClass..".lua") --mw_loader
            currentClass = MWC_ATTS[currentClass].Base
        end

        currentClass = attachmentClass
        while (currentClass != nil) do
            MWC_DoAttachmentInheritance(MWC_ATTS[currentClass]) --mw_loader
            currentClass = MWC_ATTS[currentClass].Base
        end
    end
end

if (CLIENT) then
    --used to reparent ents after a fullupdate
    local FullUpdateEntities = {}
    
    function mwc_utils.DealWithFullUpdate(ent)
        ---@diagnostic disable-next-line: param-type-mismatch
        if IsValid(ent) and ent:IsEFlagSet(EFL_USE_PARTITION_WHEN_NOT_SOLID) then
            ---@diagnostic disable-next-line: param-type-mismatch
            ent:RemoveEFlags(EFL_USE_PARTITION_WHEN_NOT_SOLID)
        end
        FullUpdateEntities[ent] = true
    end

    hook.Add("PreRender", "mwc_utilsFullUpdatePreRender", function()
        for ent, _ in pairs(FullUpdateEntities) do
            if (!IsValid(ent)) then
                FullUpdateEntities[ent] = nil
                continue
            end

            local fullUpdateParent = ent:GetInternalVariable("m_hNetworkMoveParent")

            if (!IsValid(ent:GetParent()) && IsValid(fullUpdateParent)) then
                ent:SetParent(fullUpdateParent)
            end
        end
    end)

    local saveAttsConVar

    local function loadJsonTable(path)
        if not file.Exists(path, "DATA") then return {} end
        local tbl = util.JSONToTable(file.Read(path, "DATA") or "")
        return istable(tbl) and tbl or {}
    end

    MWC_SELECTED_PRESETS = MWC_SELECTED_PRESETS or loadJsonTable("mwc/selected_presets.json")
    MWC_SAVED_ATTACHMENTS = MWC_SAVED_ATTACHMENTS or loadJsonTable("mwc/saved_attachments.json")

    local function saveSelectedPresets()
        file.CreateDir("mwc")
        file.Write("mwc/selected_presets.json", util.TableToJSON(MWC_SELECTED_PRESETS, true))
    end

    local function saveWeaponAttachmentsFile()
        file.CreateDir("mwc")
        file.Write("mwc/saved_attachments.json", util.TableToJSON(MWC_SAVED_ATTACHMENTS, true))
    end

    function mwc_utils.GetSelectedPreset(swepClass)
        return MWC_SELECTED_PRESETS[swepClass]
    end

    function mwc_utils.SetSelectedPreset(swepClass, presetClassName)
        if presetClassName == nil or presetClassName == "" then
            MWC_SELECTED_PRESETS[swepClass] = nil
        else
            MWC_SELECTED_PRESETS[swepClass] = presetClassName
        end
        saveSelectedPresets()
    end

    function mwc_utils.GetSavedWeaponAttachments(swepClass)
        return MWC_SAVED_ATTACHMENTS[swepClass]
    end

    function mwc_utils.SaveWeaponAttachments(weapon)
        if not IsValid(weapon) or not weapon.GetAllAttachmentsInUse then return end
        local atts = {}
        for _, att in pairs(weapon:GetAllAttachmentsInUse()) do
            if att.Index > 1 then
                atts[#atts + 1] = att.ClassName
            end
        end
        MWC_SAVED_ATTACHMENTS[weapon:GetClass()] = atts
        saveWeaponAttachmentsFile()
    end

    function mwc_utils.LoadSavedWeaponAttachments(weapon)
        if not IsValid(weapon) then return false end
        local saved = MWC_SAVED_ATTACHMENTS[weapon:GetClass()]
        if saved == nil then return false end
        mwc_utils.LoadPreset(weapon, {Attachments = saved}, true)
        return true
    end

    function mwc_utils.SendAttachmentToServer(weapon, slot, index, bSkipSave)
        net.Start("mwc_customize_att")
            net.WriteInt(slot, 32)
            net.WriteInt(index, 32)
            net.WriteEntity(weapon)
        net.SendToServer()

        if not bSkipSave and IsValid(weapon) then
            saveAttsConVar = saveAttsConVar or GetConVar("mwc_sv_save_attachments")
            if saveAttsConVar and saveAttsConVar:GetBool() then
                local entIndex = weapon:EntIndex()
                timer.Create("mwc_save_atts_" .. entIndex, 0.2, 1, function()
                    if IsValid(weapon) then
                        mwc_utils.SaveWeaponAttachments(weapon)
                    end
                end)
            end
        end
    end

    local function saveFavs()
        file.CreateDir("mwc")
        file.Write("mwc/favorites.json", util.TableToJSON(MWC_FAVORITES))
    end
    
    function mwc_utils.FavoriteAsset(swepClass, assetClass)
        MWC_FAVORITES[swepClass] = MWC_FAVORITES[swepClass] || {}
    
        if (!table.HasValue(MWC_FAVORITES[swepClass], assetClass)) then
            table.insert(MWC_FAVORITES[swepClass], assetClass)
            saveFavs()
        end
    end
    
    function mwc_utils.UnfavoriteAsset(swepClass, assetClass)
        if (MWC_FAVORITES[swepClass] == nil || !table.HasValue(MWC_FAVORITES[swepClass], assetClass)) then
            return
        end
    
        table.RemoveByValue(MWC_FAVORITES[swepClass], assetClass)
    
        if (#MWC_FAVORITES[swepClass] <= 0) then
            MWC_FAVORITES[swepClass] = nil
        end
    
        saveFavs()
    end
    
    function mwc_utils.IsAssetFavorite(swepClass, assetClass)
        return MWC_FAVORITES[swepClass] != nil && table.HasValue(MWC_FAVORITES[swepClass], assetClass)
    end

    function mwc_utils.GetPresetsForSWEP(swepClass)
        local presets = {}
        
        for _, preset in pairs(MWC_PRESETS) do
            if (preset.SWEP == swepClass) then
                presets[#presets + 1] = table.Copy(preset)
            end
        end
    
        return presets
    end

    function mwc_utils.SavePreset(swepClass, name, attachmentList)
        local fileName = uuid()
        local preset = {
            SWEP = swepClass,
            Name = name,
            Attachments = attachmentList
        }
    
        file.CreateDir("mwc/presets")
        file.Write("mwc/presets/" .. fileName .. ".json", util.TableToJSON(preset, true))
    
        preset.ClassName = fileName
        preset._bUserGenerated = true
    
        MWC_PRESETS[fileName] = table.Copy(preset)
    end
    
    function mwc_utils.RemovePreset(className)
        local pathAndName = "mwc/presets/"..className..".json"
    
        if (file.Exists(pathAndName, "DATA")) then
            file.Delete(pathAndName)
            MWC_PRESETS[className] = nil
        end

        local changed = false
        for swepClass, selected in pairs(MWC_SELECTED_PRESETS) do
            if (selected == className) then
                MWC_SELECTED_PRESETS[swepClass] = nil
                changed = true
            end
        end
        if (changed) then
            saveSelectedPresets()
        end
    end
end

function mwc_utils.CompileFile(f)
    local content = file.Read(f, "LUA")

    if (content != nil) then
        AddCSLuaFile(f)

        if (string.find(content, "AddCSLuaFile")) then
            mwc_utils.DevPrint("safeInclude: Don't run AddCSLuaFile! This is already done for you ("..f..")")
        end

        local incl = CompileString(content, "MWBaseSafeInclude_"..f, false)--RunString(content, "MWBaseSafeInclude", false)

        if (isstring(incl)) then
            mwc_utils.ErrorPrint("safeInclude: "..f.." errored! Stack trace below")
            mwc_utils.ErrorPrint("... "..incl)
            return false, incl
        end

        --fork: an attachment file that errors while it runs mustn't stop the loader: every file after it would be
        --missing, and every attachment based on one of those removed
        local ok, err = pcall(incl)
        if (!ok) then
            mwc_utils.ErrorPrint("safeInclude: "..f.." errored while running: "..tostring(err))
            return false, err
        end
        return true, "no error"
    end

    mwc_utils.ErrorPrint("safeInclude: missing file "..f.."!")
    return false, "missing file"
end