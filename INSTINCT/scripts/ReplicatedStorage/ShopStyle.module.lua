-- READ-ONLY EXPORT of Survive On Pillars (SOP Test) live v635, 2026-11-02.
-- Instance: ReplicatedStorage.ShopStyle (ModuleScript). Editing this file changes nothing in the game.
-- Owner names, user ids and redeem codes are redacted; everything else is the real source.

-- ShopStyle (Tab, overnight GUI lane, Nov 2 2026 / SOP Test v598+): the Shop GUI's design language for every OTHER menu.
-- Owner, Nov 1 2026 10:56 PM: "for every main gui ... revamp it to make look good use the same design color scheme and methods
-- from Shop GUI keep the shop GUI the same and improve the others".
-- The Shop (StarterGui.ShopGui, byte-identical, never edited) is the reference: white panel + 5 px ink outline + hard drop,
-- saturated 3-stop gradient cards with gloss / bottom shade / shine sweep, white FredokaOne with thick ink outlines + a hard
-- drop copy, the pink X, green pill buttons, pop-in (0.8 -> 1 Back 0.15 s) / pop-out (0.85 Quad In 0.12 s), hover 1.04 + gold ring.
-- ReplicatedStorage.SopUI already builds every menu from those same parts (it was extracted from the Shop on Oct 10); on
-- Oct 22 a "DarkSkin" LocalScript per menu repainted them dark. This module is what those scripts run now ("ShopSkin"):
-- the menus keep the Shop's white + colour look and get a few Shop-consistency fixes on top. LOOK ONLY: it never touches a
-- remote, a value, a price, the odds, a button's wiring or a view's data flow.
-- The Shop's tiled icon pattern stays Shop-only (owner rule, Oct 14 2026: "the icon pattern is ONLY for the Shop").
-- ROLLBACK: put the DarkSkin sources back (ServerStorage.SOPovnB_Removed_gui) or disable the ShopSkin scripts.
local Players = game:GetService("Players")
local TextService = game:GetService("TextService")

local S = {}
local rgb = Color3.fromRGB
local function hex(s) return Color3.fromHex(s) end
S.hex = hex
S.FONT = Enum.Font.FredokaOne
S.INK = rgb(21, 19, 31)          -- #15131F outlines / text strokes
S.NAVY = rgb(27, 31, 59)         -- #1B1F3B numbers on white
S.WHITE = Color3.new(1, 1, 1)
S.GOLD = hex("FFE23A")           -- hover ring / NEW! tag
S.LIME = hex("B6FF6A")           -- ACTIVE / owned
S.BOX_TOP, S.BOX_BOTTOM = S.WHITE, hex("F3F5FA") -- the balance boxes' white face
S.MUTED = hex("6B7090")          -- secondary text on white
S.DROP = rgb(10, 10, 25)
-- 3-stop card gradients (top, 55 %, bottom), straight from ShopView's PASS_LOOK / TILE_LOOK (+ SopUI's extra colours)
S.PAL = {
	gold = { "FFD43B", "FFAE1F", "FF8A0A" }, green = { "A8F04A", "5FD23A", "2FB53A" }, red = { "FF8A78", "F2423C", "C8172E" },
	purple = { "D98CFF", "A95CF5", "8240E8" }, blue = { "8FD3FF", "4FAAF8", "3386D3" }, mint = { "65D07B", "3FC45A", "37AC4F" },
	sky = { "85C9FF", "67BBFF", "5BA5E0" }, pink = { "FFA3D2", "FF6FB5", "E2408F" }, orange = { "FFC56B", "FF9A2E", "F0700F" },
	grey = { "F4F6FB", "DCE1EC", "B9C0D0" }, teal = { "7FF0E0", "2FD4C0", "16A99A" }, lime = { "D8FF6A", "8EE83A", "4DC22B" },
	codes = { "A8A0FF", "7F6BFF", "6248F0" }, pill = { "9CF04A", "62D424", "3FB514" },
}
-- the game's rarity colours (the Roll odds chips / reel tiles / Index use these; unchanged)
S.RARITY_PAL = { COMMON = "grey", RARE = "blue", EPIC = "purple", LEGENDARY = "gold", MYTHICAL = "pink", CELESTIAL = "teal", SECRET = "purple" }
S.MOTION = { open = 0.15, openFrom = 0.8, close = 0.12, closeTo = 0.85, hover = 0.16, hoverScale = 1.04, press = 0.95, cascadeStep = 0.025 }
S.PATTERN = false -- Shop-only (see the header)

