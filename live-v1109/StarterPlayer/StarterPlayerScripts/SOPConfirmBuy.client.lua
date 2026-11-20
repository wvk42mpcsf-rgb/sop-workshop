-- SOPConfirmBuy (assistant, Nov 10 2026, v947): Settings "Confirm Before Buying" (ConfirmBuy, default ON, saved in SOPSettings_v1).
-- the owner asked for it Nov 9 8:39 PM. When on, a Robux buy button in the Shop first shows a small white popup in the game's style
-- (item art + name, Robux price, gold "Buy", grey "Cancel"). "Buy" then makes the SAME call the button makes now; when off,
-- nothing changes at all. Roblox's own purchase prompt still comes after "Buy" (this is only one extra step).
-- HOW (no locked script edited): ShopView buys through ReplicatedStorage.ShopService's Shop.buy(item), looked up on the shared
-- module table at click time. This script wraps that one table entry on this client: for a Robux pass / product it asks first and
-- then calls the ORIGINAL Shop.buy(item) unchanged (which runs PromptGamePassPurchase / PromptProductPurchase exactly as before).
-- Cash buys (roll packs for cash, custom rolls) and the owned / restricted / unavailable cases go straight through untouched, so
-- their toasts stay the Shop's own. Ids, prices and the purchase code are only READ here.
local Players = game:GetService("Players")
local RS = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")
local GuiService = game:GetService("GuiService")
local CAS = game:GetService("ContextActionService")
local UIS = game:GetService("UserInputService")
local player = Players.LocalPlayer

local Shop = require(RS:WaitForChild("ShopService"))
local Config = Shop.Config
local okDP, DP = pcall(require, RS:WaitForChild("DeviceProfile", 10))
if not okDP then DP = nil end
local okSM, SoundManager = pcall(require, RS:WaitForChild("SoundManager", 5))
local function sfx(n, v) if okSM and SoundManager then pcall(function() if SoundManager.playUI then SoundManager:playUI(n, v) else SoundManager:playSFX(n, v) end end) end end

local origBuy = Shop.buy
if type(origBuy) ~= "function" or Shop.__SOPConfirmWrapped then return end
Shop.__SOPConfirmWrapped = true

local function wantConfirm() return player:GetAttribute("ConfirmBuy") ~= false end -- default ON
local function reduced() return player:GetAttribute("ReducedMotion") == true end

-- the same early "no" answers Shop.buyPass / buyProduct give (they never open a prompt); those go straight to the Shop
local function robuxItem(item)
	if type(item) ~= "table" then return nil end
	local kind, key = item.kind, item.key
	if kind == "cashrolls" and Config.GamePasses[key] then kind = "pass" end -- buyWithCash sends a pass key to the Robux prompt
	if kind == "pass" then
		local g = Config.GamePasses[key]
		if not g or (g.gamepassId or 0) <= 0 then return nil end
		if key == "Luck2x" and player:GetAttribute("PaidRandomRestricted") == true then return nil end
		if Shop.owns(key) and not Config.PreviewIgnoreOwnership then return nil end
		return "pass", g.price or 0
	elseif kind == "product" then
		local p = Config.Products[key]
		if not p or (p.productId or 0) <= 0 then return nil end
		if player:GetAttribute("PaidRandomRestricted") == true and (p.type == "rolls" or p.type == "coins" or p.type == "globalluck") then return nil end
		return "product", p.price or 0
	end
	return nil
end

local function itemName(item, kind)
	if type(item.title) == "string" and item.title ~= "" then return item.title end
	if kind == "product" then
		local p = Config.Products[item.key]
		if p and p.amount and p.type == "coins" then return Shop.format(p.amount) .. " Cash" end
		if p and p.amount and p.type == "rolls" then return Shop.format(p.amount) .. " Rolls" end
		if p and p.amount and p.type == "bonusspins" then return Shop.format(p.amount) .. (p.amount == 1 and " Spin" or " Spins") end
	end
	return tostring(item.key or "this item")
end

