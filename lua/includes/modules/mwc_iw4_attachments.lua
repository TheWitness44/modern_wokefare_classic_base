-- MW2's attachments as universal ones, like the Ghosts library's: a gun takes one where it allows the family (and has
-- the mount), and its stats are MW2's. An MW2 attachment is a whole weapon file per gun (masada_silencer_mp next to
-- masada_mp), so the pack's MW2 guns take exactly what their own files change, and any other gun the median change
-- of its MW2 weapon class (mwc_iw4/attachment_data.lua, CoDTools/mwc_mw2_attachments_20261014).
AddCSLuaFile()
AddCSLuaFile("mwc_iw4/attachment_data.lua")
require("mwc_ghosts_attachments")
module("mwc_iw4_attachments", package.seeall)

local data = include("mwc_iw4/attachment_data.lua")

-- the pack's MW2 guns and their MW2 weapon files (the generated ones: CoDTools/mwc_mw2_batch_20261009 mw2_guns.py)
local WEAPONS = {mwc_acr = "masada", mwc_m200 = "cheytac", mwc_beretta = "beretta",
    mwc_aa12 = "aa12", mwc_ak47 = "ak47", mwc_aug_hbar = "aug", mwc_barrett = "barrett", mwc_mw2_deagle = "deserteagle",
    mwc_deagle_gold = "deserteaglegold", mwc_f2000 = "fn2000", mwc_fal = "fal", mwc_famas = "famas", mwc_g18 = "glock",
    mwc_l86 = "sa80", mwc_m1014 = "m1014", mwc_m16a4 = "m16", mwc_m21ebr = "m21", mwc_m240 = "m240", mwc_m4a1 = "m4",
    mwc_m93r = "beretta393", mwc_magnum = "coltanaconda", mwc_mg4 = "mg4", mwc_model1887 = "model1887", mwc_mp5k = "mp5k",
    mwc_p90 = "p90", mwc_pp2000 = "pp2000", mwc_ranger = "ranger", mwc_rpd = "rpd", mwc_scarh = "scar", mwc_spas12 = "spas12",
    mwc_striker = "striker", mwc_tar21 = "tavor", mwc_tmp = "tmp", mwc_ump45 = "ump45", mwc_mw2_usp = "usp", mwc_uzi = "uzi",
    mwc_vector = "kriss", mwc_wa2000 = "wa2000"}
-- the shared library's weapon classes in MW2's
local CLASSES = {ar = "weapon_assault", smg = "weapon_smg", lmg = "weapon_lmg", sniper = "weapon_sniper",
    dmr = "weapon_sniper", shotgun = "weapon_shotgun", pistol = "weapon_pistol"}
-- MW2's cg_fov, which its ADS FOVs are relative to (as Ghosts')
local DEFAULT_FOV = 65
local ANIMATION_FPS = 30
-- Explicit ADS FOVs for MW2 optics whose weapon-file deltas don't set adsZoomFov (so equipping them on
-- high-zoom weapons like snipers overrides the rifle's default scope zoom instead of inheriting it).
local DEFAULT_OPTIC_FOV = {
    eotech = 45,
    reflex = 50,
    acog = 30
}

-- What MW2 changes on a gun with an attachment ("silencer", "fmj", "xmags", "rof", "grip", "acog", "eotech").
function Changes(weapon, attachment)
    local ref = WEAPONS[weapon.ClassName or ""]
    local own = ref and data.weapons[ref] and data.weapons[ref][attachment]
    if own then return own end
    local class = data.classes[CLASSES[weapon.GhostsAttachmentClass or ""] or ""]
    return class and class[attachment] or data.classes.all[attachment] or {}
end

local function scaleFalloff(bullet, nearScale, farScale)
    -- mg_base keeps the falloff as its start and its length; MW2 scales the start (maxDamageRange) and the end
    -- (minDamageRange)
    local start = bullet.DropOffStartRange
    local finish = start + bullet.EffectiveRange
    bullet.DropOffStartRange = start * nearScale
    bullet.EffectiveRange = math.max(finish * farScale - bullet.DropOffStartRange, 0)
end

-- the viewmodel FOV a gun's aimed Zoom.ViewModelFovMultiplier acts on (mg_viewmodel's)
local function aimedViewModelFov(weapon)
    return weapon.AimViewModelFOV or weapon.HipViewModelFOV or weapons.GetStored("mwc_base").ViewModelFOV
end

