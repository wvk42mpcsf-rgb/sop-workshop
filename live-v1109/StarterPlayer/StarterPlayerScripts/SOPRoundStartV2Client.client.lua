-- SOPRoundStartV2Client (assistant, Nov 10 2026, overnight "round start remake"). CLIENT LOOK ONLY: nothing here touches knockback,
-- items, odds, blessings or who wins; it only listens to what the game already sends (RoundUIEvent RoundBanner / Countdown /
-- RoundStart / AliveCount / KillFeed / WaterDeath / SuddenDeath / Winner / Intermission, the LastHitBy the server's KnockTag puts on
-- every fighter's body) and draws its own ScreenGui (PlayerGui.SOPRoundStartV2GUI). RoundSystem and RoundUI are not edited.
-- the owner, Nov 9: the round start is the worst part, "too complicated esp for kids". What this adds:
--  1. PILLAR INTRO (FIGHT! -> 3-2-1, while everyone is frozen): the camera starts high over the arena so you see every pillar and
--     everyone on them, then swoops down onto YOUR pillar and lands exactly where your normal camera was, before GO!. A white chip
--     says "12 PLAYERS / LAST ONE STANDING WINS". Off with Reduced Motion / Camera Shake off, or RoundStartV2 CameraIntro = false.
--     Safety: the camera is always handed back (Custom, your body) at GO!, on death, on a new body, or after 3.6 s, whatever comes first.
--  2. GO! HINT: when the server's start item (SOPRoundStartV2, default Hover Board) lands in your hand at GO!, one line says how to use
--     it on THIS device ("CLICK TO RIDE" / "TAP ITEM TO RIDE" / "PRESS R2 TO RIDE") for 2.5 s. Only on a player's first 3 rounds
--     (RoundsPlayed <= 3), skipped while the tutorial shows its card. RoundStartV2 GoHint = false = never.
--  3. CALLOUTS (top chip, 1.6 s): the round's FIRST KNOCKOFF ("Ben knocked off Sam"), then "11 LEFT" each time someone is out,
--     down to 4 (FINAL 3 / FINAL 2 already have their own big callouts). Not shown to the player who just went out.
--     OFF BY DEFAULT since v953: the owner, Nov 9 ~10:57 PM, "Remove the unnecessary AI text you overly spam in the game like the
--     'You knocked off' ... the kill cam is Alr there and so is the top right kill count". RoundStartV2 Callouts = true turns them on.
-- Look: white panel, gold #F5B73B outline, navy #1E2A4A FredokaOne, slate #5A6785 sub line. No emoji, no uploads (existing icons).
-- SWITCH: ReplicatedStorage.RoundStartV2 (BoolValue) false = all of this is off. ROLLBACK: delete this script.
local Players = game:GetService("Players")
local RS = game:GetService("ReplicatedStorage")
local okHP_, HP_ = pcall(function() return require(game:GetService("ReplicatedStorage"):WaitForChild("HudPlan", 10)) end)
local function gfx() return okHP_ and HP_ ~= nil and HP_.on() end -- GuiFixNov11b (task e3b33d95): the HUD screen plan (ReplicatedStorage.HudPlan)
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")
local UIS = game:GetService("UserInputService")
local Workspace = game:GetService("Workspace")

local player = Players.LocalPlayer
if not player then return end
local pg = player:WaitForChild("PlayerGui")
local flag = RS:WaitForChild("RoundStartV2", 20)
local event = RS:WaitForChild("RoundUIEvent", 20)
if not event then return end
local DP = nil
pcall(function() DP = require(RS:WaitForChild("DeviceProfile", 10)) end)
local F = nil
pcall(function() F = require(RS:WaitForChild("SOPFeelCore", 10)) end)

local WHITE = Color3.new(1, 1, 1)
local NAVY = Color3.fromHex("1E2A4A")
local SLATE = Color3.fromHex("5A6785")
local GOLD = Color3.fromHex("F5B73B")
local FONT = Enum.Font.FredokaOne
local ICON_ALIVE = "rbxassetid://112165457602369" -- the HUD's ALIVE icon (CenterPopupV2 hud_alive)
local ICON_SPLASH = "rbxassetid://112071342623441" -- the HUD's splash icon (CenterPopupV2 hud_splash)
local ICON_TROPHY = "rbxassetid://125136464314563" -- the HUD's trophy (CenterPopupV2 hud_trophy)
local ICON_BOARD = "rbxassetid://81281742400896" -- the Hover Board's own item icon (ExtraDefs_Movement)

local function on() return flag ~= nil and flag.Value == true end
local function opt(name) return on() and flag:GetAttribute(name) ~= false end
local function optIn(name) return on() and flag:GetAttribute(name) == true end -- off unless switched on
local function inRound() return player:GetAttribute("InRound") == true end
local function motionOff() return F ~= nil and F.motionOff() end

local function new(cls, props, parent)
	local o = Instance.new(cls)
	for k, v in pairs(props) do o[k] = v end
	if parent then o.Parent = parent end
	return o
end
local function tw(o, t, props, style, dir)
	local x = TweenService:Create(o, TweenInfo.new(t, style or Enum.EasingStyle.Quad, dir or Enum.EasingDirection.Out), props)
	x:Play()
	return x
end

-- ===== gui =====
local old = pg:FindFirstChild("SOPRoundStartV2GUI")
if old then old:Destroy() end
local gui = new("ScreenGui", { Name = "SOPRoundStartV2GUI", ResetOnSpawn = false, IgnoreGuiInset = true, DisplayOrder = 49,
	ZIndexBehavior = Enum.ZIndexBehavior.Sibling }, pg)
local function topY() return ((DP and DP.TopInset) or 58) + 84 end
local function baseScale() -- each chip scales about its own anchor (a ScreenGui-wide UIScale would move scale-positioned chips)
	local s = (DP and DP.HudScale) or 1
	if DP and DP.IsPhone then s = math.min(s, 0.72) end
	-- GuiFixNov11b: phones 0.56 (the chip sits in the top lane above the 3-2-1 badge; at 0.72 they crossed)
	if DP and DP.IsPhone and gfx() then s = math.min(s, 0.56) end
	return math.clamp(s, 0.55, 1.4)
end
-- the new-player tutorial (SOPTutorialClient) uses the same top slot on a player's first round: stay out of its way
local function tutorialRound()
	local tf = RS:FindFirstChild("NewPlayerTutorial")
	return tf ~= nil and tf.Value == true and player:GetAttribute("SOPTutorialDone") == false
end
local function tutorialCardUp() return shared.SOPTutorialCardUp == true end

-- a white chip: icon disc on the left, big navy title, slate sub line, gold outline
local function makeChip(name, w, h)
	local chip = new("Frame", { Name = name, AnchorPoint = Vector2.new(0.5, 0), Size = UDim2.fromOffset(w, h), BackgroundColor3 = WHITE,
		Visible = false, Active = false, Selectable = false }, gui)
	new("UICorner", { CornerRadius = UDim.new(0, 18) }, chip)
	new("UIStroke", { Color = GOLD, Thickness = 4, ApplyStrokeMode = Enum.ApplyStrokeMode.Border }, chip)
	new("UIGradient", { Rotation = 90, Color = ColorSequence.new(WHITE, Color3.fromHex("F3F6FB")) }, chip)
	local sc = new("UIScale", { Scale = 1 }, chip)
	local disc = new("Frame", { Name = "Disc", AnchorPoint = Vector2.new(0, 0.5), Position = UDim2.new(0, 12, 0.5, 0),
		Size = UDim2.fromOffset(h - 22, h - 22), BackgroundColor3 = GOLD }, chip)
	new("UICorner", { CornerRadius = UDim.new(1, 0) }, disc)
	local icon = new("ImageLabel", { Name = "Icon", AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5),
		Size = UDim2.fromScale(0.72, 0.72), BackgroundTransparency = 1, ScaleType = Enum.ScaleType.Fit, Image = "" }, disc)
	local title = new("TextLabel", { Name = "Title", Position = UDim2.new(0, h + 2, 0, 8), Size = UDim2.new(1, -(h + 16), 0.56, -6),
		BackgroundTransparency = 1, Font = FONT, Text = "", TextColor3 = NAVY, TextScaled = true, TextXAlignment = Enum.TextXAlignment.Left }, chip)
	new("UITextSizeConstraint", { MaxTextSize = 40 }, title)
	local sub = new("TextLabel", { Name = "Sub", Position = UDim2.new(0, h + 2, 0.56, 0), Size = UDim2.new(1, -(h + 16), 0.44, -10),
		BackgroundTransparency = 1, Font = FONT, Text = "", TextColor3 = SLATE, TextScaled = true, TextXAlignment = Enum.TextXAlignment.Left }, chip)
	new("UITextSizeConstraint", { MaxTextSize = 24 }, sub)
	return { frame = chip, scale = sc, icon = icon, title = title, sub = sub, seq = 0, w = w, h = h }
