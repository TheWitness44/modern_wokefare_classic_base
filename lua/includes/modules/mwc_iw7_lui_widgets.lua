-- Infinite Warfare's LUI reticle widgets, as data for mwc_iw7_lui. GENERATED from IW7's own widgets (Jekyll's
-- decompiled ui/ingame/<widget>.lua) by CoDTools mwc_iw7_emc_20261010/attachments/lui_to_lua.py: regenerate, don't
-- edit. Units are 1080p LUI units; rect = SetAnchorsAndPosition's {left, right, top, bottom anchors, then offsets};
-- a track is {{property, value, milliseconds, easing}, ...}; the PostLoadFunc logic lives in mwc_iw7_lui.
-- One exception to the data: ReticlePhaseSweep's gradient image (hud_reticle_gradient_top_to_bottom) isn't in any
-- export, so the pack's VTF uses IW7's gradient_top profile (code_post_gfx), which matches the scanline in IW7
-- footage (CoDTools iw7_optics_research_20261011).
AddCSLuaFile()
module("mwc_iw7_lui_widgets")

W = {}

W.RedDot = {
    Size = {10, 10},
    Elements = {
        {Id = "DotShadow", Kind = "image", image = "hud_reticle_faded_dot", rgb = {1, 0, 0.054902}, alpha = 0, scale = 0.25},
        {Id = "Dot", Kind = "image", image = "hud_reticle_faded_dot", rgb = {1, 0, 0.0745098}, alpha = 0, scale = 0.25, rect = {0, 0, 0, 0, 0, 0, 0, 0}},
        {Id = "DotHighlight", Kind = "image", image = "hud_reticle_circle_fill", rgb = {1, 0.992157, 0.835294}, alpha = 0, scale = -0.55}
    },
    Sequences = {
        ADSIN = {
            DotShadow = {Loop = false, Tracks = {{{"alpha", 0.4, 30, "linear"}}, {{"scale", 0.25, 30, "linear"}}}},
            Dot = {Loop = false, Tracks = {{{"alpha", 1, 30, "linear"}}}},
            DotHighlight = {Loop = false, Tracks = {{{"alpha", 0.6, 30, "linear"}}}}
        },
        ADSOUT = {
            DotShadow = {Loop = false, Tracks = {{{"alpha", 0.3, 0, "linear"}, {"alpha", 0, 30, "linear"}}}},
            Dot = {Loop = false, Tracks = {{{"alpha", 1, 0, "linear"}, {"alpha", 0, 30, "linear"}}}},
            DotHighlight = {Loop = false, Tracks = {{{"alpha", 0.5, 0, "linear"}, {"alpha", 0, 30, "linear"}}}}
        }
    },
    OnBuild = {}
}

W.ReticleCrosshairEloYellow = {
    Size = {50, 50},
    Elements = {
        {Id = "ReticleCrosshair", Kind = "widget", Widget = "ReticleCrosshair", rgb = {1, 1, 0.03}, alpha = 0.4, rect = {0.5, 0.5, 0.5, 0.5, -8, 8, -8, 8}}
    },
    Sequences = {
        ADSIN = {
            ReticleCrosshair = {Loop = false, Tracks = {{{"alpha", 1, 70, "linear"}}}}
        },
        ADSOUT = {
            ReticleCrosshair = {Loop = false, Tracks = {{{"alpha", 0.4, 70, "linear"}}}}
        }
    },
    OnBuild = {{"ReticleCrosshair", "StaticOn"}}
}

