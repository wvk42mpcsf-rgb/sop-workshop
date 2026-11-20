-- SOPSeaRing (assistant, Nov 9 2026). the owner 7:31 PM Nov 8: "the decorations in the ocean are too damn close + there's like no fog
-- and the items location, I can see a split in the water surface".
-- LOOKS ONLY. The static sea WaterTerrain makes at server start is 880 x 880 (it ends 440 studs from the centre), and the ocean
-- decor hung past that edge, so you could see the water surface stop under the decor: that was the split. The decor now sits
-- farther out, so this script widens the SAME static sea (plain terrain water, surface y 0, 80 deep, the same grid) out to
-- 1280 x 1280 (640 from the centre), once, right after WaterTerrain has made its sea. The fog (Lighting.SOPEdgeFog) hides the
-- new far edge. It only fills the ring between 440 and 640: the arena, the rise band (out to 360), RoundSystem's core, the
-- kill plane, drowning, the rise timing and every Water* script are untouched.
-- ROLLBACK: delete this script (the sea is 880 x 880 again; then move the decor back inside 440).
local Workspace = game:GetService("Workspace")
local Terrain = Workspace.Terrain

local CX, CZ = 200, 0 -- arena centre (same as WaterTerrain)
local SEA_Y = 0
local DEPTH = 80      -- same depth as WaterTerrain's sea, so the water reads the same colour right across the old edge
local OUT_HALF = 640

-- wait for WaterTerrain's Terrain:Clear() + sea fill (it sets SOPSeaHalf right after), so our ring is never cleared
local t0 = os.clock()
while Workspace:GetAttribute("SOPSeaHalf") == nil and os.clock() - t0 < 60 do task.wait(0.1) end
local inner = tonumber(Workspace:GetAttribute("SOPSeaHalf")) or 440
if inner >= OUT_HALF then return end

local w = OUT_HALF - inner
local mid = inner + w / 2
local y = SEA_Y - DEPTH / 2
local ok, err = pcall(function()
	Terrain:FillBlock(CFrame.new(CX, y, CZ + mid), Vector3.new(OUT_HALF * 2, DEPTH, w), Enum.Material.Water)
	Terrain:FillBlock(CFrame.new(CX, y, CZ - mid), Vector3.new(OUT_HALF * 2, DEPTH, w), Enum.Material.Water)
	Terrain:FillBlock(CFrame.new(CX + mid, y, CZ), Vector3.new(w, DEPTH, inner * 2), Enum.Material.Water)
	Terrain:FillBlock(CFrame.new(CX - mid, y, CZ), Vector3.new(w, DEPTH, inner * 2), Enum.Material.Water)
end)
if not ok then warn("[SOPSeaRing] " .. tostring(err)) end
Workspace:SetAttribute("SOPSeaOuterHalf", OUT_HALF)
