--ArachnitCZ is cool and awesome and perfect and epic and he beat me and ViperCZ
AddCSLuaFile()
require("mwc_utils")
require("mwc_scopes")
require("mwc_sight_mounts")
require("mwc_bob")
require("mwc_spread")
require("mwc_flinch")
require("mwc_breath")
require("mwc_lean")
require("mwc_dryfire")
require("mwc_ghostsfx")
require("mwc_iw7vfx")
require("mwc_iw_tracers")
require("mwc_iw4_flash")
require("mwc_iw7_reflections")
require("mwc_hitreg")
require("mwc_bullet_fx")
require("mwc_quick_knife")
require("mwc_perks")
require("mwc_debug_draw")
--fork: the spawn menu's server settings go through the server (cl_spawnmenu.lua); required here so the server sends it
require("mwc_server_settings")

function SWEP:IsQuickKnifeLunging()
    return mwc_quick_knife.IsLunging(self)
end

if (SERVER) then
    util.AddNetworkString("mwc_doejection")
    util.AddNetworkString("mwc_worldejection")
    util.AddNetworkString("mwc_sp_shotfeedback")
    util.AddNetworkString("mwc_shot")
end

if (CLIENT) then
    net.Receive("mwc_doejection", function()
        local weapon = net.ReadEntity()
        local code = net.ReadUInt(2)
        local attName
        if code == 0 then
            attName = "eject"
        elseif code == 1 then
            attName = "eject_le"
        else
            attName = net.ReadString()
        end

        if not IsValid(weapon) or weapon.DoEjection == nil then
            return
        end

        weapon.m_bNetworkedEjection = true
        weapon:DoEjection(attName)
        weapon.m_bNetworkedEjection = nil
    end)

    --fork: another player's shell (or an NPC's), from its world model (SWEP:PlayWorldShell)
    net.Receive("mwc_worldejection", function()
        local weapon = net.ReadEntity()
        local left = net.ReadBool()

        if IsValid(weapon) and weapon.PlayWorldShell ~= nil then
            weapon:PlayWorldShell(left)
        end
    end)

    net.Receive("mwc_sp_shotfeedback", function()
        local weapon = net.ReadEntity()
        local shot = net.ReadUInt(10)

        if IsValid(weapon) and weapon.ShakeCamera ~= nil and weapon.KickRecoil ~= nil then
            weapon:ShakeCamera()
            weapon:KickRecoil(shot)
        end
    end)

    -- Unified unreliable per-shot remote observer message: bundles third-person gesture,
    -- muzzle flash, world shell ejection, and tracers into one packet per shot.
    net.Receive("mwc_shot", function()
        local weapon = net.ReadEntity()
        local flags = net.ReadUInt(4)
        local valid = IsValid(weapon)

        if bit.band(flags, 1) ~= 0 then
            local slot = net.ReadUInt(2)
            local anim = net.ReadInt(12)
            if valid then
                local owner = weapon:GetOwner()
                if IsValid(owner) then
                    owner:AnimRestartGesture(slot, anim, true)
                end
            end
        end

        if bit.band(flags, 2) ~= 0 then
            local flashKind = net.ReadUInt(2)
            local flashLeft = net.ReadBool()
            if valid then
                if flashKind == 0 and weapon.GhostsMuzzleFX and mwc_ghostsfx and mwc_ghostsfx.PlayWeaponFlash then
                    mwc_ghostsfx.PlayWeaponFlash(weapon, flashLeft)
                elseif flashKind == 1 and weapon.IW4FlashEffect and mwc_iw4_flash and mwc_iw4_flash.PlayWeaponFlash then
                    mwc_iw4_flash.PlayWeaponFlash(weapon)
                elseif flashKind == 2 and weapon.IW7MuzzleFX and mwc_iw7vfx and mwc_iw7vfx.PlayWeaponFlash then
                    mwc_iw7vfx.PlayWeaponFlash(weapon, flashLeft)
                end
            end
        end

        if bit.band(flags, 4) ~= 0 then
            local ejectLeft = net.ReadBool()
            if valid and weapon.PlayWorldShell ~= nil then
                weapon:PlayWorldShell(ejectLeft)
            end
        end

        if bit.band(flags, 8) ~= 0 then
            local tracerLeft = net.ReadBool()
            local count = net.ReadUInt(6)
            if valid then weapon.m_AkimboLeftTracer = tracerLeft end
            for _ = 1, count do
                local hitpos = net.ReadVector()
                if valid and weapon.PlayTracerHit ~= nil then
                    weapon:PlayTracerHit(hitpos)
                end
            end
            if valid then weapon.m_AkimboLeftTracer = nil end
        end
    end)
end

function clearBaseClass(t)
    t.BaseClass = nil
    
    for i, v in pairs(t) do
        if (istable(v)) then
            clearBaseClass(v)
        end
    end
end

--fork: a copy of an attachment, with the name and description it goes by on this gun (SWEP.AttachmentText[class] =
--{Name = , Description = }, either may be left out)
function SWEP:CopyAttachment(attachmentClass)
    local att = table.Copy(self:GetStoredAttachment(attachmentClass))
    local text = self.AttachmentText and self.AttachmentText[attachmentClass]
    if (text) then
        att.Name = text.Name or att.Name
        att.Description = text.Description or att.Description
    end
    return att
end

function SWEP:GetStoredAttachment(ind)
    if (istable(ind)) then
        PrintTable(ind)
        error("Something went wrong when loading an attachment! Probably still using old customization method (read above for info).")
    end
    
    if (MWC_ATTS[ind] == nil) then
        error("Attachment "..(ind != nil && ind || "none").." is missing!")
    end
    
    return MWC_ATTS[ind]
end

local cvBreathingSV
local breathTotalScratch = Angle()

if CLIENT then
    function SWEP:SampleBreathingInto(outAng)
        if mwc_breath.ReadSwayInto and mwc_breath.ReadSwayInto(self, outAng) then
            if mwc_bob.AddAdsBobInto then
                mwc_bob.AddAdsBobInto(self, outAng)
            else
                outAng:Add(mwc_bob.ReadAdsBob(self))
            end
            return outAng
        end
        local netAng = self:GetBreathingAngle()
        outAng:SetUnpacked(
            math.NormalizeAngle(netAng.p),
            math.NormalizeAngle(netAng.y),
            math.NormalizeAngle(netAng.r)
        )
        return outAng
    end
end