W.ReticleCrosshair = {
    Size = {16, 16},
    Elements = {
        {Id = "ScopeReticleSpacer", Kind = "spacer", alpha = 0, Spacer = {minSizeADS = 3, maxSizeADS = 3, minSizeHip = 7, maxSizeHip = 16, adjustLeft = true, adjustRight = true, adjustTop = true, adjustBottom = true}},
        {Id = "RightLineShadow", Kind = "image", image = "hud_reticle_box_glow", blend = "blend", rgb = {0.72549, 0.72549, 0.72549}, rect = {1, 0, 0.5, 0.5, -4, 6, -3, 2}},
        {Id = "BottomLineShadow", Kind = "image", image = "hud_reticle_box_glow", blend = "blend", rgb = {0.72549, 0.72549, 0.72549}, rect = {0.5, 0.5, 1, 0, -3, 2, -4, 6}},
        {Id = "LeftLineShadow", Kind = "image", image = "hud_reticle_box_glow", blend = "blend", rgb = {0.72549, 0.72549, 0.72549}, rect = {0, 1, 0.5, 0.5, -8, 2, -3, 2}},
        {Id = "TopLineShadow", Kind = "image", image = "hud_reticle_box_glow", blend = "blend", rgb = {0.72549, 0.72549, 0.72549}, rect = {0.5, 0.5, 0, 1, -3, 2, -8, 2}},
        {Id = "RightLineMid", Kind = "image", image = "hud_reticle_box_glow", blend = "add", rect = {1, 0, 0.5, 0.5, -2, 4, -2, 1}},
        {Id = "LeftLineMid", Kind = "image", image = "hud_reticle_box_glow", blend = "add", rect = {0, 1, 0.5, 0.5, -6, 0, -2, 1}},
        {Id = "BottomLineMid", Kind = "image", image = "hud_reticle_box_glow", blend = "add", rect = {0.5, 0.5, 1, 0, -2, 1, -2, 4}},
        {Id = "TopLineMid", Kind = "image", image = "hud_reticle_box_glow", blend = "add", rect = {0.5, 0.5, 0, 1, -2, 1, -6, 0}}
    },
    Sequences = {
        StaticOn = {
            RightLineShadow = {Loop = true, Tracks = {{{"scale", 0.2, 0, "linear"}}, {{"alpha", 0.6, 0, "linear"}}, {{"rect", {1, 0, 0.5, 0.5, -3, 4, -3, 1}, 0, "linear"}}}},
            BottomLineShadow = {Loop = true, Tracks = {{{"scale", 0.2, 0, "linear"}}, {{"alpha", 0.6, 0, "linear"}}, {{"rect", {0.5, 0.5, 1, 0, -3, 1, -3, 4}, 0, "linear"}}}},
            LeftLineShadow = {Loop = true, Tracks = {{{"scale", 0.2, 0, "linear"}}, {{"alpha", 0.6, 0, "linear"}}, {{"rect", {0, 1, 0.5, 0.5, -6, 1, -3, 1}, 0, "linear"}}}},
            TopLineShadow = {Loop = true, Tracks = {{{"scale", 0.2, 0, "linear"}}, {{"alpha", 0.6, 0, "linear"}}, {{"rect", {0.5, 0.5, 0, 1, -3, 1, -6, 1}, 0, "linear"}}}},
            RightLineMid = {Loop = true, Tracks = {{{"alpha", 0.5, 0, "linear"}, {"alpha", 0.75, 80, "linear"}}, {{"image", "ui_default_white", 0, "linear"}}, {{"rect", {1, 0, 0.5, 0.5, -2, 3, -2, 0}, 0, "linear"}}}},
            LeftLineMid = {Loop = true, Tracks = {{{"alpha", 0.5, 0, "linear"}, {"alpha", 0.75, 80, "linear"}}, {{"image", "ui_default_white", 0, "linear"}}, {{"rect", {0, 1, 0.5, 0.5, -5, 0, -2, 0}, 0, "linear"}}}},
            BottomLineMid = {Loop = true, Tracks = {{{"alpha", 0.5, 0, "linear"}, {"alpha", 0.75, 80, "linear"}}, {{"image", "ui_default_white", 0, "linear"}}, {{"rect", {0.5, 0.5, 1, 0, -2, 0, -2, 3}, 0, "linear"}}}},
            TopLineMid = {Loop = true, Tracks = {{{"alpha", 0.5, 0, "linear"}, {"alpha", 0.75, 80, "linear"}}, {{"image", "ui_default_white", 0, "linear"}}, {{"rect", {0.5, 0.5, 0, 1, -2, 0, -5, 0}, 0, "linear"}}}}
        },
        StaticOff = {
            RightLineShadow = {Loop = false, Tracks = {{{"scale", 0, 0, "linear"}}, {{"rect", {1, 0, 0.5, 0.5, -3, 5, -3, 2}, 0, "linear"}}}},
            BottomLineShadow = {Loop = false, Tracks = {{{"scale", 0, 0, "linear"}}, {{"rect", {0.5, 0.5, 1, 0, -3, 2, -3, 5}, 0, "linear"}}}},
            LeftLineShadow = {Loop = false, Tracks = {{{"scale", 0, 0, "linear"}}, {{"rect", {0, 1, 0.5, 0.5, -6, 2, -3, 2}, 0, "linear"}}}},
            TopLineShadow = {Loop = false, Tracks = {{{"scale", 0, 0, "linear"}}, {{"rect", {0.5, 0.5, 0, 1, -3, 2, -6, 2}, 0, "linear"}}}},
            RightLineMid = {Loop = false, Tracks = {{{"image", "hud_reticle_box_glow", 0, "linear"}}, {{"rect", {1, 0, 0.5, 0.5, -3, 5, -2, 1}, 0, "linear"}}}},
            LeftLineMid = {Loop = false, Tracks = {{{"image", "hud_reticle_box_glow", 0, "linear"}}, {{"rect", {0, 1, 0.5, 0.5, -6, 2, -2, 1}, 0, "linear"}}}},
            BottomLineMid = {Loop = false, Tracks = {{{"image", "hud_reticle_box_glow", 0, "linear"}}, {{"rect", {0.5, 0.5, 1, 0, -2, 1, -3, 5}, 0, "linear"}}}},
            TopLineMid = {Loop = false, Tracks = {{{"image", "hud_reticle_box_glow", 0, "linear"}}, {{"rect", {0.5, 0.5, 0, 1, -2, 1, -6, 2}, 0, "linear"}}}}
        }
    },
    OnBuild = {}
}

