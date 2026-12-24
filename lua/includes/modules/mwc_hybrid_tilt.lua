-- Ghosts' hybrid sight toggle tilt (CoDTools/hybrid_tilt). Ghosts flips a hybrid scope (the thermal hybrid, the VMR,
-- the tracker) with each gun's <scope>_toggle_on / _off clips, where only the scope's hinge and tag_ads move. Stored
-- as eye-space rigid motion (d_eye = dp + (I - R) * p0, Source pitch/yaw/roll in degrees) so the sight and gun follow
-- Ghosts' exact 3D screen trajectory on every weapon (Ghosts and Modern Warfare alike), regardless of each gun's
-- viewmodel origin offset. The hinge follows the same toggle clock via GetFlipState.
AddCSLuaFile()
module("mwc_hybrid_tilt", package.seeall)

-- the pack's viewmodels are IW's at this scale
local SCALE = 0.375
local FPS = 30
local AIM_MODE_TASK = "AimMode"

-- AK-12's thermal_scope_toggle_on (flipping aside, to the red dot) and _off (flipping back, to thermal) in eye space:
-- per frame, d_eye in cast units (forward, left, up), then degrees (Source pitch, yaw, roll)
local CURVES = {
    On = {
        {0, 0, 0, 0, 0, 0},
        {0.1484, 1.0062, -0.1957, 0, 0, -15.0955},
        {0.3558, -0.173, 0.3927, -0.5757, 1.0667, -4.7106},
        {0.5083, -2.1267, 0.4401, -1.071, 1.784, 15.6316},
        {0.4567, -2.5374, 0.1489, -0.5726, -0.3336, 20.3258},
        {0.3333, -1.7116, 0.1704, -0.3089, -1.3117, 13.5668},
        {0.2332, -0.355, 0.1579, -0.0916, -1.5047, 1.012},
        {0.1479, 0.3735, 0.0173, 0.0506, -1.4347, -5.7424},
        {0.0734, 0.2173, -0.0125, 0.0815, -0.7787, -2.9421},
        {0.0267, 0.1601, -0.013, 0.0386, 0.1259, -0.1363},
        {-0.0017, 0.032, -0.0182, -0.0002, 0.3707, 1.1331},
        {-0.0033, 0.0225, -0.0189, -0.0058, 0.2797, 0.9582},
        {-0.0085, -0.0064, 0.0029, -0.0026, 0.1626, 0.5683},
        {-0.0138, -0.0349, 0.0251, -0.0001, 0.0455, 0.1784},
        {-0.0079, -0.0175, 0.0125, 0, 0.0227, 0.0892},
        {0, 0, 0, 0, 0, 0}
    },
    Off = {
        {0, 0, 0, 0, 0, 0},
        {0.6943, -1.1044, 0.0129, -0.3462, 2.4938, 10.2309},
        {0.4851, 2.5326, -0.0633, 1.5457, 1.9514, -10.5},
        {0.1208, 3.0666, -0.5214, 1.1457, 1.6256, -25.7011},
        {-0.2653, 2.2948, -0.8127, 0.3332, 2.1218, -32.6308},
        {-0.504, 1.3437, -0.9187, -0.1877, 3.2376, -34.5351},
        {-0.5602, 1.0906, -0.9348, -0.2865, 4.0949, -34.1498},
        {-0.5609, 0.9974, -0.8786, -0.3174, 4.6518, -32.5763},
        {-0.563, 1.4132, -1.1029, -0.2906, 5.0315, -36.0502},
        {-0.5247, 1.7708, -1.1798, -0.2349, 5.1858, -36.6691},
        {-0.4069, 1.8425, -0.9418, -0.1555, 4.8733, -31.4219},
        {-0.2195, 1.2321, -0.4253, -0.0825, 4.1519, -17.8063},
        {-0.0694, 0.4915, -0.2004, -0.0213, 3.1906, -5.2677},
        {-0.0076, -0.0034, -0.1854, -0.0008, 2.0916, 1.5775},
        {-0.0016, -0.2061, -0.1684, 0.0008, 1.2211, 3.5329},
        {-0.0115, -0.2022, -0.0906, -0.0015, 0.6051, 2.2803},
        {-0.0032, -0.1261, -0.0275, 0.0017, 0.1784, 1.1506},
        {-0.016, -0.1093, 0.0073, 0, 0, 0.1679},
        {-0.008, -0.022, 0.017, 0, 0, -0.6015},
        {0, 0.0858, -0.0216, 0, 0, -0.9617},
        {0, 0.0641, -0.0161, 0, 0, -0.7222},
        {0, 0.0426, -0.0107, 0, 0, -0.4826},
        {0, 0.0212, -0.0054, 0, 0, -0.2413},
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

    -- a sight with its own toggle tilt brings it (ReticleHybrid.ToggleCurves {On, Off})
    local curves = hybrid.ToggleCurves or CURVES
    local curve = weapon:GetAimMode() == 1 and curves.On or curves.Off
    local frame = (CurTime() - weapon:GetNextSecondaryFire()) * FPS + 1
    if frame < 1 or frame >= #curve then return end
    return curve, frame
end

-- Returns the flip sequence name ("flip_on", "flip_off", "flipped", "idle") and 0..1 cycle locked to the toggle task's
-- real-time clock so the sight hinge stays frame-accurate with the gun tilt rather than compressing to SwitchDuration.
function GetFlipState(weapon)
    local task = weapon.Tasks[weapon:GetCurrentTask()]
    if task and task.Name == AIM_MODE_TASK and not weapon:GetVariableZoom() then
        local start = weapon:GetNextSecondaryFire()
        local total = weapon:GetNextPrimaryFire() - start
        local cycle = total > 0 and math.Clamp((CurTime() - start) / total, 0, 1) or 1
        return weapon:GetAimMode() == 1 and "flip_on" or "flip_off", cycle
    end
    if weapon:GetAimMode() == 1 then
        return "flipped", 1
    end
    return "idle", 0
end

-- Adds the toggle's tilt to the viewmodel's final position and angles in eye space
function Apply(weapon, pos, ang, eyePos, eyeAng)
    local curve, frame = toggleFrame(weapon)
    if not curve then return end

    local i = math.floor(frame)
    local a, b, k = curve[i], curve[i + 1], frame - i
    tiltPos:SetUnpacked(Lerp(k, a[1], b[1]) * SCALE, Lerp(k, a[2], b[2]) * SCALE, Lerp(k, a[3], b[3]) * SCALE)
    tiltAng:SetUnpacked(Lerp(k, a[4], b[4]), Lerp(k, a[5], b[5]), Lerp(k, a[6], b[6]))
    local newPos, newAng
    if eyePos and eyeAng then
        local relPos, relAng = WorldToLocal(pos, ang, eyePos, eyeAng)
        local movedPos, movedAng = LocalToWorld(relPos, relAng, tiltPos, tiltAng)
        newPos, newAng = LocalToWorld(movedPos, movedAng, eyePos, eyeAng)
    else
        newPos, newAng = LocalToWorld(tiltPos, tiltAng, pos, ang)
    end
    pos:Set(newPos)
    ang:Set(newAng)
end
