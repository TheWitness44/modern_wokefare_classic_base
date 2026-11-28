AddCSLuaFile()

if (CLIENT) then
    MWC_FAVORITES = {}

    --load favs
    if (file.Exists("mwbase/favorites.json", "DATA")) then
        MWC_FAVORITES = util.JSONToTable(file.Read("mwbase/favorites.json", "DATA"))
    end
end