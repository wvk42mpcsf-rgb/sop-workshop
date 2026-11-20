-- v264 (lane A, Oct 15 2026, panel audit on plain white): reward values shrink to fit their card (iPad "+250 XP" overflowed), cards 220 wide / 20 apart,
-- draws + round-over show a grey empty-state box where the reward cards sit (the lone "NO REWARDS" line looked broken on plain white).
-- WinScreenV2 (assistant, gui2 lane round 2, Oct 14 2026): FULL redesign of the round-end / win screen.
-- Look: dimmed screen, the white Shop panel with "VICTORY!" hanging off the top and a tilted bobbing trophy, red round X.
-- A gold hero card with spinning rays holds the winner's headshot in a gold ring; their name in big Fredoka under it.
-- A white chip says LAST PILLAR STANDING! (or THAT'S YOU! when you won). Three reward cards (+1 WIN, +100 CASH, +250 XP:
-- "YOUR REWARDS" for the winner, "WINNER GETS" for everyone else) and a lime AWESOME! pill.
-- Signature: the crown (hud_crown) drops onto the headshot with a bounce, then pillar-coloured confetti (rounded ink squares in
-- the six pillar colours) falls and spins across the screen. Draws: grey card, "DRAW!", no confetti.
-- Same behaviour as RoundUI's WinnerModal (v55/v80): shown on RoundUIEvent "Winner" (text "<name> won the round!" /
-- "DRAW! ..." / "Draw / No Winner" / "Round ended early"), closes on AWESOME!, X, backdrop or after 7 s, survives the lobby
-- respawn (its own ResetOnSpawn=false ScreenGui; re-opened if the respawn closes it inside the 7 s window), and writes
-- shared.SOP_RoundMemo.winnerDismissedAt when closed. The old WinnerModal/WinnerBackdrop in RoundUI are kept hidden
-- (RoundUILocalScript itself is NOT edited). Victory sound still comes from RoundUI. No remotes fired, no DataStore code.
-- Custom icons only (night/ICON-IDS.json + SopUI art), FredokaOne only, centred below the top bar by SopUI's panel fit.
-- ROLLBACK: disable/delete StarterPlayer.StarterPlayerScripts.WinScreenV2 (the old modal comes back by itself).
local Players = game:GetService("Players")
local RS = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")

local K = require(RS:WaitForChild("SopUI"))
local DP = require(RS:WaitForChild("DeviceProfile"))
local player = Players.LocalPlayer
local pg = player:WaitForChild("PlayerGui")
local ART = K.Art
local hex, WHITE, NAVY = K.hex, K.WHITE, K.NAVY
local otext, frame, corner, stroke, img, hit, new, ptext = K.otext, K.frame, K.corner, K.stroke, K.img, K.hit, K.new, K.ptext
local ICON = {
	hud_crown = "rbxassetid://91387803537919",
	hud_trophy = "rbxassetid://125136464314563",
	cur_cash = "rbxassetid://89949741033281",
	cur_xp = "rbxassetid://89540706322663",
	hud_alive = "rbxassetid://112165457602369",
}
local function tween(o, t, props, style, dir, delay)
	local tw = TweenService:Create(o, TweenInfo.new(t, style or Enum.EasingStyle.Quad, dir or Enum.EasingDirection.Out, 0, false, delay or 0), props)
	tw:Play()
	return tw
end

local old = pg:FindFirstChild("WinScreenGUI")
if old then old:Destroy() end
local gui = new("ScreenGui", { Name = "WinScreenGUI", ResetOnSpawn = false, Enabled = false, DisplayOrder = 55 })
gui.Parent = pg

local PHONE = DP.IsPhone
local function sopPolishOn() -- Nov 10 polish (task 53686cfc): ReplicatedStorage BoolValue "NewPlayerPolish"; missing or true = on, false = as before
	local v = RS:FindFirstChild("NewPlayerPolish")
	return not (v and v:IsA("BoolValue") and v.Value == false)
end
local W = PHONE and 880 or 820
local H = PHONE and 380 or 640
local ctx = K.panel(gui, { W = W, H = H, phoneH = H, title = "VICTORY!", icon = ICON.hud_trophy, iconSize = 130, iconRot = -10,
	titleX = 128, titleSize = 82, displayOrder = 55 })
local panel = ctx.panel
local IW, IH = W - 10, H - 10

