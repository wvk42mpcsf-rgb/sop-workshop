-- RoundResults (assistant, overnight release lane, Nov 4 2026): the END-OF-ROUND RESULTS CARD.
-- Owner idea approved Nov 3 (night): after a round ends, each player who fought sees a clean personal card: their place,
-- knock-offs, coins earned this round, battle pass XP gained with the bar filling, then "Next round in Ns".
-- LOOK/READ ONLY: nothing is sent to the server, no value is changed, no economy touched. It only READS what the game
-- already gives every client: RoundUIEvent (RoundStart / AliveCount / KillFeed / WaterDeath / Winner / Countdown), the
-- player's Eliminations + BattlePassXP attributes, leaderstats.Coins, and ReplicatedStorage.BattlePassData (tiers).
-- When (measured in the real client: after "Winner" the VICTORY screen holds ~7 s and the next round starts ~8 s later):
--   * knocked out mid-round (most players): ~4 s after you go out (after the ELIMINATED! banner), while you wait;
--   * still standing at the end (winner / draw): right after the VICTORY screen and the podium are gone, if 3+ s remain.
-- So the approved screens are untouched and nothing overlaps. Hidden by its X, by the next round's countdown /
-- RoundStart, or after 12 s.
-- Never blocks input outside the card, never delays the round loop (RoundSystem is not touched). FredokaOne only,
-- no images at all (frames, gradients, strokes and text). Scales to the screen (phone landscape to PC).
-- Nov 4 fix (v678): the card only counts a round the player REALLY played: InRound at RoundStart AND their body seen
-- alive on the arena (below Y 300; the lobby is up at Y ~480, the same line RoundSystem uses). A player the round
-- signed up but never got onto a pillar (body not loaded in time, still in the lobby) is dropped silently, so no
-- "#12 of 12" card in the lobby or on join. ResetToLobby also drops an unfinished round.
-- ROLLBACK: disable or delete StarterPlayer.StarterPlayerScripts.RoundResults.
local Players = game:GetService("Players")
local RS = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")
local Workspace = game:GetService("Workspace")

local player = Players.LocalPlayer
local pg = player:WaitForChild("PlayerGui")
local ev = RS:WaitForChild("RoundUIEvent", 30)
if not ev then return end
local okBP, BP = pcall(function() return require(RS:WaitForChild("BattlePassData", 10)) end)
if not okBP then BP = nil end
local okSM, SoundManager = pcall(function() return require(RS:WaitForChild("SoundManager", 5)) end)
local function sfx(n, v)
	if okSM and SoundManager then
		pcall(function() if SoundManager.playUI then SoundManager:playUI(n, v) else SoundManager:playSFX(n, v) end end)
	end
end

local FONT = Enum.Font.FredokaOne
local INK = Color3.fromRGB(21, 19, 31)
local NAVY = Color3.fromRGB(27, 31, 59)
local WHITE = Color3.new(1, 1, 1)
local MUTED = Color3.fromHex("6B7090")
local COIN = Color3.fromHex("FFD43B")
local PLACE_PAL = {
	[1] = { "FFD43B", "FFAE1F", "FF8A0A" }, -- gold
	[2] = { "F4F6FB", "C9D1DE", "A3AEC2" }, -- silver
	[3] = { "FFC08A", "E8894A", "C2622A" }, -- bronze
	other = { "8FD3FF", "4FAAF8", "3386D3" }, -- blue
	draw = { "D98CFF", "A95CF5", "8240E8" },
}
local function new(cls, props, parent)
	local o = Instance.new(cls)
	for k, v in pairs(props) do o[k] = v end
	if parent then o.Parent = parent end
	return o
end
local function corner(o, r) return new("UICorner", { CornerRadius = UDim.new(0, r) }, o) end
local function stroke(o, t, col, mode)
	return new("UIStroke", { Thickness = t, Color = col or INK, LineJoinMode = Enum.LineJoinMode.Round, ApplyStrokeMode = mode or Enum.ApplyStrokeMode.Border }, o)
end
local function grad3(o, pal, rot)
	return new("UIGradient", { Rotation = rot or 90, Color = ColorSequence.new({
		ColorSequenceKeypoint.new(0, Color3.fromHex(pal[1])), ColorSequenceKeypoint.new(0.55, Color3.fromHex(pal[2])), ColorSequenceKeypoint.new(1, Color3.fromHex(pal[3])) }) }, o)
