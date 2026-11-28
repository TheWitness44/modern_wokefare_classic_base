-- Prevents Lua errors when stock Modern Warfare Base (MWB) and Modern Wokefare Classic (MWC)
-- are both installed at the same time.
--
-- Two mount-order cases:
-- 1. MWB overwrote shared files (mw_loader.lua / mg_base): MWC_BASE is nil.
--    Block MWC-specific SWEPs from registering onto stock MWB's incompatible mg_base
--    (which would otherwise spam Lua errors) and print a single clear notice.
-- 2. MWC won the shared files while MWB is also mounted: MWC_BASE is true and MWB-only
--    files are present. MWC's built-in mwc_mwbase_compat handles MWB weapons cleanly.
AddCSLuaFile()

local function isMWCSwep(swep)
    if not istable(swep) then return false end
    if swep.Category == "Classic CoD" then return true end
    if swep.SourceGame ~= nil or swep.GhostsAttachmentClass ~= nil then return true end
    if swep.IW4Parts ~= nil or swep.IW4NoAds ~= nil or swep.IW7Melee == true then return true end
    return false
end

if not MWC_BASE then
    MWC_CONFLICT_MWB_OVERRIDDEN = true

    hook.Add("PreRegisterSWEP", "A_MWC_ConflictGuard", function(swep)
        if isMWCSwep(swep) then
            return false
        end
    end)

    local msg = "[Modern Wokefare Classic] Conflict detected: stock Modern Warfare Base (MWB) " ..
        "overrode MWC's mg_base files. MWC weapons were skipped to prevent Lua errors. " ..
        "Disable or unsubscribe Modern Warfare Base to use MWC (MWC already supports MWBase weapons)."
    MsgC(Color(255, 190, 60), msg .. "\n")

    if CLIENT then
        hook.Add("InitPostEntity", "MWC_ConflictGuardNotice", function()
            timer.Simple(2, function()
                if chat and chat.AddText then
                    chat.AddText(Color(255, 190, 60), msg)
                end
            end)
        end)
    end
elseif file.Exists("lua/weapons/mg_base/modules/reverb/mw_reverb.lua", "GAME") then
    MWC_MWB_COINSTALLED = true
    MsgC(Color(120, 220, 140), "[Modern Wokefare Classic] Stock Modern Warfare Base (MWB) is also mounted; " ..
        "MWC took priority and MWBase compatibility is active.\n")
end
