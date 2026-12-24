-- MW2's own muzzle flash for the weapons that carry one (SWEP.IW4FlashEffect = {View, World}: the weapon file's
-- viewFlashEffect / worldFlashEffect, the launchers' muzzleflashes/at4_flash, the M79's m203_flshview), played by the
-- Classic CoD loadout's MW2 FX runtime (CoD_MW2FX). iw4mp 0x4B4BE0: the player whose view it is gets viewFlashEffect
-- bolted to the view weapon's tag_flash, everyone else worldFlashEffect bolted to the shooter's tag_flash
-- (CG_PlayBoltedEffect 0x48F730 -> FX_PlayBoltedEffect 0x514480). Without that add-on nothing plays.
AddCSLuaFile()
module("mwc_iw4_flash", package.seeall)

local NET_FLASH = "mwc_iw4_flash"
-- the c_ and w_ models' attachment on tag_flash
local ATTACHMENT = "muzzle"

if SERVER then
    util.AddNetworkString(NET_FLASH)
end

-- SWEP:DoParticle(name, att) lands here on both realms. The shooting client plays its own (predicted) flash; the
-- server tells everyone else. In singleplayer the client runs no animation events, so the server's message is the
-- owner's flash too (as mwc_ghostsfx's).
function WeaponParticle(weapon, name)
    if name ~= "MuzzleFlash" or not weapon.IW4FlashEffect then return end

    if SERVER then
        if weapon.m_MPShotBatch ~= nil and not game.SinglePlayer() then
            weapon.m_MPShotBatch.flashKind = 1
            weapon.m_MPShotBatch.flashLeft = false
            return
        end
        local filter = RecipientFilter()
        filter:AddPVS(weapon:GetPos())
        local owner = weapon:GetOwner()
        if not game.SinglePlayer() and IsValid(owner) and owner:IsPlayer() then
            filter:RemovePlayer(owner)
        end
        if filter:GetCount() > 0 then
            net.Start(NET_FLASH, true)
            net.WriteEntity(weapon)
            net.Send(filter)
        end
        return
    end

    if game.SinglePlayer() or not IsFirstTimePredicted() then return end
    PlayWeaponFlash(weapon)
end

if SERVER then return end

function PlayWeaponFlash(weapon)
    -- the loadout add-on's global, when it's installed
    local fx = _G.CoD_MW2FX
    local names = weapon.IW4FlashEffect
    if not fx or not fx.PlayOnEntity or not names then return end
    local owner = weapon:GetOwner()
    local firstPerson = IsValid(owner) and owner == LocalPlayer() and not owner:ShouldDrawLocalPlayer()
    if firstPerson then
        local vm = weapon.GetViewModel and weapon:GetViewModel()
        if names.View and IsValid(vm) then fx.PlayOnEntity(names.View, vm, ATTACHMENT, true) end
        return
    end
    if names.World then
        local ent = IsValid(weapon.MWBTPIK_Model) and weapon.MWBTPIK_Model or weapon
        fx.PlayOnEntity(names.World, ent, ATTACHMENT)
    end
end

net.Receive(NET_FLASH, function()
    local weapon = net.ReadEntity()
    if IsValid(weapon) and weapon.IW4FlashEffect then PlayWeaponFlash(weapon) end
end)