end
local function label(parent, props)
	local base = { BackgroundTransparency = 1, Font = FONT, TextColor3 = WHITE, TextSize = 20, Text = "" }
	for k, v in pairs(props) do base[k] = v end
	return new("TextLabel", base, parent)
end
local function olabel(parent, props, sw)
	local l = label(parent, props)
	stroke(l, sw or 3, INK, Enum.ApplyStrokeMode.Contextual)
	return l
end
local function tween(o, t, props, style, dir, delay)
	local tw = TweenService:Create(o, TweenInfo.new(t, style or Enum.EasingStyle.Quad, dir or Enum.EasingDirection.Out, 0, false, delay or 0), props)
	tw:Play()
	return tw
end
local function fmt(n)
	n = math.floor(tonumber(n) or 0)
	local s = tostring(math.abs(n))
	local out = s:reverse():gsub("(%d%d%d)", "%1,"):reverse()
	if out:sub(1, 1) == "," then out = out:sub(2) end
	return (n < 0 and "-" or "") .. out
end

---------------------------------------------------------------- the card
local CW, CH = 460, 336
local gui = new("ScreenGui", { Name = "RoundResultsGUI", ResetOnSpawn = false, Enabled = false, DisplayOrder = 50, IgnoreGuiInset = true,
	ZIndexBehavior = Enum.ZIndexBehavior.Sibling }, pg)
local holder = new("Frame", { Name = "Holder", AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.56), Size = UDim2.fromOffset(CW, CH),
	BackgroundTransparency = 1 }, gui)
local fit = new("UIScale", { Name = "Fit", Scale = 1 }, holder)
local popF = new("Frame", { Name = "Pop", AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1 }, holder)
local pop = new("UIScale", { Name = "PopScale", Scale = 1 }, popF)
local drop = new("Frame", { Name = "Drop", Position = UDim2.fromOffset(0, 7), Size = UDim2.fromScale(1, 1), BackgroundColor3 = Color3.fromRGB(10, 10, 25),
	BackgroundTransparency = 0.45, BorderSizePixel = 0, ZIndex = 1 }, popF)
corner(drop, 28)
local face = new("Frame", { Name = "Face", Size = UDim2.fromScale(1, 1), BackgroundColor3 = WHITE, BorderSizePixel = 0, ClipsDescendants = true, ZIndex = 2 }, popF)
corner(face, 26) stroke(face, 5)
new("UIGradient", { Rotation = 90, Color = ColorSequence.new(WHITE, Color3.fromHex("EEF1F8")) }, face)
-- header band
local band = new("Frame", { Name = "Band", Size = UDim2.new(1, 0, 0, 66), BackgroundColor3 = WHITE, BorderSizePixel = 0, ZIndex = 3 }, face)
local bandG = grad3(band, PLACE_PAL.other)
local bandGloss = new("Frame", { Name = "Gloss", Size = UDim2.new(1, 0, 0.45, 0), BackgroundColor3 = WHITE, BackgroundTransparency = 0.78, BorderSizePixel = 0, ZIndex = 4 }, band)
local bandLine = new("Frame", { Name = "Line", AnchorPoint = Vector2.new(0, 1), Position = UDim2.fromScale(0, 1), Size = UDim2.new(1, 0, 0, 5), BackgroundColor3 = INK, BorderSizePixel = 0, ZIndex = 5 }, band)
local shine = new("Frame", { Name = "Shine", Size = UDim2.fromScale(1, 1), BackgroundColor3 = WHITE, BorderSizePixel = 0, ZIndex = 5 }, band)
local shineG = new("UIGradient", { Rotation = 20, Offset = Vector2.new(-1.4, 0), Transparency = NumberSequence.new({
	NumberSequenceKeypoint.new(0, 1), NumberSequenceKeypoint.new(0.42, 1), NumberSequenceKeypoint.new(0.5, 0.45), NumberSequenceKeypoint.new(0.58, 1), NumberSequenceKeypoint.new(1, 1) }) }, shine)
local title = olabel(band, { Name = "Title", Text = "ROUND RESULTS", TextSize = 32, Size = UDim2.new(1, -80, 1, -6), Position = UDim2.fromOffset(22, 0),
	TextXAlignment = Enum.TextXAlignment.Left, ZIndex = 6 }, 4)
