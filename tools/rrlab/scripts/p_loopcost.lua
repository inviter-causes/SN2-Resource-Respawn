-- where RR's per-scan loop time goes: FindAllOf, then a bare loop, pcall per node,
-- GetAddress, GetAddress through pcall, and a distance check, over every resource actor
local L = LAB
local function ms(t) return string.format("%.1f", (os.clock() - t) * 1000) end
local t = os.clock()
local nodes = FindAllOf("UWEWorldPopResourceBaseActor") or {}
L.out("LOOPCOST nodes=" .. #nodes .. " FindAllOf=" .. ms(t))
t = os.clock(); local c = 0
for _, a in ipairs(nodes) do c = c + 1 end
L.out("LOOPCOST bare loop=" .. ms(t))
t = os.clock()
for _, a in ipairs(nodes) do pcall(function() end) end
L.out("LOOPCOST pcall(closure) per node=" .. ms(t))
local noop = function(a) end
t = os.clock()
for _, a in ipairs(nodes) do pcall(noop, a) end
L.out("LOOPCOST pcall(fn,a) per node=" .. ms(t))
t = os.clock()
for _, a in ipairs(nodes) do local x = a:GetAddress() end
L.out("LOOPCOST GetAddress=" .. ms(t))
local function ga(a) return a:GetAddress() end
t = os.clock()
for _, a in ipairs(nodes) do local ok, x = pcall(ga, a) end
L.out("LOOPCOST pcall(GetAddress)=" .. ms(t))
t = os.clock()
for _, a in ipairs(nodes) do local ok, x = pcall(ga, a); ok, x = pcall(ga, a) end
L.out("LOOPCOST 2x pcall(GetAddress)=" .. ms(t))
local addrs = {}
for i, a in ipairs(nodes) do addrs[i] = a:GetAddress() end
t = os.clock()
for i, a in ipairs(nodes) do local same = (a:GetAddress() == addrs[i]) end
L.out("LOOPCOST GetAddress+compare=" .. ms(t))
t = os.clock()
for _, a in ipairs(nodes) do local ok = pcall(function() return a:IsValid() end) end
L.out("LOOPCOST pcall IsValid=" .. ms(t))
