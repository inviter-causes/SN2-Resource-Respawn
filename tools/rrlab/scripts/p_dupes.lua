-- resource actors within LAB.CNTR m grouped by class + spot (10 cm): any spot holding more
-- than one actor, with each one's gathered / being-destroyed / valid state
local L = LAB
local p = L.ploc()
local spots = {}
local tot, dying = 0, 0
for _, a in ipairs(FindAllOf("UWEWorldPopResourceBaseActor") or {}) do
    local ok, loc = pcall(L.aloc, a)
    if ok and L.dist(p, loc) < (LAB.CNTR or 80) * 100 then
        tot = tot + 1
        local k = string.format("%s@%d,%d,%d", L.cls(a), math.floor(loc.X / 10), math.floor(loc.Y / 10), math.floor(loc.Z / 10))
        local st = string.format("g=%s d=%s v=%s", tostring(L.try(function() return a.bHasBeenGathered end)),
            tostring(L.try(function() return a.bActorIsBeingDestroyed end)), tostring(L.try(function() return a:IsValid() end)))
        if L.try(function() return a.bActorIsBeingDestroyed end) then dying = dying + 1 end
        spots[k] = spots[k] or {}
        table.insert(spots[k], st)
    end
end
local multi = 0
for k, list in pairs(spots) do
    if #list > 1 then multi = multi + 1 L.out("DUPE " .. k .. " x" .. #list .. " : " .. table.concat(list, " | ")) end
end
L.out(string.format("DUPE total=%d beingDestroyed=%d spotsWithMore=%d", tot, dying, multi))
