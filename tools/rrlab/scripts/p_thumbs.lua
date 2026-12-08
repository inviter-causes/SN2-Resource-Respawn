-- every loaded item type's Thumbnail path (read-only), one line each
local L = LAB
local ksl = require("UEHelpers").GetKismetSystemLibrary()
local n = 0
for _, it in ipairs(FindAllOf("UWEItemType") or {}) do
    local path = L.try(function() return ksl:Conv_SoftObjectReferenceToString(it.Thumbnail):ToString() end)
    n = n + 1
    L.out("TH|" .. L.name(it) .. "|" .. tostring(path))
end
L.out("TH count=" .. n)
