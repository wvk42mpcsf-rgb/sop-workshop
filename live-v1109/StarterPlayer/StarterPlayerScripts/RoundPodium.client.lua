-- v336 (assistant): the VICTORY podium sits under the ROUND STARTING card (was covering the #1 pillar top); see V336 below.
-- v334 (assistant worker 3fff780a, Oct 19 2026; real Roblox app, v333 DRAW screen at 800x600: the kill feed drew over the box's right side,
-- your own in-world YOU tag over the DRAW pill, the ROUND STARTING card over the title). While this result screen (DRAW or podium) is
-- up the kill feed is hidden and comes back after (new lines still land in it), the player gets attribute SOPResultScreen = true
-- (OwnPillarMarker keeps the YOU tag off while it is), and the DRAW box sits under the intermission card. Look only.
-- v333 (assistant worker 54a19786, Oct 19 2026; the owner 9:15 PM): a DRAW shows its own DRAW! / NO VICTORY screen with every survivor's card
-- in a self-sizing grid (see "v333 DRAW SCREEN" below) instead of a podium with two #1 blocks. Non-draw rounds: the podium, unchanged.
-- RoundPodium (assistant, lane A, SOP Test v303, Oct 17 2026; the owner: "a PODIUM vibe", look = mockup v303c). Look-only LocalScript.
-- v305 RESKIN (the owner approved mockup v304c, Oct 17): the blocks are cartoon PILLARS shaped like the arena's own (gold /
-- silver / bronze, 1st tallest), headshot rings, name pills, WINNER / YOU tags, ROUND OVER pill, panel, result strip and
-- X are our own art (files/game/mockups/v304c/assets, uploaded as images), names / #1-#3 / stats stay FredokaOne text.
-- NO blessing / kit text on the podium any more (the approved design drops it). Logic (who is where, headshots, bots'
-- 3D headshot, draw / fewer than 3, timing 8 s / X / next 3-2-1) unchanged. Fits PC and phone, kept out of the chat.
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

---------------------------------------------------------------- art (v305: the approved v304c design, our own PNGs uploaded as images)
local IMG = {
	panel = "rbxassetid://124851814093255",
	pillar = { [1] = "rbxassetid://72423792933753", [2] = "rbxassetid://112513446096369", [3] = "rbxassetid://116066103827506" },
	ring = { [1] = "rbxassetid://97870889496164", [2] = "rbxassetid://129330497820367", [3] = "rbxassetid://101244435110283" },
	namePill = "rbxassetid://129975861562355",
	badge = { [1] = "rbxassetid://95238397959630", [2] = "rbxassetid://92982065119944", [3] = "rbxassetid://90662263931026", white = "rbxassetid://87097729711496" },
	winner = "rbxassetid://95135830001582",
	you = "rbxassetid://83432644493479",
	titlePill = "rbxassetid://126169643648445",
	strip = "rbxassetid://94324040760416",
	close = "rbxassetid://104129504727623",
}
local DIVIDER = Color3.fromRGB(214, 220, 230)
local HEADBG = Color3.fromRGB(226, 240, 255)
local SEGLABEL = Color3.fromRGB(128, 132, 142)
local function image(props, parent)
	local base = { BackgroundTransparency = 1, BorderSizePixel = 0, ScaleType = Enum.ScaleType.Stretch }
	for k, v in pairs(props) do base[k] = v end
	return new("ImageLabel", base, parent)
end

---------------------------------------------------------------- UI (design size 440 x 414 = mockup v304c at scale 1; UIScale fits the screen)
local W, PH, FLOOR = 440, 340, 320 -- panel width / height, the pillars' floor line
local gui = new("ScreenGui", { Name = "SOPRoundPodium", ResetOnSpawn = false, IgnoreGuiInset = true, DisplayOrder = 45,
	ZIndexBehavior = Enum.ZIndexBehavior.Sibling, Enabled = false }, pg)
-- v305: the approved look keeps the game visible behind the podium (no dark screen)
local dim = new("Frame", { Name = "Dim", Size = UDim2.fromScale(1, 1), BackgroundColor3 = Color3.new(0, 0, 0), BackgroundTransparency = 1,
	BorderSizePixel = 0 }, gui)
local root = new("Frame", { Name = "Podium", AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.new(0.5, 0, 0.128, 0), Size = UDim2.fromOffset(W, PH + 74),
	BackgroundTransparency = 1 }, gui)
local uiScale = new("UIScale", { Scale = 1 }, root)
local pShadow = new("Frame", { Name = "Shadow", Position = UDim2.fromOffset(4, 5), Size = UDim2.fromOffset(W, PH), BackgroundColor3 = Color3.new(0, 0, 0),
	BackgroundTransparency = 0.73, BorderSizePixel = 0, ZIndex = 1 }, root)
corner(pShadow, UDim.new(0, 18))
local panel = image({ Name = "Panel", Size = UDim2.fromOffset(W, PH), Image = IMG.panel, ZIndex = 2 }, root)
local titlePill = image({ Name = "TitlePill", AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromOffset(W / 2, 1), Size = UDim2.fromOffset(160, 36),
	Image = IMG.titlePill, ZIndex = 8 }, root)
local title = text({ Name = "Title", AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromOffset(W / 2, 2), Size = UDim2.fromOffset(160, 36),
	TextColor3 = WHITE, TextSize = 20, Text = "ROUND OVER", ZIndex = 9 }, root)
