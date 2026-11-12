-- LobbyArenaScreenClient (assistant overnight lane, Nov 7 2026, SOP Test): draws the ARENA LIVE screen (Workspace.LobbyArenaScreen,
-- built by ServerScriptService.LobbyArenaScreen) and adds its two prompts for this player.
-- The face is the Shop's look on a dark screen: white FredokaOne with thick ink outlines, white cards with 3-stop gradients,
-- ink outlines and hard drops (ReplicatedStorage.SopUI primitives). What it shows comes ONLY from what the game already sends
-- every client: RoundUIEvent (Intermission / Countdown / RoundStart / TimerUpdate / AliveCount / KillFeed / WaterDeath / Winner /
-- WaterLevel / SuddenDeath / ResetToLobby) and ReplicatedStorage.SpectateFocusEvent's "Alive" attribute (who is still standing).
-- Prompts: "Watch Live" = this player's own Spectate panel (PlayerGui.SpectateGUI, same as the HUD Spectate button; only while a
-- round is live and you are not in it), "How to Play" = PlayerGui.HowToPlayGUI. Nothing is sent to the server. Says "blessing".
-- ROLLBACK: delete this script (the screen stays dark) and ServerScriptService.LobbyArenaScreen (no screen).
local Players = game:GetService("Players")
local RS = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")

local player = Players.LocalPlayer
local pg = player:WaitForChild("PlayerGui")
local K = require(RS:WaitForChild("SopUI"))
local frame, corner, stroke, otext, img, new, hex = K.frame, K.corner, K.stroke, K.otext, K.img, K.new, K.hex
local WHITE, INK = Color3.new(1, 1, 1), Color3.fromRGB(21, 19, 31)
local FONT = Enum.Font.FredokaOne

local model = workspace:WaitForChild("LobbyArenaScreen", 60)
if not model then return end
local face = model:WaitForChild("Screen", 20)
local lamp = model:FindFirstChild("LiveLamp")
local anchor = model:WaitForChild("PromptAnchor", 20)
local crestFace = model:FindFirstChild("CrestFace")
if not face then return end

local PPS = 40
local CW, CH = math.floor((face:GetAttribute("SurfaceW") or 24) * PPS), math.floor((face:GetAttribute("SurfaceH") or 13.5) * PPS)
local sg = new("SurfaceGui", { Name = "ArenaLiveFace", Face = Enum.NormalId.Front, SizingMode = Enum.SurfaceGuiSizingMode.PixelsPerStud,
	PixelsPerStud = PPS, LightInfluence = 0, Brightness = 1.4, ZIndexBehavior = Enum.ZIndexBehavior.Sibling, ResetOnSpawn = false,
	MaxDistance = 260, Adornee = face, ClipsDescendants = true }, pg)
local root = frame(sg, { Name = "Root", Size = UDim2.fromScale(1, 1), BackgroundColor3 = hex("1B1F3B") })
new("UIGradient", { Rotation = 90, Color = ColorSequence.new(hex("262B52"), hex("141733")) }, root)

-- ---------- helpers ----------
local function card(parent, x, y, w, h, pal, r, z, name)
	local holder = frame(parent, { Name = name or "Card", Position = UDim2.fromOffset(x, y), Size = UDim2.fromOffset(w, h), ZIndex = z })
	local d = frame(holder, { Name = "Drop", Position = UDim2.fromOffset(0, 6), Size = UDim2.fromScale(1, 1), BackgroundColor3 = hex("0A0A19"),
		BackgroundTransparency = 0.35, ZIndex = z })
	corner(d, r)
	local f = frame(holder, { Name = "Face", Size = UDim2.fromScale(1, 1), BackgroundColor3 = WHITE, ZIndex = z + 1, ClipsDescendants = true })
	corner(f, r)
	stroke(f, 4)
	local g = K.grad(f, pal or "grey")
	K.gloss(f, h, r, z + 1)
	return f, holder, g
end
local function setPal(g, pal) g.Color = K.seq(K.cols3(pal), { 0, 0.55, 1 }) end
local function fitText(l, s, size, maxW)
	local w = K.textW(s, size)
	l.TextSize = w > maxW and math.max(10, math.floor(size * maxW / w)) or size
end
local function label(parent, p)
	local l, set, sh = otext(parent, p)
	return function(txt, col)
		if p.fit then fitText(l, txt, p.size, p.w - 6) if sh then sh.TextSize = l.TextSize end end
		set(txt, col)
	end, l, sh
end

