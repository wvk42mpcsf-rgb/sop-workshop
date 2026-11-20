-- SOPLookFixNov10d (assistant, Nov 10 2026 11:30 PM). the owner 11:29 PM Nov 10, on v1014: "THE DECORATIONS AND WATER DEADASS LOOK SO
-- UGLY ... you see where it fucking gaps off". LOOKS ONLY, behind ReplicatedStorage.LookFixNov10d (BoolValue); false = nothing.
-- The line he saw: the real (terrain) sea stopped 640 studs from the centre (WaterTerrain 440 + SOPSeaRing 640) and a flat PART sea
-- (SOPArenaHorizonNov10b) carried on from there in a different, flatter blue, so the sea visibly stepped in the middle distance.
-- Fix: the SAME terrain water simply goes on, from 640 out to 2,048 studs from the centre (surface y 0, the same grid, 40 deep:
-- WaterTransparency .3 water is opaque well before 40 studs, so it reads exactly like the 80-deep sea next to it), and the part
-- sea is hidden at sea level (it only shows during the flood). One material all the way = no seam; the far end is ~1,900+ studs
-- from any player, deep in the haze. Workspace.StreamingTargetRadius is 3,072 in the place file (was 1,024) so a player's screen
-- receives the whole sea from the arena and the lobby (nothing else in the place sits 1,024-3,072 studs from the arena).
-- Past 2,048 the client's flat horizon sea (SOPArenaHorizonNov10b) carries on to the horizon, 1,900+ studs away in the haze.
-- Filled once at server start, right after SOPSeaRing, in 512-stud tiles with a yield between them (no hitch). Only the ring
-- OUTSIDE 640 is touched: the arena, the rise band (out to 360), RoundSystem, the kill plane, drowning and every Water* script are
-- untouched. ROLLBACK: ReplicatedStorage.LookFixNov10d = false (next server).
local RS = game:GetService("ReplicatedStorage")
local Workspace = game:GetService("Workspace")
local Terrain = Workspace.Terrain

local sw = RS:FindFirstChild("LookFixNov10d")
if not (sw and sw:IsA("BoolValue") and sw.Value) then return end

local CX, CZ = 200, 0
local SEA_Y = 0
local DEPTH = 40
local FAR = 2048
local TILE = 512

-- wait for SOPSeaRing (it sets SOPSeaOuterHalf after widening WaterTerrain's sea to 640)
local t0 = os.clock()
while Workspace:GetAttribute("SOPSeaOuterHalf") == nil and os.clock() - t0 < 60 do task.wait(0.1) end
local inner = tonumber(Workspace:GetAttribute("SOPSeaOuterHalf")) or 640
if inner >= FAR then return end

-- the ring between inner and FAR as 4 slabs (x0, x1, z0, z1 offsets from the centre), each cut into <= TILE tiles
local SLABS = {
	{ -FAR, FAR, inner, FAR },
	{ -FAR, FAR, -FAR, -inner },
	{ inner, FAR, -inner, inner },
	{ -FAR, -inner, -inner, inner },
}
local n = 0
local ok, err = pcall(function()
	for _, s in ipairs(SLABS) do
		local w, d = s[2] - s[1], s[4] - s[3]
		local nx, nz = math.ceil(w / TILE), math.ceil(d / TILE)
		local tw, td = w / nx, d / nz
		for i = 0, nx - 1 do
			for j = 0, nz - 1 do
				local x = CX + s[1] + tw * (i + 0.5)
				local z = CZ + s[3] + td * (j + 0.5)
				Terrain:FillBlock(CFrame.new(x, SEA_Y - DEPTH / 2, z), Vector3.new(tw, DEPTH, td), Enum.Material.Water)
				n += 1
				if n % 4 == 0 then task.wait() end
			end
		end
	end
end)
if not ok then warn("[SOPLookFixNov10d] " .. tostring(err)) end
Workspace:SetAttribute("SOPSeaFarHalf", ok and FAR or inner)
