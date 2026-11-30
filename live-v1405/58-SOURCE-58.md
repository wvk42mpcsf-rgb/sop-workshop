# v1405 source pack 58

Dated Nov 29, 2026 reference, exported Nov 29. Not the current game. Redacted placeholders must never be deployed. These are excerpts from separate scripts, not one executable file. Use the script index to find every part and its original path. No code has been changed.

## s0559-part-1

Path: `StarterPlayer/StarterPlayerScripts/SOPRoundStartV2Client.client.lua`

Class: LocalScript. Source line 1; part 1 of 1. Full script SHA-256: `67e150fd22db27895f8dbbb516fee161233b0147be059c8dd0605162365168d1`.

````lua
-- SOPRoundStartV2Client (Tab, Nov 10 2026, overnight "round start remake"). CLIENT LOOK ONLY: nothing here touches knockback,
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
	new("UIStroke", { Color = Color3.fromHex("15131F"), Thickness = 4, ApplyStrokeMode = Enum.ApplyStrokeMode.Border }, chip)
	new("UIGradient", { Rotation = 90, Color = ColorSequence.new(WHITE, Color3.fromHex(name == "GoHint" and "FFF4DC" or name == "CalloutChip" and "F0E8FF" or "E6F2FF")) }, chip)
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
	new("UITextSizeConstraint", { MaxTextSize = 22, MinTextSize = 14 }, sub)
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
		if not opt("CameraIntro") or motionOff() or not inRound() then endIntro() return end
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
	-- Automatic new-player teaching hints are off; normal round status/callouts stay unchanged.
	if true then return end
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

-- v251c (batch 16, overnight): spectators who fought this round keep the callout
-- chips (FIRST KNOCKOFF / "N LEFT"). wasFighter is set at RoundStart, when the
-- server has already marked fighters InRound; mid-round joiners and AFK lobby
-- players never set it, so they never get a false FIRST KNOCKOFF chip.
local live, firstDone, waterOn, lastAlive, wasFighter = false, false, false, nil, false
local outNames = {} -- names already called out this round (a death can arrive as both WaterDeath and KillFeed)
local function onOut(victim)
	if not live or not optIn("Callouts") or not (inRound() or wasFighter) then return end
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
		live, firstDone, waterOn, lastAlive, wasFighter = false, false, false, nil, false
		table.clear(outNames)
		if on() and inRound() then
			-- Recurring rule chip removed; camera intro and countdown are unchanged.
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
		wasFighter = inRound()
		endIntro()
	elseif action == "AliveCount" then
		local n = tonumber(type(text) == "string" and string.match(text, "^(%d+)") or text)
		if not n or not live then return end
		if lastAlive and n < lastAlive and n >= 4 and optIn("Callouts") and (inRound() or wasFighter) and not tutorialCardUp() then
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
````

## s0560-part-1

Path: `StarterPlayer/StarterPlayerScripts/SOPSeaLife.client.lua`

Class: LocalScript. Source line 1; part 1 of 1. Full script SHA-256: `97b0c644b8d1c97c09b820a488ba60e7e95d33a27d20772eff1d217ece066dba`.