tstroke(title, 3)
local closeBtn = new("ImageButton", { Name = "Close", AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromOffset(W - 6, 6), Size = UDim2.fromOffset(30, 30),
	BackgroundTransparency = 1, Image = IMG.close, ZIndex = 9 }, root)

local SLOT = {
	[1] = { x = W / 2, w = 96, h = 184, r = 36, ts = 26, col = GOLD, label = "#1" },
	[2] = { x = W / 2 - 130, w = 88, h = 140, r = 31, ts = 22, col = SILVER, label = "#2" },
	[3] = { x = W / 2 + 130, w = 88, h = 114, r = 31, ts = 22, col = BRONZE, label = "#3" },
}
local slots = {}
for _, i in { 2, 3, 1 } do
	local S = SLOT[i]
	local top = FLOOR - S.h
	local block = image({ Name = "Block" .. i, AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.fromOffset(S.x, top), Size = UDim2.fromOffset(S.w, S.h),
		Image = IMG.pillar[i], BackgroundColor3 = S.col, ZIndex = 3 }, root) -- BackgroundColor3 = its metal (not drawn: the art is the pillar)
	local num = text({ Name = "Place", AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.new(0.5, -2, 0, (40 + S.h - 28) / 2 + 6), Size = UDim2.new(1, 0, 0, 34),
		TextSize = S.ts, TextColor3 = WHITE, Text = S.label, ZIndex = 4 }, block)
	tstroke(num, 3)
	local hc = top - S.r + 3
	local ring = new("Frame", { Name = "Head", AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromOffset(S.x, hc), Size = UDim2.fromOffset(2 * S.r, 2 * S.r),
		BackgroundTransparency = 1, BackgroundColor3 = S.col, ZIndex = 4 }, root)
	local d = math.floor(2 * S.r * 0.8 + 0.5)
	local inner = new("Frame", { Name = "Inner", AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.fromOffset(d, d),
		BackgroundColor3 = HEADBG, BorderSizePixel = 0, ClipsDescendants = true, ZIndex = 4 }, ring)
	corner(inner, UDim.new(0.5, 0))
	local img = new("ImageLabel", { Name = "Headshot", Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1, Image = "", ZIndex = 5 }, inner)
	corner(img, UDim.new(0.5, 0))
	image({ Name = "Ring", Size = UDim2.fromScale(1, 1), Image = IMG.ring[i], ZIndex = 6 }, ring)
	local ribbon = nil
	if i == 1 then
		ribbon = image({ Name = "WinnerTag", AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromOffset(S.x, hc - S.r - 2), Size = UDim2.fromOffset(76, 22),
			Image = IMG.winner, ZIndex = 8 }, root)
	end
	local ny = hc + S.r * 0.92
	local pill = image({ Name = "NamePill", AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromOffset(S.x, ny), Size = UDim2.fromOffset(64, 22),
		Image = IMG.namePill, ScaleType = Enum.ScaleType.Slice, SliceCenter = Rect.new(44, 40, 212, 48), SliceScale = 0.25, Visible = false, ZIndex = 6 }, root)
	local name = text({ Name = "Name", AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromOffset(S.x, ny + 0.5), Size = UDim2.fromOffset(56, 22),
		TextSize = 13, Text = "", TextTruncate = Enum.TextTruncate.AtEnd, ZIndex = 7 }, root)
	local you = image({ Name = "YouTag", AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromOffset(S.x - 34, ny - 12), Size = UDim2.fromOffset(38, 18),
		Image = IMG.you, Visible = false, ZIndex = 8 }, root)
	slots[i] = { block = block, num = num, ring = ring, inner = inner, img = img, name = name, pill = pill, you = you, ny = ny, ribbon = ribbon, viewport = nil }
end
-- your strip (white box + black outline art, no caption: "#5 of 8" says it)
local SY, SH = PH + 12, 62
local sShadow = new("Frame", { Name = "StripShadow", Position = UDim2.fromOffset(4, SY + 5), Size = UDim2.fromOffset(W, SH), BackgroundColor3 = Color3.new(0, 0, 0),
	BackgroundTransparency = 0.73, BorderSizePixel = 0, ZIndex = 1 }, root)
corner(sShadow, UDim.new(0, 14))
local strip = image({ Name = "YourStrip", AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.fromOffset(W / 2, SY), Size = UDim2.fromOffset(W, SH),
	Image = IMG.strip, BackgroundColor3 = WHITE, ZIndex = 2 }, root)
strip:GetPropertyChangedSignal("Visible"):Connect(function() sShadow.Visible = strip.Visible end)
local sBadge = image({ Name = "Badge", AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromOffset(9 + 56, SH / 2), Size = UDim2.fromOffset(112, 44),
	Image = IMG.badge.white, BackgroundColor3 = WHITE, ZIndex = 3 }, strip) -- BackgroundColor3 = the place's colour (not drawn: the art is the badge)
local sPlace = text({ Name = "Place", Position = UDim2.fromOffset(0, 0), Size = UDim2.new(0.55, 0, 1, 0), TextSize = 24, TextColor3 = WHITE, Text = "#1",
	TextXAlignment = Enum.TextXAlignment.Right, ZIndex = 4 }, sBadge)