function S.seq(t)
	return ColorSequence.new({ ColorSequenceKeypoint.new(0, hex(t[1])), ColorSequenceKeypoint.new(0.55, hex(t[2])), ColorSequenceKeypoint.new(1, hex(t[3])) })
end
function S.boxSeq() return ColorSequence.new(S.BOX_TOP, S.BOX_BOTTOM) end
local function lum(c) return 0.299 * c.R + 0.587 * c.G + 0.114 * c.B end
local function sat(c) return math.max(c.R, c.G, c.B) - math.min(c.R, c.G, c.B) end
S.lum, S.sat = lum, sat

local function absRect(o)
	local ok, p, s = pcall(function() return o.AbsolutePosition, o.AbsoluteSize end)
	if not ok or not p or not s then return nil end
	return p.X, p.Y, s.X, s.Y
end
local function overlap(a, b)
	return a[1] < b[1] + b[3] and b[1] < a[1] + a[3] and a[2] < b[2] + b[4] and b[2] < a[2] + a[4]
end
local function visibleIn(o, top)
	local x = o
	while x and x ~= top do
		if x:IsA("GuiObject") and not x.Visible then return false end
		x = x.Parent
	end
	return true
end

-- The panel title ("Daily Rewards!", "Free Rolls!") hangs over the panel's top edge like the Shop's; on short phone panels a
-- section header placed at the very top ("This Week!", "Do these, get rolls!") sat right under the big title. The dark skin
-- hid that by accident (dark ink on dark); on the Shop's white it shows as a ghost behind the title. Any header whose text
-- runs under the title (or the title icon) is hidden; it comes back on a screen where it is clear.
function S.fixHeadersUnderTitle(gui, main)
	local pop = main:FindFirstChild("Pop") or main
	local title = pop:FindFirstChild("Title")
	if not (title and title:IsA("TextLabel")) then return end
	local icon = pop:FindFirstChild("TitleIcon")
	local hidden = {}
	local function check()
		if not gui.Enabled then return end
		local tx, ty, tw_, th = absRect(title)
		if not tx or th <= 0 then return end
		-- the title's ink is narrower than its box: measure the text and scale to the screen size of the box
		local k = th / math.max(1, title.Size.Y.Offset)
		local inkW = TextService:GetTextSize(title.Text, title.TextSize, title.Font, Vector2.new(4000, 400)).X * k
		local rects = { { tx, ty, inkW, th * 0.86 } }
		if icon then local ix, iy, iw, ih = absRect(icon) if ix then table.insert(rects, { ix, iy, iw, ih }) end end
		for _, d in ipairs(main:GetDescendants()) do
			if d.Name == "HeaderText" and d:IsA("TextLabel") then
				local slot = d.Parent and d.Parent.Parent
				if slot and slot.Name == "Header" then
					local was = hidden[slot]
					if was then slot.Visible = true end
					local hx, hy, hw, hh = absRect(d)
					-- gui2: with a ribbon behind the words, the ribbon is what must stay clear of the big title
					local rb = d.Parent and d.Parent:FindFirstChild(d.Name .. "_Ribbon")
					if rb then
						local rx, ry, rw, rh = absRect(rb)
						if rx and rw > 0 then hx, hy, hw, hh = rx - 2, ry - 2, rw + 4, rh + 4 end
					end
					local clash = false
					if hx and hw > 0 then
						for _, r in ipairs(rects) do if overlap(r, { hx, hy, hw, hh }) then clash = true break end end
					end
					if clash then slot.Visible = false hidden[slot] = true elseif was then hidden[slot] = nil end
				end
			end
		end
	end
	local pending = false
	local function soon()
		if pending then return end
		pending = true
		task.delay(0.3, function() pending = false check() end) -- after the 0.15 s pop-in has settled
	end
	gui:GetPropertyChangedSignal("Enabled"):Connect(soon)
	main:GetPropertyChangedSignal("AbsoluteSize"):Connect(soon)
	title:GetPropertyChangedSignal("Text"):Connect(soon)
	soon()
end

