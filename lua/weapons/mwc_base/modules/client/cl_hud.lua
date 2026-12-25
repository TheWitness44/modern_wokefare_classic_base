AddCSLuaFile()

require("mwc_math")
require("mwc_utils")
require("mwc_input")
include("weapons/mwc_base/modules/client/cl_crosshair.lua")

if (SERVER) then
    return
end

local dbgGreen = Color(0, 255, 80, 180)
local dbgCyan = Color(0, 190, 255, 235)
local dbgYellow = Color(255, 230, 80, 235)
local dbgRed = Color(255, 65, 65, 200)
local dbgMagenta = Color(255, 70, 220, 200)
local dbgText = Color(235, 235, 235, 235)
local dbgDim = Color(185, 185, 185, 210)
local dbgShadow = Color(0, 0, 0, 210)

local RETICLE_FALLBACK_BONES = {
    "tag_reticle_attach", "tag_reticle_acog", "tag_reticle_hybrid",
    "tag_reticle_hamr", "tag_reticle_reflex", "tag_reticle_thermal_scope"
}

local function resolveReticleWorld(vm, sight, ret)
    if not sight or not ret then return nil end
    local mdl = sight.m_Model
    if IsValid(mdl) and ret.Attachment then
        local attId = mwc_utils.LookupAttachmentCached(mdl, ret.Attachment)
        if attId then
            local att = mdl:GetAttachment(attId)
            if att then return att.Pos, att.Ang end
        end
    end
    if ret.MountBone and IsValid(vm) then
        local bIdx = mwc_utils.LookupBoneCached(vm, ret.MountBone)
        if bIdx and bIdx >= 0 then
            local mat = vm:GetBoneMatrix(bIdx)
            if mat then
                local bPos, bAng = mat:GetTranslation(), mat:GetAngles()
                local ofs = ret.LocalOffset
                if ofs then
                    bPos = bPos + bAng:Forward() * ofs.x + bAng:Right() * -ofs.y + bAng:Up() * ofs.z
                end
                return bPos, bAng
            end
        end
    end
    if IsValid(mdl) then
        for _, boneName in ipairs(RETICLE_FALLBACK_BONES) do
            local bIdx = mwc_utils.LookupBoneCached(mdl, boneName)
            if bIdx and bIdx >= 0 then
                local mat = mdl:GetBoneMatrix(bIdx)
                if mat then return mat:GetTranslation(), mat:GetAngles() end
            end
        end
    end
    return nil
end

local function resolveBoreWorld(vm, alignName)
    if not IsValid(vm) then return nil end
    local names = {alignName or "align", "muzzle"}
    for _, name in ipairs(names) do
        local attId = mwc_utils.LookupAttachmentCached(vm, name)
        if attId then
            local att = vm:GetAttachment(attId)
            if att then return att.Pos, att.Ang, name end
        end
    end
    local bIdx = mwc_utils.LookupBoneCached(vm, "tag_flash")
    if bIdx and bIdx >= 0 then
        local mat = vm:GetBoneMatrix(bIdx)
        if mat then return mat:GetTranslation(), mat:GetAngles(), "tag_flash" end
    end
    return nil
end

local function drawCrossMarker(x, y, arm, gap, col)
    surface.SetDrawColor(col.r, col.g, col.b, col.a)
    surface.DrawLine(x - arm, y, x - gap, y)
    surface.DrawLine(x + gap, y, x + arm, y)
    surface.DrawLine(x, y - arm, x, y - gap)
    surface.DrawLine(x, y + gap, x, y + arm)
end

local function drawDiamondMarker(x, y, r, col)
    surface.SetDrawColor(col.r, col.g, col.b, col.a)
    surface.DrawLine(x, y - r, x + r, y)
    surface.DrawLine(x + r, y, x, y + r)
    surface.DrawLine(x, y + r, x - r, y)
    surface.DrawLine(x - r, y, x, y - r)
end

local function drawDbgLine(x, y, text, col)
    draw.SimpleText(text, "DebugFixed", x + 1, y + 1, dbgShadow, TEXT_ALIGN_LEFT, TEXT_ALIGN_TOP)
    draw.SimpleText(text, "DebugFixed", x, y, col or dbgText, TEXT_ALIGN_LEFT, TEXT_ALIGN_TOP)
