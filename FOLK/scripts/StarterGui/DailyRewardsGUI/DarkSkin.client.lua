-- READ-ONLY EXPORT of Survive On Pillars (SOP Test) live v564, 2026-10-30.
-- Instance: StarterGui.DailyRewardsGUI.DarkSkin (LocalScript). Editing this file changes nothing in the game.
-- Owner names, user ids and redeem codes are redacted; everything else is the real source.

-- DarkSkin v394 (Tab, ui-oct22 finish lane, Oct 22 2026): dark restyle of this menu to the owner's protocol palette, the same look as
-- the v392 Settings redo. the owner 8:05 AM Oct 22: the Shop stays white, everything else dark (this script is never added to ShopGui).
-- A SEPARATE LocalScript: the menu's own view script is byte-identical (RollView and BattlePassView are in the 71-script lock census
-- because they hold pass prompts, so they may not be edited). Look only: no layout, wiring, odds, pity, price, remote or data change.
-- It waits for the view to build its panel (K.panel "Main", or the Quests drawer "Container"), skins it, then skins anything built later.
-- ROLLBACK: delete or disable this one script; the menu goes back to its white look.
local Players = game:GetService("Players")
local RS = game:GetService("ReplicatedStorage")
local K = require(RS:WaitForChild("SopUI"))
local gui = script.Parent
if not gui:IsA("ScreenGui") then return end
local hex, WHITE, new, frame = K.hex, K.WHITE, K.new, K.frame
local INK = K.INK
local function findPanel(main)
	local pop = main:FindFirstChild("Pop")
	local p = pop and pop:FindFirstChild("Panel")
	if p then return p end
	for _, d in ipairs(main:GetDescendants()) do if d.Name == "Panel" and d:IsA("Frame") then return d end end
