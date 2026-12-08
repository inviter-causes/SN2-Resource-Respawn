local L = LAB
local it = StaticFindObject("/Game/Data/ItemType/Resource/DA_TarGraphene_ItemType.DA_TarGraphene_ItemType")
local th = it.Thumbnail
local mt = getmetatable(th)
local keys = {}
if mt then
    for k, v in pairs(mt) do keys[#keys+1] = tostring(k) end
    local idx = mt.__index
    if type(idx) == "table" then for k in pairs(idx) do keys[#keys+1] = "idx." .. tostring(k) end end
end
L.out("MT " .. table.concat(keys, ","))
for _, f in ipairs({"get","Get","LoadSynchronous","ToSoftObjectPath","GetAssetPathName","ToString","IsValid","IsNull","GetLongPackageName"}) do
    local ok, v = pcall(function() return th[f](th) end)
    L.out("try " .. f .. " ok=" .. tostring(ok) .. " v=" .. tostring(v) .. (ok and v and type(v)=="userdata" and (" name=" .. tostring(L.try(function() return v:GetFullName() end))) or ""))
end
