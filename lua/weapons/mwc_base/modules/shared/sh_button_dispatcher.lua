AddCSLuaFile()
require("mwc_input")

--binds
--local mbind, sbind, cbind, ibind, fbind = input.LookupBinding(), input.LookupBinding("+zoom"), input.LookupBinding("+menu_context"), input.LookupBinding("+reload"), input.LookupBinding("+grenade1")

--CreateClientConVar("mgbase_binds_melee", mbind and input.GetKeyCode(mbind) or "0", true, true)
--CreateClientConVar("mgbase_binds_switchsights", sbind and input.GetKeyCode(sbind) or "0", true, true)
--CreateClientConVar("mgbase_binds_customize", cbind and input.GetKeyCode(cbind) or "0", true, true)
--CreateClientConVar("mgbase_binds_safety", "0", true, true)
--CreateClientConVar("mgbase_binds_inspect", ibind and input.GetKeyCode(ibind) or "0", true, true)
--CreateClientConVar("mgbase_binds_firemode", fbind and input.GetKeyCode(fbind) or "0", true, true)
--CreateClientConVar("mgbase_binds_holster", "0", true, true)
--CreateClientConVar("mgbase_binds_underbarrel", "0", true, true)

CreateClientConVar("mgbase_binds_doubletap_delay", "0.3", true, true)

mwc_input.RegisterBind("melee", "+grenade2")
mwc_input.RegisterBind("switchsights", "+use")
mwc_input.RegisterBind("tacstance", "+use")
mwc_input.RegisterBind("customize", "+menu_context")
mwc_input.RegisterBind("safety")
mwc_input.RegisterBind("inspect", "+reload")
mwc_input.RegisterBind("firemode", "+grenade1")
mwc_input.RegisterBind("holster")
mwc_input.RegisterBind("underbarrel")
--fork: held, not pressed -- GetBreathingSwayAngle reads it with mwc_input.IsBindPressed
mwc_input.RegisterBind("holdbreath", "+speed")
--fork: switches a night vision optic's tube on and off (the Widowmaker scope); unbound until the player binds it
mwc_input.RegisterBind("nightvision")

