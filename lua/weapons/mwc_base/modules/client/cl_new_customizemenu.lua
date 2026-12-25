AddCSLuaFile()
require("mwc_ghosts_attachments")
require("mwc_weapon_stats")
require("mwc_ghosts_ui")

if (SERVER) then
    return
end

require("mwc_utils")

--fork: Ghosts' menu art (mwc_ghosts_ui) in place of MW Base's glows and outlines; the layout is MW Base's
local skin = mwc_ghosts_ui
--fork: room for MW2's Bank Gothic (cl_hud fonts), which is far wider than the fonts this layout was sized for
local SLOT_BUTTON_WIDTH, POPUP_WIDTH, SPAWN_METHOD_WIDTH = 260, 520, 260

--fork: Call of Duty: Ghosts Create-a-Class UI sounds (CoD.SFX + Ghosts pitches, scaled for GMod 2D UI)
local function playUISound(spec)
    ---@diagnostic disable-next-line: param-type-mismatch
    EmitSound(spec[1], vector_origin, -2, CHAN_AUTO, spec[2], 0, 0, spec[3])
end

local openSound = {"mwc/ghosts_sfx/ui/ui_screen_change.wav", 0.85, 100}
local detachSound = {"mwc/ghosts_sfx/ui/ui_mp_ability_deselect.wav", 0.85, 100}
local attachSound = {"mwc/ghosts_sfx/ui/ui_select_confirm.wav", 1.0, 100}
local closeAttachmentsSound = {"mwc/ghosts_sfx/ui/ui_select_back.wav", 1.0, 120}
local closeSound = closeAttachmentsSound
local scrollSound = {"mwc/ghosts_sfx/ui/ui_slide_adjust.wav", 0.65, 80}
local optionAdjustSound = {"mwc/ghosts_sfx/ui/ui_other_adjust.wav", 0.85, 100}
local hoverSound = {"mwc/ghosts_sfx/ui/ui_hilite.wav", 0.70, 100}
local hoverSubmenuSound = {"mwc/ghosts_sfx/ui/ui_hilite_submenu.wav", 1.0, 100}
local selectCategorySound = attachSound
local presetSound = attachSound
local savePresetSound = {"mwc/ghosts_sfx/ui/ui_mp_ability_select.wav", 0.85, 100}
local removePresetSound = detachSound
local resetSound = detachSound
local randomSound = {"mwc/ghosts_sfx/ui/ui_points_spent.wav", 0.85, 100}
local favoriteSound = {"mwc/ghosts_sfx/ui/ui_mp_package_select.wav", 0.85, 100}
local denySound = {"mwc/ghosts_sfx/ui/ui_screen_adjust_deny.wav", 0.60, 100}
local unfavoriteSound = {"mwc/ghosts_sfx/ui/ui_mp_package_deselect.wav", 0.85, 100}
local blurMaterial = Material("mwc/ui/customize/blur")
local removeAttachmentMaterial = Material("mwc/ui/customize/removeattachment")
local removePresetMaterial = Material("mwc/ui/customize/removenew")
local closeAttachmentsMaterial = Material("mwc/ui/customize/closeattachments")
local rightClickMaterial = Material("mwc/ui/customize/rightclick")
local presetsMaterial = Material("mwc/ui/customize/presets")
local defaultPresetMaterial = Material("mwc/ui/customize/defaultpreset")
local addPresetMaterial = Material("mwc/ui/customize/addpreset")
local resetMaterial = Material("mwc/ui/customize/clear")
local randomMaterial = Material("mwc/ui/customize/random")

local whiteColor = Color(255, 255, 255, 200)
local greyColor = Color(255, 255, 255, 150)
local shadowColor = Color(0, 0, 0, 20)
local errorColor = Color(skin.Colors.Red.r, skin.Colors.Red.g, skin.Colors.Red.b, 255)
local greenColor = Color(140, 198, 109, 255)
local redColor = Color(169, 63, 44, 255)
local yellowColor = Color(skin.Colors.Yellow.r, skin.Colors.Yellow.g, skin.Colors.Yellow.b, 150)
local blueColor = Color(121, 217, 255, 150)
local textColor1 = Color(89, 121, 133, 255)
local textColor2 = Color(52, 91, 120, 255)

--opening the menu if no mwc_customize bind (context menu)

local function closeCustomizationMenu()
    if (!IsValid(MWC_CUSTOMIZEMENU)) then
        return
    end

    gui.EnableScreenClicker(false)
    playUISound(closeSound)
    
    if (IsValid(MWC_CUSTOMIZEMENU)) then
        MWC_CUSTOMIZEMENU:Remove()
    end
end

local function validWeapon(weapon)
    return IsValid(weapon) && weapon:GetOwner() == LocalPlayer() && weapon:HasFlag("Customizing")
end

--removing panel if already there (reload code)
if IsValid(MWC_CUSTOMIZEMENU) then
    MWC_CUSTOMIZEMENU:Remove()
end

MWC_CUSTOMIZEMENU = nil

local function makeCloseButton(panel, panelToClose)
    local closeButton = vgui.Create("DButton", panel)
    closeButton:Dock(RIGHT)
    closeButton:SetSize(40, 40)
    closeButton:SetText("")
    
    closeButton.HoverDelta = 0
    closeButton.bWasHovered = false
    --fork: a Ghosts tile, the cross dark on its focus fill
    function closeButton:Paint(w, h)
        if self:IsHovered() then
            if !self.bWasHovered then playUISound(hoverSubmenuSound) end
            self.bWasHovered = true
        else
            self.bWasHovered = false
        end
        self.HoverDelta = math.Approach(self.HoverDelta, self:IsHovered() && 1 || 0, math.min(10 * RealFrameTime(), 0.1))
        skin.DrawTile(0, 0, w, h, self.HoverDelta)

        local color = skin.TextColor(self.HoverDelta, whiteColor)
        surface.SetMaterial(closeAttachmentsMaterial)
        surface.SetDrawColor(color.r, color.g, color.b, self:IsDown() && color.a * 0.5 || color.a)
        surface.DrawTexturedRect(8, 8, w - 16, h - 16)
    end
    
    function closeButton:DoClick()
        playUISound(closeAttachmentsSound)
        panelToClose:Remove()
    end
    
    return closeButton
end

local function createRightButtonControl(panel, name)
    if IsValid(panel.controls) then return end

    local xOffset = -25
    local ml, mt, mr, mb = panel:GetDockMargin()
    local posx, posy = panel:LocalToScreen(panel:GetX(), panel:GetY())
    posy = posy - mt
    posx = posx - 150

    panel.controls = vgui.Create("DPanel")
    panel.controls:SetPos(posx, posy)
    panel.controls:SetSize(150, panel:GetTall())
    panel.controls:NoClipping(true)
    panel.controls:SetMouseInputEnabled(false)
    panel.controls.parent = panel

    function panel.controls:Think()
        if !IsValid(self.parent) then
            self:Remove()
        end
        xOffset = math.Approach(xOffset, 0, 250 * RealFrameTime())
    end

    function panel.controls:Paint(w, h)
        --fork: Ghosts' dark fade, out from the button
        skin.DrawBacking(0, h * 0.2, w, h * 0.6, 180, true)

        surface.SetDrawColor(whiteColor.r, whiteColor.g, whiteColor.b, whiteColor.a)
        surface.SetMaterial(rightClickMaterial)
        surface.DrawTexturedRect(w - 32 + xOffset, h * 0.5 - 15, 20, 30)
        
        draw.SimpleText(name, "mwc_control", w - 42 + xOffset, h * 0.5, whiteColor, TEXT_ALIGN_RIGHT, TEXT_ALIGN_CENTER)
    end
end

local function removeButtonControls(panel)
    if IsValid(panel.controls) then
        panel.controls:Remove()
    end
end

local function makeScrollBar(panel, dock)
    local scroll = vgui.Create("DScrollPanel", panel)
    scroll:Dock(FILL)
    
    local sbar = scroll:GetVBar()
    sbar:Dock(dock)
    sbar.LastScrollValue = sbar:GetOffset()
    skin.SkinScrollBar(sbar)
    function sbar:Think()
        if (self:GetOffset() != self.LastScrollValue && math.abs(self:GetOffset() - self.LastScrollValue) > 10) then
            playUISound(scrollSound)
            self.LastScrollValue = self:GetOffset()
        end
    end

    return scroll
end

local function makePopupMenu()
    local background = vgui.Create("DButton", MWC_CUSTOMIZEMENU)
    background:SetPos(0, 0)
    background:SetSize(ScrW(), ScrH())
    background:SetText("")
    background:Center()
    background:SetCursor("arrow")
    
    function background:Think()
        if (LocalPlayer():KeyDown(IN_USE)) then
            self:Remove()
        end
    end
    
    function background:Paint(width, height)
        Derma_DrawBackgroundBlur(self, self.m_fCreateTime)
        --fork: Ghosts' dimming in place of the cursor glow
        skin.DrawScreenDim(width, height)
    end
    
    function background:DoClick()
        playUISound(closeAttachmentsSound)
        self:Remove()
    end
    
    return background
end

