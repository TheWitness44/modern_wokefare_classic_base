-- Thank you for participating in the translation work of this addon.
-- Below are the guidelines and requirements. If you are already familiar with them, you can skip ahead.

-- Notes & Requirements
/*
1. For accuracy, please use English as the reference for your translation, even though you may be familiar with many languages.
2. Please use formal grammar as much as possible when translating content. Don't use slang, abbreviations, misspellings, incorrect grammar, homophones, etc. for translation.
3. If there is any content that you can't translate or don't understand, please use English instead.
*/

-- First Step
/*
First, you need to rename the file to your language code. (e.g. en-PT.lua)
*/

-- Second Step
/*
Before we start, you need to fill in the language code and its full name. [e.g. MWCLTL.AddLanguage("en-PT", "Pirate English")]
Valid Language Code: bg cs da de el en en-PT es-ES et fi fr he hr hu it ja ko lt nl no pl pt-BR pt-PT ru sk sv-SE th tr uk vi zh-CN zh-TW
If you don't know the language corresponding to a certain code, you can check it on https://wiki.facepunch.com/gmod/Addon_Localization.
*/

-- Third Step
/*
You can now officially start your translation work. If you have any questions or concerns, please add my Discord to ask. (NizcKM#5992)
After you have finished, you can send the file to me using any method you prefer, or add me on Steam/Discord.
*/

MWCLTL.AddLanguage("en", "English")

-- Stat Info
MWCLTL.LANGUAGE["StatInfo_DamageClose"] = "Damage"
MWCLTL.LANGUAGE["StatInfo_Damage"] = "Torso Damage"
MWCLTL.LANGUAGE["StatInfo_HeadshotDamage"] = "Headshot Damage"
MWCLTL.LANGUAGE["StatInfo_EffectiveRange"] = "Effective Range"
MWCLTL.LANGUAGE["StatInfo_Range"] = "Minimum Range"
MWCLTL.LANGUAGE["StatInfo_ProjectileSpeed"] = "Projectile Velocity"
MWCLTL.LANGUAGE["StatInfo_PenetrationThickness"] = "Penetration Power"
MWCLTL.LANGUAGE["StatInfo_RPM"] = "Rounds Per Minute"

MWCLTL.LANGUAGE["StatInfo_Accuracy"] = "Hip Fire Spread"
MWCLTL.LANGUAGE["StatInfo_TacAccuracy"] = "Tac-Stance Spread"
MWCLTL.LANGUAGE["StatInfo_AimAccuracy"] = "ADS Spread"
MWCLTL.LANGUAGE["StatInfo_ConeIncrease"] = "Firing Inaccuracy"
MWCLTL.LANGUAGE["StatInfo_IdleSway"] = "Aim Idle Sway"

MWCLTL.LANGUAGE["StatInfo_VerticalRecoil"] = "Vertical Recoil"
MWCLTL.LANGUAGE["StatInfo_MoveSpeed"] = "Movement Speed"
MWCLTL.LANGUAGE["StatInfo_HorizontalRecoil"] = "Horizontal Recoil"
MWCLTL.LANGUAGE["StatInfo_ADSRecoil"] = "Recoil ADS Kick"

MWCLTL.LANGUAGE["StatInfo_ReloadLength"] = "Reload Time"
MWCLTL.LANGUAGE["StatInfo_AimLength"] = "ADS Time"
MWCLTL.LANGUAGE["StatInfo_SprintLength"] = "Sprint-to-Fire Time"
MWCLTL.LANGUAGE["StatInfo_DrawLength"] = "Draw Time"
MWCLTL.LANGUAGE["StatInfo_HolsterLength"] = "Holster Time"

