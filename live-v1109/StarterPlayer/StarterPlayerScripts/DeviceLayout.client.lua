--!nocheck
-- DeviceLayout (StarterPlayerScripts) — applies ReplicatedStorage.DeviceProfile to the HUD.
-- Added by assistant, Oct 9 2026. Only layout/scale is touched here: no gameplay, no remotes, no colours.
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
		if hot then DP.hud(hot, hk) end
		-- GuiFixNov11b: on touch screens the hotbar (centred in the safe area) must end left of the right-hand touch buttons
		-- (item / blessing / sprint / jump). On an iPhone in landscape the safe area moves those buttons ~60 px in from the
		-- Dynamic Island while the centred bar stays put, so a full bar ran under the item button. If it would, the bar is
		-- scaled down just enough to keep an 8 px gap (never below 0.75 of its size, slots stay >= ~44 px).
		if hot and DP.IsTouch and gfx() then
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
-- 4b) TOP BAR (v50, assistant Oct 10 2026): the 3 top-left buttons (Daily / Index / Free Rolls), the cash box and the "?"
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
-- v97x (assistant bug hunt, Nov 10): + PlayerCard (the Profile card opened from Index). It was in neither list, so on a controller the card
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