-- ---------- header: ARENA title + state pill ----------
local setTitle = label(root, { name = "Title", text = "ARENA LIVE", x = 26, y = 14, w = 460, h = 70, size = 56, sw = 12, sh = 5, z = 5,
	alignX = Enum.TextXAlignment.Left })
local pillF, pillH, pillG = card(root, CW - 26 - 330, 18, 330, 62, "grey", 31, 5, "StatePill")
local setPill = label(pillF, { name = "PillText", text = "WAITING", x = 0, y = -1, w = 322, h = 56, size = 32, sw = 8, sh = 3, z = 10, fit = true })

-- ---------- body panes ----------
local body = frame(root, { Name = "Body", Position = UDim2.fromOffset(0, 96), Size = UDim2.new(1, 0, 1, -96), ZIndex = 2 })
local livePane = frame(body, { Name = "Live", Size = UDim2.fromScale(1, 1), ZIndex = 2, Visible = false })
local idlePane = frame(body, { Name = "Idle", Size = UDim2.fromScale(1, 1), ZIndex = 2, Visible = true })
local BH = CH - 96

-- LIVE: left column = fighters left + timer + water bar; right = who is still standing; bottom = kill feed
local leftF = card(livePane, 26, 4, 300, 230, "red", 22, 3, "LeftCard")
local setLeftN = label(leftF, { name = "LeftN", text = "0", x = 0, y = 8, w = 292, h = 120, size = 112, sw = 16, sh = 6, z = 10 })
local setLeftS = label(leftF, { name = "LeftS", text = "STILL STANDING", x = 0, y = 132, w = 292, h = 40, size = 30, sw = 8, sh = 3, z = 10, fit = true })
local setTimer = label(leftF, { name = "Timer", text = "", x = 0, y = 172, w = 292, h = 44, size = 34, sw = 8, sh = 3, z = 10, color = hex("FFE23A") })
local waterF, _, waterG = card(livePane, 26, 252, 300, 70, "blue", 18, 3, "WaterCard")
local waterTrack = frame(waterF, { Name = "Track", Position = UDim2.fromOffset(12, 40), Size = UDim2.fromOffset(268, 16), BackgroundColor3 = hex("2A2747"), ZIndex = 11 })
corner(waterTrack, 8) stroke(waterTrack, 3)
local waterFill = frame(waterTrack, { Name = "Fill", Size = UDim2.fromScale(0, 1), BackgroundColor3 = hex("8FD3FF"), ZIndex = 12 })
corner(waterFill, 8)
local setWater = label(waterF, { name = "WaterText", text = "WATER CALM", x = 0, y = 2, w = 292, h = 36, size = 26, sw = 7, sh = 2, z = 10, fit = true })

local gridX, gridY, gridW, gridH = 346, 4, CW - 346 - 26, 318
local gridF = card(livePane, gridX, gridY, gridW, gridH, "grey", 22, 3, "GridCard")
local setGridTitle = label(gridF, { name = "GridTitle", text = "FIGHTERS", x = 16, y = 6, w = gridW - 32, h = 40, size = 30, sw = 8, sh = 3, z = 10,
	alignX = Enum.TextXAlignment.Left })
local chipsHolder = frame(gridF, { Name = "Chips", Position = UDim2.fromOffset(12, 52), Size = UDim2.fromOffset(gridW - 32, gridH - 64), ZIndex = 10 })
local feedF = card(livePane, 26, 340, CW - 52, BH - 340 - 18, "grey", 18, 3, "FeedCard")
local setFeed = label(feedF, { name = "Feed", text = "", x = 16, y = 0, w = CW - 52 - 40, h = BH - 340 - 26, size = 28, sw = 7, sh = 2, z = 10,
	alignX = Enum.TextXAlignment.Left, fit = true })

-- IDLE (waiting / next round / winner): a big hero line + a sub line + the last winner card
local heroF, _, heroG = card(idlePane, 26, 4, CW - 52, 210, "blue", 26, 3, "HeroCard")
local setHero = label(heroF, { name = "Hero", text = "WAITING FOR PLAYERS", x = 0, y = 18, w = CW - 60, h = 100, size = 84, sw = 16, sh = 6, z = 10, fit = true })
local setSub = label(heroF, { name = "Sub", text = "", x = 20, y = 124, w = CW - 100, h = 70, size = 32, sw = 8, sh = 3, z = 10, fit = true })
local winF = card(idlePane, 26, 232, CW - 52, BH - 232 - 18, "gold", 22, 3, "LastWinner")
local winShot = img(winF, "", { Name = "WinShot", Position = UDim2.fromOffset(14, 12), Size = UDim2.fromOffset(BH - 232 - 50, BH - 232 - 50), ZIndex = 11 })
corner(winShot, 60)
local winRing = frame(winF, { Name = "WinRing", Position = winShot.Position, Size = winShot.Size, ZIndex = 12 })
corner(winRing, 60) stroke(winRing, 4)
local setWinTop = label(winF, { name = "WinTop", text = "LAST WINNER", x = BH - 232 - 20, y = 10, w = 600, h = 40, size = 30, sw = 8, sh = 3, z = 10,
	alignX = Enum.TextXAlignment.Left })
