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
	{ name = "Kangaroo",         rarity = "COMMON",    desc = "Bounds across the gap to the pillar you look at and lands with a stomp that knocks everyone nearby away." },
	{ name = "Flash",            rarity = "COMMON",    desc = "Lightning-dashes across the gaps, shoving aside anyone in the way." },
	{ name = "Tank",             rarity = "COMMON",    desc = "Hold to aim a huge Belly Flop across the gap! Takes 50% less knockback." },
	{ name = "Swimmer",          rarity = "RARE",      desc = "Born in the deep. Survives 5 s in water, swims fast." },
	{ name = "Hot Potato",       rarity = "RARE",      desc = "Tick tock... pass the heat or get burned. Explosive chaos." },
	{ name = "Sloth",            rarity = "RARE",      desc = "Sleep 5 s, untouchable, then a giant YAWN shoves and slows everyone in front of you." },
	{ name = "Phantom",          rarity = "EPIC",      desc = "Phase Walk: go invisible and float across the gap, then BOO! everyone near you away." },
	{ name = "Web Shooter",      rarity = "EPIC",      desc = "Webs onto the pillar you look at and zips across the gap. Saves you when you fall." },
	{ name = "Builderman",       rarity = "EPIC",      desc = "Hammers a bridge across the gap to the pillar you look at. Catches you with a platform when you fall." },
	{ name = "Keyboard Warrior", rarity = "LEGENDARY", desc = "Fires a giant CAPS LOCK key at the enemy you aim at. Walks on keys across thin air." },
	{ name = "Phoenix",          rarity = "LEGENDARY", desc = "Dive-bombs pillars in a fireball. Rises from the ashes once each round." },
	{ name = "Judas",            rarity = "LEGENDARY", desc = "Steps out of the shadows behind anyone on the next pillar and backstabs them." },
	{ name = "Berserker",        rarity = "MYTHICAL",  desc = "A roaring brawler. Rage to charge through foes and slam them away." },
	{ name = "Infinity",         rarity = "MYTHICAL",  desc = "Boundless energy. Power that never runs out." },
	{ name = "Necromancer",      rarity = "MYTHICAL",  desc = "Raises skeletons that leap across the gaps to hunt your enemies." },
	{ name = "Seraph",           rarity = "CELESTIAL", desc = "Angelic radiance. The rarest blessing — blessed with divine power." },
	{ name = "Chronos",          rarity = "CELESTIAL", desc = "Master of time itself. Bends moments to his will." },
	{ name = "Genii Test",     rarity = "CELESTIAL", desc = "A Genii original. Test entry added from outside the studio, no kit logic behind it yet." },
	{ name = "Group Chat Genii",  rarity = "CELESTIAL", desc = "This is group chat Genii, and it works." },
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