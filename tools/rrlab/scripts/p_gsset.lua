-- set the game's gather state of LAB.WATCHID to LAB.GSVAL
local L = LAB
local s = L.sub()
local n = 0
pcall(function() s.ResourceInstanceGatherStates:ForEach(function(k, v) if L.guidStr(k:get()) == LAB.WATCHID then v:set(LAB.GSVAL) n = n + 1 end end) end)
L.out("GSSET " .. LAB.WATCHID .. " -> " .. tostring(LAB.GSVAL) .. " entries=" .. n)
