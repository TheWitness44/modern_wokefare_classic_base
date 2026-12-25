-- The M200's PEQ laser unit (MW2's viewmodel_cheytac mesh on tag_laser_box).
-- Cycles Off -> Visible Laser -> IR Laser -> IR Laser + IR Illuminator on the flashlight key.
require("mwc_utils")
require("mwc_lasers")

ATTACHMENT.Base = "att_laser"
ATTACHMENT.Name = "PEQ-15"
ATTACHMENT.Description = "Visible laser, IR laser, and IR illuminator. Press the flashlight key to cycle modes."
ATTACHMENT.Model = Model("models/weapons/mwc/c_m200_laser.mdl")
ATTACHMENT.Icon = Material("mwc/attachments/icons/laser/icon_attachment_laser01.vmt")
ATTACHMENT.MWCM200PEQ = true

ATTACHMENT.VElement = {
    Bone = "j_gun",
    Position = Vector(0, 18.4599, 3.5539),
    Angles = Angle(0, 0, 0)
}

ATTACHMENT.Laser = {
    IWLaser = "iw4",
    Attachment = "laser",
    BeamMaterial = Material("mwc/lasers/laserbeam.vmt"),
    DotMaterial = Material("sprites/light_glow02_add.vmt"),
    BeamWidth = 0.8,
    DotSize = 5,
    Range = 1500
}

-- Registers as the weapon's light attachment so the flashlight key cycles LightModes (no visible white flashlight).
ATTACHMENT.Flashlight = {
    Attachment = "light"
}
ATTACHMENT.LightFlags = {"LaserOn", "IRLaserOn", "FlashlightOn"}
ATTACHMENT.LightModes = {
    {"LaserOn"},
    {"IRLaserOn"},
    {"IRLaserOn", "FlashlightOn"}
}

local BaseClass = MWC_GetAttachmentBaseClass(ATTACHMENT.Base)

function ATTACHMENT:Stats(weapon)
    BaseClass.Stats(self, weapon)

    weapon.Cone.Hip = weapon.Cone.Hip * 0.9
    weapon.Zoom.IdleSway = weapon.Zoom.IdleSway * 0.9
end

function ATTACHMENT:DrawFlashlight(weapon, model)
    self:RemoveFlashlightStuffFromModel(model)
end

if SERVER then return end

local IR_LASER = Color(255, 255, 255, 255)
local IR_ILLUM = Color(220, 235, 255, 110)
local TRACE_BACK = 10

local function blackedOut()
    return CurTime() < LocalPlayer():GetNWFloat("MW19_EMPEffect", CurTime())
end

local function drawPEQInfrared(att, weapon, model, fromView)
    if not IsValid(model) then return end
    model:InvalidateBoneCache()
    model:SetupBones()
    local laser = att.Laser
    local emit = mwc_utils.GetFastAttachment(model, laser.Attachment)
    local emitAng = emit and emit.Ang
    if not emit or not emitAng then return end

    local tr, start = mwc_lasers.Trace(weapon, emit.Pos, emitAng:Forward(), laser.Range, TRACE_BACK, fromView)
    render.SetMaterial(laser.BeamMaterial)
    render.DrawBeam(start, tr.HitPos, laser.BeamWidth, 0, 1, IR_LASER)
    if tr.Hit and not tr.HitSky then
        mwc_lasers.DrawDot(laser.DotMaterial, tr.HitPos + tr.HitNormal * 0.1, tr.HitNormal, laser.DotSize, IR_LASER, 0, false)
    end

    if weapon:HasFlag("FlashlightOn") then
        local lightEmit = mwc_utils.GetFastAttachment(model, att.Flashlight.Attachment)
        local lightAng = lightEmit and lightEmit.Ang
        if lightEmit and lightAng then
            local ltr, lstart = mwc_lasers.Trace(weapon, lightEmit.Pos, lightAng:Forward(), 1200, TRACE_BACK, fromView)
            if ltr.Hit and not ltr.HitSky then
                local dist = lstart:Distance(ltr.HitPos)
                local size = math.Clamp(dist * 0.18, 24, 180)
                mwc_lasers.DrawDot(laser.DotMaterial, ltr.HitPos + ltr.HitNormal * 0.5, ltr.HitNormal, size, IR_ILLUM, 0, false)
            end
        end
    end
end

hook.Add("MWC_NightVisionInfrared", "MWC_M200_PEQ", function()
    if blackedOut() then return end
    local viewer = LocalPlayer()
    for _, ply in player.Iterator() do
        local weapon = ply:GetActiveWeapon()
        if IsValid(weapon) and weapon.HasFlag and weapon:HasFlag("IRLaserOn") then
            local att = weapon.GetFlashlightAttachment and weapon:GetFlashlightAttachment()
            if att and att.MWCM200PEQ then
                local firstPerson = ply == viewer and not ply:ShouldDrawLocalPlayer()
                local model = firstPerson and att.m_Model or att.m_TpModel
                drawPEQInfrared(att, weapon, model, firstPerson)
            end
        end
    end
end)
