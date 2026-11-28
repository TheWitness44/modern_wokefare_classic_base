-- Targeted MWBase Attachment Injector Template
-- Place in: lua/weapons/mwc_base/modules/injectors/inj_<your_name>.lua
--
-- Use this simpler alternative when you only want to inject your attachment(s)
-- into a specific list of weapon classes at a known Customization slot index.
-- Note: target weapons must call mwc_utils.LoadInjectors(SWEP) in customization.lua.

INJECTOR.Attachment = {
    "att_my_universal_attachment"
    -- you can list multiple attachment class names here
}

-- Numeric index in SWEP.Customization where the attachment(s) will be appended
-- (e.g. 1 = Sights, 2 = Muzzle, etc. depending on the target weapon's customization.lua).
INJECTOR.Slot = 1

-- Exact SWEP folder / class names to inject into:
INJECTOR.SWEPs = {
    "mg_m4a1",
    "mg_scar",
    "mg_acr"
}
