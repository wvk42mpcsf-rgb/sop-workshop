-- DailySpinClient (Instinct v3 redesign, Nov 6 2026, SOP Test): the DAILY FREE SPIN button + wheel. Code-built UI;
-- no new image uploads: slice icons reuse the game's own approved art (Shop cash/roll icons, the potions set,
-- ShopStyle rays/sparkle, the Shop's red X). Emoji only as fallback for unknown kinds. Logic (server remote,
-- attributes, cooldown/streak reading, spin animation semantics, HUD placement) is unchanged from assistant's v2.
-- v3 (owner, Nov 6 2026: "copy this style, then make it better ... 3D glossy icons that pop out of each slice, a thick
-- white rim, chunky outlined % text, a bright 3D Spin! button with xN spins, a '+1 spin in' timer, a red X. Keep the
-- white pillar pointer, 6 bright slices, animated rainbow mythical slice, purple potion slice, 7-day streak, confetti
-- + result card. Ask before Robux buttons."): glossy pop-out icon badges, thick white pearl rim, red Shop X, hover /
-- press tweens, menu sounds through SoundManager (PanelOpen/Close, Click, Beep ticks, Claim / Rare+Victory wins).
-- The button is its own ScreenGui (DailySpinGUI) beside/below the Spectate tile of HUD.Icons and copies its look;
-- it is NOT a child of HUD.Icons (DeviceLayout re-grids every child there). It shows only while the lobby HUD grid
-- is showing (LobbyHUDVisibility hides that in rounds), and never during a round.
-- The server (DailySpinServer) owns the 24 h clock and the prize; this script only asks and animates.
local Players = game:GetService("Players")
local RS = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")

local player = Players.LocalPlayer
local pg = player:WaitForChild("PlayerGui")
local Config = require(RS:WaitForChild("DailySpinConfig"))
local remote = RS:WaitForChild("DailySpinRemote", 30)
if not remote then warn("[DailySpin] no DailySpinRemote") return end

-- the game's own sound bus (optional: menu sounds respect the player's UI Sounds switch; silent if missing)
local okSM, SoundManager = pcall(require, RS:WaitForChild("SoundManager", 5))
local function sfx(n, v, spd) if okSM then pcall(function() SoundManager:playUI(n, v, spd) end) end end

local FONT = Font.new("rbxasset://fonts/families/FredokaOne.json", Enum.FontWeight.Bold)
local INK = Color3.fromRGB(21, 19, 31) -- the Shop ink (ReplicatedStorage.ShopStyle.INK)
local WHITE = Color3.new(1, 1, 1)
local N = #Config.Rewards
local SEG = 360 / N

local function make(cls, props, parent)
	local o = Instance.new(cls)
	for k, v in pairs(props) do o[k] = v end
	o.Parent = parent
	return o
end
local function stroke(o, t, c) return make("UIStroke", { Thickness = t or 2, Color = c or INK, ApplyStrokeMode = Enum.ApplyStrokeMode.Contextual }, o) end
local function corner(o, s) return make("UICorner", { CornerRadius = UDim.new(s or 0.2, 0) }, o) end
local function text(parent, props)
	local base = { BackgroundTransparency = 1, FontFace = FONT, TextColor3 = WHITE, TextScaled = true, Text = "" }
	for k, v in pairs(props) do base[k] = v end
	local t = make("TextLabel", base, parent)
	stroke(t, 2)
	return t
end
local function hms(secs)
	secs = math.max(0, math.floor(secs))
	return string.format("%02d:%02d:%02d", math.floor(secs / 3600), math.floor((secs % 3600) / 60), secs % 60)
end
local function fmt(secs)
	secs = math.max(0, math.floor(secs))
	local h = math.floor(secs / 3600)
	local m = math.floor((secs % 3600) / 60)
	if h > 0 then return string.format("%dh %dm", h, m) end
	if m > 0 then return string.format("%dm %ds", m, secs % 60) end
	return string.format("%ds", secs)
end
local function secondsLeft()
	local nxt = player:GetAttribute("DailySpinNext")
	if typeof(nxt) ~= "number" then return nil end
	return nxt - workspace:GetServerTimeNow()
end

-- ===================== the GUI =====================
local gui = make("ScreenGui", { Name = "DailySpinGUI", ResetOnSpawn = false, IgnoreGuiInset = true,
	ZIndexBehavior = Enum.ZIndexBehavior.Sibling, DisplayOrder = 6 }, pg)

-- hover / press juice for the tappable things (mouse hover is a no-op on touch; presses work everywhere)
local function juicy(btn, scaleTo)
	local sc = btn:FindFirstChildOfClass("UIScale") or make("UIScale", { Scale = 1 }, btn)
	btn.MouseEnter:Connect(function() TweenService:Create(sc, TweenInfo.new(0.16, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), { Scale = scaleTo or 1.05 }):Play() end)
	btn.MouseLeave:Connect(function() TweenService:Create(sc, TweenInfo.new(0.16, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), { Scale = 1 }):Play() end)
	btn.MouseButton1Down:Connect(function() TweenService:Create(sc, TweenInfo.new(0.08, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), { Scale = 0.93 }):Play() end)
	btn.MouseButton1Up:Connect(function() TweenService:Create(sc, TweenInfo.new(0.18, Enum.EasingStyle.Back, Enum.EasingDirection.Out), { Scale = 1 }):Play() end)
	return sc
end

-- ---------- HUD button (same face as the Spectate tile) ----------
local btn = make("TextButton", { Name = "FreeSpinButton", Text = "", AutoButtonColor = false, Visible = false,
	BackgroundColor3 = Color3.fromRGB(255, 205, 60), Size = UDim2.fromOffset(150, 50), BorderSizePixel = 0 }, gui)
corner(btn, 0.25)
stroke(btn, 3)
make("UIGradient", { Rotation = 90, Color = ColorSequence.new(Color3.fromRGB(255, 210, 130), Color3.fromRGB(255, 110, 0)) }, btn)
local btnScale = make("UIScale", { Scale = 1 }, btn)
local btnTitle = text(btn, { Name = "Title", Text = "FREE SPIN", AnchorPoint = Vector2.new(0.5, 0),
	Position = UDim2.fromScale(0.5, 0.16), Size = UDim2.fromScale(0.70, 0.38) })
local btnSub = text(btn, { Name = "Countdown", Text = "...", AnchorPoint = Vector2.new(0.5, 0),
	Position = UDim2.fromScale(0.5, 0.60), Size = UDim2.fromScale(0.84, 0.30), TextColor3 = Color3.fromRGB(255, 250, 220) })
local pip = make("Frame", { Name = "ReadyDot", AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.93, 0.2),
	Size = UDim2.fromScale(0.11, 0.3), BackgroundColor3 = Color3.fromRGB(255, 50, 60), Visible = false, ZIndex = 3 }, btn)
make("UIAspectRatioConstraint", { AspectRatio = 1 }, pip)
corner(pip, 0.5)
stroke(pip, 2)
text(pip, { Text = "!", Size = UDim2.fromScale(1, 1), ZIndex = 4 })

-- ---------- the wheel window ----------
local RunService = game:GetService("RunService")
local TOTALW = 0
for _, r in ipairs(Config.Rewards) do TOTALW += math.max(0, tonumber(r.weight) or 0) end
local function pct(r)
	if TOTALW <= 0 then return "" end
	local p = 100 * math.max(0, tonumber(r.weight) or 0) / TOTALW
	if math.abs(p - math.floor(p + 0.5)) < 0.05 then return string.format("%d%%", math.floor(p + 0.5)) end
	return string.format("%.1f%%", p)
end
local function lighter(c, k) return c:Lerp(WHITE, k) end
local function darker(c, k) return c:Lerp(Color3.new(0, 0, 0), k) end
local function hx(s) return Color3.fromHex(s) end
local function palOf(r) local c = r and r.color if typeof(c) == "Color3" then return { lighter(c, 0.3), c, darker(c, 0.2) } end return type(c) == "table" and c or { WHITE, WHITE, WHITE } end
local function seq3(p) return ColorSequence.new({ ColorSequenceKeypoint.new(0, p[1]), ColorSequenceKeypoint.new(0.55, p[2]), ColorSequenceKeypoint.new(1, p[3]) }) end
-- the Shop look (ReplicatedStorage.ShopStyle): white face + ink outline + hard drop, 3-stop gradients, white text with ink outlines
local DROP = Color3.fromRGB(10, 10, 25)
local MUTED = hx("6B7090")
local PILL = { hx("9CF04A"), hx("62D424"), hx("3FB514") }
local PILL_OFF = { hx("F4F6FB"), hx("DCE1EC"), hx("B9C0D0") }
local RED3 = { hx("FF8A78"), hx("F2423C"), hx("C8172E") }
local ORANGE3 = { hx("FFC56B"), hx("FF9A2E"), hx("F0700F") }
local GOLD3 = { hx("FFD43B"), hx("FFAE1F"), hx("FF8A0A") }
-- v741 (owner: "the rainbow is so ugly and so is the color scheme", reference = lime slices + red jackpot):
-- lime-green common slices, purple potion (owner's extra), RED mythical slice; the config's own colors stay untouched
local LIME3 = { hx("C9F76B"), hx("92E12E"), hx("63BE14") }
local PURPLE3 = { hx("D98CFF"), hx("A95CF5"), hx("8240E8") }
local RUBY_SEQ = ColorSequence.new({ ColorSequenceKeypoint.new(0, hx("FFB3A6")), ColorSequenceKeypoint.new(0.5, hx("F2423C")), ColorSequenceKeypoint.new(1, hx("B81228")) })
-- wedge faces = the Shop's own ShopStyle.PAL 3-stop card gradients (Nov 6 code-derived redesign)
local SKY3 = { hx("85C9FF"), hx("67BBFF"), hx("5BA5E0") }
local GREEN3 = { hx("A8F04A"), hx("5FD23A"), hx("2FB53A") }
local PINK3 = { hx("FFA3D2"), hx("FF6FB5"), hx("E2408F") }
local TEAL3 = { hx("7FF0E0"), hx("2FD4C0"), hx("16A99A") }
-- v4 (assistant, Nov 7, owner: "improve the wheel gui ... it lowk pretty bad"): navy / pearl / gold slices with jewel tones for
-- the rare ones, a gold rim with bulbs, a gold pillar pointer, a navy hub, a gold Spin button. Same table as the 3D wheel.
local SKIN = {
	sky = { hx("A8DCFF"), hx("63B6F5"), hx("3C8AD6") }, ruby = { hx("FF7F91"), hx("E2365A"), hx("A3173D") },
	purple = { hx("B992FF"), hx("8053E6"), hx("5B30B8") }, gold = { hx("FFE27A"), hx("F7BC3C"), hx("DA9114") },
	navy = { hx("4B5494"), hx("2F3772"), hx("1F2550") }, royal = { hx("6E9BF5"), hx("3F69CF"), hx("2949A3") },
	pearl = { hx("FFFFFF"), hx("F2EFE7"), hx("D8D2C2") },
}
local function skinOf(r)
	if r.kind == "potion" then return r.potion == "CelestialPotion" and SKIN.sky or SKIN.purple end
	if r.kind == "blessing" or r.rainbow or r.kind == "mythic" then return SKIN.ruby end
	if r.kind == "coins" then return (tonumber(r.amount) or 0) >= 200 and SKIN.gold or SKIN.navy end
	if r.kind == "rolls" then return (tonumber(r.amount) or 0) >= 2 and SKIN.royal or SKIN.pearl end
	return SKIN.navy
end
local NAVY_C, NAVY_DC = hx("2F3772"), hx("1F2550")
local GOLDRIM = { hx("FFE58A"), hx("F7BF3E"), hx("C98A12") }
local SPIN_ON = { hx("FFE27A"), hx("F7BC3C"), hx("DA9114") }
local SPIN_WAIT = { hx("EAD493"), hx("CFA955"), hx("A7843A") } -- v7
local PEARL = { hx("FFFFFF"), hx("F3F5FA"), hx("D8DDE8") } -- the thick white rim
local LIT = hx("FFE23A")
-- the game's own approved art for the slice icons (ShopConfig / the potions set / ShopStyle ART - no new uploads)
local ART = { rays = "rbxassetid://113918428317679", closex = "rbxassetid://113515451471885",
	robux_dark = "rbxassetid://114428700749381" }
local KIND_ICONS = {
	cash1 = "rbxassetid://137231125533467", cash2 = "rbxassetid://79089179045034",
	roll1 = "rbxassetid://80161755444471", roll2 = "rbxassetid://74853785672566",
	potionLeg = "rbxassetid://121257714311068",
}
local function iconFor(r)
	-- returns imageId-or-nil, isGem: the rainbow MYTHICAL prize is a code-drawn glossy gem (the owner's no-star rule -
	-- no star art anywhere), built from frames; other slices use the game's own approved images, else emoji fallback
	if not r then return nil, false end
	if type(r.icon) == "string" and r.icon ~= "" and r.icon ~= "rbxassetid://0" then return r.icon, false end
	if r.rainbow or r.kind == "mythic" then return nil, true end
	if r.kind == "potion" then return KIND_ICONS.potionLeg, false end
	if r.kind == "coins" then return (tonumber(r.amount) or 0) >= 200 and KIND_ICONS.cash2 or KIND_ICONS.cash1, false end
	if r.kind == "rolls" then return (tonumber(r.amount) or 0) >= 2 and KIND_ICONS.roll2 or KIND_ICONS.roll1, false end
	return nil, false
end
local function face(o, p, st, rot) -- a Shop card face on o
	o.BackgroundColor3 = WHITE
	make("UIGradient", { Rotation = rot or 90, Color = seq3(p) }, o)
	local s = stroke(o, st or 4)
	s.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
	return s
end
local function gloss(o, z)
	local g = make("Frame", { Name = "Gloss", BackgroundColor3 = WHITE, BorderSizePixel = 0, Size = UDim2.fromScale(1, 0.5), ZIndex = z or o.ZIndex, Active = false }, o)
	local c0 = o:FindFirstChildOfClass("UICorner")
	if c0 then make("UICorner", { CornerRadius = c0.CornerRadius }, g) end
	make("UIGradient", { Rotation = 90, Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.55), NumberSequenceKeypoint.new(0.5, 0.8), NumberSequenceKeypoint.new(1, 1) }) }, g)
	return g
