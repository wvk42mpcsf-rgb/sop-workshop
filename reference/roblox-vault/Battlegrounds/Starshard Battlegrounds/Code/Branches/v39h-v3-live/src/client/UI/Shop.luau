--!strict
-- The Shop (R047): a plain menu that lists every item with what it does and its exact Robux price. It opens only
-- when the player clicks SHOP outside a fight, and closes itself if a fight starts. It never pops up on its own.
-- Buy sends a Net.ShopBuy intent; the server decides whether to show Roblox's purchase prompt (it refuses
-- placeholder ids, owned passes and mid-fight requests). Style picks send Net.SetCosmetic, also server-checked.
-- codex/ui-polish: inside the safe area, the close X is 46 x 46 (>= 44 px mid-pop), and the panel pops open with
-- UI/Polish.menu (snaps under Reduced Motion). graphics-r1 MUST FIX: the panel sizes to the safe area
-- (HudLayout.shopPanel) on every resize / rotation and the rows scroll, so the phone Shop no longer runs off-screen.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local HudLayout = require(ReplicatedStorage.Shared.Logic.HudLayout)
local Monetization = require(ReplicatedStorage.Shared.Data.Monetization)
local Net = require(script.Parent.Parent.Net)
local Polish = require(script.Parent.Polish)
local State = require(script.Parent.Parent.State)
local Theme = require(script.Parent.Theme)

local Shop = {}

local player = Players.LocalPlayer

local FREE_PHASE = 0 -- FighterState phase "Free"

local function inFight(): boolean
	local fighter = State.fighter:get()
	return fighter ~= nil and fighter.Phase ~= FREE_PHASE and fighter.Phase ~= 6
end

-- Called by the HUD's SHOP button (the only way in).
function Shop.request()
	if inFight() then
		State.notice:fire("Finish the fight first, then visit the Shop.")
		return
	end
	State.shopOpen:set(true)
end

local function choicesFor(slot: string): { string }
	return ((Monetization.Choices :: any)[slot] :: { string }?) or {}
end

