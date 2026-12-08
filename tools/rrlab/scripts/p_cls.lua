local L = LAB
for _, p in ipairs({ "/Game/Prototyping/BaseBuilding/ScannerStation/BP_ScannerStation", "/Game/Prototyping/BaseBuilding/ScannerStation/BP_ScannerStation.BP_ScannerStation", "/Game/Prototyping/BaseBuilding/ScannerStation/BP_ScannerStation.BP_ScannerStation_C" }) do
    local ok, o = pcall(LoadAsset, p)
    L.out("CLS LoadAsset " .. p .. " ok=" .. tostring(ok) .. " -> " .. tostring(ok and o and L.try(function() return o:GetFullName() end)))
    local s = StaticFindObject(p)
    L.out("CLS Find " .. p .. " -> " .. tostring(s and s:IsValid() and s:GetFullName()))
end
local cdo = FindFirstOf("BP_ScannerStation_C")
L.out("CLS any instance: " .. tostring(cdo and cdo:GetFullName()))
