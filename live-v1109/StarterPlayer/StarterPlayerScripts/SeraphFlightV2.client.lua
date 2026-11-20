-- SeraphFlightV2 (Nov 10 2026, assistant task deafae32). Seraph's NEW flight, written from scratch (the owner 10:35 AM: "rn Sereph's flying
-- is rlly bad ... we need a new one ... make a new good one"). Behind RS.SeraphV2 (BoolValue): false = this script does nothing
-- and the old StarterCharacterScripts.Flight is switched back on by ServerScriptService.SeraphFlightServer.
--   PASSIVE: whenever she is really falling (ground more than 9 studs below) she floats down at 12 studs/s. Steer as normal.
--   ABILITY: Q (PC) / Y (controller) / the BLESSING button (phone, and the ability square on PC) all call toggle() here:
--            she shoots up (110 studs/s burst) and flies freely on a 6 s meter that refills (0.75/s, after 1 s).
--   CONTROLS (all devices): move = the normal move stick/keys, camera-relative and following the camera's pitch past 18 deg;
--            jump held (Space / A / the phone's jump button) = up; C / B / the phone's down arrow = down; let go = smooth hover.
--   Physics: one LinearVelocity (smoothed, exponential accel/decel) + one AlignOrientation (yaw follows the flight, banks into
--   turns, leans forward with speed). The Humanoid stays in its normal state, so tools/items keep working while flying.
--   The client drives the body (a server-only push on your own character is dropped by your client, Nov 10 real-client lesson);
--   the server owns the meter and can refuse or end a flight (ServerScriptService.SeraphFlightServer).
local Players = game:GetService("Players")
local RS = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local UIS = game:GetService("UserInputService")
local CAS = game:GetService("ContextActionService")
local Workspace = game:GetService("Workspace")

local lp = Players.LocalPlayer
local Core = require(RS:WaitForChild("SeraphFlightCore"))
local remote = RS:WaitForChild("SeraphFlightV2", 30)

local ANIM = { FlyIdle = "rbxassetid://75946249870857", FlyForward = "rbxassetid://99783545562837" } -- her own flight clips (in place)
local PREFIX = "SeraphV2"

local function switchOn()
	local b = RS:FindFirstChild("SeraphV2")
	return b ~= nil and b:IsA("BoolValue") and b.Value == true
end
local function isSeraph() return lp:GetAttribute("CurrentKit") == "Seraph" end
local function inRound() return lp:GetAttribute("InRound") == true end

local box = Core.boxFrom(Workspace:FindFirstChild("Arena"))
task.delay(5, function() box = Core.boxFrom(Workspace:FindFirstChild("Arena")) end)

-- ===== per-character state =====
local char, hum, root, animator
local flying, flyT, vel, yaw = false, 0, Vector3.zero, 0
local lv, ao, att
local tracks = {}
local gliding = false
local downHeld = false
local lastToggle = 0
local stopAt = -math.huge
local lockUntil = 0
local meter = Core.METER_MAX
local savedStates = nil

local rp = RaycastParams.new()
rp.FilterType = Enum.RaycastFilterType.Exclude
rp.IgnoreWater = false
local function groundDist(maxD)
	if not root then return math.huge end
	rp.FilterDescendantsInstances = { char }
	local ok, hit = pcall(function() return Workspace:Raycast(root.Position, Vector3.new(0, -maxD, 0), rp) end)
	if ok and hit then return hit.Distance end
	return math.huge
end

local function toast(msg)
	local hud = rawget(_G, "SOPActionHUD")
	if hud and type(hud.toast) == "function" then pcall(hud.toast, msg) end
end

local function loadTrack(name)
	if tracks[name] ~= nil then return tracks[name] or nil end
	tracks[name] = false
	if not animator then return nil end
	local a = Instance.new("Animation")
	a.AnimationId = ANIM[name]
	local ok, t = pcall(function() return animator:LoadAnimation(a) end)
	if ok and t then
		t.Priority = Enum.AnimationPriority.Movement -- above walk/fall, under item hold anims (Action) so held items still pose the arms
		t.Looped = true
		tracks[name] = t
		return t
	end
	return nil
end
local function playTrack(name, w, speed)
	local t = loadTrack(name)
	if not t then return end
	if not t.IsPlaying then t:Play(0.25, math.max(w, 0.01), speed or 1) else t:AdjustWeight(math.max(w, 0.01), 0.15) if speed then t:AdjustSpeed(speed) end end
end
local function stopTrack(name, fade)
	local t = tracks[name]
	if t and t.IsPlaying then t:Stop(fade or 0.3) end
end

local function foreignMover()
	if not root then return false end
	for _, c in ipairs(root:GetChildren()) do
		if (c:IsA("BodyMover") or c:IsA("LinearVelocity") or c:IsA("AlignPosition") or c:IsA("VectorForce") or c:IsA("LineForce"))
			and c.Name:sub(1, #PREFIX) ~= PREFIX then
			return c
		end
	end
	return false
end

local function blocked()
	if not char or not hum or not root or hum.Health <= 0 then return "dead" end
	if not switchOn() or not isSeraph() then return "kit" end
	if not inRound() then return "lobby" end
	if lp:GetAttribute("RoundFrozen") then return "frozen" end
	if type(char:GetAttribute("ChronosStasis")) == "number" then return "time" end
	if (tonumber(char:GetAttribute("SOPFrozenUntil")) or 0) > 0 then return "ice" end
	if root.Anchored then return "anchored" end
	return nil
end

local function setGlide(on)
	if gliding == on then return end
	gliding = on
	if char then char:SetAttribute("SeraphGlide", on or nil) end
	if remote then remote:FireServer("glide", on) end
	if on then playTrack("FlyIdle", 1, 0.55) else if not flying then stopTrack("FlyIdle", 0.35) end end
end

local function clearConstraints()
	for _, o in ipairs({ lv, ao, att }) do if o then pcall(function() o:Destroy() end) end end
	lv, ao, att = nil, nil, nil
end

local function stopFlight(reason, fromServer)
	if not flying then return end
	flying = false
	stopAt = os.clock()
	clearConstraints()
	if hum and hum.Parent then
		hum.AutoRotate = true
		if savedStates then for st, was in pairs(savedStates) do pcall(function() hum:SetStateEnabled(st, was) end) end end
		if hum.Health > 0 and hum:GetState() ~= Enum.HumanoidStateType.Dead then pcall(function() hum:ChangeState(Enum.HumanoidStateType.Freefall) end) end
	end
	savedStates = nil
	stopTrack("FlyForward", 0.3)
	if not gliding then stopTrack("FlyIdle", 0.3) end
	if char then char:SetAttribute("Flying", false) char:SetAttribute("SeraphStopReason", reason) end
	if reason == "hit" then lockUntil = os.clock() + Core.HIT_LOCK end
	if remote and not fromServer then remote:FireServer("stop", reason) end
	pcall(function() CAS:UnbindAction("SeraphV2Down") end)
	downHeld = false
end

local function startFlight()
	if flying then return end
	local why = blocked()
	if why then return end
	if os.clock() < lockUntil then return end
	if meter < Core.START_MIN then toast("Wings need a moment!") return end
	flying = true
	flyT = 0
	setGlide(false)
	local cur = root.AssemblyLinearVelocity
	vel = Vector3.new(cur.X * 0.5, Core.TAKEOFF_SPEED, cur.Z * 0.5)
	local look = Workspace.CurrentCamera.CFrame.LookVector
	yaw = math.atan2(-look.X, -look.Z)
	att = Instance.new("Attachment")
	att.Name = PREFIX .. "Att"
	att.Parent = root
	lv = Instance.new("LinearVelocity")
	lv.Name = PREFIX .. "Vel"
	lv.Attachment0 = att
	lv.RelativeTo = Enum.ActuatorRelativeTo.World
	lv.VelocityConstraintMode = Enum.VelocityConstraintMode.Vector
	lv.ForceLimitsEnabled = true
	lv.MaxForce = math.max(root.AssemblyMass, 1) * 1800
	lv.VectorVelocity = vel
	lv.Parent = root
	ao = Instance.new("AlignOrientation")
	ao.Name = PREFIX .. "Turn"
	ao.Mode = Enum.OrientationAlignmentMode.OneAttachment
	ao.Attachment0 = att
	ao.RigidityEnabled = false
	ao.MaxTorque = 1e7
	ao.MaxAngularVelocity = 18
	ao.Responsiveness = 22
	ao.CFrame = CFrame.Angles(0, yaw, 0)
	ao.Parent = root
	hum.AutoRotate = false
	savedStates = {}
	for _, st in ipairs({ Enum.HumanoidStateType.FallingDown, Enum.HumanoidStateType.Ragdoll, Enum.HumanoidStateType.Climbing }) do
		savedStates[st] = hum:GetStateEnabled(st)
		pcall(function() hum:SetStateEnabled(st, false) end)
	end
	pcall(function() hum:ChangeState(Enum.HumanoidStateType.Freefall) end)
	playTrack("FlyIdle", 1, 1)
	playTrack("FlyForward", 0.01, 1)
	char:SetAttribute("Flying", true) -- her rig's Animate plays the wings-open take-off; BlessingSignatureFX + SeraphFlightFX draw the burst
	char:SetAttribute("SeraphStopReason", nil)
	if remote then remote:FireServer("start") end
	CAS:BindActionAtPriority("SeraphV2Down", function(_, state)
		downHeld = state == Enum.UserInputState.Begin or state == Enum.UserInputState.Change
		return Enum.ContextActionResult.Sink
	end, false, Enum.ContextActionPriority.High.Value, Enum.KeyCode.C, Enum.KeyCode.ButtonB)
end

local function toggle()
	if not switchOn() or not isSeraph() then return false end
	if os.clock() - lastToggle < 0.25 then return true end
	lastToggle = os.clock()
	if flying then stopFlight("button") else startFlight() end
	return true
end

-- ===== inputs =====
CAS:BindActionAtPriority("SeraphV2Toggle", function(_, state)
	if state ~= Enum.UserInputState.Begin then return Enum.ContextActionResult.Pass end
	if not switchOn() or not isSeraph() then return Enum.ContextActionResult.Pass end
	toggle()
	return Enum.ContextActionResult.Sink
end, false, Enum.ContextActionPriority.High.Value, Enum.KeyCode.Q, Enum.KeyCode.ButtonY)

-- the phone BLESSING button (SOPActionHUD -> _G.SOPKitAbility.use) goes straight here: no server round trip before take-off
task.spawn(function()
	for _ = 1, 120 do
		local api = rawget(_G, "SOPKitAbility")
		if type(api) == "table" and type(api.use) == "function" and not api.__seraphV2 then
			local orig = api.use
			api.use = function(...)
				if switchOn() and isSeraph() then toggle() return end
				return orig(...)
			end
			api.__seraphV2 = true
			return
		end
		task.wait(0.5)
	end
end)

-- the PC ability square (KitAbilityUI -> UseKitAbility -> KitAbilityHandler) and server orders come back on our remote
if remote then
	remote.OnClientEvent:Connect(function(what, a)
		if what == "toggle" then toggle()
		elseif what == "deny" then stopFlight("deny", true) if type(a) == "string" and a ~= "" then toast(a) end
		elseif what == "empty" then stopFlight("empty", true) meter = 0
		elseif what == "stop" then stopFlight(type(a) == "string" and a or "server", true)
		end
	end)
end

-- phone: a small down arrow left of the jump button while flying
local ui = Instance.new("ScreenGui")
ui.Name = "SeraphFlightV2UI"
ui.ResetOnSpawn = false
ui.IgnoreGuiInset = true
ui.DisplayOrder = 6
ui.Parent = lp:WaitForChild("PlayerGui")
local downBtn = Instance.new("TextButton")
downBtn.Name = "FlyDown"
downBtn.Text = ""
downBtn.AutoButtonColor = false
downBtn.AnchorPoint = Vector2.new(0.5, 0.5)
downBtn.Size = UDim2.fromOffset(58, 58)
downBtn.BackgroundColor3 = Color3.new(1, 1, 1)
downBtn.BackgroundTransparency = 0.25
downBtn.Visible = false
downBtn.Parent = ui
do
	local c = Instance.new("UICorner") c.CornerRadius = UDim.new(1, 0) c.Parent = downBtn
	local s = Instance.new("UIStroke") s.Color = Color3.fromHex("1E2A4A") s.Thickness = 2.5 s.Transparency = 0.1 s.Parent = downBtn
	for i, r in ipairs({ 40, -40 }) do -- a chevron made of two bars (no image upload)
		local b = Instance.new("Frame")
		b.AnchorPoint = Vector2.new(0.5, 0.5)
		b.Size = UDim2.fromOffset(22, 6)
		b.Position = UDim2.new(0.5, (i == 1) and -7 or 7, 0.5, 2)
		b.Rotation = r
		b.BackgroundColor3 = Color3.fromHex("1E2A4A")
		b.BorderSizePixel = 0
		b.Parent = downBtn
		local bc = Instance.new("UICorner") bc.CornerRadius = UDim.new(1, 0) bc.Parent = b
	end
end
local mobileDown = false
downBtn.InputBegan:Connect(function(i) if i.UserInputType == Enum.UserInputType.Touch or i.UserInputType == Enum.UserInputType.MouseButton1 then mobileDown = true end end)
downBtn.InputEnded:Connect(function(i) if i.UserInputType == Enum.UserInputType.Touch or i.UserInputType == Enum.UserInputType.MouseButton1 then mobileDown = false end end)
local function placeDownBtn()
	local pg = lp:FindFirstChild("PlayerGui")
	local tg = pg and pg:FindFirstChild("TouchGui")
	local jb = tg and tg:FindFirstChild("JumpButton", true)
	if jb and jb:IsA("GuiObject") and jb.AbsoluteSize.X > 0 then
		local p, s = jb.AbsolutePosition, jb.AbsoluteSize
		local inset = game:GetService("GuiService"):GetGuiInset()
		local d = math.clamp(s.X * 0.62, 44, 64)
		downBtn.Size = UDim2.fromOffset(d, d)
		downBtn.Position = UDim2.fromOffset(p.X - d * 0.75, p.Y + inset.Y + s.Y - d * 0.45)
	else
		local vs = Workspace.CurrentCamera.ViewportSize
		downBtn.Position = UDim2.fromOffset(vs.X - 190, vs.Y - 70)
	end
end

-- ===== the meter bar (white / celestial, above the hotbar where the Swimmer / Keyboard Warrior bars sit) =====
local bar = Instance.new("Frame")
bar.Name = "SeraphMeter"
bar.AnchorPoint = Vector2.new(0.5, 1)
bar.Position = UDim2.new(0.5, 0, 1, -98)
bar.Size = UDim2.fromOffset(300, 16)
bar.BackgroundColor3 = Color3.fromHex("F3F6FB")
bar.BorderSizePixel = 0
bar.Visible = false
bar.Parent = ui
local barStroke
do
	local c = Instance.new("UICorner") c.CornerRadius = UDim.new(1, 0) c.Parent = bar
	barStroke = Instance.new("UIStroke") barStroke.Color = Color3.fromHex("1E2A4A") barStroke.Thickness = 2.5 barStroke.Parent = bar
end
local fill = Instance.new("Frame")
fill.Name = "Fill"
fill.Size = UDim2.fromScale(1, 1)
fill.BackgroundColor3 = Color3.fromHex("36D6E7")
fill.BorderSizePixel = 0
fill.Parent = bar
do
	local c = Instance.new("UICorner") c.CornerRadius = UDim.new(1, 0) c.Parent = fill
	local g = Instance.new("UIGradient")
	g.Color = ColorSequence.new(Color3.fromRGB(190, 248, 255), Color3.fromHex("36D6E7"))
	g.Rotation = 90
	g.Parent = fill
end
local label = Instance.new("TextLabel")
label.BackgroundTransparency = 1
label.AnchorPoint = Vector2.new(0.5, 1)
label.Position = UDim2.new(0.5, 0, 0, -1)
label.Size = UDim2.fromOffset(160, 18)
label.Font = Enum.Font.FredokaOne
label.TextSize = 15
label.TextColor3 = Color3.fromHex("1E2A4A")
label.TextStrokeColor3 = Color3.new(1, 1, 1)
label.TextStrokeTransparency = 0.3
label.Text = "FLIGHT"
label.Parent = bar

-- ===== Nov 10 2026 TUNE (TuneNov10b): the NEW flight bar (the owner 4:44 PM: "the gui is overlapping with next item on mobile ... the gui
-- is super super ugly"). His house style: a small white panel, navy outline + text, an inner #F3F6FB track with a gold fill, FredokaOne,
-- rounded, small. It sits right above the hotbar, just left of the NEXT ITEM pill's slot (kept even while the pill is hidden, so the bar
-- never jumps), and lifts above anything it would still touch (the hotbar, its toggle, the Swimmer / KW meters, a meter item's pill,
-- your damage % panel), so it never sits on any of them, away from the phone's jump / item / blessing buttons. TuneNov10b = false -> the old bar.
local function tunedB() local b = RS:FindFirstChild("TuneNov10b") return b ~= nil and b:IsA("BoolValue") and b.Value == true end
local NAVY, INNER, GOLD = Color3.fromHex("1E2A4A"), Color3.fromHex("F3F6FB"), Color3.fromHex("F5B73B")
local fb = Instance.new("Frame")
fb.Name = "SeraphFlightBar"
fb.AnchorPoint = Vector2.new(0.5, 1)
fb.Position = UDim2.new(0.5, 0, 1, -140)
fb.Size = UDim2.fromOffset(196, 34)
fb.BackgroundColor3 = Color3.new(1, 1, 1)
fb.BorderSizePixel = 0
fb.Visible = false
fb.Parent = ui
local fbStroke
do
	local c = Instance.new("UICorner") c.CornerRadius = UDim.new(0, 10) c.Parent = fb
	fbStroke = Instance.new("UIStroke") fbStroke.Color = NAVY fbStroke.Thickness = 2.5 fbStroke.ApplyStrokeMode = Enum.ApplyStrokeMode.Border fbStroke.Parent = fb
end
local fbLabel = Instance.new("TextLabel")
fbLabel.Name = "Label"
fbLabel.BackgroundTransparency = 1
fbLabel.AnchorPoint = Vector2.new(0, 0.5)
fbLabel.Position = UDim2.new(0, 10, 0.5, 0)
fbLabel.Size = UDim2.new(0, 58, 0.62, 0)
fbLabel.Font = Enum.Font.FredokaOne
fbLabel.TextScaled = true
fbLabel.TextColor3 = NAVY
fbLabel.TextXAlignment = Enum.TextXAlignment.Left
fbLabel.Text = "FLIGHT"
fbLabel.Parent = fb
local fbTrack = Instance.new("Frame")
fbTrack.Name = "Track"
fbTrack.AnchorPoint = Vector2.new(1, 0.5)
fbTrack.Position = UDim2.new(1, -9, 0.5, 0)
fbTrack.Size = UDim2.new(1, -82, 0, 14)
fbTrack.BackgroundColor3 = INNER
fbTrack.BorderSizePixel = 0
fbTrack.ClipsDescendants = false
fbTrack.Parent = fb
do
	local c = Instance.new("UICorner") c.CornerRadius = UDim.new(1, 0) c.Parent = fbTrack
	local s = Instance.new("UIStroke") s.Color = NAVY s.Thickness = 1.5 s.Transparency = 0.55 s.Parent = fbTrack
end
local fbFill = Instance.new("Frame")
fbFill.Name = "Fill"
fbFill.Size = UDim2.fromScale(1, 1)
fbFill.BackgroundColor3 = GOLD
fbFill.BorderSizePixel = 0
fbFill.Parent = fbTrack
do
	local c = Instance.new("UICorner") c.CornerRadius = UDim.new(1, 0) c.Parent = fbFill
	local g = Instance.new("UIGradient")
	g.Color = ColorSequence.new(Color3.fromRGB(255, 214, 120), GOLD)
	g.Rotation = 90
	g.Parent = fbFill
end
local FB_STACK = { { "BackpackHUD", "Hotbar" }, { "BackpackHUD", "Toggle" }, { "BackpackHUD", "Overflow" }, { "BackpackHUD", "NextItemTimer", true },
	{ "KitAbilityUI", "WaterMeter" }, { "KitAbilityUI", "AirMeter" }, { "SOPMeterBar", "*" }, { "SOPDamagePercentHUD", "*" } }
local function fbShown(o, keepSlot)
	local pgx = lp:FindFirstChild("PlayerGui")
	local x = o
	while x and x ~= pgx do
		if x:IsA("ScreenGui") then return x.Enabled end
		if x:IsA("GuiObject") and not x.Visible and not (keepSlot and x == o) then return false end
		x = x.Parent
	end
	return false
end
local fbPlacedAt = -1
-- LookFixNov10d (assistant, Nov 10 2026 11:30 PM; the owner 11:29 PM: the bottom GUI is not aligned / organized): with
-- ReplicatedStorage.LookFixNov10d = true the flight bar is part of ONE centred column: exactly the NEXT ITEM pill's width and
-- height (it reads the pill's on-screen size), centred on the same axis, sitting the same 8-px gap above the pill (or above the
-- hotbar while the pill's slot is empty), same navy 3-px outline. The damage % panel that used to sit there is gone.
local function lookD() local v = RS:FindFirstChild("LookFixNov10d") return v ~= nil and v:IsA("BoolValue") and v.Value == true end
local function placeFlightBar(force)
	local now = os.clock()
	if not force and now - fbPlacedAt < 0.1 then return end
	fbPlacedAt = now
	local cam = Workspace.CurrentCamera
	local vp = cam and cam.ViewportSize or Vector2.new(1280, 720)
	local small = math.min(vp.X, vp.Y) < 500 -- phones (landscape)
	local W, H = small and 128 or 190, small and 26 or 34
	fb.Size = UDim2.fromOffset(W, H)
	fbLabel.Size = UDim2.new(0, small and 42 or 58, 0.6, 0)
	fbLabel.Position = UDim2.new(0, small and 8 or 11, 0.5, 0)
	fbTrack.Size = UDim2.new(1, small and -60 or -82, 0, small and 10 or 14)
	fbTrack.Position = UDim2.new(1, small and -8 or -10, 0.5, 0)
	-- every visible thing in the bottom-centre column (the NEXT ITEM pill counts even while hidden: its slot is kept)
	local rects, hot, ni = {}, nil, nil
	local pgx = lp:FindFirstChild("PlayerGui")
	if pgx then
		for _, a in ipairs(FB_STACK) do
			local g = pgx:FindFirstChild(a[1])
			if g then
				local list = {}
				if a[2] == "*" then for _, c in ipairs(g:GetChildren()) do if c:IsA("GuiObject") then table.insert(list, c) end end
				else local c = g:FindFirstChild(a[2]) if c and c:IsA("GuiObject") then table.insert(list, c) end end
				for _, c in ipairs(list) do
					local p, s = c.AbsolutePosition, c.AbsoluteSize
					if p and s and s.X > 2 and s.Y > 2 and fbShown(c, a[3]) and p.Y > vp.Y * 0.3 then
						local r = { l = p.X, t = p.Y, r = p.X + s.X, b = p.Y + s.Y }
						table.insert(rects, r)
						if a[2] == "Hotbar" then hot = r elseif a[2] == "NextItemTimer" then ni = r end
					end
				end
			end
		end
	end
	-- the spot: right above the hotbar, just LEFT of the NEXT ITEM slot (low on the screen, on the hotbar's own side, away from the
	-- phone's jump / item / blessing buttons on the right); then lifted above anything it would still touch
	local cx = vp.X / 2
	local right = (ni and ni.l or (cx - (small and 55 or 90))) - 8
	local bottom = hot and (hot.t - 8) or (vp.Y - (small and 60 or 100))
	local left = math.max(right - W, 12)
	right = left + W
	local dOn = lookD()
	if dOn then
		if ni and ni.r - ni.l > 20 then W, H = math.floor(ni.r - ni.l + 0.5), math.floor(ni.b - ni.t + 0.5) end
		local k = H / 34
		fb.Size = UDim2.fromOffset(W, H)
		fbLabel.Size = UDim2.new(0, math.floor(58 * k + 0.5), 0.6, 0)
		fbLabel.Position = UDim2.new(0, math.floor(11 * k + 0.5), 0.5, 0)
		fbTrack.Size = UDim2.new(1, -math.floor(82 * k + 0.5), 0, math.max(8, math.floor(14 * k + 0.5)))
		fbTrack.Position = UDim2.new(1, -math.floor(10 * k + 0.5), 0.5, 0)
		fbStroke.Thickness = 3
		local gap = math.max(6, math.floor(8 * k + 0.5))
		cx = ni and (ni.l + ni.r) / 2 or (hot and (hot.l + hot.r) / 2) or cx
		if hot and hot.r - hot.l < 4 then cx = vp.X / 2 end
		bottom = (ni and ni.t or (hot and hot.t or vp.Y - 60)) - gap
		left = cx - W / 2
		right = left + W
	end
	for _ = 1, 8 do
		local moved = false
		for _, r in ipairs(rects) do
			if r.l < right + 4 and r.r > left - 4 and r.t < bottom and r.b > bottom - H then bottom = r.t - 8 moved = true end
		end
		if not moved then break end
	end
	local gOff = ui.AbsolutePosition or Vector2.zero
	if dOn then -- centred on the screen's own centre line, like the hotbar and the NEXT ITEM pill
		fb.AnchorPoint = Vector2.new(0.5, 1)
		fb.Position = UDim2.new(0.5, 0, 0, math.floor(bottom - gOff.Y + 0.5))
		return
	end
	fb.AnchorPoint = Vector2.new(0, 1)
	fb.Position = UDim2.fromOffset(math.floor(left - gOff.X + 0.5), math.floor(bottom - gOff.Y + 0.5))
end
_G.SOPSeraphFlightBar = { place = placeFlightBar, bar = fb }
local shown = Core.METER_MAX
local function placeBar()
	-- reuse the slot DeviceLayout gives the Swimmer / Keyboard Warrior meters on this device
	local pg = lp:FindFirstChild("PlayerGui")
	local ka = pg and pg:FindFirstChild("KitAbilityUI")
	local ref = ka and (ka:FindFirstChild("AirMeter") or ka:FindFirstChild("WaterMeter"))
	if ref and ref:IsA("GuiObject") then
		bar.Position = ref.Position
		bar.AnchorPoint = ref.AnchorPoint
		local w = math.min(300, math.max(180, ref.AbsoluteSize.X > 0 and ref.AbsoluteSize.X * 0.85 or 300))
		bar.Size = UDim2.fromOffset(w, 16)
		if ka:IsA("ScreenGui") then ui.IgnoreGuiInset = ka.IgnoreGuiInset end
	end
end

-- server meter (authoritative) -> the local meter
local function readServerMeter()
	local m = lp:GetAttribute("SeraphMeter")
	if type(m) == "number" then
		if math.abs(m - meter) > 0.35 or not flying then meter = m end
	end
end
lp:GetAttributeChangedSignal("SeraphMeter"):Connect(readServerMeter)
lp:GetAttributeChangedSignal("InRound"):Connect(function()
	if not inRound() then stopFlight("round") setGlide(false) meter = Core.METER_MAX end
end)

-- ===== "up" held, on every device =====
-- (real client, run SV2A: reading Humanoid.Jump in Heartbeat alone missed about half the frames, the humanoid clears it after each
-- physics step). The PlayerModule's ControlModule writes Humanoid.Jump every render step (Space, A and the phone's jump button
-- alike), so it is sampled right after that, and its controllers are asked directly as a backup.
local controls = nil
task.spawn(function()
	local ps = lp:WaitForChild("PlayerScripts", 20)
	local pm = ps and ps:WaitForChild("PlayerModule", 20)
	if pm then pcall(function() controls = require(pm):GetControls() end) end
end)
local jumpHeld = false
pcall(function()
	RunService:BindToRenderStep("SeraphV2Jump", Enum.RenderPriority.Input.Value + 1, function()
		jumpHeld = hum ~= nil and hum.Jump == true
	end)
end)

-- ===== the step =====
local lastPlace = 0
local POLISH11 = (function() local v = game:GetService("ReplicatedStorage"):FindFirstChild("PolishNov11") return v ~= nil and v.Value == true end)() -- v(Nov 11 polish)
RunService.Heartbeat:Connect(function(dt)
	dt = math.min(dt, 0.1)
	local active = char ~= nil and switchOn() and isSeraph()
	if active and POLISH11 and not (root and root.Parent and hum) then active = false end -- v(Nov 11 polish): the body is still loading (no root yet) -> skip this step
	-- meter (local prediction between server updates)
	meter = Core.meter(meter, dt, flying, os.clock() - stopAt, gliding)
	-- UI
	local showAny = active and inRound() and (flying or meter < Core.METER_MAX - 0.05)
	local newUI = tunedB()
	local showBar = showAny and not newUI
	local showFB = showAny and newUI
	if showFB ~= fb.Visible then fb.Visible = showFB if showFB then shown = meter pcall(placeFlightBar, true) end end
	if showFB then
		pcall(placeFlightBar, false) -- (a layout hiccup must never stop the flight step below)
		shown = shown + (meter - shown) * Core.expo(14, dt)
		local fr = math.clamp(shown / Core.METER_MAX, 0, 1)
		fbFill.Size = UDim2.fromScale(fr, 1)
		fbFill.Visible = fr > 0.02
		local low = (not flying) and meter < Core.START_MIN
		fbFill.BackgroundTransparency = low and 0.5 or 0
		fbStroke.Color = (flying and meter < 1.5) and GOLD or NAVY
	end
	if showBar ~= bar.Visible then bar.Visible = showBar if showBar then placeBar() end end
	if showBar then
		shown = shown + (meter - shown) * Core.expo(14, dt)
		fill.Size = UDim2.fromScale(math.clamp(shown / Core.METER_MAX, 0, 1), 1)
		local low = (not flying) and meter < Core.START_MIN
		fill.BackgroundTransparency = low and 0.45 or 0
		barStroke.Color = (flying and meter < 1.5) and Color3.fromHex("F5B73B") or Color3.fromHex("1E2A4A")
	end
	local wantDown = flying and UIS.TouchEnabled
	if wantDown ~= downBtn.Visible then downBtn.Visible = wantDown if not wantDown then mobileDown = false end end
	if wantDown and os.clock() - lastPlace > 1 then lastPlace = os.clock() placeDownBtn() end
	if not active then
		if flying then stopFlight("kit") end
		if gliding then setGlide(false) end
		return
	end
	if flying then
		local why = blocked()
		if why then stopFlight(why) return end
		if meter <= 0 then stopFlight("empty") toast("Out of flight! Gliding down") return end
		local fm = foreignMover()
		if fm then stopFlight("hit") return end -- knocked (or an item's own move took over): the flight ends, the glide catches her
		flyT += dt
		local cam = Workspace.CurrentCamera
		local look = cam.CFrame.LookVector
		local flat = Vector3.new(look.X, 0, look.Z)
		flat = flat.Magnitude > 1e-3 and flat.Unit or Vector3.new(0, 0, -1)
		local right = Vector3.new(-flat.Z, 0, flat.X)
		local md = hum.MoveDirection
		local fwd, side = md:Dot(flat), md:Dot(right)
		local up = jumpHeld or hum.Jump or UIS:IsKeyDown(Enum.KeyCode.Space)
		pcall(function() up = up or UIS:IsGamepadButtonDown(Enum.UserInputType.Gamepad1, Enum.KeyCode.ButtonA) end)
		if not up and controls then
			pcall(function()
				local ac = controls.activeController
				up = (ac and ac:GetIsJumping()) or (controls.touchJumpController ~= nil and controls.touchJumpController:GetIsJumping()) or false
			end)
		end
		local down = downHeld or mobileDown
		local vert = (up and 1 or 0) - (down and 1 or 0)
		vel = Core.step(vel, root.Position, look, { fwd = fwd, side = side, vert = vert }, dt, flyT, box)
		lv.VectorVelocity = vel
		local holding = char:FindFirstChildOfClass("Tool") ~= nil
		local bank, lean
		yaw, bank, lean = Core.facing(vel, look, yaw, dt, holding)
		ao.CFrame = CFrame.Angles(0, yaw, 0) * CFrame.Angles(lean, 0, bank)
		local speed = Vector3.new(vel.X, 0, vel.Z).Magnitude
		local blend = math.clamp(speed / (Core.CRUISE * 0.6), 0, 1)
		playTrack("FlyIdle", 1 - blend, 1)
		playTrack("FlyForward", blend, math.clamp(0.8 + speed / Core.CRUISE * 0.5, 0.8, 1.3))
		-- landing: coming down onto something solid
		if flyT > Core.LAND_MIN_TIME and vel.Y <= 1 and vert <= 0 and groundDist(Core.LAND_DIST + 0.5) <= Core.LAND_DIST then
			stopFlight("land")
		end
		return
	end
	-- passive glide
	local can = not blocked() and not foreignMover() and not downHeld
	local vy = root.AssemblyLinearVelocity.Y
	local st = hum:GetState()
	if can and (st == Enum.HumanoidStateType.Freefall) and (gliding or vy < Core.GLIDE_TRIGGER_VY) then
		local need = gliding and Core.GLIDE_KEEP_DROP or Core.GLIDE_MIN_DROP
		if groundDist(need + 0.5) > need then
			setGlide(true)
			local nvy = Core.glideVy(vy, dt, Workspace.Gravity)
			if nvy then
				local v = root.AssemblyLinearVelocity
				root.AssemblyLinearVelocity = Vector3.new(v.X, nvy, v.Z)
			end
			return
		end
	end
	if gliding then setGlide(false) end
end)

-- ===== character life =====
local function bind(c)
	if flying then stopFlight("respawn", true) end
	clearConstraints()
	flying, gliding, downHeld, mobileDown = false, false, false, false
	tracks = {}
	char = c
	hum = c:WaitForChild("Humanoid", 10)
	root = c:WaitForChild("HumanoidRootPart", 10)
	animator = hum and hum:WaitForChild("Animator", 10)
	meter = Core.METER_MAX
	readServerMeter()
	if not hum or not root then char = nil return end
	hum.Died:Connect(function()
		if char == c then stopFlight("dead", true) setGlide(false) char = nil end
	end)
	-- the body swap at the pillar (KitMorph) keeps the same character model but can replace parts: re-read them
	c.ChildAdded:Connect(function(ch)
		if char ~= c then return end
		if ch.Name == "HumanoidRootPart" and ch:IsA("BasePart") then stopFlight("morph", false) root = ch end
		if ch:IsA("Humanoid") then stopFlight("morph", false) hum = ch animator = ch:WaitForChild("Animator", 5) tracks = {} end
	end)
end
if lp.Character then task.spawn(bind, lp.Character) end
lp.CharacterAdded:Connect(bind)
lp.CharacterRemoving:Connect(function(c) if c == char then stopFlight("respawn", true) char = nil end end)

_G.SOPSeraphFlightV2 = {
	toggle = toggle,
	state = function() return { flying = flying, gliding = gliding, meter = meter, flyT = flyT, vel = vel, yaw = yaw } end,
}