-- Quests drawer: its cream "paper" rolls become the Shop's white box face (ink outline kept; the gold roll-end caps stay as trim).
function S.whitePaper(gui)
	local function one(o)
		if not (o:IsA("Frame") or o:IsA("ImageLabel")) then return end
		if o.Name == "TabFace" or (o.Name == "Face" and o.Parent and (o.Parent.Name == "TopRoll" or o.Parent.Name == "BottomRoll")) or o.Name == "Paper" then
			for _, g in ipairs(o:GetChildren()) do
				if g:IsA("UIGradient") then
					local warm = true
					for _, kp in ipairs(g.Color.Keypoints) do if lum(kp.Value) < 0.7 then warm = false end end
					if warm then g.Color = S.boxSeq() end
				end
			end
			for _, c in ipairs(o:GetChildren()) do if c:IsA("UIStroke") then c.Color = S.INK end end
		end
	end
	for _, d in ipairs(gui:GetDescendants()) do one(d) end
	gui.DescendantAdded:Connect(function(d) task.defer(function() if d.Parent then one(d) end end) end)
end

-- ===================== round 2 (gui2 lane, Nov 2 2026 ~06:00 UTC): real Shop elements on top of the white =====================
-- Shared helpers (lane gui2b may READ/call these; it never edits this module):
--   S.lightTracks(root)          every progress-bar track that SopUI builds dark (#2A2747) becomes the Shop's light box track
--   S.ribbon(label, pal, o)      a coloured gradient pill behind a header text (Shop card language: 3-stop gradient, ink stroke,
--                                gloss lip, hard drop); the text turns white with an ink outline
--   S.ribbonHeaders(root, pal)   every SopUI section header ("This Week!", "Your Profile!" ...) becomes a ribbon
--   S.cardFace(frame, pal, o)    paint any Frame as a Shop card face (gradient + ink stroke + gloss + bottom shade)
--   S.rays(parent, o)            the Shop's spinning sunburst rays (ART.rays_card) inside a card, behind its content
S.ART = { rays_card = "rbxassetid://113918428317679", rays_hero = "rbxassetid://79184445564938", softglow = "rbxassetid://92572439839617",
	sparkle = "rbxassetid://112381050041303" }
S.TRACK_DARK = rgb(42, 39, 71) -- #2A2747, SopUI ctx.bar's dark track
S.TRACK = { "FFFFFF", "EEF1F8", "DCE1EC" } -- the light track (balance-box white -> soft grey)
local RunService = game:GetService("RunService")
local function reduced()
	local lp = Players.LocalPlayer
	if lp and lp:GetAttribute("ReducedMotion") then return true end
	local ok, ugs = pcall(function() return UserSettings():GetService("UserGameSettings") end)
	if ok and ugs then
		local ok2, rm = pcall(function() return ugs.ReducedMotion end)
		if ok2 and rm then return true end
	end
	return false
end
S.reduced = reduced
local function close(a, b) return math.abs(a.R - b.R) + math.abs(a.G - b.G) + math.abs(a.B - b.B) < 0.06 end
local function child(o, cls, name)
	for _, c in ipairs(o:GetChildren()) do if c:IsA(cls) and (not name or c.Name == name) then return c end end
end
local function mk(cls, props, parent)
	local o = Instance.new(cls)
	for k, v in pairs(props) do o[k] = v end
	o.Parent = parent
	return o
end
S.mk = mk

function S.cardFace(f, pal, o)
	o = o or {}
	local t = type(pal) == "table" and pal or S.PAL[pal] or S.PAL.blue
	f.BackgroundColor3 = S.WHITE
	f.BackgroundTransparency = 0
	local g = child(f, "UIGradient")
	if not g then g = mk("UIGradient", { Rotation = 90 }, f) end
	g.Rotation = o.rotation or 90
	g.Color = S.seq(t)
	g.Transparency = NumberSequence.new(0)
	local st = child(f, "UIStroke")
	if not st then st = mk("UIStroke", { ApplyStrokeMode = Enum.ApplyStrokeMode.Border }, f) end
	st.Color = S.INK
	st.Thickness = o.stroke or st.Thickness
	if st.Thickness < 2 then st.Thickness = 3 end
	st.Transparency = 0
	if o.gloss ~= false and not f:FindFirstChild("SkinGloss") then
		local gl = mk("Frame", { Name = "SkinGloss", BackgroundColor3 = S.WHITE, BorderSizePixel = 0, Size = UDim2.new(1, 0, 0.5, 0),
			BackgroundTransparency = 0, ZIndex = f.ZIndex, Active = false }, f)
		local c0 = child(f, "UICorner")
		if c0 then mk("UICorner", { CornerRadius = c0.CornerRadius }, gl) end
		mk("UIGradient", { Rotation = 90, Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.55), NumberSequenceKeypoint.new(0.5, 0.8),
			NumberSequenceKeypoint.new(1, 1) }) }, gl)
	end
	return g
