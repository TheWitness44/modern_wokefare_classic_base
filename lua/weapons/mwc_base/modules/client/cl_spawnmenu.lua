AddCSLuaFile()
require("mwc_input")
require("mwc_server_settings")
require("mwc_hand_rigs")
require("mwc_weapon_packs")

if (SERVER) then
	return
end

hook.Add("AddToolMenuCategories", "MWC_CustomCategory", function()
	spawnmenu.AddToolCategory("Options", "mwc_options", "MWC Options")
end)

local function getRig()
	local currentRig = GetConVar("mwc_rig"):GetString()

	--fork: or a selectable ValveBiped c_arms rig (mwc_hand_rigs)
	if (MWC_RIGS[currentRig] ~= nil or mwc_hand_rigs.Get(currentRig) ~= nil) then
		return currentRig
	end

	return "chands"
end

--fork: C_Hands and standalone c_arms rigs don't use separate MWB gloves
local function usesHands()
	return getRig() == "chands" or mwc_hand_rigs.Get(getRig()) ~= nil
end

local function getGloves()
	local currentGloves = GetConVar("mwc_gloves"):GetString()

	if (MWC_GLOVES[currentGloves] != nil) then
		return currentGloves
	end

	return ""
end

local function addGloveSkinControls(panel)
	if (IsValid(panel.gloveSkinBox)) then
		panel.gloveSkinBox:Remove()
	end

	if (IsValid(panel.gloveSkinLabel)) then
		panel.gloveSkinLabel:Remove()
	end

	if (MWC_GLOVES[getGloves()] == nil) then
		return
	end

	panel.gloveSkinBox, panel.gloveSkinLabel = panel:ComboBox("Gloves Skin", "mwc_gloves_skin")

	--populate the combobox
	for i, skin in pairs(MWC_GLOVES[getGloves()].Skins) do
		panel.gloveSkinBox:AddChoice(skin, i - 1, GetConVar("mwc_gloves_skin"):GetInt() == i - 1)
	end
end

local function addGloveControls(panel)
	if (IsValid(panel.gloveModelBox)) then
		panel.gloveModelBox:Remove()
	end

	if (IsValid(panel.gloveModelLabel)) then
		panel.gloveModelLabel:Remove()
	end

	if (IsValid(panel.gloveSkinBox)) then
		panel.gloveSkinBox:Remove()
	end

	if (IsValid(panel.gloveSkinLabel)) then
		panel.gloveSkinLabel:Remove()
	end

	if (usesHands()) then
		return
	end

	--MODEL
	panel.gloveModelBox, panel.gloveModelLabel = panel:ComboBox("Gloves", "mwc_gloves")

	local oldSelect = panel.gloveModelBox.OnSelect
	panel.gloveModelBox.OnSelect = function(cb, index, value, data)
		oldSelect(cb, index, value, data)
		RunConsoleCommand("mwc_gloves_skin", "0")

		timer.Simple(0, function()
			addGloveSkinControls(panel)
		end)
	end

	--populate the combobox
	for cls, glove in pairs(MWC_GLOVES) do
		panel.gloveModelBox:AddChoice(glove.Name, cls, getGloves() == cls)
	end

	--SKIN
	addGloveSkinControls(panel)
end

local function addRigSkinControls(panel)
	if (IsValid(panel.rigSkinBox)) then
		panel.rigSkinBox:Remove()
	end

	if (IsValid(panel.rigSkinLabel)) then
		panel.rigSkinLabel:Remove()
	end

	local rigId = getRig()
	if (rigId == "chands") then
		return
	end

	local handRig = mwc_hand_rigs.Get(rigId)
	local skins = handRig and handRig.Skins or (MWC_RIGS[rigId] and MWC_RIGS[rigId].Skins)
	if (not istable(skins) or table.IsEmpty(skins)) then
		return
	end

	panel.rigSkinBox, panel.rigSkinLabel = panel:ComboBox("Rig Skin", "mwc_rig_skin")

	--populate the combobox
	for i, skin in pairs(skins) do
		panel.rigSkinBox:AddChoice(skin, i - 1, GetConVar("mwc_rig_skin"):GetInt() == i - 1)
	end
end

local function addRigControls(panel)
	--RIG MODEL BOX
	if (IsValid(panel.rigModelBox)) then
		panel.rigModelBox:Remove()
	end

	if (IsValid(panel.rigModelLabel)) then
		panel.rigModelLabel:Remove()
	end

	panel.rigModelBox, panel.rigModelLabel = panel:ComboBox("Rig", "mwc_rig")
	panel.rigModelBox:AddChoice("C_Hands", "chands", getRig() == "chands")
	--fork: selectable ValveBiped c_arms rigs (mwc_hand_rigs)
	for _, hands in ipairs(mwc_hand_rigs.List()) do
		panel.rigModelBox:AddChoice(hands.Name, hands.Id, getRig() == hands.Id)
	end
	
	--populate the combobox
	for cls, rig in pairs(MWC_RIGS) do
		panel.rigModelBox:AddChoice(rig.Name, cls, getRig() == cls)
	end

	local oldSelect = panel.rigModelBox.OnSelect
	panel.rigModelBox.OnSelect = function(cb, index, value, data)
		oldSelect(cb, index, value, data)
		RunConsoleCommand("mwc_rig_skin", "0")

		timer.Simple(0, function()
			addRigSkinControls(panel)
			addGloveControls(panel)
		end)
	end
	----

	--fork: the quick melee's look, right under the rig: the knife, or a Zombies in Spaceland hero's quick melee
	--(mwc_quick_knife, cosmetic only)
	local quickMeleeBox = panel:ComboBox("Quick melee", "mwc_quickmelee_hero")
	local quickMeleeHero = GetConVar("mwc_quickmelee_hero"):GetString()
	quickMeleeBox:SetSortItems(false)
	quickMeleeBox:AddChoice("Knife", "", quickMeleeHero == "")
	for _, hero in ipairs(mwc_quick_knife.HeroCosmetics()) do
		quickMeleeBox:AddChoice("IW Zombies: " .. hero.Name, hero.Id, quickMeleeHero == hero.Id)
	end

	--RIG SKIN BOX
	addRigSkinControls(panel)

	--GLOVES
	addGloveControls(panel)