-- HUD
MWCLTL.LANGUAGE["HUD_Debug_Text1"] = "With default sight, the green cross should turn yellow (perfect alignment)"
MWCLTL.LANGUAGE["HUD_Debug_Text2"] = "If you're a developer, put the align bone in the middle of your default sight's picture, align with offsets accordingly"
MWCLTL.LANGUAGE["HUD_Debug_Text3"] = "Pixel difference (closer to 0 the better): "
MWCLTL.LANGUAGE["HUD_Debug_Text4"] = "Follow purple line to see angle, modify angle offsets if needed (!)"
MWCLTL.LANGUAGE["HUD_Debug_Text5"] = "Idle Sway %"
MWCLTL.LANGUAGE["HUD_FireMode_Safety"] = "SAFETY"
MWCLTL.LANGUAGE["HUD_Key_NotBound"] = "KEY NOT BOUND: "
MWCLTL.LANGUAGE["HUD_Commands_Text1"] = "x 2: SIGHTS"
MWCLTL.LANGUAGE["HUD_Commands_Text2"] = "HOLD BREATH"
MWCLTL.LANGUAGE["HUD_Commands_Text3"] = ": FLASHLIGHT"

-- Customization Menu
MWCLTL.LANGUAGE["CuzMenu_Title_Text"] = "CUSTOMIZE"
MWCLTL.LANGUAGE["CuzMenu_Nom_Text1"] = "FAVORITE"
MWCLTL.LANGUAGE["CuzMenu_Nom_Text2"] = "PRESETS"
MWCLTL.LANGUAGE["CuzMenu_Nom_Text3"] = "Type name..."
MWCLTL.LANGUAGE["CuzMenu_Nom_Text4"] = "SPAWN WITH:"
MWCLTL.LANGUAGE["CuzMenu_Nom_Text5"] = "Blocked by "
MWCLTL.LANGUAGE["CuzMenu_Nom_Text6"] = "Cosmetic"
MWCLTL.LANGUAGE["CuzMenu_Nom_Text7"] = "EXIT"
MWCLTL.LANGUAGE["CuzMenu_Nom_Text8"] = "STATS"
MWCLTL.LANGUAGE["CuzMenu_Nom_Text9"] = "m" -- (Metre: Unit of length)
MWCLTL.LANGUAGE["CuzMenu_Nom_Text10"] = "s" -- (Second: Unit of time)
MWCLTL.LANGUAGE["CuzMenu_Method_Text1"] = "NONE"
MWCLTL.LANGUAGE["CuzMenu_Method_Selected"] = "SELECTED"
MWCLTL.LANGUAGE["CuzMenu_Method_Text2"] = "RANDOM"
MWCLTL.LANGUAGE["CuzMenu_Method_Text3"] = "RANDOM CURATED"
MWCLTL.LANGUAGE["CuzMenu_Method_Text4"] = "RANDOM FAVORITE"

MWCLTL.LANGUAGE["CuzMenu_Nom_Text11"] = "DAMAGE"
MWCLTL.LANGUAGE["CuzMenu_Nom_Text12"] = "ACCURACY"
MWCLTL.LANGUAGE["CuzMenu_Nom_Text13"] = "CONTROL"
MWCLTL.LANGUAGE["CuzMenu_Nom_Text14"] = "HANDLING"

-- Spawn Menu Viewmodel
MWCLTL.LANGUAGE["SpawnMenu_VM_Title"] = "View Model"
MWCLTL.LANGUAGE["SpawnMenu_VM_Text1"] = "FOV"
MWCLTL.LANGUAGE["SpawnMenu_VM_Text2"] = "FOV - ADS"
MWCLTL.LANGUAGE["SpawnMenu_VM_Text3"] = "X OFFSET"
MWCLTL.LANGUAGE["SpawnMenu_VM_Text4"] = "Y OFFSET"
MWCLTL.LANGUAGE["SpawnMenu_VM_Text5"] = "Z OFFSET"
MWCLTL.LANGUAGE["SpawnMenu_VM_Help1"] = "Note: scopes ignore anything lower than 1!"
MWCLTL.LANGUAGE["SpawnMenu_VM_Help2"] = "VIEW MODEL RIGS"