````lua
-- SOPSeaLife (Tab, SOP Test v314, Oct 18 2026, overnight). CLIENT ONLY, LOOKS ONLY: ambient life around the arena.
-- the owner asked for "good and innovative stuff" + polish. The sea and sky were empty. Now:
--   * SEAGULLS: 3 gulls circle high over the arena (slow loops, a few wing flaps then a glide, banking into the turn).
--     They always fly well above the water, so while the flood rises they climb with it.
--   * JUMPING FISH: every few seconds a fish (sometimes a little school of 2-3) leaps out of the calm sea in an arc and
--     dives back in, with a small quiet splash in and out (WaterFX's own splash). Only while the sea is calm at sea level:
--     no fish while the water rises (the flood is the danger, not a fish tank).
-- Everything is local to this screen in workspace.SOPSeaLife: Anchored, CanCollide / CanTouch / CanQuery off, no shadow,
-- so nothing can be hit, stood on, aimed at or clicked. No remotes, no server, no gameplay, no sound.
-- Settings: Low Detail or Disable Visual Effects -> no gulls, no fish. Reduced Motion -> gulls glide (no flapping), no fish.
-- ROLLBACK: StarterPlayer.StarterPlayerScripts.SOPSeaLife.Disabled = true.
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local RS = game:GetService("ReplicatedStorage")
local player = Players.LocalPlayer

local CX, CZ = 200, 0
local SEA_Y = 0
local MAX_Y = 195
local GULL_ABOVE_WATER = 70 -- a gull never flies lower than this above the water
local PILLARS_R = 170       -- outer pillar ring radius (12 pillars) + the middle one at the centre
local PILLAR_CLEAR = 24     -- a fish never leaps within this many studs of a pillar's centre

local old = workspace:FindFirstChild("SOPSeaLife")
if old then old:Destroy() end
local folder = Instance.new("Folder")
folder.Name = "SOPSeaLife"
if not pcall(function() folder.Parent = workspace end) then folder.Parent = workspace.Terrain end
folder:SetAttribute("FishJumps", 0)

local function attr(n) return player and player:GetAttribute(n) end
local function fxOff() return attr("LowDetailMode") == true or attr("DisableVisualEffects") == true end
local function still() return attr("ReducedMotion") == true end

local function vpart(name, size, color, cls)
	local p = Instance.new(cls or "Part")
	p.Name = name
	p.Anchored = true
	p.CanCollide = false
	p.CanTouch = false
	p.CanQuery = false
	p.CastShadow = false
	p.Massless = true
	p.Material = Enum.Material.SmoothPlastic
	p.Size = size
	p.Color = color
	p.Transparency = 1
	p.CFrame = CFrame.new(CX, -500, CZ)
	p.Parent = folder
	return p
end
local function ball(p) local m = Instance.new("SpecialMesh") m.MeshType = Enum.MeshType.Sphere m.Parent = p return p end

---------------------------------------------------------------- where the water is (read only, the same rule as WaterFX)
local rising, pct = false, 0
local killPlane, nextLook = nil, 0
local function findKillPlane()
	local arena = workspace:FindFirstChild("Arena")
	local wc = arena and arena:FindFirstChild("WaterController")
	return wc and wc:FindFirstChild("KillPlane")
end
local function waterY()
	local now = os.clock()
	if (not killPlane or not killPlane.Parent) and now >= nextLook then killPlane = findKillPlane() nextLook = now + 2 end
	if killPlane and killPlane.Parent and killPlane.CFrame.Position.Y > -40 then
		return math.max(SEA_Y, killPlane.CFrame.Position.Y - 1)
	elseif rising then
		return math.max(SEA_Y, MAX_Y * math.clamp(pct / 100, 0, 1))
	end
	return SEA_Y
end
task.spawn(function()
	local event = RS:WaitForChild("RoundUIEvent", 10)
	if not event then return end
	event.OnClientEvent:Connect(function(action, v)
		if action == "WaterRising" or action == "SuddenDeath" then rising = true pct = 0
		elseif action == "WaterLevel" then pct = tonumber(v) or pct
		elseif action == "ResetToLobby" or action == "Winner" then rising = false pct = 0 end
	end)
end)

---------------------------------------------------------------- seagulls
local WHITE = Color3.fromRGB(246, 247, 249)
local GREY = Color3.fromRGB(196, 202, 210) -- light grey back of the wing
local TIP = Color3.fromRGB(52, 54, 60)
local BEAK = Color3.fromRGB(255, 176, 52)
local S = 1.4 -- gull scale (readable from the pillar tops)
local gulls = {}
for i = 1, 3 do
	local g = {
		r = ({ 120, 205, 260 })[i], alt = ({ 168, 190, 214 })[i], speed = ({ 20, 23, 21 })[i] * (i == 2 and -1 or 1),
		a = (i - 1) * 2.1, phase = i * 1.7, parts = {},
	}
	g.body = ball(vpart("GullBody", Vector3.new(0.95, 0.8, 2.5) * S, WHITE))
	g.head = ball(vpart("GullHead", Vector3.new(0.62, 0.62, 0.7) * S, WHITE))
	g.beak = vpart("GullBeak", Vector3.new(0.16, 0.14, 0.5) * S, BEAK)
	g.lw = vpart("GullWing", Vector3.new(2.8, 0.12, 1.0) * S, GREY)
	g.rw = vpart("GullWing", Vector3.new(2.8, 0.12, 1.0) * S, GREY)
	g.lt = vpart("GullTip", Vector3.new(0.9, 0.11, 0.7) * S, TIP)
	g.rt = vpart("GullTip", Vector3.new(0.9, 0.11, 0.7) * S, TIP)
	g.tail = vpart("GullTail", Vector3.new(0.6, 0.1, 0.7) * S, WHITE)
	g.parts = { g.body, g.head, g.beak, g.lw, g.rw, g.lt, g.rt, g.tail }
	gulls[i] = g
end
local function placeGull(g, t, dt, show, flapOk)
	for _, p in ipairs(g.parts) do p.Transparency = show and 0 or 1 end
	if not show then return end
	g.a += (g.speed / g.r) * dt
	local wy = waterY()
	local y = math.max(g.alt, wy + GULL_ABOVE_WATER) + 3 * math.sin(t * 0.5 + g.phase)
	local pos = Vector3.new(CX + math.cos(g.a) * g.r, y, CZ + math.sin(g.a) * g.r)
	local dir = g.speed > 0 and 1 or -1
	local tangent = Vector3.new(-math.sin(g.a) * dir, 0, math.cos(g.a) * dir)
	local bank = math.rad(16) * dir -- lean into the turn (the centre is on the inside)
	local cf = CFrame.lookAt(pos, pos + tangent) * CFrame.Angles(0, 0, bank)
	-- a few flaps (2.2 s) then a glide (3.4 s), each gull on its own clock; Reduced Motion = glide only
	local cyc = (t + g.phase * 3) % 5.6
	local ang
	if flapOk and cyc < 2.2 then ang = math.rad(8 + 34 * math.sin(cyc * 7.5)) else ang = math.rad(8) end
	g.body.CFrame = cf
	g.head.CFrame = cf * CFrame.new(0, 0.25 * S, -1.25 * S)
	g.beak.CFrame = cf * CFrame.new(0, 0.17 * S, -1.72 * S)
	g.tail.CFrame = cf * CFrame.new(0, 0.05 * S, 1.45 * S)
	for side = -1, 1, 2 do
		local root = cf * CFrame.new(side * 0.35 * S, 0.15 * S, 0.1 * S) * CFrame.Angles(0, 0, side * ang)
		local w = side < 0 and g.lw or g.rw
		local tp = side < 0 and g.lt or g.rt
		w.CFrame = root * CFrame.new(side * 1.4 * S, 0, 0)
		tp.CFrame = root * CFrame.new(side * (2.8 + 0.4) * S, 0, 0.12 * S) * CFrame.Angles(0, 0, side * ang * 0.35)
	end
end

---------------------------------------------------------------- jumping fish
local FISH_COLORS = {
	{ Color3.fromRGB(150, 182, 205), Color3.fromRGB(96, 128, 158) },  -- silver-blue
	{ Color3.fromRGB(168, 196, 210), Color3.fromRGB(110, 140, 160) }, -- pale silver
	{ Color3.fromRGB(255, 152, 66), Color3.fromRGB(226, 104, 40) },   -- orange (now and then)
}
local fish = {}
for i = 1, 4 do
	local f = { busy = false }
	f.body = ball(vpart("FishBody", Vector3.new(1.2, 1.6, 4.6), FISH_COLORS[1][1])) -- big enough to read from a pillar top
	f.tail = vpart("FishTail", Vector3.new(0.18, 0.95, 1.3), FISH_COLORS[1][2], "WedgePart") -- upper + lower half: a < tail fan
	f.tail2 = vpart("FishTail", Vector3.new(0.18, 0.95, 1.3), FISH_COLORS[1][2], "WedgePart")
	f.fin = vpart("FishFin", Vector3.new(0.16, 0.75, 1.2), FISH_COLORS[1][2], "WedgePart")
	f.parts = { f.body, f.tail, f.tail2, f.fin }
	fish[i] = f
end
local function freeFish() for _, f in ipairs(fish) do if not f.busy then return f end end return nil end
local pillarXZ = { Vector2.new(CX, CZ) }
for k = 0, 11 do local a = k * math.pi / 6 table.insert(pillarXZ, Vector2.new(CX + math.cos(a) * PILLARS_R, CZ + math.sin(a) * PILLARS_R)) end
local function clearSpot(x, z, len, hx, hz)
	for _, p in ipairs(pillarXZ) do
		for _, u in ipairs({ 0, 0.5, 1 }) do
			local px, pz = x + hx * len * u, z + hz * len * u
			if (Vector2.new(px, pz) - p).Magnitude < PILLAR_CLEAR then return false end
		end
	end
	return true
end
local function splashAt(x, z, s)
	local fn = _G.SOPWaterSplash
	if type(fn) == "function" then pcall(fn, x, z, s, nil, nil, { sound = false, heavy = false }) end
end
local jumps = 0
local function leap(f, x, z, hx, hz, len, h, dur, colors, startAt)
	f.busy = true
	f.body.Color = colors[1] f.tail.Color = colors[2] f.tail2.Color = colors[2] f.fin.Color = colors[2]
	f.x, f.z, f.hx, f.hz, f.len, f.h, f.dur, f.t0 = x, z, hx, hz, len, h, dur, startAt
	f.started = false
end
local function hideFish(f) f.busy = false f.started = false for _, p in ipairs(f.parts) do p.Transparency = 1 end end
local function placeFish(f, now)
	if not f.busy then return end
	if fxOff() or still() then hideFish(f) return end
	if now < f.t0 then return end -- waiting for its turn in a little school
	if not f.started then
		if rising or waterY() > SEA_Y + 1 then hideFish(f) return end
		f.started = true
		f.y0 = waterY()
		jumps += 1
		folder:SetAttribute("FishJumps", jumps)
		splashAt(f.x, f.z, 0.55)
	end
	local u = (now - f.t0) / f.dur
	if u >= 1 then
		splashAt(f.x + f.hx * f.len, f.z + f.hz * f.len, 0.5)
		hideFish(f)
		return
	end
	local y = f.y0 - 0.6 + 4 * f.h * u * (1 - u) -- a parabola: out of the water, over, back in
	local pos = Vector3.new(f.x + f.hx * f.len * u, y, f.z + f.hz * f.len * u)
	local vel = Vector3.new(f.hx * f.len, 4 * f.h * (1 - 2 * u), f.hz * f.len)
	local cf = CFrame.lookAt(pos, pos + vel.Unit)
	local wag = math.sin((now - f.t0) * 18) * 0.35
	f.body.CFrame = cf
	local tb = cf * CFrame.new(0, 0, 2.2) * CFrame.Angles(0, wag, 0) -- tail root, wagging
	f.tail.CFrame = tb * CFrame.new(0, 0.475, 0.55)
	f.tail2.CFrame = tb * CFrame.new(0, -0.475, 0.55) * CFrame.Angles(0, 0, math.pi)
	f.fin.CFrame = cf * CFrame.new(0, 0.86, 0.3) * CFrame.Angles(0, math.pi, 0)
	for _, p in ipairs(f.parts) do p.Transparency = 0 end
end
local nextLeap = os.clock() + 3 + math.random() * 3
local function maybeLeap(now)
	if now < nextLeap then return end
	nextLeap = now + 4 + math.random() * 5
	if fxOff() or still() or rising or waterY() > SEA_Y + 1 then return end
	-- a spot inside the pillar ring or just outside it, clear of every pillar
	for _ = 1, 8 do
		local outside = math.random() < 0.35
		local r = outside and (200 + math.random() * 90) or (45 + math.random() * 95)
		local a = math.random() * math.pi * 2
		local x, z = CX + math.cos(a) * r, CZ + math.sin(a) * r
		local hd = math.random() * math.pi * 2
		local hx, hz = math.cos(hd), math.sin(hd)
		local len = 11 + math.random() * 7
		if clearSpot(x, z, len + 3, hx, hz) then
			local n = (math.random() < 0.3) and (2 + (math.random() < 0.4 and 1 or 0)) or 1
			local colors = (math.random() < 0.18) and FISH_COLORS[3] or FISH_COLORS[math.random(1, 2)]
			local h = 5 + math.random() * 3
			local dur = 1.25 + math.random() * 0.35
			for k = 1, n do
				local f = freeFish()
				if not f then break end
				local ox, oz = -hz * (k - 1) * 2.4, hx * (k - 1) * 2.4 -- side by side, a beat apart
				leap(f, x + ox, z + oz, hx, hz, len, h - (k - 1) * 0.6, dur, colors, now + (k - 1) * 0.22)
			end
			return
		end
	end
end

---------------------------------------------------------------- per frame (30 Hz)
local acc = 0
local function frame(dt)
	acc += dt
	if acc < 1 / 30 then return end
	local step = math.min(acc, 0.25) acc = 0
	local now = os.clock()
	local off = fxOff()
	for _, g in ipairs(gulls) do placeGull(g, now, step, not off, not still()) end
	for _, f in ipairs(fish) do placeFish(f, now) end
	maybeLeap(now)
end
local conn = RunService.Heartbeat:Connect(function(dt)
	local ok, err = pcall(frame, dt)
	if not ok and not _G.SOPSeaLifeWarned then _G.SOPSeaLifeWarned = true warn("[SOPSeaLife] " .. tostring(err)) end
end)
script.Destroying:Connect(function() conn:Disconnect() if folder then folder:Destroy() end end)
````

## s0561-part-1

Path: `StarterPlayer/StarterPlayerScripts/SOPSettingsClient.client.lua`

Class: LocalScript. Source line 1; part 1 of 1. Full script SHA-256: `e35ca1765ce223f0bca634df77ce234c1aa874387f9d69dc73812b637686bb16`.

````lua
-- SOPSettingsClient (Tab, Nov 10 2026, Settings remake): applies the NEW settings on this screen. Client-side looks only.
--  * Chat Bubbles (BubbleChat): the chat bubbles over players' heads (TextChatService bubble chat) on / off for you.
--  * Hide Others' Effects (HideOthersFX): trails, auras, sparkles and other particle effects on OTHER players are switched off for
--    you (your own stay). Each effect's own on/off state is remembered and put back exactly when you turn it off again. Works with
--    Low Detail / Particle FX (an effect those keep off stays off).
--  * Game Volume = the master: it now also scales the music (the SOP_Music group; SOPAudio leaves it at its base 0.8).
-- Values come from the server (SOPSettingsServer, saved in SOPSettings_v1); the Settings panel sets them through RS.SOPSettingsSet.
local Players = game:GetService("Players")
local SoundService = game:GetService("SoundService")
local TextChatService = game:GetService("TextChatService")
local player = Players.LocalPlayer

-- v952: the server answers a change it dropped (too many taps in 10 s) with its own value: show that one
task.spawn(function()
	local rem = game:GetService("ReplicatedStorage"):WaitForChild("SOPSettingsSet", 30)
	if rem and rem:IsA("RemoteEvent") then
		rem.OnClientEvent:Connect(function(k, v)
			if type(k) == "string" and (v == nil or type(v) == "boolean" or type(v) == "string" or type(v) == "number") then
				player:SetAttribute(k, v)
			end
		end)
	end
end)

-- ===== chat bubbles =====
local function applyBubbles()
	local on = player:GetAttribute("BubbleChat") ~= false
	pcall(function()
		local cfg = TextChatService:FindFirstChildOfClass("BubbleChatConfiguration")
		if cfg then cfg.Enabled = on end
	end)
end
player:GetAttributeChangedSignal("BubbleChat"):Connect(applyBubbles)
task.defer(applyBubbles)
TextChatService.ChildAdded:Connect(function(c) if c:IsA("BubbleChatConfiguration") then task.defer(applyBubbles) end end)

-- ===== hide other players' effects =====
local FX = { ParticleEmitter = true, Trail = true, Beam = true, Fire = true, Smoke = true, Sparkles = true }
local MARK = "__SOPHideOthers"
local function fxOn() return player:GetAttribute("HideOthersFX") == true end
local function lowDetailHolds(d)
	if player:GetAttribute("LowDetailMode") ~= true then return false end
	local flag = game:GetService("ReplicatedStorage"):FindFirstChild("LagFixNov11")
	return not (flag and flag:IsA("BoolValue") and flag.Value == true) or d:IsA("Trail")
end
local function keepOffByOthers(d) return lowDetailHolds(d) or player:GetAttribute("DisableVisualEffects") == true end
local function hideOne(d)
	if not FX[d.ClassName] then return end
	if d:GetAttribute(MARK) == nil then
		local orig = d:GetAttribute("__origEnabled")
		if orig == nil then orig = d:GetAttribute("__origEnabled_LD") end
		if orig == nil then orig = d.Enabled end
		d:SetAttribute(MARK, orig)
	end
	pcall(function() d.Enabled = false end)
end
local function showOne(d)
	if not FX[d.ClassName] then return end
	local orig = d:GetAttribute(MARK)
	if orig == nil then return end
	d:SetAttribute(MARK, nil)
	if keepOffByOthers(d) then
		-- Low Detail / Particle FX off holds it now: hand them its real state so they bring it back later
		if d:GetAttribute("__origEnabled_LD") == nil and lowDetailHolds(d) then d:SetAttribute("__origEnabled_LD", orig) end
		if d:GetAttribute("__origEnabled") == nil and player:GetAttribute("DisableVisualEffects") == true then d:SetAttribute("__origEnabled", orig) end
		return
	end
	pcall(function() d.Enabled = orig end)
end
local charConns = {}
local function watchChar(p, ch)
	if charConns[p] then charConns[p]:Disconnect() charConns[p] = nil end
	if not ch then return end
	if fxOn() then for _, d in ipairs(ch:GetDescendants()) do hideOne(d) end end
	charConns[p] = ch.DescendantAdded:Connect(function(d)
		if fxOn() and FX[d.ClassName] then task.defer(function() if d.Parent and fxOn() then hideOne(d) end end) end
	end)
end
local function hookPlayer(p)
	if p == player then return end
	p.CharacterAdded:Connect(function(ch) watchChar(p, ch) end)
	if p.Character then watchChar(p, p.Character) end
end
for _, p in ipairs(Players:GetPlayers()) do hookPlayer(p) end
Players.PlayerAdded:Connect(hookPlayer)
Players.PlayerRemoving:Connect(function(p) if charConns[p] then charConns[p]:Disconnect() charConns[p] = nil end end)
local function applyHide()
	local on = fxOn()
	for _, p in ipairs(Players:GetPlayers()) do
		if p ~= player and p.Character then
			for _, d in ipairs(p.Character:GetDescendants()) do
				if on then hideOne(d) else showOne(d) end
			end
		end
	end
end
player:GetAttributeChangedSignal("HideOthersFX"):Connect(applyHide)
task.defer(applyHide)

-- ===== Game Volume on the music =====
local MUSIC_BASE = 0.8 -- SOPAudio.BASE.Music
local function applyMusicMaster()
	local m = SoundService:FindFirstChild("SOPMaster")
	local g = m and m:FindFirstChild("SOP_Music")
	if not (g and g:IsA("SoundGroup")) then return end
	local v = player:GetAttribute("GameVolume")
	v = type(v) == "number" and math.clamp(v, 0, 1) or 1
	g.Volume = MUSIC_BASE * v
end
for _, a in ipairs({ "GameVolume", "SFXVolume", "AmbienceMuted" }) do
	-- SOPAudio.applyVolumes resets the music group to its base on these; this runs after it
	player:GetAttributeChangedSignal(a):Connect(function() task.defer(applyMusicMaster) end)
end
task.delay(1, applyMusicMaster)
task.delay(6, applyMusicMaster)
````

## s0562-part-1

Path: `StarterPlayer/StarterPlayerScripts/SOPTutorialClient.client.lua`

Class: LocalScript. Source line 1; part 1 of 1. Full script SHA-256: `4154e900633b7e12c7bc7679f0f967205511d65cf4cbbcd9cca4bcb149724db2`.

````lua
-- SOPTutorialClient (Tab, Nov 10 2026, overnight). NEW-PLAYER TUTORIAL: 4 big simple cards, once per account, skippable.
-- the owner, Nov 9: the game is "too complicated esp for kids". Each card shows at the moment it matters and leaves by itself after
-- 3 s; it never blocks input (only its SKIP button is clickable) and never covers the middle of the screen (top slot, under the
-- round timer). Words match the device: PC (click / Q), phone & tablet (tap ITEM / BLESSING), console (R2 / Y; B = skip; SKIP is
-- selectable with a gold focus ring).
--   card "KNOCK PEOPLE OFF!"        lobby, ~3 s after the starter pick is done (or at the first round's FIGHT! if the lobby was skipped)
--   card "LAST ONE STANDING WINS!"  the first round's FIGHT! / 3-2-1 (while everyone is frozen)
--   card "GRAB ITEMS!"              the first round's GO! (your start item lands now)
--   card "USE YOUR BLESSING!"       3.6 s after GO!
--   anything not shown yet (knocked out early) shows in the lobby after that round. After the 4th card, or SKIP, the server saves
--   TutorialDone (SOPTutorialServer, SOPSettings_v1). Server attribute SOPTutorialDone: false = show, true / nil = don't.
-- The old auto-opening How to Play panel stays shut while this runs (HowToPlayView checks the same flag); it still opens from the
-- Arena screen. Look: WHITE panel (#FFFFFF -> #F3F6FB), navy #1E2A4A FredokaOne title, slate #5A6785 line, gold #F5B73B outline,
-- icon disc, timer bar and SKIP. No emoji, no uploads (existing icons + the settings icon sheet). Says "blessing".
-- SWITCH: ReplicatedStorage.NewPlayerTutorial (BoolValue) false = off. ROLLBACK: delete this script.
local Players = game:GetService("Players")
local RS = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")
local UIS = game:GetService("UserInputService")
local GuiService = game:GetService("GuiService")
local Workspace = game:GetService("Workspace")

local player = Players.LocalPlayer
if not player then return end
local pg = player:WaitForChild("PlayerGui")
local flag = RS:WaitForChild("NewPlayerTutorial", 20)
local remote = RS:WaitForChild("SOPTutorial", 20)
local event = RS:WaitForChild("RoundUIEvent", 20)
if not (flag and remote and event) then return end
local DP = nil
pcall(function() DP = require(RS:WaitForChild("DeviceProfile", 10)) end)
local F = nil
pcall(function() F = require(RS:WaitForChild("SOPFeelCore", 10)) end)

local WHITE = Color3.new(1, 1, 1)
local INNER = Color3.fromHex("F3F6FB")
local NAVY = Color3.fromHex("1E2A4A")
local SLATE = Color3.fromHex("5A6785")
local GOLD = Color3.fromHex("F5B73B")
local FONT = Enum.Font.FredokaOne
local SHEET = "rbxassetid://109779688296860" -- the Settings icon sheet (5 x 5 cells of 204 px)
local CARD_T = 3.0
-- Nov 10 polish (task 53686cfc, after the journey QA): after GO! on phones cards 3 + 4 sat mid-screen (over your own pillar) for
-- ~6.5 s. The cards that show after GO! are now "compact": up 2.6 s each (gone within 3 s), wait for the GO! badge to clear instead
-- of dropping under it, and sit just under the timer / ALIVE pills, smaller on phones. Lobby and countdown cards are unchanged.
-- Switch: ReplicatedStorage BoolValue "NewPlayerPolish" false = the old size, place and 3 s.
local CARD_T_ROUND = 2.6
local compactNow = false
local function polishOn()
	local v = RS:FindFirstChild("NewPlayerPolish")
	return not (v and v:IsA("BoolValue") and v.Value == false)
end

local function pending()
	return flag.Value == true and player:GetAttribute("SOPTutorialDone") == false
end
local function inRound() return player:GetAttribute("InRound") == true end
local function picking() return player:GetAttribute("StarterPickHold") == true or player:GetAttribute("StarterPickNeeded") == true end
-- Nov 10 journey QA (task b069d3e3): ONE BIG POP-UP AT A TIME in the lobby. Switch: ReplicatedStorage BoolValue "OnePopupAtATime"
-- (missing or true = on, false = the old timing). While another lobby pop-up owns the screen (the starter picker, the "You can get new
-- blessings by rolling!" hint, the roll screen, How to Play, a blessing cutscene) the lobby tutorial cards wait for it to close.
-- Before this, card 1 "KNOCK PEOPLE OFF!" came up at the same second as the roll hint, and on phones the hint covered the card's title.
local function queueOn()
	local v = RS:FindFirstChild("OnePopupAtATime")
	return not (v and v:IsA("BoolValue") and v.Value == false)
end
local function lobbyBusy()
	if not queueOn() then return false end
	if picking() or pg:FindFirstChild("StarterPickGui") or pg:FindFirstChild("StarterRollHint") then return true end
	for _, n in ipairs({ "RollUI", "HowToPlayGUI" }) do
		local g = pg:FindFirstChild(n)
		if g and g:IsA("ScreenGui") and g.Enabled then return true end
	end
	local cs = pg:FindFirstChild("SOPBlessingCutscene")
	if cs and cs:GetAttribute("Playing") then return true end
	return false
end
local function inCutscene() return (tonumber(player:GetAttribute("SOPCutsceneUntil")) or 0) > Workspace:GetServerTimeNow() end
local function padMode()
	if DP and DP.IsConsole then return true end
	local last = UIS:GetLastInputType()
	return last ~= nil and string.find(tostring(last), "Gamepad") ~= nil
end
local function touchMode()
	if padMode() then return false end
	if DP and DP.IsTouch and not UIS.MouseEnabled then return true end
	return UIS.TouchEnabled and not UIS.KeyboardEnabled
end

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

-- ===== the cards' words (device-matched) =====
local CARDS = {
	knock = { title = "KNOCK PEOPLE OFF!", icon = { "rbxassetid://112071342623441" },
		text = function() return "Push everyone off into the water. Higher % = they fly farther!" end },
	items = { title = "GRAB ITEMS!", icon = { SHEET, 18 },
		text = function()
			if padMode() then return "You get a new item every few seconds. PRESS R2 to use it." end
			if touchMode() then return "You get a new item every few seconds. TAP ITEM to use it." end
			return "You get a new item every few seconds. CLICK to use it."
		end },
	blessing = { title = "USE YOUR BLESSING!", icon = { SHEET, 13 },
		text = function()
			if padMode() then return "PRESS Y for your blessing's special move." end
			if touchMode() then return "TAP the BLESSING button for its special move." end
			return "PRESS Q for your blessing's special move."
		end },
	last = { title = "LAST ONE STANDING WINS!", icon = { "rbxassetid://125136464314563" },
		text = function() return "Don't fall in. Be the last one on a pillar!" end },
}
local ORDER = { "knock", "items", "blessing", "last" }
local shown = {} -- [card id] = true
local nShown = 0

-- ===== gui =====
local old = pg:FindFirstChild("SOPTutorialGUI")
if old then old:Destroy() end
local gui = new("ScreenGui", { Name = "SOPTutorialGUI", ResetOnSpawn = false, IgnoreGuiInset = true, DisplayOrder = 60,
	ZIndexBehavior = Enum.ZIndexBehavior.Sibling, Enabled = true }, pg)
local W, H = 620, 156
local card = new("Frame", { Name = "TutorialCard", AnchorPoint = Vector2.new(0.5, 0), Size = UDim2.fromOffset(W, H),
	BackgroundColor3 = WHITE, Visible = false, Active = false, Selectable = false }, gui)
new("UICorner", { CornerRadius = UDim.new(0, 24) }, card)
new("UIStroke", { Color = GOLD, Thickness = 5, ApplyStrokeMode = Enum.ApplyStrokeMode.Border }, card)
new("UIGradient", { Rotation = 90, Color = ColorSequence.new(WHITE, INNER) }, card)
local scale = new("UIScale", { Scale = 1 }, card)
local disc = new("Frame", { Name = "Disc", AnchorPoint = Vector2.new(0, 0.5), Position = UDim2.new(0, 18, 0.5, -4),
	Size = UDim2.fromOffset(108, 108), BackgroundColor3 = GOLD }, card)
new("UICorner", { CornerRadius = UDim.new(1, 0) }, disc)
new("UIStroke", { Color = WHITE, Thickness = 4 }, disc)
local icon = new("ImageLabel", { Name = "Icon", AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5),
	Size = UDim2.fromScale(0.7, 0.7), BackgroundTransparency = 1, ScaleType = Enum.ScaleType.Fit, Image = "" }, disc)
local stepPill = new("TextLabel", { Name = "Step", AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, -16, 0, 12),
	Size = UDim2.fromOffset(78, 30), BackgroundColor3 = GOLD, Font = FONT, Text = "", TextColor3 = NAVY, TextSize = 20 }, card)
new("UICorner", { CornerRadius = UDim.new(1, 0) }, stepPill)
local title = new("TextLabel", { Name = "Title", Position = UDim2.new(0, 142, 0, 14), Size = UDim2.new(1, -250, 0, 52),
	BackgroundTransparency = 1, Font = FONT, Text = "", TextColor3 = NAVY, TextScaled = true, TextXAlignment = Enum.TextXAlignment.Left }, card)
new("UITextSizeConstraint", { MaxTextSize = 46, MinTextSize = 18 }, title)
local body = new("TextLabel", { Name = "Body", Position = UDim2.new(0, 142, 0, 68), Size = UDim2.new(1, -310, 0, 64),
	BackgroundTransparency = 1, Font = FONT, Text = "", TextColor3 = SLATE, TextScaled = true, TextWrapped = true,
	TextXAlignment = Enum.TextXAlignment.Left, TextYAlignment = Enum.TextYAlignment.Top }, card)
new("UITextSizeConstraint", { MaxTextSize = 26, MinTextSize = 14 }, body)
-- the gold focus ring a controller sees on SKIP
local ring = new("Frame", { Name = "GoldRing", BackgroundTransparency = 1, Size = UDim2.new(1, 12, 1, 12), Position = UDim2.fromOffset(-6, -6) })
new("UICorner", { CornerRadius = UDim.new(1, 0) }, ring)
new("UIStroke", { Color = GOLD, Thickness = 5 }, ring)
local skip = new("TextButton", { Name = "Skip", AnchorPoint = Vector2.new(1, 1), Position = UDim2.new(1, -16, 1, -18),
	Size = UDim2.fromOffset(136, 60), BackgroundColor3 = WHITE, AutoButtonColor = true, Font = FONT, Text = "SKIP",
	TextColor3 = NAVY, TextSize = 24, Selectable = true, SelectionImageObject = ring }, card)
new("UICorner", { CornerRadius = UDim.new(1, 0) }, skip)
new("UIStroke", { Color = GOLD, Thickness = 3, ApplyStrokeMode = Enum.ApplyStrokeMode.Border }, skip)
local barBg = new("Frame", { Name = "TimerBar", AnchorPoint = Vector2.new(0.5, 1), Position = UDim2.new(0.5, 0, 1, -6),
	Size = UDim2.new(1, -60, 0, 6), BackgroundColor3 = INNER, BorderSizePixel = 0 }, card)
new("UICorner", { CornerRadius = UDim.new(1, 0) }, barBg)
local bar = new("Frame", { Name = "Fill", Size = UDim2.fromScale(1, 1), BackgroundColor3 = GOLD, BorderSizePixel = 0 }, barBg)
new("UICorner", { CornerRadius = UDim.new(1, 0) }, bar)

local function baseScale()
	local s = (DP and DP.HudScale) or 1
	if DP and DP.IsPhone then s = math.min(s, compactNow and 0.6 or 0.72) end
	return math.clamp(s, 0.5, 1.4)
end
-- bug hunt 2 (Nov 10): on short screens (iPhone SE / iPhone 15 landscape) the top slot sat right on the 3-2-1-GO! badge
-- (CenterPopupGUI, 38 % down), so the first round's "LAST ONE STANDING" / "GRAB ITEMS" cards covered the countdown. While the
-- countdown badge is up and the card would touch it, the card drops just below the badge (kept on screen), then goes back up.
local function countBottom()
	local cg = pg:FindFirstChild("CenterPopupGUI")
	local pop = cg and cg:FindFirstChild("Popup")
	local inner = pop and pop:FindFirstChild("Inner")
	local badge = inner and inner:FindFirstChild("CountBadge")
	if not (cg and cg.Enabled ~= false and pop and pop.Visible and badge and badge.Visible) then return nil end
	local ok, y0, y1 = pcall(function()
		local off = cg.IgnoreGuiInset and 0 or GuiService:GetGuiInset().Y
		-- the badge's resting size (not its slam-in pop, which grows it for a moment)
		local ps = inner:FindFirstChild("PopScale")
		local k = (ps and ps:IsA("UIScale") and ps.Scale > 0.05) and ps.Scale or 1
		local cy = badge.AbsolutePosition.Y + badge.AbsoluteSize.Y / 2 + off
		local half = badge.AbsoluteSize.Y / 2 / k
		return cy - half, cy + half
	end)
	if ok then return y0, y1 end
	return nil
end
local function place()
	local top = ((DP and DP.TopInset) or 58) + 84
	if compactNow and DP and DP.IsPhone then top = ((DP and DP.TopInset) or 58) + 12 end
	local ct, cb
	if not compactNow then ct, cb = countBottom() end
	if ct and cb then
		local h = H * baseScale()
		local vh = (Workspace.CurrentCamera and Workspace.CurrentCamera.ViewportSize.Y) or 0
		local touches = top < cb + 6 and top + h > ct - 6
		if touches and (vh <= 0 or cb + 8 + h <= vh - 6) then top = cb + 8 end
	end
	local want = UDim2.new(0.5, 0, 0, top)
	if card.Position ~= want then
		if card.Visible then tw(card, 0.15, { Position = want }) else card.Position = want end
	end
end
place()
if DP and DP.Changed then DP.Changed:Connect(place) end
task.spawn(function()
	local cg = pg:WaitForChild("CenterPopupGUI", 30)
	local pop = cg and cg:WaitForChild("Popup", 10)
	local inner = pop and pop:WaitForChild("Inner", 10)
	local badge = inner and inner:WaitForChild("CountBadge", 10)
	if pop then pop:GetPropertyChangedSignal("Visible"):Connect(place) end
	if badge then badge:GetPropertyChangedSignal("Visible"):Connect(place) end
end)

local seq = 0
local finished = false
local function hide()
	seq += 1
	shared.SOPTutorialCardUp = false
	if GuiService.SelectedObject == skip then GuiService.SelectedObject = nil end
	card.Visible = false
end
local function finish()
	if finished then return end
	finished = true
	hide()
	pcall(function() remote:FireServer("done") end)
end
local function show(id, compact)
	if finished or shown[id] or not pending() then return false end
	local c = CARDS[id]
	compactNow = compact == true and polishOn()
	local dur = compactNow and CARD_T_ROUND or CARD_T
	shown[id] = true
	nShown += 1
	seq += 1
	local my = seq
	title.Text = c.title
	body.Text = c.text()
	stepPill.Text = nShown .. " / 4"
	icon.Image = c.icon[1]
	if c.icon[2] then
		local i = c.icon[2]
		icon.ImageRectOffset = Vector2.new((i % 5) * 204, math.floor(i / 5) * 204)
		icon.ImageRectSize = Vector2.new(204, 204)
	else
		icon.ImageRectOffset = Vector2.zero
		icon.ImageRectSize = Vector2.zero
	end
	skip.Text = padMode() and "SKIP (B)" or "SKIP"
	shared.SOPTutorialCardUp = true
	place()
	card.Visible = true
	local b = baseScale()
	if F and F.reduced() then scale.Scale = b else scale.Scale = 0.4 * b tw(scale, 0.3, { Scale = b }, Enum.EasingStyle.Back) end
	bar.Size = UDim2.fromScale(1, 1)
	tw(bar, dur, { Size = UDim2.fromScale(0, 1) }, Enum.EasingStyle.Linear)
	if F then pcall(F.sound, "MetalClick", 0.4, "SFX", { var = 0.05 }) end
	task.delay(dur, function()
		if seq ~= my then return end
		tw(scale, 0.18, { Scale = 0.6 * b }, Enum.EasingStyle.Quad, Enum.EasingDirection.In)
		task.delay(0.18, function()
			if seq ~= my then return end
			hide()
			if nShown >= #ORDER then finish() end
		end)
	end)
	return true
end
skip.Activated:Connect(finish)
UIS.InputBegan:Connect(function(input)
	if input.KeyCode == Enum.KeyCode.ButtonB and card.Visible and (GuiService.SelectedObject == nil or GuiService.SelectedObject == skip) then
		finish()
	end
end)

-- ===== the moments =====
local roundSeq = 0
local queueRunning = false
-- bug hunt 2 (Nov 10): the lobby catch-up queue is only for a player who has PLAYED a round (knocked out before every card showed).
-- A new player who joined while a round was running (or before their first round) saw all 4 cards in a row in the lobby the moment
-- that round ended, and then nothing at their own first FIGHT! / GO!. Now they keep the GO! / blessing / last cards for their round.
local playedRound = inRound()
player:GetAttributeChangedSignal("InRound"):Connect(function() if inRound() then playedRound = true end end)
local function lobbyQueue()
	-- whatever is left (lobby first visit, or knocked out before every card was shown), one after another
	if queueRunning then return end
	queueRunning = true
	task.spawn(function()
		local ok = pcall(function()
		local my = roundSeq
		task.wait(1.5)
		for _, id in ipairs(ORDER) do
			if my ~= roundSeq or finished or not pending() or inRound() then return end
			if not shown[id] then
				while (picking() or inCutscene() or card.Visible or lobbyBusy()) and my == roundSeq and not inRound() do task.wait(0.3) end
				if my ~= roundSeq or inRound() then return end
				if show(id) then task.wait(CARD_T + 0.6) end
			end
		end
		end)
		queueRunning = false
		if not ok then hide() end
	end)
end

event.OnClientEvent:Connect(function(action, text)
	if finished or not pending() then return end
	if action == "RoundBanner" then
		roundSeq += 1
		if not inRound() then return end
		if not shown.knock then show("knock") else show("last") end
	elseif action == "Countdown" and text == "GO!" then
		if not inRound() then return end
		local my = roundSeq
		shared.SOPTutorialCardUp = true -- claim the slot before the start item lands (SOPRoundStartV2Client skips its hint)
		task.delay(0.15, function()
			-- polish: one thing at a time, the card waits (up to 1.2 s) for the GO! badge to leave instead of dropping under it
			if polishOn() then local w0 = os.clock() while countBottom() and os.clock() - w0 < 1.2 and my == roundSeq do task.wait(0.05) end end
			if my == roundSeq and inRound() then if not show("items", true) then shared.SOPTutorialCardUp = card.Visible end end
		end)
		task.delay(3.6, function() if my == roundSeq and inRound() then show("blessing", true) end end)
		task.delay(7.2, function() if my == roundSeq and inRound() then show("last", true) end end)
	elseif action == "ResetToLobby" or action == "Intermission" then
		if action == "ResetToLobby" then roundSeq += 1 end
		if playedRound and nShown > 0 and nShown < #ORDER and not inRound() and not card.Visible then lobbyQueue() end
	end
end)

-- first visit to the lobby: the first card, once the join / starter pick has settled
task.spawn(function()
	local t0 = os.clock()
	while os.clock() - t0 < 180 do
		if finished then return end
		local d = player:GetAttribute("SOPTutorialDone")
		if d == true or flag.Value ~= true then
			if d == true then return end
		elseif d == false and not picking() and not inRound() and not inCutscene() then
			task.wait(3) -- let the pick reveal / join pop-ups settle
			if lobbyBusy() then
				-- one at a time: wait for the roll hint / roll screen / How to Play to close (up to 60 s; the round's FIGHT! shows it otherwise)
				local w0 = os.clock()
				while lobbyBusy() and not inRound() and not finished and os.clock() - w0 < 60 do task.wait(0.3) end
				if lobbyBusy() then return end
				task.wait(0.8)
			end
			if pending() and not picking() and not inRound() and not inCutscene() and not shown.knock and not lobbyBusy() then show("knock") end
			return
		end
		task.wait(0.5)
	end
end)
-- the test helper "/tutorial" (server) flips the attribute back to false: start over
player:GetAttributeChangedSignal("SOPTutorialDone"):Connect(function()
	if player:GetAttribute("SOPTutorialDone") == false and finished then
		finished = false
		table.clear(shown)
		nShown = 0
		if not inRound() then task.delay(0.5, function() if pending() and not inRound() then show("knock") end end) end
	end
end)
````

## s0563-part-1

Path: `StarterPlayer/StarterPlayerScripts/SOPv215_AmbientAudio.client.lua`

Class: LocalScript. Source line 1; part 1 of 1. Full script SHA-256: `0fbedf937bcd92b2d28db45c154a35a2111e22fb52f814859bd62519c9a727b6`.

````lua
-- SOPv215_AmbientAudio (client): quiet looping ocean ambience + occasional distant seagulls. Visual/gameplay untouched.
-- Sounds: 2255466737 "OceanAmbience" (looped), 9112870623 / 9112870701 "Seagulls 1/2 (SFX)" (ProSoundEffects).
local TweenService = game:GetService("TweenService")
local Players = game:GetService("Players")
local player = Players.LocalPlayer

-- Kept under this script (not SoundService): the Settings music slider rewrites every looped Sound inside SoundService.
local group = Instance.new("SoundGroup")
group.Name = "SOPAmbience"
group.Parent = script
local function applyGameVolume()
	local v = player:GetAttribute("GameVolume")
	group.Volume = player:GetAttribute("AmbienceMuted") == true and 0 or ((type(v) == "number") and math.clamp(v, 0, 1) or 1)
end
applyGameVolume()
player:GetAttributeChangedSignal("GameVolume"):Connect(applyGameVolume)

local WAVES_VOL = 0.2
local GULL_VOL = 0.6 -- the gull clips are mastered ~20 dB quieter than the ocean loop; this still sits well under the waves

local function muted()
	return player:GetAttribute("AmbienceMuted") == true
end

local waves = Instance.new("Sound")
waves.Name = "OceanWaves"
waves.SoundId = "rbxassetid://2255466737"
waves.Looped = true
waves.Volume = 0
waves.SoundGroup = group
waves.Parent = group
waves:Play()
TweenService:Create(waves, TweenInfo.new(4), { Volume = muted() and 0 or WAVES_VOL }):Play()

player:GetAttributeChangedSignal("AmbienceMuted"):Connect(function()
	applyGameVolume() -- mute the whole ambience bus, including an excerpt already playing
	TweenService:Create(waves, TweenInfo.new(1), { Volume = muted() and 0 or WAVES_VOL }):Play()
end)

local gullIds = { "rbxassetid://9112870623", "rbxassetid://9112870701" }
local gulls = {}
for i, id in ipairs(gullIds) do
	local s = Instance.new("Sound")
	s.Name = "DistantSeagulls" .. i
	s.SoundId = id
	s.Looped = false
	s.Volume = 0
	s.SoundGroup = group
	s.Parent = group
	gulls[i] = s
end

task.spawn(function()
	local rng = Random.new()
	task.wait(rng:NextNumber(15, 30))
	while true do
		local s = gulls[rng:NextInteger(1, #gulls)]
		if not muted() and s.IsLoaded and s.TimeLength > 12 then
			local dur = rng:NextNumber(6, 10)
			s.TimePosition = rng:NextNumber(0, s.TimeLength - dur - 1)
			s.Volume = 0
			s:Play()
			TweenService:Create(s, TweenInfo.new(1.5), { Volume = GULL_VOL }):Play()
			task.wait(dur - 1.5)
			local t = TweenService:Create(s, TweenInfo.new(1.5), { Volume = 0 })
			t:Play()
			t.Completed:Wait()
			s:Stop()
		end
		task.wait(rng:NextNumber(40, 90))
	end
end)
````

## s0564-part-1

Path: `StarterPlayer/StarterPlayerScripts/SeraphFlightFX.client.lua`

Class: LocalScript. Source line 1; part 1 of 1. Full script SHA-256: `720c5bf0ea29989fdfa820d2265f8b49252cf1d72ffbb243f9cf8c1b0a107677`.

````lua
-- SeraphFlightFX (Nov 10 2026, Tab task deafae32): looks + sounds for Seraph's flight v2, drawn on every client for every Seraph
-- it can see (reads the replicated character attributes Flying / SeraphGlide; never fires a remote, never moves anyone).
--   take-off: light column from her feet, a ground ring, a sparkle burst, a whoosh (+ a small FOV punch for her own camera)
--   flying:   soft white-gold wing trails off both arms + a light sparkle stream; a wind loop for her own ears
--   gliding:  a slow drift of feather-like sparkles (the passive float)
--   landing:  a soft gold ring + disc + puff and a bell tick
-- Settings: Disable Visual Effects / Low Detail = no parts, no particles, no trails (sounds stay); Particle Quality Low halves the
-- rates; Reduced Motion / Camera Shake off = no FOV punch; Hide Others' FX skips other Seraphs. One-shot parts capped at 24.
-- Assets: built-in rbxasset particle textures + sounds already in the game (no uploads).
local Players = game:GetService("Players")
local RS = game:GetService("ReplicatedStorage")
local Workspace = game:GetService("Workspace")
local TweenService = game:GetService("TweenService")
local Debris = game:GetService("Debris")
local RunService = game:GetService("RunService")

local lp = Players.LocalPlayer
local okF, F = pcall(function() return require(RS:WaitForChild("SOPFeelCore", 20)) end)
if not okF or type(F) ~= "table" then F = nil end
local okA, A = pcall(function() return require(RS:WaitForChild("SOPAudio", 20)) end)
if not okA or type(A) ~= "table" then A = nil end

local function switchOn() local b = RS:FindFirstChild("SeraphV2") return b ~= nil and b.Value == true end
local function st(a) return lp:GetAttribute(a) end
local function visOff() return st("DisableVisualEffects") == true or st("LowDetailMode") == true end
local function motionOff() return st("ReducedMotion") == true or st("CameraShake") == false end
local function devMul() return (F and F.devMul and F.devMul()) or 1 end
local function pMul()
	if visOff() then return 0 end
	return (st("ParticleQuality") == "Low" and 0.5 or 1) * math.clamp(devMul() + 0.15, 0.5, 1)
end
local function C(r, g, b) return Color3.fromRGB(r, g, b) end
local GOLD, HOLY, WHITE = C(255, 230, 150), C(190, 248, 255), C(255, 252, 240)
local TEX = { spark = "rbxasset://textures/particles/sparkles_main.dds", smoke = "rbxasset://textures/particles/smoke_main.dds" }
local function id(n) return "rbxassetid://" .. tostring(n) end
local WIND_ID, WHOOSH_ID = id(596046130), id(14950556619) -- the old flight's own wind loop + launch whoosh (in the game already)

local CAP, live = 24, 0
local folder = Instance.new("Folder")
folder.Name = "SeraphFlightFX_Local"
folder.Parent = Workspace
local function room() return not visOff() and live < CAP end
local function track(inst, life)
	live += 1
	inst.Destroying:Connect(function() live -= 1 end)
	Debris:AddItem(inst, life)
	return inst
end
local function tw(o, t, props, style)
	local x = TweenService:Create(o, TweenInfo.new(t, style or Enum.EasingStyle.Quad, Enum.EasingDirection.Out), props)
	x:Play()
	return x
end
local function part(props, life)
	local p = Instance.new("Part")
	p.Anchored, p.CanCollide, p.CanTouch, p.CanQuery, p.CastShadow, p.Massless = true, false, false, false, false, true
	p.Material = Enum.Material.Neon
	for k, v in pairs(props) do p[k] = v end
	p.Parent = folder
	return track(p, life)
end
local FLAT = CFrame.Angles(0, 0, math.pi / 2)
local function ring(pos, color, r0, r1, t, transp)
	if not room() then return end
	local p = part({ Shape = Enum.PartType.Cylinder, Size = Vector3.new(0.25, r0 * 2, r0 * 2), Color = color, Transparency = transp or 0,
		Material = Enum.Material.ForceField, CFrame = CFrame.new(pos) * FLAT }, t + 0.1)
	tw(p, t, { Size = Vector3.new(0.12, r1 * 2, r1 * 2), Transparency = 1 })
end
local function disc(pos, color, r0, r1, t, transp)
	if not room() then return end
	local p = part({ Shape = Enum.PartType.Cylinder, Size = Vector3.new(0.1, r0 * 2, r0 * 2), Color = color, Transparency = transp or 0.4,
		CFrame = CFrame.new(pos) * FLAT }, t + 0.1)
	tw(p, t, { Size = Vector3.new(0.05, r1 * 2, r1 * 2), Transparency = 1 })
end
local function column(pos, color, w, h, t)
	if not room() then return end
	local p = part({ Shape = Enum.PartType.Cylinder, Size = Vector3.new(h, w, w), Color = color, Transparency = 0.3,
		CFrame = CFrame.new(pos + Vector3.new(0, h / 2, 0)) * FLAT }, t + 0.1)
	tw(p, t, { Size = Vector3.new(h * 1.15, w * 0.12, w * 0.12), Transparency = 1 })
end
local function burst(pos, color, n, opt)
	opt = opt or {}
	n = math.floor(n * pMul() + 0.5)
	if n <= 0 or not room() then return end
	local life = opt.life or 0.7
	local p = part({ Size = Vector3.new(0.2, 0.2, 0.2), Transparency = 1, CFrame = CFrame.new(pos) }, life + 0.4)
	local a = Instance.new("Attachment") a.Parent = p
	local e = Instance.new("ParticleEmitter")
	e.Texture = TEX.spark
	e.Color = ColorSequence.new(color, GOLD)
	e.LightEmission, e.LightInfluence = 0.8, 0
	e.Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, opt.size or 0.8), NumberSequenceKeypoint.new(1, 0) })
	e.Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.1), NumberSequenceKeypoint.new(1, 1) })
	e.Lifetime = NumberRange.new(life * 0.6, life)
	e.Speed = NumberRange.new((opt.speed or 12) * 0.5, opt.speed or 12)
	e.SpreadAngle = Vector2.new(180, 180)
	e.Acceleration = Vector3.new(0, -(opt.gravity or 2), 0)
	e.Drag = 3
	e.Rotation = NumberRange.new(0, 360)
	e.RotSpeed = NumberRange.new(-90, 90)
	e.Rate = 0
	e.Enabled = false
	e.Parent = a
	e:Emit(n)
