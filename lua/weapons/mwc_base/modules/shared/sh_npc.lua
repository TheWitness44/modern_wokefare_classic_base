AddCSLuaFile()

local NPC_HOLDTYPE_MAP = {
    Pistol = "pistol",
    Revolver = "pistol",
    Shotgun = "shotgun",
    RPG = "rpg",
    RifleWithVerticalGrip = "smg",
    TinyGun = "smg",
    Rifle = "ar2",
    BoltAction = "ar2",
    BigGun = "ar2",
    Bipod = "ar2",
    Saw = "ar2"
}

local cvNpcSpread, cvNpcDamage

function SWEP:GetNPCHoldType()
    local ht = self.HoldType
    if ht and NPC_HOLDTYPE_MAP[ht] then
        return NPC_HOLDTYPE_MAP[ht]
    end
    return "ar2"
end

function SWEP:CanBePickedUpByNPCs()
    if self.IsMelee or self.HoldType == "Shield" or self.HoldType == "AmmoBox" then return false end
    if self.IW7Melee then return false end
    if self.IW4Lockon and self.IW4Lockon.Required then return false end
    return true
end

function SWEP:GetCapabilities()
    return CAP_WEAPON_RANGE_ATTACK1
end

local function isShotgunWeapon(self)
    return self.HoldType == "Shotgun" or (self.Bullet and (self.Bullet.NumBullets or 1) > 1)
end

local function isLauncherWeapon(self)
    return self.Projectile ~= nil and self.Projectile.Class ~= "mwc_bullet" and self.Projectile.Class ~= "mwc_slug"
end

function SWEP:SetupNPCWeapon()
    if self.GetNPCHoldType then
        self:SetHoldType(self:GetNPCHoldType())
    end
    local maxClip = self.Primary and self.Primary.ClipSize or self:GetMaxClip1()
    if maxClip and maxClip > 0 then
        self:SetClip1(maxClip)
    end
    if SERVER then
        local owner = self:GetOwner()
        if IsValid(owner) and owner:IsNPC() then
            owner.m_MWCNPCWeapon = self
        end
        local minR, maxR = 24, 3500
        if isLauncherWeapon(self) or self.HoldType == "RPG" then
            minR, maxR = 256, 4500
        elseif self.HoldType == "BoltAction" or self.SubCategory == "Sniper Rifles" then
            minR, maxR = 64, 6000
        elseif isShotgunWeapon(self) then
            minR, maxR = 24, 1200
        elseif self.HoldType == "Pistol" or self.HoldType == "Revolver"
            or self.HoldType == "RifleWithVerticalGrip" or self.HoldType == "TinyGun" then
            minR, maxR = 24, 2200
        end
        self:SetSaveValue("m_fMinRange1", minR)
        self:SetSaveValue("m_fMaxRange1", maxR)
    end
end

local function isSlowWeapon(self)
    return self.HoldType == "BoltAction" or self.HoldType == "RPG" or isShotgunWeapon(self) or isLauncherWeapon(self)
end

function SWEP:GetNPCBurstSettings()
    if isLauncherWeapon(self) or self.HoldType == "RPG" then
        return 1, 1, 3.8
    end
    local delay = self.Primary and self.Primary.RPM and (60 / math.max(self.Primary.RPM, 30)) or 0.1
    if isSlowWeapon(self) then
        return 1, 1, math.max(delay, 0.35)
    end
    if self.Primary and not self.Primary.Automatic then
        return 1, 3, math.max(delay, 0.16)
    end
    local clip = self.Primary and self.Primary.ClipSize or 30
    local maxBurst = math.Clamp(math.floor(clip * 0.25), 4, 8)
    return 3, maxBurst, math.max(delay, 0.075)
end

function SWEP:GetNPCRestTimes()
    if isLauncherWeapon(self) or self.HoldType == "RPG" then
        return 2.5, 4.5
    end
    if isSlowWeapon(self) then
        return 0.65, 1.25
    end
    if self.HoldType == "Pistol" or self.HoldType == "Revolver" then
        return 0.35, 0.75
    end
    return 0.25, 0.65
end

local PROF_SPREAD = {
    [WEAPON_PROFICIENCY_POOR] = 5.5,
    [WEAPON_PROFICIENCY_AVERAGE] = 4.0,
    [WEAPON_PROFICIENCY_GOOD] = 2.8,
    [WEAPON_PROFICIENCY_VERY_GOOD] = 1.8,
    [WEAPON_PROFICIENCY_PERFECT] = 1.0
}

function SWEP:GetNPCBulletSpread(proficiency)
    local base = PROF_SPREAD[proficiency] or 3.5
    if isShotgunWeapon(self) then
        base = base + 3.0
    elseif self.HoldType == "BoltAction" then
        base = base * 0.55
    end
    cvNpcSpread = cvNpcSpread or GetConVar("mgbase_sv_npc_spread")
    local mult = cvNpcSpread and cvNpcSpread:GetFloat() or 1
    return base * math.max(mult, 0.1)
end

if CLIENT then return end