--fork: breathing and idle sway: IW's hold breath and aimed idle sway (mwc_breath). The server owns the breath and the
--sway clock and networks the angle (per-realm clocks drift apart whenever one realm misses the key).
function SWEP:GetBreathingSwayAngle()
    if CLIENT then
        local out = Angle()
        return self:SampleBreathingInto(out)
    end

    local plr = self:GetOwner()
    if not IsValid(plr) then
        mwc_breath.Publish(self)
        if self.m_LastBreathSetP ~= 0 or self.m_LastBreathSetY ~= 0 or self.m_LastBreathSetR ~= 0 then
            breathTotalScratch:SetUnpacked(0, 0, 0)
            self:SetBreathingAngle(breathTotalScratch)
            self.m_LastBreathSetP, self.m_LastBreathSetY, self.m_LastBreathSetR = 0, 0, 0
        end
        breathTotalScratch:SetUnpacked(0, 0, 0)
        return Angle(0, 0, 0)
    end

    --several calls in one server tick integrate once
    local now = CurTime()
    local dt = math.Clamp(now - (self.m_BreathLast or now), 0, 0.1)
    self.m_BreathLast = now

    --the Ghosts ADS walk bob is part of the aim, so the sight and the bullets move together; it runs with breathing off
    --too
    local walkBob = mwc_bob.UpdateAdsBob(self, plr, dt)

    breathTotalScratch:SetUnpacked(walkBob.p, walkBob.y, walkBob.r)
    cvBreathingSV = cvBreathingSV or GetConVar("mwc_sv_breathing")
    if cvBreathingSV and cvBreathingSV:GetBool() then
        --read from the pressed keys only when holding breath is actually possible
        local wantHold = self:GetAimDelta() >= 1 and mwc_breath.CanHold(self)
            and mwc_input.IsBindPressed(plr, "holdbreath")
        local idleAng = mwc_breath.Update(self, plr, wantHold, dt)
        breathTotalScratch:Add(idleAng)
    else
        mwc_breath.Publish(self)
    end

    local bp, by, br = breathTotalScratch.p, breathTotalScratch.y, breathTotalScratch.r
    if self.m_LastBreathSetP ~= bp or self.m_LastBreathSetY ~= by or self.m_LastBreathSetR ~= br then
        self:SetBreathingAngle(breathTotalScratch)
        self.m_LastBreathSetP, self.m_LastBreathSetY, self.m_LastBreathSetR = bp, by, br
    end
    return Angle(bp, by, br)
end

--fork: scale for other addons' camera walk bobs (IW4 Player Mechanics reads it): 6x+ optics cut the camera bob at ADS
--like the gun bob (mwc_bob.ZoomScale), so the scoped view doesn't swim
function SWEP:GetViewBobScale()
    return Lerp(self:GetAimDelta(), 1, mwc_bob.ZoomScale(self))
end

--fork: the aim the bullets leave along, as copies the caller may change
function SWEP:GetFireViewPunchAngles()
    local owner = self:GetOwner()
    if not IsValid(owner) or not owner.GetViewPunchAngles then return Angle(0, 0, 0) end
    local punch = owner:GetViewPunchAngles()
    return Angle(punch.p, punch.y, punch.r)
end

function SWEP:GetFireEyeAngles()
    local owner = self:GetOwner()
    if not IsValid(owner) then return Angle(0, 0, 0) end
    local ang = owner:EyeAngles()
    return Angle(ang.p, ang.y, ang.r)
end

--a zero ADS cone makes the main sight pinpoint at full ADS (never on multi-pellet buckshot)
local function isPinpointAds(self)
    local useSec = self:HasFlag("UsingUnderbarrel") and self.Secondary.Cone ~= nil
    local bulletTbl = useSec and self.Secondary.Bullet or self.Bullet
    if bulletTbl and (bulletTbl.NumBullets or 1) > 1 then
        return false
    end
    local coneTbl = useSec and self.Secondary.Cone or self.Cone
    local adsCone = useSec and (coneTbl.Ads ~= nil and coneTbl.Ads or coneTbl.Hip) or coneTbl.Ads
    return adsCone ~= nil and adsCone <= 0
        and self:HasFlag("Aiming") and self:GetAimDelta() >= 0.9
        and self:GetAimModeDelta() <= self.m_hybridSwitchThreshold
end

--fork: the cone the bullets use; holding breath steadies the shot as it steadies the sway. A gun with IW's hip spread
--(SWEP.IWSpread) takes its cone from mwc_spread, the ADS floor included.
function SWEP:GetEffectiveCone()
    local cone = self:GetCone()

    if (self:HasFlag("UsingUnderbarrel")) then
        return cone
    end

    if (mwc_spread.Uses(self)) then
        cone = mwc_spread.Cone(self)
    elseif (isPinpointAds(self)) then
        return 0
    end

    return cone
end

function SWEP:ShouldSuppressConeIncrease()
    if (self:HasFlag("UsingUnderbarrel")) then
        return false
    end

    return isPinpointAds(self)
end

SWEP.Category = "MG" 
SWEP.Spawnable = false
SWEP.AdminOnly = false
SWEP.PrintName = "Base Weapon"
SWEP.Base = "weapon_base"
SWEP.IsMWCBase = true
SWEP.BounceWeaponIcon = false
-- SWEP.m_WeaponDeploySpeed = 12 --fastest it can be because Think freezes when weapon is drawing
SWEP.ViewModel = "models/weapons/c_arms.mdl"
SWEP.VModel = "models/weapons/v_357.mdl"

SWEP.RenderGroup = RENDERGROUP_OPAQUE
SWEP.RenderMode = RENDERMODE_NORMAL

SWEP.ViewModelFlip = false
SWEP.ViewModelFOV = 64
SWEP.WorldModel = "models/weapons/w_357.mdl"
SWEP.AutoSwitchFrom = false
SWEP.AutoSwitchTo = false
SWEP.BobScale = 0 
SWEP.SwayScale = 0
SWEP.DrawAmmo = true
SWEP.DrawCrosshair = false
SWEP.UseHands = false

SWEP.Primary.DefaultClip = 0
--fork: explicit defaults so BuildCustomizedGun's DeepObjectCopy resets silencer sound overrides on unequip
SWEP.Primary.AdsSound = false
SWEP.Primary.TrailingSound = false
--fork: the Classic CoD guns come with 3 spare magazines: each sets Primary.DefaultClip to 4 magazines, and
--SWEP:Equip hands out everything past the first on a gun's first pickup (not on a Give without ammo, as the
--Pack-a-Punch does). The Classic CoD loadout gives a gun with this flag that reserve alone, without topping its
--ammo type up to the loadout's flat amount.
SWEP.LoadoutOwnReserve = true

SWEP.Secondary.ClipSize = 0
SWEP.Secondary.DefaultClip = 0
SWEP.Secondary.Ammo = -1
SWEP.CrouchVector = Vector(-1, -1, -1)

--fork: the movement speed stat (mwc_weapon_movespeed). It has to exist here: BuildCustomizedGun's reset only restores
--keys the stored table has, so a runtime-only field would compound with every attachment rebuild.
SWEP.MoveSpeedMultiplier = 1
--fork: the nation of a WaW scope's fullscreen overlay (mwc_scopes, HasOwnOverlay), or false without one
SWEP.T4ScopeOverlay = false
SWEP.FlinchMultiplier = 1
SWEP.MeleeSpeedMultiplier = 1

