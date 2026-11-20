-- BlessingCatalog — single source of truth for every blessing (name, rarity, desc).
-- Used by the Index (collection screen) and milestone rewards. Keep in sync with
-- ServerScriptService.KitHandler.KIT_POOL.

local BlessingCatalog = {}

BlessingCatalog.RarityOrder = { "COMMON", "RARE", "EPIC", "LEGENDARY", "MYTHICAL", "CELESTIAL" }

BlessingCatalog.RarityColors = {
	COMMON    = Color3.fromRGB(120, 230, 95),
	RARE      = Color3.fromRGB(70, 160, 255),
	EPIC      = Color3.fromRGB(170, 85, 255),
	LEGENDARY = Color3.fromRGB(255, 200, 50),
	MYTHICAL  = Color3.fromRGB(235, 45, 45),
	CELESTIAL = Color3.fromRGB(255, 230, 140),
}

BlessingCatalog.RarityRank = {
	COMMON = 1, RARE = 2, EPIC = 3, LEGENDARY = 4, MYTHICAL = 5, CELESTIAL = 6,
}

-- Every rollable blessing (Default is NOT rollable so it is excluded).
BlessingCatalog.List = {
	{ name = "Kangaroo",         rarity = "COMMON",    desc = "Jump super high and stomp where you land" },
	{ name = "Flash",            rarity = "COMMON",    desc = "Dash across gaps in a flash" },
	{ name = "Tank",             rarity = "COMMON",    desc = "Belly flop across the gap and knock players back" },
	{ name = "Swimmer",          rarity = "RARE",      desc = "Survive in water and dash out to a pillar" },
	{ name = "Hot Potato",       rarity = "RARE",      desc = "Throw a ticking bomb at a nearby player" },
	{ name = "Sloth",            rarity = "RARE",      desc = "Fall asleep and nothing can touch you" },
	{ name = "Phantom",          rarity = "EPIC",      desc = "Vanish for 6 s: 1.5x speed, jump and push" },
	{ name = "Web Shooter",      rarity = "EPIC",      desc = "Swing across gaps on webs" },
	{ name = "Builderman",       rarity = "EPIC",      desc = "Build a bridge to the pillar you look at" },
	{ name = "Keyboard Warrior", rarity = "LEGENDARY", desc = "Key caps catch you when you fall" },
	{ name = "Phoenix",          rarity = "LEGENDARY", desc = "Fireball dive to a pillar, revive once a round" },
	{ name = "Judas",            rarity = "LEGENDARY", desc = "Throw a coin that never misses, then teleport behind" },
	{ name = "Berserker",        rarity = "MYTHICAL",  desc = "Rage for 10 s: 3x speed and jump" },
	{ name = "Infinity",         rarity = "MYTHICAL",  desc = "Hover and fire a charged knockback orb" },
	{ name = "Necromancer",      rarity = "MYTHICAL",  desc = "Raise sword skeletons that hunt your enemies" },
	{ name = "Seraph",           rarity = "CELESTIAL", desc = "Soar up, fly freely, then float down" },
	{ name = "Chronos",          rarity = "CELESTIAL", desc = "Freeze time for everyone else for 7 s" },
}

BlessingCatalog.Total = #BlessingCatalog.List

-- Milestone rewards: claimable when the player owns >= count unique blessings.
BlessingCatalog.Milestones = {
	{ count = 6,  reward = "coins", amount = 1000,  label = "1,000 Coins" },
	{ count = 10, reward = "rolls", amount = 10,    label = "10 Rolls" },
	{ count = 14, reward = "coins", amount = 5000,  label = "5,000 Coins" },
	{ count = 17, reward = "coins", amount = 15000, label = "15,000 Coins" },
}

local byName = {}
for _, b in ipairs(BlessingCatalog.List) do
	byName[b.name] = b
end

function BlessingCatalog.get(name)
	return byName[name]
end

function BlessingCatalog.color(rarity)
	return BlessingCatalog.RarityColors[rarity] or BlessingCatalog.RarityColors.COMMON
end

function BlessingCatalog.percentOwned(ownedSet)
	local n = 0
	for _, b in ipairs(BlessingCatalog.List) do
		if ownedSet[b.name] then n += 1 end
	end
	return n, BlessingCatalog.Total
end

return BlessingCatalog