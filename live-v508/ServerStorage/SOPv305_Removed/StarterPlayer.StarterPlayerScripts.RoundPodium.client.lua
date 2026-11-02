-- RoundPodium (Tab, lane A, SOP Test v303, Oct 17 2026; the owner: "a PODIUM vibe", look = mockup v303c). Look-only LocalScript.
-- At the end of every round a PODIUM: 2nd left (silver), 1st centre and tallest (gold, WINNER tag), 3rd right (bronze), each
-- with that player's avatar headshot, name and blessing (its name in its rarity colour), "#1 / #2 / #3" on the block face.
-- Under it a slim strip with YOUR result if you fought this round: YOUR PLACE #N of M (gold / silver / bronze / white),
-- KNOCK-OFFS, SURVIVED, COINS (+N, yellow). White boxes + black outline, Fredoka, no icons. Says "blessing", never "power".
-- Who is where comes from what RoundSystem already sends to EVERY client (nothing is sent, nothing on the server changes):
--   #1 = Winner "<Name> won the round!", #2 = the last one eliminated, #3 = the one before (KillFeed "<Name> was eliminated!",
--   WaterDeath "<Name> drowned!", in the order they arrive). DRAW: no WINNER tag; the last two eliminated share #1 (centre
--   and left), the one before is #3. Fewer than 3 players: the empty blocks stay plain. "Round ended early": no podium.
--   Players: Roblox headshot (Players:GetUserThumbnailAsync; names / ids / blessings noted at RoundStart so a player who
--   left still shows). Bots: a live 3D headshot of the bot's own body (ViewportFrame), blessing line blank.
--   Your strip: place = the alive count when you went out (or 1 for the winner), M = the round's first AliveCount,
--   knock-offs = Eliminations attribute minus its RoundStart value, survived = RoundStart -> out / round end, coins =
--   leaderstats.Coins minus its RoundStart value (live while the podium is up).
-- When: right after the VICTORY win screen (WinScreenV2) closes (or ~1 s after Winner if it never opens); stays 8 s, or until
-- its X, or the next round's 3-2-1 / RoundStart. Players knocked out earlier see it too, with their own strip.
local Players = game:GetService("Players")
local RS = game:GetService("ReplicatedStorage")
local Workspace = game:GetService("Workspace")
local UIS = game:GetService("UserInputService")

local player = Players.LocalPlayer
local pg = player:WaitForChild("PlayerGui")
local ev = RS:WaitForChild("RoundUIEvent", 30)
if not ev then return end
local okBC, BC = pcall(function() return require(RS:WaitForChild("BlessingCatalog", 10)) end)
if not okBC then BC = nil end
local okDP, DP = pcall(function() return require(RS:WaitForChild("DeviceProfile", 10)) end)
if not okDP then DP = nil end

local INK = Color3.fromRGB(17, 17, 21)
local WHITE = Color3.fromRGB(255, 255, 255)
local LABEL = Color3.fromRGB(128, 130, 140)
local COIN = Color3.fromRGB(255, 214, 10)
local GOLD, SILVER, BRONZE = Color3.fromRGB(255, 200, 50), Color3.fromRGB(205, 212, 222), Color3.fromRGB(214, 134, 70)
local PLACECOL = { [1] = GOLD, [2] = SILVER, [3] = BRONZE }
local FONT = Enum.Font.FredokaOne
local SHOW_FOR = 8
local WIN_WAIT = 1.0   -- s to see whether the win screen opens
local WIN_MAX = 9      -- s at most behind the win screen

---------------------------------------------------------------- helpers
local function new(cls, props, parent)
	local o = Instance.new(cls)
	for k, v in pairs(props) do o[k] = v end
	if parent then o.Parent = parent end
	return o
