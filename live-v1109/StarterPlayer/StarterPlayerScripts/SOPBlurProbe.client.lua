-- SOPBlurProbe (assistant, Nov 11 2026, POLISH_NOV11 blur investigation): TEST-ONLY. Runs ONLY for the game's creator and the test
-- alt, and only while ReplicatedStorage.BlurProbe is true. F8 toggles a "blur lab" screen that shows the SAME blessing rig drawn
-- four ways side by side (A = old preview settings, N = new SOPRigView settings, AP / NP = the same at the phone size and scale).
-- F9 = next rig, F10 = freeze the turn. Logs "BLURPROBE" lines to the client log.
-- Changes nothing for anyone else. ROLLBACK: BlurProbe = false, or delete this script.
local Players = game:GetService("Players")
local RS = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local UIS = game:GetService("UserInputService")
local GuiService = game:GetService("GuiService")
local player = Players.LocalPlayer
local ALLOW = { test-alt = true }
local function allowed()
	if ALLOW[player.Name] then return true end
	local ok, yes = pcall(function() return game.CreatorType == Enum.CreatorType.User and player.UserId == game.CreatorId end)
	return ok and yes
end
if not allowed() then return end
local sw = RS:WaitForChild("BlurProbe", 20)
if not (sw and sw:IsA("BoolValue") and sw.Value) then return end
local NAMES = { "Berserker", "Chronos", "Kangaroo", "Phantom", "Seraph", "Necromancer", "Flash", "Tank", "Judas", "Hot Potato",
	"Infinity", "Keyboard Warrior", "Phoenix", "Sloth", "Swimmer", "Web Shooter", "Builderman" }
local req = RS:WaitForChild("BlessingPreviewRequest", 20)
local pg = player:WaitForChild("PlayerGui")
local function rigSrc(name)
	local f = pg:FindFirstChild("SOPBlessingPreview")
	local s = f and f:FindFirstChild(name)
	if s then return s end
	if req then pcall(function() req:FireServer(name) end) end
	for _ = 1, 50 do task.wait(0.1) f = pg:FindFirstChild("SOPBlessingPreview") s = f and f:FindFirstChild(name) if s then return s end end
	return nil
end
local function prep(src)
	local m = src:Clone()
	for _, d in ipairs(m:GetDescendants()) do
		if d:IsA("BaseScript") or d:IsA("ModuleScript") then d:Destroy()
		elseif d:IsA("BasePart") then d.Anchored = true d.CanCollide = false d.CanQuery = false d.CanTouch = false d.CastShadow = false end
	end
	local root = m.PrimaryPart or m:FindFirstChild("HumanoidRootPart")
	local rot = root and (root.CFrame - root.CFrame.Position) or CFrame.new()
	m:PivotTo(CFrame.new() * rot:Inverse() * (m:GetPivot() - m:GetPivot().Position))
	local bcf, bsize = m:GetBoundingBox()
	local base = m:GetPivot() - bcf.Position
	local hgt = math.max(bsize.Y, bsize.X * 0.85, bsize.Z * 0.85, 4)
	return m, base, hgt
end
local gui = Instance.new("ScreenGui")
gui.Name = "SOPBlurLab" gui.ResetOnSpawn = false gui.DisplayOrder = 900 gui.Enabled = false gui.IgnoreGuiInset = false
gui.Parent = pg
local bg = Instance.new("Frame") bg.Size = UDim2.fromScale(1, 1) bg.BackgroundTransparency = 1 bg.Parent = gui
local label = Instance.new("TextLabel") label.BackgroundTransparency = 1 label.Size = UDim2.new(1, 0, 0, 24) label.Position = UDim2.fromOffset(0, 2)
label.Font = Enum.Font.FredokaOne label.TextSize = 20 label.TextColor3 = Color3.fromRGB(30, 42, 74) label.Parent = bg
local RV = require(RS:WaitForChild("SOPRigView", 20))
-- boxes: A = old settings (PC size, whole pixels), N = new settings (PC size), AP = old at the phone size/scale (UIScale 0.6426 at a
-- fractional position like the iPhone 15 emulator: 432.4,142.4 / 128.5x196.6), NP = new in the same phone container (snapped)
local frames = {}
local function box(name, x, w, h, scale, fx, fy)
	local holder = Instance.new("Frame") holder.Name = name .. "_holder" holder.BackgroundTransparency = 1 holder.Position = UDim2.fromOffset(x + (fx or 0), 40 + (fy or 0))
	holder.Size = UDim2.fromOffset(w, h) holder.Parent = bg
	if scale then local u = Instance.new("UIScale") u.Scale = scale u.Parent = holder end
	local f = Instance.new("Frame") f.Name = name f.Position = UDim2.fromOffset(0, 0) f.Size = UDim2.fromOffset(w, h)
	f.BackgroundColor3 = Color3.new(1, 1, 1) f.BorderSizePixel = 0 f.Parent = holder
	local t = Instance.new("TextLabel") t.BackgroundTransparency = 1 t.Text = name t.Size = UDim2.fromOffset(40, 22) t.Position = UDim2.fromOffset(0, -24)
	t.Font = Enum.Font.FredokaOne t.TextSize = 20 t.TextColor3 = Color3.fromRGB(30, 42, 74) t.Parent = f
	frames[name] = f
	return f
