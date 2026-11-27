Quick Melee Addition Template (MWC Base)

Use this template to add a custom quick melee animation set that appears in the
MW Options -> Viewmodel -> Quick Melee dropdown (alongside the default knife and
any installed hero quick melees).

How to use:
1. Copy mwc_quickmelee_template.lua into lua/autorun/mwc_quickmelee_<your_name>.lua
2. Replace Id, Name, Model, sequence names, frame counts (at 30 fps), and Sounds.
3. Make sure your viewmodel (.mdl) uses a c_hands / MW rig compatible skeleton
   and includes tag_camera if you want camera motion during the swing.
4. Optional: if your model packs multiple props into a "prop" bodygroup, set
   Bodygroup = <index> (0 = blank/default).

Per-weapon quick melee override (alternative):
If you instead want a single gun to play its own quick melee animation on its own
viewmodel (like a Tactical Knife pistol or Riot Shield bash), set SWEP.QuickKnifeOwn
inside that weapon's shared.lua:

SWEP.QuickKnifeOwn = {
    Slice = "Melee_Slice",
    Stab = "Melee_Stab",
    SwipeDelay = 0.079,
    ChargeDelay = 0.1,
    SwipeTime = 0.8,
    ChargeTime = 1.159
}