end

local blurMaterial = Material("mwc/ui/customize/cursorglow")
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
		if cv ~= nil then
			CV[name] = cv
		end
	end
	return cv
end

local function getCVBool(name, default)
	local cv = getCV(name)
	if cv ~= nil then return cv:GetBool() end
	return default
end

local function getCVInt(name, default)
	local cv = getCV(name)
	return cv ~= nil and cv:GetInt() or default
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

local function drawFastOutlinedText(text, font, x, y, color, xAlign, yAlign, outlineCol)
	local oc = outlineCol or mwbShadow
	draw.SimpleText(text, font, x - 1, y, oc, xAlign, yAlign)
	draw.SimpleText(text, font, x + 1, y, oc, xAlign, yAlign)
	draw.SimpleText(text, font, x, y - 1, oc, xAlign, yAlign)
	draw.SimpleText(text, font, x, y + 1, oc, xAlign, yAlign)
	draw.SimpleText(text, font, x, y, color, xAlign, yAlign)
end

local lookupBindCache = {}
local lookupBindTime = {}
local function cachedLookupBinding(bind)
	local now = RealTime()
	if (lookupBindTime[bind] or 0) <= now then
		lookupBindTime[bind] = now + 1.0
		local raw = input.LookupBinding(bind)
		lookupBindCache[bind] = cachedUpper(raw or (MWCLTL.Get("HUD_Key_NotBound") .. bind))
	end
	return lookupBindCache[bind]
end

local badgeWidthCache = {}
local badgeWidthScrH = -1
local function getBadgeTextWidth(key)
	local sh = ScrH()
	if badgeWidthScrH ~= sh then
		badgeWidthScrH = sh
		badgeWidthCache = {}
	end
	local tw = badgeWidthCache[key]
	if tw == nil then
		surface.SetFont("mwc_command")
		tw = surface.GetTextSize(key)
		badgeWidthCache[key] = tw
	end
	return tw
end

local function drawKeyBadge(x, y, key)
	local scale = ScrH() / 1080
	local size = 26 * scale
	local w = math.max(getBadgeTextWidth(key) + 10 * scale, size)
	local h = size * scale
	local bx = x - (w * 0.5 - 1)
	local by = y - (h * 0.5 - 1)

	surface.SetDrawColor(0, 0, 0, 150)
	surface.DrawRect(bx + 1, by, w - 2, h)
	surface.DrawRect(bx, by + 1, 1, h - 2)
	surface.DrawRect(bx + w - 1, by + 1, 1, h - 2)
	draw.SimpleText(key, "mwc_command", x, y, mwbWhite, TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)

	return w * 0.5 + (5 * scale)
end

local function drawBinding(x, y, bind)
	return drawKeyBadge(x, y, cachedLookupBinding(bind))
end

local notBoundPrefix
local function drawBaseBinding(x, y, bind)
	local bindStr = mwc_input.GetBindKeyString(bind)
	local key
	if bindStr ~= nil then
		key = cachedUpper(bindStr)
	else
		notBoundPrefix = notBoundPrefix or MWCLTL.Get("HUD_Key_NotBound")
		key = cachedUpper(notBoundPrefix .. bind)
	end
	return drawKeyBadge(x, y, key)
end

function SWEP:DrawHUD()
	local owner = self:GetOwner()
	if not IsValid(owner) or not owner:IsPlayer() or owner:InVehicle() then
		return
	end

	local customizing = self:HasFlag("Customizing")
	if getCVBool("mwc_hud_xhair", true) and not customizing then
		self:Crosshair()
	end

	if getCVBool("mwc_debug_crosshair", false) then
		self:DrawDebugCrosshair()
	end

	if getCVBool("mwc_hud_firemode", true) and not customizing then
		self:DrawFiremode()
	end

	self:DrawTrackingHUD()
	self:DrawCommands()
end

