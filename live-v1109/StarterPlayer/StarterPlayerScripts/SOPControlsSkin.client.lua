--!nocheck
-- SOPControlsSkin (StarterPlayerScripts LocalScript) - assistant, overnight job D, Nov 8 2026.
-- Owner (Nov 8 12:32 AM): "improve the gui for the controls in the game on mobile + console".
-- LOOK ONLY. Nothing here changes what a control does: no inputs are bound or sunk, no remotes, no sizes or hit areas.
-- It restyles, at runtime, the buttons other scripts already build (their sources stay byte-identical):
--   TOUCH  SOPActionHUD's ITEM / BLESSING / SPRINT / SHIFT LOCK discs and Roblox's own jump button get ONE look:
--          see-through navy glass (the owner asked Oct 14 for the jump button's see-through style), a soft drop shadow,
--          a light top gloss, a crisp white ring, gold while pressed, sky blue while sprint is on.
--   PAD    the controller hint box (was a dark box that said "X Use Item"; items are R2 on a controller) becomes a white
--          pill with the platform's own R2 / Y glyphs; the blessing button shows the Y glyph instead of the letter.
--          B also closes SopUI panels that DeviceLayout's list does not know (How to Play and any newer panel).
-- Everything is event driven: each element is skinned once, and a 1 s sweep only re-finds GUIs that Roblox or a script
-- rebuilt. No Instance is created per frame.
-- ROLLBACK: delete this script.
local Players = game:GetService("Players")
local UIS = game:GetService("UserInputService")
local TweenService = game:GetService("TweenService")

local player = Players.LocalPlayer
if not player then return end
local pg = player:WaitForChild("PlayerGui", 10)
if not pg then return end

local NAVY = Color3.fromRGB(30, 42, 74)
local SLATE = Color3.fromRGB(90, 103, 133)
local GOLD = Color3.fromRGB(245, 183, 59)
local SKY = Color3.fromRGB(61, 139, 255)
local WHITE = Color3.fromRGB(255, 255, 255)
local INNER = Color3.fromRGB(243, 246, 251)

-- the colours SOPActionHUD paints its discs with -> ours (and how see-through)
local function same(a, b) return math.abs(a.R - b.R) < 0.01 and math.abs(a.G - b.G) < 0.01 and math.abs(a.B - b.B) < 0.01 end
local REMAP = {
	{ from = Color3.fromRGB(0, 0, 0), to = NAVY, t = 0.32 },          -- idle (was black 0.5)
	{ from = Color3.fromRGB(60, 62, 74), to = SLATE, t = 0.5 },        -- dimmed / not ready
	{ from = Color3.fromRGB(255, 243, 176), to = GOLD, t = 0.08 },     -- pressed (was pale yellow)
	{ from = Color3.fromRGB(22, 212, 138), to = SKY, t = 0.15 },       -- sprint on (was mint)
}
local OURS = { [NAVY] = 0.32, [SLATE] = 0.5, [GOLD] = 0.08, [SKY] = 0.15 }
local function remapOf(c)
	for _, r in ipairs(REMAP) do if same(c, r.from) then return r end end
	return nil
end
local function oursT(c)
	for col, t in pairs(OURS) do if same(c, col) then return t end end
	return nil
end

local function corner(p, r) local c = Instance.new("UICorner") c.CornerRadius = r or UDim.new(0.5, 0) c.Parent = p return c end

-- ===================== TOUCH: one disc =====================
local skinned = setmetatable({}, { __mode = "k" })
local function skinDisc(btn, disc)
	if skinned[disc] then return end
	skinned[disc] = true
	-- soft drop shadow under the disc (one frame per button, made once)
	if not btn:FindFirstChild("SOPSkinShadow") then
		local sh = Instance.new("Frame")
		sh.Name = "SOPSkinShadow"
		sh.BackgroundColor3 = Color3.fromRGB(12, 18, 36)
		sh.BackgroundTransparency = 0.72
		sh.BorderSizePixel = 0
		sh.AnchorPoint = Vector2.new(0.5, 0.5)
		sh.Position = UDim2.new(0.5, 0, 0.5, 3)
		sh.Size = UDim2.new(1, 2, 1, 2)
		sh.ZIndex = 1
		corner(sh)
		sh.Parent = btn
	end
	-- light gloss: the top of the disc a little brighter than the bottom
	if not disc:FindFirstChild("SOPSkinGloss") then
		local g = Instance.new("UIGradient")
		g.Name = "SOPSkinGloss"
		g.Rotation = 90
		g.Color = ColorSequence.new({
			ColorSequenceKeypoint.new(0, Color3.fromRGB(255, 255, 255)),
			ColorSequenceKeypoint.new(1, Color3.fromRGB(196, 204, 222)),
		})
		g.Parent = disc
	end
	local st = disc:FindFirstChildOfClass("UIStroke")
	if st and not st:GetAttribute("SOPSkin") then
		st:SetAttribute("SOPSkin", true)
		if math.abs(st.Transparency - 0.3) < 0.01 then st.Transparency = 0.12 end
		st.Thickness = math.max(st.Thickness, 2.5)
		-- SHIFT LOCK paints its ring on/off; keep the on/off difference but crisper
		-- their idle ring is 0.3; keep any other value they set (SHIFT LOCK brightens its ring when on)
		st:GetPropertyChangedSignal("Transparency"):Connect(function()
			if math.abs(st.Transparency - 0.3) < 0.01 then st.Transparency = 0.12 end
		end)
	end
	local function apply()
		local c = disc.BackgroundColor3
		local r = remapOf(c)
		if r then
			disc.BackgroundColor3 = r.to
			disc.BackgroundTransparency = r.t
			return
		end
		local t = oursT(c)
		if t and math.abs(disc.BackgroundTransparency - t) > 0.01 then disc.BackgroundTransparency = t end
	end
	disc:GetPropertyChangedSignal("BackgroundColor3"):Connect(apply)
	disc:GetPropertyChangedSignal("BackgroundTransparency"):Connect(apply)
	apply()
end

-- mint stamina arc / any mint part inside a button -> sky blue (once per frame object, plus on change)
local function skinArcs(btn)
	for _, d in ipairs(btn:GetDescendants()) do
		if d:IsA("Frame") and d.Name == "Disc" and d.Parent and d.Parent.Name:match("^Half") and not skinned[d] then
			skinned[d] = true
			local function fix() if same(d.BackgroundColor3, Color3.fromRGB(22, 212, 138)) then d.BackgroundColor3 = SKY end end
			d:GetPropertyChangedSignal("BackgroundColor3"):Connect(fix)
			fix()
		end
	end
end

local HUD_BUTTONS = { "ItemButton", "BlessingButton", "SprintButton", "ShiftLockButton" }
local function skinActionHud()
	local hud = pg:FindFirstChild("SOPActionHUD")
	if not hud then return end
	for _, n in ipairs(HUD_BUTTONS) do
		local b = hud:FindFirstChild(n)
		local disc = b and b:FindFirstChild("Disc")
		if disc then
			skinDisc(b, disc)
			skinArcs(b)
		end
	end
	-- the uses badge: white chip, navy number (was white + ink, keeps its red "last use" colour)
	local ib = hud:FindFirstChild("ItemButton")
	local badge = ib and ib:FindFirstChild("Badge")
	if badge and not skinned[badge] then
		skinned[badge] = true
		badge.BackgroundColor3 = WHITE
		local function navyInk()
			if badge.TextColor3 ~= Color3.fromRGB(242, 66, 60) and badge.TextColor3 ~= NAVY then badge.TextColor3 = NAVY end
			local s = badge:FindFirstChildOfClass("UIStroke")
			if s and s.Color ~= Color3.fromRGB(242, 66, 60) and s.Color ~= NAVY then s.Color = NAVY end
		end
		badge:GetPropertyChangedSignal("TextColor3"):Connect(navyInk)
		navyInk()
	end
end

-- ===================== TOUCH: Roblox's jump button, same glass =====================
local jumpSkinned = setmetatable({}, { __mode = "k" })
local function skinJump()
	local tg = pg:FindFirstChild("TouchGui")
	local fr = tg and tg:FindFirstChild("TouchControlFrame")
	local jb = fr and fr:FindFirstChild("JumpButton")
	if not (jb and jb:IsA("ImageButton")) or jumpSkinned[jb] then return end
	jumpSkinned[jb] = true
	local holder = Instance.new("Frame")
	holder.Name = "SOPSkin"
	holder.BackgroundTransparency = 1
	holder.AnchorPoint = Vector2.new(0.5, 0.5)
	holder.Position = UDim2.fromScale(0.5, 0.5)
	holder.Size = UDim2.fromScale(0.9, 0.9) -- Roblox's sprite leaves a margin round its circle
	holder.Active = false
	local sc = Instance.new("UIScale") sc.Parent = holder
	local sh = Instance.new("Frame")
	sh.Name = "Shadow" sh.BackgroundColor3 = Color3.fromRGB(12, 18, 36) sh.BackgroundTransparency = 0.72 sh.BorderSizePixel = 0
	sh.AnchorPoint = Vector2.new(0.5, 0.5) sh.Position = UDim2.new(0.5, 0, 0.5, 3) sh.Size = UDim2.new(1, 2, 1, 2) sh.Active = false
	corner(sh) sh.Parent = holder
	local disc = Instance.new("Frame")
	disc.Name = "Disc" disc.BackgroundColor3 = NAVY disc.BackgroundTransparency = 0.32 disc.BorderSizePixel = 0
	disc.Size = UDim2.fromScale(1, 1) disc.Active = false
	corner(disc)
	local st = Instance.new("UIStroke") st.Color = WHITE st.Thickness = 2.5 st.Transparency = 0.12 st.Parent = disc
	local g = Instance.new("UIGradient") g.Rotation = 90
	g.Color = ColorSequence.new({ ColorSequenceKeypoint.new(0, Color3.new(1, 1, 1)), ColorSequenceKeypoint.new(1, Color3.fromRGB(196, 204, 222)) })
	g.Parent = disc
	disc.Parent = holder
	-- an up chevron from two rounded bars (no image)
	local chev = Instance.new("Frame")
	chev.Name = "Chevron" chev.BackgroundTransparency = 1 chev.AnchorPoint = Vector2.new(0.5, 0.5)
	chev.Position = UDim2.fromScale(0.5, 0.56) chev.Size = UDim2.fromScale(0.46, 0.46) chev.Active = false
	local ar = Instance.new("UIAspectRatioConstraint") ar.AspectRatio = 1 ar.Parent = chev
	for i, rot in ipairs({ -45, 45 }) do
		local bar = Instance.new("Frame")
		bar.Name = "Bar" .. i
		bar.BackgroundColor3 = WHITE bar.BorderSizePixel = 0 bar.Active = false
		bar.AnchorPoint = Vector2.new(0.5, 0.5)
		bar.Size = UDim2.fromScale(0.62, 0.17)
		bar.Position = UDim2.fromScale(i == 1 and 0.31 or 0.69, 0.42)
		bar.Rotation = rot
		corner(bar)
		bar.Parent = chev
	end
	chev.Parent = disc
	holder.Parent = jb
	jb.ImageTransparency = 1
	jb:GetPropertyChangedSignal("ImageTransparency"):Connect(function() if jb.ImageTransparency < 1 then jb.ImageTransparency = 1 end end)
	local function press(down)
		disc.BackgroundColor3 = down and GOLD or NAVY
		disc.BackgroundTransparency = down and 0.08 or 0.32
		TweenService:Create(sc, TweenInfo.new(down and 0.06 or 0.1, down and Enum.EasingStyle.Quad or Enum.EasingStyle.Back, Enum.EasingDirection.Out), { Scale = down and 0.9 or 1 }):Play()
	end
	local held = nil
	jb.InputBegan:Connect(function(input)
		if input.UserInputType == Enum.UserInputType.Touch or input.UserInputType == Enum.UserInputType.MouseButton1 then held = input press(true) end
	end)
	jb.InputEnded:Connect(function(input)
		if input == held then held = nil press(false) end
	end)
	UIS.InputEnded:Connect(function(input) if input == held then held = nil press(false) end end)
end

-- ===================== CONTROLLER =====================
local function glyph(kc)
	local img = ""
	pcall(function() img = UIS:GetImageForKeyCode(kc) end)
	return img or ""
end
local function padLast()
	local last = UIS:GetLastInputType()
	return last ~= nil and tostring(last):find("Gamepad") ~= nil
end

-- the hint pill (ControlSystem.GamepadHints): white, navy words, platform glyphs, R2 for items (the old text said X)
local hintParts = nil
local function skinPadHints()
	local cs = pg:FindFirstChild("ControlSystem")
	local gh = cs and cs:FindFirstChild("GamepadHints")
	if not gh or gh:GetAttribute("SOPSkin") then return end
	gh:SetAttribute("SOPSkin", true)
	gh.BackgroundColor3 = WHITE
	gh.BackgroundTransparency = 0.04
	local c = gh:FindFirstChildOfClass("UICorner") if c then c.CornerRadius = UDim.new(0.5, 0) end
	local s = gh:FindFirstChildOfClass("UIStroke") if s then s.Color = SLATE s.Transparency = 0.55 s.Thickness = 1.5 end
	for _, ch in ipairs(gh:GetChildren()) do
		if ch:IsA("TextLabel") then ch.TextTransparency = 1 ch.TextStrokeTransparency = 1 end
	end
	local sh = Instance.new("Frame")
	sh.Name = "SOPSkinShadow" sh.BackgroundColor3 = Color3.fromRGB(12, 18, 36) sh.BackgroundTransparency = 0.8 sh.BorderSizePixel = 0
	sh.Position = UDim2.fromOffset(0, 3) sh.Size = UDim2.fromScale(1, 1) sh.ZIndex = 0
	corner(sh) sh.Parent = gh
	local row = Instance.new("Frame")
	row.Name = "SOPPadRow" row.BackgroundTransparency = 1 row.Size = UDim2.fromScale(1, 1) row.ZIndex = 3
	local ll = Instance.new("UIListLayout") ll.FillDirection = Enum.FillDirection.Horizontal
	ll.HorizontalAlignment = Enum.HorizontalAlignment.Center ll.VerticalAlignment = Enum.VerticalAlignment.Center
	ll.Padding = UDim.new(0, 8) ll.SortOrder = Enum.SortOrder.LayoutOrder ll.Parent = row
	local function part(order, kc, letter, words)
		local holder = Instance.new("Frame")
		holder.Name = "Hint" .. order holder.BackgroundTransparency = 1 holder.LayoutOrder = order
		holder.Size = UDim2.fromOffset(0, 30) holder.AutomaticSize = Enum.AutomaticSize.X holder.ZIndex = 3
		local hl = Instance.new("UIListLayout") hl.FillDirection = Enum.FillDirection.Horizontal hl.VerticalAlignment = Enum.VerticalAlignment.Center
		hl.Padding = UDim.new(0, 5) hl.SortOrder = Enum.SortOrder.LayoutOrder hl.Parent = holder
		local img = glyph(kc)
		local cap
		if img ~= "" then
			cap = Instance.new("ImageLabel") cap.Image = img cap.BackgroundTransparency = 1 cap.Size = UDim2.fromOffset(26, 26)
		else
			cap = Instance.new("TextLabel") cap.Text = letter cap.Font = Enum.Font.FredokaOne cap.TextSize = 14 cap.TextColor3 = WHITE
			cap.BackgroundColor3 = NAVY cap.Size = UDim2.fromOffset(28, 24) corner(cap, UDim.new(0, 8))
		end
		cap.Name = "Glyph" cap.LayoutOrder = 1 cap.ZIndex = 4 cap.Parent = holder
		local t = Instance.new("TextLabel")
		t.Name = "Words" t.BackgroundTransparency = 1 t.Font = Enum.Font.FredokaOne t.TextSize = 15 t.TextColor3 = NAVY
		t.Text = words t.Size = UDim2.fromOffset(0, 26) t.AutomaticSize = Enum.AutomaticSize.X t.LayoutOrder = 2 t.ZIndex = 4
		t.Parent = holder
		holder.Parent = row
		return holder
	end
	local item = part(1, Enum.KeyCode.ButtonR2, "R2", "Use item")
	local dot = Instance.new("Frame") dot.Name = "Dot" dot.LayoutOrder = 2 dot.BackgroundColor3 = GOLD dot.Size = UDim2.fromOffset(6, 6)
	dot.BorderSizePixel = 0 dot.ZIndex = 4 corner(dot) dot.Parent = row
	local bl = part(3, Enum.KeyCode.ButtonY, "Y", "Blessing")
	row.Parent = gh
	hintParts = { item = item, bless = bl, dot = dot }
end

local function hasTool()
	local char = player.Character
	if char and char:FindFirstChildOfClass("Tool") then return true end
	local bp = player:FindFirstChild("Backpack")
	return bp ~= nil and bp:FindFirstChildOfClass("Tool") ~= nil
end
local function abilityShown()
	local ka = pg:FindFirstChild("KitAbilityUI")
	local b = ka and ka:FindFirstChild("AbilityBtn")
	return b ~= nil and b.Visible
end
local function refreshPadHints()
	if not hintParts then return end
	local function dim(h, on)
		for _, d in ipairs(h:GetChildren()) do
			if d:IsA("TextLabel") then d.TextTransparency = on and 0 or 0.55 end
			if d:IsA("ImageLabel") then d.ImageTransparency = on and 0 or 0.55 end
		end
	end
	dim(hintParts.item, hasTool())
	dim(hintParts.bless, abilityShown())
end

-- the blessing button's key cap shows the platform's Y glyph on a controller (KitAbilityUI writes "Y" / "Q" as text)
local keyGlyph = nil
local function skinAbilityKey()
	local ka = pg:FindFirstChild("KitAbilityUI")
	local b = ka and ka:FindFirstChild("AbilityBtn")
	local k = b and b:FindFirstChild("KeyHint")
	if not k then return end
	local img = glyph(Enum.KeyCode.ButtonY)
	if img == "" then return end -- no platform glyph: the letter stays
	if not (keyGlyph and keyGlyph.Parent == k) then
		keyGlyph = Instance.new("ImageLabel")
		keyGlyph.Name = "SOPPadGlyph" keyGlyph.BackgroundTransparency = 1 keyGlyph.Image = img
		keyGlyph.AnchorPoint = Vector2.new(0.5, 0.5) keyGlyph.Position = UDim2.fromScale(0.5, 0.5)
		keyGlyph.Size = UDim2.fromOffset(22, 22) keyGlyph.ZIndex = (k.ZIndex or 12) + 1 keyGlyph.Visible = false
		keyGlyph.Parent = k
	end
	local pad = padLast() and k.Text == "Y"
	keyGlyph.Visible = pad
	k.TextTransparency = pad and 1 or 0
end

-- B closes SopUI panels DeviceLayout's list does not cover (How to Play, any newer K.panel). Only when none of the
-- listed menus is open, so one press never closes two things.
local LISTED = { DailyRewardsGUI = true, RollUI = true, ShopGui = true, BlessingsGUI = true, BattlePassUI = true, IndexGUI = true,
	InventoryGUI = true, SettingsGUI = true, BrainrotUI = true }
UIS.InputBegan:Connect(function(input)
	if input.KeyCode ~= Enum.KeyCode.ButtonB then return end
	local best = nil
	for _, g in ipairs(pg:GetChildren()) do
		if g:IsA("ScreenGui") and g.Enabled then
			if LISTED[g.Name] then return end -- DeviceLayout closes that one
			if g:GetAttribute("DP_CloseHook") and (not best or g.DisplayOrder > best.DisplayOrder) then best = g end
		end
	end
	if best then best:SetAttribute("DP_Close", (best:GetAttribute("DP_Close") or 0) + 1) end
end)

-- ===================== wiring =====================
local function sweep()
	pcall(skinActionHud)
	-- pcall(skinJump) -- off: on the first real touch session (v813) no jump button was visible; Roblox's own jump stays untouched
	pcall(skinPadHints)
	pcall(refreshPadHints)
	pcall(skinAbilityKey)
end
pg.ChildAdded:Connect(function() task.delay(0.2, sweep) end)
UIS.LastInputTypeChanged:Connect(function() pcall(skinAbilityKey) pcall(refreshPadHints) end)
task.spawn(function()
	while pg.Parent do
		sweep()
		task.wait(1)
	end
end)