end
local function corner(o, r) return new("UICorner", { CornerRadius = r }, o) end
local function border(o, t) return new("UIStroke", { Thickness = t, Color = INK, ApplyStrokeMode = Enum.ApplyStrokeMode.Border }, o) end
local function tstroke(o, t) return new("UIStroke", { Thickness = t, Color = INK, ApplyStrokeMode = Enum.ApplyStrokeMode.Contextual }, o) end
local function text(props, parent)
	local base = { BackgroundTransparency = 1, Font = FONT, TextColor3 = INK, TextSize = 16 }
	for k, v in pairs(props) do base[k] = v end
	return new("TextLabel", base, parent)
end
local function lighter(c, f) return Color3.new(c.R + (1 - c.R) * f, c.G + (1 - c.G) * f, c.B + (1 - c.B) * f) end
local function darker(c, f) return Color3.new(c.R * f, c.G * f, c.B * f) end
local function rarityColor(kit)
	if BC and BC.List and kit then
		for _, e in ipairs(BC.List) do
			if e.name == kit then return BC.RarityColors and BC.RarityColors[e.rarity] end
		end
	end
	return nil
end
local function playerByName(name)
	for _, p in Players:GetPlayers() do if p.Name == name then return p end end
	return nil
end
local function botModel(name)
	local bots = Workspace:FindFirstChild("Bots")
	if not bots then return nil end
	for _, b in bots:GetChildren() do
		if b.Name == name or b:GetAttribute("BotName") == name then return b end
	end
	return nil