-- ===== hero card (headshot, name) =====
local HX, HY, HW, HH
if PHONE then HX, HY, HW, HH = 20, 54, 400, IH - 54 - 16 else HX, HY, HW, HH = math.floor((IW - 460) / 2), 66, 460, 250 end
local hero = ctx.card(panel, HX, HY, HW, HH, "gold", { name = "HeroCard", hero = true })
local hfw, hfh = HW - 8, HH - 8
local HS = PHONE and 128 or 140
local hcy = PHONE and 104 or 92
local rays = img(hero.face, ART.rays_card, { Name = "Rays", AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromOffset(hfw / 2, hcy),
	Size = UDim2.fromOffset(HS * 2.6, HS * 2.6), ImageTransparency = 0.45, ScaleType = Enum.ScaleType.Stretch, ZIndex = 2 })
local glow = img(hero.face, ART.fx_softglow, { Name = "Glow", AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromOffset(hfw / 2, hcy),
	Size = UDim2.fromOffset(HS * 1.8, HS * 1.8), ScaleType = Enum.ScaleType.Stretch, ImageTransparency = 0.1, ZIndex = 3 })
-- headshot disc + gold ring live on the card slot (not the clipped face) so the crown can sit on top
local ringF = frame(hero.slot, { Name = "Ring", AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromOffset(HW / 2, 4 + hcy), Size = UDim2.fromOffset(HS + 16, HS + 16),
	BackgroundColor3 = WHITE, ZIndex = 30 })
corner(ringF, (HS + 16) / 2) stroke(ringF, 4)
K.grad(ringF, "gold")
local discF = frame(ringF, { Name = "Disc", AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.fromOffset(HS, HS),
	BackgroundColor3 = hex("DCE1EC"), ZIndex = 31 })
corner(discF, HS / 2) stroke(discF, 3)
local headshot = img(discF, "", { Name = "Headshot", AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.fromScale(1, 1), ZIndex = 32 })
corner(headshot, HS / 2)
local fallback = img(discF, ART.ic_profile, { Name = "FallbackArt", AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.fromScale(0.82, 0.82),
	ZIndex = 33, Visible = false })
-- the crown (signature drop)
local CS = math.floor(HS * 0.78)
local crownRest = UDim2.fromOffset(HW / 2, 4 + hcy - HS / 2 - CS * 0.28)
local crown = K.shadowedImg(hero.slot, ICON.hud_crown, HW / 2 - CS / 2, 0, CS, CS, 36, 4, 0.6, "Crown")
crown.Position = crownRest
crown.Rotation = -8
local nameY = PHONE and 186 or 176
local _, setName = otext(hero.face, { name = "WinnerName", text = "", x = 6, y = nameY, w = hfw - 12, h = PHONE and 48 or 56, size = PHONE and 40 or 48, sw = 10, sh = 4, z = 12 })
local nameL = hero.face:FindFirstChild("WinnerName")

-- ===== sub chip =====
local subW = PHONE and 300 or 340
local subX, subY
if PHONE then subX, subY = HX + math.floor((HW - subW) / 2), HY + HH - 50 else subX, subY = math.floor((IW - subW) / 2), HY + HH + 14 end
local sub = frame(panel, { Name = "SubChip", Position = UDim2.fromOffset(subX, subY), Size = UDim2.fromOffset(subW, PHONE and 36 or 40), BackgroundColor3 = WHITE, ZIndex = 40 })
corner(sub, 14) stroke(sub, 3)
local subGrad = new("UIGradient", { Rotation = 90, Color = K.seq(K.cols3("grey"), { 0, 0.55, 1 }) }, sub)
local subDrop = frame(panel, { Name = "SubChipDrop", Position = UDim2.fromOffset(subX, subY + 3), Size = UDim2.fromOffset(subW, PHONE and 36 or 40), BackgroundColor3 = hex("0A0A19"),
	BackgroundTransparency = 0.6, ZIndex = 39 })
corner(subDrop, 14)
local subT = ptext(sub, { name = "SubText", text = "LAST PILLAR STANDING!", x = 0, y = 0, w = subW, h = PHONE and 36 or 40, size = PHONE and 18 or 21, color = NAVY, z = 41 })

