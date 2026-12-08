-- Real Resource Crusher test for Collector Curios (2026-12-09). LAB.CRUSHSTEP:
--   "state" : each curio proxy near the player: armed flag, curio on its spot, and whether
--             the manager knows the proxy's own id / RR's refill id (saved list, active list)
--   "feed"  : move the curio of proxy LAB.CURIDX (1 = nearest) into the nearest Resource
--             Crusher's crush box, then report the crusher's state
--   "crusher": the crusher's state only
-- Never reads a proxy's SpawnedActor (freed-pointer crasher); curios are found by position.
local L = LAB
local UEH = require("UEHelpers")
local ksl = UEH.GetKismetSystemLibrary()
local p = L.ploc()
local step = LAB.CRUSHSTEP or "state"
local function i32(v) v = v & 0xFFFFFFFF if v >= 0x80000000 then v = v - 0x100000000 end return v end
local function curioId(g)
    return { A = i32(g.A ~ 0x52524553), B = i32(g.B ~ 0x50415752), C = g.C, D = i32(g.D ~ 0x4E435552) }
end
local m = FindFirstOf("UWEDynamicItemsManager")
local function known(id)
    local s = L.try(function() return m.DynamicItemsSave.DynamicItems:Contains(id) end)
    local a = L.try(function() return m.ActiveActorsByID:Contains(id) end)
    return tostring(s), tostring(a)
end
local proxies = {}
for _, a in ipairs(FindAllOf("UWEPlaceableProxy") or {}) do
    local path = L.try(function() return ksl:Conv_SoftClassReferenceToString(a.ActorClass):ToString() end) or ""
    if path:find("CollectorCurio", 1, true) then
        local ok, loc = pcall(L.aloc, a)
        if ok then proxies[#proxies + 1] = { a = a, loc = loc, d = L.dist(p, loc) } end
    end
end
table.sort(proxies, function(x, y) return x.d < y.d end)
local curios = {}
for _, c in ipairs(FindAllOf("BP_CollectorCurio_C") or {}) do
    local ok, loc = pcall(L.aloc, c)
    if ok then curios[#curios + 1] = { a = c, loc = loc } end
end
local function curioAt(loc, r)
    for _, c in ipairs(curios) do if L.dist(loc, c.loc) < (r or 120) then return c end end
end
local crusher = FindFirstOf("BP_ResourceCrusher_C")
-- Properties only: calling SN2ResourceCrusher functions from Lua (IsPowered, IsCrushing,
-- GetCrusherState, ...) crashed the game in UE4SS (2026-12-09 00:32, access violation).
local function crusherState()
    if not L.valid(crusher) then L.out("CRUSHT no crusher") return end
    L.out(string.format("CRUSHT crusher elapsed=%s duration=%s produced=%s paused=%s active=%s",
        tostring(L.try(function() return crusher.CrushElapsedTime end)),
        tostring(L.try(function() return crusher.CrushDuration end)),
        tostring(L.try(function() return crusher.OutputItemsProduced end)),
        tostring(L.try(function() return crusher.bManualPaused end)),
        tostring(L.try(function() local d = crusher.ActiveCrushableData
            if not L.valid(d) then return "none" end return L.name(d) end))))
end
if step == "state" then
    for i, e in ipairs(proxies) do
        local g = e.a.Guid
        local gid = { A = g.A, B = g.B, C = g.C, D = g.D }
        local os_, oa = known(gid)
        local rs, ra = known(curioId(gid))
        local c = curioAt(e.loc)
        L.out(string.format("CRUSHT proxy%d %s %.0fm armed=%s onSpot=%s own(saved=%s active=%s) refill(saved=%s active=%s)",
            i, L.guidStr(gid):sub(1, 8), e.d / 100, tostring(L.try(function() return e.a.bShouldSpawnActorOnBeginPlay end)),
            tostring(c and L.name(c.a)), os_, oa, rs, ra))
    end
    for _, c in ipairs(curios) do
        if L.dist(p, c.loc) < 30000 then
            L.out(string.format("CRUSHT curio %s (%.0f,%.0f,%.0f) %.0fm", L.name(c.a), c.loc.X, c.loc.Y, c.loc.Z, L.dist(p, c.loc) / 100))
        end
    end
    L.out("CRUSHT manager saved=" .. tostring(L.try(function() return m:GetNumSaved() end))
        .. " active=" .. tostring(L.try(function() return m:GetNumActive() end)))
    crusherState()
elseif step == "feed" then
    local e = proxies[LAB.CURIDX or 1]
    local c = e and curioAt(e.loc, LAB.CURR or 120)
    if not c then L.out("CRUSHT no curio on proxy " .. tostring(LAB.CURIDX or 1)) return end
    if not L.valid(crusher) then L.out("CRUSHT no crusher") return end
    local box = crusher.CrushCollisionBox:K2_GetComponentLocation()
    local ok, err = pcall(function() c.a:K2_SetActorLocation({ X = box.X, Y = box.Y, Z = box.Z + (LAB.FEEDZ or 0) }, false, {}, true) end)
    L.out(string.format("CRUSHT fed %s into the crush box (%.0f,%.0f,%.0f) ok=%s %s", L.name(c.a), box.X, box.Y, box.Z, tostring(ok), tostring(err or "")))
    crusherState()
else
    crusherState()
end