-- Spawn Menu HUD
MWCLTL.LANGUAGE["SpawnMenu_HUD_Title"] = "Graphics"
MWCLTL.LANGUAGE["SpawnMenu_HUD_Help0"] = "Crosshair Color"
MWCLTL.LANGUAGE["SpawnMenu_HUD_Text1"] = "Crosshair"
MWCLTL.LANGUAGE["SpawnMenu_HUD_Help1"] = "Toggle crosshair."
MWCLTL.LANGUAGE["SpawnMenu_HUD_Text2"] = "Center dot"
MWCLTL.LANGUAGE["SpawnMenu_HUD_Help2"] = "Toggle crosshair center dot."
MWCLTL.LANGUAGE["SpawnMenu_HUD_Text3"] = "Firemode Helper"
MWCLTL.LANGUAGE["SpawnMenu_HUD_Help3"] = "Toggle firemode HUD."
MWCLTL.LANGUAGE["SpawnMenu_HUD_Text4"] = "Control Tips"
MWCLTL.LANGUAGE["SpawnMenu_HUD_Help4"] = "Toggle control tips."
MWCLTL.LANGUAGE["SpawnMenu_HUD_Text5"] = "Off"
MWCLTL.LANGUAGE["SpawnMenu_HUD_Text6"] = "On"
MWCLTL.LANGUAGE["SpawnMenu_HUD_Text7"] = "Static"

-- Spawn Menu Effects
MWCLTL.LANGUAGE["SpawnMenu_Effs_Text1"] = "Debris"
MWCLTL.LANGUAGE["SpawnMenu_Effs_Help1"] = "Toggle debris spawned by explosions."
MWCLTL.LANGUAGE["SpawnMenu_Effs_Text2"] = "Depth of Field"
MWCLTL.LANGUAGE["SpawnMenu_Effs_Help2"] = "Toggle depth of field during certain actions."
MWCLTL.LANGUAGE["SpawnMenu_Effs_Text3"] = "Custom Lasers"
MWCLTL.LANGUAGE["SpawnMenu_Effs_Help3"] = "Toggle sandbox weapon color for lasers."

-- Spawn Menu Controls
MWCLTL.LANGUAGE["SpawnMenu_Cont_Title"] = "Controls"
MWCLTL.LANGUAGE["SpawnMenu_Cont_Text1"] = "Toggle ADS"
MWCLTL.LANGUAGE["SpawnMenu_Cont_Help1"] = "Switch between hold and toggle to ADS."
MWCLTL.LANGUAGE["SpawnMenu_Cont_Text2"] = "Auto Reload"
MWCLTL.LANGUAGE["SpawnMenu_Cont_Help2"] = "Toggle auto reload when magazine is empty."
MWCLTL.LANGUAGE["SpawnMenu_Cont_Text3"] = "Manual Rechamber"
MWCLTL.LANGUAGE["SpawnMenu_Cont_Help3"] = "Toggle manual rechamber (pumping or reloading a bolt-action). Release fire to rechamber."
MWCLTL.LANGUAGE["SpawnMenu_Cont_Help4"] = "Customize Menu Bind"
MWCLTL.LANGUAGE["SpawnMenu_Cont_Help5"] = "Once this is set, the menu won't show up when pressing the context menu key!"
MWCLTL.LANGUAGE["SpawnMenu_Cont_Text4"] = "Aim Assist"
MWCLTL.LANGUAGE["SpawnMenu_Cont_Help6"] = "Enable controller aim assist."
MWCLTL.LANGUAGE["SpawnMenu_Cont_Text5"] = "Preset Spawn With:"
MWCLTL.LANGUAGE["SpawnMenu_Cont_Text6"] = "None"
MWCLTL.LANGUAGE["SpawnMenu_Cont_Selected"] = "Selected"
MWCLTL.LANGUAGE["SpawnMenu_Cont_Text7"] = "Random"
MWCLTL.LANGUAGE["SpawnMenu_Cont_Text8"] = "Random Curated"
MWCLTL.LANGUAGE["SpawnMenu_Cont_Text9"] = "Random Favorite"
MWCLTL.LANGUAGE["SpawnMenu_Cont_Text10"] = "Customize Gun"
MWCLTL.LANGUAGE["SpawnMenu_Cont_Text11"] = "ADS Sensitivity"
MWCLTL.LANGUAGE["SpawnMenu_Cont_Help7"] = "Adjust camera sensitivity in ADS."
MWCLTL.LANGUAGE["SpawnMenu_Cont_Text12"] = "Tac Stance Sensitivity"
MWCLTL.LANGUAGE["SpawnMenu_Cont_Help8"] = "Adjust camera sensitivity in Tactical Stance."
MWCLTL.LANGUAGE["SpawnMenu_Cont_Text13"] = "Tactical Sprint"
MWCLTL.LANGUAGE["SpawnMenu_Cont_Text14"] = "Disabled"
MWCLTL.LANGUAGE["SpawnMenu_Cont_Text15"] = "Automatic"
MWCLTL.LANGUAGE["SpawnMenu_Cont_Text16"] = "Double-Tap"