function SWEP:DrawDebugCrosshair()
	local sw, sh = ScrW(), ScrH()
	local cx, cy = sw * 0.5, sh * 0.5
	local vm = self:GetViewModel()
	local sight = self:GetSight()

	-- Screen center crosshair (green, 6px gap + 1px center dot so optic reticles stay visible)
	drawCrossMarker(cx, cy, 42, 6, dbgGreen)
	surface.SetDrawColor(dbgGreen.r, dbgGreen.g, dbgGreen.b, 255)
	surface.DrawRect(cx, cy, 1, 1)

	local retDx, retDy = nil, nil
	if sight then
		local rPos = resolveReticleWorld(vm, sight, sight.Reticle)
		if rPos then
			local sp = rPos:ToScreen()
			if sp.visible then
				drawDiamondMarker(sp.x, sp.y, 9, dbgCyan)
				drawCrossMarker(sp.x, sp.y, 18, 10, dbgCyan)
				retDx, retDy = sp.x - cx, sp.y - cy
			end
		end

		if sight.ReticleHybrid then
			local hPos = resolveReticleWorld(vm, sight, sight.ReticleHybrid)
			if hPos then
				local sp = hPos:ToScreen()
				if sp.visible then
					drawDiamondMarker(sp.x, sp.y, 8, dbgYellow)
					if self:HasFlag("AimMode") then
						retDx, retDy = sp.x - cx, sp.y - cy
					end
				end
			end
		end
	end

	local boreDx, boreDy, boreName = nil, nil, nil
	local aimOffsets = self.ViewModelOffsets and self.ViewModelOffsets.Aim
	local bPos, bAng, bSrc = resolveBoreWorld(vm, aimOffsets and aimOffsets.AlignAttachment)
	if bPos and bAng then
		boreName = bSrc
		local bp = bPos:ToScreen()
		if bp.visible then
			drawCrossMarker(bp.x, bp.y, 20, 4, dbgRed)
		end
		local fp = (bPos + bAng:Forward() * 1000):ToScreen()
		if fp.visible then
			boreDx, boreDy = fp.x - cx, fp.y - cy
			surface.SetDrawColor(dbgMagenta.r, dbgMagenta.g, dbgMagenta.b, dbgMagenta.a)
			surface.DrawLine(cx, cy, cx + math.Clamp(boreDx * 4, -220, 220), cy + math.Clamp(boreDy * 4, -220, 220))
		end
	end

	-- Plain Source/IW-style dev text readout (no card/chrome)
	local x, y, step = 16, math.floor(sh * 0.22), 15

	local sightLabel = "irons"
	if sight then
		sightLabel = sight.ClassName or sight.Name or "optic"
		if sight.ReticleHybrid and self:HasFlag("AimMode") then
			sightLabel = sightLabel .. " [alt]"
		end
	end

	local owner = self:GetOwner()
	local fov = IsValid(owner) and owner:GetFOV() or 0
	local aimDelta = self.GetAimDelta and self:GetAimDelta() or 0
	local cone = self.GetCone and self:GetCone() or 0
	local sway = math.floor((self.m_swayLerp or 0) * 100)

	drawDbgLine(x, y, "weapon:  " .. self:GetClass(), dbgText)
	y = y + step
	drawDbgLine(x, y, "sight:   " .. sightLabel, dbgText)
	y = y + step

	if aimOffsets and aimOffsets.Pos then
		local ap = aimOffsets.Pos + (sight and sight.AimPos or vector_origin)
		local aa = (aimOffsets.Angles or angle_zero) + (sight and sight.AimAng or angle_zero)
		if sight and sight.ReticleHybrid and self:HasFlag("AimMode") and sight.HybridAimPos then
			ap = aimOffsets.Pos + sight.HybridAimPos
			aa = (aimOffsets.Angles or angle_zero) + (sight.HybridAimAng or angle_zero)
		end
		drawDbgLine(x, y, string.format("aimpos:  %.3f  %.3f  %.3f", ap.x, ap.y, ap.z), dbgDim)
		y = y + step
		drawDbgLine(x, y, string.format("aimang:  %.2f  %.2f  %.2f", aa.p, aa.y, aa.r), dbgDim)
		y = y + step
	end

	if retDx ~= nil then
		drawDbgLine(x, y, string.format("reticle: %+.2f, %+.2f px", retDx, retDy), (sight and sight.ReticleHybrid and self:HasFlag("AimMode")) and dbgYellow or dbgCyan)
		y = y + step
	end

	if boreDx ~= nil then
		drawDbgLine(x, y, string.format("bore:    %+.2f, %+.2f px (%s)", boreDx, boreDy, boreName), dbgRed)
		y = y + step
	end

	drawDbgLine(x, y, string.format("ads: %.2f  fov: %.1f  cone: %.3f  sway: %d%%", aimDelta, fov, cone, sway), dbgDim)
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
	local showControls = getCVBool("mwc_hud_controls", true)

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
		drawShadowText(cachedUpper(self:GetUnderbarrel().Name), "mwc_firemode", x, y + transitionPos, mwbWhite, TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)
	elseif not lowered then
		local index = firemode

		if lastFiremodeIndex ~= index then
			transitionAnimation = 0
		end

		local name = cachedUpper(self.Firemodes[index].Name)
		drawShadowText(name, "mwc_firemode", x, y + transitionPos, mwbWhite, TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)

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
			draw.SimpleText(name, "mwc_firemode_alt", x, y + (24 * transitionAnimation * scale), mwbGrey, TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)
		end
	else
		if not bWasLowered then
			transitionAnimation = 0
		end
		
		if showControls then
			drawBaseBinding(x, y - 30, "safety")
		end
		drawShadowText("LOWERED", "mwc_firemode", x, y + transitionPos, mwbWhite, TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)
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

