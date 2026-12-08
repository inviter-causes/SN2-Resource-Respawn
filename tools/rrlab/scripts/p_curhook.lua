-- log every call of the curio's dynamic-item handlers (once per session)
local L = LAB
if LAB.CURHOOKED then L.out("CH already hooked") return end
local base = "/Game/Blueprints/Resources/MegaResources/BP_CollectorCurio.BP_CollectorCurio_C:"
local fns = { "HandleDynamicItemDespawned", "HandleDynamicItemDestroyed", "HandleDynamicItemPreSpawn", "HandleDynamicItemPostSpawn", "ReceiveDestroyed", "ReceiveEndPlay" }
local n = 0
for _, fn in ipairs(fns) do
    local ok, err = pcall(function()
        RegisterHook(base .. fn, function(self)
            local s = L.try(function() return self:get() end)
            local where = "?"
            pcall(function() local v = s:K2_GetActorLocation() where = string.format("%.0f,%.0f,%.0f", v.X, v.Y, v.Z) end)
            local p = L.try(function() return L.ploc() end)
            local d = (p and s) and L.try(function() return L.dist(p, s:K2_GetActorLocation()) / 100 end) or -1
            L.out(string.format("CHOOK %s %s at (%s) player %.0fm away", fn, tostring(L.try(function() return s:GetFName():ToString() end)), where, d or -1))
        end)
    end)
    if ok then n = n + 1 end
    L.out("CH hook " .. fn .. " ok=" .. tostring(ok) .. (ok and "" or (" " .. tostring(err))))
end
LAB.CURHOOKED = n > 0