end
local function hardDrop(o, alpha) -- the Shop's hard drop shadow: a dark copy of o's box, a few px lower
	local d = make("Frame", { Name = o.Name .. "Drop", AnchorPoint = o.AnchorPoint, Position = o.Position + UDim2.fromOffset(0, 5), Size = o.Size,
		BackgroundColor3 = DROP, BackgroundTransparency = alpha or 0.5, BorderSizePixel = 0, ZIndex = o.ZIndex - 1, Rotation = o.Rotation }, o.Parent)
	local c0 = o:FindFirstChildOfClass("UICorner")
	if c0 then make("UICorner", { CornerRadius = c0.CornerRadius }, d) end
	local a0 = o:FindFirstChildOfClass("UIAspectRatioConstraint")
	if a0 then make("UIAspectRatioConstraint", { AspectRatio = a0.AspectRatio }, d) end
	return d
end
local function isImg(id) return type(id) == "string" and id ~= "" and id ~= "rbxassetid://0" end
local HUES = {}
for i = 0, 6 do table.insert(HUES, ColorSequenceKeypoint.new(i / 6, Color3.fromHSV((i / 6) % 1, 0.85, 1))) end
local RAINBOW_SEQ = ColorSequence.new(HUES)
local RB = nil -- index of the rainbow slice
for i, r in ipairs(Config.Rewards) do if r.rainbow then RB = i end end

-- v4: the full-screen layer is a plain non-interactive Frame (no grey box, and it no longer eats touches, so a player
-- standing in the lobby step-on circle can still walk / turn the camera while the panel is up)
-- v5 (assistant, Nov 7, owner: "the gui is way too damn cramped ... whenever they look at the spin gui and is on that platform,
-- every other gui should dissapear until they get off of the spin gui"): the panel lives in its OWN ScreenGui
-- (DailySpinPanel) registered with the game's shared PanelHud, so while it is open every other ScreenGui is switched off
-- (the HUD slides away first) and exactly those come back when it closes; Roblox's touch controls + top bar stay.
-- The layout is a wide landscape spread: a big wheel on the left, one navy control card on the right.
local panelGui = make("ScreenGui", { Name = "DailySpinPanel", ResetOnSpawn = false, IgnoreGuiInset = true,
	ZIndexBehavior = Enum.ZIndexBehavior.Sibling, DisplayOrder = 7 }, pg)
local modal = make("Frame", { Name = "Modal", Active = false, Visible = false,
	Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1, ZIndex = 10 }, panelGui)
local panel = make("Frame", { Name = "Panel", AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5),
	Size = UDim2.fromScale(0.94, 0.9), BackgroundTransparency = 1, ZIndex = 11 }, modal)
local panelAspect = make("UIAspectRatioConstraint", { AspectRatio = 1.95 }, panel)
local panelMax = make("UISizeConstraint", { MaxSize = Vector2.new(1092, 560) }, panel)
local panelScale = make("UIScale", { Scale = 1 }, panel)
-- the right-hand control card (navy, gold edge: the same language as the wheel's halo)
local side = make("Frame", { Name = "Side", AnchorPoint = Vector2.new(0.5, 0.5), BackgroundColor3 = hx("1F2550"),
	BackgroundTransparency = 0.12, BorderSizePixel = 0, ZIndex = 11 }, panel)
make("UICorner", { CornerRadius = UDim.new(0.07, 0) }, side)
make("UIGradient", { Rotation = 90, Color = ColorSequence.new(hx("3A4386"), hx("1A1F45")) }, side)
local sideStroke = make("UIStroke", { Thickness = 3, Color = hx("F7BF3E"), Transparency = 0.25, ApplyStrokeMode = Enum.ApplyStrokeMode.Border }, side)
-- owner (Nov 6): NO white background - the wheel floats on the game's own backdrop. The Card frame stays
-- as the layout parent but carries no face, outline or drop shadow.
local card = make("Frame", { Name = "Card", Position = UDim2.fromScale(0, 0.04), Size = UDim2.fromScale(1, 0.96), BackgroundTransparency = 1, ZIndex = 11 }, panel)
local function bigText(parent, props) -- title text: white, thick ink outline, hard drop copy
	local l = text(parent, props)
	l.UIStroke.Thickness = 4
	local d = text(parent, props)
	d.Name = (props.Name or "T") .. "Drop"
	d.TextColor3 = INK
	d.UIStroke.Thickness = 4
	d.Position = l.Position + UDim2.fromOffset(0, 4)
	d.ZIndex = l.ZIndex - 1
	return l, d
end
local titleT = bigText(panel, { Name = "Title", Text = "DAILY SPIN", AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.fromScale(0.5, 0.005),
	Size = UDim2.fromScale(0.56, 0.075), ZIndex = 19 })
titleT.TextColor3 = hx("FFD866")

-- the red X (the Shop's own close_x art on a red 3-stop face, ink outline, gloss, hard drop)
-- v5 (owner: "Idk why the x button has 2 outer layers only one"): the Shop's close_x art is itself a red outlined
-- button, so it is the whole X now (no second red face / outline / drop behind it)
local closeB = make("TextButton", { Name = "Close", Text = "", AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.96, 0.045),
	Size = UDim2.fromScale(0.13, 0.13), ZIndex = 19, AutoButtonColor = false, BackgroundTransparency = 1 }, panel)
make("UIAspectRatioConstraint", { AspectRatio = 1 }, closeB)
make("ImageLabel", { Name = "X", BackgroundTransparency = 1, Image = ART.closex, AnchorPoint = Vector2.new(0.5, 0.5),
	Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.fromScale(1, 1), ZIndex = 20 }, closeB)
juicy(closeB, 1.08)

-- "Codes >" pill (owner's v4 request: replaces the old DAY N/7 streak pill; v5: compact single line):
-- white Shop-style pill in the free top-left corner, taps through to the Shop's Codes section.
local spinningNow -- forward declaration (v5)
local closeWheel -- forward declaration (defined below; the codes pill closes the wheel after opening the shop)
local codesBtn = make("TextButton", { Name = "CodesPill", Text = "", Position = UDim2.fromScale(0.05, 0.085), Size = UDim2.fromScale(0.17, 0.05), ZIndex = 18, AutoButtonColor = true }, panel)
corner(codesBtn, 0.4)
face(codesBtn, { hx("5A5578"), hx("3A3654"), hx("2A2740") }, 2) -- v7: the same small navy pill as ODDS
hardDrop(codesBtn, 0.55)
-- v7: the same white icon chip as the ODDS pill's "?" (a "#" for codes), so the two corner pills match
local badge = make("Frame", { Name = "Badge", AnchorPoint = Vector2.new(0, 0.5), Position = UDim2.fromScale(0.08, 0.5), Size = UDim2.fromScale(0.62, 0.62), SizeConstraint = Enum.SizeConstraint.RelativeYY, BackgroundColor3 = WHITE, ZIndex = 19 }, codesBtn)
corner(badge, 0.3)
stroke(badge, 2)
do local bq = text(badge, { Text = "#", Size = UDim2.fromScale(0.82, 0.82), Position = UDim2.fromScale(0.09, 0.05), ZIndex = 20, TextColor3 = hx("2A2740") }) bq.UIStroke.Enabled = false end
local ct1 = text(codesBtn, { Text = "CODES", Size = UDim2.fromScale(0.64, 0.66), Position = UDim2.fromScale(0.30, 0.17), ZIndex = 19 })
ct1.UIStroke.Thickness = 2
juicy(codesBtn, 1.06)
codesBtn.MouseButton1Click:Connect(function()
	sfx("Click", 0.8)
	local shop = player.PlayerGui:FindFirstChild("ShopGui")
	if shop and not spinningNow() then
		closeWheel() -- v5: hand the screen back first, then the Shop takes it over as its own panel
		shop:SetAttribute("OpenSection", "codes") -- (ShopView only reads "cash"/"rolls"; it clears the attribute on open)
		shop.Enabled = true
		-- v8 fix: ShopView has no "codes" branch, so the pill opened the Shop at the top, not on the Codes card. Once the
		-- open settles, scroll the Shop's list to its Codes card from here (same move as the Items panel's Go to Codes;
		-- no Shop source touched)
		task.delay(0.65, function()
			if not shop.Enabled then return end
			local list = shop:FindFirstChild("List", true)
			local target = list and list:IsA("ScrollingFrame") and list:FindFirstChild("Codes", true)
			if not (target and target:IsA("GuiObject")) then return end
			local function aim()
				local dy = target.AbsolutePosition.Y - list.AbsolutePosition.Y
				list.CanvasPosition = Vector2.new(0, math.max(0, list.CanvasPosition.Y + dy - 8))
			end
			aim()
			task.delay(0.6, function() if shop.Enabled then aim() end end)
		end)
	end
end)
local DAYS = tonumber(Config.StreakDays) or 7 -- kept: the 7-day bonus-spin streak still runs server-side, only its pill display is retired

local holder = make("Frame", { Name = "WheelHolder", AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.256, 0.52),
	Size = UDim2.fromScale(0.7, 0.7), BackgroundTransparency = 1, ZIndex = 12 }, panel)
make("UIAspectRatioConstraint", { AspectRatio = 1 }, holder)
local function disc(name, scale, color, z, strokeT, strokeC)
	local f = make("Frame", { Name = name, AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5),
		Size = UDim2.fromScale(scale, scale), BackgroundColor3 = color, ZIndex = z }, holder)
	corner(f, 0.5)
	if strokeT then stroke(f, strokeT, strokeC) end
	return f
end
-- thick white pearl rim with an ink outline + a hard drop, and 16 gold studs that chase while it spins
-- v4: a soft navy halo plate behind the wheel (round, not a box) so it reads on any backdrop, then a gold rim
local halo = disc("Halo", 1.24, NAVY_DC, 11)
halo.BackgroundTransparency = 0.18
local haloStroke = stroke(halo, 3, hx("F7BF3E"))
haloStroke.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
haloStroke.Transparency = 0.35
local wdrop = disc("WheelDrop", 1.17, DROP, 12)
wdrop.BackgroundTransparency = 0.5
wdrop.Position = UDim2.new(0.5, 0, 0.5, 7)
local outer = disc("OuterRing", 1.17, WHITE, 12)
local ringStroke = face(outer, GOLDRIM, 5)
ringStroke.Color = NAVY_DC
if isImg(Config.RimImage) then make("ImageLabel", { Name = "RimArt", BackgroundTransparency = 1, Image = Config.RimImage, AnchorPoint = Vector2.new(0.5, 0.5),
	Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.fromScale(1.17, 1.17), ZIndex = 12 }, holder) end
local studs = {}
for k = 0, 15 do
	local a = math.rad(k * 22.5)
	local s = make("Frame", { Name = "Stud", AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5 + 0.543 * math.sin(a + math.rad(11.25)), 0.5 - 0.543 * math.cos(a + math.rad(11.25))),
		Size = UDim2.fromScale(0.042, 0.042), BackgroundColor3 = hx("FFF3CF"), ZIndex = 12 }, holder)
	corner(s, 0.5)
	stroke(s, 2, hx("8A5A06"))
	studs[k + 1] = s
end
disc("WhiteRim", 1.05, NAVY_DC, 12, 3, NAVY_DC) -- v4: a thin navy line between the gold rim and the slices

local wheel = make("CanvasGroup", { Name = "Wheel", AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5),
	Size = UDim2.fromScale(1, 1), BackgroundColor3 = WHITE, ZIndex = 13 }, holder)
corner(wheel, 0.5)
local function layer(name, z)
	-- a full-wheel CanvasGroup so a gradient / transparency can act on one slice's bars as a whole
	local g = make("CanvasGroup", { Name = name, AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5),
		Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1, ZIndex = z }, wheel)
	return g
end
local BARS = 24 -- bars per 72 degrees; enough that the sliver each one spills past a seam stays under the seam
local function wedgeBars(parent, a0, span, color, z)
	-- color: a Color3, or a 3-stop { outer, middle, inner } that each bar carries as a radial gradient (rim -> hub)
	local n = math.max(2, math.ceil(BARS * span / 72))
	local w = 1.15 * math.tan(math.rad(span / n) / 2) * 2 + 0.012 -- cover the chord with a little spill
	local rad = type(color) == "table" and ColorSequence.new({ ColorSequenceKeypoint.new(0, color[1]),
		ColorSequenceKeypoint.new(0.6, color[2]), ColorSequenceKeypoint.new(1, color[3]) }) or nil
	for b = 0, n - 1 do
		local arm = make("Frame", { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5),
			Size = UDim2.fromScale(1.2, 1.2), BackgroundTransparency = 1, Rotation = a0 + span * (b + 0.5) / n, ZIndex = z }, parent)
		local bar = make("Frame", { AnchorPoint = Vector2.new(0.5, 1), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.fromScale(w, 0.5),
			BackgroundColor3 = rad and WHITE or color, BorderSizePixel = 0, ZIndex = z }, arm)
		if rad then make("UIGradient", { Rotation = 90, Color = rad }, bar) end
	end
end
local function spoke(angle, width, color, z)
	local arm = make("Frame", { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5),
		Size = UDim2.fromScale(1.2, 1.2), BackgroundTransparency = 1, Rotation = angle, ZIndex = z }, wheel)
	make("Frame", { AnchorPoint = Vector2.new(0.5, 1), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.fromScale(width, 0.5),
		BackgroundColor3 = color, BorderSizePixel = 0, ZIndex = z }, arm)
end
local function placed(angle, radius, props)
	-- a label centred at (radius, angle) on the wheel, its top facing outward; flipped on the bottom half so nothing is upside down
	local flip = angle % 360 > 100 and angle % 360 < 281
	local arm = make("Frame", { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5),
		Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1, Rotation = angle, ZIndex = props.ZIndex or 16 }, wheel)
	props.AnchorPoint = Vector2.new(0.5, 0.5)
	props.Position = UDim2.fromScale(0.5, 0.5 - radius)
	props.Rotation = flip and 180 or 0
	-- the Shop otext look: hard ink drop copy a hair below the white stroked label
	local dl = make("TextLabel", { BackgroundTransparency = 1, FontFace = FONT, TextColor3 = DROP, TextScaled = true,
		Text = props.Text or "", AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5 - radius + 0.007),
		Size = props.Size, Rotation = props.Rotation, ZIndex = (props.ZIndex or 16) - 1,
		TextXAlignment = props.TextXAlignment or Enum.TextXAlignment.Center, TextYAlignment = Enum.TextYAlignment.Center }, arm)
	stroke(dl, 2, DROP)
	return text(arm, props)