function Apply(attachment, weapon)
    local change = Changes(weapon, attachment.IW4Attachment)
    local bullet, primary = weapon.Bullet, weapon.Primary
    if change.maxDamageRange or change.minDamageRange then
        scaleFalloff(bullet, change.maxDamageRange or 1, change.minDamageRange or 1)
    end
    if change.damage then bullet.Damage[1] = bullet.Damage[1] * change.damage end
    if change.minDamage then bullet.Damage[2] = bullet.Damage[2] * change.minDamage end
    if change.clipSize then primary.ClipSize = math.floor(primary.ClipSize * change.clipSize + 0.5) end
    if change.fireTime then primary.RPM = primary.RPM / change.fireTime end
    if change.penetrateMultiplier then
        bullet.GhostsPenetrationMultiplier = (bullet.GhostsPenetrationMultiplier or 1) * change.penetrateMultiplier
    end
    -- MW2's FMJ round has its own tracer (<weapon>_fmj_mp's tracerType)
    if attachment.IW4Attachment == "fmj" and weapon.IWTracerFMJ then weapon.IWTracer = weapon.IWTracerFMJ end

    local kick = weapon.Recoil and weapon.Recoil.ViewKick
    if kick then
        if change.hipViewKickCenterSpeed and kick.Hip then
            kick.Hip.CenterSpeed = kick.Hip.CenterSpeed + change.hipViewKickCenterSpeed
        end
        if change.adsViewKickCenterSpeed and kick.Ads then
            kick.Ads.CenterSpeed = kick.Ads.CenterSpeed + change.adsViewKickCenterSpeed
        end
    end

    local adsZoomFov = change.adsZoomFov or DEFAULT_OPTIC_FOV[attachment.IW4Attachment]
    if adsZoomFov then
        weapon.Zoom.GhostsADSFOV = adsZoomFov
        weapon.Zoom.FovMultiplier = adsZoomFov / DEFAULT_FOV
        if attachment.IW4Attachment == "acog" then
            -- MW2 draws the gun with the scene's FOV (one refdef FOV, CG_GetViewFov; only the near plane differs), so the
            -- optic's zoom frames the gun too: the ACOG's tube fills the view at 30 as it does in MW2
            weapon.Zoom.ViewModelFovMultiplier = adsZoomFov / aimedViewModelFov(weapon)
        else
            weapon.Zoom.ViewModelFovMultiplier = weapon.Zoom.ViewModelFovMultiplier * 0.85
        end
        weapon.Zoom.CanHoldBreath = false
    end
    for name, ratio in pairs({Ads_In = change.adsTransInTime, Ads_Out = change.adsTransOutTime}) do
        local animation = weapon.Animations[name]
        if animation then animation.Fps = (animation.Fps or ANIMATION_FPS) / ratio end
    end

    if attachment.IW4Attachment == "silencer" then mwc_ghosts_attachments.ApplySilencer(weapon) end
end

-- MW2's separate world model, rooted on the same tag as the view model: by the gun's weapon class
-- (attachment.IW4WorldModels, the class's own or "default"), else attachment.WorldModel
local function worldModel(attachment, weapon)
    local models = attachment.IW4WorldModels
    return models and (models[weapon.GhostsAttachmentClass] or models.default) or attachment.WorldModel
end

-- Makes an attachment file an MW2 attachment on top of the shared library: its family and mount decide where it
-- fits (as the Ghosts ones), MW2's changes for the attachment (ref, MW2's name for it) its stats, and its world model
-- MW2's own (IW4WorldModels).
function MakeShared(attachment, ref, family, mount)
    mwc_ghosts_attachments.MakeShared(attachment, family, mount)
    attachment.SourceGame = "iw4"
    attachment.IW4Attachment = ref
    function attachment:Stats(weapon)
        Apply(self, weapon)
    end
    if not attachment.IW4WorldModels then return end
    local BaseClass = MWC_GetAttachmentBaseClass(attachment.Base)
    function attachment:PostInitModels(weapon)
        BaseClass.PostInitModels(self, weapon)
        local model = worldModel(self, weapon)
        if CLIENT and model and IsValid(self.m_TpModel) then self.m_TpModel:SetModel(model) end
    end
end

-- Makes an attachment file an MW2 optic. The gun's SWEP.UniversalSightMounts entry places it: one without a Position
-- bonemerges on the gun's own tag (an MW2 gun's tag_acog_2) and only sets the eye; mwc_ghosts_attachments' OPTICS
-- derives one for every gun with a CQ-T mount. MW2's changes for it (ref) are its stats, and on a bonemerged host
-- MW2's world model replaces the view model in third person.
function MakeOptic(attachment, ref)
    attachment.SourceGame = "iw4"
    attachment.IW4Attachment = ref
    attachment.Bodygroups = {}
    attachment.AttachmentBodygroups = {}
    local BaseClass = MWC_GetAttachmentBaseClass(attachment.Base)
    function attachment:PostInitModels(weapon)
        BaseClass.PostInitModels(self, weapon)
        if CLIENT and self.VElement == nil and IsValid(self.m_TpModel) and self.WorldModel ~= nil then
            self.m_TpModel:SetModel(self.WorldModel)
        end
    end
    function attachment:Stats(weapon)
        BaseClass.Stats(self, weapon)
        Apply(self, weapon)
    end
end