local function getNPCDamage(self)
    local raw = 20
    if self.Bullet and istable(self.Bullet.Damage) then
        raw = tonumber(self.Bullet.Damage[1]) or 20
    end
    local pellets = self.Bullet and (self.Bullet.NumBullets or 1) or 1
    local perPellet = raw / math.max(pellets, 1)
    cvNpcDamage = cvNpcDamage or GetConVar("mgbase_sv_npc_damage")
    local mult = cvNpcDamage and cvNpcDamage:GetFloat() or 1
    local catMult = MWC_NPCWeapons and MWC_NPCWeapons.GetDamageMultiplier
        and MWC_NPCWeapons.GetDamageMultiplier(self) or 1
    return math.max(perPellet * math.max(mult, 0) * math.max(catMult, 0), 0)
end

local function playNPCMuzzleFX(self, shootPos, shootDir)
    if self.IW4FlashEffect and self.IW4FlashEffect.World and CoD_MW2FX and CoD_MW2FX.Play then
        CoD_MW2FX.Play(self.IW4FlashEffect.World, shootPos, shootDir)
    else
        local ed = EffectData()
        ed:SetEntity(self)
        ed:SetOrigin(shootPos)
        ed:SetNormal(shootDir)
        ed:SetAttachment(1)
        util.Effect("MuzzleFlash", ed)
    end
    if self.ShellEject and self.ShellEject.World and self.DoEjection then
        self:DoEjection("eject")
    end
end

local function fireNPCProjectile(self, owner, shootPos, shootDir)
    local def = self.IW4Missile
    if def then
        local missile = ents.Create("mg_iw4_missile")
        if not IsValid(missile) then return end
        missile:SetWeaponClass(self:GetClass())
        missile:SetPos(shootPos)
        missile:Spawn()
        missile:Launch(owner, shootPos, shootDir, nil)
        return
    end
    local tbl = self.Projectile
    if not tbl or not tbl.Class then return end
    local proj = ents.Create(tbl.Class)
    if not IsValid(proj) then return end
    proj.Weapon = self
    proj.Projectile = table.Copy(tbl)
    proj:SetPos(shootPos)
    proj:SetAngles(shootDir:Angle())
    proj:SetOwner(owner)
    proj:Spawn()
end

function SWEP:NPCShoot_Primary(shootPos, shootDir)
    local owner = self:GetOwner()
    if not IsValid(owner) or not owner:IsNPC() then return end
    if CurTime() < self:GetNextPrimaryFire() then return end

    local maxClip = self.Primary and self.Primary.ClipSize or 30
    if maxClip > 0 and self:Clip1() > maxClip then
        self:SetClip1(maxClip)
    end

    local launcher = isLauncherWeapon(self) or self.HoldType == "RPG"
    local delay = launcher and 3.8 or self:GetPrimaryDelay()
    self:SetNextPrimaryFire(CurTime() + delay)

    local stealthLvl
    if MWC_Stealth and MWC_Stealth.GetWeaponSilence then
        local silenced, _, _, lvl = MWC_Stealth.GetWeaponSilence(self)
        if silenced then stealthLvl = lvl end
    end
    if self.Primary and self.Primary.Sound and self.Primary.Sound ~= "" then
        if stealthLvl then
            self:EmitSound(self.Primary.Sound, stealthLvl)
        else
            self:EmitSound(self.Primary.Sound)
        end
    end
    if self.Primary and self.Primary.TrailingSound and self.Primary.TrailingSound ~= "" then
        if stealthLvl then
            self:EmitSound(self.Primary.TrailingSound, stealthLvl)
        else
            self:EmitSound(self.Primary.TrailingSound)
        end
    end
    if stealthLvl and MWC_Stealth and MWC_Stealth.OnWeaponFired then
        MWC_Stealth.OnWeaponFired(owner, self)
    end

    playNPCMuzzleFX(self, shootPos, shootDir)

    if isLauncherWeapon(self) then
        fireNPCProjectile(self, owner, shootPos, shootDir)
    else
        local pellets = self.Bullet and (self.Bullet.NumBullets or 1) or 1
        local deg = self:GetNPCBulletSpread(owner:GetCurrentWeaponProficiency())
        local spread = math.rad(deg)
        local dmg = getNPCDamage(self)
        -- Call FireBullets on the weapon with empty AmmoType and explicit Callback damage so
        -- Source's CAI_BaseNPC never overrides it with sk_npc_dmg_ar2/smg1.
        self:FireBullets({
            Attacker = owner,
            Inflictor = self,
            Num = pellets,
            Src = shootPos,
            Dir = shootDir,
            Spread = Vector(spread, spread, 0),
            Tracer = 1,
            AmmoType = "",
            Force = math.min(dmg * 0.5, 25),
            Damage = dmg,
            Callback = function(_, _, dmginfo)
                dmginfo:SetDamage(dmg)
            end
        })
    end

    -- Track magazine shots without letting Clip1 hit 0 (Source AI stops firing permanently if Clip1 == 0
    -- with no reserve ammo) and without forcing SCHED_RELOAD (which interrupts tactical movement/cover AI).
    if maxClip > 0 then
        local shots = (self.m_NPCShots or 0) + 1
        if shots >= maxClip then
            self.m_NPCShots = 0
            self:SetClip1(maxClip)
            self:SetNextPrimaryFire(CurTime() + (launcher and 3.8 or 1.5))
        else
            self.m_NPCShots = shots
            self:SetClip1(math.max(maxClip - shots, 1))
        end
    end
end
