-- property NAMES and TYPES of the nearest actor whose class contains LAB.FINDCLS (default
-- "Curio"), walking its class chain; numbers/bools/names are printed with their value.
-- Read-only, and it never feeds a value to a Conv_Soft* function (see the crashers in README)
local L = LAB
local p = L.ploc()
local want = LAB.FINDCLS or "Curio"
local best, bd
for _, a in ipairs(FindAllOf("Actor") or {}) do
    if L.cls(a):find(want, 1, true) then
        local ok, loc = pcall(L.aloc, a)
        if ok then
            local d = L.dist(p, loc)
            if not bd or d < bd then best, bd = a, d end
        end
    end
end
if not best then L.out("CPROP none") return end
L.out(string.format("CPROP %s d=%.1fm", L.name(best), bd / 100))
local simple = { BoolProperty = true, IntProperty = true, FloatProperty = true, DoubleProperty = true,
                 ByteProperty = true, NameProperty = true, Int64Property = true, UInt32Property = true }
local c = best:GetClass()
local stopAt = LAB.STOPAT or "Actor"
for _ = 1, 10 do
    if not c or not L.try(function() return c:IsValid() end) then break end
    local cname = L.try(function() return c:GetFName():ToString() end) or "?"
    if cname == stopAt then break end
    local rows = {}
    pcall(function()
        c:ForEachProperty(function(prop)
            local pn = L.try(function() return prop:GetFName():ToString() end) or "?"
            local pt = L.try(function() return prop:GetClass():GetFName():ToString() end) or "?"
            local v = ""
            if simple[pt] then
                local okv, val = pcall(function() return best[pn] end)
                if okv then
                    if type(val) == "userdata" then val = L.try(function() return val:ToString() end) or "ud" end
                    v = "=" .. tostring(val)
                end
            elseif pt == "StructProperty" then
                local okv, val = pcall(function() return best[pn] end)
                if okv and type(val) == "userdata" then
                    local x = L.try(function() return val.X end)
                    if type(x) == "number" then
                        v = string.format("=(%.0f,%.0f,%.0f)", x, val.Y or 0, val.Z or 0)
                    end
                end
            end
            rows[#rows + 1] = pn .. ":" .. pt:gsub("Property", "") .. v
        end)
    end)
    L.out("CPROP [" .. cname .. "] " .. table.concat(rows, "  "))
    c = L.try(function() return c:GetSuperStruct() end)
end
