-- the game's gather record for every resource actor within LAB.CNTR m: how many are in the
-- record, and how many of those still read gathered while the actor stands (should be 0)
local L = LAB
local m = FindFirstOf("UWEWorldPopSubsystem").ResourceInstanceGatherStates
local p = L.ploc()
local n, inRec, stale = 0, 0, 0
for _, a in ipairs(FindAllOf("UWEWorldPopResourceBaseActor") or {}) do
    local ok, loc = pcall(L.aloc, a)
    if ok and L.dist(p, loc) < (LAB.CNTR or 40) * 100 and not L.try(function() return a.bHasBeenGathered end) then
        n = n + 1
        local g = a.ResourceId
        local k = { A = g.A, B = g.B, C = g.C, D = g.D }
        if m:Contains(k) then
            inRec = inRec + 1
            if m:Find(k):get() ~= 0 then stale = stale + 1 end
        end
    end
end
L.out(string.format("GSNEAR standing=%d inRecord=%d recordSaysGathered=%d", n, inRec, stale))
