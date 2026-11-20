-- SOPLoadingScreenNov12 (assistant GUI-E, Nov 12 2026 overnight, SOP Test): the loading screen, reworked as a short "cast arrives" intro.
-- Owner brief, Nov 11 10:24 PM: "Revamp the loading screen into something more creative and cinematic, with a strong first impression of
-- SOP ... Keep the visual language tied to the blessing avatars and items ... introduce the game's personality, transition cleanly into
-- play and stay readable on every screen. Don't add a long unskippable movie or fake progress ... Handle slow loading, failed assets
-- and cleanup properly. Test first join and repeat joins." ZERO new uploads: drawn from UI shapes + images ALREADY in the place
-- (the 17 approved blessing portraits the Index uses, the 2 approved loading backdrops).
-- THE SHOT (about 3.6 s on a first join, never forced longer than the game needs + that, skippable after 1 s):
--  0.0 s  sky + sun + the approved backdrop (only once it has really loaded) behind five pearl pillars rising out of the sea
--  0.45 s the SURVIVE ON / PILLARS logo slams in (squash, a white shock ring, a tiny shake)
--  0.9 s  five blessing avatars (Kangaroo, Hot Potato, Builderman, Tank, Flash) drop onto the pillar tops one by one, squash on landing
--  then   one avatar at a time hops and the card names it with its real blessing line (BlessingCatalog text, copied: ReplicatedFirst
--         runs before ReplicatedStorage exists); on a slow load the game's idea plays: a shockwave knocks one avatar off its pillar
--         into the sea (splash), it bobs back up a moment later. "Only the water can knock you out."
--  out    the sea rises over the screen and drains away into the game (0.65 s).
-- PROGRESS IS REAL: half "game loaded", half the ContentProvider download queue; the bar never moves backwards and never runs ahead
--   of that reading (no time-based creep like the old screen); the line under it says the real stage (joining / N assets left / ready).
-- SLOW / FAILED: PLAY NOW appears at 8 s with "the rest loads while you play"; hard cap 12 s (same as before). Every image is
--   preloaded and only shown once its fetch succeeded: a failed portrait leaves its pillar empty, a failed backdrop leaves the drawn
--   sky; everything is pcall'd, a script error ends the screen at once; a failsafe destroys it after the cap.
-- REPEAT JOIN: a returning player (RoundsPlayed or GameTime > 0 once their data arrives) gets the short cut: the cast lands together
--   and the screen leaves as soon as the game is ready (min 1 s). No DataStore change: it only READS attributes the server already sets.
-- CONTRACT KEPT: the ScreenGui is still named SOPLoadingScreen; LocalPlayer attributes SOPLoading (true while shown) and
--   SOPLoadingDone (true when gone) exactly as before (StarterPickClient waits for SOPLoadingDone).
-- SWITCH: ReplicatedFirst.LoadingNov12 (BoolValue; in ReplicatedFirst because ReplicatedStorage has not arrived yet when this runs).
--   true = this screen, and SOPLoadingScreen (v842 + art) returns at its top; false / missing = the old screen exactly.
local RF = script.Parent
do
	local sw = RF:FindFirstChild("LoadingNov12") or RF:WaitForChild("LoadingNov12", 2)
	if not (sw and sw:IsA("BoolValue") and sw.Value == true) then return end
end
pcall(function() game:GetService("ReplicatedFirst"):RemoveDefaultLoadingScreen() end)

local MIN_FIRST, MIN_REPEAT = 2.0, 1.0 -- seconds on screen at least
local INTRO_FIRST, INTRO_REPEAT = 3.6, 1.2 -- the intro beat a ready game still waits for (first join / returning)
local SKIP_AT = 1.0     -- the SKIP button works from here
local SLOW_AT = 8       -- "PLAY NOW" + the slow-load line
local MAX_TIME = 12     -- hard cap, as before
local WIPE_UP, WIPE_OUT = 0.3, 0.35

local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local okCP, ContentProvider = pcall(function() return game:GetService("ContentProvider") end)
if not okCP then ContentProvider = nil end
local player = Players.LocalPlayer
if not player then return end
local pg = player:WaitForChild("PlayerGui", 10)
if not pg then return end
for _, v in ipairs(pg:GetChildren()) do if v.Name == "SOPLoadingScreen" then v:Destroy() end end

local FONT = Enum.Font.FredokaOne
local function hex(s) return Color3.fromHex(s) end
local WHITE = Color3.new(1, 1, 1)
local NAVY, SLATE, GOLD, GOLDL, ORANGE, SKY = hex("1E2A4A"), hex("5A6785"), hex("F5B73B"), hex("FFD67A"), hex("F08A24"), hex("4DA3FF")
local ART_IDS = { "rbxassetid://93310844741902", "rbxassetid://86199522501892" }
-- the cast: approved blessing portraits (same ids as StarterGui.IndexGUI.IndexView BL_ART) + the BlessingCatalog line
local CAST = {
	{ "Kangaroo", "rbxassetid://105227867047922", "COMMON", "Jump super high and stomp where you land" },
	{ "Hot Potato", "rbxassetid://88392394927831", "RARE", "Throw a ticking bomb at a nearby player" },
	{ "Builderman", "rbxassetid://80337170892137", "EPIC", "Build a bridge to the pillar you look at" },
	{ "Tank", "rbxassetid://138243221736016", "COMMON", "Belly flop across the gap and knock players back" },
	{ "Flash", "rbxassetid://97114264630066", "COMMON", "Dash across gaps in a flash" },
}
local RAR = { COMMON = hex("3FC45A"), RARE = hex("3D8BFF"), EPIC = hex("A259FF"), LEGENDARY = hex("FFB300"), MYTHICAL = hex("FF4D6D"), CELESTIAL = hex("36D6E7") }
local PIL = { -- x (fraction of width), height (fraction of screen height above the waterline), bob phase
	{ 0.12, 0.17, 0.0 }, { 0.31, 0.23, 1.3 }, { 0.5, 0.27, 2.1 }, { 0.69, 0.21, 0.7 }, { 0.88, 0.16, 1.8 },
}
local LINES = {
	"Knock rivals off their pillars. Only the water can knock you out!",
	"Every round you get a blessing with its own ability.",
	"Grab items as they spawn and use them fast.",
}

