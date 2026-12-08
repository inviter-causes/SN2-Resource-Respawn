-- can the gather record be written through a direct TMap Find (no walk)? Takes one gathered
-- entry, sets it to 0 via Find(key):set(0), reads it back two ways, then puts the 1 back
local L = LAB
local m = FindFirstOf("UWEWorldPopSubsystem").ResourceInstanceGatherStates
local key
m:ForEach(function(k, v)
    if v:get() ~= 0 then local g = k:get(); key = { A = g.A, B = g.B, C = g.C, D = g.D } return true end
end)
if not key then L.out("GSFIND no gathered entry") return end
local function viaWalk()
    local r
    m:ForEach(function(k, v)
        local g = k:get()
        if g.A == key.A and g.B == key.B and g.C == key.C and g.D == key.D then r = v:get() return true end
    end)
    return r
end
L.out("GSFIND before: find=" .. tostring(m:Find(key):get()) .. " walk=" .. tostring(viaWalk()))
local t0 = os.clock()
local p = m:Find(key)
p:set(0)
local dt = (os.clock() - t0) * 1000
L.out(string.format("GSFIND after set(0): find=%s walk=%s (%.3f ms)", tostring(m:Find(key):get()), tostring(viaWalk()), dt))
m:Find(key):set(1)
L.out("GSFIND restored: find=" .. tostring(m:Find(key):get()) .. " walk=" .. tostring(viaWalk()))
local t1 = os.clock()
for i = 1, 1000 do local q = m:Find(key) end
L.out(string.format("GSFIND 1000x Find=%.2f ms", (os.clock() - t1) * 1000))
local okN, n = pcall(function() return m:Find({ A = 9, B = 9, C = 9, D = 9 }) end)
L.out("GSFIND Find(missing) ok=" .. tostring(okN) .. " -> " .. tostring(n))