--modules: 
-- shared, dt and tasks should be first
-- load order is important
include("modules/shared/sh_datatables.lua")
include("modules/shared/sh_tasks.lua")

include("modules/shared/tasks/task_aimmode.lua")
include("modules/shared/tasks/task_customize.lua")
include("modules/shared/tasks/task_deploy.lua")
include("modules/shared/tasks/task_firemode.lua")
include("modules/shared/tasks/task_holster.lua")
include("modules/shared/tasks/task_inspect.lua")
include("modules/shared/tasks/task_lower.lua")
include("modules/shared/tasks/task_melee.lua")
include("modules/shared/tasks/task_quickknife.lua")
--fork: Infinite Warfare's melee weapons (mwc_iw7_melee)
include("modules/shared/tasks/task_iw7melee.lua")
--fork: MW2's offhand: lethal / tactical without leaving the gun (mwc_offhand)
include("modules/shared/tasks/task_offhand.lua")
include("modules/shared/tasks/task_primaryfire.lua")
include("modules/shared/tasks/task_raise.lua")
include("modules/shared/tasks/task_rechamber.lua")
include("modules/shared/tasks/task_reload_end.lua")
include("modules/shared/tasks/task_reload.lua")
include("modules/shared/tasks/task_sprint_in.lua")
include("modules/shared/tasks/task_sprint_out.lua")
include("modules/shared/tasks/task_underbarrel_in.lua")
include("modules/shared/tasks/task_underbarrel_out.lua")

include("modules/shared/sh_think.lua")
include("modules/shared/sh_button_dispatcher.lua")
include("modules/shared/sh_sprint_behaviour.lua")
include("modules/shared/sh_safety_behavior.lua")
include("modules/shared/sh_bipod_behavior.lua")
include("modules/shared/sh_inspect_behavior.lua")
include("modules/shared/sh_aim_behaviour.lua")
include("modules/shared/sh_aim_mode_behavior.lua")
include("modules/shared/sh_reload_behaviour.lua")
include("modules/shared/sh_trigger_behavior.lua")
include("modules/shared/sh_melee_behaviour.lua")
include("modules/shared/sh_firemode_behaviour.lua")
include("modules/shared/sh_primaryattack_behaviour.lua")
include("modules/shared/sh_holdtypes.lua")
include("modules/shared/sh_npc.lua")
include("modules/shared/sh_customization.lua")
include("modules/shared/sh_stats.lua")

-- client
include("modules/client/cl_calcview.lua") 
include("modules/client/cl_worldmodel_render.lua")  
include("modules/client/cl_hud.lua") 
include("modules/client/cl_spawnmenu.lua") 
include("modules/client/cl_new_customizemenu.lua")

--particles: the laser unit's lamp glow (flashlight_mw19). MW Base's other particle sets are gone (fork): the
--weapons play their own game's muzzle, shell, impact and tracer effects
game.AddParticles("particles/mw19_attachments.pcf")
PrecacheParticleSystem("flashlight_mw19")

CreateConVar("mwc_sv_pvpdamage", "1", {FCVAR_ARCHIVE, FCVAR_REPLICATED}, "PvP damage multiplier", 0, 10)
CreateConVar("mwc_sv_pvedamage", "1", {FCVAR_ARCHIVE, FCVAR_REPLICATED}, "PvE damage multiplier", 0, 10)
CreateConVar("mwc_sv_recoil", "1", {FCVAR_ARCHIVE, FCVAR_REPLICATED}, "Recoil multiplier", 0, 10)
CreateConVar("mwc_sv_range", "1", {FCVAR_ARCHIVE, FCVAR_REPLICATED}, "Range multiplier", 0, 10)
CreateConVar("mwc_sv_accuracy", "1", {FCVAR_ARCHIVE, FCVAR_REPLICATED}, "Accuracy multiplier", 0.01, 10)
CreateConVar("mwc_sv_customization", "1", {FCVAR_ARCHIVE, FCVAR_NOTIFY, FCVAR_REPLICATED}, "Allow gun customization.", 0, 1)
CreateConVar("mwc_sv_save_attachments", "0", {FCVAR_ARCHIVE, FCVAR_NOTIFY, FCVAR_REPLICATED}, "Save weapon attachments across spawns.", 0, 1)
CreateConVar("mwc_sv_customization_limit", "0", {FCVAR_ARCHIVE, FCVAR_NOTIFY, FCVAR_REPLICATED}, "Attachments limit.", 0)
CreateConVar("mwc_sv_aimassist", "1", {FCVAR_ARCHIVE, FCVAR_REPLICATED}, "Aim assist.", 0, 1)
CreateConVar("mwc_sv_projectile_nearmiss", "6", {FCVAR_ARCHIVE, FCVAR_REPLICATED}, "Modern CoD projectile near-miss hull half-size in Source units (0 disables).", 0, 6)
CreateConVar("mwc_sv_breathing", "1", {FCVAR_ARCHIVE, FCVAR_REPLICATED}, "Scope breathing.", 0, 1)
CreateConVar("mwc_sv_firstdraws", "1", {FCVAR_ARCHIVE, FCVAR_REPLICATED}, "Enables first draws.", 0, 1)
CreateConVar("mwc_sv_sprintreloads", "0", {FCVAR_ARCHIVE, FCVAR_REPLICATED}, "Enables sprint reloads.", 0, 1)
CreateConVar("mwc_sv_sprintgcal", "1", {FCVAR_ARCHIVE, FCVAR_REPLICATED}, "Enables GCAL actions while sprinting.", 0, 1)
CreateConVar("mwc_debug_range", "0", FCVAR_REPLICATED, "Show range at hit location.", 0, 1)
CreateConVar("mwc_debug_projectiles", "0", FCVAR_REPLICATED, "Show projectiles info.", 0, 1)
CreateConVar("mwc_debug_mag", "0", FCVAR_REPLICATED, "Override magazine size on reload (0 = disabled, 1..2147483647).")

local cvDebugMag
function SWEP:GetDebugMagSize()
    cvDebugMag = cvDebugMag or GetConVar("mwc_debug_mag")
    if cvDebugMag ~= nil then
        local v = tonumber(cvDebugMag:GetString())
        if v ~= nil and v >= 1 then
            return math.min(math.floor(v), 2147483647)
        end
    end
    return 0
end

function SWEP:CanAttackInterruptReload()
    return false
end