tstroke(sPlace, 3)
local sOf = text({ Name = "Of", Position = UDim2.new(0.55, 5, 0, 2), Size = UDim2.new(0.45, -5, 1, 0), TextSize = 14, Text = "of 8",
	TextXAlignment = Enum.TextXAlignment.Left, ZIndex = 4 }, sBadge)
local segs = {}
local SX = 9 + 112 + 8
local SW = (W - 10 - SX) / 3
for i, lab in { "KNOCK-OFFS", "SURVIVED", "COINS" } do
	local seg = new("Frame", { Name = "Seg" .. i, Position = UDim2.fromOffset(SX + (i - 1) * SW, 0), Size = UDim2.fromOffset(SW, SH), BackgroundTransparency = 1, ZIndex = 3 }, strip)
	if i > 1 then new("Frame", { Name = "Div", Position = UDim2.fromOffset(0, 15), Size = UDim2.fromOffset(2, SH - 30), BackgroundColor3 = DIVIDER, BorderSizePixel = 0, ZIndex = 3 }, seg) end
	text({ Name = "Label", Position = UDim2.fromOffset(0, 10), Size = UDim2.new(1, 0, 0, 16), TextSize = 11, TextColor3 = SEGLABEL, Text = lab, ZIndex = 4 }, seg)
	local v = text({ Name = "Value", Position = UDim2.fromOffset(0, 26), Size = UDim2.new(1, 0, 0, 30), TextSize = (i == 3) and 21 or 22, Text = "0",
		TextColor3 = (i == 3) and COIN or INK, ZIndex = 4 }, seg)
	if i == 3 then tstroke(v, 3) end
	segs[i] = v
end

-- the Roblox chat window's rect on screen (+ its invisible tabs row above it), or the usual top-left box on touch screens
local function chatRect(vp, touch)
	local ok, r = pcall(function()
		local cfg = game:GetService("TextChatService"):FindFirstChildOfClass("ChatWindowConfiguration")
		if not (cfg and cfg.Enabled) then return nil end
		local p, s = cfg.AbsolutePosition, cfg.AbsoluteSize
		if typeof(p) ~= "Vector2" or typeof(s) ~= "Vector2" or s.X < 20 or s.Y < 20 then return nil end
		return { x0 = p.X, y0 = p.Y - 48, x1 = p.X + s.X, y1 = p.Y + s.Y + 44 }
	end)
	if ok and r then return r end
	if touch then return { x0 = 0, y0 = 0, x1 = 310, y1 = 250 } end
	return nil
end

-- v336 (assistant, Oct 19 2026; real Roblox app s09, v334 at 800x600): the intermission card (RoundUI.IntermissionBar "ROUND STARTING!",
-- top centre) covered the top of the #1 pillar (the winner's headshot, WINNER ribbon and YOU tag). Like the v334 DRAW box, the podium
-- now starts UNDER that card while it is up (and shrinks only if it has to, to stay on screen); it re-fits when the card comes or goes.
local V336 = { fitBanner = nil }
-- v498 (the owner 9:57 AM Oct 25 "Fix all of the bugs", bug 5; real client v497: the "ROUND STARTING! Starting in 7... SKIP" card sat
-- over the top of this panel and the SPECTATE button showed through the gap under it). RoundUI drops the card in from above
-- again on EVERY countdown second (0.15 s), so a reading taken mid-drop put the podium too high. The card's bottom used now
-- is the lowest it reached in the last 1.5 s (its settled spot), and the SPECTATE button is hidden while this screen is up.
local V498 = { want = false, bb = nil, bbAt = 0 }
function V498.settle(raw)
	if raw == nil then V498.bb = nil return nil end
	local t = os.clock()
	if V498.bb == nil or raw >= V498.bb or t - V498.bbAt > 1.5 then V498.bb = raw V498.bbAt = t end
	return V498.bb
end
function V336.bannerBottom()
	local ru = pg:FindFirstChild("RoundUI")
	local bar = ru and ru.Enabled and ru:FindFirstChild("IntermissionBar")
	if not (bar and bar:IsA("GuiObject") and bar.Visible) then return V498.settle(nil) end
	local p, s = bar.AbsolutePosition, bar.AbsoluteSize
	-- v499 (real client v498: the podium still sat ~36 px too high, under the card): AbsolutePosition is measured from below
	-- Roblox's top bar even in a ScreenGui that ignores it, while this podium is placed in screen pixels from the very top.
	-- The card's bottom is turned into this ScreenGui's own pixels (both ignore the inset, so its offset is the same).
	local y0 = 0
	pcall(function() y0 = gui.AbsolutePosition.Y end)
	local bottom = p.Y + s.Y - y0
	if s.Y < 10 or bottom <= 0 then return V498.settle(nil) end -- tucked away above the screen (its hide tween)
	return V498.settle(math.floor(bottom + 0.5))
end