-- close X
local xBtn = new("TextButton", { Name = "Close", AnchorPoint = Vector2.new(1, 0.5), Position = UDim2.new(1, -14, 0, 31), Size = UDim2.fromOffset(42, 42),
	BackgroundColor3 = Color3.fromHex("F2423C"), Text = "", AutoButtonColor = false, BorderSizePixel = 0, ZIndex = 8 }, face)
corner(xBtn, 21) stroke(xBtn, 3)
grad3(xBtn, { "FF8A78", "F2423C", "C8172E" })
olabel(xBtn, { Name = "XText", Text = "X", TextSize = 24, Size = UDim2.fromScale(1, 1), ZIndex = 9 }, 2.5)
local xScale = new("UIScale", { Scale = 1 }, xBtn)

-- left: place
local placeBox = new("Frame", { Name = "PlaceBox", Position = UDim2.fromOffset(18, 80), Size = UDim2.fromOffset(176, 148), BackgroundColor3 = WHITE, BorderSizePixel = 0, ZIndex = 3 }, face)
corner(placeBox, 18) stroke(placeBox, 4)
local placeG = grad3(placeBox, PLACE_PAL.other)
label(placeBox, { Name = "PlaceLabel", Text = "YOUR PLACE", TextSize = 16, TextColor3 = WHITE, Size = UDim2.new(1, 0, 0, 26), Position = UDim2.fromOffset(0, 6), ZIndex = 5 })
local placeNum = olabel(placeBox, { Name = "PlaceNum", Text = "#1", TextSize = 72, Size = UDim2.new(1, 0, 0, 74), Position = UDim2.fromOffset(0, 28), ZIndex = 5 }, 5)
local placeScale = new("UIScale", { Scale = 1 }, placeNum)
local placeOf = olabel(placeBox, { Name = "PlaceOf", Text = "OF 12", TextSize = 18, Size = UDim2.new(1, 0, 0, 24), Position = UDim2.fromOffset(0, 104), ZIndex = 5 }, 2.5)
local chip = new("Frame", { Name = "WinChip", AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.new(0.5, 0, 1, 0), Size = UDim2.fromOffset(124, 30),
	BackgroundColor3 = Color3.fromHex("B6FF6A"), BorderSizePixel = 0, Visible = false, ZIndex = 7 }, placeBox)
corner(chip, 12) stroke(chip, 3)
do -- GuiLayoutNov11: one palette (no lime): the WINNER chip is the game's gold
	local gl = RS:FindFirstChild("GuiLayoutNov11")
	if gl and gl.Value == true then chip.BackgroundColor3 = Color3.fromHex("F5B73B") end
end
local chipT = label(chip, { Name = "ChipText", Text = "WINNER!", TextSize = 18, TextColor3 = NAVY, Size = UDim2.fromScale(1, 1), ZIndex = 8 })

-- right: stat tiles
local function tile(y, name, valueColor)
	local t = new("Frame", { Name = name, Position = UDim2.fromOffset(210, y), Size = UDim2.fromOffset(CW - 210 - 18, 66), BackgroundColor3 = WHITE, BorderSizePixel = 0, ZIndex = 3 }, face)
	corner(t, 16) stroke(t, 4)
	new("UIGradient", { Rotation = 90, Color = ColorSequence.new(WHITE, Color3.fromHex("E6EBF5")) }, t)
	label(t, { Name = "Cap", Text = name == "Knocks" and "KNOCK-OFFS" or "COINS EARNED", TextSize = 15, TextColor3 = MUTED, Size = UDim2.new(1, -16, 0, 22),
		Position = UDim2.fromOffset(12, 4), TextXAlignment = Enum.TextXAlignment.Left, ZIndex = 4 })
	local v = olabel(t, { Name = "Value", Text = "0", TextSize = 34, TextColor3 = valueColor, Size = UDim2.new(1, -16, 0, 38), Position = UDim2.fromOffset(12, 24),
		TextXAlignment = Enum.TextXAlignment.Left, ZIndex = 4 }, 3)
	return t, v
end
local _, knocksV = tile(80, "Knocks", Color3.fromHex("FF6FB5"))
local coinsTile, coinsV = tile(162, "Coins", COIN)
-- Nov 10 economy (task c50d45ee): a small breakdown of this round's cash on the right of the COINS EARNED tile (one per line:
-- "2ND +50" / "KO +100" / "PLAY +10"), read from the player attribute RoundCashParts the server writes (only with ReplicatedStorage.EconomyNov10 on;
-- off = no attribute = the tile looks exactly as before). Display only.
local partsL = label(coinsTile, { Name = "Parts", Text = "", TextColor3 = Color3.fromHex("5A6785"), AnchorPoint = Vector2.new(1, 0),
	Position = UDim2.new(1, -10, 0, 20), Size = UDim2.fromOffset(110, 44), TextXAlignment = Enum.TextXAlignment.Right,
	TextYAlignment = Enum.TextYAlignment.Center, TextScaled = true, TextWrapped = true, ZIndex = 4 })