local function createUtilityButton(parent, icon, text)
    local button = vgui.Create("DButton", parent)
    button:SetText("")
    button.HoverDelta = 0
    button.ClickDelta = 0
    button.bWasHovered = false
    function button:Paint(width, height)
        if (self:IsHovered()) then
            self.HoverDelta = math.Approach(self.HoverDelta, 1, math.min(10 * RealFrameTime(), 0.1))
            
            if (!self.bWasHovered) then
                playUISound(hoverSubmenuSound)
            end
            
            self.bWasHovered = true
        else
            self.HoverDelta = math.Approach(self.HoverDelta, 0, math.min(10 * RealFrameTime(), 0.1))
            self.bWasHovered = false
        end
        
        if (self:IsDown()) then
            self.ClickDelta = math.Approach(self.ClickDelta, 1, math.min(10 * RealFrameTime(), 0.1))
        else
            self.ClickDelta = math.Approach(self.ClickDelta, 0, math.min(10 * RealFrameTime(), 0.1))
        end
        
        --fork: a Ghosts tile; the icon and text go dark on its focus fill
        skin.DrawTile(0, 0, width, height, self.HoverDelta, self.ClickDelta)
        local currentColor = skin.TextColor(self.HoverDelta, whiteColor)

        --icon
        if (icon != nil) then
            surface.SetDrawColor(currentColor.r, currentColor.g, currentColor.b, Lerp(self.HoverDelta, 150, 255))
            surface.SetMaterial(icon)
            surface.DrawTexturedRect(10, 10, width - 20, height - 20)
        end
        
        if (text != nil && text != "") then
            draw.SimpleText(text, "mwc_utilityButton", width * 0.5, height * 0.5, currentColor, TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)
        end
    end
    
    return button
end

local function closePresetInfo(panel)
    if (!IsValid(panel.hover)) then
        return
    end
    
    panel.hover:Remove()
end

