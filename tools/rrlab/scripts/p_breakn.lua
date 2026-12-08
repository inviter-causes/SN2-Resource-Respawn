-- SIMULATED break of up to LAB.BREAKN standing nodes whose class contains LAB.AIMCLS
-- (default "ResourceNode") within LAB.CNTR m, nearest first, for a batch-respawn timing
-- test. LAB.BREAKSTEP 1 = flag them gathered, 2 = destroy the ones flagged in step 1
-- (looked up again by position: never by a stored actor pointer)
local L = LAB
local p = L.ploc()
local want = LAB.AIMCLS or "ResourceNode"
if (LAB.BREAKSTEP or 1) == 1 then
    local c = {}
    for _, a in ipairs(FindAllOf("UWEWorldPopResourceBaseActor") or {}) do
        if L.cls(a):find(want, 1, true) and not L.try(function() return a.bHasBeenGathered end) then
            local ok, loc = pcall(L.aloc, a)
            if ok and L.dist(p, loc) < (LAB.CNTR or 60) * 100 then c[#c + 1] = { a = a, loc = loc, d = L.dist(p, loc) } end
        end
    end
    table.sort(c, function(x, y) return x.d < y.d end)
    LAB.BROKEN = {}
    for i = 1, math.min(LAB.BREAKN or 8, #c) do
        c[i].a.bHasBeenGathered = true
        LAB.BROKEN[#LAB.BROKEN + 1] = { cls = L.cls(c[i].a), loc = c[i].loc }
    end
    L.out("BREAKN flagged " .. #LAB.BROKEN .. " of " .. #c)
else
    local n = 0
    for _, b in ipairs(LAB.BROKEN or {}) do
        for _, a in ipairs(FindAllOf("UWEWorldPopResourceBaseActor") or {}) do
            local ok, loc = pcall(L.aloc, a)
            if ok and L.cls(a) == b.cls and L.dist(loc, b.loc) < 5 and L.try(function() return a.bHasBeenGathered end) then
                a:K2_DestroyActor() n = n + 1 break
            end
        end
    end
    L.out("BREAKN destroyed " .. n)
end