end
-- a glossy code-drawn gem (no star imagery): a rainbow-gradient diamond with ink outline, white facet cross and a gloss chip
local gemGrads = {}
local function gemIcon(parent, sizeScale, z)
	local body = make("Frame", { Name = "Gem", AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.48),
		Size = UDim2.fromScale(sizeScale, sizeScale), BackgroundColor3 = WHITE, BorderSizePixel = 0, Rotation = 45, ZIndex = z }, parent)
	make("UIAspectRatioConstraint", { AspectRatio = 1 }, body)
	local gs = make("UIStroke", { Color = INK, Thickness = 3, ApplyStrokeMode = Enum.ApplyStrokeMode.Border }, body)
	gs.LineJoinMode = Enum.LineJoinMode.Miter
	local g = make("UIGradient", { Color = RUBY_SEQ, Rotation = 45 }, body)
	table.insert(gemGrads, g)
	for _, r0 in ipairs({ 0, 90 }) do
		make("Frame", { Name = "Facet", AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5),
			Size = UDim2.fromScale(0.88, 0.07), BackgroundColor3 = WHITE, BackgroundTransparency = 0.45, BorderSizePixel = 0, Rotation = r0, ZIndex = z + 1 }, body)
	end
	local chip = make("Frame", { Name = "Gloss", AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.3, 0.3),
		Size = UDim2.fromScale(0.3, 0.3), BackgroundColor3 = WHITE, BackgroundTransparency = 0.3, BorderSizePixel = 0, ZIndex = z + 1 }, body)
	corner(chip, 0.35)
	return body
end
-- the reward art BIG on its slice over the Shop's sunburst rays (ShopView card art slot recipe), no disc:
-- rays behind, the game's art (or the code-drawn gem) on top with a soft drop, tag ribbon on the lower lip
local function iconBadge(angle, radius, img, gem, emoji, tag, tagPal, z)
	local flip = angle % 360 > 100 and angle % 360 < 281
	local arm = make("Frame", { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5),
		Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1, Rotation = angle, ZIndex = z }, wheel)
	make("ImageLabel", { Name = "Rays", BackgroundTransparency = 1, Image = ART.rays, AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.fromScale(0.5, 0.5 - radius), Size = UDim2.fromScale(0.34, 0.34), ImageTransparency = 0.45,
		ZIndex = z, Rotation = flip and 180 or 0 }, arm)
	local b = make("Frame", { Name = "Badge", AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5 - radius),
		Size = UDim2.fromScale(0.17, 0.17), BackgroundTransparency = 1, BorderSizePixel = 0, ZIndex = z + 1, Rotation = flip and 180 or 0 }, arm)
	if img then
		local sh = make("ImageLabel", { Name = "IconDrop", BackgroundTransparency = 1, Image = img, ScaleType = Enum.ScaleType.Fit,
			AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.new(0.5, 1, 0.5, 2), Size = UDim2.fromScale(1.05, 1.05),
			ImageColor3 = DROP, ImageTransparency = 0.55, ZIndex = z + 1 }, b)
		make("ImageLabel", { Name = "IconArt", BackgroundTransparency = 1, Image = img, ScaleType = Enum.ScaleType.Fit,
			AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.fromScale(1.05, 1.05), ZIndex = z + 2 }, b)
	elseif gem then
		gemIcon(b, 0.78, z + 2)
	elseif emoji then
		local t = text(b, { Text = emoji, Size = UDim2.fromScale(0.72, 0.72), Position = UDim2.fromScale(0.14, 0.1), ZIndex = z + 2 })
		t.UIStroke.Enabled = false
	end
	if tag then
		local tg = make("Frame", { Name = "Tag", AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.86),
			Size = UDim2.fromScale(1.02, 0.26), BackgroundColor3 = WHITE, BorderSizePixel = 0, ZIndex = z + 3 }, b)
		corner(tg, 0.5)
		face(tg, tagPal or GOLD3, 2)
		local tt = text(tg, { Text = tag, Size = UDim2.fromScale(0.92, 0.68), Position = UDim2.fromScale(0.04, 0.16), ZIndex = z + 4 })
		tt.UIStroke.Thickness = 2
	end
	return b
end
local rainbowGrad, shimmerGrad -- v741: no animated rainbow layer; the guards below simply never fire
for i, r in ipairs(Config.Rewards) do
	local a0 = (i - 1) * SEG
	local mid = a0 + SEG / 2
	wedgeBars(wheel, a0, SEG, skinOf(r), 13)
	-- chunky outlined % near the rim (its own zone, clear of the badge)
	local pctT = placed(mid, 0.42, { Text = pct(r), Size = UDim2.fromScale(0.26, 0.065), ZIndex = 16 })
	pctT.UIStroke.Thickness = 3.5
	-- the glossy pop-out icon badge (middle zone), tag ribbon on its lower lip
	local img, gem = iconFor(r)
	iconBadge(mid, 0.225, img, gem, (not img and not gem) and r.emoji or nil, r.tag, GOLD3, 16)
	-- the short reward text in its own band between % and icon: at this radius its 0.24 width stays ~0.08
	-- clear of both slice seams, and its band (0.3175-0.3625) never touches the badge (<=0.29) or the % (>=0.3875)
	local amt = placed(mid, 0.34, { Text = r.short or r.label, Size = UDim2.fromScale(0.24, 0.045), ZIndex = 16 })
	amt.UIStroke.Thickness = 3
end
-- thin ink seams between slices, and a soft dark inner edge so the face looks rounded
for i = 1, N do spoke((i - 1) * SEG, 0.014, hx("FFD866"), 15) end -- v4: gold seams
local inner = make("Frame", { Name = "InnerEdge", AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5),
	Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1, ZIndex = 15 }, wheel)
corner(inner, 0.5)
local ie = stroke(inner, 6, Color3.new(0, 0, 0))
ie.Transparency = 0.8
ie.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
-- the Shop gloss over the top of the face (on the holder, so it stays put while the wheel turns)
local wgl = disc("WheelGloss", 1, WHITE, 15)
wgl.BackgroundTransparency = 0
make("UIGradient", { Rotation = 90, Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.75), NumberSequenceKeypoint.new(0.45, 0.92),
	NumberSequenceKeypoint.new(0.75, 1), NumberSequenceKeypoint.new(1, 1) }) }, wgl)

-- big green SPIN! hub (tapping it spins too)
local hubB = make("TextButton", { Name = "Hub", Text = "", AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5),
	Size = UDim2.fromScale(0.18, 0.18), BackgroundColor3 = Color3.fromRGB(70, 200, 40), ZIndex = 17, AutoButtonColor = true }, holder)
corner(hubB, 0.5)
face(hubB, { hx("4B5494"), NAVY_C, NAVY_DC }, 5).Color = hx("F7BF3E")
gloss(hubB, 17)
hardDrop(hubB, 0.55)
if isImg(Config.HubImage) then make("ImageLabel", { Name = "HubArt", BackgroundTransparency = 1, Image = Config.HubImage, Size = UDim2.fromScale(1, 1), ZIndex = 18 }, hubB) end
local hubT = text(hubB, { Text = "SPIN", Size = UDim2.fromScale(0.74, 0.36), Position = UDim2.fromScale(0.13, 0.32), ZIndex = 18, TextColor3 = hx("FFD866") })
hubT.UIStroke.Thickness = 3
juicy(hubB, 1.07)

-- the pointer is a WHITE PILLAR like the game's own: a capital on top, a fluted shaft, a base, and a point that dips into
-- the rim; a light "round column" gradient, ink outlines and a soft shadow to the lower right. Code-built, no image.
local ptr = make("Frame", { Name = "Pointer", AnchorPoint = Vector2.new(0.5, 1), Position = UDim2.fromScale(0.5, 0.035),
	Size = UDim2.fromScale(0.1, 0.19), BackgroundTransparency = 1, Rotation = 0, ZIndex = 18 }, holder)
local COL = ColorSequence.new({ ColorSequenceKeypoint.new(0, hx("D9961C")), ColorSequenceKeypoint.new(0.3, hx("FFE58A")), ColorSequenceKeypoint.new(0.55, hx("F7BF3E")),
	ColorSequenceKeypoint.new(1, hx("B97C0E")) }) -- v4: a gold pillar
local function part(name, x, y, w, h, z, rot, cr)
	local sh = make("Frame", { Name = name .. "Shadow", AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.fromScale(x + 0.09, y + 0.025), Size = UDim2.fromScale(w, h),
		BackgroundColor3 = DROP, BackgroundTransparency = 0.6, BorderSizePixel = 0, Rotation = rot or 0, ZIndex = 17 }, ptr)
	local f = make("Frame", { Name = name, AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.fromScale(x, y), Size = UDim2.fromScale(w, h),
		BackgroundColor3 = WHITE, BorderSizePixel = 0, Rotation = rot or 0, ZIndex = z }, ptr)
	make("UIGradient", { Color = COL, Rotation = rot and -(rot) or 0 }, f)
	stroke(f, 2).ApplyStrokeMode = Enum.ApplyStrokeMode.Border
	if cr then corner(f, cr) corner(sh, cr) end
	return f
end
part("Tip", 0.5, 0.72, 0.42, 0.22, 18, 45, 0.12)
make("UIAspectRatioConstraint", { AspectRatio = 1 }, ptr.Tip)
make("UIAspectRatioConstraint", { AspectRatio = 1 }, ptr.TipShadow)
part("Base", 0.5, 0.7, 0.92, 0.11, 19, nil, 0.25)
local shaft = part("Shaft", 0.5, 0.15, 0.66, 0.56, 19)
for _, fxp in ipairs({ 0.3, 0.5, 0.7 }) do
	make("Frame", { Name = "Flute", AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(fxp, 0.5), Size = UDim2.fromScale(0.07, 0.86),
		BackgroundColor3 = hx("C98A12"), BackgroundTransparency = 0.35, BorderSizePixel = 0, ZIndex = 19 }, shaft)
end
part("Neck", 0.5, 0.11, 0.8, 0.05, 19, nil, 0.3)
part("Capital", 0.5, 0.0, 1, 0.12, 19, nil, 0.25)

-- big green 3D Spin! button + xN badge + timer line
local spinB = make("TextButton", { Name = "Spin", Text = "", AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.fromScale(0.5, 0.79),
	Size = UDim2.fromScale(0.44, 0.095), BackgroundColor3 = Color3.fromRGB(80, 210, 40), ZIndex = 14, AutoButtonColor = true }, panel)
corner(spinB, 0.5)
face(spinB, SPIN_ON, 4)
local spinGrad = spinB:FindFirstChildOfClass("UIGradient")
gloss(spinB, 14)
hardDrop(spinB, 0.55)
local spinT = text(spinB, { Text = "Spin!", Size = UDim2.fromScale(0.9, 0.7), Position = UDim2.fromScale(0.05, 0.15), ZIndex = 15 })
spinT.UIStroke.Thickness = 3
juicy(spinB, 1.04)
local info = text(panel, { Name = "Timer", Text = "", ZIndex = 14, AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.fromScale(0.5, 0.9),
	Size = UDim2.fromScale(0.62, 0.045), TextColor3 = hx("F3F5FA") })
info.UIStroke.Thickness = 2.5

-- v742 (owner-approved paid spins, Nov 6): blue Robux buy buttons flanking Spin! (prices/ids from
-- ShopConfig.Products). Paid-random-items rules: the buttons hide for policy-restricted players (the free daily
-- spin stays as the unpaid path), and the full odds are always one tap away via the ODDS pill.
local MarketplaceService = game:GetService("MarketplaceService")
local ShopConfig = require(RS:WaitForChild("ShopConfig"))
local BLUE3B = { hx("9FD8FF"), hx("4FAAF8"), hx("2E7FD1") }
local buyButtons = {}
local GREEN3P = { hx("46D466"), hx("2CB44C"), hx("1F9238") }
-- buy cards, built exactly like a Shop product card (ShopView.card): 3-stop gradient face + gloss lip +
-- hard drop, the item art BIG on a spinning sunburst at the left, title + green price chip on the right.
-- They sit at the wheel's left/right mid-height so the panel's sides are content, not empty margin.
local PURP3B = { hx("D98CFF"), hx("A95CF5"), hx("8240E8") }
local function miniWheel(parent, z) -- the wheel itself as the card's item art: sunburst behind, wedges, pearl rim, hub
	make("ImageLabel", { Name = "Rays", BackgroundTransparency = 1, Image = ART.rays, AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.fromScale(0.21, 0.5), Size = UDim2.fromScale(1.05, 1.05), SizeConstraint = Enum.SizeConstraint.RelativeYY,
		ImageTransparency = 0.45, ZIndex = z }, parent)
	local mw = make("CanvasGroup", { Name = "MiniWheel", AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.21, 0.5),
		Size = UDim2.fromScale(0.72, 0.72), SizeConstraint = Enum.SizeConstraint.RelativeYY, BackgroundColor3 = WHITE,
		BackgroundTransparency = 1, ZIndex = z + 1 }, parent)
	corner(mw, 0.5)
	for i, r in ipairs(Config.Rewards) do wedgeBars(mw, (i - 1) * SEG, SEG, skinOf(r), z + 1) end
	local ring = make("Frame", { Name = "Ring", AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5),
		Size = UDim2.fromScale(1, 1), BackgroundColor3 = WHITE, BackgroundTransparency = 1, ZIndex = z + 2 }, mw)
	corner(ring, 0.5)
	local rs = stroke(ring, 3, INK); rs.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
	local hub = make("Frame", { Name = "Hub", AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5),
		Size = UDim2.fromScale(0.24, 0.24), BackgroundColor3 = hx("F7BF3E"), ZIndex = z + 2 }, mw)
	corner(hub, 0.5)
	stroke(hub, 2)
