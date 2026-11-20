-- ExtraDefs_Nov7 (assistant, Nov 7 2026 afternoon; owner 12:01 PM: "add and improve items"). Two NEW movement items for
-- surviving on the pillars while the water rises. Loaded by ItemDefs' ExtraDefs hook (every ExtraDefs_* module child of
-- ItemSystem returns function(Defs)). Server: ServerScriptService.PillarExtrasServer (on LabItemsServer's HANDLERS).
-- Client: StarterPlayer.StarterPlayerScripts.PillarExtrasClient (on LabItemsClient's ext hooks). Tools: ServerStorage.Items
-- "Lily Pad" and "Paper Glider" (built from plain parts, no uploads), so the round's item giver hands them out like the rest.
-- Pure movement: neither pushes anyone. Bots never use them (bot.use = "leap").
-- v772 (Nov 7 evening): + BUBBLE SHIELD and SHORT DASH (Tools "Bubble Shield", "Short Dash").
-- ROLLBACK: delete the Tools from ServerStorage.Items (the giver then never hands them out).
return function(Defs)
	local C = Color3.fromRGB
	local ITEMS = {
		-- LILY PAD (Rare): toss a big lily pad onto the water where you aim. It FLOATS ON THE WATER and rises with the
		-- flood for 10 s, so it never goes under. Knocked off and falling? Use it and it lands on the water right under you.
		LilyPad = {
			tool = "Lily Pad", kind = "lab", v2 = true, uses = 2, cooldown = 1.0,
			action = "act_place", ui = { action = "act_place", rarity = "Rare", verb = "drop a lily pad that floats on the rising water" },
			color = C(76, 160, 104),
			desc = "Toss it onto the water: a big lily pad floats there and RISES WITH THE WATER for 10 s. Knocked off? Use it while falling and it lands right under you. When the flood swallows the pillars, it keeps you up. Anyone can stand on it. 2 pads.",
			anims = { idle = "HoldShared", equip = "HoldSharedEquip", swing = { "RvPlace" } },
			sounds = { equip = "Equip" },
			lab = { mech = "nw_lily", range = 64, size = 13, thick = 1, life = 10, warn = 2, maxPerOwner = 2, cooldown = 1.0, fallUnder = 12 },
			bot = { use = "leap" },
		},
		-- PAPER GLIDER (Rare): hop up and GLIDE where the camera looks for 4 s, sinking slowly. Crosses two or three gaps
		-- from a high pillar. Landing, a hit or the time running out ends it.
		PaperGlider = {
			tool = "Paper Glider", kind = "lab", v2 = true, uses = 1, cooldown = 1.0,
			action = "act_use", ui = { action = "act_use", rarity = "Rare", verb = "hop up and glide where you look" },
			color = C(236, 228, 210),
			desc = "Click: you hop up and GLIDE where you look for 4 seconds, sinking slowly. Steer with the camera to sail across the gaps from pillar to pillar. Landing or getting hit ends the glide. 1 glide.",
			anims = { idle = "HoldShared", equip = "HoldSharedEquip", swing = { "RvGunFire" } },
			sounds = { equip = "Equip" },
			lab = { mech = "nw_glide", time = 4, speed = 32, sink = 7, hop = 26, hopTime = 0.28, cooldown = 1.0 },
			bot = { use = "leap" },
		},
		-- v772 BUBBLE SHIELD (Epic): 5 s inside a pearl + gold bubble. Uses the game's own shield (CombatUtil.addShield),
		-- so every push, pull, swap, freeze and slow from other players' blessings and items that checks the shield skips you.
		-- It does not stop the water, a falling pillar or Chronos' time stop.
		BubbleShield = {
			tool = "Bubble Shield", kind = "lab", v2 = true, uses = 1, cooldown = 1.0,
			action = "act_shield", ui = { action = "act_shield", rarity = "Epic", verb = "pop up a bubble that blocks pushes for 5 s" },
			color = C(250, 236, 196),
			desc = "Click: a shiny pearl bubble wraps around you for 5 seconds. Pushes, pulls, freezes and slows from other players' blessings and items bounce right off. It won't stop the water or a falling pillar. 1 bubble.",
			anims = { idle = "HoldShared", equip = "HoldSharedEquip", swing = { "RvPlace" } },
			sounds = { equip = "Equip" },
			lab = { mech = "nw_bubble", time = 5, cooldown = 1.0 },
			bot = { use = "leap" },
		},
		-- v772 SHORT DASH (Common): a quick flat ~28 stud burst where you're moving (or where you look when standing still),
		-- with a gold trail. Real physics, so walls and pillars stop you. No height gained.
		ShortDash = {
			tool = "Short Dash", kind = "lab", v2 = true, uses = 3, cooldown = 0.8,
			action = "act_dash", ui = { action = "act_dash", rarity = "Common", verb = "zip a short way where you're running" },
			color = C(255, 214, 90),
			desc = "Click: ZOOM! A quick burst about 28 studs where you're running (or where you look if you're standing still), with a gold trail. Dodge a hit or hop a small gap. Walls still stop you. 3 dashes.",
			anims = { idle = "HoldShared", equip = "HoldSharedEquip", swing = { "RvThrowRelease" } },
			sounds = { equip = "Equip" },
			lab = { mech = "nw_dash", speed = 100, time = 0.28, hang = 0.08, keep = 12, cooldown = 0.8 },
			bot = { use = "leap" },
		},
	}
	local ORDER = { "LilyPad", "PaperGlider", "BubbleShield", "ShortDash" }
	Defs.LabOrder = Defs.LabOrder or {}
	for _, id in ipairs(ORDER) do
		local d = ITEMS[id]
		if d and not Defs.Items[id] then
			d.id = id
			d.movement = true
			Defs.Items[id] = d
			if Defs.ByTool then Defs.ByTool[d.tool] = id end
			local seen, seenL = false, false
			for _, o in ipairs(Defs.Order) do if o == id then seen = true end end
			if not seen then table.insert(Defs.Order, id) end
			for _, o in ipairs(Defs.LabOrder) do if o == id then seenL = true end end
			if not seenL then table.insert(Defs.LabOrder, id) end
			if Defs.ShortDesc then
				local v = d.ui.verb
				Defs.ShortDesc[id] = (v:sub(1, 1):upper() .. v:sub(2))
			end
		end
	end
	Defs.Nov7Items = ITEMS
	return Defs
end
