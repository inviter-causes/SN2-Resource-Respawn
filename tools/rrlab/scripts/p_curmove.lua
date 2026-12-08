-- move the curio nearest LAB.CURFROM to 4 m in front of the player (teleport)
local L = LAB
local best, bd
for _, a in ipairs(FindAllOf("BP_CollectorCurio_C") or {}) do
    local ok, loc = pcall(L.aloc, a)
    if ok then local d = L.dist(LAB.CURFROM, loc) if not bd or d < bd then best, bd = a, d end end
end
if not best then L.out("CM none") return end
local p = L.ploc()
local dest = { X = p.X + 400, Y = p.Y, Z = p.Z }
local ok, err = pcall(function() best:K2_SetActorLocation(dest, false, {}, true) end)
LAB.CURNAME = L.name(best)
L.out(string.format("CM moved %s to (%.0f,%.0f,%.0f) ok=%s %s", LAB.CURNAME, dest.X, dest.Y, dest.Z, tostring(ok), tostring(err or "")))