end

local function addBinder(panel, text, convar)
	local container = vgui.Create("DPanel", panel)
	container:SetTall(30)
	container:DockPadding(10, 2, 10, 2)

	function container:Paint(w, h)
		surface.SetDrawColor(250, 250, 250, 255)
		self:DrawFilledRect()
	end

	local inputs = mwc_input.GetUnpackedInputs(LocalPlayer(), convar)

	local label = vgui.Create("DLabel", container)
	label:SetText(text)
	label:SetTextColor(Color(0, 0, 0, 255))
	label:Dock(LEFT)

	local binderLeft = vgui.Create("DBinder", container)
	binderLeft:Dock(RIGHT)
	binderLeft:SetWide(100)
	binderLeft:SetValue(inputs[1] || 0)
	
	local binderRight = vgui.Create("DBinder", container)
	binderRight:Dock(RIGHT)
	binderRight:SetWide(100)
	binderRight:SetValue(inputs[2] || 0)

	function binderLeft:OnChange(iNum)
		mwc_input.PackInputs(convar, binderLeft:GetValue(), binderRight:GetValue())
	end

	function binderRight:OnChange(iNum)
		mwc_input.PackInputs(convar, binderLeft:GetValue(), binderRight:GetValue())
	end

	panel:AddItem(container)
end

