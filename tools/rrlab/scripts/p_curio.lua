-- every actor whose class name contains LAB.FINDCLS (default "Curio") within LAB.CNTR m: class chain + key props
local L = LAB
local p = L.ploc()
local want = LAB.FINDCLS or "Curio"
local n = 0
local function chain(a)
    local out, c = {}, L.try(function() return a:GetClass() end)
    for _ = 1, 8 do
        if not c then break end
        out[#out + 1] = L.try(function() return c:GetFName():ToString() end) or "?"
        c = L.try(function() return c:GetSuperStruct() end)
        if c and not L.try(function() return c:IsValid() end) then break end
    end
    return table.concat(out, " < ")
end
for _, a in ipairs(FindAllOf("Actor") or {}) do
    local cn = L.cls(a)
    if cn:find(want) then
        local ok, loc = pcall(L.aloc, a)
        if ok and p and L.dist(p, loc) < (LAB.CNTR or 300) * 100 then
            n = n + 1
            if n <= 12 then
                L.out(string.format("CUR|%s|(%.0f,%.0f,%.0f)|%.1fm|%s|hidden=%s|gathered=%s|rid=%s", L.name(a), loc.X, loc.Y, loc.Z, L.dist(p, loc)/100,
                    chain(a), tostring(L.try(function() return a.bHidden end)), tostring(L.try(function() return a.bHasBeenGathered end)),
                    tostring(L.try(function() return L.guidStr(a.ResourceId) end))))
            end
        end
    end
end
L.out("CUR count=" .. n)
