-- Based on Zombie Survival Translation Library
-- https://github.com/JetBoom/zombiesurvival/blob/master/gamemodes/zombiesurvival/gamemode/sh_translate.lua

MWCLTL = {}

local Languages = {}
local Translations = {}
local AddingLanguage

function MWCLTL.GetTranslations(short)
	return Translations[short] || Translations["en"]
end

function MWCLTL.AddLanguage(short, long)
	Languages[short] = long
	Translations[short] = Translations[short] or {}
	AddingLanguage = short
end

function MWCLTL.AddTranslation(id, text)
	if (not AddingLanguage or not Translations[AddingLanguage]) then return end

	Translations[AddingLanguage][id] = text
end

function MWCLTL.Get(id)
	return MWCLTL.GetTranslations(GetConVar("gmod_language"):GetString())[id] or MWCLTL.GetTranslations("en")[id]
end

function MWCLTL.LoadingServerFiles(path)
    if (SERVER) then include(path) end
end

function MWCLTL.LoadingClientFiles(path)
    if (SERVER) then AddCSLuaFile(path) end
    if (CLIENT) then include(path) end
end

function MWCLTL.LoadingSharedFiles(path)
    MWCLTL.LoadingServerFiles(path)
    MWCLTL.LoadingClientFiles(path)
end

local dir = "weapons/mwc_base/modules"
for _, name in pairs(file.Find(dir.."/languages/*.lua", "LUA")) do
	MWCLTL.LANGUAGE = {}
	MWCLTL.LoadingSharedFiles(dir.."/languages/"..name)
	for k, v in pairs(MWCLTL.LANGUAGE) do
		MWCLTL.AddTranslation(k, v)
	end
	MWCLTL.LANGUAGE = nil
end