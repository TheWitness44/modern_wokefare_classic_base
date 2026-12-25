-- Base attachment for weapons whose own model carries a built-in visible + IR laser module (P90, Desert Eagle,
-- USP .45). Fitted by default in its own slot (RenderWithoutModel = true); the flashlight key cycles:
-- Off -> Visible Laser (MW2's mwc_iw_lasers) -> IR Laser (visible through night vision via MWC_NightVisionInfrared).
require("mwc_utils")
require("mwc_lasers")
require("mwc_iw_lasers")

ATTACHMENT.Base = "att_laser"
ATTACHMENT.Name = "Laser / IR"
ATTACHMENT.Description = "Built-in visible and infrared laser module. Press the flashlight key to cycle between visible laser, IR laser, and off."
ATTACHMENT.Icon = Material("mwc/attachments/icons/laser/icon_attachment_laser01.vmt")
ATTACHMENT.RenderWithoutModel = true
ATTACHMENT.MWCBuiltinIRLaser = true

ATTACHMENT.BuiltinLaserOffset = Vector(0, 0, 0)
ATTACHMENT.BuiltinLaserWMScale = 1.4

ATTACHMENT.Laser = {
    IWLaser = "iw4",
    Attachment = "muzzle",
    BeamMaterial = Material("mwc/lasers/laserbeam.vmt"),
    DotMaterial = Material("sprites/light_glow02_add.vmt"),
    BeamWidth = 0.8,
    DotSize = 5,
    Range = 1500
}

-- Registers the unit as the weapon's light attachment so the flashlight key cycles LightModes.
ATTACHMENT.Flashlight = {
    Attachment = "muzzle"
}
ATTACHMENT.LightFlags = {"LaserOn", "IRLaserOn", "FlashlightOn"}
ATTACHMENT.LightModes = {{"LaserOn"}, {"IRLaserOn"}}

if SERVER then return end

local IR_LASER = Color(255, 255, 255, 255)
local TRACE_BACK = 10
local ZERO_ANG = Angle(0, 0, 0)

local function isDepthPass(flags)
    flags = flags or STUDIO_RENDER
    return bit.band(flags, STUDIO_SSAODEPTHTEXTURE) ~= 0 or bit.band(flags, STUDIO_SHADOWDEPTHTEXTURE) ~= 0
end

local function blackedOut()
    return CurTime() < LocalPlayer():GetNWFloat("MW19_EMPEffect", CurTime())
end

local function emitterPose(att, model, inView)
    local muzId = mwc_utils.LookupAttachmentCached(model, "muzzle")
    if not muzId then return end
    local muz = model:GetAttachment(muzId)
    if not muz or not muz.Ang then return end
    local ofs = att.BuiltinLaserOffset
    if not inView and att.BuiltinLaserWMScale and att.BuiltinLaserWMScale ~= 1 then
        ofs = ofs * att.BuiltinLaserWMScale
    end
    local pos = LocalToWorld(ofs, ZERO_ANG, muz.Pos, muz.Ang)
    return pos, muz.Ang:Forward()
end

local function leftEmitterPose(att, weapon, vm, inView)
    if inView then
        if not IsValid(vm) then return end
        local bone = vm:LookupBone("lgun_tag_flash")
        if not bone then return end
        local m = vm:GetBoneMatrix(bone)
        if not m then return end
        local ang = m:GetAngles()
        local pos = LocalToWorld(att.BuiltinLaserOffset, ZERO_ANG, m:GetTranslation(), ang)
        return pos, ang:Forward()
    end
    local leftWm = weapon.GetLeftWorldModel and weapon:GetLeftWorldModel()
    if not IsValid(leftWm) then return end
    return emitterPose(att, leftWm, false)
end

function ATTACHMENT:Render(weapon, _, flags)
    if isDepthPass(flags) or blackedOut() or not weapon:HasFlag("LaserOn") then return end
    local vm = weapon:GetViewModel()
    if not IsValid(vm) then return end
    mwc_lasers.BeginView()
    local pos, dir = emitterPose(self, vm, true)
    if pos then
        mwc_iw_lasers.Draw("iw4", weapon, pos, dir, true)
    end
    if weapon.IsAkimbo and weapon:IsAkimbo() then
        local lpos, ldir = leftEmitterPose(self, weapon, vm, true)
        if lpos then
            mwc_iw_lasers.Draw("iw4", weapon, lpos, ldir, true)
        end
    end
end

function ATTACHMENT:WorldRender(weapon, flags)
    if isDepthPass(flags) or blackedOut() or not weapon:HasFlag("LaserOn") or not IsValid(weapon:GetOwner()) then return end
    local pos, dir = emitterPose(self, weapon, false)
    if pos then
        mwc_iw_lasers.Draw("iw4", weapon, pos, dir, false)
    end
    if weapon.IsAkimbo and weapon:IsAkimbo() then
        local lpos, ldir = leftEmitterPose(self, weapon, nil, false)
        if lpos then
            mwc_iw_lasers.Draw("iw4", weapon, lpos, ldir, false)
        end
    end
end

local function drawIRBeam(att, weapon, pos, dir, fromView)
    if not pos then return end
    local laser = att.Laser
    local tr, start = mwc_lasers.Trace(weapon, pos, dir, laser.Range, TRACE_BACK, fromView)
    render.SetMaterial(laser.BeamMaterial)
    render.DrawBeam(start, tr.HitPos, laser.BeamWidth, 0, 1, IR_LASER)
    if tr.Hit and not tr.HitSky then
        mwc_lasers.DrawDot(laser.DotMaterial, tr.HitPos + tr.HitNormal * 0.1, tr.HitNormal, laser.DotSize, IR_LASER, 0, false)
    end
end

local function drawIRLaser(att, weapon, model, fromView)
    if not IsValid(model) then return end
    local pos, dir = emitterPose(att, model, fromView)
    drawIRBeam(att, weapon, pos, dir, fromView)
    if weapon.IsAkimbo and weapon:IsAkimbo() then
        local lpos, ldir = leftEmitterPose(att, weapon, fromView and model or nil, fromView)
        drawIRBeam(att, weapon, lpos, ldir, fromView)
    end
end

-- IR beams drawn into any night vision tube's picture (mwc_nightvision) for every player whose built-in laser is on IR.
hook.Add("MWC_NightVisionInfrared", "MWC_Builtin_IRLaser", function()
    if blackedOut() then return end
    local viewer = LocalPlayer()
    for _, ply in player.Iterator() do
        local weapon = ply:GetActiveWeapon()
        if IsValid(weapon) and weapon.HasFlag and weapon:HasFlag("IRLaserOn") then
            local att = weapon.GetFlashlightAttachment and weapon:GetFlashlightAttachment()
            if att and att.MWCBuiltinIRLaser then
                local firstPerson = ply == viewer and not ply:ShouldDrawLocalPlayer()
                local model = firstPerson and weapon:GetViewModel() or weapon
                drawIRLaser(att, weapon, model, firstPerson)
            end
        end
    end
end)
