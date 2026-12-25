-- MW2's Akimbo (PERKS_AKIMBO, PERKS_DESC_AKIMBO): a second gun in the left hand, fired on the aim button, with its own
-- magazine and no aiming down sights. The gun does the work (mwc_beretta/akimbo.lua); this turns it on with what MW2's
-- <weapon>_akimbo_mp file changes, which the gun lists in SWEP.AkimboStats as that file's values. The hip spread and
-- the reserve go in as their ratio to the single gun's (its stored SWEP), so other attachments' scaling holds; the
-- crouched and prone weapon offsets are the akimbo file's own. The akimbo shot is set by the gun (UpdateAkimbo).
ATTACHMENT.Base = "att_iw4_none_akimbo"
ATTACHMENT.Name = "Akimbo"
ATTACHMENT.Description = "Hip fire two weapons."
ATTACHMENT.Icon = Material("mwc/icons/mw2_shared/weapon_attachment_akimbo.png")
-- the generated MW2 guns keep the right hand's clips as GhostsAnimationSets.iw4_akimbo (mwc_iw4/akimbo.lua)
ATTACHMENT.GhostsFamily = "iw4_akimbo"

local BaseClass = MWC_GetAttachmentBaseClass(ATTACHMENT.Base)

local function scaleSpread(weapon, akimbo, single)
    for stance, range in pairs(akimbo) do
        local own, base = weapon.IWSpread[stance], single[stance]
        for i = 1, 2 do own[i] = own[i] * range[i] / base[i] end
    end
end

function ATTACHMENT:Stats(weapon)
    BaseClass.Stats(self, weapon)
    weapon.Akimbo = true
    local akimbo = weapon.AkimboStats
    if not akimbo then return end
    local single = weapons.GetStored(weapon.ClassName)
    if akimbo.IWSpread and weapon.IWSpread then scaleSpread(weapon, akimbo.IWSpread, single.IWSpread) end
    if akimbo.MaxAmmo and weapon.Primary.MaxAmmo then
        weapon.Primary.MaxAmmo = math.Round(weapon.Primary.MaxAmmo * akimbo.MaxAmmo / single.Primary.MaxAmmo)
    end
    for field, value in pairs(akimbo.IWMotion or {}) do
        weapon.IWMotion[field] = table.Copy(value)
    end
end