local cmdText2Cache, cmdText3Cache, cmdText3HalfW, cmdTextScrH = nil, nil, nil, -1

function SWEP:DrawCommands()
	if not getCVBool("mwc_hud_controls", true) then return end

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
			drawFastOutlinedText(label, "mwc_commandSecondary", x + w, y, mwbWhite, TEXT_ALIGN_LEFT, TEXT_ALIGN_CENTER, mwbShadow)
		end

		--fork: IW's hint, on a gun that can hold breath once the breath is back (mwc_breath)
		if mwc_breath.ShowHint(self) and not mwc_input.IsBindPressed(self:GetOwner(), "holdbreath") and getCVInt("mwc_sv_breathing", 1) > 0 then
			local x, y = sw * 0.5, sh * 0.7
			cmdText2Cache = cmdText2Cache or MWCLTL.Get("HUD_Commands_Text2")
			drawBaseBinding(x, y, "holdbreath")
			drawFastOutlinedText(cmdText2Cache, "mwc_commandSecondary", x, y + (30 * scale), mwbWhite, TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER, mwbShadow)
		end

		surface.SetAlphaMultiplier(1)
	end
	
	if self:GetFlashlightAttachment() ~= nil and not self:HasFlag("Customizing") then
		if cmdTextScrH ~= sh or cmdText3HalfW == nil then
			cmdTextScrH = sh
			cmdText3Cache = MWCLTL.Get("HUD_Commands_Text3")
			surface.SetFont("mwc_commandSecondary")
			cmdText3HalfW = surface.GetTextSize(cmdText3Cache) * 0.5
		end
		local x, y = sw * 0.5 - cmdText3HalfW - 7, sh * 0.9 - 50

		local w = drawBinding(x, y, "impulse 100")
		drawFastOutlinedText(cmdText3Cache, "mwc_commandSecondary", x + w, y, mwbWhite, TEXT_ALIGN_LEFT, TEXT_ALIGN_CENTER, mwbShadow)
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

		draw.SimpleTextOutlined(self:Clip2(), "mwc_firemode", x, y + 90 + ubTransitionPos, mwbRed, TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER, 2, Color(175, 25, 15, Lerp(pulseDelta, 20, 50)))
	else
		draw.SimpleTextOutlined(self:Clip2(), "mwc_firemode", x, y + 90 + ubTransitionPos, mwbWhite, TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER, 2, Color(0, 0, 0, 20))
	end

	draw.SimpleTextOutlined(self:Ammo2(), "mwc_firemode_alt", x, y + 115 + ubTransitionPos, self:Ammo2() <= 0 && mwbGreyRed || mwbWhiteish, TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER, 2, Color(0, 0, 0, 20))

	surface.SetAlphaMultiplier(1)
end

local xhairPointScratch = Vector()