end
local function fmtTime(s)
	s = math.max(0, math.floor(s + 0.5))
	return string.format("%d:%02d", s // 60, s % 60)
end

---------------------------------------------------------------- UI (design size 520 x 545, UIScale fits the screen)
local gui = new("ScreenGui", { Name = "SOPRoundPodium", ResetOnSpawn = false, IgnoreGuiInset = true, DisplayOrder = 45,
	ZIndexBehavior = Enum.ZIndexBehavior.Sibling, Enabled = false }, pg)
local dim = new("Frame", { Name = "Dim", Size = UDim2.fromScale(1, 1), BackgroundColor3 = Color3.new(0, 0, 0), BackgroundTransparency = 0.6,
	BorderSizePixel = 0 }, gui)
local root = new("Frame", { Name = "Podium", AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.new(0.5, 0, 0.13, 0), Size = UDim2.fromOffset(520, 545),
	BackgroundTransparency = 1 }, gui)
local uiScale = new("UIScale", { Scale = 1 }, root)
local title = text({ Name = "Title", AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromOffset(260, 18), Size = UDim2.fromOffset(170, 36),
	BackgroundTransparency = 0, BackgroundColor3 = INK, TextColor3 = WHITE, TextSize = 22, Text = "ROUND OVER", ZIndex = 5 }, root)
corner(title, UDim.new(0.5, 0))
local closeBtn = new("TextButton", { Name = "Close", AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromOffset(500, 18), Size = UDim2.fromOffset(32, 32),
	BackgroundColor3 = WHITE, Font = FONT, Text = "X", TextSize = 18, TextColor3 = INK, ZIndex = 6 }, root)
corner(closeBtn, UDim.new(0.5, 0)) border(closeBtn, 3)

local BASE, BW = 426, 150
local SLOT = {
	[1] = { x = 260, h = 150, head = 96, col = GOLD, label = "#1" },
	[2] = { x = 102, h = 108, head = 80, col = SILVER, label = "#2" },
	[3] = { x = 418, h = 80, head = 80, col = BRONZE, label = "#3" },
}
local slots = {}
for i = 1, 3 do
	local S = SLOT[i]
	local top = BASE - S.h
	local block = new("Frame", { Name = "Block" .. i, AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.fromOffset(S.x, top),
		Size = UDim2.fromOffset(BW, S.h), BackgroundColor3 = S.col, ZIndex = 2 }, root)
	corner(block, UDim.new(0, 12)) border(block, 4)
	local shine = new("Frame", { Name = "Shine", Position = UDim2.fromOffset(6, 6), Size = UDim2.new(1, -12, 0, 8), BackgroundColor3 = lighter(S.col, 0.7),
		BorderSizePixel = 0, ZIndex = 3 }, block)
	corner(shine, UDim.new(0, 4))
	local foot = new("Frame", { Name = "Foot", AnchorPoint = Vector2.new(0, 1), Position = UDim2.new(0, 4, 1, -4), Size = UDim2.new(1, -8, 0, 12),
		BackgroundColor3 = darker(S.col, 0.82), BorderSizePixel = 0, ZIndex = 3 }, block)
	corner(foot, UDim.new(0, 6))
	local num = text({ Name = "Place", Size = UDim2.fromScale(1, 1), TextSize = (i == 1) and 52 or 42, TextColor3 = WHITE, Text = S.label, ZIndex = 4 }, block)
	tstroke(num, 4.5)
	local hy = top - 74 - S.head / 2 + 10
	local ring = new("Frame", { Name = "Head", AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromOffset(S.x, hy),
		Size = UDim2.fromOffset(S.head + 8, S.head + 8), BackgroundColor3 = S.col, ZIndex = 3 }, root)
	corner(ring, UDim.new(0.5, 0)) border(ring, 4)
	local inner = new("Frame", { Name = "Inner", AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5),
		Size = UDim2.fromOffset(S.head - 6, S.head - 6), BackgroundColor3 = Color3.fromRGB(236, 240, 246), ClipsDescendants = true, ZIndex = 4 }, ring)
	corner(inner, UDim.new(0.5, 0)) border(inner, 3)
	local img = new("ImageLabel", { Name = "Headshot", Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1, Image = "", ZIndex = 5 }, inner)
	corner(img, UDim.new(0.5, 0))
	local ribbon = nil
	if i == 1 then
		ribbon = text({ Name = "WinnerTag", AnchorPoint = Vector2.new(0.5, 1), Position = UDim2.fromOffset(S.x, hy - S.head / 2 - 6), Size = UDim2.fromOffset(92, 22),
			BackgroundTransparency = 0, BackgroundColor3 = GOLD, TextColor3 = WHITE, TextSize = 15, Text = "WINNER", ZIndex = 6 }, root)
		corner(ribbon, UDim.new(0.5, 0)) border(ribbon, 3) tstroke(text({ Name = "T", Size = UDim2.fromScale(1, 1), TextSize = 15, TextColor3 = WHITE, Text = "WINNER", ZIndex = 7 }, ribbon), 2.5)
		ribbon.Text = ""
	end
	local ny = hy + S.head / 2 + 18
	local name = text({ Name = "Name", AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromOffset(S.x, ny), Size = UDim2.fromOffset(BW + 6, 28),
		BackgroundTransparency = 0, BackgroundColor3 = WHITE, TextSize = 16, Text = "", TextTruncate = Enum.TextTruncate.AtEnd, ZIndex = 6 }, root)
	corner(name, UDim.new(0.5, 0)) border(name, 3)
	new("UIPadding", { PaddingLeft = UDim.new(0, 10), PaddingRight = UDim.new(0, 10) }, name)
	local bless = text({ Name = "Blessing", AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromOffset(S.x, ny + 26), Size = UDim2.fromOffset(BW + 20, 20),
		TextSize = 16, Text = "", ZIndex = 6 }, root)
	local bstroke = tstroke(bless, 3)
	slots[i] = { block = block, num = num, ring = ring, inner = inner, img = img, name = name, bless = bless, bstroke = bstroke, ribbon = ribbon, viewport = nil }
end
-- your strip
local strip = new("Frame", { Name = "YourStrip", AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.fromOffset(260, BASE + 50), Size = UDim2.fromOffset(470, 66),
	BackgroundColor3 = WHITE, ZIndex = 2 }, root)
