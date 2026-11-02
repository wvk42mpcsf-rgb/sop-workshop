--!strict
-- graphics-r1 (UI Study 2026-10-23, P1): small pooled overheads instead of Roblox's default name / health tag.
-- A fixed pool of BillboardGuis (Config.Ui.Nameplates: Size 4 x 0.7 studs, 3.2 studs over the head, MaxDistance
-- 60, LightInfluence 0): the name in 14 px and a 4-px slim health bar in the HUD's tones. The nearest fighters
-- within range get one (cap per quality tier, Shared/Logic/NameplateLogic); your own character never has one.
-- The default Humanoid tag is turned off locally (DisplayDistanceType None) for every plated model.
--   Nameplates.start()
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local Config = require(ReplicatedStorage.Shared.Config)
local HudMeters = require(ReplicatedStorage.Shared.Logic.HudMeters)
local Logic = require(ReplicatedStorage.Shared.Logic.NameplateLogic)
local Quality = require(script.Parent.Parent.Controllers.Quality)
local Theme = require(script.Parent.Theme)

local Nameplates = {}

local tune = (Config.Ui :: any).Nameplates
local REFRESH = 0.25

-- r309-polish-2 (R355 #10): the plate caches its Humanoid and the last health it drew, so the per-frame tick
-- does no FindFirstChildOfClass and writes the bar only when health or max health changed.
type Plate = {
	gui: BillboardGui,
	name: TextLabel,
	fill: Frame,
	model: Model?,
	humanoid: Humanoid?,
	lastHp: number?,
	lastMax: number?,
}

local pool: { Plate } = {}
local byModel: { [Model]: Plate } = {}
local started = false

local function build(): Plate
	local gui = Instance.new("BillboardGui")
	gui.Name = "LocalNameplate"
	gui.Size = UDim2.fromScale(tune.Size[1], tune.Size[2])
	gui.StudsOffset = Vector3.new(0, tune.Offset, 0)
	gui.MaxDistance = tune.MaxDistance
	gui.LightInfluence = 0
	gui.AlwaysOnTop = false
	gui.ResetOnSpawn = false
	gui.Enabled = false
	local name = Theme.text({
		Name = "PlateName",
		Size = UDim2.fromScale(1, 0.62),
		Text = "",
		TextSize = 14,
		TextScaled = false,
		FontFace = Theme.fonts.ui,
		TextColor3 = Theme.colors.text,
		TextStrokeTransparency = 0.5,
	}, gui)
	local track = Theme.frame({
		Name = "PlateBar",
		AnchorPoint = Vector2.new(0.5, 1),
		Position = UDim2.fromScale(0.5, 1),
		Size = UDim2.new(0.8, 0, 0, 4),
		BackgroundColor3 = Theme.colors.ink,
		BackgroundTransparency = 0.35,
	}, gui)
	local fill = Theme.frame({
		Name = "Fill",
		Size = UDim2.fromScale(1, 1),
		BackgroundColor3 = Theme.colors.health,
		BackgroundTransparency = 0,
	}, track)
	local plate: Plate = { gui = gui, name = name :: TextLabel, fill = fill :: Frame, model = nil, humanoid = nil }
	return plate
end

local function release(plate: Plate)
	local model = plate.model
	if model then
		byModel[model] = nil
	end
	plate.model = nil
	plate.humanoid = nil
	plate.lastHp = nil
	plate.lastMax = nil
	plate.gui.Enabled = false
	(plate.gui :: any).Adornee = nil
end

local function candidates(): { Logic.Candidate }
	local camera = workspace.CurrentCamera
	local eye = if camera then camera.CFrame.Position else Vector3.zero
	local mine = Players.LocalPlayer.Character
	local out: { Logic.Candidate } = {}
	local function add(model: Instance?)
		if not (model and model:IsA("Model")) then
			return
		end
		local humanoid = model:FindFirstChildOfClass("Humanoid")
		local head = model:FindFirstChild("Head")
		if not (humanoid and head and head:IsA("BasePart")) then
			return
		end
		table.insert(out, {
			model = model,
			distance = (head.Position - eye).Magnitude,
			mine = model == mine,
			alive = humanoid.Health > 0,
		})
	end
	for _, player in Players:GetPlayers() do
		add(player.Character)
	end
	local dummies = workspace:FindFirstChild("Dummies")
	if dummies then
		for _, model in dummies:GetChildren() do
			add(model)
		end
	end
	return out
end

local function refresh()
	local want = Logic.pick(candidates(), Logic.cap(Quality.tier(), tune.Cap), tune.MaxDistance)
	local keep: { [Model]: boolean } = {}
	for _, model in want do
		keep[model] = true
	end
	for _, plate in pool do
		if plate.model and not keep[plate.model] then
			release(plate)
		end
	end
	for _, model in want do
		if not byModel[model] then
			local plate: Plate? = nil
			for _, p in pool do
				if p.model == nil then
					plate = p
					break
				end
			end
			if not plate then
				local made = build()
				made.gui.Parent = Players.LocalPlayer:FindFirstChildOfClass("PlayerGui")
				table.insert(pool, made)
				plate = made
			end
			local p = plate :: Plate
			local humanoid = model:FindFirstChildOfClass("Humanoid") :: Humanoid
			humanoid.DisplayDistanceType = Enum.HumanoidDisplayDistanceType.None -- local only: our plate instead
			p.model = model
			p.humanoid = humanoid
			p.lastHp = nil
			p.lastMax = nil
			p.gui.Adornee = model:FindFirstChild("Head")
			p.name.Text = humanoid.DisplayName ~= "" and humanoid.DisplayName or model.Name
			p.gui.Enabled = true
			byModel[model] = p
		end
	end
end

local function tick()
	for model, plate in byModel do
		local humanoid = plate.humanoid
		if not humanoid or humanoid.Parent ~= model or not model.Parent then
			release(plate) -- a replaced Humanoid gets a fresh plate on the next refresh (0.25 s)
		else
			local max = math.max(1, humanoid.MaxHealth)
			local hp = math.clamp(humanoid.Health, 0, max)
			if hp == plate.lastHp and max == plate.lastMax then
				continue
			end
			plate.lastHp, plate.lastMax = hp, max
			plate.fill.Size = UDim2.fromScale(hp / max, 1)
			local tone = HudMeters.slimTone(hp, max)
			plate.fill.BackgroundColor3 = if tone == "low"
				then Theme.colors.healthLow
				elseif tone == "mid" then Theme.colors.healthMid
				else Theme.colors.health
		end
	end
end

function Nameplates.start()
	if started then
		return
	end
	started = true
	local acc = 0
	RunService.Heartbeat:Connect(function(dt)
		acc += dt
		if acc >= REFRESH then
			acc = 0
			refresh()
		end
		tick()
	end)
end

function Nameplates.count(): number
	return #pool
end

return Nameplates