local function fit()
	local cam = Workspace.CurrentCamera
	local vp = cam and cam.ViewportSize or Vector2.new(1280, 720)
	local touch = DP and DP.IsTouch
	if touch == nil then touch = UIS.TouchEnabled and not UIS.KeyboardEnabled end
	-- mockup v304c: PC 1.0 at 720 px tall (top at 12.8 %), phone 0.575 at 390 (top at 8.5 %)
	local s = math.clamp(vp.Y * (touch and 0.001474 or 0.00139), 0.45, 1.6)
	s = math.min(s, (vp.X - 20) / W)
	local topY = vp.Y * (touch and 0.085 or 0.128)
	-- Nov 10 journey QA (task b069d3e3): on phones the 0.575 fit made the podium's names 7.5 px and the KNOCK-OFFS / SURVIVED / COINS
	-- labels 6.4 px on an iPhone 15 (unreadable). Phones now fill ~90 % of the screen height (iPhone 15 landscape ~0.82, names ~10.7 px),
	-- same layout, centred. Switch: ReplicatedStorage BoolValue "NewPlayerPolish" false = the old phone size.
	do
		local pol = RS:FindFirstChild("NewPlayerPolish")
		if touch and not (pol and pol:IsA("BoolValue") and pol.Value == false) then
			local big = math.min(vp.Y * 0.9 / (PH + 74 + 18), 1.0)
			if big > s then
				s = math.min(big, (vp.X - 20) / W)
				topY = math.max(18 * s + 4, (vp.Y - (PH + 74) * s) / 2)
			end
		end
	end
	-- v336: keep the whole podium (title pill included, it hangs 18 px above the panel) under the intermission card
	local bb = V336.bannerBottom()
	V336.fitBanner = bb or -1
	if bb then
		local t2 = bb + 10 + 18 * s
		if t2 > topY then
			topY = t2
			s = math.max(0.4, math.min(s, (vp.Y - topY - 8) / (PH + 74)))
			topY = math.max(topY, bb + 10 + 18 * s)
		end
	end
	local cx = vp.X / 2
	-- keep out of the chat window (v301 rule): slide right of it, else shrink to the room beside it
	local cr = chatRect(vp, touch)
	if cr then
		local function hits(sc, x)
			local hw, y1 = W * sc / 2, topY + (PH + 74) * sc
			return x - hw < cr.x1 + 6 and x + hw > cr.x0 and topY - 18 * sc < cr.y1 and y1 > cr.y0
		end
		if hits(s, cx) then
			local x = cr.x1 + 8 + W * s / 2
			if x + W * s / 2 <= vp.X - 10 then
				cx = x
			else
				s = math.max(0.4, (vp.X - 18 - cr.x1) / W)
				cx = cr.x1 + 8 + W * s / 2
			end
		end
	end
	uiScale.Scale = s
	root.Position = UDim2.fromOffset(math.floor(cx + 0.5), math.floor(topY + 0.5))
	root:SetAttribute("SOPFit", string.format("%.3f@%d,%d", s, math.floor(cx + 0.5), math.floor(topY + 0.5)))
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
	sl.pill.Visible = false
	sl.you.Visible = false
	sl.ring.Visible = false
end

