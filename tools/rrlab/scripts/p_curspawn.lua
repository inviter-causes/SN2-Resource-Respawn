-- refill a spent curio proxy through the game's dynamic items manager, with an id derived
-- from the proxy's id. LAB.CURSP:
--   "spawn"  : for the nearest spent curio proxy (bShouldSpawnActorOnBeginPlay == false),
--              SpawnActorAndRegisterWithGuid(class, proxy transform, derived id)
--   "check"  : is the derived id of every curio proxy known to the manager (saved / active)?
--   "destroy": K2_DestroyActor on the live curio standing on the nearest proxy's spot
-- Never touches a proxy's SpawnedActor pointer (see README crashers).
local L = LAB
local UEH = require("UEHelpers")
local ksl = UEH.GetKismetSystemLibrary()
local p = L.ploc()
local mode = LAB.CURSP or "check"
local function i32(v) v = v & 0xFFFFFFFF if v >= 0x80000000 then v = v - 0x100000000 end return v end
local function derive(g)
    return { A = i32(g.A ~ 0x52524553), B = i32(g.B ~ 0x50415752), C = g.C, D = i32(g.D ~ 0x4E435552) }
end
local proxies = {}
for _, a in ipairs(FindAllOf("UWEPlaceableProxy") or {}) do
    local path = L.try(function() return ksl:Conv_SoftClassReferenceToString(a.ActorClass):ToString() end) or ""
    if path:find("CollectorCurio", 1, true) then
        local ok, loc = pcall(L.aloc, a)
        if ok then proxies[#proxies + 1] = { a = a, loc = loc, d = L.dist(p, loc), path = path } end
    end
end
table.sort(proxies, function(x, y) return x.d < y.d end)
local m = FindFirstOf("UWEDynamicItemsManager")
local function known(g)
    local inSave = L.try(function() return m.DynamicItemsSave.DynamicItems:Contains(g) end)
    local active = L.try(function() return m.ActiveActorsByID:Contains(g) end)
    return inSave, active
end
if mode == "check" then
    for i, e in ipairs(proxies) do
        local g = e.a.Guid
        local d = derive({ A = g.A, B = g.B, C = g.C, D = g.D })
        local s, a = known(d)
        L.out(string.format("CURSP proxy%d spent=%s derived inSave=%s active=%s",
            i, tostring(not e.a.bShouldSpawnActorOnBeginPlay), tostring(s), tostring(a)))
    end
    L.out("CURSP saved=" .. tostring(L.try(function() return m:GetNumSaved() end)) .. " active=" .. tostring(L.try(function() return m:GetNumActive() end)))
elseif mode == "spawn" then
    local e
    for _, x in ipairs(proxies) do if x.a.bShouldSpawnActorOnBeginPlay == false then e = x break end end
    if not e then L.out("CURSP no spent proxy") return end
    local cls = StaticFindObject(e.path)
    if not cls or not cls:IsValid() then cls = LoadAsset(e.path) end
    L.out("CURSP class " .. e.path .. " valid=" .. tostring(cls and cls:IsValid()))
    local r = e.a:K2_GetActorRotation()
    local kml = UEH.GetKismetMathLibrary()
    local t = kml:MakeTransform({ X = e.loc.X, Y = e.loc.Y, Z = e.loc.Z }, r, { X = 1, Y = 1, Z = 1 })
    local g = e.a.Guid
    local d = derive({ A = g.A, B = g.B, C = g.C, D = g.D })
    local ok, act = pcall(function() return m:SpawnActorAndRegisterWithGuid(cls, t, d) end)
    L.out("CURSP spawn ok=" .. tostring(ok) .. " -> " .. tostring(ok and act and L.try(function() return L.name(act) end) or act))
    local s, a = known(d)
    L.out("CURSP derived id inSave=" .. tostring(s) .. " active=" .. tostring(a))
elseif mode == "destroy" then
    local e = proxies[1]
    for _, a in ipairs(FindAllOf("BP_CollectorCurio_C") or {}) do
        local ok, loc = pcall(L.aloc, a)
        if ok and L.dist(loc, e.loc) < 300 then
            L.out("CURSP destroying " .. L.name(a))
            a:K2_DestroyActor()
            return
        end
    end
    L.out("CURSP nothing on the nearest proxy's spot")
end
