require("mwc_utils")
AddCSLuaFile()
MWC_ATTS = {} 
  
function MWC_GetAttachmentBaseClass(base)
    MWC_ATTS[base] = MWC_ATTS[base] || {}

    return MWC_ATTS[base]
end

function MWC_LoadAttachment(path, fileName)
    ATTACHMENT = {}

    local prevGetBase = GetAttachmentBaseClass
    GetAttachmentBaseClass = MWC_GetAttachmentBaseClass
    local ok = mwc_utils.CompileFile(path..fileName)
    GetAttachmentBaseClass = prevGetBase

    if (ok) then
        local name = string.Replace(fileName, ".lua", "")

        if (ATTACHMENT.Base == name) then
            mwc_utils.ErrorPrint("MWC_LoadAttachment: You are inheriting from self (Base = myself)! This would freeze your game. ("..path..fileName..")")
            return
        end

        ATTACHMENT.ClassName = name
        ATTACHMENT.Folder = path
        table.Merge(MWC_GetAttachmentBaseClass(name), table.Copy(ATTACHMENT))
    end
end

local oldModel = Model  
function Model(dir) --sorry 
    if (GetConVar("mgbase_precacheatts"):GetInt() > 0) then
        util.PrecacheModel(dir)
    end
    return dir     
end    
     
local function loadAttachments(dir) 
    dir = dir .. "/"    
    local File, Directory = file.Find(dir.."*", "LUA")
    for k, v in ipairs(File) do
        if (string.EndsWith(v, ".lua")) then   
            MWC_LoadAttachment(dir, v)
        end  
    end
     
    for k, v in ipairs(Directory) do
        loadAttachments(dir..v)
    end 
end
 
loadAttachments("weapons/mwc_base/modules/attachmentss")
Model = oldModel
  
--check baseclass 
local function checkBaseClassInAttachments()
    for name, att in pairs(MWC_ATTS) do
        if (istable(name)) then
            mwc_utils.ErrorPrint("checkBaseClassInAttachments: You may have defined BaseClass twice! "..(name.Name || "error class"))
            MWC_ATTS[name] = nil
        end

        if (name != "att_base") then
            if (att.Base == nil) then
                mwc_utils.ErrorPrint("checkBaseClassInAttachments: "..name.." doesn't inherit from anything! This will cause problems...")
                MWC_ATTS[name] = nil
            end

            if (MWC_ATTS[att.Base] == nil) then
                mwc_utils.ErrorPrint("checkBaseClassInAttachments: "..name.." is trying to inherit from missing attachment! ("..(att.Base || "missing class")..")")
                MWC_ATTS[name] = nil
            end
        end
    end
end
checkBaseClassInAttachments()

--inherit 
local function inherit(current, base)
    for k, v in pairs(base) do
        if (!istable(v)) then 
            if (current[k] == nil) then 
                current[k] = v 
            end
        else 
            if (current[k] == nil) then
                current[k] = {}
            end
            inherit(current[k], v)
        end
    end
end

function MWC_DoAttachmentInheritance(att)
    local baseClass = MWC_ATTS[att.Base]
    while (baseClass != nil) do
        inherit(att, baseClass)
        baseClass = MWC_ATTS[baseClass.Base]
    end 
end

local function finishAttachments()
    for name, att in pairs(MWC_ATTS) do
        MWC_DoAttachmentInheritance(att)
    end
end
finishAttachments()