end

-- spinning sunburst rays (Shop: ART.rays_card, ~26 % alpha, 9 s a turn) behind a card's content
local raysAlive = setmetatable({}, { __mode = "k" })
local raysConn
function S.rays(parent, o)
	o = o or {}
	local r = parent:FindFirstChild(o.name or "SkinRays")
	if r then return r end
	local sz = o.size or 1.6
	r = mk("ImageLabel", { Name = o.name or "SkinRays", BackgroundTransparency = 1, Image = o.image or S.ART.rays_card, AnchorPoint = Vector2.new(0.5, 0.5),
		Position = o.position or UDim2.fromScale(0.5, 0.5), Size = UDim2.fromScale(sz, sz), ImageTransparency = o.alpha or 0.72,
		ImageColor3 = o.color or S.WHITE, ZIndex = o.z or parent.ZIndex, ScaleType = Enum.ScaleType.Fit }, parent)
	local ar = mk("UIAspectRatioConstraint", { AspectRatio = 1, DominantAxis = o.axis or Enum.DominantAxis.Width }, r)
	raysAlive[r] = o.speed or 40
	if not raysConn then
		raysConn = RunService.Heartbeat:Connect(function(dt)
			if reduced() then return end -- the player's Reduce Motion, read live (it can change while a menu is open)
			for img, spd in pairs(raysAlive) do
				if img.Parent then img.Rotation = (img.Rotation + spd * dt) % 360 else raysAlive[img] = nil end
			end
		end)
	end
	return r
end

-- the Shop's shine sweep (a soft white band crossing a card now and then); one shared loop, staggered, off with ReducedMotion
local TweenService = game:GetService("TweenService")
local shines = setmetatable({}, { __mode = "k" })
local shineLoop = false
function S.shine(face, o)
	o = o or {}
	if face:FindFirstChild("SkinShine") then return end
	local sh = mk("Frame", { Name = "SkinShine", BackgroundColor3 = S.WHITE, BackgroundTransparency = 0, BorderSizePixel = 0,
		Size = UDim2.fromScale(1, 1), ZIndex = o.z or (face.ZIndex + 2), Active = false }, face)
	local c0 = child(face, "UICorner")
	if c0 then mk("UICorner", { CornerRadius = c0.CornerRadius }, sh) end
	local g = mk("UIGradient", { Rotation = 20, Offset = Vector2.new(-1.4, 0), Transparency = NumberSequence.new({
		NumberSequenceKeypoint.new(0, 1), NumberSequenceKeypoint.new(0.42, 1), NumberSequenceKeypoint.new(0.5, o.alpha or 0.55),
		NumberSequenceKeypoint.new(0.58, 1), NumberSequenceKeypoint.new(1, 1) }) }, sh)
	shines[g] = (o.phase or math.random()) * 4
	if not shineLoop then
		shineLoop = true
		task.spawn(function()
			local t = 0
			while true do
				task.wait(0.5)
				t += 0.5
				for gr, ph in pairs(shines) do
					if not gr.Parent then
						shines[gr] = nil
					elseif (t + ph) % 4.5 < 0.5 and not reduced() then
						gr.Offset = Vector2.new(-1.4, 0)
						TweenService:Create(gr, TweenInfo.new(0.7, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), { Offset = Vector2.new(1.4, 0) }):Play()
					end
				end
			end
		end)
	end
	return sh
end

-- a light track for every dark SopUI progress bar (XP, pity, streak, quest, steps): white box face + ink outline, the fill keeps
-- its own gold / pink / lime gradient, the white numbers keep their ink outline. Re-applied if a view repaints the track.
local tracked = setmetatable({}, { __mode = "k" })
local function lightOne(o)
	if tracked[o] or not o:IsA("Frame") then return end
	if not close(o.BackgroundColor3, S.TRACK_DARK) then return end
	if not (o:FindFirstChild("Fill") or o:FindFirstChildWhichIsA("UIStroke")) then return end
	tracked[o] = true
	local function paint()
		o.BackgroundColor3 = S.WHITE
		local g = o:FindFirstChild("SkinTrack")
		if not g then
			g = mk("UIGradient", { Name = "SkinTrack", Rotation = 90 }, o)
		end
		g.Color = S.seq(S.TRACK)
		for _, c in ipairs(o:GetChildren()) do
			if c:IsA("UIGradient") and c ~= g then c.Enabled = false end
		end
	end
	paint()
	o:GetPropertyChangedSignal("BackgroundColor3"):Connect(function()
		if close(o.BackgroundColor3, S.TRACK_DARK) then task.defer(paint) end
	end)
