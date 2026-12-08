-- is a curio proxy's OWN id known to the dynamic items manager (saved / active)? If the
-- game files a proxy's item under the proxy's id once it moves, a spent proxy whose own id
-- is still known has its curio lying somewhere else (rolled or towed), not crushed
local L = LAB
local UEH = require("UEHelpers")
local ksl = UEH.GetKismetSystemLibrary()
local p = L.ploc()
local m = FindFirstOf("UWEDynamicItemsManager")
for _, a in ipairs(FindAllOf("UWEPlaceableProxy") or {}) do
    local path = L.try(function() return ksl:Conv_SoftClassReferenceToString(a.ActorClass):ToString() end) or ""
    if path:find("CollectorCurio", 1, true) then
        local loc = L.aloc(a)
        local g0 = a.Guid
        local g = { A = g0.A, B = g0.B, C = g0.C, D = g0.D }
        local s = L.try(function() return m.DynamicItemsSave.DynamicItems:Contains(g) end)
        local act = L.try(function() return m.ActiveActorsByID:Contains(g) end)
        L.out(string.format("PXID %s %.0fm spent=%s ownIdSaved=%s ownIdActive=%s",
            L.guidStr(g):sub(1, 8), L.dist(p, loc) / 100, tostring(not a.bShouldSpawnActorOnBeginPlay), tostring(s), tostring(act)))
    end
end
local n = 0
pcall(function() m.ActiveActorsByID:ForEach(function(k, v) n = n + 1
    local g = k:get(); L.out("PXID active id " .. L.guidStr(g):sub(1, 17)) end) end)