-- ===== rewards =====
local RX, RY, RW, RH, RG
if PHONE then RX, RY, RW, RH, RG = HX + HW + 22, 92, IW - (HX + HW + 22) - 20, 60, 12 else RW, RH, RG = 220, 86, 20 RX, RY = math.floor((IW - (3 * RW + 2 * RG)) / 2), subY + 92 end -- v264: wider cards, 20 apart
local labelY = PHONE and 54 or RY - 34
local labelX = PHONE and RX or 0
local labelW = PHONE and RW or IW
local rewardLbl = ptext(panel, { name = "RewardsLabel", text = "WINNER GETS", x = labelX, y = labelY, w = labelW, h = 30, size = PHONE and 20 or 22, color = hex("24233A"), z = 8 })
local REW = {
	{ key = "Win", value = "+1 WIN", label = "VICTORY", icon = ICON.hud_trophy, pal = "gold" },
	{ key = "Cash", value = "+100", label = "CASH", icon = ICON.cur_cash, pal = (function() local g = RS:FindFirstChild("GuiLayoutNov11") return (g and g.Value == true) and "blue" or "green" end)() }, -- GuiLayoutNov11: one palette, no green
	{ key = "XP", value = "+250 XP", label = "PASS XP", icon = ICON.cur_xp, pal = "purple" },
}
local rewardCards = {}
for i, r in ipairs(REW) do
	local x, y = RX, RY
	if PHONE then y = RY + (i - 1) * (RH + RG) else x = RX + (i - 1) * (RW + RG) end
	local c = ctx.card(panel, x, y, RW, RH, r.pal, { name = "Reward_" .. r.key, radius = 18 })
	local fw, fh = RW - 8, RH - 8
	local is = fh + (PHONE and 6 or 10)
	K.shadowedImg(c.slot, r.icon, -10, math.floor((RH - is) / 2), is, is, 30, 3, 0.6, "RewardIcon")
	-- v264: the value shrinks to fit its card (iPad "+250 XP" ran past the chip on plain white)
	local vw = fw - is + 4
	local vs = PHONE and 26 or 32
	while vs > 18 and K.textW(r.value, vs) + 10 > vw do vs -= 1 end
	local _, setV = otext(c.face, { name = "RewardValue", text = r.value, x = is - 8, y = PHONE and 2 or 8, w = vw, h = PHONE and 30 or 38, size = vs, sw = 8, sh = 3, z = 12 })
	otext(c.face, { name = "RewardLabel", text = r.label, x = is - 8, y = PHONE and 30 or 46, w = fw - is + 4, h = 20, size = PHONE and 15 or 17, sw = 5, sh = 2, z = 12 })
	rewardCards[r.key] = { c = c, set = setV }
end
-- v264: draws / round-over get a proper empty state where the reward cards sit (the lone line looked broken on plain white)
local NRX, NRY, NRW, NRH
if PHONE then NRX, NRY, NRW, NRH = RX, RY, RW, 3 * RH + 2 * RG else NRX, NRY, NRW, NRH = RX, RY - 30, 3 * RW + 2 * RG, RH + 30 end
local noRew = frame(panel, { Name = "NoRewardsBox", Position = UDim2.fromOffset(NRX, NRY), Size = UDim2.fromOffset(NRW, NRH), BackgroundColor3 = hex("F1F3F8"),
	Visible = false, ZIndex = 7 })
corner(noRew, 20) stroke(noRew, 3, hex("D5D9E4"))
local noRewT = ptext(noRew, { name = "NoRewardsText", text = "NO REWARDS THIS ROUND", x = 0, y = math.floor(NRH / 2) - (PHONE and 30 or 32), w = NRW, h = 34,
	size = PHONE and 22 or 26, color = hex("24233A"), z = 8 })
local noRewS = ptext(noRew, { name = "NoRewardsSub", text = "Be the last one standing to win!", x = 0, y = math.floor(NRH / 2) + 4, w = NRW, h = 26,
	size = PHONE and 17 or 19, color = hex("5A6488"), z = 8 })

-- ===== AWESOME! =====
local PW, PH = PHONE and 260 or 300, PHONE and 58 or 66
local PX = PHONE and (RX + math.floor((RW - PW) / 2)) or math.floor((IW - PW) / 2)
local PY = IH - PH - (PHONE and 14 or 22)
local awesome = ctx.pill(panel, PX, PY, PW, PH, "AWESOME!", { pal = sopPolishOn() and "gold" or "lime", size = PHONE and 28 or 32, name = "AwesomeBtn", pulse = true })

