-- item types whose name contains LAB.ITEM: show the Thumbnail soft pointer
local L = LAB
local n = 0
for _, it in ipairs(FindAllOf("UWEItemType") or {}) do
    local nm = L.name(it)
    if nm:lower():find((LAB.ITEM or "targraphene"):lower(), 1, true) then
        n = n + 1
        local th = L.try(function() return it.Thumbnail end)
        local desc = tostring(th)
        local ok, s = pcall(function() return th:ToString() end)
        local ok2, p = pcall(function() return th.SoftObjectPtr.ObjectID.AssetPath.AssetName:ToString() end)
        local ok3, p3 = pcall(function() return th.ObjectID.AssetPath.AssetName:ToString() end)
        L.out(string.format("ITEM|%s|%s|full=%s|thumb=%s|ToString=%s|a=%s|b=%s", nm, L.try(function() return it:GetFullName() end) or "", "", desc, tostring(ok and s), tostring(ok2 and p), tostring(ok3 and p3)))
    end
end
L.out("ITEM count=" .. n)
