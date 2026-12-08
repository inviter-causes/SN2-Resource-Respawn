-- real pickup (into the inventory) of the curio nearest the player, through the player's
-- UWEInventoryRouterComponent; then the state of the proxy whose spot it sat on
local L = LAB
local pc = L.pc(); local pawn = pc.Pawn
local paddr = pawn:GetAddress()
local router
for _, c in ipairs(FindAllOf("UWEInventoryRouterComponent") or {}) do
    local o = L.try(function() return c:GetOwner() end)
    if o and L.try(function() return o:GetAddress() end) == paddr then router = c end
end
if not router then L.out("PICKCUR no router") return end
local p = L.ploc()
local best, bd, bl
for _, a in ipairs(FindAllOf("BP_CollectorCurio_C") or {}) do
    local ok, loc = pcall(L.aloc, a)
    if ok and math.abs(loc.X) > 100 then
        local d = L.dist(p, loc)
        if not bd or d < bd then best, bd, bl = a, d, loc end
    end
end
if not best then L.out("PICKCUR none") return end
local reason = {}
local okc, can = pcall(function() return router:CanPickUpActor(best, {}, reason) end)
L.out(string.format("PICKCUR %s d=%.1fm at (%.0f,%.0f,%.0f) CanPickUp ok=%s can=%s", L.name(best), bd / 100, bl.X, bl.Y, bl.Z, tostring(okc), tostring(can)))
local ok, err = pcall(function() router:PickupActor(best, {}) end)
L.out("PICKCUR PickupActor ok=" .. tostring(ok) .. " " .. (err and tostring(err) or ""))
LAB.PICKED_AT = bl