local function pillWidth(s)
	local w = nil
	pcall(function()
		local v = game:GetService("TextService"):GetTextSize(s, 13, FONT, Vector2.new(1000, 40))
		if typeof(v) == "Vector2" and v.X > 0 then w = v.X end
	end)
	w = w or (#s * 7.4)
	return math.clamp(math.floor(w + 20 + 0.5), 64, 124)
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
	-- v305: name pill sized to the name; no blessing / kit text on the podium (approved v304c design)
	local pw = pillWidth(sl.name.Text)
	local x = SLOT[i].x
	sl.pill.Size = UDim2.fromOffset(pw, 22)
	sl.pill.Visible = true
	sl.name.Size = UDim2.fromOffset(pw - 12, 22)
	sl.you.Position = UDim2.fromOffset(x - pw / 2 - 2, sl.ny - 12)
	sl.you.Visible = isMeName(name)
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

local DRAW = {} -- v333: the DRAW screen (built below); declared here so showPodium can hide it
-- v334: the intermission card (RoundUI.IntermissionBar: "ROUND STARTING! / Starting in 15... / SKIP", top centre) - its bottom edge on
-- screen while it is up, so the DRAW box can sit under it instead of under its title (nil when it is not up)
local V334 = {}
function V334.bannerBottom() return V336.bannerBottom() end -- v498: one reading (settled), see V498 above
local function showPodium(result)
	pcall(DRAW.hide) -- v333: the podium's own layout, not the draw screen's
	seq += 1
	local my = seq
	fit()
	title.Text = result.draw and "DRAW!" or "ROUND OVER"
	titlePill.Size = UDim2.fromOffset(result.draw and 120 or 160, 36)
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
		sBadge.Image = IMG.badge[place] or IMG.badge.white
		sPlace.Text = "#" .. tostring(place)
		sOf.Text = "of " .. tostring(R.of or "?")
		sOf.Visible = true
		segs[1].Text = tostring(math.max(0, (player:GetAttribute("Eliminations") or 0) - me.elim0))
		segs[2].Text = fmtTime((me.outAt or result.at) - me.t0)
		segs[3].Text = "+" .. tostring(math.max(0, coins() - me.coins0))
	end
	V498.want = true
	gui.Enabled = true
	local hideAt = os.clock() + SHOW_FOR
	task.spawn(function()
		while my == seq and V498.want do -- v498: runs its 8 s even while a cutscene / menu holds the screen off
			if os.clock() >= hideAt then
				if my == seq then V498.want = false gui.Enabled = false end
				break
			end
			if me then segs[3].Text = "+" .. tostring(math.max(0, coins() - me.coins0)) end
			-- v336: the intermission card came up (or went) while the podium is showing: fit it again
			local bb = V336.bannerBottom() or -1
			if root.Visible and V336.fitBanner ~= nil and math.abs(bb - V336.fitBanner) > 2 then pcall(fit) end
			task.wait(0.25)
		end
	end)
end

---------------------------------------------------------------- v333 DRAW SCREEN (the owner, Oct 18 9:15 PM: "it should just say draw no victory and
-- it should be a custom screen and format itself"; the two "#1" pedestals of the old draw podium were confusing). A DRAW no longer
-- shows the podium (and WinScreenV2 no longer shows its grey draw card): one screen, big "DRAW!" + "NO VICTORY", then everyone who
-- SURVIVED as a small card (headshot + name, YOU tag on yours) in a grid that sizes itself to the count (any number; past what
-- fits, the last card says "+N"). Who survived = the server's own alive list (ReplicatedStorage.SpectateFocusEvent "Alive",
-- published by SpectateFocus) at the moment the result arrives; "Draw / No Winner" (everyone went out together) = nobody.
-- Look only: the draw RULE (RoundSystem) is untouched, nothing is sent, nothing granted. Same art / font / X / 8 s / 3-2-1 close.
-- (DRAW is declared above showPodium: the podium hides the draw screen first)
do
	local DW, HEAD, PADX, GAP, GRID_H, CARD_MAX, CARD_MIN, FOOT = 520, 92, 18, 10, 272, 112, 56, 18
	local droot = new("Frame", { Name = "Draw", AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.new(0.5, 0, 0.12, 0), Size = UDim2.fromOffset(DW, 200),
		BackgroundTransparency = 1, Visible = false }, gui)
	local dScale = new("UIScale", { Scale = 1 }, droot)
	local dShadow = new("Frame", { Name = "Shadow", Position = UDim2.fromOffset(4, 5), Size = UDim2.new(1, 0, 1, 0), BackgroundColor3 = Color3.new(0, 0, 0),
		BackgroundTransparency = 0.73, BorderSizePixel = 0, ZIndex = 1 }, droot)
	corner(dShadow, UDim.new(0, 18))
	local dPanel = new("Frame", { Name = "Panel", Size = UDim2.new(1, 0, 1, 0), BackgroundColor3 = WHITE, BorderSizePixel = 0, ZIndex = 2 }, droot)
	corner(dPanel, UDim.new(0, 18))
	border(dPanel, 3)
	local dPill = image({ Name = "TitlePill", AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.new(0.5, 0, 0, 2), Size = UDim2.fromOffset(210, 50),
		Image = IMG.titlePill, ZIndex = 8 }, droot)
	local dTitle = text({ Name = "Title", AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.new(0.5, 0, 0, 3), Size = UDim2.fromOffset(210, 50),
		TextColor3 = WHITE, TextSize = 34, Text = "DRAW!", ZIndex = 9 }, droot)
	tstroke(dTitle, 3.5)
	local dSub = text({ Name = "NoVictory", AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.new(0.5, 0, 0, 34), Size = UDim2.new(1, -40, 0, 30),
		TextColor3 = Color3.fromRGB(242, 66, 60), TextSize = 26, Text = "NO VICTORY", ZIndex = 4 }, droot)
	tstroke(dSub, 3)
	local dCount = text({ Name = "Survivors", AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.new(0.5, 0, 0, 66), Size = UDim2.new(1, -40, 0, 18),
		TextColor3 = LABEL, TextSize = 14, Text = "", ZIndex = 4 }, droot)
	local dClose = new("ImageButton", { Name = "Close", AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.new(1, -6, 0, 6), Size = UDim2.fromOffset(30, 30),
		BackgroundTransparency = 1, Image = IMG.close, ZIndex = 9 }, droot)
	local grid = new("Frame", { Name = "Grid", Position = UDim2.fromOffset(PADX, HEAD), Size = UDim2.fromOffset(DW - 2 * PADX, 100), BackgroundTransparency = 1,
		ZIndex = 3 }, droot)
	local empty = text({ Name = "Empty", Position = UDim2.fromOffset(PADX, HEAD), Size = UDim2.fromOffset(DW - 2 * PADX, 44), BackgroundTransparency = 0,
		BackgroundColor3 = Color3.fromRGB(240, 242, 246), TextColor3 = LABEL, TextSize = 18, Text = "EVERYONE WENT OUT TOGETHER", Visible = false, ZIndex = 3 }, droot)
	corner(empty, UDim.new(0, 12))
	border(empty, 2)
	DRAW.root, DRAW.close, DRAW.grid = droot, dClose, grid

	-- the best grid for n cards in the box: as big as possible (up to CARD_MAX), cards 1 : 1.22 tall; past CARD_MIN, cut + "+N"
	local function layout(n)
		local gw = DW - 2 * PADX
		local best = nil
		for cols = 1, math.max(1, n) do
			local rows = math.ceil(n / cols)
			local w = math.min(CARD_MAX, (gw - (cols - 1) * GAP) / cols, ((GRID_H - (rows - 1) * GAP) / rows) / 1.22)
			if not best or w > best.w + 0.01 then best = { cols = cols, rows = rows, w = w } end
		end
		local shown = n
		if best.w < CARD_MIN then -- too many to fit at a readable size: biggest grid at CARD_MIN, the last card says "+N"
			local cols = math.max(1, math.floor((gw + GAP) / (CARD_MIN + GAP)))
			local rows = math.max(1, math.floor((GRID_H + GAP) / (CARD_MIN * 1.22 + GAP)))
			shown = math.min(n, cols * rows)
			best = { cols = cols, rows = math.ceil(shown / cols), w = CARD_MIN }
		end
		best.w = math.floor(best.w)
		best.h = math.floor(best.w * 1.22)
		best.shown = shown
		return best
	end
	DRAW.layout = layout

	local function survivors(textMsg)
		local list = {}
		if textMsg == "Draw / No Winner" then return list end -- the server: everyone went out together, nobody left
		local ev2 = RS:FindFirstChild("SpectateFocusEvent")
		local raw = ev2 and ev2:GetAttribute("Alive")
		if type(raw) ~= "string" or raw == "" then raw = DRAW.lastAlive end -- v333: an empty list at the result = use the round's last one
		if type(raw) ~= "string" then return list end
		for _, line in ipairs(string.split(raw, "\n")) do
			local f = string.split(line, "\t")
			local key, nm = f[1], f[2]
			if key and key ~= "" then
				local e = { key = key, name = (nm and nm ~= "") and nm or key }
				if string.sub(key, 1, 1) == "P" then
					local uid = tonumber(string.sub(key, 2))
					local okP, p = pcall(function() return uid and Players:GetPlayerByUserId(uid) end)
					if not okP then p = nil end
					e.userId = uid
					e.me = uid ~= nil and uid == player.UserId
				else
					local bots = Workspace:FindFirstChild("Bots")
					local b = bots and bots:FindFirstChild(string.sub(key, 2))
					if not b then local dm = Workspace:FindFirstChild("Dummies") b = dm and dm:FindFirstChild(string.sub(key, 2)) end
					e.bot = b
				end
				table.insert(list, e)
			end
		end
		table.sort(list, function(a, b) if a.me ~= b.me then return a.me == true end return string.lower(a.name) < string.lower(b.name) end)
		return list
	end
	DRAW.survivors = survivors

	local function botHead(b, parent)
		pcall(function()
			local was = b.Archivable
			b.Archivable = true
			local model = b:Clone()
			b.Archivable = was
			for _, d in model:GetDescendants() do
				if d:IsA("LuaSourceContainer") or d:IsA("Sound") or d:IsA("ParticleEmitter") or d:IsA("BillboardGui") then pcall(function() d:Destroy() end) end
			end
			local vf = new("ViewportFrame", { Name = "BotHead", Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1, Ambient = Color3.fromRGB(200, 200, 200),
				LightColor = Color3.fromRGB(255, 255, 255), LightDirection = Vector3.new(-0.4, -1, -0.6), ZIndex = 6 }, parent)
			model.Parent = vf
			local cam = new("Camera", { FieldOfView = 30 }, vf)
			pcall(function() vf.CurrentCamera = cam end)
			local head = model:FindFirstChild("Head")
			if head and head:IsA("BasePart") then
				local p = head.CFrame.Position
				cam.CFrame = CFrame.lookAt(p + head.CFrame.LookVector * 4.2 + Vector3.new(0, 0.25, 0), p)
			end
		end)
	end

	local function card(e, i, L, x, y, more)
		local c = new("Frame", { Name = "Card" .. i, Position = UDim2.fromOffset(x, y), Size = UDim2.fromOffset(L.w, L.h), BackgroundColor3 = WHITE,
			BorderSizePixel = 0, ZIndex = 4 }, grid)
		corner(c, UDim.new(0, math.floor(L.w * 0.14)))
		border(c, 2.5)
		if more then
			local t = text({ Name = "More", Size = UDim2.fromScale(1, 1), TextSize = math.floor(L.w * 0.3), Text = "+" .. more, ZIndex = 5 }, c)
			t.TextColor3 = INK
			return c
		end
		local d = math.floor(L.w * 0.66)
		local ring = new("Frame", { Name = "Head", AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.new(0.5, 0, 0, math.floor(L.w * 0.1)), Size = UDim2.fromOffset(d, d),
			BackgroundColor3 = HEADBG, BorderSizePixel = 0, ClipsDescendants = true, ZIndex = 5 }, c)
		corner(ring, UDim.new(0.5, 0))
		border(ring, 2)
		if e.userId and e.userId > 0 then
			local im = new("ImageLabel", { Name = "Headshot", Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1, ZIndex = 6,
				Image = "rbxthumb://type=AvatarHeadShot&id=" .. tostring(e.userId) .. "&w=150&h=150" }, ring)
			corner(im, UDim.new(0.5, 0))
		elseif e.bot then
			botHead(e.bot, ring)
		end
		-- the name always fits its card: shrink from the card's size down to 9 px, then cut with "..." (FredokaOne ~0.62 em per letter)
		local ts = math.clamp(math.floor(L.w * 0.15), 10, 16)
		local room = L.w - 10
		local nmText = tostring(e.name)
		local len = math.max(1, utf8.len(nmText) or #nmText)
		local minTs = math.max(9, math.ceil(8 / math.max(0.3, dScale.Scale))) -- never under ~8 px on screen: cut the name instead
		ts = math.max(ts, minTs)
		ts = math.clamp(math.floor(room / (len * 0.62)), minTs, ts)
		local fitN = math.floor(room / (ts * 0.62))
		if len > fitN then
			local cut = utf8.offset(nmText, math.max(1, fitN - 1) + 1) or (#nmText + 1)
			nmText = string.sub(nmText, 1, cut - 1) .. "\u{2026}"
		end
		local nm = text({ Name = "Name", AnchorPoint = Vector2.new(0.5, 1), Position = UDim2.new(0.5, 0, 1, -math.floor(L.w * 0.06)), Size = UDim2.new(1, -8, 0, ts + 6),
			TextSize = ts, Text = nmText, TextTruncate = Enum.TextTruncate.AtEnd, ZIndex = 5 }, c)
		nm:SetAttribute("FullName", tostring(e.name))
		nm.TextColor3 = INK
		if e.me then
			image({ Name = "YouTag", AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.new(0.5, 0, 0, 0), Size = UDim2.fromOffset(38, 18),
				Image = IMG.you, ZIndex = 8 }, c)
		end
		return c
	end

	local function fitDraw(H)
		local cam = Workspace.CurrentCamera
		local vp = cam and cam.ViewportSize or Vector2.new(1280, 720)
		local touch = DP and DP.IsTouch
		if touch == nil then touch = UIS.TouchEnabled and not UIS.KeyboardEnabled end
		local topY = vp.Y * (touch and 0.085 or 0.11) + 26 * (touch and 0.6 or 1) -- the title pill hangs 25 px above the panel
		-- phones get a bigger box than the podium (0.8 at 390 px tall, up to 1.15 on tablets) so names stay readable with many cards
		local s = touch and math.clamp(vp.Y * 0.00205, 0.45, 1.15) or math.clamp(vp.Y * 0.00139, 0.45, 1.6)
		s = math.min(s, (vp.X - 20) / DW, (vp.Y - topY - 8) / H)
		-- v334: the intermission card stays readable: the title pill starts under it (shadow + outline + a gap)
		local bb = V334.bannerBottom()
		DRAW.fitBanner = bb or -1
		if bb then
			local t2 = bb + 10 + 26 * s
			if t2 > topY then
				topY = t2
				s = math.max(0.4, math.min(s, (vp.Y - topY - 8) / H))
			end
		end
		local cx = vp.X / 2
		local cr = chatRect(vp, touch)
		if cr then
			local hw = DW * s / 2
			if cx - hw < cr.x1 + 6 and cx + hw > cr.x0 and topY - 26 * s < cr.y1 and topY + H * s > cr.y0 then
				local x = cr.x1 + 8 + hw
				if x + hw <= vp.X - 10 then cx = x
				else
					s = math.max(0.4, math.min(s, (vp.X - 18 - cr.x1) / DW))
					cx = cr.x1 + 8 + DW * s / 2
				end
			end
		end
		-- Roblox's player list (top-right, ~320 px wide on PC; a button on phones) stays visible: on a narrow PC window where
		-- the box would run under it, the box drops below it (and shrinks if it must) instead of covering the corner
		if not touch and cx + DW * s / 2 > vp.X - 330 then
			local below = 160 + 26 * s
			if topY < below then
				topY = below
				s = math.max(0.4, math.min(s, (vp.Y - topY - 8) / H))
			end
		end
		dScale.Scale = s
		droot.Position = UDim2.fromOffset(math.floor(cx + 0.5), math.floor(topY + 0.5))
		droot:SetAttribute("SOPFit", string.format("%.3f@%d,%d", s, math.floor(cx + 0.5), math.floor(topY + 0.5)))
	end

	function DRAW.show(textMsg, keep)
		for _, ch in grid:GetChildren() do ch:Destroy() end
		local list = keep or survivors(textMsg)
		DRAW.lastMsg, DRAW.lastList = textMsg, list -- v334: a re-fit (the intermission card came / went) rebuilds the same cards
		local n = #list
		dCount.Text = n == 0 and "" or (n == 1 and "1 SURVIVOR" or (n .. " SURVIVORS"))
		-- no list from the server but it said survivors are left (a real draw): say how many, never "everyone went out"
		local real = textMsg ~= "Draw / No Winner"
		empty.Text = "EVERYONE WENT OUT TOGETHER"
		if n == 0 and real then
			empty.Text = "NOBODY WON THIS ROUND"
			if type(alive) == "number" and alive > 0 then dCount.Text = alive == 1 and "1 SURVIVOR" or (alive .. " SURVIVORS") end
		end
		local H
		if n == 0 then
			empty.Visible = true
			grid.Visible = false
			H = HEAD + 44 + FOOT
		else
			empty.Visible = false
			grid.Visible = true
			local L = layout(n)
			local gw = DW - 2 * PADX
			local rowW = L.cols * L.w + (L.cols - 1) * GAP
			local gh = L.rows * L.h + (L.rows - 1) * GAP
			grid.Size = UDim2.fromOffset(gw, gh)
			droot.Size = UDim2.fromOffset(DW, HEAD + gh + FOOT)
			fitDraw(HEAD + gh + FOOT) -- the scale first: the cards size their names for it
			for i = 1, L.shown do
				local r, c = (i - 1) // L.cols, (i - 1) % L.cols
				local inRow = math.min(L.cols, L.shown - r * L.cols) -- the last row is centred too
				local x0 = (gw - (inRow * L.w + (inRow - 1) * GAP)) / 2
				local more = (i == L.shown and L.shown < n) and (n - L.shown + 1) or nil
				pcall(card, list[i], i, L, math.floor(x0 + c * (L.w + GAP)), r * (L.h + GAP), more)
			end
			H = HEAD + gh + FOOT
			DRAW.lastLayout = L
		end
		droot.Size = UDim2.fromOffset(DW, H)
		fitDraw(H)
		root.Visible = false
		droot.Visible = true
		DRAW.count = n
	end
	function DRAW.hide()
		droot.Visible = false
		root.Visible = true
	end
	-- keep the server's last list from the live round (it is up to 0.5 s behind; read at the result, this is the fallback)
	task.spawn(function()
		local ev2 = RS:WaitForChild("SpectateFocusEvent", 30)
		if not ev2 then return end
		ev2:GetAttributeChangedSignal("Alive"):Connect(function()
			local v = ev2:GetAttribute("Alive")
			if type(v) == "string" and v ~= "" then DRAW.lastAlive = v end
		end)
	end)
end

local function hide()
	seq += 1
	V498.want = false
	gui.Enabled = false
	pcall(V334.sync)
end
-- v498 (bug 1): a panel manager that hid this screen while it was up (a cutscene, a menu) turns it back ON when it closes, even
-- if the podium closed in the meantime (that is how last round's ROUND OVER landed on the next round's 3-2-1). Anything that
-- turns it on when the podium itself does not want it up is switched straight back off.
gui:GetPropertyChangedSignal("Enabled"):Connect(function()
	if gui.Enabled and not V498.want then gui.Enabled = false end
end)
closeBtn.MouseButton1Click:Connect(hide)
DRAW.close.MouseButton1Click:Connect(hide) -- v333

-- v334: while the result screen is up the kill feed (RoundUI.KillFeedContainer, top right) is hidden and your YOU tag stays off
-- (attribute SOPResultScreen, read by OwnPillarMarker); both come back the moment it closes (X, 8 s, the next round's 3-2-1)
function V334.sync()
	local up = gui.Enabled == true
	if up == V334.up then return end
	V334.up = up
	pcall(function() player:SetAttribute("SOPResultScreen", up) end)
	if up then
		local ru = pg:FindFirstChild("RoundUI")
		local kf = ru and ru:FindFirstChild("KillFeedContainer")
		if kf and kf.Visible then
			V334.feed = kf
			kf.Visible = false
		end
		pcall(V498.hideSpect)
	else
		if V334.feed then
			local kf = V334.feed
			V334.feed = nil
			pcall(function() kf.Visible = true end)
		end
		if V498.spect then -- v498
			local sp = V498.spect
			V498.spect = nil
			pcall(function() sp.Visible = true end)
		end
	end
end
function V498.hideSpect()
	local hud = pg:FindFirstChild("HUD")
	local icons = hud and hud:FindFirstChild("Icons")
	local sp = icons and icons:FindFirstChild("SpectateIconPanel")
	if sp and sp:IsA("GuiObject") and sp.Visible then
		V498.spect = sp
		sp.Visible = false
	end
end
gui:GetPropertyChangedSignal("Enabled"):Connect(function() pcall(V334.sync) end)
task.spawn(function() -- belt and braces (a RoundUI rebuilt while the screen is up, a missed signal)
	while true do
		task.wait(0.5)
		pcall(V334.sync)
		if V334.up then
			local ru = pg:FindFirstChild("RoundUI")
			local kf = ru and ru:FindFirstChild("KillFeedContainer")
			if kf and kf.Visible then V334.feed = kf kf.Visible = false end
			pcall(V498.hideSpect) -- v498
		end
	end
end)

-- v333: a DRAW gets the DRAW screen at once (no podium, no win screen in front of it), for everyone (also players who came in mid-round)
local lastDrawAt = -100
local function showDraw(msgText)
	if R then
		if R.done then return end
		R.done = true
	elseif os.clock() - lastDrawAt < 5 then
		return
	end
	lastDrawAt = os.clock()
	seq += 1
	local my = seq
	local okD, eD = pcall(DRAW.show, msgText)
	if not okD then warn("[RoundPodium] v333 draw screen: " .. tostring(eD)) pcall(DRAW.hide) return end
	V498.want = true
	gui.Enabled = true
	pcall(V334.sync)
	local hideAt = os.clock() + SHOW_FOR
	task.spawn(function()
		while my == seq and V498.want do -- v498: runs its 8 s even while a cutscene / menu holds the screen off
			if os.clock() >= hideAt then
				if my == seq then V498.want = false gui.Enabled = false end
				break
			end
			-- v334: the intermission card came up (or went) while the DRAW screen is showing: fit the box again, same cards
			local bb = V334.bannerBottom() or -1
			if DRAW.root.Visible and DRAW.fitBanner ~= nil and math.abs(bb - DRAW.fitBanner) > 2 then
				pcall(DRAW.show, DRAW.lastMsg, DRAW.lastList)
			end
			task.wait(0.25)
		end
	end)
end

local function roundOver(result)
	if not R or R.done then return end
	R.done = true
	result.at = os.clock()
	shared.SOP_PodiumAt = os.clock() -- v(Nov 11 polish): tells WinScreenV2 a podium is coming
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
		DRAW.lastAlive = nil -- v333: never show last round's survivors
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
		if string.find(string.upper(t), "DRAW", 1, true) and not string.match(t, "^(.-) won the round!") then
			showDraw(t) -- v333
			return
		end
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