end
local function light(pos, color, range, t)
	if visOff() or not room() then return end
	local p = part({ Size = Vector3.new(0.2, 0.2, 0.2), Transparency = 1, CFrame = CFrame.new(pos) }, t + 0.1)
	local l = Instance.new("PointLight") l.Color = color l.Range = range l.Brightness = 3 l.Shadows = false l.Parent = p
	tw(l, t, { Brightness = 0 })
end

-- sounds: SOPAudio's own keys when present (the Settings Effects volume applies), else a plain Sound at her root
local function sfx(key, fallbackId, pos, vol, speed, rootPart)
	if A and A.play then
		local ok = pcall(A.play, key, { kind = "SFX", vol = vol, speed = speed or 1, at = pos, var = 0.04 })
		if ok then return end
	end
	if fallbackId and rootPart then
		local s = Instance.new("Sound")
		s.SoundId = fallbackId s.Volume = vol s.PlaybackSpeed = speed or 1 s.RollOffMaxDistance = 120
		pcall(function() s.SoundGroup = A and A.group and A.group("SFX") or nil end)
		s.Parent = rootPart s:Play() Debris:AddItem(s, 4)
	end
end
local function whoosh(rootPart, vol, speed)
	local s = Instance.new("Sound")
	s.SoundId = WHOOSH_ID s.Volume = vol s.PlaybackSpeed = speed or 1 s.RollOffMaxDistance = 140
	pcall(function() s.SoundGroup = A and A.group and A.group("SFX") or nil end)
	s.Parent = rootPart s:Play() Debris:AddItem(s, 4)