function Shop.start()
	local gui = Instance.new("ScreenGui")
	gui.Name = "StarshardShop"
	gui.ResetOnSpawn = false
	gui.DisplayOrder = 9
	gui.Enabled = false
	gui.ScreenInsets = Enum.ScreenInsets.CoreUISafeInsets
	gui.Parent = player:WaitForChild("PlayerGui")

	local panel = Theme.panel({
		Size = UDim2.fromOffset(640, 500),
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.fromScale(0.5, 0.5),
	}, gui)
	panel.BackgroundTransparency = Theme.alpha.menuPanel -- R295: opaque, so nothing shows through the header

	-- codex/ui-overhaul-r1: flat restyle only (left-aligned header, row cards, 46 px style buttons). Same items,
	-- same exact prices, same server checks; no timers, rarity or "deal" wording.
	Theme.accentBar(panel, Theme.colors.accent)
	local title = Theme.text({
		Size = UDim2.new(1, -90, 0, 40),
		Position = UDim2.fromOffset(20, 12),
		Text = "SHOP",
		TextScaled = true,
		TextSize = Theme.textSizes.title,
		Font = Theme.fonts.display,
		TextXAlignment = Enum.TextXAlignment.Left,
	}, panel)
	local subtitle = Theme.text({
		Size = UDim2.new(1, -90, 0, 20),
		Position = UDim2.fromOffset(20, 50),
		TextTruncate = Enum.TextTruncate.AtEnd,
		Text = "Cosmetics only. Prices are in Robux. Nothing here changes combat.",
		TextSize = Theme.textSizes.small,
		TextColor3 = Theme.colors.textDim,
		TextXAlignment = Enum.TextXAlignment.Left,
	}, panel)
	local close = Theme.button({
		Size = UDim2.fromOffset(46, 46),
		AnchorPoint = Vector2.new(1, 0),
		Position = UDim2.new(1, -10, 0, 8),
		Text = "X",
	}, panel, "ghost")
	close.Activated:Connect(function()
		State.shopOpen:set(false)
	end)

	local list = Instance.new("ScrollingFrame")
	list.Name = "Rows"
	list.BackgroundTransparency = 1
	list.BorderSizePixel = 0
	list.Size = UDim2.new(1, -28, 1, -90)
	list.Position = UDim2.fromOffset(14, 80)
	list.CanvasSize = UDim2.new()
	list.AutomaticCanvasSize = Enum.AutomaticSize.Y
	list.ScrollingDirection = Enum.ScrollingDirection.Y
	list.ScrollBarThickness = 6
	list.ScrollBarImageColor3 = Theme.colors.textDim
	list.Parent = panel
	local listPad = Instance.new("UIPadding")
	listPad.PaddingLeft = UDim.new(0, 6)
	listPad.PaddingRight = UDim.new(0, 12) -- room for the scroll bar
	listPad.PaddingTop = UDim.new(0, 2)
	listPad.PaddingBottom = UDim.new(0, 8)
	listPad.Parent = list
	local layout = Instance.new("UIListLayout")
	layout.Padding = UDim.new(0, 8)
	layout.SortOrder = Enum.SortOrder.LayoutOrder
	layout.Parent = list

	-- Pass rows: name, what it does, exact price, and one clear button.
	type Row = { key: string, pass: Monetization.Pass, button: TextButton }
	local rows: { Row } = {}
	local keys: { string } = { "AuraPack", "EmotePack", "KoEffects", "Supporter" }
	type PassParts = { name: GuiObject, blurb: GuiObject, price: GuiObject, button: GuiObject, text: string }
	local passParts: { [Frame]: PassParts } = {}
	local chipW = HudLayout.PRICE_CHIP.w -- R307: the widest price chip, so every row's columns line up
	for _, key in keys do
		local pass = (Monetization.Passes :: any)[key] :: Monetization.Pass
		local row = Theme.frame({
			Size = UDim2.new(1, 0, 0, 54),
			LayoutOrder = pass.order,
			BackgroundTransparency = 0,
			BackgroundColor3 = Theme.colors.panelLight,
		}, list)
		Theme.corner(row, Theme.radius.md)
		local nameLabel = Theme.text({
			Size = UDim2.new(0.62, -10, 0, 24),
			Position = UDim2.fromOffset(10, 2),
			Text = pass.name,
			TextSize = Theme.textSizes.label,
			TextXAlignment = Enum.TextXAlignment.Left,
			Font = Theme.fonts.heading,
		}, row)
		local blurb = Theme.text({
			Size = UDim2.new(0.62, -10, 0, 28),
			Position = UDim2.fromOffset(10, 24),
			Text = pass.blurb,
			TextSize = 14,
			TextWrapped = true,
			TextXAlignment = Enum.TextXAlignment.Left,
			TextColor3 = Theme.colors.textDim,
		}, row)
		-- R307: long prices widen the chip, then step the text down (HudLayout.priceChip); never spills.
		local priceText = HudLayout.robuxText(pass.price)
		local chipPlan = HudLayout.priceChip(priceText)
		chipW = math.max(chipW, chipPlan.w)
		local price = Theme.chip({
			Size = UDim2.fromOffset(chipPlan.w, chipPlan.h),
			Position = UDim2.new(0.64, 0, 0, 10),
			Text = priceText,
			TextSize = chipPlan.textSize,
			TextScaled = true,
		}, row, Color3.fromRGB(60, 160, 90))
		local priceFit = Instance.new("UITextSizeConstraint")
		priceFit.MaxTextSize = chipPlan.textSize
		priceFit.MinTextSize = HudLayout.PRICE_CHIP.minSize
		priceFit.Parent = price
		local pricePad = Instance.new("UIPadding")
		pricePad.PaddingLeft = UDim.new(0, HudLayout.PRICE_CHIP.pad)
		pricePad.PaddingRight = UDim.new(0, HudLayout.PRICE_CHIP.pad)
		pricePad.Parent = price
		local button = Theme.button({
			-- R285: size and place come from HudLayout.shopPassRow (applyLayout); >= 44 px wide at every width.
			Size = UDim2.fromOffset(150, 46),
			AnchorPoint = Vector2.zero,
			Position = UDim2.fromOffset(0, 4),
			Text = "BUY",
			TextSize = 16,
			TextWrapped = true,
		}, row, "gold")
		local fit = Instance.new("UITextSizeConstraint")
		fit.MaxTextSize = 16
		fit.MinTextSize = 11
		fit.Parent = button
		button.TextScaled = true
		passParts[row] = { name = nameLabel, blurb = blurb, price = price, button = button, text = pass.blurb }
		button.Activated:Connect(function()
			if button.Text == "BUY" then
				Net.ShopBuy.Fire({ Kind = 0, Key = key })
			end
		end)
		table.insert(rows, { key = key, pass = pass, button = button })
	end

	-- Style pickers: the first choice is free; the rest need the pass named on the lock.
	type Picker = { slot: Monetization.CosmeticSlot, buttons: { [string]: TextButton } }
	local pickers: { Picker } = {}
	local function picker(slot: Monetization.CosmeticSlot, label: string, order: number)
		local frame = Theme.frame({
			Size = UDim2.fromScale(1, 0),
			AutomaticSize = Enum.AutomaticSize.Y,
			LayoutOrder = order,
		}, list)
		Theme.text({
			Size = UDim2.new(1, 0, 0, 20),
			Text = label,
			TextSize = 16,
			TextXAlignment = Enum.TextXAlignment.Left,
		}, frame)
		-- graphics-r1: the choices wrap onto more lines on narrow (phone) panels instead of running off the edge.
		local row = Theme.frame({
			Size = UDim2.fromScale(1, 0),
			AutomaticSize = Enum.AutomaticSize.Y,
			Position = UDim2.fromOffset(0, 22),
		}, frame)
		local rowLayout = Instance.new("UIGridLayout")
		-- r309-polish (R309 "Shop chip shows no press shrink"): 50 px tall, not 46. Inside the Shop's 0.96 menu
		-- pop a 46 px chip only had 0.16 px of room above MinTouch, so MotionPolicy.pressScale gave ~0.996 (no
		-- visible press). At 50 px it gets the full 0.94 squash and still stays >= 44 px pressed.
		local chip = HudLayout.SHOP_CHOICE
		local chipSize = Vector2.new(if slot == "Aura" then chip.auraW else chip.w, chip.h)
		rowLayout.CellSize = UDim2.fromOffset(chipSize.X, chipSize.Y)
		rowLayout.CellPadding = UDim2.fromOffset(6, 6)
		rowLayout.SortOrder = Enum.SortOrder.LayoutOrder
		rowLayout.Parent = row
		local rowFoot = Instance.new("UIPadding")
		rowFoot.PaddingBottom = UDim.new(0, 4)
		rowFoot.Parent = row
		local buttons: { [string]: TextButton } = {}
		local choices: { string } = choicesFor(slot)
		for index, choice in choices do
			local button = Theme.button({
				Size = UDim2.fromOffset(chipSize.X, chipSize.Y),
				LayoutOrder = index,
				Text = Monetization.ChoiceNames[choice] or choice,
				TextSize = 13,
			}, row, "ghost")
			button.Activated:Connect(function()
				Net.SetCosmetic.Fire({ Slot = slot, Choice = choice })
			end)
			buttons[choice] = button
		end
		table.insert(pickers, { slot = slot, buttons = buttons })
	end
	picker("Aura", "Surge aura style (Aura Pack)", 10)
	picker("KoEffect", "KO effect (KO Effects pass)", 11)

	local function refresh()
		local state = State.shop:get()
		local owned: { [string]: boolean } = {}
		for _, key in state.passes do
			owned[key] = true
		end
		for _, row in rows do
			if owned[row.key] then
				row.button.Text = "OWNED ✓"
				Theme.buttonStyle(row.button, "ghost")
			elseif row.pass.id <= 0 then
				row.button.Text = "NOT ON SALE YET"
				Theme.buttonStyle(row.button, "ghost")
			else
				row.button.Text = "BUY"
				Theme.buttonStyle(row.button, "gold")
			end
		end
		for _, p in pickers do
			local current = if p.slot == "Aura" then state.aura else state.koEffect
			local choices: { string } = choicesFor(p.slot)
			local pass = if p.slot == "Aura" then "AuraPack" else "KoEffects"
			for index, choice in choices do
				local button = p.buttons[choice]
				local locked = index > 1 and not owned[pass]
				local name = Monetization.ChoiceNames[choice] or choice
				button.Text = if locked then `🔒 {name}` elseif choice == current then `✓ {name}` else name
				Theme.buttonStyle(button, if choice == current then "gold" else "ghost")
			end
		end
	end

	State.shop:observe(function()
		refresh()
	end)
	-- Reflow to the real safe area (ScreenInsets) on open, resize and rotation.
	local function applyLayout()
		local screen = gui.AbsoluteSize
		if screen.X <= 0 or screen.Y <= 0 then
			return
		end
		local plan = HudLayout.shopPanel(screen.X, screen.Y)
		panel.AnchorPoint = Vector2.new(0.5, 0.5) -- the pop (UIScale) grows from the centre
		panel.Position = UDim2.fromOffset(plan.panel.x + plan.panel.w / 2, plan.panel.y + plan.panel.h / 2)
		panel.Size = UDim2.fromOffset(plan.panel.w, plan.panel.h)
		title.Position = UDim2.fromOffset(plan.title.x, plan.title.y)
		title.Size = UDim2.fromOffset(plan.title.w, plan.title.h)
		subtitle.Position = UDim2.fromOffset(plan.subtitle.x, plan.subtitle.y)
		subtitle.Size = UDim2.fromOffset(plan.subtitle.w, plan.subtitle.h)
		close.AnchorPoint = Vector2.zero
		close.Position = UDim2.fromOffset(plan.close.x, plan.close.y)
		list.Position = UDim2.fromOffset(plan.scroll.x, plan.scroll.y)
		list.Size = UDim2.fromOffset(plan.scroll.w, plan.scroll.h)
		-- R285: pass rows reflow (stack below 480 px) so BUY / OWNED / NOT ON SALE YET stay >= 44 px wide.
		-- r309-polish: one plan per row so a long blurb (Aura Pack at 360x719) gets every line it needs.
		local rowWidth = plan.scroll.w - (listPad.PaddingLeft.Offset + listPad.PaddingRight.Offset)
		local function put(obj: GuiObject, r: HudLayout.Rect)
			obj.AnchorPoint = Vector2.zero
			obj.Position = UDim2.fromOffset(r.x, r.y)
			obj.Size = UDim2.fromOffset(r.w, r.h)
		end
		for row, parts in passParts do
			local rowPlan = HudLayout.shopPassRow(rowWidth, chipW, parts.text)
			row.Size = UDim2.new(1, 0, 0, rowPlan.h)
			put(parts.name, rowPlan.name)
			put(parts.blurb, rowPlan.blurb)
			put(parts.price, rowPlan.price)
			put(parts.button, rowPlan.button)
		end
	end
	gui:GetPropertyChangedSignal("AbsoluteSize"):Connect(applyLayout)
	applyLayout()

	local setPanelOpen = Polish.menu(panel)
	State.shopOpen:observe(function(open)
		gui.Enabled = open
		setPanelOpen(open)
		if open then
			applyLayout()
			refresh()
		end
	end)
	-- Never stays open into a fight.
	State.fighter:observe(function()
		if State.shopOpen:get() and inFight() then
			State.shopOpen:set(false)
		end
	end)
end

return Shop
