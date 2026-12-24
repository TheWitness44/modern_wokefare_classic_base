AddCSLuaFile("cl_init.lua")
AddCSLuaFile("client/cl_animation.lua")
AddCSLuaFile("client/cl_calcview.lua")
AddCSLuaFile("client/cl_render.lua")
AddCSLuaFile("client/cl_events.lua")
AddCSLuaFile("shared.lua")
--fork: a module only the client files require never runs on the server, so its own AddCSLuaFile() never sends it;
--without it a client on a server can't load cl_calcview.lua (no CalcViewModelView; singleplayer reads it from disk).
--mwc_hybrid_tilt was sent by the Ghosts thermal hybrid's require until that moved to the Ghosts pack (USER 2026-10-26:
--"attempt to call method 'CalcViewModelView'" on a server without the pack)
AddCSLuaFile("includes/modules/mwc_iwmotion.lua")
AddCSLuaFile("includes/modules/mwc_prone_motion.lua")
AddCSLuaFile("includes/modules/mwc_hybrid_tilt.lua")
include("shared.lua")

util.AddNetworkString("mwc_viewmodelanim") 