-- AUWEPlaceableProxy actors (level markers that spawn a dynamic item at their own spot):
-- count by the class they spawn, nearest few with position and whether their item is out,
-- plus the dynamic items manager's counts. ActorClass is a real TSoftClassPtr, so it is
-- safe to pass to Conv_SoftClassReferenceToString (unlike arbitrary properties)
local L = LAB
local UEH = require("UEHelpers")
local ksl = UEH.GetKismetSystemLibrary()
local p = L.ploc()
local want = LAB.PROXYCLS   -- optional class-path substring filter
local byCls, near = {}, {}
local n = 0
for _, a in ipairs(FindAllOf("UWEPlaceableProxy") or {}) do
    n = n + 1
    local path = L.try(function() return ksl:Conv_SoftClassReferenceToString(a.ActorClass):ToString() end) or "?"
    local short = path:match("([^%.]+)$") or path
    byCls[short] = (byCls[short] or 0) + 1
    if not want or path:lower():find(want:lower(), 1, true) then
        local ok, loc = pcall(L.aloc, a)
        if ok then near[#near + 1] = { a = a, d = L.dist(p, loc), loc = loc, short = short } end
    end
end
L.out("PROXY total=" .. n)
local rows = {}
for k, v in pairs(byCls) do rows[#rows + 1] = { k = k, v = v } end
table.sort(rows, function(x, y) return x.v > y.v end)
for i = 1, math.min(#rows, 25) do L.out(string.format("PROXY cls %-50s %d", rows[i].k, rows[i].v)) end
table.sort(near, function(x, y) return x.d < y.d end)
for i = 1, math.min(#near, LAB.PROXYN or 6) do
    local e = near[i]
    local sp = L.try(function() local r = e.a:GetSpawnedActor() return r end)
    local spawned = sp and L.try(function() return sp.SpawnedActor end)
    local destroyed = sp and L.try(function() return sp.bHasBeenDestroyed end)
    L.out(string.format("PROXY near %s %s (%.0f,%.0f,%.0f) %.0fm guid=%s spawned=%s destroyed=%s",
        L.name(e.a), e.short, e.loc.X, e.loc.Y, e.loc.Z, e.d / 100,
        tostring(L.try(function() return L.guidStr(e.a.Guid) end)),
        tostring(spawned and L.try(function() return L.name(spawned) end)), tostring(destroyed)))
end
local m = FindFirstOf("UWEDynamicItemsManager")
if m and m:IsValid() then
    L.out("PROXY manager saved=" .. tostring(L.try(function() return m:GetNumSaved() end))
        .. " active=" .. tostring(L.try(function() return m:GetNumActive() end)))
    local inact = 0
    pcall(function() m.InactiveProxies:ForEach(function() inact = inact + 1 end) end)
    L.out("PROXY inactive proxies=" .. inact)
else
    L.out("PROXY no manager")
end
