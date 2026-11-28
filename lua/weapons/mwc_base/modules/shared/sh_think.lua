AddCSLuaFile()

function SWEP:Think()
    --fallback initialize
    if not self.m_bInitialized then
        self:Initialize()
    end

    local owner = self:GetOwner()
    if not IsValid(owner) or not owner:IsPlayer() then
        if IsValid(owner) and owner:IsNPC() and self.GetNPCHoldType then
            local ht = self:GetNPCHoldType()
            if self:GetHoldType() ~= ht then
                self:SetHoldType(ht)
            end
        end
        return
    end

    --fork: finish a customization build put off because the viewmodel entity arrived late
    if CLIENT and self.m_bPendingBuild then
        self:TryFinishPendingBuild()
    end

    self:LoadSpawnPreset()

    if CLIENT and game.SinglePlayer() then
        --removing garrys hack
        --we already have server-first everything anyways, might as well save more perf on client
        return
    end

    --fork: Ghosts' lean moves the eye before this tick's shots leave it (mwc_lean)
    mwc_lean.Update(self)

    --fork: MW2's offhand: the lethal / tactical buttons start the offhand task (mwc_offhand)
    if mwc_offhand then mwc_offhand.Update(self) end

    self:TickTasks()

    --cone (fork: Cone.DecaySpeed replaces the fixed 5/s recovery, so a sniper's spread can close within the aim raise)
    self:SetCone(math.max(self:GetCone() - (FrameTime() * (self.Cone.DecaySpeed or 5)), self:GetConeMin()))
    --fork: IW's hip spread, for the guns that carry it (mwc_spread)
    mwc_spread.Update(self)

    --auto reload
    if owner:GetInfoNum("mgbase_autoreload", 1) >= 1 then
        if self:Clip1() <= 0 or (self:HasFlag("UsingUnderbarrel") and self:Clip2() <= 0) then
            self:Reload()
        end
    end

    --priority will auto sort these tasks. just spam the gun until it can do them
    self:TrySetTask("SprintIn")
    self:TrySetTask("Rechamber") --think runs before primaryattack, so it will always play before next attack even if same priority as primaryfire

    self:AimLogic()
    self:TacStanceLogic()
    self:BipodLogic()

    --ladder
    --fork: and a script's DisableWeapons (the Classic CoD loadout system's CoD_WeaponsDisabled, sh_cod_disable.lua): MW2
    --drops the gun with its normal drop and holds weapon "none" until the script lets go
    if owner:GetMoveType() == MOVETYPE_LADDER or owner:WaterLevel() == 3
        or owner:GetNW2Bool("CoD_WeaponsDisabled", false) then
        self:AddFlag("OnLadder")
        self:Holster()
    else
        if self:HasFlag("OnLadder") then
            self:Deploy()
        end
    end

    if self:HasFlag("UsingUnderbarrel") then
        if (self.Secondary.Automatic and owner:KeyDown(IN_ATTACK)) or owner:KeyPressed(IN_ATTACK) then
            self:UnderbarrelAttack()
        end
    end

    --holdtypes
    --new meme marine way
    self:SetShouldHoldType()

    self:TriggerLogic()
end
