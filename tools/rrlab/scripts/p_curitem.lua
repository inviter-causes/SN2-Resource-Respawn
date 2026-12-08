-- does a Collector Curio have an inventory item type, and what does its asset data say?
local L = LAB
local n = 0
for _, it in ipairs(FindAllOf("UWEItemType") or {}) do
    local nm = L.name(it)
    if nm:lower():find("curio", 1, true) then n = n + 1 L.out("CURITEM itemtype " .. nm) end
end
L.out("CURITEM item types with 'curio' = " .. n)
for _, p in ipairs({ "/Game/Data/ItemType/Resource/DA_CollectorCurio_ItemType.DA_CollectorCurio_ItemType",
                     "/Game/Data/ItemType/DA_CollectorCurio_ItemType.DA_CollectorCurio_ItemType" }) do
    local ok, o = pcall(StaticFindObject, p)
    L.out("CURITEM find " .. p .. " -> " .. tostring(ok and o and L.try(function() return o:IsValid() end)))
end
for _, a in ipairs(FindAllOf("BP_CollectorCurio_C") or {}) do
    local d = L.try(function() return a.UWEAssetData end)
    L.out("CURITEM assetdata " .. tostring(d and L.try(function() return d:GetFullName() end)))
    local okc, comps = pcall(function() return a:K2_GetComponentsByClass(StaticFindObject("/Script/Engine.ActorComponent")) end)
    if okc and comps then
        local names = {}
        for i = 1, #comps do names[#names + 1] = L.try(function() return comps[i]:GetClass():GetFName():ToString() end) or "?" end
        L.out("CURITEM components " .. table.concat(names, ", "))
    end
    break
end
