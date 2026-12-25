-- MW2's M203 underbarrel launcher (gl_masada_mp), cut from MW2's ACR (Saluki: viewmodel / weapon_magpul_masada_dust,
-- the meshes on tag_m203; CoDTools/mwc_mw2_batch_20261009). It bonemerges onto the gun's tag_m203, whose slide and
-- shell joints the gun's own clips move: its GhostsAnimationSets.iw4_m203 holds the rifle's gl clips while it's
-- fitted, and the launcher's own switch, shot and reload (mwc_ghosts_attachments.ConfigureAnimations). gl_masada_mp
-- gives one grenade loaded and one spare (startAmmo 2, clipSize 1), a 300 ms shot, the grenade (mwc_m203_grenade:
-- 2400 units/s, 10 up, armed past 375) and the launcher kick (att_underbarrel_gl's: MW2's gl_mp is MW3's); as with
-- every mg_base underbarrel, it doesn't aim.
ATTACHMENT.Base = "att_underbarrel_gl"
ATTACHMENT.Name = "Grenade Launcher (MW2)"
ATTACHMENT.Description = "An M203 underbarrel 40mm grenade launcher. The underbarrel key switches to it."
ATTACHMENT.Model = Model("models/weapons/mwc/c_iw4_m203.mdl")
ATTACHMENT.WorldModel = Model("models/weapons/mwc/w_iw4_m203.mdl")
ATTACHMENT.Icon = Material("mwc/icons/mw2_shared/weapon_attachment_m203.png")
-- its clips exist only for MW2's guns
ATTACHMENT.SourceGame = "iw4"
ATTACHMENT.GameExclusive = true
ATTACHMENT.GhostsFamily = "iw4_m203"
ATTACHMENT.Bodygroups = {}
ATTACHMENT.AttachmentBodygroups = {}

local BaseClass = MWC_GetAttachmentBaseClass(ATTACHMENT.Base)

local AMMO, CLIP, SPARE = "SMG1_Grenade", 1, 1
-- projectileSpeed, and projectileActivateDist as a time at that speed
local SPEED, ARM_DISTANCE = 2400, 375
-- fireTime, for a gun without its own
local FIRE_TIME = 0.3

-- A gun that carries the launcher as its own part (the AK-47's GP-25, mwc_iw4/gun.lua's IW4OwnParts) shows that part
-- (its IW4Parts gl rule) in place of this model
function ATTACHMENT:Init(weapon)
    BaseClass.Init(self, weapon)
    self.GhostsHiddenModel = weapon.IW4OwnsPart ~= nil and weapon:IW4OwnsPart(self) or false
end

function ATTACHMENT:Stats(weapon)
    BaseClass.Stats(self, weapon)
    local times = weapon.GhostsUnderbarrelFireTime
    local sounds = weapon.IW4UnderbarrelSounds
    weapon.Secondary.Automatic = false
    weapon.Secondary.Ammo = AMMO
    weapon.Secondary.ClipSize = CLIP
    weapon.Secondary.RPM = 60 / (times and times.iw4_m203 or FIRE_TIME)
    -- the gun's own launcher's shot where it has another (gl_ak47_mp's weap_gp25_fire_plr)
    weapon.Secondary.Sound = Sound(sounds and sounds.iw4_m203 or "mwc_iw4.m203.fire")
end

-- The tables go on whole, on the weapon itself: a rebuild merges the stats into the old tables, so another
-- underbarrel's values would otherwise stay behind
function ATTACHMENT:PostProcess(weapon)
    BaseClass.PostProcess(self, weapon)
    local secondary = weapon.Secondary
    secondary.Bullet = nil
    secondary.Projectile = {Class = "mwc_m203_grenade", Speed = SPEED, ArmTime = ARM_DISTANCE / SPEED}
    secondary.Cone = {Hip = 0, Increase = 0, Max = 0}
    -- the animations while the launcher is up; the fire task's "Underbarrel_Fire" goes through this too, hence its
    -- identity entry
    secondary.TranslateAnimations = {
        Holster = "Underbarrel_Holster", Draw = "Underbarrel_Draw", Equip = "Underbarrel_Draw",
        Inspect = "Underbarrel_Idle", Inspect_Empty = "Underbarrel_Idle",
        Sprint_In = "Underbarrel_Sprint_In", Sprint_Loop = "Underbarrel_Sprint_Loop",
        Sprint_Out = "Underbarrel_Sprint_Out", Underbarrel_Fire = "Underbarrel_Fire"
    }

    -- loaded when it's fitted, with the spare once per weapon
    local owner = weapon:GetOwner()
    if SERVER and weapon.m_IW4Underbarrel ~= self.ClassName and IsValid(owner) and owner.GiveAmmo ~= nil then
        weapon.m_IW4Underbarrel = self.ClassName
        weapon:SetClip2(CLIP)
        if not weapon.m_M203AmmoGiven then
            owner:GiveAmmo(SPARE, AMMO)
            weapon.m_M203AmmoGiven = true
        end
    end
end

-- MW2 has separate view and world models, where mg_base reuses Model in third person
function ATTACHMENT:PostInitModels(weapon)
    if CLIENT and IsValid(self.m_TpModel) and self.WorldModel ~= nil then
        self.m_TpModel:SetModel(self.WorldModel)
    end
end