hook.Add("PopulateToolMenu", "MWC_MenuSettings", function()
	spawnmenu.AddToolMenuOption("Options", "mwc_options", "mwc_vmodel", MWCLTL.Get("SpawnMenu_VM_Title"), "", "", function(panel)
		panel:ClearControls()
		
		panel:NumSlider(MWCLTL.Get("SpawnMenu_VM_Text1"), "mwc_fx_vmfov", 0.5, 1.5, 2)
		panel:NumSlider(MWCLTL.Get("SpawnMenu_VM_Text2"), "mwc_fx_vmfov_ads", 0.5, 1.5, 2)
		panel:ControlHelp(MWCLTL.Get("SpawnMenu_VM_Help1"))

		panel:NumSlider(MWCLTL.Get("SpawnMenu_VM_Text3"), "mwc_fx_vmposx", -5, 5, 1)
		panel:NumSlider(MWCLTL.Get("SpawnMenu_VM_Text4"), "mwc_fx_vmposy", -5, 5, 1)
		panel:NumSlider(MWCLTL.Get("SpawnMenu_VM_Text5"), "mwc_fx_vmposz", -5, 5, 1)

		local divider = vgui.Create("DPanel", panel)
		divider:SetTall(4)
		panel:AddItem(divider)

		panel:Help(MWCLTL.Get("SpawnMenu_VM_Help2"))
		addRigControls(panel)
	end)
	
	spawnmenu.AddToolMenuOption("Options", "mwc_options", "mwc_hud", MWCLTL.Get("SpawnMenu_HUD_Title"), "", "", function(panel)
		panel:ClearControls()
		
		panel:Help(MWCLTL.Get("SpawnMenu_HUD_Help0"))
		
		local DermaColorCombo = vgui.Create("DColorCombo", panel)
		DermaColorCombo:SetColor(string.ToColor(GetConVar("mwc_hud_xhaircolor"):GetString()))
		function DermaColorCombo:OnValueChanged(col)
			RunConsoleCommand("mwc_hud_xhaircolor", string.FromColor(col))
		end
		
		panel:AddItem(DermaColorCombo)

		local divider = vgui.Create("DPanel", panel)
		divider:SetTall(4)
		panel:AddItem(divider)

		local method = math.Clamp(GetConVar("mwc_hud_xhair"):GetInt(), 0, 2)
		local combo = panel:ComboBox(MWCLTL.Get("SpawnMenu_HUD_Text1"), "mwc_hud_xhair")
		combo:SetWide(200)
		combo:SetSortItems(false)
		combo:AddChoice(MWCLTL.Get("SpawnMenu_HUD_Text5"), 0, method == 0)
		combo:AddChoice(MWCLTL.Get("SpawnMenu_HUD_Text6"), 1, method == 1)
		combo:AddChoice(MWCLTL.Get("SpawnMenu_HUD_Text7"), 2, method == 2)
		
		panel:ControlHelp("Static keeps the crosshair centered while the arms still follow spread.")
		panel:CheckBox(MWCLTL.Get("SpawnMenu_HUD_Text2"), "mwc_hud_xhairdot")
		panel:ControlHelp("Show a center dot when hip firing.")
		
		divider = vgui.Create("DPanel", panel)
		divider:SetTall(4)
		panel:AddItem(divider)
		
		panel:CheckBox(MWCLTL.Get("SpawnMenu_HUD_Text3"), "mwc_hud_firemode")
		panel:ControlHelp(MWCLTL.Get("SpawnMenu_HUD_Help3"))
		
		panel:CheckBox(MWCLTL.Get("SpawnMenu_HUD_Text4"), "mwc_hud_controls")
		panel:ControlHelp(MWCLTL.Get("SpawnMenu_HUD_Help4"))
		
		panel:CheckBox(MWCLTL.Get("SpawnMenu_Effs_Text1"), "mwc_fx_debris")
		panel:ControlHelp(MWCLTL.Get("SpawnMenu_Effs_Help1"))

		panel:CheckBox(MWCLTL.Get("SpawnMenu_Effs_Text2"), "mwc_fx_blur")
		panel:ControlHelp(MWCLTL.Get("SpawnMenu_Effs_Help2"))

		panel:CheckBox("Contextual Lean", "mwc_cl_contextual_lean")
		panel:ControlHelp("Lean out around cover while aiming.")

		panel:CheckBox("2D Scopes (MW2 / MW3)", "mwc_cl_scope_2d")
		panel:ControlHelp("Use 2D fullscreen overlays for MW2 and MW3 scopes.")

		panel:NumSlider("Dual Render Rate (Hz)", "mwc_fx_dualrender_hz", 0, 144, 0)
		panel:ControlHelp("Refresh rate for dual-render scopes. Zero runs every frame.")
		
		panel:CheckBox(MWCLTL.Get("SpawnMenu_Effs_Text3"), "mwc_fx_laser_weaponcolor")
		panel:ControlHelp(MWCLTL.Get("SpawnMenu_Effs_Help3"))

		panel:CheckBox("Muzzle Heat Distortion", "mwc_ghostsfx_heat_distortion")
		panel:ControlHelp("Show heat haze from Ghosts weapon muzzles.")
	end)
	
	spawnmenu.AddToolMenuOption("Options", "mwc_options", "mwc_controls", MWCLTL.Get("SpawnMenu_Cont_Title"), "", "", function(panel)
		panel:ClearControls()
		
		panel:NumSlider(MWCLTL.Get("SpawnMenu_Cont_Text11"), "mwc_sensitivity_ads", 0.01, 2, 2)
		panel:ControlHelp(MWCLTL.Get("SpawnMenu_Cont_Help7"))

		panel:CheckBox(MWCLTL.Get("SpawnMenu_Cont_Text1"), "mwc_toggleaim")
		panel:ControlHelp(MWCLTL.Get("SpawnMenu_Cont_Help1"))
		
		panel:CheckBox(MWCLTL.Get("SpawnMenu_Cont_Text2"), "mwc_autoreload")
		panel:ControlHelp(MWCLTL.Get("SpawnMenu_Cont_Help2"))
		
		panel:CheckBox(MWCLTL.Get("SpawnMenu_Cont_Text3"), "mwc_manualrechamber")
		panel:ControlHelp(MWCLTL.Get("SpawnMenu_Cont_Help3"))

		panel:CheckBox(MWCLTL.Get("SpawnMenu_Cont_Text4"), "mwc_aimassist")
		panel:ControlHelp(MWCLTL.Get("SpawnMenu_Cont_Help6"))

		panel:CheckBox("Remember Underbarrels", "mwc_underbarrelswitch")
		panel:ControlHelp("Keep underbarrels active when switching weapons.")

		panel:CheckBox("Save Firemode", "mwc_save_firemode")
		panel:ControlHelp("Remember each weapon's firemode choice across deaths.")

		local divider = vgui.Create("DPanel", panel)
		divider:SetTall(4)
		panel:AddItem(divider)

		local method = math.Clamp(GetConVar("mwc_presetspawnmethod"):GetInt(), 0, 4)
		local combo = panel:ComboBox(MWCLTL.Get("SpawnMenu_Cont_Text5"), "mwc_presetspawnmethod")
		combo:SetWide(200)
		combo:SetSortItems(false)
		combo:AddChoice(MWCLTL.Get("SpawnMenu_Cont_Text6"), 0, method == 0)
		combo:AddChoice(MWCLTL.Get("SpawnMenu_Cont_Selected") or "Selected", 1, method == 1)
		combo:AddChoice(MWCLTL.Get("SpawnMenu_Cont_Text7"), 2, method == 2)
		combo:AddChoice(MWCLTL.Get("SpawnMenu_Cont_Text8"), 3, method == 3)
		combo:AddChoice(MWCLTL.Get("SpawnMenu_Cont_Text9"), 4, method == 4)
		
		divider = vgui.Create("DPanel", panel)
		divider:SetTall(4)
		panel:AddItem(divider)

		panel:Help("Bind the same button twice to enable double tap.")
		panel:Help("Press MOUSE2 to unbind.")

		addBinder(panel, "Hold Breath", "holdbreath")
		panel:ControlHelp("Hold while aiming a scope to steady your aim.")
		addBinder(panel, "Inspect", "inspect")
		addBinder(panel, "Customize", "customize")
		addBinder(panel, "Firemode", "firemode")
		addBinder(panel, "Switch Sights", "switchsights")
		addBinder(panel, "Melee", "melee")
		addBinder(panel, "Underbarrels", "underbarrel")
		addBinder(panel, "Night Vision", "nightvision")
		panel:ControlHelp("Toggle night vision on supported scopes.")
		addBinder(panel, "Low Carry", "safety")
		addBinder(panel, "Holster", "holster")
		panel:ControlHelp("⬆ Press again while inspecting to stop animation.")

		panel:NumSlider("Double Tap Delay", "mwc_binds_doubletap_delay", 0.1, 1, 1)
	end)
	
	spawnmenu.AddToolMenuOption("Options", "mwc_options", "mwc_debug", MWCLTL.Get("SpawnMenu_Debug_Title"), "", "", function(panel)
		panel:ClearControls()

		--fork: built for everyone and enabled for admins while shown (mwc_server_settings); it was decided once when
		--built, and its server ConVars could only be changed from the server console
		panel:ControlHelp("Server admins can access these settings.")

		panel:CheckBox(MWCLTL.Get("SpawnMenu_Debug_Text1"), "mwc_debug_freeview")
		panel:ControlHelp(MWCLTL.Get("SpawnMenu_Debug_Help1"))
		
		panel:CheckBox(MWCLTL.Get("SpawnMenu_Debug_Text4"), "mwc_debug_crosshair")
		panel:ControlHelp(MWCLTL.Get("SpawnMenu_Debug_Help3"))
		
		panel:CheckBox(MWCLTL.Get("SpawnMenu_Debug_Text7"), "mwc_debug_range")
		panel:ControlHelp(MWCLTL.Get("SpawnMenu_Debug_Help6"))
		
		panel:CheckBox(MWCLTL.Get("SpawnMenu_Debug_Text8"), "mwc_debug_projectiles")
		panel:ControlHelp(MWCLTL.Get("SpawnMenu_Debug_Help7"))

		panel:CheckBox("Ghosts Hitreg Debug", "mwc_debug_hitreg")
		panel:ControlHelp("Draw Ghosts hitreg traces, rewound hitboxes, and unacknowledged client hits (requires developer 1).")
		
		panel:CheckBox(MWCLTL.Get("SpawnMenu_Debug_Text9"), "mwc_debug_vmrender")
		panel:ControlHelp(MWCLTL.Get("SpawnMenu_Debug_Help8"))
		
		panel:CheckBox(MWCLTL.Get("SpawnMenu_Debug_Text10"), "mwc_debug_wmrender")
		panel:ControlHelp(MWCLTL.Get("SpawnMenu_Debug_Help9"))

		local magEntry = panel:TextEntry(MWCLTL.Get("SpawnMenu_Debug_Text11"), "mwc_debug_mag")
		magEntry:SetNumeric(true)
		magEntry:SetUpdateOnType(false)
		panel:ControlHelp(MWCLTL.Get("SpawnMenu_Debug_Help10"))

		mwc_server_settings.Route(panel, true)
	end)

	spawnmenu.AddToolMenuOption("Options", "mwc_options", "mwc_svcontrols", MWCLTL.Get("SpawnMenu_SC_Title"), "", "", function(panel)
		panel:ClearControls()

		--fork: as the Debug panel, built for everyone, enabled for admins, set through the server (mwc_server_settings)
		panel:ControlHelp("Server admins can access these settings.")

		panel:NumSlider(MWCLTL.Get("SpawnMenu_SC_Text1"), "mwc_sv_pvpdamage", 0, 5, 1)
		panel:ControlHelp(MWCLTL.Get("SpawnMenu_SC_Help1"))
		
		panel:NumSlider(MWCLTL.Get("SpawnMenu_SC_Text2"), "mwc_sv_pvedamage", 0, 5, 1)
		panel:ControlHelp(MWCLTL.Get("SpawnMenu_SC_Help2"))
		
		panel:NumSlider(MWCLTL.Get("SpawnMenu_SC_Text3"), "mwc_sv_recoil", 0, 5, 1)
		panel:ControlHelp(MWCLTL.Get("SpawnMenu_SC_Help3"))
		
		panel:NumSlider(MWCLTL.Get("SpawnMenu_SC_Text4"), "mwc_sv_accuracy", 0.1, 5, 1)
		panel:ControlHelp(MWCLTL.Get("SpawnMenu_SC_Help4"))

		panel:NumSlider(MWCLTL.Get("SpawnMenu_SC_Text5"), "mwc_sv_range", 0, 5, 1)
		panel:ControlHelp(MWCLTL.Get("SpawnMenu_SC_Help5"))

		panel:NumSlider("Flinch Multiplier", "mwc_sv_flinch", 0, 5, 2)
		panel:ControlHelp("Change aim flinch when taking damage. Zero turns it off.")

		local quickMelee = GetConVar("mwc_sv_quickmelee"):GetInt()
		local quickMeleeCombo = panel:ComboBox("Quick Melee", "mwc_sv_quickmelee")
		quickMeleeCombo:SetWide(200)
		quickMeleeCombo:SetSortItems(false)
		for style, melee in SortedPairs(mwc_quick_knife.Styles()) do
			quickMeleeCombo:AddChoice(melee.Name, style, quickMelee == style)
		end
		panel:ControlHelp("Which game's quick melee: its damage, reach, lunge, timing and look.")
		panel:CheckBox("Insane Commando Lunge", "mwc_sv_insane_commando_lunge")
		panel:ControlHelp("Teleport to your target on melee with Commando.")

		mwc_hitreg.BuildMenu(panel)

		panel:NumSlider("Modern CoD Near-Miss", "mwc_sv_projectile_nearmiss", 0, 6, 1)
		panel:ControlHelp("Modern CoD projectile near-miss hull half-size in Source units (0 disables).")

		panel:NumSlider("Ghosts Near-Miss", "mwc_sv_ghosts_nearmiss", 0, 6, 1)
		panel:ControlHelp("CoD Ghosts actor head/body near-miss allowance in Source units (0 disables).")

		panel:CheckBox("Ghosts Dual Render", "mwc_sv_ghosts_dualrender")
		panel:ControlHelp("Zoom only through 3x+ scope lenses, blurring the outside view.")

		panel:CheckBox("Scope Glint", "mwc_sv_scope_glint")
		panel:ControlHelp("Allow light-based scope glint on optics.")

		panel:CheckBox(MWCLTL.Get("SpawnMenu_SC_Text6"), "mwc_sv_aimassist")
		panel:ControlHelp(MWCLTL.Get("SpawnMenu_SC_Help6"))

		panel:CheckBox(MWCLTL.Get("SpawnMenu_SC_Text7"), "mwc_sv_breathing")
		panel:ControlHelp(MWCLTL.Get("SpawnMenu_SC_Help7"))
		
		panel:CheckBox(MWCLTL.Get("SpawnMenu_SC_Text8"), "mwc_sv_customization")
		panel:ControlHelp(MWCLTL.Get("SpawnMenu_SC_Help8"))

		panel:CheckBox("Save Attachments", "mwc_sv_save_attachments")
		panel:ControlHelp("Remember each weapon's attachments when spawning it again.")

		panel:CheckBox(MWCLTL.Get("SpawnMenu_SC_Text11"), "mwc_sv_firstdraws")
		panel:ControlHelp(MWCLTL.Get("SpawnMenu_SC_Help11"))
		
		panel:CheckBox(MWCLTL.Get("SpawnMenu_SC_Text12"), "mwc_sv_sprintreloads")
		panel:ControlHelp(MWCLTL.Get("SpawnMenu_SC_Help12"))

		panel:CheckBox(MWCLTL.Get("SpawnMenu_SC_Text13"), "mwc_sv_sprintgcal")
		panel:ControlHelp(MWCLTL.Get("SpawnMenu_SC_Help13"))
		
		panel:TextEntry(MWCLTL.Get("SpawnMenu_SC_Text10"), "mwc_sv_customization_limit")
		panel:ControlHelp(MWCLTL.Get("SpawnMenu_SC_Help10"))

		mwc_weapon_packs.BuildMenu(panel)

		mwc_server_settings.Route(panel)
	end)

	spawnmenu.AddToolMenuOption("Options", "mwc_options", "mwc_npc_config", "NPC Config", "", "", function(panel)
		-- NPC Spawns: Vanilla / Randomized MWC / Specific MWC Weapon (with icon + name dropdown picker)
		local cvNpcMode = GetConVar("mwc_sv_npc_weapons")
		local cvNpcClass = GetConVar("mwc_sv_npc_weapon_class")
		local npcMode = cvNpcMode and math.Clamp(cvNpcMode:GetInt(), 0, 3) or 0
		local npcCombo = panel:ComboBox("NPC Spawns", "mwc_sv_npc_weapons")
		npcCombo:SetWide(200)
		npcCombo:SetSortItems(false)
		npcCombo:AddChoice("Vanilla Weapons", 0, npcMode == 0)
		npcCombo:AddChoice("Randomized Weapons", 1, npcMode == 1)
		npcCombo:AddChoice("Specific Weapon", 2, npcMode == 2)
		npcCombo:AddChoice("Match Original", 3, npcMode == 3)
		panel:ControlHelp("Choose what weapons gun-using NPCs spawn with.")

		local specificHolder = vgui.Create("DPanel", panel)
		specificHolder:SetPaintBackground(false)
		specificHolder:SetTall(62)

		local specLabel = vgui.Create("DLabel", specificHolder)
		specLabel:SetText("Specific MWC Weapon")
		specLabel:SetTextColor(Color(40, 40, 40))
		specLabel:Dock(TOP)
		specLabel:DockMargin(0, 0, 0, 4)

		local pickerBtn = vgui.Create("DButton", specificHolder)
		pickerBtn:Dock(TOP)
		pickerBtn:SetTall(42)
		pickerBtn:SetText("")

		local activePopup
		local selectedIconMat
		local selectedName = "Select MWC Weapon..."

		local function refreshSelected()
			local cls = cvNpcClass and cvNpcClass:GetString() or ""
			local listItems = MWC_NPCWeapons and MWC_NPCWeapons.GetEligibleWeapons() or {}
			selectedIconMat = nil
			selectedName = "Select MWC Weapon..."
			for _, item in ipairs(listItems) do
				if item.class == cls then
					selectedName = item.name
					local mat = Material(item.icon)
					selectedIconMat = not mat:IsError() and mat or nil
					break
				end
			end
		end
		refreshSelected()

		pickerBtn.Paint = function(self, w, h)
			local hovered = self:IsHovered() and self:IsEnabled()
			draw.RoundedBox(4, 0, 0, w, h, hovered and Color(58, 62, 70) or Color(44, 47, 54))
			surface.SetDrawColor(hovered and Color(120, 180, 255) or Color(90, 95, 105))
			surface.DrawOutlinedRect(0, 0, w, h, 1)
			local textX = 10
			if selectedIconMat then
				surface.SetMaterial(selectedIconMat)
				surface.SetDrawColor(255, 255, 255, self:IsEnabled() and 255 or 120)
				surface.DrawTexturedRect(6, 5, 32, 32)
				textX = 46
			end
			draw.SimpleText(selectedName, "DermaDefaultBold", textX, h * 0.5,
				self:IsEnabled() and Color(240, 240, 240) or Color(150, 150, 150),
				TEXT_ALIGN_LEFT, TEXT_ALIGN_CENTER)
			draw.SimpleText("v", "DermaDefaultBold", w - 14, h * 0.5,
				Color(200, 200, 200), TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)
		end

		local function openWeaponDropdown()
			if IsValid(activePopup) then
				activePopup:Remove()
				activePopup = nil
				return
			end
			if not mwc_server_settings.CanEdit(LocalPlayer()) then return end

			local bx, by = pickerBtn:LocalToScreen(0, pickerBtn:GetTall())
			local popW = math.max(pickerBtn:GetWide(), 320)
			local popH = math.min(420, ScrH() - by - 20)
			if popH < 200 then
				popH = 380
				by = math.max(20, by - pickerBtn:GetTall() - popH)
			end

			local popup = vgui.Create("DPanel")
			popup:SetSize(popW, popH)
			popup:SetPos(math.Clamp(bx, 8, ScrW() - popW - 8), by)
			popup:MakePopup()
			popup:SetKeyboardInputEnabled(true)
			popup:SetDrawOnTop(true)
			popup.Paint = function(_, w, h)
				draw.RoundedBox(6, 0, 0, w, h, Color(28, 30, 35, 250))
				surface.SetDrawColor(100, 110, 125, 255)
				surface.DrawOutlinedRect(0, 0, w, h, 1)
			end
			activePopup = popup

			local topBar = vgui.Create("DPanel", popup)
			topBar:Dock(TOP)
			topBar:SetTall(30)
			topBar:DockMargin(6, 6, 6, 4)
			topBar:SetPaintBackground(false)

			local searchBox = vgui.Create("DTextEntry", topBar)
			searchBox:Dock(FILL)
			searchBox:SetPlaceholderText("Search MWC weapons...")
			searchBox:SetUpdateOnType(true)

			local closeBtn = vgui.Create("DButton", topBar)
			closeBtn:Dock(RIGHT)
			closeBtn:SetWide(26)
			closeBtn:DockMargin(4, 0, 0, 0)
			closeBtn:SetText("X")
			closeBtn.DoClick = function()
				if IsValid(popup) then popup:Remove() end
			end

			local scroll = vgui.Create("DScrollPanel", popup)
			scroll:Dock(FILL)
			scroll:DockMargin(6, 0, 6, 6)

			local grid = vgui.Create("DIconLayout", scroll)
			grid:Dock(FILL)
			grid:SetSpaceX(6)
			grid:SetSpaceY(6)

			local allItems = MWC_NPCWeapons and MWC_NPCWeapons.GetEligibleWeapons(true) or {}

			local function populateGrid(filterText)
				grid:Clear()
				local query = (filterText or ""):lower()
				local curClass = cvNpcClass and cvNpcClass:GetString() or ""
				local cardW = math.floor((popW - 42) / 3)
				cardW = math.Clamp(cardW, 88, 120)
				local cardH = cardW + 22

				for _, item in ipairs(allItems) do
					if query == "" or item.name:lower():find(query, 1, true)
						or item.class:lower():find(query, 1, true) then
						local card = grid:Add("DButton")
						card:SetSize(cardW, cardH)
						card:SetText("")
						card:SetTooltip(item.name .. " (" .. item.class .. ")")
						local mat = Material(item.icon)
						local hasMat = not mat:IsError()
						local isSelected = item.class == curClass

						card.Paint = function(self, w, h)
							local bg = isSelected and Color(46, 76, 118)
								or (self:IsHovered() and Color(56, 60, 70) or Color(38, 41, 48))
							draw.RoundedBox(4, 0, 0, w, h, bg)
							if isSelected or self:IsHovered() then
								surface.SetDrawColor(isSelected and Color(110, 175, 255) or Color(120, 125, 138))
								surface.DrawOutlinedRect(0, 0, w, h, 1)
							end
							local iconSize = w - 12
							if hasMat then
								surface.SetMaterial(mat)
								surface.SetDrawColor(255, 255, 255, 255)
								surface.DrawTexturedRect(6, 4, iconSize, iconSize)
							end
							draw.SimpleText(item.name, "DermaDefault", w * 0.5, h - 11,
								Color(240, 240, 240), TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)
						end

						card.DoClick = function()
							mwc_server_settings.Request("mwc_sv_npc_weapon_class", item.class)
							selectedName = item.name
							selectedIconMat = hasMat and mat or nil
							if IsValid(popup) then popup:Remove() end
						end
					end
				end
				grid:InvalidateLayout(true)
			end

			searchBox.OnValueChange = function(_, val)
				populateGrid(val)
			end
			populateGrid("")

			popup.Think = function(self)
				if not IsValid(pickerBtn) or not pickerBtn:IsVisible() then
					self:Remove()
					return
				end
				if input.IsMouseDown(MOUSE_LEFT) or input.IsMouseDown(MOUSE_RIGHT) then
					local mx, my = gui.MousePos()
					local px, py = self:LocalToScreen(0, 0)
					local pw, ph = self:GetSize()
					local bpx, bpy = pickerBtn:LocalToScreen(0, 0)
					local bpw, bph = pickerBtn:GetSize()
					local inPopup = mx >= px and mx <= px + pw and my >= py and my <= py + ph
					local inBtn = mx >= bpx and mx <= bpx + bpw and my >= bpy and my <= bpy + bph
					if not inPopup and not inBtn then
						self:Remove()
					end
				end
			end
		end

		pickerBtn.DoClick = openWeaponDropdown
		panel:AddItem(specificHolder)

		local lastMode, lastCls
		local function updateSpecificVisibility(force)
			local curMode = cvNpcMode and cvNpcMode:GetInt() or 0
			local curCls = cvNpcClass and cvNpcClass:GetString() or ""
			if curCls ~= lastCls then
				lastCls = curCls
				refreshSelected()
			end
			local allowed = mwc_server_settings.CanEdit(LocalPlayer())
			if pickerBtn:IsEnabled() ~= allowed then
				pickerBtn:SetEnabled(allowed)
			end
			if force or curMode ~= lastMode then
				lastMode = curMode
				local show = curMode == 2
				specificHolder:SetVisible(show)
				specificHolder:SetTall(show and 62 or 0)
				if not show and IsValid(activePopup) then activePopup:Remove() end
				panel:InvalidateLayout(true)
			end
		end

		-- Run on npcCombo (always visible) since VGUI stops calling Think on hidden panels.
		local baseComboThink = npcCombo.Think
		npcCombo.Think = function(self, ...)
			if baseComboThink then baseComboThink(self, ...) end
			if IsValid(specificHolder) then
				updateSpecificVisibility(false)
			end
		end
		updateSpecificVisibility(true)

		panel:NumSlider("NPC Damage Multiplier", "mwc_sv_npc_damage", 0, 5, 2)
		panel:ControlHelp("Change damage dealt by NPCs using MWC weapons.")

		panel:NumSlider("NPC Spread Multiplier", "mwc_sv_npc_spread", 0.1, 5, 2)
		panel:ControlHelp("Change bullet spread for NPCs using MWC weapons.")

		panel:CheckBox("NPC Weapon Drops", "mwc_sv_npc_weapon_drops")
		panel:ControlHelp("Allow NPCs using MWC weapons to drop their weapon on death.")

		-- Weapon Restrictions (Weapon Class or Ammo Type)
		local cvRestrictMode = GetConVar("mwc_sv_npc_restrict_mode")
		local rMode = cvRestrictMode and math.Clamp(cvRestrictMode:GetInt(), 0, 1) or 0
		local restrictCombo = panel:ComboBox("Restriction Mode", "mwc_sv_npc_restrict_mode")
		restrictCombo:SetWide(200)
		restrictCombo:SetSortItems(false)
		restrictCombo:AddChoice("Weapon Class", 0, rMode == 0)
		restrictCombo:AddChoice("Ammo Type", 1, rMode == 1)
		panel:ControlHelp("Filter randomized NPC weapon spawns by weapon class or ammo type.")

		local classAllowRows = {}
		for _, def in ipairs(MWC_NPCWeapons and MWC_NPCWeapons.WEAPON_CLASSES or {}) do
			local cb = panel:CheckBox("Allow " .. def.name, "mwc_sv_npc_allow_class_" .. def.id)
			classAllowRows[#classAllowRows + 1] = cb:GetParent()
		end

		local ammoAllowRows = {}
		for _, def in ipairs(MWC_NPCWeapons and MWC_NPCWeapons.AMMO_TYPES or {}) do
			local cb = panel:CheckBox("Allow " .. def.name, "mwc_sv_npc_allow_ammo_" .. def.id)
			ammoAllowRows[#ammoAllowRows + 1] = cb:GetParent()
		end

		-- Per-Category Damage Multipliers (Weapon Class or Ammo Type)
		local cvDmgMode = GetConVar("mwc_sv_npc_dmg_mode")
		local dMode = cvDmgMode and math.Clamp(cvDmgMode:GetInt(), 0, 1) or 0
		local dmgCombo = panel:ComboBox("Damage Scaling Mode", "mwc_sv_npc_dmg_mode")
		dmgCombo:SetWide(200)
		dmgCombo:SetSortItems(false)
		dmgCombo:AddChoice("Weapon Class", 0, dMode == 0)
		dmgCombo:AddChoice("Ammo Type", 1, dMode == 1)
		panel:ControlHelp("Reduce or scale NPC damage per weapon class or ammo type (1.0 = normal, 0.5 = 50% reduction).")

		local classDmgRows = {}
		for _, def in ipairs(MWC_NPCWeapons and MWC_NPCWeapons.WEAPON_CLASSES or {}) do
			local sl = panel:NumSlider(def.name, "mwc_sv_npc_dmg_class_" .. def.id, 0, 2, 2)
			classDmgRows[#classDmgRows + 1] = sl:GetParent()
		end

		local ammoDmgRows = {}
		for _, def in ipairs(MWC_NPCWeapons and MWC_NPCWeapons.AMMO_TYPES or {}) do
			local sl = panel:NumSlider(def.name, "mwc_sv_npc_dmg_ammo_" .. def.id, 0, 2, 2)
			ammoDmgRows[#ammoDmgRows + 1] = sl:GetParent()
		end

		local function setRowGroupVisible(rows, show)
			for _, row in ipairs(rows) do
				if IsValid(row) then
					if row:GetTall() > 0 then row.m_OrigTall = row:GetTall() end
					row:SetVisible(show)
					if show then
						row:SizeToChildren(false, true)
						if row:GetTall() <= 0 then row:SetTall(row.m_OrigTall or 24) end
					else
						row:SetTall(0)
					end
				end
			end
		end

		local lastRMode, lastDMode
		local function updateModeRows(force)
			local curR = cvRestrictMode and cvRestrictMode:GetInt() or 0
			local curD = cvDmgMode and cvDmgMode:GetInt() or 0
			local changed = false
			if force or curR ~= lastRMode then
				lastRMode = curR
				setRowGroupVisible(classAllowRows, curR == 0)
				setRowGroupVisible(ammoAllowRows, curR == 1)
				changed = true
			end
			if force or curD ~= lastDMode then
				lastDMode = curD
				setRowGroupVisible(classDmgRows, curD == 0)
				setRowGroupVisible(ammoDmgRows, curD == 1)
				changed = true
			end
			if changed then
				panel:InvalidateLayout(true)
			end
		end

		local baseRestrictThink = restrictCombo.Think
		restrictCombo.Think = function(self, ...)
			if baseRestrictThink then baseRestrictThink(self, ...) end
			updateModeRows(false)
		end
		updateModeRows(true)

		mwc_server_settings.Route(panel)
	end)
end)

local function createSpawnIcon(w, propPanel)
	return spawnmenu.CreateContentIcon(w.ScriptedEntityType or "weapon", propPanel, {
		nicename = w.PrintName or w.ClassName,
		spawnname = w.ClassName,
		material = w.IconOverride or "entities/" .. w.ClassName .. ".png",
		admin = w.AdminOnly
	})
end

--sub categories
hook.Add("PopulateWeapons", "AddWeaponContentMWC", function(pnlContent, tree, node)
	timer.Simple(0, function()
		if (not IsValid(pnlContent) or not IsValid(tree)) then return end
		mwc_weapon_packs.SyncWeaponList()
		local weaponsList = mwc_weapon_packs.GetSavedWeapons()
		local mgbaseWeapons = {}
		local trackedNodes = {}
		
		--look into every weapon and see if they're from mgbase
		for _, weapon in pairs(weaponsList) do
			--fork: only what GMod's own weapons tab and search list (Spawnable): the One Man Army bag comes from its perk alone
			if (weapon.Spawnable and (weapons.IsBasedOn(weapon.ClassName, "mwc_base") or weapon.ClassName == "mw_infil_flare")) then
				if (mgbaseWeapons[weapon.Category] == nil) then
					mgbaseWeapons[weapon.Category] = {}
				end

				--keep them for later if so
				table.insert(mgbaseWeapons[weapon.Category], weapon)
			end
		end
		for _, weapon in pairs(list.Get("Weapon")) do
			if (weapon.Spawnable and weapon.ClassName == "mw_infil_flare") then
				if (mgbaseWeapons[weapon.Category] == nil) then
					mgbaseWeapons[weapon.Category] = {}
				end
				table.insert(mgbaseWeapons[weapon.Category], weapon)
			end
		end

		local function buildCategoryManifest(categoryName)
			local manifest = {
				["Other"] = {} --default header
			}
			local count = 0
			local currentList = list.Get("Weapon")
			for _, weapon in pairs(currentList) do
				if (weapon.Category == categoryName and weapon.Spawnable
					and (weapons.IsBasedOn(weapon.ClassName, "mwc_base") or weapon.ClassName == "mw_infil_flare")
					and mwc_weapon_packs.IsClassEnabled(weapon.ClassName)) then
					local actualWeapon = weapons.Get(weapon.ClassName)
					local sub = actualWeapon and actualWeapon.SubCategory or "Other"
					if (manifest[sub] == nil) then
						manifest[sub] = {}
					end
					table.insert(manifest[sub], weapon)
					count = count + 1
				end
			end
			return manifest, count
		end

		--loop through all weapon categories
		for _, categoryNode in pairs(tree:Root():GetChildNodes()) do
			--if the text matches the categories we saved before we replace DoPopulate
			local categoryTitle = categoryNode:GetText()
			if (mgbaseWeapons[categoryTitle] != nil) then
				categoryNode:SetIcon("mwc/icons/mw2_shared/spawnmenu_akimbo.png")
				trackedNodes[#trackedNodes + 1] = {node = categoryNode, title = categoryTitle}

				categoryNode.DoPopulate = function(self)
					-- If we've already populated it - forget it.
					if (self.PropPanel) then return end

					local manifest = buildCategoryManifest(categoryTitle)
					local currentList = list.Get("Weapon")

					-- Create the container panel
					self.PropPanel = vgui.Create("ContentContainer", pnlContent)
					self.PropPanel:SetVisible(false)
					self.PropPanel:SetTriggerSpawnlistChange(false)

					for categoryName, weps in SortedPairs(manifest) do
						if (#weps <= 0) then
							continue
						end

						--create header
						local label = vgui.Create("ContentHeader", container)
						label:SetText(categoryName)

						self.PropPanel:Add(label)

						--this is copy from gmod
						for _, ent in SortedPairsByMemberValue(weps, "PrintName") do
							local icon = createSpawnIcon(ent, self.PropPanel)
							local oldPaint = icon.Paint
							local we = weapons.Get(ent.ClassName)
							local bPossibleBlueprint = we.Base != "mwc_base"

							if (bPossibleBlueprint) then
								icon.DoClick = function()
									RunConsoleCommand("gm_giveswep", ent.ClassName)
									surface.PlaySound(we.BlueprintSound || "mwc/ghosts_sfx/ui/mp_card_slide.wav")
								end
							end

							icon.Paint = function(self, aWide, aTall)
								if (bPossibleBlueprint) then
									MWC_BlueprintIconPaint(self, aWide, aTall)
								end
								oldPaint(self, aWide, aTall)
							end

							local oldMenuExtra = icon.OpenMenuExtra
							icon.OpenMenuExtra = function(icon, menu)
								oldMenuExtra(icon, menu)
								local weaponsBasedOnMe = {}

								--blueprints
								for _, w in pairs(currentList) do
									if (weapons.IsBasedOn(w.ClassName, ent.ClassName) and mwc_weapon_packs.IsClassEnabled(w.ClassName)) then
										weaponsBasedOnMe[#weaponsBasedOnMe + 1] = w
									end
								end

								if (#weaponsBasedOnMe > 0) then
									menu:AddSpacer()

									local grid = vgui.Create("DGrid")
									grid:SetCols(math.min(#weaponsBasedOnMe, 3))
									grid:SetColWide(icon:GetWide())
									grid:SetRowHeight(icon:GetTall())

									for _, w in pairs(weaponsBasedOnMe) do
										local we = weapons.Get(w.ClassName)
										local subIcon = createSpawnIcon(w, menu)
										local oldPaint = subIcon.Paint
										subIcon.Paint = function(self, aWide, aTall)
											MWC_BlueprintIconPaint(self, aWide, aTall)
											oldPaint(self, aWide, aTall)
										end

										subIcon.DoClick = function()
											RunConsoleCommand("gm_giveswep", w.ClassName)
											surface.PlaySound(we.BlueprintSound || "mwc/ghosts_sfx/ui/mp_card_slide.wav")
										end

										subIcon.DoRightClick = function() end

										grid:AddItem(subIcon)
									end

									menu:AddPanel(grid)
								end
							end
						end
					end
				end
			end
		end

		local function refreshTrackedNodes()
			if (not IsValid(pnlContent) or not IsValid(tree)) then return end
			local selected = tree:GetSelectedItem()
			for i = 1, #trackedNodes do
				local entry = trackedNodes[i]
				local catNode = entry.node
				if (IsValid(catNode)) then
					local wasShown = (selected == catNode)
					local _, count = buildCategoryManifest(entry.title)
					if (IsValid(catNode.PropPanel)) then
						catNode.PropPanel:Remove()
					end
					catNode.PropPanel = nil
					catNode:SetVisible(count > 0)
					if (wasShown) then
						if (count > 0) then
							catNode:DoPopulate()
							pnlContent:SwitchPanel(catNode.PropPanel)
						elseif (IsValid(pnlContent.SelectedPanel)) then
							pnlContent.SelectedPanel:SetVisible(false)
						end
					end
				end
			end
			tree:InvalidateLayout(true)
			if (IsValid(tree:Root())) then
				tree:Root():InvalidateLayout(true)
			end
		end

		mwc_weapon_packs.OnChange("spawnmenu", refreshTrackedNodes)
		refreshTrackedNodes()
	end) --timer simple
end)

local specialMat = Material("gui/ps_hover.png")
local glowMat = Material("particles/fire_glow")
function MWC_BlueprintIconPaint(self, aWide, aTall)
	if (self.nextGlowSpawn == nil || CurTime() > self.nextGlowSpawn) then
		if (self.glows == nil) then
			self.glows = {}
		end

		table.insert(self.glows, {delta = 1, speed = math.random(30, 60), size = math.random(12, 24), x = math.random(6, aWide - 6), y = aWide - 16})
		self.nextGlowSpawn = CurTime() + math.random(0.3, 0.5)
	end

	surface.SetMaterial(glowMat)
	for i, glow in pairs(self.glows) do
		glow.delta = glow.delta - FrameTime()
		glow.y = glow.y - (glow.speed * FrameTime())
		surface.SetDrawColor(255, 255, 255, math.sin(math.pi * glow.delta) * 255)
		surface.DrawTexturedRectRotated(glow.x, glow.y, glow.size, glow.size, CurTime() + glow.size + glow.speed)

		if (glow.delta <= 0) then
			table.remove(self.glows, i)
		end
	end

	--surface.SetDrawColor(255, 255, 255, 255)
	--surface.SetMaterial(specialMat)
	--self:DrawTexturedRect()
end