end

local rp = RaycastParams.new()
rp.FilterType = Enum.RaycastFilterType.Exclude
local function groundBelow(char, root, depth)
	rp.FilterDescendantsInstances = { folder, char }
	local ok, hit = pcall(function() return Workspace:Raycast(root.Position, Vector3.new(0, -depth, 0), rp) end)
	if ok and hit then return hit.Position + Vector3.new(0, 0.12, 0) end
	return nil
end

-- ===== per-Seraph sustained FX =====
local watch = {} -- [char] = { conns, trails, stream, feathers, wind }
local function mine(char) return char == lp.Character end
local function hiddenFor(char) return (not mine(char) and st("HideOthersFX") == true) or char:GetAttribute("PhantomInvisible") == true end

local function attachOn(partObj, name, pos)
	local a = Instance.new("Attachment") a.Name = name a.Position = pos a.Parent = partObj return a
end
local function makeTrail(char, limbName)
	local limb = char:FindFirstChild(limbName)
	if not limb then return nil end
	local a0 = attachOn(limb, "SeraphFX_T0", Vector3.new(0, -0.8, 0.35))
	local a1 = attachOn(limb, "SeraphFX_T1", Vector3.new(0, 0.6, 0.35))
	local t = Instance.new("Trail")
	t.Name = "SeraphFX_Trail"
	t.Attachment0, t.Attachment1 = a0, a1
	t.Color = ColorSequence.new(WHITE, HOLY)
	t.Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.35), NumberSequenceKeypoint.new(1, 1) })
	t.Lifetime = 0.32
	t.MinLength = 0.1
	t.LightEmission = 0.7
	t.LightInfluence = 0
	t.FaceCamera = true
	t.WidthScale = NumberSequence.new(1, 0.2)
	t.Enabled = false
	t.Parent = limb
	return { t = t, a0 = a0, a1 = a1 }
end
local function makeEmitter(root, name, rate, opt)
	local a = attachOn(root, name .. "_Att", opt.pos or Vector3.new(0, 0.4, 0.7))
	local e = Instance.new("ParticleEmitter")
	e.Name = name
	e.Texture = TEX.spark
	e.Color = ColorSequence.new(WHITE, opt.color or GOLD)
	e.LightEmission, e.LightInfluence = 0.75, 0
	e.Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, opt.size or 0.45), NumberSequenceKeypoint.new(1, 0) })
	e.Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.2), NumberSequenceKeypoint.new(1, 1) })
	e.Lifetime = NumberRange.new(opt.life or 0.7, (opt.life or 0.7) * 1.5)
	e.Speed = NumberRange.new(opt.speed or 1, (opt.speed or 1) * 2.5)
	e.SpreadAngle = Vector2.new(180, 180)
	e.Acceleration = opt.accel or Vector3.new(0, -1.5, 0)
	e.Rotation = NumberRange.new(0, 360)
	e.RotSpeed = NumberRange.new(-60, 60)
	e.Rate = rate
	e.Enabled = false
	e.Parent = a
	return { e = e, a = a, rate = rate }
end

local function refresh(char, d)
	local root = char:FindFirstChild("HumanoidRootPart")
	if not root then return end
	local fly = char:GetAttribute("Flying") == true and switchOn()
	local glide = char:GetAttribute("SeraphGlide") == true and not fly and switchOn()
	local show = not visOff() and not hiddenFor(char)
	local m = pMul()
	for _, tr in ipairs(d.trails) do if tr.t.Parent then tr.t.Enabled = fly and show end end
	if d.stream and d.stream.e.Parent then d.stream.e.Rate = math.max(2, math.floor(d.stream.rate * m)) d.stream.e.Enabled = fly and show and m > 0 end
	if d.feathers and d.feathers.e.Parent then d.feathers.e.Rate = math.max(2, math.floor(d.feathers.rate * m)) d.feathers.e.Enabled = glide and show and m > 0 end
	-- her own wind loop while flying
	if mine(char) then
		if fly and not d.wind then
			local s = Instance.new("Sound")
			s.Name = "SeraphFX_Wind" s.SoundId = WIND_ID s.Looped = true s.Volume = 0 s.PlaybackSpeed = 1
			pcall(function() s.SoundGroup = A and A.group and A.group("SFX") or nil end)
			s.Parent = root s:Play()
			tw(s, 0.4, { Volume = 0.32 })
			d.wind = s
		elseif not fly and d.wind then
			local s = d.wind d.wind = nil
			tw(s, 0.35, { Volume = 0 }) Debris:AddItem(s, 0.4)
		end
	end
end

local function takeoff(char)
	local root = char:FindFirstChild("HumanoidRootPart")
	if not root or hiddenFor(char) then return end
	local p = root.Position
	local g = groundBelow(char, root, 8) or (p - Vector3.new(0, 3, 0))
	column(g, C(255, 245, 215), 3.2, 22, 0.45)
	ring(g, HOLY, 1.2, 9, 0.5, 0.1)
	disc(g, WHITE, 0.6, 4.5, 0.35, 0.45)
	burst(p - Vector3.new(0, 1.5, 0), WHITE, 18, { size = 0.8, speed = 16, life = 0.75, gravity = 4 })
	light(p, HOLY, 18, 0.45)
	whoosh(root, 0.55, 1.05)
	sfx("MagicSwoosh", nil, p, 0.3, 1.2)
	if mine(char) and F and not motionOff() then pcall(F.fov, 4, 0.06, 0.45) end
end

local function landing(char, reason)
	local root = char:FindFirstChild("HumanoidRootPart")
	if not root or hiddenFor(char) then return end
	local g = groundBelow(char, root, 7)
	if g then
		ring(g, GOLD, 1, 7, 0.45, 0.1)
		disc(g, WHITE, 0.5, 3.8, 0.3, 0.5)
		burst(g + Vector3.new(0, 0.4, 0), WHITE, 10, { size = 0.55, speed = 7, life = 0.6, gravity = 1 })
		sfx("BellDing", nil, g, 0.2, 1.25)
	else
		burst(root.Position, WHITE, 6, { size = 0.5, speed = 5, life = 0.6, gravity = 1 }) -- stopped in mid-air: a soft puff, the glide takes over
		if reason == "empty" then sfx("Chime", nil, root.Position, 0.18, 0.8) end
	end
end

local function unwatch(char)
	local d = watch[char]
	if not d then return end
	watch[char] = nil
	for _, c in ipairs(d.conns) do c:Disconnect() end
	for _, tr in ipairs(d.trails) do pcall(function() tr.t:Destroy() tr.a0:Destroy() tr.a1:Destroy() end) end
	for _, k in ipairs({ "stream", "feathers" }) do if d[k] then pcall(function() d[k].a:Destroy() end) end end
	if d.wind then pcall(function() d.wind:Destroy() end) end
end

local function watchChar(char)
	if watch[char] then return end
	local root = char:WaitForChild("HumanoidRootPart", 10)
	if not root or not char.Parent then return end
	local d = { conns = {}, trails = {} }
	watch[char] = d
	for _, n in ipairs({ "Left Arm", "Right Arm", "LeftHand", "RightHand" }) do
		if #d.trails < 2 then local tr = makeTrail(char, n) if tr then table.insert(d.trails, tr) end end
	end
	d.stream = makeEmitter(root, "SeraphFX_Stream", 10, { pos = Vector3.new(0, 0.6, 0.8), size = 0.4, life = 0.5, speed = 1, color = HOLY })
	d.feathers = makeEmitter(root, "SeraphFX_Feathers", 6, { pos = Vector3.new(0, 1, 0.5), size = 0.35, life = 1.2, speed = 0.6,
		accel = Vector3.new(0, -2.5, 0), color = GOLD })
	local was = char:GetAttribute("Flying") == true
	table.insert(d.conns, char:GetAttributeChangedSignal("Flying"):Connect(function()
		local f = char:GetAttribute("Flying") == true
		if switchOn() then
			if f and not was then takeoff(char)
			elseif was and not f then landing(char, char:GetAttribute("SeraphStopReason")) end
		end
		was = f
		refresh(char, d)
	end))
	table.insert(d.conns, char:GetAttributeChangedSignal("SeraphGlide"):Connect(function() refresh(char, d) end))
	table.insert(d.conns, char.AncestryChanged:Connect(function(_, parent) if parent == nil then unwatch(char) end end))
	local hum = char:FindFirstChildOfClass("Humanoid")
	if hum then table.insert(d.conns, hum.Died:Connect(function() unwatch(char) end)) end
	refresh(char, d)
end

local function considerPlayer(p)
	local function check()
		local c = p.Character
		if c and p:GetAttribute("CurrentKit") == "Seraph" then task.spawn(watchChar, c)
		elseif c and watch[c] then unwatch(c) end
	end
	p.CharacterAdded:Connect(function() task.defer(check) end)
	p:GetAttributeChangedSignal("CurrentKit"):Connect(check)
	check()
end
for _, p in ipairs(Players:GetPlayers()) do considerPlayer(p) end
Players.PlayerAdded:Connect(considerPlayer)

-- settings can change mid-flight: re-apply twice a second (cheap, only Seraphs on screen)
local acc = 0
RunService.Heartbeat:Connect(function(dt)
	acc += dt
	if acc < 0.5 then return end
	acc = 0
	for c, d in pairs(watch) do if c.Parent then refresh(c, d) end end
end)
````

## s0565-part-1

Path: `StarterPlayer/StarterPlayerScripts/SeraphFlightV2.client.lua`

Class: LocalScript. Source line 1; part 1 of 1. Full script SHA-256: `1bc933da5420bff5a1151e2cf59fdfea7a59ff854be6ebc4cec63004abceed1f`.