-- TEST HOOKS (SOP Test place only; read from attributes a test build puts on ReplicatedFirst.LoadingNov12; a clean build has none):
--   TestForceFirst = treat the test account as a first-time player; TestSimSmall = on a window under 500 px tall, pretend a slow
--   load (not ready before 9 s) and a failed portrait + backdrop (an id that cannot load), to check those paths in the real client.
local TEST_FIRST, TEST_SIM = false, false
pcall(function()
	if game.PlaceId ~= 0 --[[ID]] then return end
	local sw = RF:FindFirstChild("LoadingNov12")
	if not sw then return end
	if os.time() > (tonumber(sw:GetAttribute("TestUntil")) or 0) then return end -- test attributes expire (other helpers test too)
	local v = workspace.CurrentCamera and workspace.CurrentCamera.ViewportSize
	TEST_FIRST = sw:GetAttribute("TestForceFirst") == true and v ~= nil and v.Y >= 690 and v.Y <= 740 -- (a 720p test window only: other sizes test the real repeat-join path)
	TEST_SIM = sw:GetAttribute("TestSimSmall") == true and v ~= nil and v.Y > 10 and v.Y < 500
	if TEST_SIM then CAST[2][2] = "rbxassetid://1" ART_IDS[1] = "rbxassetid://1" end
end)

local gui, conn
local finished, destroyed = false, false
local P = { pillars = {}, cast = {}, drops = {}, waves = {} }
local art = { imgs = {}, ok = {}, ready = false, on = false, a = 0, t = 0 }
local castOk = {} -- [i] = true once the portrait really loaded
local castReady = false
local function setFlag(k, v) pcall(function() player:SetAttribute(k, v) end) end
local function log(...) print("[SOPLoad12]", ...) end

-- Roblox's chat window (CoreGui) draws over any ScreenGui; while this screen is up it is switched off through TextChatService's
-- own config, then put back exactly as it was BEFORE SOPLoadingDone fires (StarterPickClient saves/restores the same flags after).
local chatHeld = {}
local function holdChat()
	pcall(function()
		local TCS = game:GetService("TextChatService")
		for _, cn in ipairs({ "ChatWindowConfiguration", "ChatInputBarConfiguration" }) do
			if not chatHeld[cn] then
				local c = TCS:FindFirstChildOfClass(cn)
				if c and c.Enabled == true then chatHeld[cn] = c c.Enabled = false end
			end
		end
	end)
end
local function releaseChat()
	for cn, c in pairs(chatHeld) do pcall(function() if c.Parent then c.Enabled = true end end) end
	chatHeld = {}
end
local function destroyNow()
	if destroyed then return end
	destroyed = true
	finished = true
	releaseChat()
	if conn then pcall(function() conn:Disconnect() end) conn = nil end
	if gui then pcall(function() gui:Destroy() end) end
	gui = nil
	setFlag("SOPLoading", false)
	setFlag("SOPLoadingDone", true)
end
local function new(class, props, parent)
	local o = Instance.new(class)
	for k, v in pairs(props) do o[k] = v end
	o.Parent = parent
	return o
end
local function box(name, color, parent, z, round, alpha)
	local f = new("Frame", { Name = name, BackgroundColor3 = color, BorderSizePixel = 0, ZIndex = z or 1, BackgroundTransparency = alpha or 0 }, parent)
	if round then new("UICorner", { CornerRadius = round }, f) end
	return f
end
local HALF = UDim.new(0.5, 0)
local function grad(parent, keys, rot)
	local kp = {}
	for _, k in ipairs(keys) do table.insert(kp, ColorSequenceKeypoint.new(k[1], k[2])) end
	return new("UIGradient", { Color = ColorSequence.new(kp), Rotation = rot or 0 }, parent)
end
local function tgrad(parent, keys, rot)
	local kp = {}
	for _, k in ipairs(keys) do table.insert(kp, NumberSequenceKeypoint.new(k[1], k[2])) end
	return new("UIGradient", { Transparency = NumberSequence.new(kp), Rotation = rot or 0 }, parent)
end
local function label(name, text, color, parent, z, xAlign)
	return new("TextLabel", { Name = name, Text = text, Font = FONT, TextColor3 = color, TextScaled = true, BackgroundTransparency = 1, ZIndex = z or 10,
		TextXAlignment = xAlign or Enum.TextXAlignment.Center }, parent)
end
local function stroke(parent, color, thick, border)
	local s = new("UIStroke", { Color = color, Thickness = thick or 2, LineJoinMode = Enum.LineJoinMode.Round }, parent)
	if border then s.ApplyStrokeMode = Enum.ApplyStrokeMode.Border end
	return s
end
local function vpNow()
	local cam = workspace.CurrentCamera
	local v = cam and cam.ViewportSize or Vector2.new(1280, 720)
	if v.X < 10 or v.Y < 10 then v = Vector2.new(1280, 720) end
	return v
end
local function px(x, y) return UDim2.fromOffset(math.floor(x + 0.5), math.floor(y + 0.5)) end
local function sz(w, h) return UDim2.fromOffset(math.max(0, math.floor(w + 0.5)), math.max(0, math.floor(h + 0.5))) end

