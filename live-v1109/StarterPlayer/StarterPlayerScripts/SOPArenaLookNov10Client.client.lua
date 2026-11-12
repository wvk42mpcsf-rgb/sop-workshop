-- SOPArenaLookNov10Client (assistant, Nov 10 2026). Client half of SOPArenaLookNov10 (see that server script for the why).
-- Sets the water look on each screen (the place file's Terrain water values are what a screen starts with).
--   ArenaLookNov10 + ArenaLookNov10b on (v2, the owner 9:28 PM "a nice colorful blue but not too turquoise"):
--       WaterColor 30,124,200, T .3, R .3, plus the sea-stack rock colours. The place file carries these same v2 values.
--   only ArenaLookNov10 on (v1011): 16,72,122, T .2, R .25.
--   ArenaLookNov10 off (v1006): the v1006 place-file values 10,126,150, T .27, R .4 are put back.
-- LOOKS ONLY: the rise, the kill plane and drowning are untouched; WaterRiseSurface and SOPFloodSkirt copy Terrain.WaterColor, so
-- the flood follows. Settings "Low Detail" still turns reflections off (this only sets reflectance if it is above 0).
local RS = game:GetService("ReplicatedStorage")
local Terrain = workspace:WaitForChild("Terrain")
local sw = RS:WaitForChild("ArenaLookNov10", 15)
local on1 = (sw and sw:IsA("BoolValue") and sw.Value) == true
local sw2 = on1 and RS:WaitForChild("ArenaLookNov10b", 5) or nil
local on2 = on1 and (sw2 and sw2:IsA("BoolValue") and sw2.Value) == true
local COLOR, TRANSP, REFL
if on2 then
	COLOR, TRANSP, REFL = Color3.fromRGB(30, 124, 200), 0.3, 0.3
elseif on1 then
	COLOR, TRANSP, REFL = Color3.fromRGB(16, 72, 122), 0.2, 0.25
else
	COLOR, TRANSP, REFL = Color3.fromRGB(10, 126, 150), 0.27, 0.4
end
pcall(function()
	Terrain.WaterColor = COLOR
	Terrain.WaterTransparency = TRANSP
	if Terrain.WaterReflectance > 0 then Terrain.WaterReflectance = REFL end
end)
if on2 then
	pcall(function()
		Terrain:SetMaterialColor(Enum.Material.Limestone, Color3.fromRGB(226, 204, 170))
		Terrain:SetMaterialColor(Enum.Material.Sandstone, Color3.fromRGB(206, 150, 108))
		Terrain:SetMaterialColor(Enum.Material.Rock, Color3.fromRGB(132, 120, 110))
	end)
end
if not on1 then return end
-- keep the colour if anything resets it later on this screen (colour only; reflectance belongs to Settings)
Terrain:GetPropertyChangedSignal("WaterColor"):Connect(function()
	if Terrain.WaterColor ~= COLOR then Terrain.WaterColor = COLOR end
end)