W.AmmoCounterYellow = {
    Size = {40, 16},
    Elements = {
        {Id = "AmmoCounterBase", Kind = "widget", Widget = "AmmoCounterBase", rgb = {1, 1, 0.03}, alpha = 0, scale = 0.4, rect = {0.5, 0.5, 0.5, 0.5, -20, 20, 58, 74}, Overrides = {AmmoCounterShadow = {rgb = {0.9, 0.6, 0}, shadowMin = -0.3, shadowRgb = {0.9, 0.6, 0}}, AmmoCounter = {shadowMin = -0.2, shadowMax = 0.2, shadowRgb = {1, 0.99, 0.84}}}}
    },
    Sequences = {
        ADSIN = {
            AmmoCounterBase = {Loop = false, Tracks = {{{"alpha", 1, 60, "linear"}}, {{"rect", {0.5, 0.5, 0.5, 0.5, -20, 20, 57, 73}, 59, "linear"}}}}
        },
        ADSOUT = {
            AmmoCounterBase = {Loop = false, Tracks = {{{"alpha", 0, 60, "linear"}}, {{"rect", {0.5, 0.5, 0.5, 0.5, -13, 14, 59, 71}, 59, "linear"}}}}
        }
    },
    OnBuild = {}
}

W.AmmoCounterBase = {
    Size = {40, 16},
    Elements = {
        {Id = "AmmoCounterShadow", Kind = "text", alpha = 0.4, scale = 0.01, fontSize = 16, font = "EquipmentFont", align = "Center", shadowRgb = {0.7, 0.7, 0.7}, bind = "clipAmmoRightDisplay"},
        {Id = "AmmoCounter", Kind = "text", alpha = 0, fontSize = 16, font = "EquipmentFont", align = "Center", shadowMin = -1, shadowMax = 1, bind = "clipAmmoRightDisplay"}
    },
    Sequences = {
        Glow = {
            AmmoCounter = {Loop = false, Tracks = {{{"alpha", 0.4, 100, "linear"}}}}
        },
        NoGlow = {
            AmmoCounter = {Loop = false, Tracks = {{{"alpha", 0, 100, "linear"}}}}
        }
    },
    OnBuild = {}
}

W.ReticlePhase = {
    Size = {16, 16},
    Elements = {
        {Id = "ReticlePhaseBase", Kind = "widget", Widget = "ReticlePhaseBase", rgb = {0.670588, 1, 0.231373}, alpha = 0.4, rect = {0.5, 0.5, 0.5, 0.5, -8, 8, -8, 8}}
    },
    Sequences = {
        ADSIN = {
            ReticlePhaseBase = {Loop = false, Tracks = {{{"scale", 0.5, 60, "linear"}}, {{"alpha", 0.8, 60, "linear"}}}}
        },
        ADSOUT = {
            ReticlePhaseBase = {Loop = true, Tracks = {{{"alpha", 0.3, 0, "linear"}, {"alpha", 0.2, 60, "linear"}}, {{"scale", 0, 60, "linear"}}}}
        }
    },
    OnBuild = {{"ReticlePhaseBase", "Pulse"}}
}

