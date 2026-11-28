require("mwc_utils")
AddCSLuaFile()

MWC_ATT_INJECTORS = {}

local function loadInjectors(dir)
    dir = dir .. "/"
    local File, Directory = file.Find(dir.."*", "LUA")
    for k, v in ipairs(File) do
        if (string.EndsWith(v, ".lua")) then 
            INJECTOR = {}
            
            local name = string.Replace(v, ".lua", "")
            if (mwc_utils.CompileFile(dir..v)) then
            
                INJECTOR.ClassName = name

                if (!table.IsEmpty(INJECTOR)) then
                    MWC_ATT_INJECTORS[name] = table.Copy(INJECTOR)
                end
            end
        end 
    end
    
    for k, v in ipairs(Directory) do
        loadInjectors(dir..v) 
    end 
end
loadInjectors("weapons/mwc_base/modules/injectors")