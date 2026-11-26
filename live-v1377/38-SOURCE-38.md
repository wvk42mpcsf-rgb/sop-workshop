# v1377 source pack 38

Dated Nov 26, 2026 reference, exported Nov 26. Not the current game. Redacted placeholders must never be deployed. These are excerpts from separate scripts, not one executable file. Use the script index to find every part and its original path. No code has been changed.

## s0442-part-1

Path: `StarterPlayer/StarterPlayerScripts/DailySpinClient.client.lua`

Class: LocalScript. Source line 1; part 1 of 1. Full script SHA-256: `5ea6fce6127a059a3fdaf5034e2fff85bf35712968eb268843e8b762aaf24f2f`.

````lua
-- DailySpinClient (Instinct v3 redesign, Nov 6 2026, SOP Test): the DAILY FREE SPIN button + wheel. Code-built UI;
-- no new image uploads: slice icons reuse the game's own approved art (Shop cash/roll icons, the potions set,
-- ShopStyle rays/sparkle, the Shop's red X). Emoji only as fallback for unknown kinds. Logic (server remote,
-- attributes, cooldown/streak reading, spin animation semantics, HUD placement) is unchanged from Tab's v2.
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

local FONT = Enum.Font.FredokaOne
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
	local base = { BackgroundTransparency = 1, Font = FONT, TextColor3 = WHITE, TextScaled = true, Text = "" }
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
local function hx(s) return Color3.fromHex(s) end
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
-- v4 (Tab, Nov 7, owner: "improve the wheel gui ... it lowk pretty bad"): navy / pearl / gold slices with jewel tones for
-- the rare ones, a gold rim with bulbs, a gold pillar pointer, a navy hub, a gold Spin button. Same table as the 3D wheel.
local SKIN = {
	sky = { hx("A8DCFF"), hx("63B6F5"), hx("3C8AD6") }, ruby = { hx("FF7F91"), hx("E2365A"), hx("A3173D") },
	purple = { hx("B992FF"), hx("8053E6"), hx("5B30B8") }, gold = { hx("FFE27A"), hx("F7BC3C"), hx("DA9114") },
	navy = { hx("4B5494"), hx("2F3772"), hx("1F2550") }, royal = { hx("6E9BF5"), hx("3F69CF"), hx("2949A3") },
	pearl = { hx("FFFFFF"), hx("F2EFE7"), hx("D8D2C2") },
}
local function skinOf(r)
 if r.kind=="xp" then return {hx("3AF5D6"),hx("0BBFAD"),hx("008F91")}end
 if r.kind=="spins" then return {hx("FF83D4"),hx("F53AA8"),hx("C61888")}end
 if r.kind=="potion" then
  return r.potion=="CelestialPotion" and {hx("55D5FF"),hx("159AF0"),hx("0769C9")}or {hx("C47BFF"),hx("953BEC"),hx("5F1EB4")}
 end
 if r.kind=="blessing" or r.rainbow or r.kind=="mythic" then return {hx("FF647D"),hx("E82F59"),hx("B30A36")}end
 if r.kind=="coins" then return {hx("FFC33D"),hx("FF951C"),hx("E2640A")}end
 if r.kind=="rolls" then return {hx("678FFF"),hx("355CF0"),hx("2434B8")}end
 return SKIN.navy
end
local NAVY_C, NAVY_DC = hx("2F3772"), hx("1F2550")
local GOLDRIM = { hx("FFE58A"), hx("F7BF3E"), hx("C98A12") }
local SPIN_ON = { hx("B3FF39"), hx("69EB13"), hx("25BE0B") }
local SPIN_WAIT = { hx("B3FF39"), hx("69EB13"), hx("25BE0B") }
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
 if r and r.kind=="xp" then return "rbxassetid://89540706322663",false end
 if r and r.kind=="spins" then return nil,false end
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
-- v5 (Tab, Nov 7, owner: "the gui is way too damn cramped ... whenever they look at the spin gui and is on that platform,
-- every other gui should dissapear until they get off of the spin gui"): the panel lives in its OWN ScreenGui
-- (DailySpinPanel) registered with the game's shared PanelHud, so while it is open every other ScreenGui is switched off
-- (the HUD slides away first) and exactly those come back when it closes; Roblox's touch controls + top bar stay.
-- The layout is a wide landscape spread: a big wheel on the left, one navy control card on the right.
local panelGui = make("ScreenGui", { Name = "DailySpinPanel", ResetOnSpawn = false, IgnoreGuiInset = true,
	ZIndexBehavior = Enum.ZIndexBehavior.Sibling, DisplayOrder = 7 }, pg)
pcall(function()panelGui.ScreenInsets=Enum.ScreenInsets.None panelGui.ClipToDeviceSafeArea=false end)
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
titleT.TextColor3 = WHITE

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
corner(codesBtn, 0.20)
face(codesBtn, { hx("A8A0FF"), hx("7F6BFF"), hx("6248F0") }, 4) -- v7: the same small navy pill as ODDS
hardDrop(codesBtn, 0.55)
-- v7: the same white icon chip as the ODDS pill's "?" (a "#" for codes), so the two corner pills match
local badge = make("Frame", { Name = "Badge", AnchorPoint = Vector2.new(0, 0.5), Position = UDim2.fromScale(0.08, 0.5), Size = UDim2.fromScale(0.62, 0.62), SizeConstraint = Enum.SizeConstraint.RelativeYY, BackgroundColor3 = WHITE, ZIndex = 19 }, codesBtn)
badge.BackgroundTransparency = 1
make("ImageLabel", {Name="CodeArt", BackgroundTransparency=1, Image="rbxassetid://115613909963626", Size=UDim2.fromScale(0.9,0.9), Position=UDim2.fromScale(0.05,0.05), ScaleType=Enum.ScaleType.Fit, ZIndex=20}, badge)
local ct1 = text(codesBtn, { Text = "CODES", Size = UDim2.fromScale(0.64, 0.66), Position = UDim2.fromScale(0.30, 0.17), ZIndex = 19 })
ct1.UIStroke.Thickness = 1.5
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
		task.spawn(function()
   local stable=0
   for attempt=1,30 do
    if not shop.Enabled then return end
    local list=shop:FindFirstChild("List",true)
    local target=list and list:IsA("ScrollingFrame") and list:FindFirstChild("Codes",true)
    if target and target:IsA("GuiObject") and target.AbsoluteSize.Y>0 and list.AbsoluteSize.Y>0 then
     local dy=target.AbsolutePosition.Y-list.AbsolutePosition.Y
     local maxY=math.max(0,list.AbsoluteCanvasSize.Y-list.AbsoluteSize.Y)
     local desired=math.clamp(list.CanvasPosition.Y+dy-8,0,maxY)
     if math.abs(desired-list.CanvasPosition.Y)<1 then stable+=1 else stable=0 end
     list.CanvasPosition=Vector2.new(0,desired)
     if stable>=3 then return end
    end
    task.wait(0.1)
   end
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
	Size = UDim2.fromScale(1, 1), BackgroundColor3 = NAVY_DC, BackgroundTransparency=1, ZIndex = 13 }, holder)
corner(wheel, 0.5)
local function layer(name, z)
	-- a full-wheel CanvasGroup so a gradient / transparency can act on one slice's bars as a whole
	local g = make("CanvasGroup", { Name = name, AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5),
		Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1, ZIndex = z }, wheel)
	return g
end
local sectorCache={}
local function sectorRows(a0,span,resolution,edgePad)
 edgePad=edgePad or 0
 local key=string.format("%.8f/%.8f/%d/%.8f",a0,span,resolution,edgePad)
 if sectorCache[key] then return sectorCache[key]end
 local rows={}
 local a,b=math.rad(a0),math.rad(a0+span)
 local ca,sa,cb,sb=math.cos(a),math.sin(a),math.cos(b),math.sin(b)
 for row=0,resolution-1 do
  local y=(row+0.5)/resolution-0.5
  local radius=math.sqrt(math.max(0,(0.5+edgePad)^2-y*y))
  local lo,hi=-radius,radius
  local function clip(A,B)
   if math.abs(A)<1e-10 then if B < -1e-10 then lo,hi=1,-1 end
   elseif A>0 then lo=math.max(lo,-B/A)
   else hi=math.min(hi,-B/A)end
  end
  -- Start ray <= point <= end ray, measured clockwise from the top.
  clip(ca,sa*y)
  clip(-cb,-sb*y)
  if hi-lo>1e-8 then table.insert(rows,{x=lo+0.5,y=row/resolution,w=hi-lo,h=1/resolution,mx=(lo+hi)/2,my=y})end
 end
 if edgePad==0 and(resolution==32 or resolution==256)then sectorCache[key]=rows end
 return rows
end
local function wedgeBars(parent,a0,span,color,z)
 local small=parent.Name=="MiniWheel"or parent.Name=="SpinRewardArt"or parent.Name=="OddsSpinArt"
 local frames={}
 local function fitRows()
  local size=parent.AbsoluteSize
  local resolution=small and 32 or 256
  if size and size.Y>0 then resolution=math.max(2,math.min(resolution,math.floor(size.Y)))end
  -- Extend only the outside arc beneath the existing circular CanvasGroup clip.
  -- Shared ray half-planes remain exact; this is not overlap between sectors.
  local edgePad=size and size.X>0 and 2/size.X or 2/resolution
  local rows=sectorRows(a0,span,resolution,edgePad)
  for i,r in ipairs(rows)do
   local frame=frames[i]
   if not frame then frame=make("Frame",{Name="SectorRow",BorderSizePixel=0,ZIndex=z},parent)frames[i]=frame end
   local c=color
   if type(color)=="table"and small then c=color[2]
   elseif type(color)=="table"then
    local t=r.y+r.h/2
    c=t<0.55 and color[1]:Lerp(color[2],t/0.55)or color[2]:Lerp(color[3],(t-0.55)/0.45)
   end
   frame.BackgroundColor3=c
   frame.Visible=true
   if size and size.X>0 and size.Y>0 then
    local x0,x1=math.floor(r.x*size.X+0.5000001),math.floor((r.x+r.w)*size.X+0.5000001)
    local y0,y1=math.floor(r.y*size.Y+0.5000001),math.floor((r.y+r.h)*size.Y+0.5000001)
    frame.Position=UDim2.fromScale(x0/size.X,y0/size.Y)
    frame.Size=UDim2.fromScale((x1-x0)/size.X,(y1-y0)/size.Y)
   else frame.Position=UDim2.fromScale(r.x,r.y)frame.Size=UDim2.fromScale(r.w,r.h)end
  end
  for i=#rows+1,#frames do frames[i].Visible=false end
 end
 if parent.GetPropertyChangedSignal then parent:GetPropertyChangedSignal("AbsoluteSize"):Connect(fitRows)end
 fitRows()
end
local function placed(angle,radius,props)
 local flip=angle%360>100 and angle%360<281
 local arm=make("Frame",{AnchorPoint=Vector2.new(0.5,0.5),Position=UDim2.fromScale(0.5,0.5),Size=UDim2.fromScale(1,1),BackgroundTransparency=1,Rotation=angle,ZIndex=props.ZIndex or 16},wheel)
 props.AnchorPoint=Vector2.new(0.5,0.5)
 props.Position=UDim2.fromScale(0.5,0.5-radius)
 props.Rotation=flip and 180 or 0
 local label=text(arm,props)
 local function fit()label.UIStroke.Thickness=math.clamp(label.AbsoluteSize.Y*0.065,0.8,1.6)end
 label:GetPropertyChangedSignal("AbsoluteSize"):Connect(fit)fit()
 return label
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
-- One reward-art owner for wheel, odds, result and off-screen award toast.
local function prizeArt(parent,r,z)
 local img,gem=iconFor(r)
 if img then
  local crop={
   ["rbxassetid://121257714311068"]={129,26,766,968},
   ["rbxassetid://112330622088522"]={98,14,834,990},
   ["rbxassetid://135712896651908"]={22,32,469,447},
   ["rbxassetid://89540706322663"]={19,20,474,453}
  }
  local sh=make("ImageLabel",{Name="IconDrop",BackgroundTransparency=1,Image=img,ScaleType=Enum.ScaleType.Fit,AnchorPoint=Vector2.new(0.5,0.5),Position=UDim2.new(0.5,1,0.5,2),Size=UDim2.fromScale(1.05,1.05),ImageColor3=DROP,ImageTransparency=0.55,ZIndex=z},parent)
  local art=make("ImageLabel",{Name="IconArt",BackgroundTransparency=1,Image=img,ScaleType=Enum.ScaleType.Fit,AnchorPoint=Vector2.new(0.5,0.5),Position=UDim2.fromScale(0.5,0.5),Size=UDim2.fromScale(1.05,1.05),ZIndex=z+1},parent)
  local c=crop[img]
  if c then for _,o in ipairs({sh,art})do o.ImageRectOffset=Vector2.new(c[1],c[2])o.ImageRectSize=Vector2.new(c[3],c[4])end end
 elseif gem then gemIcon(parent,0.78,z+1)
 elseif r and r.kind=="spins" then
  local mini=make("CanvasGroup",{Name="SpinRewardArt",BackgroundTransparency=1,Size=UDim2.fromScale(1.02,1.02),Position=UDim2.fromScale(-0.01,-0.01),ZIndex=z+1},parent)
  corner(mini,0.5)
  for i,reward in ipairs(Config.Rewards)do wedgeBars(mini,(i-1)*SEG,SEG,skinOf(reward),z+1)end
  local rim=make("Frame",{BackgroundTransparency=1,Size=UDim2.fromScale(1,1),ZIndex=z+2},mini)corner(rim,0.5)stroke(rim,2)
  local hub=make("Frame",{BackgroundColor3=WHITE,Size=UDim2.fromScale(0.32,0.32),Position=UDim2.fromScale(0.34,0.34),ZIndex=z+2},mini)corner(hub,0.5)face(hub,PILL,2)
 elseif r then text(parent,{Text=r.emoji or "",Size=UDim2.fromScale(0.8,0.8),Position=UDim2.fromScale(0.1,0.1),ZIndex=z+1}).UIStroke.Enabled=false end
end
local function iconBadge(angle,radius,r,z)
 local flip=angle%360>100 and angle%360<281
 local arm=make("Frame",{AnchorPoint=Vector2.new(0.5,0.5),Position=UDim2.fromScale(0.5,0.5),Size=UDim2.fromScale(1,1),BackgroundTransparency=1,Rotation=angle,ZIndex=z},wheel)
 make("ImageLabel",{Name="Rays",BackgroundTransparency=1,Image=ART.rays,AnchorPoint=Vector2.new(0.5,0.5),Position=UDim2.fromScale(0.5,0.5-radius),Size=UDim2.fromScale(0.20,0.20),ImageTransparency=0.7,ZIndex=z,Rotation=flip and 180 or 0},arm)
 local b=make("Frame",{Name="Badge",AnchorPoint=Vector2.new(0.5,0.5),Position=UDim2.fromScale(0.5,0.5-radius),Size=UDim2.fromScale(0.145,0.145),BackgroundTransparency=1,BorderSizePixel=0,ZIndex=z+1,Rotation=flip and 180 or 0},arm)
 prizeArt(b,r,z+1)
 return b
end
local rainbowGrad, shimmerGrad -- v741: no animated rainbow layer; the guards below simply never fire
for i, r in ipairs(Config.Rewards) do
	local a0 = (i - 1) * SEG
	local mid = a0 + SEG / 2
	wedgeBars(wheel, a0, SEG, skinOf(r), 13)
	-- chunky outlined % near the rim (its own zone, clear of the badge)
	local pctT = placed(mid,0.448,{Name="PrizeChance",Text=pct(r),Size=UDim2.fromScale(0.18,0.050),ZIndex=16})
	-- the glossy pop-out icon badge (middle zone), tag ribbon on its lower lip
	iconBadge(mid,0.255,r,16)
	-- the short reward text in its own band between % and icon: at this radius its 0.24 width stays ~0.08
	-- clear of both slice seams, and its band (0.3175-0.3625) never touches the badge (<=0.29) or the % (>=0.3875)
 local label=r.kind=="coins" and (tostring(r.amount).." CASH")or(r.short or r.label)
 local amt=placed(mid,0.380,{Name="PrizeName",Text=label,Size=UDim2.fromScale(0.265,0.060),ZIndex=16})

end
-- thin ink seams between slices, and a soft dark inner edge so the face looks rounded
-- No separate radial seam objects: the colored wedges meet directly, without heavy lines through the art.
local inner = make("Frame", { Name = "InnerEdge", AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5),
	Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1, ZIndex = 15 }, wheel)
corner(inner, 0.5)
local ie = stroke(inner, 2, Color3.new(0, 0, 0))
ie.Transparency = 1
ie.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
-- the Shop gloss over the top of the face (on the holder, so it stays put while the wheel turns)
local wgl = disc("WheelGloss", 1, WHITE, 15)
wgl.BackgroundTransparency = 0
make("UIGradient", { Rotation = 90, Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.93), NumberSequenceKeypoint.new(0.45, 0.98),
	NumberSequenceKeypoint.new(0.75, 1), NumberSequenceKeypoint.new(1, 1) }) }, wgl)

-- big green SPIN! hub (tapping it spins too)
local hubB = make("TextButton", { Name = "Hub", Text = "", AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5),
	Size = UDim2.fromScale(0.18, 0.18), BackgroundColor3 = Color3.fromRGB(70, 200, 40), ZIndex = 17, AutoButtonColor = true }, holder)
corner(hubB, 0.5)
face(hubB, PILL, 4)
gloss(hubB, 17)
hardDrop(hubB, 0.55)
if isImg(Config.HubImage) then make("ImageLabel", { Name = "HubArt", BackgroundTransparency = 1, Image = Config.HubImage, Size = UDim2.fromScale(1, 1), ZIndex = 18 }, hubB) end
local hubT = text(hubB, { Text = "SPIN", Size = UDim2.fromScale(0.74, 0.36), Position = UDim2.fromScale(0.13, 0.32), ZIndex = 18, TextColor3 = WHITE })
hubT.UIStroke.Thickness = 3
juicy(hubB, 1.07)

-- the pointer is a WHITE PILLAR like the game's own: a capital on top, a fluted shaft, a base, and a point that dips into
-- the rim; a light "round column" gradient, ink outlines and a soft shadow to the lower right. Code-built, no image.
local ptr = make("Frame", { Name = "Pointer", AnchorPoint = Vector2.new(0.5, 1), Position = UDim2.fromScale(0.5, 0.035),
	Size = UDim2.fromScale(0.1, 0.19), BackgroundTransparency = 1, Rotation = 0, ZIndex = 18 }, holder)
local COL = ColorSequence.new(WHITE,WHITE)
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
		BackgroundColor3 = hx("DCE3ED"), BackgroundTransparency = 0.25, BorderSizePixel = 0, ZIndex = 19 }, shaft)
end
part("Neck", 0.5, 0.11, 0.8, 0.05, 19, nil, 0.3)
part("Capital", 0.5, 0.0, 1, 0.12, 19, nil, 0.25)

-- big green 3D Spin! button + xN badge + timer line
local spinB = make("TextButton", { Name = "Spin", Text = "", AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.fromScale(0.5, 0.79),
	Size = UDim2.fromScale(0.44, 0.095), BackgroundColor3 = Color3.fromRGB(80, 210, 40), ZIndex = 14, AutoButtonColor = true }, panel)
corner(spinB, 0.20)
face(spinB, SPIN_ON, 4)
local spinGrad = spinB:FindFirstChildOfClass("UIGradient")
gloss(spinB, 14)
hardDrop(spinB, 0.55)
local spinT = text(spinB, { Text = "Spin!", Size = UDim2.fromScale(0.9, 0.7), Position = UDim2.fromScale(0.05, 0.15), ZIndex = 15 })
spinT.UIStroke.Thickness = 3
juicy(spinB, 1.04)
local info = text(panel, { Name = "Timer", Text = "", ZIndex = 14, AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.fromScale(0.5, 0.9),
	Size = UDim2.fromScale(0.62, 0.045), TextColor3 = hx("F3F5FA") })
info.UIStroke.Thickness = 2
info.BackgroundTransparency=0
info.BackgroundColor3=INK
corner(info,0.18)