````lua
-- SeraphFlightV2 (Nov 10 2026, Tab task deafae32). Seraph's NEW flight, written from scratch (the owner 10:35 AM: "rn Sereph's flying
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
-- LookFixNov10d (Tab, Nov 10 2026 11:30 PM; the owner 11:29 PM: the bottom GUI is not aligned / organized): with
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
local bindGeneration = 0
local function bind(c)
	bindGeneration += 1
	local generation = bindGeneration
	if flying then stopFlight("respawn", true) end
	clearConstraints()
	flying, gliding, downHeld, mobileDown = false, false, false, false
	tracks = {}
	char = c
	hum, root, animator = nil, nil, nil
 local nextHum = c:WaitForChild("Humanoid", 10)
 if generation ~= bindGeneration or char ~= c then return end
 local nextRoot = c:WaitForChild("HumanoidRootPart", 10)
 if generation ~= bindGeneration or char ~= c then return end
 local nextAnimator = nextHum and nextHum:WaitForChild("Animator", 10)
 if generation ~= bindGeneration or char ~= c then return end
 hum, root, animator = nextHum, nextRoot, nextAnimator
	meter = Core.METER_MAX
	readServerMeter()
	if not hum or not root then char = nil return end
	hum.Died:Connect(function()
		if char == c and hum == nextHum and generation == bindGeneration then stopFlight("dead", true) setGlide(false) char = nil end
	end)
	-- the body swap at the pillar (KitMorph) keeps the same character model but can replace parts: re-read them
	c.ChildAdded:Connect(function(ch)
		if char ~= c or generation ~= bindGeneration then return end
		if ch.Name == "HumanoidRootPart" and ch:IsA("BasePart") then stopFlight("morph", false) root = ch end
		if ch:IsA("Humanoid") then
   stopFlight("morph", false) hum = ch animator = nil tracks = {}
   local nextAnimator = ch:WaitForChild("Animator", 5)
   if generation ~= bindGeneration or char ~= c or hum ~= ch then return end
   animator = nextAnimator
  end
	end)
end
if lp.Character then task.spawn(bind, lp.Character) end
lp.CharacterAdded:Connect(bind)
lp.CharacterRemoving:Connect(function(c) if c == char then stopFlight("respawn", true) char = nil end end)

_G.SOPSeraphFlightV2 = {
	toggle = toggle,
	state = function() return { flying = flying, gliding = gliding, meter = meter, flyT = flyT, vel = vel, yaw = yaw } end,
}
````

## s0566-part-1

Path: `StarterPlayer/StarterPlayerScripts/SeraphIconHalo.client.lua`

Class: LocalScript. Source line 1; part 1 of 1. Full script SHA-256: `38e6f3dfbf76694500f5674a46573c3f194a85bf40a9f1f58903d9c9513d36c6`.

````lua
-- SeraphIconHalo (Tab, Nov 9 2026 overnight bug fix: "halo mismatch"). Seraph's 3D model wears a floating gold halo, but her
-- blessing icon (the same picture in the Blessings panel, Index, roll, ability button, player card...) had none, so the icon and
-- the character didn't match. This draws a small glowing gold halo ring above the head of every Seraph icon on your screen.
-- Pure UI (a ring made of a rounded frame + strokes), no image upload, no change to the icon picture or to any other script.
-- It follows the icon: when an image swaps to / away from Seraph the halo shows / hides; it scales with the icon's size.
-- Nov 9 2026 (the owner 8:31 AM: "Sereph shouldn't keep he halo" / "It should be her current icon too"): NOT on her in-round
-- ability button (touch SOPActionHUD BlessingButton, PC KitAbilityUI AbilityBtn); the button shows her plain icon like every
-- other blessing. Every other Seraph icon (Blessings menu tile etc.) keeps the halo.
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local player = Players.LocalPlayer
local pg = player:WaitForChild("PlayerGui")

local SERAPH_ICON = "73056765683371"
local GOLD = Color3.fromRGB(255, 214, 102)
local GLOW = Color3.fromRGB(255, 240, 180)

local watched = setmetatable({}, { __mode = "k" })

local function isSeraph(img: string?): boolean
	return type(img) == "string" and string.find(img, SERAPH_ICON, 1, true) ~= nil
end

local rings = setmetatable({}, { __mode = "k" }) -- ring -> true (only Seraph icons have one)

local function makeHalo(lbl: any)
	-- holder = the square the picture is actually drawn in (a "Fit" icon in a wide box is centred, not stretched)
	local holder = Instance.new("Frame")
	holder.Name = "SOPSeraphHalo"
	holder.AnchorPoint = Vector2.new(0.5, 0.5)
	holder.Position = UDim2.fromScale(0.5, 0.5)
	holder.Size = UDim2.fromScale(1, 1)
	holder.BackgroundTransparency = 1
	holder.BorderSizePixel = 0
	holder.Active = false
	holder.ZIndex = lbl.ZIndex + 1
	if lbl.ScaleType == Enum.ScaleType.Fit then
		local ar = Instance.new("UIAspectRatioConstraint")
		ar.AspectRatio = 1
		ar.Parent = holder
	end
	local ring = Instance.new("Frame")
	ring.Name = "Ring"
	ring.AnchorPoint = Vector2.new(0.5, 0.5)
	ring.Position = UDim2.fromScale(0.51, 0.045) -- just above the top of her hair (the icon's head starts at 6 %)
	ring.Size = UDim2.fromScale(0.42, 0.07)
	ring.BackgroundTransparency = 1
	ring.BorderSizePixel = 0
	ring.ZIndex = lbl.ZIndex + 1
	local c = Instance.new("UICorner")
	c.CornerRadius = UDim.new(1, 0)
	c.Parent = ring
	local glow = Instance.new("UIStroke")
	glow.Name = "Glow"
	glow.Color = GLOW
	glow.Transparency = 0.55
	glow.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
	glow.Parent = ring
	local inner = Instance.new("Frame")
	inner.Name = "Inner"
	inner.AnchorPoint = Vector2.new(0.5, 0.5)
	inner.Position = UDim2.fromScale(0.5, 0.5)
	inner.Size = UDim2.fromScale(1, 1)
	inner.BackgroundTransparency = 1
	inner.BorderSizePixel = 0
	inner.ZIndex = lbl.ZIndex + 2
	local c2 = Instance.new("UICorner")
	c2.CornerRadius = UDim.new(1, 0)
	c2.Parent = inner
	local core = Instance.new("UIStroke")
	core.Name = "Core"
	core.Color = GOLD
	core.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
	core.Parent = inner
	inner.Parent = ring
	ring.Parent = holder
	local function fit()
		local w = math.min(lbl.AbsoluteSize.X, lbl.AbsoluteSize.Y)
		core.Thickness = math.max(1, w * 0.026)
		glow.Thickness = math.max(2, w * 0.055)
	end
	fit()
	lbl:GetPropertyChangedSignal("AbsoluteSize"):Connect(fit)
	holder.Parent = lbl
	rings[holder] = glow
	return holder
end

-- the in-round ability button: phones/tablets SOPActionHUD ... BlessingButton.Disc.Glyph; PC KitAbilityUI.AbilityBtn (KitIcon, BlessingArt)
local function onAbilityButton(lbl: Instance): boolean
	local b = lbl:FindFirstAncestor("BlessingButton")
	if b and b:FindFirstAncestor("SOPActionHUD") then return true end
	local a = lbl:FindFirstAncestor("AbilityBtn")
	if a and a:FindFirstAncestor("KitAbilityUI") then return true end
	return false
end

local function update(lbl: any)
	local holder = lbl:FindFirstChild("SOPSeraphHalo")
	if onAbilityButton(lbl) then
		if holder then rings[holder] = nil holder:Destroy() end
		return
	end
	local on = isSeraph(lbl.Image)
	if on and not holder then
		holder = makeHalo(lbl)
	end
	if holder then
		holder.Visible = on
		holder.ZIndex = lbl.ZIndex + 1
		local ring = holder:FindFirstChild("Ring")
		if ring then
			ring.ZIndex = lbl.ZIndex + 1
			local inner = ring:FindFirstChild("Inner")
			if inner then inner.ZIndex = lbl.ZIndex + 2 end
		end
	end
end

local function hook(d: Instance)
	if watched[d] then return end
	if not (d:IsA("ImageLabel") or d:IsA("ImageButton")) then return end
	watched[d] = true
	d:GetPropertyChangedSignal("Image"):Connect(function() pcall(update, d) end)
	-- the touch HUD names/parents its button after building the picture: re-check once it lands in place
	d.AncestryChanged:Connect(function() if d:FindFirstChild("SOPSeraphHalo") then pcall(update, d) end end)
	if isSeraph((d :: any).Image) then pcall(update, d) end
end

for _, d in ipairs(pg:GetDescendants()) do hook(d) end
pg.DescendantAdded:Connect(hook)

-- a soft shimmer so it reads as a glowing halo (only touches the few Seraph rings that exist)
local t0 = os.clock()
RunService.Heartbeat:Connect(function()
	if not next(rings) then return end
	local a = 0.45 + 0.15 * math.sin((os.clock() - t0) * 2.2)
	for holder, glow in pairs(rings) do
		if holder.Parent and holder.Visible then glow.Transparency = a end
	end
end)
````

## s0567-part-1

Path: `StarterPlayer/StarterPlayerScripts/SeraphSkirtSway.client.lua`

Class: LocalScript. Source line 1; part 1 of 1. Full script SHA-256: `56f14fd29a5e21108b8f1fdf11acbb2d093f705cb17b225a146f05dd19c7e62c`.

````lua
-- SeraphSkirtSway (v345): Seraph's skirt is two pieces - the back/sides (Skin_Skirt, fixed to the torso) and a front
-- panel (Skin_SkirtFront) that swings forward from its waist hinge with whichever leg is forward (half the leg's angle),
-- so the skirt can hang slim and close to the body without the legs poking through it when she walks or runs.
-- Client-side and cheap, like SeraphWingFlap: only the front panel's SkinWeld.C0 changes, about the hinge stored on the
-- panel (attributes SkirtHinge = point in Torso space, SkirtGain, SkirtMaxDeg). The panel opens at once with the leg and
-- settles back softly. Visual only: the panel is massless and has no collision, touch or query. No gameplay effect.
local RunService = game:GetService("RunService")

local MAXDIST = 250    -- skip Seraphs far from the camera
local SETTLE = 12      -- how fast the panel falls back when the leg comes back (per second)

local tracked = {}  -- [model] = state
local pending = {}  -- [model] = true while waiting for parts to stream in

local function stop(model)
	local d = tracked[model]
	if not d then return end
	tracked[model] = nil
	if d.weld.Parent then d.weld.C0 = d.rest end
end

local function tryStart(model)
	if tracked[model] then return true end
	local torso = model:FindFirstChild("Torso")
	local rl = model:FindFirstChild("Right Leg")
	local ll = model:FindFirstChild("Left Leg")
	local hum = model:FindFirstChildOfClass("Humanoid")
	local panel = model:FindFirstChild("Skin_SkirtFront")
	local weld = panel and panel:FindFirstChild("SkinWeld")
	local hinge = panel and panel:GetAttribute("SkirtHinge")
	if not (torso and rl and ll and hum and weld and weld:IsA("Weld") and typeof(hinge) == "Vector3") then return false end
	if hum.Health <= 0 then return false end
	local gain = panel:GetAttribute("SkirtGain")
	local maxDeg = panel:GetAttribute("SkirtMaxDeg")
	tracked[model] = {
		torso = torso, rl = rl, ll = ll, hum = hum, weld = weld, rest = weld.C0,
		hinge = CFrame.new(hinge),
		gain = type(gain) == "number" and gain or 0.5,
		max = math.rad(type(maxDeg) == "number" and maxDeg or 25),
		cur = 0,
	}
	return true
end

local function consider(model)
	if not model:IsA("Model") then return end
	if tryStart(model) then pending[model] = nil return end
	pending[model] = os.clock() + 10   -- parts may still be streaming in: retry for 10 s
end

-- forward swing of a leg relative to the torso, in radians (+ = foot ahead of her, - = behind)
local function legForward(torsoCF, leg)
	local up = torsoCF:VectorToObjectSpace(leg.CFrame.UpVector)
	return math.atan2(up.Z, up.Y)
end

for _, c in ipairs(workspace:GetChildren()) do consider(c) end
workspace.ChildAdded:Connect(consider)
workspace.ChildRemoved:Connect(function(c)
	stop(c)
	pending[c] = nil
end)

RunService.RenderStepped:Connect(function(dt)
	if next(pending) ~= nil then
		local now = os.clock()
		for model, untilT in pairs(pending) do
			if tryStart(model) or now > untilT or not model.Parent then pending[model] = nil end
		end
	end
	if next(tracked) == nil then return end
	local cam = workspace.CurrentCamera
	local camPos = cam and cam.CFrame.Position
	for model, d in pairs(tracked) do
		if not model.Parent or not d.torso.Parent or not d.weld.Parent or d.hum.Health <= 0 then
			stop(model)
		elseif not camPos or (d.torso.CFrame.Position - camPos).Magnitude <= MAXDIST then
			local tcf = d.torso.CFrame
			local th = math.max(0, legForward(tcf, d.rl), legForward(tcf, d.ll))
			local target = math.min(d.max, d.gain * th)
			if target >= d.cur then
				d.cur = target
			else
				d.cur = target + (d.cur - target) * math.exp(-SETTLE * (dt or 0.016))
			end
			d.weld.C0 = d.hinge * CFrame.Angles(d.cur, 0, 0) * d.hinge:Inverse() * d.rest
		end
	end
end)
````

## s0568-part-1

Path: `StarterPlayer/StarterPlayerScripts/SeraphWingFlap.client.lua`

Class: LocalScript. Source line 1; part 1 of 1. Full script SHA-256: `7c8b7206c9d8866b6008fecff5edc6022ffa3fb83162f984ffd9202014a1382a`.

````lua
-- SeraphWingFlap (v88): slow idle angel-wing motion for every Seraph morph this client can see.
-- Client-side and cheap: each wing's Weld.C0 swings about its root hinge (attributes FlapHinge /
-- FlapSide on the wing, set on KitRigs.Seraph). The rest pose is never changed. It starts when a
-- Seraph character appears in workspace and stops + restores the rest pose when it dies or is removed.
local RunService = game:GetService("RunService")

local AMP = math.rad(10)   -- +-10 degrees about the root hinge
local PERIOD = 3           -- seconds per open/close cycle
local LIFT = 0.35          -- the tips rise a little as the wings open
local MAXDIST = 300        -- skip Seraphs far from the camera

local tracked = {}  -- [model] = { torso = Part, wings = {...}, conns = {...} }
local pending = {}  -- [model] = connection waiting for parts to stream in

local function stop(model)
	local d = tracked[model]
	if not d then return end
	tracked[model] = nil
	for _, c in ipairs(d.conns) do c:Disconnect() end
	for _, w in ipairs(d.wings) do
		if w.weld.Parent then w.weld.C0 = w.rest end
	end
end

local function tryStart(model)
	if tracked[model] then return true end
	local torso = model:FindFirstChild("Torso")
	local hum = model:FindFirstChildOfClass("Humanoid")
	if not torso or not hum or hum.Health <= 0 then return false end
	local wings = {}
	for _, n in ipairs({ "WingR", "WingL" }) do
		local p = model:FindFirstChild(n)
		local weld = p and p:FindFirstChild("SkinWeld")
		local hinge = p and p:GetAttribute("FlapHinge")
		local side = p and p:GetAttribute("FlapSide")
		if weld and weld:IsA("Weld") and typeof(hinge) == "Vector3" and type(side) == "number" then
			table.insert(wings, { weld = weld, rest = weld.C0, hinge = CFrame.new(hinge), side = side })
		end
	end
	if #wings < 2 then return false end
	local d = { torso = torso, wings = wings, conns = {} }
	tracked[model] = d
	table.insert(d.conns, hum.Died:Connect(function() stop(model) end))
	table.insert(d.conns, model.AncestryChanged:Connect(function()
		if not model:IsDescendantOf(workspace) then stop(model) end
	end))
	return true
end

local function consider(model)
	if not model:IsA("Model") or not model:GetAttribute("WingFlap") then return end
	if tryStart(model) or pending[model] then return end
	-- parts may still be streaming in: retry as descendants arrive
	pending[model] = model.DescendantAdded:Connect(function()
		if tryStart(model) or not model:IsDescendantOf(workspace) then
			if pending[model] then pending[model]:Disconnect(); pending[model] = nil end
		end
	end)
	task.delay(10, function()
		if pending[model] then pending[model]:Disconnect(); pending[model] = nil end
	end)
end

for _, c in ipairs(workspace:GetChildren()) do consider(c) end
workspace.ChildAdded:Connect(consider)
workspace.ChildRemoved:Connect(function(c)
	stop(c)
	if pending[c] then pending[c]:Disconnect(); pending[c] = nil end
end)

RunService.RenderStepped:Connect(function()
	if next(tracked) == nil then return end
	local a = AMP * math.sin(2 * math.pi * os.clock() / PERIOD)
	local cam = workspace.CurrentCamera
	local camPos = cam and cam.CFrame.Position
	for model, d in pairs(tracked) do
		if not d.torso.Parent then
			stop(model)
		elseif not camPos or (d.torso.Position - camPos).Magnitude <= MAXDIST then
			for _, w in ipairs(d.wings) do
				local s = w.side
				local rot = CFrame.fromAxisAngle(Vector3.zAxis, s * a * LIFT) * CFrame.fromAxisAngle(Vector3.yAxis, s * a)
				w.weld.C0 = w.hinge * rot * w.hinge:Inverse() * w.rest
			end
		end
	end
end)
````

## s0569-part-1

Path: `StarterPlayer/StarterPlayerScripts/ShieldBarrierClient.client.lua`

Class: LocalScript. Source line 1; part 1 of 1. Full script SHA-256: `5ba4b3855e430175dfe14632b2e952fac0345786f03e5e83087bc50d0e3b8688`.

````lua
-- ShieldBarrierClient (Tab, Nov 12 2026, overnight lead). The OG SHIELD's forward barrier, drawn on every client.
-- the owner's brief (10:24 PM Nov 11): the OG Shield back as a broad translucent barrier (Reinhardt-inspired, original to SOP); raising,
-- blocking, weakening, breaking and lowering must read clearly, with animation, VFX and SFX lined up with the real server action.
-- The SERVER decides everything (MeterItemServer + CombatUtil.barrierBlocks); this script only shows it:
--   character attribute SOPBarrierUp (set/cleared by the server) = the wall is up; the Tool's MeterValue = durability;
--   RemoteEvent ReplicatedStorage.ShieldBarrierFX: ("raise", char, pct) ("block", char, at, power, pct, broke) ("break", char) ("lower", char).
-- The wall: ReplicatedStorage.ShieldBarrierNov12Lib (Blender meshes Glass + Rim + Shard1..3) welded in front of the root.
-- Your own wall turns with your CAMERA while it's up (aim it like you'd aim a hit); bots turn theirs on the server.
-- Feedback per step: RAISE = pop-in (0.16 s back-out) + up-whoosh + rim flash; HOLD = slow shimmer; BLOCK = ripple + sparks at the
-- exact spot the hit met the wall + clang + a tiny shake for the holder; WEAKER = the glass shifts sky-blue -> amber -> red and
-- flickers under 25 %; BREAK = shards burst + crack + pop; LOWER = shrink-out. Low detail keeps the wall, its colour and the sounds.
-- SWITCH: ReplicatedStorage.ShieldBarrierNov12 (BoolValue). false = nothing here runs.
local Players = game:GetService("Players")
local RS = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")
local Workspace = game:GetService("Workspace")
local Debris = game:GetService("Debris")

