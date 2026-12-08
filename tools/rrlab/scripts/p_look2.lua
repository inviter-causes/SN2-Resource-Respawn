-- turn the camera to face the nearest standing resource actor whose class contains LAB.AIMCLS (within 30m)
local L = LAB
local pc = L.pc()
local cam = L.try(function() return pc.PlayerCameraManager:GetCameraLocation() end)
local p = cam and { X = cam.X, Y = cam.Y, Z = cam.Z } or L.ploc()
local best, bd
for _, a in ipairs(FindAllOf(LAB.LOOKBASE or "UWEWorldPopResourceBaseActor") or {}) do
    if L.cls(a):find(LAB.AIMCLS or "ResourceNode") then
        local ok, loc = pcall(L.aloc, a)
        if ok and not L.try(function() return a.bHasBeenGathered end) then
            local d = L.dist(p, loc)
            if d < 3000 and (not bd or d < bd) then best, bd = { a = a, loc = loc }, d end
        end
    end
end
if not best then L.out("nothing to look at"); return end
local dx, dy, dz = best.loc.X - p.X, best.loc.Y - p.Y, best.loc.Z + (LAB.AIMZ or 0) - p.Z
local yaw = math.deg(math.atan(dy, dx))
local pitch = math.deg(math.atan(dz, math.sqrt(dx * dx + dy * dy)))
pc:SetControlRotation({ Pitch = pitch, Yaw = yaw, Roll = 0 })
LAB.TARGET_ID = L.guidStr(best.a.ResourceId)
L.out(string.format("looking at %s id=%s d=%.1fm (cam %s) at (%.0f,%.0f,%.0f) yaw=%.0f pitch=%.0f", L.cls(best.a), LAB.TARGET_ID, bd / 100, cam and "ok" or "pawn", best.loc.X, best.loc.Y, best.loc.Z, yaw, pitch))
