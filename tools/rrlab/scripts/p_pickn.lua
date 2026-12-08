-- real pickup of up to LAB.PICKN standing actors whose class contains LAB.PICKCLS within
-- LAB.PICKR m (nearest first), through the player's UWEInventoryRouterComponent. Used to make
-- a batch of in-place respawns come due in the same scan (the 2.2.2 lag test)
local L = LAB
local pc = L.pc(); local pawn = pc.Pawn
local paddr = pawn:GetAddress()
local router
for _, c in ipairs(FindAllOf("UWEInventoryRouterComponent") or {}) do
    local o = L.try(function() return c:GetOwner() end)
    if o and L.try(function() return o:GetAddress() end) == paddr then router = c end
end
if not router then L.out("PICKN no router") return end
local p = L.ploc()
local cands = {}
for _, a in ipairs(FindAllOf("UWEWorldPopResourceBaseActor") or {}) do
    if L.cls(a):find(LAB.PICKCLS or "WaterSlug", 1, true) then
        local ok, loc = pcall(L.aloc, a)
        if ok and not L.try(function() return a.bHasBeenGathered end) then
            local d = L.dist(p, loc)
            if d < (LAB.PICKR or 30) * 100 then cands[#cands + 1] = { a = a, d = d } end
        end
    end
end
table.sort(cands, function(x, y) return x.d < y.d end)
local n, got = LAB.PICKN or 10, 0
for i = 1, math.min(n, #cands) do
    local ok = pcall(function() router:PickupActor(cands[i].a, {}) end)
    if ok then got = got + 1 end
end
L.out(string.format("PICKN picked %d of %d candidates (%s within %dm)", got, #cands, LAB.PICKCLS or "WaterSlug", LAB.PICKR or 30))
