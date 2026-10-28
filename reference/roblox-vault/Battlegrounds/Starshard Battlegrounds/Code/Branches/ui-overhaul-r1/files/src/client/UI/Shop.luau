--!strict
-- The Shop (R047): a plain menu that lists every item with what it does and its exact Robux price. It opens only
-- when the player clicks SHOP outside a fight, and closes itself if a fight starts. It never pops up on its own.
-- Buy sends a Net.ShopBuy intent; the server decides whether to show Roblox's purchase prompt (it refuses
-- placeholder ids, owned passes and mid-fight requests). Style picks send Net.SetCosmetic, also server-checked.
-- codex/ui-polish: inside the safe area, the close X is 46 x 46 (>= 44 px mid-pop), and the panel pops open with
-- UI/Polish.menu (snaps under Reduced Motion). The full phone layout for the Shop is deferred (see BRANCH.md).
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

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
	local size = Instance.new("UISizeConstraint")
	size.MaxSize = Vector2.new(640, 500)
	size.Parent = panel
	local scale = Instance.new("UIAspectRatioConstraint")
	scale.AspectRatio = 640 / 500
	scale.Parent = panel

	-- codex/ui-overhaul-r1: flat restyle only (left-aligned header, row cards, 46 px style buttons). Same items,
	-- same exact prices, same server checks; no timers, rarity or "deal" wording.
	Theme.accentBar(panel, Theme.colors.accent)
	Theme.text({
		Size = UDim2.new(1, -90, 0, 40),
		Position = UDim2.fromOffset(20, 12),
		Text = "SHOP",
		TextSize = Theme.textSizes.title,
		Font = Theme.fonts.display,
		TextXAlignment = Enum.TextXAlignment.Left,
	}, panel)
	Theme.text({
		Size = UDim2.new(1, -90, 0, 20),
		Position = UDim2.fromOffset(20, 50),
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

	local list = Theme.frame({ Size = UDim2.new(1, -40, 1, -90), Position = UDim2.fromOffset(20, 80) }, panel)
	local layout = Instance.new("UIListLayout")
	layout.Padding = UDim.new(0, 8)
	layout.SortOrder = Enum.SortOrder.LayoutOrder
	layout.Parent = list

	-- Pass rows: name, what it does, exact price, and one clear button.
	type Row = { key: string, pass: Monetization.Pass, button: TextButton }
	local rows: { Row } = {}
	local keys: { string } = { "AuraPack", "EmotePack", "KoEffects", "Supporter" }
	for _, key in keys do
		local pass = (Monetization.Passes :: any)[key] :: Monetization.Pass
		local row = Theme.frame({
			Size = UDim2.new(1, 0, 0, 54),
			LayoutOrder = pass.order,
			BackgroundTransparency = 0,
			BackgroundColor3 = Theme.colors.panelLight,
		}, list)
		Theme.corner(row, Theme.radius.md)
		Theme.text({
			Size = UDim2.new(0.62, -10, 0, 24),
			Position = UDim2.fromOffset(10, 2),
			Text = pass.name,
			TextSize = Theme.textSizes.label,
			TextXAlignment = Enum.TextXAlignment.Left,
			Font = Theme.fonts.heading,
		}, row)
		Theme.text({
			Size = UDim2.new(0.62, -10, 0, 28),
			Position = UDim2.fromOffset(10, 24),
			Text = pass.blurb,
			TextSize = 14,
			TextWrapped = true,
			TextXAlignment = Enum.TextXAlignment.Left,
			TextColor3 = Theme.colors.textDim,
		}, row)
		Theme.chip({
			Size = UDim2.fromOffset(84, 34),
			Position = UDim2.new(0.64, 0, 0, 10),
			Text = `R$ {pass.price}`,
			TextSize = 18,
		}, row, Color3.fromRGB(60, 160, 90))
		local button = Theme.button({
			-- R-review should-fix: 46 px tall (was 40), the menu target floor; centred in the 54 px row.
			Size = UDim2.new(0.36, -100, 0, 46),
			AnchorPoint = Vector2.new(1, 0),
			Position = UDim2.new(1, 0, 0, 4),
			Text = "BUY",
			TextSize = 16,
		}, row, "gold")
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
		local frame = Theme.frame({ Size = UDim2.new(1, 0, 0, 70), LayoutOrder = order }, list)
		Theme.text({
			Size = UDim2.new(1, 0, 0, 20),
			Text = label,
			TextSize = 16,
			TextXAlignment = Enum.TextXAlignment.Left,
		}, frame)
		local row = Theme.frame({ Size = UDim2.new(1, 0, 0, 46), Position = UDim2.fromOffset(0, 22) }, frame)
		local rowLayout = Instance.new("UIListLayout")
		rowLayout.FillDirection = Enum.FillDirection.Horizontal
		rowLayout.Padding = UDim.new(0, 6)
		rowLayout.Parent = row
		local buttons: { [string]: TextButton } = {}
		local choices: { string } = choicesFor(slot)
		for index, choice in choices do
			local button = Theme.button({
				Size = UDim2.fromOffset(if slot == "Aura" then 92 else 130, 46),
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
	local setPanelOpen = Polish.menu(panel)
	State.shopOpen:observe(function(open)
		gui.Enabled = open
		setPanelOpen(open)
		if open then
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