-- v742 (owner-approved paid spins, Nov 6): blue Robux buy buttons flanking Spin! (prices/ids from
-- ShopConfig.Products). Paid-random-items rules: the buttons hide for policy-restricted players (the free daily
-- spin stays as the unpaid path), and the full odds are always one tap away via the ODDS pill.
local MarketplaceService = game:GetService("MarketplaceService")
local ShopConfig = require(RS:WaitForChild("ShopConfig"))
local BLUE3B = { hx("70CEFF"), hx("31A6F3"), hx("176DCF") }
local buyButtons = {}
local GREEN3P = { hx("46D466"), hx("2CB44C"), hx("1F9238") }
-- buy cards, built exactly like a Shop product card (ShopView.card): 3-stop gradient face + gloss lip +
-- hard drop, the item art BIG on a spinning sunburst at the left, title + green price chip on the right.
-- They sit at the wheel's left/right mid-height so the panel's sides are content, not empty margin.
local PURP3B = { hx("CE8BFF"), hx("A450F5"), hx("712DCE") }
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
		Size = UDim2.fromScale(0.24, 0.24), BackgroundColor3 = hx("62D424"), ZIndex = z + 2 }, mw)
	corner(hub, 0.5)
	stroke(hub, 2)
end
local function buyButton(key, label, x, pal)
	local p = ShopConfig.Products and ShopConfig.Products[key]
	local has = p ~= nil and (p.productId or 0) > 0
	local b = make("TextButton", { Name = "Buy" .. key, Text = "", AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(x, 0.80),
		Size = UDim2.fromScale(0.24, 0.16), BackgroundColor3 = WHITE, ZIndex = 14, AutoButtonColor = true, Visible = has }, panel)
	corner(b, 0.12)
	face(b, pal, 4)
	gloss(b, 14)
	hardDrop(b, 0.55)
	miniWheel(b, 15)
	-- what you get, spelled out (top line, right of the art)
	local lt = text(b, { Text = label, AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.fromScale(0.66, 0.08),
		Size = UDim2.fromScale(0.59, 0.34), ZIndex = 16 })
	lt.UIStroke.Thickness = 1.4
	-- green price chip (bottom line), matching the Shop's price pills
	local chip = make("Frame", { Name = "Price", AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.fromScale(0.66, 0.50),
		Size = UDim2.fromScale(0.56, 0.41), BackgroundColor3 = hx("2CB44C"), ZIndex = 16, BorderSizePixel = 0 }, b)
	corner(chip, 0.5)
	face(chip, GREEN3P, 2)
	local isz = 0.62
	do local sw15 = RS:FindFirstChild("GuiRedesignNov15") if sw15 and sw15:IsA("BoolValue") and sw15.Value == true then isz = 0.7 end end -- GuiRedesignNov15: bigger Robux icon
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
buyButton("Spin1", "1 SPIN", 0.15, BLUE3B)
buyButton("Spin10", "10 SPINS", 0.85, PURP3B)
local function gateBuys()
	local restricted = player:GetAttribute("PaidRandomRestricted") == true
	for _, b in ipairs(buyButtons) do b.Visible = (not restricted) and b:GetAttribute("hasProduct") == true end
end
player:GetAttributeChangedSignal("PaidRandomRestricted"):Connect(gateBuys)
gateBuys()

-- the ODDS pill + popup (paid random items: exact numerical odds for every outcome, always accessible before buying)
local oddsPill = make("TextButton", { Name = "OddsPill", Text = "", AnchorPoint = Vector2.new(1, 0), Position = UDim2.fromScale(0.945, 0.145),
	Size = UDim2.fromScale(0.17, 0.045), BackgroundColor3 = hx("2A2740"), ZIndex = 18, AutoButtonColor = true }, panel)
corner(oddsPill, 0.20)
face(oddsPill, SKY3, 4)
hardDrop(oddsPill, 0.55)
local ot0 = text(oddsPill, { Text = "ODDS", Size = UDim2.fromScale(0.64, 0.66), Position = UDim2.fromScale(0.30, 0.17), ZIndex = 19 })
ot0.UIStroke.Thickness = 1.5
-- owner ask: the ODDS pill gets its own icon, a white "?" badge like the Codes pill's gift badge
local ob = make("Frame", { Name = "Icon", AnchorPoint = Vector2.new(0, 0.5), Position = UDim2.fromScale(0.08, 0.5),
	Size = UDim2.fromScale(0.62, 0.62), SizeConstraint = Enum.SizeConstraint.RelativeYY, BackgroundColor3 = WHITE, ZIndex = 19 }, oddsPill)
ob.BackgroundTransparency = 1
make("ImageLabel", {Name="OddsArt", BackgroundTransparency=1, Image=KIND_ICONS.roll1, Size=UDim2.fromScale(0.9,0.9), Position=UDim2.fromScale(0.05,0.05), ScaleType=Enum.ScaleType.Fit, ZIndex=20}, ob)
do
 local function headerSlots(button, icon, label)
  local function fit()
   local h=button.AbsoluteSize.Y
   local n=math.max(16,math.floor(h*0.72))
   icon.SizeConstraint=Enum.SizeConstraint.RelativeXY
   local total=math.min(button.AbsoluteSize.X-16,n+8+button.AbsoluteSize.X*0.54)
   local left=(button.AbsoluteSize.X-total)/2
   icon.Position=UDim2.new(0,left,0.5,0)
   icon.Size=UDim2.fromOffset(n,n)
   label.Position=UDim2.new(0,left+n+8,0.15,0)
   label.Size=UDim2.new(0,total-n-8,0.7,0)
  end
  button:GetPropertyChangedSignal("AbsoluteSize"):Connect(fit)
  fit()
 end
 headerSlots(codesBtn,badge,ct1)
 headerSlots(oddsPill,ob,ot0)
end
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
 local row=make("Frame",{Name="OddsReward"..i,Position=UDim2.fromScale(0.05,0.13+(i-1)*0.105),Size=UDim2.fromScale(0.9,0.088),BackgroundColor3=WHITE,BorderSizePixel=0,ZIndex=23},oddsPop)
 corner(row,0.16)
 face(row,{WHITE,hx("F3F5FA"),hx("DCE1EC")},2)
 local art=make("Frame",{Name="RewardArtSlot",AnchorPoint=Vector2.new(0.5,0.5),Position=UDim2.fromScale(0.08,0.5),Size=UDim2.fromScale(0.72,0.72),SizeConstraint=Enum.SizeConstraint.RelativeYY,BackgroundTransparency=1,ZIndex=24},row)
 prizeArt(art,r,24)
 local label=r.kind=="mythic" and "MYTHICAL BLESSING" or string.upper(r.label)
 local name=text(row,{Name="RewardName",Text=label,TextColor3=INK,TextXAlignment=Enum.TextXAlignment.Left,Position=UDim2.fromScale(0.17,0.15),Size=UDim2.fromScale(0.57,0.7),ZIndex=24})
 name.UIStroke.Enabled=false
 local chance=text(row,{Name="Chance",Text=pct(r),TextColor3=INK,Position=UDim2.fromScale(0.77,0.15),Size=UDim2.fromScale(0.21,0.7),ZIndex=24})
 chance.UIStroke.Enabled=false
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
text(oddsPop, { Text = "TAP TO CLOSE", Size = UDim2.fromScale(0.5, 0.05), Position = UDim2.fromScale(0.25, 0.93), ZIndex = 23, TextColor3 = MUTED }).UIStroke.Enabled = false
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

-- ===================== v5 layout (Tab, Nov 7 2026): one roomy spread, scale-based =====================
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
-- v6 (Tab, Nov 7 2026, owner: "I want the wheel above while the spin is below the wheel with other stuff"):
-- ONE stacked layout on every screen (phone landscape, PC, portrait): the title small on top, the wheel centred
-- under it, Spin! directly below the wheel, then centred rows on a navy card: timer, Buy 1 | Buy 10, ODDS | Codes.
-- Numbers are fractions of the panel (aspect 0.7, so W = 0.7 H); holder/close are RelativeYY (fractions of H).
-- v7 (Tab, Nov 7 2026, owner: "Still way too damn disorganized"): fewer pieces on ONE centre line. Small title + X on
-- top with the ODDS / Codes pills tucked into the top corners beside them (no row of their own), the wheel big and
-- centred, a wide gold Spin! right under it, one thin timer line, then Buy 1 | Buy 10 in one row exactly as wide as
-- Spin!. The navy card behind the rows is gone (no stray box). Column width C = 0.70 W, row gap G = 0.03 W.
local LAYOUTS = {
 stack = {aspect=0.78,max=Vector2.new(640,914),size=UDim2.fromScale(0.96,0.96),
  title={0.5,0.035,0.60,0.058},close={0.93,0.04,0.075,0.075,true},
  odds={0.25,0.112,0.36,0.06},codes={0.75,0.112,0.36,0.06},
  holder={0.5,0.42,0.425,0.425,true},side={0.5,0.86,0.8,0.11},
  spin={0.5,0.735,0.80,0.08},info={0.5,0.815,0.80,0.048},
  buy1={0.2925,0.91,0.385,0.11},buy10={0.7075,0.91,0.385,0.11},
  pop={0.5,0.52,0.94,0.82},result={0.5,0.42,0.94,0.36}}
}
LAYOUTS.stackPhone={aspect=0.70,max=Vector2.new(640,914),size=UDim2.fromScale(0.96,0.96),
 title={0.5,0.035,0.60,0.065},close={0.93,0.035,0.065,0.065,true},
 odds={0.25,0.12,0.36,0.075},codes={0.75,0.12,0.36,0.075},
 holder={0.5,0.425,0.40,0.40,true},side={0.5,0.86,0.8,0.11},
 spin={0.5,0.735,0.80,0.10},info={0.5,0.82,0.80,0.055},
 buy1={0.2925,0.925,0.385,0.12},buy10={0.7075,0.925,0.385,0.12},
 pop={0.5,0.52,0.94,0.82},result={0.5,0.43,0.94,0.36}}
LAYOUTS.phoneWide={aspect=2.25,max=Vector2.new(1100,490),size=UDim2.fromScale(0.96,0.96),
 title={0.5,0.055,0.52,0.085},close={0.955,0.055,0.09,0.09,true},
 odds={0.625,0.235,0.21,0.12},codes={0.865,0.235,0.21,0.12},
 holder={0.223,0.555,0.70,0.70,true},side={0.75,0.6,0.43,0.5},
 spin={0.745,0.46,0.45,0.17},info={0.745,0.60,0.45,0.075},
 buy1={0.625,0.80,0.21,0.22},buy10={0.865,0.80,0.21,0.22},
 pop={0.5,0.54,0.88,0.85},result={0.5,0.54,0.70,0.65}}
-- GuiRedesignNov15: phone landscape layout. The right-hand controls sit INSIDE the navy "Side" card (it was hidden) and the two
-- paid cards are bigger. Only positions / sizes of existing pieces; same buttons, same remotes, same prices. false = v7 layout.
do
	local sw15 = RS:FindFirstChild("GuiRedesignNov15")
	if sw15 and sw15:IsA("BoolValue") and sw15.Value == true then
		LAYOUTS.phoneWide = {aspect=2.25,max=Vector2.new(1100,490),size=UDim2.fromScale(0.96,0.96),
		 title={0.5,0.055,0.52,0.085},close={0.955,0.06,0.10,0.10,true},
		 odds={0.628,0.255,0.215,0.115},codes={0.862,0.255,0.215,0.115},
		 holder={0.223,0.555,0.70,0.70,true},side={0.745,0.565,0.47,0.80},
		 spin={0.745,0.43,0.44,0.17},info={0.745,0.565,0.44,0.07},
		 buy1={0.628,0.77,0.215,0.25},buy10={0.862,0.77,0.215,0.25},
		 pop={0.5,0.54,0.88,0.85},result={0.5,0.54,0.70,0.65}}
	end
end
local okDPs, DPs = pcall(function() return require(RS:WaitForChild("DeviceProfile", 10)) end)
local SPIN_PHONE = okDPs and type(DPs) == "table" and DPs.IsPhone == true
local curLayout = nil
local function applyLayout(force)
 local cam=workspace.CurrentCamera
 local vp=cam and cam.ViewportSize or Vector2.new(1280,720)
 local key=SPIN_PHONE and(vp.X>vp.Y and "phoneWide"or "stackPhone")or "stack"
 curLayout=key
 local L=LAYOUTS[key]
 local safe=okDPs and DPs.Safe or {}
 local inset=Vector2.new(0,0)
 pcall(function()inset=game:GetService("GuiService"):GetGuiInset()end)
 local mx=math.max(10,safe.Left or 0,safe.Right or 0)+6
 local my=math.max(inset.Y,safe.Top or 0,safe.Bottom or 0)+10
 local roomW,roomH=math.max(1,vp.X-2*mx),math.max(1,vp.Y-2*my)
 local h=math.min(roomH,roomW/L.aspect,L.max.Y)
 local w=h*L.aspect
 panelAspect.AspectRatio=L.aspect
 panelMax.MaxSize=L.max
 panel.Size=UDim2.fromOffset(w,h)
 -- AbsolutePosition uses the coordinate origin below the topbar, while vp is screen space.
 local root=modal.AbsolutePosition
 local visualTop=math.min(L.title[2]-L.title[4]/2,L.holder[2]-L.holder[3]*0.655)
 local visualBottom=math.max(L.buy1[2]+L.buy1[4]/2,L.holder[2]+L.holder[3]*0.62)
 local correctionY=((visualTop+visualBottom)/2-0.5)*h
 panel.Position=UDim2.fromOffset(vp.X/2-root.X-inset.X,vp.Y/2-root.Y-inset.Y-correctionY)

	local function P(o, t, dropPx) if o then put(o, t[1], t[2], t[3], t[4], t[5], dropPx) end end
	P(holder, L.holder)
	P(side, L.side)
	do -- GuiRedesignNov15: the phone layout has its card back (v7 hid it); every other layout keeps v7
		local sw15 = RS:FindFirstChild("GuiRedesignNov15")
		side.Visible = (sw15 ~= nil and sw15:IsA("BoolValue") and sw15.Value == true and curLayout == "phoneWide")
	end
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
modal:GetPropertyChangedSignal("AbsolutePosition"):Connect(function()applyLayout(true)end)
modal:GetPropertyChangedSignal("AbsoluteSize"):Connect(function()applyLayout(true)end)
do
 local heading=make("Frame",{Name="TitleBacking",AnchorPoint=Vector2.new(0.5,0.5),BackgroundColor3=hx("1F2550"),BackgroundTransparency=0.02,BorderSizePixel=0,ZIndex=17},panel)
 corner(heading,0.18)
 local function fitHeading()
  heading.Position=titleT.Position
  heading.Size=titleT.Size+UDim2.fromOffset(16,8)
 end
 titleT:GetPropertyChangedSignal("Position"):Connect(fitHeading)
 titleT:GetPropertyChangedSignal("Size"):Connect(fitHeading)
 fitHeading()
end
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
local HR = { presentEpoch=0, noticeUntil=0, noticeText=nil, lastClose = -10, zoneWant = false, snap = nil, snapUntil = 0, held = false } -- v7 state (one local: register budget)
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
	prizeArt(chip,r,2)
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

do
 local sheen=make("Frame",{Name="SpinShine",Size=UDim2.fromScale(1,1),BackgroundColor3=WHITE,BackgroundTransparency=0.78,BorderSizePixel=0,ZIndex=15},spinB)
 corner(sheen,0.20)
 local sg=make("UIGradient",{Rotation=25,Transparency=NumberSequence.new({NumberSequenceKeypoint.new(0,1),NumberSequenceKeypoint.new(0.43,1),NumberSequenceKeypoint.new(0.50,0.1),NumberSequenceKeypoint.new(0.57,1),NumberSequenceKeypoint.new(1,1)})},sheen)
 local wheelShine=make("Frame",{Name="WheelShine",BackgroundColor3=WHITE,BackgroundTransparency=0.73,Size=UDim2.fromScale(1,1),ZIndex=15},wheel)
 corner(wheelShine,0.5)
 local wg=make("UIGradient",{Rotation=35,Transparency=NumberSequence.new({NumberSequenceKeypoint.new(0,1),NumberSequenceKeypoint.new(0.38,1),NumberSequenceKeypoint.new(0.5,0.1),NumberSequenceKeypoint.new(0.62,1),NumberSequenceKeypoint.new(1,1)})},wheelShine)
 local animated={}
 for _,o in ipairs(wheel:GetDescendants())do if o:IsA("ImageLabel") and o.Name=="IconArt" then table.insert(animated,{o,o.Position})end end
 local elapsed=0
 RunService.RenderStepped:Connect(function(dt)
  if not modal.Visible then return end
  local reduced=player:GetAttribute("ReducedMotion")==true
  if reduced then
   sheen.Visible=false
   wheelShine.Visible=false
   for _,rec in ipairs(animated)do rec[1].Position=rec[2]end
   return
  end
  sheen.Visible=true
  wheelShine.Visible=true
  elapsed+=math.min(dt,0.1)
  sg.Offset=Vector2.new((elapsed%3.6)/1.8-1,0)
  wg.Offset=Vector2.new((elapsed%5)/2.5-1,0)
  for i,rec in ipairs(animated)do rec[1].Position=rec[2]+UDim2.fromScale(0,math.sin(elapsed*2.1+i*0.7)*0.025)end
 end)
 modal:GetPropertyChangedSignal("Visible"):Connect(function()
  if not modal.Visible or player:GetAttribute("ReducedMotion")==true then return end
  for i,o in ipairs({codesBtn,oddsPill,spinB,buy1,buy10})do
   if o then local scale=o:FindFirstChildOfClass("UIScale") if scale then scale.Scale=0.90 task.delay(i*0.025,function()if modal.Visible then TweenService:Create(scale,TweenInfo.new(0.28,Enum.EasingStyle.Back,Enum.EasingDirection.Out),{Scale=1}):Play()end end)end end
  end
 end)
end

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
			info.Text = free and "FREE SPIN READY!" or "BONUS SPIN READY!"
		else
			spinGrad.Color = seq3(SPIN_WAIT) -- v7: Spin! stays gold (a calmer gold while it is counting down)
			info.Text = left and ("NEXT FREE SPIN  " .. hms(left)) or "LOADING SPIN..."
		end

	end
 if HR.noticeText and os.clock()<HR.noticeUntil then info.Text=HR.noticeText end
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
	HR.presentEpoch+=1
 HR.noticeUntil=0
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
 HR.presentEpoch+=1
 if HR.cancelGlow then HR.cancelGlow()end
 result.Visible=false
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
 pcall(function()local GS=game:GetService("GuiService")if GS.SelectedObject and GS.SelectedObject:IsDescendantOf(panelGui)then GS.SelectedObject=nil end end)
	zoneOpened, pendingClose = false, false
	oddsPop.Visible = false
	if modal.Visible then
		HR.lastClose = os.clock()
  HR.presentEpoch+=1
  if HR.cancelGlow then HR.cancelGlow()end
  result.Visible=false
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

HR.cancelGlow=function()
 for _,tw in ipairs(HR.glowTweens or {})do tw:Cancel()end
 HR.glowTweens={}
 HR.glowEpoch=(HR.glowEpoch or 0)+1
 if HR.winGlow then HR.winGlow.Visible=false end
 if HR.glowBase then ringStroke.Color=HR.glowBase[1]ringStroke.Thickness=HR.glowBase[2]HR.glowBase=nil end