end
local function buyButton(key, label, x, pal)
	local p = ShopConfig.Products and ShopConfig.Products[key]
	local has = p ~= nil and (p.productId or 0) > 0
	local b = make("TextButton", { Name = "Buy" .. key, Text = "", AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(x, 0.80),
		Size = UDim2.fromScale(0.24, 0.16), BackgroundColor3 = WHITE, ZIndex = 14, AutoButtonColor = true, Visible = has }, panel)
	corner(b, 0.16)
	face(b, pal, 4)
	gloss(b, 14)
	hardDrop(b, 0.55)
	miniWheel(b, 15)
	-- what you get, spelled out (top line, right of the art)
	local lt = text(b, { Text = label, AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.fromScale(0.62, 0.13),
		Size = UDim2.fromScale(0.56, 0.34), ZIndex = 16 })
	lt.UIStroke.Thickness = 2.5
	-- green price chip (bottom line), matching the Shop's price pills
	local chip = make("Frame", { Name = "Price", AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.fromScale(0.62, 0.53),
		Size = UDim2.fromScale(0.46, 0.36), BackgroundColor3 = hx("2CB44C"), ZIndex = 16, BorderSizePixel = 0 }, b)
	corner(chip, 0.5)
	face(chip, GREEN3P, 2)
	local isz = 0.62
	make("ImageLabel", { Name = "Robux", BackgroundTransparency = 1, Image = ART.robux_dark,
		AnchorPoint = Vector2.new(0, 0.5), Position = UDim2.fromScale(0.13, 0.5),
		Size = UDim2.fromScale(isz, isz), SizeConstraint = Enum.SizeConstraint.RelativeYY, ZIndex = 17 }, chip)
	local t = text(chip, { Text = tostring(p and p.price or "?"), AnchorPoint = Vector2.new(0, 0.5),
		Position = UDim2.fromScale(0.32, 0.5), Size = UDim2.fromScale(0.62, 0.72), ZIndex = 17 })
	t.UIStroke.Thickness = 2
	if key == "Spin10" then -- the Shop's gold NEW!/xN tag on the art's lower lip
		local tg = make("Frame", { Name = "Tag", AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.30, 0.78),
			Size = UDim2.fromScale(0.20, 0.22), BackgroundColor3 = WHITE, BorderSizePixel = 0, ZIndex = 18 }, b)
		corner(tg, 0.5)
		face(tg, GOLD3, 2)
		local tt = text(tg, { Text = "x10", Size = UDim2.fromScale(0.86, 0.66), Position = UDim2.fromScale(0.07, 0.17), ZIndex = 19 })
		tt.UIStroke.Thickness = 2
	end
	juicy(b, 1.05)
	b:SetAttribute("hasProduct", has)
	if has then b.Activated:Connect(function()
		if player:GetAttribute("PaidRandomRestricted") == true then return end
		pcall(function() remote:InvokeServer("status") end) -- refresh ownership/paid-odds state before the prompt
		pcall(function() MarketplaceService:PromptProductPurchase(player, p.productId) end)
	end) end
	table.insert(buyButtons, b)
end
buyButton("Spin1", "Buy 1 Spin", 0.15, BLUE3B)
buyButton("Spin10", "Buy 10 Spins", 0.85, PURP3B)
local function gateBuys()
	local restricted = player:GetAttribute("PaidRandomRestricted") == true
	for _, b in ipairs(buyButtons) do b.Visible = (not restricted) and b:GetAttribute("hasProduct") == true end
end
player:GetAttributeChangedSignal("PaidRandomRestricted"):Connect(gateBuys)
gateBuys()

-- the ODDS pill + popup (paid random items: exact numerical odds for every outcome, always accessible before buying)
local oddsPill = make("TextButton", { Name = "OddsPill", Text = "", AnchorPoint = Vector2.new(1, 0), Position = UDim2.fromScale(0.945, 0.145),
	Size = UDim2.fromScale(0.17, 0.045), BackgroundColor3 = hx("2A2740"), ZIndex = 18, AutoButtonColor = true }, panel)
corner(oddsPill, 0.5)
face(oddsPill, { hx("5A5578"), hx("3A3654"), hx("2A2740") }, 2)
hardDrop(oddsPill, 0.55)
local ot0 = text(oddsPill, { Text = "ODDS", Size = UDim2.fromScale(0.64, 0.66), Position = UDim2.fromScale(0.30, 0.17), ZIndex = 19 })
ot0.UIStroke.Thickness = 2
-- owner ask: the ODDS pill gets its own icon, a white "?" badge like the Codes pill's gift badge
local ob = make("Frame", { Name = "Icon", AnchorPoint = Vector2.new(0, 0.5), Position = UDim2.fromScale(0.08, 0.5),
	Size = UDim2.fromScale(0.62, 0.62), SizeConstraint = Enum.SizeConstraint.RelativeYY, BackgroundColor3 = WHITE, ZIndex = 19 }, oddsPill)
corner(ob, 0.3)
stroke(ob, 2)
local obq = text(ob, { Text = "?", Size = UDim2.fromScale(0.82, 0.82), Position = UDim2.fromScale(0.09, 0.05), ZIndex = 20, TextColor3 = hx("2A2740") })
obq.UIStroke.Enabled = false
juicy(oddsPill, 1.06)
local oddsPop = make("TextButton", { Name = "OddsPop", Text = "", AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.48),
	Size = UDim2.fromScale(0.9, 0.88), BackgroundColor3 = WHITE, Visible = false, ZIndex = 22, AutoButtonColor = false }, panel)
corner(oddsPop, 0.045)
face(oddsPop, { WHITE, hx("F6F8FC"), hx("E4E9F2") }, 4)
gloss(oddsPop, 22)
-- v4 fix: this drop shadow used to stay visible while the odds popup was hidden = the dark see-through box that sat
-- over the whole wheel; it now shows and hides with the popup
local oddsDrop = hardDrop(oddsPop, 0.55)
oddsDrop.Visible = false
oddsPop:GetPropertyChangedSignal("Visible"):Connect(function() oddsDrop.Visible = oddsPop.Visible end)
local ot = text(oddsPop, { Text = "SPIN ODDS", Size = UDim2.fromScale(0.8, 0.062), Position = UDim2.fromScale(0.1, 0.018), ZIndex = 23 })
ot.UIStroke.Thickness = 3
local function oddRow(label, y, h, muted)
	local row = text(oddsPop, { Text = label, Size = UDim2.fromScale(0.86, h), Position = UDim2.fromScale(0.07, y),
		ZIndex = 23, TextXAlignment = Enum.TextXAlignment.Left })
	row.UIStroke.Thickness = 2
	if muted then row.TextColor3 = MUTED row.UIStroke.Enabled = false end
	return row
end
for i, r in ipairs(Config.Rewards) do
	local label = r.kind == "mythic" and "MYTHICAL BLESSING (breakdown below)" or string.upper(r.label)
	oddRow(label .. "  -  " .. pct(r), 0.088 + (i - 1) * 0.056, 0.05)
