-- culture drops (BP_AxumBioprintCulture_C) near the player, with their class chain
local L = LAB
local p = L.ploc()
local n = 0
for _, a in ipairs(FindAllOf("BP_AxumBioprintCulture_C") or {}) do
    local ok, loc = pcall(L.aloc, a)
    if ok and p and L.dist(p, loc) < 5000 then
        n = n + 1
        local sup = L.try(function() return a:GetClass():GetSuperStruct():GetFName():ToString() end)
        L.out(string.format("CULT|%s|(%.0f,%.0f,%.0f)|%.1fm|super=%s|hidden=%s", L.name(a), loc.X, loc.Y, loc.Z, L.dist(p, loc)/100, tostring(sup), tostring(L.try(function() return a.bHidden end))))
    end
end
L.out("CULT count=" .. n)