end
local intro = makeChip("IntroChip", 430, 92)
local callout = makeChip("CalloutChip", 470, 92)
local hint = makeChip("GoHint", 420, 84)
hint.frame.AnchorPoint = Vector2.new(0.5, 1)

local function place()
	-- GuiFixNov11b: the intro / callout chips live in the shared top-centre lane (HudPlan "announce", under the round's
	-- status row): they sat in the middle of the 3-2-1 badge on phones (real client 874x402 / 750x381 / 667x375)
	if gfx() then
		HP_.join("announce", intro.frame, 2)
		HP_.join("announce", callout.frame, 2)
	else
		intro.frame.Position = UDim2.new(0.5, 0, 0, topY())
		callout.frame.Position = UDim2.new(0.5, 0, 0, topY())
	end
	hint.frame.Position = UDim2.new(0.5, 0, 0.78, 0)
end
place()
if DP and DP.Changed then DP.Changed:Connect(place) end

local function showChip(c, icon, titleText, subText, dur, width)
	c.seq += 1
	local my = c.seq
	c.icon.Image = icon or ""
	c.title.Text = titleText
	c.sub.Text = subText or ""
	local hasSub = subText ~= nil and subText ~= ""
	c.sub.Visible = hasSub
	-- no sub line: the title fills the chip's height (a short "10 LEFT" chip is narrower too)
	c.title.Size = hasSub and UDim2.new(1, -(c.h + 16), 0.56, -6) or UDim2.new(1, -(c.h + 16), 1, -16)
	c.frame.Size = UDim2.fromOffset(width or c.w, c.h)
	c.frame.Visible = true
	c.frame.BackgroundTransparency = 0
	local b = baseScale()
	if F and F.reduced() then c.scale.Scale = b else c.scale.Scale = 0.3 * b tw(c.scale, 0.28, { Scale = b }, Enum.EasingStyle.Back) end
	if dur then
		task.delay(dur, function()
			if c.seq ~= my then return end
			tw(c.scale, 0.18, { Scale = 0.6 * baseScale() }, Enum.EasingStyle.Quad, Enum.EasingDirection.In)
			task.delay(0.18, function() if c.seq == my then c.frame.Visible = false end end)
		end)
	end
	return my