corner(strip, UDim.new(0, 16)) border(strip, 4)
local sBadge = new("Frame", { Name = "Badge", Position = UDim2.fromOffset(8, 7), Size = UDim2.fromOffset(120, 52), BackgroundColor3 = WHITE, ZIndex = 3 }, strip)
corner(sBadge, UDim.new(0, 12)) border(sBadge, 3)
local sCap = text({ Name = "Cap", Position = UDim2.fromOffset(0, 4), Size = UDim2.new(1, 0, 0, 14), TextSize = 10, TextColor3 = LABEL, Text = "YOUR PLACE", ZIndex = 4 }, sBadge)
local sPlace = text({ Name = "Place", Position = UDim2.fromOffset(0, 18), Size = UDim2.new(1, 0, 0, 32), TextSize = 26, TextColor3 = WHITE, Text = "#1", RichText = false, ZIndex = 4 }, sBadge)
tstroke(sPlace, 3.5)
local sOf = text({ Name = "Of", Position = UDim2.fromOffset(0, 18), Size = UDim2.new(1, 0, 0, 32), TextSize = 15, Text = "of 8", ZIndex = 4, Visible = false }, sBadge)
local segs = {}
for i, lab in { "KNOCK-OFFS", "SURVIVED", "COINS" } do
	local x0 = 138 + (i - 1) * 108
	local seg = new("Frame", { Name = "Seg" .. i, Position = UDim2.fromOffset(x0, 0), Size = UDim2.fromOffset(108, 66), BackgroundTransparency = 1, ZIndex = 3 }, strip)
	if i > 1 then new("Frame", { Name = "Div", Position = UDim2.fromOffset(0, 14), Size = UDim2.fromOffset(2, 38), BackgroundColor3 = Color3.fromRGB(215, 217, 224), BorderSizePixel = 0, ZIndex = 3 }, seg) end
	text({ Name = "Label", Position = UDim2.fromOffset(0, 10), Size = UDim2.new(1, 0, 0, 16), TextSize = 11, TextColor3 = LABEL, Text = lab, ZIndex = 4 }, seg)
	local v = text({ Name = "Value", Position = UDim2.fromOffset(0, 28), Size = UDim2.new(1, 0, 0, 30), TextSize = (i == 3) and 22 or 24, Text = "0",
		TextColor3 = (i == 3) and COIN or INK, ZIndex = 4 }, seg)
	if i == 3 then tstroke(v, 3) end
	segs[i] = v
end

local function fit()
	local cam = Workspace.CurrentCamera
	local vp = cam and cam.ViewportSize or Vector2.new(1280, 720)
	local touch = DP and DP.IsTouch
	if touch == nil then touch = UIS.TouchEnabled and not UIS.KeyboardEnabled end
	-- mockup v303c: PC 0.88 at 720 px tall (top at 13 %), phone 0.56 at 390 (top at 17 %, under the round pill)
	uiScale.Scale = math.clamp(vp.Y * (touch and 0.00144 or 0.00122), 0.45, 1.5)
	root.Position = UDim2.new(0.5, 0, touch and 0.17 or 0.13, 0)
end

---------------------------------------------------------------- round record (read only)
local R = nil      -- { elims = {names}, info = {[name] = {display, userId, kit, bot}}, me = {...} or nil, of, alive, done }
local alive = nil
local seq = 0

local function coins()
	local ls = player:FindFirstChild("leaderstats")
	local c = ls and ls:FindFirstChild("Coins")
	return (c and type(c.Value) == "number") and c.Value or 0
end
local function noteInfo(name)
	if not R or not name then return end
	local inf = R.info[name] or {}
	local p = playerByName(name)
	if p then
		inf.display = p.DisplayName
		inf.userId = p.UserId
		local k = p:GetAttribute("CurrentKit") or p:GetAttribute("ActiveKit")
		if type(k) == "string" and k ~= "" then inf.kit = k end
	else
		local b = botModel(name)
		if b then
			inf.bot = true
			inf.display = b:GetAttribute("BotDisplayName") or b:GetAttribute("BotName") or inf.display or name
			-- a still copy of the bot's body for its headshot (its real body falls / is removed)
			if not inf.snap then
				local okC, c = pcall(function()
					local was = b.Archivable
					b.Archivable = true
					local cl = b:Clone()
					b.Archivable = was
					return cl
				end)
				if okC and c then
					for _, d in c:GetDescendants() do
						if d:IsA("LuaSourceContainer") or d:IsA("Sound") or d:IsA("ParticleEmitter") or d:IsA("BillboardGui") then pcall(function() d:Destroy() end) end
					end
					inf.snap = c
				end
			end
		end
	end
	inf.display = inf.display or name
	R.info[name] = inf