local sw = RS:WaitForChild("ShieldBarrierNov12", 30)
if not (sw and sw:IsA("BoolValue") and sw.Value) then return end
local fxRemote = RS:WaitForChild("ShieldBarrierFX", 30)
local player = Players.LocalPlayer

local TEX = { ring = "rbxassetid://96543115647296", star4 = "rbxassetid://99065666106233", softglow = "rbxassetid://92572439839617",
	burst = "rbxassetid://122297289894991", sparkle = "rbxassetid://112381050041303", smoke = "rbxassetid://96133699881625" }
local SND = { up = "rbxassetid://9116418035", block = "rbxassetid://9119072674", clang = "rbxassetid://9125672562",
	crack = "rbxassetid://9114858583", pop = "rbxassetid://9113263647", whoosh = "rbxassetid://9126229490" }
local C_FULL = Color3.fromRGB(110, 200, 255)
local C_MID = Color3.fromRGB(255, 196, 80)
local C_LOW = Color3.fromRGB(255, 92, 84)
local C_RIM_FLASH = Color3.fromRGB(255, 255, 255)

local function low()
	return player:GetAttribute("LowDetailMode") == true or player:GetAttribute("DisableVisualEffects") == true
end
local fxFolder = Workspace:FindFirstChild("SOPBarrierFX")
if not fxFolder then fxFolder = Instance.new("Folder") fxFolder.Name = "SOPBarrierFX" fxFolder.Parent = Workspace end

local function sound(id, at, vol, pitch)
	local s = Instance.new("Sound")
	s.SoundId = id s.Volume = vol or 0.6 s.PlaybackSpeed = pitch or 1
	s.RollOffMinDistance = 12 s.RollOffMaxDistance = 140
	if typeof(at) == "Vector3" then
		local a = Instance.new("Attachment") a.WorldPosition = at a.Parent = Workspace.Terrain s.Parent = a Debris:AddItem(a, 3)
	elseif typeof(at) == "Instance" then s.Parent = at else s.Parent = Workspace end
	s:Play()
	Debris:AddItem(s, 3)
end
local function tw(o, t, props, style, dir)
	local ok, tn = pcall(function() return TweenService:Create(o, TweenInfo.new(t, style or Enum.EasingStyle.Quad, dir or Enum.EasingDirection.Out), props) end)
	if ok and tn then tn:Play() end
	return tn
end
local function colorFor(pct)
	pct = math.clamp(pct or 100, 0, 100)
	if pct >= 60 then return C_FULL end
	if pct >= 25 then return C_MID:Lerp(C_FULL, (pct - 25) / 35) end
	return C_LOW:Lerp(C_MID, pct / 25)
end
local function emitAt(pos, o)
	local a = Instance.new("Attachment") a.WorldPosition = pos a.Parent = Workspace.Terrain
	local e = Instance.new("ParticleEmitter")
	e.Texture = o.tex or TEX.star4
	e.Color = ColorSequence.new(o.c1 or Color3.new(1, 1, 1), o.c2 or o.c1 or Color3.new(1, 1, 1))
	e.LightEmission = o.le or 0.25
	e.Size = o.size or NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.6), NumberSequenceKeypoint.new(1, 0) })
	e.Transparency = o.tr or NumberSequence.new({ NumberSequenceKeypoint.new(0, 0), NumberSequenceKeypoint.new(1, 1) })
	e.Lifetime = o.life or NumberRange.new(0.25, 0.45)
	e.Speed = o.speed or NumberRange.new(12, 22)
	e.SpreadAngle = o.spread or Vector2.new(180, 180)
	e.Drag = o.drag or 6
	e.Rate = 0
	e.RotSpeed = NumberRange.new(-200, 200)
	e.Rotation = NumberRange.new(0, 360)
	e.EmissionDirection = Enum.NormalId.Front
	if o.dir then a.WorldCFrame = CFrame.lookAt(pos, pos + o.dir) end
	e.Parent = a
	e:Emit(o.n or 10)
	Debris:AddItem(a, 1.5)
end

-- ===== the wall model =====
local walls = {} -- [char] = { vis, glass, rim, root, sizeG, sizeR, pct, built }
local function libPart(name) local lib = RS:FindFirstChild("ShieldBarrierNov12Lib") local p = lib and lib:FindFirstChild(name) return (p and p:IsA("BasePart")) and p or nil end
local function offsetOf(name)
	local lib = RS:FindFirstChild("ShieldBarrierNov12Lib")
	local v = lib and lib:GetAttribute(name .. "Offset")
	if typeof(v) == "CFrame" then return v end
	return CFrame.new(0, 0.5, -4.2) -- the wall's centre: in front of the root (fallback if the lib has no offset)
end
local function prep(p)
	p.Anchored = false p.CanCollide = false p.CanTouch = false p.CanQuery = false p.Massless = true p.CastShadow = false
	pcall(function() p.EnableFluidForces = false end)
	return p
end
local function fallbackWall(vis)
	-- only if the Blender meshes failed to load: a plain curved strip, so the gameplay cue (where the wall is) never disappears
	local g = Instance.new("Model") g.Name = "FallbackGlass"
	for i = -3, 3 do
		local a = math.rad(i * 18)
		local p = prep(Instance.new("Part"))
		p.Size = Vector3.new(1.5, 7, 0.2) p.Material = Enum.Material.ForceField p.Color = C_FULL p.Transparency = 0
		p:SetAttribute("Off", CFrame.Angles(0, a, 0) * CFrame.new(0, 0.5, -4.2))
		p.Parent = g
	end
	g.Parent = vis
	return g
end
local function weldTo(root, part, off)
	part.CFrame = root.CFrame * off
	local w = Instance.new("Weld") w.Part0 = root w.Part1 = part w.C0 = off w.C1 = CFrame.new() w.Parent = part
end
local function build(char)
	local root = char:FindFirstChild("HumanoidRootPart")
	if not root then return nil end
	local vis = Instance.new("Model") vis.Name = "Barrier_" .. char.Name
	local st = { vis = vis, root = root, pct = 100, char = char }
	local g, r = libPart("Glass"), libPart("Rim")
	if g then
		st.glass = prep(g:Clone()) st.glass.Name = "Glass"
		-- the lib's own look (ART-A: tinted SmoothPlastic at ~0.45) so it reads in bright day lighting; colour follows durability
		st.glass.Color = C_FULL
		st.baseT = st.glass.Transparency
		st.sizeG = st.glass.Size
		st.glass.Parent = vis
		weldTo(root, st.glass, offsetOf("Glass"))
	else
		local fb = fallbackWall(vis)
		for _, p in ipairs(fb:GetChildren()) do weldTo(root, p, p:GetAttribute("Off")) end
		st.fallback = fb
	end
	if r then
		st.rim = prep(r:Clone()) st.rim.Name = "Rim"
		st.sizeR = st.rim.Size
		st.rim.Parent = vis
		weldTo(root, st.rim, offsetOf("Rim"))
	end
	vis.Parent = fxFolder
	return st
end
local function setColor(st, pct)
	st.pct = pct
	local c = colorFor(pct)
	if st.glass then st.glass.Color = c end
	if st.fallback then for _, p in ipairs(st.fallback:GetChildren()) do p.Color = c end end
end
local function popIn(st)
	if st.glass and st.sizeG then st.glass.Size = st.sizeG * 0.35 tw(st.glass, 0.16, { Size = st.sizeG }, Enum.EasingStyle.Back) end
	if st.rim and st.sizeR then
		st.rim.Size = st.sizeR * 0.35 tw(st.rim, 0.16, { Size = st.sizeR }, Enum.EasingStyle.Back)
		local c0 = st.rim.Color st.rim.Color = C_RIM_FLASH tw(st.rim, 0.25, { Color = c0 })
	end
end
local function remove(char, how)
	local st = walls[char]
	if not st then return end
	walls[char] = nil
	local vis = st.vis
	if how == "break" then
		vis:Destroy()
		return
	end
	-- lower: shrink out
	if st.glass and st.sizeG then tw(st.glass, 0.12, { Size = st.sizeG * 0.25, Transparency = 0.9 }, Enum.EasingStyle.Quad, Enum.EasingDirection.In) end
	if st.rim and st.sizeR then tw(st.rim, 0.12, { Size = st.sizeR * 0.25, Transparency = 0.9 }, Enum.EasingStyle.Quad, Enum.EasingDirection.In) end
	Debris:AddItem(vis, 0.14)
end
local function toolOf(char)
	for _, t in ipairs(char:GetChildren()) do if t:IsA("Tool") and t:GetAttribute("ItemId") == "Shield" then return t end end
	return nil
end

-- ===== the holder's own animations (Blender-authored, attributes on the switch: Anim<Name>_R6 / _R15) =====
local tracks = setmetatable({}, { __mode = "k" }) -- [humanoid][animId] (a respawn gets fresh tracks)
local function animId(name, hum)
	local rig = hum.RigType == Enum.HumanoidRigType.R15 and "_R15" or "_R6"
	local id = sw:GetAttribute("Anim" .. name .. rig)
	if type(id) == "number" then id = "rbxassetid://" .. tostring(id) end
	return type(id) == "string" and id ~= "" and id or nil
end
local function play(name, fade, speed)
	local char = player.Character
	local hum = char and char:FindFirstChildOfClass("Humanoid")
	local an = hum and hum:FindFirstChildOfClass("Animator")
	if not an then return nil end
	local id = animId(name, hum)
	if not id then return nil end
	local key = id
	tracks[hum] = tracks[hum] or {}
	local tr = tracks[hum][key]
	if not tr then
		local a = Instance.new("Animation") a.AnimationId = id
		local ok, t = pcall(function() return an:LoadAnimation(a) end)
		if not ok or not t then return nil end
		tr = t tracks[hum][key] = tr
		tr.Priority = Enum.AnimationPriority.Action
		if name == "Hold" then tr.Looped = true end
	end
	tr:Play(fade or 0.06, 1, speed or 1)
	return tr
end
local function stopAnim(name, fade)
	local char = player.Character
	local hum = char and char:FindFirstChildOfClass("Humanoid")
	if not hum then return end
	local id = animId(name, hum)
	local tr = id and tracks[hum] and tracks[hum][id]
	if tr and tr.IsPlaying then tr:Stop(fade or 0.08) end
end
local function stopAll()
	for _, n in ipairs({ "Raise", "Hold", "Block" }) do stopAnim(n, 0.08) end
end

-- ===== my wall follows my camera =====
local mine = nil -- { hum, auto }
local function myUp(on)
	local char = player.Character
	local hum = char and char:FindFirstChildOfClass("Humanoid")
	if on and hum then
		if not mine then mine = { hum = hum, auto = hum.AutoRotate } end
		hum.AutoRotate = false
	elseif mine then
		if mine.hum and mine.hum.Parent then mine.hum.AutoRotate = mine.auto ~= false end
		mine = nil
	end
end
RunService.RenderStepped:Connect(function(dt)
	if not mine then return end
	local char = player.Character
	local root = char and char:FindFirstChild("HumanoidRootPart")
	local cam = Workspace.CurrentCamera
	if not (root and cam) or char:GetAttribute("SOPBarrierUp") ~= true then return end
	local lv = cam.CFrame.LookVector
	local f = Vector3.new(lv.X, 0, lv.Z)
	if f.Magnitude < 0.05 then return end
	local cur = root.CFrame.LookVector
	local want = math.atan2(-f.X, -f.Z)
	local have = math.atan2(-cur.X, -cur.Z)
	local d = (want - have + math.pi) % (2 * math.pi) - math.pi
	local maxStep = math.rad(720) * dt -- snappy, not instant: rivals can read the turn
	local step = math.clamp(d, -maxStep, maxStep)
	root.CFrame = CFrame.new(root.Position) * CFrame.Angles(0, have + step, 0)
end)

-- ===== events =====
local function onRaise(char, pct)
	if walls[char] then return end
	local st = build(char)
	if not st then return end
	walls[char] = st
	setColor(st, pct or 100)
	popIn(st)
	local root = st.root
	sound(SND.up, root, 0.7, 1.05)
	sound(SND.whoosh, root, 0.35, 1.25)
	if not low() and st.glass then emitAt(st.glass.Position, { tex = TEX.sparkle, c1 = C_FULL, c2 = Color3.new(1, 1, 1), n = 8, speed = NumberRange.new(3, 7), life = NumberRange.new(0.3, 0.5) }) end
	if char == player.Character then
		myUp(true)
		local r = play("Raise", 0.04)
		task.delay(r and math.min(r.Length > 0 and r.Length or 0.2, 0.3) or 0, function()
			if walls[char] then play("Hold", 0.08) end
		end)
	end
end
local shakeT = 0
local function onBlock(char, at, power, pct, broke)
	local st = walls[char]
	local root = char and char:FindFirstChild("HumanoidRootPart")
	if typeof(at) ~= "Vector3" and root then at = root.Position + root.CFrame.LookVector * 4.2 end
	if not at then return end
	local big = (tonumber(power) or 30) >= 45
	local dirOut = root and Vector3.new(at.X - root.Position.X, 0, at.Z - root.Position.Z) or Vector3.new(0, 0, -1)
	if dirOut.Magnitude < 0.05 then dirOut = Vector3.new(0, 0, -1) end
	dirOut = dirOut.Unit
	-- ripple ring flat on the wall at the hit point + sparks back toward the attacker (essential: kept in low detail, smaller)
	emitAt(at, { tex = TEX.ring, c1 = Color3.new(1, 1, 1), c2 = colorFor(pct), n = 1, speed = NumberRange.new(0, 0), spread = Vector2.new(0, 0),
		size = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.6), NumberSequenceKeypoint.new(1, big and 5.5 or 4) }),
		tr = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0), NumberSequenceKeypoint.new(1, 1) }), life = NumberRange.new(0.28, 0.28), le = 0.35, dir = dirOut })
	if not low() then
		emitAt(at, { tex = TEX.star4, c1 = Color3.fromRGB(255, 246, 200), c2 = colorFor(pct), n = big and 14 or 8, speed = NumberRange.new(14, 26), spread = Vector2.new(55, 55), dir = dirOut, drag = 7 })
	end
	sound(SND.block, at, big and 0.9 or 0.7, big and 0.9 or 1.05)
	if big then sound(SND.clang, at, 0.35, 1.15) end
	if st then
		setColor(st, pct or st.pct)
		if st.glass then
			-- glass flash: the wall itself answers the hit
			st.glass.Color = Color3.new(1, 1, 1)
			tw(st.glass, 0.18, { Color = colorFor(pct or st.pct) })
			if st.sizeG then st.glass.Size = st.sizeG * 1.04 tw(st.glass, 0.12, { Size = st.sizeG }) end
		end
	end
	if char == player.Character then
		shakeT = os.clock()
		local tr = play("Block", 0.02)
		-- 60 ms hit-stop on the hold pose: the block lands as a beat, not a blur
		local hum = char:FindFirstChildOfClass("Humanoid")
		local id = hum and animId("Hold", hum)
		local hold = id and tracks[id .. tostring(hum)]
		if hold and hold.IsPlaying then hold:AdjustSpeed(0) task.delay(0.06, function() if hold.IsPlaying then hold:AdjustSpeed(1) end end) end
	end
	if broke then -- the "break" event follows; nothing else here
	end
