-- World at War's soft effect sprites: they fade out where they come close to what is behind them and to the camera, so a
-- fire standing in a wall or on the ground shows no cut edge, and they blend the colours as they are stored. The shader
-- and where it comes from: CoDTools/mwc_waw_build/soft_sprite_shader.
--
-- local fire = mwc_soft_sprites.Create("mwc/t4_fx/flame_fire", {feather = 0.025, blend = "screen"})
-- mwc_soft_sprites.Begin(fire) mesh.Begin(...) ... mesh.End() mwc_soft_sprites.End(fire)
AddCSLuaFile()
if SERVER then return end
module("mwc_soft_sprites", package.seeall)

local SHADER = "mwc_soft_b_"
local HAS_SHADER = render.GetDXLevel() >= 95 and file.Exists("shaders/fxc/" .. SHADER .. "ps30.vcs", "GAME")
    and file.Exists("shaders/fxc/" .. SHADER .. "vs30.vcs", "GAME")
-- GMod's _rt_ResolvedFullFrameDepth holds the view depth over this
local DEPTH_SCALE = 4000
local MATERIAL_FLAG_NOFOG = 16384
-- A depth pass draws the whole scene over again, so each one does for this long, as long as the view has turned and
-- moved less than this since (degrees, units). The shader makes up for the turning
local DEPTH_AGE, DEPTH_TURN, DEPTH_MOVE = 1 / 30, 4, 2

local BLENDS = {
    add = {BLEND_ONE, BLEND_ONE},
    screen = {BLEND_ONE_MINUS_DST_COLOR, BLEND_ONE},
    blend = {BLEND_SRC_ALPHA, BLEND_ONE_MINUS_SRC_ALPHA}
}

local sprites, softSprites = {}, {}
local lastDrawn, stateFrame, stateTarget = -1, -1, nil
-- the last depth pass: when it was asked for, and the view it was drawn from (fov: 0 until a sprite was drawn with it).
-- skipped: the last frame this module knows went without one
local depth = {skipped = -1, time = 0, fov = 0, pos = Vector(), ang = Angle()}

-- a constant that is the same as last frame's is left alone: each one set is work for the renderer
local function setConstant(sprite, name, value)
    if sprite[name] == value then return end
    sprite[name] = value
    sprite.mat:SetFloat(name, value)
end

