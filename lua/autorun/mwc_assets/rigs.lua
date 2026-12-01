require("mwc_utils")
require("mwc_hand_rigs")
AddCSLuaFile()

MWC_RIGS = {}
MWC_GLOVES = {}

local function loadRigs(dir)
    dir = dir .. "/"
    local File, Directory = file.Find(dir.."*", "LUA")
    for k, v in ipairs(File) do
        if (string.EndsWith(v, ".lua")) then
            HAND_RIG = {}
            RIG = {}
            GLOVE = {}

            local name = string.Replace(v, ".lua", "")
            if (mwc_utils.CompileFile(dir..v)) then
                if (!table.IsEmpty(HAND_RIG)) then
                    mwc_hand_rigs.Register(HAND_RIG.Id or name, HAND_RIG)
                end

                if (!table.IsEmpty(RIG)) then
                    if (RIG.CHands) then
                        mwc_hand_rigs.Register(RIG.Id or name, RIG)
                    else
                        MWC_RIGS[name] = table.Copy(RIG)
                    end
                end

                if (!table.IsEmpty(GLOVE)) then
                    MWC_GLOVES[name] = table.Copy(GLOVE)
                end
            end

            HAND_RIG = nil
            RIG = nil
            GLOVE = nil
        end
    end

    for k, v in ipairs(Directory) do
        loadRigs(dir..v)
    end
end
loadRigs("weapons/mwc_base/modules/rigs")
