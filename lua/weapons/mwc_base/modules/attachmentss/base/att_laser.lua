require("mwc_math")
require("mwc_utils")
require("mwc_lasers")
require("mwc_iw_lasers")

ATTACHMENT.Base = "att_base"
ATTACHMENT.Name = "Default"
ATTACHMENT.Category = "Lasers"

local BaseClass = MWC_GetAttachmentBaseClass(ATTACHMENT.Base)

function ATTACHMENT:RemoveFlashlightStuffFromModel(flashModel)
    if (IsValid(flashModel)) then 
        if (IsValid(flashModel.mw_flashlightProjTexture)) then
            flashModel.mw_flashlightProjTexture:Remove()
        end

        if (IsValid(flashModel.mw_flashlightParticle)) then
            flashModel.mw_flashlightParticle:StopEmissionAndDestroyImmediately()
        end
    end
end

--fork: an MW2 / Infinite Warfare laser (Laser.IWLaser: which; IWLaserMap: which of its laser maps) is the game's own
--beam and light (mwc_iw_lasers)
local function drawGameLaser(weapon, laser, origin, forward, inView)
    mwc_iw_lasers.Draw(laser.IWLaser, weapon, origin, forward, inView, laser.IWLaserMap)
end

--MW Base's own laser, for attachments built on the base: Laser.BeamMaterial, BeamWidth, Color, DotMaterial, DotSize
local function drawBaseLaser(weapon, laser, origin, forward, inView)
    local tr, start = mwc_lasers.Trace(weapon, origin, forward, 1000, 10, inView)
    local color = laser.Color

    if GetConVar("mgbase_fx_laser_weaponcolor", 0):GetBool() then
        local owner = weapon:GetOwner()
        if IsValid(owner) and owner:IsPlayer() then
            local c = owner:GetWeaponColor()
            color = Color(c.x * 255, c.y * 255, c.z * 255, 255)
        end
    end

    local pos = tr.HitPos * 1

    if weapon:GetSight() == nil or weapon:GetSight().ReticleHybrid == nil then
        mwc_math.SafeLerpVector((weapon:GetAimDelta() * 0.8) * weapon:GetAimModeDelta(), pos, EyePos() + EyeAngles():Forward() * 300)
    end

    render.SetMaterial(laser.BeamMaterial)
    render.DrawBeam(origin, inView and mwc_lasers.ToView(pos) or pos, laser.BeamWidth * math.random(0.5, 1), 0, 1, color)

    local normal = tr.HitNormal * 1
    mwc_math.SafeLerpVector(weapon:GetAimDelta(), normal, (EyePos() - pos):GetNormalized())

    --fork: no smoothed streak behind the dot (MW2019's; the classic games' lasers draw the dot alone), which lagged
    --behind it whenever the gun moved
    if tr.HitPos:DistToSqr(start) <= 10 * 10 then
        return
    end

    mwc_lasers.DrawDot(laser.DotMaterial, pos, normal, laser.DotSize, color, math.random(179, 180), inView)
end

function ATTACHMENT:DoLaserRender(weapon, laserModel, inViewOverride)
    if (self.Laser == nil) then
        return
    end

    --fork: a laser and light combo starts off and cycles on the flashlight key, so its laser only draws when on (a
    --laser alone stays always on)
    if (self.Flashlight != nil && !weapon:HasFlag("LaserOn")) then
        return
    end

    if (CurTime() < LocalPlayer():GetNWFloat("MW19_EMPEffect", CurTime())) then
        return
    end

    --fork: this frame's pose (a laser on a sight runs before the sight draws, and the fast attachment only updates when
    --the model's bones are built), and in first person the beam traced along the line it's seen on, its end and dot
    --drawn where the world shows them (mwc_lasers)
    laserModel:InvalidateBoneCache()
    laserModel:SetupBones()
    local att = mwc_utils.GetFastAttachment(laserModel, self.Laser.Attachment)
    local inView = laserModel == self.m_Model
    if inViewOverride ~= nil then
        inView = inViewOverride
    end

    if (inView) then
        mwc_lasers.BeginView()
    end

    local forward = att.Ang:Forward()

    if self.Laser.IWLaser ~= nil then
        drawGameLaser(weapon, self.Laser, att.Pos, forward, inView)
    else
        drawBaseLaser(weapon, self.Laser, att.Pos, forward, inView)
    end
end

function ATTACHMENT:DrawFlashlight(weapon, model, inViewOverride)
    if self.Flashlight == nil or self.Flashlight.FlashlightMaterial == nil then
        return
    end
    local flashMat = self.Flashlight.FlashlightMaterial

    if (CurTime() < LocalPlayer():GetNWFloat("MW19_EMPEffect", CurTime())) then
        return
    end
    
    if (not weapon:HasFlag("FlashlightOn") or weapon:GetOwner():FlashlightIsOn() or weapon:HasFlag("Holstering")) then
        self:RemoveFlashlightStuffFromModel(model)
        return
    end
    
    local att = mwc_utils.GetFastAttachment(model, self.Flashlight.Attachment)
    local isView = model == self.m_Model
    if inViewOverride ~= nil then
        isView = inViewOverride
    end

    if (not IsValid(model.mw_flashlightParticle)) then
        model.mw_flashlightParticle = CreateParticleSystem(model, "flashlight_mw19", PATTACH_POINT_FOLLOW, mwc_utils.LookupAttachmentCached(model, self.Flashlight.Attachment))
        model.mw_flashlightParticle:StartEmission()
        model.mw_flashlightParticle:SetShouldDraw(false)
        model.mw_flashlightParticle:SetIsViewModelEffect(isView)
    end

    local particle = model.mw_flashlightParticle
    particle:SetControlPoint(1, att.Pos)
    particle:SetControlPointOrientation(1, att.Ang:Forward(), att.Ang:Right(), att.Ang:Up())
    particle:Render()

    if (!IsValid(model.mw_flashlightProjTexture)) then
        model.mw_flashlightProjTexture = ProjectedTexture()
        model.mw_flashlightProjTexture:SetFOV(50)
        model.mw_flashlightProjTexture:SetTexture(flashMat:GetTexture("$basetexture"))
    end

    local proj = model.mw_flashlightProjTexture
    proj:SetPos(att.Pos + att.Ang:Forward() * -3)
    proj:SetAngles(att.Ang)
    proj:Update()
end

local bDrewViewModel = false

function ATTACHMENT:Render(weapon, model, flags)   
    flags = flags or STUDIO_RENDER
    BaseClass.Render(self, weapon, flags)

    local isDepthPass = ( bit.band( flags, STUDIO_SSAODEPTHTEXTURE ) ~= 0 or bit.band( flags, STUDIO_SHADOWDEPTHTEXTURE ) ~= 0 )
    if isDepthPass then return end
    
    self:DoLaserRender(weapon, model)
    
    if (model == self.m_Model) then
        self:DrawFlashlight(weapon, model)
        bDrewViewModel = true
    end

    if (model == self.m_TpModel) then
        if (not bDrewViewModel) then
            self:RemoveFlashlightStuffFromModel(self.m_Model)
        end
        bDrewViewModel = false
    end
end

function ATTACHMENT:OnRemove(weapon)
    if (CLIENT) then
        self:RemoveFlashlightStuffFromModel(self.m_Model)
        self:RemoveFlashlightStuffFromModel(self.m_TpModel)
    end

    BaseClass.OnRemove(self, weapon)
end