-- ===== the popup (white panel, FredokaOne, navy text, gold Buy, grey Cancel) =====
local hex = Color3.fromHex
local WHITE, NAVY, SLATE, LINE, AREA = Color3.new(1, 1, 1), hex("1E2A4A"), hex("5A6785"), hex("E3E8F0"), hex("F3F6FB")
local GOLD, GOLDL, GOLDD, INK, GREY, GREYD = hex("F5B73B"), hex("FFD67A"), hex("D9921A"), hex("040D29"), hex("DCE2EC"), hex("C9D2E0")
local FONT = Enum.Font.FredokaOne
local ART = Shop.Art or {}
local function new(c, props, parent)
	local o = Instance.new(c)
	for k, v in pairs(props or {}) do o[k] = v end
	if parent then o.Parent = parent end
	return o
end
local function corner(o, r) return new("UICorner", { CornerRadius = UDim.new(0, r) }, o) end
local function stroke(o, t, col) return new("UIStroke", { Thickness = t, Color = col, ApplyStrokeMode = Enum.ApplyStrokeMode.Border, LineJoinMode = Enum.LineJoinMode.Round }, o) end
local function tween(o, t, props, style) local tw = TweenService:Create(o, TweenInfo.new(t, style or Enum.EasingStyle.Quad, Enum.EasingDirection.Out), props) tw:Play() return tw end

local PW, PH = 440, 286
local gui, dim, holder, fit, pop, art, nameL, priceL, buyB, cancelB, busy
local onBuy
local function focusRing(r)
	local f = new("Frame", { Name = "SOPFocus", BackgroundTransparency = 1, Size = UDim2.new(1, 8, 1, 8), Position = UDim2.fromOffset(-4, -4) })
	corner(f, r + 4)
	stroke(f, 4, GOLD)
	local inner = new("Frame", { Name = "Inner", BackgroundTransparency = 1, Size = UDim2.new(1, -8, 1, -8), Position = UDim2.fromOffset(4, 4) }, f)
	corner(inner, r)
	stroke(inner, 1.5, NAVY)
	return f
end
local function button(parent, name, label, x, gold)
	local face = new("Frame", { Name = name, Position = UDim2.fromOffset(x, PH - 84), Size = UDim2.fromOffset(176, 60), BackgroundColor3 = gold and GOLD or GREY, ZIndex = 6 }, parent)
	corner(face, 30)
	stroke(face, 2, gold and GOLDD or GREYD)
	if gold then new("UIGradient", { Rotation = 90, Color = ColorSequence.new(GOLDL, GOLD) }, face) end
	local sc = new("UIScale", { Scale = 1 }, face) -- the press squish lives on the frame, never on the button
	new("TextLabel", { Name = "Label", BackgroundTransparency = 1, Size = UDim2.fromScale(1, 1), Font = FONT, Text = label, TextSize = 28,
		TextColor3 = gold and NAVY or SLATE, ZIndex = 7 }, face)
	local b = new("TextButton", { Name = "Hit", BackgroundTransparency = 1, Size = UDim2.fromScale(1, 1), Text = "", AutoButtonColor = false, ZIndex = 8 }, face)
	b.SelectionImageObject = focusRing(30)
	b.MouseButton1Down:Connect(function() if not reduced() then tween(sc, 0.08, { Scale = 0.93 }) end end)
	b.MouseButton1Up:Connect(function() tween(sc, 0.18, { Scale = 1 }, Enum.EasingStyle.Back) end)
	b.MouseLeave:Connect(function() tween(sc, 0.18, { Scale = 1 }, Enum.EasingStyle.Back) end)
	return b
