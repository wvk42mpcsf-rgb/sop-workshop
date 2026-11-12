-- ExtraDefs_Nov10B (assistant, Nov 10 2026, ITEMS BATCH 1). the owner, Nov 10: items are the biggest issue, "there aren't enough, they aren't
-- good and they don't fit". He wants 40-50 eventually and a simple core loop that clicks for everyone (a 9-year-old gets each item in
-- ~5 seconds). This is the first batch of 12, each modelled on a proven party-game item, each doing ONE obvious thing that fits
-- "knock people off pillars into the water" and the damage % core. Every push goes through the game's own push (ItemHandler.pushItem
-- via _G.SOPItemsNov9.hit), so it adds % and scales with % like every other hit. Balance rule: no batch item knocks a 0% player off a
-- start pillar from the middle (all pushes <= 60; emulator 0% travel <= ~17 studs, pillar middle-to-edge ~25).
-- Loaded by ItemDefs' ExtraDefs hook. Server: SSS.PillarItemsB1Server. Client: SPS.PillarItemsB1Client. Tools in ServerStorage.Items,
-- built from parts + meshes already in the place (zero uploads).
-- SWITCH: ReplicatedStorage.ItemsBatch1Nov10 (BoolValue). false = the v1012 item pool exactly (SSS.SOPItemsBatch1Switch takes these 12 out).
local __rh = (function() local v = game:GetService("ReplicatedStorage"):FindFirstChild("ItemRehaulNov11") return v ~= nil and v.Value == true end)()
return function(Defs)
	local C = Color3.fromRGB
	local function d(t) return t end
	local H = { idle = "HoldShared", equip = "HoldSharedEquip" }
	local function an(sw) return { idle = H.idle, equip = H.equip, swing = { sw } } end
	local ITEMS = {
		B1Pillow = d({
			tool = "Pillow", kind = "lab", v2 = true, uses = 4, cooldown = 0.4,
			action = "act_use", ui = { action = "act_use", rarity = "Common", verb = "whack people with 4 soft pillow hits" },
			color = C(243, 246, 251), model = "Slap Battles' slap",
			desc = "Click to whack whoever is right in front of you. Each hit adds %. 4 whacks.",
			anims = an("RvThrowRelease"), sounds = { equip = "Equip" },
			lab = { mech = "b1_pillow", reach = 10.5, dot = 0.3, power = 40, lift = 0.45, cooldown = 0.4 },
			bot = { use = "melee", range = 9 },
		}),
		B1Snowballs = d({
			tool = "Snowballs", kind = "lab", v2 = true, uses = 3, cooldown = 0.55,
			action = "act_throw", ui = { action = "act_throw", rarity = "Common", verb = "throw 3 snowballs across the gap" },
			color = C(225, 240, 255), model = "Fortnite / Tower of Luck snowballs",
			desc = "Click to throw a snowball where you aim. It reaches the next pillar. 3 snowballs.",
			anims = an("RvThrowRelease"), sounds = { equip = "Equip" },
			lab = { mech = "b1_snow", speed = 110, grav = 38, range = 95, radius = 3.2, power = 38, lift = 0.4, cooldown = 0.55 },
			bot = { use = "zap", range = 60 },
		}),
		B1Boomerang = d({
			tool = "Boomerang", kind = "lab", v2 = true, uses = 2, cooldown = 1.0,
			action = "act_throw", ui = { action = "act_throw", rarity = "Rare", verb = "throw it out, it bonks them coming back" },
			color = C(245, 183, 59), model = "Smash Bros / Mario Kart 8 boomerang",
			desc = "Throw it: it flies out, curves and comes back. It bonks anyone it passes, going AND coming. 2 throws.",
			anims = an("RvThrowRelease"), sounds = { equip = "Equip" },
			lab = { mech = "b1_boom", out = 48, time = 1.5, radius = 3.6, power = 46, lift = 0.45, cooldown = 1.0 },
			bot = { use = "zap", range = 40 },
		}),
		B1SqueakyHammer = d({
			tool = "Squeaky Hammer", kind = "lab", v2 = true, uses = 1, cooldown = 0.8,
			action = "act_use", ui = { action = "act_use", rarity = "Epic", verb = "one giant squeaky bonk sends them flying" },
			color = C(255, 77, 109), model = "Smash Bros Hammer / Home-Run Bat",
			desc = "Click: one huge BONK on whoever is in front of you. The biggest single hit in the batch. A miss keeps it. 1 bonk.",
			anims = an("RvHammerSlamB"), sounds = { equip = "Equip" },
			lab = { mech = "b1_hammer", reach = 12, dot = 0.25, windup = 0.28, power = 56, lift = 0.7, cooldown = 0.8 },
			bot = { use = "melee", range = 10 },
		}),
		B1ConfettiPopper = d({
			tool = "Confetti Popper", kind = "lab", v2 = true, uses = 2, cooldown = 0.9,
			action = "act_use", ui = { action = "act_use", rarity = "Rare", verb = "pop! blasts everyone in front of you" },
			color = C(162, 89, 255), model = "Smash Bros Fan / party popper blast",
			desc = "Click: POP! A confetti blast shoves everyone in front of you away. 2 pops.",
			anims = an("RvGunFire"), sounds = { equip = "Equip" },
			lab = { mech = "b1_popper", range = 17, dot = 0.55, power = 56, lift = 0.5, cooldown = 0.9 },
			bot = { use = "zap", range = 15 },
		}),
		B1Spinner = d({
			tool = "Spinner", kind = "lab", v2 = true, uses = 1, cooldown = 1.0,
			action = "act_aim", ui = { action = "act_aim", rarity = "Epic", verb = "a spinning bar sweeps a whole pillar" },
			color = C(54, 214, 231), model = "Fall Guys Jump Club sweeper",
			desc = "Aim at a pillar and click: a big bar spins across its top for 7 s. Jump over it or get swept! Never hits you. 1 spinner.",
			anims = an("RvPlace"), sounds = { equip = "Equip" },
			lab = { mech = "b1_spin", range = 220, life = 7, period = 1.7, power = 44, lift = 0.7, cooldown = 1.0 },
			bot = { use = "zap", range = 200 },
		}),
		B1JackBox = d({
			tool = "Jack-in-the-Box", kind = "lab", v2 = true, uses = 1, cooldown = 1.0,
			action = "act_place", ui = { action = "act_place", rarity = "Rare", verb = "hide a box that springs on people" },
			color = C(255, 196, 64), model = "Smash Bros Motion-Sensor Bomb / Mario Kart fake item box",
			desc = "Set the box down in front of you. The first rival who walks near it gets BOINGED up. Never you. Lasts 25 s. 1 box.",
			anims = an("RvPlace"), sounds = { equip = "Equip" },
			lab = { mech = "b1_jack", ahead = 5, arm = 0.8, life = 25, trigger = 5.5, power = 50, lift = 1.1, cooldown = 1.0 },
			bot = { use = "pulse", range = 14 },
		}),
		B1Lightning = d({
			tool = "Lightning", kind = "lab", v2 = true, uses = 1, cooldown = 1.0,
			action = "act_use", ui = { action = "act_use", rarity = "Legendary", verb = __rh and "zap everyone at once, jump to dodge" or "zap every other player at once" },
			color = C(255, 214, 64), model = "Mario Kart / Smash Bros Lightning",
			desc = __rh and "Click: a warning ring flashes under EVERY other player, then lightning strikes them all. Jump to dodge it! Each zap is a small hit that adds %. 1 bolt." or "Click: lightning strikes EVERY other player in the round at once. Each zap is a small hit that adds %. 1 bolt.",
			anims = an("RvDrink"), sounds = { equip = "Equip" },
			lab = { mech = "b1_bolt", delay = 0.55, rhDelay = 0.95, range = 600, power = 30, lift = 0.6, cooldown = 1.0 },
			bot = { use = "self" },
		}),
		B1Mirror = d({
			tool = "Mirror", kind = "lab", v2 = true, uses = 1, cooldown = 1.0,
			action = "act_shield", ui = { action = "act_shield", rarity = "Rare", verb = "hits on you bounce back for 2 s" },
			color = C(150, 220, 255), model = "Smash Bros Franklin Badge / reflector",
			desc = "Click to hold up the mirror for 2 s: any hit on you bounces straight back and blasts the hitter instead. 1 mirror.",
			anims = an("RvPlace"), sounds = { equip = "Equip" },
			lab = { mech = "b1_mirror", time = 2.0, knock = 56, lift = 0.5, cooldown = 1.0 },
			bot = { use = "defend", range = 10 },
		}),
		B1MetalBox = d({
			tool = "Metal Box", kind = "lab", v2 = true, uses = 1, cooldown = 1.0,
			action = "act_shield", ui = { action = "act_shield", rarity = "Epic", verb = "turn to metal: super hard to knock" },
			color = C(190, 200, 215), model = "Smash Bros Metal Box",
			desc = "Click: you turn shiny metal for 8 s. Hits only move you 40% as far (they still add %). 1 box.",
			anims = an("RvDrink"), sounds = { equip = "Equip" },
			lab = { mech = "b1_metal", time = 8, resist = 0.4, cooldown = 1.0 },
			bot = { use = "defend", range = 12 },
		}),
		B1SuperStar = d({
			tool = "Super Star", kind = "lab", v2 = true, uses = 1, cooldown = 1.0,
			action = "act_boost", ui = { action = "act_boost", rarity = "Legendary", verb = "glow gold: unhittable, bump everyone you touch" },
			color = C(245, 183, 59), model = "Mario Kart Super Star",
			desc = "Click: you glow gold for 5 s. Nothing can knock you, you run faster, and anyone you touch gets bumped away. 1 star.",
			anims = an("RvDrink"), sounds = { equip = "Equip" },
			lab = { mech = "b1_star", time = 5, radius = 5.5, power = 44, lift = 0.5, again = 0.7, speed = 1.3, cooldown = 1.0 },
			bot = { use = "self" },
		}),
		B1Swap = d({
			tool = "Swap", kind = "lab", v2 = true, uses = 1, cooldown = 1.0,
			action = "act_aim", ui = { action = "act_aim", rarity = "Epic", verb = "swap places with the player you aim at" },
			color = C(61, 139, 255), model = "Mario Party Warp Block",
			desc = "Aim at a rival and click: you swap places in a flash. Escape a sinking pillar or drop them onto your edge. A miss keeps it.",
			anims = an("RvGunFire"), sounds = { equip = "Equip" },
			lab = { mech = "b1_swap", range = 120, cooldown = 1.0 },
			bot = { use = "swap", range = 90 },
		}),
	}
	local ORDER = { "B1Pillow", "B1Snowballs", "B1Boomerang", "B1SqueakyHammer", "B1ConfettiPopper", "B1Spinner", "B1JackBox",
		"B1Lightning", "B1Mirror", "B1MetalBox", "B1SuperStar", "B1Swap" }
	Defs.Batch1Order = ORDER
	Defs.LabOrder = Defs.LabOrder or {}
	for _, id in ipairs(ORDER) do
		local e = ITEMS[id]
		if e and not Defs.Items[id] then
			e.id = id
			e.batch1 = true
			if id == "B1Swap" then e.movement = true end
			Defs.Items[id] = e
			if Defs.ByTool then Defs.ByTool[e.tool] = id end
			local seen, seenL = false, false
			for _, o in ipairs(Defs.Order) do if o == id then seen = true end end
			if not seen then table.insert(Defs.Order, id) end
			for _, o in ipairs(Defs.LabOrder) do if o == id then seenL = true end end
			if not seenL then table.insert(Defs.LabOrder, id) end
			if Defs.ShortDesc then
				local v = e.ui.verb
				Defs.ShortDesc[id] = (v:sub(1, 1):upper() .. v:sub(2))
			end
		end
	end
end
