AddCSLuaFile()

if SERVER then return end

require("mwc_lean")

--fork: Ghosts crosshairs. Guns get four arms (reticle_side_small, size 8) and shotguns get four curved arcs
--(side_semi_circle_flat, iReticleSideSize 20 on 480-line screen, iw6mp64 0x14025FED0) that open with the real firing
--cone and an optional centre dot; Ghosts slugs add reticle_center_cross_dots (iReticleCenterSize 20, ammoslug /
--ammoslugpump); launchers get a fixed reticle. Sizes are in Ghosts' 480-line screen units.
local profiles = {
    gun = {Material = Material("mwc/crosshairs/ghosts/side_small.png", "smooth"), Size = 8, ReferenceHeight = 480, Align = 0.0625},
    shotgun = {Material = Material("mwc/crosshairs/ghosts/side_semi_circle_flat.png", "smooth"), Size = 20, ReferenceHeight = 480, Align = 0},
    shotgun_slug = {
        Material = Material("mwc/crosshairs/ghosts/side_semi_circle_flat.png", "smooth"),
        Size = 20,
        CenterMaterial = Material("mwc/crosshairs/ghosts/center_cross_dots.png", "smooth"),
        CenterSize = 20,
        ReferenceHeight = 480,
        Align = 0
    },
    grenade = {Material = Material("mwc/crosshairs/ghosts/m203_reticle.png", "smooth"), Size = 128, ReferenceHeight = 480},
    --reticleCenterSize 32 on the 640 x 480 screen (iw4mp 0x4894D0, MW2's RPG-7 / AT4-HS; Ghosts' launchers alike)
    rpg = {Material = Material("mwc/crosshairs/ghosts/flechette_reticle.png", "smooth"), Size = 32, ReferenceHeight = 480}
}
--IW's center_dot: a 4-pixel dot in the middle of its 32-pixel image
local centerDot = Material("mwc/crosshairs/center_dot.png", "smooth")
local CENTER_DOT_SIZE = 32
--Ghosts' contextual lean arrow (reticle_lean_hint), a "<" twice an arm's size
local leanHint = Material("mwc/crosshairs/ghosts/lean_hint.png", "smooth")
local LEAN_HINT_ARMS = 2

local grenadeProjectiles = {
    mwc_40mm = true,
    mwc_m320_grenade = true
}

local hiddenFlags = {
    "Reloading", "Sprinting", "Holstering", "Drawing", "Lowered",
    "Inspecting", "Meleeing", "Customizing", "OnLadder"
}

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

local function getCVString(name, default)
    local cv = getCV(name)
    return cv ~= nil and cv:GetString() or default
end

local function getCVBool(name, default)
    local cv = getCV(name)
    if cv ~= nil then return cv:GetBool() end
    return default
end

local cachedColorStr, cachedColorVal
local function getCrosshairColor()
    local str = getCVString("mwc_hud_xhaircolor", "255 255 255")
    if cachedColorStr ~= str then
        cachedColorStr = str
        cachedColorVal = string.ToColor(str)
    end
    return cachedColorVal
end

function SWEP:CanDrawCrosshair()
    local owner = self:GetOwner()
    if not IsValid(owner) or not owner:Alive() or owner:InVehicle()
        or not getCVBool("mwc_hud_xhair", true) then return false end

    local mask = self.m_CrosshairHideMask
    if mask == nil then
        mask = 0
        local nf = self.NetworkedFlags
        if nf then
            for i = 1, #hiddenFlags do
                local f = nf[hiddenFlags[i]]
                if f then mask = bit.bor(mask, f) end
            end
        end
        self.m_CrosshairHideMask = mask
    end

    return bit.band(self:GetWeaponFlags(), mask) == 0
end