-- Spawn Menu Debug
MWCLTL.LANGUAGE["SpawnMenu_Debug_Title"] = "Debug"
MWCLTL.LANGUAGE["SpawnMenu_Debug_Text1"] = "Freeze View Model"
MWCLTL.LANGUAGE["SpawnMenu_Debug_Help1"] = "Freeze the view model in place."
MWCLTL.LANGUAGE["SpawnMenu_Debug_Text4"] = "Debug Crosshair"
MWCLTL.LANGUAGE["SpawnMenu_Debug_Help3"] = "Toggle debug crosshair."
MWCLTL.LANGUAGE["SpawnMenu_Debug_Text7"] = "Range Helper"
MWCLTL.LANGUAGE["SpawnMenu_Debug_Help6"] = "Show distance of impact (requires developer convar)."
MWCLTL.LANGUAGE["SpawnMenu_Debug_Text8"] = "Projectiles"
MWCLTL.LANGUAGE["SpawnMenu_Debug_Help7"] = "Show projectile travel and aim assist (requires developer convar)."
MWCLTL.LANGUAGE["SpawnMenu_Debug_Text9"] = "Viewmodel Rendering"
MWCLTL.LANGUAGE["SpawnMenu_Debug_Help8"] = "Toggle view model rendering."
MWCLTL.LANGUAGE["SpawnMenu_Debug_Text10"] = "Worldmodel Rendering"
MWCLTL.LANGUAGE["SpawnMenu_Debug_Help9"] = "Toggle world model rendering."
MWCLTL.LANGUAGE["SpawnMenu_Debug_Text11"] = "Debug Magazine"
MWCLTL.LANGUAGE["SpawnMenu_Debug_Help10"] = "Force magazine to two rounds."

-- Spawn Menu ServerControls
MWCLTL.LANGUAGE["SpawnMenu_SC_Title"] = "Server Controls"
MWCLTL.LANGUAGE["SpawnMenu_SC_Text1"] = "PvP Damage Multiplier"
MWCLTL.LANGUAGE["SpawnMenu_SC_Help1"] = "Change damage towards players."
MWCLTL.LANGUAGE["SpawnMenu_SC_Text2"] = "PvE Damage Multiplier"
MWCLTL.LANGUAGE["SpawnMenu_SC_Help2"] = "Change damage towards NPCs and Nextbots."
MWCLTL.LANGUAGE["SpawnMenu_SC_Text3"] = "Recoil Multiplier"
MWCLTL.LANGUAGE["SpawnMenu_SC_Help3"] = "Change recoil intensity."
MWCLTL.LANGUAGE["SpawnMenu_SC_Text4"] = "Accuracy Multiplier"
MWCLTL.LANGUAGE["SpawnMenu_SC_Help4"] = "Change accuracy intensity."
MWCLTL.LANGUAGE["SpawnMenu_SC_Text5"] = "Range Multiplier"
MWCLTL.LANGUAGE["SpawnMenu_SC_Help5"] = "Change range limit."
MWCLTL.LANGUAGE["SpawnMenu_SC_Text6"] = "Aim Assist"
MWCLTL.LANGUAGE["SpawnMenu_SC_Help6"] = "Allow controller aim assist."
MWCLTL.LANGUAGE["SpawnMenu_SC_Text7"] = "Idle Sway/Breathing"
MWCLTL.LANGUAGE["SpawnMenu_SC_Help7"] = "Allow sights to sway when aiming."
MWCLTL.LANGUAGE["SpawnMenu_SC_Text8"] = "Toggle Customization"
MWCLTL.LANGUAGE["SpawnMenu_SC_Help8"] = "Toggle weapon customization."
MWCLTL.LANGUAGE["SpawnMenu_SC_Text10"] = "Customization Limit"
MWCLTL.LANGUAGE["SpawnMenu_SC_Help10"] = "Limit the amount of attachments a gun can take. Zero means no limits."
MWCLTL.LANGUAGE["SpawnMenu_SC_Text11"] = "First Draw Animation"
MWCLTL.LANGUAGE["SpawnMenu_SC_Help11"] = "Toggle draw animation when equipping weapons for the first time."
MWCLTL.LANGUAGE["SpawnMenu_SC_Text12"] = "Sprint Reloads"
MWCLTL.LANGUAGE["SpawnMenu_SC_Help12"] = "Allow reloading while sprinting."
MWCLTL.LANGUAGE["SpawnMenu_SC_Text13"] = "Sprint VManip"
MWCLTL.LANGUAGE["SpawnMenu_SC_Help13"] = "Allow VManip actions while sprinting."
MWCLTL.LANGUAGE["SpawnMenu_SC_Text14"] = "Tactical Stance"
MWCLTL.LANGUAGE["SpawnMenu_SC_Help14"] = "Allow Tactical Stance."

