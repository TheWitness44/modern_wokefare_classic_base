-- A bullet impact for mg_base rounds (mwc_bullet_fx.Impact): Ghosts' impact sound for the surface, then Source's own
-- impact visuals (decal, dust, sparks) with their HL2 bullet-impact sound blocked. Energy rounds draw IW7's effect,
-- burn and scorch instead (mwc_iw7vfx), so Source's stay off.
require("mwc_bullet_fx")

local blocking = false

hook.Add("EntityEmitSound", "MWCBulletFX_BlockSourceImpactSound", function(data)
    if not blocking then return end
    local name = data.OriginalSoundName or data.SoundName or ""
    if string.find(name, "BulletImpact", 1, true) or string.find(name, "impact_bullet", 1, true) then return false end
end)

function EFFECT:Init(data)
    if mwc_bullet_fx.PlayImpact(data) then return end
    data:SetFlags(0)
    blocking = true
    util.Effect("Impact", data, false)
    blocking = false
end

function EFFECT:Think()
    return false
end

function EFFECT:Render()
end
