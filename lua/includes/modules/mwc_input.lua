AddCSLuaFile()
module("mwc_input", package.seeall)

local registeredBinds = {}
local delegates = {}
local pressCallbacks = {}

local cvarNames = {}
local clientBindCVars = {}

local function cvar(bindName)
    local n = cvarNames[bindName]
    if not n then
        n = "mwc_binds_" .. bindName
        cvarNames[bindName] = n
    end
    return n
end

local function readPackedBindInt(ply, bindName)
    if CLIENT and ply == LocalPlayer() then
        local cv = clientBindCVars[bindName]
        if cv == nil then
            cv = GetConVar(cvar(bindName)) or false
            clientBindCVars[bindName] = cv
        end
        if cv then return cv:GetInt() end
    end
    return ply:GetInfoNum(cvar(bindName), 0)
end

function RegisterBind(bindName, sourceCmd)
    if (!table.HasValue(registeredBinds, bindName)) then
        if (CLIENT) then
            sourceCmd = sourceCmd != nil && input.LookupBinding(sourceCmd) || nil
            local convar = CreateClientConVar(cvar(bindName), sourceCmd != nil && input.GetKeyCode(sourceCmd) || 0, true, true)
            
            --check if we have old dbinder method
            if (convar:GetInt() < BUTTON_CODE_COUNT) then
                PackInputs(bindName, convar:GetInt(), 0)
            end
        end

        table.insert(registeredBinds, bindName)
    end
end

function GetUnpackedInputs(ply, bindName)
    local inputs = readPackedBindInt(ply, bindName)
    local k1 = math.floor(inputs / 65536) % 256
    local k2 = math.floor(inputs / 256) % 256
    if k1 ~= 0 and k2 ~= 0 then
        return { k1, k2 }
    elseif k1 ~= 0 then
        return { k1 }
    elseif k2 ~= 0 then
        return { k2 }
    end
    return {}
end

if (CLIENT) then
    function PackInputs(bindName, b1, b2)
        GetConVar(cvar(bindName)):SetInt(b1 * 65536 + b2 * 256)
    end
end

local function packButtons(ply, buttons)
    if (!IsValid(ply:GetActiveWeapon()) || ply:GetActiveWeapon().SetMWCButtons == nil) then
        return
    end

    ply:GetActiveWeapon():SetMWCButtons(buttons[1] * 256^3 + buttons[2] * 256^2 + buttons[3] * 256 + buttons[4])
end

local function unpackButtons(ply)
    local buttonsPack = { 0, 0, 0, 0 }

    if (!IsValid(ply:GetActiveWeapon()) || ply:GetActiveWeapon().GetMWCButtons == nil) then
        return buttonsPack
    end

    local buttons = ply:GetActiveWeapon():GetMWCButtons()

    buttonsPack[1] = buttons % 256
    buttons = math.floor(buttons / 256)
    buttonsPack[2] = buttons % 256
    buttons = math.floor(buttons / 256)
    buttonsPack[3] = buttons % 256
    buttons = math.floor(buttons / 256)
    buttonsPack[4] = buttons
    
    return buttonsPack
end

local function setPressTime(ply, time)
    if (!IsValid(ply:GetActiveWeapon()) || ply:GetActiveWeapon().SetMWCButtonPressTime == nil) then
        return
    end

    ply:GetActiveWeapon():SetMWCButtonPressTime(time)
end

local function getPressTime(ply)
    if (!IsValid(ply:GetActiveWeapon()) || ply:GetActiveWeapon().GetMWCButtonPressTime == nil) then
        return 0
    end

    return ply:GetActiveWeapon():GetMWCButtonPressTime()
end

local function getPressCallbacksResult(ply, bind)
    for _, callback in pairs(pressCallbacks) do
        if (callback(ply, bind) == false) then
            return false
        end
    end

    return true --can be pressed
end

local function fireDelegates(ply)
    local sortedBinds = {}

    for _, bindName in pairs(registeredBinds) do
        table.insert(sortedBinds, {bindName, ply:GetInfoNum(cvar(bindName), 0)})
    end
    
    table.sort(sortedBinds, function(a, b) return a[2] < b[2] end)

    local bindForDelegate = nil
    local dtDelay = ply:GetInfoNum("mwc_binds_doubletap_delay", 0.3)

    if (CurTime() > getPressTime(ply) + dtDelay * 2) then
        setPressTime(ply, 0)
    end

    for _, sortedBind in pairs(sortedBinds) do
        local bindName = sortedBind[1]
        local bDown = IsBindPressed(ply, bindName)

        if (bDown) then
            if (!getPressCallbacksResult(ply, bindName)) then
                continue
            end

            local unpackedInputs = GetUnpackedInputs(ply, bindName)

            if (unpackedInputs[1] != unpackedInputs[2]) then
                --we are not a double tap bind, go ahead
                bindForDelegate = bindName
            else
                if (getPressTime(ply) == 0) then --first press
                    setPressTime(ply, CurTime())
                    bindForDelegate = nil
                    --double taps by logic are sorted last, so ^ this ^ makes sure the single press binds
                    --on the same button do not get sent
                else
                    if (CurTime() <= getPressTime(ply) + dtDelay) then
                        bindForDelegate = bindName
                    end

                    setPressTime(ply, 0)
                end
            end
        end
    end

    if (bindForDelegate != nil) then
        for _, d in pairs(delegates) do
            d(ply, bindForDelegate)
        end
    end
