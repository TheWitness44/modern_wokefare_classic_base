AddCSLuaFile()

include("shared.lua")

MWC_STENCIL_REFVALUE = 69

CreateClientConVar("mgbase_rig", "chands", true, false, "Change first person arms rig.")
CreateClientConVar("mgbase_rig_skin", "0", true, false, "Change first person arms rig skin.", 0)
CreateClientConVar("mgbase_gloves", "", true, false, "Change first person arms gloves.")
CreateClientConVar("mgbase_gloves_skin", "0", true, false, "Change first person arms gloves.", 0)
CreateClientConVar("mgbase_tacsprint", "1", true, true, "Tac-Sprint input type.", 0, 2)
CreateClientConVar("mgbase_toggleaim", "0", true, true, "Hold to aim.", 0, 1)
CreateClientConVar("mgbase_autoreload", "1", true, true, "Toggle auto reload.", 0, 1)
CreateClientConVar("mgbase_aimassist", "1", true, true, "Toggle aim assist.", 0, 1)
CreateClientConVar("mgbase_manualrechamber", "0", true, true, "Toggle manual rechambering.", 0, 1)
CreateClientConVar("mgbase_underbarrelswitch", "1", true, true, "Remember underbarrels.", 0, 1)
CreateClientConVar("mgbase_save_firemode", "0", true, true, "Remember each weapon's firemode choice across deaths.", 0, 1)
CreateClientConVar("mgbase_fx_blur", "0", true, false, "Toggle first person blur.", 0, 1)
CreateClientConVar("mgbase_fx_laser_weaponcolor", "0", true, false, "Toggle sandbox weapon color usage for lasers.", 0, 1)
CreateClientConVar("mgbase_fx_vmfov", "1", true, false, "Change viewmodel FOV.", 0.1, 2)
CreateClientConVar("mgbase_fx_vmfov_ads", "1", true, false, "Change viewmodel FOV (only when aiming).", 0.1, 2)
CreateClientConVar("mgbase_fx_vmposx", "0", true, false, "Change viewmodel position.", -5, 5)
CreateClientConVar("mgbase_fx_vmposy", "0", true, false, "Change viewmodel position.", -5, 5)
CreateClientConVar("mgbase_fx_vmposz", "0", true, false, "Change viewmodel position.", -5, 5)
CreateClientConVar("mgbase_fx_debris", "1", true, false, "Toggle debris spawn from explosions.")
CreateClientConVar("mgbase_hud_xhaircolor", "255 255 255", true, false, "Crosshair color.")
CreateClientConVar("mgbase_hud_xhair", "2", true, false, "Ghosts crosshair: 0 off, 1 follows aim, 2 screen center. Both enabled modes show spread.", 0, 2)
CreateClientConVar("mgbase_hud_xhairdot", "1", true, false, "Toggle the hip-fire center dot.", 0, 1)
CreateClientConVar("mgbase_hud_firemode", "1", true, false, "Toggle firemode HUD.", 0, 1)
CreateClientConVar("mgbase_hud_controls", "1", true, false, "Toggle control tips.", 0, 1)
CreateClientConVar("mgbase_debug_freeview", "0", false, false, "Toggle debug free view.", 0, 1)
CreateClientConVar("mgbase_debug_crosshair", "0", true, false, "Toggle debug crosshair for ironsights.", 0, 1)
CreateClientConVar("mgbase_debug_vmrender", "1", true, false, "Toggle viewmodel render.", 0, 1)
CreateClientConVar("mgbase_debug_wmrender", "1", true, false, "Toggle worldmodel render.", 0, 1)
CreateClientConVar("mgbase_presetspawnmethod", "0", true, false, "Spawn preset method: 0 = none, 1 = selected, 2 = random, 3 = random default, 4 = random favorite")
CreateClientConVar("mgbase_sensitivity_ads", "1", true, true, "Sensitivity in ADS.", 0.01, 5)
CreateClientConVar("mgbase_sensitivity_tacstance", "1", true, true, "Sensitivity in Tac-Stance.", 0.01, 5)

list.Set( "ContentCategoryIcons", "Modern Warfare", "vgui/mw_logo.png" )

concommand.Add("mgbase_generatepreset", function(p, c, args)
    local w = p:GetActiveWeapon()

    if (args[1] == nil) then
        print("Missing name! Type a name in quotes (eg. \"The Gun\")")
        return
    end

    if (IsValid(w) && weapons.IsBasedOn(w:GetClass(), "mwc_base")) then
        local attachmentList = ""

        for _, a in pairs(w:GetAllAttachmentsInUse()) do
            if (a.Index > 1) then
                attachmentList = attachmentList..", \""..a.ClassName.."\""
            end
        end

        attachmentList = string.sub(attachmentList, 3)

        local finalPrint = "PRESET.SWEP = \""..w:GetClass().."\"\n"
        finalPrint = finalPrint.."PRESET.Name = \""..args[1].."\"\n"
        finalPrint = finalPrint.."PRESET.Attachments = {"..attachmentList.."}"

        print("Here's your preset (copied to clipboard already)")
        print("Remember to put this in lua/weapons/mwc_base/modules/presets")
        print("From there, create a .lua file with any name you want and paste the contents in there")
        print("=================")
        print(finalPrint)
        SetClipboardText(finalPrint)
    end
end)