end
box("A", 12, 260, 262) box("N", 286, 260, 262)
box("AP", 560, 200, 306, 0.6425532, 0.43, 0.39) box("NP", 720, 200, 306, 0.6425532, 0.43, 0.39)
local function mkVF(parent, new)
	local vf = Instance.new("ViewportFrame") vf.Size = UDim2.fromScale(1, 1) vf.BackgroundTransparency = 1
	vf.Ambient = Color3.fromRGB(200, 212, 232) vf.LightColor = Color3.new(1, 1, 1) vf.LightDirection = Vector3.new(-1, -1.2, -0.6)
	vf.Parent = parent
	local wm = Instance.new("WorldModel") wm.Parent = vf
	local cam = Instance.new("Camera") cam.FieldOfView = 30 cam.Parent = vf vf.CurrentCamera = cam
	if new then RV.light(vf) RV.snap(vf) end
	return { vf, wm, cam, new = new }
end
local VS = { mkVF(frames.A, false), mkVF(frames.N, true), mkVF(frames.AP, false), mkVF(frames.NP, true) }
local cur = { idx = 1, models = {}, ang = math.rad(-200), frozen = false }
local function clear()
	for _, m in ipairs(cur.models) do pcall(function() m:Destroy() end) end
	cur.models = {}
end
local function nearO()
	local c = workspace.CurrentCamera
	return c and CFrame.new(c.CFrame.Position + c.CFrame.LookVector * 10) or CFrame.new()
end
local function setRig(name)
	clear()
	local src = rigSrc(name)
	label.Text = "BLUR LAB  " .. name .. "  (F8 close, F9 next, F10 freeze)"
	if not src then label.Text ..= "  [no rig]" return end
	for _, V in ipairs(VS) do
		local m, base, hgt = prep(src)
		m.Parent = V[2]
		V.m, V.base = m, base
		if V.new then
			local bcf = m:GetBoundingBox()
			local ext = RV.extents(m, bcf)
			V.rel = RV.camRel(ext, RV.aspect(V[1]), 30)
		else
			local dist = (hgt / 2 * 1.16) / math.tan(math.rad(15))
			V.rel = CFrame.lookAt(Vector3.new(0, hgt * 0.02, -dist), Vector3.new(0, -hgt * 0.04, 0))
		end
		table.insert(cur.models, m)
	end
end
RunService:BindToRenderStep("SOPBlurLab", Enum.RenderPriority.Camera.Value + 2, function(dt)
	if not gui.Enabled then return end
	if not cur.frozen then cur.ang = (cur.ang + dt * math.rad(26)) % (math.pi * 2) end
	for _, V in ipairs(VS) do
		if V.m then local o = nearO() V[3].CFrame = o * V.rel V.m:PivotTo(o * CFrame.Angles(0, cur.ang, 0) * V.base) end
	end
end)
local function log()
	local c = workspace.CurrentCamera
	local q = -1 pcall(function() q = UserSettings():GetService("UserGameSettings").SavedQualityLevel.Value end)
	local ins = GuiService:GetGuiInset()
	print(string.format("BLURPROBE vp=%dx%d inset=%d,%d q=%s touch=%s rig=%s ang=%.1f", c.ViewportSize.X, c.ViewportSize.Y, ins.X, ins.Y, tostring(q), tostring(UIS.TouchEnabled), NAMES[cur.idx], math.deg(cur.ang)))
	for _, V in ipairs(VS) do local a, s = V[1].AbsolutePosition, V[1].AbsoluteSize print(string.format("BLURPROBE box %s vf at %.2f,%.2f size %.2fx%.2f", V[1].Parent.Name, a.X, a.Y, s.X, s.Y)) end
	local bv = pg:FindFirstChild("BlessingsGUI", true)
	if bv then for _, d in ipairs(bv:GetDescendants()) do if d:IsA("ViewportFrame") then
		print(string.format("BLURPROBE panelVF %s abs=%dx%d at %d,%d vis=%s amb=%s light=%s", d:GetFullName(), d.AbsoluteSize.X, d.AbsoluteSize.Y,
			d.AbsolutePosition.X, d.AbsolutePosition.Y, tostring(d.Visible), tostring(d.Ambient), tostring(d.LightColor)))
	end end end
end
local function toggle()
	gui.Enabled = not gui.Enabled
	if gui.Enabled then setRig(NAMES[cur.idx]) log() else clear() end
end
UIS.InputBegan:Connect(function(io)
	if io.KeyCode == Enum.KeyCode.F8 then toggle()
	elseif io.KeyCode == Enum.KeyCode.F9 and gui.Enabled then cur.idx = cur.idx % #NAMES + 1 setRig(NAMES[cur.idx]) log()
	elseif io.KeyCode == Enum.KeyCode.F10 then cur.frozen = not cur.frozen log()
	elseif io.KeyCode == Enum.KeyCode.F7 then log() end
end)
task.delay(8, log)
