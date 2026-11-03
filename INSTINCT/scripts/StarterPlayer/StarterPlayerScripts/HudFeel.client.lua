-- READ-ONLY EXPORT of Survive On Pillars (SOP Test) live v564, 2026-10-30.
-- Instance: StarterPlayer.StarterPlayerScripts.HudFeel (LocalScript). Editing this file changes nothing in the game.
-- Owner names, user ids and redeem codes are redacted; everything else is the real source.

-- HudFeel v252 (Tab, lane A, Oct 14 2026; v55 original in ServerStorage.SOPv252_Removed.HudFeel_v251). LOOK-ONLY.
-- When your cash or battle-pass XP goes UP, a small reward pop floats out beside the cash box: the Shop's green cash bill +
-- "+120" in lime, or the XP star + "+250 XP" in purple (FredokaOne, ink outline). The cash number still gives its little
-- bump. The pop sits on the open side of the cash box (right of it on PC / tablet, left of it on phones where the box is
-- top-right), so it never covers the ROLLS box under cash (v55's float hung below the box, on top of ROLLS since v247).
-- When: in the lobby while the cash box is on screen, and on the win screen. Never during a round's action: what you earn
-- in a round (or while a panel is open) is added up and pops once when you're back in the lobby with the cash box showing
-- (dropped if that takes longer than 40 s). Skips the save load after joining. Reduced Motion: the pop just fades in and
-- out in place (no rise, no bounce). Reads leaderstats.Coins and the BattlePassXP attribute only; nothing about cash, XP,
-- saving or the CurrencyUpdater binding changes. ROLLBACK: put HudFeel_v251 back (or StarterPlayerScripts.HudFeel.Disabled = true).
local Players = game:GetService("Players")
local RS = game:GetService("ReplicatedStorage")
local TS = game:GetService("TweenService")
local player = Players.LocalPlayer
local pg = player:WaitForChild("PlayerGui")
local ls = player:WaitForChild("leaderstats", 60)
local coins = ls and ls:WaitForChild("Coins", 60)
if not coins then return end

local INK = Color3.fromRGB(21, 19, 31)
local CASH_ICON = "rbxassetid://89949741033281" -- night/ICON-IDS.json canonical cur_cash (the Shop's green bill)
local XP_ICON = "rbxassetid://89540706322663" -- canonical cur_xp (same as the win screen's PASS XP card)
local KIND = {
	cash = { icon = CASH_ICON, color = Color3.fromRGB(140, 235, 60), suffix = "" },
	xp = { icon = XP_ICON, color = Color3.fromRGB(196, 132, 255), suffix = " XP" },
}
local STALE = 40

local okPH, PanelHud = pcall(function() return require(RS:WaitForChild("PanelHud", 5)) end)
local function panelOpen()
	if not okPH or not PanelHud or not PanelHud.state then return false end
	local ok, st = pcall(PanelHud.state)
	return ok and st and st.hidden ~= nil
end
local function reduced() return player:GetAttribute("ReducedMotion") == true end
local function fmt(n)
	if n >= 1e6 then return string.format("%.1fM", math.floor(n / 1e5) / 10) end
	if n >= 1e4 then return string.format("%.1fK", math.floor(n / 100) / 10) end
	local s = tostring(math.floor(n)):reverse():gsub("(%d%d%d)", "%1,"):reverse()
	return (s:gsub("^,", ""))
end
local function tw(o, t, p, st, dir) local x = TS:Create(o, TweenInfo.new(t, st or Enum.EasingStyle.Quad, dir or Enum.EasingDirection.Out), p) x:Play() return x end

local function cashBar()
	local hud = pg:FindFirstChild("HUD")
	local cc = hud and hud:FindFirstChild("CurrencyContainer")
	return cc and cc:FindFirstChild("CashBar"), hud, cc
end
local function onScreen(o, stop)
	local x = o
	while x and x ~= stop do
		if x:IsA("GuiObject") and not x.Visible then return false end
		x = x.Parent
	end
	return true
end
-- the cash box is really showing (HUD on, not slid away by a panel, not hidden for a round)
local lastRect = nil
local function cashShowing()
	local b, hud = cashBar()
	if not b or not hud or not hud.Enabled or not onScreen(b, hud) then return false end
	if b.AbsoluteSize.X < 10 then return false end
	lastRect = { b.AbsolutePosition, b.AbsoluteSize }
	return true
end
local function winScreenOpen()
	local w = pg:FindFirstChild("WinScreenGUI")
	return w ~= nil and w:IsA("ScreenGui") and w.Enabled
end

local matchInsets
-- the pop layer: its own ScreenGui above the win screen (55), kept through panels, survives respawns
local layer = Instance.new("ScreenGui")
layer.Name = "RewardPopGUI"
layer.ResetOnSpawn = false
layer.DisplayOrder = 56
layer:SetAttribute("PanelHudKeep", true)
layer.Parent = pg
-- the layer uses the HUD's own inset settings, so positions read off the cash box land in the same place on our layer
local insetsDone = false
matchInsets = function(hud)
	if insetsDone then return end
	insetsDone = true
	pcall(function() layer.IgnoreGuiInset = hud.IgnoreGuiInset end)
	pcall(function() layer.ScreenInsets = hud.ScreenInsets end)
end

local live = {} -- kind -> { root, label, amount, born }
local function anchor(kind)
	-- the cash box's rect (screen space, inset ignored like the layer) and which side is open
	local b, hud = cashBar()
	local pos, size
	if b and b.AbsoluteSize.X >= 10 and hud and hud.Enabled and onScreen(b, hud) then pos, size = b.AbsolutePosition, b.AbsoluteSize
	elseif lastRect then pos, size = lastRect[1], lastRect[2]
	else return nil end
	if hud then matchInsets(hud) end -- same screen space as the HUD, so the cash box's AbsolutePosition maps 1:1
	local cam = workspace.CurrentCamera
	local vp = (cam and cam.ViewportSize.X > 0) and cam.ViewportSize or (layer.AbsoluteSize.X > 0 and layer.AbsoluteSize) or Vector2.new(1920, 1080)
	local right = (pos.X + size.X / 2) < vp.X / 2
	local h = math.clamp(math.floor(size.Y * 0.78), 26, 50)
	local y = pos.Y + size.Y / 2
	if kind == "xp" then y = y + size.Y + 8 end -- beside the ROLLS box (stacked under cash, same height + 8 gap)
	local x = right and (pos.X + size.X + 12) or (pos.X - 12)
	return x, y, h, right
end

local function bump()
	local b = cashBar()
	local view = b and (b:FindFirstChild("AmountView") or b:FindFirstChild("Amount"))
	if not view or reduced() then return end
	local sc = view:FindFirstChild("FeelScale") or Instance.new("UIScale")
	sc.Name = "FeelScale"
	sc.Parent = view
	sc.Scale = 1.25
	tw(sc, 0.15, { Scale = 1 }, Enum.EasingStyle.Back)
end

local function pop(kind, amount)
	local k = KIND[kind]
	local x, y, h, right = anchor(kind)
	if not x then return false end
	local cur = live[kind]
	if cur and cur.root.Parent and os.clock() - cur.born < 0.5 then
		-- a second payout right behind the first adds up in the same pop
		cur.amount += amount
		cur.label.Text = "+" .. fmt(cur.amount) .. k.suffix
		return true
	end
	if cur and cur.root.Parent then cur.root:Destroy() end
	local text = "+" .. fmt(amount) .. k.suffix
	local w = math.floor(h + 6 + h * 0.56 * #text)
	local root = Instance.new("Frame")
	root.Name = kind == "cash" and "CashPop" or "XPPop"
	root.BackgroundTransparency = 1
	root.AnchorPoint = Vector2.new(right and 0 or 1, 0.5)
	root.Position = UDim2.fromOffset(x, y)
	root.Size = UDim2.fromOffset(w, h)
	root.ZIndex = 20
	local sc = Instance.new("UIScale")
	sc.Scale = reduced() and 1 or 0.55
	sc.Parent = root
	local icon = Instance.new("ImageLabel")
	icon.Name = "Icon"
	icon.BackgroundTransparency = 1
	icon.Image = k.icon
	icon.ScaleType = Enum.ScaleType.Fit
	icon.AnchorPoint = Vector2.new(right and 0 or 1, 0.5)
	icon.Position = UDim2.new(right and 0 or 1, 0, 0.5, 0)
	icon.Size = UDim2.fromOffset(h, h)
	icon.Rotation = right and -8 or 8
	icon.ZIndex = 21
	icon.Parent = root
	local lab = Instance.new("TextLabel")
	lab.Name = "Amount"
	lab.BackgroundTransparency = 1
	lab.AnchorPoint = Vector2.new(right and 0 or 1, 0.5)
	lab.Position = UDim2.new(right and 0 or 1, right and (h + 6) or -(h + 6), 0.5, 0)
	lab.Size = UDim2.new(1, -(h + 6), 0.9, 0)
	lab.Font = Enum.Font.FredokaOne
	lab.TextScaled = true
	lab.TextXAlignment = right and Enum.TextXAlignment.Left or Enum.TextXAlignment.Right
	lab.Text = text
	lab.TextColor3 = k.color
	lab.ZIndex = 22
	local st = Instance.new("UIStroke")
	st.Thickness = h >= 40 and 3.5 or 2.5
	st.Color = INK
	st.LineJoinMode = Enum.LineJoinMode.Round
	st.ApplyStrokeMode = Enum.ApplyStrokeMode.Contextual
	st.Parent = lab
	local sz = Instance.new("UITextSizeConstraint") sz.MinTextSize = 14 sz.MaxTextSize = 44 sz.Parent = lab
	lab.Parent = root
	root.Parent = layer
	local me = { root = root, label = lab, amount = amount, born = os.clock() }
	live[kind] = me
	local hold = 0.75
	if reduced() then
		lab.TextTransparency = 1 icon.ImageTransparency = 1 st.Transparency = 1
		tw(lab, 0.15, { TextTransparency = 0 }) tw(icon, 0.15, { ImageTransparency = 0 }) tw(st, 0.15, { Transparency = 0 })
		hold = 1.0
	else
		tw(sc, 0.22, { Scale = 1 }, Enum.EasingStyle.Back)
		tw(icon, 0.35, { Rotation = 0 }, Enum.EasingStyle.Back)
		tw(root, 1.15, { Position = UDim2.fromOffset(x, y - math.floor(h * 0.7)) }, Enum.EasingStyle.Quad)
	end
	task.delay(hold, function()
		if not root.Parent then return end
		tw(lab, 0.35, { TextTransparency = 1 }) tw(icon, 0.35, { ImageTransparency = 1 }) tw(st, 0.35, { Transparency = 1 })
	end)
	task.delay(hold + 0.4, function()
		if live[kind] == me then live[kind] = nil end
		root:Destroy()
	end)
	return true
end

-- payouts: shown now if we can, else added up until the cash box (or the win screen) shows again
local pending = { cash = 0, xp = 0 }
local pendingAt = { cash = 0, xp = 0 }
local function canShowNow()
	if winScreenOpen() then return true end
	if player:GetAttribute("InRound") == true then return false end
	if panelOpen() then return false end
	return cashShowing()
end
local function flush()
	for _, kind in ipairs({ "cash", "xp" }) do
		local n = pending[kind]
		if n > 0 then
			if os.clock() - pendingAt[kind] > STALE then
				pending[kind] = 0
			elseif canShowNow() then
				pending[kind] = 0
				if pop(kind, n) and kind == "cash" and not winScreenOpen() then bump() end
			end
		end
	end
end
local function add(kind, d)
	if d <= 0 then return end
	if pending[kind] <= 0 then pendingAt[kind] = os.clock() end
	pending[kind] += d
	flush()
end

-- skip the save load: the baseline is taken once DataLoaded is set (or after 6 s), and changes before that don't pop
local started = os.clock()
local ready = false
local lastCash = coins.Value
local lastXp = tonumber(player:GetAttribute("BattlePassXP")) or 0
task.spawn(function()
	while not player:GetAttribute("DataLoaded") and os.clock() - started < 30 do task.wait(0.5) end
	task.wait(3)
	lastCash = coins.Value
	lastXp = tonumber(player:GetAttribute("BattlePassXP")) or 0
	ready = true
end)
coins.Changed:Connect(function(v)
	local d = (tonumber(v) or 0) - lastCash
	lastCash = tonumber(v) or 0
	if ready then add("cash", d) end
end)
player:GetAttributeChangedSignal("BattlePassXP"):Connect(function()
	local v = tonumber(player:GetAttribute("BattlePassXP")) or 0
	local d = v - lastXp
	lastXp = v
	if ready then add("xp", d) end
end)
-- re-check a few times a second while something is waiting (round over, panel closed, win screen up)
task.spawn(function()
	local n = 0
	while true do
		task.wait(0.25)
		n += 1
		if pending.cash > 0 or pending.xp > 0 then pcall(flush)
		elseif n % 4 == 0 then pcall(cashShowing) end -- keeps the cash box's last spot for the win screen (HUD is hidden then)
	end
end)
