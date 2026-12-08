-- Tow a curio a long way, like a player taking it to a crusher at base (2026-12-09).
-- LAB.TOWSTEP:
--   "pick"  : remember the curio on proxy LAB.CURIDX (nearest first) and that proxy's id
--   "hop"   : move the player LAB.TOWHOP (cm, default {X=5000}) and the curio 4 m in front
--   "ids"   : what the manager knows about the remembered proxy's own id / RR's refill id,
--             and whether the towed curio is still alive
--   "feed"  : put the towed curio into the nearest Resource Crusher's crush box
-- The curio is found again by name each call (never through a proxy's SpawnedActor).
local L = LAB
local UEH = require("UEHelpers")
local ksl = UEH.GetKismetSystemLibrary()
local step = LAB.TOWSTEP or "ids"
local p = L.ploc()
local function i32(v) v = v & 0xFFFFFFFF if v >= 0x80000000 then v = v - 0x100000000 end return v end
local function curioId(g)
    return { A = i32(g.A ~ 0x52524553), B = i32(g.B ~ 0x50415752), C = g.C, D = i32(g.D ~ 0x4E435552) }
end
local function towed()
    for _, c in ipairs(FindAllOf("BP_CollectorCurio_C") or {}) do
        if L.name(c) == LAB.TOWNAME then return c end
    end
end
local m = FindFirstOf("UWEDynamicItemsManager")
local function known(id)
    return tostring(L.try(function() return m.DynamicItemsSave.DynamicItems:Contains(id) end)),
           tostring(L.try(function() return m.ActiveActorsByID:Contains(id) end))
end
if step == "pick" then
    local best
    local list = {}
    for _, a in ipairs(FindAllOf("UWEPlaceableProxy") or {}) do
        local path = L.try(function() return ksl:Conv_SoftClassReferenceToString(a.ActorClass):ToString() end) or ""
        if path:find("CollectorCurio", 1, true) then
            local ok, loc = pcall(L.aloc, a)
            if ok then list[#list + 1] = { a = a, loc = loc, d = L.dist(p, loc) } end
        end
    end
    table.sort(list, function(x, y) return x.d < y.d end)
    best = list[LAB.CURIDX or 1]
    if not best then L.out("TOW no proxy") return end
    for _, c in ipairs(FindAllOf("BP_CollectorCurio_C") or {}) do
        local ok, loc = pcall(L.aloc, c)
        if ok and L.dist(loc, best.loc) < 120 then LAB.TOWNAME = L.name(c) end
    end
    local g = best.a.Guid
    LAB.TOWGUID = { A = g.A, B = g.B, C = g.C, D = g.D }
    LAB.TOWSPOT = best.loc
    L.out("TOW picked " .. tostring(LAB.TOWNAME) .. " proxy " .. L.guidStr(LAB.TOWGUID))
elseif step == "hop" then
    local c = towed()
    if not c then L.out("TOW curio gone") return end
    local h = LAB.TOWHOP or { X = 5000, Y = 0, Z = 0 }
    local dest = { X = p.X + h.X, Y = p.Y + h.Y, Z = p.Z + h.Z }
    L.pc().Pawn:K2_SetActorLocation(dest, false, {}, true)
    c:K2_SetActorLocation({ X = dest.X + 400, Y = dest.Y, Z = dest.Z }, false, {}, true)
    L.out(string.format("TOW hop to (%.0f,%.0f,%.0f), %.0fm from the spot", dest.X, dest.Y, dest.Z, L.dist(dest, LAB.TOWSPOT) / 100))
elseif step == "ids" then
    local os_, oa = known(LAB.TOWGUID)
    local rs, ra = known(curioId(LAB.TOWGUID))
    local c = towed()
    local cl = c and L.try(L.aloc, c)
    L.out(string.format("TOW own(saved=%s active=%s) refill(saved=%s active=%s) curio=%s%s player %.0fm from spot; manager saved=%s active=%s",
        os_, oa, rs, ra, tostring(c and LAB.TOWNAME),
        cl and string.format(" at (%.0f,%.0f,%.0f)", cl.X, cl.Y, cl.Z) or "",
        L.dist(p, LAB.TOWSPOT) / 100,
        tostring(L.try(function() return m:GetNumSaved() end)), tostring(L.try(function() return m:GetNumActive() end))))
elseif step == "feed" then
    local c = towed()
    local cr = FindFirstOf("BP_ResourceCrusher_C")
    local best, bd
    for _, a in ipairs(FindAllOf("BP_ResourceCrusher_C") or {}) do
        local ok, loc = pcall(L.aloc, a)
        if ok then local d = L.dist(p, loc) if not bd or d < bd then best, bd = a, d end end
    end
    cr = best
    if not (c and L.valid(cr)) then L.out("TOW feed: curio=" .. tostring(c) .. " crusher=" .. tostring(cr)) return end
    local box = cr.CrushCollisionBox:K2_GetComponentLocation()
    c:K2_SetActorLocation({ X = box.X, Y = box.Y, Z = box.Z }, false, {}, true)
    L.out(string.format("TOW fed %s into %s (%.0fm away)", LAB.TOWNAME, L.name(cr), bd / 100))
end
