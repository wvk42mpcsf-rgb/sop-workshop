--!strict
-- Controls for keyboard + mouse, gamepad and touch. Everything becomes an intent sent through Net; the
-- server decides what actually happens. Touch buttons live in UI/Hud and call Input.press.
--   Keyboard: LMB = M1 · 1-4 = skills · F = block (hold) · Q = dash (with WASD) · G = Surge · R = Break Free
--             H = hero select · Space held on the 4th M1 = launcher
--   Gamepad:  R2 = M1 · X/Y/R1/B = skills 1-4 · L2 = block · L1 = dash · DPad Up = Surge
--             DPad Down = Break Free · DPad Left = hero select
local ContextActionService = game:GetService("ContextActionService")
local Players = game:GetService("Players")
local UserInputService = game:GetService("UserInputService")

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
local blockHeld = false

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

local function useSlot(slot: number)
	local fighter = State.fighter:get()
	local key = if slot == 0 then "M1" elseif fighter and fighter.SurgeActive then `U{slot}` else `S{slot}`
	if slot ~= 0 and cooling(key) then
		return
	end
	local direction = aim()
	face(direction)
	State.pressed:fire(slot)
	local jump = jumpHeld()
	-- Gap 1: our own pose starts now (CombatFx predicts it; the server still decides, see PredictLogic).
	State.attackIntent:fire({ slot = slot, aim = direction, jump = jump })
	Net.UseMove.Fire({ Slot = slot, Aim = direction, Jump = jump })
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
	local menuOpen = State.selectOpen:get() and not (name == "Select")
	-- R177: an attack with the picker open or no hero yet shows "Pick a hero to fight" (UI/CharacterSelect).
	if down and ATTACKS[name] and (menuOpen or State.fighter:get() == nil) then
		State.attackBlocked:fire(menuOpen)
	end
	if menuOpen then
		return
	end
	if name == "Block" then
		if down ~= blockHeld then
			blockHeld = down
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
		Net.Dash.Fire({ Direction = dashDirection(), Aim = aim() })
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
	-- Releasing block when the window loses focus avoids a stuck guard.
	UserInputService.WindowFocusReleased:Connect(function()
		Input.press("Block", false)
	end)
end

return Input