end
local function onBreak(char)
	local st = walls[char]
	local root = char and char:FindFirstChild("HumanoidRootPart")
	local center = (st and st.glass and st.glass.Position) or (root and root.Position + root.CFrame.LookVector * 4.2)
	if center then
		sound(SND.crack, center, 0.9, 1.0)
		sound(SND.pop, center, 0.6, 0.8)
		emitAt(center, { tex = TEX.burst, c1 = Color3.new(1, 1, 1), c2 = C_LOW, n = 1, speed = NumberRange.new(0, 0), spread = Vector2.new(0, 0),
			size = NumberSequence.new({ NumberSequenceKeypoint.new(0, 2), NumberSequenceKeypoint.new(1, 7) }), life = NumberRange.new(0.25, 0.25), le = 0.3 })
		-- shards (Blender meshes), local physics, gone in 0.9 s
		local n = low() and 3 or 8
		for i = 1, n do
			local src = libPart("Shard" .. tostring((i - 1) % 3 + 1))
			local p
			if src then p = src:Clone() else p = Instance.new("Part") p.Size = Vector3.new(0.8, 1.1, 0.15) p.Material = Enum.Material.Glass p.Color = C_FULL p.Transparency = 0.3 end
			p.Anchored = false p.CanCollide = false p.CanTouch = false p.CanQuery = false p.Massless = false p.CastShadow = false
			local off = Vector3.new(math.random(-30, 30) / 10, math.random(-25, 30) / 10, 0)
			local base = root and CFrame.lookAt(center, center + Vector3.new(root.CFrame.LookVector.X, 0, root.CFrame.LookVector.Z)) or CFrame.new(center)
			p.CFrame = base * CFrame.new(off) * CFrame.Angles(math.random() * 6, math.random() * 6, math.random() * 6)
			p.Parent = fxFolder
			local out = (p.Position - (root and root.Position or center))
			out = Vector3.new(out.X, 0, out.Z)
			out = (out.Magnitude > 0.05 and out.Unit or Vector3.new(0, 0, -1)) * math.random(14, 24) + Vector3.new(0, math.random(10, 20), 0)
			pcall(function() p.AssemblyLinearVelocity = out p.AssemblyAngularVelocity = Vector3.new(math.random(-12, 12), math.random(-12, 12), math.random(-12, 12)) end)
			tw(p, 0.85, { Transparency = 1 }, Enum.EasingStyle.Quad, Enum.EasingDirection.In)
			Debris:AddItem(p, 0.9)
		end
	end
	remove(char, "break")
	if char == player.Character then
		stopAll()
		play("Break", 0.02)
		myUp(false)
	end
end
local function onLower(char)
	if walls[char] then
		local root = char:FindFirstChild("HumanoidRootPart")
		if root then sound(SND.whoosh, root, 0.25, 0.9) end
	end
	remove(char, "lower")
	if char == player.Character then
		stopAll()
		play("Lower", 0.05)
		myUp(false)
	end
end
if fxRemote then
	fxRemote.OnClientEvent:Connect(function(kind, char, a, b, c, d)
		if typeof(char) ~= "Instance" then return end
		if kind == "raise" then onRaise(char, a)
		elseif kind == "block" then onBlock(char, a, b, c, d)
		elseif kind == "break" then onBreak(char)
		elseif kind == "lower" then onLower(char) end
	end)
end

-- ===== the attribute is the truth (late joiners, a missed event, death, round end, a respawn) =====
local acc = 0
RunService.Heartbeat:Connect(function(dt)
	-- the holder's tiny shake on a block (60 ms, camera only)
	if os.clock() - shakeT < 0.08 then
		local cam = Workspace.CurrentCamera
		if cam and not low() then cam.CFrame = cam.CFrame * CFrame.new((math.random() - 0.5) * 0.12, (math.random() - 0.5) * 0.12, 0) end
	end
	acc += dt
	if acc < 0.1 then return end
	acc = 0
	for char, st in pairs(walls) do
		local hum = char:FindFirstChildOfClass("Humanoid")
		if not char.Parent or char:GetAttribute("SOPBarrierUp") ~= true or not hum or hum.Health <= 0 or not st.root.Parent then
			onLower(char)
		else
			local t = toolOf(char)
			local pct = t and t:GetAttribute("MeterValue")
			if type(pct) == "number" and math.abs(pct - st.pct) >= 1 then setColor(st, pct) end
			if st.glass and st.pct < 25 then local b = st.baseT or 0 st.glass.Transparency = (math.floor(os.clock() * 8) % 2 == 0) and math.min(0.9, b + 0.3) or b end -- weak: blinks lighter (never more opaque than its normal look)
		end
	end
	-- someone whose wall is up but we never saw the raise (joined late, missed the event)
	local function check(char)
		if char and char:GetAttribute("SOPBarrierUp") == true and not walls[char] then
			local t = toolOf(char)
			onRaise(char, t and t:GetAttribute("MeterValue") or 100)
		end
	end
	for _, p in ipairs(Players:GetPlayers()) do check(p.Character) end
	local bots = Workspace:FindFirstChild("Bots")
	if bots then for _, m in ipairs(bots:GetChildren()) do check(m) end end
	if mine and (not player.Character or player.Character:GetAttribute("SOPBarrierUp") ~= true) then myUp(false) stopAll() end
end)
player.CharacterAdded:Connect(function() mine = nil table.clear(tracks) end)
-- (SOP Test only) playtest log lines for the scripted real client
if game.PlaceId == <place id> then
	local tl = RS:FindFirstChild("ShieldTestNov12Log") or RS:WaitForChild("ShieldTestNov12Log", 20)
	if tl then tl.OnClientEvent:Connect(function(s) print("[ShieldTest] " .. tostring(s)) end) end
	if fxRemote then fxRemote.OnClientEvent:Connect(function(kind, char, a, b, c, d)
		print(string.format("[ShieldBarrierClient] %s %s %s %s %s", tostring(kind), typeof(char) == "Instance" and char.Name or "?", tostring(a), tostring(b), tostring(c)))
	end) end
end
print("[ShieldBarrierClient] on, lib=" .. tostring(RS:FindFirstChild("ShieldBarrierNov12Lib") ~= nil))
````

## s0570-part-1

Path: `StarterPlayer/StarterPlayerScripts/SlothYawnFX.client.lua`

Class: LocalScript. Source line 1; part 1 of 1. Full script SHA-256: `3a04c324360b8f9a11d2276e30d7054eb3a11e159db3ad9869bcdf09c22fa5fe`.

````lua
-- SlothYawnFX (task d4ad5080, Oct 23 2026; the owner: "improve visuals"): the Sloth's YAWN wave, drawn on every screen so it rolls
-- smoothly. In the real game (v451-v454) the old server rings read as a small white puff. Now: a big cartoony lilac wave rolls
-- out across the whole 90 studs of the 35 degree cone (the exact area that shoves), with a white foam crest curling forward,
-- sleepy puffs left behind it, a ground shock ring, a giant "YAWN!" pop over the Sloth, a camera kick for him and for anyone
-- the wave rolls over, and "Zzz" over everyone it hits. Looks only: the shove itself is still KitAbilityHandler's.
local Players = game:GetService("Players")
local RS = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")
local player = Players.LocalPlayer
local ev = RS:WaitForChild("SlothFX", 30)
if not ev then return end

local RANGE, CONE, SPEED = 90, 35, 80
local BODY = Color3.fromRGB(176, 132, 255)
local DEEP = Color3.fromRGB(120, 70, 230)
local FOAM = Color3.fromRGB(246, 238, 255)
local N = 15

local function folder()
	local f = workspace:FindFirstChild("SlothYawnLocal")
	if not f then f = Instance.new("Folder") f.Name = "SlothYawnLocal" f.Parent = workspace end
	return f
end
local function part(shape, col, mat, transp)
	local p = Instance.new("Part") p.Anchored = true p.CanCollide = false p.CanQuery = false p.CanTouch = false p.CastShadow = false
	p.Shape = shape or Enum.PartType.Ball p.Color = col p.Material = mat or Enum.Material.SmoothPlastic p.Transparency = transp or 0
	p.Size = Vector3.new(1, 1, 1) p.TopSurface = Enum.SurfaceType.Smooth p.BottomSurface = Enum.SurfaceType.Smooth
	p.Parent = folder()
	return p
end
local function __sopMotionOff() -- v97x (Tab bug hunt, Nov 10): Settings > Camera Shake off / Reduced Motion = no camera shake or FOV kick here
	local p = game:GetService("Players").LocalPlayer
	return p ~= nil and (p:GetAttribute("ReducedMotion") == true or p:GetAttribute("CameraShake") == false)
end
local function shake(mag, dur)
	if __sopMotionOff() then return end
	local t0 = os.clock()
	local name = "SlothYawnShake" .. tostring(t0)
	RunService:BindToRenderStep(name, Enum.RenderPriority.Camera.Value + 2, function()
		local u = (os.clock() - t0) / dur
		if u >= 1 then RunService:UnbindFromRenderStep(name) return end
		local m = mag * (1 - u) ^ 2
		local cam = workspace.CurrentCamera
		if cam then cam.CFrame = cam.CFrame * CFrame.Angles(math.rad((math.random() - 0.5) * m), math.rad((math.random() - 0.5) * m), math.rad((math.random() - 0.5) * m * 0.6)) end
	end)
end
local fovBase, fovUntil = nil, 0 -- two kicks close together must go back to the real FOV, not the raised one
local function fovKick(add, dur)
	if __sopMotionOff() then return end
	local cam = workspace.CurrentCamera
	if not cam then return end
	local base = (os.clock() < fovUntil and fovBase) or cam.FieldOfView
	fovBase, fovUntil = base, math.max(fovUntil, os.clock() + dur + 0.1)
	local tw = TweenService:Create(cam, TweenInfo.new(dur * 0.3, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), { FieldOfView = base + add })
	tw:Play()
	task.delay(dur * 0.3, function()
		if cam.Parent then TweenService:Create(cam, TweenInfo.new(dur * 0.7, Enum.EasingStyle.Quad), { FieldOfView = base }):Play() end
	end)
end
local function popText(adornee, text, col, studs, life, rise)
	local bb = Instance.new("BillboardGui") bb.Name = "SlothPop" bb.Adornee = adornee bb.AlwaysOnTop = true bb.LightInfluence = 0
	bb.Size = UDim2.fromScale(0, 0) bb.StudsOffset = Vector3.new(0, 4, 0) bb.MaxDistance = 400 bb.Parent = folder()
	local t = Instance.new("TextLabel") t.Size = UDim2.fromScale(1, 1) t.BackgroundTransparency = 1 t.Font = Enum.Font.FredokaOne
	t.Text = text t.TextScaled = true t.TextColor3 = col t.TextStrokeColor3 = Color3.fromRGB(40, 16, 80) t.TextStrokeTransparency = 0 t.Rotation = -8 t.Parent = bb
	local st = Instance.new("UIStroke") st.Color = Color3.fromRGB(40, 16, 80) st.Thickness = 3 st.Parent = t
	local w, h = studs, studs * 0.42
	TweenService:Create(bb, TweenInfo.new(0.22, Enum.EasingStyle.Back, Enum.EasingDirection.Out), { Size = UDim2.fromScale(w * 1.2, h * 1.2) }):Play()
	task.delay(0.22, function() if bb.Parent then TweenService:Create(bb, TweenInfo.new(0.15), { Size = UDim2.fromScale(w, h) }):Play() end end)
	task.delay(life * 0.55, function()
		if not bb.Parent then return end
		TweenService:Create(bb, TweenInfo.new(life * 0.45), { StudsOffset = Vector3.new(0, 4 + rise, 0) }):Play()
		TweenService:Create(t, TweenInfo.new(life * 0.45), { TextTransparency = 1, TextStrokeTransparency = 1 }):Play()
		TweenService:Create(st, TweenInfo.new(life * 0.45), { Transparency = 1 }):Play()
	end)
	task.delay(life + 0.05, function() bb:Destroy() end)
end
local function myRoot()
	local c = player.Character
	return c and c:FindFirstChild("HumanoidRootPart")
end

