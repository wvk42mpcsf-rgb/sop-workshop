-- BalanceNov10Config (ReplicatedStorage, ModuleScript) - assistant, Nov 10 2026. the owner 2:28 PM: "better balance the blessings, the higher
-- rarity the better but they should all still be good + don't change anything abt the ability itself ... js pure stats and cooldown"
-- + "adjust all that so it fits the % knockback modifier now". ONE table with every number this pass changed: the v999 value (old)
-- and the new value. Nothing here changes how a blessing works, looks or is controlled - only pushes, % added, cooldowns,
-- durations and ranges. The numbers are applied at run time by ServerScriptService.SOPBalanceNov10Server (server tables) and
-- StarterPlayerScripts.SOPBalanceNov10Client (the client's copy of the shared tables, for the Blessings panel cooldown chip and
-- Seraph's / Infinity's own client numbers).
-- SWITCH: ReplicatedStorage.BalanceNov10 (BoolValue). true = the new numbers; false = exactly the v999 numbers, instantly, no publish.
-- % added per push = CombatUtil.dmgGain(push) = round(4 + push x 0.14), 3..20 (the damage % curve, unchanged).
-- Targets: "KA" = ReplicatedStorage.KitAbilities (server + client), "CU" = ServerScriptService.CombatUtil, "G:<name>" = the blessing
-- server's own _G handle (its live CFG table), "INF" = ReplicatedStorage.InfinitySingularityConfig (server + client),
-- "SER" = ReplicatedStorage.SeraphFlightCore (server + client). path = keys inside the target. Docs: files/game/BALANCE_NOV10.md.
local C = {}
C.SWITCH = "BalanceNov10"
C.entries = {
	-- ===== COMMON =====
	{ b = "Kangaroo", what = "cooldown", t = "KA", path = { "Kangaroo", "cooldown" }, old = 10, new = 9 },
	{ b = "Kangaroo", what = "cooldown (server)", t = "G:SOPKangaroo", path = { "CFG", "COOLDOWN" }, old = 10, new = 9 },
	{ b = "Kangaroo", what = "landing stomp push (+10% -> +11%)", t = "G:SOPKangaroo", path = { "CFG", "BUMP_POWER" }, old = 46, new = 50 },
	{ b = "Kangaroo", what = "landing stomp radius", t = "G:SOPKangaroo", path = { "CFG", "BUMP_R" }, old = 9, new = 10 },
	{ b = "Tank", what = "cooldown", t = "KA", path = { "Tank", "cooldown" }, old = 12, new = 13 },
	{ b = "Tank", what = "belly flop push (+12% -> +13%)", t = "KA", path = { "Tank", "power" }, old = 56, new = 62 },
	-- Flash: unchanged (dash 52, cooldown 10)
	-- ===== RARE =====
	{ b = "Swimmer", what = "water dash cooldown", t = "KA", path = { "Swimmer", "cooldown" }, old = 24, new = 20 },
	{ b = "Swimmer", what = "water dash cooldown (server)", t = "G:SOPSwimmerDash", path = { "CFG", "COOLDOWN" }, old = 24, new = 20 },
	{ b = "Hot Potato", what = "cooldown", t = "KA", path = { "Hot Potato", "cooldown" }, old = 16, new = 15 },
	{ b = "Hot Potato", what = "cooldown (server)", t = "G:SOPHotPotato", path = { "CFG", "COOLDOWN" }, old = 16, new = 15 },
	{ b = "Hot Potato", what = "splash push (+10% -> +11%)", t = "G:SOPHotPotato", path = { "CFG", "SPLASH_POWER" }, old = 46, new = 48 },
	{ b = "Sloth", what = "cooldown", t = "KA", path = { "Sloth", "cooldown" }, old = 15, new = 11 },
	-- ===== EPIC =====
	{ b = "Phantom", what = "cooldown", t = "KA", path = { "Phantom", "cooldown" }, old = 16, new = 12 },
	{ b = "Phantom", what = "cooldown (server)", t = "G:SOPPhantom", path = { "CFG", "COOLDOWN" }, old = 16, new = 12 },
	{ b = "Builderman", what = "cooldown", t = "KA", path = { "Builderman", "cooldown" }, old = 12, new = 10 },
	{ b = "Builderman", what = "cooldown (server)", t = "G:SOPBuilderman", path = { "CFG", "COOLDOWN" }, old = 12, new = 10 },
	{ b = "Builderman", what = "bridge lasts (s)", t = "G:SOPBuilderman", path = { "CFG", "LIFE" }, old = 7, new = 8 },
	-- Web Shooter: unchanged (web regrow 6 s)
	-- ===== LEGENDARY =====
	{ b = "Phoenix", what = "cooldown", t = "KA", path = { "Phoenix", "cooldown" }, old = 16, new = 18 },
	{ b = "Phoenix", what = "cooldown (server)", t = "G:SOPPhoenix", path = { "CFG", "COOLDOWN" }, old = 16, new = 18 },
	{ b = "Phoenix", what = "dive blast push (+12% -> +11%)", t = "G:SOPPhoenix", path = { "CFG", "POWER" }, old = 54, new = 50 },
	{ b = "Phoenix", what = "egg rebirth blast push (+12% -> +11%)", t = "G:SOPPhoenix", path = { "CFG", "REBIRTH_POWER" }, old = 58, new = 52 },
	{ b = "Judas", what = "backstab adds % (no push)", t = "G:SOPJudas", path = { "CFG", "STAB_PCT" }, old = 0, new = 10 },
	-- Keyboard Warrior: unchanged (key caps 4 s, refill 2 s after empty)
	-- ===== MYTHICAL =====
	{ b = "Berserker", what = "cooldown from the press", t = "KA", path = { "Berserker", "cooldown" }, old = 30, new = 24 },
	{ b = "Berserker", what = "cooldown from the press (server)", t = "G:SOPBerserkerRage", path = { "CFG", "COOLDOWN" }, old = 30, new = 24 },
	{ b = "Berserker", what = "knockback taken while raging", t = "KA", path = { "Berserker", "knockTaken" }, old = 0.5, new = 0.4 },
	{ b = "Berserker", what = "knockback taken while raging (server)", t = "G:SOPBerserkerRage", path = { "CFG", "KNOCK_TAKEN" }, old = 0.5, new = 0.4 },
	{ b = "Berserker", what = "knockback taken while raging (CombatUtil)", t = "CU", path = { "BERSERKER_KNOCKBACK" }, old = 0.5, new = 0.4 },
	{ b = "Infinity", what = "cooldown after a shot", t = "INF", path = { "COOLDOWN" }, old = 18, new = 13 },
	{ b = "Infinity", what = "cooldown (Blessings panel)", t = "KA", path = { "Infinity", "cooldown" }, old = 18, new = 13 },
	{ b = "Infinity", what = "interrupted cooldown", t = "INF", path = { "INTERRUPT_COOLDOWN" }, old = 4, new = 3 },
	{ b = "Infinity", what = "full orb knockback studs (+17% -> +19%)", t = "INF", path = { "FULL", "knock" }, old = 30, new = 36 },
	{ b = "Infinity", what = "knockback cap studs", t = "INF", path = { "MAX_KNOCK" }, old = 30, new = 36 },
	{ b = "Infinity", what = "tap orb knockback studs", t = "INF", path = { "TAP", "knock" }, old = 6, new = 8 },
	{ b = "Necromancer", what = "cooldown between raises", t = "KA", path = { "Necromancer", "cooldown" }, old = 15, new = 14 },
	{ b = "Necromancer", what = "skeleton lifetime (s)", t = "G:SOPNecro", path = { "V2", "LIFE" }, old = 40, new = 45 },
	{ b = "Necromancer", what = "sword swing push (+10%)", t = "G:SOPNecro", path = { "V2", "SWING_POWER" }, old = 42, new = 44 },
	{ b = "Necromancer", what = "bone leap push (+10%)", t = "G:SOPNecro", path = { "V2", "LEAP_POWER" }, old = 44, new = 46 },
	-- ===== CELESTIAL =====
	{ b = "Seraph", what = "flight meter refill per s", t = "SER", path = { "REFILL_RATE" }, old = 0.75, new = 0.65 },
	{ b = "Seraph", what = "take off again after a hit (s)", t = "SER", path = { "HIT_LOCK" }, old = 1, new = 1.5 },
	-- Chronos: unchanged (freeze 7 s, 25 s after it ends = 32 s between casts)
}
-- which side applies which target
C.SERVER = { KA = true, CU = true, INF = true, SER = true, G = true }
C.CLIENT = { KA = true, INF = true, SER = true }
return C