-- ===================== build =====================
local function build()
	gui = new("ScreenGui", { Name = "SOPLoadingScreen", ResetOnSpawn = false, IgnoreGuiInset = true, DisplayOrder = 999999,
		ZIndexBehavior = Enum.ZIndexBehavior.Sibling, ScreenInsets = Enum.ScreenInsets.None }, nil)
	local root = box("Root", WHITE, gui, 1)
	root.Size = UDim2.fromScale(1, 1)
	root.Active = true
	grad(root, { { 0, hex("2F7FE0") }, { 0.45, hex("6FB6FA") }, { 0.72, hex("B9DEFF") }, { 1, hex("EEF5FF") } }, 90)
	P.root = root
	local stage = new("Frame", { Name = "Stage", BackgroundTransparency = 1, Size = UDim2.fromScale(1, 1), ZIndex = 1 }, root)
	P.stage = stage
	-- approved backdrops (hidden until their fetch succeeded), pushed back by a sky haze so the cast reads in front
	for i, id in ipairs(ART_IDS) do
		art.imgs[i] = new("ImageLabel", { Name = "Backdrop" .. i, Image = id, BackgroundTransparency = 1, ImageTransparency = 1, ScaleType = Enum.ScaleType.Crop,
			AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.fromScale(1.1, 1.1), ZIndex = 2 }, stage)
	end
	local haze = box("Haze", hex("BFE0FF"), stage, 3, nil, 1)
	haze.Size = UDim2.fromScale(1, 1)
	tgrad(haze, { { 0, 0.55 }, { 0.5, 0.35 }, { 1, 0.1 } }, 90)
	art.haze = haze
	-- sun glow + sunburst
	P.sun = {}
	for i, a in ipairs({ 0.88, 0.8, 0.66 }) do
		local d = box("SunGlow" .. i, i == 3 and hex("FFF6DA") or WHITE, stage, 4, HALF, a)
		d.AnchorPoint = Vector2.new(0.5, 0.5)
		P.sun[i] = d
	end
	local rays = new("Frame", { Name = "Rays", BackgroundTransparency = 1, AnchorPoint = Vector2.new(0.5, 0.5), ZIndex = 4 }, stage)
	for i = 0, 11 do
		local b = box("Beam" .. i, WHITE, rays, 4, HALF, 0)
		b.AnchorPoint = Vector2.new(0.5, 0.5) b.Position = UDim2.fromScale(0.5, 0.5) b.Size = UDim2.fromScale(1, 0.06) b.Rotation = i * 15
		tgrad(b, { { 0, 1 }, { 0.3, 0.88 }, { 0.5, 0.74 }, { 0.7, 0.88 }, { 1, 1 } }, 0)
	end
	P.rays = rays
	-- clouds
	P.clouds = {}
	for i, c in ipairs({ { 0.08, 0.14, 1.0 }, { 0.62, 0.08, 0.7 }, { 0.86, 0.24, 1.2 }, { 0.34, 0.3, 0.8 } }) do
		local holder = new("Frame", { Name = "Cloud" .. i, BackgroundTransparency = 1, AnchorPoint = Vector2.new(0.5, 0.5), ZIndex = 5 }, stage)
		for j, spec in ipairs({ { 0, 0.42, 1, 0.58 }, { 0.14, 0.08, 0.4, 0.92 }, { 0.42, 0, 0.36, 1 }, { 0.66, 0.24, 0.3, 0.76 } }) do
			local b = box("Puff" .. j, WHITE, holder, 5, HALF, 0.1)
			b.Position = UDim2.fromScale(spec[1], spec[2]) b.Size = UDim2.fromScale(spec[3], spec[4])
		end
		table.insert(P.clouds, { holder = holder, spec = c })
	end
	-- pillars (pearl column, gold band + cap) and the cast on top
	for i, _ in ipairs(PIL) do
		local col = box("Pillar" .. i, WHITE, stage, 10, UDim.new(0, 6))
		col.AnchorPoint = Vector2.new(0.5, 0)
		grad(col, { { 0, hex("FFFFFF") }, { 0.5, hex("EEF3FB") }, { 1, hex("C3D0E6") } }, 0)
		local band = box("Band", GOLD, col, 11)
		band.Position = UDim2.fromScale(0, 0.16) band.Size = UDim2.new(1, 0, 0, 4)
		grad(band, { { 0, GOLDL }, { 0.5, GOLD }, { 1, ORANGE } }, 0)
		local flute = box("Flute", hex("C9D5E8"), col, 11, HALF, 0.55)
		flute.AnchorPoint = Vector2.new(0.5, 0) flute.Position = UDim2.fromScale(0.5, 0.24) flute.Size = UDim2.fromScale(0.1, 0.76)
		local cap = box("Cap" .. i, GOLD, stage, 12, UDim.new(0, 6))
		cap.AnchorPoint = Vector2.new(0.5, 0.5)
		grad(cap, { { 0, GOLDL }, { 0.6, GOLD }, { 1, ORANGE } }, 90)
		stroke(cap, WHITE, 2, true).Transparency = 0.25
		local shadow = box("Shadow" .. i, NAVY, stage, 12, HALF, 0.82)
		shadow.AnchorPoint = Vector2.new(0.5, 0.5)
		P.pillars[i] = { col = col, cap = cap, shadow = shadow }
		local c = CAST[i]
		local av = new("ImageLabel", { Name = "Cast_" .. c[1], Image = c[2], BackgroundTransparency = 1, ImageTransparency = 1, AnchorPoint = Vector2.new(0.5, 1),
			ScaleType = Enum.ScaleType.Fit, ZIndex = 13 }, stage)
		P.cast[i] = { img = av, land = nil, hop = -10, off = nil }
	end
	-- landing puffs / splash drops (a small reused pool)
	for k = 1, 14 do
		local d = box("Drop" .. k, WHITE, stage, 25, HALF, 1)
		d.AnchorPoint = Vector2.new(0.5, 0.5)
		P.drops[k] = { f = d, t = -1 }
	end
	-- the shockwave ring (the game's Shockwave Orb idea, drawn)
	local ring = new("Frame", { Name = "Shockwave", BackgroundTransparency = 1, AnchorPoint = Vector2.new(0.5, 0.5), ZIndex = 14, Visible = false }, stage)
	new("UICorner", { CornerRadius = HALF }, ring)
	P.ringStroke = stroke(ring, WHITE, 4, true)
	P.ring = ring
	-- sea
	local water = box("Water", WHITE, stage, 20)
	grad(water, { { 0, hex("5BBDF6") }, { 0.4, hex("2E8FE3") }, { 1, hex("0F4FB0") } }, 90)
	P.water = water
	for i, wv in ipairs({ { WHITE, 0.55, 0, 7, 0.05 }, { hex("8ED3FF"), 0.35, 0.18, 9, -0.04 }, { hex("2E8FE3"), 0, 0.34, 6, 0.03 } }) do
		local band = new("Frame", { Name = "Wave" .. i, BackgroundTransparency = 1, ZIndex = 21 + i }, stage)
		local n = wv[4] * 2
		for k = 0, n - 1 do
			local c = box("Crest" .. k, wv[1], band, 21 + i, HALF, wv[2])
			c.AnchorPoint = Vector2.new(0.5, 0) c.Position = UDim2.fromScale((k + 0.5) / n, 0) c.Size = UDim2.fromScale(1.5 / n, 1)
		end
		P.waves[i] = { band = band, spec = wv }
	end
	-- logo
	local logo = new("Frame", { Name = "Logo", BackgroundTransparency = 1, AnchorPoint = Vector2.new(0.5, 0.5), ZIndex = 30 }, root)
	local logoSc = new("UIScale", { Scale = 1 }, logo)
	local t1 = label("Survive", "SURVIVE ON", WHITE, logo, 32)
	t1.Size = UDim2.fromScale(1, 0.4)
	stroke(t1, NAVY, 3)
	local t2 = label("Pillars", "PILLARS", WHITE, logo, 32)
	t2.Position = UDim2.fromScale(0, 0.36) t2.Size = UDim2.fromScale(1, 0.64)
	grad(t2, { { 0, hex("FFF2B0") }, { 0.45, GOLD }, { 1, ORANGE } }, 90)
	local t2s = stroke(t2, NAVY, 4)
	local shine = new("Frame", { Name = "Shine", BackgroundTransparency = 1, Size = UDim2.fromScale(1, 1), ZIndex = 33, ClipsDescendants = false }, logo)
	P.logo, P.logoSc, P.t1, P.t2, P.t2s = logo, logoSc, t1, t2, t2s
	local flash = box("LogoRing", WHITE, root, 29, HALF, 1)
	flash.AnchorPoint = Vector2.new(0.5, 0.5)
	P.logoRing = flash
	P.logoRingStroke = stroke(flash, WHITE, 6, true)
	-- spotlight card (bottom-left): which blessing is hopping, in its rarity colour, with its real line
	local card = box("Spotlight", WHITE, root, 40, UDim.new(0, 14), 0.08)
	stroke(card, hex("CFE3FA"), 2, true)
	local chip = box("Chip", RAR.COMMON, card, 41, UDim.new(0, 8))
	local chipT = label("Name", "", WHITE, chip, 42)
	chipT.Position = UDim2.fromScale(0.06, 0.1) chipT.Size = UDim2.fromScale(0.88, 0.8)
	stroke(chipT, NAVY, 1.5)
	local desc = label("Line", LINES[1], NAVY, card, 41, Enum.TextXAlignment.Left)
	desc.TextWrapped = true
	P.card, P.chip, P.chipT, P.desc = card, chip, chipT, desc
	-- progress (bottom centre)
	local bar = box("Bar", hex("0F3F8C"), root, 40, HALF, 0.35)
	stroke(bar, WHITE, 2, true).Transparency = 0.2
	local fill = box("Fill", GOLD, bar, 41, HALF)
	grad(fill, { { 0, GOLDL }, { 0.6, GOLD }, { 1, ORANGE } }, 0)
	local status = label("Status", "Joining the server", WHITE, root, 41)
	stroke(status, hex("0F3F8C"), 2)
	local pct = label("Pct", "0%", WHITE, root, 41, Enum.TextXAlignment.Right)
	stroke(pct, hex("0F3F8C"), 2)
	P.bar, P.fill, P.status, P.pct = bar, fill, status, pct
	-- SKIP / PLAY (bottom right)
	local btn = new("TextButton", { Name = "Skip", Text = "", AutoButtonColor = false, BackgroundColor3 = WHITE, BorderSizePixel = 0, ZIndex = 45, Visible = false }, root)
	new("UICorner", { CornerRadius = HALF }, btn)
	local bst = stroke(btn, WHITE, 2, true)
	local bg = grad(btn, { { 0, hex("EEF3FB") }, { 1, hex("D5DEEC") } }, 90)
	local bt = label("Label", "SKIP", NAVY, btn, 46)
	P.btn, P.btnGrad, P.btnText, P.btnStroke = btn, bg, bt, bst
	-- the water wipe for the exit
	local wipe = box("Wipe", hex("2E8FE3"), root, 60)
	grad(wipe, { { 0, hex("8ED3FF") }, { 0.08, hex("5BBDF6") }, { 0.4, hex("2E8FE3") }, { 1, hex("0F4FB0") } }, 90)
	wipe.Visible = false
	P.wipe = wipe
	gui.Parent = pg
end

-- preload the approved images; nothing is shown before its fetch succeeded
local function preload()
	if not ContentProvider then return end
	task.spawn(function()
		local t0 = os.clock()
		local list, ids = {}, {}
		for i, c in ipairs(CAST) do table.insert(list, P.cast[i].img) end
		local okC, eC = pcall(function()
			ContentProvider:PreloadAsync(list, function(id, st)
				local d = string.match(tostring(id), "%d+")
				for i, c in ipairs(CAST) do if d and string.match(c[2], "%d+") == d then castOk[i] = (st == Enum.AssetFetchStatus.Success) end end
			end)
		end)
		castReady = true
		local n = 0 for i = 1, #CAST do if castOk[i] then n += 1 end end
		log(string.format("cast preload %s in %.1f s: %d/%d portraits", okC and "ok" or ("err " .. tostring(eC)), os.clock() - t0, n, #CAST))
	end)
	task.spawn(function()
		local t0 = os.clock()
		local okA, eA = pcall(function()
			ContentProvider:PreloadAsync(art.imgs, function(id, st)
				local d = string.match(tostring(id), "%d+")
				for i, a in ipairs(ART_IDS) do if d and string.match(a, "%d+") == d then art.ok[i] = (st == Enum.AssetFetchStatus.Success) end end
			end)
		end)
		art.ready = true
		local n = 0 for i = 1, #ART_IDS do if art.ok[i] then n += 1 end end
		log(string.format("backdrop preload %s in %.1f s: %d/%d", okA and "ok" or ("err " .. tostring(eA)), os.clock() - t0, n, #ART_IDS))
	end)
end

-- ===================== run =====================
local elapsed, shown, peak = 0, 0, 0
local fading, fadeT = false, 0
local readyAt
local returning = false
local spotI, spotT = 0, 0
local gag = { t = -1, n = 0 }
local finishWhy = ""
local function isReturning()
	if TEST_FIRST then return false end
	local rp = tonumber(player:GetAttribute("RoundsPlayed")) or 0
	local gt = tonumber(player:GetAttribute("GameTime")) or 0
	return rp > 0 or gt > 60
end
local function finish(why)
	if finished then return end
	finished = true
	finishWhy = why
	log(string.format("finish (%s) at %.1f s, returning=%s, ready=%s, vp=%s", why, elapsed, tostring(returning), readyAt and string.format("%.1f s", readyAt) or "no", tostring(vpNow())))
	fading = true
	fadeT = 0
	setFlag("SOPLoading", false)
	pcall(function() P.btn.Active = false end)
	pcall(function() P.wipe.Visible = true end)
end
local function readProgress()
	local q = 0
	if ContentProvider then
		local ok, v = pcall(function() return ContentProvider.RequestQueueSize end)
		if ok and type(v) == "number" then q = v end
	end
	if q > peak then peak = q end
	local okL, loaded = pcall(function() return game:IsLoaded() end)
	loaded = okL and loaded == true
	local queuePart = peak > 0 and (1 - q / peak) or (loaded and 1 or 0)
	local real = (loaded and 0.5 or 0) + 0.5 * queuePart
	local ready = loaded and (q <= 0 or elapsed >= 6)
	if TEST_SIM and elapsed < 9 then ready = false real = math.min(real, 0.6) end
	if readyAt then ready = true end -- latched: once ready, a late download (q > 0 again) does not take it back
	return real, ready, loaded, q
end
local function ease(a) a = math.clamp(a, 0, 1) return 1 - (1 - a) * (1 - a) * (1 - a) end
local function back(a) a = math.clamp(a, 0, 1) local c1 = 1.70158 local c3 = c1 + 1 return 1 + c3 * (a - 1) ^ 3 + c1 * (a - 1) ^ 2 end
local function puff(x, y, n, spread, up, life, size, color)
	local used = 0
	for _, d in ipairs(P.drops) do
		if used >= n then break end
		if d.t < 0 then
			used += 1
			local a = (used / n - 0.5) * math.pi * 0.9
			d.t, d.x, d.y, d.vx, d.vy, d.life, d.s = 0, x, y, math.sin(a) * spread, -up * (0.7 + 0.3 * math.cos(a)), life, size
			d.f.BackgroundColor3 = color or WHITE
		end
	end
end

local function step(dt)
	dt = math.clamp(tonumber(dt) or 1 / 60, 0, 0.25)
	elapsed += dt
	local v = vpNow()
	local W, H = v.X, v.Y
	local u = math.min(H / 10, W / 17.8)
	-- exit: the sea rises over the screen, then drains into the game
	if fading then
		fadeT += dt
		local a = math.clamp(fadeT / WIPE_UP, 0, 1)
		P.wipe.Position = px(0, H * (1.05 - 1.15 * ease(a)))
		P.wipe.Size = sz(W, H * 1.2)
		if fadeT >= WIPE_UP then
			P.stage.Visible = false P.logo.Visible = false P.card.Visible = false P.bar.Visible = false P.status.Visible = false P.pct.Visible = false P.btn.Visible = false
			P.root.BackgroundTransparency = 1
			for _, g in ipairs(P.root:GetChildren()) do if g:IsA("UIGradient") then g.Enabled = false end end
			local b = math.clamp((fadeT - WIPE_UP) / WIPE_OUT, 0, 1)
			P.wipe.BackgroundTransparency = b
		end
		if fadeT >= WIPE_UP + WIPE_OUT then destroyNow() end
		return
	end
	if elapsed < MAX_TIME then holdChat() end
	if not returning and isReturning() then returning = true log(string.format("returning player seen at %.1f s", elapsed)) end
	local real, ready, loaded, q = readProgress()
	if ready and not readyAt then readyAt = elapsed log(string.format("game ready at %.1f s (peak queue %d)", elapsed, peak)) end
	-- the bar: the real reading, smoothed, never backwards, never ahead of the reading
	local target = ready and 1 or math.min(real, 0.97)
	local nxt = shown + (target - shown) * math.min(1, dt * (ready and 8 or 4))
	if nxt > shown then shown = math.min(nxt, target) end
	if ready and shown > 0.995 then shown = 1 end
	-- ----- sky -----
	local sunX, sunY = W * 0.5, H * 0.24
	local R = u * 7
	for i, d in ipairs(P.sun) do
		local r = R * ({ 1.0, 0.62, 0.34 })[i] * (1 + 0.03 * math.sin(elapsed * 1.6 + i))
		d.Position = px(sunX, sunY) d.Size = sz(r * 2, r * 2)
	end
	P.rays.Position = px(sunX, sunY) P.rays.Size = sz(R * 2.6, R * 2.6) P.rays.Rotation = (elapsed * 7) % 360
	for _, c in ipairs(P.clouds) do
		local x = (c.spec[1] + elapsed * 0.008 * c.spec[3]) % 1.2 - 0.1
		c.holder.Position = UDim2.fromScale(x, c.spec[2]) c.holder.Size = sz(u * 3.4 * c.spec[3], u * 1.1 * c.spec[3])
	end
	-- the approved backdrop: fade in once really fetched; slow push-in (cinematic), crossfade if both loaded
	if not art.on and art.ready and (art.ok[1] or art.ok[2]) then art.on = true log(string.format("backdrop on at %.1f s", elapsed)) end
	if art.on then
		art.a = math.min(1, art.a + dt / 0.8)
		art.t += dt
		local cur = art.ok[1] and 1 or 2
		local other = cur == 1 and 2 or 1
		local xf = (art.ok[other] and art.t > 5) and math.clamp((art.t - 5) / 1.2, 0, 1) or 0
		for i, im in ipairs(art.imgs) do
			local vis = (i == cur) and 1 or (i == other and art.ok[i]) and xf or 0
			im.ImageTransparency = 1 - vis * art.a
			im.ZIndex = (i == other) and 3 or 2
			local zm = 1.1 + 0.05 * math.min(1, art.t / 8)
			im.Size = UDim2.fromScale(zm, zm)
		end
		art.haze.BackgroundTransparency = 1 - 0.85 * art.a
	end
	-- ----- sea: rises a little as the game loads -----
	local wy = H * (0.82 - 0.04 * shown)
	P.water.Position = px(0, wy) P.water.Size = sz(W, H - wy + 2)
	for i, wv in ipairs(P.waves) do
		local sp = wv.spec
		local x = -((elapsed * math.abs(sp[5])) % 0.5) * 2
		if sp[5] < 0 then x = -1 - x end
		local bob = math.sin(elapsed * (1.2 + i * 0.3) + i) * u * 0.05
		wv.band.Position = UDim2.new(x, 0, 0, math.floor(wy - u * 0.22 + u * sp[3] + bob)) wv.band.Size = UDim2.new(2, 0, 0, math.floor(u * 0.5))
	end
	-- ----- pillars rise out of the sea, then bob -----
	local pw = u * 1.55
	local bs = u * (H < 500 and 1.9 or 2.15)
	local tops = {}
	for i, sp in ipairs(PIL) do
		local p = P.pillars[i]
		local h = H * sp[2]
		local rise = (1 - ease((elapsed - 0.06 * i) / 0.8)) * (h + u)
		local bob = math.sin(elapsed * 1.3 + sp[3]) * u * 0.05
		local x, top = W * sp[1], wy - h + rise + bob
		tops[i] = top
		p.col.Position = px(x, top) p.col.Size = sz(pw, h + u * 2)
		p.cap.Position = px(x, top) p.cap.Size = sz(pw * 1.32, u * 0.3)
		p.shadow.Position = px(x, top + u * 0.02) p.shadow.Size = sz(bs * 0.62, u * 0.16)
	end
	-- ----- the cast drops onto the pillar tops (only portraits that really loaded) -----
	local castT0 = returning and 0.35 or 0.9
	local castStep = returning and 0 or 0.16
	for i, c in ipairs(P.cast) do
		local x = W * PIL[i][1]
		local top = tops[i]
		local im = c.img
		if not castOk[i] then
			im.ImageTransparency = 1
			P.pillars[i].shadow.BackgroundTransparency = 1
		else
			local t = elapsed - (castT0 + castStep * (i - 1))
			local y, sx, sy, rot, alpha = top, 1, 1, 0, 0
			if t < 0 then
				alpha = 1
			elseif t < 0.32 then -- falling in
				local a = t / 0.32
				y = top - (1 - a * a) * (top + bs)
				sx, sy = 0.9, 1.12
			else
				if not c.land then c.land = elapsed puff(x, top, 4, u * 1.4, u * 0.6, 0.35, u * 0.28) end
				local lt = elapsed - c.land
				if lt < 0.22 then -- squash on landing, then settle
					local k = math.sin(lt / 0.22 * math.pi)
					sx, sy = 1 + 0.2 * k, 1 - 0.18 * k
				end
				-- spotlight hop
				local ht = elapsed - c.hop
				if ht >= 0 and ht < 0.42 then
					local k = math.sin(ht / 0.42 * math.pi)
					y = top - k * u * 0.9
					sx, sy = 1 - 0.06 * k, 1 + 0.08 * k
				end
				-- knocked into the sea (the slow-load gag)
				if c.off then
					local ot = elapsed - c.off.t
					if ot < 0.9 then
						local dir = c.off.dir
						local vx, vy, g = dir * u * 3.2, -u * 6, u * 22
						local nx = x + vx * ot
						local ny = top + vy * ot + 0.5 * g * ot * ot
						if ny > wy + bs * 0.3 then
							ny = wy + bs * 0.3
							if not c.off.splash then c.off.splash = true puff(nx, wy, 8, u * 2.4, u * 2.4, 0.6, u * 0.3, hex("DDF1FF")) end
							alpha = math.clamp((ot - 0.6) / 0.25, 0, 1) -- sinks out of sight
						end
						x, y, rot = nx, ny, dir * ot * 540
					elseif ot < 1.7 then
						alpha = 1 -- under the water
					elseif ot < 2.1 then -- pops back up onto its pillar
						local a = back((ot - 1.7) / 0.4)
						y = top + (1 - a) * u * 1.6
					else
						c.off = nil
					end
				end
			end
			local fade = (elapsed - (castT0 + castStep * (i - 1))) / 0.12
			im.ImageTransparency = math.max(alpha, 1 - math.clamp(fade, 0, 1))
			im.Position = px(x, y + u * 0.06) im.Size = sz(bs * sx, bs * sy) im.Rotation = rot
			P.pillars[i].shadow.BackgroundTransparency = (alpha > 0.5 or t < 0) and 1 or 0.82
		end
	end
	-- ----- spotlight: one avatar at a time hops and the card names it -----
	local castAll = castOk[1] or castOk[2] or castOk[3] or castOk[4] or castOk[5]
	local spotStart = returning and 1.0 or 1.9
	if castAll and elapsed >= spotStart then
		spotT -= dt
		if spotT <= 0 then
			spotT = 2.2
			for _ = 1, #CAST do
				spotI = spotI % #CAST + 1
				if castOk[spotI] and not P.cast[spotI].off then break end
			end
			local c = CAST[spotI]
			P.cast[spotI].hop = elapsed
			P.chipT.Text = string.upper(c[1])
			P.chip.BackgroundColor3 = RAR[c[3]] or RAR.COMMON
			P.desc.Text = c[4]
		end
	elseif elapsed >= spotStart then
		-- no portrait loaded: the card shows the game's lines instead
		spotT -= dt
		if spotT <= 0 then spotT = 3 spotI = spotI % #LINES + 1 P.chipT.Text = "TIP" P.chip.BackgroundColor3 = SKY P.desc.Text = LINES[spotI] end
	end
	-- ----- slow load: a shockwave knocks one avatar into the sea, it bobs back up -----
	if castAll and elapsed > 4.2 then
		if gag.t < 0 or elapsed - gag.t > 4.6 then
			local from = ({ 3, 2, 4 })[gag.n % 3 + 1]
			local to = (gag.n % 2 == 0) and from - 1 or from + 1
			if castOk[from] and castOk[to] and not P.cast[to].off then
				gag.t, gag.from, gag.to = elapsed, from, to
				gag.n += 1
				P.cast[from].hop = elapsed
			else
				gag.t = elapsed - 3.5
				gag.n += 1
			end
		end
		local gt = elapsed - gag.t
		if gag.from and gt >= 0.25 and gt < 0.75 then
			local a = (gt - 0.25) / 0.5
			local x0, x1 = W * PIL[gag.from][1], W * PIL[gag.to][1]
			local y = tops[gag.from] - bs * 0.45
			P.ring.Visible = true
			P.ring.Position = px(x0 + (x1 - x0) * ease(a), y)
			local r = u * (0.8 + 1.6 * a)
			P.ring.Size = sz(r * 2, r * 1.2)
			P.ringStroke.Transparency = 0.1 + 0.7 * a
			P.ringStroke.Thickness = math.max(2, u * 0.12 * (1 - a * 0.5))
			if a > 0.85 and not P.cast[gag.to].off then
				P.cast[gag.to].off = { t = elapsed, dir = (x1 > x0) and 1 or -1 }
				puff(x1, tops[gag.to] - bs * 0.45, 5, u * 1.6, u * 1.2, 0.35, u * 0.22, hex("FFF3C4"))
			end
		else
			P.ring.Visible = false
		end
	end
	-- puffs / splash drops
	for _, d in ipairs(P.drops) do
		if d.t >= 0 then
			d.t += dt
			local a = d.t / d.life
			if a >= 1 then d.t = -1 d.f.BackgroundTransparency = 1
			else
				d.x += d.vx * dt d.y += d.vy * dt d.vy += u * 9 * dt
				d.f.Position = px(d.x, d.y) d.f.Size = sz(d.s * (1 - 0.4 * a), d.s * (1 - 0.4 * a))
				d.f.BackgroundTransparency = 0.1 + 0.9 * a
			end
		end
	end
	-- ----- logo: slams in at 0.45 s (squash + ring + tiny shake), then floats -----
	local LW_, LH_ = math.min(W * 0.62, u * 11), math.min(H * 0.27, u * 3.1)
	local lt = elapsed - (returning and 0.1 or 0.45)
	local ly = H * 0.21
	if H < 500 then -- phone landscape: keep the logo clear of Roblox's top bar buttons (about 56 px)
		LH_ = H * 0.22 LW_ = math.min(W * 0.5, LH_ * 3.55)
		ly = 58 + LH_ / 2
	end
	if lt < 0 then
		P.logo.Visible = false
	else
		P.logo.Visible = true
		local a = math.clamp(lt / 0.28, 0, 1)
		local sc = 1.7 - 0.7 * (a * a)
		if a >= 1 then
			local k = lt - 0.28
			sc = 1 + 0.08 * math.exp(-k * 9) * math.sin(k * 26)
		end
		P.logoSc.Scale = sc
		local fl = math.sin(elapsed * 1.6) * u * 0.06
		local shake = 0
		if lt > 0.28 and lt < 0.46 then shake = math.sin(lt * 120) * u * 0.08 * (1 - (lt - 0.28) / 0.18) end
		P.logo.Position = px(W * 0.5 + shake, ly + fl) P.logo.Size = sz(LW_, LH_)
		P.t1.TextTransparency = 1 - a P.t2.TextTransparency = 1 - a
		local rt = lt - 0.28
		if rt >= 0 and rt < 0.45 then
			local b = rt / 0.45
			local r = u * (2 + 7 * ease(b))
			P.logoRing.Visible = true
			P.logoRing.Position = px(W * 0.5, ly) P.logoRing.Size = sz(r * 2, r * 1.1)
			P.logoRingStroke.Transparency = 0.15 + 0.85 * b
			P.logoRingStroke.Thickness = math.max(2, u * 0.16 * (1 - b))
		else
			P.logoRing.Visible = false
		end
	end
	P.t1.Parent.Visible = P.logo.Visible
	P.t2s.Thickness = math.max(2, u * 0.08)
	-- ----- bottom: spotlight card (left), progress (centre), SKIP / PLAY (right) -----
	local by = H - math.max(u * 0.75, 30)
	local small = H < 500 -- phone landscape: a bigger card / bar / button so the words stay readable on a 6 inch screen
	local cw, ch = math.max(small and 230 or 200, W * (small and 0.33 or 0.3)), math.max(small and 64 or 48, u * 1.25)
	P.card.Position = px(W * 0.025, by - ch * 0.62) P.card.Size = sz(cw, ch)
	P.card.Visible = elapsed >= (returning and 1.0 or 1.9)
	local chipW = math.max(80, cw * 0.36)
	P.chip.Position = px(ch * 0.14, ch * 0.1) P.chip.Size = sz(chipW, ch * 0.34)
	P.desc.Position = px(ch * 0.16, ch * 0.48) P.desc.Size = sz(cw - ch * 0.32, ch * 0.46)
	local barH = math.max(small and 12 or 10, u * 0.22)
	local bw, bh = math.max(small and 120 or 110, u * 2.6), math.max(small and 46 or 40, u * 0.95)
	-- one row: card | bar | button, never overlapping (the bar takes the room between the card and the button)
	local cardR = W * 0.025 + cw
	local btnL = W - W * 0.025 - bw
	local gap = math.max(12, W * 0.015)
	local barW = math.min(W * 0.34, btnL - cardR - 2 * gap)
	local barX = (cardR + btnL) / 2 - barW / 2
	if barW < 160 then -- too tight: the bar goes on its own line above the card + button row
		barW = math.min(W * 0.5, W - 2 * W * 0.025)
		barX = W / 2 - barW / 2
		P.card.Position = px(W * 0.025, by - ch * 0.62)
	end
	P.bar.Position = px(barX, by) P.bar.Size = sz(barW, barH)
	P.fill.Size = UDim2.fromScale(math.max(shown, 0.04), 1)
	local th = math.max(small and 20 or 16, u * 0.42)
	P.status.Position = px(barX, by - th - 4) P.status.Size = sz(barW * 0.78, th)
	P.status.TextXAlignment = Enum.TextXAlignment.Left
	P.pct.Position = px(barX + barW * 0.78, by - th - 4) P.pct.Size = sz(barW * 0.22, th)
	P.pct.Text = (ready and "100" or tostring(math.min(99, math.floor(shown * 100 + 0.0001)))) .. "%" -- 100 only when it is really ready
	local slow = elapsed >= SLOW_AT and not ready
	if ready then P.status.Text = "Ready!"
	elseif slow then P.status.Text = small and "Still loading. Play now!" or "Still loading. The rest loads while you play."
	elseif not loaded then P.status.Text = "Joining the server" .. string.rep(".", math.floor(elapsed / 0.4) % 4)
	elseif q > 0 then P.status.Text = "Loading the arena: " .. q .. (q == 1 and " file left" or " files left")
	else P.status.Text = "Almost there" .. string.rep(".", math.floor(elapsed / 0.4) % 4) end
	P.btn.Position = px(W - W * 0.025 - bw, by + barH / 2 - bh / 2) P.btn.Size = sz(bw, bh)
	P.btnText.Position = UDim2.fromScale(0.12, 0.18) P.btnText.Size = UDim2.fromScale(0.76, 0.64)
	if elapsed >= SKIP_AT and not P.btn.Visible then P.btn.Visible = true end
	local playLook = ready or slow
	local want = ready and "PLAY" or (slow and "PLAY NOW" or "SKIP")
	if P.btnText.Text ~= want then
		P.btnText.Text = want
		if playLook then
			P.btnGrad.Color = ColorSequence.new({ ColorSequenceKeypoint.new(0, GOLDL), ColorSequenceKeypoint.new(0.6, GOLD), ColorSequenceKeypoint.new(1, ORANGE) })
			P.btnText.TextColor3 = WHITE
			stroke(P.btnText, hex("A35F08"), 2)
		end
	end
	-- when to leave
	local minT = returning and MIN_REPEAT or MIN_FIRST
	local introT = returning and INTRO_REPEAT or INTRO_FIRST
	if ready and elapsed >= minT and elapsed >= introT and shown >= 1 then finish("ready") end
	if elapsed >= MAX_TIME then finish("cap") end
end

local okBuild, err = pcall(function()
	setFlag("SOPLoading", true)
	setFlag("SOPLoadingDone", false)
	build()
	preload()
	log(string.format("start vp=%s testFirst=%s testSim=%s", tostring(vpNow()), tostring(TEST_FIRST), tostring(TEST_SIM)))
	P.btn.Activated:Connect(function() if elapsed >= SKIP_AT and not finished then finish("tap " .. P.btnText.Text) end end)
	conn = RunService.Heartbeat:Connect(function(dt)
		if destroyed then return end
		local ok, e = pcall(step, dt)
		if not ok then
			warn("[SOPLoad12] step error: " .. tostring(e))
			if fading then destroyNow() else finish("error") end
		end
	end)
end)
if not okBuild then
	warn("[SOPLoadingScreenNov12] " .. tostring(err))
	destroyNow()
	return
end
-- failsafe outside the frame loop: whatever happens, it is gone shortly after the cap
task.delay(MAX_TIME + WIPE_UP + WIPE_OUT + 1.5, destroyNow)