end
local skinned = setmetatable({}, { __mode = "k" })
local function attach(main, panel)
	if skinned[main] then return end
	skinned[main] = true
	local DS_D0, DS_D1, DS_D2, DS_D3 = hex("12161E"), hex("1B2232"), hex("263049"), hex("2E3A57")
	local DS_EDGE, DS_LIGHT = hex("46557E"), hex("C9D1E3")
	local dsDone = setmetatable({}, { __mode = "k" })
	local dsDark = setmetatable({}, { __mode = "k" })
	local dsTextFix = setmetatable({}, { __mode = "k" })
	local DS_SKIP = { "Gloss", "Shine", "Lip", "Bulb", "Spark", "Feather", "Bubble", "Ring", "Shockwave", "Glint", "Knob", "Ray", "Drop", "Shadow", "Flash", "Halo", "Fill", "Glow", "Stripe", "Dim", "Backdrop", "Confetti", "Burst", "Star" }
	local function dsLum(c) return 0.299 * c.R + 0.587 * c.G + 0.114 * c.B end
	local function dsSat(c) return math.max(c.R, c.G, c.B) - math.min(c.R, c.G, c.B) end
	local function dsSkip(n) for _, s in ipairs(DS_SKIP) do if string.find(n, s, 1, true) then return true end end return false end
	local function dsSurface(o) return o:IsA("Frame") or o:IsA("TextLabel") or o:IsA("TextButton") or o:IsA("ImageLabel") or o:IsA("ImageButton") or o:IsA("ScrollingFrame") end
	local function dsPaleSeq(cs, tr)
		if tr then for _, k in ipairs(tr.Keypoints) do if k.Value > 0.2 then return false end end end
		for _, k in ipairs(cs.Keypoints) do if dsLum(k.Value) < 0.7 or dsSat(k.Value) > 0.15 then return false end end
		return true
	end
	local function dsGrad(o) for _, c in ipairs(o:GetChildren()) do if c:IsA("UIGradient") and c.Name ~= "DarkSkin" then return c end end end
	local function dsLightish(c) return dsLum(c) > 0.78 and dsSat(c) < 0.12 end
	local function dsBg(o) -- nearest opaque ancestor surface
		local a = o.Parent
		while a and a ~= gui do
			if dsSurface(a) and a.BackgroundTransparency < 0.5 then return a end
			a = a.Parent
		end
	end
	local function dsText(o)
		if string.find(o.Name, "Drop", 1, true) then return end
		local function fix()
			local bg = dsBg(o)
			if not (bg and dsDark[bg]) then return end
			local c = o.TextColor3
			if dsLum(c) < 0.3 then o.TextColor3 = WHITE
			elseif dsLum(c) < 0.75 and dsSat(c) < 0.25 then o.TextColor3 = DS_LIGHT end
		end
		dsTextFix[o] = fix
		fix()
		o:GetPropertyChangedSignal("TextColor3"):Connect(fix)
	end
	local function dsPlate(o)
		local sk = new("UIGradient", { Name = "DarkSkin", Rotation = 90, Color = ColorSequence.new(DS_D3, DS_D1) }, o)
		dsDark[o] = true
		local function sync() local on = dsLightish(o.BackgroundColor3) local was = dsDark[o] sk.Enabled = on dsDark[o] = on or nil if was ~= dsDark[o] then for _, d in ipairs(o:GetDescendants()) do local f = dsTextFix[d] if f then f() end end end end
		sync()
		o:GetPropertyChangedSignal("BackgroundColor3"):Connect(sync)
		for _, c in ipairs(o:GetChildren()) do if c:IsA("UIStroke") and not (o:IsA("TextLabel") or o:IsA("TextButton")) and dsLum(c.Color) < 0.2 then c.Color = DS_EDGE end end
	end
	local function dsKeepTier(o) -- the Roll odds chips + reel tiles keep their tier colours (Common stays its pale grey)
		local a = o
		while a and a ~= gui do if string.sub(a.Name, 1, 5) == "Odds_" or a.Name == "Tile" then return true end a = a.Parent end
		return false
	end
	local function dsDarkSeq(cs) for _, k in ipairs(cs.Keypoints) do if dsLum(k.Value) > 0.3 then return false end end return true end
	local function dsNeutral(o, g) -- the kit's neutral white/grey palette -> the same dark plate gradient as the Settings rows
		-- v394: watched for life, so a plate the view later repaints grey (claimed / done / disabled states) goes dark too,
		-- and one it repaints a colour (lime, gold, a rarity) shows that colour true.
		local function fix()
			if not g.Enabled then return end
			if dsPaleSeq(g.Color, g.Transparency) and not dsKeepTier(o) then
				g.Color = ColorSequence.new(DS_D3, DS_D1)
			end
			local was = dsDark[o]
			dsDark[o] = dsDarkSeq(g.Color) or nil
			if dsDark[o] then for _, c in ipairs(o:GetChildren()) do if c:IsA("UIStroke") and dsLum(c.Color) < 0.2 then c.Color = DS_EDGE end end end
			if was ~= dsDark[o] then for _, d in ipairs(o:GetDescendants()) do local f = dsTextFix[d] if f then f() end end end
		end
		fix()
		g:GetPropertyChangedSignal("Color"):Connect(fix)
		g:GetPropertyChangedSignal("Enabled"):Connect(fix)
	end
	local function dsOne(o)
		if dsDone[o] then return end
		dsDone[o] = true
		if o:IsA("UIStroke") then
			if o.Parent and o.Parent.Name ~= "Selector" and not (o.Parent:IsA("TextLabel") or o.Parent:IsA("TextButton") or o.Parent:IsA("TextBox")) then -- (Roll's gold landing ring keeps its pop)
				-- v394: border strokes stay 2-4 even when the view later sets or pops them thicker (selection / today rings)
				local function clamp() if o.Thickness > 4 then o.Thickness = 4 end end
				clamp()
				o:GetPropertyChangedSignal("Thickness"):Connect(clamp)
			end
			return
		end
		if o:IsA("UICorner") then
			local p = o.Parent
			if p and p:IsA("GuiObject") and p.Name ~= "Panel" and p.Name ~= "PanelDrop" and o.CornerRadius.Scale == 0 and o.CornerRadius.Offset > 14 then
				local s = p.Size
				local h = (s.Y.Scale == 0) and s.Y.Offset or nil
				local w = (s.X.Scale == 0) and s.X.Offset or nil
				local m = (h and w) and math.min(h, w) or h or w
				if m and o.CornerRadius.Offset < m / 2 - 1 then o.CornerRadius = UDim.new(0, 14) end
			end
			return
		end
		if o:IsA("ScrollingFrame") then o.ScrollBarImageColor3 = hex("5B6B94") end
		if gui.Name == "QuestsGUI" and (o.Name == "TabFace" or (o.Name == "Face" and o.Parent and (o.Parent.Name == "TopRoll" or o.Parent.Name == "BottomRoll"))) then
			-- v394 tidy: the Quests drawer's cream paper rolls + tab become the same dark plate (the gold roll-end caps stay as trim)
			local g = dsGrad(o)
			if g then g.Color = ColorSequence.new(DS_D3, DS_D1) dsDark[o] = true
				for _, c in ipairs(o:GetChildren()) do if c:IsA("UIStroke") then c.Color = INK end end end
			return
		end
		if dsSurface(o) and o.BackgroundTransparency < 0.5 and not dsSkip(o.Name) then
			local g = dsGrad(o)
			if dsLightish(o.BackgroundColor3) then
				if not g then dsPlate(o)
				elseif g.Enabled and dsPaleSeq(g.Color, nil) and not dsPaleSeq(g.Color, g.Transparency) and not dsKeepTier(o) then
					g.Color = ColorSequence.new(DS_D1) -- v394: a white edge fade (scroll-track ends) now fades into the dark panel
				elseif not dsKeepTier(o) then dsNeutral(o, g) end
			end
		end
		if o:IsA("TextLabel") or o:IsA("TextButton") or o:IsA("TextBox") then dsText(o) end
	end
	local function dsTree(r) dsOne(r) for _, d in ipairs(r:GetDescendants()) do dsOne(d) end end
	-- the panel itself: the v392 Settings treatment
	panel.BackgroundColor3 = WHITE
	dsDone[panel] = true dsDark[panel] = true
	new("UIGradient", { Name = "DarkSkin", Rotation = 90, Color = ColorSequence.new(DS_D1, DS_D0) }, panel)
	for _, s in ipairs(panel:GetChildren()) do if s:IsA("UIStroke") then s.Thickness = 4 s.Color = INK dsDone[s] = true end end
	do
		local pw, ph = panel.AbsoluteSize.X, panel.AbsoluteSize.Y
		local pat = frame(panel, { Name = "BackingPattern", Size = UDim2.fromScale(1, 1), ZIndex = 1, ClipsDescendants = true })
		local PW_, PH_ = 1400, 1000
		for k = -8, math.ceil((PW_ + PH_) / 44) do
			frame(pat, { Name = "Stripe", AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromOffset(k * 44, PH_ / 2), Size = UDim2.fromOffset(12, PH_ * 2.2),
				Rotation = 35, BackgroundColor3 = WHITE, BackgroundTransparency = 0.965, ZIndex = 1 })
		end
		local glow = frame(panel, { Name = "TopGlow", Size = UDim2.new(1, 0, 0, 160), BackgroundColor3 = hex("3B6BFF"), ZIndex = 1 })
		new("UIGradient", { Rotation = 90, Transparency = NumberSequence.new(0.82, 1) }, glow)
		dsDone[pat] = true dsDone[glow] = true
		for _, s in ipairs(pat:GetChildren()) do dsDone[s] = true end
	end
	for _, c in ipairs(gui:GetChildren()) do if not c:IsA("LuaSourceContainer") then dsTree(c) end end
	gui.DescendantAdded:Connect(function(o) task.defer(function() if o.Parent then dsTree(o) end end) end)
end
local function try(main)
	if not (main and main.Parent == gui) then return end
	local panel
	if main.Name == "Main" then panel = findPanel(main)
	elseif main.Name == "Container" then panel = main:FindFirstChild("Panel", true) -- the Quests drawer's scroll body
	else return end
	if panel and panel:IsA("Frame") then attach(main, panel) end
end
gui.ChildAdded:Connect(function(c) if c.Name == "Main" or c.Name == "Container" then task.defer(try, c) end end)
for _, n in ipairs({ "Main", "Container" }) do
	local m0 = gui:FindFirstChild(n)
	if m0 then task.defer(try, m0) end
end
