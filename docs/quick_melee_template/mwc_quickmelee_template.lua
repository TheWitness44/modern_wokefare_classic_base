AddCSLuaFile()
require("mwc_quick_knife")
require("mwc_iw7_melee")

-- Registers sound scripts from sound/mwc/quickmelee_template/<name>[_0..N].wav
mwc_iw7_melee.AddSounds("mwc_quickmelee_template.", "mwc/quickmelee_template/", {
    swing = 3,
    hit = 3,
    fatal = 3,
    env = 1
})

-- Registers a custom quick melee option in MW Options -> Viewmodel -> Quick Melee.
-- Timing, reach, lunge, and damage stay governed by the server's Quick Melee style (Ghosts, MW2 or World at War).
mwc_quick_knife.RegisterCosmetic({
    Id = "custom_quickmelee_template",
    Name = "Custom Quick Melee",
    Model = "models/weapons/mwc/c_quickmelee_template.mdl",
    -- Optional: bodygroup index for a "prop" bodygroup on your model (omit or 0 if unused)
    Bodygroup = 0,
    -- Sequence lists (multiple entries alternate between swings)
    Slice = {"melee_slice"},
    Fatal = {"melee_fatal"}, -- optional; falls back to Slice if omitted
    Miss = {"melee_miss"},   -- optional; falls back to Slice if omitted
    -- Frame counts for each sequence at 30 fps
    Frames = {
        melee_slice = 20,
        melee_fatal = 24,
        melee_miss = 20
    },
    Sounds = {
        Swing = "mwc_quickmelee_template.swing",
        Hit = "mwc_quickmelee_template.hit",
        Fatal = "mwc_quickmelee_template.fatal",
        Env = "mwc_quickmelee_template.env"
    }
})