W.ReticlePhaseBase = {
    Size = {16, 16},
    Elements = {
        {Id = "ScopeReticleSpacer", Kind = "spacer", alpha = 0, rect = {0, 0, 0, 0, 16, -16, 0, 0}, Spacer = {minSizeADS = 40, maxSizeADS = 40, minSizeHip = 10, maxSizeHip = 40, adjustLeft = true, adjustRight = true, adjustTop = true, adjustBottom = true}},
        {Id = "RightCrosshairS", Kind = "image", image = "hud_reticle_notch_rounded_long", rgb = {0.9, 0.6, 0}, alpha = 0.4, rect = {1, 0, 0.5, 0.5, -1, 19, -2, 2}},
        {Id = "LeftCrosshairS", Kind = "image", image = "hud_reticle_notch_rounded_long", rgb = {0.9, 0.6, 0}, alpha = 0.4, rect = {0, 1, 0.5, 0.5, -19, 1, -2, 2}},
        {Id = "Notch2S", Kind = "image", image = "hud_reticle_notch_rounded_long", rgb = {0.9, 0.6, 0}, alpha = 0.3, rect = {0.5, 0.5, 0.5, 0.5, -12.5, 12.5, 18.5, 23.5}},
        {Id = "Notch1S", Kind = "image", image = "hud_reticle_notch_rounded_long", rgb = {0.9, 0.6, 0}, alpha = 0.3, rect = {0.5, 0.5, 0.5, 0.5, -9.5, 9.5, 10.5, 15.5}},
        {Id = "RightCrosshair", Kind = "image", image = "hud_reticle_notch", blend = "add", alpha = 0.8, rect = {1, 0, 0.5, 0.5, 0, 18, -2, 2}},
        {Id = "LeftCrosshair", Kind = "image", image = "hud_reticle_notch", blend = "add", alpha = 0.8, rect = {0, 1, 0.5, 0.5, -18, 0, -2, 2}},
        {Id = "Notch2", Kind = "image", image = "hud_reticle_notch", blend = "add", alpha = 0.8, rect = {0.5, 0.5, 0.5, 0.5, -11, 11, 19, 23}},
        {Id = "Notch1", Kind = "image", image = "hud_reticle_notch", blend = "add", alpha = 0.8, rect = {0.5, 0.5, 0.5, 0.5, -8, 8, 11, 15}},
        {Id = "ArrowS", Kind = "image", image = "hud_reticle_caret", rgb = {0.9, 0.6, 0}, alpha = 0, scale = 0.17, rect = {0.5, 0.5, 0.5, 0.5, -7, 7, -4, 10}},
        {Id = "Arrow", Kind = "image", image = "hud_reticle_caret", blend = "add", alpha = 0, rect = {0.5, 0.5, 0.5, 0.5, -7, 7, -4, 10}},
        {Id = "ArrowHighlight", Kind = "image", image = "hud_reticle_plaw_reticle", alpha = 0, zrot = 45, rect = {0.5, 0.5, 0.5, 0.5, -5, 5, 1, 11}}
    },
    Sequences = {
        ADSIN = {
            ScopeReticleSpacer = {Loop = false, Tracks = {}},
            RightCrosshairS = {Loop = false, Tracks = {{{"alpha", 0.2, 70, "linear"}}}},
            LeftCrosshairS = {Loop = false, Tracks = {{{"alpha", 0.2, 70, "linear"}}}},
            Notch2S = {Loop = false, Tracks = {{{"alpha", 0.3, 70, "linear"}}, {{"zrot", 0, 70, "linear"}}, {{"rect", {0.5, 0.5, 0.5, 0.5, -9, 9, 12, 16}, 70, "linear"}}}},
            Notch1S = {Loop = false, Tracks = {{{"alpha", 0.3, 70, "linear"}}, {{"zrot", 0, 70, "linear"}}, {{"rect", {0.5, 0.5, 0.5, 0.5, -13, 13, 20, 24}, 70, "linear"}}}},
            RightCrosshair = {Loop = false, Tracks = {{{"alpha", 0.8, 70, "linear"}}}},
            LeftCrosshair = {Loop = false, Tracks = {{{"alpha", 0.8, 70, "linear"}}}},
            Notch2 = {Loop = false, Tracks = {{{"alpha", 0.8, 70, "linear"}}, {{"zrot", 0, 70, "linear"}}, {{"rect", {0.5, 0.5, 0.5, 0.5, -8, 8, 12, 16}, 70, "linear"}}}},
            Notch1 = {Loop = false, Tracks = {{{"alpha", 0.8, 70, "linear"}}, {{"zrot", 0, 70, "linear"}}, {{"rect", {0.5, 0.5, 0.5, 0.5, -12, 12, 20, 24}, 70, "linear"}}}},
            ArrowS = {Loop = false, Tracks = {{{"alpha", 0.4, 70, "linear"}}}},
            Arrow = {Loop = false, Tracks = {{{"alpha", 0.8, 70, "linear"}}}},
            ArrowHighlight = {Loop = false, Tracks = {{{"alpha", 0.2, 70, "linear"}}}}
        },
        ADSOUT = {
            Notch2S = {Loop = false, Tracks = {{{"zrot", 0, 70, "linear"}}, {{"alpha", 0.4, 70, "linear"}}, {{"rect", {0.5, 0.5, 0.5, 0.5, -12, 12, 15.5, 20.5}, 70, "linear"}}}},
            Notch1S = {Loop = false, Tracks = {{{"zrot", 0, 70, "linear"}}, {{"alpha", 0.4, 70, "linear"}}, {{"rect", {0.5, 0.5, 0.5, 0.5, -9, 9, 7.5, 12.5}, 70, "linear"}}}},
            Notch2 = {Loop = false, Tracks = {{{"zrot", 0, 70, "linear"}}, {{"alpha", 1, 70, "linear"}}, {{"rect", {0.5, 0.5, 0.5, 0.5, -11, 11, 16, 20}, 70, "linear"}}}},
            Notch1 = {Loop = false, Tracks = {{{"zrot", 0, 70, "linear"}}, {{"alpha", 1, 70, "linear"}}, {{"rect", {0.5, 0.5, 0.5, 0.5, -8, 8, 8, 12}, 70, "linear"}}}},
            ArrowS = {Loop = false, Tracks = {{{"alpha", 0, 70, "linear"}}}},
            Arrow = {Loop = false, Tracks = {{{"alpha", 0, 70, "linear"}}}},
            ArrowHighlight = {Loop = false, Tracks = {{{"alpha", 0, 70, "linear"}}}}
        },
        Pulse = {
            RightCrosshairS = {Loop = true, Tracks = {{{"rect", {1, 0, 0.5, 0.5, -1, 19, -2, 2}, 0, "linear"}, {"rect", {1, 0, 0.5, 0.5, -1, 19, -2, 2}, 879, "linear"}, {"rect", {1, 0, 0.5, 0.5, 17, 39, -2, 2}, 870, "outQuadratic"}, {"rect", {1, 0, 0.5, 0.5, -1, 19, -2, 2}, 1150, "inQuadratic"}, {"rect", {1, 0, 0.5, 0.5, -1, 19, -2.01, 2.01}, 1089, "linear"}}}},
            LeftCrosshairS = {Loop = true, Tracks = {{{"rect", {0, 1, 0.5, 0.5, -19, 1, -2, 2}, 0, "linear"}, {"rect", {0, 1, 0.5, 0.5, -19, 1, -2, 2}, 879, "linear"}, {"rect", {0, 1, 0.5, 0.5, -37, -15, -2, 2}, 870, "outQuadratic"}, {"rect", {0, 1, 0.5, 0.5, -19, 1, -2, 2}, 1150, "inQuadratic"}, {"rect", {0, 1, 0.5, 0.5, -19, 1, -2.01, 2.01}, 1089, "linear"}}}},
            RightCrosshair = {Loop = true, Tracks = {{{"rect", {1, 0, 0.5, 0.5, 0, 18, -2, 2}, 0, "linear"}, {"rect", {1, 0, 0.5, 0.5, 0, 18, -2, 2}, 879, "linear"}, {"rect", {1, 0, 0.5, 0.5, 19, 37, -2, 2}, 870, "outQuadratic"}, {"rect", {1, 0, 0.5, 0.5, 0, 18, -2, 2}, 1150, "inQuadratic"}, {"rect", {1, 0, 0.5, 0.5, 0, 18, -2.01, 2.01}, 1089, "linear"}}}},
            LeftCrosshair = {Loop = true, Tracks = {{{"rect", {0, 1, 0.5, 0.5, -18, 0, -2, 2}, 0, "linear"}, {"rect", {0, 1, 0.5, 0.5, -18, 0, -2, 2}, 879, "linear"}, {"rect", {0, 1, 0.5, 0.5, -35, -17, -2, 2}, 870, "outQuadratic"}, {"rect", {0, 1, 0.5, 0.5, -18, 0, -2, 2}, 1150, "inQuadratic"}, {"rect", {0, 1, 0.5, 0.5, -18, 0, -2.01, 2.01}, 1089, "linear"}}}}
        }
    },
    OnBuild = {}
}