end
local function build()
	if gui and gui.Parent then return end
	local pg = player:WaitForChild("PlayerGui")
	gui = new("ScreenGui", { Name = "SOPConfirmBuyGui", ResetOnSpawn = false, IgnoreGuiInset = true, ZIndexBehavior = Enum.ZIndexBehavior.Sibling,
		DisplayOrder = 320, Enabled = false }, pg) -- above the Shop (191) and its reward FX (300), below the pad hints (400)
	dim = new("TextButton", { Name = "Backdrop", Size = UDim2.fromScale(1, 1), BackgroundColor3 = INK, BackgroundTransparency = 1, Text = "",
		AutoButtonColor = false, Selectable = false, ZIndex = 1 }, gui) -- catches every tap behind the popup
	holder = new("Frame", { Name = "Holder", AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.fromOffset(PW, PH),
		BackgroundTransparency = 1, ZIndex = 2 }, gui)
	fit = new("UIScale", { Name = "Fit", Scale = 1 }, holder)
	pop = new("Frame", { Name = "Pop", Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1, ZIndex = 2 }, holder)
	local popScale = new("UIScale", { Name = "PopScale", Scale = 1 }, pop)
	local sh = new("Frame", { Name = "Shadow", Position = UDim2.fromOffset(0, 6), Size = UDim2.fromScale(1, 1), BackgroundColor3 = NAVY, BackgroundTransparency = 0.85, ZIndex = 2 }, pop)
	corner(sh, 28)
	local face = new("Frame", { Name = "Face", Size = UDim2.fromScale(1, 1), BackgroundColor3 = WHITE, ZIndex = 3 }, pop)
	corner(face, 28)
	stroke(face, 2, LINE)
	local tile = new("Frame", { Name = "ArtTile", Position = UDim2.fromOffset(24, 24), Size = UDim2.fromOffset(112, 112), BackgroundColor3 = AREA, ZIndex = 4 }, face)
	corner(tile, 22)
	stroke(tile, 1.5, LINE)
	art = new("ImageLabel", { Name = "Art", BackgroundTransparency = 1, AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5),
		Size = UDim2.fromScale(0.88, 0.88), ScaleType = Enum.ScaleType.Fit, ZIndex = 5 }, tile)
	new("TextLabel", { Name = "Ask", BackgroundTransparency = 1, Position = UDim2.fromOffset(152, 26), Size = UDim2.fromOffset(PW - 152 - 24, 26), Font = FONT,
		Text = "Buy this?", TextSize = 22, TextColor3 = SLATE, TextXAlignment = Enum.TextXAlignment.Left, ZIndex = 5 }, face)
	nameL = new("TextLabel", { Name = "ItemName", BackgroundTransparency = 1, Position = UDim2.fromOffset(152, 52), Size = UDim2.fromOffset(PW - 152 - 24, 40), Font = FONT,
		Text = "", TextSize = 32, TextColor3 = NAVY, TextXAlignment = Enum.TextXAlignment.Left, TextTruncate = Enum.TextTruncate.AtEnd, ZIndex = 5 }, face)
	new("UITextSizeConstraint", { MaxTextSize = 32, MinTextSize = 18 }, nameL)
	nameL.TextScaled = true
	local pill = new("Frame", { Name = "Price", Position = UDim2.fromOffset(152, 98), Size = UDim2.fromOffset(150, 40), BackgroundColor3 = AREA, ZIndex = 5 }, face)
	corner(pill, 20)
	stroke(pill, 1.5, LINE)
	new("ImageLabel", { Name = "Robux", BackgroundTransparency = 1, Position = UDim2.fromOffset(10, 6), Size = UDim2.fromOffset(28, 28), ScaleType = Enum.ScaleType.Fit,
		Image = ART.robux_dark or "", ZIndex = 6 }, pill)
	priceL = new("TextLabel", { Name = "Amount", BackgroundTransparency = 1, Position = UDim2.fromOffset(44, 0), Size = UDim2.new(1, -54, 1, 0), Font = FONT, Text = "",
		TextSize = 26, TextColor3 = NAVY, TextXAlignment = Enum.TextXAlignment.Left, ZIndex = 6 }, pill)
	cancelB = button(face, "Cancel", "Cancel", 24, false)
	buyB = button(face, "Buy", "Buy", PW - 24 - 176, true)
	buyB.NextSelectionLeft = cancelB
	cancelB.NextSelectionRight = buyB
	buyB.NextSelectionRight = buyB
	cancelB.NextSelectionLeft = cancelB
	buyB.NextSelectionUp = buyB buyB.NextSelectionDown = buyB cancelB.NextSelectionUp = cancelB cancelB.NextSelectionDown = cancelB
	gui:SetAttribute("Built", true)
