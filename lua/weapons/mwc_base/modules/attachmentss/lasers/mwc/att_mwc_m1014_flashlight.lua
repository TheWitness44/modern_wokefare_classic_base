-- The M1014's built-in underbarrel/side-clamped weapon flashlight. Fitted by default in its own slot
-- (RenderWithoutModel = true); the flashlight key switches it on and off.
require("mwc_utils")

ATTACHMENT.Base = "att_laser"
ATTACHMENT.Name = "Underbarrel Flashlight"
ATTACHMENT.Description = "The M1014's built-in weapon flashlight. Press the flashlight key to toggle it on and off."
ATTACHMENT.Icon = Material("mwc/attachments/icons/laser/icon_attachment_laser01.vmt")
ATTACHMENT.RenderWithoutModel = true

ATTACHMENT.Flashlight = {
    FlashlightMaterial = Material("effects/flashlight001.vmt"),
    Color = Color(255, 255, 255, 255),
    Attachment = "muzzle"
}
ATTACHMENT.LightFlags = {"FlashlightOn"}
ATTACHMENT.LightModes = {{"FlashlightOn"}}

if SERVER then return end

-- Front bezel of the M1014's left-side barrel-clamped flashlight in muzzle-local space (+X forward, +Y left, +Z up).
local LIGHT_OFFSET = Vector(-1.926, 1.358, 0.013)
local ZERO_ANG = Angle(0, 0, 0)

local BaseClass = MWC_GetAttachmentBaseClass(ATTACHMENT.Base)

local function isDepthPass(flags)
    flags = flags or STUDIO_RENDER
    return bit.band(flags, STUDIO_SSAODEPTHTEXTURE) ~= 0 or bit.band(flags, STUDIO_SHADOWDEPTHTEXTURE) ~= 0
end

local function cleanup(att)
    if IsValid(att.m_BuiltinProjTex) then
        att.m_BuiltinProjTex:Remove()
        att.m_BuiltinProjTex = nil
    end
    if IsValid(att.m_BuiltinParticle) then
        att.m_BuiltinParticle:StopEmissionAndDestroyImmediately()
        att.m_BuiltinParticle = nil
    end
end

function ATTACHMENT:Render(weapon, _, flags)
    if isDepthPass(flags) then return end

    local owner = weapon:GetOwner()
    local empActive = CurTime() < LocalPlayer():GetNWFloat("MW19_EMPEffect", CurTime())
    if empActive or not weapon:HasFlag("FlashlightOn") or not IsValid(owner)
        or owner:FlashlightIsOn() or weapon:HasFlag("Holstering") then
        cleanup(self)
        return
    end

    local vm = weapon:GetViewModel()
    if not IsValid(vm) then
        cleanup(self)
        return
    end

    local muzId = mwc_utils.LookupAttachmentCached(vm, "muzzle")
    if type(muzId) ~= "number" then return end
    local muz = vm:GetAttachment(muzId)
    if not muz or not muz.Ang then return end

    local pos = LocalToWorld(LIGHT_OFFSET, ZERO_ANG, muz.Pos, muz.Ang)
    local ang = muz.Ang

    if not IsValid(self.m_BuiltinParticle) then
        local p = CreateParticleSystem(vm, "flashlight_mw19", PATTACH_POINT_FOLLOW, muzId)
        if IsValid(p) then
            p:StartEmission()
            p:SetShouldDraw(false)
            p:SetIsViewModelEffect(true)
            self.m_BuiltinParticle = p
        end
    end

    if IsValid(self.m_BuiltinParticle) then
        self.m_BuiltinParticle:SetControlPoint(1, pos)
        self.m_BuiltinParticle:SetControlPointOrientation(1, ang:Forward(), ang:Right(), ang:Up())
        self.m_BuiltinParticle:Render()
    end

    if not IsValid(self.m_BuiltinProjTex) then
        local proj = ProjectedTexture()
        proj:SetFOV(50)
        proj:SetTexture("effects/flashlight001")
        self.m_BuiltinProjTex = proj
    end

    local proj = self.m_BuiltinProjTex
    proj:SetPos(pos + ang:Forward() * -3)
    proj:SetAngles(ang)
    proj:Update()
end

function ATTACHMENT:OnRemove(weapon)
    cleanup(self)
    BaseClass.OnRemove(self, weapon)
end
