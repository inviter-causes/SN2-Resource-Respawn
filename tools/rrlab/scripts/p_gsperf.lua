-- how big the game's gather record (ResourceInstanceGatherStates) is, how long a full ForEach
-- walk takes (the 2.2.2 markStanding way), and whether a direct TMap lookup (Find / Contains
-- with a Lua table as the FGuid key) works on UE4SS 4.0.0
local L = LAB
local s = FindFirstOf("UWEWorldPopSubsystem")
if not s or not s:IsValid() then L.out("GSPERF no subsystem") return end
local m = s.ResourceInstanceGatherStates
local n, gathered, sample = 0, 0, nil
local t0 = os.clock()
m:ForEach(function(k, v)
    n = n + 1
    if v:get() ~= 0 then gathered = gathered + 1 end
    if not sample or (n == 37) then local g = k:get(); sample = { A = g.A, B = g.B, C = g.C, D = g.D } end
end)
local t1 = os.clock()
L.out(string.format("GSPERF entries=%d gathered=%d countwalk=%.1f ms", n, gathered, (t1 - t0) * 1000))
-- the 2.2.2 walk: k:get() + compare on every entry, for an id that is not there (worst case)
local miss = { A = 1, B = 2, C = 3, D = 4 }
local t2 = os.clock()
local hit = false
m:ForEach(function(k, v)
    local g = k:get()
    if g.A == miss.A and g.B == miss.B and g.C == miss.C and g.D == miss.D then hit = true return true end
end)
local t3 = os.clock()
L.out(string.format("GSPERF fullwalk (2.2.2 markStanding, miss)=%.1f ms", (t3 - t2) * 1000))
if sample then
    for _, nm in ipairs({ "Find", "Contains" }) do
        local ok, r = pcall(function() return m[nm](m, sample) end)
        local rs = tostring(r)
        if ok and type(r) == "userdata" then
            local ok2, v = pcall(function() return r:get() end)
            rs = rs .. " get=" .. tostring(ok2 and v or v)
        end
        L.out("GSPERF " .. nm .. "(sample) ok=" .. tostring(ok) .. " -> " .. rs)
    end
    local ok, r = pcall(function() return m:Contains(miss) end)
    L.out("GSPERF Contains(miss) ok=" .. tostring(ok) .. " -> " .. tostring(r))
    local t4 = os.clock()
    for i = 1, 100 do pcall(function() return m:Find(sample) end) end
    L.out(string.format("GSPERF 100x Find=%.2f ms", (os.clock() - t4) * 1000))
end