-- ===== confetti (signature, part 2) =====
local confLayer = frame(gui, { Name = "Confetti", Size = UDim2.fromScale(1, 1), ZIndex = 80 })
local PILLAR = { "FF7A6B", "FFD43B", "7FF0C0", "6FB8FF", "B08CFF", "FF8FC8" }
local pieces = {}
local NC = (PHONE or K.lowGfx()) and 22 or 44
for k = 1, NC do
	local s = 10 + (k * 5) % 9
	local p = frame(confLayer, { Name = "Piece", AnchorPoint = Vector2.new(0.5, 0.5), Size = UDim2.fromOffset(s, math.floor(s * 0.7)), BackgroundColor3 = hex(PILLAR[(k - 1) % 6 + 1]),
		ZIndex = 80, Visible = false })
	corner(p, 3) stroke(p, 2)
	table.insert(pieces, { o = p, x = ((k * 0.6180339) % 1), delay = ((k * 0.377) % 1) * 1.4, speed = 0.20 + ((k * 7) % 10) / 50, sway = 18 + (k % 5) * 6,
		spin = (k % 2 == 0 and 1 or -1) * (120 + (k * 37) % 200), ph = k * 0.7 })
end

-- ===== state =====
local shownAt, active, dismissed, isDraw, winToken = -100, false, false, false, 0
local loopConn = nil
local function memo()
	local m = shared.SOP_RoundMemo
	if type(m) ~= "table" then m = {} shared.SOP_RoundMemo = m end
	return m
end
local function parse(text)
	text = type(text) == "string" and text or ""
	local up = string.upper(text)
	if string.find(up, "DRAW", 1, true) then return "draw", nil end
	local name = string.match(text, "^(.-) won the round!?$")
	if name and name ~= "" then return "win", name end
	return "over", text
end

local function stopLoop()
	if loopConn then loopConn:Disconnect() loopConn = nil end
	for _, p in ipairs(pieces) do p.o.Visible = false end
end
local function startLoop(fresh)
	stopLoop()
	if K.reduced() then return end
	local t0 = os.clock()
	local vp = (workspace.CurrentCamera and workspace.CurrentCamera.ViewportSize) or Vector2.new(1280, 720)
	local confettiOn = not isDraw
	loopConn = RunService.RenderStepped:Connect(function()
		local t = os.clock() - t0
		rays.Rotation = (t * 14) % 360
		glow.ImageTransparency = 0.12 + 0.08 * math.sin(t * 2.4)
		if t > 0.6 then crown.Position = crownRest + UDim2.fromOffset(0, math.sin((t - 0.6) * 2.6) * 2.5) crown.Rotation = -8 + math.sin((t - 0.6) * 2.1) * 3 end
		if confettiOn and fresh then
			for _, p in ipairs(pieces) do
				local lt = t - 0.35 - p.delay
				if lt < 0 or lt * p.speed > 1.15 then
					p.o.Visible = false
				else
					p.o.Visible = true
					local f = lt * p.speed
					p.o.Position = UDim2.fromOffset(p.x * vp.X + math.sin(lt * 3 + p.ph) * p.sway, -20 + f * (vp.Y + 40))
					p.o.Rotation = (lt * p.spin) % 360
					p.o.BackgroundTransparency = f > 0.95 and math.min(1, (f - 0.95) * 5) or 0
				end
			end
		end
	end)
end

local function headshotFor(name)
	local plr = Players:FindFirstChild(name)
	if not plr then
		for _, q in ipairs(Players:GetPlayers()) do if q.DisplayName == name then plr = q break end end
	end
	if plr and plr.UserId and plr.UserId > 0 then
		return "rbxthumb://type=AvatarHeadShot&id=" .. tostring(plr.UserId) .. "&w=150&h=150", plr
	end
	return nil, plr
end

-- bug sweep Nov 2 (real client v620): the server names the winner by username / bot id ("CONK_XD7") while the podium, kill
-- feed and spectate show the display name ("mm2_30pmonslaB..."), so the VICTORY card and the podium looked like two different
-- winners. Show the same display name here; "THAT'S YOU" still matches by username.
local function winnerDisplay(name)
	local plr = Players:FindFirstChild(name)
	if plr and plr:IsA("Player") then return plr.DisplayName end
	local bots = workspace:FindFirstChild("Bots")
	if bots then
		for _, b in bots:GetChildren() do
			if b.Name == name or b:GetAttribute("BotName") == name then
				local d = b:GetAttribute("BotDisplayName")
				if type(d) == "string" and d ~= "" then return d end
			end
		end
	end
	return name