-- path: a plain UnlitGeneric material that reads and writes raw colours. parms.feather is featherParms.x, one over the
-- distance the sprite fades across (0 or nil: hard); parms.blend is "add", "screen" or "blend"
function Create(path, parms)
    local feather = parms.feather or 0
    local name = string.format("%s/%s/%g_%s", SHADER, path, feather, parms.blend)
    if sprites[name] then return sprites[name] end

    local blend = BLENDS[parms.blend]
    local plain = Material(path)
    -- sums: it only adds, so it may be drawn before or after any other that does
    local sprite = {mat = plain, sums = parms.blend == "add"}
    if HAS_SHADER and feather > 0 then
        -- the constants of its own go in with the material: a map load drops whatever SetFloat gave it before then
        sprite.mat = CreateMaterial(name, "screenspace_general", {
            ["$pixshader"] = SHADER .. "ps30", ["$vertexshader"] = SHADER .. "vs30",
            ["$basetexture"] = plain:GetString("$basetexture"), ["$texture1"] = "_rt_ResolvedFullFrameDepth",
            ["$linearread_basetexture"] = "1", ["$linearread_texture1"] = "1", ["$linearwrite"] = "1",
            ["$vertexcolor"] = "1", ["$depthtest"] = "1", ["$cull"] = "0",
            ["$c0_x"] = tostring(feather), ["$c1_w"] = parms.blend == "blend" and "0" or "1"
        })
        sprite.nofog = bit.band(plain:GetInt("$flags") or 0, MATERIAL_FLAG_NOFOG) ~= 0
        sprite.src, sprite.dst = blend[1], blend[2]
        softSprites[#softSprites + 1] = sprite
    elseif parms.blend == "screen" then
        sprite.src, sprite.dst = blend[1], blend[2]
    end
    sprites[name] = sprite
    return sprite
end

-- How far the view has turned since the depth was drawn, around its forward, left and up
local function turnSinceDepth(view)
    local forward, left = view.angles:Forward(), -view.angles:Right()
    local depthUp = depth.ang:Up()
    return left:Dot(depthUp), -forward:Dot(depthUp), -forward:Dot(depth.ang:Right())
end

-- The scene's depth, the screen and the fog, which every soft sprite reads. The depth is the screen's alone
local function updateScene()
    local frame, target = FrameNumber(), render.GetRenderTarget()
    if stateFrame == frame and stateTarget == target then return end
    stateFrame, stateTarget = frame, target

    local view = render.GetViewSetup()
    if depth.skipped ~= frame and target == nil then
        depth.fov, depth.pos, depth.ang = view.fov, view.origin, view.angles
    end
    local hasDepth = depth.fov == view.fov and target == nil
    local depthScale = hasDepth and DEPTH_SCALE or 0
    local turnX, turnY, turnZ = 0, 0, 0
    if hasDepth then turnX, turnY, turnZ = turnSinceDepth(view) end
    local extent = math.tan(math.rad(view.fov / 2))
    local pixelX, pixelY = 1 / ScrW(), 1 / ScrH()
    local fogStart, fogEnd = render.GetFogDistances()
    local fogRange = 1 / math.max(fogEnd - fogStart, 1)
    local fogR, fogG, fogB = render.GetFogColor()
    local fogDensity = render.GetFogMode() == MATERIAL_FOG_NONE and 0 or 1
    for _, sprite in ipairs(softSprites) do
        setConstant(sprite, "$c0_y", depthScale)
        setConstant(sprite, "$c0_z", pixelX)
        setConstant(sprite, "$c0_w", pixelY)
        setConstant(sprite, "$c1_x", fogStart)
        setConstant(sprite, "$c1_y", fogRange)
        setConstant(sprite, "$c1_z", sprite.nofog and 0 or fogDensity)
        setConstant(sprite, "$c2_x", fogR / 255)
        setConstant(sprite, "$c2_y", fogG / 255)
        setConstant(sprite, "$c2_z", fogB / 255)
        setConstant(sprite, "$c3_x", turnX)
        setConstant(sprite, "$c3_y", turnY)
        setConstant(sprite, "$c3_z", turnZ)
        setConstant(sprite, "$c3_w", extent)
    end
end

function Begin(sprite)
    if sprite.nofog ~= nil then
        lastDrawn = FrameNumber()
        updateScene()
    end
    if sprite.src then render.OverrideBlend(true, sprite.src, sprite.dst, BLENDFUNC_ADD) end
    render.SetMaterial(sprite.mat)
end

function End(sprite)
    if sprite.src then render.OverrideBlend(false) end
end

local function depthStillFits()
    local ang = MainEyeAngles()
    return depth.fov > 0 and RealTime() - depth.time < DEPTH_AGE
        and MainEyePos():DistToSqr(depth.pos) < DEPTH_MOVE * DEPTH_MOVE
        and math.abs(math.AngleDifference(ang.p, depth.ang.p)) < DEPTH_TURN
        and math.abs(math.AngleDifference(ang.y, depth.ang.y)) < DEPTH_TURN
        and math.abs(math.AngleDifference(ang.r, depth.ang.r)) < DEPTH_TURN
end

-- Whether another add-on has the depth drawn this frame, which makes it as new as one of this module's own
local function othersNeedDepth()
    for id, needs in pairs(hook.GetTable().NeedsDepthPass) do
        if isstring(id) and id ~= "mwc_soft_sprites" and needs() then return true end
    end
    return false
end

-- Asked for as long as soft sprites are being drawn. An add-on that asks first keeps this from being called at all
hook.Add("NeedsDepthPass", "mwc_soft_sprites", function()
    if FrameNumber() - lastDrawn > 2 then
        depth.fov, depth.skipped = 0, FrameNumber()
        return
    end
    if depthStillFits() and not othersNeedDepth() then
        depth.skipped = FrameNumber()
        return
    end
    depth.time, depth.fov = RealTime(), 0
    return true
end)