end
local function isMeName(name) return name == player.Name end

local function addElim(name)
	if not R or not name or name == "" then return end
	for _, n in R.elims do if n == name then return end end
	noteInfo(name)
	table.insert(R.elims, name)
	if R.me and not R.me.outAt and isMeName(name) then
		R.me.outAt = os.clock()
		R.me.place = alive or R.of
	end
	-- only the last few matter for the podium: drop older bot snapshots
	if #R.elims > 4 then
		local old = R.info[R.elims[#R.elims - 4]]
		if old and old.snap then pcall(function() old.snap:Destroy() end) old.snap = nil end
	end
end

local function clearSlot(sl)
	sl.img.Image = ""
	sl.img.Visible = true
	if sl.viewport then pcall(function() sl.viewport:Destroy() end) sl.viewport = nil end
	sl.name.Text = ""
	sl.name.Visible = false
	sl.bless.Text = ""
	sl.ring.Visible = false
end

local function fillSlot(i, name, label)
	local sl = slots[i]
	clearSlot(sl)
	sl.num.Text = label or SLOT[i].label
	if not name then return end
	local inf = (R and R.info[name]) or { display = name }
	sl.ring.Visible = true
	sl.name.Visible = true
	sl.name.Text = inf.display or name
	local kc = rarityColor(inf.kit)
	if inf.kit and inf.kit ~= "Default" and not inf.bot then
		sl.bless.Text = inf.kit
		sl.bless.TextColor3 = kc or INK
		sl.bstroke.Enabled = kc ~= nil
	end
	if inf.userId and inf.userId > 0 then
		local my = seq
		task.spawn(function()
			local ok, url = pcall(function() return Players:GetUserThumbnailAsync(inf.userId, Enum.ThumbnailType.HeadShot, Enum.ThumbnailSize.Size150x150) end)
			if ok and type(url) == "string" and my == seq then sl.img.Image = url end
		end)
	elseif inf.snap then
		pcall(function() -- never let a headshot stop the podium
		sl.img.Visible = false
		local vf = new("ViewportFrame", { Name = "BotHead", Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1, Ambient = Color3.fromRGB(200, 200, 200),
			LightColor = Color3.fromRGB(255, 255, 255), LightDirection = Vector3.new(-0.4, -1, -0.6), ZIndex = 5 }, sl.inner)
		local model = inf.snap:Clone()
		model.Parent = vf
		local cam = new("Camera", { FieldOfView = 30 }, vf)
		pcall(function() vf.CurrentCamera = cam end)
		local head = model:FindFirstChild("Head")
		if head and head:IsA("BasePart") then
			local p = head.CFrame.Position
			local look = head.CFrame.LookVector
			cam.CFrame = CFrame.lookAt(p + look * 4.2 + Vector3.new(0, 0.25, 0), p)
		end
		sl.viewport = vf
		end)
	end
end

local function showPodium(result)
	seq += 1
	local my = seq
	fit()
	title.Text = result.draw and "DRAW!" or "ROUND OVER"
	title.Size = UDim2.fromOffset(result.draw and 130 or 170, 36)
	local e = R and R.elims or {}
	local n = #e
	if result.draw then
		pcall(fillSlot, 1, e[n], "#1")
		pcall(fillSlot, 2, e[n - 1], "#1")
		pcall(fillSlot, 3, e[n - 2], "#3")
		slots[1].ribbon.Visible = false
	else
		pcall(fillSlot, 1, result.winner, "#1")
		local second, third = nil, nil
		for k = n, 1, -1 do
			local nm = e[k]
			if nm ~= result.winner then
				if not second then second = nm elseif not third then third = nm break end
			end
		end
		pcall(fillSlot, 2, second, "#2")
		pcall(fillSlot, 3, third, "#3")
		slots[1].ribbon.Visible = result.winner ~= nil
	end
	-- your strip
	local me = R and R.me
	strip.Visible = me ~= nil
	if me then
		local place = me.place or 1
		if result.draw and not me.outAt then place = 1 end
		if not result.draw and result.winner == player.Name then place = 1 end
		local col = PLACECOL[place]
		sBadge.BackgroundColor3 = col or WHITE
		sCap.TextColor3 = col and INK or LABEL
		sPlace.Text = "#" .. tostring(place) .. "  "
		sOf.Text = "of " .. tostring(R.of or "?")
		sOf.Visible = true
		-- "#5" white with ink stroke, "of 8" ink, side by side
		sPlace.Size = UDim2.new(0.55, 0, 0, 32) sPlace.TextXAlignment = Enum.TextXAlignment.Right
		sOf.Position = UDim2.new(0.55, 4, 0, 21) sOf.Size = UDim2.new(0.45, -4, 0, 32) sOf.TextXAlignment = Enum.TextXAlignment.Left
		segs[1].Text = tostring(math.max(0, (player:GetAttribute("Eliminations") or 0) - me.elim0))
		segs[2].Text = fmtTime((me.outAt or result.at) - me.t0)
		segs[3].Text = "+" .. tostring(math.max(0, coins() - me.coins0))
	end
	gui.Enabled = true
	local hideAt = os.clock() + SHOW_FOR
	task.spawn(function()
		while my == seq and gui.Enabled do
			if os.clock() >= hideAt then
				if my == seq then gui.Enabled = false end
				break
			end
			if me then segs[3].Text = "+" .. tostring(math.max(0, coins() - me.coins0)) end
			task.wait(0.25)
		end
	end)
end

local function hide()
	seq += 1
	gui.Enabled = false
end
closeBtn.MouseButton1Click:Connect(hide)

local function roundOver(result)
	if not R or R.done then return end
	R.done = true
	result.at = os.clock()
	seq += 1
	local my = seq
	task.spawn(function()
		-- wait for the VICTORY win screen to come and go (it opens on the same Winner message)
		local t0 = os.clock()
		local seen = false
		while my == seq and os.clock() - t0 < WIN_MAX do
			local w = pg:FindFirstChild("WinScreenGUI")
			local on = w and w.Enabled
			if on then seen = true end
			if not on then
				if not seen and os.clock() - t0 >= WIN_WAIT then break end
				if seen then
					task.wait(0.4)
					local w2 = pg:FindFirstChild("WinScreenGUI")
					if not (w2 and w2.Enabled) then break end -- closed for good (not the respawn re-open)
				end
			end
			task.wait(0.1)
		end
		if my == seq then showPodium(result) end
	end)
end

ev.OnClientEvent:Connect(function(kind, msg)
	local t = tostring(msg or "")
	if kind == "RoundStart" then
		hide()
		alive = nil
		R = { elims = {}, info = {}, of = nil, done = false, me = nil }
		for _, p in Players:GetPlayers() do noteInfo(p.Name) end
		if player:GetAttribute("InRound") == true then
			R.me = { t0 = os.clock(), elim0 = player:GetAttribute("Eliminations") or 0, coins0 = coins() }
		end
	elseif kind == "AliveCount" then
		local n = tonumber(string.match(t, "^(%d+)"))
		if n then
			alive = n
			if R and not R.done and (R.of == nil or n > R.of) then R.of = n end
		end
	elseif kind == "KillFeed" then
		addElim(string.match(t, "^(.-) was eliminated!"))
	elseif kind == "WaterDeath" then
		addElim(string.match(t, "^(.-) drowned!"))
	elseif kind == "Winner" then
		if not R or R.done then return end
		local w = string.match(t, "^(.-) won the round!")
		if w then
			noteInfo(w)
			roundOver({ winner = w })
		elseif string.find(string.upper(t), "DRAW", 1, true) then
			roundOver({ draw = true })
		else
			R = nil -- "Round ended early": no podium
		end
	elseif kind == "Countdown" and (t == "3" or t == "2" or t == "1") then
		hide()
	end
end)
