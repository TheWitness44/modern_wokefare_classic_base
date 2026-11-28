require("mwc_utils")
AddCSLuaFile()

MWC_RIGS = {}
MWC_GLOVES = {}

local function loadRigs(dir)
    dir = dir .. "/"
    local File, Directory = file.Find(dir.."*", "LUA")
    for k, v in ipairs(File) do
        if (string.EndsWith(v, ".lua")) then 
            RIG = {} 
            GLOVE = {}
            
            local name = string.Replace(v, ".lua", "")
            if (mwc_utils.CompileFile(dir..v)) then
                if (!table.IsEmpty(RIG)) then
                    MWC_RIGS[name] = table.Copy(RIG)
                end
                
                if (!table.IsEmpty(GLOVE)) then
                    MWC_GLOVES[name] = table.Copy(GLOVE)
                end
            end
            
            RIG = nil
            GLOVE = nil
        end
    end
     
    for k, v in ipairs(Directory) do 
        loadRigs(dir..v)
    end  
end
loadRigs("weapons/mwc_base/modules/rigs")