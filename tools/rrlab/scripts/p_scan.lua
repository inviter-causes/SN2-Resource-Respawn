-- spawn (once) a scanner station near the player, set its filter to LAB.SCANF, UpdatePoints, report whether LAB.WATCHID is in its ResourceBuffer
local L = LAB
local UEH = require("UEHelpers")
local st = LAB.STATION
if not (st and L.valid(st)) then
    st = FindFirstOf("SN2BaseScannerStation")
    if not (st and L.valid(st)) then
        local path = "/Game/Prototyping/BaseBuilding/ScannerStation/BP_ScannerStation.BP_ScannerStation_C"
        local cls = StaticFindObject(path)
        if not (cls and cls:IsValid()) then LoadAsset("/Game/Prototyping/BaseBuilding/ScannerStation/BP_ScannerStation") cls = StaticFindObject(path) end
        if not (cls and cls:IsValid()) then L.out("SCAN no class") return end
        local gs = UEH.GetGameplayStatics(); local kml = UEH.GetKismetMathLibrary(); local wco = UEH.GetWorldContextObject()
        local p = L.ploc()
        local xf = kml:MakeTransform({ X = p.X + 300, Y = p.Y, Z = p.Z }, { Pitch = 0, Yaw = 0, Roll = 0 }, { X = 1, Y = 1, Z = 1 })
        local a = gs:BeginDeferredActorSpawnFromClass(wco, cls, xf, 1, nil, 0)
        gs:FinishSpawningActor(a, xf, 0)
        st = a
        L.out("SCAN spawned station " .. L.name(st))
    end
    LAB.STATION = st
end
local filt
for _, f in ipairs(FindAllOf("SN2BaseScannerStationFilterDataAsset") or {}) do
    if L.name(f):find(LAB.SCANF) then filt = f end
end
if not filt then L.out("SCAN no filter " .. LAB.SCANF) return end
st.ActiveFilter = filt
local ok, err = pcall(function() st:UpdatePoints() end)
L.out("SCAN UpdatePoints ok=" .. tostring(ok) .. " " .. tostring(err) .. " filter=" .. L.name(st.ActiveFilter))
local n, hit = 0, false
pcall(function() st.ResourceBuffer:ForEach(function(i, e)
    n = n + 1
    local id = L.guidStr(e:get().ResourceGUID)
    if id == LAB.WATCHID then hit = true end
end) end)
L.out("SCAN buffer=" .. n .. " watched spot in it: " .. tostring(hit) .. " active points=" .. tostring(L.try(function() return st.ActivePoints:GetArrayNum() end)) .. " powered=" .. tostring(L.try(function() return st.PoweredApplianceComponent:IsPowered() end)))
