-- The FAMAS F1's own laser (USER 2026-10-18): the unit on the gun's right side that MW2 models but never lights. It's
-- fitted by default (a slot of its own) and the flashlight key switches it on and off. MW2's laser (mwc_iw_lasers)
-- leaves the "laser" attachment at its lens on both models (CoDTools/mwc_mw2_batch_20261009 mw2_overrides.ATTACHMENTS).
-- No model: the unit is part of the gun.
require("mwc_utils")
require("mwc_lasers")
require("mwc_iw_lasers")

ATTACHMENT.Base = "att_laser"
ATTACHMENT.Name = "Laser"
ATTACHMENT.Description = "The FAMAS's side-mounted laser. The flashlight key switches it on and off."
ATTACHMENT.Icon = Material("mwc/attachments/icons/laser/icon_attachment_laser01.vmt")
ATTACHMENT.RenderWithoutModel = true

ATTACHMENT.Laser = {
    IWLaser = "iw4",
    Attachment = "laser"
}

-- the flashlight key reaches a gun's unit through its Flashlight table. This one has a single mode, the laser
-- (FlashlightOn, which a raise sets from the player's own flashlight, goes off with the first press).
ATTACHMENT.Flashlight = {
    Attachment = "laser"
}
ATTACHMENT.LightFlags = {"LaserOn", "FlashlightOn"}
ATTACHMENT.LightModes = {{"LaserOn"}}

local function isDepthPass(flags)
    return bit.band(flags, STUDIO_SSAODEPTHTEXTURE) ~= 0 or bit.band(flags, STUDIO_SHADOWDEPTHTEXTURE) ~= 0
end

local function isLit(weapon)
    return weapon:HasFlag("LaserOn") and CurTime() >= LocalPlayer():GetNWFloat("MW19_EMPEffect", CurTime())
end

-- zeroed to the sights the gun aims through: with none fitted, the F1's own irons, whose line runs the irons' pitch off
-- the bore (ViewModelOffsets.Irons; a negative pitch turns the gun nose-up in cl_calcview, so the beam turns back down
-- by it). The Troy irons and the optics aim along the bore (the Alternate Iron Sights zero Irons).
local function zeroed(weapon, ang)
    local irons = weapon.ViewModelOffsets.Irons
    if irons and weapon:GetSight() == nil then
        ang:RotateAroundAxis(ang:Right(), irons.Angles.p)
    end
    return ang
end

local function drawFrom(weapon, model, inView)
    local lens = model:GetAttachment(mwc_utils.LookupAttachmentCached(model, "laser"))
    if not lens or not lens.Ang then return end
    if inView then mwc_lasers.BeginView() end
    mwc_iw_lasers.Draw("iw4", weapon, lens.Pos, zeroed(weapon, lens.Ang):Forward(), inView)
end

-- first person, from the viewmodel's lens (mg_viewmodel's attachment pass: RenderWithoutModel)
function ATTACHMENT:Render(weapon, model, flags)
    if isDepthPass(flags or STUDIO_RENDER) or not isLit(weapon) then return end
    local vm = weapon:GetViewModel()
    if IsValid(vm) then drawFrom(weapon, vm, true) end
end

-- third person, from the world model's lens (mg_base's world render: WorldRender)
function ATTACHMENT:WorldRender(weapon, flags)
    if isDepthPass(flags or STUDIO_RENDER) or not isLit(weapon) or not IsValid(weapon:GetOwner()) then return end
    drawFrom(weapon, weapon, false)
end