local function yawn(char, pos, dir)
	dir = Vector3.new(dir.X, 0, dir.Z)
	dir = dir.Magnitude > 0.05 and dir.Unit or Vector3.new(0, 0, -1)
	local right = dir:Cross(Vector3.yAxis).Unit
	local half = math.rad(CONE / 2)
	local feetY = pos.Y - 2.6
	local mine = (char == player.Character)
	-- the Sloth's own screen: a big kick as he lets the yawn out
	if mine then shake(2.6, 0.5) fovKick(9, 0.6) end
	-- giant YAWN! over his head
	local head = char and char:FindFirstChild("Head") or (char and char:FindFirstChild("HumanoidRootPart"))
	if mine then
		-- his own camera sits at his head: the pop goes up in front of him where he can see it
		local a = part(Enum.PartType.Block, BODY, Enum.Material.SmoothPlastic, 1)
		a.Size = Vector3.new(0.2, 0.2, 0.2) a.CFrame = CFrame.new(pos + dir * 14 + Vector3.new(0, 3, 0))
		popText(a, "YAWN!", Color3.fromRGB(214, 190, 255), 16, 1.3, 5)
		task.delay(1.5, function() a:Destroy() end)
	elseif head then popText(head, "YAWN!", Color3.fromRGB(214, 190, 255), 14, 1.3, 5) end
	-- ground shock ring at his feet + a mouth burst
	local ring = part(Enum.PartType.Cylinder, BODY, Enum.Material.Neon, 0.15)
	ring.Size = Vector3.new(0.3, 4, 4) ring.CFrame = CFrame.new(pos.X, feetY + 0.2, pos.Z) * CFrame.Angles(0, 0, math.rad(90))
	TweenService:Create(ring, TweenInfo.new(0.55, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), { Size = Vector3.new(0.3, 34, 34), Transparency = 1 }):Play()
	task.delay(0.6, function() ring:Destroy() end)
	local burst = part(Enum.PartType.Ball, FOAM, Enum.Material.Neon, 0.1)
	burst.Size = Vector3.new(3, 3, 3) burst.CFrame = CFrame.new(pos + dir * 2.5 + Vector3.new(0, 1, 0))
	TweenService:Create(burst, TweenInfo.new(0.35, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), { Size = Vector3.new(12, 12, 12), Transparency = 1 }):Play()
	task.delay(0.4, function() burst:Destroy() end)

	-- the wave: N columns along the arc of the cone; each column = a lilac body ball, a deep base ball and a foam crest that curls over
	local cols = {}
	for i = 1, N do
		local a = -half + (i - 1) / (N - 1) * 2 * half
		local c = { a = a, ph = math.random() * math.pi * 2 }
		c.base = part(Enum.PartType.Ball, DEEP, Enum.Material.SmoothPlastic, 0.05)
		c.body = part(Enum.PartType.Ball, BODY, Enum.Material.SmoothPlastic, 0)
		c.foam = part(Enum.PartType.Ball, FOAM, Enum.Material.SmoothPlastic, 0)
		c.tail = part(Enum.PartType.Ball, BODY, Enum.Material.SmoothPlastic, 0.35)
		table.insert(cols, c)
	end
	-- the middle column carries a sleepy cloud emitter: puffs left behind as the wave rolls (the swept area)
	local emitters = {}
	for _, i in ipairs({ 2, 5, 8, 11, 14 }) do
		local e = Instance.new("ParticleEmitter") e.Texture = "rbxasset://textures/particles/smoke_main.dds"
		e.Color = ColorSequence.new(BODY, FOAM) e.LightEmission = 0 e.LightInfluence = 1
		e.Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, 4), NumberSequenceKeypoint.new(1, 9) })
		e.Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.35), NumberSequenceKeypoint.new(1, 1) })
		e.Lifetime = NumberRange.new(0.7, 1.1) e.Rate = 26 e.Speed = NumberRange.new(1, 4) e.SpreadAngle = Vector2.new(40, 40)
		e.Parent = cols[i].body
		table.insert(emitters, e)
	end
	-- a big "YAAAWN" riding the middle of the wave
	local rideAnchor = cols[math.ceil(N / 2)].foam
	popText(rideAnchor, "~ YAAAWN ~", Color3.fromRGB(236, 224, 255), 26, RANGE / SPEED + 0.3, 2)

	-- who on my screen should feel it pass: me, if the wave rolls over me
	local kickAt = nil
	local r = myRoot()
	if r and not mine then
		local d = r.Position - pos
		local fl = Vector3.new(d.X, 0, d.Z)
		if fl.Magnitude < RANGE + 4 and math.abs(d.Y) < 40 and fl.Magnitude > 0.5 and fl.Unit:Dot(dir) >= math.cos(half + math.rad(4)) then
			kickAt = fl.Magnitude / SPEED
		elseif (r.Position - pos).Magnitude < 40 then
			shake(1.0, 0.35)
		end
	end

	local t0 = os.clock()
	local LIFE = RANGE / SPEED
	local conn
	conn = RunService.RenderStepped:Connect(function()
		local t = os.clock() - t0
		local u = math.clamp(t / LIFE, 0, 1)
		local d = 3 + (RANGE - 3) * (1 - (1 - u) ^ 1.35) -- quick start, keeps rolling to the far end
		if kickAt and t >= kickAt then kickAt = nil shake(2.6, 0.5) end -- (no FOV punch here: it could overlap their own blessing's FOV punch and leave the FOV raised)
		local grow = 0.35 + 0.65 * math.min(1, d / 35)
		local HOLD = 0.5 -- after it reaches the far end the crest crashes down and the wave melts away (look only)
		local fade = t <= LIFE and 0 or math.clamp((t - LIFE) / HOLD, 0, 1)
		local crash = fade
		local spacing = 2 * d * math.tan(half) / (N - 1)
		local sz = math.max(5.5, spacing * 1.9) * grow
		local hgt = 13 * grow
		for _, c in ipairs(cols) do
			local fd = (dir * math.cos(c.a) + right * math.sin(c.a)).Unit
			local wob = math.sin(t * 9 + c.ph) * 0.6
			local p0 = Vector3.new(pos.X, feetY, pos.Z) + fd * d
			c.base.Size = Vector3.new(sz * 1.25, sz * 0.75, sz * 1.25)
			c.base.CFrame = CFrame.lookAt(p0 + Vector3.new(0, sz * 0.25, 0) - fd * sz * 0.2, p0 + fd)
			c.body.Size = Vector3.new(sz, hgt, sz)
			c.body.CFrame = CFrame.lookAt(p0 + Vector3.new(0, hgt * 0.45 + wob, 0), p0 + fd)
			-- the crest curls forward over the top: a rolling circle in the vertical plane of the column
			local ang = t * 7 + c.ph
			local cr = sz * 0.28
			c.foam.Size = Vector3.new(sz * 0.72, sz * 0.72, sz * 0.72) * (1 + crash * 0.8)
			c.foam.CFrame = CFrame.new(p0 + Vector3.new(0, hgt * (0.86 - crash * 0.6) + math.cos(ang) * cr * 0.5, 0) + fd * (sz * 0.18 + math.sin(ang) * cr + crash * sz * 0.9))
			-- a long swell trailing behind the crest so it reads as one rolling wave, not a row of balls
			local tl = math.min(d, 6 + 16 * grow)
			c.tail.Size = Vector3.new(sz * 1.1, hgt * 0.55, tl)
			c.tail.CFrame = CFrame.lookAt(p0 - fd * tl * 0.45 + Vector3.new(0, hgt * 0.22, 0), p0 + fd * 50 + Vector3.new(0, hgt * 0.22, 0))
			c.tail.Transparency = 0.35 + 0.65 * fade
			c.base.Transparency = 0.05 + 0.95 * fade
			c.body.Transparency = 0.95 * fade
			c.foam.Transparency = 0.95 * fade
		end
		if t >= LIFE + 0.5 then
			conn:Disconnect()
			for _, e in ipairs(emitters) do e.Enabled = false end
			for _, c in ipairs(cols) do c.base:Destroy() c.foam:Destroy() c.tail:Destroy() c.body.Transparency = 1 end
			task.delay(1.2, function() for _, c in ipairs(cols) do c.body:Destroy() end end)
		elseif t > LIFE then
			for _, e in ipairs(emitters) do e.Rate = 0 end
		end
	end)
	-- safety: everything gone even if the frame loop stops (character reset, etc.)
	task.delay(LIFE + 3, function()
		if conn.Connected then conn:Disconnect() end
		for _, c in ipairs(cols) do for _, k in ipairs({ "base", "body", "foam", "tail" }) do if c[k] and c[k].Parent then c[k]:Destroy() end end end
	end)
end

ev.OnClientEvent:Connect(function(what, a, b, c)
	if what == "yawn" and typeof(b) == "Vector3" and typeof(c) == "Vector3" then
		pcall(yawn, a, b, c)
	elseif what == "hit" and typeof(a) == "Instance" then
		local root = a:FindFirstChild("HumanoidRootPart") or a:FindFirstChild("Head")
		if root then pcall(popText, root, "Zzz...", Color3.fromRGB(214, 190, 255), 6, 1.6, 3) end
	end
end)
````

## s0571-part-1

Path: `StarterPlayer/StarterPlayerScripts/SprintClient.client.lua`

Class: LocalScript. Source line 1; part 1 of 1. Full script SHA-256: `f970a5e45f181c68f6894e12e81ca1a2be49c74c94db12810b293a32825411cf`.

````lua
-- SprintClient (StarterPlayerScripts LocalScript) — Tab, lane C, Oct 14 2026.
-- Input for the sprint system + the small stamina bar for keyboard / controller players.
--   PC: Shift (toggle by default; SOPSprint.Config.KeyboardMode = "hold" for hold-to-run). Roblox shift-lock moves to Ctrl.
--   Controller: click the left stick (L3) toggles.
--   Touch: the SPRINT button of the mobile action HUD calls _G.SOPSprint.toggle() (this script owns the state).
-- The server (SprintServer) owns stamina and speed; this script only asks, and shows what the server says
-- (player attributes SprintOn / Sprinting / SprintStamina / SprintWinded).
local Players = game:GetService("Players")
local RS = game:GetService("ReplicatedStorage")
local UIS = game:GetService("UserInputService")
local CAS = game:GetService("ContextActionService")
local TweenService = game:GetService("TweenService")

local player = Players.LocalPlayer
local Sprint = require(RS:WaitForChild("SOPSprint"))
local C = Sprint.Config
local remote = RS:WaitForChild(C.RemoteName, 30)
if not remote then warn("[SprintClient] no " .. C.RemoteName .. " remote (is SprintServer installed?)") return end

-- ===== state + API =====
local changed = Instance.new("BindableEvent")
local exhausted = Instance.new("BindableEvent")
local wanted = false
local lastSent, lastSentAt = nil, -10

local function send(v)
	lastSent, lastSentAt = v, os.clock()
	remote:FireServer(v)
end

local function inLobby()
	return not C.AllowInLobby and player:GetAttribute("InRound") ~= true
end

local function set(on)
	on = on == true
	if on and inLobby() then return end -- v258: no sprint in the lobby (key / button do nothing)
	if on and player:GetAttribute("SprintWinded") then
		exhausted:Fire("winded") -- still out of breath: the HUD shakes the button, nothing is sent
		return
	end
	if wanted == on then return end
	wanted = on
	send(on)
	changed:Fire(wanted)
end

local API = {}
function API.set(on) set(on) end
function API.toggle() set(not wanted) end
function API.isOn() return wanted end
function API.isActive() return player:GetAttribute("Sprinting") == true end
function API.stamina() return (player:GetAttribute("SprintStamina") or C.StaminaMax) / C.StaminaMax end
function API.winded() return player:GetAttribute("SprintWinded") == true end
API.Changed = changed.Event     -- (wantedOn)
API.Exhausted = exhausted.Event -- ("empty" | "winded")
_G.SOPSprint = API

-- Exhaustion is an authoritative stop, even inside a recent request's grace period.
-- Either attribute may arrive first; check both signals and emit the stop only once.
local function followExhaustion()
	if C.ExhaustTurnsOff and wanted and player:GetAttribute("SprintWinded") == true and player:GetAttribute("SprintOn") == false then
		wanted = false
		changed:Fire(false)
		exhausted:Fire("empty")
		return true
	end
	return false
end
player:GetAttributeChangedSignal("SprintWinded"):Connect(followExhaustion)

-- the server switched us off (bar ran dry) or never got our message: follow the server
player:GetAttributeChangedSignal("SprintOn"):Connect(function()
	if followExhaustion() then return end
	local s = player:GetAttribute("SprintOn") == true
	if s == wanted then return end
	if os.clock() - lastSentAt < 0.6 then return end -- our own request is still on its way
	if not s and wanted then
		wanted = false
		changed:Fire(false)
		if player:GetAttribute("SprintWinded") then exhausted:Fire("empty") end
	end
end)
-- resync every couple of seconds in case a request was dropped (rate limit / respawn)
task.spawn(function()
	while true do
		task.wait(2)
		local s = player:GetAttribute("SprintOn")
		if s ~= nil and s ~= wanted and os.clock() - lastSentAt > 1.5 and not (wanted and player:GetAttribute("SprintWinded")) then
			send(wanted)
		end
	end
end)

-- ===== input =====
local keys = {}
for _, k in ipairs(C.Keys or {}) do local ok, e = pcall(function() return Enum.KeyCode[k] end) if ok and e then table.insert(keys, e) end end
for _, k in ipairs(C.PadKeys or {}) do local ok, e = pcall(function() return Enum.KeyCode[k] end) if ok and e then table.insert(keys, e) end end

local function onAction(_, state, input)
	local isPad = input and input.KeyCode and tostring(input.KeyCode):find("Button") ~= nil
	if C.KeyboardMode == "hold" and not isPad then
		if state == Enum.UserInputState.Begin then set(true)
		elseif state == Enum.UserInputState.End or state == Enum.UserInputState.Cancel then set(false) end
	elseif state == Enum.UserInputState.Begin then
		API.toggle()
	end
	return Enum.ContextActionResult.Sink -- Shift never also flips shift-lock
end
if #keys > 0 then
	CAS:BindActionAtPriority("SOPSprint", onAction, false, Enum.ContextActionPriority.High.Value, table.unpack(keys))
end

-- shift-lock lives on Shift by default; give it Ctrl (DevForum-documented BoundKeys StringValue on MouseLockController)
if C.ShiftLockKeys then
	task.spawn(function()
		local ps = player:WaitForChild("PlayerScripts", 20)
		local pm = ps and ps:WaitForChild("PlayerModule", 20)
		local cm = pm and pm:WaitForChild("CameraModule", 10)
		local ml = cm and cm:WaitForChild("MouseLockController", 10)
		local bk = ml and ml:WaitForChild("BoundKeys", 10)
		if bk and bk:IsA("StringValue") then pcall(function() bk.Value = C.ShiftLockKeys end) end
	end)
end

-- v258: back in the lobby = sprint off.
-- v295: the client write to player.DevEnableMouseLock is gone: that property can only be set by the server, so the write
-- never did anything and logged "Insufficent permissions to set DevEnableMouseLockOption" on every round change
-- (real error report, phones + tablets).
local function applyLobby()
	local lobby = inLobby()
	if lobby and wanted then set(false) end
end
player:GetAttributeChangedSignal("InRound"):Connect(applyLobby)
applyLobby()

-- ===== FOV kick (only when nobody else is using the FOV) =====
local FOV_BASE = 70
local fovTween, fovCamera
local ownKick = false
local function fov(on)
	if (C.FovKick or 0) <= 0 then return end
	local cam = workspace.CurrentCamera
	if not cam then return end
	local motionOff = player:GetAttribute("ReducedMotion") == true
	local kick = (on and not motionOff) and C.FovKick or 0
	-- Other camera owners use this value when restoring their own temporary FOV.
	pcall(function() cam:SetAttribute("SOPSprintFovKick", kick) end)
	local ownsTween = fovCamera == cam and fovTween and fovTween.PlaybackState == Enum.PlaybackState.Playing
	if motionOff then
		-- Only undo our own kick. A cutscene/other owner's zoom stays theirs.
		if ownsTween then fovTween:Cancel() end
		if ownKick and fovCamera == cam and cam.FieldOfView >= FOV_BASE - 0.6 and cam.FieldOfView <= FOV_BASE + C.FovKick + 0.6 then
			cam.FieldOfView = FOV_BASE
		end
		ownKick = false
		return
	end
	local from, to = on and FOV_BASE or FOV_BASE + C.FovKick, FOV_BASE + kick
	if math.abs(cam.FieldOfView - from) > 0.6 and not ownsTween then return end
	if fovTween then fovTween:Cancel() end
	fovCamera = cam
	ownKick = true
	fovTween = TweenService:Create(cam, TweenInfo.new(on and 0.25 or 0.35, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), { FieldOfView = to })
	fovTween:Play()
end
player:GetAttributeChangedSignal("Sprinting"):Connect(function() fov(player:GetAttribute("Sprinting") == true) end)
player:GetAttributeChangedSignal("ReducedMotion"):Connect(function() fov(player:GetAttribute("Sprinting") == true) end)

-- ===== stamina bar (keyboard / controller; touch players see the ring on the SPRINT button instead) =====
local INK = Color3.fromRGB(21, 19, 31)
local pg = player:WaitForChild("PlayerGui")
for _, g in ipairs(pg:GetChildren()) do if g.Name == "SOPSprintBar" then g:Destroy() end end
local gui = Instance.new("ScreenGui")
gui.Name = "SOPSprintBar"
gui.ResetOnSpawn = false
gui.IgnoreGuiInset = true
gui.DisplayOrder = 215
pcall(function() gui.ScreenInsets = Enum.ScreenInsets.DeviceSafeInsets end)
gui.Parent = pg

local bar = Instance.new("Frame")
bar.Name = "Bar"
bar.AnchorPoint = Vector2.new(0.5, 1)
bar.Position = UDim2.new(0.5, 0, 1, -118) -- just above the hotbar
bar.Size = UDim2.fromOffset(170, 14)
bar.BackgroundColor3 = Color3.new(1, 1, 1)
bar.BorderSizePixel = 0
bar.Visible = false
bar.Parent = gui
local c1 = Instance.new("UICorner") c1.CornerRadius = UDim.new(1, 0) c1.Parent = bar
local s1 = Instance.new("UIStroke") s1.Thickness = 2.5 s1.Color = INK s1.Parent = bar
local fill = Instance.new("Frame")
fill.Name = "Fill"
fill.Position = UDim2.fromOffset(3, 3)
fill.Size = UDim2.new(1, -6, 1, -6)
fill.BackgroundColor3 = Color3.fromRGB(0, 194, 255)
fill.BorderSizePixel = 0
fill.Parent = bar
local c2 = Instance.new("UICorner") c2.CornerRadius = UDim.new(1, 0) c2.Parent = fill
local icon = Instance.new("ImageLabel")
icon.Name = "Runner"
icon.AnchorPoint = Vector2.new(1, 0.5)
icon.Position = UDim2.new(0, -4, 0.5, 0)
icon.Size = UDim2.fromOffset(26, 26)
icon.BackgroundTransparency = 1
icon.Image = ""
icon.Parent = bar
pcall(function()
	local Icons = require(RS:WaitForChild("SOPIcons", 5))
	icon.Image = Icons.get("act_sprint_on")
end)
local scale = Instance.new("UIScale") scale.Parent = bar
pcall(function()
	local DP = require(RS:WaitForChild("DeviceProfile", 5))
	DP.onChange(function() scale.Scale = DP.HudScale or 1 end)
end)

local hideAt = 0
local function refreshBar()
	local touchHud = UIS.TouchEnabled and pg:FindFirstChild("SOPActionHUD") ~= nil
	local s = API.stamina()
	local show = not touchHud and (API.isActive() or s < 0.999)
	if show then hideAt = os.clock() + 1.2 end
	bar.Visible = not touchHud and (show or os.clock() < hideAt)
	fill.Size = UDim2.new(math.clamp(s, 0, 1), -6 * math.clamp(s, 0, 1), 1, -6)
	fill.Visible = s > 0.01
	if API.winded() then fill.BackgroundColor3 = Color3.fromRGB(255, 77, 109)
	elseif s < 0.25 then fill.BackgroundColor3 = Color3.fromRGB(255, 176, 32)
	else fill.BackgroundColor3 = Color3.fromRGB(0, 194, 255) end
end
for _, a in ipairs({ "SprintStamina", "Sprinting", "SprintWinded" }) do player:GetAttributeChangedSignal(a):Connect(refreshBar) end
task.spawn(function() while gui.Parent do task.wait(0.5) refreshBar() end end)
refreshBar()
````