-- Spawn Menu Rigs
MWCLTL.LANGUAGE["SpawnMenu_RC_Text1"] = "Rig"
MWCLTL.LANGUAGE["SpawnMenu_RC_Text2"] = "C_Hands"
MWCLTL.LANGUAGE["MWBLTL_Options_Title"] = "Languages"
MWCLTL.LANGUAGE["MWBLTL_Options_Text1"] = "SELECT A LANGUAGES"
MWCLTL.LANGUAGE["MWBLTL_Options_Text2"] = "If there are no changes, restart your map."

-- Attachments
MWCLTL.LANGUAGE["Atts_Equipped"] = "EQUIPPED"
MWCLTL.LANGUAGE["Atts_Category_Accessories"] = "Accessories"
MWCLTL.LANGUAGE["Atts_Category_Ammo"] = "Ammo"
MWCLTL.LANGUAGE["Atts_Category_Arms"] = "Arms"
MWCLTL.LANGUAGE["Atts_Category_Arrows"] = "Arrows"
MWCLTL.LANGUAGE["Atts_Category_Barrels"] = "Barrels"
MWCLTL.LANGUAGE["Atts_Category_Bolts"] = "Bolts"
MWCLTL.LANGUAGE["Atts_Category_Conversions"] = "Conversions"
MWCLTL.LANGUAGE["Atts_Category_Forends"] = "Forends"
MWCLTL.LANGUAGE["Atts_Category_Grips"] = "Grips"
MWCLTL.LANGUAGE["Atts_Category_Lasers"] = "Lasers"
MWCLTL.LANGUAGE["Atts_Category_Magazines"] = "Magazines"
MWCLTL.LANGUAGE["Atts_Category_Misc"] = "Misc"
MWCLTL.LANGUAGE["Atts_Category_Muzzle_Devices"] = "Muzzle Devices"
MWCLTL.LANGUAGE["Atts_Category_Perks"] = "Perks"
MWCLTL.LANGUAGE["Atts_Category_Pistol_Grips"] = "Pistol Grips"
MWCLTL.LANGUAGE["Atts_Category_Pumps"] = "Pumps"
MWCLTL.LANGUAGE["Atts_Category_Rails"] = "Rails"
MWCLTL.LANGUAGE["Atts_Category_Receivers"] = "Receivers"
MWCLTL.LANGUAGE["Atts_Category_Sights"] = "Sights"
MWCLTL.LANGUAGE["Atts_Category_Stocks"] = "Stocks"
MWCLTL.LANGUAGE["Atts_Category_Toprails"] = "Toprails"
MWCLTL.LANGUAGE["Atts_Category_Cables"] = "Cables"
MWCLTL.LANGUAGE["Atts_Category_Camos"] = "Camos"