--fork: an underbarrel that fires from its key (FiresFromKey: Ghosts' Maul) takes its own key task; the others switch
--in and out of underbarrel mode
local function underbarrelTask(weapon)
    local underbarrel = weapon:GetUnderbarrel()
    if underbarrel != nil && underbarrel.FiresFromKey then
        return "UnderbarrelKey"
    end

    return weapon:HasFlag("UsingUnderbarrel") && "UnderbarrelOut" || "UnderbarrelIn"
end

--fork: another add-on can take the melee key over and do its own work with it (the Classic CoD loadout's class melee
--weapon, sh_cod_class_melee.lua): the hook answers true on both realms while it does
local function meleeTaken(weapon)
    return hook.Run("MWBase_TakeMeleeBind", weapon) == true
end

local buttonFunctions = {
    --fork: the classic pack's guns knife instead (task_quickknife); Infinite Warfare's melee weapons swing their
    --alternate set (mwc_iw7_melee)
    ["melee"] = {
        CanPress = function(weapon)
            if meleeTaken(weapon) then return true end
            if mwc_iw7_melee.Uses(weapon) then return not weapon:HasFlag("Holstering") end
            return !weapon:HasFlag("Holstering")
                && weapon:GetTaskByName(weapon:UsesQuickKnife() && "QuickKnife" || "Melee"):CanBeSet(weapon)
        end,

        OnPress = function(weapon)
            if meleeTaken(weapon) then return end
            if mwc_iw7_melee.Uses(weapon) then
                mwc_iw7_melee.Press(weapon, true)
                return
            end
            weapon:TrySetTask(weapon:UsesQuickKnife() && "QuickKnife" || "Melee")
        end
    },

    ["firemode"] = {
        CanPress = function(weapon)
            return !weapon:HasFlag("Holstering")
                && weapon:GetTaskByName("Firemode"):CanBeSet(weapon)
        end,

        OnPress = function(weapon)
            weapon:TrySetTask("Firemode")
        end
    },

    ["safety"] = {
        CanPress = function(weapon)
            return !weapon:HasFlag("Holstering") 
                && weapon:GetTaskByName("Lower"):CanBeSet(weapon)
        end,

        OnPress = function(weapon)
            if (!weapon:HasFlag("Lowered")) then
                weapon:TrySetTask("Lower")
            else
                weapon:TrySetTask("Raise")
            end
        end
    },

    ["inspect"] = {
        CanPress = function(weapon)
            return !weapon:HasFlag("Holstering") 
                && weapon:GetTaskByName("Inspect"):CanBeSet(weapon)
        end,

        OnPress = function(weapon)
            if (weapon:HasFlag("Inspecting")) then
                weapon:ToggleFlag("StoppedInspectAnimation")
            end
    
            weapon:TrySetTask("Inspect")
        end
    },

    ["customize"] = {
        CanPress = function(weapon)
            if weapon:HasFlag("Holstering") or not weapon:GetTaskByName("Customize"):CanBeSet(weapon) then
                return false
            end
            local now = CurTime()
            if weapon.m_NextCustomizeToggle ~= nil and now < weapon.m_NextCustomizeToggle then
                if SERVER or IsFirstTimePredicted() or engine.TickCount() ~= weapon.m_LastCustomizeTick then
                    return false
                end
            end
            return true
        end,

        OnPress = function(weapon)
            if SERVER or IsFirstTimePredicted() then
                weapon.m_NextCustomizeToggle = CurTime() + 0.25
                weapon.m_LastCustomizeTick = engine.TickCount()
            end
            if weapon:HasFlag("Customizing") then
                weapon:RemoveFlag("Customizing")
            else
                weapon:TrySetTask("Customize")
            end
        end
    },

    ["switchsights"] = {
        CanPress = function(weapon)
            return !weapon:HasFlag("Holstering") 
                && weapon:GetTaskByName("AimMode"):CanBeSet(weapon)
        end,

        OnPress = function(weapon)
            weapon:TrySetTask("AimMode")
        end
    },

    ["tacstance"] = {
        CanPress = function(weapon)
            return !weapon:HasFlag("Holstering") 
                && weapon:CanTacStance()
        end,

        OnPress = function(weapon)
            weapon:TacStance()
        end
    },

    ["holster"] = {
        CanPress = function(weapon)
            return true
        end,

        OnPress = function(weapon) 
            if (weapon:HasFlag("Holstering") && weapon:GetNextWeapon() != weapon:GetOwner()) then 
                weapon:Deploy() 
            else 
                weapon:Holster() 
            end 
        end
    },
    
    ["underbarrel"] = {
        CanPress = function(weapon)
            local task = weapon:GetTaskByName(underbarrelTask(weapon))
            return !weapon:HasFlag("Holstering") && task != nil && task:CanBeSet(weapon)
        end,

        OnPress = function(weapon)
            weapon:TrySetTask(underbarrelTask(weapon))
        end
    },

    ["holdbreath"] = {
        --never a press action, so it doesn't take the delegate from a bind pressed with it
        CanPress = function(weapon)
            return false
        end,

        OnPress = function(weapon)
        end
    },

    --fork: a night vision optic's tube (Sight.NightVision = {OnSound, OffSound})
    ["nightvision"] = {
        CanPress = function(weapon)
            local sight = weapon:GetSight()
            return !weapon:HasFlag("Holstering") && sight != nil && sight.NightVision != nil
        end,

        OnPress = function(weapon)
            weapon:ToggleFlag("NightVision")
            local nightVision = weapon:GetSight().NightVision
            weapon:EmitSound(weapon:HasFlag("NightVision") && nightVision.OnSound || nightVision.OffSound)
        end
    }
}

hook.Add("PlayerButtonDown", "MWC_PlayerButtonDown", function(p, button)
    mwc_input.ButtonDown(p, button)
end)

hook.Add("PlayerButtonUp", "MWC_PlayerButtonUp", function(p, button)
    mwc_input.ButtonUp(p, button)
end)

mwc_input.AddDelegate(
    "mwc",
    function(ply, bind)
        local w = ply:GetActiveWeapon()

        if IsValid(w) and weapons.IsBasedOn(w:GetClass(), "mwc_base") and w.HandleBind ~= nil then
            w:HandleBind(bind)
        end
    end,
    function(ply, bind)
        local w = ply:GetActiveWeapon()

        if IsValid(w) and weapons.IsBasedOn(w:GetClass(), "mwc_base") and w.CanPressBind ~= nil then
            return w:CanPressBind(bind)
        end
    end
)

function SWEP:CanPressBind(bind)
    return buttonFunctions[bind].CanPress(self)
end

function SWEP:HandleBind(bind)
    if SERVER or IsFirstTimePredicted() then
        local tick = engine.TickCount()
        if self.m_LastBindTick == tick and self.m_LastBindName == bind then return end
        self.m_LastBindTick = tick
        self.m_LastBindName = bind
    end
    buttonFunctions[bind].OnPress(self)
end