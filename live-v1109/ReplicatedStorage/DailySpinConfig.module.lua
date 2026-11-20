-- DailySpinConfig (assistant, Nov 6 2026, SOP Test): the DAILY FREE SPIN wheel's tuning table. Edit freely.
-- v2 (Nov 6, owner: "a rainbow one with a mythical blessing + another color for potion ... get creative"):
--   6 slices, each its own colour; the rainbow MYTHICAL slice; a purple potion slice; a 7-day streak with a bonus spin.
-- Slices in wheel order: slice 1 starts at the top and they go clockwise.
--   kind    = "coins"  (paid through ServerUtil:addCoins, the DailyRewardManager path)
--             "rolls"  (added to the Rolls attribute, the InviteRewards path; DataManager saves it)
--             "potion" (PotionManager's own AddPotion hook; potion = the potion id; DataManager saves Potion_<id>)
--             "mythic" (one Mythical blessing the player does NOT own yet, added through InventoryManager:addKit and
--                       equipped if it beats the equipped one, like a roll; owns them all -> FallbackRolls rolls instead)
--             "blessing" (one NAMED blessing - blessing = the kit id, e.g. "Judas"; auto-equipped only when it beats
--                       the equipped kit's BlessingRank. Owns it already -> no duplicate grant, same as KitHandler's
--                       roll system rule for owned blessings)
--   amount  = how many;  weight = chance in percent (chance = weight / sum of weights; the wheel shows it as %)
--   tag     = small extra line on the slice;  label = text on the result card
--   icon    = the slice's picture as an image id ("rbxassetid://123..."); while it is rbxassetid://0 the slice shows `emoji`
--    short = the text on the slice
--   color   = slice gradient { outer, middle, inner } (a single Color3 works too);  rainbow = true draws the animated rainbow slice
-- The server picks the slice; the client only animates to it.
local Config = {}

Config.CooldownSeconds = 24 * 60 * 60 -- one free spin per rolling 24 h, per player
Config.DataStoreName = "SOP_DailySpin_v1" -- record { last = os.time(), streak = 0..7, bonus = bonus spins waiting }
Config.SpinSeconds = 4.5 -- main spin length on the client (near-misses add a slow creep on top)

-- streak: a spin within StreakGraceSeconds of the previous one counts as the next day; StreakDays in a row = +1 bonus spin
Config.StreakDays = 7
Config.StreakGraceSeconds = 48 * 60 * 60
Config.StreakBonusSpins = 1

-- the Mythical blessings the rainbow slice can give (the MYTHICAL tier of KitHandler's roll pool)
Config.MythicalBlessings = { "Berserker", "Infinity", "Necromancer" }
Config.FallbackRolls = 10 -- rainbow prize for a player who already owns every Mythical
-- blessing tiers, so the rainbow prize is only auto-equipped when it beats what the player has on (KitHandler's rule)
Config.BlessingRank = {
	Kangaroo = 1, Flash = 1, Tank = 1, Swimmer = 2, ["Hot Potato"] = 2, Sloth = 2, Phantom = 3, ["Web Shooter"] = 3,
	Builderman = 3, ["Keyboard Warrior"] = 4, Phoenix = 4, Judas = 4, Berserker = 5, Infinity = 5, Necromancer = 5,
	Seraph = 6, Chronos = 6,
}

-- slice colours = the Shop's 3-stop card gradients (ReplicatedStorage.ShopStyle.PAL): outer rim -> middle -> hub
local function pal(a, b, c) return { Color3.fromHex(a), Color3.fromHex(b), Color3.fromHex(c) } end
local GOLD = pal("FFD43B", "FFAE1F", "FF8A0A")
local BLUE = pal("8FD3FF", "4FAAF8", "3386D3")
local ORANGE = pal("FFC56B", "FF9A2E", "F0700F")
local PURPLE = pal("D98CFF", "A95CF5", "8240E8")
local TEAL = pal("7FF0E0", "2FD4C0", "16A99A")

-- v3 (Nov 6, owner: "one should be a celestial potion 1% while one should be Judas mythic and rest are either
--   potions cash or rolls ... maybe like 4% for Judas"): 7 slices. The CELESTIAL potion keeps the game's own
--   Potions-panel art; the JUDAS slice is a fixed LEGENDARY blessing (its BlessingCatalog rarity stays LEGENDARY)
--   with the game's own Judas art; LegendaryPotion 8% -> 4% to make room. Weights still total 100.
-- wheel order matches the owner-approved p34/v5 preview: CELESTIAL at the top-right of the pointer,
-- JUDAS at the top-left (the two rare slices flank the pointer), commons fill the rest clockwise.
Config.Rewards = {
	{ kind = "potion", amount = 1,   weight = 1,  label = "Celestial Potion", icon = "rbxassetid://112330622088522", emoji = "✨", short = "CELESTIAL", tag = "CELESTIAL",
		potion = "CelestialPotion", color = pal("85C9FF", "67BBFF", "5BA5E0") },
	{ kind = "coins",  amount = 100, weight = 30, label = "100 Coins",  icon = "rbxassetid://0", emoji = "💰", short = "100",      color = GOLD },
	{ kind = "rolls",  amount = 1,   weight = 28, label = "1 Roll",     icon = "rbxassetid://0", emoji = "🎲", short = "1 ROLL",   color = BLUE },
	{ kind = "coins",  amount = 250, weight = 20, label = "250 Coins",  icon = "rbxassetid://0", emoji = "💰", short = "250",      color = ORANGE },
	{ kind = "potion", amount = 1,   weight = 4,  label = "Legendary Potion", icon = "rbxassetid://0", emoji = "🧪", short = "POTION", tag = "LEGENDARY",
		potion = "LegendaryLuckPotion", color = PURPLE },
	{ kind = "rolls",  amount = 3,   weight = 13, label = "3 Rolls",    icon = "rbxassetid://0", emoji = "🎲", short = "3 ROLLS",  color = TEAL },
	{ kind = "blessing", amount = 1, weight = 4,  label = "Judas Blessing", icon = "rbxassetid://135712896651908", emoji = "🪙", short = "JUDAS", tag = "LEGENDARY",
		blessing = "Judas", color = pal("FFA3D2", "FF6FB5", "E2408F") },
}

-- optional pictures for the wheel itself (rbxassetid://0 = the code-built look)
Config.RimImage = "rbxassetid://0" -- drawn over the rim ring
Config.HubImage = "rbxassetid://0" -- drawn on the centre SPIN! hub

return Config
