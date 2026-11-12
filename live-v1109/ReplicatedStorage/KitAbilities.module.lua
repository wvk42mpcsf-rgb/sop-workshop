--[[
	KitAbilities — data for each kit's signature ability (shared client + server).
	The server holds the actual activation logic (KitAbilityHandler); this is just the data
	so the client can show the right icon and cooldown.
	Press Q (or tap the ability button) to use your current kit's ability.
--]]
local KitAbilities = {
	-- movement
	-- SOP nextpass (Oct 23 2026, task 1bcaddee): Kangaroo Bound = ServerScriptService.KangarooServer (the old straight-up Super Jump no longer runs)
	Kangaroo = { name = "Super Jump", emoji = "🦘", cooldown = 10, kind = "bound", jumpVelocity = 121, airSpeedMult = 1.5, desc = "Jump super high and stomp where you land" }, -- Nov 10 2026 (task 97204762, the owner 8:27 AM "just a short super high jump ... super simple"): Kangaroo Bound (aimed leap) -> plain Super Jump (KangarooServer; switch RS.KangarooSuperJump)
	-- SOP nextpass (Oct 23 2026): Lightning Dash = ServerScriptService.FlashServer
	Flash    = { name = "Lightning Dash", emoji = "⚡", cooldown = 10, kind = "lightningdash", distance = 52, speed = 120, desc = "Dash across gaps in a flash" }, -- Nov 9 2026 balance pass (task 98ea3ba3, the owner 1:21 PM "rework cooldowns + balancing"): cooldown 16 -> 10 (the dash is all she has) -- v918 (the owner Nov 9 12:44 PM: "it's just a dash no cloak", a lil more than 1 pillar gap, no speed after; was v527 Lightning Cloak: invisible 5 s + 1.5x speed)
	Berserker= { name = "Rage",       emoji = "😡", cooldown = 30, kind = "rage", duration = 10, speedMult = 3, jumpMult = 3, knockTaken = 0.5, radius = 11, desc = "Rage for 10 s: 3x speed and jump" }, -- v527 (the owner Oct 27 10:38 PM spec; was roar+leap+slam, 18 s / 4 s); all logic in BerserkerRageServer

	-- evasion / recovery
	-- task 4bf8c332 (Oct 23 2026): Phase Walk = ServerScriptService.PhantomServer (invisible + weightless 4 s, drift across the gap, BOO! on exit); kind "phasewalk" has no KitAbilityHandler entry
	Phantom  = { name = "Vanish", emoji = "👻", cooldown = 16, kind = "phasewalk", duration = 6, boostMult = 1.5, desc = "Vanish for 6 s: 1.5x speed, jump and push" }, -- Nov 10 2026 (task 97204762, the owner 8:27 AM): while invisible her walk speed, jump and the knockback she deals are 1.5x (PhantomServer + ItemHandler.push; switch RS.PhantomBoost); old name "Phase Walk" -> -- Nov 9 2026 balance pass (task 98ea3ba3, the owner 1:21 PM "rework cooldowns + balancing"): invisible 4 -> 6 s; -- Nov 9 2026 (task 62f92cb9, the owner 1:21 PM "js be invisible nun else"): invisibility ONLY now (no float, speed, immunity or BOO)
	Seraph   = { name = "Angel Flight", emoji = "🪽", cooldown = 12, kind = "glide", duration = 5, meter = 6, desc = "Soar up, fly freely, then float down" }, -- Nov 10 2026 (task deafae32, the owner 10:34 AM): flight v2 (RS.SeraphV2) = passive glide + Q/Y/button flight on a 6 s meter (SeraphFlightCore); cooldown/duration/kind below only apply with the switch off (old 5 s glide) -- -- Nov 9 2026 balance pass (task 98ea3ba3, the owner 1:21 PM "rework cooldowns + balancing"): cooldown 15 -> 12, glide 4 -> 5 s
	-- SOP nextpass (Oct 23 2026, task 1bcaddee): Bridge Builder = ServerScriptService.BuildermanServer (the old 4 s shield no longer runs)
	Builderman = { name = "Bridge Builder", emoji = "🔨", cooldown = 12, kind = "bridge", desc = "Build a bridge to the pillar you look at" }, -- Nov 9 2026 balance pass (task 98ea3ba3, the owner 1:21 PM "rework cooldowns + balancing"): cooldown 16 -> 12

	-- offensive
	Tank        = { name = "Belly Flop", emoji = "💥", cooldown = 12, kind = "bellyflop", radius = 10, power = 56, range = 100, desc = "Belly flop across the gap and knock players back" }, -- Nov 9 2026 balance pass (task 98ea3ba3, the owner 1:21 PM "rework cooldowns + balancing"): cooldown 16 -> 12 -- task 4bf8c332 (Oct 23 2026): reach 28 -> 100 + pillar snap; SOP v350: aimed + big jump, power 70 -> 56 (v347: was Ground Pound); v352: knock radius 18 -> 10 (the owner: fit the gas cloud)
	["Hot Potato"] = { name = "Bomb Pass", emoji = "💣", cooldown = 16, kind = "hotpotato", range = 80, fuse = 8, desc = "Throw a ticking bomb at a nearby player" }, -- SOP Hot Potato blessing (Poke directive #3, Oct 23): was Heat Wave; all logic in HotPotatoServer -- Nov 9 2026 (task 62f92cb9, the owner 1:21 PM "one pillar range"): range 15 -> 65 = reaches the next pillar (edge gap 38, centres 88) but not 2 away (126+) -- Nov 10 2026 (task 97204762, the owner 8:27 AM "a lil bit more range"): 65 -> 80
	Infinity    = { name = "Hollow Singularity", emoji = "🔮", cooldown = 18, kind = "singularity", desc = "Hover and fire a charged knockback orb" }, -- SOP v389 (the owner's spec): was Void Pull; all logic in InfinitySingularityServer / InfinitySingularityConfig

	-- RARE / LEGENDARY / MYTHICAL specials
	-- task 4bf8c332 (Oct 23 2026): cooldown 25 -> 18, sleep 6 -> 5 s, wakes with a YAWN wave (KitAbilityHandler slothYawn: 35 deg cone, 90 studs, shove 36 + drowsy 40% slower 2.5 s)
	Sloth    = { name = "Hibernate", emoji = "🛌", cooldown = 15, kind = "sloth", duration = 5, desc = "Fall asleep and nothing can touch you" }, -- Nov 10 2026 (task 97204762, the owner 8:27 AM "should just be him sleeping, remove the whole yawn"): no yawn (switch RS.SlothNoYawn) -- Nov 9 2026 balance pass (task 98ea3ba3, the owner 1:21 PM "rework cooldowns + balancing"): cooldown 18 -> 15 (+ yawn shove 36 -> 44 in KitAbilityHandler)
	-- SOP Judas Betrayal (nextpass, Oct 23 2026): kind "betrayal" = JudasServer (mark, coins, shadow step behind them, backstab); 115 studs reaches the next pillar
	Judas           = { name = "Thirty Pieces", emoji = "💰", cooldown = 11, radius = 115, kind = "betrayal", desc = "Throw a coin that never misses, then teleport behind" }, -- v527 (the owner Oct 27 10:38 PM spec); all logic in JudasServer -- Nov 9 2026 balance pass (task 98ea3ba3, the owner 1:21 PM "rework cooldowns + balancing"): cooldown 14 -> 11 (his stab no longer shoves, Nov 9)
	-- SOP nextpass (Oct 23 2026): skeletons rise from the ground and BONE LEAP across the gaps to hunt (ServerScriptService.Necromancer)
	Necromancer = { name = "Raise Dead", emoji = "💀", cooldown = 15, kind = "raise", desc = "Raise sword skeletons that hunt your enemies" }, -- NecroV2 (Nov 10): 15 s between raises (was 16)

	-- control
	-- SOP nextpass (Oct 23 2026, task 1bcaddee): Web Zip = ServerScriptService.WebShooterServer (the old click-to-swing grapple no longer runs)
	["Web Shooter"] = { name = "Web Swing", emoji = "🕸️", cooldown = 6, kind = "webswing", range = 150, desc = "Swing across gaps on webs" }, -- v528 (the owner Oct 27 10:38 PM): was Web Zip (cooldown 15, kind webzip); cooldown = the snap regrow; logic in WebShooterServer
	Chronos         = { name = "Temporal Stasis", emoji = "⏳", cooldown = 25, kind = "stasis", desc = "Freeze time for everyone else for 7 s" }, -- SOP v391 (the owner's v2 spec, Oct 21 11:15 PM): global freeze (v397: 7 s, the owner Oct 22 10:12 AM); all logic in TemporalStasisServer / TemporalStasisConfig; v400: the sky hourglass (Poke directive, Oct 22)

	-- SOP Water Dash (the owner 10:16 AM Oct 23: "swimmer can't jump or get above the water ... an ability to dash and kinda swirl in the water
	-- forward then jump up highly"): Swimmer keeps her passive water meter AND gets this button; all logic in SwimmerDashServer
	Swimmer         = { name = "Water Dash", emoji = "🌊", cooldown = 24, kind = "waterdash", desc = "Survive in water and dash out to a pillar" }, -- v522 (was: '... and land on the pillar you're looking at.') v526: cooldown 14 -> 24 (the owner 8:44 PM Oct 27)

	-- SOP Phoenix Dive (nextpass, Oct 23: the owner "give abilities to blessings who don't got any yet"): Phoenix keeps his once-a-round
	-- revive (now a rebirth blast, PassiveKits -> PhoenixServer) AND gets this button; all logic in PhoenixServer
	Phoenix         = { name = "Phoenix Dive", emoji = "🔥", cooldown = 16, kind = "phoenixdive", desc = "Fireball dive to a pillar, revive once a round" },

	-- v(Nov 9 2026, task b298affa; the owner 8:02 AM): CAPS LOCK removed. Her blessing is the passive key caps (ServerScriptService.AirWalk);
	-- the button is DROP KEYS (let the caps go mid-air), LOCKED any other time (ServerScriptService.KeyboardWarriorServer). No cooldown.
	["Keyboard Warrior"] = { name = "DROP KEYS", emoji = "⌨️", kind = "keycapdrop", desc = "Key caps catch you when you fall" }
	-- PASSIVE parts: Keyboard Warrior
	-- (air-walk key caps), Phoenix (one revive per round). (Swimmer's water meter is still passive, see above.)
	-- Their logic lives in their own server modules / handlers, not here.
}

return KitAbilities