end
local function hideChip(c) c.seq += 1 c.frame.Visible = false end

-- ===== 1. pillar intro =====
local cam = Workspace.CurrentCamera
local introSeq = 0
local introActive = false
local function myHum()
	local ch = player.Character
	return ch and ch:FindFirstChildOfClass("Humanoid"), ch and ch:FindFirstChild("HumanoidRootPart")
end
local function endIntro()
	if not introActive then return end
	introActive = false
	introSeq += 1
	pcall(function() RunService:UnbindFromRenderStep("SOPRoundStartV2Intro") end)
	pcall(function()
		cam = Workspace.CurrentCamera
		if cam.CameraType == Enum.CameraType.Scriptable then cam.CameraType = Enum.CameraType.Custom end
		local hum = myHum()
		if hum and (cam.CameraSubject == nil or not cam.CameraSubject:IsDescendantOf(Workspace)) then cam.CameraSubject = hum end
	end)
end
local function arenaCenter(fallbackY)
	local arena = Workspace:FindFirstChild("Arena")
	local sum, n = Vector3.zero, 0
	if arena then
		for _, c in ipairs(arena:GetChildren()) do
			if string.match(c.Name, "^Outer%d+$") then
				local ok, cf = pcall(function() return c:GetPivot() end)
				if ok and cf then sum += cf.Position n += 1 end
			end
		end
	end
	if n == 0 then return Vector3.new(200, fallbackY, 0) end
	local c = sum / n
	return Vector3.new(c.X, fallbackY, c.Z)
end
local function ease(a) -- quint in-out
	if a < 0.5 then return 16 * a ^ 5 end
	return 1 - ((-2 * a + 2) ^ 5) / 2