W.ReticlePhaseSweep = {
    Size = {16, 16},
    Elements = {
        {Id = "GradientUp", Kind = "image", image = "hud_reticle_gradient_top_to_bottom", blend = "add", rgb = {0.670588, 1, 0.231373}, alpha = 0, rect = {0, 0, 0, 1, 0, 0, 4.69, 105.69}},
        {Id = "GradientUpTop", Kind = "image", image = "hud_reticle_gradient_top_to_bottom", blend = "add", rgb = {0.670588, 1, 0.231373}, alpha = 0, zrot = 180, rect = {0, 0, 0, 1, 0, 0, 0, 4.69}}
    },
    Sequences = {
        Scan = {
            GradientUp = {Loop = true, Tracks = {{{"alpha", 0, 0, "linear"}, {"alpha", 0.1, 300, "linear"}, {"alpha", 0.1, 1400, "linear"}, {"alpha", 0, 300, "linear"}}, {{"rect", {0, 0, 0, 1, -243, 243, 138, 188}, 0, "linear"}, {"rect", {0, 0, 0, 1, -242, 242, -153.69, -103.69}, 2000, "linear"}, {"rect", {0, 0, 0, 1, -243, 243, -154, -104}, 2000, "linear"}}}},
            GradientUpTop = {Loop = true, Tracks = {{{"alpha", 0, 0, "linear"}, {"alpha", 0.1, 300, "linear"}, {"alpha", 0.1, 1400, "linear"}, {"alpha", 0, 300, "linear"}}, {{"rect", {0, 0, 0, 1, -243, 243, 133, 138}, 0, "linear"}, {"rect", {0, 0, 0, 1, -242, 242, -158.69, -153.69}, 2000, "linear"}, {"rect", {0, 0, 0, 1, -243, 243, -158.69, -153.69}, 2000, "linear"}}}}
        }
    },
    OnBuild = {{nil, "Scan"}}
}

