-- Infinite Warfare's ammo regeneration (iw7 0x14072CF20, per hand of every weapon the player carries, with the
-- parameters BG_GetRegenParams 0x140741910 reads from the WeaponDef: regenerationTimeMs, regenerationAddTimeMs,
-- regenerationAmount, regenerationConsumeStock, regenerationDisableWhileFiring; attachments may override them).
--
-- The timer starts the first frame the clip is below full (with stock to draw on, when it consumes stock) and runs in
-- periods of TimeMs; each time its phase in the period passes AddTimeMs, Amount rounds move into the clip (no more
-- than it lacks, nor than the stock holds, which they come out of). So the first round returns AddTimeMs after the
-- clip dropped and one more every TimeMs after that, whether or not the gun keeps firing. The timer stops on a full
-- clip, while the held weapon reloads, and when the stock runs out at a period's end. Weapons that aren't in hand keep
-- regenerating. IW7's anim package regeneration timers drive its additive regenerate viewmodel clips, which the
-- weapons ported so far don't have.
--
-- Per weapon: SWEP.Regeneration = {TimeMs = n, AddTimeMs = n, Amount = n, ConsumeStock = bool,
-- DisableWhileFiring = bool}; the weapon registers itself with Track(self) (mg_base weapons: in Initialize). A weapon
-- with a second hand (mwc_emc's akimbo) returns it from SWEP:GetRegenHands() as {get = fn, set = fn, nextFire = fn}
-- tables; each hand runs its own timer.
AddCSLuaFile()
module("mwc_regen", package.seeall)

if CLIENT then
    function Track() end
    return
end

local tracked = setmetatable({}, {__mode = "k"}) -- weapon -> {[hand index] = {start, last}}
local MS = 0.001

-- the weapon's own magazine
local RIGHT_HAND = {
    get = function(weapon) return weapon:Clip1() end,
    set = function(weapon, n) weapon:SetClip1(n) end,
    nextFire = function(weapon) return weapon:GetNextPrimaryFire() end
}

function Track(weapon)
    if weapon.Regeneration and not tracked[weapon] then tracked[weapon] = {} end
end

-- the round's add point passed between the last update's phase and this one's (IW7's three cases)
local function crossed(previous, current, addAt, started)
    if previous < addAt and addAt <= current then return true end
    local wrapped = current < previous
    if wrapped and previous < addAt and not started then return true end
    return wrapped and addAt <= current
end

local function update(weapon, state, now, hand)
    local previous = state.last
    state.last = now
    local owner = weapon:GetOwner()
    if not IsValid(owner) or not owner:IsPlayer() or not owner:Alive() then
        state.start = 0
        return
    end
    local cfg = weapon.Regeneration
    local clip, size = hand.get(weapon), weapon:GetMaxClip1()
    if clip >= size then
        state.start = 0
        return
    end
    if owner:GetActiveWeapon() == weapon and weapon.HasFlag and (weapon:HasFlag("Reloading")
        or cfg.DisableWhileFiring and hand.nextFire(weapon) > now) then
        state.start = 0
        return
    end
    local ammoType = weapon:GetPrimaryAmmoType()
    local stock = owner:GetAmmoCount(ammoType)
    local started = false
    if state.start == 0 then
        if cfg.ConsumeStock and stock <= 0 then return end
        state.start, started = now, true
    end
    local period, addAt = cfg.TimeMs * MS, cfg.AddTimeMs * MS
    local phase = (now - state.start) % period
    local previousPhase = (previous - state.start) % period
    if phase < previousPhase and cfg.ConsumeStock and stock <= 0 then
        state.start = 0
        return
    end
    if not crossed(previousPhase, phase, addAt, started) then return end
    local n = math.min(size - clip, cfg.Amount)
    if cfg.ConsumeStock then n = math.min(n, stock) end
    if n <= 0 then return end
    hand.set(weapon, clip + n)
    if cfg.ConsumeStock then owner:RemoveAmmo(n, ammoType) end
end

local function updateHands(weapon, states, now)
    local hands = {RIGHT_HAND}
    if weapon.GetRegenHands then
        for _, hand in ipairs(weapon:GetRegenHands() or {}) do hands[#hands + 1] = hand end
    end
    for i, hand in ipairs(hands) do
        states[i] = states[i] or {start = 0, last = now}
        update(weapon, states[i], now, hand)
    end
end

hook.Add("Tick", "mwc_regen", function()
    if next(tracked) == nil then return end
    local now = CurTime()
    for weapon, states in pairs(tracked) do
        if IsValid(weapon) then
            updateHands(weapon, states, now)
        else
            tracked[weapon] = nil
        end
    end
end)