end
local INTRO_T = 2.4
local function startIntro()
	if introActive or not opt("CameraIntro") or motionOff() or not inRound() then return end
	cam = Workspace.CurrentCamera
	if not cam or cam.CameraType ~= Enum.CameraType.Custom then return end
	local hum, root = myHum()
	if not hum or not root then return end
	local endCF = cam.CFrame
	local rp = root.Position
	local c = arenaCenter(rp.Y)
	local d = Vector3.new(rp.X - c.X, 0, rp.Z - c.Z)
	d = d.Magnitude > 1 and d.Unit or Vector3.new(0, 0, 1)
	local p0 = c - d * 70 + Vector3.new(0, 150, 0)
	local startCF = CFrame.lookAt(p0, c + d * 25)
	introActive = true
	introSeq += 1
	local my = introSeq
	local t0 = os.clock()
	cam.CameraType = Enum.CameraType.Scriptable
	cam.CFrame = startCF
	if F then pcall(F.sound, "ClothWhoosh", 0.45, "SFX", { var = 0.05 }) end
	RunService:BindToRenderStep("SOPRoundStartV2Intro", Enum.RenderPriority.Camera.Value + 1, function()
		if my ~= introSeq then return end
		local a = math.clamp((os.clock() - t0) / INTRO_T, 0, 1)
		cam.CFrame = startCF:Lerp(endCF, ease(a))
		if a >= 1 then endIntro() end
	end)
	task.delay(3.6, function() if my == introSeq then endIntro() end end) -- hard failsafe
end
player.CharacterAdded:Connect(function() endIntro() end)

local function countFighters()
	local n = 0
	for _, p in ipairs(Players:GetPlayers()) do if p:GetAttribute("InRound") == true then n += 1 end end
	local bots = Workspace:FindFirstChild("Bots")
	if bots then
		for _, b in ipairs(bots:GetChildren()) do
			local h = b:IsA("Model") and b:GetAttribute("IsBot") and b:FindFirstChildOfClass("Humanoid")
			if h and h.Health > 0 then n += 1 end
		end
	end
	return n
end
local introChipSeq = nil
local function showIntroChip()
	local n = countFighters()
	local my = showChip(intro, ICON_TROPHY, (n > 1 and (n .. " PLAYERS") or "GET READY"), "LAST ONE STANDING WINS")
	introChipSeq = my
	task.spawn(function() -- bots can replicate a moment late: keep the number honest for a second
		for _ = 1, 5 do
			task.wait(0.25)
			if intro.seq ~= my then return end
			local m = countFighters()
			if m > 1 then intro.title.Text = m .. " PLAYERS" end
		end
	end)
	task.delay(4.2, function() if intro.seq == my then hideChip(intro) end end) -- failsafe if GO! never comes
end

-- ===== 2. GO! hint for the start item =====
local function deviceVerb(touchWord)
	local last = UIS:GetLastInputType()
	local pad = last and string.find(tostring(last), "Gamepad") ~= nil
	if pad or (DP and DP.IsConsole) then return "PRESS R2" end
	if (DP and DP.IsTouch) and not UIS.MouseEnabled then return touchWord end
	if UIS.TouchEnabled and not UIS.KeyboardEnabled then return touchWord end
	return "CLICK"
end
local goAt = 0
local function hookStartItem(char)
	if not char then return end
	char.ChildAdded:Connect(function(c)
		if not (c:IsA("Tool") and c:GetAttribute("SOPStartItem") == true) then return end
		if not opt("GoHint") or not inRound() or os.clock() - goAt > 3 then return end
		if (tonumber(player:GetAttribute("RoundsPlayed")) or 0) > 3 then return end -- new players only: no text for veterans
		if tutorialRound() or tutorialCardUp() then return end -- the new-player tutorial says it on its own card
		local nm = string.upper(c.Name)
		local verb = string.find(nm, "BOARD") and "RIDE" or "USE"
		local ic = (c.TextureId ~= "" and c.TextureId) or (verb == "RIDE" and ICON_BOARD) or ICON_SPLASH
		showChip(hint, ic, nm .. "!", deviceVerb("TAP ITEM") .. " TO " .. verb .. " AT SOMEONE", 2.5)
	end)
end
pcall(function()
	if player.Character then hookStartItem(player.Character) end
	player.CharacterAdded:Connect(hookStartItem)
end)

-- ===== 3. callouts =====
local hits = {} -- [victim name as the kill feed writes it] = hitter name (from the server's LastHitBy, like RoundUI's kill feed)
local hookedBodies = setmetatable({}, { __mode = "k" })
local function feedName(model)
	local plr = Players:GetPlayerFromCharacter(model)
	if plr then return plr.Name end
	return model:GetAttribute("BotName") or model.Name
end
local function hitterName(n)
	if Players:FindFirstChild(n) then return n end
	local bots = Workspace:FindFirstChild("Bots")
	local m = bots and bots:FindFirstChild(n)
	return (m and m:GetAttribute("BotName")) or n
end
local function hookBody(model)
	if hookedBodies[model] or not model:IsA("Model") then return end
	hookedBodies[model] = true
	local function read()
		local who = feedName(model)
		local n = model:GetAttribute("LastHitBy")
		if type(n) == "string" and n ~= "" then
			local hn = hitterName(n)
			if hn ~= who then hits[who] = hn end
		end
	end
	pcall(function() -- never let the callout helper take the rest of this script down
		model:GetAttributeChangedSignal("LastHitTime"):Connect(read)
		model:GetAttributeChangedSignal("LastHitBy"):Connect(read)
		read()
	end)