function SWEP:Crosshair()
	local x, y = ScrW() * 0.5, ScrH() * 0.5
	--fork: Ghosts crosshair, centred (2, Ghosts' own) or on the aim point (1)
	if getCVInt("mwc_hud_xhair", 2) == 1 then
		local owner = self:GetOwner()
		if IsValid(owner) then
			local ea = owner:EyeAngles()
			local pa = owner.GetViewPunchAngles and owner:GetViewPunchAngles()
			local pitch = ea.p + (pa and pa.p or 0)
			local yaw = ea.y + (pa and pa.y or 0)
			local pRad, yRad = math.rad(pitch), math.rad(yaw)
			local cp = math.cos(pRad)
			local ep = EyePos()
			xhairPointScratch:SetUnpacked(
				ep.x + cp * math.cos(yRad) * 4096,
				ep.y + cp * math.sin(yRad) * 4096,
				ep.z - math.sin(pRad) * 4096
			)
			local pos = xhairPointScratch:ToScreen()
			if pos.visible then x, y = pos.x, pos.y end
		end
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

	surface.CreateFont("mwc_firemode", {
		font = "BankGothic Md BT",
		size = 30 * scale,
		weight = 500
	})

	surface.CreateFont("mwc_statName", {
		font = "BankGothic Md BT",
		size = 24,
		weight = 500
	})

	surface.CreateFont("mwc_stat", {
		font = "BankGothic Md BT",
		size = 22,
		weight = 500
	})

	surface.CreateFont("mwc_control", {
		font = "BankGothic Md BT",
		size = 22,
		weight = 500
	})

	surface.CreateFont("mwc_statPositive", {
		font = "BankGothic Md BT",
		size = 22,
		weight = 500,
		blursize = 2
	})

	surface.CreateFont("mwc_firemode_alt", {
		font = "BankGothic Md BT",
		size = 24 * scale,
		weight = 500
	})

	surface.CreateFont("mwc_attSlot", {
		font = "BankGothic Md BT",
		size = 24 * scale,
		weight = 500
	})

	surface.CreateFont("mwc_attSlotMenu", {
		font = "BankGothic Md BT",
		size = 22,
		weight = 500
	})

	surface.CreateFont("mwc_attSlotAttachmentInUse", {
		font = "BankGothic Md BT",
		size = 22,
		weight = 500
	})

	surface.CreateFont("mwc_attSlotAttachmentInUse_IsCosmetic", {
		font = "BankGothic Md BT",
		size = 20,
		weight = 500
	})

	surface.CreateFont("mwc_attSlotAttachmentInUse:hover", {
		font = "BankGothic Md BT",
		size = 22,
		weight = 500,
		blursize = 1
	})

	surface.CreateFont("mwc_attSlotMenu:hover", {
		font = "BankGothic Md BT",
		size = 22,
		weight = 500,
		blursize  = 2
	})

	surface.CreateFont("mwc_utilityButton", {
		font = "BankGothic Md BT",
		size = 32,
		weight = 500
	})

	surface.CreateFont("mwc_utilityButton:hover", {
		font = "BankGothic Md BT",
		size = 32,
		weight = 500,
		blursize = 1
	})

	surface.CreateFont("mwc_attSlotMenu", {
		font = "BankGothic Md BT",
		size = 22,
		weight = 500
	})

	surface.CreateFont("mwc_attName", {
		font = "BankGothic Md BT",
		size = 24 * scale,
		weight = 500
	})

	surface.CreateFont("mwc_attTitle", {
		font = "BankGothic Md BT",
		size = 60 * scale,
		weight = 500
	})

	surface.CreateFont("mwc_attTitle_blur", {
		font = "BankGothic Md BT",
		size = 60 * scale,
		weight = 500,
		blursize = 3
	})

	surface.CreateFont("mwc_attWeaponName", {
		font = "BankGothic Md BT",
		size = 36 * scale,
		weight = 500
	})

	surface.CreateFont("mwc_command", {
		font = "Conduit ITC Light",
		size = 26 * scale,
		weight = 300
	})

	surface.CreateFont("mwc_commandSecondary", {
		font = "Conduit ITC Light",
		size = 22 * scale,
		weight = 300
	})

	surface.CreateFont("mwc_presetSpawnMethod", {
		font = "BankGothic Md BT",
		size = 24,
		weight = 500
	})

	surface.CreateFont("mwc_presetSpawnMethod_child", {
		font = "BankGothic Md BT",
		size = 20,
		weight = 500
	})
end
hook.Add("OnScreenSizeChanged", "MWC_UpdateFonts", CreateFonts)
CreateFonts()