end

local function fill(text)
	local kind, who = parse(text)
	isDraw = kind ~= "win"
	-- v277: the server names the winner by USERNAME; display names aren't unique, so matching ours told players whose
	-- display name equals the winner's username that they had won (THAT'S YOU! + YOUR REWARDS)
	local me = kind == "win" and who == player.Name
	-- Nov 10 polish (task 53686cfc, after the journey QA): VICTORY! showed to everyone, losers and spectators too. Only the winner
	-- sees VICTORY! now; everyone else sees "<WINNER> WINS!" in the same title style (shrunk to fit, long names cut).
	-- Switch: NewPlayerPolish false = VICTORY! for everyone, as before.
	local ttl = kind == "win" and "VICTORY!" or (kind == "draw" and "DRAW!" or "ROUND OVER!")
	local tsz = 82
	if kind == "win" and not me and sopPolishOn() then
		local wn = string.upper(winnerDisplay(who))
		if utf8.len(wn) and utf8.len(wn) > 16 then wn = string.sub(wn, 1, utf8.offset(wn, 15) - 1) .. "..." end
		ttl = wn .. " WINS!"
		local tmax = W - 330
		local tw0 = K.textW(ttl, tsz)
		if tw0 > tmax then tsz = math.max(40, math.floor(tsz * tmax / tw0)) end
	end
	if ctx.title then ctx.title.TextSize = tsz end
	local tdrop = ctx.pop and ctx.pop:FindFirstChild("TitleDrop")
	if tdrop then tdrop.TextSize = tsz end
	ctx.setTitle(ttl)
	ctx.setPal(hero, kind == "win" and "gold" or "grey")
	crown.Visible = kind == "win"
	local shot = nil
	if kind == "win" then local ok, r = pcall(headshotFor, who) if ok then shot = r end end
	headshot.Image = shot or ""
	headshot.Visible = shot ~= nil
	fallback.Image = kind == "win" and ART.ic_profile or ICON.hud_alive
	fallback.Visible = shot == nil
	local nm = kind == "win" and string.upper(winnerDisplay(who)) or (kind == "draw" and "NOBODY WON" or "ROUND ENDED")
	local maxW = hfw - 24
	local sz = PHONE and 40 or 48
	local tw = K.textW(nm, sz)
	if tw > maxW then sz = math.max(22, math.floor(sz * maxW / tw)) end
	nameL.TextSize = sz
	local drop = hero.face:FindFirstChild("WinnerNameDrop")
	if drop then drop.TextSize = sz end
	setName(nm)
	subT.Text = me and "THAT'S YOU!" or (kind == "win" and "LAST PILLAR STANDING!" or (kind == "draw" and "TOO MANY SURVIVORS!" or "BACK TO THE LOBBY!"))
	subGrad.Color = K.seq(K.cols3(me and "gold" or "grey"), { 0, 0.55, 1 })
	subT.TextColor3 = NAVY
	-- rewards
	local coins = 100
	if me and player:GetAttribute("Pass_DoubleCoins") then coins *= 2 end
	if me and player:GetAttribute("Pass_VIPPass") then coins = math.floor(coins * 1.5) end
	rewardCards.Cash.set("+" .. coins)
	for _, r in pairs(rewardCards) do r.c.slot.Visible = kind == "win" end
	rewardLbl.Text = kind == "win" and (me and "YOUR REWARDS" or "WINNER GETS") or "NO REWARDS THIS ROUND"
	rewardLbl.Visible = kind == "win" -- v264: the empty-state box says it instead
	noRew.Visible = kind ~= "win"
end

local function crownDrop()
	if K.reduced() or not crown.Visible then crown.Position = crownRest return end
	crown.Position = crownRest - UDim2.fromOffset(0, PHONE and 160 or 220)
	crown.Rotation = -30
	tween(crown, 0.42, { Position = crownRest, Rotation = -8 }, Enum.EasingStyle.Bounce, Enum.EasingDirection.Out, 0.12)
	-- the ring flinches when the crown lands
	task.delay(0.36, function()
		if not gui.Enabled then return end
		local sc = ringF:FindFirstChild("LandScale") or new("UIScale", { Name = "LandScale", Scale = 1 }, ringF)
		sc.Scale = 1
		tween(sc, 0.06, { Scale = 0.92 }).Completed:Connect(function() tween(sc, 0.14, { Scale = 1 }, Enum.EasingStyle.Back) end)
	end)
