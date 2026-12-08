local L = LAB
local UEH = require("UEHelpers")
local ksl = UEH.GetKismetSystemLibrary()
local it = StaticFindObject("/Game/Data/ItemType/Resource/DA_TarGraphene_ItemType.DA_TarGraphene_ItemType")
local target = "/Game/Utility/Editor/IconBaker/IconTextures/IconBaker_Resources/T_Resource_Placeholder_TarGraphene_Loose_Icon.T_Resource_Placeholder_TarGraphene_Loose_Icon"
local tex = LoadAsset(target)   -- make sure it is loaded
L.out("SET tex loaded " .. tostring(tex and tex:IsValid()))
local ok, err = pcall(function()
    local sp = ksl:MakeSoftObjectPath(target)
    local ref = ksl:Conv_SoftObjPathToSoftObjRef(sp)
    L.out("SET ref " .. tostring(ref) .. " str=" .. tostring(L.try(function() return ksl:Conv_SoftObjectReferenceToString(ref):ToString() end)))
    it.Thumbnail = ref
end)
L.out("SET assign ok=" .. tostring(ok) .. " " .. tostring(err))
L.out("SET now " .. tostring(L.try(function() return ksl:Conv_SoftObjectReferenceToString(it.Thumbnail):ToString() end)))
