--!strict
-- Controls for keyboard + mouse, gamepad and touch. Everything becomes an intent sent through Net; the
-- server decides what actually happens. Touch buttons live in UI/Hud and call Input.press.
--   Keyboard: LMB = M1 · 1-4 = skills · F = block (hold) · Q = dash (with WASD) · G = Surge · R = Break Free
--             H = hero select · Space held on the 4th M1 = launcher
--   Gamepad:  R2 = M1 · X/Y/R1/B = skills 1-4 · L2 = block · L1 = dash · DPad Up = Surge
--             DPad Down = Break Free · DPad Left = hero select
local ContextActionService = game:GetService("ContextActionService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local UserInputService = game:GetService("UserInputService")

local Config = require(ReplicatedStorage.Shared.Config)
local HeroRegistry = require(ReplicatedStorage.Shared.Data.HeroRegistry)
local MoveLookup = require(ReplicatedStorage.Shared.Logic.MoveLookup)
local MovementFeel = require(ReplicatedStorage.Shared.Logic.MovementFeel)
local PickerFlow = require(ReplicatedStorage.Shared.Logic.PickerFlow)

local CombatFx = require(script.Parent.CombatFx)
local Motion = require(script.Parent.Motion)
local Net = require(script.Parent.Parent.Net)
local State = require(script.Parent.Parent.State)

local Input = {}

export type Action =
	"M1"
	| "Skill1"
	| "Skill2"
	| "Skill3"
	| "Skill4"
	| "Block"
	| "Dash"
	| "Surge"
	| "BreakFree"
	| "Select"

local player = Players.LocalPlayer
-- R304: held inputs (F / L2 / touch Block) live in one HeldInput so any menu opening releases them once.
local heldInput = PickerFlow.newHeldInput()

-- Send the release for one held action (PickerFlow.HeldActions).
local function releaseHeld(action: string)
	if action == "Block" then
		Net.SetBlock.Fire({ Down = false })
	end
end

local function root(): BasePart?
	local character = player.Character
	local part = character and character:FindFirstChild("HumanoidRootPart")
	return if part and part:IsA("BasePart") then part else nil
end

-- Aim = where the camera looks, flattened. The character turns to face it so attacks go where you look.
local function aim(): Vector3
	local camera = workspace.CurrentCamera
	local look = if camera then camera.CFrame.LookVector else Vector3.new(0, 0, -1)
	local flat = Vector3.new(look.X, 0, look.Z)
	return if flat.Magnitude > 1e-3 then flat.Unit else Vector3.new(0, 0, -1)
end

local function face(direction: Vector3)
	local part = root()
	if part then
		part.CFrame = CFrame.lookAt(part.Position, part.Position + direction)
	end
end

local function jumpHeld(): boolean
	if UserInputService:IsKeyDown(Enum.KeyCode.Space) then
		return true
	end
	local character = player.Character
	local humanoid = character and character:FindFirstChildOfClass("Humanoid")
	return humanoid ~= nil and humanoid.Jump
end

local function cooling(key: string): boolean
	local fighter = State.fighter:get()
	if not fighter then
		return false
	end
	local left = fighter.Cooldowns[key]
	return left ~= nil and left - (os.clock() - fighter.ReceivedAt) > 0.05
end

-- ───────── codex/movement-optin gap 7: aim help ─────────
-- On touch / gamepad (or with the Set_AimAssist attribute on), the aim we send bends onto the best target inside
-- a small cone (Config.Feel.Movement.AimHelp) when nothing blocks the line. It only picks the direction; range,
-- hits and walls are still the server's call.
local aimConfig = (Config.Feel.Movement :: MovementFeel.MovementConfig).AimHelp

local function feel(v: Vector3): MovementFeel.V3
	return MovementFeel.v(v.X, v.Y, v.Z)
end

local function aimTargets(): ({ MovementFeel.Target }, { Instance })
	local targets: { MovementFeel.Target } = {}
	local bodies: { Instance } = {}
	local function consider(model: Instance?)
		if not model or not model:IsA("Model") or model == player.Character then
			return
		end
		local humanoid = model:FindFirstChildOfClass("Humanoid")
		local body = model:FindFirstChild("HumanoidRootPart")
		if humanoid and humanoid.Health > 0 and body and body:IsA("BasePart") then
			table.insert(targets, { position = feel(body.Position) })
		end
		table.insert(bodies, model)
	end
	for _, other in Players:GetPlayers() do
		consider(other.Character)
	end
	local dummies = workspace:FindFirstChild("Dummies")
	if dummies then
		for _, model in dummies:GetChildren() do
			consider(model)
		end
	end
	return targets, bodies
end

local function helpedAim(slot: number, direction: Vector3): Vector3
	local fighter = State.fighter:get()
	local device = State.device:get()
	if not fighter or not MovementFeel.aimEnabled(player:GetAttribute("Set_AimAssist"), device, aimConfig) then
		return direction
	end
	local hero = HeroRegistry.get(fighter.Hero)
	local part = root()
	if not hero or not part then
		return direction
	end
	local move = MoveLookup.resolve(
		hero,
		slot,
		{ surge = fighter.SurgeActive, chainIndex = 1, jumpHeld = false, airborne = false }
	)
	local range = MovementFeel.aimRange(move, aimConfig)
	if not move or range <= 0 then
		return direction
	end
	local targets, bodies = aimTargets()
	if #targets == 0 then
		return direction
	end
	local exclude = table.clone(bodies)
	if player.Character then
		table.insert(exclude, player.Character)
	end
	local params = RaycastParams.new()
	params.FilterType = Enum.RaycastFilterType.Exclude
	params.FilterDescendantsInstances = exclude
	local function cast(from: MovementFeel.V3, along: MovementFeel.V3): MovementFeel.V3?
		local hit =
			workspace:Raycast(Vector3.new(from.x, from.y, from.z), Vector3.new(along.x, along.y, along.z), params)
		return if hit then feel(hit.Position) else nil
	end
	local bent = MovementFeel.aimHelp(
		feel(part.Position),
		feel(direction),
		targets,
		MovementFeel.aimCone(device, move.kind, aimConfig),
		range,
		cast
	)
	local out = Vector3.new(bent.x, 0, bent.z)
	return if out.Magnitude > 1e-3 then out.Unit else direction
end

-- R423 (Lead Dev's Codex) recovery buffer, v39d behind Config.Feel.InputBuffer (off by default).
local bufferConfig = Config.Feel.InputBuffer
local bufferGeneration = 0
local function cancelBuffer()
	bufferGeneration += 1
end

local function bufferOn(): boolean
	return bufferConfig.Enabled == true or workspace:GetAttribute(bufferConfig.Attribute) == true
end

local function sendSlot(slot: number)
	local fighter = State.fighter:get()
	local key = if slot == 0 then "M1" elseif fighter and fighter.SurgeActive then `U{slot}` else `S{slot}`
	if slot ~= 0 and cooling(key) then
		return
	end
	local direction = helpedAim(slot, aim())
	face(direction)
	State.pressed:fire(slot)
	local jump = jumpHeld()
	-- Gap 1: our own pose starts now (CombatFx predicts it; the server still decides, see PredictLogic).
	-- R430 owner ack (flag OFF): a correlation id for the owner's reliable MoveResult; never a server trust input.
	local requestId = if Config.OwnerAck.Enabled then CombatFx.beginOwnerRequest() else 0
	if requestId == nil then
		return -- no rig / exhausted counter: no uncorrelated attack
	end
	State.attackIntent:fire({ slot = slot, aim = direction, jump = jump, requestId = requestId })
	Net.UseMove.Fire({
		Slot = slot,
		Aim = direction,
		Jump = jump,
		RequestId = requestId,
		Rig = if Config.OwnerAck.Enabled then player.Character else nil,
	})
end

-- R423: one newest press, only in the last Window s of a locally predicted attack recovery, is held to that edge.
-- Client input timing only: the same UseMove fires once at dispatch and the server still checks busy / cooldowns.
-- No held-button repeats, no stun or dash buffer, no wire change. Earlier presses keep the old behaviour.
local function useSlot(slot: number)
	cancelBuffer()
	local generation = bufferGeneration
	local window = bufferConfig.Window
	local readyAt = CombatFx.attackReadyAt()
	local delay = readyAt - os.clock()
	if not bufferOn() or delay <= 0 or delay > window then
		sendSlot(slot)
		return
	end
	local character = player.Character
	local fighter = State.fighter:get()
	local hero = if fighter then fighter.Hero else nil
	task.delay(delay, function()
		if generation ~= bufferGeneration then
			return
		end
		cancelBuffer() -- consume once, including failed gates
		local current = State.fighter:get()
		local now = os.clock()
		if
			CombatFx.attackReadyAt() ~= readyAt
			or now < readyAt
			or now > readyAt + window
			or player.Character ~= character
			or not character
			or not character.Parent
			or not current
			or current.Hero ~= hero
			or current.Hp <= 0
			or (current.Phase ~= 0 and current.Phase ~= 2)
			or PickerFlow.menuOpen(State.selectOpen:get(), State.shopOpen:get(), State.settingsOpen:get())
		then
			return
		end
		sendSlot(slot) -- aim and jump are sampled now; only this emits prediction + wire intent
	end)
end

local function dashDirection(): number
	local part = root()
	local character = player.Character
	local humanoid = character and character:FindFirstChildOfClass("Humanoid")
	if not (part and humanoid) or humanoid.MoveDirection.Magnitude < 0.2 then
		return 0
	end
	local forward = aim()
	local right = forward:Cross(Vector3.yAxis)
	local move = humanoid.MoveDirection
	local f, r = move:Dot(forward), move:Dot(right)
	if math.abs(f) >= math.abs(r) then
		return if f >= 0 then 0 else 1
	end
	return if r >= 0 then 3 else 2
end

local ATTACKS: { [string]: boolean } =
	{ M1 = true, Skill1 = true, Skill2 = true, Skill3 = true, Skill4 = true, Surge = true }

function Input.press(action: Action, down: boolean)
	local name: string = action
	if down then
		cancelBuffer() -- a newer attack, guard, dash or other action supersedes the pending press
	end
	local pickerOpen = State.selectOpen:get() and not (name == "Select")
	-- R177: an attack with the picker open or no hero yet shows "Pick a hero to fight" (UI/CharacterSelect).
	if down and ATTACKS[name] and (pickerOpen or State.fighter:get() == nil) then
		State.attackBlocked:fire(pickerOpen)
	end
	-- R295: the Shop and Settings panels isolate input like the picker (PickerFlow.menuInput).
	if PickerFlow.menuOpen(State.selectOpen:get(), State.shopOpen:get(), State.settingsOpen:get()) then
		local verdict = PickerFlow.menuInput(name, down, PickerFlow.isHeld(heldInput, "Block"))
		if verdict == "release" then
			if PickerFlow.setHeld(heldInput, "Block", false) then
				releaseHeld("Block")
			end
			return
		elseif verdict == "drop" then
			return
		end
	end
	if name == "Block" then
		if PickerFlow.setHeld(heldInput, "Block", down) then
			Net.SetBlock.Fire({ Down = down })
		end
		return
	end
	if not down then
		return
	end
	if name == "M1" then
		useSlot(0)
	elseif name == "Skill1" then
		useSlot(1)
	elseif name == "Skill2" then
		useSlot(2)
	elseif name == "Skill3" then
		useSlot(3)
	elseif name == "Skill4" then
		useSlot(4)
	elseif name == "Dash" then
		local direction, look = dashDirection(), aim()
		Motion.predictDash(direction, look) -- gap 2: side / back dashes move on the press (the server decides)
		Net.Dash.Fire({ Direction = direction, Aim = look })
	elseif name == "Surge" then
		Net.ActivateSurge.Fire(true)
	elseif name == "BreakFree" then
		Net.BreakFree.Fire(true)
	elseif name == "Select" then
		State.selectOpen:set(not State.selectOpen:get())
	end
end

local BINDINGS: { { action: Action, inputs: { Enum.KeyCode | Enum.UserInputType } } } = {
	{ action = "M1", inputs = { Enum.UserInputType.MouseButton1, Enum.KeyCode.ButtonR2 } },
	{ action = "Skill1", inputs = { Enum.KeyCode.One, Enum.KeyCode.ButtonX } },
	{ action = "Skill2", inputs = { Enum.KeyCode.Two, Enum.KeyCode.ButtonY } },
	{ action = "Skill3", inputs = { Enum.KeyCode.Three, Enum.KeyCode.ButtonR1 } },
	{ action = "Skill4", inputs = { Enum.KeyCode.Four, Enum.KeyCode.ButtonB } },
	{ action = "Block", inputs = { Enum.KeyCode.F, Enum.KeyCode.ButtonL2 } },
	{ action = "Dash", inputs = { Enum.KeyCode.Q, Enum.KeyCode.ButtonL1 } },
	{ action = "Surge", inputs = { Enum.KeyCode.G, Enum.KeyCode.DPadUp } },
	{ action = "BreakFree", inputs = { Enum.KeyCode.R, Enum.KeyCode.DPadDown } },
	{ action = "Select", inputs = { Enum.KeyCode.H, Enum.KeyCode.DPadLeft } },
}

local function deviceFor(inputType: Enum.UserInputType): string?
	if inputType == Enum.UserInputType.Touch then
		return "Touch"
	elseif string.find(inputType.Name, "Gamepad") then
		return "Gamepad"
	elseif inputType == Enum.UserInputType.Keyboard or string.find(inputType.Name, "Mouse") then
		return "Keyboard"
	end
	return nil
end

function Input.start()
	for _, binding in BINDINGS do
		local action: Action = binding.action
		local name: string = action
		ContextActionService:BindAction(`SB_{action}`, function(_, inputState)
			if inputState == Enum.UserInputState.Begin then
				Input.press(action, true)
			elseif inputState == Enum.UserInputState.End or inputState == Enum.UserInputState.Cancel then
				Input.press(action, false)
			end
			-- Let mouse clicks through to UI and camera; consume keys/buttons we own.
			return if name == "M1" then Enum.ContextActionResult.Pass else Enum.ContextActionResult.Sink
		end, false, table.unpack(binding.inputs))
	end
	local initial = deviceFor(UserInputService:GetLastInputType())
	State.device:set(initial or (if UserInputService.TouchEnabled then "Touch" else "Keyboard"))
	UserInputService.LastInputTypeChanged:Connect(function(inputType)
		local device = deviceFor(inputType)
		if device then
			State.device:set(device)
		end
	end)
	-- R304: any menu opening (picker, Shop, Settings) releases every held input once, through one shared path.
	local function onMenuChanged()
		local open = PickerFlow.menuOpen(State.selectOpen:get(), State.shopOpen:get(), State.settingsOpen:get())
		if open then
			cancelBuffer()
		end
		for _, action in PickerFlow.menuChanged(heldInput, open) do
			releaseHeld(action)
		end
	end
	State.selectOpen:observe(onMenuChanged)
	State.shopOpen:observe(onMenuChanged)
	State.settingsOpen:observe(onMenuChanged)
	player.CharacterRemoving:Connect(cancelBuffer)
	State.fighter:observe(function(fighter)
		if not fighter or fighter.Hp <= 0 or (fighter.Phase ~= 0 and fighter.Phase ~= 2) then
			cancelBuffer()
		end
	end)
	-- Releasing block when the window loses focus avoids a stuck guard.
	UserInputService.WindowFocusReleased:Connect(function()
		cancelBuffer()
		Input.press("Block", false)
	end)
end

return Input
