AddCSLuaFile()

require("mwc_math")
require("mwc_utils")
require("mwc_input")
include("weapons/mwc_base/modules/client/cl_crosshair.lua")

if (SERVER) then
    return
end

local blurMaterial = Material("mg/cursorglow")
local mwbWhite = Color(255, 255, 255, 200)
local mwbRed = Color(230, 0, 30, 255)
local mwbGrey = Color(127, 127, 127, 150)
local mwbWhiteish = Color(200, 200, 200, 150)
local mwbGreyRed = Color(100, 20, 20, 200)
local mwbShadow = Color(0, 0, 0, 90)
local mwbBindBg = Color(0, 0, 0, 150)

local function drawShadowText(text, font, x, y, color, xAlign, yAlign, shadowCol)
	draw.SimpleText(text, font, x + 1, y + 1, shadowCol or mwbShadow, xAlign, yAlign)
	draw.SimpleText(text, font, x, y, color, xAlign, yAlign)
end

local CV = {}
local function getCV(name)
	local cv = CV[name]
	if cv == nil then
		cv = GetConVar(name)
		CV[name] = cv
	end
	return cv
end

local upperCache = {}
local function cachedUpper(str)
	local u = upperCache[str]
	if u == nil then
		u = string.upper(str)
		upperCache[str] = u
	end
	return u
end

local function drawBinding(x, y, bind)
	local key = cachedUpper(input.LookupBinding(bind) or (MWCLTL.Get("HUD_Key_NotBound") .. bind))
	local scale = ScrH() / 1080
	local size = 26 * scale

	surface.SetFont("mgbase_command")
	local w = math.max(surface.GetTextSize(key) + 10 * scale, size)

	draw.RoundedBox(4, x - (w * 0.5 - 1), y - (size * 0.5 * scale - 1), w, size * scale, mwbBindBg)
	draw.SimpleText(key, "mgbase_command", x, y, mwbWhite, TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)

	return w * 0.5 + (5 * scale)
end

local function drawBaseBinding(x, y, bind)
	local bindStr = mwc_input.GetBindKeyString(bind)
	local key = cachedUpper(bindStr ~= nil and bindStr or (MWCLTL.Get("HUD_Key_NotBound") .. bind))
	local scale = ScrH() / 1080
	local size = 26 * scale

	surface.SetFont("mgbase_command")
	local w = math.max(surface.GetTextSize(key) + 10 * scale, size)

	draw.RoundedBox(4, x - (w * 0.5 - 1), y - (size * 0.5 * scale - 1), w, size * scale, mwbBindBg)
	draw.SimpleText(key, "mgbase_command", x, y, mwbWhite, TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)

	return w * 0.5 + (5 * scale)
end