end
function S.lightTracks(root)
	for _, d in ipairs(root:GetDescendants()) do lightOne(d) end
	root.DescendantAdded:Connect(function(d) task.defer(function() if d.Parent then lightOne(d) end end) end)
end

-- a header text gets a ribbon: a gradient pill (holder > Drop + Face) placed behind the text's ink, kept in place when the view
-- moves / resizes / re-texts the label. Text: white + ink outline (the Shop's card titles).
local function textWidth(l)
	local ok, v = pcall(function() return TextService:GetTextSize(l.Text, l.TextSize, l.Font, Vector2.new(4000, 400)).X end)
	if ok and v and v > 0 then return v end
	return #l.Text * l.TextSize * 0.55
end
function S.ribbon(l, pal, o)
	o = o or {}
	if not (l and l:IsA("TextLabel")) then return end
	local par = l.Parent
	if not par or par:FindFirstChild(l.Name .. "_Ribbon") then return end
	local drop = par:FindFirstChild(l.Name .. "Drop")
	local z = l.ZIndex
	if drop and drop:IsA("GuiObject") then z = math.min(z, drop.ZIndex) end
	local holder = mk("Frame", { Name = l.Name .. "_Ribbon", BackgroundTransparency = 1, AnchorPoint = Vector2.new(0.5, 0.5), ZIndex = z - 1, Active = false }, par)
	local rd = mk("Frame", { Name = "Drop", BackgroundColor3 = S.DROP, BackgroundTransparency = 0.55, Size = UDim2.fromScale(1, 1),
		Position = UDim2.fromOffset(0, o.drop or 3), ZIndex = 1, BorderSizePixel = 0 }, holder)
	mk("UICorner", { CornerRadius = UDim.new(0.5, 0) }, rd)
	local face = mk("Frame", { Name = "Face", BackgroundColor3 = S.WHITE, Size = UDim2.fromScale(1, 1), ZIndex = 2, BorderSizePixel = 0 }, holder)
	mk("UICorner", { CornerRadius = UDim.new(0.5, 0) }, face)
	mk("UIStroke", { Color = S.INK, Thickness = o.stroke or 3, ApplyStrokeMode = Enum.ApplyStrokeMode.Border }, face)
	S.cardFace(face, pal, { stroke = o.stroke or 3 })
	local gl = face:FindFirstChild("SkinGloss")
	if gl then gl.ZIndex = 3 end
	S.shine(face, { z = 4 })
	-- text: white with an ink outline
	l.TextColor3 = S.WHITE
	for _, g in ipairs(l:GetChildren()) do
		if g:IsA("UIGradient") then
			g.Color = ColorSequence.new({ ColorSequenceKeypoint.new(0, S.WHITE), ColorSequenceKeypoint.new(0.42, S.WHITE),
				ColorSequenceKeypoint.new(0.5, hex("FFF3A6")), ColorSequenceKeypoint.new(0.58, S.WHITE), ColorSequenceKeypoint.new(1, S.WHITE) })
		end
	end
	if not l:FindFirstChildWhichIsA("UIStroke") then
		mk("UIStroke", { Color = S.INK, Thickness = math.max(2, math.floor(l.TextSize / 9)), LineJoinMode = Enum.LineJoinMode.Round }, l)
	end
	local padX = o.padX or math.max(10, math.floor(l.TextSize * 0.55))
	local function place()
		local tw = textWidth(l)
		local p, s, a = l.Position, l.Size, l.AnchorPoint
		local cxS, cxO = p.X.Scale + s.X.Scale * (0.5 - a.X), p.X.Offset + s.X.Offset * (0.5 - a.X)
		if l.TextXAlignment == Enum.TextXAlignment.Left then
			cxS, cxO = p.X.Scale - s.X.Scale * a.X, p.X.Offset - s.X.Offset * a.X + tw / 2
		elseif l.TextXAlignment == Enum.TextXAlignment.Right then
			cxS, cxO = p.X.Scale + s.X.Scale * (1 - a.X), p.X.Offset + s.X.Offset * (1 - a.X) - tw / 2
		end
		local cyS, cyO = p.Y.Scale + s.Y.Scale * (0.5 - a.Y), p.Y.Offset + s.Y.Offset * (0.5 - a.Y)
		local h = o.height or math.floor(l.TextSize * 1.3 + 6)
		holder.Position = UDim2.new(cxS, cxO + (o.dx or 0), cyS, cyO + (o.dy or 0))
		holder.Size = UDim2.fromOffset(math.floor(tw + 2 * padX), h)
		holder.Visible = l.Visible and l.Text ~= ""
	end
	place()
	for _, prop in ipairs({ "Text", "TextSize", "Position", "Size", "AnchorPoint", "Visible" }) do
		l:GetPropertyChangedSignal(prop):Connect(place)
	end
	return holder
end

-- every SopUI section header (Header > In > HeaderText) becomes a ribbon
local HEADER_PALS = { "pink", "blue", "orange", "green", "purple" }
function S.ribbonHeaders(root, pal)
	local n = 0
	local function one(d)
		if d.Name == "HeaderText" and d:IsA("TextLabel") and d.Parent and d.Parent.Name == "In" then
			n += 1
			S.ribbon(d, pal or HEADER_PALS[(n - 1) % #HEADER_PALS + 1], { stroke = 4, drop = 4 })
		end
	end
	for _, d in ipairs(root:GetDescendants()) do one(d) end
	root.DescendantAdded:Connect(function(d) task.defer(function() if d.Parent then one(d) end end) end)
end

S.PAL.slate = { "C9D0DE", "A9B2C6", "8E98AE" } -- Common ribbons (the grey card is too pale behind white text)
local RIBBON_RARITY = { COMMON = "slate", RARE = "blue", EPIC = "purple", LEGENDARY = "gold", MYTHICAL = "pink", MYTHIC = "pink",
	CELESTIAL = "teal", SECRET = "red", STARTER = "slate" }
S.RIBBON_RARITY = RIBBON_RARITY

-- rarity group headers ("Common! 2/3", "Rare (4)") -> rarity ribbons
function S.groupRibbons(root)
	local function one(d)
		if d.Name == "GroupText" and d:IsA("TextLabel") and d.Parent then
			local key = string.match(d.Parent.Name, "^Group_(.+)$") or string.match(d.Parent.Name, "^ItemGroup_(.+)$")
			if key then S.ribbon(d, RIBBON_RARITY[string.upper(key)] or "blue", { stroke = 3, drop = 3, padX = 12 }) end
		end
	end
	for _, d in ipairs(root:GetDescendants()) do one(d) end
	root.DescendantAdded:Connect(function(d) task.defer(function() if d.Parent then one(d) end end) end)
end

-- ===== per-menu passes (gui2 owns RollUI, IndexGUI, DailyRewardsGUI, BrainrotUI) =====
S.PER = {}
S.PER.RollUI = function(gui, main)
	S.lightTracks(main)
	local function rib(nm, pal)
		local l = main:FindFirstChild(nm, true)
		if l then S.ribbon(l, pal, { stroke = 3, drop = 2, padX = 10 }) end
	end
	rib("LegendaryPityLabel", "gold")
	rib("MythicPityLabel", "pink")
	rib("PityTitle", "purple")
	rib("OddsTitle", "purple")
	-- the reel window: the dark navy glass becomes the Shop hero's bright blue with slow white rays behind the tiles
	local reel = main:FindFirstChild("Reel", true)
	if reel and reel:IsA("Frame") then
		local g = child(reel, "UIGradient")
		if g then
			g.Rotation = 0
			g.Color = ColorSequence.new({ ColorSequenceKeypoint.new(0, hex("1B5FD8")), ColorSequenceKeypoint.new(0.5, hex("2CA6F6")),
				ColorSequenceKeypoint.new(1, hex("1B5FD8")) })
		end
		for _, side in ipairs({ "FadeL", "FadeR" }) do
			local f = reel:FindFirstChild(side)
			if f then f.BackgroundColor3 = hex("1B5FD8") end
		end
		local strip = reel:FindFirstChild("Strip")
		S.rays(reel, { name = "SkinReelRays", image = S.ART.rays_hero, size = 1.25, alpha = 0.78, z = strip and math.max(1, strip.ZIndex - 1) or 7, speed = 12 })
	end

	-- the machine: a big Shop card (indigo "codes" gradient, ink outline, hard drop, gloss, spinning rays) framing the gold bezel
	local bez = main:FindFirstChild("ReelBezel", true)
	if bez and bez.Parent and not bez.Parent:FindFirstChild("SkinMachine") then
		local par, M = bez.Parent, 12
		local holder = mk("Frame", { Name = "SkinMachine", BackgroundTransparency = 1, ZIndex = 4, Active = false }, par)
		local md = mk("Frame", { Name = "Drop", BackgroundColor3 = S.DROP, BackgroundTransparency = 0.6, BorderSizePixel = 0,
			Size = UDim2.fromScale(1, 1), Position = UDim2.fromOffset(0, 6), ZIndex = 1 }, holder)
		mk("UICorner", { CornerRadius = UDim.new(0, 38) }, md)
		local face = mk("Frame", { Name = "Face", BackgroundColor3 = S.WHITE, BorderSizePixel = 0, Size = UDim2.fromScale(1, 1), ZIndex = 2,
			ClipsDescendants = true }, holder)
		mk("UICorner", { CornerRadius = UDim.new(0, 38) }, face)
		mk("UIStroke", { Color = S.INK, Thickness = 5, ApplyStrokeMode = Enum.ApplyStrokeMode.Border }, face)
		S.cardFace(face, "codes", { stroke = 5 })
		local gl = face:FindFirstChild("SkinGloss") if gl then gl.ZIndex = 4 end
		S.rays(face, { name = "Rays", image = S.ART.rays_card, size = 1.15, alpha = 0.7, z = 3, speed = 14 })
		S.shine(face, { z = 5, alpha = 0.7 })
		local function sync()
			local p, s = bez.Position, bez.Size
			holder.AnchorPoint = bez.AnchorPoint
			holder.Position = UDim2.new(p.X.Scale, p.X.Offset - M * (1 - 2 * bez.AnchorPoint.X), p.Y.Scale, p.Y.Offset - M * (1 - 2 * bez.AnchorPoint.Y))
			holder.Size = UDim2.new(s.X.Scale, s.X.Offset + 2 * M, s.Y.Scale, s.Y.Offset + 2 * M)
			holder.Visible = bez.Visible
		end
		sync()
		for _, prop in ipairs({ "Position", "Size", "AnchorPoint", "Visible" }) do bez:GetPropertyChangedSignal(prop):Connect(sync) end
	end
	-- the result box: a light sky gradient card (rarity-coloured result text keeps its ink outline)
	local rp = main:FindFirstChild("ResultPlate", true)
	if rp and rp:IsA("Frame") then S.cardFace(rp, { "F2FAFF", "D6EEFF", "B8E0FF" }, { stroke = 4 }) end
end
S.PER.IndexGUI = function(gui, main)
	S.lightTracks(main)
	S.ribbonHeaders(main, "blue")
	S.groupRibbons(main)
end
S.PER.DailyRewardsGUI = function(gui, main)
	S.lightTracks(main)
	S.ribbonHeaders(main, "orange")
end
S.PER.BrainrotUI = function(gui, main)
	S.lightTracks(main)
	S.ribbonHeaders(main, "green")
end

-- entry point for the per-menu ShopSkin LocalScripts
function S.skin(gui)
	if not gui:IsA("ScreenGui") then return end
	local done = setmetatable({}, { __mode = "k" })
	local function try(main)
		if not (main and main.Parent == gui) or done[main] then return end
		if main.Name == "Main" then
			done[main] = true
			S.fixHeadersUnderTitle(gui, main)
			local per = S.PER and S.PER[gui.Name]
			if per then
				local ok, err = pcall(per, gui, main)
				if not ok then warn("[ShopStyle] " .. gui.Name .. ": " .. tostring(err)) end
			end
		elseif main.Name == "Container" then
			done[main] = true
		end
	end
	gui.ChildAdded:Connect(function(c) if c.Name == "Main" or c.Name == "Container" then task.defer(try, c) end end)
	for _, n in ipairs({ "Main", "Container" }) do
		local m0 = gui:FindFirstChild(n)
		if m0 then task.defer(try, m0) end
	end
	if gui.Name == "QuestsGUI" then S.whitePaper(gui) end
end

return S
