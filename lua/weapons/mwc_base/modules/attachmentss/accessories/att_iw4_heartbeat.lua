-- MW2's heartbeat sensor (masada_heartbeat_mp), cut from MW2's ACR (Saluki: viewmodel / weapon_magpul_masada_dust,
-- the meshes on tag_heartbeat; CoDTools/mwc_mw2_batch_20261009). It bonemerges onto the gun's tag_heartbeat and the
-- swivel joints the gun's own clips swing open, and mwc_heartbeat runs MW2's motion tracker on its display: a sweep
-- every 3 s that pings the people in front of you.
require("mwc_heartbeat")

ATTACHMENT.Base = "att_accessory"
ATTACHMENT.Name = "Heartbeat Sensor"
ATTACHMENT.Description = "A motion tracker on the side of the gun that shows the enemies in front of you."
ATTACHMENT.Model = Model("models/weapons/mwc/c_iw4_heartbeat.mdl")
ATTACHMENT.WorldModel = Model("models/weapons/mwc/w_iw4_heartbeat.mdl")
ATTACHMENT.Icon = Material("mwc/icons/mw2_shared/weapon_attachment_heartbeat.png")
-- it rides joints only MW2's guns have
ATTACHMENT.SourceGame = "iw4"
ATTACHMENT.GameExclusive = true
ATTACHMENT.Bodygroups = {}
ATTACHMENT.AttachmentBodygroups = {}

local BaseClass = MWC_GetAttachmentBaseClass(ATTACHMENT.Base)

function ATTACHMENT:Render(weapon, model, flags)
    BaseClass.Render(self, weapon)
    mwc_heartbeat.Draw(self, weapon, model, flags)
end

-- the display is first person only
function ATTACHMENT:WorldModelRender(weapon)
end

-- MW2 has separate view and world models, where mg_base reuses Model in third person
function ATTACHMENT:PostInitModels(weapon)
    if CLIENT and IsValid(self.m_TpModel) and self.WorldModel ~= nil then
        self.m_TpModel:SetModel(self.WorldModel)
    end
end