function SWEP:DrawHUD()
	local owner = self:GetOwner()
	if not IsValid(owner) or not owner:IsPlayer() or owner:InVehicle() then
		return
	end

	local customizing = self:HasFlag("Customizing")
	if getCV("mgbase_hud_xhair"):GetBool() and not customizing then
		self:Crosshair()
	end

	if getCV("mgbase_debug_crosshair"):GetBool() then
		surface.SetDrawColor(0, 255, 0, 127)
		surface.DrawLine(ScrW() * 0.5 - 50, ScrH() * 0.5, ScrW() * 0.5 + 50, ScrH() * 0.5)
		surface.DrawLine(ScrW() * 0.5, ScrH() * 0.5 - 50, ScrW() * 0.5, ScrH() * 0.5 + 50)

		if self:GetSight() then
			local att = self:GetSight().m_Model:GetAttachment(mwc_utils.LookupAttachmentCached(self:GetSight().m_Model, self:GetSight().Reticle.Attachment))
			pos = att.Pos:ToScreen()
			surface.SetDrawColor(0, 150, 255, 255)
			surface.DrawLine(pos.x - 25, pos.y, pos.x + 25, pos.y)
			surface.DrawLine(pos.x, pos.y - 25, pos.x, pos.y + 25)

			if self:GetSight().ReticleHybrid then
				att = self:GetSight().m_Model:GetAttachment(mwc_utils.LookupAttachmentCached(self:GetSight().m_Model, self:GetSight().ReticleHybrid.Attachment))
				pos = att.Pos:ToScreen()
				surface.SetDrawColor(0, 150, 255, 255)
				surface.DrawLine(pos.x - 25, pos.y, pos.x + 25, pos.y)
				surface.DrawLine(pos.x, pos.y - 25, pos.x, pos.y + 25)
			end
		end

		local att = self:GetViewModel():GetAttachment(mwc_utils.LookupAttachmentCached(self:GetViewModel(), self.ViewModelOffsets.Aim.AlignAttachment || "align"))
		if att then
			-- sight position
			local pos = att.Pos:ToScreen()
			surface.SetDrawColor(255, 0, 0, 127)
			surface.DrawLine(pos.x - 50, pos.y, pos.x + 50, pos.y)
			surface.DrawLine(pos.x, pos.y - 50, pos.x, pos.y + 50)

			-- sight angle
			local pos = (att.Pos + att.Ang:Forward() * 1000):ToScreen()
			local diffX, diffY = (pos.x - (ScrW() * 0.5)), (pos.y - (ScrH() * 0.5))
			local centerX, centerY = ScrW() * 0.5, ScrH() * 0.5
			surface.SetDrawColor(255, 0, 255, 255)
			surface.DrawLine(centerX, centerY, centerX + (diffX * 10), centerY + (diffY * 10))

			draw.SimpleText(MWCLTL.Get("HUD_Debug_Text3")..math.Round(diffX, 2)..", "..math.Round(diffY, 2), "mgbase_command", ScrW() * 0.2, ScrH() * 0.3 - 60, Color(200, 0, 50, 255), TEXT_ALIGN_LEFT, TEXT_ALIGN_BOTTOM)
			draw.SimpleText(MWCLTL.Get("HUD_Debug_Text1"), "DermaDefault", ScrW() * 0.2, ScrH() * 0.3 - 45, Color(0, 0, 0, 255), TEXT_ALIGN_LEFT, TEXT_ALIGN_BOTTOM)
			draw.SimpleText(MWCLTL.Get("HUD_Debug_Text2"), "DermaDefault", ScrW() * 0.2, ScrH() * 0.3 - 30, Color(0, 0, 0, 255), TEXT_ALIGN_LEFT, TEXT_ALIGN_BOTTOM)
			draw.SimpleText(MWCLTL.Get("HUD_Debug_Text4"), "DermaDefault", ScrW() * 0.2, ScrH() * 0.3 - 15, Color(0, 0, 0, 255), TEXT_ALIGN_LEFT, TEXT_ALIGN_BOTTOM)
		end
		
		-- extra debug
		draw.SimpleText(MWCLTL.Get("HUD_Debug_Text5")..math.floor(self.m_swayLerp*100), "mgbase_command", ScrW() * 0.2, ScrH() * 0.3 + 10, Color(0, 0, 200, 255), TEXT_ALIGN_LEFT, TEXT_ALIGN_BOTTOM)
	end

	if getCV("mgbase_hud_firemode"):GetBool() and not customizing then
		self:DrawFiremode()
	end

	self:DrawTrackingHUD()
	self:DrawCommands()
end

local lastFiremodeIndex = 0
local transitionAnimation = 0
local bWasLowered = false
local bWasUnderbarrel = false

