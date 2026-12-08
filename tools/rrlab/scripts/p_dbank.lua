-- print text-like properties of an asset (LAB.ASSET) and the property names of an actor class's instance
local L = LAB
local o = LoadAsset(LAB.ASSET)
if not o or not o:IsValid() then L.out("DB load failed " .. LAB.ASSET) return end
local cls = o:GetClass()
local names = {}
local c = cls
for _ = 1, 4 do
    if not c or not c:IsValid() then break end
    pcall(function()
        c:ForEachProperty(function(prop)
            local nm = prop:GetFName():ToString()
            local v = L.try(function() return o[nm] end)
            local s
            if type(v) == "userdata" then s = L.try(function() return v:ToString() end) end
            names[#names + 1] = nm .. "=" .. tostring(s or (type(v) ~= "userdata" and v) or "?")
        end)
    end)
    c = L.try(function() return c:GetSuperStruct() end)
end
for i = 1, #names, 4 do L.out("DB " .. table.concat(names, " | ", i, math.min(i + 3, #names))) end
