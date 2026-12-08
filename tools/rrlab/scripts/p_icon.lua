-- export a texture to PNG: direct ExportTexture2D, then via a render target + canvas
local L = LAB
local UEH = require("UEHelpers")
local path = "/Game/Utility/Editor/IconBaker/IconTextures/IconBaker_Resources/T_Resource_Placeholder_TarGraphene_Loose_Icon.T_Resource_Placeholder_TarGraphene_Loose_Icon"
local tex = L.try(function() return LoadAsset(path) end)
if not tex or not tex:IsValid() then L.out("ICON load failed") return end
L.out("ICON loaded " .. L.name(tex) .. " size " .. tostring(L.try(function() return tex:Blueprint_GetSizeX() end)) .. "x" .. tostring(L.try(function() return tex:Blueprint_GetSizeY() end)))
local krl = StaticFindObject("/Script/Engine.Default__KismetRenderingLibrary")
local wco = UEH.GetWorldContextObject()
local dir = LAB.OUTDIR or (os.getenv("TEMP") or "."):gsub("\\", "/")
local ok, err = pcall(function() krl:ExportTexture2D(wco, tex, dir, "tg_placeholder_direct.png") end)
L.out("ICON direct export ok=" .. tostring(ok) .. " " .. tostring(err))
local ok2, err2 = pcall(function()
    local rt = krl:CreateRenderTarget2D(wco, 256, 256, 2, {R=0,G=0,B=0,A=0}, false, false)
    local canvas, size, ctx = {}, {}, {}
    local c = krl:BeginDrawCanvasToRenderTarget(wco, rt, canvas, size, ctx)
    canvas = canvas.Canvas or c
    L.out("ICON canvas " .. tostring(canvas))
    canvas:K2_DrawTexture(tex, {X=0,Y=0}, {X=256,Y=256}, {X=0,Y=0}, {X=1,Y=1}, {R=1,G=1,B=1,A=1}, 0, 0, {X=0.5,Y=0.5})
    krl:EndDrawCanvasToRenderTarget(wco, ctx)
    krl:ExportRenderTarget(wco, rt, dir, "tg_placeholder_rt.png")
end)
L.out("ICON rt export ok=" .. tostring(ok2) .. " " .. tostring(err2))