end
local function hookPlayer(p)
	if p.Character then hookBody(p.Character) end
	p.CharacterAdded:Connect(hookBody)
end
pcall(function()
	Players.PlayerAdded:Connect(hookPlayer)
	for _, p in ipairs(Players:GetPlayers()) do hookPlayer(p) end
end)
local function hookBots(f)
	for _, b in ipairs(f:GetChildren()) do hookBody(b) end
	f.ChildAdded:Connect(hookBody)
end
pcall(function()
	if Workspace:FindFirstChild("Bots") then hookBots(Workspace.Bots) end
	Workspace.ChildAdded:Connect(function(c) if c.Name == "Bots" then hookBots(c) end end)
end)

local live, firstDone, waterOn, lastAlive = false, false, false, nil
local outNames = {} -- names already called out this round (a death can arrive as both WaterDeath and KillFeed)
local function onOut(victim)
	if not live or not optIn("Callouts") or not inRound() then return end
	if tutorialCardUp() then outNames[victim or ""] = true firstDone = true return end -- a tutorial card holds the top slot
	if not victim or victim == "" or outNames[victim] then return end
	outNames[victim] = true
	if victim == player.Name then firstDone = true return end -- you get ELIMINATED! instead
	if not firstDone and not waterOn then
		firstDone = true
		local by = hits[victim]
		local subText
		if by == player.Name then subText = "You knocked off " .. victim .. "!"
		elseif by then subText = by .. " knocked off " .. victim
		else subText = victim .. " fell in!" end
		showChip(callout, ICON_SPLASH, by and "FIRST KNOCKOFF!" or "FIRST ONE OUT!", subText, 1.8)
		if F then pcall(F.sound, "BodyImpact2", 0.5, "SFX", { var = 0.05 }) end
		return "first"
	end
	return "out"
end

event.OnClientEvent:Connect(function(action, text)
	if action == "RoundBanner" then
		live, firstDone, waterOn, lastAlive = false, false, false, nil
		table.clear(outNames)
		if on() and inRound() then
			if not tutorialRound() then showIntroChip() end -- a first-round player gets the tutorial card there instead
			startIntro()
		end
	elseif action == "Countdown" then
		if text == "GO!" then
			goAt = os.clock()
			endIntro()
			if introChipSeq and intro.seq == introChipSeq then
				local my = intro.seq
				-- v(Nov 11 polish, messages): the real client (1280x720 and 932x430) showed this chip sitting right on top of GO! for its last
				-- 0.6 s; with PolishNov11 on it leaves the moment GO! shows. Off: as before.
				local pv = RS:FindFirstChild("PolishNov11")
				task.delay((pv and pv.Value == true) and 0 or 0.6, function() if intro.seq == my then hideChip(intro) end end)
			end
		end
	elseif action == "RoundStart" then
		live = true
		endIntro()
	elseif action == "AliveCount" then
		local n = tonumber(type(text) == "string" and string.match(text, "^(%d+)") or text)
		if not n or not live then return end
		if lastAlive and n < lastAlive and n >= 4 and optIn("Callouts") and inRound() and not tutorialCardUp() then
			-- the first knockoff's chip carries the count; every later out gets its own "N LEFT" chip
			if callout.frame.Visible and string.find(callout.title.Text, "FIRST", 1, true) and not string.find(callout.sub.Text, "LEFT", 1, true) then
				callout.sub.Text = callout.sub.Text .. "  -  " .. n .. " LEFT"
			else
				showChip(callout, ICON_ALIVE, n .. " LEFT", nil, 1.4, 270)
			end
		end
		lastAlive = n
	elseif action == "KillFeed" then
		if type(text) ~= "string" then return end
		local who, rest = string.match(text, "^(.-) was eliminated! (.*)$")
		if who and rest == "" then onOut(who) end
	elseif action == "WaterDeath" then
		if type(text) ~= "string" then return end
		local who = string.match(text, "^(.-) drowned!$")
		if who then onOut(who) end
	elseif action == "SuddenDeath" or action == "WaterRising" then
		waterOn = true
	elseif action == "Winner" or action == "Intermission" or action == "ResetToLobby" then
		live = false
		endIntro()
		hideChip(intro) hideChip(hint)
		if action ~= "Winner" then hideChip(callout) table.clear(hits) end
	end
end)