end

local freshOpen = false
local function show(text, carriedFrom)
	if parse(text) == "draw" then return end -- v333: a DRAW has its own screen now (RoundPodium's DRAW! / NO VICTORY + survivors)
	do -- v(Nov 11 polish): someone else won -> the podium says it (one screen, not two in a row). Switch: RS.PolishNov11
		local pv = RS:FindFirstChild("PolishNov11")
		local kind, who = parse(text)
		if pv and pv.Value == true and kind == "win" and who ~= player.Name and carriedFrom == nil then
			task.wait(0.3)
			if type(shared.SOP_PodiumAt) == "number" and os.clock() - shared.SOP_PodiumAt < 1.5 then return end
		end
	end
	winToken += 1
	local my = winToken
	shownAt = carriedFrom or os.clock()
	active, dismissed = true, false
	fill(text)
	freshOpen = carriedFrom == nil
	if gui.Enabled then gui.Enabled = false end
	gui.Enabled = true
	task.delay(math.max(1.5, 7 - (os.clock() - shownAt)), function()
		if my == winToken and gui.Enabled then ctx.close() end
	end)
end

ctx.opts.onOpen = function()
	startLoop(freshOpen)
	if freshOpen then crownDrop() else crown.Position = crownRest end
	freshOpen = false
end
-- (K.panel closes panels on CharacterAdded; a close caused by the lobby respawn is not a dismissal, see below)
ctx.opts.onClose = function() stopLoop() end
local respawning = false
local function dismiss()
	dismissed, active = true, false
	pcall(function() memo().winnerDismissedAt = os.clock() end)
end
awesome.btn.Activated:Connect(function() dismiss() ctx.close() end)
ctx.closeBtn.Activated:Connect(dismiss)
ctx.backdrop.MouseButton1Click:Connect(dismiss)
gui:GetAttributeChangedSignal("DP_Close"):Connect(dismiss)
gui:GetPropertyChangedSignal("Enabled"):Connect(function()
	if not gui.Enabled and not respawning and os.clock() - shownAt >= 6.5 then active = false end
end)
player.CharacterAdded:Connect(function()
	-- K.panel closed us on respawn: re-open settled if the result is still inside its window
	respawning = true
	task.defer(function()
		respawning = false
		if active and not dismissed and os.clock() - shownAt < 6.5 and not gui.Enabled then
			freshOpen = false
			gui.Enabled = true
		end
	end)
end)

-- keep RoundUI's old WinnerModal / WinnerBackdrop hidden (RoundUILocalScript is not edited)
local function keepHidden(o)
	if not o:IsA("GuiObject") then return end
	if o.Name ~= "WinnerModal" and o.Name ~= "WinnerBackdrop" then return end
	o.Visible = false
	o:GetPropertyChangedSignal("Visible"):Connect(function() if o.Visible then o.Visible = false end end)
end
local function watchRoundUI(rg)
	if rg.Name ~= "RoundUI" then return end
	for _, c in ipairs(rg:GetChildren()) do keepHidden(c) end
	rg.ChildAdded:Connect(keepHidden)
end
for _, c in ipairs(pg:GetChildren()) do watchRoundUI(c) end
pg.ChildAdded:Connect(watchRoundUI)

-- the round event (RoundSystem fires "Winner" to every client)
local ev = RS:WaitForChild("RoundUIEvent", 10)
if ev then
	ev.OnClientEvent:Connect(function(action, text)
		if action == "Winner" then
			pcall(function() local m = memo() m.evWinnerAt = os.clock() m.evWinnerText = text end)
			show(text)
		end
	end)
end
-- a result shown just before this script (re)started (same memo RoundUI uses)
task.delay(0.15, function()
	pcall(function()
		local m = shared.SOP_RoundMemo
		if type(m) ~= "table" then return end
		local wAt, wText = m.winnerAt, m.winnerText
		if m.evWinnerAt and (not wAt or m.evWinnerAt > wAt) then wAt, wText = m.evWinnerAt, m.evWinnerText end
		local dis = m.winnerDismissedAt and wAt and m.winnerDismissedAt >= wAt
		if wAt and not dis and os.clock() - wAt < 5.5 and not gui.Enabled then show(wText or "", wAt) end
	end)
end)
ctx.ready()
