local ShopCatalog = {}

-- All prices are in Coins (in-game currency).
-- type: "pass" = permanent upgrade, "rolls" = instant roll grant, "coins" = instant coin grant
ShopCatalog.Items = {
	VIPPass = {name="VIP Pass", price=1000, type="pass", pass="VIPPass", description="Permanent +50% Coins from round wins and eliminations.", emoji="👑"},
	DoubleCoins = {name="2X Coins", price=800, type="pass", pass="DoubleCoins", description="Permanently double all coin earnings.", emoji="💰"},
	SuperLuck = {name="Super Luck", price=1200, type="pass", pass="SuperLuck", description="Permanent +50% Mythic & Celestial roll chance.", emoji="🍀"},
	FastRoll = {name="Fast Roll", price=900, type="pass", pass="FastRoll", description="Unlock FAST ROLL and AUTO ROLL on the rolling screen.", emoji="⚡"},
	-- Nov 4 2026 repricing (matches the shop UI): 25 = 500, 100 = 1,500, 250 = 3,000; custom amounts via RollsCustom.
	Rolls25 = {name="25 Rolls", price=500, type="rolls", amount=25, description="Instantly adds 25 rolls.", emoji="🎲"},
	Rolls100 = {name="100 Rolls", price=1500, type="rolls", amount=100, description="Instantly adds 100 rolls.", emoji="✨"},
	Rolls250 = {name="250 Rolls", price=3000, type="rolls", amount=250, description="Instantly adds 250 rolls.", emoji="🌟"},
	-- NOTE: cash packs are ROBUX-ONLY (see ReplicatedStorage.ShopProducts -> cash packs use PromptProductPurchase).
	-- Do NOT add "coins" type items here, or players could buy coins with coins (infinite money).
}

function ShopCatalog:getItem(id)
	return self.Items[id]
end

return ShopCatalog