end
-- the per-blessing breakdown only applies while a mythic-kind slice exists in the config
local hasMythic = false
for _, r in ipairs(Config.Rewards) do if r.kind == "mythic" then hasMythic = true end end
if hasMythic then oddRow("MYTHICAL BREAKDOWN - YOUR current odds:", 0.43, 0.042, true) end
-- per-player numeric rows, rebuilt whenever the owned-blessing attribute changes and on open:
-- the 1% mythic slice picks UNIFORMLY among the blessings you do NOT own (verified in
-- DailySpinServer): each remaining blessing = 1% / (#remaining), +10 Rolls at 1% once you own all.
local mythRows = {}
local function refreshMythRows()
	if not hasMythic then return end
	for _, row in ipairs(mythRows) do row:Destroy() end
	table.clear(mythRows)
	local ownedRaw = tostring(player:GetAttribute("DailySpinMythOwned") or "")
	local owned = {}
	for name in string.gmatch(ownedRaw, "[^,]+") do owned[name] = true end
	local left = {}
	for _, name in ipairs(Config.MythicalBlessings or {}) do
		if not owned[name] then left[#left + 1] = name end
	end
	local y = 0.478
	if #left == 0 then
		mythRows[#mythRows + 1] = oddRow("+10 Rolls (you own every Mythical)  -  1.00%", y, 0.046)
	else
		local each = 100 / 100 / #left -- fraction of the 1% slice, in percent
		for _, name in ipairs(left) do
			mythRows[#mythRows + 1] = oddRow(string.format("%s  -  %.2f%%", name, each), y, 0.046)
			y += 0.052
		end
	end
end
refreshMythRows()
player:GetAttributeChangedSignal("DailySpinMythOwned"):Connect(refreshMythRows)
if hasMythic then oddRow("Equal odds among your remaining blessings. Rounded to 2 decimals; all outcomes total 100%.", 0.66, 0.04, true) end
text(oddsPop, { Text = "tap to close", Size = UDim2.fromScale(0.5, 0.05), Position = UDim2.fromScale(0.25, 0.93), ZIndex = 23, TextColor3 = MUTED }).UIStroke.Enabled = false
oddsPill.Activated:Connect(function()
	oddsPop.Visible = true
	-- live ownership check so the paid odds are current even if another system granted a blessing
	task.spawn(function()
		pcall(function() remote:InvokeServer("status") end) -- server sets DailySpinMythOwned; the signal rebuilds the rows
		refreshMythRows()
	end)
end)
oddsPop.Activated:Connect(function() oddsPop.Visible = false end)

-- the result card (bigger + rainbow + spinning rays + sparkle burst for the jackpot)
local result = make("Frame", { Name = "Result", AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.45),
	Size = UDim2.fromScale(0.76, 0.36), BackgroundColor3 = Color3.fromRGB(80, 210, 40), Visible = false, ZIndex = 20 }, panel)
corner(result, 0.16)
local resStroke = face(result, PILL, 5)
local resGrad = result:FindFirstChildOfClass("UIGradient")
gloss(result, 20)
local resScale = make("UIScale", { Scale = 1 }, result)
local resRays = make("ImageLabel", { Name = "Rays", BackgroundTransparency = 1, Image = ART.rays, ImageColor3 = WHITE, ImageTransparency = 0.55,
	AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.fromScale(1.7, 1.7), ZIndex = 20, Visible = false }, result)
make("UIAspectRatioConstraint", { AspectRatio = 1 }, resRays)
local resBadge = make("Frame", { Name = "ResBadge", AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.fromScale(0.5, 0.04),
	Size = UDim2.fromScale(0.28, 0.28), BackgroundColor3 = WHITE, ZIndex = 21, BorderSizePixel = 0 }, result)
make("UIAspectRatioConstraint", { AspectRatio = 1, DominantAxis = Enum.DominantAxis.Height }, resBadge)
corner(resBadge, 0.5)
stroke(resBadge, 3)
local resIcon = text(resBadge, { Text = "", ZIndex = 22, AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.fromScale(0.7, 0.7) })
resIcon.UIStroke.Enabled = false
local resArt
local resTitle = text(result, { Text = "YOU WON!", ZIndex = 21, AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.fromScale(0.5, 0.36), Size = UDim2.fromScale(0.8, 0.14) })
local resText = text(result, { Text = "", ZIndex = 21, AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.fromScale(0.5, 0.52), Size = UDim2.fromScale(0.92, 0.18) })
resText.UIStroke.Thickness = 3
local resExtra = text(result, { Text = "", ZIndex = 21, AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.fromScale(0.5, 0.705), Size = UDim2.fromScale(0.9, 0.11),
	TextColor3 = LIT })
do -- v8 (Nov 7 day pass): a gold COLLECT pill instead of the faint "tap to close" line (tapping anywhere still closes)
	local cp = make("Frame", { Name = "Collect", AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.fromScale(0.5, 0.845), Size = UDim2.fromScale(0.34, 0.125),
		BackgroundColor3 = WHITE, ZIndex = 21 }, result)
	corner(cp, 0.5)
	face(cp, GOLD3, 3)
	text(cp, { Text = "COLLECT", ZIndex = 22, AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.fromScale(0.82, 0.74) })
	make("UIScale", { Name = "Pulse", Scale = 1 }, cp)
end
local resBtn = make("TextButton", { Text = "", BackgroundTransparency = 1, Size = UDim2.fromScale(1, 1), ZIndex = 22 }, result)

-- ===================== v5 layout (assistant, Nov 7 2026): one roomy spread, scale-based =====================
-- Panel coordinates are fractions of the panel (its aspect is pinned by panelAspect), so the same numbers hold on a
-- small phone and on a PC monitor. Landscape (every phone in this game, and PC): the wheel fills the left half, the
-- right-hand navy card stacks title -> timer -> Spin! -> the two paid cards -> the ODDS / Codes pills, each with its
-- own row and clear gaps. A tall window (portrait) gets the same pieces stacked: wheel on top, card below.
local function dropOf(o) return panel:FindFirstChild(o.Name .. "Drop") end
local function put(o, x, y, w, h, yy, dropPx)
	o.AnchorPoint = Vector2.new(0.5, 0.5)
	o.Position = UDim2.fromScale(x, y)
	o.Size = UDim2.fromScale(w, h)
	o.SizeConstraint = yy and Enum.SizeConstraint.RelativeYY or Enum.SizeConstraint.RelativeXY
	local d = (o == oddsPop) and oddsDrop or dropOf(o)
	if d and d ~= o then
		d.AnchorPoint = o.AnchorPoint
		d.Position = o.Position + UDim2.fromOffset(0, dropPx or 5)
		d.Size = o.Size
		d.SizeConstraint = o.SizeConstraint
	end
end
local titleDrop = panel:FindFirstChild("TitleDrop")
local buy1, buy10 = panel:FindFirstChild("BuySpin1"), panel:FindFirstChild("BuySpin10")
-- v6 (assistant, Nov 7 2026, owner: "I want the wheel above while the spin is below the wheel with other stuff"):
-- ONE stacked layout on every screen (phone landscape, PC, portrait): the title small on top, the wheel centred
-- under it, Spin! directly below the wheel, then centred rows on a navy card: timer, Buy 1 | Buy 10, ODDS | Codes.
-- Numbers are fractions of the panel (aspect 0.7, so W = 0.7 H); holder/close are RelativeYY (fractions of H).
-- v7 (assistant, Nov 7 2026, owner: "Still way too damn disorganized"): fewer pieces on ONE centre line. Small title + X on
-- top with the ODDS / Codes pills tucked into the top corners beside them (no row of their own), the wheel big and
-- centred, a wide gold Spin! right under it, one thin timer line, then Buy 1 | Buy 10 in one row exactly as wide as
-- Spin!. The navy card behind the rows is gone (no stray box). Column width C = 0.70 W, row gap G = 0.03 W.
local LAYOUTS = {
	stack = { aspect = 0.7, max = Vector2.new(640, 914), size = UDim2.fromScale(0.96, 0.96),
		title = { 0.5, 0.05, 0.28, 0.048 }, close = { 0.93, 0.05, 0.085, 0.085, true },
		odds = { 0.12, 0.05, 0.18, 0.046 }, codes = { 0.75, 0.05, 0.18, 0.046 },
		holder = { 0.5, 0.38, 0.46, 0.46, true },
		side = { 0.5, 0.86, 0.7, 0.11 },
		spin = { 0.5, 0.725, 0.70, 0.075 },
		info = { 0.5, 0.789, 0.66, 0.027 },
		buy1 = { 0.32, 0.878, 0.34, 0.105 }, buy10 = { 0.68, 0.878, 0.34, 0.105 },
		pop = { 0.5, 0.5, 0.94, 0.8 }, result = { 0.5, 0.38, 0.94, 0.36 } },
}
-- v(Nov 9 phone layouts p2): on a landscape phone the 0.7-aspect stack was ~260 px wide, so its rows drew 4-10 px text,
-- 17-28 px buttons and the X sat in Roblox's top bar. Phones keep the SAME stacked order (title, wheel, Spin!, timer,
-- Buy 1 | Buy 10) in a wider, shorter-to-the-top-bar box with taller rows. PC / tablet / console keep "stack" unchanged.
LAYOUTS.stackPhone = { aspect = 1.02, max = Vector2.new(640, 914), size = UDim2.fromScale(0.96, 0.96),
	title = { 0.5, 0.055, 0.34, 0.075 }, close = { 0.925, 0.06, 0.12, 0.12, true },
	odds = { 0.13, 0.06, 0.21, 0.1 }, codes = { 0.73, 0.06, 0.21, 0.1 },
	holder = { 0.5, 0.375, 0.5, 0.5, true },
	side = { 0.5, 0.86, 0.7, 0.11 },
	spin = { 0.5, 0.7, 0.6, 0.115 },
	info = { 0.5, 0.79, 0.62, 0.05 },
	buy1 = { 0.345, 0.895, 0.29, 0.13 }, buy10 = { 0.655, 0.895, 0.29, 0.13 },
	pop = { 0.5, 0.5, 0.94, 0.8 }, result = { 0.5, 0.38, 0.94, 0.36 } }
local okDPs, DPs = pcall(function() return require(RS:WaitForChild("DeviceProfile", 10)) end)
local SPIN_PHONE = okDPs and type(DPs) == "table" and DPs.IsPhone == true
local curLayout = nil
local function applyLayout(force)
	local cam = workspace.CurrentCamera
	local vp = cam and cam.ViewportSize or Vector2.new(1280, 720)
	local key = SPIN_PHONE and "stackPhone" or "stack" -- v6: the same stacked layout on every screen (phones: taller rows, see above)
	if SPIN_PHONE then
		-- phone: the box sits under Roblox's top bar (this ScreenGui ignores the inset), so the X and the pills are never under it
		local inset = 0
		pcall(function() inset = game:GetService("GuiService"):GetGuiInset().Y end)
		local L0 = LAYOUTS.stackPhone
		L0.size = UDim2.new(0.96, 0, 1, -(inset + 10))
		panel.Position = UDim2.new(0.5, 0, 0.5, math.floor(inset / 2))
		-- GuiCenterNov11 (task d36691c9): centred on the SCREEN, clear of the top bar on both sides (same rule as every panel)
		local gcb = RS:FindFirstChild("GuiCenterNov11")
		if gcb and gcb.Value == true then
			L0.size = UDim2.new(0.96, 0, 1, -(2 * inset + 12))
			panel.Position = UDim2.new(0.5, 0, 0.5, 0)
		end
		if key == curLayout and not force then panel.Size = L0.size return end
	end
	-- GuiLayoutNov11 (task 082312e6): PC / tablet / console get the phone rule too: the stacked box (0.96 of the FULL
	-- screen height before) is sized to the area below Roblox's top bar and centred in it, so at 1280x720 and smaller
	-- PC windows its top (title, X, ODDS/Codes pills) no longer sits under the top bar. Wheel and contents unchanged.
	local glS = RS:FindFirstChild("GuiLayoutNov11")
	local glSpin = (not SPIN_PHONE) and glS ~= nil and glS.Value == true
	if glSpin then
		local inset = 58
		pcall(function() inset = math.max(inset, game:GetService("GuiService"):GetGuiInset().Y) end)
		LAYOUTS.stack.size = UDim2.new(0.96, 0, 1, -(inset + 16))
		panel.Position = UDim2.new(0.5, 0, 0.5, math.floor(inset / 2))
		local gcb = RS:FindFirstChild("GuiCenterNov11") -- GuiCenterNov11: centred on the screen (see the phone branch)
		if gcb and gcb.Value == true then
			LAYOUTS.stack.size = UDim2.new(0.96, 0, 1, -(2 * inset + 32))
			panel.Position = UDim2.new(0.5, 0, 0.5, 0)
		end
		if key == curLayout and not force then panel.Size = LAYOUTS.stack.size return end
	end
	if key == curLayout and not force then return end
	curLayout = key
	local L = LAYOUTS[key]
	panelAspect.AspectRatio = L.aspect
	panelMax.MaxSize = L.max
	panel.Size = L.size
	local function P(o, t, dropPx) if o then put(o, t[1], t[2], t[3], t[4], t[5], dropPx) end end
	P(holder, L.holder)
	P(side, L.side)
	side.Visible = false -- v7: no card behind the rows
	P(titleT, L.title)
	if titleDrop then titleDrop.AnchorPoint = titleT.AnchorPoint titleDrop.Size = titleT.Size titleDrop.Position = titleT.Position + UDim2.fromOffset(0, 4) end
	P(closeB, L.close)
	P(info, L.info)
	P(spinB, L.spin)
	P(buy1, L.buy1)
	P(buy10, L.buy10)
	P(oddsPill, L.odds)
	P(codesBtn, L.codes)
	P(oddsPop, L.pop)
	P(result, L.result)
end
applyLayout(true)
local function hookCam()
	local cam = workspace.CurrentCamera
	if cam then cam:GetPropertyChangedSignal("ViewportSize"):Connect(function() applyLayout(false) end) end
end
hookCam()
workspace:GetPropertyChangedSignal("CurrentCamera"):Connect(function() hookCam() applyLayout(false) end)

-- ===================== v5: every other GUI off while the panel is open =====================
-- The game's own shared PanelHud (the one the Shop, Battle Pass, Blessings and Items panels use) does the switching:
-- on open it slides the lobby HUD away and turns off every other enabled ScreenGui in PlayerGui (and any that appear or
-- re-enable while open), keeping Roblox's TouchGui (thumbstick / jump), chat and the top bar; on close it turns back on
-- exactly the ones it turned off. It is tied to the panel's Visible, so EVERY way the panel closes (X, stepping out
-- of the circle, a round starting, dying, the Codes pill) gives the screen back.
local phud = nil
do
	local okPH, PH = pcall(function() return require(RS:WaitForChild("PanelHud", 10)) end)
	if okPH and type(PH) == "table" and PH.new then
		local okN, h = pcall(function() return PH.new(panelGui) end)
		if okN then phud = h end
	end
	if not phud then warn("[DailySpin] PanelHud missing: other GUIs stay up while the wheel is open") end
end
-- v7 HUD-restore fix (owner, Nov 7 11:07 AM: "whenever I step on it and exit out I still don't see the other GUIs").
-- Root cause: PanelHud marks the lobby HUD "round hidden" on EVERY RoundStart, for every client, and clears that only on
-- Intermission / ResetToLobby / a new character. A player who is in the LOBBY while a round runs (eliminated and sent
-- back, joined late, not picked) keeps the lobby HUD (LobbyHUDVisibility only hides it for players InRound), so when
-- this panel closed, PanelHud's restore skipped every HUD piece (Icons, coins, quests, ...) and they stayed gone.
-- Fix from this script only (PanelHud itself is untouched): a lobby player's "round hidden" flag is cleared before the
-- restore, the hide / restore is strictly paired (one hide per open, one restore per close, whatever path closes it),
-- and a safety net re-checks 0.5 / 1.5 / 3 s after every close and once a second: panel closed but the screen still
-- held = put it back.
local HR = { lastClose = -10, zoneWant = false, snap = nil, snapUntil = 0, held = false } -- v7 state (one local: register budget)
do
local PHS = nil -- PanelHud's shared state table (read; only owners / roundHidden repaired, see above)
local PH_SLIDE = { "HUD/Icons", "HUD/CurrencyContainer", "HUD/DailyRewardsButton", "HUD/IndexButton", "HUD/Icon", "QuestsGUI/Container" }
do
	local okPH, PH = pcall(function() return require(RS:WaitForChild("PanelHud", 10)) end)
	if okPH and type(PH) == "table" then
		if type(PH.state) == "function" then local ok, st = pcall(PH.state) if ok and type(st) == "table" then PHS = st end end
		if type(PH.SLIDE) == "table" then PH_SLIDE = PH.SLIDE end
	end
end
local function lobbyHudWanted() return player:GetAttribute("InRound") ~= true or player:GetAttribute("AFKMode") == true end
local function snapHud()
	local snap = {}
	for _, path in ipairs(PH_SLIDE) do
		local gn, cn = string.match(path, "^([^/]+)/(.+)$")
		local sg = gn and pg:FindFirstChild(gn)
		local o = sg and sg:FindFirstChild(cn)
		if sg and sg:IsA("ScreenGui") and o and o:IsA("GuiObject") and sg.Enabled and o.Visible then
			table.insert(snap, { sg = sg, o = o, pos = o.Position })
		end
	end
	return snap
end
HR.repair = function()
	if modal.Visible or not phud then return end
	if HR.held then HR.held = false pcall(function() phud:show() end) end
	if PHS and type(PHS.owners) == "table" then
		if PHS.owners[panelGui] then pcall(function() phud:show() end) end -- closed but still marked open
		if PHS.hidden ~= nil then
			-- the screen is still held: only by panels that are really open (their ScreenGui on)? else they are stale
			local live = false
			for owner in pairs(PHS.owners) do
				if typeof(owner) == "Instance" and owner ~= panelGui and owner.Parent and owner:IsA("ScreenGui") and owner.Enabled then live = true end
			end
			if not live then
				for owner in pairs(PHS.owners) do PHS.owners[owner] = nil end
				if lobbyHudWanted() then PHS.roundHidden = false end
				PHS.owners[panelGui] = true
				pcall(function() phud:show() end) -- PanelHud's own restore runs now (no panel left open)
			end
		end
	end
	-- the pieces that were up when we opened, still parked after the restore (lobby players only)
	if HR.snap and (PHS == nil or PHS.hidden == nil) and lobbyHudWanted() then
		for _, r in ipairs(HR.snap) do
			if r.o.Parent and r.sg.Parent == pg then
				if not r.sg.Enabled then r.sg.Enabled = true end
				if not r.o.Visible then r.o.Position = r.pos r.o.Visible = true end
			end
		end
	end
	if HR.snap and os.clock() > HR.snapUntil then HR.snap = nil end
end
local function hudSync()
	if not phud then return end
	if modal.Visible then
		if HR.held then return end -- already hidden for this open
		HR.held = true
		HR.snap, HR.snapUntil = snapHud(), math.huge
		pcall(function() phud:hide() end)
	else
		if not HR.held then return end -- nothing of ours to give back
		HR.held = false
		if PHS and lobbyHudWanted() then PHS.roundHidden = false end
		pcall(function() phud:show() end)
		HR.snapUntil = os.clock() + 3.2
		for _, d in ipairs({ 0.5, 1.5, 3.3 }) do task.delay(d, HR.repair) end
	end
end
modal:GetPropertyChangedSignal("Visible"):Connect(hudSync)
task.spawn(function()
	while panelGui.Parent do
		task.wait(1)
		if not modal.Visible then pcall(HR.repair) end
	end
end)
end

-- v8 (Nov 7 day pass): a small navy/gold reward toast at the top of the screen, for a prize won while the panel was
-- closed (a round started or the player died mid-spin). Its own ScreenGui, so it shows over the normal HUD.
HR.toast = function(idx, res)
	local r = Config.Rewards[idx]
	if not r then return end
	local old = pg:FindFirstChild("DailySpinToast")
	if old then old:Destroy() end
	local tg = make("ScreenGui", { Name = "DailySpinToast", ResetOnSpawn = false, IgnoreGuiInset = true, DisplayOrder = 60,
		ZIndexBehavior = Enum.ZIndexBehavior.Sibling }, pg)
	local card = make("Frame", { Name = "Card", AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.fromScale(0.5, -0.2),
		Size = UDim2.fromScale(0.5, 0.11), BackgroundColor3 = WHITE, BorderSizePixel = 0 }, tg)
	make("UIAspectRatioConstraint", { AspectRatio = 5.2 }, card)
	make("UISizeConstraint", { MaxSize = Vector2.new(560, 108) }, card)
	corner(card, 0.3)
	make("UIGradient", { Rotation = 90, Color = ColorSequence.new(hx("2C3B66"), hx("141C36")) }, card)
	local st = stroke(card, 3, hx("FFC83D"))
	st.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
	local chip = make("Frame", { Name = "Chip", AnchorPoint = Vector2.new(0, 0.5), Position = UDim2.fromScale(0.035, 0.5), Size = UDim2.fromScale(0.78, 0.78),
		SizeConstraint = Enum.SizeConstraint.RelativeYY, BackgroundColor3 = hx("F4F1E8"), BorderSizePixel = 0 }, card)
	corner(chip, 0.5)
	stroke(chip, 2, hx("FFC83D"))
	local img, gem = iconFor(r)
	if gem then gemIcon(chip, 0.8, 2)
	elseif img then make("ImageLabel", { BackgroundTransparency = 1, Image = img, ScaleType = Enum.ScaleType.Fit, AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.fromScale(0.86, 0.86) }, chip) end
	text(card, { Text = "DAILY SPIN", AnchorPoint = Vector2.new(0, 0), Position = UDim2.fromScale(0.25, 0.12), Size = UDim2.fromScale(0.7, 0.3),
		TextColor3 = hx("FFD86B"), TextXAlignment = Enum.TextXAlignment.Left })
	local what = string.upper(res.blessing or res.label or r.label or "A PRIZE")
	if r.kind == "coins" or r.kind == "rolls" then what = "+" .. what end
	if res.owned then what = what .. " (ALREADY OWNED)" end
	if res.preview then what = what .. " - PREVIEW" end
	text(card, { Text = "YOU WON " .. what, AnchorPoint = Vector2.new(0, 0), Position = UDim2.fromScale(0.25, 0.44), Size = UDim2.fromScale(0.7, 0.42),
		TextXAlignment = Enum.TextXAlignment.Left })
	sfx("Claim", 0.8)
	sfx("Success", 0.6)
	TweenService:Create(card, TweenInfo.new(0.45, Enum.EasingStyle.Back, Enum.EasingDirection.Out), { Position = UDim2.fromScale(0.5, 0.09) }):Play()
	task.delay(4.2, function()
		if not card.Parent then return end
		local tw = TweenService:Create(card, TweenInfo.new(0.35, Enum.EasingStyle.Quad, Enum.EasingDirection.In), { Position = UDim2.fromScale(0.5, -0.2) })
		tw:Play()
		tw.Completed:Wait()
		tg:Destroy()
	end)
end

-- confetti + flash live on the full-screen modal, above the panel
local fx = make("Frame", { Name = "FX", BackgroundTransparency = 1, Size = UDim2.fromScale(1, 1), ZIndex = 30 }, modal)
local flash = make("Frame", { Name = "Flash", BackgroundColor3 = WHITE, BackgroundTransparency = 1, Size = UDim2.fromScale(1, 1), ZIndex = 29 }, modal)

-- ===================== state + behaviour =====================
local spinning = false
local busy = false
local rainbowCard = false
local idlePhase = -1
-- v4 lobby step-on circle: inside = standing in it now; zoneOpened = the circle opened the panel; pendingClose =
-- they stepped out mid-spin, so the panel closes once the spin has finished
local zoneInside, zoneOpened, pendingClose = false, false, false
-- v7 HR.zoneWant: stood in the circle but the open had to wait (just closed); opens on the next tick it can

local function numAttr(n) local v = player:GetAttribute(n) return typeof(v) == "number" and v or 0 end
local function bonusSpins() return numAttr("DailySpinBonus") end
local function streakNow()
	local s, untilT = numAttr("DailySpinStreak"), numAttr("DailySpinStreakUntil")
	if untilT <= 0 or workspace:GetServerTimeNow() > untilT then return 0 end
	return s
end

local function refreshTexts()
	local left = secondsLeft()
	local free = left ~= nil and left <= 0
	local bonus = bonusSpins()
	local ready = free or (left ~= nil and bonus > 0)
	if left == nil then
		btnSub.Text = "..."
	elseif ready then
		btnSub.Text = "READY!"
	else
		btnSub.Text = "in " .. fmt(left)
	end
	pip.Visible = ready
	local spinsNow = (free and 1 or 0) + (left ~= nil and bonus or 0)
	if not spinning and not busy then
		spinT.Text = ("Spin!  x%d"):format(spinsNow)
		if ready then
			spinGrad.Color = seq3(SPIN_ON)
			info.Text = free and "free spin ready!" or "bonus spin ready!"
		else
			spinGrad.Color = seq3(SPIN_WAIT) -- v7: Spin! stays gold (a calmer gold while it is counting down)
			info.Text = left and ("next free spin " .. hms(left)) or "loading..."
		end
		local st = streakNow() -- v7: the streak rides the same thin line
		if st > 0 and info.Text ~= "loading..." then info.Text = info.Text .. ("   |   streak %d/%d"):format(math.min(st, DAYS), DAYS) end
	end
	return ready
end

-- rainbow + shimmer + result-card animation, only while the window is open
local t0 = os.clock()
RunService.RenderStepped:Connect(function()
	if not modal.Visible then return end
	local t = os.clock() - t0
	if rainbowGrad then rainbowGrad.Rotation = (t * 70) % 360 end
	for _, g in ipairs(gemGrads) do g.Rotation = (45 + t * 70) % 360 end
	if shimmerGrad then
		local p = (t % 2.2) / 2.2 -- sweep for 1.3 s, rest for 0.9 s
		shimmerGrad.Offset = Vector2.new(p < 0.6 and (-1 + 2 * p / 0.6) or 1, 0)
	end
	if rainbowCard and result.Visible then resGrad.Rotation = (t * 120) % 360 resRays.Rotation = (t * 40) % 360 end
	-- v4: the rim bulbs twinkle while the panel is idle (the spin ticks chase them while it turns)
	if not spinning then
		local ph = math.floor(t * 2.5) % 2
		if ph ~= idlePhase then
			idlePhase = ph
			for k, st in ipairs(studs) do st.BackgroundColor3 = (k % 2 == ph) and hx("FFF3CF") or hx("F7BF3E") end
		end
	end
end)

-- v7: a re-open waits out the HUD's 0.2 s slide-back (a hide mid-slide would snapshot it half-faded)
local function openWheel()
	if player:GetAttribute("InRound") == true then return end
	if modal.Visible then return end -- idempotent
	if os.clock() - HR.lastClose < 0.35 then return end
	result.Visible = false
	oddsPop.Visible = false
	applyLayout(false)
	modal.Visible = true
	refreshTexts()
	if not phud then sfx("PanelOpen", 0.6) end -- PanelHud plays its own soft open whoosh
	panelScale.Scale = 0.9
	TweenService:Create(panelScale, TweenInfo.new(0.2, Enum.EasingStyle.Back, Enum.EasingDirection.Out), { Scale = 1 }):Play()
	-- v(Nov 9 layout pass): controller / TV: the gamepad selection lands on Spin! when the wheel opens (the X stays selectable)
	pcall(function()
		local UIS = game:GetService("UserInputService")
		local GS = game:GetService("GuiService")
		local last = tostring(UIS:GetLastInputType())
		local con = okDPs and DPs and DPs.IsConsole == true -- v(Nov 9 console pass): a console counts before its pad reports in
		if con or (UIS.GamepadEnabled and (GS:IsTenFootInterface() or last:find("Gamepad"))) then
			task.delay(0.25, function() if modal.Visible and spinB.Visible then GS.SelectedObject = spinB end end)
		end
	end)
end
closeWheel = function()
	if spinning then return end
	zoneOpened = false
	if not modal.Visible then oddsPop.Visible = false return end -- idempotent
	HR.lastClose = os.clock()
	modal.Visible = false
	pcall(function() local GS = game:GetService("GuiService") if GS.SelectedObject and GS.SelectedObject:IsDescendantOf(panelGui) then GS.SelectedObject = nil end end)
	oddsPop.Visible = false
	if not phud then sfx("PanelClose", 0.6) end
	for _, c in ipairs(fx:GetChildren()) do c:Destroy() end
end
spinningNow = function() return spinning or busy end
-- v5: a round starting or the player dying closes the panel at once (even mid-spin: the prize is already the server's)
-- and so hands every other GUI back; the spin animation finishes off screen
local function forceClose()
	zoneOpened, pendingClose = false, false
	oddsPop.Visible = false
	if modal.Visible then
		HR.lastClose = os.clock()
		modal.Visible = false
		for _, c in ipairs(fx:GetChildren()) do c:Destroy() end
	end
	task.delay(0.5, HR.repair) -- v7 safety net
end

-- ---------- win effects ----------
local function confetti(count, big)
	local palette = {}
	for _, r in ipairs(Config.Rewards) do table.insert(palette, skinOf(r)[2]) end
	for h = 0, 5 do table.insert(palette, Color3.fromHSV(h / 6, 0.8, 1)) end
	table.insert(palette, WHITE)
	local rng = Random.new()
	for k = 1, count do
		local sx = big and (k % 3 == 0 and 0.08 or (k % 3 == 1 and 0.92 or 0.5)) or 0.5
		local sy = big and (k % 3 == 2 and 0.45 or 0.95) or 0.45
		local s = rng:NextNumber(0.008, big and 0.02 or 0.015)
		local bit = make("Frame", { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(sx, sy),
			Size = UDim2.fromScale(s, s * rng:NextNumber(1.4, 2.4)), Rotation = rng:NextNumber(0, 360), BorderSizePixel = 0,
			BackgroundColor3 = palette[rng:NextInteger(1, #palette)], ZIndex = 31 }, fx)
		make("UIAspectRatioConstraint", { AspectRatio = rng:NextNumber(0.4, 0.7), DominantAxis = Enum.DominantAxis.Width }, bit)
		if rng:NextNumber() < 0.3 then corner(bit, 0.5) end
		local peakX = sx + rng:NextNumber(-0.42, 0.42) * (sx == 0.5 and 1 or 0.6) + (sx < 0.5 and 0.2 or (sx > 0.5 and -0.2 or 0))
		local peakY = sy - rng:NextNumber(0.15, sy > 0.6 and 0.8 or 0.42)
		local up = rng:NextNumber(0.35, 0.6)
		local down = rng:NextNumber(1.1, 1.9)
		local delay = big and rng:NextNumber(0, 0.5) or rng:NextNumber(0, 0.12)
		task.delay(delay, function()
			if not bit.Parent then return end
			TweenService:Create(bit, TweenInfo.new(up, Enum.EasingStyle.Quad, Enum.EasingDirection.Out),
				{ Position = UDim2.fromScale(peakX, peakY) }):Play()
			task.wait(up)
			if not bit.Parent then return end
			TweenService:Create(bit, TweenInfo.new(down, Enum.EasingStyle.Quad, Enum.EasingDirection.In),
				{ Position = UDim2.fromScale(peakX + rng:NextNumber(-0.08, 0.08), 1.08), Rotation = bit.Rotation + rng:NextNumber(-720, 720),
					BackgroundTransparency = 0.25 }):Play()
			task.delay(down + 0.05, function() bit:Destroy() end)
		end)
	end
end

local function glowSlice(idx, pulses)
	local g = layer("WinGlow", 15)
	g.GroupTransparency = 1
	wedgeBars(g, (idx - 1) * SEG, SEG, WHITE, 15)
	local r = Config.Rewards[idx]
	local oldC, oldT = ringStroke.Color, ringStroke.Thickness
	ringStroke.Color = r.rainbow and hx("FF6FB5") or skinOf(r)[2]
	task.spawn(function()
		for p = 1, pulses do
			if r.rainbow then ringStroke.Color = Color3.fromHSV((p / pulses) % 1, 0.8, 1) end
			TweenService:Create(g, TweenInfo.new(0.22, Enum.EasingStyle.Sine), { GroupTransparency = 0.35 }):Play()
			TweenService:Create(ringStroke, TweenInfo.new(0.22, Enum.EasingStyle.Sine), { Thickness = 10 }):Play()
			for k, s in ipairs(studs) do s.BackgroundColor3 = (k + p) % 2 == 0 and LIT or hx("FFD43B") end
			task.wait(0.24)
			TweenService:Create(g, TweenInfo.new(0.26, Enum.EasingStyle.Sine), { GroupTransparency = 0.9 }):Play()
			TweenService:Create(ringStroke, TweenInfo.new(0.26, Enum.EasingStyle.Sine), { Thickness = 5 }):Play()
			task.wait(0.28)
		end
		g:Destroy()
		ringStroke.Color = oldC
		ringStroke.Thickness = oldT
		for _, s in ipairs(studs) do s.BackgroundColor3 = hx("FFD43B") end
	end)
end

local function showResult(idx, res)
	local r = Config.Rewards[idx]
	local isRainbow = r and r.rainbow and not res.fallback
	local isBlessing = r and r.kind == "blessing" and not res.fallback -- fixed-blessing jackpot slice (Judas); tag carries the catalog rarity
	rainbowCard = (isRainbow or isBlessing) == true -- jackpot card animation for the fixed blessing slice too
	resIcon.Text = ""
	if resArt then resArt:Destroy() resArt = nil end
	local img, gem = iconFor(r)
	if gem then
		resArt = gemIcon(resBadge, 0.8, 22)
	elseif img then
		resArt = make("ImageLabel", { Name = "IconArt", BackgroundTransparency = 1, Image = img, ScaleType = Enum.ScaleType.Fit,
			AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.fromScale(1.12, 1.12), ZIndex = 22 }, resBadge)
	else
		resIcon.Text = (r and r.emoji) or ""
	end
	if isRainbow or isBlessing then
		local tier = isRainbow and "MYTHICAL" or string.upper(r.tag or "LEGENDARY")
		resTitle.Text = tier .. "!!"
		resText.Text = string.upper(res.blessing or res.label or (tier .. " BLESSING"))
		resExtra.Text = res.owned and (tier .. " BLESSING - ALREADY OWNED") or res.equipped and (tier .. " BLESSING - EQUIPPED!") or (tier .. " BLESSING - IN YOUR INVENTORY")
		resGrad.Color = RUBY_SEQ
		resGrad.Rotation = 0
		resStroke.Thickness = 7
		resRays.Visible = true
	else
		resTitle.Text = "YOU WON!"
		resText.Text = string.upper(res.label or (r and r.label) or "A PRIZE")
		-- v8: say where the prize went, so the moment reads as "got it" (the server already paid it)
		local where = { coins = "ADDED TO YOUR COINS", rolls = "ADDED TO YOUR ROLLS", potion = "ADDED TO YOUR POTIONS" }
		resExtra.Text = (r and where[r.kind]) or ""
		resGrad.Color = seq3(r and skinOf(r) or PILL)
		resGrad.Rotation = 90
		resStroke.Thickness = 5
		resRays.Visible = false
	end
	if res.bonusGranted then
		resExtra.Text = "DAY " .. DAYS .. " STREAK! +1 BONUS SPIN"
	elseif tonumber(res.streak) and res.how == "free" and not isRainbow and not isBlessing then
		resExtra.Text = (resExtra.Text ~= "" and (resExtra.Text .. "   |   ") or "") .. "DAY " .. res.streak .. "/" .. DAYS .. " STREAK"
	end
	if res.preview then resExtra.Text = "PREVIEW - NOTHING WAS GRANTED" end
	result.Visible = true
	resScale.Scale = 0.4
	TweenService:Create(resScale, TweenInfo.new(isRainbow and 0.6 or 0.35, Enum.EasingStyle.Back, Enum.EasingDirection.Out),
		{ Scale = isRainbow and 1.12 or 1 }):Play()
	-- v8 reward moment: the icon badge pops in with a wobble, coin / roll amounts count up with soft ticks, a bright
	-- "success" chime lands with the card, and the COLLECT pill breathes until the card is closed
	resBadge.Rotation = -16
	TweenService:Create(resBadge, TweenInfo.new(0.7, Enum.EasingStyle.Elastic, Enum.EasingDirection.Out), { Rotation = 0 }):Play()
	sfx("Success", 0.75)
	local amt = r and math.floor(tonumber(r.amount) or 0) or 0
	if r and (r.kind == "coins" or r.kind == "rolls") and amt > 1 and not res.fallback then
		local unit = r.kind == "coins" and " COINS" or " ROLLS"
		local token = {}
		resText:SetAttribute("CountTok", tostring(token))
		task.spawn(function()
			local steps = 10
			for k = 1, steps do
				if not result.Visible or resText:GetAttribute("CountTok") ~= tostring(token) then return end
				resText.Text = "+" .. math.floor(amt * k / steps + 0.5) .. unit
				if k % 2 == 0 then sfx("Beep", 0.12, 1.4 + k * 0.06) end
				task.wait(0.05)
			end
		end)
	end
	local cp = result:FindFirstChild("Collect")
	local cs = cp and cp:FindFirstChild("Pulse")
	if cs then
		task.spawn(function()
			local up = true
			while result.Visible do
				TweenService:Create(cs, TweenInfo.new(0.55, Enum.EasingStyle.Sine), { Scale = up and 1.07 or 1 }):Play()
				up = not up
				task.wait(0.55)
			end
			cs.Scale = 1
		end)
	end
end

local function celebrate(idx, res)
	local r = Config.Rewards[idx]
	-- v8: the panel was closed mid-spin (a round started, the player died or walked off): the prize is already paid by
	-- the server, so say what it was in a small toast instead of a card on a hidden panel nobody sees
	if not modal.Visible then
		if HR.toast then pcall(HR.toast, idx, res) end
		return
	end
	local isRainbow = r and (r.rainbow or r.kind == "blessing") and not res.fallback -- jackpot-tier celebration for the fixed blessing slice too
	if isRainbow then
		flash.BackgroundTransparency = 0.15
		TweenService:Create(flash, TweenInfo.new(0.7, Enum.EasingStyle.Quad), { BackgroundTransparency = 1 }):Play()
		glowSlice(idx, 6)
		confetti(110, true)
		task.delay(0.9, function() if modal.Visible then confetti(80, true) end end)
		sfx("Rare", 0.9)
		sfx("Victory", 0.7)
		-- the whole wheel takes a little bounce
		local ws = wheel:FindFirstChildOfClass("UIScale") or make("UIScale", { Scale = 1 }, wheel)
		ws.Scale = 1.06
		TweenService:Create(ws, TweenInfo.new(0.5, Enum.EasingStyle.Elastic), { Scale = 1 }):Play()
	else
		glowSlice(idx, 3)
		confetti(res.bonusGranted and 70 or 45, false)
		sfx("Claim", 0.8)
	end
	task.wait(isRainbow and 0.7 or 0.45)
	showResult(idx, res)
end

-- ---------- the spin: an ease-out, and a slow creep past the rainbow on near-misses ----------
local function sliceUnderPointer()
	local theta = (-wheel.Rotation) % 360
	return math.floor(theta / SEG) % N + 1
end
local tickConn
local function startTicks()
	local last = sliceUnderPointer()
	tickConn = RunService.Heartbeat:Connect(function()
		local s = sliceUnderPointer()
		local lit = math.floor(os.clock() * 12) % 4
		for k, st in ipairs(studs) do st.BackgroundColor3 = (k % 4 == lit) and WHITE or hx("F7BF3E") end
		if s ~= last then
			last = s
			sfx("Beep", 0.18, 1.5)
			ptr.Rotation = -9
			TweenService:Create(ptr, TweenInfo.new(0.12, Enum.EasingStyle.Back, Enum.EasingDirection.Out), { Rotation = 0 }):Play()
		end
	end)
end
local function stopTicks() if tickConn then tickConn:Disconnect() tickConn = nil end ptr.Rotation = 0 end

local function rotFor(theta, cur, spins)
	-- the wheel rotation (spins whole turns past cur) that puts local angle theta under the top pointer
	local base = (-theta) % 360
	return cur + spins * 360 + ((base - cur) % 360)
end
local function tweenTo(rot, secs, style, dir)
	local tw = TweenService:Create(wheel, TweenInfo.new(secs, style, dir or Enum.EasingDirection.Out), { Rotation = rot })
	tw:Play()
	tw.Completed:Wait()
end

local function animateTo(idx)
	local rng = Random.new()
	local cur = wheel.Rotation % 360
	wheel.Rotation = cur
	local T = tonumber(Config.SpinSeconds) or 4.5
	local a0 = (idx - 1) * SEG
	-- the pointer passes slices in falling index order, so: slice RB+1 comes just before the rainbow, RB-1 just after it
	local before = RB and (RB % N + 1)
	local after = RB and ((RB - 2) % N + 1)
	startTicks()
	if RB and idx == RB then
		-- the big one: it almost stops on the slice before, waits... and creeps over onto the rainbow
		local theta = a0 + SEG - rng:NextNumber(5, 12)
		local stopA = rotFor(theta + SEG * 0.5, cur, 6)
		tweenTo(stopA, T, Enum.EasingStyle.Quart)
		task.wait(0.45)
		tweenTo(stopA + SEG * 0.5, 2.1, Enum.EasingStyle.Sine, Enum.EasingDirection.InOut)
	elseif RB and idx == after and rng:NextNumber() < 0.75 then
		-- near-miss past: it stops ON the rainbow... then slowly slips off into the next slice
		local theta = a0 + SEG - rng:NextNumber(2.5, 5)
		local creep = SEG * rng:NextNumber(0.55, 0.75)
		local stopA = rotFor(theta + creep, cur, 6)
		tweenTo(stopA, T, Enum.EasingStyle.Quart)
		task.wait(0.5)
		tweenTo(stopA + creep, 1.8, Enum.EasingStyle.Sine, Enum.EasingDirection.InOut)
	elseif RB and idx == before and rng:NextNumber() < 0.75 then
		-- near-miss short: a long slow tail that crawls up to the rainbow and stops a hair before it
		local theta = a0 + rng:NextNumber(2, 5)
		tweenTo(rotFor(theta, cur, 6), T + 1.6, Enum.EasingStyle.Quint)
	else
		local theta = a0 + SEG / 2 + rng:NextNumber(-0.3, 0.3) * SEG
		tweenTo(rotFor(theta, cur, 6), T, Enum.EasingStyle.Quint)
	end
	stopTicks()
	wheel.Rotation = wheel.Rotation % 360
end

local function doSpin()
	if spinning or busy then return end
	if not refreshTexts() then return end
	busy = true
	spinT.Text = "..."
	result.Visible = false
	sfx("Click", 0.7)
	local ok, res = pcall(function() return remote:InvokeServer("spin") end)
	busy = false
	if not ok or type(res) ~= "table" then
		info.Text = "spin failed, try again in a moment"
		refreshTexts()
		return
	end
	if not res.ok then
		info.Text = res.message or "not ready yet"
		refreshTexts()
		return
	end
	local idx = math.clamp(tonumber(res.index) or 1, 1, N)
	if not modal.Visible then celebrate(idx, res) refreshTexts() return end -- v8: closed while the server answered: toast now
	spinning = true
	spinT.Text = "Good luck!"
	info.Text = RB and "come on rainbow..." or "here it comes..." -- v8: there is no rainbow slice on the v3 wheel
	local aok, aerr = pcall(animateTo, idx)
	if not aok then warn("[DailySpin] animation: " .. tostring(aerr)) stopTicks() end
	spinning = false
	celebrate(idx, res)
	refreshTexts()
	if pendingClose then
		pendingClose = false
		task.delay(2.2, function() if not zoneInside and not spinning and modal.Visible then closeWheel() end end)
	end
end

-- lobby prop: the 3D spin wheel's ProximityPrompt fires this RemoteEvent; it is a second
-- entry point into this same panel (identical flow to the Shop's Spin tab / spin button).
local openRemote = RS:WaitForChild("OpenDailySpin", 10)
if openRemote then
	openRemote.OnClientEvent:Connect(function()
		if not spinning then openWheel() end
	end)
end

btn.Activated:Connect(openWheel)
closeB.Activated:Connect(closeWheel)
-- v(Nov 9 console pass): B on a controller closes the wheel like the X does (not while it is spinning; closeWheel checks)
game:GetService("UserInputService").InputBegan:Connect(function(input)
	if input.KeyCode == Enum.KeyCode.ButtonB and modal.Visible then pcall(closeWheel) end
end)
spinB.Activated:Connect(function() task.spawn(doSpin) end)
hubB.Activated:Connect(function() task.spawn(doSpin) end)
resBtn.Activated:Connect(function() result.Visible = false rainbowCard = false resRays.Visible = false end)

-- ---------- placement + visibility (event driven, no per-frame work) ----------
local hud, icons, spect
local function place()
	if not (hud and icons and spect and spect.Parent) then btn.Visible = false return end
	-- v7 (owner, Nov 7: "remove the spin GUI in the middle left with the other GUIs"): the HUD FREE SPIN button is
	-- retired; the lobby step-on circle is the only way in. The button is never shown (it was its own ScreenGui beside
	-- the Icons grid, so the grid itself has no gap).
	local show = false
	btn.Visible = show
	if not show then return end
	local o = gui.AbsolutePosition
	local sp, ss = spect.AbsolutePosition - o, spect.AbsoluteSize
	local ip, is = icons.AbsolutePosition - o, icons.AbsoluteSize
	local gap = math.max(6, math.floor(ss.Y * 0.15))
	local roomRight = (ip.X + is.X) - (sp.X + ss.X) - gap
	if roomRight >= ss.Y * 1.3 then
		-- phone grid: there is a free cell right of Spectate
		btn.Position = UDim2.fromOffset(sp.X + ss.X + gap, sp.Y)
		btn.Size = UDim2.fromOffset(roomRight, ss.Y)
	else
		btn.Position = UDim2.fromOffset(sp.X, sp.Y + ss.Y + gap)
		btn.Size = UDim2.fromOffset(ss.X, ss.Y)
	end
end
local function hook()
	hud = pg:WaitForChild("HUD")
	icons = hud:WaitForChild("Icons")
	spect = icons:WaitForChild("SpectateIconPanel")
	for _, o in ipairs({ spect, icons }) do
		o:GetPropertyChangedSignal("AbsolutePosition"):Connect(place)
		o:GetPropertyChangedSignal("AbsoluteSize"):Connect(place)
		o:GetPropertyChangedSignal("Visible"):Connect(place)
	end
	hud:GetPropertyChangedSignal("Enabled"):Connect(place)
	gui:GetPropertyChangedSignal("AbsolutePosition"):Connect(place)
	place()
end
task.spawn(hook)
pg.ChildAdded:Connect(function(c) if c.Name == "HUD" and c ~= hud then task.defer(hook) end end)

player:GetAttributeChangedSignal("InRound"):Connect(function()
	if player:GetAttribute("InRound") == true then forceClose() end
	place()
end)
for _, a in ipairs({ "DailySpinNext", "DailySpinBonus", "DailySpinStreak", "DailySpinStreakUntil" }) do
	player:GetAttributeChangedSignal(a):Connect(refreshTexts)
end

-- once a second: countdown text + a soft pulse while a spin is ready (only while the button is on screen)
local pulseUp = true
task.spawn(function()
	while gui.Parent do
		if btn.Visible or modal.Visible then
			local ready = refreshTexts()
			if ready and btn.Visible then
				TweenService:Create(btnScale, TweenInfo.new(0.5, Enum.EasingStyle.Sine), { Scale = pulseUp and 1.06 or 1 }):Play()
				pulseUp = not pulseUp
			elseif btnScale.Scale ~= 1 then
				btnScale.Scale = 1
			end
		end
		task.wait(1)
	end
end)

local function hookChar(ch)
	local hum = ch:WaitForChild("Humanoid", 15)
	if hum then hum.Died:Connect(forceClose) end
end
player.CharacterAdded:Connect(hookChar)
player.CharacterRemoving:Connect(forceClose)
if player.Character then task.spawn(hookChar, player.Character) end

-- ===================== v4: the lobby step-on circle (assistant, Nov 7 2026) =====================
-- LobbySpinWheel builds a glowing circle on the floor in front of the 3D wheel and publishes its centre and radius as
-- workspace attributes (works with StreamingEnabled). Standing in it opens this panel; stepping out closes it. A
-- horizontal-distance check with hysteresis (enter at R, leave at R + 0.8) every 0.1 s, so the edge never flickers.
-- Closing with the X while inside keeps it closed until the player steps out and back in.
local function zoneTick()
	local c = workspace:GetAttribute("DailySpinZone")
	local R = workspace:GetAttribute("DailySpinZoneR")
	if typeof(c) ~= "Vector3" or type(R) ~= "number" then return end
	local ch = player.Character
	local hrp = ch and ch:FindFirstChild("HumanoidRootPart")
	local hum = ch and ch:FindFirstChildOfClass("Humanoid")
	local nowIn = false
	if hrp and hum and hum.Health > 0 and player:GetAttribute("InRound") ~= true then
		local p = hrp.Position
		local d = Vector3.new(p.X - c.X, 0, p.Z - c.Z).Magnitude
		local dy = p.Y - c.Y
		nowIn = dy > -2 and dy < 12 and d <= (zoneInside and R + 0.8 or R)
	end
	if nowIn == zoneInside then
		if zoneInside and HR.zoneWant and not modal.Visible then
			openWheel()
			if modal.Visible then zoneOpened, HR.zoneWant = true, false end
		end
		return
	end
	zoneInside = nowIn
	if nowIn then
		pendingClose = false
		if not modal.Visible then
			openWheel()
			zoneOpened = modal.Visible
			HR.zoneWant = not modal.Visible
		end
	else
		HR.zoneWant = false
	end
	if (not nowIn) and zoneOpened then
		if not modal.Visible then
			zoneOpened = false
		elseif spinning or busy then
			pendingClose = true
		else
			closeWheel()
		end
	end
end
task.spawn(function()
	while gui.Parent do
		local ok, err = pcall(zoneTick)
		if not ok then warn("[DailySpin] zone: " .. tostring(err)) task.wait(2) end
		task.wait(0.1)
	end
end)

-- the circle's motion (client-side so it is smooth): gold arcs turn one way, pearl dashes the other, a glow pulse
-- breathes out from the centre, and the wheel's rim bulbs chase. Brighter + faster while you stand in it.
task.spawn(function()
	local m = workspace:WaitForChild("LobbySpinWheel", 120)
	if not m then return end
	local zone = m:WaitForChild("SpinZone", 60)
	if not zone then return end
	local c = workspace:GetAttribute("DailySpinZone")
	if typeof(c) ~= "Vector3" then return end
	local function collect(name)
		local g = zone:WaitForChild(name, 20)
		local list = {}
		if not g then return list end
		local pivot = CFrame.new(c)
		for _, p in ipairs(g:GetChildren()) do
			if p:IsA("BasePart") then table.insert(list, { p = p, rel = pivot:ToObjectSpace(p.CFrame), col = p.Color }) end
		end
		return list
	end
	local arcs, dash = collect("Arcs"), collect("Dash")
	local pulse = zone:FindFirstChild("Pulse")
	local glow = zone:FindFirstChild("Glow")
	if pulse then
		local s0 = pulse.Size
		task.spawn(function()
			while pulse.Parent do
				pulse.Size = Vector3.new(s0.X, 2, 2)
				pulse.Transparency = zoneInside and 0.15 or 0.35
				local R = (workspace:GetAttribute("DailySpinZoneR") or 5) * 2 - 0.4
				local tw = TweenService:Create(pulse, TweenInfo.new(zoneInside and 0.9 or 1.6, Enum.EasingStyle.Quad, Enum.EasingDirection.Out),
					{ Size = Vector3.new(s0.X, R, R), Transparency = 1 })
				tw:Play()
				tw.Completed:Wait()
				task.wait(zoneInside and 0.05 or 0.25)
			end
		end)
	end
	local bulbs = {}
	local wheelM = m:FindFirstChild("Wheel")
	local lights = wheelM and wheelM:FindFirstChild("Lights")
	if lights then
		for _, b in ipairs(lights:GetChildren()) do
			if b:IsA("BasePart") then bulbs[tonumber(b:GetAttribute("Idx")) or (#bulbs + 1)] = b end
		end
	end
	local pivot = CFrame.new(c)
	local aArc, aDash, lastStep, wasIn = 0, 0, -1, nil
	local WARM, GOLDB, HOT = hx("FFF3CF"), hx("FFC83D"), hx("FFFFFF")
	RunService.Heartbeat:Connect(function(dt)
		local cam = workspace.CurrentCamera
		if not cam or (cam.CFrame.Position - c).Magnitude > 220 then return end
		local fast = zoneInside
		aArc += dt * (fast and 1.9 or 0.8)
		aDash -= dt * (fast and 1.3 or 0.5)
		local ra, rd = pivot * CFrame.Angles(0, aArc, 0), pivot * CFrame.Angles(0, aDash, 0)
		for _, e in ipairs(arcs) do if e.p.Parent then e.p.CFrame = ra * e.rel end end
		for _, e in ipairs(dash) do if e.p.Parent then e.p.CFrame = rd * e.rel end end
		if wasIn ~= fast then
			wasIn = fast
			for _, e in ipairs(arcs) do e.p.Color = fast and hx("FFE58A") or e.col end
			if glow then glow.Color = fast and hx("FFE58A") or GOLDB end
		end
		local step = math.floor(os.clock() * (fast and 14 or 6))
		if step ~= lastStep and #bulbs > 0 then
			lastStep = step
			local n = #bulbs
			for k, b in ipairs(bulbs) do
				local lit = ((k - step) % 4) == 0
				b.Color = lit and HOT or ((k % 2 == 0) and WARM or GOLDB)
			end
			local _ = n
		end
	end)
end)

-- ===================== v8 PLAYTEST ONLY: a client-side preview of the reward moment =====================
-- The test account is on its 24 h cooldown, so the result card / toast can't be seen without a real spin. "/spinfx"
-- (SOP Test place only, the place owner and the test alt only) plays the wheel animation and the reward card for a
-- random slice ("/spinfx 3" = slice 3, "/spinfx toast 3" = the closed-panel toast). Purely visual: no server call, no
-- grant, the DataStore is never touched. Remove before the game goes public (like /ti).
task.spawn(function()
	local isTester = game.PlaceId == 0 --[[ID]] and (player.UserId == 0 --[[ID]]
		or (game.CreatorType == Enum.CreatorType.User and player.UserId == game.CreatorId))
	if isTester then
		local lastRun = 0
		local function preview(arg)
			if os.clock() - lastRun < 1 then return end
			lastRun = os.clock()
			arg = string.lower(arg or "")
			local n = tonumber(string.match(arg, "(%d+)"))
			local idx = math.clamp(n or Random.new():NextInteger(1, N), 1, N)
			local r = Config.Rewards[idx]
			local res = { ok = true, index = idx, label = r.label, how = "free", streak = 3, preview = true }
			if string.find(arg, "toast", 1, true) then HR.toast(idx, res) return end
			if spinning or busy then return end
			if not modal.Visible then openWheel() task.wait(0.5) end
			if not modal.Visible then return end
			spinning = true
			spinT.Text = "Good luck!"
			info.Text = "preview spin..."
			pcall(animateTo, idx)
			spinning = false
			celebrate(idx, res)
			refreshTexts()
		end
		local TCS = game:GetService("TextChatService")
		pcall(function()
			local cmd = Instance.new("TextChatCommand")
			cmd.Name = "SOPSpinPreviewCmd"
			cmd.PrimaryAlias = "/spinfx"
			cmd.Parent = TCS
			cmd.Triggered:Connect(function(src, msg)
				if src and src.UserId == player.UserId then task.spawn(preview, string.match(msg or "", "^%s*/spinfx%s*(.*)$")) end
			end)
		end)
	end
end)


-- ===================== v797 POLISH (assistant, Nov 8 2026 overnight, SOP Test): the Battle Pass look on the panel chrome + a living wheel =====================
-- Owner, Nov 8 12:32 AM: "make all the GUIs better ... effects innovation animations etc for all the GUIs ... the wheel the lobby the items".
-- Look only, all inside one task.spawn (this chunk sits near Luau's 200-local limit; no new top-level locals). The wheel, its
-- slices, prizes, odds, timer, the paid cards and every remote call are untouched (owner Nov 6: no white box behind the wheel - kept).
-- 1) the ODDS / CODES corner pills: white BP pills (white -> #F3F6FB, light stroke, navy text, soft navy drop) instead of dark navy
-- 2) the SPIN ODDS popup: navy / slate text on its white face (was white text with ink outlines), light stroke
-- 3) a soft gold halo + slow sunburst behind the wheel, breathing; the rim sparkles with 6 pooled twinkles
-- 4) the Spin! button breathes a gold glow while a spin is ready; a press squish lives on its UIScale (juicy)
-- 5) open: the wheel pops in (UIScale on its holder) and the halo blooms
-- One RenderStepped, only while the panel is open. Nothing is created per frame.
task.spawn(function()
	local NAVYT, SLATE, LINE, AREA, GOLDA = hx("1E2A4A"), hx("5A6785"), hx("DCE2EC"), hx("F3F6FB"), hx("F5B73B")
	local SC = ShopConfig and ShopConfig.Art or {}
	local GLOWIMG = SC.fx_softglow or ""
	local SPARKIMG = SC.fx_sparkle or SC.sparkle or ""
	local function whitePill(p)
		if not p then return end
		local g = p:FindFirstChildOfClass("UIGradient")
		if g then g.Color = ColorSequence.new(WHITE, AREA) end
		local s = p:FindFirstChildOfClass("UIStroke")
		if s then s.Thickness = 2 s.Color = LINE end
		for _, d in ipairs(p:GetDescendants()) do
			if d:IsA("TextLabel") then
				d.TextColor3 = NAVYT
				local st = d:FindFirstChildOfClass("UIStroke") if st then st.Enabled = false end
			elseif d:IsA("Frame") and d.Parent == p then
				d.BackgroundColor3 = AREA
				local st = d:FindFirstChildOfClass("UIStroke") if st then st.Color = LINE st.Thickness = 1.5 end
			end
		end
		local dr = panel:FindFirstChild(p.Name .. "Drop")
		if dr then dr.BackgroundColor3 = NAVYT dr.BackgroundTransparency = 0.86 end
	end
	pcall(whitePill, oddsPill)
	pcall(whitePill, codesBtn)
	pcall(function()
		local s = oddsPop:FindFirstChildOfClass("UIStroke") if s then s.Thickness = 2 s.Color = LINE end
		for _, d in ipairs(oddsPop:GetDescendants()) do
			if d:IsA("TextLabel") then
				local st = d:FindFirstChildOfClass("UIStroke")
				local muted = d.TextColor3 == MUTED
				d.TextColor3 = d.Text == "SPIN ODDS" and NAVYT or (muted and SLATE or NAVYT)
				if st then st.Enabled = false end
			end
		end
		local dr = panel:FindFirstChild("OddsPopDrop") if dr then dr.BackgroundColor3 = NAVYT dr.BackgroundTransparency = 0.82 end
	end)
	-- the halo + rays behind the wheel (children of the holder, drawn first: ZIndex 1)
	local halo = make("ImageLabel", { Name = "PolishHalo", BackgroundTransparency = 1, Image = GLOWIMG, ImageColor3 = GOLDA, ImageTransparency = 0.55,
		AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.fromScale(1.45, 1.45), ScaleType = Enum.ScaleType.Stretch, ZIndex = 1 }, holder)
	local rays = make("ImageLabel", { Name = "PolishRays", BackgroundTransparency = 1, Image = ART.rays, ImageColor3 = hx("FFE7A8"), ImageTransparency = 0.78,
		AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.fromScale(1.6, 1.6), ZIndex = 1 }, holder)
	local hsc = holder:FindFirstChildOfClass("UIScale") or make("UIScale", { Name = "PolishPop", Scale = 1 }, holder)
	local tw = {}
	for i = 1, 6 do
		tw[i] = make("ImageLabel", { Name = "PolishTwinkle" .. i, BackgroundTransparency = 1, Image = SPARKIMG, ImageColor3 = WHITE, ImageTransparency = 1,
			AnchorPoint = Vector2.new(0.5, 0.5), Size = UDim2.fromScale(0.07, 0.07), ZIndex = 40 }, holder)
		tw[i]:SetAttribute("ph", i * 1.37)
	end
	-- the Spin! glow (a sibling under the button)
	local sglow = make("ImageLabel", { Name = "PolishSpinGlow", BackgroundTransparency = 1, Image = GLOWIMG, ImageColor3 = GOLDA, ImageTransparency = 1,
		AnchorPoint = Vector2.new(0.5, 0.5), ScaleType = Enum.ScaleType.Stretch, ZIndex = math.max(1, spinB.ZIndex - 2) }, panel)
	local function placeGlow()
		sglow.Position = spinB.Position + UDim2.fromScale(0, spinB.Size.Y.Scale * 0.55)
		sglow.Size = UDim2.new(spinB.Size.X.Scale * 1.25, 0, spinB.Size.Y.Scale * 2.1, 0)
		sglow.SizeConstraint = spinB.SizeConstraint
	end
	placeGlow()
	spinB:GetPropertyChangedSignal("Position"):Connect(placeGlow)
	spinB:GetPropertyChangedSignal("Size"):Connect(placeGlow)
	local reducedP = function() return player:GetAttribute("ReducedMotion") == true end
	local conn
	local t1 = os.clock()
	local function stepP()
		local t = os.clock() - t1
		local busyNow = spinning or busy
		rays.Rotation = (rays.Rotation + (busyNow and 1.2 or 0.25)) % 360
		halo.ImageTransparency = 0.55 + 0.1 * math.sin(t * 1.6)
		local ready = (secondsLeft() or 1) <= 0 or bonusSpins() > 0
		sglow.ImageTransparency = (ready and not busyNow) and (0.55 + 0.15 * math.sin(t * 2.6)) or 1
		for i, s in ipairs(tw) do
			local ph = s:GetAttribute("ph") or i
			local c = (t * 0.5 + ph) % 3
			if c < 1 then
				local a = (ph * 57 + math.floor((t * 0.5 + ph) / 3) * 83) % 360
				local r = 0.47
				s.Position = UDim2.fromScale(0.5 + math.cos(math.rad(a)) * r, 0.5 + math.sin(math.rad(a)) * r)
				s.ImageTransparency = 0.15 + 0.85 * math.abs(c - 0.5) * 2
				s.Rotation = c * 90
			else
				s.ImageTransparency = 1
			end
		end
	end
	local function setLoop(on)
		if on and not reducedP() then
			if not conn then conn = RunService.RenderStepped:Connect(stepP) end
		else
			if conn then conn:Disconnect() conn = nil end
			sglow.ImageTransparency = 1
			for _, s in ipairs(tw) do s.ImageTransparency = 1 end
		end
	end
	modal:GetPropertyChangedSignal("Visible"):Connect(function()
		setLoop(modal.Visible)
		if modal.Visible and not reducedP() then
			hsc.Scale = 0.82
			TweenService:Create(hsc, TweenInfo.new(0.35, Enum.EasingStyle.Back, Enum.EasingDirection.Out), { Scale = 1 }):Play()
			halo.Size = UDim2.fromScale(0.9, 0.9)
			TweenService:Create(halo, TweenInfo.new(0.5, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), { Size = UDim2.fromScale(1.45, 1.45) }):Play()
		end
	end)
	player:GetAttributeChangedSignal("ReducedMotion"):Connect(function() setLoop(modal.Visible) end)
	setLoop(modal.Visible)
end)
