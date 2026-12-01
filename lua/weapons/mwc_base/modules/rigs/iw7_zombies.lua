-- Infinite Warfare Zombies selectable ValveBiped c_arms rigs (auto-hidden if the IW pack isn't mounted).
-- To add more standalone c_arms rigs from any addon, drop a .lua file in lua/weapons/mwc_base/modules/rigs/
-- using either:
--   HAND_RIG.Name = "My Arms"
--   HAND_RIG.Model = "models/weapons/c_arms_myarms.mdl"
--   HAND_RIG.Skins = { "Default", "Desert" } -- optional
-- or call mwc_hand_rigs.Register(id, name, model, skins) directly as below.

mwc_hand_rigs.Register("iw7_rapper", "IW Zombies: Rapper", "models/weapons/mwc/c_arms_iw7_rapper.mdl")
mwc_hand_rigs.Register("iw7_jock", "IW Zombies: Jock", "models/weapons/mwc/c_arms_iw7_jock.mdl")
mwc_hand_rigs.Register("iw7_nerd", "IW Zombies: Nerd", "models/weapons/mwc/c_arms_iw7_nerd.mdl")
mwc_hand_rigs.Register("iw7_valley_girl", "IW Zombies: Valley Girl", "models/weapons/mwc/c_arms_iw7_valley_girl.mdl")
mwc_hand_rigs.Register("iw7_soldier", "IW Zombies: Soldier", "models/weapons/mwc/c_arms_iw7_soldier.mdl")
