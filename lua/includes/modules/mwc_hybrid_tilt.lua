-- Ghosts' hybrid sight toggle tilt (CoDTools/hybrid_tilt). Ghosts flips a hybrid scope (the thermal hybrid, the VMR)
-- with each gun's <scope>_toggle_on / _off clips, where only the scope's hinge and tag_ads move. The tag_ads motion is
-- an additive tilt on the gun's hold, reused across the guns (the assault rifles' match to 0.16 units; the DMRs swing a
-- few degrees less). The pack poses its viewmodels by offsets rather than by tag_ads, so the viewmodel's origin stands
-- in for tag_ads and the tilt goes on in the viewmodel's own frame. Every gun gets it, the Honey Badger too: its toggle
-- clips are held idles. The hinge is the scope model's own flip sequences. A sight opts in with
-- ReticleHybrid.ToggleTilt.
AddCSLuaFile()
module("mwc_hybrid_tilt", package.seeall)

-- the pack's viewmodels are IW's at this scale
local SCALE = 0.375
local FPS = 30
local AIM_MODE_TASK = "AimMode"

-- The Honey Badger's thermal_scope_toggle_on (flipping aside, to the alternate sight) and _off (flipping back): per
-- frame, the change in cast units (forward, left, up), then in degrees (Source pitch, yaw, roll)
local CURVES = {
    On = {
        {0, 0, 0, 0, 0, 0},
        {0.1484, 1.5079, -2.0529, 0, 0, -15.0955},
        {0.2069, -0.3142, -0.2861, -0.5757, 1.0667, -4.7106},
        {0.2558, -3.728, 1.9014, -1.071, 1.784, 15.6316},
        {0.4393, -3.8327, 2.238, -0.5726, -0.3336, 20.3258},
        {0.451, -2.1362, 1.649, -0.3089, -1.3117, 13.5668},
        {0.4119, 0.0838, 0.2861, -0.0916, -1.5047, 1.012},
        {0.3319, 1.0891, -0.6394, 0.0506, -1.4347, -5.7424},
        {0.1728, 0.6074, -0.3281, 0.0815, -0.7787, -2.9421},
        {0.0137, 0.1257, -0.0168, 0.0386, 0.1259, -0.1363},
        {-0.0449, -0.1466, 0.1178, -0.0002, 0.3707, 1.1331},
        {-0.0363, -0.1173, 0.0942, -0.0058, 0.2797, 0.9582},
        {-0.0277, -0.088, 0.0707, -0.0026, 0.1626, 0.5683},
        {-0.0191, -0.0586, 0.0471, -0.0001, 0.0455, 0.1784},
        {-0.0105, -0.0293, 0.0236, 0, 0.0227, 0.0892},
        {0, 0, 0, 0, 0, 0}
    },
    Off = {
        {0, 0, 0, 0, 0, 0},
        {0.4197, -2.537, 1.0658, -0.3462, 2.4938, 10.2309},
        {0.2998, 2.2944, -0.6832, 1.5457, 1.9514, -10.5},
        {-0.084, 3.0886, -3.252, 1.1457, 1.6256, -25.7011},
        {-0.5277, 2.0517, -4.7823, 0.3332, 2.1218, -32.6308},
        {-0.8755, 0.6839, -5.3288, -0.1877, 3.2376, -34.5351},
        {-1.0194, 0.1544, -5.3288, -0.2865, 4.0949, -34.1498},
        {-1.0794, -0.0882, -5.1102, -0.3174, 4.6518, -32.5763},
        {-1.1093, 0.1103, -5.7661, -0.2906, 5.0315, -36.0502},
        {-1.0853, 0.3971, -5.9027, -0.2349, 5.1858, -36.6691},
        {-0.9534, 0.706, -4.9736, -0.1555, 4.8733, -31.4219},
        {-0.7016, 0.3971, -2.7054, -0.0825, 4.1519, -17.8063},
        {-0.4317, -0.3309, -0.8745, -0.0213, 3.1906, -5.2677},
        {-0.2399, -0.7721, -0.0273, -0.0008, 2.0916, 1.5775},
        {-0.1379, -0.7942, 0.2186, 0.0008, 1.2211, 3.5329},
        {-0.081, -0.5184, 0.164, -0.0015, 0.6051, 2.2768},
        {-0.024, -0.2427, 0.1093, 0.0017, 0.1784, 1.1506},
        {-0.012, -0.0882, 0.0137, 0, 0, 0.1679},
        {0, 0.0662, -0.082, 0, 0, -0.6015},
        {0, 0.0882, -0.0956, 0, 0, -0.9617},
        {0, 0.1103, -0.1093, 0, 0, -0.7222},
        {0, 0.0735, -0.0729, 0, 0, -0.4826},
        {0, 0.0368, -0.0364, 0, 0, -0.2413},
        {0, 0, 0, 0, 0, 0}
    }
}

local tiltPos, tiltAng = Vector(), Angle()

-- The curve and frame of the weapon's sight toggle, or nil outside one. The aim mode task flips the sight, from
-- NextSecondaryFire on; aim mode 1 is the alternate sight.
local function toggleFrame(weapon)
    local sight = weapon:GetSight()
    local hybrid = sight and sight.ReticleHybrid
    if not hybrid or not hybrid.ToggleTilt or weapon:GetVariableZoom() then return end
    local task = weapon.Tasks[weapon:GetCurrentTask()]
    if not task or task.Name ~= AIM_MODE_TASK then return end

    local curve = weapon:GetAimMode() == 1 and CURVES.On or CURVES.Off
    local frame = (CurTime() - weapon:GetNextSecondaryFire()) * FPS + 1
    if frame < 1 or frame >= #curve then return end
    return curve, frame
end

-- Adds the toggle's tilt to the viewmodel's final position and angles
function Apply(weapon, pos, ang)
    local curve, frame = toggleFrame(weapon)
    if not curve then return end

    local i = math.floor(frame)
    local a, b, k = curve[i], curve[i + 1], frame - i
    tiltPos:SetUnpacked(Lerp(k, a[1], b[1]) * SCALE, Lerp(k, a[2], b[2]) * SCALE, Lerp(k, a[3], b[3]) * SCALE)
    tiltAng:SetUnpacked(Lerp(k, a[4], b[4]), Lerp(k, a[5], b[5]), Lerp(k, a[6], b[6]))
    local newPos, newAng = LocalToWorld(tiltPos, tiltAng, pos, ang)
    pos:Set(newPos)
    ang:Set(newAng)
end
