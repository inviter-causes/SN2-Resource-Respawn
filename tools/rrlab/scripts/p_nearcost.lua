-- per-call cost of the reads RR's scan does on every resource actor within 150 m, each
-- repeated REP times so os.clock's 1 ms resolution can see it. Prints microseconds per call
local L = LAB
local REP = LAB.REP or 10
local p = L.ploc()
local near = {}
for _, a in ipairs(FindAllOf("UWEWorldPopResourceBaseActor") or {}) do
    local ok, loc = pcall(function() return a:K2_GetActorLocation() end)
    if ok and L.dist(p, loc) < 15000 then near[#near + 1] = a end
end
local n = #near
local function bench(label, fn)
    local t = os.clock()
    for r = 1, REP do for i = 1, n do pcall(fn, near[i]) end end
    local us = (os.clock() - t) * 1e6 / (REP * math.max(n, 1))
    L.out(string.format("NEARCOST %-22s %6.1f us/node  (%5.1f ms per scan)", label, us, us * n / 1000))
end
L.out("NEARCOST near nodes (150 m) = " .. n)
bench("bHasBeenGathered", function(a) return a.bHasBeenGathered end)
bench("bActorIsBeingDestroyed", function(a) return a.bActorIsBeingDestroyed end)
bench("IsValid", function(a) return a:IsValid() end)
bench("GetClass", function(a) return a:GetClass() end)
bench("class FName:ToString", function(a) return a:GetClass():GetFName():ToString() end)
bench("class GetFullName", function(a) return a:GetClass():GetFullName() end)
bench("class GetAddress", function(a) return a:GetClass():GetAddress() end)
bench("K2_GetActorLocation", function(a) local l = a:K2_GetActorLocation() return l.X end)
bench("K2_GetActorRotation", function(a) local r = a:K2_GetActorRotation() return r.Yaw end)
bench("GetActorScale3D", function(a) local s = a:GetActorScale3D() return s.X end)
bench("ResourceId 4 fields", function(a) local g = a.ResourceId return g.A + g.B + g.C + g.D end)
bench("GetAddress", function(a) return a:GetAddress() end)
