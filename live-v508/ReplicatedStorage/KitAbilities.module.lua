--[[
	KitAbilities — data for each kit's signature ability (shared client + server).
	The server holds the actual activation logic (KitAbilityHandler); this is just the data
	so the client can show the right icon and cooldown.
	Press Q (or tap the ability button) to use your current kit's ability.
--]]
local KitAbilities = {
	-- movement
	-- SOP nextpass (Oct 23 2026, task 1bcaddee): Kangaroo Bound = ServerScriptService.KangarooServer (the old straight-up Super Jump no longer runs)
	Kangaroo = { name = "Kangaroo Bound", emoji = "🦘", cooldown = 10, kind = "bound", desc = "Bound across the gap to the pillar you look at and land with a stomp that knocks everyone nearby away. Works in the air too." },
	-- SOP nextpass (Oct 23 2026): Lightning Dash = ServerScriptService.FlashServer
	Flash    = { name = "Lightning Dash", emoji = "⚡", cooldown = 12, kind = "lightningdash", desc = "Dash in a lightning blur to the pillar you look at, right across the gap. Anyone you blur past or land next to gets blasted aside." },
	Berserker= { name = "Rage",       emoji = "😡", cooldown = 18, kind = "rage", power = 30, jumpMult = 1.45, duration = 4, radius = 11, range = 95, knock = 72, desc = "Roar, leap at the nearest enemy and slam them away, then rage for 4 s: faster, and anyone you charge into gets knocked flying." }, -- SOP Berserker blessing (Oct 23): was a plain speed surge (70 / 3 s / 14 s); all logic in BerserkerRageServer

	-- evasion / recovery
	-- task 4bf8c332 (Oct 23 2026): Phase Walk = ServerScriptService.PhantomServer (invisible + weightless 4 s, drift across the gap, BOO! on exit); kind "phasewalk" has no KitAbilityHandler entry
	Phantom  = { name = "Phase Walk", emoji = "👻", cooldown = 16, kind = "phasewalk", duration = 4, desc = "Turn invisible and weightless for 4 s and walk across thin air to the next pillar, then BOO! everyone near you away. Press again to BOO early." },
	Seraph   = { name = "Glide",   emoji = "🪽", cooldown = 15, kind = "glide", duration = 4, desc = "Slow your fall for a while." },
	-- SOP nextpass (Oct 23 2026, task 1bcaddee): Bridge Builder = ServerScriptService.BuildermanServer (the old 4 s shield no longer runs)
	Builderman = { name = "Bridge Builder", emoji = "🔨", cooldown = 16, kind = "bridge", desc = "Hammer a wooden bridge to the pillar you look at. In the air, a platform pops up under you." },

	-- offensive
	Tank        = { name = "Belly Flop", emoji = "💥", cooldown = 16, kind = "bellyflop", radius = 10, power = 56, range = 100, desc = "Hold to aim, let go to belly flop up to 100 studs, right across the gap: knocks everyone where you land back." }, -- task 4bf8c332 (Oct 23 2026): reach 28 -> 100 + pillar snap; SOP v350: aimed + big jump, power 70 -> 56 (v347: was Ground Pound); v352: knock radius 18 -> 10 (the owner: fit the gas cloud)
	["Hot Potato"] = { name = "Bomb Pass", emoji = "💣", cooldown = 16, kind = "hotpotato", range = 15, fuse = 8, desc = "Throw a ticking bomb at the nearest player within 15 studs. They pass it on by running into someone, and whoever holds it when the 8 s fuse runs out gets blasted away!" }, -- SOP Hot Potato blessing (Poke directive #3, Oct 23): was Heat Wave; all logic in HotPotatoServer
	Infinity    = { name = "Hollow Singularity", emoji = "🔮", cooldown = 18, kind = "singularity", desc = "Hold to hover and charge an orb, let go to fire it. Getting hit cancels it." }, -- SOP v389 (the owner's spec): was Void Pull; all logic in InfinitySingularityServer / InfinitySingularityConfig

	-- RARE / LEGENDARY / MYTHICAL specials
	-- task 4bf8c332 (Oct 23 2026): cooldown 25 -> 18, sleep 6 -> 5 s, wakes with a YAWN wave (KitAbilityHandler slothYawn: 35 deg cone, 90 studs, shove 36 + drowsy 40% slower 2.5 s)
	Sloth    = { name = "Hibernate", emoji = "🛌", cooldown = 18, kind = "sloth", duration = 5, desc = "Sleep for 5 s: immune to everything. Then wake with a giant YAWN that shoves and slows everyone in front of you, all the way to the next pillar." },
	-- SOP Judas Betrayal (nextpass, Oct 23 2026): kind "betrayal" = JudasServer (mark, coins, shadow step behind them, backstab); 115 studs reaches the next pillar
	Judas           = { name = "Betrayal", emoji = "🗡️", cooldown = 14, radius = 115, kind = "betrayal", desc = "Mark the player you aim at, melt into shadow and step out right behind them for a backstab that shoves them forward. Reaches the next pillar." },
	-- SOP nextpass (Oct 23 2026): skeletons rise from the ground and BONE LEAP across the gaps to hunt (ServerScriptService.Necromancer)
	Necromancer = { name = "Raise Dead", emoji = "💀", cooldown = 16, kind = "raise", desc = "Raise a skeleton from the ground. It leaps across the gaps to hunt the nearest enemy. One more rises for every death." },

	-- control
	-- SOP nextpass (Oct 23 2026, task 1bcaddee): Web Zip = ServerScriptService.WebShooterServer (the old click-to-swing grapple no longer runs)
	["Web Shooter"] = { name = "Web Zip", emoji = "🕸️", cooldown = 15, kind = "webzip", range = 150, desc = "Shoot a web at the pillar you look at and get yanked across the gap. Saves you when you fall off." },
	Chronos         = { name = "Temporal Stasis", emoji = "⏳", cooldown = 25, kind = "stasis", desc = "Launch your hourglass into the sky: time freezes for everyone else for 7 s while you keep moving." }, -- SOP v391 (the owner's v2 spec, Oct 21 11:15 PM): global freeze (v397: 7 s, the owner Oct 22 10:12 AM); all logic in TemporalStasisServer / TemporalStasisConfig; v400: the sky hourglass (Poke directive, Oct 22)

	-- SOP Water Dash (the owner 10:16 AM Oct 23: "swimmer can't jump or get above the water ... an ability to dash and kinda swirl in the water
	-- forward then jump up highly"): Swimmer keeps her passive water meter AND gets this button; all logic in SwimmerDashServer
	Swimmer         = { name = "Water Dash", emoji = "🌊", cooldown = 14, kind = "waterdash", desc = "In the water: corkscrew forward through the sea, then burst out in a geyser and land on the pillar you're looking at." },

	-- SOP Phoenix Dive (nextpass, Oct 23: The owner "give abilities to blessings who don't got any yet"): Phoenix keeps his once-a-round
	-- revive (now a rebirth blast, PassiveKits -> PhoenixServer) AND gets this button; all logic in PhoenixServer
	Phoenix         = { name = "Phoenix Dive", emoji = "🔥", cooldown = 16, kind = "phoenixdive", desc = "Burst into flames, fly to the pillar you're looking at and dive-bomb it: a fire blast knocks everyone near where you land away. Once a round you rise from the ashes too." },

	-- SOP nextpass (Oct 23 2026, task 1bcaddee): CAPS LOCK = ServerScriptService.KeyboardWarriorServer (the keycap air-walk stays passive)
	["Keyboard Warrior"] = { name = "CAPS LOCK", emoji = "⌨️", cooldown = 14, kind = "capslock", desc = "Slam your keyboard and fire a giant CAPS LOCK key at the enemy you aim at. Air-walk on keycaps is still yours." }
	-- PASSIVE kits (NO Q ability / no button): Keyboard Warrior
	-- (air-walk keycaps), Phoenix (one revive per round). (Swimmer's water meter is still passive, see above.)
	-- Their logic lives in their own server modules / handlers, not here.
}

return KitAbilities
