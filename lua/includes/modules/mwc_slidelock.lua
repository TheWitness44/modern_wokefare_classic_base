-- The real-life slide lock (USER 2026-10-19, a departure from MW2): the Desert Eagle's, the G17 Auto's and the M9's
-- last shot in MW2 is their plain fire clip, which runs the slide home. Here the slide stop catches the slide on its way
-- home from the shot that empties the magazine and holds it back through the idle, the raises, the drops and the
-- sprint until the empty reload, which starts with the slide back and releases it. A gun locks where its empty reload
-- starts (MW2's own slide-back pose), so that reload takes over without a jump.
--
-- The hold runs in mg_viewmodel's BuildBonePositions callback (SWEP:BuildViewModelBonePositions), on the cycle being
-- drawn: the viewmodel's Think runs before the engine advances the cycle, a frame behind the shot's fast return. It
-- reads where the clip puts the slide and stops it at the lock, as the slide stop does.
--
-- SWEP.SlideLock = {
--     Bone, LeftBone (akimbo's left gun, once mwc_iw4/akimbo.lua has copied it onto the viewmodel),
--     Back (the slide's x in its parent's frame when locked, Source units),
--     SetBack = {[sequence prefix] = Back} (clip sets that lock elsewhere: the M9's),
--     Clips = {[sequence] = the cycle the stop catches from (a shot: its rearmost frame), or false (an empty reload,
--         which works the slide itself)}
-- }
-- Any other clip holds the slide at the lock from its start. mg_base/init.lua sends this file (only client code
-- requires it).
module("mwc_slidelock", package.seeall)

local function lockedAt(lock, sequence)
    local sets = lock.SetBack
    if sets then
        for prefix, back in pairs(sets) do
            if string.sub(sequence, 1, #prefix) == prefix then return back end
        end
    end
    return lock.Back
end

-- Holds the slide (the bone named boneName) of a gun with this many rounds in its magazine, playing sequence at cycle
function Hold(vm, lock, boneName, rounds, sequence, cycle)
    if rounds > 0 then return end
    sequence = sequence or ""
    local from = lock.Clips[sequence]
    if from == false or from ~= nil and cycle < from then return end
    local bone = vm:LookupBone(boneName)
    if not bone then return end
    local parent = vm:GetBoneParent(bone)
    if parent < 0 then return end
    local own, base = vm:GetBoneMatrix(bone), vm:GetBoneMatrix(parent)
    if not own or not base then return end
    local relative = base:GetInverseTR() * own
    local pos = relative:GetTranslation()
    local back = lockedAt(lock, sequence)
    -- a slide the clip has further back (the shot's recoil) moves freely; the stop only catches it coming home
    if pos.x <= back then return end
    pos.x = back
    relative:SetTranslation(pos)
    vm:SetBoneMatrix(bone, base * relative)
end