function SWEP:MakeEnvironmentDust(radius)
    --simple func for snipers
    radius = radius || 150
    
    if (!IsValid(self:GetOwner()) || !self:GetOwner():IsOnGround()) then
        return
    end
    
    local bInWater = self:GetOwner():WaterLevel() > 0
    
    if (IsFirstTimePredicted()) then
        local data = EffectData() 
        data:SetEntity(self:GetOwner())
        data:SetScale(bInWater && radius * 0.15 || radius)
        data:SetOrigin(bInWater && self:GetOwner():EyePos() || self:GetOwner():GetPos())
         
        util.Effect(bInWater && "waterripple" || "ThumperDust", data)
    end
end 

function SWEP:PostAttachment(attachment)
    --do stuff on the gun
end

--fork: helpers for the weapons' animation Events (dispatched by mg_viewmodel:DispatchAnimationEvents)

--fork: whether this runs on a server inside the owner's predicted command, which their own client runs as well
function SWEP:IsOwnerPredicted()
    if CLIENT or game.SinglePlayer() then return false end
    local owner = self:GetOwner()
    return IsValid(owner) and owner:IsPlayer() and GetPredictionPlayer() == owner
end

--predicted: the owner's client plays this sound itself (default: the event running now is of an animation it
--predicted), so the server's copy skips them. GMod only does that inside the predicted command, and the Foley runs on
--timers after it: on a server the owner heard every reload sound twice, louder (USER 2026-10-20)
function SWEP:DoSound(snd, predicted)
    if not IsValid(self) then return end
    if predicted == nil then predicted = self.m_bPredictedEvent end
    if SERVER and predicted then
        local filter = RecipientFilter()
        filter:AddPAS(self:GetPos())
        local owner = self:GetOwner()
        if IsValid(owner) and owner:IsPlayer() then
            filter:RemovePlayer(owner)
        end
        --EmitSound's own defaults, up to the filter
        self:EmitSound(snd, 75, 100, 1, CHAN_AUTO, 0, 0, filter)
        return
    end
    self:EmitSound(snd)
end

function SWEP:BeginMPShotBatch()
    if CLIENT or game.SinglePlayer() then return end
    self.m_MPShotBatch = {
        animSlot = nil,
        anim = nil,
        flashKind = nil,
        flashLeft = false,
        eject = false,
        ejectLeft = false,
        tracers = nil,
        tracerLeft = false,
    }
end

