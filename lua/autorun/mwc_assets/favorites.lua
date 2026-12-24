AddCSLuaFile()

if (CLIENT) then
    MWC_FAVORITES = {}

    --load favs
    if (file.Exists("mwc/favorites.json", "DATA")) then
        MWC_FAVORITES = util.JSONToTable(file.Read("mwc/favorites.json", "DATA"))
    end
end