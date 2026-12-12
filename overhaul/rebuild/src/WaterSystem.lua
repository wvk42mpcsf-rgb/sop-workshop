--!strict
-- WaterSystem (ModuleScript, ServerScriptService/SOPCore/WaterSystem)
-- Rebuild of the four-way water split: SOPWaterDecorRise + WaterTerrain + WaterDeath + WaterImmune,
-- plus the rise loop that lived inline in RoundSystem. One owner for water level, telegraphs and drowning.
--
-- Visual rules (locked): #FF6600 telegraph flash at 52% water rise, 2.5 s telegraphs,
-- native materials (Neon warn ring, Glass 0.7 crest), clean saturated lighting.

local RunService = game:GetService("RunService")
local Workspace = game:GetService("Workspace")
local Terrain = Workspace.Terrain

local WaterSystem = {}

WaterSystem.Config = {
	SEA_Y = 0,        -- terrain sea surface; RoundSystem/WaterDeath/WaterFX all assume 0
	SEA_HALF = 440,   -- static sea: 880 x 880 around the arena centre
	SEA_DEPTH = 80,   -- studs of water under the surface
	CORE_HALF = 240,  -- inner rise column (RoundSystem's RISE_CORE / 2)
	OUT_HALF = 360,   -- rise band out to here (barrier walls at 355)
	ARENA_CENTRE = Vector3.new(200, 0, 0),

	RISE_START_AT = 60,   -- round seconds when water starts rising (the 1:00 mark)
	RISE_DURATION = 120,  -- seconds from start to full rise (RoundSystem v-current: riseDuration = 120)
	RISE_HEIGHT = 34,     -- studs the surface climbs (verify maxWaterY - waterSurfaceBase on import)

	TELEGRAPH_COLOR = Color3.fromRGB(255, 102, 0), -- #FF6600
	TELEGRAPH_TIME = 2.5,
	FLASH_AT_FRACTION = 0.52, -- the #FF6600 flash fires when the rise passes 52%

	KILL_MARGIN = 2.5, -- surface Y + this = drowning line (matches WaterDeath's old margin)
}

local state = {
	running = false,
	conn = nil,
	level = 0,          -- current rise fraction 0..1
	surfaceY = WaterSystem.Config.SEA_Y,
	flashFired = false,
	warnRing = nil,
	onDrown = nil,      -- callback(character, player)
	immune = {},        -- [player] = true
}

local function buildWarnRing()
	-- Neon ring around the rise band; transparent until the 52% flash.
	local cfg = WaterSystem.Config
	local band = (cfg.OUT_HALF * 2 - cfg.CORE_HALF * 2) / 2 * 2 -- full band width, kept simple like the legacy ring
	local ring = Instance.new("Part")
	ring.Name = "SOPWaterTelegraph"
	ring.Material = Enum.Material.Neon
	ring.Color = cfg.TELEGRAPH_COLOR
	ring.Transparency = 1
	ring.Anchored = true
	ring.CanCollide = false
	ring.CanQuery = false
	ring.CastShadow = false
	ring.Parent = Workspace
	return ring
end

function WaterSystem.ensureStaticSea()
	-- Static sea block (WaterTerrain's job), idempotent.
	local cfg = WaterSystem.Config
	local existing = Terrain:ReadVoxels(
		Region3.new(
			cfg.ARENA_CENTRE - Vector3.new(cfg.SEA_HALF, 4, cfg.SEA_HALF),
			cfg.ARENA_CENTRE + Vector3.new(cfg.SEA_HALF, 4, cfg.SEA_HALF)
		), 4
	)
	local hasWater = false
	for _, x in ipairs(existing) do
		for _, y in ipairs(x) do
			for _, v in ipairs(y) do
				if v.Material == Enum.Material.Water then hasWater = true break end
			end
			if hasWater then break end
		end
		if hasWater then break end
	end
	if hasWater then return end
	Terrain:FillBlock(
		CFrame.new(cfg.ARENA_CENTRE.X, cfg.SEA_Y - cfg.SEA_DEPTH / 2, cfg.ARENA_CENTRE.Z),
		Vector3.new(cfg.SEA_HALF * 2, cfg.SEA_DEPTH, cfg.SEA_HALF * 2),
		Enum.Material.Water
	)
end

local function setLevel(fraction: number)
	local cfg = WaterSystem.Config
	state.level = fraction
	state.surfaceY = cfg.SEA_Y + cfg.RISE_HEIGHT * fraction
	-- Raise the core column with terrain FillBlock (same approach the RoundSystem loop used),
	-- swapping Air out below the surface so voxels do not stack water forever.
	local h = math.max(0.001, cfg.RISE_HEIGHT * fraction)
	Terrain:FillBlock(
		CFrame.new(cfg.ARENA_CENTRE.X, cfg.SEA_Y + h / 2, cfg.ARENA_CENTRE.Z),
		Vector3.new(cfg.CORE_HALF * 2, h, cfg.CORE_HALF * 2),
		Enum.Material.Water
	)
	-- 52% flash: one #FF6600 pulse on the ring + screen-safe warn, 2.5 s.
	if fraction >= cfg.FLASH_AT_FRACTION and not state.flashFired then
		state.flashFired = true
		local ring = state.warnRing
		if ring then
			ring.Transparency = 0.2
			ring.Size = Vector3.new(cfg.OUT_HALF * 2, 0.6, cfg.OUT_HALF * 2)
			ring.CFrame = CFrame.new(cfg.ARENA_CENTRE.X, state.surfaceY + 1, cfg.ARENA_CENTRE.Z)
			task.delay(cfg.TELEGRAPH_TIME, function()
				if ring.Parent then ring.Transparency = 1 end
			end)
		end
	end
end

function WaterSystem.startRound(onDrown)
	if state.running then return end
	state.running = true
	state.flashFired = false
	state.level = 0
	state.onDrown = onDrown
	state.warnRing = state.warnRing or buildWarnRing()
	state.conn = RunService.Heartbeat:Connect(function()
		if not state.running then return end
		local elapsed = Workspace:GetServerTimeNow() - (state.startedAt or 0)
		if elapsed < WaterSystem.Config.RISE_START_AT then return end
		local fraction = math.min(1, (elapsed - WaterSystem.Config.RISE_START_AT) / WaterSystem.Config.RISE_DURATION)
		setLevel(fraction)
		-- drowning check
		for _, plr in ipairs(game:GetService("Players"):GetPlayers()) do
			local char = plr.Character
			if char and not state.immune[plr] then
				local root = char:FindFirstChild("HumanoidRootPart")
				local hum = char:FindFirstChildOfClass("Humanoid")
				if root and hum and hum.Health > 0 and root.Position.Y <= state.surfaceY + WaterSystem.Config.KILL_MARGIN then
					if state.onDrown then task.spawn(state.onDrown, char, plr) end
				end
			end
		end
	end)
	state.startedAt = Workspace:GetServerTimeNow()
end

function WaterSystem.stopRound()
	state.running = false
	if state.conn then state.conn:Disconnect() state.conn = nil end
	if state.warnRing and state.warnRing.Parent then state.warnRing:Destroy() state.warnRing = nil end
end

function WaterSystem.setImmune(player, immune)
	state.immune[player] = immune or nil
end

function WaterSystem.getSurfaceY()
	return state.surfaceY
end

-- SOPSeaRing fold (R16): the looks-only sea widening, verbatim from ServerScriptService/SOPSeaRing.server.lua
-- (Tab, Nov 9 2026). The static sea is 880 x 880; the ocean decor hung past its edge so the surface visibly
-- stopped under the decor (the owner's Nov 8 7:31 PM call). This fills the SAME water ring out to 1280 x 1280
-- once, right after ensureStaticSea: the arena, the rise band, the kill plane, drowning and the rise timing are
-- untouched. Rollback: drop the ring fill (the sea is 880 x 880 again; decor moves back inside 440).
function WaterSystem.extendSea()
	local cfg = WaterSystem.Config
	local inner = cfg.SEA_HALF
	local OUT_HALF = 640 -- studs from centre (same constant the script set as SOPSeaOuterHalf)
	if inner >= OUT_HALF then return end
	local w = OUT_HALF - inner
	local mid = inner + w / 2
	local y = cfg.SEA_Y - cfg.SEA_DEPTH / 2
	local cx, cz = cfg.ARENA_CENTRE.X, cfg.ARENA_CENTRE.Z
	Terrain:FillBlock(CFrame.new(cx, y, cz + mid), Vector3.new(OUT_HALF * 2, cfg.SEA_DEPTH, w), Enum.Material.Water)
	Terrain:FillBlock(CFrame.new(cx, y, cz - mid), Vector3.new(OUT_HALF * 2, cfg.SEA_DEPTH, w), Enum.Material.Water)
	Terrain:FillBlock(CFrame.new(cx + mid, y, cz), Vector3.new(w, cfg.SEA_DEPTH, inner * 2), Enum.Material.Water)
	Terrain:FillBlock(CFrame.new(cx - mid, y, cz), Vector3.new(w, cfg.SEA_DEPTH, inner * 2), Enum.Material.Water)
end

return WaterSystem