local function openPresetInfo(panel, preset)
    if (preset == nil || preset.Attachments == nil) then
        return
    end
    
    local atts = {}

    for _, attClass in pairs(preset.Attachments) do
        if (MWC_ATTS[attClass] != nil) then
            table.insert(atts, attClass)
        end
    end

    if !IsValid(panel.hover) then
        panel.hover = vgui.Create("DPanel")
        panel.hover.parent = panel
        local x, y = panel:LocalToScreen(panel:GetPos())
        panel.hover:SetPos(ScrW(), ScrH())
        panel.hover:SetSize(400, 50 * (#atts + 1))
        panel.hover:SetMouseInputEnabled(false)
        panel.hover:NoClipping(true)

        function panel.hover:Think()
            if (!IsValid(self.parent)) then
                self:Remove()
                return
            end
            
            self:SetPos(math.Clamp(gui.MouseX() + 30, 0, ScrW() - self:GetWide()), math.Clamp(gui.MouseY() + 30, 0, ScrH() - self:GetTall()))
        end

        function panel.hover:Paint(w, h)
        end

        function panel.hover:PaintOver(w, h)
            --fork: Ghosts' corner mark
            skin.DrawCorner(-6, -6)
        end
        
        local attsGrid = vgui.Create("DGrid", panel.hover)
        attsGrid:SetPos(0, 0)
        attsGrid:SetCols(1)
        attsGrid:SetColWide(panel.hover:GetWide())
        attsGrid:SetRowHeight(50)
        attsGrid:Dock(FILL)
        
        for i, attachmentClass in pairs(atts) do
            local attPanel = vgui.Create("DPanel")
            attPanel:SetSize(attsGrid:GetColWide(), attsGrid:GetRowHeight())

            function attPanel:Paint(w, h)
                --fork: Ghosts' dark fade behind the row
                skin.DrawBacking(0, 3, w, h - 6, 200)

                local attachment = MWC_ATTS[attachmentClass]
                local attColor = attachment.UIColor || whiteColor

                surface.SetDrawColor(attColor.r, attColor.g, attColor.b, 255)
                surface.SetMaterial(attachment.Icon)
                mwc_ghosts_attachments.DrawIcon(attachment.Icon, 8, h * 0.5 - 17, 35, 35)
                
                draw.SimpleText(attachment.Name, "mwc_stat", 60, h * 0.5, attColor, TEXT_ALIGN_LEFT, TEXT_ALIGN_CENTER)
                local c = Color(attColor.r, attColor.g, attColor.b, attColor.a * 0.5)
                draw.SimpleText(attachment.Name, "mwc_statPositive", 60, h * 0.5, c, TEXT_ALIGN_LEFT, TEXT_ALIGN_CENTER)
            end
            
            attsGrid:AddItem(attPanel)
        end
    end
end

local function createPresetPanel(preset, wepclass)
    --panel to hold button
    local presetPanel = vgui.Create("DPanel")
    function presetPanel:Paint(w, h)
    end
    
    local but = vgui.Create("DButton", presetPanel)
    but:SetText("")
    but:Dock(FILL)
    but:DockMargin(0, 5, 0, 5)
    but.HoverDelta = 0
    but.ClickDelta = 0
    but.bWasHovered = false
    but.FavoriteDelta = 0
    but.bWasFavorite = preset != nil && mwc_utils.IsAssetFavorite(wepclass, preset.ClassName) || false
    
    function but:IsAllowed()
        return true
    end

    function but:Paint(width, height)
        if self:IsHovered() then
            self.HoverDelta = math.Approach(self.HoverDelta, 1, math.min(10 * RealFrameTime(), 0.1))
            
            if !self.bWasHovered then
                playUISound(hoverSubmenuSound)
            end
            
            self.bWasHovered = true
        else
            self.HoverDelta = math.Approach(self.HoverDelta, 0, math.min(10 * RealFrameTime(), 0.1))
            self.bWasHovered = false
        end
        
        if self:IsDown() then
            self.ClickDelta = math.Approach(self.ClickDelta, 1, math.min(10 * RealFrameTime(), 0.1))
        else
            self.ClickDelta = math.Approach(self.ClickDelta, 0, math.min(10 * RealFrameTime(), 0.1))
        end

        self.FavoriteDelta = math.Approach(self.FavoriteDelta, 0, math.min(3 * RealFrameTime(), 0.3))
        
        local bAllowed = self:IsAllowed()
        --fork: Ghosts' list button, locked when it can't be used; the text goes dark on its focus fill
        skin.DrawButton(0, 0, width, height, self.HoverDelta, !bAllowed, self.ClickDelta)
        local currentColor = bAllowed && skin.TextColor(self.HoverDelta, whiteColor) || errorColor

        --preset name
            
        if self.FavoriteDelta > 0 then
            surface.SetDrawColor(yellowColor.r, yellowColor.g, yellowColor.b, yellowColor.a * self.FavoriteDelta)
            self:DrawFilledRect()
        end

        if preset == nil then return end

        local hoverColor = Color(currentColor.r, currentColor.g, currentColor.b, currentColor.a * self.HoverDelta)
        draw.SimpleText(preset.Name, "mwc_attSlotAttachmentInUse:hover", width * 0.5 - 2, height * 0.5, hoverColor, TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)
        draw.SimpleText(preset.Name, "mwc_attSlotAttachmentInUse", width * 0.5 - 2, height * 0.5, currentColor, TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER, 2, shadowColor)

        if !preset._bUserGenerated then
            surface.SetDrawColor(255, 255, 255, Lerp(self.HoverDelta, 5, 50))
            surface.SetMaterial(defaultPresetMaterial)
            surface.DrawTexturedRect(width * 0.5 - 25, height * 0.5 - 20, 50, 40)
        end

        local bFav = mwc_utils.IsAssetFavorite(wepclass, preset.ClassName)

        if bFav != self.bWasFavorite then
            self.FavoriteDelta = bFav && 1 || 0
            self.bWasFavorite = bFav
        end

        --fork: Ghosts' yellow diamond marks a favourite
        if bFav then
            skin.DrawDiamond(2, 2, 16)
        end

        if mwc_utils.GetSelectedPreset and mwc_utils.GetSelectedPreset(wepclass) == preset.ClassName then
            surface.SetDrawColor(yellowColor.r, yellowColor.g, yellowColor.b, 220)
            surface.DrawRect(0, 0, 4, height)
            draw.SimpleText(MWCLTL.Get("CuzMenu_Method_Selected") or "SELECTED", "mwc_presetSpawnMethod_child", 12, height - 12, yellowColor, TEXT_ALIGN_LEFT, TEXT_ALIGN_CENTER)
        end
    end

    function but:PaintOver(width, height)
    end

    function but:Think()
        if self:IsHovered() then
            openPresetInfo(self, preset)
            if preset != nil then
                createRightButtonControl(self, MWCLTL.Get("CuzMenu_Nom_Text1"))
            end
        else
            closePresetInfo(self)
            removeButtonControls(self)
        end
    end

    return presetPanel, but
end

local function openPresetsMenu(weapon)
    local background = makePopupMenu()
    local presets = mwc_utils.GetPresetsForSWEP(weapon:GetClass())

    table.sort(presets, function(a, b)
        local aFav = mwc_utils.IsAssetFavorite(weapon:GetClass(), a.ClassName)
        local bFav = mwc_utils.IsAssetFavorite(weapon:GetClass(), b.ClassName)

        if (!aFav && bFav) then
            return false
        elseif (aFav && !bFav) then
            return true
        elseif ((aFav && bFav) || (!aFav && !bFav)) then
            if (!a._bUserGenerated && b._bUserGenerated) then
                return true
            elseif (a._bUserGenerated && !b._bUserGenerated) then
                return false
            elseif ((a._bUserGenerated && b._bUserGenerated) || (!a._bUserGenerated && !b._bUserGenerated)) then
                return a.Name < b.Name
            end
        end
    end)
    
    local menu = vgui.Create("DPanel", background)
    menu:SetSize(POPUP_WIDTH, ScrH() * 0.6)
    menu:Center() 
    
    local x,y = menu:GetPos()
    menu:SetPos(x, ScrH())
    menu:MoveTo(x, y, 0.1, 0, -1)
    
    function menu:Paint(width, height)
    end
    
    local headerPanel = vgui.Create("DPanel", menu)
    headerPanel:SetText("")
    headerPanel:Dock(TOP)
    headerPanel:SetSize(0, 40)
    headerPanel:DockMargin(20, 0, 20, 10)
    function headerPanel:Paint(w, h)
        --fork: on a Ghosts title strip
        skin.DrawTitleBar(0, 0, w, h)
        draw.SimpleText(MWCLTL.Get("CuzMenu_Nom_Text2"), "mwc_attSlotMenu", 12, h * 0.5, whiteColor, TEXT_ALIGN_LEFT, TEXT_ALIGN_CENTER)
    end
    
    makeCloseButton(headerPanel, background)
    
    --ADD PRESET
    local addPresetPanel, addBut = createPresetPanel(nil, nil)
    addPresetPanel:SetParent(menu)
    addPresetPanel:SetSize(0, 80)
    addPresetPanel:SetPos(20, 40)
    addPresetPanel:DockMargin(20, 0, 20, 0)
    addPresetPanel:Dock(TOP)
    
    function addBut:IsAllowed()
        if (!validWeapon(weapon)) then
            return
        end
        
        for _, att in pairs(weapon:GetAllAttachmentsInUse()) do
            if (att.Index > 1) then
                return true
            end
        end
        
        return false
    end
    
    local presetInputRequirement = vgui.Create("EditablePanel", addBut)
    presetInputRequirement:Dock(FILL)
    presetInputRequirement:SetVisible(false)
    --fork: a dark Ghosts field behind the name, whatever the button's focus
    function presetInputRequirement:Paint(w, h)
        skin.DrawField(0, 5, w, h - 10)
    end
    
    function presetInputRequirement:Think()
        local x, y = addBut:LocalToScreen(addBut:GetX(), addBut:GetY())
        self:SetPos(x, y - 5) --stupid fucking workaround because of SILENCE
    end
    
    local presetInput = vgui.Create("DTextEntry", presetInputRequirement)
    presetInput:Dock(FILL)
    presetInput:DockMargin(10, 0, 10, 0)
    presetInput:SetTabbingDisabled(true)
    presetInput:SetPaintBackground(false)
    presetInput:SetMultiline(false)
    presetInput:SetFont("mwc_attSlotAttachmentInUse")
    presetInput:SetCursorColor(Color(255, 255, 255, 255))
    presetInput:SetPlaceholderText(MWCLTL.Get("CuzMenu_Nom_Text3"))
    presetInput:SetEditable(true)
    presetInput:SetTextColor(whiteColor)
    
    function presetInput:AllowInput(char)
        return #self:GetText() >= 32
    end
    
    function presetInput:OnLoseFocus()
        self:GetParent():SetVisible(false)
        self:SetText("")
    end
    
    function presetInput:OnEnter()
        local atts = {}
        
        for slot, att in pairs(weapon:GetAllAttachmentsInUse()) do
            if (att.Index > 1) then
                atts[#atts + 1] = att.ClassName
            end
        end
        
        mwc_utils.SavePreset(weapon:GetClass(), self:GetText(), atts)
        playUISound(savePresetSound)
        background:Remove()
        openPresetsMenu(weapon)
    end

    local oldPaint = addBut.Paint
    function addBut:Paint(width, height)
        oldPaint(self, width, height)
        
        local bAllowed = self:IsAllowed()
        local currentColor = bAllowed && skin.TextColor(self.HoverDelta, whiteColor) || errorColor

        --icon
        if (!presetInputRequirement:IsVisible()) then
            surface.SetDrawColor(currentColor.r, currentColor.g, currentColor.b, Lerp(self.HoverDelta, 150, 255))
            surface.SetMaterial(addPresetMaterial)
            surface.DrawTexturedRect(width * 0.5 - 20, 15, 40, 40)
        end
    end
    
    function addBut:DoClick()
        if (!self:IsAllowed()) then
            playUISound(denySound)
            return
        end
        
        playUISound(selectCategorySound)
        presetInputRequirement:SetVisible(true)
        presetInputRequirement:MakePopup()
        presetInput:RequestFocus()
    end
    
    --DIVIDER BETWEEN ADD PRESET AND PRESETS
    local divider = vgui.Create("DPanel", menu)
    divider:SetSize(0, 2)
    divider:Dock(TOP)
    divider:DockMargin(20, 5, 20, 5)
    function divider:Paint(w, h)
        skin.DrawDivider(0, 0, w)
    end
    
    local scroll = makeScrollBar(menu, RIGHT)
    
    local presetsGrid = vgui.Create("DGrid", scroll)
    presetsGrid:SetPos(0, 0)
    presetsGrid:SetCols(1)
    presetsGrid:SetColWide(menu:GetWide())
    presetsGrid:SetRowHeight(80)
    presetsGrid:Dock(FILL)
    presetsGrid:DockMargin(20, 0, 0, 0)
     
    for _, preset in pairs(presets) do
        local presetPanel, but = createPresetPanel(preset, weapon:GetClass())
        presetPanel:SetSize(presetsGrid:GetColWide() * 0.9, presetsGrid:GetRowHeight())

        function but:DoRightClick()
            if (!mwc_utils.IsAssetFavorite(weapon:GetClass(), preset.ClassName)) then
                mwc_utils.FavoriteAsset(weapon:GetClass(), preset.ClassName)
                playUISound(favoriteSound)
            else
                mwc_utils.UnfavoriteAsset(weapon:GetClass(), preset.ClassName)
                playUISound(unfavoriteSound)
            end
        end
            
        function but:DoClick()
            if (!self:IsAllowed()) then
                playUISound(denySound)
                return
            end

            local swepClass = weapon:GetClass()
            if mwc_utils.GetSelectedPreset and mwc_utils.SetSelectedPreset and mwc_utils.GetSelectedPreset(swepClass) ~= preset.ClassName then
                mwc_utils.SetSelectedPreset(swepClass, preset.ClassName)
                playUISound(favoriteSound)
                return
            end

            mwc_utils.LoadPreset(weapon, preset)
            
            playUISound(presetSound)

            if (preset.UISound != nil) then
                surface.PlaySound(preset.UISound)
            end
            
            background:Remove()
        end

        if (preset._bUserGenerated) then
            local removeButton = vgui.Create("DButton", but)
            removeButton:SetSize(24, 24)
            removeButton:SetPos(presetPanel:GetWide() - 38, 5)
            removeButton:SetText("")
            removeButton.HoverDelta = 0
            removeButton.ClickDelta = 0
            removeButton.bWasHovered = false

            function removeButton:DoClick()
                mwc_utils.RemovePreset(preset.ClassName)
                background:Remove()
                playUISound(removePresetSound)
                openPresetsMenu(weapon)
            end

            function removeButton:Paint(w, h)
                if (self:IsHovered()) then
                    self.HoverDelta = math.Approach(self.HoverDelta, 1, math.min(10 * RealFrameTime(), 0.1))
                    
                    if (!self.bWasHovered) then
                        playUISound(hoverSubmenuSound)
                    end
                    
                    self.bWasHovered = true
                else
                    self.HoverDelta = math.Approach(self.HoverDelta, 0, math.min(10 * RealFrameTime(), 0.1))
                    self.bWasHovered = false
                end
                
                if (self:IsDown()) then
                    self.ClickDelta = math.Approach(self.ClickDelta, 1, math.min(10 * RealFrameTime(), 0.1))
                else
                    self.ClickDelta = math.Approach(self.ClickDelta, 0, math.min(10 * RealFrameTime(), 0.1))
                end

                surface.SetMaterial(removePresetMaterial)
                surface.SetDrawColor(redColor.r, redColor.g, redColor.b, Lerp(self.HoverDelta * 0.25 + self.ClickDelta * 0.75, redColor.a * 0.1, redColor.a))
                self:DrawTexturedRect()
            end
        end
        
        presetsGrid:AddItem(presetPanel)
    end

    --SPAWN METHOD
    local presetSpawnPanel = vgui.Create("DPanel", menu)
    presetSpawnPanel:Dock(BOTTOM)
    presetSpawnPanel:SetSize(0, 50)
    presetSpawnPanel:DockMargin(0, 10, 0, 0)
    function presetSpawnPanel:Paint(w, h)
    end

    local options = {
        [0] = MWCLTL.Get("CuzMenu_Method_Text1"),
        [1] = MWCLTL.Get("CuzMenu_Method_Selected") or "SELECTED",
        [2] = MWCLTL.Get("CuzMenu_Method_Text2"),
        [3] = MWCLTL.Get("CuzMenu_Method_Text3"),
        [4] = MWCLTL.Get("CuzMenu_Method_Text4")
    }
    local method = math.Clamp(GetConVar("mwc_presetspawnmethod"):GetInt(), 0, 4)

    local presetSpawnLabel = vgui.Create("DLabel", presetSpawnPanel)
    presetSpawnLabel:Dock(LEFT)
    presetSpawnLabel:DockMargin(20, 5, 0, 5)
    presetSpawnLabel:SetFont("mwc_presetSpawnMethod")
    presetSpawnLabel:SetTextColor(whiteColor)
    presetSpawnLabel:SetText(MWCLTL.Get("CuzMenu_Nom_Text4"))
    presetSpawnLabel:SizeToContents()

    local presetSpawnCombo = vgui.Create("DComboBox", presetSpawnPanel)
    presetSpawnCombo:SetSize(SPAWN_METHOD_WIDTH, 10)
    presetSpawnCombo:SetValue(options[method])
    presetSpawnCombo:SetFont("mwc_presetSpawnMethod")
    presetSpawnCombo:SetTextColor(whiteColor)
    presetSpawnCombo:Dock(RIGHT)
    presetSpawnCombo:DockMargin(0, 5, 20, 5)
    for i = 0, 4 do
        presetSpawnCombo:AddChoice(options[i])
    end

    function presetSpawnCombo:OnSelect(index, value)
        GetConVar("mwc_presetspawnmethod"):SetInt(index - 1)
        playUISound(optionAdjustSound)
    end

    --fork: a dark Ghosts field; its list is a Ghosts panel of list buttons
    function presetSpawnCombo:Paint(w, h)
        skin.DrawField(0, 0, w, h)
    end

    function presetSpawnCombo:OnMenuOpened(menu)
        playUISound(selectCategorySound)
        function menu:Paint(w, h)
            skin.DrawPanel(0, 0, w, h)
        end

        for i = 1, #options + 1, 1 do
            local child = menu:GetChild(i)
            child:SetFont("mwc_presetSpawnMethod_child")
            child:SetTextColor(whiteColor)
            child.HoverDelta = 0
            child.bWasHovered = false
            function child:Paint(w, h)
                if (self:IsHovered()) then
                    if !self.bWasHovered then playUISound(hoverSubmenuSound) end
                    self.bWasHovered = true
                    self.HoverDelta = math.Approach(self.HoverDelta, 1, 8 * FrameTime())
                else
                    self.bWasHovered = false
                    self.HoverDelta = math.Approach(self.HoverDelta, 0, 8 * FrameTime())
                end

                skin.DrawButton(0, 0, w, h, self.HoverDelta)
                self:SetTextColor(skin.TextColor(self.HoverDelta, whiteColor))
            end
        end
    end
end

--fork: the stat panels, fed by mwc_weapon_stats. They rebuild when anything they show changes: the build, the fire
--mode, alt fire or a server stat setting.
local function statVersion(weapon)
    return table.concat({weapon.m_StatRevision || 0, weapon:GetFiremode(), tostring(weapon.GetAslt && weapon:GetAslt()),
        GetConVar("mwc_sv_pvpdamage"):GetFloat(), GetConVar("mwc_sv_pvedamage"):GetFloat(),
        GetConVar("mwc_sv_accuracy"):GetFloat(), GetConVar("mwc_sv_recoil"):GetFloat(),
        GetConVar("mwc_sv_range"):GetFloat(), GetConVar("mwc_sv_hitreg"):GetInt()}, ":")
end

--the rows the menu shows, by section (mwc_weapon_stats works out more)
local simpleStatKeys = {
    {Title = "DAMAGE", Translation = "CuzMenu_Nom_Text11",
        --a limb pair is one row (mwc_weapon_stats), or a row per side where they differ
        Keys = {"Head", "Chest", "Stomach", "Arms", "LeftArm", "RightArm", "LowerArms", "LeftLowerArm", "RightLowerArm",
            "Legs", "LeftLeg", "RightLeg", "LowerLegs", "LeftLowerLeg", "RightLowerLeg", "BlastDamage", "BlastRadius"}},
    {Title = "BALLISTICS", Keys = {"FalloffStart", "FalloffMid", "FalloffEnd", "RPM", "ClipSize"}},
    {Title = "ACCURACY", Translation = "CuzMenu_Nom_Text12", Keys = {"HipSpread", "AdsSpread"}},
    {Title = "CONTROL", Translation = "CuzMenu_Nom_Text13", Keys = {"VerticalRecoil", "HorizontalRecoil"}},
    {Title = "HANDLING", Translation = "CuzMenu_Nom_Text14", Keys = {"Ads_In", "Reload", "Reload_Empty", "Reload_Loop"}}
}

local simpleStatLabels = {
    FalloffStart = "Min. range", FalloffMid = "Mid. range", FalloffEnd = "Max. range",
    RPM = "Fire rate", ClipSize = "Magazine", HipSpread = "Hip spread", AdsSpread = "ADS spread",
    VerticalRecoil = "Vertical recoil", HorizontalRecoil = "Horizontal recoil", Ads_In = "ADS",
    BlastDamage = "Blast damage", BlastRadius = "Blast radius"
}

local function simpleSnapshot(weapon)
    local snapshot, rows, selected = mwc_weapon_stats.Snapshot(weapon), {}, {}
    for _, row in ipairs(snapshot.Rows) do
        row = table.Copy(row)
        if row.Section == "Player damage: close / far" then
            row.Value = row.Value[1]
        elseif row.Key == "VerticalRecoil" || row.Key == "HorizontalRecoil" then
            --one recoil figure: the biggest kick, not a signed pair
            row.Value = math.max(math.abs(row.Value[1]), math.abs(row.Value[2]))
        elseif row.Key == "Ads_In" then
            row.Value, row.Unit = math.Round(row.Value * 1000), " ms"
        end
        row.Name = simpleStatLabels[row.Key] || row.Name
        rows[row.Key] = row
    end
    if rows.FalloffStart && rows.FalloffEnd then
        --damage falls off linearly, so the middle marker is halfway
        rows.FalloffMid = table.Copy(rows.FalloffStart)
        rows.FalloffMid.Key, rows.FalloffMid.Name = "FalloffMid", "Mid. range"
        rows.FalloffMid.Value = (rows.FalloffStart.Value + rows.FalloffEnd.Value) * 0.5
    end
    for _, section in ipairs(simpleStatKeys) do
        for _, key in ipairs(section.Keys) do
            if rows[key] then selected[#selected + 1] = rows[key] end
        end
    end
    snapshot.Rows = selected
    return snapshot
end

local function attachmentDescription(attachment, weapon)
    local description = attachment.Description
    if isfunction(description) then description = attachment:Description(weapon) end
    if attachment.CustomText && attachment.CustomText != description then
        description = (description && description.."\n" || "")..attachment.CustomText
    end
    return description
end

local function openStatsInfo(panel, attachment, weapon)
    local version = statVersion(weapon)
    if IsValid(panel.hover) && panel.hover.StatVersion == version then return end
    if IsValid(panel.hover) then panel.hover:Remove() end
    local isSight = attachment.Category == "Sights" || attachment.GhostsMount == "optic"
    local crumbs = isSight && mwc_weapon_stats.AttachmentChanges(weapon, attachment, simpleSnapshot) || {}
    local description = attachmentDescription(attachment, weapon)
    if #crumbs == 0 && !description then return end

    --a blurred Ghosts panel (mwc_ghosts_ui) with MW Base's grid rows and stat glow; long comparisons take two
    --columns to keep the native fonts readable
    local columns = #crumbs * 50 + 100 > ScrH() - 60 && 2 || 1
    local columnWidth = 500
    local width = math.min(columnWidth * columns, ScrW() - 60)
    columnWidth = width / columns
    local rowHeight = 50
    local textLines = {}
    if description then
        surface.SetFont("mwc_statName")
        local line = ""
        for word in string.gmatch(description, "%S+") do
            local nextLine = line == "" && word || line .. " " .. word
            if surface.GetTextSize(nextLine) > width - 20 && line != "" then
                textLines[#textLines + 1], line = line, word
            else
                line = nextLine
            end
        end
        if line != "" then textLines[#textLines + 1] = line end
    end
    local descriptionHeight = #textLines * 26
    local height = 20 + descriptionHeight + math.ceil(#crumbs / columns) * rowHeight
    panel.hover = vgui.Create("DPanel")
    panel.hover.parent = panel
    panel.hover.StatVersion = version
    panel.hover:SetPos(ScrW(), ScrH())
    panel.hover:SetSize(width, height)
    panel.hover:SetMouseInputEnabled(false)
    panel.hover:NoClipping(true)
    function panel.hover:Think()
        if !IsValid(self.parent) then
            self:Remove()
            return
        end
        self:SetPos(math.Clamp(gui.MouseX() + 30, 0, ScrW() - self:GetWide()),
            math.Clamp(gui.MouseY() + 30, 0, ScrH() - self:GetTall()))
    end
    function panel.hover:Paint(w, h)
        surface.SetMaterial(blurMaterial)
        surface.SetDrawColor(255, 255, 255, 255)
        for i = 1, 10 do
            render.UpdateScreenEffectTexture()
            self:DrawTexturedRect()
        end
        skin.DrawPanel(0, 0, w, h)

        for i, line in ipairs(textLines) do
            draw.SimpleText(line, "mwc_statName", 10, 10 + (i - 1) * 26, attachment.CustomTextColor || whiteColor)
        end
    end
    function panel.hover:PaintOver(w, h)
        skin.DrawVerticalLine(w + 4, 15, h - 30)
        skin.DrawCorner(-6, -6)
    end
    if #crumbs == 0 then return end
    local statsGrid = vgui.Create("DGrid", panel.hover)
    statsGrid:SetPos(0, 10 + descriptionHeight)
    statsGrid:SetCols(columns)
    statsGrid:SetColWide(columnWidth)
    statsGrid:SetRowHeight(rowHeight)
    for _, crumb in ipairs(crumbs) do
        local statPanel = vgui.Create("DPanel")
        statPanel:SetSize(columnWidth, rowHeight)
        function statPanel:Paint(w, h)
            if !validWeapon(weapon) then return end
            local statColor = crumb.Positive == true && greenColor || crumb.Positive == false && redColor || whiteColor
            local statText = crumb.OriginalText .. " -> " .. crumb.CurrentText
            surface.SetFont("mwc_stat")
            local valueFont = surface.GetTextSize(statText) > w - 20 && "mwc_firemode_alt" || "mwc_stat"
            skin.DrawDivider(10, h - 2, w - 20, 90)
            draw.SimpleText(crumb.Name, "mwc_statName", 10, 0, whiteColor)
            draw.SimpleText(statText, valueFont, w - 10, h - 3, statColor, TEXT_ALIGN_RIGHT, TEXT_ALIGN_BOTTOM)
            if valueFont == "mwc_stat" then
                local glow = Color(statColor.r, statColor.g, statColor.b, statColor.a * 0.5)
                draw.SimpleText(statText, "mwc_statPositive", w - 10, h - 3, glow, TEXT_ALIGN_RIGHT, TEXT_ALIGN_BOTTOM)
            end
        end
        statsGrid:AddItem(statPanel)
    end
end

local function closeStatsInfo(panel)
    if (!IsValid(panel.hover)) then
        return
    end
    
    panel.hover:Remove()
end

local categoryScrollBarValue = {}

--fork: a slot's first entry is its empty placeholder, except a rifle's factory scope, which is a real sight
local function isMenuAttachment(attachment, index)
    return index > 1 || (attachment.Category == "Sights" && attachment.Reticle != nil)
end

local function openCategoryList(categoryName, weapon, buttonFrom)
    local background = makePopupMenu()
    local atts = {}
    
    for slot, attachmentClasses in pairs(weapon.Customization) do
        for i, attachmentClass in pairs(attachmentClasses) do
            if MWC_ATTS[attachmentClass] == nil then continue end
            
            local att = table.Copy(weapon:GetStoredAttachment(attachmentClass))
            att.Index = i
            local inUse = weapon:GetAttachmentInUseForSlot(slot)
            if att.Category == categoryName && isMenuAttachment(att, i) && (inUse == nil || inUse.ClassName != attachmentClass) then
                atts[#atts + 1] = att
            end
        end
    end
    
    if #atts <= 0 then
        background:Remove()
        return
    end
    
    if categoryScrollBarValue[categoryName] == nil then
        categoryScrollBarValue[categoryName] = 0
    end

    local menu = vgui.Create("DPanel", background)
    menu:SetSize(POPUP_WIDTH, ScrH() * 0.6)
    menu:Center()
    
    local x,y = menu:GetPos()
    menu:SetPos(x, ScrH())
    menu:MoveTo(x, y, 0.1, 0, -1)
    
    function menu:Paint(width, height)
    end
    
    local headerPanel = vgui.Create("DPanel", menu)
    headerPanel:SetText("")
    headerPanel:Dock(TOP)
    headerPanel:SetSize(0, 40)
    headerPanel:DockMargin(20, 0, 20, 10)
    function headerPanel:Paint(w, h)
        local text = string.upper(categoryName)
        local ltl = MWCLTL.Get("Atts_Category_"..string.gsub(categoryName, " ", "_"))
        --fork: on a Ghosts title strip
        skin.DrawTitleBar(0, 0, w, h)
        draw.SimpleText(ltl or text, "mwc_attSlotMenu", 12, h * 0.5, whiteColor, TEXT_ALIGN_LEFT, TEXT_ALIGN_CENTER)
    end 
    
    makeCloseButton(headerPanel, background)

    local scroll = makeScrollBar(menu, RIGHT)
    local vbar = scroll:GetVBar()
    
    vbar:AnimateTo(categoryScrollBarValue[categoryName], 0.25, 0, -1)

    function vbar:OnRemove()
        categoryScrollBarValue[categoryName] = self:GetScroll()
    end

    local attachmentsGrid = vgui.Create("DGrid", scroll)
    attachmentsGrid:SetPos(0, 0)
    attachmentsGrid:SetCols(1)
    attachmentsGrid:SetColWide(menu:GetWide() * 0.9)
    attachmentsGrid:SetRowHeight(80)
    attachmentsGrid:Dock(FILL)
    attachmentsGrid:DockMargin(20, 0, 0, 0)
    
    table.sort(atts, function(a, b)
        local aFav = mwc_utils.IsAssetFavorite(weapon:GetClass(), a.ClassName)
        local bFav = mwc_utils.IsAssetFavorite(weapon:GetClass(), b.ClassName)

        if (!aFav && bFav) then
            return false
        elseif (aFav && !bFav) then
            return true
        elseif ((aFav && bFav) || (!aFav && !bFav)) then
            return a.Name < b.Name
        end
    end)

    for _, attachment in pairs(atts) do
        --panel to hold button
        local attachmentPanel = vgui.Create("DPanel")
        attachmentPanel:SetSize(attachmentsGrid:GetColWide(), attachmentsGrid:GetRowHeight())
        function attachmentPanel:Paint(w, h)
        end
        
        local but = vgui.Create("DButton", attachmentPanel)
        but:SetText("")
        but:Dock(FILL)
        but:DockMargin(0, 5, 0, 5)
        but.HoverDelta = 0
        but.ClickDelta = 0
        but.bWasHovered = false
        but.IsAllowed = true
        but.FavoriteDelta = 0
        
        function but:Think()
            if !validWeapon(weapon) then return end
            
            self.IsAllowed = weapon:IsAttachmentAllowed(attachment)

            if self:IsHovered() then
                openStatsInfo(self, attachment, weapon)
                createRightButtonControl(self, MWCLTL.Get("CuzMenu_Nom_Text1"))
            else
                closeStatsInfo(self)
                removeButtonControls(self)
            end
        end
        
        function but:Paint(width, height)
            if self:IsHovered() then
                self.HoverDelta = math.Approach(self.HoverDelta, 1, math.min(10 * RealFrameTime(), 0.1))
                
                if !self.bWasHovered then
                    playUISound(hoverSubmenuSound)
                end
                self.bWasHovered = true
            else
                self.HoverDelta = math.Approach(self.HoverDelta, 0, math.min(10 * RealFrameTime(), 0.1))
                self.bWasHovered = false
            end
            
            if self:IsDown() then
                self.ClickDelta = math.Approach(self.ClickDelta, 1, math.min(10 * RealFrameTime(), 0.1))
            else
                self.ClickDelta = math.Approach(self.ClickDelta, 0, math.min(10 * RealFrameTime(), 0.1))
            end
            
            --fork: Ghosts' list button, locked when the attachment can't go on; the text goes dark on its focus fill
            skin.DrawButton(0, 0, width, height, self.HoverDelta, !self.IsAllowed, self.ClickDelta)
            local currentColor = self.IsAllowed && skin.TextColor(self.HoverDelta, attachment.UIColor || whiteColor) || errorColor

            --favorite bg
            self.FavoriteDelta = math.Approach(self.FavoriteDelta, 0, math.min(3 * RealFrameTime(), 0.3))

            if self.FavoriteDelta > 0 then
                surface.SetDrawColor(yellowColor.r, yellowColor.g, yellowColor.b, yellowColor.a * self.FavoriteDelta)
                self:DrawFilledRect()
            end

            if mwc_utils.IsAssetFavorite(weapon:GetClass(), attachment.ClassName) then
                skin.DrawDiamond(2, 2, 16)
            end
            
            --att icon
            surface.SetMaterial(attachment.Icon)
            surface.SetDrawColor(currentColor.r, currentColor.g, currentColor.b, 255)
            mwc_ghosts_attachments.DrawIcon(attachment.Icon, 15, 11, 50, 50)
            
            --att name
            local bDeveloper = GetConVar("developer"):GetInt() > 0
            local blocker = weapon:GetBlockerAttachment(attachment)
            local bCanShowExtra = attachment.CosmeticChange || blocker != nil || bDeveloper
            local hoverColor = Color(currentColor.r, currentColor.g, currentColor.b, currentColor.a * self.HoverDelta)
            local yOffset = bCanShowExtra && self.HoverDelta * 10 || 0

            local name = bDeveloper && attachment.ClassName || attachment.Name
            draw.SimpleText(name, "mwc_attSlotAttachmentInUse:hover", 75, height * 0.5 - yOffset, hoverColor, TEXT_ALIGN_LEFT, TEXT_ALIGN_CENTER)
            draw.SimpleText(name, "mwc_attSlotAttachmentInUse", 75, height * 0.5 - yOffset, currentColor, TEXT_ALIGN_LEFT, TEXT_ALIGN_CENTER, 2, shadowColor)
            
            if bCanShowExtra then
                if bDeveloper then
                    draw.SimpleText(attachment.Base, "mwc_attSlotAttachmentInUse_IsCosmetic", 75, height * 0.5 + yOffset, hoverColor, TEXT_ALIGN_LEFT, TEXT_ALIGN_CENTER)
                elseif blocker != nil then
                    draw.SimpleText(MWCLTL.Get("CuzMenu_Nom_Text5")..blocker.Name, "mwc_attSlotAttachmentInUse_IsCosmetic", 75, height * 0.5 + yOffset, hoverColor, TEXT_ALIGN_LEFT, TEXT_ALIGN_CENTER)
                else
                    draw.SimpleText(MWCLTL.Get("CuzMenu_Nom_Text6"), "mwc_attSlotAttachmentInUse_IsCosmetic", 75, height * 0.5 + yOffset, hoverColor, TEXT_ALIGN_LEFT, TEXT_ALIGN_CENTER)
                end
            end
        end
        
        function but:PaintOver(width, height)
        end
        
        function but:DoClick()
            if !self.IsAllowed then
                playUISound(denySound)
                return
            end
            
            local slotInUse = 1
            local indexInUse = 1
            
            for slot, atts in pairs(weapon.Customization) do
                for i, att in pairs(atts) do
                    if att == attachment.ClassName then
                        slotInUse = slot
                        indexInUse = i
                        break
                    end
                end
            end
            
            local inUse = weapon:GetAttachmentInUseForSlot(slotInUse)
            if inUse != nil && attachment.ClassName == inUse.ClassName then
                playUISound(detachSound)
            else
                playUISound(attachSound)
            end
            
            mwc_utils.SendAttachmentToServer(weapon, slotInUse, indexInUse)

            background:Remove()
        end

        function but:DoRightClick()
            if !mwc_utils.IsAssetFavorite(weapon:GetClass(), attachment.ClassName) then
                mwc_utils.FavoriteAsset(weapon:GetClass(), attachment.ClassName)
                playUISound(favoriteSound)
                self.FavoriteDelta = 1
            else
                mwc_utils.UnfavoriteAsset(weapon:GetClass(), attachment.ClassName)
                playUISound(unfavoriteSound)
            end
        end
        
        attachmentsGrid:AddItem(attachmentPanel)
    end
end

local lastScroll = 0

local function openCustomizationMenu(weapon)
    if (IsValid(MWC_CUSTOMIZEMENU)) then return end

    playUISound(openSound)
    gui.EnableScreenClicker(true)
    
    MWC_CUSTOMIZEMENU = vgui.Create("DFrame") 
    MWC_CUSTOMIZEMENU:SetPos(0, 0)
    MWC_CUSTOMIZEMENU:SetSize(ScrW(), ScrH())
    MWC_CUSTOMIZEMENU:ShowCloseButton(false) 
    MWC_CUSTOMIZEMENU:SetDraggable(false)
    MWC_CUSTOMIZEMENU:Center()
    MWC_CUSTOMIZEMENU:SetTitle("")
    MWC_CUSTOMIZEMENU.AlphaDelta = 0

    function MWC_CUSTOMIZEMENU:Paint(width, height)
        if !validWeapon(weapon) then return end
        
        weapon:DrawStats(self)

        if !LocalPlayer():KeyDown(IN_USE) then
            self.AlphaDelta = Lerp(math.min(10 * RealFrameTime(), 1), self.AlphaDelta, 1)
        else
            self.AlphaDelta = Lerp(math.min(10 * RealFrameTime(), 1), self.AlphaDelta, 0)
        end

        --title
        local titleColor = Color(whiteColor.r, whiteColor.g, whiteColor.b, whiteColor.a * self.AlphaDelta)
        local animHeight = 20 -- MWCLTL.Get("CuzMenu_Title_Text")
        draw.SimpleTextOutlined(weapon.PrintName, "mwc_attTitle_blur", ScrW() * 0.5, ScrH() * 0.1 - animHeight + (1 - self.AlphaDelta) * animHeight, titleColor, TEXT_ALIGN_CENTER, TEXT_ALIGN_BOTTOM, 2, Color(0, 0, 0, self.AlphaDelta * 20))
        draw.SimpleTextOutlined(weapon.PrintName, "mwc_attTitle", ScrW() * 0.5, ScrH() * 0.1 - animHeight + (1 - self.AlphaDelta) * animHeight, titleColor, TEXT_ALIGN_CENTER, TEXT_ALIGN_BOTTOM, 2, Color(0, 0, 0, self.AlphaDelta * 20))
        
        --fork: Ghosts' selection bar under the title
        local lineLeft = ScrW() * 0.2 - self.AlphaDelta * 200
        skin.DrawAccentLine(lineLeft, ScrH() * 0.1, ScrW() * 0.8 + self.AlphaDelta * 200 - lineLeft, self.AlphaDelta * 255)
    end
    
    function MWC_CUSTOMIZEMENU:Think()
        if !validWeapon(weapon) then
            closeCustomizationMenu()
            self:Remove() --why do i need this
        end
    end
    
    local categories = {}
    
    for slot, atts in pairs(weapon.Customization) do
        for ind, attClass in pairs(atts) do
            if (MWC_ATTS[attClass] == nil) then
                continue
            end
            
            local att = weapon:GetStoredAttachment(attClass)
            if !isMenuAttachment(att, ind) then continue end
            local category = att.Category

            if (category == nil) then
                continue
            end
            
            categories[category] = (categories[category] || 0) + ((ind == 1 || weapon:IsAttachmentAllowed(att)) && 1 || 0)
        end
    end
    
    if table.IsEmpty(categories) then return end

    local x, y = -ScrW()*0.3, ScrH() * 0.175
    leftSidePanel = vgui.Create("DPanel", MWC_CUSTOMIZEMENU)
    leftSidePanel:SetSize(610, ScrH())

    function leftSidePanel:Paint() end

    function leftSidePanel:Think()
        if !LocalPlayer():KeyDown(IN_USE) then
            x = math.Approach(x, ScrW()*0.05, 4000 * RealFrameTime())
        else
            x = math.Approach(x, -ScrW()*0.3, 4000 * RealFrameTime())
        end
        self:SetPos(x, y)
    end
    
    --holder for categories with scroll bar
    local categoriesMenu = vgui.Create("DScrollPanel", leftSidePanel)
    categoriesMenu:SetPos(0, 0)
    categoriesMenu:SetSize(leftSidePanel:GetWide(), leftSidePanel:GetTall() * 0.7)
    
    local sbar = categoriesMenu:GetVBar()
    sbar:Dock(LEFT)
    sbar.LastScrollValue = sbar:GetOffset()
    sbar:AnimateTo(lastScroll, 0.25, 0, -1)

    skin.SkinScrollBar(sbar)

    function sbar:Think()
        if (self:GetOffset() != self.LastScrollValue && math.abs(self:GetOffset() - self.LastScrollValue) > 10) then
            playUISound(scrollSound)
            self.LastScrollValue = self:GetOffset()
        end
    end

    function sbar:OnRemove()
        lastScroll = self:GetScroll()
    end

    --grid for categories
    local categoriesGrid = vgui.Create("DGrid", categoriesMenu)
    categoriesGrid:SetPos(0, 0)
    categoriesGrid:SetCols(1)
    categoriesGrid:SetColWide(categoriesMenu:GetWide())
    categoriesGrid:SetRowHeight(80)
    categoriesGrid:Dock(FILL)
    categoriesGrid:DockMargin(20, 0, 0, 0)
    
    for categoryName, count in SortedPairs(categories) do
        --panel to hold buitton + attachment in use panel
        local categoryPanel = vgui.Create("DPanel")
        categoryPanel:SetSize(categoriesGrid:GetColWide(), categoriesGrid:GetRowHeight())
        function categoryPanel:Paint(w, h) end
        
        --button to select category
        local but = vgui.Create("DButton", categoryPanel)
        but:SetText("")
        but:SetSize(SLOT_BUTTON_WIDTH, categoriesGrid:GetRowHeight())
        but:Dock(LEFT)
        but:DockMargin(0, 5, 0, 5)

        but.HoverDelta = 0
        but.AttachmentDelta = 0
        but.ClickDelta = 0
        but.bWasHovered = false
        but.AvailableAttachments = count
        
        function but:Think()
            if !validWeapon(weapon) then return end
            
            self.AvailableAttachments = 0
            for slot, atts in pairs(weapon.Customization) do
                for ind, attClass in pairs(atts) do
                    if (MWC_ATTS[attClass] == nil) then
                        continue
                    end
                    
                    local att = weapon:GetStoredAttachment(attClass)
                    if !isMenuAttachment(att, ind) then continue end
                    
                    local inUse = weapon:GetAttachmentInUseForSlot(slot)
                    if (att.Category != categoryName || (inUse != nil && att.ClassName == inUse.ClassName)) then
                        continue
                    end
                    
                    self.AvailableAttachments = self.AvailableAttachments + ((ind == 1 || weapon:IsAttachmentAllowed(att)) && 1 || 0)
                end
            end
        end
        
        function but:Paint(width, height)
            if self:IsHovered() then
                self.HoverDelta = math.Approach(self.HoverDelta, 1, math.min(10 * RealFrameTime(), 0.1))
                
                if (!self.bWasHovered) then
                    playUISound(hoverSound)
                end
                self.bWasHovered = true
            else
                self.HoverDelta = math.Approach(self.HoverDelta, 0, math.min(10 * RealFrameTime(), 0.1))
                self.bWasHovered = false
            end
            
            if !self.inUsePanel:IsHovered() then
                self.inUsePanel.HoverDelta = self.HoverDelta
            end
            
            if self:IsDown() && !input.IsMouseDown(MOUSE_RIGHT) then
                self.ClickDelta = math.Approach(self.ClickDelta, 1, math.min(10 * RealFrameTime(), 0.1))
            else
                self.ClickDelta = math.Approach(self.ClickDelta, 0, math.min(10 * RealFrameTime(), 0.1))
            end
            
            --fork: Ghosts' list button; a slot with nothing to fit has red text (the padlock end would cover the name
            --on a button this narrow), and the text goes dark on the focus fill
            local empty = self.AvailableAttachments <= 0
            skin.DrawButton(0, 0, width, height, self.HoverDelta, false, self.ClickDelta)
            local currentColor = empty && errorColor || skin.TextColor(self.HoverDelta, whiteColor)

            --category
            local text = categoryName
            local ltl = MWCLTL.Get("Atts_Category_"..string.gsub(categoryName, " ", "_"))
            draw.SimpleText(string.upper(ltl or text), "mwc_attSlotMenu", 16, height * 0.5, currentColor, TEXT_ALIGN_LEFT, TEXT_ALIGN_CENTER)

            local hoverColor = Color(currentColor.r, currentColor.g, currentColor.b, currentColor.a * self.HoverDelta)
            draw.SimpleText(string.upper(ltl or text), "mwc_attSlotMenu:hover", 16, height * 0.5, hoverColor, TEXT_ALIGN_LEFT, TEXT_ALIGN_CENTER)
        end
        
        --panel to show what attachment we have in use (empty if default)
        local removeAttachmentButton = vgui.Create("DButton", categoryPanel)
        removeAttachmentButton:SetSize(ScrW(), categoriesGrid:GetRowHeight())
        removeAttachmentButton:SetText("")
        removeAttachmentButton:Dock(LEFT)
        removeAttachmentButton:DockMargin(0, 9, 0, 9)
        removeAttachmentButton.HoverDelta = 0
        removeAttachmentButton.HoverDelta2 = 0 --alternative so att button doesn't higlight other elements
        removeAttachmentButton.RClickDelta = 0
        removeAttachmentButton.ClickDelta = 0
        removeAttachmentButton.FavoriteDelta = 0
        removeAttachmentButton.AttachmentDelta = 0
        removeAttachmentButton.LastAttachmentIndex = 1
        removeAttachmentButton.bShow = true--this is for latency (hide before actual customization update)
        
        --link to button so we have consistent hover delta anim
        but.inUsePanel = removeAttachmentButton
        
        function removeAttachmentButton:DoRightClick()
            local attachmentInUse = nil
            
            for slot, att in pairs(weapon:GetAllAttachmentsInUse()) do
                if (att.Category == categoryName) then
                    attachmentInUse = att
                    break
                end
            end
            
            if (attachmentInUse == nil) then
                return
            end

            if (!mwc_utils.IsAssetFavorite(weapon:GetClass(), attachmentInUse.ClassName)) then
                mwc_utils.FavoriteAsset(weapon:GetClass(), attachmentInUse.ClassName)
                playUISound(favoriteSound)
                self.FavoriteDelta = 1
            else
                mwc_utils.UnfavoriteAsset(weapon:GetClass(), attachmentInUse.ClassName)
                playUISound(unfavoriteSound)
            end
        end
        
        function removeAttachmentButton:Think()
            if !validWeapon(weapon) then
                return
            end
            
            self:SetEnabled(false)
            self:SetCursor("none")
            
            --attachment in use next to button
            local attachmentInUse = nil
            
            for slot, att in pairs(weapon:GetAllAttachmentsInUse()) do
                if att.Category == categoryName then
                    attachmentInUse = att
                    break
                end
            end
            
            if !attachmentInUse then return end
            
            if attachmentInUse.Index > 1 && self.bShow then
                self:SetEnabled(true)
                self:SetCursor("hand")
            end
            
            if self.LastAttachmentIndex != attachmentInUse.Index then
                self.RClickDelta = 0
                self.ClickDelta = 0
                self.AttachmentDelta = 0
                self.HoverDelta = 0
                self.HoverDelta2 = 0
                self.LastAttachmentIndex = attachmentInUse.Index
                self.bShow = true
            end

            if self:IsHovered() then
                openStatsInfo(self, attachmentInUse, weapon)
            else
                closeStatsInfo(self)
            end
        end
        
        function removeAttachmentButton:Paint(width, height)
            if !validWeapon(weapon) then return end

            if !self.bShow then
                closeStatsInfo(self)
                return
            end
            
            local attachmentInUse = nil
            for slot, att in pairs(weapon:GetAllAttachmentsInUse()) do
                if (att.Category == categoryName && att.Index > 1) then
                    attachmentInUse = att
                    break
                end
            end
            
            if !attachmentInUse then
                closeStatsInfo(self)
                return
            end
            
            if self:IsHovered() then
                self.HoverDelta = math.Approach(self.HoverDelta, 1, math.min(10 * RealFrameTime(), 0.1))
                self.HoverDelta2 = math.Approach(self.HoverDelta2, 1, math.min(10 * RealFrameTime(), 0.1))
                
                if !self.bWasHovered then
                    playUISound(hoverSubmenuSound)
                end
                
                self.bWasHovered = true
            else
                self.HoverDelta = math.Approach(self.HoverDelta, 0, math.min(10 * RealFrameTime(), 0.1))
                self.HoverDelta2 = math.Approach(self.HoverDelta2, 0, math.min(10 * RealFrameTime(), 0.1))
                self.bWasHovered = false
            end

            if self:IsDown() then
                if input.IsMouseDown(MOUSE_RIGHT) then
                    self.RClickDelta = math.Approach(self.RClickDelta, 1, math.min(10 * RealFrameTime(), 0.1))
                else
                    self.ClickDelta = math.Approach(self.ClickDelta, 1, math.min(10 * RealFrameTime(), 0.1))
                end
            else
                self.RClickDelta = math.Approach(self.RClickDelta, 0, math.min(10 * RealFrameTime(), 0.1))
                self.ClickDelta = math.Approach(self.ClickDelta, 0, math.min(10 * RealFrameTime(), 0.1))
            end
            
            self.AttachmentDelta = math.Approach(self.AttachmentDelta, 1, math.min(10 * RealFrameTime(), 0.1))
            
            local rightOffset = (1 - self.AttachmentDelta) * 20
            
            --fork: Ghosts' dark fade, red while removing, grey on a right click
            local red = skin.Colors.Red
            local color = LerpVector(self.ClickDelta, Vector(0, 0, 0), Vector(red.r, red.g, red.b))
            color = LerpVector(self.RClickDelta, color, Vector(100, 100, 100))
            local alpha = Lerp(self.ClickDelta, Lerp(self.HoverDelta, 150, 200), 200)
            skin.DrawBacking(0, 0, 360, height, alpha, false, color.x, color.y, color.z)
            
            rightOffset = rightOffset + 10
            
            --fav
            self.FavoriteDelta = math.Approach(self.FavoriteDelta, 0, math.min(3 * RealFrameTime(), 0.3))
            
            if self.FavoriteDelta > 0 then
                skin.DrawBacking(0, 0, 360, height, yellowColor.a * self.FavoriteDelta, false, yellowColor.r, yellowColor.g, yellowColor.b)
            end

            --att icon
            surface.SetDrawColor(255, 255, 255, Lerp(self.HoverDelta - self.ClickDelta, 100, 255))
            surface.SetMaterial(attachmentInUse.Icon)
            mwc_ghosts_attachments.DrawIcon(attachmentInUse.Icon, rightOffset, height * 0.5 - 20, 40, 40)
            
            surface.SetDrawColor(200, 0, 0, (self.HoverDelta2 * 0.5 + self.ClickDelta - self.FavoriteDelta) * 255)
            surface.SetMaterial(removeAttachmentMaterial)
            surface.DrawTexturedRect(rightOffset + 6, height * 0.5 - 16, 28, 32)
            
            rightOffset = rightOffset + 50
            
            --att name
            local colorForAttachment = attachmentInUse.UIColor || whiteColor
            draw.SimpleText(attachmentInUse.Name, "mwc_attSlotAttachmentInUse:hover", rightOffset, height * 0.5, Color(colorForAttachment.r, colorForAttachment.g, colorForAttachment.b, colorForAttachment.a * self.HoverDelta), TEXT_ALIGN_LEFT, TEXT_ALIGN_CENTER)
            draw.SimpleText(attachmentInUse.Name, "mwc_attSlotAttachmentInUse", rightOffset, height * 0.5, colorForAttachment, TEXT_ALIGN_LEFT, TEXT_ALIGN_CENTER, 2, shadowColor)
            
            if mwc_utils.IsAssetFavorite(weapon:GetClass(), attachmentInUse.ClassName) then
                skin.DrawDiamond(2, 2, 16)
            end

            surface.SetAlphaMultiplier(1)
        end
        
        function removeAttachmentButton:DoClick()
            local attachmentInUse = nil
            
            for slot, att in pairs(weapon:GetAllAttachmentsInUse()) do
                if att.Category == categoryName && att.Index > 1 then
                    attachmentInUse = att
                    break
                end
            end
            
            if not attachmentInUse then return end
            
            playUISound(detachSound)
            
            mwc_utils.SendAttachmentToServer(weapon, attachmentInUse.Slot, attachmentInUse.Index)
            
            self.bShow = false
        end
        
        function but:DoClick()
            if self.AvailableAttachments > 0 then
                playUISound(selectCategorySound)
                openCategoryList(categoryName, weapon, removeAttachmentButton)
                self.inUsePanel.LastAttachmentIndex = 1
            else
                playUISound(denySound)
            end
        end
        
        categoriesGrid:AddItem(categoryPanel)
    end
    
    local x, y = 0, ScrH() * 0.9 + 450
    local bottomPanel = vgui.Create("DPanel", MWC_CUSTOMIZEMENU)
    bottomPanel:SetSize(ScrW(), ScrH() * 0.2)

    function bottomPanel:Paint() end

    function bottomPanel:Think()
        if not LocalPlayer():KeyDown(IN_USE) then
            y = math.Approach(y, ScrH() * 0.9 - 50, 4000 * RealFrameTime())
        else
            y = math.Approach(y, ScrH() * 0.9 + 450, 4000 * RealFrameTime())
        end
        
        self:SetPos(x, y)
    end
    
    --PRESETS BUTTON
    local presetsButton = createUtilityButton(bottomPanel, presetsMaterial, nil)
    presetsButton:SetSize(66, 66)
    presetsButton:SetPos(ScrW() * 0.5 - 100 - 33, 4)

    function presetsButton:DoClick()
        playUISound(selectCategorySound)
        openPresetsMenu(weapon)
    end

    --RESET BUTTON
    local resetButton = createUtilityButton(bottomPanel, resetMaterial, nil)
    resetButton:SetSize(66, 66)
    resetButton:SetPos(ScrW() * 0.5 - 33, 4)

    function resetButton:DoClick()
        playUISound(resetSound)

        for slot, att in pairs(weapon:GetAllAttachmentsInUse()) do
            if (att.Index > 1) then --just sending what we need
                mwc_utils.SendAttachmentToServer(weapon, slot, 1)
            end
        end
    end

    --RANDOM BUTTON
    local randomButton = createUtilityButton(bottomPanel, randomMaterial, nil)
    randomButton:SetSize(66, 66)
    randomButton:SetPos(ScrW() * 0.5 + 100 - 33, 4)

    function randomButton:DoClick()
        playUISound(randomSound)

        for slot, atts in pairs(weapon.Customization) do
            mwc_utils.SendAttachmentToServer(weapon, slot, math.random(#atts))
        end
    end
end

function SWEP:CustomizationMenu()
    if self:HasFlag("Customizing") then
        openCustomizationMenu(self)
    else
        closeCustomizationMenu(self)
    end
end

-- Dedicated-server safety net: keep menu visibility synced with the networked Customizing flag
-- even if prediction rolls back or CallOnClient arrives before the DT flag replicates.
local lastCustomizingWeapon = nil
local lastCustomizingState = false

hook.Add("Think", "MWC_CustomizationMenuSync", function()
    local ply = LocalPlayer()
    if not IsValid(ply) then
        lastCustomizingWeapon = nil
        lastCustomizingState = false
        return
    end

    local w = ply:GetActiveWeapon()
    --fork: MWC guns only, so stock MW Base's own menu stays on top (and clickable) for its guns
    local isCustomizing = IsValid(w) and weapons.IsBasedOn(w:GetClass(), "mwc_base") and w:HasFlag("Customizing")

    if isCustomizing and (not lastCustomizingState or lastCustomizingWeapon ~= w) then
        if not IsValid(MWC_CUSTOMIZEMENU) and w.Customization ~= nil then
            openCustomizationMenu(w)
        end
    elseif not isCustomizing and lastCustomizingState and IsValid(MWC_CUSTOMIZEMENU) then
        closeCustomizationMenu()
    end

    lastCustomizingWeapon = isCustomizing and w or nil
    lastCustomizingState = isCustomizing
end)

--fork: the weapon's stat panel, in MW Base's typography and colours on Ghosts' strips and dividers, shown while USE
--is held
local function statRowMap(snapshot)
    local rows = {}
    for _, row in ipairs(snapshot.Rows) do rows[row.Key] = row end
    return rows
end

local function nativeStatLines(snapshot, original)
    local rows, lines = statRowMap(snapshot), {}
    for _, section in ipairs(simpleStatKeys) do
        local content = {}
        for _, key in ipairs(section.Keys) do
            if rows[key] then
                local row, before = rows[key], original[key]
                row.Label = row.Name
                row.Positive = before && mwc_weapon_stats.Better(before.Value, row.Value, row.MoreIsBetter)
                content[#content + 1] = row
            end
        end
        if #content > 0 then
            lines[#lines + 1] = {Heading = section.Translation && MWCLTL.Get(section.Translation) || section.Title}
            for _, row in ipairs(content) do lines[#lines + 1] = row end
        end
    end
    return lines
end

function SWEP:DrawStatRow(row, x, y, width, height)
    local value = mwc_weapon_stats.Format(row.Value, row.Unit)
    local font = "mwc_firemode"
    surface.SetFont(font)
    local labelWidth = surface.GetTextSize(row.Label .. ":")
    local valueWidth = surface.GetTextSize(value)
    if labelWidth + valueWidth + 16 > width then font = "mwc_firemode_alt" end
    local statColor = row.Positive == true && greenColor || row.Positive == false && redColor || whiteColor
    skin.DrawDivider(x - 3, y + height * 0.5 - 1, width + 6, 200)
    draw.SimpleTextOutlined(row.Label .. ":", font, x, y, whiteColor, TEXT_ALIGN_LEFT, TEXT_ALIGN_CENTER, 2, shadowColor)
    draw.SimpleTextOutlined(value, font, x + width, y, statColor, TEXT_ALIGN_RIGHT, TEXT_ALIGN_CENTER, 2, shadowColor)
end

--short screens show the panel only while USE is held; others always show it, and blur behind it with USE
function SWEP:DrawStats(panel)
    local showStats = self:GetOwner():KeyDown(IN_USE)
    local short = ScrH() <= 875
    if short and not showStats then return end
    local version = statVersion(self)
    if panel.StatVersion ~= version or panel.StatWeapon ~= self then
        panel.StatOriginal = statRowMap(simpleSnapshot(mwc_weapon_stats.Preview(self, nil, true)))
        panel.StatVersion, panel.StatWeapon = version, self
    end
    local lines = nativeStatLines(simpleSnapshot(self), panel.StatOriginal)
    local scale = ScrH() / 1080
    local top, bottom = ScrH() * 0.16, ScrH() * 0.90
    local width, x = ScrW() * (short && 0.60 || 0.27), ScrW() * (short && 0.05 || 0.71)
    local height = math.min(36 * scale, (bottom - top) / math.max(#lines, 1))
    if showStats then
        surface.SetMaterial(blurMaterial)
        surface.SetDrawColor(255, 255, 255, 255)
        for i = 1, 10 do
            render.UpdateScreenEffectTexture()
            surface.DrawTexturedRect(x - 10 * scale, top - height * 0.5, width + 20 * scale, #lines * height)
        end
        skin.DrawPanel(x - 10 * scale, top - height * 0.5, width + 20 * scale, #lines * height, 160)
    end
    for index, row in ipairs(lines) do
        local y = top + (index - 1) * height
        if row.Heading then
            skin.DrawTitleBar(x - 3, y - height * 0.4, width + 6, height * 0.8, 220)
            draw.SimpleTextOutlined(row.Heading, "mwc_firemode", x + 12, y, whiteColor, TEXT_ALIGN_LEFT,
                TEXT_ALIGN_CENTER, 2, shadowColor)
        else
            self:DrawStatRow(row, x, y, width, height)
        end
    end
end