concommand.Add("mgbase_printtaskhierarchy", function(p, c, args)
    local w = p:GetActiveWeapon()

    if (!weapons.IsBasedOn(w:GetClass(), "mwc_base")) then
        return
    end

    local hierarchy = {}

    for _, task in pairs(w.Tasks) do
        hierarchy[task.Priority] = hierarchy[task.Priority] || {}
        table.insert(hierarchy[task.Priority], task.Name)
    end

    PrintTable(hierarchy)
end)

concommand.Add("mgbase_printflags", function(p, c, args)
    local w = p:GetActiveWeapon()

    if (!weapons.IsBasedOn(w:GetClass(), "mwc_base")) then
        return
    end

    PrintTable(w.NetworkedFlags)
    print(table.Count(w.NetworkedFlags) .. " flags")
end)

net.Receive("mwc_tpanim", function()
    local slot = net.ReadUInt(2)
    local anim = net.ReadInt(12)
    local ply = net.ReadEntity()

    if (ply == NULL) then
        return
    end

    ply:AnimRestartGesture(slot, anim, true)
end)

--fork: sprint loop for the ported CoD viewmodels (SWEP.ClassicSprintLoop). They have a real sprint_loop sequence
--instead of MW19's sprint_loop pose parameter, so the loop is replayed here while sprinting, and while running with
--the gun lowered (the Lower task stays active, so running is read from the velocity). A lowered gun that stops running
--settles back into the held lowered pose (sprint_in's last frame, where the loop starts) at the end of its stride.
local SPRINT_LOOP_IN = {
    Sprint_Loop = "Sprint_In",
    Super_Sprint_Loop = "Super_Sprint_In",
    Underbarrel_Sprint_Loop = "Underbarrel_Sprint_In"
}
local SPRINT_ANIMATIONS = {
    Sprint_In = true, Super_Sprint_In = true, Underbarrel_Sprint_In = true,
    Sprint_Loop = true, Super_Sprint_Loop = true, Underbarrel_Sprint_Loop = true
}
local STRIDE_END = 0.95
local STUDIO_LOOPING = 0x0001

local function sprintLoopAnimation(w)
    if (w:HasFlag("UsingUnderbarrel") && w:GetAnimation("Underbarrel_Sprint_Loop")) then
        return "Underbarrel_Sprint_Loop"
    end

    return w:HasFlag("SuperSprint") && "Super_Sprint_Loop" || "Sprint_Loop"
end

--a looping sequence wraps on its own: restarting it at STRIDE_END cut the last frames off every stride, a hitch each
--loop (USER 2026-10-26, the Widowmaker's 64-frame IW7 loop)
local function sequenceLoops(vm)
    local info = vm:GetSequenceInfo(vm:GetSequence())
    return info != nil && bit.band(info.flags, STUDIO_LOOPING) != 0
end

local function playingAnimation(w, vm, name)
    local anim = w:GetAnimation(name)
    if (!anim || !anim.Sequences) then return false end

    local playing = vm:GetSequenceName(vm:GetSequence())
    for _, sequence in ipairs(anim.Sequences) do
        if (sequence == playing) then return true end
    end

    return false
end

--the viewmodel records the translated name of what it plays, and some guns rename their sprint clips (mg_rpr_evo's AR
--mode: Sprint_In -> Sprint_In_AR), so map it back
local function sprintAnimationName(w, current)
    if (SPRINT_ANIMATIONS[current]) then return current end

    for name in pairs(SPRINT_ANIMATIONS) do
        if (w:GetTranslatedAnimIndex(name) == current) then return name end
    end
end

hook.Add("Think", "mgbase_classic_sprint_loop", function()
    local ply = LocalPlayer()
    if (!IsValid(ply)) then return end

    local w = ply:GetActiveWeapon()
    if (!IsValid(w) || !w.ClassicSprintLoop || !w.HasFlag) then return end

    local vm = w:GetViewModel()
    if (!IsValid(vm)) then return end

    local current = sprintAnimationName(w, vm.m_LastSequenceIndex || "")
    if (!current) then
        vm.m_SprintLoopCycle = nil
        return
    end

    local lowered = w:HasFlag("Lowered")
    local sprinting = w:HasFlag("Sprinting")
        || lowered && ply:GetVelocity():Length2D() > (ply:GetWalkSpeed() + ply:GetRunSpeed()) * 0.5

    --a stride ends where a looping sequence wraps back to the start, or at the end of one that doesn't loop
    local cycle = vm:GetCycle()
    local last = vm.m_SprintLoopCycle || cycle
    vm.m_SprintLoopCycle = cycle
    local loops = sequenceLoops(vm)
    local strideEnd = cycle < last - 0.5 || !loops && cycle >= STRIDE_END

    if (sprinting) then
        local loop = sprintLoopAnimation(w)

        --a looping clip already on the wanted loop plays on (the tac sprint's Super_Sprint_Loop is the same clip)
        if (strideEnd && !(loops && playingAnimation(w, vm, loop))) then
            vm:PlayAnimation(loop, true)
            vm.m_SprintLoopCycle = 0
        end
    elseif (lowered && SPRINT_LOOP_IN[current] && strideEnd) then
        local anim = w:GetAnimation(SPRINT_LOOP_IN[current])

        if (anim && anim.Sequences) then
            vm:PlaySequence(anim.Sequences[1], 0, 1)
            vm.m_LastSequenceIndex = SPRINT_LOOP_IN[current]
            vm.m_SprintLoopCycle = nil
        end
    end
end)
