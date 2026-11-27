-- Where a gun puts a sight: SWEP.UniversalSightMounts[class], which mg_base applies as it creates the attachment.
-- A row without a Position bonemerges the sight onto the gun's own tag and only sets the eye. A row with one hangs the
-- sight off Bone: {Bone, Position (x side, y forward, z up), Angles, Bodygroups, AimPos, AimAng}, with WorldPosition and
-- WorldBone where the third-person fit differs, and ReticleLocal or ReticleOffset for a dot drawn from the mount bone.
AddCSLuaFile()
module("mwc_sight_mounts", package.seeall)

function Find(weapon, attachment)
    local mounts = weapon.UniversalSightMounts
    return mounts and mounts[attachment.ClassName]
end

-- ReticleLocal is the dot in the mount bone's frame, ReticleOffset the dot on the sight, which Position then moves
local function reticleInBone(mount)
    if mount.ReticleLocal then return mount.ReticleLocal end
    if not mount.ReticleOffset then return end
    local position = mount.Position
    return Vector(position.y, -position.x, position.z) + mount.ReticleOffset
end

-- a hybrid's alternate sight: the eye of its main sight, moved by the sight's HybridOffset {Pos, Angles} if it has one
-- (mg_viewmodel turns the gun about the eye, then moves it in the turned frame)
local function setHybridAim(attachment)
    local offset = attachment.HybridOffset
    attachment.HybridAimPos = offset and attachment.AimPos + offset.Pos or attachment.AimPos
    attachment.HybridAimAng = offset and attachment.AimAng + offset.Angles or attachment.AimAng
end

function Apply(attachment, mount)
    if mount.Position then
        attachment.VElement = {Bone = mount.Bone, WorldBone = mount.WorldBone, Position = mount.Position,
            WorldPosition = mount.WorldPosition, Angles = mount.Angles or Angle()}
        attachment.Bodygroups = table.Copy(mount.Bodygroups or {})
    elseif mount.Bodygroups then
        attachment.Bodygroups = table.Copy(mount.Bodygroups)
    end
    attachment.AimPos = mount.AimPos or attachment.AimPos
    attachment.AimAng = mount.AimAng or attachment.AimAng or Angle()
    if attachment.ReticleHybrid then setHybridAim(attachment) end
    local reticle = reticleInBone(mount)
    if reticle then
        attachment.Reticle.MountBone = mount.Bone
        attachment.Reticle.LocalOffset = reticle
    end
end

function ApplyGunMount(attachment, weapon)
    local mount = Find(weapon, attachment)
    if mount then Apply(attachment, mount) end
end
