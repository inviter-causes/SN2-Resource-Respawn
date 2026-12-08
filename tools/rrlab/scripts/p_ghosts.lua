-- every resource actor in the engine's list that is being destroyed, invalid, or sits at
-- the world origin (what a destroyed actor reports), by class
local L = LAB
local by, n, all = {}, 0, 0
for _, a in ipairs(FindAllOf("UWEWorldPopResourceBaseActor") or {}) do
    all = all + 1
    local dying = L.try(function() return a.bActorIsBeingDestroyed end)
    local valid = L.try(function() return a:IsValid() end)
    local ok, loc = pcall(L.aloc, a)
    local origin = ok and math.abs(loc.X) < 100 and math.abs(loc.Y) < 100 and math.abs(loc.Z) < 100
    if dying or valid == false or origin then
        n = n + 1
        local k = L.cls(a) .. " dying=" .. tostring(dying) .. " valid=" .. tostring(valid) .. " origin=" .. tostring(origin)
        by[k] = (by[k] or 0) + 1
    end
end
for k, v in pairs(by) do L.out("GHOST " .. k .. " x" .. v) end
L.out("GHOST all=" .. all .. " odd=" .. n)