end

function ButtonDown(ply, button)
    if (!IsButtonTakenByAnyBind(ply, button)) then
        return
    end

    local buttons = unpackButtons(ply)
    if table.HasValue(buttons, button) then
        return
    end

    for i, b in pairs(buttons) do
        if (b == 0) then
            buttons[i] = button
            break
        end
    end

    packButtons(ply, buttons)
    fireDelegates(ply)
end

function ButtonUp(ply, button)
    local buttons = unpackButtons(ply)

    for i, b in pairs(buttons) do
        if (b == button) then
            buttons[i] = 0
            break
        end
    end

    packButtons(ply, buttons)
    --fireDelegates(ply)
end

local function buttonInPacked(packed, key)
    if key == 0 or packed == 0 then return false end
    local b1 = packed % 256
    if b1 == key then return true end
    packed = math.floor(packed / 256)
    local b2 = packed % 256
    if b2 == key then return true end
    packed = math.floor(packed / 256)
    local b3 = packed % 256
    if b3 == key then return true end
    local b4 = math.floor(packed / 256)
    return b4 == key
end

function IsBindPressed(ply, bindName)
    --fork: another input holding the bind (the CoD controller's pad: hold breath, melee)
    local bindHooks = hook.GetTable().MWInput_BindHeld
    if bindHooks and next(bindHooks) ~= nil and hook.Run("MWInput_BindHeld", ply, bindName) == true then
        return true
    end

    local inputs = readPackedBindInt(ply, bindName)
    if inputs == 0 then return false end
    local k1 = math.floor(inputs / 65536) % 256
    local k2 = math.floor(inputs / 256) % 256
    if k1 == 0 and k2 == 0 then return false end

    local w = ply:GetActiveWeapon()
    if not IsValid(w) or w.GetMWCButtons == nil then return false end
    local buttons = w:GetMWCButtons()
    if buttons == 0 then return false end

    if k1 ~= 0 and not buttonInPacked(buttons, k1) then return false end
    if k2 ~= 0 and not buttonInPacked(buttons, k2) then return false end
    return true
end

function IsButtonTakenByAnyBind(ply, button)
    if button == 0 then return false end
    for i = 1, #registeredBinds do
        local inputs = readPackedBindInt(ply, registeredBinds[i])
        if inputs ~= 0 then
            local k1 = math.floor(inputs / 65536) % 256
            if k1 == button then return true end
            local k2 = math.floor(inputs / 256) % 256
            if k2 == button then return true end
        end
    end

    return false
end

if (CLIENT) then
    local cachedBindVal = {}
    local cachedBindStr = {}

    function GetBindKeyString(bindName)
        local packed = readPackedBindInt(LocalPlayer(), bindName)
        if cachedBindVal[bindName] == packed then
            return cachedBindStr[bindName]
        end

        cachedBindVal[bindName] = packed
        local k1 = math.floor(packed / 65536) % 256
        local k2 = math.floor(packed / 256) % 256
        if k1 == 0 then
            k1, k2 = k2, 0
        end
        if k1 == 0 then
            cachedBindStr[bindName] = nil
            return nil
        end

        local keyName1 = input.GetKeyName(k1)
        local key = keyName1 and language.GetPhrase(keyName1) or "?"
        if k2 ~= 0 then
            local keyName2 = input.GetKeyName(k2)
            key = key .. " + " .. (keyName2 and language.GetPhrase(keyName2) or "?")
        end

        cachedBindStr[bindName] = key
        return key
    end
end

--fork: a press of a bind from another input (the CoD controller's pad), the way a key bound to it presses it
function PressBind(ply, bindName)
    if (!getPressCallbacksResult(ply, bindName)) then
        return
    end

    for _, d in pairs(delegates) do
        d(ply, bindName)
    end
end

function AddDelegate(ind, func, callback)
    delegates[ind] = func
    pressCallbacks[ind] = callback
end