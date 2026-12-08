-- destroy the curio nearest LAB.KILLAT (within 2 m): cleanup of a test refill
local L = LAB
for _, a in ipairs(FindAllOf("BP_CollectorCurio_C") or {}) do
    local ok, loc = pcall(L.aloc, a)
    if ok and L.dist(loc, LAB.KILLAT) < 200 then L.out("KILL " .. L.name(a)) a:K2_DestroyActor() return end
end
L.out("KILL nothing there")