end
local function glowSlice(idx, pulses)
 HR.cancelGlow()
 HR.glowEpoch=(HR.glowEpoch or 0)+1
 local epoch=HR.glowEpoch
 local function play(o,seconds,properties)
  local tw=TweenService:Create(o,TweenInfo.new(seconds,Enum.EasingStyle.Sine),properties)
  table.insert(HR.glowTweens,tw)tw:Play()
 end
 local g=HR.winGlow
 if not g then g=layer("WinGlow",15)HR.winGlow=g HR.glowRows={}end
 local rows=sectorRows((idx-1)*SEG,SEG,256)
 for i,r in ipairs(rows)do
  local frame=HR.glowRows[i]
  if not frame then frame=make("Frame",{Name="GlowRow",BackgroundColor3=WHITE,BorderSizePixel=0,ZIndex=15},g)HR.glowRows[i]=frame end
  frame.Position=UDim2.fromScale(r.x,r.y)frame.Size=UDim2.fromScale(r.w,r.h)frame.Visible=true
 end
 for i=#rows+1,#HR.glowRows do HR.glowRows[i].Visible=false end
 g.Visible=true
 g.GroupTransparency=1
	local r = Config.Rewards[idx]
	if not HR.glowBase then HR.glowBase={ringStroke.Color,ringStroke.Thickness}end
 local oldC,oldT=HR.glowBase[1],HR.glowBase[2]
	ringStroke.Color = r.rainbow and hx("FF6FB5") or skinOf(r)[2]
	task.spawn(function()
		for p = 1, pulses do
   if HR.glowEpoch~=epoch then return end
			if r.rainbow then ringStroke.Color = Color3.fromHSV((p / pulses) % 1, 0.8, 1) end
			play(g,0.22,{GroupTransparency=0.35})
			play(ringStroke,0.22,{Thickness=10})
			for k, s in ipairs(studs) do s.BackgroundColor3 = (k + p) % 2 == 0 and LIT or hx("FFD43B") end
			task.wait(0.24)
   if HR.glowEpoch~=epoch then return end
			play(g,0.26,{GroupTransparency=0.9})
			play(ringStroke,0.26,{Thickness=5})
			task.wait(0.28)
		end
  if HR.glowEpoch~=epoch then return end
		g.Visible=false
		ringStroke.Color = oldC
		ringStroke.Thickness = oldT
  HR.glowBase=nil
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
 resArt=make("Frame",{Name="ResultRewardArt",BackgroundTransparency=1,AnchorPoint=Vector2.new(0.5,0.5),Position=UDim2.fromScale(0.5,0.5),Size=UDim2.fromScale(0.8,0.8),ZIndex=22},resBadge)
 prizeArt(resArt,r,22)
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
		local where = { xp="ADDED TO YOUR BATTLE PASS",spins="ADDED TO YOUR SPINS", coins = "ADDED TO YOUR COINS", rolls = "ADDED TO YOUR ROLLS", potion = "ADDED TO YOUR POTIONS" }
		resExtra.Text = (r and where[r.kind]) or ""
		resGrad.Color = seq3(r and skinOf(r) or PILL)
		resGrad.Rotation = 90
		resStroke.Thickness = 5
		resRays.Visible = false
	end
	if res.bonusGranted then
		resExtra.Text = "+1 BONUS SPIN"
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
 local epoch=HR.presentEpoch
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
		task.delay(0.9, function() if modal.Visible and HR.presentEpoch==epoch then confetti(80, true) end end)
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
 if not modal.Visible or HR.presentEpoch~=epoch then if HR.toast then pcall(HR.toast,idx,res)end return end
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
 if oddsPop.Visible or result.Visible then return end
	if spinning or busy then return end
	if not refreshTexts() then return end
	busy = true
 local requestEpoch=HR.presentEpoch
 HR.noticeUntil=0
	spinT.Text = "..."
	result.Visible = false
	sfx("Click", 0.7)
	local ok, res = pcall(function() return remote:InvokeServer("spin") end)
	busy = false
	if not ok or type(res) ~= "table" then
		HR.noticeText="SPIN FAILED - TRY AGAIN"
  HR.noticeUntil=os.clock()+3
		refreshTexts()
		return
	end
	if not res.ok then
		HR.noticeText=res.message or "NOT READY YET"
  HR.noticeUntil=os.clock()+3
		refreshTexts()
		return
	end
	local idx = math.clamp(tonumber(res.index) or 1, 1, N)
	if not modal.Visible or HR.presentEpoch~=requestEpoch then if HR.toast then pcall(HR.toast,idx,res)end refreshTexts() return end
	spinning = true
	spinT.Text = "Good luck!"
	info.Text = RB and "come on rainbow..." or "here it comes..." -- v8: there is no rainbow slice on the v3 wheel
	local aok, aerr = pcall(animateTo, idx)
	if not aok then warn("[DailySpin] animation: " .. tostring(aerr)) stopTicks() end
 local cok,cerr=pcall(celebrate,idx,res)
 spinning = false
 if not cok then warn("[DailySpin] reward presentation: "..tostring(cerr)) if HR.toast then pcall(HR.toast,idx,res)end end
	refreshTexts()
	if pendingClose then
		pendingClose = false
		local epoch=HR.presentEpoch
  task.delay(2.2, function() if HR.presentEpoch==epoch and not zoneInside and not spinning and modal.Visible then closeWheel() end end)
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

-- ===================== v4: the lobby step-on circle (Tab, Nov 7 2026) =====================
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
	local isTester = game.PlaceId == <place id> and (player.UserId == 11820914401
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


-- ===================== v797 POLISH (Tab, Nov 8 2026 overnight, SOP Test): the Battle Pass look on the panel chrome + a living wheel =====================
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
	local NAVYT, SLATE, LINE, AREA, GOLDA = hx("1E2A4A"), hx("5A6785"), INK, hx("F3F6FB"), hx("62D424")
	local SC = ShopConfig and ShopConfig.Art or {}
	local GLOWIMG = SC.fx_softglow or ""
	local SPARKIMG = SC.fx_sparkle or SC.sparkle or ""
	-- Header cards keep the saturated Shop faces and ink borders above.
	pcall(function()
		local s = oddsPop:FindFirstChildOfClass("UIStroke") if s then s.Thickness = 4 s.Color = LINE end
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
	local rays = make("ImageLabel", { Name = "PolishRays", BackgroundTransparency = 1, Image = ART.rays, ImageColor3 = hx("B6FF6A"), ImageTransparency = 0.78,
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
````

## s0443-part-1

Path: `StarterPlayer/StarterPlayerScripts/DeviceLayout.client.lua`

Class: LocalScript. Source line 1; part 1 of 1. Full script SHA-256: `6fbfbb19ea48ea8234d07cd31495e480d1b1f54f1f088129243b8ae7590a8488`.

````lua
--!nocheck
-- DeviceLayout (StarterPlayerScripts) — applies ReplicatedStorage.DeviceProfile to the HUD.
-- Added by Tab, Oct 9 2026. Only layout/scale is touched here: no gameplay, no remotes, no colours.
-- Everything is idempotent and re-applied whenever a GUI (re)appears or the screen changes.
-- v305 (lane A, Oct 17 2026, real-client retest of v303): while spectating the SPECTATE button shrinks and sits beside the
-- Spectate panel's right end (not over the spectated view, away from the chat); otherwise the v301 spot.
-- v301 (lane A, Oct 17 2026, real-client retest of v300): the SPECTATE button moves from the bottom of the left icon column
-- (where Roblox's chat window, with its invisible tabs row, covered it and took its clicks) to the BOTTOM CENTRE of the
-- screen, above the Spectate panel's spot and the hotbar's spot, on every device (v301SpectateSpot). On mouse/keyboard
-- screens the round's WATER bar sits higher so its "WATER n%" label stays above the chat's top line (v301WaterBottom).

-- v658 (Nov 3 2026): SPECTATE is back under the left icon column (the pre-v301 spot); see layoutLobby.

-- v319 (overnight lane, Oct 18 2026): controller hints (GamepadHints, bottom-left) keep clear of the 7-slot hotbar (v316).

local Players = game:GetService("Players")
local RS = game:GetService("ReplicatedStorage")
local GuiService = game:GetService("GuiService")

local DP = require(RS:WaitForChild("DeviceProfile"))
local okHP_, HP_ = pcall(function() return require(game:GetService("ReplicatedStorage"):WaitForChild("HudPlan", 10)) end)
local function gfx() return okHP_ and HP_ ~= nil and HP_.on() end -- GuiFixNov11b (task e3b33d95): the HUD screen plan (ReplicatedStorage.HudPlan)
local player = Players.LocalPlayer
local pg = player:WaitForChild("PlayerGui")

local function find(guiName, ...)
	local g = DP.gui(pg, guiName)
	if not g then return nil end
	local cur = g
	for _, n in ipairs({...}) do
		cur = cur and cur:FindFirstChild(n)
	end
	return cur, g
end

-- screen-space Y (0 = very top of the screen) -> offset inside a ScreenGui
local function screenYToLocal(g, y)
	return y - DP.TopInset - g.AbsolutePosition.Y
end

local function setInsets(g)
	if g and g:IsA("ScreenGui") then
		-- keep HUDs out of the notch / home bar (top bar area stays usable)
		pcall(function() g.ScreenInsets = Enum.ScreenInsets.DeviceSafeInsets end)
	end
end

-- remember a property's design value the first time we see it
local function base(obj, prop)
	local key = "DP_Base_" .. prop
	local v = obj:GetAttribute(key)
	if v == nil then
		v = obj[prop]
		obj:SetAttribute(key, v)
	end
	return v
end

-- ======================================================================
-- 1) TOUCH CLUSTER: item + ability buttons arranged around Roblox's jump
-- ======================================================================
local function layoutTouch()
	local itemBtn, csGui = find("ControlSystem", "TouchItemButton")
	local itemHint = find("ControlSystem", "MobileItemHint")
	local abil, kaGui = find("KitAbilityUI", "AbilityBtn")
	local tip = find("KitAbilityUI", "Tooltip")

	-- keyboard shortcut hints (v11): the "Q" key cap on the ability button and an "F1" cap beside the "?" help
	-- button only show for keyboard players (they mean nothing on touch or a controller)
	do
		local U = game:GetService("UserInputService")
		local showKeys = U.KeyboardEnabled and not DP.IsTouch and not DP.IsConsole
		if abil then
			for _, c in ipairs(abil:GetChildren()) do
				if c:IsA("TextLabel") and c.Text == "Q" then c.Visible = showKeys end
			end
		end
		local helpBtn = find("ControlSystem", "HelpButton")
		if helpBtn then
			local cap = helpBtn:FindFirstChild("DP_KeyHint")
			if not cap then
				cap = Instance.new("TextLabel")
				cap.Name = "DP_KeyHint"
				cap.AnchorPoint = Vector2.new(1, 0.5)
				cap.Position = UDim2.new(0, -5, 0.5, 0)
				cap.Size = UDim2.fromOffset(24, 16)
				cap.BackgroundColor3 = Color3.fromRGB(30, 35, 50)
				cap.BackgroundTransparency = 0.25
				cap.Font = Enum.Font.FredokaOne
				cap.Text = "F1"
				cap.TextSize = 12
				cap.TextColor3 = Color3.new(1, 1, 1)
				local cr = Instance.new("UICorner"); cr.CornerRadius = UDim.new(0, 5); cr.Parent = cap
				cap.Parent = helpBtn
			end
			cap.Visible = showKeys
		end
	end

	if not DP.IsTouch then
		-- restore PC/console design positions (and enlarge for console)
		if abil then
			local bs = base(abil, "Size")
			local k = DP.IsConsole and DP.HudScale or 1
			abil.Size = UDim2.fromOffset(bs.X.Offset * k, bs.Y.Offset * k)
			abil.Position = base(abil, "Position")
			abil.AnchorPoint = base(abil, "AnchorPoint")
			local ic = abil:FindFirstChild("Icon") or abil:FindFirstChildWhichIsA("TextLabel")
			if ic then ic.TextSize = math.floor(base(ic, "TextSize") * k) end
		end
		if tip then
			tip.Position = base(tip, "Position")
			tip.AnchorPoint = base(tip, "AnchorPoint")
		end
		return
	end

	local jp, js = DP.jumpRect()
	local t = DP.TouchSize
	local gap = DP.IsPhone and 8 or 12

	if itemBtn and csGui then
		local p = DP.toLocal(csGui, Vector2.new(jp.X - gap - t, jp.Y + js.Y - t))
		itemBtn.AnchorPoint = Vector2.new(0.5, 0.5)
		itemBtn.Position = UDim2.fromOffset(p.X + t / 2, p.Y + t / 2)
		itemBtn.Size = UDim2.fromOffset(t, t)
		itemBtn:SetAttribute("DP_Size", UDim2.fromOffset(t, t))
		if itemHint then
			itemHint.AnchorPoint = Vector2.new(0.5, 1)
			itemHint.Position = UDim2.fromOffset(p.X + t / 2, p.Y - 2)
			itemHint.Size = UDim2.fromOffset(math.max(t, 70), 16)
		end
	end
	if abil and kaGui then
		base(abil, "Size"); base(abil, "Position"); base(abil, "AnchorPoint")
		local p = DP.toLocal(kaGui, Vector2.new(jp.X + js.X / 2 - t / 2, jp.Y - gap - t))
		abil.AnchorPoint = Vector2.new(0.5, 0.5)
		abil.Position = UDim2.fromOffset(p.X + t / 2, p.Y + t / 2)
		abil.Size = UDim2.fromOffset(t, t)
		local ic = abil:FindFirstChild("Icon") or abil:FindFirstChildWhichIsA("TextLabel")
		if ic then ic.TextSize = math.floor(base(ic, "TextSize") * t / 68) end
		if tip then
			base(tip, "Position"); base(tip, "AnchorPoint")
			tip.AnchorPoint = Vector2.new(1, 1)
			tip.Position = UDim2.fromOffset(p.X + t, p.Y - 6)
		end
	end
end

-- ======================================================================
-- 2) IN-ROUND HUD (RoundUI)
-- ======================================================================
-- v301: the top (screen y) of the tallest Roblox chat window a mouse/keyboard screen can show bottom-left: Roblox's
-- default height (30 % of the screen, or its measured size at full scale) + the invisible tabs row above it (48 px, the
-- real-client retest) + the input bar below (44 px) + the 8 px edge. Used to keep the WATER label above it.
local V301_TABS, V301_BAR, V301_EDGE = 48, 44, 8
local function v301ChatTop(vpY)
	local h = vpY * 0.3
	pcall(function()
		local cfg = game:GetService("TextChatService"):FindFirstChildOfClass("ChatWindowConfiguration")
		local sz = cfg and cfg.AbsoluteSize
		if typeof(sz) == "Vector2" and math.abs(cfg.HeightScale - 1) < 0.001 and sz.Y >= vpY * 0.05 and sz.Y <= vpY * 0.6 then h = sz.Y end
	end)
	return vpY - V301_EDGE - V301_BAR - V301_TABS - h
end

-- GuiFixNov11c (task ed7353fe): Roblox's chat window when it sits in its default TOP-left corner on a touch screen that is
-- not a phone (iPad / touch laptop; ChatPlacement keeps mouse/keyboard PCs bottom-left, phones open chat collapsed).
-- Returns its screen rect bottom (window + the input bar under it), measured from Roblox's own AbsolutePosition /
-- AbsoluteSize when it reports them, else Roblox's default size (30 % of the height + the tabs row + the input bar).
local function chatTopLeft()
	if not (DP.IsTouch and not DP.IsPhone and not DP.IsConsole) then return nil end
	local ok, res = pcall(function()
		local TCS = game:GetService("TextChatService")
		local cfg = TCS:FindFirstChildOfClass("ChatWindowConfiguration")
		if not (cfg and cfg.Enabled) then return nil end
		if cfg.VerticalAlignment ~= Enum.VerticalAlignment.Top or cfg.HorizontalAlignment ~= Enum.HorizontalAlignment.Left then return nil end
		local vp = DP.Viewport
		local inset = DP.TopInset
		local l, t, r = 8, inset, 8 + math.min(vp.X * 0.4, 480)
		local bottom = inset + 8 + 48 + vp.Y * 0.3 + 44 -- default estimate
		local p, s = cfg.AbsolutePosition, cfg.AbsoluteSize
		if typeof(s) == "Vector2" and s.Y > 20 and s.X > 40 then
			-- the chat lives in Roblox's own (top-bar-inclusive) screen space; a window reported above the top bar's
			-- bottom is in the space below it, so it is shifted down by the top-bar inset
			local py = p.Y
			if py < inset - 4 then py = py + inset end
			l, t, r = p.X, py, p.X + s.X
			bottom = py + s.Y + 44
			local bar = TCS:FindFirstChildOfClass("ChatInputBarConfiguration")
			local bs, bp = bar and bar.AbsoluteSize, bar and bar.AbsolutePosition
			if typeof(bs) == "Vector2" and bs.Y > 10 then
				local by = bp.Y
				if by < inset - 4 then by = by + inset end
				if by + bs.Y > py + s.Y - 4 and by + bs.Y < py + s.Y + 120 then bottom = math.max(py + s.Y, by + bs.Y) end
			end
		end
		return { l = l, t = t, r = r, bottom = bottom }
	end)
	return ok and res or nil
end

-- GuiFixNov11d: is Roblox's chat window open right now (not just enabled)? StarterGui:GetCore("ChatActive") is the
-- window's own open/closed state; when the engine does not answer, treat it as open (the safe side: never under chat).
local StarterGuiS = game:GetService("StarterGui")
local function chatOpenNow()
	local ok, v = pcall(function() return StarterGuiS:GetCore("ChatActive") end)
	if ok and type(v) == "boolean" then return v end
	return true
end

local function layoutRound()
	local g = DP.gui(pg, "RoundUI")
	if not g then return end
	setInsets(g)
	local s = DP.HudScale

	local status = g:FindFirstChild("MatchStatusContainer")
	if status then DP.hud(status) end
	local shadow = g:FindFirstChild("BannerShadow")
	if shadow then DP.hud(shadow, DP.IsPhone and 0.85 or 1) end

	local feed = g:FindFirstChild("KillFeedContainer")
	if feed then
		DP.hud(feed)
		-- start below the "?" help button (it lives at the same top-right corner)
		feed.Position = UDim2.new(1, -20, 0, 62)
		local h = 300
		-- v299 (real client, PC: the kill feed sat on Roblox's player list, which opens by default in the same top-right
		-- corner): on mouse/keyboard screens the feed starts below the list (its header + one row per player, as Roblox
		-- draws it), never lower than 45 % of the screen. Phones / tablets / console keep the old spot (their list starts closed).
		if not DP.IsTouch and not DP.IsConsole then
			local n = math.max(1, #Players:GetPlayers())
			local vpY = (workspace.CurrentCamera and workspace.CurrentCamera.ViewportSize.Y) or 1080
			local y = math.min(62 + 48 + 44 * n, math.floor(vpY * 0.45))
			feed.Position = UDim2.new(1, -20, 0, math.max(62, y))
			h = math.clamp(math.floor(vpY - y - 140), 120, 300)
		end
		if DP.IsTouch then
			-- stop above the ability button
			local jp, js = DP.jumpRect()
			local abilityTopAbs = jp.Y - (DP.IsPhone and 8 or 12) - DP.TouchSize
			local feedTopAbs = g.AbsolutePosition.Y + 62
			h = math.clamp((abilityTopAbs - 10 - feedTopAbs) / s, 100, 300)
		end
		feed.Size = UDim2.new(0, 320, 0, h)
		-- GuiLayoutNov11 (real client v1015 PC 900x420 and v1024 touch 932x430: the FPS/ping stats pill (Settings > stats on)
		-- sat on the first kill-feed row): when the pill is on screen, the feed starts 6 px under it
		local glF = RS:FindFirstChild("GuiLayoutNov11")
		local st = glF and glF.Value == true and pg:FindFirstChild("SOPStats")
		local pill = st and st.Enabled and st:FindFirstChild("StatsPill")
		if pill and pill:IsA("GuiObject") and pill.Visible and pill.AbsoluteSize.Y > 0 then
			local inset = 0
			pcall(function() inset = GuiService:GetGuiInset().Y end)
			local pillBottom = pill.AbsolutePosition.Y + inset + pill.AbsoluteSize.Y -- screen px
			local gTop = g.AbsolutePosition.Y + inset -- screen px of this gui's origin
			local fy = feed.Position.Y.Offset
			if gTop + fy < pillBottom + 6 then
				local ny = math.ceil(pillBottom + 6 - gTop)
				feed.Position = UDim2.new(feed.Position.X.Scale, feed.Position.X.Offset, 0, ny)
				feed.Size = UDim2.new(0, 320, 0, math.max(100, h - (ny - fy) / math.max(s, 0.1))) -- keep the same bottom
			end
		end
		-- GuiFixNov11b (the owner's iPhone, Nov 11: three knock-out lines stacked up into the corner by the trophy and the
		-- Dynamic Island). Touch screens: the feed is a column on the right of the SAFE area, starting under Roblox's top-bar
		-- row (where the trophy lives) and under the stats pill when it is on, and ending above the right-hand touch buttons
		-- (shift-lock / sprint / blessing / item). Measured from their real rects. 3 lines max (RoundUI).
		if DP.IsTouch and gfx() then
			pcall(function()
				local sx0, sy0, sx1, sy1 = HP_.safe()
				local _, by = HP_.band()
				local top = by + 6
				local st2 = pg:FindFirstChild("SOPStats")
				local pill2 = st2 and st2.Enabled and st2:FindFirstChild("StatsPill")
				if pill2 and HP_.shown(pill2) then local _, _, _, y1 = HP_.rect(pill2) top = math.max(top, y1 + 6) end
				local bottom = sy1 - 10
				local ah = pg:FindFirstChild("SOPActionHUD")
				if ah then
					for _, b in ipairs(ah:GetDescendants()) do
						if b:IsA("GuiButton") and HP_.shown(b) and b.AbsoluteSize.X > 20 then
							local x0, y0, x1 = HP_.rect(b)
							if x1 > sx1 - 330 and y0 > top + 40 then bottom = math.min(bottom, y0 - 8) end
						end
					end
				end
				local lx, ly = HP_.toLocal(g, sx1 - 8, top)
				feed.AnchorPoint = Vector2.new(1, 0)
				feed.Position = UDim2.fromOffset(math.floor(lx), math.floor(ly))
				local k = (feed.Size.Y.Offset > 0 and feed.AbsoluteSize.Y > 0) and (feed.AbsoluteSize.Y / feed.Size.Y.Offset) or (s * 0.75)
				feed.Size = UDim2.new(0, 320, 0, math.max(60, math.floor((bottom - top) / math.max(k, 0.1))))
			end)
		end
	end

	local water = g:FindFirstChild("WaterLevelBar")
	if water then
		local x = DP.IsConsole and 48 or 24
		if DP.IsTouch then
			-- between Roblox's top bar and the thumbstick (its label hangs ~26pt below the bar)
			local top = DP.TopInset + 8
			-- GuiLayoutNov11 (real client, touch mode 932x430, v1015): the bar's top ran into Roblox's top-left logo badge;
			-- start below the real top bar (58 px or GuiService.TopbarInset, whichever is lower on screen)
			local glT = RS:FindFirstChild("GuiLayoutNov11")
			if glT and glT.Value == true then
				top = math.max(top, 58 + 8)
				pcall(function() local r = GuiService.TopbarInset if r and r.Height > 0 then top = math.max(top, r.Max.Y + 8) end end)
				-- v1025 real client, touch 932x430: the bar's swirl icon hangs ~24 px above the bar and still touched the
				-- Roblox logo button; reserve that overhang too
				top += 22
			end
			local bottom = DP.Viewport.Y - DP.Safe.Bottom - (DP.IsPhone and 140 or 240) - 26
			-- GuiFixNov11c: on a touch tablet Roblox's chat stays open top-left, over the bar's spot. The bar (and its swirl
			-- icon) starts under the chat when it still fits at 40 % size or more; otherwise it keeps its height and moves
			-- just right of the chat window.
			local chatX = nil
			if gfx() then
				local ct = chatTopLeft()
				if ct and ct.bottom and ct.bottom > top then
					if (bottom - (ct.bottom + 34)) / 240 >= 0.4 then top = ct.bottom + 34
					elseif ct.r and ct.r < DP.Viewport.X * 0.45 then chatX = math.ceil(ct.r) + 14 end
				end
			end
			local sw = math.min(DP.HudScale, math.max(0.4, (bottom - top) / 240))
			DP.hud(water, sw / DP.HudScale)
			-- its label is 70pt wider than the bar (centred), keep that on screen too
			x = math.max(x, math.ceil(36 * sw) + 4 - DP.Safe.Left)
			if chatX then x = math.max(x, chatX + math.ceil(36 * sw) - DP.Safe.Left) end
			water.AnchorPoint = Vector2.new(0, 0.5)
			water.Position = UDim2.new(0, x, 0, screenYToLocal(g, (top + bottom) / 2))
		else
			DP.hud(water)
			water.AnchorPoint = Vector2.new(0, 0.5)
			water.Position = UDim2.new(0, x, 0.5, 0)
			-- v301: on mouse/keyboard screens Roblox's chat sits bottom-left (ChatPlacement) and its top line ran under the
			-- "WATER n%" label. The bar's centre moves up just enough that the label's bottom stays 10 px above the
			-- tallest chat (window + invisible tabs row + input bar), never above the top bar.
			if not DP.IsConsole then
				local vpY = DP.Viewport.Y
				local barH, labelH = 240 * s, 30 * s -- the bar + its label (8 + 22 design px) at this HUD scale
				local cy = vpY / 2
				local maxBottom = v301ChatTop(vpY) - 10
				local gl = RS:FindFirstChild("GuiLayoutNov11")
				if gl and gl.Value == true then
					-- GuiLayoutNov11 (task 082312e6, real client v1015 at 667x375 / 900x420: the bar ran up under Roblox's top-bar
					-- buttons and its label sat on the chat). One rule: bar + label fit between the top bar (+8) and the chat top
					-- (-10); if they don't fit at this HUD scale they SCALE DOWN to fit (never below 0.45 of design), centred in that gap.
					local top = math.max(DP.TopInset, 58) + 8
					pcall(function() local r = GuiService.TopbarInset if r and r.Height > 0 then top = math.max(top, r.Max.Y + 8) end end)
					local room = maxBottom - top
					local sw = s
					if (240 + 30) * s > room then sw = math.max(0.45, room / 270) end
					DP.hud(water, sw / DP.HudScale)
					barH, labelH = 240 * sw, 30 * sw
					cy = math.clamp(vpY / 2, top + barH / 2, math.max(top + barH / 2, maxBottom - labelH - barH / 2))
				else
					if cy + barH / 2 + labelH > maxBottom then cy = maxBottom - labelH - barH / 2 end
					cy = math.max(cy, DP.TopInset + 8 + barH / 2)
				end
				water.Position = UDim2.new(0, x, 0, math.floor(cy - math.max(0, g.AbsolutePosition.Y)))
			end
		end
	end
end

-- ======================================================================
-- 3) HOTBAR (BackpackHUD) + meters (KitAbilityUI) + hint bars (ControlSystem)
-- ======================================================================
-- One stable seven-slot rack for landscape phones. Tighten the gaps before
-- making the actual buttons smaller; leave the action cluster and jump alone.
local function layoutPhoneRack(hot, hk)
	local grid = hot:FindFirstChildOfClass("UIListLayout")
	local cell = hot.Size.Y.Offset
	if not grid or cell <= 0 then return false end
	local sx0, _, sx1, sy1 = HP_.safe()
	local center = (sx0 + sx1) * 0.5
	local minGap, normalGap, slots = 6, 14, 7
	local wanted = math.clamp(DP.HudScale * hk, 44 / cell, 47 / cell)
	local floorScale = 44 / cell
	local bottom = sy1 - 10
	local jp, js = DP.jumpRect()
	local iy = 0 pcall(function() iy = GuiService:GetGuiInset().Y end)
	local function space(scale)
		local left = sx0 + math.clamp((sx1 - sx0) * 0.14, 52, 94) -- keep the movement corner usable
		local right = sx1 - 8
		if jp and js and js.X > 10 and jp.X >= center and jp.Y + iy < bottom + 8 and jp.Y + iy + js.Y > bottom - cell * scale - 8 then
			right = math.min(right, jp.X - 8)
		end
		return left, right
	end
	local function fit(scale)
		local left, right = space(scale)
		local inner = scale * (slots * cell + (slots - 1) * minGap)
		local centered = 2 * math.min(center - left, right - center) - 2
		if centered >= inner then
			local pad = math.clamp(math.floor((centered / scale - slots * cell) / (slots - 1)), minGap, normalGap)
			return scale, pad, 0
		end
		if right - left >= inner + 2 then
			local cx = math.clamp(center, left + inner * 0.5 + 1, right - inner * 0.5 - 1)
			return scale, minGap, math.floor(cx - center + 0.5)
		end
	end
	local scale, pad, x = fit(wanted)
	if scale == nil and wanted > floorScale then scale, pad, x = fit(floorScale) end
	if scale == nil then return false end -- physically too narrow; keep the existing fallback
	hot:SetAttribute("SOPPhoneRack", true)
	hot:SetAttribute("SOPPhoneRackTight", pad <= 9 or nil)
	local padding = UDim.new(0, pad)
	if grid.Padding ~= padding then grid.Padding = padding end
	local pos = UDim2.new(0.5, x, 1, -10)
	if hot.Position ~= pos then hot.Position = pos end
	DP.hud(hot, scale / DP.HudScale)
	return true
end

local function layoutBottom()
	local s = DP.HudScale
	local bp = DP.gui(pg, "BackpackHUD")
	if bp then
		setInsets(bp)
		-- GuiFixNov11c (the owner's iPhone: "idk what this shadow is"): the dark shape at the bottom was BackpackUI's BottomFade,
		-- a full-width black gradient behind the hotbar. Its gui keeps to the device safe area, so on an iPhone it stops at the
		-- Dynamic Island / rounded-corner insets on both sides and reads as a dark box with hard ends (it showed in the lobby
		-- too, where there is no hotbar). It is hidden in the lobby and on any screen with side safe insets; in a round on a
		-- screen without side insets it stays as before (edge to edge, behind the hotbar).
		if gfx() then
			local fade = bp:FindFirstChild("BottomFade")
			if fade and fade:IsA("GuiObject") then
				local sides = ((DP.Safe and DP.Safe.Left) or 0) + ((DP.Safe and DP.Safe.Right) or 0)
				pcall(function()
					local tl = GuiService:GetInsetArea(Enum.ScreenInsets.DeviceSafeInsets)
					local vp = DP.Viewport
					if tl and vp and (tl.Min.X > 0.5 or vp.X - tl.Max.X > 0.5) then sides = sides + 1 end
				end)
				fade.Visible = player:GetAttribute("InRound") == true and sides <= 0
			end
		end
		local hot = bp:FindFirstChild("Hotbar")
		-- v266: Settings "Hotbar Size" (Small / Normal / Big) multiplies the hotbar's device scale (phones: Big is smaller,
		-- so a full 6-slot bar still fits the width; the narrowest phones (< 720 wide, e.g. SE) stay at 1: there is no room for a bigger bar AND the controls)
		local hs = player:GetAttribute("HotbarSize")
		local hk = (hs == "Small" and 0.88) or (hs == "Big" and (DP.IsPhone and ((DP.Viewport and DP.Viewport.X < 720) and 1 or 1.06) or 1.12)) or 1
		local rack = false
		if hot and DP.IsTouch and DP.IsPhone and DP.Viewport and DP.Viewport.X > DP.Viewport.Y and DP.Viewport.X <= 600 and (DP.UserScale or 1) <= 1 and gfx() then
			rack = layoutPhoneRack(hot, hk)
		end
		if hot and not rack then
			if hot:GetAttribute("SOPPhoneRack") then
				hot:SetAttribute("SOPPhoneRack", nil)
				hot:SetAttribute("SOPPhoneRackTight", nil)
				local grid = hot:FindFirstChildOfClass("UIListLayout")
				if grid then grid.Padding = UDim.new(0, 14) end
				hot.Position = UDim2.new(0.5, 0, 1, -10)
			end
			DP.hud(hot, hk)
		end
		-- GuiFixNov11b: on touch screens the hotbar (centred in the safe area) must end left of the right-hand touch buttons
		-- (item / blessing / sprint / jump). On an iPhone in landscape the safe area moves those buttons ~60 px in from the
		-- Dynamic Island while the centred bar stays put, so a full bar ran under the item button. If it would, the bar is
		-- scaled down just enough to keep an 8 px gap (never below 0.75 of its size, slots stay >= ~44 px).
		if hot and not rack and DP.IsTouch and gfx() then
			pcall(function()
				local sc = hot:FindFirstChild("DeviceScale")
				local cur = sc and sc.Scale or DP.HudScale
				local wNow = hot.AbsoluteSize.X
				if wNow < 20 or cur <= 0.01 then return end
				local sx0, _, sx1, sy1 = HP_.safe()
				local cx = (sx0 + sx1) / 2
				local _, hy0 = HP_.rect(hot)
				local left = sx1
				local ah = pg:FindFirstChild("SOPActionHUD")
				if ah then
					for _, b in ipairs(ah:GetDescendants()) do
						if b:IsA("GuiButton") and HP_.shown(b) and b.AbsoluteSize.X > 20 then
							local x0, y0, x1, y1 = HP_.rect(b)
							if y1 > hy0 - 4 and x0 > cx then left = math.min(left, x0) end
						end
					end
				end
				local jp, js = DP.jumpRect()
				if jp and js and js.X > 10 then
					local iy = 0 pcall(function() iy = GuiService:GetGuiInset().Y end)
					if jp.Y + iy + js.Y > hy0 and jp.X > cx then left = math.min(left, jp.X) end
				end
				local half = left - 8 - cx
				local want = wNow / cur * (DP.HudScale * hk) -- the bar's width at its normal scale
				if half > 0 and want / 2 > half then
					DP.hud(hot, hk * math.max(0.75, (2 * half) / want))
				end
			end)
		end
		local tog = bp:FindFirstChild("Toggle")
		if tog then tog.Position = UDim2.new(0.5, 0, 1, -(math.floor(80 * s) + 8)) end -- v272: +8, the hotbar sits 10 px above the edge now
		local ov = bp:FindFirstChild("Overflow")
		if ov then
			ov.Position = UDim2.new(0.5, 0, 1, -(math.floor(96 * s) + 8)) -- v272: +8
			ov:SetAttribute("DP_Scale", math.min(s, DP.panelFactor(460, 300 + 96)))
		end
	end

	local ka = DP.gui(pg, "KitAbilityUI")
	if ka then
		setInsets(ka)
		for _, n in ipairs({"WaterMeter", "AirMeter"}) do
			local m = ka:FindFirstChild(n)
			if m then
				DP.hud(m)
				m.Position = UDim2.new(0.5, 0, 1, -(math.floor(80 * s) + 26)) -- sits right on top of the hotbar toggle (v272: +8)
			end
		end
	end

	local cs = DP.gui(pg, "ControlSystem")
	if cs then
		setInsets(cs)
		local gh = cs:FindFirstChild("GamepadHints")
		if gh then
			DP.hud(gh)
			-- bottom-left corner so it never sits on the hotbar
			gh.AnchorPoint = Vector2.new(0, 1)
			local gx, gy = DP.IsConsole and 48 or 20, DP.IsConsole and -40 or -20
			-- v319: keep clear of the FULL 7-slot hotbar (v316: 7 x 76 + 6 x 14 gaps, centred, 10 px off the bottom). With a
			-- controller on a small PC window (800x600) or console 720p + Hotbar Size Big, the 280-wide box ran under the bar's
			-- left end. The box narrows to the room left of the bar (the longest, "X Use Cyclone Machete", needs ~185 design px); if
			-- less room is left it sits just above the bar instead. Uses the box's design size every time, so it grows back when there is room.
			local bw = base(gh, "Size")
			local hs2 = player:GetAttribute("HotbarSize")
			local hk2 = (hs2 == "Small" and 0.88) or (hs2 == "Big" and (DP.IsPhone and ((DP.Viewport and DP.Viewport.X < 720) and 1 or 1.06) or 1.12)) or 1
			local hsc = DP.HudScale * hk2
			local vpX = (DP.Viewport and DP.Viewport.X) or 1280
			local barLeft = vpX / 2 - (7 * 76 + 6 * 14) * hsc / 2
			local room = (barLeft - 10 - gx) / math.max(DP.HudScale, 0.01) -- design px between the box's left edge and the bar
			local w = bw.X.Offset
			if w > room then
				if room >= 190 then
					w = math.floor(room)
				else
					gy = -(10 + math.ceil(76 * hsc) + 8)
				end
			end
			gh.Size = UDim2.new(bw.X.Scale, w, bw.Y.Scale, bw.Y.Offset)
			gh.Position = UDim2.new(0, gx, 1, gy)
		end
		local dh = cs:FindFirstChild("DesktopHints")
		if dh then
			DP.hud(dh)
			dh.AnchorPoint = Vector2.new(0, 1)
			dh.Position = UDim2.new(0, 20, 1, -20)
		end
		local help = cs:FindFirstChild("HelpPanel")
		if help then
			local sc = help:FindFirstChild("DeviceScale") or Instance.new("UIScale")
			sc.Name = "DeviceScale"
			sc.Scale = math.min(DP.IsConsole and 1.3 or 1, DP.panelFactor(340, 230))
			sc.Parent = help
		end
	end

	local sp = DP.gui(pg, "SpectateGUI")
	if sp then
		setInsets(sp)
		local main = sp:FindFirstChild("Main")
		if main then DP.hud(main) end
	end
end

-- ======================================================================
-- 4) LOBBY HUD (HUD ScreenGui: icon grid + currency)
-- ======================================================================
-- v301 (real client, v300: Roblox's chat window bottom-left - its real rect includes an invisible tabs row - covered the
-- SPECTATE button: a click opened the chat's "Here" tab, and the chat came back expanded over it after any panel closed).
-- The button leaves the chat's corner: it sits at the BOTTOM CENTRE of the screen (PC, touch, console), centred, with
-- room under it for the Spectate panel (opens bottom-centre, so the button stays visible above it to close it again) and
-- for the hotbar (bottom-centre in a round). Still a child of HUD.Icons (LobbyHUDVisibility / HudSkin / its own open
-- script unchanged): its offset is worked out from the column's real position and scale.
local function guiTopOf(sg)
	local ok, top = pcall(function()
		if sg.IgnoreGuiInset then return 0 end
		local ins = sg.ScreenInsets
		if ins == Enum.ScreenInsets.DeviceSafeInsets or ins == Enum.ScreenInsets.None then return 0 end
		return GuiService:GetGuiInset().Y
	end)
	return ok and top or 0
end
local function v301SpectateSpot(hud, icons, spect)
	if not (hud and icons and spect) then return end
	-- the column's scale (its DeviceScale UIScale; read directly, an AbsoluteSize can lag a frame behind a new scale)
	local dsc = icons:FindFirstChild("DeviceScale")
	local k = (dsc and dsc:IsA("UIScale")) and dsc.Scale or (icons.AbsoluteSize.X / math.max(1, icons.Size.X.Offset))
	if k <= 0.01 then return end
	local vp = DP.Viewport
	local s = DP.HudScale
	local w = spect.Size.X.Offset * k
	local h = spect.Size.Y.Offset * k
	-- room under the button (screen px from the bottom edge): the hotbar (80 + its toggle) and the Spectate panel
	local reserve = math.floor(112 * s) + 10
	local sp = DP.gui(pg, "SpectateGUI")
	local main = sp and sp:FindFirstChild("Main")
	if main and main:IsA("GuiObject") and main.AbsoluteSize.Y > 1 then
		reserve = math.max(reserve, vp.Y - (main.AbsolutePosition.Y + guiTopOf(sp)))
	else
		reserve = math.max(reserve, math.floor(100 * s) + 10)
	end
	local bottom = vp.Y - DP.Safe.Bottom - reserve - 12
	local top = math.max(DP.TopInset + 8, bottom - h)
	local x = vp.X / 2 - w / 2
	-- screen -> this gui's absolute space, then -> the column's own (scaled) offset space
	local gx, gy = x - math.max(0, hud.AbsolutePosition.X), top - guiTopOf(hud) - math.max(0, hud.AbsolutePosition.Y)
	-- the column's top-left in this gui, from its own Position / AnchorPoint / scaled Size (UIScale keeps the anchor point put)
	local hs = hud.AbsoluteSize
	if hs.X < 50 then hs = vp end
	local ipX = icons.Position.X.Scale * hs.X + icons.Position.X.Offset - icons.AnchorPoint.X * icons.Size.X.Offset * k
	local ipY = icons.Position.Y.Scale * hs.Y + icons.Position.Y.Offset - icons.AnchorPoint.Y * icons.Size.Y.Offset * k
	local ip = Vector2.new(ipX, ipY)
	-- v305 (real-client retest of v303): while you spectate, the button sat over the spectated view (centre of the screen,
	-- above the panel), and a click on it could land in the chat window. Spectating: it shrinks to 80 % and sits beside the
	-- Spectate panel's right end (above that end if there is no room): out of the centre and on the far side from the chat
	-- (bottom-left; ChatPlacement keeps it left of the panel). Not spectating: the v301 spot (ChatPlacement keeps the chat,
	-- tabs row included, left of it).
	local sc = spect:FindFirstChild("SOPv305Scale")
	if not sc then sc = Instance.new("UIScale") sc.Name = "SOPv305Scale" sc.Parent = spect end
	local spg = DP.gui(pg, "SpectateGUI")
	local smain = spg and spg:FindFirstChild("Main")
	local spectating = spg ~= nil and spg.Enabled and smain ~= nil and smain:IsA("GuiObject") and smain.Visible and smain.AbsoluteSize.X > 1
	sc.Scale = spectating and 0.8 or 1
	local w2, h2 = w * sc.Scale, h * sc.Scale
	local safeR = (DP.Safe and DP.Safe.Right) or 0
	if spectating then
		local mt = smain.AbsolutePosition.Y + guiTopOf(spg)
		local mx = smain.AbsolutePosition.X + smain.AbsoluteSize.X
		x = mx + 14
		top = mt + smain.AbsoluteSize.Y / 2 - h2 / 2
		if x + w2 > vp.X - safeR - 10 then
			x = mx - w2
			top = mt - h2 - 10
		end
	end
	gx, gy = x - math.max(0, hud.AbsolutePosition.X), top - guiTopOf(hud) - math.max(0, hud.AbsolutePosition.Y)
	spect.Position = UDim2.fromOffset(math.floor((gx - ip.X) / k + 0.5), math.floor((gy - ip.Y) / k + 0.5))
	spect:SetAttribute("SOPv301Spot", string.format("%d,%d %dx%d", x, top, w2, h2))
	spect:SetAttribute("SOPv305Spectating", spectating)
end

local function layoutLobby()
	local hud = DP.gui(pg, "HUD")
	if not hud then return end
	local icons = hud:FindFirstChild("Icons")
	local cur = hud:FindFirstChild("CurrencyContainer")
	if not icons then return end

	local panels = {}
	local spect = icons:FindFirstChild("SpectateIconPanel")
	for _, c in ipairs(icons:GetChildren()) do
		if c:IsA("GuiObject") and c ~= spect then
			base(c, "Position")
			table.insert(panels, c)
		end
	end
	-- stable order: design rows then columns
	table.sort(panels, function(a, b)
		local pa, pb = base(a, "Position"), base(b, "Position")
		if pa.Y.Offset ~= pb.Y.Offset then return pa.Y.Offset < pb.Y.Offset end
		return pa.X.Offset < pb.X.Offset
	end)
	if spect then base(spect, "Position") if gfx() then base(spect, "Size") end end
	base(icons, "Size"); base(icons, "Position")

	local x0 = DP.IsConsole and 48 or 20
	local s = DP.HudScale
	if DP.IsPhone then
		-- phone: 3 x 2 grid (+ spectate row) so the column fits between the top bar and the thumbstick
		for i, p in ipairs(panels) do
			local k = i - 1
			p.Position = UDim2.fromOffset((k % 3) * 80, math.floor(k / 3) * 80)
		end
		if spect then spect.Position = UDim2.fromOffset(0, 170) if gfx() then spect.Size = base(spect, "Size") end end
		icons.Size = UDim2.fromOffset(240, 220)
		-- v52: start below Roblox's own top-bar buttons. The HUD uses DeviceSafeInsets (its y 0 is the top of the safe area,
		-- the top-bar row included), so the screen -> local conversion must not subtract the top-bar inset a second time
		-- (before v52 the grid sat ~58 px too high and its top row ran into Roblox's menu/chat pill in landscape).
		local tbBottom = DP.TopInset
		pcall(function()
			local r = GuiService.TopbarInset
			if r and r.Height > 0 then tbBottom = math.max(tbBottom, r.Max.Y) end
		end)
		local top = tbBottom + 8
		local bottom = DP.Viewport.Y - DP.Safe.Bottom - 130 -- thumbstick zone
		s = math.min(s, (bottom - top) / 220)
		-- GuiFixNov11b (the owner's iPhone: the six-button grid + Spectate filled the left side, pressed up to the top bar):
		-- on phones the grid is drawn at 0.7 (buttons ~42 px, still a comfortable tap) and keeps 14 px under the top bar
		local cy = (top + bottom) / 2
		if gfx() then
			-- GuiFixNov11c (the owner's iPhone 16 Pro, Nov 11 6 PM: "the main problem are the middle left buttons"): the grid was
			-- big, pressed up under Roblox's top-bar buttons and the wide Spectate pill under it broke the rhythm. On phones it
			-- is now one compact block: six 70-design buttons drawn at the top-row icon size (44 px, like Daily / Index / Free
			-- Rolls), even 10-design gaps, Spectate the full width of the grid on the same rhythm, the left edge on Roblox's
			-- button column (16 px into the safe area) and the block centred in the safe area's height, never closer than
			-- 16 px to the top bar and clear of the thumbstick's bottom zone. Same block in every state that shows it.
			local CELL, GAP, SPH = 70, 10, 50
			local gw = 3 * CELL + 2 * GAP
			for i, p in ipairs(panels) do
				local k = i - 1
				p.Position = UDim2.fromOffset((k % 3) * (CELL + GAP), math.floor(k / 3) * (CELL + GAP))
			end
			local gh = math.ceil(#panels / 3) * (CELL + GAP)
			if spect then
				spect.Position = UDim2.fromOffset(0, gh)
				spect.Size = UDim2.fromOffset(gw, SPH)
				gh = gh + SPH
			else
				gh = gh - GAP
			end
			icons.Size = UDim2.fromOffset(gw, gh)
			x0 = 16
			s = 44 / CELL
			local top2 = tbBottom + 16
			local safeB = DP.Viewport.Y - DP.Safe.Bottom
			local bot2 = safeB - 56
			if bot2 - top2 < gh * s then s = math.max(0.45, (bot2 - top2) / gh) end
			local half = gh * s / 2
			cy = math.clamp(safeB / 2, top2 + half, math.max(top2 + half, bot2 - half))
			icons:SetAttribute("SOPGrid11c", string.format("s=%.2f cy=%d top=%d bot=%d", s, cy, top2, bot2))
			-- GuiRedesignNov15: one compact ROW of six 38 px buttons right under Roblox's top bar (was a 3x2 block of 44 px buttons
			-- centred on the left edge that covered the view), Spectate a slim pill under it. ReplicatedStorage.GuiRedesignNov15 = false
			-- takes the GuiFixNov11c block above exactly as it was.
			do
				local sw15 = RS:FindFirstChild("GuiRedesignNov15")
				if sw15 and sw15:IsA("BoolValue") and sw15.Value == true and #panels > 0 then
					local C15, G15 = 70, 8
					-- The existing hit button sits 6 design pixels in from each edge.
					-- Keep at least 44 screen px of touch height without growing the shortcut row.
					local S15 = math.ceil(44 / (38 / C15)) + 12
					for i, p in ipairs(panels) do p.Position = UDim2.fromOffset((i - 1) * (C15 + G15), 0) end
					local gw15 = #panels * (C15 + G15) - G15
					local gh15 = C15
					if spect then
						spect.Position = UDim2.fromOffset(0, C15 + G15)
						spect.Size = UDim2.fromOffset(3 * C15 + 2 * G15, S15)
						gh15 = C15 + G15 + S15
					end
					icons.Size = UDim2.fromOffset(gw15, gh15)
					x0 = 16
					s = 38 / C15
					cy = top2 + gh15 * s / 2
					icons:SetAttribute("SOPGrid15", string.format("row s=%.2f cy=%d", s, cy))
				end
			end
		end
		icons.AnchorPoint = Vector2.new(0, 0.5)
		local safeTop = math.max(0, hud.AbsolutePosition.Y)
		icons.Position = UDim2.new(0, x0, 0, cy - safeTop)
		DP.hud(icons, s / DP.HudScale)
		if cur then
			-- currency moves to the top-right of the top bar row
			DP.hud(cur, 0.55 / DP.HudScale)
			cur.AnchorPoint = Vector2.new(1, 0)
			cur.Position = UDim2.new(1, -60, 0, 8)
		end
	else
		for _, p in ipairs(panels) do p.Position = base(p, "Position") end
		if spect then spect.Position = base(spect, "Position") if gfx() then spect.Size = base(spect, "Size") end end
		icons.Size = base(icons, "Size")
		icons.AnchorPoint = Vector2.new(0, 0.5)
		local bottomReserve = DP.IsTablet and 240 or 0
		local top = DP.TopInset + 8
		local availH = DP.Viewport.Y - top - DP.Safe.Bottom - bottomReserve
		local stackH = 70 + 70 + 10 + 320 -- v247: + the ROLLS box stacked under the cash box (HudSkin)
		-- GuiFixNov11c (task ed7353fe): on touch screens that are not phones (iPad, touch laptops) Roblox's chat window opens
		-- in the TOP-left corner (ChatPlacement only moves it on mouse/keyboard PCs) and sat right on the cash box and the
		-- Pass / Blessings / Shop / Roll buttons. Chat is Roblox's: it is not moved or restyled. Our stack moves instead: it
		-- starts under the chat window's real bottom (its input bar included) and the grid uses the phone's 3-wide layout
		-- (Pass Blessings Shop / Roll Settings Items, Spectate under it) so it still fits above the thumbstick at a
		-- comfortable size. Mouse/keyboard PCs (chat bottom-left) and phones (chat collapsed) are untouched.
		-- GuiFixNov11d (the owner's iPad, Nov 11 6:49 PM: "the middle left stuff is not centered at all and too small"): on touch
		-- screens that are not phones the cash + rolls + grid + Spectate stack is one block: the phone's 3-wide grid with
		-- Spectate the exact grid width, each button ~9.5 % of the screen height, the block centred in the left column between
		-- the top bar and the bottom safe edge. It only steps down under Roblox's chat while the chat window is really open
		-- (v1063-v1066 pushed it under the chat's default spot even with chat closed, which left it small and low).
		if gfx() and DP.IsTouch and not DP.IsPhone and not DP.IsConsole then
			-- GuiFixNov11e (the owner's iPad on v1067, Nov 11 7:16 PM: "WAY too damn big ... isn't properly aligned ... the spacing
			-- is too spread out"): buttons ~7 % of the screen height (v1067 9.5 %, v1066 smaller), tight even 8-design gaps
			-- everywhere (cash -> rolls -> grid -> Spectate), and the cash box, the ROLLS box, the 3-wide grid and Spectate all
			-- exactly the same width on one left edge. The ROLLS number is sized like the cash number (it was drawn ~1.7x taller).
			-- GuiFixNov11f (the owner's iPad on v1070, Nov 11 8:18 PM: "since there's little spacing it looks too cramped and doesn't
			-- look centered"): every gap in the block (cash -> rolls -> grid rows/columns -> Spectate) is 16 design (~1.6 % of
			-- the screen height, ~12 px at 768 tall; v1068-v1070 used 8, ~6 px). Same button size and pill height; the pills and
			-- Spectate widen to the wider grid; the block is re-centred.
			local chatTop = chatOpenNow() and chatTopLeft() or nil
			local CELL, GAP, SPH = 70, 16, 50
			local gw = 3 * CELL + 2 * GAP
			for i, p in ipairs(panels) do
				local k = i - 1
				p.Position = UDim2.fromOffset((k % 3) * (CELL + GAP), math.floor(k / 3) * (CELL + GAP))
			end
			local gh = math.ceil(#panels / 3) * (CELL + GAP)
			if spect then
				spect.Position = UDim2.fromOffset(0, gh)
				spect.Size = UDim2.fromOffset(gw, SPH)
				gh = gh + SPH
			else
				gh = gh - GAP
			end
			icons.Size = UDim2.fromOffset(gw, gh)
			local tbBottom = DP.TopInset
			pcall(function()
				local r = GuiService.TopbarInset
				if r and r.Height > 0 then tbBottom = math.max(tbBottom, r.Max.Y) end
			end)
			local topY = tbBottom + 12
			if chatTop and chatTop.bottom then topY = math.max(topY, chatTop.bottom + 12) end
			local botY = DP.Viewport.Y - DP.Safe.Bottom - 16
			-- the currency box (220 design) is drawn at the v1068 pill scale (226/220, so the pills keep their height) and made
			-- wider (its cash bar's aspect follows) so it is exactly the grid's width; the ROLLS box sits one GAP under the cash
			local curW0 = cur and base(cur, "Size").X.Offset or 220
			if curW0 <= 0 then curW0 = 220 end
			local kc = (3 * CELL + 2 * 8) / curW0
			local curWd = gw / kc
			local rollsGap = GAP / kc
			local pillsH = (60 + rollsGap + 60) * kc -- cash 60, the GAP, rolls 60 (in the box's own scale)
			local stackDesign = pillsH + GAP + gh
			local s2 = 0.07 * DP.Viewport.Y / CELL
			if (botY - topY) < stackDesign * s2 then s2 = math.max(0.5, (botY - topY) / stackDesign) end
			local blockTop = math.floor(math.max(topY, (topY + botY) / 2 - stackDesign * s2 / 2) + 0.5)
			DP.hud(icons, s2 / DP.HudScale)
			icons.AnchorPoint = Vector2.new(0, 0)
			local safeTop = math.max(0, hud.AbsolutePosition.Y)
			icons.Position = UDim2.new(0, x0, 0, math.floor(blockTop + (pillsH + GAP) * s2 + 0.5) - safeTop)
			if cur then
				DP.hud(cur, s2 * kc / DP.HudScale)
				cur.AnchorPoint = Vector2.new(0, 0)
				local cs0 = base(cur, "Size")
				cur.Size = UDim2.new(cs0.X.Scale, curWd, cs0.Y.Scale, cs0.Y.Offset)
				cur.Position = UDim2.new(0, x0, 0, blockTop - safeTop)
				local bar = cur:FindFirstChild("CashBar")
				if bar then
					local bh = bar.Size.Y.Offset > 0 and bar.Size.Y.Offset or 60
					local function matchRolls()
						if not (gfx() and DP.IsTouch and not DP.IsPhone and not DP.IsConsole) then return end
						local bar_ar = bar:FindFirstChildOfClass("UIAspectRatioConstraint")
						if bar_ar then local want = curWd / bh if math.abs(bar_ar.AspectRatio - want) > 1e-3 then bar_ar.AspectRatio = want end end
						local rbox = bar:FindFirstChild("SkinRollsBox")
						if rbox and rbox:IsA("GuiObject") then
							local want = UDim2.new(0, 0, 1, rollsGap)
							if rbox.Position ~= want then rbox.Position = want end
						end
						local ref = bar:FindFirstChild("AmountView") or bar:FindFirstChild("Amount")
						local rb = bar:FindFirstChild("SkinRollsBox")
						local num = rb and rb:FindFirstChild("RollsAmount")
						if not (ref and num and ref:IsA("TextLabel") and num:IsA("TextLabel")) then return end
						if num.Size ~= ref.Size then num.Size = ref.Size end
						local arc = ref:FindFirstChildOfClass("UIAspectRatioConstraint")
						if arc and not num:FindFirstChildOfClass("UIAspectRatioConstraint") then arc:Clone().Parent = num end
					end
					pcall(matchRolls)
					if not bar:GetAttribute("SOPRolls11e") then
						bar:SetAttribute("SOPRolls11e", true)
						bar.DescendantAdded:Connect(function(d)
							if d.Name == "RollsAmount" or d.Name == "SkinRollsBox" or d.Name == "AmountView" then task.defer(function() pcall(matchRolls) end) end
						end)
					end
				end
			end
			icons:SetAttribute("SOPChatClear", string.format("tablet block top %d s=%.2f chat %s", blockTop, s2, chatTop and tostring(math.floor(chatTop.bottom)) or "closed"))
			if spect then
				local sc = spect:FindFirstChild("SOPv305Scale")
				if sc and sc:IsA("UIScale") then sc.Scale = 1 end
				spect:SetAttribute("SOPv301Spot", nil)
				spect:SetAttribute("SOPv305Spectating", nil)
			end
			return
		end
		local chatTop = gfx() and chatTopLeft() or nil
		if chatTop and chatTop.bottom then
			local cBottom = chatTop.bottom + 12
			local reserve = (DP.IsTablet or DP.IsTouch) and 130 or 0
			local limit = DP.Viewport.Y - DP.Safe.Bottom - reserve
			for i, p in ipairs(panels) do
				local k = i - 1
				p.Position = UDim2.fromOffset((k % 3) * 80, math.floor(k / 3) * 80)
			end
			if spect then spect.Position = UDim2.fromOffset(0, 170) spect.Size = base(spect, "Size") end
			icons.Size = UDim2.fromOffset(240, 220)
			local stack2 = 70 + 70 + 10 + 220 -- cash + rolls + gap + the 3-wide grid with Spectate
			local s2 = math.clamp((limit - cBottom) / stack2, 0.55, s)
			DP.hud(icons, s2 / DP.HudScale)
			icons.AnchorPoint = Vector2.new(0, 0)
			local safeTop = math.max(0, hud.AbsolutePosition.Y)
			local iconsTop = cBottom + 150 * s2 + 10 * s2
			icons.Position = UDim2.new(0, x0, 0, iconsTop - safeTop)
			if cur then
				DP.hud(cur, s2 / DP.HudScale)
				cur.AnchorPoint = Vector2.new(0, 0)
				cur.Position = UDim2.new(0, x0, 0, cBottom - safeTop)
			end
			icons:SetAttribute("SOPChatClear", string.format("chat %d,%d,%d,%d -> stack top %d s=%.2f", chatTop.l, chatTop.t, chatTop.r, chatTop.bottom, cBottom, s2))
			if spect then -- (the same SPECTATE reset as the end of this function)
				local sc = spect:FindFirstChild("SOPv305Scale")
				if sc and sc:IsA("UIScale") then sc.Scale = 1 end
				spect:SetAttribute("SOPv301Spot", nil)
				spect:SetAttribute("SOPv305Spectating", nil)
			end
			return
		end
		icons:SetAttribute("SOPChatClear", nil)
		s = math.min(s, availH / stackH)
		DP.hud(icons, s / DP.HudScale)
		-- centre the whole stack (currency + icons) in the free space
		-- v247: the HUD uses DeviceSafeInsets (local y 0 = top of the safe area, top-bar row included), so convert like the phone
		-- branch does (screenYToLocal also took the top bar off, which left the cash box up at the bar's edge on iPad)
		local centerY = top + availH / 2 + (150 * s) / 2 - math.max(0, hud.AbsolutePosition.Y)
		if not DP.IsTablet and availH >= stackH * s + 120 then
			icons.Position = base(icons, "Position") -- PC / console: original spot
			centerY = nil
		else
			icons.Position = UDim2.new(0, x0, 0, centerY)
		end
		icons.Position = UDim2.new(icons.Position.X.Scale, x0, icons.Position.Y.Scale, icons.Position.Y.Offset)
		if cur then
			DP.hud(cur, s / DP.HudScale)
			cur.AnchorPoint = Vector2.new(0, 1)
			if centerY then
				cur.Position = UDim2.new(0, x0, 0, centerY - 160 * s - 10)
			else
				cur.Position = UDim2.new(0, x0, 0.5, -160 * s - 10)
			end
		end
	end
	-- v658 (the owner, Nov 3 2026: "fix the spectate button so it's under the guis like how it was before"): SPECTATE stays
	-- under the icon grid in the left column, exactly the pre-v301 spot (PC: its design spot 0,240; phone: 0,170, set above).
	-- The v301 bottom-centre move and the v305 shrink beside the panel are off; v301SpectateSpot is no longer called.
	if spect then
		local sc = spect:FindFirstChild("SOPv305Scale")
		if sc and sc:IsA("UIScale") then sc.Scale = 1 end
		spect:SetAttribute("SOPv301Spot", nil)
		spect:SetAttribute("SOPv305Spectating", nil)
	end
end

-- ======================================================================
-- 4b) TOP BAR (v50, Tab Oct 10 2026): the 3 top-left buttons (Daily / Index / Free Rolls), the cash box and the "?"
-- help button never overlap. Same area as before: the strip starts where Roblox's own top-bar buttons end
-- (GuiService.TopbarInset when the engine reports it, else the design x 214), one even row, 8 px gaps.
-- On a narrow screen (portrait phone) the cash box drops to a second row under the "?" instead of sliding
-- under the icons, and if the strip itself would reach the "?" it moves to a second row too.
-- ======================================================================
local function layoutTopBar()
	local hud = DP.gui(pg, "HUD")
	if not hud then return end
	local btns = {}
	for _, n in ipairs({ "DailyRewardsButton", "IndexButton", "Icon" }) do
		local b = hud:FindFirstChild(n)
		if b and b:IsA("GuiObject") then table.insert(btns, b) end
	end
	local hudX, hudW = hud.AbsolutePosition.X, hud.AbsoluteSize.X
	if hudW < 50 then hudW = DP.Viewport.X end
	local T = DP.IsPhone and 44 or 48
	local GAP = 8
	local stripW = #btns * T + math.max(0, #btns - 1) * GAP
	local startX = 214
	pcall(function()
		local r = GuiService.TopbarInset
		if r and r.Width > 0 and r.Max.X > r.Min.X then startX = math.max(8, math.floor(r.Min.X - hudX + 6)) end
	end)
	-- the "?" help button's left edge (same insets as the HUD), else the design spot
	local helpL = hudW - 20 - 34
	local help = find("ControlSystem", "HelpButton")
	if help and help.AbsoluteSize.X > 0 then
		-- same insets as the HUD: its left edge from its own anchor/offset
		helpL = math.min(helpL, help.Position.X.Scale * hudW + help.Position.X.Offset - help.AnchorPoint.X * help.AbsoluteSize.X)
	end
	local rowY = 8
	local row2 = DP.TopInset + 8 -- first free line under Roblox's top bar
	-- never on top of the button grid (on a landscape phone the grid reaches up into the top bar row)
	local icons = hud:FindFirstChild("Icons")
	if icons and icons.AbsoluteSize.X > 0 then
		-- local coords from the grid's own Position (a DeviceSafeInsets gui can report its AbsolutePosition one-sided)
		local hudH = hud.AbsoluteSize.Y > 50 and hud.AbsoluteSize.Y or DP.Viewport.Y
		local gs = icons.AbsoluteSize
		local gx = icons.Position.X.Scale * hudW + icons.Position.X.Offset - icons.AnchorPoint.X * gs.X
		local gy = icons.Position.Y.Scale * hudH + icons.Position.Y.Offset - icons.AnchorPoint.Y * gs.Y
		local gR, gB = gx + gs.X, gy + gs.Y
		if gy < rowY + T and gB > rowY and startX < gR + GAP then startX = math.ceil(gR + GAP) end
	end
	local x, y = startX, rowY
	if startX + stripW + GAP > helpL then
		x, y = 8, row2 -- strip doesn't fit beside the "?": second row, left
	end
	for i, b in ipairs(btns) do
		b.AnchorPoint = Vector2.new(0, 0)
		b.Size = UDim2.fromOffset(T, T)
		b.Position = UDim2.fromOffset(x + (i - 1) * (T + GAP), y)
	end
	-- v53: the "?" sits on the same line as the strip (centred on it), never on top of Free Rolls
	if help and help.AbsoluteSize.X > 0 and y == rowY then
		local hs = help.AbsoluteSize.Y
		help.Position = UDim2.new(help.Position.X.Scale, help.Position.X.Offset, 0, math.floor(rowY + (T - hs) / 2 + 0.5) + math.floor(help.AnchorPoint.Y * hs))
	end
	-- phone: the cash box lives in the top bar; put it where it can't sit under the strip or the "?"
	local cur = hud:FindFirstChild("CurrencyContainer")
	if cur and DP.IsPhone then
		local k = 0.55
		local cw = 220 * k
		local stripR = (y == rowY) and (x + stripW) or startX -- never left of Roblox's own top-bar buttons
		cur.AnchorPoint = Vector2.new(1, 0)
		if stripR + 12 + cw <= helpL - 6 then
			local rx = -(hudW - helpL) - 6
			-- GuiFixNov11b phone3 (the owner's iPhone, Nov 11 7:41 PM: trophy and cash overlapping): one right-edge row with the
			-- trophy pill (SOPLeaderboard: 44 wide, 10 in from the same safe edge), always 8 px between them
			if gfx() then rx = math.min(rx, -(10 + 44 + 8)) end
			cur.Position = UDim2.new(1, rx, 0, 8) -- same row, just left of the "?"
		else
			local belowY = math.max(row2, y + T + 10) -- under the "?" (and under the strip if it moved down)
			if y ~= rowY then belowY = y end -- strip on row 2 at the left; cash on row 2 at the right
			cur.Position = UDim2.new(1, -20, 0, belowY)
		end
	end
end

-- ======================================================================
-- 5) STATIC PANELS that are not code-built
-- ======================================================================
local function layoutStaticPanels()
	local holder = find("SettingsGUI", "Holder")
	if holder then
		local sc = holder:FindFirstChild("DeviceScale") or Instance.new("UIScale")
		sc.Name = "DeviceScale"
		-- v9: on phones the settings list (it scrolls) gets a shorter window at ~0.9 scale instead of
		-- shrinking the whole 583x583 window to ~0.5. Shadow/glow frames follow the height.
		local fit, H = DP.panelFit(583, 583, 330)
		holder.Size = UDim2.fromOffset(583, H)
		local shadow = holder:FindFirstChild("Frame_ShadowPng")
		if shadow then shadow.Size = UDim2.fromOffset(583, H - 28) end
		local glow = holder:FindFirstChild("Glow")
		if glow then glow.Size = UDim2.fromOffset(583, H) end
		-- bigger close hit target on touch and console (was 30x30)
		local close = holder:FindFirstChild("CloseButton")
		if close and close:IsA("GuiButton") then
			local cs = (DP.IsTouch or DP.IsConsole) and 42 or 30
			close.Size = UDim2.fromOffset(cs, cs)
		end
		sc.Scale = fit
		sc.Parent = holder
		holder.Position = UDim2.new(0.5, 0, 0.5, DP.panelOffsetY(H, sc.Scale, holder.Parent))
	end
	local like = find("BrainrotUI", "LikeFrame")
	if like then setInsets(like.Parent) end
end

-- ======================================================================
local function applyAll()
	for _, f in ipairs({layoutTouch, layoutRound, layoutBottom, layoutLobby, layoutTopBar, layoutStaticPanels}) do
		local ok, err = pcall(f)
		if not ok then warn("[DeviceLayout] " .. tostring(err)) end
	end
end

local queued = false
local function queue()
	if queued then return end
	queued = true
	task.delay(0.15, function()
		queued = false
		applyAll()
	end)
end

DP.Changed:Connect(queue)
player:GetAttributeChangedSignal("InRound"):Connect(function() if gfx() then queue() end end) -- GuiFixNov11c: the bottom fade follows the round
-- GuiFixNov11d: re-lay the tablet stack when the chat window opens or closes (no engine signal for it: a 1 s check, touch
-- tablets only, nothing done unless the state changed)
task.spawn(function()
	local last = nil
	while true do
		task.wait(1)
		if gfx() and DP.IsTouch and not DP.IsPhone and not DP.IsConsole then
			local now = chatOpenNow()
			if now ~= last then last = now queue() end
		end
	end
end)
-- GuiFixNov11c: re-lay the lobby stack when Roblox's chat window reports or changes its rect (touch, non-phone)
task.spawn(function()
	local ok, TCS = pcall(function() return game:GetService("TextChatService") end)
	local cfg = ok and TCS and (TCS:FindFirstChildOfClass("ChatWindowConfiguration") or TCS:WaitForChild("ChatWindowConfiguration", 15))
	if not cfg then return end
	for _, prop in ipairs({ "AbsoluteSize", "AbsolutePosition", "VerticalAlignment", "HorizontalAlignment", "Enabled" }) do
		pcall(function() cfg:GetPropertyChangedSignal(prop):Connect(function() if gfx() then queue() end end) end)
	end
end)
player:GetAttributeChangedSignal("HotbarSize"):Connect(queue) -- v266
pg.ChildAdded:Connect(function(c)
	queue()
	-- Roblox's touch controls: follow the real jump button
	if c.Name == "TouchGui" then
		task.delay(0.5, queue)
		c.DescendantAdded:Connect(function(d)
			if d.Name == "JumpButton" and d:IsA("GuiObject") then
				d:GetPropertyChangedSignal("AbsolutePosition"):Connect(queue)
				d:GetPropertyChangedSignal("AbsoluteSize"):Connect(queue)
				d:GetPropertyChangedSignal("Visible"):Connect(queue)
				queue()
			end
		end)
	end
end)
local tg = pg:FindFirstChild("TouchGui")
if tg then
	local jb = tg:FindFirstChild("JumpButton", true)
	if jb and jb:IsA("GuiObject") then
		jb:GetPropertyChangedSignal("AbsolutePosition"):Connect(queue)
		jb:GetPropertyChangedSignal("AbsoluteSize"):Connect(queue)
		jb:GetPropertyChangedSignal("Visible"):Connect(queue)
	end
end
player.CharacterAdded:Connect(function() task.delay(1, queue) end)
-- v305: the SPECTATE button moves beside the Spectate panel while you spectate, back when you stop
local v305Hooked = {}
local function v305HookSpectate(sg)
	if not (sg and sg.Name == "SpectateGUI" and sg:IsA("ScreenGui")) or v305Hooked[sg] then return end
	v305Hooked[sg] = true
	sg:GetPropertyChangedSignal("Enabled"):Connect(queue)
	local function hookMain(m)
		if m and m.Name == "Main" and m:IsA("GuiObject") then
			m:GetPropertyChangedSignal("Visible"):Connect(queue)
			m:GetPropertyChangedSignal("AbsoluteSize"):Connect(queue)
		end
	end
	hookMain(sg:FindFirstChild("Main"))
	sg.ChildAdded:Connect(hookMain)
end
v305HookSpectate(pg:FindFirstChild("SpectateGUI"))
pg.ChildAdded:Connect(v305HookSpectate)
Players.PlayerAdded:Connect(queue) -- v299: the kill feed follows the player list's height
Players.PlayerRemoving:Connect(function() task.delay(0.2, queue) end)

-- console: gamepad selection lands inside a menu when it opens
-- v(Nov 9 layout pass): + HowToPlayGUI (gamepad selection on open, B closes, selection back to the opener)
-- v97x (Tab bug hunt, Nov 10): + PlayerCard (the Profile card opened from Index). It was in neither list, so on a controller the card
-- opened with nothing selected and B did nothing: no way to close it without a mouse or a tap. How to Play was not in the B list.
local menuNames = {"DailyRewardsGUI", "ShopGui", "BlessingsGUI", "BattlePassUI", "IndexGUI", "InventoryGUI", "SettingsGUI", "RollUI", "BrainrotUI", "HowToPlayGUI", "PlayerCard"}
-- ===== CONSOLE / GAMEPAD (v11) =====
-- B closes the top open menu (the builder's own animated close when it listens for the DP_Close attribute,
-- otherwise Enabled = false, which is what every one of these menus' X buttons ends with), LB/RB page the menu's
-- main scrolling list and move the selection into the new page, a bold selection outline, a button-prompt
-- strip at the bottom while a menu is open, and selection goes back to the HUD icon that opened the menu.
local UIS = game:GetService("UserInputService")
local closable = {"DailyRewardsGUI", "RollUI", "ShopGui", "BlessingsGUI", "BattlePassUI", "IndexGUI", "InventoryGUI", "SettingsGUI", "BrainrotUI", "HowToPlayGUI", "PlayerCard"} -- v97x: + How to Play, Profile card
local function padActive()
	if DP.IsConsole then return true end
	if not UIS.GamepadEnabled then return false end
	local last = UIS:GetLastInputType()
	return last ~= nil and tostring(last):find("Gamepad") ~= nil
end
local function topMenu()
	local best
	for _, n in ipairs(closable) do
		local g = DP.gui(pg, n)
		if g and g.Enabled then
			if not best or g.DisplayOrder > best.DisplayOrder then best = g end
		end
	end
	return best
end

-- selection outline: white 4pt rounded ring with a thin dark inner ring so it reads on light and dark panels
local selRing = Instance.new("Frame")
selRing.Name = "DP_SelectionRing"
selRing.BackgroundTransparency = 1
selRing.Size = UDim2.new(1, 10, 1, 10)
selRing.Position = UDim2.fromOffset(-5, -5)
do
	-- v(Nov 9 console pass): his colours: a gold #F5B73B ring with a navy #1E2A4A inner line (was white + black)
	local st = Instance.new("UIStroke"); st.Thickness = 5; st.Color = Color3.fromRGB(245, 183, 59); st.Parent = selRing
	local cr = Instance.new("UICorner"); cr.CornerRadius = UDim.new(0, 14); cr.Parent = selRing
	local inner = Instance.new("Frame")
	inner.BackgroundTransparency = 1; inner.Size = UDim2.new(1, -10, 1, -10); inner.Position = UDim2.fromOffset(5, 5)
	local st2 = Instance.new("UIStroke"); st2.Thickness = 2; st2.Color = Color3.fromRGB(30, 42, 74); st2.Transparency = 0; st2.Parent = inner
	local cr2 = Instance.new("UICorner"); cr2.CornerRadius = UDim.new(0, 10); cr2.Parent = inner
	inner.Parent = selRing
end
pcall(function() pg.SelectionImageObject = selRing end)

-- button-prompt strip (platform glyphs from UserInputService:GetImageForKeyCode, text fallback)
local hintGui = Instance.new("ScreenGui")
hintGui.Name = "DP_GamepadMenuHints"
hintGui.ResetOnSpawn = false
hintGui.IgnoreGuiInset = true
hintGui.DisplayOrder = 400
pcall(function() hintGui.ScreenInsets = Enum.ScreenInsets.DeviceSafeInsets end)
hintGui.Enabled = false
hintGui.Parent = pg
local hintBar = Instance.new("Frame")
hintBar.Name = "Bar"
hintBar.AnchorPoint = Vector2.new(0.5, 1)
hintBar.Position = UDim2.new(0.5, 0, 1, -12)
hintBar.Size = UDim2.fromOffset(0, 44)
hintBar.AutomaticSize = Enum.AutomaticSize.X
hintBar.BackgroundColor3 = Color3.fromRGB(15, 17, 26)
hintBar.BackgroundTransparency = 0.2
hintBar.Parent = hintGui
do
	local cr = Instance.new("UICorner"); cr.CornerRadius = UDim.new(0, 14); cr.Parent = hintBar
	local st = Instance.new("UIStroke"); st.Thickness = 2; st.Color = Color3.new(0, 0, 0); st.Parent = hintBar
	local pad = Instance.new("UIPadding"); pad.PaddingLeft = UDim.new(0, 14); pad.PaddingRight = UDim.new(0, 14); pad.Parent = hintBar
	local ll = Instance.new("UIListLayout"); ll.FillDirection = Enum.FillDirection.Horizontal
	ll.VerticalAlignment = Enum.VerticalAlignment.Center; ll.Padding = UDim.new(0, 18); ll.SortOrder = Enum.SortOrder.LayoutOrder; ll.Parent = hintBar
end
local function hintItem(order, keys, text)
	local item = Instance.new("Frame")
	item.Name = "Hint" .. order
	item.LayoutOrder = order
	item.BackgroundTransparency = 1
	item.Size = UDim2.fromOffset(0, 32)
	item.AutomaticSize = Enum.AutomaticSize.X
	local ll = Instance.new("UIListLayout"); ll.FillDirection = Enum.FillDirection.Horizontal
	ll.VerticalAlignment = Enum.VerticalAlignment.Center; ll.Padding = UDim.new(0, 6); ll.SortOrder = Enum.SortOrder.LayoutOrder; ll.Parent = item
	for i, kc in ipairs(keys) do
		local img = ""
		pcall(function() img = UIS:GetImageForKeyCode(kc) end)
		if img ~= nil and img ~= "" then
			local il = Instance.new("ImageLabel")
			il.BackgroundTransparency = 1; il.Size = UDim2.fromOffset(30, 30); il.Image = img; il.LayoutOrder = i; il.Parent = item
		else
			local tl = Instance.new("TextLabel")
			tl.BackgroundColor3 = Color3.new(1, 1, 1); tl.BackgroundTransparency = 0.85; tl.Size = UDim2.fromOffset(0, 28)
			tl.AutomaticSize = Enum.AutomaticSize.X; tl.Font = Enum.Font.FredokaOne; tl.TextSize = 18
			tl.TextColor3 = Color3.new(1, 1, 1); tl.Text = " " .. kc.Name:gsub("^Button", "") .. " "; tl.LayoutOrder = i; tl.Parent = item
			local cr = Instance.new("UICorner"); cr.CornerRadius = UDim.new(0, 8); cr.Parent = tl
		end
	end
	local t = Instance.new("TextLabel")
	t.BackgroundTransparency = 1; t.Size = UDim2.fromOffset(0, 30); t.AutomaticSize = Enum.AutomaticSize.X
	t.Font = Enum.Font.FredokaOne; t.TextSize = 20; t.TextColor3 = Color3.new(1, 1, 1); t.Text = text; t.LayoutOrder = 10
	t.Parent = item
	item.Parent = hintBar
	return item
end
hintItem(1, {Enum.KeyCode.ButtonA}, "Select")
hintItem(2, {Enum.KeyCode.ButtonB}, "Close")
local pageHint = hintItem(3, {Enum.KeyCode.ButtonL1, Enum.KeyCode.ButtonR1}, "Scroll")
DP.hud(hintBar)

-- the biggest scrolling list in a menu that actually has more to show
local function mainScroll(g)
	local best, bestArea = nil, 0
	for _, d in ipairs(g:GetDescendants()) do
		if d:IsA("ScrollingFrame") and d.Visible and d.AbsoluteSize.X > 40 and d.AbsoluteSize.Y > 40 then
			local more = d.AbsoluteCanvasSize.X > d.AbsoluteWindowSize.X + 4 or d.AbsoluteCanvasSize.Y > d.AbsoluteWindowSize.Y + 4
			local area = d.AbsoluteSize.X * d.AbsoluteSize.Y
			if more and area > bestArea then best, bestArea = d, area end
		end
	end
	return best
end

local function refreshHints()
	local g = topMenu()
	hintGui.Enabled = (g ~= nil) and padActive()
	hintBar.Position = UDim2.new(0.5, 0, 1, -(DP.IsConsole and 40 or 12))
	if hintGui.Enabled then pageHint.Visible = mainScroll(g) ~= nil end
end

local function pageMenu(dir)
	local g = topMenu()
	if not g then return end
	local sf = mainScroll(g)
	if not sf then return end
	local horiz = sf.AbsoluteCanvasSize.X > sf.AbsoluteWindowSize.X + 4
	local cp = sf.CanvasPosition
	if horiz then
		local maxX = math.max(0, sf.AbsoluteCanvasSize.X - sf.AbsoluteWindowSize.X)
		sf.CanvasPosition = Vector2.new(math.clamp(cp.X + dir * sf.AbsoluteWindowSize.X * 0.8, 0, maxX), cp.Y)
	else
		local maxY = math.max(0, sf.AbsoluteCanvasSize.Y - sf.AbsoluteWindowSize.Y)
		sf.CanvasPosition = Vector2.new(cp.X, math.clamp(cp.Y + dir * sf.AbsoluteWindowSize.Y * 0.8, 0, maxY))
	end
	task.spawn(function()
		task.wait() -- let AbsolutePositions update
		local p0, s0 = sf.AbsolutePosition, sf.AbsoluteSize
		local cur = GuiService.SelectedObject
		local ref = cur and (cur.AbsolutePosition + cur.AbsoluteSize / 2) or (p0 + s0 / 2)
		local best, bestD = nil, math.huge
		for _, d in ipairs(sf:GetDescendants()) do
			if d:IsA("GuiButton") and d.Visible and d.Selectable and d.AbsoluteSize.X > 8 then
				local c = d.AbsolutePosition + d.AbsoluteSize / 2
				if c.X >= p0.X and c.X <= p0.X + s0.X and c.Y >= p0.Y and c.Y <= p0.Y + s0.Y then
					local dd = horiz and math.abs(c.Y - ref.Y) * 4 + (dir > 0 and c.X or -c.X) or math.abs(c.X - ref.X) * 4 + (dir > 0 and c.Y or -c.Y)
					if dd < bestD then best, bestD = d, dd end
				end
			end
		end
		if best then pcall(function() GuiService.SelectedObject = best end) end
	end)
end

UIS.InputBegan:Connect(function(input)
	local g = topMenu()
	if not g then return end
	if input.KeyCode == Enum.KeyCode.ButtonB then
		-- v952: the "Buy this?" popup (SOPConfirmBuy) takes B for itself: B there closes ONLY the popup, not the Shop / Roll
		-- screen under it as well
		local cb = pg:FindFirstChild("SOPConfirmBuyGui")
		if cb and cb:IsA("ScreenGui") and (cb.Enabled or os.clock() - (tonumber(cb:GetAttribute("SOPClosedAt")) or -10) < 0.25) then return end
		if g:GetAttribute("DP_CloseHook") then
			g:SetAttribute("DP_Close", (g:GetAttribute("DP_Close") or 0) + 1)
		else
			g.Enabled = false
		end
	elseif input.KeyCode == Enum.KeyCode.ButtonR1 then
		pageMenu(1)
	elseif input.KeyCode == Enum.KeyCode.ButtonL1 then
		pageMenu(-1)
	end
end)
UIS.LastInputTypeChanged:Connect(refreshHints)

local function prepButtons(g)
	-- the full-screen dim backdrop must never take gamepad selection (A on it would close the menu)
	for _, d in ipairs(g:GetDescendants()) do
		if d:IsA("GuiButton") and d.Name == "Backdrop" then d.Selectable = false end
	end
end

local function hookMenu(g)
	if not g:IsA("ScreenGui") or g:GetAttribute("DP_MenuHooked") then return end
	g:SetAttribute("DP_MenuHooked", true)
	local opener = nil
	prepButtons(g)
	g.DescendantAdded:Connect(function(d)
		if d:IsA("GuiButton") and d.Name == "Backdrop" then d.Selectable = false end
	end)
	g:GetPropertyChangedSignal("Enabled"):Connect(function()
		if g.Enabled then
			local cur = GuiService.SelectedObject
			opener = (cur and not cur:IsDescendantOf(g)) and cur or nil
			DP.selectFirst(g)
		else
			DP.clearSelectionIn(g)
			-- console: v(Nov 9 console pass) the controller goes back to the GAME when a menu closes (the stick moves the
			-- character again). Only when the menu was opened from inside another menu that is still open does the
			-- selection go back to that button.
			if opener and padActive() and GuiService.SelectedObject == nil then
				local o = opener
				task.defer(function()
					local host = o.Parent and o:FindFirstAncestorWhichIsA("ScreenGui")
					if host and host ~= g and host.Enabled and table.find(menuNames, host.Name) and o.Visible then
						pcall(function() GuiService.SelectedObject = o end)
					end
				end)
			end
			opener = nil
		end
		refreshHints()
	end)
end
for _, n in ipairs(menuNames) do
	local g = DP.gui(pg, n)
	if g then hookMenu(g) end
end

-- ===== v(Nov 9 console pass) =====
-- (1) a scrolling list follows the controller: when the selection lands on a button that is outside its list's window,
--     the list scrolls just enough to show it (works for up/down and side-scrolling lists).
local function keepVisible(sel)
	local sf = sel:FindFirstAncestorWhichIsA("ScrollingFrame")
	while sf do
		local wp, ws = sf.AbsolutePosition, sf.AbsoluteWindowSize
		local p, s = sel.AbsolutePosition, sel.AbsoluteSize
		local k = 1 -- CanvasPosition is in on-screen pixels (it ignores a UIScale above the list; measured in PassTrackView)
		local cp = sf.CanvasPosition
		local dx, dy = 0, 0
		local pad = 10 * k
		if p.Y < wp.Y then dy = p.Y - wp.Y - pad elseif p.Y + s.Y > wp.Y + ws.Y then dy = math.min(p.Y - wp.Y - pad, p.Y + s.Y - (wp.Y + ws.Y) + pad) end
		if p.X < wp.X then dx = p.X - wp.X - pad elseif p.X + s.X > wp.X + ws.X then dx = math.min(p.X - wp.X - pad, p.X + s.X - (wp.X + ws.X) + pad) end
		if dx ~= 0 or dy ~= 0 then
			local maxX = math.max(0, (sf.AbsoluteCanvasSize.X - ws.X) / k)
			local maxY = math.max(0, (sf.AbsoluteCanvasSize.Y - ws.Y) / k)
			sf.CanvasPosition = Vector2.new(math.clamp(cp.X + dx / k, 0, maxX), math.clamp(cp.Y + dy / k, 0, maxY))
		end
		sf = sf:FindFirstAncestorWhichIsA("ScrollingFrame")
	end
end
GuiService:GetPropertyChangedSignal("SelectedObject"):Connect(function()
	local sel = GuiService.SelectedObject
	if sel and padActive() then pcall(keepVisible, sel) end
end)

-- (2) the lobby menu bar from a controller: D-pad UP puts the selection on the HUD menu buttons (Shop, Roll, Blessings,
--     ...; the D-pad then moves between them, A opens one), B takes it back to the game. A small "Menus" hint shows in
--     the lobby while a controller is in use. Nothing changes for mouse, keyboard or touch.
local function hudButtons()
	local out = {}
	local hud = DP.gui(pg, "HUD")
	if not (hud and hud.Enabled) then return out end
	local vp = DP.Viewport
	for _, d in ipairs(hud:GetDescendants()) do
		if d:IsA("GuiButton") and d.Selectable and d.AbsoluteSize.X > 16 and d.AbsoluteSize.X < vp.X * 0.5 then
			local ok = true
			local c = d
			while c and c ~= hud do
				if c:IsA("GuiObject") and not c.Visible then ok = false break end
				c = c.Parent
			end
			if ok then table.insert(out, d) end
		end
	end
	return out
end
local function inLobby() return player:GetAttribute("InRound") ~= true end
local function anyMenuOpen()
	if topMenu() then return true end
	for _, n in ipairs(menuNames) do local g = DP.gui(pg, n) if g and g.Enabled then return true end end
	for _, n in ipairs({ "DailySpinPanel", "StarterPickGui" }) do
		local g = DP.gui(pg, n)
		if g and g.Enabled then
			local m = g:FindFirstChild("Modal", true)
			if n ~= "DailySpinPanel" or (m and m:IsA("GuiObject") and m.Visible) then return true end
		end
	end
	return false
end
local function selInHud()
	local sel = GuiService.SelectedObject
	local hud = DP.gui(pg, "HUD")
	return sel ~= nil and hud ~= nil and sel:IsDescendantOf(hud)
end
local function focusHud()
	local list = hudButtons()
	-- the top-left menu button first (the lobby column), then the D-pad walks the rest
	local best, bestK = nil, math.huge
	for _, b in ipairs(list) do
		local k = b.AbsolutePosition.X + b.AbsolutePosition.Y * 0.25
		if k < bestK then best, bestK = b, k end
	end
	if best then pcall(function() GuiService.SelectedObject = best end) end
	return best
end
DP.focusLobbyMenu = focusHud -- (also handy for any later "Menus" button)

local lobbyHint = hintItem(4, { Enum.KeyCode.DPadUp }, "Menus")
local backHint = hintItem(5, { Enum.KeyCode.ButtonB }, "Back")
lobbyHint.Visible = false
backHint.Visible = false
local function lobbyHintsRefresh()
	if topMenu() then
		lobbyHint.Visible = false backHint.Visible = false
		for _, c in ipairs(hintBar:GetChildren()) do if c:IsA("Frame") and (c.Name == "Hint1" or c.Name == "Hint2") then c.Visible = true end end
		hintBar.AnchorPoint = Vector2.new(0.5, 1)
		return
	end
	local show = padActive() and inLobby() and not anyMenuOpen() and #hudButtons() > 0
	for _, c in ipairs(hintBar:GetChildren()) do
		if c:IsA("Frame") and (c.Name == "Hint1" or c.Name == "Hint2" or c.Name == "Hint3") then c.Visible = show and selInHud() and c.Name == "Hint1" end
	end
	lobbyHint.Visible = show and not selInHud()
	backHint.Visible = show and selInHud()
	hintGui.Enabled = show
	if show then
		hintBar.AnchorPoint = Vector2.new(1, 1)
		hintBar.Position = UDim2.new(1, -(DP.IsConsole and 96 or 20), 1, -(DP.IsConsole and 40 or 12))
	end
end
local baseRefresh = refreshHints
refreshHints = function()
	hintBar.AnchorPoint = Vector2.new(0.5, 1)
	baseRefresh()
	pcall(lobbyHintsRefresh)
end
GuiService:GetPropertyChangedSignal("SelectedObject"):Connect(function() pcall(lobbyHintsRefresh) end)
UIS.LastInputTypeChanged:Connect(function() pcall(lobbyHintsRefresh) end)
player:GetAttributeChangedSignal("InRound"):Connect(function()
	if not inLobby() and selInHud() then pcall(function() GuiService.SelectedObject = nil end) end
	pcall(lobbyHintsRefresh)
end)
task.spawn(function()
	while true do
		task.wait(1.5)
		if padActive() then pcall(lobbyHintsRefresh) end
	end
end)
UIS.InputBegan:Connect(function(input)
	if topMenu() then return end
	if input.KeyCode == Enum.KeyCode.DPadUp then
		if padActive() and inLobby() and not anyMenuOpen() and GuiService.SelectedObject == nil then focusHud() end
	elseif input.KeyCode == Enum.KeyCode.ButtonB then
		if selInHud() then
			pcall(function() GuiService.SelectedObject = nil end)
		else
			-- the end-of-round results card has an X but no B: B hides it the same way
			local rr = DP.gui(pg, "RoundResultsGUI")
			if rr and rr.Enabled and not anyMenuOpen() then rr.Enabled = false end
		end
	end
end)
pg.ChildAdded:Connect(function(c)
	if table.find(menuNames, c.Name) then hookMenu(c) end
end)

applyAll()
task.delay(1, applyAll)
task.delay(3, applyAll)
````

## s0444-part-1

Path: `StarterPlayer/StarterPlayerScripts/FlashClient.client.lua`

Class: LocalScript. Source line 1; part 1 of 1. Full script SHA-256: `28d7d34d7f4f1ab7fe72819082e4bf31932faaa9fc2b62f3ec067e3806418bd4`.

````lua
-- FlashClient (Tab, SOP Test): Flash's own side of her blessing (FlashServer) + (v923) the THUNDERSTRIKE look on every client.
-- v918 "Lightning Dash" (the owner Nov 9: "it's just a dash no cloak"): the v527 cloak screen (yellow edge, "INVISIBLE") is gone.
-- FlashServer says "dashgo" and this script DASHES her (doDash below). On HER screen only: an FOV punch, a shake, a quick white-blue
-- flash and a sky flash (a local brightness pop) as the thunderstorm bolt hits. Anyone else near gets only a small shake.
local Players = game:GetService("Players")
local RS = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")
local Lighting = game:GetService("Lighting")
local player = Players.LocalPlayer
local ev = RS:WaitForChild("FlashEvent", 30)
if not ev then return end
local function __sopMotionOff() -- v97x (Tab bug hunt, Nov 10): Settings > Camera Shake off / Reduced Motion = no camera shake or FOV kick here
	local p = game:GetService("Players").LocalPlayer
	return p ~= nil and (p:GetAttribute("ReducedMotion") == true or p:GetAttribute("CameraShake") == false)
end
local function fov(d, t)
	if __sopMotionOff() then return end
	local cam = workspace.CurrentCamera
	if not cam then return end
	local base = cam.FieldOfView
	TweenService:Create(cam, TweenInfo.new(0.08), { FieldOfView = base + d }):Play()
	task.delay(0.1, function() TweenService:Create(cam, TweenInfo.new(t, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), { FieldOfView = base }):Play() end)
end
local function shake(mag, dur)
	if __sopMotionOff() then return end
	local t0 = os.clock()
	local name = "FlashShake" .. tostring(t0)
	RunService:BindToRenderStep(name, Enum.RenderPriority.Camera.Value + 3, function()
		local u = (os.clock() - t0) / dur
		if u >= 1 then RunService:UnbindFromRenderStep(name) return end
		local m = mag * (1 - u) ^ 2
		local cam = workspace.CurrentCamera
		if cam then cam.CFrame = cam.CFrame * CFrame.Angles(math.rad((math.random() - 0.5) * m), math.rad((math.random() - 0.5) * m), 0) end
	end)
end
local function __sopFlashOff() local p = game:GetService("Players").LocalPlayer return p ~= nil and p:GetAttribute("ScreenFlash") == false end -- v97x: Settings > Screen Flash off
local function flashScreen(alpha)
	if __sopFlashOff() then return end
	local pg = player:FindFirstChildOfClass("PlayerGui")
	if not pg then return end
	local g = Instance.new("ScreenGui") g.Name = "FlashWhite" g.IgnoreGuiInset = true g.ResetOnSpawn = false g.DisplayOrder = 20
	local f = Instance.new("Frame") f.Size = UDim2.fromScale(1, 1) f.BackgroundColor3 = Color3.fromRGB(220, 240, 255) f.BackgroundTransparency = alpha or 0.72 f.BorderSizePixel = 0 f.Parent = g
	g.Parent = pg
	TweenService:Create(f, TweenInfo.new(0.15), { BackgroundTransparency = 1 }):Play()
	game:GetService("Debris"):AddItem(g, 0.25)
end
-- v918 sky flash, her client only: the world pops bright for a moment and settles (a ColorCorrection of her own, removed after)
local function skyFlash()
	if __sopFlashOff() then return end
	local cc = Instance.new("ColorCorrectionEffect") cc.Name = "FlashSkyPop" cc.Brightness = 0.32 cc.Contrast = 0.15 cc.TintColor = Color3.fromRGB(235, 242, 255)
	cc.Parent = Lighting
	TweenService:Create(cc, TweenInfo.new(0.38, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), { Brightness = 0, Contrast = 0, TintColor = Color3.new(1, 1, 1) }):Play()
	game:GetService("Debris"):AddItem(cc, 0.45)
end
-- v918 FLASH DASH (the owner Nov 9 12:37-12:44 PM). She zips FLAT the way she is steering (Humanoid.MoveDirection, already flat, so
-- a tilted camera changes nothing; where she faces when there is no input) for exactly `dist` studs at `speed`, facing locked (no
-- spin), gravity held off for the dash + a short hang (works in the air too: a falling dash goes straight across), then she lets go
-- keeping `keep` studs/s (under her walk speed: a clean stop, no slide, no boost). Stops early at a wall or if another player is
-- right in front of her (she never shoves anyone), or if the server says "dashstop" (death, morph, Chronos, round end).
local dashTok = 0
local function stasis(c) return c and (type(c:GetAttribute("ChronosStasis")) == "number" or player:GetAttribute("RoundFrozen") == true) end
local function cleanup(r)
	for _, n in ipairs({ "FlashDashLV", "FlashDashAO", "FlashDashAtt" }) do local o = r:FindFirstChild(n) if o then o:Destroy() end end
end
local function doDash(dist, speed, keep, hang)
	local c = player.Character
	local r = c and c:FindFirstChild("HumanoidRootPart") local h = c and c:FindFirstChildOfClass("Humanoid")
	if not r or not h or h.Health <= 0 or r.Anchored then return end
	dist = typeof(dist) == "number" and dist or 52 speed = typeof(speed) == "number" and speed or 120
	keep = typeof(keep) == "number" and keep or 14 hang = typeof(hang) == "number" and hang or 0.1
	local md = h.MoveDirection
	local dir = Vector3.new(md.X, 0, md.Z)
	if dir.Magnitude < 0.1 then local lv = r.CFrame.LookVector dir = Vector3.new(lv.X, 0, lv.Z) end
	if dir.Magnitude < 0.05 then return end
	dir = dir.Unit
	dashTok += 1
	local tok = dashTok
	cleanup(r)
	local att = Instance.new("Attachment") att.Name = "FlashDashAtt" att.Parent = r
	local lv = Instance.new("LinearVelocity") lv.Name = "FlashDashLV" lv.Attachment0 = att
	lv.RelativeTo = Enum.ActuatorRelativeTo.World lv.VelocityConstraintMode = Enum.VelocityConstraintMode.Vector
	lv.MaxForce = math.huge lv.VectorVelocity = dir * speed lv.Parent = r
	local ao = Instance.new("AlignOrientation") ao.Name = "FlashDashAO" ao.Mode = Enum.OrientationAlignmentMode.OneAttachment
	ao.Attachment0 = att ao.RigidityEnabled = true ao.CFrame = CFrame.lookAt(Vector3.zero, dir) ao.Parent = r
	local auto = h.AutoRotate
	h.AutoRotate = false
	r.CFrame = CFrame.lookAt(r.Position, r.Position + dir)
	r.AssemblyAngularVelocity = Vector3.zero
	r.AssemblyLinearVelocity = dir * speed
	local op = OverlapParams.new() op.FilterType = Enum.RaycastFilterType.Exclude op.FilterDescendantsInstances = { c }
	local rp = RaycastParams.new() rp.FilterType = Enum.RaycastFilterType.Exclude rp.FilterDescendantsInstances = { c } rp.IgnoreWater = true
	local start = r.Position
	local t0, slow = os.clock(), 0
	local hangAt = nil
	local last = r.Position
	while dashTok == tok do
		local dt = RunService.Heartbeat:Wait()
		if dashTok ~= tok or not r.Parent or h.Health <= 0 or player.Character ~= c or stasis(c) or r.Anchored then break end
		local t = os.clock() - t0
		local done = Vector3.new(r.Position.X - start.X, 0, r.Position.Z - start.Z):Dot(dir)
		if not hangAt then
			local leftD = dist - done
			if leftD <= 0.05 or t > dist / speed * 1.8 + 0.1 then
				hangAt = os.clock() lv.VectorVelocity = dir * keep
			else
				-- land exactly on the distance: the last frame slows to what is left
				if leftD < speed * dt * 1.5 then lv.VectorVelocity = dir * math.max(leftD / math.max(dt, 1 / 240), keep) end
				-- another player (or a bot) right in front: stop, never shove
				local blocked = false
				for _, p in ipairs(workspace:GetPartBoundsInRadius(r.Position + dir * 3.2, 2.6, op)) do
					local m = p:FindFirstAncestorOfClass("Model")
					if m and m ~= c and m:FindFirstChildOfClass("Humanoid") then blocked = true break end
				end
				local moved = Vector3.new(r.Position.X - last.X, 0, r.Position.Z - last.Z).Magnitude
				if moved < speed * dt * 0.2 then slow += 1 else slow = 0 end
				-- a wall: stop instead of grinding into it. Nov 9 2026 (task 98ea3ba3): late rounds (pillars closing in, gap ~24) her
				-- flat dash caught the SIDE of the next pillar's rounded capital just under its lip, stopped and she fell. Now if the
				-- top of what she ran into is at most LIFT_MAX studs above her feet (a pillar's lip), she pops up onto that top and the
				-- dash carries on (same distance: it is measured flat). A taller wall, no room on top, or a player still stops her.
				if not blocked then
					local LIFT_MAX = 7.5
					local feet = math.max(3, h.HipHeight + r.Size.Y / 2)
					local hit
					for _, up in ipairs({ 0, 1.2, -(feet * 0.5), -(feet - 0.6) }) do
						local hh = workspace:Raycast(r.Position + Vector3.new(0, up, 0), dir * 3.5, rp)
						if hh and hh.Instance.CanCollide and hh.Normal.Y < 0.7 then hit = hh break end
					end
					local wall = hit ~= nil and math.abs(hit.Normal.Y) < 0.5
					if hit or slow >= 3 then
						local popped = false
						local body = hit and hit.Instance:FindFirstAncestorOfClass("Model")
						if not (body and body:FindFirstChildOfClass("Humanoid")) then
							-- the lip of a pillar is rounded: read the top a few studs in, take the highest flat-ish spot
							local base = hit and Vector3.new(hit.Position.X, 0, hit.Position.Z) or Vector3.new(r.Position.X, 0, r.Position.Z) + dir * 3
							local feetY = r.Position.Y - feet
							local topY
							for _, k in ipairs({ 1.2, 2.5, 4, 5.5 }) do
								local q = base + dir * k
								local tp = workspace:Raycast(Vector3.new(q.X, feetY + LIFT_MAX + 0.6, q.Z), Vector3.new(0, -(LIFT_MAX + 1.2), 0), rp)
								if tp and tp.Instance.CanCollide and tp.Normal.Y > 0.45 then topY = math.max(topY or -math.huge, tp.Position.Y) end
							end
							if topY then
								local lift = topY + 0.3 - feetY
								if lift > 0.15 and lift <= LIFT_MAX then
									local room = true
									local up = r.Position + Vector3.new(0, lift + 0.4, 0)
									for _, p in ipairs(workspace:GetPartBoundsInBox(CFrame.new(up + dir * 1.5), Vector3.new(2.2, feet * 2 - 1.4, 2.2), op)) do
										if p.CanCollide then room = false break end
									end
									if room then r.CFrame = r.CFrame + Vector3.new(0, lift, 0) popped = true slow = 0 end
								end
							end
						end
						if not popped and wall then blocked = true end
					end
				end
				if blocked or slow >= 4 then break end
			end
		elseif os.clock() - hangAt >= hang then
			break
		end
		last = r.Position
	end
	if dashTok ~= tok then return end
	pcall(function() lv:Destroy() ao:Destroy() att:Destroy() end)
	if h.Parent then h.AutoRotate = auto end
	if r.Parent and not r.Anchored then r.AssemblyLinearVelocity = dir * keep r.AssemblyAngularVelocity = Vector3.zero end
	if r.Parent then pcall(function() ev:FireServer("dashend", r.Position) end) end
end
local function stopDash()
	dashTok += 1
	local c = player.Character local r = c and c:FindFirstChild("HumanoidRootPart") local h = c and c:FindFirstChildOfClass("Humanoid")
	if r then cleanup(r) end
	if h then h.AutoRotate = true end
end

-- ===== v923 THUNDERSTRIKE (the owner Nov 9 12:45 PM: "a big thunderstorms lighting vfx" ... "Thunderstike* work hard on this make it
-- all cool and stuff"). Drawn on EVERY client from FlashServer's "storm" / "stormland" (local parts, nothing replicates, all gone
-- in about 1.6 s; ~30 parts at the most per dash, the rest is Beams on Terrain attachments, which cost almost nothing on a phone):
--   start: a THICK jagged bolt cracks down from the sky (white-hot neon core + a wide gold glow + a blue-white haze, 3 forks) and
--          flickers 3 times in ~0.45 s, a sky flash, a white-blue impact flash with a big light, a light column, two shockwave
--          rings, ground cracks, a scorch, sparks + dust, and the thunder.
--   path:  an electric trail on her while she dashes, then crackling jagged arcs along the whole path.
--   land:  a second, shorter bolt onto where she lands, a spark burst, neon shards and a ring.
--   her screen only: shake + a ~0.15 s brightness pulse (the screen flash is in "dashgo" below). Nobody else's screen flashes.
local Debris = game:GetService("Debris")
local Terrain = workspace.Terrain
local fxLocal = Instance.new("Folder") fxLocal.Name = "FlashStormFX" fxLocal.Parent = workspace
local C_CORE = Color3.fromRGB(255, 252, 225)
local C_GOLD = Color3.fromRGB(255, 196, 0)
local C_HAZE = Color3.fromRGB(70, 125, 255)
local C_CLOUD = Color3.fromRGB(58, 62, 82)
local C_BLUE = Color3.fromRGB(205, 225, 255)
local SPARK_TEX = "rbxasset://textures/particles/sparkles_main.dds"
local SMOKE_TEX = "rbxasset://textures/particles/smoke_main.dds"
local SND = { crack = "rbxassetid://9117982785", thunder = "rbxassetid://9114277757", zap = "rbxassetid://9125980435" } -- (all already in the place)
local rng = Random.new()
local function P(name, size, cf, color, transp, shape, mat)
	local p = Instance.new("Part") p.Name = name p.Anchored = true p.CanCollide = false p.CanTouch = false p.CanQuery = false p.CastShadow = false
	p.Size = size p.CFrame = cf p.Color = color p.Material = mat or Enum.Material.Neon p.Transparency = transp or 0
	if shape then p.Shape = shape end
	p.Parent = fxLocal
	return p
end
local function att(pos, life)
	local a = Instance.new("Attachment") a.Parent = Terrain a.Position = pos
	Debris:AddItem(a, life)
	return a
end
local function beam(a0, a1, color, w, life)
	local b = Instance.new("Beam") b.Attachment0 = a0 b.Attachment1 = a1 b.Color = ColorSequence.new(color)
	local hot = color == C_CORE
	b.Width0 = w b.Width1 = w b.FaceCamera = true b.LightEmission = hot and 1 or 0.15 b.LightInfluence = 0 b.Brightness = hot and 2 or 1.2 b.Segments = 1
	b.Transparency = NumberSequence.new(0) b.Parent = a0
	Debris:AddItem(b, life)
	return b
end
local function soundAt(pos, id, vol, pitch, life)
	local a = att(pos, life or 6)
	local s = Instance.new("Sound") s.SoundId = id s.Volume = vol s.PlaybackSpeed = pitch or 1 s.RollOffMinDistance = 25 s.RollOffMaxDistance = 400
	s.Parent = a s:Play()
end
-- a jagged channel from a to b: midpoint displacement (big kinks high up, small ones near the ground), n points
local function channel(a, b, n, rough)
	local pts = { a }
	for i = 1, n - 1 do
		local u = i / n
		local p = a:Lerp(b, u)
		local k = rough * (0.35 + 0.65 * math.sin(u * math.pi))
		table.insert(pts, p + Vector3.new(rng:NextNumber(-k, k), rng:NextNumber(-k, k) * 0.35, rng:NextNumber(-k, k)))
	end
	table.insert(pts, b)
	return pts
end
-- draw a channel as layers: { neon core parts (optional), beam layers }. Returns a setter vis(alpha 0..1) for the flicker.
local function drawChannel(pts, life, coreW, layers, useParts)
	local parts, beams = {}, {}
	local atts = {}
	for i, p in ipairs(pts) do atts[i] = att(p, life + 0.1) end
	for i = 1, #pts - 1 do
		local a, b = pts[i], pts[i + 1]
		local len = (b - a).Magnitude
		if len > 0.05 then
			if useParts then
				local cf = CFrame.lookAt(a, b) * CFrame.new(0, 0, -len / 2)
				local s = P("StormCore", Vector3.new(coreW, coreW, len + coreW * 0.6), cf, C_CORE, 0)
				Debris:AddItem(s, life + 0.05)
				table.insert(parts, s)
			end
			for _, L in ipairs(layers) do
				local bm = beam(atts[i], atts[i + 1], L[1], L[2], life + 0.05)
				table.insert(beams, { bm, L[3] })
			end
		end
	end
	return function(alpha)
		for _, s in ipairs(parts) do if s.Parent then s.Transparency = 1 - alpha end end
		for _, e in ipairs(beams) do
			local bm, base = e[1], e[2]
			if bm.Parent then bm.Transparency = NumberSequence.new(1 - (1 - base) * alpha) end
		end
	end
end
-- the flicker: on, dim, on, dim, on, then fade (the classic triple re-strike), ~0.45 s
local FLICK = { { 0, 1 }, { 0.055, 0.12 }, { 0.095, 1 }, { 0.16, 0.2 }, { 0.2, 1 }, { 0.27, 0.85 }, { 0.46, 0 } }
local function flicker(setters, scale)
	scale = scale or 1
	local t0 = os.clock()
	local conn
	conn = RunService.Heartbeat:Connect(function()
		local t = (os.clock() - t0) / scale
		local a = 0
		if t >= FLICK[#FLICK][1] then a = 0
		else
			for i = 1, #FLICK - 1 do
				local k0, k1 = FLICK[i], FLICK[i + 1]
				if t >= k0[1] and t < k1[1] then
					-- the "on" beats snap, the last segment fades smoothly
					if i >= #FLICK - 2 then a = k0[2] + (k1[2] - k0[2]) * ((t - k0[1]) / (k1[1] - k0[1])) else a = k0[2] end
					break
				end
			end
		end
		for _, f in ipairs(setters) do f(a) end
		if t >= FLICK[#FLICK][1] then conn:Disconnect() end
	end)
end
local function bolt(top, ground, opts)
	local setters = {}
	local n = opts.n or 11
	local pts = channel(top, ground, n, opts.rough or 9)
	local life = 0.5 * (opts.scale or 1)
	table.insert(setters, drawChannel(pts, life, opts.coreW or 1.6, {
		{ C_HAZE, opts.hazeW or 18, 0.62 },
		{ C_GOLD, opts.glowW or 7, 0.08 },
		{ C_CORE, (opts.coreW or 1.6) * 1.5, 0 },
	}, true))
	-- forks off the upper and middle kinks, heading down and out
	for k = 1, (opts.forks or 3) do
		local idx = math.clamp(math.floor(n * (0.2 + 0.5 * (k - 1) / math.max(1, (opts.forks or 3) - 1))) + rng:NextInteger(-1, 1), 2, n - 2)
		local from = pts[idx]
		local away = Vector3.new(rng:NextNumber(-1, 1), 0, rng:NextNumber(-1, 1))
		if away.Magnitude < 0.2 then away = Vector3.new(1, 0, 0) end
		local L = (opts.forkLen or 34) * rng:NextNumber(0.7, 1.15)
		local to = from + away.Unit * L * 0.75 + Vector3.new(0, -L * 0.7, 0)
		local fp = channel(from, to, 5, (opts.rough or 9) * 0.55)
		table.insert(setters, drawChannel(fp, life, 0, {
			{ C_GOLD, (opts.glowW or 7) * 0.55, 0.12 },
			{ C_CORE, (opts.coreW or 1.6) * 0.8, 0.05 },
		}, false))
	end
	flicker(setters, opts.scale)
	return pts
end
local function ring(pos, d0, d1, t, color, transp)
	local p = P("StormRing", Vector3.new(0.3, d0, d0), CFrame.new(pos) * CFrame.Angles(0, 0, math.rad(90)), color, transp or 0.05, Enum.PartType.Cylinder)
	TweenService:Create(p, TweenInfo.new(t, Enum.EasingStyle.Quart, Enum.EasingDirection.Out), { Size = Vector3.new(0.08, d1, d1), Transparency = 1 }):Play()
	Debris:AddItem(p, t + 0.05)
end
local function burst(pos, nSpark, speed, dust)
	local holder = P("StormBurst", Vector3.new(1, 1, 1), CFrame.new(pos), C_GOLD, 1)
	local e = Instance.new("ParticleEmitter") e.Texture = SPARK_TEX e.Color = ColorSequence.new(C_CORE, C_GOLD) e.LightEmission = 1 e.LightInfluence = 0
	e.Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, 1.6), NumberSequenceKeypoint.new(1, 0) }) e.Lifetime = NumberRange.new(0.25, 0.55)
	e.Speed = NumberRange.new(speed * 0.5, speed) e.SpreadAngle = Vector2.new(180, 180) e.Acceleration = Vector3.new(0, -60, 0) e.Drag = 2.5
	e.Rate = 0 e.Parent = holder e:Emit(nSpark)
	if dust then
		local d = Instance.new("ParticleEmitter") d.Texture = SMOKE_TEX d.Color = ColorSequence.new(Color3.fromRGB(150, 155, 170)) d.LightInfluence = 0.6
		d.Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, 3), NumberSequenceKeypoint.new(1, 9) })
		d.Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.55), NumberSequenceKeypoint.new(1, 1) })
		d.Lifetime = NumberRange.new(0.6, 1.0) d.Speed = NumberRange.new(10, 20) d.SpreadAngle = Vector2.new(80, 80) d.EmissionDirection = Enum.NormalId.Top
		d.Drag = 3 d.Rate = 0 d.Parent = holder d:Emit(10)
	end
	Debris:AddItem(holder, 1.2)
end
local function flashBall(pos, d0, d1, t, range, bright, transp)
	local b = P("StormFlash", Vector3.new(d0, d0, d0), CFrame.new(pos), C_BLUE, transp or 0.1, Enum.PartType.Ball)
	local l = Instance.new("PointLight") l.Color = C_BLUE l.Range = range l.Brightness = bright l.Shadows = false l.Parent = b
	TweenService:Create(b, TweenInfo.new(t, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), { Size = Vector3.new(d1, d1, d1), Transparency = 1 }):Play()
	TweenService:Create(l, TweenInfo.new(t + 0.1, Enum.EasingStyle.Quad, Enum.EasingDirection.In), { Brightness = 0 }):Play()
	Debris:AddItem(b, t + 0.15)
	return l
end
local function cracks(g, n, len)
	for k = 1, n do
		local ang = (k / n) * math.pi * 2 + rng:NextNumber(0, 0.5)
		local d = Vector3.new(math.cos(ang), 0, math.sin(ang))
		local L = len * rng:NextNumber(0.7, 1.2)
		local pts = { g + Vector3.new(0, 0.25, 0) }
		for i = 1, 3 do
			local side = d:Cross(Vector3.yAxis) * rng:NextNumber(-1.4, 1.4)
			table.insert(pts, g + Vector3.new(0, 0.25, 0) + d * (L * i / 3) + side)
		end
		local set = drawChannel(pts, 1.0, 0, { { C_GOLD, 1.3, 0 }, { C_CORE, 0.45, 0 } }, false)
		local t0 = os.clock()
		local c c = RunService.Heartbeat:Connect(function()
			local u = (os.clock() - t0) / 0.95
			set(math.max(0, 1 - u * u))
			if u >= 1 then c:Disconnect() end
		end)
	end
end
local function scorch(g)
	local s = P("StormScorch", Vector3.new(0.12, 14, 14), CFrame.new(g + Vector3.new(0, 0.06, 0)) * CFrame.Angles(0, 0, math.rad(90)), Color3.fromRGB(28, 28, 36), 0.2, Enum.PartType.Cylinder, Enum.Material.SmoothPlastic)
	TweenService:Create(s, TweenInfo.new(1.5, Enum.EasingStyle.Quad, Enum.EasingDirection.In), { Transparency = 1 }):Play()
	Debris:AddItem(s, 1.6)
end
local function column(g, h, w)
	local c = P("StormColumn", Vector3.new(h, w, w), CFrame.new(g + Vector3.new(0, h / 2, 0)) * CFrame.Angles(0, 0, math.rad(90)), C_CORE, 0.25, Enum.PartType.Cylinder)
	TweenService:Create(c, TweenInfo.new(0.32, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), { Size = Vector3.new(h, w * 0.15, w * 0.15), Transparency = 1 }):Play()
	Debris:AddItem(c, 0.4)
end
local function shards(g, n)
	for k = 1, n do
		local ang = (k / n) * math.pi * 2 + rng:NextNumber(0, 0.6)
		local d = Vector3.new(math.cos(ang), rng:NextNumber(0.4, 1.0), math.sin(ang)).Unit
		local s = P("StormShard", Vector3.new(0.35, 0.35, 2.2), CFrame.lookAt(g, g + d), (k % 2 == 0) and C_GOLD or C_CORE, 0)
		TweenService:Create(s, TweenInfo.new(0.42, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), { CFrame = CFrame.lookAt(g + d * 9, g + d * 12), Size = Vector3.new(0.1, 0.1, 0.6), Transparency = 1 }):Play()
		Debris:AddItem(s, 0.5)
	end
end
-- the electric trail ON her while she dashes (a Trail between two attachments on her root, client-local, removed after)
local function liveTrail(char)
	local r = char and char:FindFirstChild("HumanoidRootPart")
	if not r then return end
	local a0 = Instance.new("Attachment") a0.Name = "StormTrailA0" a0.Position = Vector3.new(0, 1.6, 0) a0.Parent = r
	local a1 = Instance.new("Attachment") a1.Name = "StormTrailA1" a1.Position = Vector3.new(0, -1.8, 0) a1.Parent = r
	local tr = Instance.new("Trail") tr.Attachment0 = a0 tr.Attachment1 = a1 tr.FaceCamera = true tr.LightEmission = 1 tr.LightInfluence = 0 tr.Brightness = 3
	tr.Color = ColorSequence.new(C_CORE, C_GOLD) tr.Lifetime = 0.35 tr.MinLength = 0.2
	tr.Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.05), NumberSequenceKeypoint.new(1, 1) }) tr.Parent = r
	task.delay(0.8, function() tr.Enabled = false end)
	Debris:AddItem(tr, 1.3) Debris:AddItem(a0, 1.3) Debris:AddItem(a1, 1.3)
end
-- crackle along the dash path: 3 jagged arcs from start to end (beams), flickering out, plus a few small sparks jumping off it
local function pathCrackle(a, b)
	local d = b - a
	local len = d.Magnitude
	if len < 2 then return end
	local setters = {}
	for k = 1, 3 do
		local off = Vector3.new(0, -2.4 + k * 0.8, 0)
		local pts = channel(a + off, b + off, math.clamp(math.floor(len / 4), 6, 14), 2.2)
		table.insert(setters, drawChannel(pts, 0.75, 0, { { C_GOLD, k == 2 and 4 or 2.6, 0.1 }, { C_CORE, k == 2 and 1.1 or 0.7, 0 } }, false))
	end
	-- small arcs hopping off the path
	for k = 1, 4 do
		local p = a:Lerp(b, k / 5) + Vector3.new(0, -0.8, 0)
		local q = p + Vector3.new(rng:NextNumber(-4, 4), rng:NextNumber(-2.5, 3), rng:NextNumber(-4, 4))
		table.insert(setters, drawChannel(channel(p, q, 3, 1.5), 0.75, 0, { { C_GOLD, 1.4, 0.15 }, { C_CORE, 0.45, 0 } }, false))
	end
	flicker(setters, 1.4)
end
local function myScreenPulse()
	if __sopFlashOff() then return end -- Screen Flash also covers the color-correction brightness pulse.
	local cc = Instance.new("ColorCorrectionEffect") cc.Name = "FlashStormPulse" cc.Brightness = 0.32 cc.Contrast = 0.25 cc.Saturation = -0.15 cc.TintColor = Color3.fromRGB(225, 236, 255)
	cc.Parent = Lighting
	TweenService:Create(cc, TweenInfo.new(0.15, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), { Brightness = 0, Contrast = 0, Saturation = 0, TintColor = Color3.new(1, 1, 1) }):Play()
	Debris:AddItem(cc, 0.25)
end
local function storm(who, g)
	local top = g + Vector3.new(rng:NextNumber(-14, 14), 150, rng:NextNumber(-14, 14))
	bolt(top, g + Vector3.new(0, 0.2, 0), { n = 12, rough = 11, coreW = 1.8, glowW = 8, hazeW = 22, forks = 3, forkLen = 38 })
	flashBall(top + Vector3.new(0, 4, 0), 18, 40, 0.4, 120, 8) -- the cloud lit up from inside
	for k = 1, 4 do -- a dark thundercloud blooming where the bolt comes out of the sky
		local ang = k / 4 * math.pi * 2 + rng:NextNumber(0, 0.7)
		local d0 = rng:NextNumber(26, 40)
		local cl = P("StormCloud", Vector3.new(d0, d0 * 0.6, d0), CFrame.new(top + Vector3.new(math.cos(ang) * 16, 8 + rng:NextNumber(-3, 3), math.sin(ang) * 16)), C_CLOUD, 0.15, Enum.PartType.Ball, Enum.Material.SmoothPlastic)
		TweenService:Create(cl, TweenInfo.new(0.9, Enum.EasingStyle.Quad, Enum.EasingDirection.In), { Transparency = 1, Size = Vector3.new(d0, d0 * 0.6, d0) * 1.3 }):Play()
		Debris:AddItem(cl, 0.95)
	end
	flashBall(g + Vector3.new(0, 3, 0), 7, 24, 0.35, 70, 14)    -- the impact flash + light burst
	column(g, 26, 8)
	ring(g + Vector3.new(0, 0.2, 0), 3, 40, 0.5, C_GOLD, 0.05)
	ring(g + Vector3.new(0, 0.32, 0), 2, 24, 0.36, C_CORE, 0)
	cracks(g, 6, 9)
	scorch(g)
	burst(g + Vector3.new(0, 1, 0), 40, 34, true)
	soundAt(g, SND.crack, 1.0, 1.0)
	soundAt(g, SND.thunder, 0.9, 1.0, 8)
	local c = who and who.Character
	if c then liveTrail(c) end
end
local function stormLand(who, from, to, hit)
	pathCrackle(from, to)
	local g = hit or to
	local top = g + Vector3.new(rng:NextNumber(-6, 6), 70, rng:NextNumber(-6, 6))
	bolt(top, g + Vector3.new(0, 0.2, 0), { n = 7, rough = 6, coreW = 1.0, glowW = 4.5, hazeW = 11, forks = 2, forkLen = 16, scale = 0.8 })
	flashBall(g + Vector3.new(0, 2.5, 0), 3, 11, 0.25, 40, 9, 0.45)
	ring(g + Vector3.new(0, 0.2, 0), 2, 20, 0.4, C_GOLD, 0.05)
	shards(g + Vector3.new(0, 1, 0), 4)
	burst(g + Vector3.new(0, 1, 0), 30, 26, false)
	soundAt(g, SND.zap, 0.8, 1.15)
end
player.CharacterRemoving:Connect(function() dashTok += 1 end)
ev.OnClientEvent:Connect(function(what, who, a, b, e3, e4)
	if what == "dashgo" and who == player then
		task.spawn(doDash, a, b, e3, e4)
		-- v923: her screen only: an FOV punch, a short hard shake, a quick white-blue flash + a ~0.15 s brightness pulse
		fov(14, 0.45) shake(2.2, 0.32) flashScreen(0.78) myScreenPulse()
	elseif what == "storm" then
		-- v923: everybody sees the 3D thunderstrike (no screen flash and no shake for anyone but her)
		if typeof(a) == "Vector3" then local ok, err = pcall(storm, who, a) if not ok then warn("[FlashClient] storm " .. tostring(err)) end end
	elseif what == "stormland" then
		if typeof(a) == "Vector3" and typeof(b) == "Vector3" then
			local ok, err = pcall(stormLand, who, a, b, typeof(e3) == "Vector3" and e3 or nil)
			if not ok then warn("[FlashClient] stormland " .. tostring(err)) end
		end
	elseif what == "dashstop" and who == player then
		stopDash()
	end
end)
````