end

local prevSel
local gen = 0
local function refit()
	if not holder then return end
	local f = 1
	if DP and DP.panelFactor then
		f = DP.panelFactor(PW + 24, PH + 24) -- includes the UI Size setting, clamped to the screen
	else
		local cam = workspace.CurrentCamera
		local vp = cam and cam.ViewportSize or Vector2.new(1280, 720)
		f = math.min(1, (vp.X - 24) / (PW + 24), (vp.Y - 24) / (PH + 24))
	end
	fit.Scale = math.max(0.3, f)
end
local function close(bought)
	if not gui or not gui.Enabled or onBuy == nil then return end
	pcall(function() CAS:UnbindAction("SOPConfirmBuyBack") end)
	gui:SetAttribute("SOPClosedAt", os.clock()) -- v952: DeviceLayout reads this so the same B press doesn't also close the menu under the popup
	local ps = pop:FindFirstChild("PopScale")
	gen += 1
	local my = gen
	onBuy = nil
	local function done()
		if my ~= gen then return end -- a newer popup opened meanwhile
		gui.Enabled = false
		if GuiService.SelectedObject and GuiService.SelectedObject:IsDescendantOf(gui) then
			pcall(function() GuiService.SelectedObject = (prevSel and prevSel.Parent) and prevSel or nil end)
		end
	end
	if reduced() or bought then done() return end
	tween(dim, 0.15, { BackgroundTransparency = 1 })
	tween(ps, 0.15, { Scale = 0.85 }, Enum.EasingStyle.Quad)
	task.delay(0.16, done)
end
local function open(item, kind, price, go)
	build()
	gen += 1
	onBuy = go
	busy = false
	local a = item.art and ART[item.art]
	art.Image = a or ""
	nameL.Text = itemName(item, kind)
	priceL.Text = Shop.format(price)
	refit()
	prevSel = GuiService.SelectedObject
	gui.Enabled = true
	local ps = pop:FindFirstChild("PopScale")
	if reduced() then
		dim.BackgroundTransparency = 0.55
		ps.Scale = 1
	else
		dim.BackgroundTransparency = 1
		tween(dim, 0.18, { BackgroundTransparency = 0.55 })
		ps.Scale = 0.6
		tween(ps, 0.28, { Scale = 1 }, Enum.EasingStyle.Back)
	end
	sfx("Click", 0.5)
	if (DP and DP.IsConsole) or UIS.GamepadEnabled then pcall(function() GuiService.SelectedObject = buyB end) end
	CAS:BindActionAtPriority("SOPConfirmBuyBack", function(_, st)
		if st == Enum.UserInputState.Begin then close(false) end
		return Enum.ContextActionResult.Sink
	end, false, Enum.ContextActionPriority.High.Value + 50, Enum.KeyCode.ButtonB)
end

build()
buyB.Activated:Connect(function()
	if busy or not onBuy then return end
	busy = true
	local go = onBuy
	close(true)
	go()
end)
cancelB.Activated:Connect(function() sfx("Click", 0.4) close(false) end)
dim.Activated:Connect(function() close(false) end)
if DP and DP.Changed then DP.Changed:Connect(function() if gui and gui.Enabled then refit() end end) end

-- ===== the wrap: one table entry on this client, original call kept intact =====
Shop.buy = function(item, ...)
	if not wantConfirm() then return origBuy(item, ...) end
	local kind, price = robuxItem(item)
	if not kind then return origBuy(item, ...) end -- cash buys and the Shop's own "no" answers: unchanged
	local args = table.pack(item, ...)
	open(item, kind, price, function()
		local ok, why = origBuy(table.unpack(args, 1, args.n))
		if not ok and why == "prompt_failed" then
			-- the Shop shows its own toast for this when called directly; here it was a deferred call, so say it once
			warn("[SOPConfirmBuy] purchase prompt failed: " .. tostring(why))
		end
	end)
	return true -- asked first; nothing bought yet (the Shop shows no error toast for a true)
end
print("[SOPConfirmBuy] ready")
