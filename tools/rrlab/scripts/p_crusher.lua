-- Resource Crusher research (2026-12-09). LAB.CRUSH:
--   "find"  : loaded classes / actors whose name contains "Crusher" or "Crushable"
--   "spawn" : spawn LAB.CRUSHCLS (a full class path) 6 m in front of the player, once
--   "list"  : crushers in the world with position and distance
local L = LAB
local UEH = require("UEHelpers")
local mode = LAB.CRUSH or "find"
local p = L.ploc()
if mode == "find" then
    local n = 0
    for _, kind in ipairs({ "BlueprintGeneratedClass", "Class" }) do
        for _, c in ipairs(FindAllOf(kind) or {}) do
            local full = L.try(function() return c:GetFullName() end) or ""
            if full:find("Crush", 1, true) then
                n = n + 1
                if n <= 40 then L.out("CRUSH class " .. full) end
            end
        end
    end
    for _, kind in ipairs({ "Actor" }) do
        for _, a in ipairs(FindAllOf(kind) or {}) do
            local cn = L.cls(a)
            if cn:find("Crush", 1, true) then
                local ok, loc = pcall(L.aloc, a)
                L.out(string.format("CRUSH actor %s %s %s", L.name(a), cn,
                    ok and string.format("(%.0f,%.0f,%.0f) %.0fm", loc.X, loc.Y, loc.Z, L.dist(p, loc) / 100) or "?"))
            end
        end
    end
    L.out("CRUSH classes matched " .. n)
elseif mode == "spawn" then
    local path = LAB.CRUSHCLS
    local cls = StaticFindObject(path)
    if not L.valid(cls) then
        pcall(LoadAsset, path)
        cls = StaticFindObject(path)
    end
    if not L.valid(cls) then L.out("CRUSH no class " .. tostring(path)) return end
    local gs = UEH.GetGameplayStatics(); local kml = UEH.GetKismetMathLibrary(); local wco = UEH.GetWorldContextObject()
    local off = LAB.CRUSHOFF or { X = 600, Y = 0, Z = 0 }
    local xf = kml:MakeTransform({ X = p.X + off.X, Y = p.Y + off.Y, Z = p.Z + off.Z }, { Pitch = 0, Yaw = 0, Roll = 0 }, { X = 1, Y = 1, Z = 1 })
    local a = gs:BeginDeferredActorSpawnFromClass(wco, cls, xf, 1, nil, 0)
    gs:FinishSpawningActor(a, xf, 0)
    LAB.CRUSHER = a
    L.out("CRUSH spawned " .. L.name(a) .. " valid=" .. tostring(L.valid(a)))
else
    for _, a in ipairs(FindAllOf("Actor") or {}) do
        local cn = L.cls(a)
        if cn:find("Crusher", 1, true) then
            local ok, loc = pcall(L.aloc, a)
            L.out(string.format("CRUSH %s %s", L.name(a), ok and string.format("(%.0f,%.0f,%.0f) %.0fm", loc.X, loc.Y, loc.Z, L.dist(p, loc) / 100) or "?"))
        end
    end
end