new("UITextSizeConstraint", { MaxTextSize = 14, MinTextSize = 8 }, partsL)
local function partsText()
	local s = player:GetAttribute("RoundCashParts")
	if type(s) ~= "string" or s == "" then return "" end
	local items = {}
	for it in s:gmatch("[^|]+") do
		local k, n = it:match("^(%S+) (%d+)$")
		if k then table.insert(items, k .. " +" .. fmt(tonumber(n))) end
	end
	return table.concat(items, "\n") -- one part per line (at most 3: a place or draw, KO, play)
end

-- battle pass bar
local bpY = 244
label(face, { Name = "BPLabel", Text = "BATTLE PASS", TextSize = 17, TextColor3 = NAVY, Size = UDim2.fromOffset(200, 22), Position = UDim2.fromOffset(20, bpY),
	TextXAlignment = Enum.TextXAlignment.Left, ZIndex = 3 })
local tierChip = new("Frame", { Name = "TierChip", AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, -18, 0, bpY - 2), Size = UDim2.fromOffset(150, 26),
	BackgroundColor3 = WHITE, BorderSizePixel = 0, ZIndex = 3 }, face)
corner(tierChip, 10) stroke(tierChip, 3)
grad3(tierChip, { "D98CFF", "A95CF5", "8240E8" })
local tierT = olabel(tierChip, { Name = "TierText", Text = "TIER 1", TextSize = 16, Size = UDim2.fromScale(1, 1), ZIndex = 4 }, 2)
local function sopPolishOn() -- Nov 10 polish (task 53686cfc): ReplicatedStorage BoolValue "NewPlayerPolish"; missing or true = on, false = as before
	local v = RS:FindFirstChild("NewPlayerPolish")
	return not (v and v:IsA("BoolValue") and v.Value == false)
end
local track = new("Frame", { Name = "Track", Position = UDim2.fromOffset(18, bpY + 28), Size = UDim2.fromOffset(CW - 36, 30), BackgroundColor3 = Color3.fromHex("2A2747"),
	BorderSizePixel = 0, ZIndex = 3, ClipsDescendants = true }, face)
corner(track, 15) stroke(track, 4)
local fill = new("Frame", { Name = "Fill", Size = UDim2.fromScale(0, 1), BackgroundColor3 = WHITE, BorderSizePixel = 0, ZIndex = 4 }, track)
corner(fill, 15)
-- Nov 10 polish (task 53686cfc): the XP fill was lime green (the owner: no lime green); the game's gold now (NewPlayerPolish false = lime)
grad3(fill, sopPolishOn() and { "FFD43B", "F5B73B", "FF8A0A" } or { "D8FF6A", "8EE83A", "4DC22B" })
new("Frame", { Name = "FillGloss", Size = UDim2.new(1, 0, 0.42, 0), BackgroundColor3 = WHITE, BackgroundTransparency = 0.7, BorderSizePixel = 0, ZIndex = 5 }, fill)
local gain = new("Frame", { Name = "Gain", Size = UDim2.fromScale(0, 1), BackgroundColor3 = WHITE, BackgroundTransparency = 0.35, BorderSizePixel = 0, ZIndex = 4, Visible = false }, track)
corner(gain, 15)
local xpT = olabel(track, { Name = "XPText", Text = "+0 XP", TextSize = 19, Size = UDim2.fromScale(1, 1), ZIndex = 7 }, 2.5)
local tierUp = new("Frame", { Name = "TierUp", AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.new(0.5, 0, 0, bpY + 10), Size = UDim2.fromOffset(130, 30),
	BackgroundColor3 = Color3.fromHex("FFE23A"), BorderSizePixel = 0, Visible = false, ZIndex = 9 }, face)
