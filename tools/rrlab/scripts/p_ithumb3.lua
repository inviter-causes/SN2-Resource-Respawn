local L = LAB
local UEH = require("UEHelpers")
local ksl = UEH.GetKismetSystemLibrary()
local function show(nm)
    local it = StaticFindObject("/Game/Data/ItemType/Resource/" .. nm .. "." .. nm)
    if not it or not it:IsValid() then L.out("THUMB " .. nm .. " not found") return end
    local ok, s = pcall(function() return ksl:Conv_SoftObjectReferenceToString(it.Thumbnail):ToString() end)
    L.out("THUMB " .. nm .. " ok=" .. tostring(ok) .. " " .. tostring(s))
end
show("DA_TarGraphene_ItemType")
show("DA_Titanium_ItemType")
show("DA_Copper_ItemType")