local setWinName = label(winF, { name = "WinName", text = "No winner yet", x = BH - 232 - 20, y = 48, w = CW - 52 - (BH - 232) - 30, h = 60, size = 52, sw = 12, sh = 4,
	z = 10, alignX = Enum.TextXAlignment.Left, fit = true })

-- ---------- state ----------
local state = "waiting" -- waiting | countdown | live | winner
local lastWinner, lastWinnerShot = nil, ""
local feed = {}
local aliveCount, aliveMax = 0, 0
local timerSecs, waterPct, sudden = nil, 0, false

local function headshot(userId) return "rbxthumb://type=AvatarHeadShot&id=" .. tostring(userId) .. "&w=150&h=150" end
local CHIP_PALS = { "sky", "pink", "green", "orange", "purple", "teal", "codes", "gold" }
local function nameHash(s) local h = 0 for i = 1, #s do h = (h * 31 + string.byte(s, i)) % 997 end return h end

local chipPool = {}
local function drawChips()
	local raw = ""
	local ev = RS:FindFirstChild("SpectateFocusEvent")
	if ev then raw = ev:GetAttribute("Alive") or "" end
	local list = {}
	for line in string.gmatch(raw, "[^\n]+") do
		local k, n = string.match(line, "^([^\t]+)\t([^\t]+)")
		if k then table.insert(list, { k = k, n = n }) end
	end
	if #list > aliveMax then aliveMax = #list end
	local n = math.min(#list, 12)
	local cols = n <= 4 and 2 or (n <= 9 and 3 or 4)
	local rows = math.max(1, math.ceil(n / cols))
	local aw, ah = gridW - 32, gridH - 64
	local gap = 10
	local cw = math.floor((aw - (cols - 1) * gap) / cols)
	local chh = math.min(78, math.floor((ah - (rows - 1) * gap) / rows))
	for i = 1, math.max(n, #chipPool) do
		local c = chipPool[i]
		if i <= n then
			if not c then
				c = {}
				c.holder = frame(chipsHolder, { Name = "Chip" .. i, ZIndex = 11 })
				local f = frame(c.holder, { Name = "Face", Size = UDim2.fromScale(1, 1), BackgroundColor3 = WHITE, ZIndex = 12 })
				corner(f, 16) stroke(f, 3)
				c.g = K.grad(f, "sky")
				c.shot = img(f, "", { Name = "Shot", ZIndex = 14 })
				corner(c.shot, 40)
				c.ini = otext(f, { name = "Ini", text = "", x = 0, y = 0, w = 10, h = 10, size = 30, sw = 7, sh = 2, z = 15 })
				c.name = otext(f, { name = "Name", text = "", x = 0, y = 0, w = 10, h = 10, size = 24, sw = 6, sh = 2, z = 15, alignX = Enum.TextXAlignment.Left })
				chipPool[i] = c
			end
			local e = list[i]
			local col, row = (i - 1) % cols, math.floor((i - 1) / cols)
			c.holder.Visible = true
			c.holder.Position = UDim2.fromOffset(col * (cw + gap), row * (chh + gap))
			c.holder.Size = UDim2.fromOffset(cw, chh)
			local s = chh - 14
			c.shot.Position = UDim2.fromOffset(7, 7)
			c.shot.Size = UDim2.fromOffset(s, s)
			local isPlayer = string.sub(e.k, 1, 1) == "P"
			local uid = isPlayer and tonumber(string.sub(e.k, 2)) or nil
			setPal(c.g, CHIP_PALS[nameHash(e.n) % #CHIP_PALS + 1])
			c.shot.Image = uid and headshot(uid) or ""
			c.shot.BackgroundTransparency = uid and 1 or 0
			c.shot.BackgroundColor3 = hex("2A2747")
			c.ini.Visible = not uid
			c.ini.Position, c.ini.Size = c.shot.Position, c.shot.Size
			c.ini.Text = string.upper(string.sub(e.n, 1, 1))
			local nx = s + 16
			c.name.Position = UDim2.fromOffset(nx, 0)
			c.name.Size = UDim2.fromOffset(cw - nx - 8, chh)
			c.name.Text = e.n
			fitText(c.name, e.n, math.min(28, math.floor(chh * 0.42)), cw - nx - 10)
			for _, d in ipairs(c.name.Parent:GetChildren()) do if d.Name == "NameDrop" then d.Text, d.TextSize, d.Position, d.Size = e.n, c.name.TextSize, c.name.Position + UDim2.fromOffset(0, 2), c.name.Size end end
			for _, d in ipairs(c.ini.Parent:GetChildren()) do if d.Name == "IniDrop" then d.Text, d.Position, d.Size = c.ini.Text, c.ini.Position + UDim2.fromOffset(0, 2), c.ini.Size d.Visible = c.ini.Visible end end
		elseif c then
			c.holder.Visible = false
		end
	end
	local extra = #list - n
	setGridTitle(#list == 0 and "FIGHTERS" or ("STILL STANDING" .. (extra > 0 and ("  +" .. extra .. " more") or "")))
	return #list
end

local function mmss(s) s = math.max(0, math.floor(s)) return string.format("%d:%02d", math.floor(s / 60), s % 60) end
local lampTween
local function setLamp(on)
	if not lamp then return end
	if lampTween then lampTween:Cancel() lampTween = nil end
	if on then
		lamp.Material = Enum.Material.Neon
		lamp.Color = hex("FF3B4E")
		lampTween = TweenService:Create(lamp, TweenInfo.new(0.7, Enum.EasingStyle.Sine, Enum.EasingDirection.InOut, -1, true), { Color = hex("9C1C2C") })
		lampTween:Play()
	else
		lamp.Material = Enum.Material.SmoothPlastic
		lamp.Color = hex("5A2430")
	end
end

local function redraw()
	local live = state == "live"
	livePane.Visible = live
	idlePane.Visible = not live
	setLamp(live)
	if live then
		setPill("LIVE  " .. (timerSecs and mmss(timerSecs) or ""))
		setPal(pillG, "red")
		local n = drawChips()
		if n > 0 then aliveCount = n end
		setLeftN(tostring(aliveCount))
		setLeftS(aliveCount == 1 and "LAST ONE STANDING" or "STILL STANDING")
		setTimer(sudden and "SUDDEN DEATH!" or (timerSecs and (mmss(timerSecs) .. " LEFT") or ""))
		local w = math.clamp(waterPct or 0, 0, 100)
		waterFill.Size = UDim2.fromScale(w / 100, 1)
		waterFill.Visible = w > 0
		setWater(w > 0 and ("WATER RISING  " .. math.floor(w) .. "%") or (sudden and "WATER COMING" or "WATER CALM"))
		setPal(waterG, w >= 60 and "red" or "blue")
		local lines = {}
		for i = math.max(1, #feed - 2), #feed do table.insert(lines, feed[i]) end
		setFeed(#lines > 0 and table.concat(lines, "   •   ") or "Knock everyone off the pillars. Last one standing wins!")
	else
		if state == "countdown" then
			setPill(timerSecs and ("NEXT ROUND " .. timerSecs) or "GET READY")
			setPal(pillG, "green")
			setPal(heroG, "green")
			setHero(timerSecs and ("NEXT ROUND IN " .. timerSecs) or "GET READY!")
			setSub("Stay in the lobby: you'll be dropped onto a pillar. Knock others off, last one standing wins!")
		elseif state == "winner" then
			setPill("ROUND OVER")
			setPal(pillG, "gold")
			setPal(heroG, "gold")
			setHero(lastWinner and (lastWinner .. " WON!") or "ROUND OVER")
			setSub("Next round starts soon. Spin the Daily Wheel or check the Champions while you wait!")
		else
			setPill("WAITING")
			setPal(pillG, "grey")
			setPal(heroG, "blue")
			setHero("WAITING FOR PLAYERS")
			setSub("A round starts as soon as enough players are ready. Hold the prompt below to learn how to play!")
		end
		setWinName(lastWinner or "No winner yet")
		winShot.Image = lastWinnerShot or ""
		winShot.BackgroundTransparency = (lastWinnerShot ~= nil and lastWinnerShot ~= "") and 1 or 0
		winShot.BackgroundColor3 = hex("2A2747")
	end
end

local function pushFeed(s)
	s = string.gsub(tostring(s or ""), "%s+$", "")
	if s == "" then return end
	table.insert(feed, s)
	while #feed > 6 do table.remove(feed, 1) end
end

local roundEvent = RS:WaitForChild("RoundUIEvent", 30)
if roundEvent then
	roundEvent.OnClientEvent:Connect(function(kind, msg)
		if kind == "Intermission" then
			state = "waiting"
			if type(msg) == "string" and string.find(msg, "Get ready", 1, true) then state = "countdown" end
			timerSecs = nil
		elseif kind == "Countdown" then
			local n = type(msg) == "string" and tonumber(string.match(msg, "Starting in (%d+)")) or nil
			if n then state = "countdown" timerSecs = n end
		elseif kind == "RoundStart" or kind == "RoundBanner" then
			state = "live" feed = {} aliveMax = 0 sudden = false waterPct = 0 timerSecs = nil
		elseif kind == "TimerUpdate" then
			if state ~= "live" then state = "live" end
			timerSecs = tonumber(msg)
		elseif kind == "AliveCount" then
			aliveCount = tonumber(string.match(tostring(msg), "^(%d+)")) or aliveCount
			if state ~= "winner" then state = "live" end
		elseif kind == "KillFeed" or kind == "WaterDeath" then
			pushFeed(string.gsub(tostring(msg), " was eliminated! .*$", " is out!"))
		elseif kind == "WaterLevel" then
			waterPct = tonumber(msg) or waterPct
		elseif kind == "SuddenDeath" then
			sudden = true
		elseif kind == "Winner" then
			state = "winner"
			timerSecs = nil
			local name = type(msg) == "string" and string.match(msg, "^(.-) won the round!$") or nil
			if name then
				lastWinner = name
				lastWinnerShot = ""
				for _, p in ipairs(Players:GetPlayers()) do
					if p.Name == name or p.DisplayName == name then lastWinnerShot = headshot(p.UserId) break end
				end
			end
		elseif kind == "ResetToLobby" then
			if state == "live" then state = "waiting" end
		else
			return
		end
		redraw()
	end)
end
-- v749: the server's own water % (Workspace SOPWaterPct) is the truth; the event alone missed sudden death
workspace:GetAttributeChangedSignal("SOPWaterPct"):Connect(function()
	local v = tonumber(workspace:GetAttribute("SOPWaterPct"))
	if v and state == "live" and v ~= waterPct then waterPct = v redraw() end
end)
do
	local ev = RS:WaitForChild("SpectateFocusEvent", 30)
	if ev then ev:GetAttributeChangedSignal("Alive"):Connect(function() if state == "live" then redraw() end end) end
end
-- a player who joins mid-round: the server is already sending TimerUpdate every second, so the screen goes LIVE within 1 s.

-- ---------- crest text ----------
if crestFace then
	local cg = new("SurfaceGui", { Name = "CrestText", Face = Enum.NormalId.Front, SizingMode = Enum.SurfaceGuiSizingMode.PixelsPerStud,
		PixelsPerStud = 50, LightInfluence = 0, ResetOnSpawn = false, Adornee = crestFace, MaxDistance = 220 }, pg)
	otext(cg, { name = "Crest", text = "ARENA", x = 0, y = 2, w = 220, h = 52, size = 44, sw = 10, sh = 4, z = 2 })
end

-- ---------- prompts (local to this player) ----------
local function makePrompt(name, action, object, key, order)
	local p = Instance.new("ProximityPrompt")
	p.Name = name
	p.ActionText = action
	p.ObjectText = object
	p.HoldDuration = 0.4
	p.MaxActivationDistance = 14
	p.RequiresLineOfSight = false
	p.KeyboardKeyCode = key
	p.UIOffset = Vector2.new(0, order * 72)
	p.Parent = anchor
	return p
end
if anchor then
	local watch = makePrompt("WatchLive", "Watch Live", "Arena Screen", Enum.KeyCode.E, 0)
	local learn = makePrompt("HowToPlay", "How to Play", "Arena Screen", Enum.KeyCode.R, 1)
	learn.GamepadKeyCode = Enum.KeyCode.ButtonL3
	local function refreshPrompts()
		watch.Enabled = state == "live" and player:GetAttribute("InRound") ~= true
		learn.UIOffset = watch.Enabled and Vector2.new(0, -72) or Vector2.zero -- v749: Watch Live on top
	end
	watch.Triggered:Connect(function()
		if player:GetAttribute("InRound") == true then return end
		local sp = pg:FindFirstChild("SpectateGUI")
		if sp then sp.Enabled = true end
	end)
	learn.Triggered:Connect(function()
		local h = pg:FindFirstChild("HowToPlayGUI")
		if h and player:GetAttribute("InRound") ~= true then h.Enabled = true end
	end)
	player:GetAttributeChangedSignal("InRound"):Connect(refreshPrompts)
	if roundEvent then roundEvent.OnClientEvent:Connect(function() task.defer(refreshPrompts) end) end
	refreshPrompts()
end

redraw()