function SWEP:DrawFiremode()
	if self:HasFlag("Holstering") then
		return
	end
	
	-- current firemode (outline commented out)
	local sw, sh = ScrW(), ScrH()
	local x, y = sw * 0.5, sh * 0.8
	local scale = sh / 1080
	local showControls = getCV("mgbase_hud_controls"):GetBool()

	transitionAnimation = math.min(transitionAnimation + 10 * RealFrameTime(), 1)
	local transitionPos = (24 * (1 - transitionAnimation) * scale)

	local underbarrel = self:HasFlag("UsingUnderbarrel")
	local lowered = self:HasFlag("Lowered")
	local firemode = self:GetFiremode()

	if underbarrel and self:GetUnderbarrel() ~= nil then
		if not bWasUnderbarrel then
			transitionAnimation = 0
		end
		
		if showControls then
			drawBaseBinding(x, y - 30, "underbarrel")
		end
		drawShadowText(cachedUpper(self:GetUnderbarrel().Name), "mgbase_firemode", x, y + transitionPos, mwbWhite, TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)
	elseif not lowered then
		local index = firemode

		if lastFiremodeIndex ~= index then
			transitionAnimation = 0
		end

		local name = cachedUpper(self.Firemodes[index].Name)
		drawShadowText(name, "mgbase_firemode", x, y + transitionPos, mwbWhite, TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)

		-- next firemode
		if self.Firemodes[index + 1] then
			index = index + 1
		else
			index = 1
		end

		if showControls and (#self.Firemodes > 1) then
			drawBaseBinding(x, y - 30, "firemode")
		end
		
		if firemode ~= index then
			name = cachedUpper(self.Firemodes[index].Name)
			draw.SimpleText(name, "mgbase_firemode_alt", x, y + (24 * transitionAnimation * scale), mwbGrey, TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)
		end
	else
		if not bWasLowered then
			transitionAnimation = 0
		end
		
		if showControls then
			drawBaseBinding(x, y - 30, "safety")
		end
		drawShadowText("LOWERED", "mgbase_firemode", x, y + transitionPos, mwbWhite, TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)
	end

	lastFiremodeIndex = firemode
	bWasUnderbarrel = underbarrel
	bWasLowered = lowered
end

local bipodIcon = Material("bipodicon")
local bipodDelta = 0

function SWEP:DrawBipod()
	if (!self:HasFlag("BipodDeployed")) then
		bipodDelta = 0
		return
	end

	bipodDelta = math.min(bipodDelta + RealFrameTime() * 5, 1)

	surface.SetAlphaMultiplier(bipodDelta)

	local mat = self:GetBipod().Icon
	surface.SetMaterial(bipodIcon)
	surface.SetDrawColor(255, 255, 255, 255)
	surface.DrawTexturedRect(ScrW() * 0.5 - 15, ScrH() * 0.5 + 88 + (bipodDelta * 12), 32, 30)

	surface.SetAlphaMultiplier(1)
end

function SWEP:DrawCommands()
	if not getCV("mgbase_hud_controls"):GetBool() then return end

	local sw, sh = ScrW(), ScrH()
	local scale = sh / 1080
	local aimDelta = self:GetAimDelta()

	if aimDelta > 0 then
		surface.SetAlphaMultiplier(aimDelta)
		if self:GetHybrid() then
			local x = Lerp(aimDelta, sw * 0.75, sw * 0.7)
			local y = sh * 0.5

			local w = drawBaseBinding(x, y, "switchsights")
			local label = self:GetVariableZoom() and ": CHANGE ZOOM" or ": SWITCH SIGHTS"
			draw.SimpleTextOutlined(label, "mgbase_commandSecondary", x + w, y, mwbWhite, TEXT_ALIGN_LEFT, TEXT_ALIGN_CENTER, 2, mwbShadow)
		end

		--fork: IW's hint, on a gun that can hold breath once the breath is back (mwc_breath)
		if mwc_breath.ShowHint(self) and not mwc_input.IsBindPressed(self:GetOwner(), "holdbreath") and getCV("mgbase_sv_breathing"):GetInt() > 0 then
			local x, y = sw * 0.5, sh * 0.7
			drawBaseBinding(x, y, "holdbreath")
			draw.SimpleTextOutlined(MWCLTL.Get("HUD_Commands_Text2"), "mgbase_commandSecondary", x, y + (30 * scale), mwbWhite, TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER, 2, mwbShadow)
		end

		surface.SetAlphaMultiplier(1)
	end
	
	if self:GetFlashlightAttachment() ~= nil and not self:HasFlag("Customizing") then
		surface.SetFont("mgbase_commandSecondary")
		local label = MWCLTL.Get("HUD_Commands_Text3")
		local tw = surface.GetTextSize(label) * 0.5
		local x, y = sw * 0.5 - tw - 7, sh * 0.9 - 150

		local w = drawBinding(x, y + 100, "impulse 100")
		draw.SimpleTextOutlined(label, "mgbase_commandSecondary", x + w, y + 100, mwbWhite, TEXT_ALIGN_LEFT, TEXT_ALIGN_CENTER, 2, mwbShadow)
	end
end

function SWEP:HUDShouldDraw(name)
	if (self:HasFlag("Customizing")) then
		return false
	end

	if (self:GetAimDelta() > 0 && name == "CHUDQuickInfo") then
		return false
	end

	if (self:HasFlag("Inspecting")) then
		return false
	end

	return true
end

function SWEP:DrawUnderbarrelAmmo(x, y)
	local ubTransitionAnimation = self.m_GhostsUnderbarrelHUD || 0
	local pulseDelta = math.abs(math.sin(RealTime() * 5))

	if (self:HasFlag("Holstering")) then
		ubTransitionAnimation = math.max(ubTransitionAnimation - 10 * RealFrameTime(), 0)
	else
		ubTransitionAnimation = math.min(ubTransitionAnimation + 10 * RealFrameTime(), 1)
	end

	self.m_GhostsUnderbarrelHUD = ubTransitionAnimation
	local ubTransitionPos = 20 * (1 - ubTransitionAnimation)

	surface.SetAlphaMultiplier(ubTransitionAnimation)

	if (self:Clip2() <= 0) then
		surface.SetDrawColor(mwbRed.r, mwbRed.g, mwbRed.b, 50)
		surface.SetMaterial(blurMaterial)

		local size = 30 +  (pulseDelta * 10)
		surface.DrawTexturedRect(x - (size * 0.625), y + 90 - (size * 0.2) + 2 + ubTransitionPos, size * 1.25, size * 0.4)

		draw.SimpleTextOutlined(self:Clip2(), "mgbase_firemode", x, y + 90 + ubTransitionPos, mwbRed, TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER, 2, Color(175, 25, 15, Lerp(pulseDelta, 20, 50)))
	else
		draw.SimpleTextOutlined(self:Clip2(), "mgbase_firemode", x, y + 90 + ubTransitionPos, mwbWhite, TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER, 2, Color(0, 0, 0, 20))
	end

	draw.SimpleTextOutlined(self:Ammo2(), "mgbase_firemode_alt", x, y + 115 + ubTransitionPos, self:Ammo2() <= 0 && mwbGreyRed || mwbWhiteish, TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER, 2, Color(0, 0, 0, 20))

	surface.SetAlphaMultiplier(1)
end

function SWEP:Crosshair()
	local x, y = ScrW() * 0.5, ScrH() * 0.5
	--fork: Ghosts crosshair, centred (2, Ghosts' own) or on the aim point (1)
	if getCV("mgbase_hud_xhair"):GetInt() == 1 then
		local angles = self:GetFireEyeAngles() + self:GetFireViewPunchAngles()
		local pos = (EyePos() + angles:Forward() * 4096):ToScreen()
		if pos.visible then x, y = pos.x, pos.y end
	elseif IW4 and IW4.ThirdPerson then
		--fork: MW2's third person (IW4 Player Mechanics) aims above the centre (camera_thirdPersonCrosshairOffset); the
		--aim point above already lands there, the camera being EyePos()
		y = y - IW4.ThirdPerson.CrosshairOffset(self:GetOwner()) * ScrH() * 0.5
	end

	self:DrawGhostsCrosshair(x, y)
	--fork: an underbarrel fired from its key (Ghosts' Maul) never enters underbarrel mode, so its shells always show
	local underbarrel = self:GetUnderbarrel()
	if self:HasFlag("UsingUnderbarrel") || (underbarrel != nil && underbarrel.FiresFromKey) then
		self:DrawUnderbarrelAmmo(x, y)
	else
		self.m_GhostsUnderbarrelHUD = 0
	end
	self:DrawBipod(x, y)
end

local TrackingIndicator = Material("VGUI/target_tracked.png")
function SWEP:DrawTrackingHUD() 

	if !self.TrackingInfo then return end

	if self:GetTrackedEntity():IsValid() then 
		local dir = self:GetTrackedEntity():WorldSpaceCenter() - self:GetOwner():WorldSpaceCenter()
		dir = dir:Angle()
		local screen = self:GetTrackedEntity():WorldSpaceCenter():ToScreen()
		surface.SetDrawColor(255,0,0,math.Remap(self:CalcAngleDifference(self:GetOwner():EyeAngles(),dir), 0, 3.5, 255, 0))
		surface.DrawLine(0, screen.y,ScrW(),screen.y)
		surface.DrawLine(screen.x, 0,screen.x,ScrH())
	elseif self:GetPingedEntity():IsValid() then
		local dir = self:GetPingedEntity():WorldSpaceCenter() - self:GetOwner():WorldSpaceCenter()
		dir = dir:Angle()
		local screen = self:GetPingedEntity():WorldSpaceCenter():ToScreen()
		surface.SetMaterial(TrackingIndicator)
		surface.SetDrawColor(255,0,0,math.Remap(self:CalcAngleDifference(self:GetOwner():EyeAngles(),dir), 0, 3.5, 255, 0))
		surface.DrawTexturedRect(screen.x - 30, screen.y - 30, 60, 60) 
	end
end
--FONTS
--fork: MW2's own faces: Bank Gothic Medium for the menu and HUD text at its native medium weight (heavier
--weights faux-bold it), ITC Conduit Light for the in-game hints. Bank Gothic is wide, so the slot labels and
--attachment names are a size down

local function CreateFonts()
	local scale = ScrH() / 1080

	surface.CreateFont("mgbase_firemode", {
		font = "BankGothic Md BT",
		size = 30 * scale,
		weight = 500
	})

	surface.CreateFont("mgbase_statName", {
		font = "BankGothic Md BT",
		size = 24,
		weight = 500
	})

	surface.CreateFont("mgbase_stat", {
		font = "BankGothic Md BT",
		size = 22,
		weight = 500
	})

	surface.CreateFont("mgbase_control", {
		font = "BankGothic Md BT",
		size = 22,
		weight = 500
	})

	surface.CreateFont("mgbase_statPositive", {
		font = "BankGothic Md BT",
		size = 22,
		weight = 500,
		blursize = 2
	})

	surface.CreateFont("mgbase_firemode_alt", {
		font = "BankGothic Md BT",
		size = 24 * scale,
		weight = 500
	})

	surface.CreateFont("mgbase_attSlot", {
		font = "BankGothic Md BT",
		size = 24 * scale,
		weight = 500
	})

	surface.CreateFont("mgbase_attSlotMenu", {
		font = "BankGothic Md BT",
		size = 22,
		weight = 500
	})

	surface.CreateFont("mgbase_attSlotAttachmentInUse", {
		font = "BankGothic Md BT",
		size = 22,
		weight = 500
	})

	surface.CreateFont("mgbase_attSlotAttachmentInUse_IsCosmetic", {
		font = "BankGothic Md BT",
		size = 20,
		weight = 500
	})

	surface.CreateFont("mgbase_attSlotAttachmentInUse:hover", {
		font = "BankGothic Md BT",
		size = 22,
		weight = 500,
		blursize = 1
	})

	surface.CreateFont("mgbase_attSlotMenu:hover", {
		font = "BankGothic Md BT",
		size = 22,
		weight = 500,
		blursize  = 2
	})

	surface.CreateFont("mgbase_utilityButton", {
		font = "BankGothic Md BT",
		size = 32,
		weight = 500
	})

	surface.CreateFont("mgbase_utilityButton:hover", {
		font = "BankGothic Md BT",
		size = 32,
		weight = 500,
		blursize = 1
	})

	surface.CreateFont("mgbase_attSlotMenu", {
		font = "BankGothic Md BT",
		size = 22,
		weight = 500
	})

	surface.CreateFont("mgbase_attName", {
		font = "BankGothic Md BT",
		size = 24 * scale,
		weight = 500
	})

	surface.CreateFont("mgbase_attTitle", {
		font = "BankGothic Md BT",
		size = 60 * scale,
		weight = 500
	})

	surface.CreateFont("mgbase_attTitle_blur", {
		font = "BankGothic Md BT",
		size = 60 * scale,
		weight = 500,
		blursize = 3
	})

	surface.CreateFont("mgbase_attWeaponName", {
		font = "BankGothic Md BT",
		size = 36 * scale,
		weight = 500
	})

	surface.CreateFont("mgbase_command", {
		font = "Conduit ITC Light",
		size = 26 * scale,
		weight = 300
	})

	surface.CreateFont("mgbase_commandSecondary", {
		font = "Conduit ITC Light",
		size = 22 * scale,
		weight = 300
	})

	surface.CreateFont("mgbase_presetSpawnMethod", {
		font = "BankGothic Md BT",
		size = 24,
		weight = 500
	})

	surface.CreateFont("mgbase_presetSpawnMethod_child", {
		font = "BankGothic Md BT",
		size = 20,
		weight = 500
	})
end
hook.Add("OnScreenSizeChanged", "MWC_UpdateFonts", CreateFonts)
CreateFonts()