W.ReticleACOGNotchedMeters = {
    Size = {29, 29},
    Elements = {
        {Id = "NotchRight", Kind = "image", image = "hud_reticle_notch_meter", rgb = {0, 0, 0}, alpha = 0.6, rect = {1, 0, 0.5, 0.5, 22, 124, -9, 8}},
        {Id = "NotchLeft", Kind = "image", image = "hud_reticle_notch_meter", rgb = {0, 0, 0}, alpha = 0.6, rect = {0, 1, 0.5, 0.5, -124, -22, -9, 8}},
        {Id = "RingShadow", Kind = "image", image = "hud_reticle_circle_notch_dot", rgb = {1, 0, 0}, alpha = 0.4, scale = 0.05, zrot = 180},
        {Id = "RingOuterGlow", Kind = "image", image = "hud_reticle_circle_notch_dot", blend = "add", rgb = {1, 0, 0}, alpha = 0, scale = 0.1, zrot = 180},
        {Id = "RingInnerGlow", Kind = "image", image = "hud_reticle_circle_notch_dot", blend = "add", rgb = {1, 0, 0}, alpha = 0.4, zrot = 180},
        {Id = "Dot", Kind = "widget", Widget = "DotBase", rect = {0.5, 0.5, 0.5, 0.5, -3, 3, -3, 3}, Overrides = {DotShadow = {rgb = {1, 0, 0}}, Dot = {rgb = {1, 0, 0}}, DotHighlight = {rgb = {1, 0.66, 0.65}}}}
    },
    Sequences = {
        ADSOUT = {
            NotchRight = {Loop = false, Tracks = {{{"alpha", 0, 20, "linear"}}, {{"scale", -0.5, 20, "linear"}}, {{"rect", {1, 0, 0.5, 0.5, -16, 86, -9, 8}, 19, "linear"}}}},
            NotchLeft = {Loop = false, Tracks = {{{"alpha", 0, 20, "linear"}}, {{"scale", -0.5, 20, "linear"}}, {{"rect", {0, 1, 0.5, 0.5, -86, 16, -9, 8}, 19, "linear"}}}},
            RingShadow = {Loop = false, Tracks = {{{"alpha", 0, 20, "linear"}}}},
            RingOuterGlow = {Loop = false, Tracks = {{{"alpha", 0, 60, "linear"}}}},
            RingInnerGlow = {Loop = false, Tracks = {{{"alpha", 0, 20, "linear"}}}},
            Dot = {Loop = false, Tracks = {{{"alpha", 0, 20, "linear"}}}}
        },
        ADSIN = {
            NotchRight = {Loop = false, Tracks = {{{"alpha", 0.6, 20, "linear"}}, {{"scale", 0, 20, "linear"}}, {{"rect", {1, 0, 0.5, 0.5, 22, 124, -9, 8}, 19, "linear"}}}},
            NotchLeft = {Loop = false, Tracks = {{{"alpha", 0.6, 20, "linear"}}, {{"scale", 0, 20, "linear"}}, {{"rect", {0, 1, 0.5, 0.5, -124, -22, -9, 8}, 19, "linear"}}}},
            RingShadow = {Loop = false, Tracks = {{{"alpha", 0.4, 20, "linear"}}}},
            RingOuterGlow = {Loop = false, Tracks = {{{"alpha", 0.4, 60, "linear"}}}},
            RingInnerGlow = {Loop = false, Tracks = {{{"alpha", 0.4, 20, "linear"}}}},
            Dot = {Loop = false, Tracks = {{{"alpha", 0.8, 20, "linear"}}}}
        }
    },
    OnBuild = {}
}