function SWEP:FlushMPShotBatch()
    if CLIENT or game.SinglePlayer() then return end
    local b = self.m_MPShotBatch
    self.m_MPShotBatch = nil
    if not b then return end

    local baseFlags = 0
    if b.animSlot ~= nil then baseFlags = bit.bor(baseFlags, 1) end
    if b.flashKind ~= nil then baseFlags = bit.bor(baseFlags, 2) end
    if b.eject then baseFlags = bit.bor(baseFlags, 4) end
    local hasTracers = b.tracers ~= nil and #b.tracers > 0
    if baseFlags == 0 and not hasTracers then return end

    local owner = self:GetOwner()
    local ownerIsPly = IsValid(owner) and owner:IsPlayer()

    if _G.InfMap then
        for _, ply in player.Iterator() do
            if not ply:IsBot() and (not ownerIsPly or ply ~= owner) then
                local pts
                if hasTracers then
                    pts = {}
                    for i = 1, #b.tracers do
                        local cp = mwc_infmap.ClientPosition(b.tracers[i], ply)
                        if cp then pts[#pts + 1] = cp end
                    end
                end
                local flags = baseFlags
                if pts and #pts > 0 then flags = bit.bor(flags, 8) end
                if flags ~= 0 then
                    net.Start("mwc_shot", true)
                        net.WriteEntity(self)
                        net.WriteUInt(flags, 4)
                        if bit.band(flags, 1) ~= 0 then
                            net.WriteUInt(b.animSlot, 2)
                            net.WriteInt(b.anim, 12)
                        end
                        if bit.band(flags, 2) ~= 0 then
                            net.WriteUInt(b.flashKind, 2)
                            net.WriteBool(b.flashLeft)
                        end
                        if bit.band(flags, 4) ~= 0 then
                            net.WriteBool(b.ejectLeft)
                        end
                        if bit.band(flags, 8) ~= 0 then
                            net.WriteBool(b.tracerLeft)
                            net.WriteUInt(#pts, 6)
                            for i = 1, #pts do
                                net.WriteVector(pts[i])
                            end
                        end
                    net.Send(ply)
                end
            end
        end
        return
    end

    local filter = RecipientFilter()
    local pos = self:GetPos()
    filter:AddPVS(pos)
    if hasTracers and b.tracers[1] and b.tracers[1]:DistToSqr(pos) > 65536 then
        filter:AddPVS(b.tracers[1])
    end
    if ownerIsPly then
        filter:RemovePlayer(owner)
    end
    local targets = filter:GetPlayers()
    local humans = 0
    for i = 1, #targets do
        local ply = targets[i]
        if IsValid(ply) and ply:IsBot() then
            filter:RemovePlayer(ply)
        elseif IsValid(ply) then
            humans = humans + 1
        end
    end
    if humans <= 0 then return end

    local flags = hasTracers and bit.bor(baseFlags, 8) or baseFlags
    net.Start("mwc_shot", true)
        net.WriteEntity(self)
        net.WriteUInt(flags, 4)
        if bit.band(flags, 1) ~= 0 then
            net.WriteUInt(b.animSlot, 2)
            net.WriteInt(b.anim, 12)
        end
        if bit.band(flags, 2) ~= 0 then
            net.WriteUInt(b.flashKind, 2)
            net.WriteBool(b.flashLeft)
        end
        if bit.band(flags, 4) ~= 0 then
            net.WriteBool(b.ejectLeft)
        end
        if bit.band(flags, 8) ~= 0 then
            net.WriteBool(b.tracerLeft)
            net.WriteUInt(#b.tracers, 6)
            for i = 1, #b.tracers do
                net.WriteVector(b.tracers[i])
            end
        end
    net.Send(filter)
end

--ejects a shell from a viewmodel attachment, named as in the model's QC
function SWEP:DoEjection(attName)
    attName = tostring(attName)

    if (SERVER) then
        local owner = self:GetOwner()
        local predicted = self.m_bPredictedEvent or self:IsOwnerPredicted()

        if IsValid(owner) and owner:IsPlayer() and not owner:IsBot() and (game.SinglePlayer() or not predicted) then
            net.Start("mwc_doejection", true)
                net.WriteEntity(self)
                if attName == "eject" then
                    net.WriteUInt(0, 2)
                elseif attName == "eject_le" then
                    net.WriteUInt(1, 2)
                else
                    net.WriteUInt(2, 2)
                    net.WriteString(attName)
                end
            net.Send(owner)
        end

        --fork: everyone else sees the game's world shell from the world model (the owner plays its own, first person or
        --third)
        if self.ShellEject ~= nil and self.ShellEject.World ~= nil and not game.SinglePlayer() then
            if self.m_MPShotBatch ~= nil then
                self.m_MPShotBatch.eject = true
                self.m_MPShotBatch.ejectLeft = (attName == "eject_le")
                return
            end

            local filter = RecipientFilter()
            filter:AddPVS(self:GetPos())

            if IsValid(owner) and owner:IsPlayer() then
                filter:RemovePlayer(owner)
            end

            if filter:GetCount() > 0 then
                net.Start("mwc_worldejection", true)
                    net.WriteEntity(self)
                    net.WriteBool(attName == "eject_le")
                net.Send(filter)
            end
        end

        --shells need the owning client's viewmodel transform
        return
    end

    if (!self.m_bNetworkedEjection) then
        local owner = self:GetOwner()
        if game.SinglePlayer() or not IsValid(owner) or owner ~= LocalPlayer()
            or not (self.m_bClientEvent or IsFirstTimePredicted()) then
            return
        end
    end

    local vm = self:GetViewModel()

    if (!IsValid(vm)) then
        return
    end

    local id = vm:LookupAttachment(attName)

    if (id == nil || id <= 0) then
        return
    end

    local att = vm:GetAttachment(id)

    if (att == nil) then
        return
    end

    --fork: SWEP.EjectPoints[attName], a point in j_gun's frame, starts the shell at the gun's own ejection port where the
    --game's tag sits elsewhere in the receiver (the ACR's tag_brass is under its rear sight, the Ripper's ahead of its
    --grip; USER 2026-10-12). The attachment still aims it.
    local origin, angles = att.Pos, att.Ang
    --fork: an attachment on a bone a BuildBonePositions callback moves (the akimbo M9's left gun: eject_le) is read
    --from the bone (mwc_utils.MovedAttachmentBone)
    local movedBone, movedOffset = mwc_utils.MovedAttachmentBone(vm, attName)
    if (movedBone) then
        local movedPos, movedAng = mwc_utils.MovedAttachmentPoint(vm, movedBone, movedOffset)
        if (movedPos) then
            origin, angles = movedPos, movedAng
        end
    end
    --fork: SWEP.EjectPoints[attName] and SWEP.EjectAngles[attName], in j_gun's frame (lgun_j_gun for akimbo
    --eject_le), override the shell's spawn port and ejection direction where a model's tag_brass sits elsewhere or
    --aims wrong.
    local point = self.EjectPoints and (self.EjectPoints[attName] or (attName == "eject_le" and self.EjectPoints.eject))
    local ejectAng = self.EjectAngles and (self.EjectAngles[attName] or (attName == "eject_le" and self.EjectAngles.eject))
    if point or ejectAng then
        local boneName = attName == "eject_le" and "lgun_j_gun" or "j_gun"
        local gunBone = vm:LookupBone(boneName)
        local gun = gunBone and gunBone >= 0 and vm:GetBoneMatrix(gunBone)

        if gun then
            if point then
                origin = gun * point
            end
            if ejectAng then
                _, angles = LocalToWorld(vector_origin, ejectAng, vector_origin, gun:GetAngles())
            end
        end
    end

    --fork (USER 2026-10-19): the game's own shell eject effects, SWEP.ShellEject = {View = ..., World = ...}
    --(mwc_ghostsfx; the owner in third person sees the world one). A gun without them ejects none
    local owner = self:GetOwner()

    if IsValid(owner) and owner:ShouldDrawLocalPlayer() then
        self:PlayWorldShell(attName == "eject_le")
        return
    end

    --fork (USER 2026-10-20): an MW Base gun (mwc_mwbase_compat) ejects its own MW2019 casing, SWEP.Shell's effect; MW2's
    --(its converted ShellEject) stands in where that effect isn't there
    if (self.MWCConverted ~= nil and self:PlayMWBaseShell(vm, origin, angles, true)) then
        return
    end

    local eject = self.ShellEject

    if eject == nil or eject.View == nil or mwc_ghostsfx == nil or mwc_ghostsfx.PlayShell == nil then
        return
    end

    mwc_ghostsfx.PlayShell(eject.View, origin, angles, true, self)
end

--fork (USER 2026-10-20): MW Base's shell effects (the mwc_shelleject ones, back for the Workshop MW Base guns, or a
--Workshop add-on's own), by name; MW Base's generic ones are only bases
local mwBaseShellEffects = {}

local function isMWBaseShellEffect(name)
    if (mwBaseShellEffects[name] == nil) then
        mwBaseShellEffects[name] = isstring(name) and name ~= "mwc_shelleject" and name ~= "mwc_shelleject_comp"
            and effects ~= nil and effects.Create ~= nil and effects.Create(name) ~= nil
    end

    return mwBaseShellEffects[name]
end

--fork (USER 2026-10-20): an MW Base gun's own casing as MW Base ejected it: SWEP.Shell, an effect's name or a list of
--them, from ent (the viewmodel in first person, drawn in its pass, or the world model); false when it names none there is
function SWEP:PlayMWBaseShell(ent, origin, angles, firstPerson)
    local shell = self.Shell
    local data = nil

    for _, name in pairs(istable(shell) and shell or {shell}) do
        if (isMWBaseShellEffect(name)) then
            if (data == nil) then
                data = EffectData()
                data:SetEntity(ent)
                data:SetOrigin(origin)
                data:SetAngles(angles)
                data:SetFlags(firstPerson and 1 or 0)

                local owner = self:GetOwner()

                if (IsValid(owner)) then
                    data:SetNormal(owner:GetVelocity():GetNormalized())
                    data:SetMagnitude(owner:GetVelocity():Length())
                end
            end

            util.Effect(name, data)
        end
    end

    return data ~= nil
end

--fork (USER 2026-10-19): the game's world shell (SWEP.ShellEject.World) from the world model's ejection port (its "eject"
--attachment, tag_brass); left: an akimbo weapon's left world gun. An MW Base gun's own casing first (USER 2026-10-20)
function SWEP:PlayWorldShell(left)
    local eject = self.ShellEject

    if (eject == nil or eject.World == nil or mwc_ghostsfx == nil or mwc_ghostsfx.PlayShell == nil)
        and self.MWCConverted == nil then
        return
    end

    local ent = self

    if left then
        ent = self.GetLeftWorldModel and self:GetLeftWorldModel()
    end

    if not IsValid(ent) then
        return
    end

    local id = ent:LookupAttachment("eject")
    local att = id ~= nil and id > 0 and ent:GetAttachment(id)

    if not att then
        return
    end

    local worldAng = att.Ang
    local ejectAng = self.EjectAngles and ((left and self.EjectAngles.eject_le) or self.EjectAngles.eject)
    if ejectAng then
        local gunBone = ent:LookupBone("j_gun")
        local gun = gunBone and gunBone >= 0 and ent:GetBoneMatrix(gunBone)
        local refAng = gun and gun:GetAngles() or ent:GetAngles()
        _, worldAng = LocalToWorld(vector_origin, ejectAng, vector_origin, refAng)
    end

    if (self.MWCConverted ~= nil and self:PlayMWBaseShell(ent, att.Pos, worldAng, false)) then
        return
    end

    if eject == nil or eject.World == nil or mwc_ghostsfx == nil or mwc_ghostsfx.PlayShell == nil then
        return
    end

    mwc_ghostsfx.PlayShell(eject.World, att.Pos, worldAng, false, self)
end

--muzzle flashes play the weapon's Ghosts muzzle effects (SWEP.GhostsMuzzleFX, see mwc_ghostsfx), its Infinite
--Warfare ones (SWEP.IW7MuzzleFX, see mwc_iw7vfx) or its MW2 flash (SWEP.IW4FlashEffect, see mwc_iw4_flash); other
--particle events are ignored
function SWEP:DoParticle(name, att)
    if (self.IW7MuzzleFX) then
        mwc_iw7vfx.WeaponParticle(self, name)
        return
    end
    if (self.IW4FlashEffect) then
        mwc_iw4_flash.WeaponParticle(self, name)
        return
    end
    mwc_ghostsfx.WeaponParticle(self, name, att)
end

function SWEP:CreateAttachmentEntity(attachmentClass)
    if (CLIENT) then
        return
    end
    
    local att = ents.Create("mwc_attachment")
    att:SetOwner(self)
    att:SetIndex(1)
    for slot, atts in pairs(self.Customization) do
        for ind, attachmentCls in pairs(atts) do
            if (attachmentClass == attachmentCls) then
                att:SetSlot(slot)
                att:SetIndex(ind)
                break
            end
        end
    end
    
    att:Spawn()
    att:SetPos(self:GetPos())
    att:SetParent(self)
    
    self:DeleteOnRemove(att)
end

function SWEP:RemoveAttachment(att)
    if (att != nil) then --it could be nil if we are customizing for the first time (just spawned)
        att:OnRemove(self)
        att = nil
    end
end

function SWEP:CreateAttachmentForUse(attachmentClass, custTable)
    custTable = custTable || self.Customization 
    
    if (MWC_ATTS[attachmentClass] == nil) then
        return
    end
    
    local slot = nil
    
    for s, atts in pairs(custTable) do
        if (table.HasValue(atts, attachmentClass)) then --kinda slow whatever
            slot = s
            break
        end
    end
    
    if (slot == nil) then 
        return
    end
    
    local oldAtt = self:GetAttachmentInUseForSlot(slot)
    
    if (oldAtt != nil && oldAtt.ClassName == attachmentClass) then
        return
    end 
    
    self:RemoveAttachment(oldAtt)
    
    --reload the attachment for developer
    mwc_utils.ReloadAttachment(attachmentClass)
    
    local att = self:CopyAttachment(attachmentClass)
    att.Slot = slot
    att.Index = 1
    
    for ind, attClass in pairs(custTable[slot]) do
        if (attClass == att.ClassName) then
            att.Index = ind
        end
    end
    
    self.m_CustomizationInUse[slot] = att
    --fork: the gun's mount goes first: an attachment's Init can build on what it set
    mwc_sight_mounts.ApplyGunMount(att, self)
    att:Init(self)
    return att
end

--this is for bullets in mag
function SWEP:AttachmentFunction(funcname)
    for slot, attachment in pairs(self:GetAllAttachmentsInUse()) do
        if (attachment[funcname] && isfunction(attachment[funcname])) then
            attachment[funcname](attachment, self)
        end
    end 
end

function SWEP:Initialize() 
    if (SERVER && !IsValid(self:GetViewModel())) then
        local vm = ents.Create("mwc_viewmodel") 
        vm:SetParent(self)
        vm:SetOwner(self) 
        vm:Spawn() 
        vm:SetPos(self:GetPos())
        vm:SetModel(self.VModel)
        self:DeleteOnRemove(vm)
        self:SetViewModel(vm)
    end
    
    self:SetModel(self.WorldModel)
    self.m_bInitialized = true
    self.m_hybridSwitchThreshold = 0.4
    self.m_swayLerp = 0

    --an Infinite Warfare weapon loads its effects now, not on its first shot
    if (CLIENT && (self.IW7MuzzleFX || self.EnergyBullet) && mwc_iw7vfx.Preload) then
        mwc_iw7vfx.Preload()
    end

    -- not gonna force every creator to update
    local originalweapon = weapons.GetStored(self:GetClass())
    originalweapon.Zoom.IdleSway = originalweapon.Zoom.IdleSway or 0.1
    
    if CLIENT then
        self.Camera = {
            Shake = 0,
            Fov = 0,
            AimDelta = 0,
            AimModeDelta = 0,
            FovAdditive = 0,
            LerpReloadBlur = 0,
            LerpCustomization = 0,
            LerpBreathing = Angle(0, 0, 0),
            SprayEffect = 0,
        }
        
        self.CantedReloadDisableDelta = 1
        self.m_AimModeDeltaLerp = Vector(0, 0, 0)
        self.m_AimModeDeltaVelocity = Vector(0, 0, 0)
        self.MouseX = ScrW() * 0.5
        self.MouseY = ScrH() * 0.5
        
        self.ViewModelMouseX = ScrW() * 0.5
        self.ViewModelMouseY = ScrH() * 0.5
    end
    
    self.ValuesToRemove = {} 
    self.StatBreadcrumbs = {}
     
    self:SetFiremode(1)
    
    if (self.Customization != nil) then
        self.m_CustomizationInUse = {}
        
        --create objects
        for slot, atts in pairs(self.Customization) do
            self:CreateAttachmentForUse(atts[1])
        end

        self:BuildCustomizedGun()
    end

    self:SetClip1(self.Primary.ClipSize)
    self:SetClip2(self.Secondary.ClipSize)

    --let tasks initialize
    for _, task in pairs(self.Tasks) do
        if (task.Initialize != nil) then
            task:Initialize(self)
        end
    end
end 

local function unloadPresetFunction(weapon)
    weapon.LoadSpawnPreset = function() end
end

function SWEP:LoadSpawnPreset()
    if (!CLIENT) then
        unloadPresetFunction(self)
        return
    end
    
    --creation time check is for when we transition levels 
    if (self:GetCreationTime() < 2) then
        unloadPresetFunction(self)
        return 
    end  

    local saveAtts = GetConVar("mwc_sv_save_attachments")
    if saveAtts and saveAtts:GetBool() and mwc_utils.LoadSavedWeaponAttachments(self) then
        unloadPresetFunction(self)
        return
    end

    local method = math.Clamp(GetConVar("mwc_presetspawnmethod"):GetInt(), 0, 4)
    
    if method > 0 then
        local presets = mwc_utils.GetPresetsForSWEP(self:GetClass())
        
        if #presets > 0 then
            if method == 1 then --selected
                local selected = mwc_utils.GetSelectedPreset(self:GetClass())
                if selected ~= nil then
                    for _, preset in pairs(presets) do
                        if preset.ClassName == selected then
                            mwc_utils.LoadPreset(self, preset, true)
                            break
                        end
                    end
                end
            elseif (method == 2) then --random
                mwc_utils.LoadPreset(self, presets[math.random(1, #presets)], true)
            elseif (method == 3) then --random curated
                local toRemove = {}
                
                for i, preset in pairs(presets) do
                    if (preset._bUserGenerated) then
                        table.insert(toRemove, preset)
                    end
                end
                
                for _, preset in pairs(toRemove) do
                    table.RemoveByValue(presets, preset)  
                end 
                  
                if (#presets > 0) then
                    mwc_utils.LoadPreset(self, presets[math.random(1, #presets)], true)
                end
            elseif (method == 4) then --random fav
                local toRemove = {}
                
                for i, preset in pairs(presets) do
                    if (!mwc_utils.IsAssetFavorite(self:GetClass(), preset.ClassName)) then
                        table.insert(toRemove, preset)
                    end
                end
                
                for _, preset in pairs(toRemove) do
                    table.RemoveByValue(presets, preset) 
                end
                
                if (#presets > 0) then
                    mwc_utils.LoadPreset(self, presets[math.random(1, #presets)], true)
                end
            end
        end
    end
    
    unloadPresetFunction(self)
end

function SWEP:PrimaryAttack()
end

function SWEP:SecondaryAttack()
end

function SWEP:OnDrop()
    self:AddFlag("PlayFirstDraw")
    local maxClip = self.Primary and self.Primary.ClipSize or self:GetMaxClip1()
    if maxClip and maxClip > 0 and self:Clip1() > maxClip then
        self:SetClip1(maxClip)
    end
end

--fork: GMod's own DefaultClip grant never runs for these guns (checked live 2026-10-02: the reserve stays untouched on
--a Give, even with the spawn clip kept), so the spare magazines (Primary.DefaultClip - ClipSize, from the class
--defaults) are given here, once per gun. A tick later: a Give without ammo empties the clip only after Equip. Code
--that refills a clip in that same tick (the Pack-a-Punch) sets m_bDefaultReserveGiven itself.
function SWEP:Equip(owner)
    if IsValid(owner) and owner:IsNPC() then
        if self.SetupNPCWeapon then
            self:SetupNPCWeapon()
        end
        return
    end
    self:AttachmentFunction("Equip")
    if (self.m_bDefaultReserveGiven) then return end

    timer.Simple(0, function()
        if (!IsValid(self) || self.m_bDefaultReserveGiven || self:GetOwner() != owner) then return end
        self.m_bDefaultReserveGiven = true

        if SERVER and IsValid(owner) and owner:IsPlayer() then
            local savedMap = owner.MWC_SavedFiremodes
            local saved = savedMap and savedMap[self:GetClass()] or nil
            if owner:GetInfoNum("mwc_save_firemode", 0) >= 1 and saved ~= nil and saved ~= self:GetFiremode()
                and self.Firemodes ~= nil and self.Firemodes[saved] ~= nil then
                self:ApplyFiremode(saved)
                if not game.SinglePlayer() then
                    self:CallOnClient("ApplyFiremode", tostring(saved))
                end
            end
        end

        if (!IsValid(owner) || !owner:IsPlayer() || self:Clip1() <= 0) then return end

        local defaults = weapons.Get(self:GetClass())
        local primary = defaults && defaults.Primary || self.Primary
        local spare = (primary.DefaultClip || 0) - (primary.ClipSize || 0)
        --fork: Scavenger Pro (specialty_extraammo): _class.gsc's giveMaxAmmo, the gun's own game's maxAmmo in
        --place of the spare magazines (Primary.MaxAmmo; a gun without one keeps its spares)
        if (primary.MaxAmmo ~= nil and mwc_perks.Has(owner, "specialty_extraammo")) then
            spare = primary.MaxAmmo
        end
        if (spare > 0) then
            owner:GiveAmmo(spare, self:GetPrimaryAmmoType(), true)
        end
    end)
end

function SWEP:GetCurrentHoldType()
    if (self:HasFlag("BipodDeployed")) then
        return "Bipod"
    end  

    return self.HoldType 
end 

function SWEP:Deploy()
    local owner = self:GetOwner()
    if IsValid(owner) and owner:IsNPC() then
        if self.GetNPCHoldType then
            self:SetHoldType(self:GetNPCHoldType())
        end
        return true
    end
    owner:SetSaveValue("m_flNextAttack", 0) --makes think tick instantly thanks chen
    self:SetMWCButtons(0)
    self:SetMWCButtonPressTime(0)

    --deploy resets task state, this shouldnt be done normally
    local currentTask = self.Tasks[self:GetCurrentTask()]

    --fork: a gun put away and taken out again with no switch (an IW4 Player Mechanics mantle) keeps its light and laser
    --as they were; task_deploy hands the player's own flashlight over only on a switch
    self.m_bDeployInPlace = currentTask ~= nil and currentTask.IsInPlace ~= nil and currentTask:IsInPlace(self)

    if (currentTask != nil && currentTask.Flag != nil) then  
        self:RemoveFlag(currentTask.Flag)
    end

    self:SetCurrentTask(0) 
    self:TrySetTask("Deploy")
    self:RemoveFlag("OnLadder")

    return true
end 

function SWEP:Reload()
    if (self:HasFlag("UsingUnderbarrel")) then
        self:TrySetTask("UnderbarrelReload")
    else
        self:TrySetTask("Reload")
    end
end

function SWEP:UnderbarrelAttack()
    self:TrySetTask("UnderbarrelPrimaryFire")
end

function SWEP:Holster(weapon)
    if (IsValid(weapon) && weapon != self && weapon != self:GetOwner()) then
        if (self:HasFlag("Drawing")) then
            return true
        end

        self:SetNextWeapon(weapon)
    else
        self:SetNextWeapon(NULL)
    end

    self:TrySetTask("Holster")
    
    return self:HasFlag("CanSwitch") || !IsValid(weapon) || weapon == self
end

function SWEP:PreAttachments()
    --do stuff
end

local function removeChildren(ent)
    for _, c in pairs(ent:GetChildren()) do
        removeChildren(c)
    end
    
    ent:Remove()
end

function SWEP:OnRemove()
    if (CLIENT) then
        for _, att in pairs(self:GetAllAttachmentsInUse()) do
            if (att.OnRemove) then
                att:OnRemove(self)
            end
        end
    end
    
    for _, c in pairs(self:GetChildren()) do
        removeChildren(c)
    end
end

function SWEP:GetPrimaryDelay()
    return 60 / self.Primary.RPM * mwc_perks.FireScale(self:GetOwner())
end

function SWEP:GetTranslatedAnimIndex(seqIndex)
    if (self:HasFlag("UsingUnderbarrel") && self.Secondary != nil && self.Secondary.TranslateAnimations != nil) then
        return self.Secondary.TranslateAnimations[seqIndex] || seqIndex
    end

    return seqIndex
end

--fork: startTime, seconds into the clip to start at (mg_viewmodel PlayAnimation)
function SWEP:PlayViewModelAnimation(seqIndex, startTime, bSilent)
    if (self:GetTranslatedAnimIndex(seqIndex) == seqIndex) then
        self:RemoveFlag("UsingUnderbarrel")
    end

    if (!IsFirstTimePredicted() && !game.SinglePlayer()) then
        return 
    end
	
    self:GetViewModel():PlayAnimation(self:GetTranslatedAnimIndex(seqIndex), nil, startTime, bSilent)
end
 
function SWEP:PlayUnderbarrelAnimation(seqIndex, bSilent)
    self:PlayViewModelAnimation(seqIndex, nil, bSilent)
    self:AddFlag("UsingUnderbarrel")
end

function SWEP:GetAnimLength(seqIndex, length)
    seqIndex = self:GetTranslatedAnimIndex(seqIndex)
    local seq = self:GetAnimation(seqIndex)
    if !seq then
        error(seqIndex.." does not exist on the weapon's animation list!")
        return
    end
    
    length = length || seq.Length
    
    --fork: the owner's perks speed up the reloads, the bolt and the sprint drop (mwc_perks)
    local pb = seq.Fps / 30 * mwc_perks.AnimRate(self, seqIndex)
    return length / pb
end

function SWEP:GetAnimation(seqIndex)
    seqIndex = self:GetTranslatedAnimIndex(seqIndex)

    local foundSequence = self.Animations[seqIndex]
    if (!foundSequence && isstring(seqIndex)) then
        local lowerTarget = string.lower(seqIndex)
        for index, seq in pairs(self.Animations) do
            if (string.lower(index) == lowerTarget) then
                foundSequence = seq
                break
            end
        end
    end

    -- Merge base animation
    if foundSequence && foundSequence.Base then
        local baseAnim = self.Animations[foundSequence.Base]
        local newAnim = table.Copy(baseAnim)
        for _index, _value in pairs(foundSequence) do
            newAnim[_index] = _value
        end

        return newAnim
    end

    return foundSequence
end

function SWEP:PlayerGesture(slot, anim)
    local owner = self:GetOwner()
    if (!IsValid(owner)) then
        return
    end

    if (CLIENT && IsFirstTimePredicted()) then 
        owner:AnimRestartGesture(slot, anim, true)
    end
    
    if SERVER then
        if (game.SinglePlayer()) then
            net.Start("mwc_tpanim", true)
            net.WriteUInt(slot, 2)
            net.WriteInt(anim, 12)
            net.WriteEntity(owner)
            net.Send(owner)
        elseif self.m_MPShotBatch ~= nil then
            self.m_MPShotBatch.animSlot = slot
            self.m_MPShotBatch.anim = anim
        else
            local filter = RecipientFilter()
            filter:AddPVS(owner:GetPos())
            if (owner:IsPlayer()) then
                filter:RemovePlayer(owner)
            end
            if filter:GetCount() > 0 then
                net.Start("mwc_tpanim", true)
                net.WriteUInt(slot, 2)
                net.WriteInt(anim, 12)
                net.WriteEntity(owner)
                net.Send(filter)
            end
        end
    end
end

function SWEP:OnReloaded()
    if MWC_ClearWeaponTemplateCache then
        MWC_ClearWeaponTemplateCache(self:GetClass())
    end
    if (self.Customization != nil) then
        self:BuildCustomizedGun()
    else
        if (self.Firemodes != nil) then
            self:ApplyFiremode(self:GetFiremode())
        end
    end
    
    --self:SetAimMode(1)
end

function SWEP:OnRestore()
    self:Deploy()
end

function SWEP:DeepObjectCopy(original, holder)
    for index, value in pairs(original) do
        if istable(value) then
            if !holder[index] then
                holder[index] = {}
            end
            
            self:DeepObjectCopy(value, holder[index])
        elseif isvector(value) then
            holder[index] = Vector(0, 0, 0)
            holder[index]:Set(value)
        elseif (isangle(value)) then
            holder[index] = Angle(0, 0, 0)
            holder[index].p = value.p
            holder[index].y = value.y
            holder[index].r = value.r
        else
            if index == "LoadSpawnPreset" then
                continue
            end

            holder[index] = value
        end
    end
end 

function SWEP:GetIdleAnimation()
    if (self:HasFlag("UsingUnderbarrel")) then
        return "Underbarrel_Idle"
    end

    return "Idle"
end

--meme marine
function SWEP:SetShouldHoldType(force)
    if (!IsValid(self:GetOwner())) then
        return
    end
    
    local ht = "Idle"
    if (self:GetAimDelta() > 0) then
        ht = "Aim"
    elseif (self:HasFlag("Sprinting") || self:HasFlag("Holstering") || self:HasFlag("Lowered")) then
        ht = "Down"
    end
    
    local fullht = "fist"
    
    local crouching = self:GetOwner():IsFlagSet(4)
    -- self:SetHoldType(crouching && self.HoldTypes[self:GetCurrentHoldType()][ht].Crouching || self.HoldTypes[self:GetCurrentHoldType()][ht].Standing)
    
    if crouching then
        fullht = self.HoldTypes[self:GetCurrentHoldType()][ht].Crouching
    else
        fullht = self.HoldTypes[self:GetCurrentHoldType()][ht].Standing
    end
    
    if self.m_LastHoldType ~= fullht or force then
        self:SetHoldType(fullht)
        self.m_LastHoldType = fullht
    end
end

--ttt support

SWEP.IsSuppresed = false
SWEP.IsEquipment = false

function SWEP:GetHeadshotMultiplier()
    return 2
end

function SWEP:DampenDrop()
    -- For some reason gmod drops guns on death at a speed of 400 units, which
    -- catapults them away from the body. Here we want people to actually be able
    -- to find a given corpse's weapon, so we override the velocity here and call
    -- this when dropping guns on death.
    local phys = self:GetPhysicsObject()
    if IsValid(phys) then
        phys:SetVelocityInstantaneous(Vector(0,0,-75) + phys:GetVelocity() * 0.001)
        phys:AddAngleVelocity(phys:GetAngleVelocity() * -0.99)
    end
end

function SWEP:IsEquipment()
    return self.IsEquipment
end

--fork: a belt that runs out as the weapon fires is data, SWEP.AmmoBelt (mg_viewmodel client/cl_animation.lua documents
--it); the viewmodel holds it after this hook, so an override needn't call the base for it
function SWEP:SetPoseParameters(vm)
    return
end
