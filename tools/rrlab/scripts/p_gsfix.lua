-- give the actor at LAB.SPOT (class LAB.AIMCLS) the id LAB.WATCHID and set the game's gather state of that id to 0
local L = LAB
local s = L.sub()
local function parse(str) local a,b,c,d = str:match("(%x+)-(%x+)-(%x+)-(%x+)") local function s32(h) local n = tonumber(h,16) if n >= 2^31 then n = n - 2^32 end return n end return s32(a),s32(b),s32(c),s32(d) end
local A,B,C,D = parse(LAB.WATCHID)
for _, a in ipairs(FindAllOf("UWEWorldPopResourceBaseActor") or {}) do
    if L.cls(a):find(LAB.AIMCLS) then
        local ok, loc = pcall(L.aloc, a)
        if ok and L.dist(LAB.SPOT, loc) < 100 and not L.try(function() return a.bHasBeenGathered end) then
            local g = a.ResourceId
            g.A, g.B, g.C, g.D = A, B, C, D
            L.out("FIX actor id now " .. L.guidStr(a.ResourceId))
        end
    end
end
local set = 0
local ok, err = pcall(function() s.ResourceInstanceGatherStates:ForEach(function(k, v) if L.guidStr(k:get()) == LAB.WATCHID then v:set(0) set = set + 1 end end) end)
L.out("FIX gs set " .. set .. " ok=" .. tostring(ok) .. " " .. tostring(err))