function SWEP:GetGhostsCrosshairType()
    --fork (USER 2026-10-19): a melee weapon draws no crosshair, only a reticle of its own while it has one
    --(SWEP:GetMeleeReticle() -> material, size in 480-line units: the IW7 axe's throw wind-up)
    if self.IsMelee then
        return (self.GetMeleeReticle ~= nil and self:GetMeleeReticle() ~= nil) and "melee" or "none"
    end

    local underbarrel = self:HasFlag("UsingUnderbarrel")
    local data = underbarrel and self.Secondary or self
    local projCls = data.Projectile and data.Projectile.Class or ""
    local kind = data.GhostsCrosshair

    if self.m_CachedXhairUB == underbarrel and self.m_CachedXhairProj == projCls
        and self.m_CachedXhairKind == kind and self.m_CachedXhairMat == data.CrosshairMaterial then
        return self.m_CachedXhairType
    end

    local result = "gun"
    --GhostsCrosshair = "gun", "grenade", "rpg" or "none" on a weapon, or on Secondary for its underbarrel (which never
    --takes the primary's)
    if kind == "none" or profiles[kind] then
        result = kind
    elseif data.CrosshairMaterial then
        result = "custom"
    else
        local projectile = string.lower(projCls)
        local ammo = string.lower(underbarrel and (data.Ammo or "") or (self.Primary.Ammo or ""))
        local category = string.lower(data.SubCategory or "")
        if grenadeProjectiles[projectile] or string.find(projectile, "grenade", 1, true)
            or string.find(projectile, "40mm", 1, true) or ammo == "smg1_grenade"
            or category == "grenade launchers" then
            result = "grenade"
        elseif string.find(projectile, "rocket", 1, true) or string.find(projectile, "rpg", 1, true)
            or ammo == "rpg_round" or data.UseLauncherLogic or data.HoldType == "rpg"
            or category == "launchers" or category == "rocket launchers" then
            result = "rpg"
        end
    end

    self.m_CachedXhairUB = underbarrel
    self.m_CachedXhairProj = projCls
    self.m_CachedXhairKind = kind
    self.m_CachedXhairMat = data.CrosshairMaterial
    self.m_CachedXhairType = result
    return result
end

function SWEP:GetGhostsCrosshairSpreadRadius(width, fov)
    local cone = math.max(self:GetEffectiveCone(), 0)
    local data = self:HasFlag("UsingUnderbarrel") and self.Secondary or self
    local slope
    --as the bullets: mg_base's hitscan offsets by a tangent of cone * 0.1, projectiles and Ghosts hitscan spread
    --cone * 5 degrees
    if data.Projectile or mwc_hitreg.CanUse(self) then
        slope = math.tan(math.rad(math.min(cone * 5, 80)))
    else
        slope = cone * 0.1
    end

    --the real firing cone (GetEffectiveCone has the shot bloom, recovery and accuracy modifiers) projected to the
    --screen
    return slope * width * 0.5 / math.tan(math.rad(math.Clamp(fov, 1, 179) * 0.5))
end

function SWEP:DrawGhostsCrosshair(x, y)
    if not self:CanDrawCrosshair() then return end
    local color = getCrosshairColor()
    --fork: with MW2's offhand item in hand its own reticle replaces the gun's (mwc_offhand.DrawReticle)
    if mwc_offhand and mwc_offhand.DrawReticle
        and mwc_offhand.DrawReticle(self, x, y, color) then
        return
    end
    local kind = self:GetGhostsCrosshairType()
    local profile = profiles[kind]
    if kind == "melee" then
        local material, size = self:GetMeleeReticle()
        size = size * ScrH() / 480
        surface.SetMaterial(material)
        surface.SetDrawColor(color.r, color.g, color.b, color.a)
        surface.DrawTexturedRect(x - size * 0.5, y - size * 0.5, size, size)
        surface.SetDrawColor(255, 255, 255, 255)
        return
    end
    if not profile and kind ~= "custom" then return end

    local underbarrel = self:HasFlag("UsingUnderbarrel")
    local rawAim = underbarrel and 0 or math.Clamp(self:GetAimDelta(), 0, 1)
    local keepInAds = not underbarrel and self.AdsShouldShowCrosshair == true
    local aim = keepInAds and 0 or rawAim
    --fork: MW2's third person (IW4 Player Mechanics) keeps the crosshair at full strength while aiming (CG_DrawCrosshair)
    if IW4 and IW4.ThirdPerson and IW4.ThirdPerson.Active(self:GetOwner(), self) then aim = 0 end
    if aim >= 1 then return end

    local data = underbarrel and self.Secondary or self
    local sh = ScrH()
    local scale = profile and sh / (profile.ReferenceHeight or 1080) or 1
    surface.SetMaterial(profile and profile.Material or data.CrosshairMaterial)
    --a custom reticle keeps the stock opacity and size; the Ghosts images carry their own edge opacity
    surface.SetDrawColor(color.r, color.g, color.b, (kind == "custom" and 220 or 255) * (1 - aim))

    if kind == "custom" then
        local size = data.CrosshairSize or 128
        surface.DrawTexturedRect(x - size * 0.5, y - size * 0.5, size, size)
    elseif kind == "gun" or kind == "shotgun" or kind == "shotgun_slug" then
        local arm = profile.Size * scale
        -- Chain SAW (adsShouldShowCrosshair): keep crosshair visible in ADS, tighten with fAdsSpread, and thin the arms
        local armW = keepInAds and Lerp(rawAim, arm, arm * 0.5) or arm
        local fov = (self.Camera and self.Camera.Fov) or LocalPlayer():GetFOV()
        local gap = self:GetGhostsCrosshairSpreadRadius(ScrW(), fov)

        --each arm is the whole sprite turned, padding and border included; GMod turns the other way from IW6, so 270
        --puts the upper arm on the right. side_small.png (8x8) has its 3px bar at x=2..4 (centroid 3.5 vs 4.0), so
        --compensate by +0.5/8 of the arm size along each rotated arm's lateral axis; side_semi_circle_flat.png (32x32)
        --is centred at x=15.5 (Align = 0).
        local distance = gap + arm * 0.5
        local align = armW * (profile.Align or 0)
        surface.DrawTexturedRectRotated(x + align, y - distance, armW, arm, 0)
        surface.DrawTexturedRectRotated(x + distance, y + align, armW, arm, 270)
        surface.DrawTexturedRectRotated(x - align, y + distance, armW, arm, 180)
        surface.DrawTexturedRectRotated(x - distance, y - align, armW, arm, 90)

        --fork: Ghosts' contextual lean arrows (mwc_lean): the open side's arrow, centred a unit past that arm's outer
        --end (iw6mp64 0x14025A9C0); the image points left
        local canLeft, canRight = mwc_lean.Hint(self)
        if canLeft or canRight then
            local reach = gap + arm + scale
            local size = arm * LEAN_HINT_ARMS
            surface.SetMaterial(leanHint)
            if canLeft then surface.DrawTexturedRectRotated(x - reach, y, size, size, 0) end
            if canRight then surface.DrawTexturedRectRotated(x + reach, y, size, size, 180) end
            surface.SetMaterial(profile.Material)
        end

        if profile.CenterMaterial then
            local csize = (profile.CenterSize or profile.Size) * scale
            surface.SetMaterial(profile.CenterMaterial)
            surface.DrawTexturedRect(x - csize * 0.5, y - csize * 0.5, csize, csize)
        end

        if getCVBool("mwc_hud_xhairdot", true) then
            --a small fixed mark that fades with the arms: the image at its own size on a 1080-line screen (the
            --dot 4 pixels at 1080p), INFERRED from IW's 1080p UI
            local size = CENTER_DOT_SIZE * sh / 1080
            surface.SetMaterial(centerDot)
            surface.DrawTexturedRect(x - size * 0.5, y - size * 0.5, size, size)
        end
    else
        local size = profile.Size * scale
        surface.DrawTexturedRect(x - size * 0.5, y - size * 0.5, size, size)
    end

    surface.SetDrawColor(255, 255, 255, 255)
end
