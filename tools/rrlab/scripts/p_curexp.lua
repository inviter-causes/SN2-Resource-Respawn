-- curio proxy experiments. LAB.CUREXP:
--   "state"   : every curio proxy loaded + its spawned actor, InactiveProxies, curios in world
--   "destroy" : K2_DestroyActor on the actor spawned by the curio proxy nearest the player
--               (stands in for the Resource Crusher)
--   "move"    : move the curio of the nearest curio proxy LAB.CURMOVE cm east (default 3000)
--   "rearm"   : set bShouldSpawnActorOnBeginPlay = true on every curio proxy where it is false
local L = LAB
local UEH = require("UEHelpers")
local ksl = UEH.GetKismetSystemLibrary()
local p = L.ploc()
local mode = LAB.CUREXP or "state"
local proxies = {}
for _, a in ipairs(FindAllOf("UWEPlaceableProxy") or {}) do
    local path = L.try(function() return ksl:Conv_SoftClassReferenceToString(a.ActorClass):ToString() end) or ""
    if path:find("CollectorCurio", 1, true) then
        local ok, loc = pcall(L.aloc, a)
        if ok then proxies[#proxies + 1] = { a = a, loc = loc, d = L.dist(p, loc) } end
    end
end
table.sort(proxies, function(x, y) return x.d < y.d end)
local m = FindFirstOf("UWEDynamicItemsManager")
local inactive = {}
pcall(function() m.InactiveProxies:ForEach(function(k) local g = k:get(); inactive[L.guidStr(g)] = true end) end)
-- NEVER touch r.SpawnedActor once its item may be gone: it is a raw pointer and reading the
-- freed actor crashed the game (2026-12-08 12:33, access violation in UE4SS). Only the flag
-- is read; the item itself is found by position among the live curios.
local curios = {}
for _, a in ipairs(FindAllOf("BP_CollectorCurio_C") or {}) do
    local ok, loc = pcall(L.aloc, a)
    if ok then curios[#curios + 1] = { a = a, loc = loc } end
end
local function deadFlag(px)
    local r = L.try(function() return px:GetSpawnedActor() end)
    return r and L.try(function() return r.bHasBeenDestroyed end)
end
local function curioAt(loc, r)
    for _, c in ipairs(curios) do if L.dist(loc, c.loc) < (r or 200) then return c.a end end
end
local function spawnedOf(px, loc)
    return curioAt(loc), deadFlag(px)
end
if mode == "state" then
    for i, e in ipairs(proxies) do
        local sa, dead = spawnedOf(e.a, e.loc)
        local g = L.try(function() return L.guidStr(e.a.Guid) end) or "?"
        local sloc = sa and L.try(function() return sa:K2_GetActorLocation() end)
        L.out(string.format("CUREXP proxy%d %s at (%.0f,%.0f,%.0f) %.0fm spawned=%s at %s destroyed=%s inactive=%s shouldSpawn=%s",
            i, g:sub(1, 8), e.loc.X, e.loc.Y, e.loc.Z, e.d / 100,
            tostring(sa and L.try(function() return L.name(sa) end)),
            sloc and string.format("(%.0f,%.0f,%.0f)", sloc.X, sloc.Y, sloc.Z) or "-",
            tostring(dead), tostring(inactive[g] == true),
            tostring(L.try(function() return e.a.bShouldSpawnActorOnBeginPlay end))))
    end
    local n = #curios
    for _, c in ipairs(curios) do
        L.out(string.format("CUREXP curio %s (%.0f,%.0f,%.0f) %.0fm", L.name(c.a), c.loc.X, c.loc.Y, c.loc.Z, L.dist(p, c.loc) / 100))
    end
    local ni = 0 for _ in pairs(inactive) do ni = ni + 1 end
    L.out("CUREXP curio proxies=" .. #proxies .. " curios=" .. n .. " inactiveProxies=" .. ni
        .. " saved=" .. tostring(L.try(function() return m:GetNumSaved() end))
        .. " active=" .. tostring(L.try(function() return m:GetNumActive() end)))
elseif mode == "rearm" then
    for i, e in ipairs(proxies) do
        if L.try(function() return e.a.bShouldSpawnActorOnBeginPlay end) == false then
            e.a.bShouldSpawnActorOnBeginPlay = true
            L.out("CUREXP rearmed proxy" .. i .. " now=" .. tostring(e.a.bShouldSpawnActorOnBeginPlay))
        end
    end
elseif mode == "destroy" or mode == "move" then
    local e = proxies[1]
    if not e then L.out("CUREXP no proxy") return end
    local sa = spawnedOf(e.a, e.loc)
    if not sa then L.out("CUREXP nearest proxy has no spawned actor") return end
    if mode == "destroy" then
        L.out("CUREXP destroying " .. L.name(sa))
        sa:K2_DestroyActor()
    else
        local l = sa:K2_GetActorLocation()
        local nl = { X = l.X + (LAB.CURMOVE or 3000), Y = l.Y, Z = l.Z }
        sa:K2_SetActorLocation(nl, false, {}, true)
        L.out(string.format("CUREXP moved %s to (%.0f,%.0f,%.0f)", L.name(sa), nl.X, nl.Y, nl.Z))
    end
end
