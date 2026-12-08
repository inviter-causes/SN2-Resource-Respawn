-- functions on the classes of actors matching LAB.FINDCLS near the player, filtered by LAB.FUNCF
local L = LAB
local p = L.ploc()
local seen = {}
for _, a in ipairs(FindAllOf("Actor") or {}) do
    local cn = L.cls(a)
    if cn:find(LAB.FINDCLS) and not seen[cn] then
        local ok, loc = pcall(L.aloc, a)
        if ok and L.dist(p, loc) < (LAB.CNTR or 500) * 100 then
            seen[cn] = true
            local fs = {}
            local c = a:GetClass()
            for _ = 1, 3 do
                if not c or not c:IsValid() then break end
                pcall(function() c:ForEachFunction(function(f)
                    local fn = f:GetFName():ToString()
                    if not LAB.FUNCF or fn:lower():find(LAB.FUNCF) then fs[#fs + 1] = fn end
                end) end)
                c = L.try(function() return c:GetSuperStruct() end)
            end
            L.out(string.format("FN|%s|%.0fm|%s", cn, L.dist(p, loc)/100, table.concat(fs, ",")))
        end
    end
end
