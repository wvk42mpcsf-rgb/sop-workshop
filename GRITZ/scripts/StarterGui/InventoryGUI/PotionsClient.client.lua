-- READ-ONLY EXPORT of Survive On Pillars (SOP Test) live v564, 2026-10-30.
-- Instance: StarterGui.InventoryGUI.PotionsClient (LocalScript). Editing this file changes nothing in the game.
-- Owner names, user ids and redeem codes are redacted; everything else is the real source.

local Players = game:GetService("Players")
local RS = game:GetService("ReplicatedStorage")
local player = Players.LocalPlayer
local gui = script.Parent

local potionDefs = {
	CashPotion = {name="Cash Potion", desc="Instantly grants $500 cash.", icon="\240\159\146\176"},
	XPPotion = {name="XP Potion", desc="Instantly grants 300 Battle Pass XP.", icon="\226\154\161"},
	LuckPotion = {name="Luck Potion", desc="Next roll: guaranteed EPIC.", icon="\240\159\140\159"},
	MythicLuckPotion = {name="Mythic Potion", desc="Next roll: guaranteed MYTHICAL.", icon="\240\159\147\128"},
	CelestialPotion = {name="Celestial Potion", desc="Next roll: GUARANTEED CELESTIAL blessing.", icon="\240\159\145\188"},
}
local potionCounts = {}
local potionContainer = nil

local function waitForPotionContainer()
	-- v276: bounded. Nothing in the game builds "PotionsSection" any more (ItemsView owns the potions panel since v35 and
	-- InventoryUISetupLegacy is disabled), so this used to poll every 0.5 s for the whole session.
	local deadline = os.clock() + 60
	repeat
		potionContainer = gui:FindFirstChild("PotionsSection")
		if potionContainer then break end
		task.wait(0.5)
	until os.clock() >= deadline
end

local function refreshPotions()
	if not potionContainer then return end

	-- Clear existing cards (preserve empty label)
	for _, c in ipairs(potionContainer:GetChildren()) do
		if c:IsA("TextButton") or (c:IsA("Frame") and c.Name:sub(1,7) == "Potion_") then
			c:Destroy()
		end
	end

	local potionEmpty = potionContainer:FindFirstChild("PotionEmpty")
	local hasAny = false
	local order = {"CashPotion", "XPPotion", "LuckPotion", "MythicLuckPotion", "CelestialPotion"}
	for _, id in ipairs(order) do
		local count = potionCounts[id] or 0
		if count > 0 then
			hasAny = true
			local def = potionDefs[id]
			local card = Instance.new("Frame")
			card.Name = "Potion_" .. id
			card.Size = UDim2.new(0, 108, 0, 108)
			card.BackgroundColor3 = Color3.fromRGB(28, 26, 48)
			card.BorderSizePixel = 0
			card.ZIndex = 5
			card.Parent = potionContainer
			Instance.new("UICorner", card).CornerRadius = UDim.new(0, 10)
			local cs = Instance.new("UIStroke")
			cs.Color = Color3.fromRGB(140, 100, 220)
			cs.Thickness = 1.5
			cs.Parent = card

			local iconLabel = Instance.new("TextLabel")
			iconLabel.BackgroundTransparency = 1
			iconLabel.Position = UDim2.new(0, 4, 0, 4)
			iconLabel.Size = UDim2.new(0, 30, 0, 30)
			iconLabel.Font = Enum.Font.FredokaOne
			iconLabel.Text = def.icon
			iconLabel.TextSize = 22
			iconLabel.ZIndex = 6
			iconLabel.Parent = card

			local nameLabel = Instance.new("TextLabel")
			nameLabel.BackgroundTransparency = 1
			nameLabel.Position = UDim2.new(0, 4, 0, 34)
			nameLabel.Size = UDim2.new(1, -8, 0, 20)
			nameLabel.Font = Enum.Font.FredokaOne
			nameLabel.Text = def.name
			nameLabel.TextSize = 11
			nameLabel.TextColor3 = Color3.new(1,1,1)
			nameLabel.ZIndex = 6
			nameLabel.Parent = card

			local descLabel = Instance.new("TextLabel")
			descLabel.BackgroundTransparency = 1
			descLabel.Position = UDim2.new(0, 4, 0, 52)
			descLabel.Size = UDim2.new(1, -8, 0, 24)
			descLabel.Font = Enum.Font.FredokaOne
			descLabel.Text = def.desc
			descLabel.TextSize = 8
			descLabel.TextColor3 = Color3.fromRGB(180, 175, 205)
			descLabel.TextWrapped = true
			descLabel.ZIndex = 6
			descLabel.Parent = card

			local countLabel = Instance.new("TextLabel")
			countLabel.BackgroundTransparency = 1
			countLabel.Position = UDim2.new(0, 4, 0, 78)
			countLabel.Size = UDim2.new(0, 50, 0, 18)
			countLabel.Font = Enum.Font.FredokaOne
			countLabel.Text = "x" .. count
			countLabel.TextSize = 13
			countLabel.TextColor3 = Color3.fromRGB(255, 220, 100)
			countLabel.ZIndex = 6
			countLabel.Parent = card

			local useBtn = Instance.new("TextButton")
			useBtn.AnchorPoint = Vector2.new(1, 1)
			useBtn.Position = UDim2.new(1, -6, 1, -6)
			useBtn.Size = UDim2.new(0, 46, 0, 22)
			useBtn.BackgroundColor3 = Color3.fromRGB(60, 190, 90)
			useBtn.BorderSizePixel = 0
			useBtn.Text = "USE"
			useBtn.Font = Enum.Font.FredokaOne
			useBtn.TextSize = 12
			useBtn.TextColor3 = Color3.new(1,1,1)
			useBtn.ZIndex = 7
			useBtn.Parent = card
			Instance.new("UICorner", useBtn).CornerRadius = UDim.new(0, 6)

			useBtn.MouseButton1Click:Connect(function()
				local useEvent = RS:FindFirstChild("UsePotion")
				if useEvent then useEvent:FireServer(id) end
			end)
		end
	end
	if potionEmpty then potionEmpty.Visible = (not hasAny) end
end

task.spawn(function()
	waitForPotionContainer()
	-- v276: a PotionUpdate that arrived before the section existed was dropped (refreshPotions returned early); draw it now
	if potionContainer then refreshPotions() end
end)

local potionUpdateEvent = RS:WaitForChild("PotionUpdate", 5)
if potionUpdateEvent then
	potionUpdateEvent.OnClientEvent:Connect(function(data)
		if data == "LuckConsumed" then
			return
		end
		for _, potion in ipairs(data or {}) do
			potionCounts[potion.id] = potion.count
		end
		refreshPotions()
	end)
end