corner(tierUp, 12) stroke(tierUp, 3)
label(tierUp, { Name = "TierUpText", Text = "TIER UP!", TextSize = 18, TextColor3 = NAVY, Size = UDim2.fromScale(1, 1), ZIndex = 10 })
local tierUpScale = new("UIScale", { Scale = 1 }, tierUp)
-- footer
local nextT = label(face, { Name = "NextRound", Text = "Next round soon", TextSize = 18, TextColor3 = MUTED, Size = UDim2.new(1, -36, 0, 24),
	Position = UDim2.new(0, 18, 1, -32), ZIndex = 3 })

---------------------------------------------------------------- fit to the screen
local GuiServiceRR = game:GetService("GuiService")
-- GuiLayoutNov11 (task 082312e6): real client v1015 at 667x375 showed this card over the left HUD column with its X on the
-- Roblox stats/top-bar row. One rule now: the card (X button, footer chip and shadow included) is centred in the usable
-- area = below the top bar, above the hotbar (when it is on screen), clear of the left HUD column (water bar) on both
-- sides, and scaled to fit that area (0.5 min, 0.95 max at 1080 p, growing with screen height on big screens, max 1.25).
local okHP_, HP_ = pcall(function() return require(game:GetService("ReplicatedStorage"):WaitForChild("HudPlan", 10)) end)
local function gfx() return okHP_ and HP_ ~= nil and HP_.on() end -- GuiFixNov11b (task e3b33d95): the HUD screen plan (ReplicatedStorage.HudPlan)
local function refitNov11(vs)
	local top = 58
	pcall(function() local r = GuiServiceRR.TopbarInset if r and r.Height > 0 then top = math.max(top, r.Max.Y) end end)
	-- GuiFixNov11b (real client 874x402 / 667x375: the card's top ran under the "Round starting in N" card): the area starts
	-- under the top-centre status (that card or the round timer) when it is up
	if gfx() then pcall(function() top = math.max(top, HP_.statusBottom() - 4) end) end
	local inset = Vector2.new(0, 0)
	pcall(function() inset = GuiServiceRR:GetGuiInset() end)
	top += 10
	local bottom = vs.Y - 10
	local bp = pg:FindFirstChild("BackpackHUD")
	local hot = bp and bp.Enabled and bp:FindFirstChild("Hotbar")
	if hot and hot:IsA("GuiObject") and hot.Visible and hot.AbsoluteSize.Y > 0 then
		bottom = math.min(bottom, hot.AbsolutePosition.Y + inset.Y - 10)
	end
	-- GuiCenterNov11 (task d36691c9): the card is centred on the SCREEN: the area is cut to the biggest band centred on it
	local gcb = RS:FindFirstChild("GuiCenterNov11")
	local gcOn = gcb ~= nil and gcb.Value == true
	if gcOn then local my = vs.Y / 2 local hh = math.max(0, math.min(my - top, bottom - my)) top, bottom = my - hh, my + hh end
	local side = math.max(12, math.min(76, vs.X * 0.08)) -- the left HUD column (water bar) is ~60 px wide; mirrored on the right
	local availW, availH = vs.X - 2 * side, bottom - top
	local cap = math.clamp(0.95 * vs.Y / 1080, 0.95, 1.25)
	-- design box: card + 18 px of X/chip overhang top and bottom + 7 px shadow
	local s = math.min(availH / (CH + 18 + 25), availW / (CW + 16), cap)
	fit.Scale = math.max(0.5, s)
	local cy = (top + bottom) / 2 -- centre of the card box (overhangs are symmetric enough: X 10 px up, chip 15 px down)
	holder.Position = UDim2.new(0.5, 0, 0, math.floor(cy + 0.5))
end
local function refit()
	local cam = Workspace.CurrentCamera
	local vs = cam and cam.ViewportSize or Vector2.new(1280, 720)
	local gl = RS:FindFirstChild("GuiLayoutNov11")
	if gl and gl.Value == true then refitNov11(vs) return end
	local s = math.min((vs.Y - 70) / (CH + 30), (vs.X - 40) / (CW + 20), 0.95) -- 0.95 max: clears the left HUD column on PC
	fit.Scale = math.max(0.5, s)
	-- phones (short screens): sit a little higher so the card clears the bottom HUD
	holder.Position = vs.Y < 480 and UDim2.fromScale(0.5, 0.53) or UDim2.fromScale(0.5, 0.52) -- keeps the footer above the chat window
end
local function bindCam()
	local cam = Workspace.CurrentCamera
	if cam then cam:GetPropertyChangedSignal("ViewportSize"):Connect(refit) end
	refit()
end
Workspace:GetPropertyChangedSignal("CurrentCamera"):Connect(bindCam)
bindCam()

---------------------------------------------------------------- round tracking (read only)
local R = nil       -- this round, if the local player fought in it
local alive = nil
local countdown = nil -- { n = seconds, at = os.clock() } from "Starting in N..."
local shownToken = 0
local showing = false

local function coins()
	local ls = player:FindFirstChild("leaderstats")
	local c = ls and ls:FindFirstChild("Coins")
	return (c and type(c.Value) == "number") and c.Value or 0
end
-- true while the local body is alive down on the arena (the lobby floats at Y ~480; RoundSystem's own check is Y < 300)
local function onArena()
	local ch = player.Character
	if not ch or not ch:IsDescendantOf(Workspace) then return false end
	local h = ch:FindFirstChildOfClass("Humanoid")
	local hrp = ch:FindFirstChild("HumanoidRootPart")
	return h ~= nil and h.Health > 0 and hrp ~= nil and hrp.Position.Y < 300
end
local function watchPlayed(r)
	-- marks the round as really played the moment the body is seen on the arena while InRound (normally at once:
	-- RoundStart fires after everyone is already standing on a pillar)
	if player:GetAttribute("InRound") == true and onArena() then r.played = true return end
	task.spawn(function()
		local t0 = os.clock()
		while R == r and not r.played and not r.done and not r.out and os.clock() - t0 < 20 do
			if player:GetAttribute("InRound") == true and onArena() then r.played = true return end
			task.wait(0.15)
		end
	end)
end
local function xpNow() return tonumber(player:GetAttribute("BattlePassXP")) or 0 end
local function elimNow() return tonumber(player:GetAttribute("Eliminations")) or 0 end

local function hide(instant)
	shownToken += 1
	if not showing then gui.Enabled = false return end
	showing = false
	if instant then gui.Enabled = false return end
	local my = shownToken
	tween(pop, 0.12, { Scale = 0.85 }, Enum.EasingStyle.Quad, Enum.EasingDirection.In)
	task.delay(0.13, function() if my == shownToken then gui.Enabled = false end end)
end

local function remaining()
	if not countdown then return nil end
	return countdown.n - (os.clock() - countdown.at)
end

local function progress(xp)
	if BP and BP.progress then
		local ok, lvl, into, need = pcall(function() return BP:progress(xp) end)
		if ok and lvl then return lvl, into or 0, need or 0 end
	end
	return 1, 0, 0
end

local show0
-- GuiFixNov11b (real client 874x402 / 667x375: this card and the ROUND OVER podium were on screen together, one over the
-- other): while the podium is up the card waits for it (up to 8 s), then shows if nothing newer replaced it
local function podiumUp()
	local pod = pg:FindFirstChild("SOPRoundPodium")
	local f = pod and pod:IsA("ScreenGui") and pod.Enabled and pod:FindFirstChild("Podium")
	-- Nov 12 fix (switch ReplicatedStorage.RoundResultsFixNov12): a podium gui that exists but is disabled made f == false and
	-- the next line errored ("attempt to index boolean with 'IsA'", real client 04:03Z), so the results card never showed
	local fx = game:GetService("ReplicatedStorage"):FindFirstChild("RoundResultsFixNov12")
	if f == false and fx and fx.Value then return false end
	return f ~= nil and f:IsA("GuiObject") and f.Visible and f.AbsoluteSize.X > 4
end
local function show(r)
	if gfx() and podiumUp() then
		local my = shownToken
		task.spawn(function()
			local t0 = os.clock()
			while podiumUp() and os.clock() - t0 < 8 do task.wait(0.2) end
			if shownToken == my and not podiumUp() then show0(r) end
		end)
		return
	end
	show0(r)
end
function show0(r)
	shownToken += 1
	local my = shownToken
	showing = true
	refit()
	-- place colours
	local pal = PLACE_PAL.other
	if r.draw then pal = PLACE_PAL.draw elseif r.place and PLACE_PAL[r.place] then pal = PLACE_PAL[r.place] end
	bandG.Color = grad3(Instance.new("Frame"), pal).Color
	placeG.Color = bandG.Color
	placeNum.Text = r.place and ("#" .. r.place) or "-"
	placeNum.TextColor3 = WHITE
	placeOf.Text = r.of and ("OF " .. r.of) or ""
	chip.Visible = r.winner or r.draw or false
	chipT.Text = r.winner and "WINNER!" or "DRAW!"
	local knocks = math.max(0, elimNow() - (r.elim0 or 0))
	knocksV.Text = "0"
	coinsV.Text = "+0"
	partsL.Text = partsText()
	-- battle pass
	local xp1 = xpNow()
	local gained = math.max(0, xp1 - (r.xp0 or xp1))
	local l0, in0, need0 = progress(r.xp0 or xp1)
	local l1, in1, need1 = progress(xp1)
	local f0 = need0 > 0 and math.clamp(in0 / need0, 0, 1) or 1
	local f1 = need1 > 0 and math.clamp(in1 / need1, 0, 1) or 1
	tierT.Text = "TIER " .. tostring(l0)
	fill.Size = UDim2.fromScale(f0, 1)
	gain.Visible = false
	xpT.Text = "+0 XP"
	tierUp.Visible = false
	gui.Enabled = true
	-- intro
	pop.Scale = 0.7
	tween(pop, 0.22, { Scale = 1 }, Enum.EasingStyle.Back)
	popF.Position = UDim2.new(0.5, 0, 0.5, 30)
	tween(popF, 0.22, { Position = UDim2.fromScale(0.5, 0.5) }, Enum.EasingStyle.Back)
	shineG.Offset = Vector2.new(-1.4, 0)
	tween(shineG, 0.9, { Offset = Vector2.new(1.4, 0) }, Enum.EasingStyle.Sine, Enum.EasingDirection.InOut, 0.25)
	placeScale.Scale = 0.4
	tween(placeScale, 0.35, { Scale = 1 }, Enum.EasingStyle.Back, Enum.EasingDirection.Out, 0.15)
	sfx("Click", 0.4)
	-- count-ups
	task.spawn(function()
		task.wait(0.3)
		local t0 = os.clock()
		while my == shownToken do
			local p = math.clamp((os.clock() - t0) / 0.7, 0, 1)
			local e = 1 - (1 - p) ^ 3
			knocksV.Text = fmt(knocks * e)
			local c = math.max(0, coins() - (r.coins0 or coins()))
			coinsV.Text = "+" .. fmt(c * e)
			if p >= 1 then break end
			task.wait(1 / 30)
		end
	end)
	-- XP bar
	task.spawn(function()
		task.wait(0.55)
		if my ~= shownToken then return end
		local dur = 0.9
		local t0 = os.clock()
		while my == shownToken do
			local p = math.clamp((os.clock() - t0) / dur, 0, 1)
			local e = 1 - (1 - p) ^ 3
			xpT.Text = "+" .. fmt(gained * e) .. " XP"
			if p >= 1 then break end
			task.wait(1 / 30)
		end
		if my ~= shownToken then return end
		if l1 > l0 then
			tween(fill, 0.35, { Size = UDim2.fromScale(1, 1) }, Enum.EasingStyle.Quad)
			task.wait(0.4)
			if my ~= shownToken then return end
			tierT.Text = "TIER " .. tostring(l1)
			fill.Size = UDim2.fromScale(0, 1)
			tierUp.Visible = true
			tierUpScale.Scale = 0.3
			tween(tierUpScale, 0.3, { Scale = 1 }, Enum.EasingStyle.Back)
			sfx("Claim", 0.5)
			tween(fill, 0.5, { Size = UDim2.fromScale(f1, 1) }, Enum.EasingStyle.Quad)
		elseif gained > 0 then
			tween(fill, 0.7, { Size = UDim2.fromScale(f1, 1) }, Enum.EasingStyle.Quad)
		end
	end)
	-- footer + live coins + auto-hide
	task.spawn(function()
		local t0 = os.clock()
		while my == shownToken do
			local rem = remaining()
			if rem and rem >= 0.5 then
				nextT.Text = "Next round in " .. math.ceil(rem - 0.5) .. "s"
			elseif rem then
				nextT.Text = "Next round starting!"
			elseif r.out and not r.done then
				nextT.Text = "Spectate or wait for the next round"
			else
				nextT.Text = "Next round soon"
			end
			if os.clock() - t0 > 1.2 then
				local c = math.max(0, coins() - (r.coins0 or coins()))
				coinsV.Text = "+" .. fmt(c)
			end
			partsL.Text = partsText()
			if os.clock() - t0 > 12 then hide() break end
			task.wait(0.2)
		end
	end)
end

local function screensBusy()
	if player:GetAttribute("SOPResultScreen") == true then return true end
	local w = pg:FindFirstChild("WinScreenGUI")
	if w and w:IsA("ScreenGui") and w.Enabled then return true end
	return false
end

local function roundOver(r)
	-- wait until the VICTORY screen and the podium are gone, then show (if there is still time before the next round)
	local winAt = os.clock()
	local quietSince = nil
	task.spawn(function()
		while R == r do
			local now = os.clock()
			if screensBusy() then
				quietSince = nil
			else
				quietSince = quietSince or now
			end
			-- the podium opens ~1 s after the win screen closes (or after Winner): give it 1.3 s of quiet before we decide
			if quietSince and now - quietSince >= 1.3 and now - winAt >= 1.3 then
				local rem = remaining()
				if rem == nil or rem >= 3 then show(r) end
				return
			end
			if now - winAt > 30 then return end
			task.wait(0.2)
		end
	end)
end

ev.OnClientEvent:Connect(function(kind, msg)
	local t = tostring(msg or "")
	if kind == "RoundStart" then
		hide(true)
		countdown = nil
		alive = nil
		R = nil
		if player:GetAttribute("InRound") == true then
			R = { elim0 = elimNow(), coins0 = coins(), xp0 = xpNow(), of = nil, place = nil, done = false, played = false }
			watchPlayed(R)
		end
	elseif kind == "AliveCount" then
		local n = tonumber(string.match(t, "^(%d+)"))
		if n then
			alive = n
			if R and not R.done and (R.of == nil or n > R.of) then R.of = n end
		end
	elseif kind == "KillFeed" or kind == "WaterDeath" then
		local who = string.match(t, "^(.-) was eliminated!") or string.match(t, "^(.-) drowned!")
		if R and not R.done and not R.place and (who == player.Name or who == player.DisplayName) then
			R.place = alive or R.of
		end
	elseif kind == "Winner" then
		if R and not R.played then R = nil end -- signed up but never on the arena: no card
		if not R or R.done then return end
		R.done = true
		if R.shown then return end -- knocked out earlier: they already saw their card
		local w = string.match(t, "^(.-) won the round!")
		if w then
			if w == player.Name or w == player.DisplayName then R.place = 1 R.winner = true end
			if not R.place then R.place = 2 end -- still standing at the end but not the winner: runner-up
		elseif string.find(string.upper(t), "DRAW", 1, true) then
			if not R.place then R.place = 1 R.draw = true end
		else
			R = nil -- "Round ended early": no card
			return
		end
		roundOver(R)
	elseif kind == "Countdown" then
		local n = tonumber(string.match(t, "^Starting in (%d+)"))
		if n then
			countdown = { n = n, at = os.clock() }
			if n <= 1 then hide() end
		elseif t == "3" or t == "2" or t == "1" or t == "GO!" or t == "Round will start..." then
			hide()
		end
	elseif kind == "RoundBanner" then
		hide()
	elseif kind == "ResetToLobby" then
		if R and not R.done then R = nil end -- the round ended without a result for us: no card
	end
end)

-- the player went out without a feed line naming them (left the arena some other way): place = how many were still in
player:GetAttributeChangedSignal("InRound"):Connect(function()
	if player:GetAttribute("InRound") == true then
		if showing then hide(true) end
		return
	end
	if R and not R.done and not R.played then
		R = nil -- the round signed us up but we never got onto the arena (e.g. body still loading in the lobby): no card
		return
	end
	if R and not R.done then
		if not R.place then R.place = alive or R.of end
		if not R.out then
			R.out = true
			local r = R
			-- the KNOCKED OFF banner + kill cam play first; the XP for the round lands the moment you leave it
			task.delay(4.2, function() -- after the game's own ELIMINATED! #N OF M banner has faded
				if R == r and r.played and not r.done and player:GetAttribute("InRound") ~= true then
					r.shown = true
					show(r)
				end
			end)
		end
	end
end)

-- close
xBtn.MouseEnter:Connect(function() tween(xScale, 0.12, { Scale = 1.1 }, Enum.EasingStyle.Back) end)
xBtn.MouseLeave:Connect(function() tween(xScale, 0.1, { Scale = 1 }) end)
xBtn.MouseButton1Down:Connect(function() tween(xScale, 0.08, { Scale = 0.9 }) end)
xBtn.Activated:Connect(function()
	sfx("Click", 0.5)
	hide()
end)
