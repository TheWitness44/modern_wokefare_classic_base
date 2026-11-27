-- First-person lasers. The viewmodel draws at its own FOV (the view setup's fovviewmodel) and the world at the
-- player's (fov), so a point of the viewmodel shows where the world point shows whose offset from the view axis is
-- k = tan(fov / 2) / tan(fovviewmodel / 2) times larger (mwc_ghostsfx's viewToWorld). A beam traced straight from the
-- viewmodel's emitter lands elsewhere than it is seen to point, and its dot, drawn in the viewmodel's projection, slid
-- over the surface whenever the gun turned off the view axis (USER 2026-10-12: lasers get offset when moving the
-- camera, like the Ghosts sights' dots). The beam is traced along the world line it is seen on instead, and its end
-- and dot are drawn back in the viewmodel's projection, on the spot the surface shows.
AddCSLuaFile()
module("mwc_lasers", package.seeall)

local tan, rad = math.tan, math.rad

local view = {k = 1, origin = Vector(), forward = Vector(1, 0, 0)}

-- Reads this frame's mapping: call in the viewmodel's pass before the rest. Passes drawn within it (a night vision
-- tube's picture) keep using it.
function BeginView()
    local setup = render.GetViewSetup()
    view.k = tan(rad(setup.fov * 0.5)) / tan(rad((setup.fovviewmodel or setup.fov) * 0.5))
    view.origin = setup.origin
    view.forward = setup.angles:Forward()
end

local function scaled(point, k)
    local offset = point - view.origin
    local along = view.forward * offset:Dot(view.forward)
    return view.origin + along + (offset - along) * k
end

-- a viewmodel point -> the world point shown at the same spot
function ToWorld(point)
    return scaled(point, view.k)
end

-- a world point -> the viewmodel point shown at the same spot
function ToView(point)
    return scaled(point, 1 / view.k)
end

-- a viewmodel direction -> the world direction its line is seen along
function ToWorldDirection(direction)
    local along = view.forward * direction:Dot(view.forward)
    local world = along + (direction - along) * view.k
    world:Normalize()
    return world
end

-- A laser's trace from an emitter (pos, direction; the viewmodel's own with fromView) out to range, starting traceBack
-- behind it so a wall it touches still takes the dot. Returns the trace and the emitter's world position.
function Trace(weapon, pos, direction, range, traceBack, fromView)
    if fromView then pos, direction = ToWorld(pos), ToWorldDirection(direction) end
    local tr = util.TraceLine({start = pos - direction * traceBack, endpos = pos + direction * range,
        filter = {weapon, weapon:GetOwner()}, mask = MASK_SHOT})
    return tr, pos
end

-- A dot lying on a surface (its world position and normal) as the world shows it: drawn in the viewmodel's
-- projection when inView. rotation turns it about the normal, in degrees.
function DrawDot(material, pos, normal, size, color, rotation, inView)
    render.SetMaterial(material)
    if not inView then
        render.DrawQuadEasy(pos, normal, size, size, color, rotation)
        return
    end
    local ang = normal:Angle()
    ang:RotateAroundAxis(normal, rotation)
    local half = size * 0.5
    local right, up = ang:Right() * half, ang:Up() * half
    -- the corners as an eye looking down the normal sees them: top left, top right, bottom right, bottom left
    render.DrawQuad(ToView(pos + up + right), ToView(pos + up - right), ToView(pos - up - right),
        ToView(pos - up + right), color)
end