W.DotBase = {
    Size = {10, 10},
    Elements = {
        {Id = "DotShadow", Kind = "image", image = "hud_reticle_faded_dot", alpha = 0.4, scale = 0.25},
        {Id = "Dot", Kind = "image", image = "hud_reticle_faded_dot", blend = "add", scale = 0.25, rect = {0, 0, 0, 0, 0, 0, 0, 0}},
        {Id = "DotHighlight", Kind = "image", image = "hud_reticle_circle_fill", alpha = 0.6, scale = -0.55}
    },
    Sequences = {
    },
    OnBuild = {}
}

W.BlueDot = {
    Size = {10, 10},
    Elements = {
        {Id = "BlueDot", Kind = "widget", Widget = "RedDot", rect = {0, 0, 0, 0, 0, 0, 0, 0}, Overrides = {DotShadow = {rgb = {0, 0.04, 1}}, Dot = {rgb = {0, 0.04, 1}}, DotHighlight = {rgb = {0.8, 0.8, 1}}}}
    },
    Sequences = {
    },
    OnBuild = {}
}

W.AmmoCounterBlue = {
    Size = {50, 16},
    Elements = {
        {Id = "AmmoCounterBase", Kind = "widget", Widget = "AmmoCounterBase", scale = 0.5, rect = {0.5, 0.5, 0.5, 0.5, 139, 179, 91, 107}, Overrides = {AmmoCounterShadow = {rgb = {0.556863, 0.556863, 0.556863}, alpha = 0.6, shadowMin = -0.2, shadowRgb = {0.556863, 0.556863, 0.556863}}}}
    },
    Sequences = {
    },
    OnBuild = {}
}

W.ReticleThermal = {
    Size = {2, 2},
    Elements = {
        {Id = "ThermalShadow", Kind = "image", image = "hud_reticle_thermal", rgb = {0, 0.04, 1}, rect = {0.5, 0.5, 0.5, 0.5, -301.5, 300.2, -151.4, 150}},
        {Id = "Thermal", Kind = "image", image = "hud_reticle_thermal", blend = "add", rgb = {0.62, 1, 1}, rect = {0.5, 0.5, 0.5, 0.5, -301.5, 300.2, -151.4, 150}}
    },
    Sequences = {
    },
    OnBuild = {}
}
