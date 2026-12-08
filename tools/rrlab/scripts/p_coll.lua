-- Collector leviathan(s) and curios near the player, with positions
local L = LAB
local p = L.ploc()
for _, a in ipairs(FindAllOf("Actor") or {}) do
    local cn = L.cls(a)
    if cn:find("CollectorLeviathan") or cn:find("CollectorCurio") then
        local ok, loc = pcall(L.aloc, a)
        if ok and L.dist(p, loc) < 100000 then
            L.out(string.format("CL|%s|(%.0f,%.0f,%.0f)|%.0fm", L.name(a), loc.X, loc.Y, loc.Z, L.dist(p, loc) / 100))
        end
    end
end
