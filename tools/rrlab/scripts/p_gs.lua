-- actors of class LAB.AIMCLS within 1 m of LAB.SPOT: ResourceId, gathered flag; and the game's gather state / timer for those ids and LAB.WATCHID
local L = LAB
local s = L.sub(); if not s then L.out("GS no subsystem") return end
local sp = LAB.SPOT
local ids = {}
for _, a in ipairs(FindAllOf("UWEWorldPopResourceBaseActor") or {}) do
    if L.cls(a):find(LAB.AIMCLS) then
        local ok, loc = pcall(L.aloc, a)
        if ok and L.dist(sp, loc) < 100 then
            local id = L.guidStr(a.ResourceId)
            ids[id] = true
            L.out(string.format("GS actor %s id=%s gathered=%s destroyed=%s addr=%s", L.cls(a), id, tostring(L.try(function() return a.bHasBeenGathered end)), tostring(L.try(function() return a.bActorIsBeingDestroyed end)), tostring(L.try(function() return a:GetAddress() end))))
        end
    end
end
if LAB.WATCHID then ids[LAB.WATCHID] = true end
local found = {}
pcall(function() s.ResourceInstanceGatherStates:ForEach(function(k, v) local id = L.guidStr(k:get()) if ids[id] then found[id] = "gs=" .. tostring(v:get()) end end) end)
pcall(function() s.RespawnTimers:ForEach(function(k, v) local id = L.guidStr(k:get()) if ids[id] then found[id] = (found[id] or "") .. " timer=" .. tostring(v:get()) end end) end)
for id in pairs(ids) do L.out("GS state " .. id .. " " .. tostring(found[id] or "(not in the game's map)")) end
