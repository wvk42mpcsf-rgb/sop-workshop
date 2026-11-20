-- ItemDefs (ItemsV2, assistant lane C2, Oct 14 2026): the 14-item roster of night/ITEMS-REBUILD.md. the owner: "DELETE EVERY ITEM
-- AND RESTART ... quality over quantity". Same schema as the v229 table, read by ItemHandler (server engine, unchanged
-- push/hit/cooldown code), ItemClient (input, aim, projectile visuals), BotAI and the ItemsV2 scripts.
-- kind: "charge" hold to draw, release to fire | "throw" hold to wind up, release to throw | "melee" click to swing
--       "self" click to use on yourself | "target" point at someone and click | "place" set it down
--       "meter" (v2) hold to use while its % meter lasts: ReplicatedStorage.SOPMeterItem (Shield, Phoenix Feather, Gust Fan)
-- uses: how many times it works before it is used up (0 = unlimited). Every push number is the v229 tested value of the
-- item it descends from (ITEMS-REBUILD 3.x); nothing hits harder than the Longbow's full draw (56).
-- action / ui.action: the mobile ITEM button icon (night/ICON-IDS.json via ReplicatedStorage.SOPIcons).
-- ui.rarity: the item-giving weight (ItemsV2 ItemGiver: Common 10, Rare 6, Epic 3; the Sword is the starter).
local Defs = {}

Defs.VERSION = 300 -- ItemsV2

Defs.RarityWeight = { Common = 10, Rare = 6, Epic = 3 }
Defs.RarityColor = { Starter = Color3.fromRGB(190, 205, 225), Common = Color3.fromRGB(235, 238, 244), Rare = Color3.fromRGB(59, 163, 255), Epic = Color3.fromRGB(175, 120, 255) }
Defs.Order = { "Shield", "Longbow", "Fireball", "SlamHammer", "Hookshot", "PhoenixFeather", "LaunchPad", "GustFan",
	"SwapBlaster", "TurboSoda", "BlackHoleBomb", "BananaPeel", "FreezeRay" }

Defs.Items = {
	-- 1. SHIELD (ITEMS-REBUILD 3.1): a meter item (night/modules/MeterItem). HOLD to raise: immune to ALL knockback while
	-- raised. 7 s meter that RECHARGES. Numbers live in ReplicatedStorage.SOPMeterItem.Items.Shield.
	Shield = {
		tool = "Shield", kind = "meter", v2 = true, uses = 0, cooldown = 0.2,
		action = "act_shield", ui = { action = "act_shield", rarity = "Rare", verb = "hold to block all knockback" },
		color = Color3.fromRGB(59, 163, 255),
		desc = "Hold to raise it: nothing can push, pull, swap or freeze you while it's up. 7 s meter that recharges.",
		-- Nov 12 (switch ReplicatedStorage.ShieldBarrierNov12): the forward barrier's words replace these below (Defs.Items.Shield fix-up)
		anims = { idle = "ShieldIdle", use = "ShieldBlock", equip = "ShieldEquip" },
		sounds = { use = "ShieldUp", block = "ShieldBlock", equip = "Equip" },
		bot = { use = "defend", hold = { 1.5, 2.5 }, minMeter = 40 },
	},
	-- 2. (v360) the SWORD left the roster (the owner: "the sword was a good placeholder but now it's gonna be removed"); its
	-- entry is kept whole in ServerStorage.SOPv360_Removed.ItemDefs_v359 and its Tool in SOPv360_Removed.RemovedTools.
	-- 3. LONGBOW: v229 Bow, 5 arrows (was 3). Full draw = 56, the strongest single hit in the game.
	Longbow = {
		tool = "Longbow", kind = "charge", uses = 5, cooldown = 0.75, chargeTime = 1.0, minCharge = 0.12,
		proj = { speedMin = 60, speedMax = 175, gravity = 75, radius = 0.55, life = 3.2, visual = "Arrow",
			knockMin = 22, knockMax = 56, lift = 0.32, stick = true, onHit = "push" },
		action = "act_aim", ui = { action = "act_aim", rarity = "Common", verb = "hold to draw, let go to shoot" },
		color = Color3.fromRGB(214, 160, 96),
		desc = "Hold to draw, release to shoot. 5 arrows; a full draw flies far and hits hard.",
		anims = { idle = "LBowIdle", charge = "LBowDraw", fire = "LBowFire", equip = "LBowEquip" },
		leftHold = { cant = 15, drawTime = 0.4, nocked = "Arrow" },
		sounds = { charge = "BowDraw", fire = "BowFire", hit = "ArrowHit", equip = "Equip" },
		bot = { range = 140, minCharge = 0.55, maxCharge = 1.0 },
	},
	-- 4. FIREBALL: v229 numbers. Owner immune (was "blast": could catch its thrower).
	Fireball = {
		tool = "Fireball", kind = "throw", uses = 2, cooldown = 0.8, chargeTime = 0.6, minCharge = 0.4,
		proj = { speedMin = 45, speedMax = 95, gravity = 55, radius = 0.7, life = 3.5, visual = "Fireball", visualRot = 90,
			onHit = "explode", blastRadius = 9, blastMax = 50, blastMin = 24, lift = 0.5, trail = Color3.fromRGB(255, 170, 60), glow = Color3.fromRGB(255, 140, 40) },
		action = "act_throw", ui = { action = "act_throw", rarity = "Common", verb = "throw it: it blasts everyone near" },
		color = Color3.fromRGB(255, 130, 40),
		desc = "Throw it: it explodes where it lands and blasts everyone nearby away. 2 throws.",
		anims = { idle = "HoldShared", charge = "ThrowCharge", fire = "ThrowRelease", equip = "HoldSharedEquip" },
		sounds = { charge = "Fire", fire = "Throw", hit = "Pow", equip = "Equip" },
		bot = { range = 80, min = 12, minCharge = 0.55, maxCharge = 1.0 },
	},
	-- 5. SLAM HAMMER: v229 Hammer; wind-up 0.45 (was 0.35, the floor ring telegraphs it), knock 38 (was 40), lift 0.75.
	SlamHammer = {
		tool = "Slam Hammer", kind = "melee", uses = 3, consumeOnSwing = true, cooldown = 1.6, windup = 0.45, range = 8, arcDot = -1,
		knock = 38, lift = 0.75, maxTargets = 6, slam = true, heavy = true, groundOnly = true, airClear = 2.5,
		action = "act_slam", ui = { action = "act_slam", rarity = "Epic", verb = "SLAM: knocks everyone around you" },
		color = Color3.fromRGB(150, 152, 160),
		desc = "Raise it and SLAM: everyone around you (8 studs, every side) gets popped up and away, unless you are well off the ground when it lands. 3 slams.",
		anims = { idle = "HoldShared", swing = { "HammerSlam" }, equip = "HoldSharedEquip" },
		sounds = { swing = "Whoosh", hit = "BatHit", equip = "Unsheath" },
		bot = { range = 6 },
	},
	-- 6. HOOKSHOT: Grappling Hook + Fishing Rod in one. The claw bites a pillar/ground = reels YOU in (v229 grapple:
	-- pull 80, climb 14); it bites a player = yanks THEM toward you (v229 hook: 32, lift 0.5). Shielded = clanks off.
	Hookshot = {
		tool = "Hookshot", kind = "charge", uses = 3, cooldown = 1.2, chargeTime = 0.3, minCharge = 0.5,
		proj = { speedMin = 125, speedMax = 150, gravity = 0, radius = 0.6, life = 0.72, visual = "GrappleClaw", line = true,
			onHit = "hookshot", pullSpeed = 80, pullMax = 1.5, climb = 14, knockMin = 32, knockMax = 32, lift = 0.5,
			trail = Color3.fromRGB(200, 205, 215), lineEye = Vector3.new(0, 0, 0.37), lineColor = Color3.fromRGB(150, 150, 160), lineWidth = 0.09 },
		hidePart = "Hookshot_clawbase_C4D0E2", -- the claw on the gun is what flies (its 3 prongs follow: ItemsV2Server)
		action = "act_grapple", ui = { action = "act_grapple", rarity = "Rare", verb = "hook a pillar to fly, a player to yank" },
		color = Color3.fromRGB(205, 60, 50),
		desc = "Fire the claw. Hit a pillar: you get reeled over. Hit a player: you YANK them toward you. 3 shots.",
		anims = { idle = "HoldShared", charge = "GunIdle", fire = "GunFire", equip = "HoldSharedEquip" },
		sounds = { charge = nil, fire = "Chain", hit = "Reel", equip = "Equip" },
		bot = { use = "grapple", range = 95 },
	},
	-- 7. PHOENIX FEATHER: fuel meter item. HOLD while falling = glide (fall speed capped at 9); press in the air = a flap
	-- (up 50) for 20 %. 5 s of fuel, drains only while gliding / flapping, never refills. Empty = burns to embers.
	PhoenixFeather = {
		tool = "Phoenix Feather", kind = "meter", v2 = true, uses = 0, cooldown = 0.2, fallCap = 9, flapSpeed = 50, flapCost = 20, flapGap = 0.35,
		action = "fx_feather", ui = { action = "fx_feather", rarity = "Rare", verb = "hold to glide, tap in the air to flap" },
		color = Color3.fromRGB(255, 154, 46),
		desc = "Hold while falling to glide, tap in the air to flap back up. 5 s of fire, then it burns out.",
		anims = { idle = "HoldShared", use = "FeatherUse", equip = "HoldSharedEquip" },
		sounds = { use = "Flap", equip = "Equip" },
		bot = { use = "jet" }, -- BotAI's knock-recovery (Jetpack branch) calls use with a dir toward its pillar
	},
	-- 8. LAUNCH PAD: v229 Jump Pad. Anyone who steps on it is launched ~50 studs (the owner may choose to).
	-- v329 (the owner: "you should be able to throw that shi too"): THROWN like the Fireball (same hold/aim/arc); wherever it lands
	-- (floor / pillar top; a person = at their feet) it is set down as the same launch pad (same v328 model), facing the way it
	-- flew, set down 1.5x bigger (5.04 -> 7.57 studs wide, 1.07 -> 1.6 tall) with the step-on area scaled the same (radius 1.7 ->
	-- 2.55). Launch numbers unchanged. Bots still set it down (phase "use").
	LaunchPad = {
		tool = "Launch Pad", kind = "throw", uses = 1, cooldown = 0.5, useTime = 0.25, chargeTime = 0.55, minCharge = 0.4,
		proj = { speedMin = 35, speedMax = 75, gravity = 65, radius = 0.7, life = 3.5, visual = "LaunchPadThrown", onHit = "padland",
			trail = Color3.fromRGB(255, 194, 26) },
		place = { kind = "pad", ahead = 3, armTime = 0.4, life = 20, radius = 2.55, up = 66, upTime = 0.18, fwd = 54, fwdTime = 0.95,
			maxPerOwner = 1, scale = 4.45, scaleY = 2.9, arrowS = 1.5, arrowY = 0.57 }, -- v330: the new 1.7-stud model is scaled to the same 7.57-wide, 1.6-tall placed pad (chevrons as v329)
		action = "act_throw", ui = { action = "act_throw", rarity = "Common", verb = "throw it: it lands as a launch pad" },
		color = Color3.fromRGB(46, 196, 182),
		desc = "Throw it: it lands as a launch pad facing the way you threw. Step on it to launch ~50 studs that way. An enemy launched off counts as yours.",
		anims = { idle = "HoldShared", charge = "ThrowCharge", fire = "ThrowRelease", use = "ThrowRelease", equip = "HoldSharedEquip" },
		sounds = { fire = "Throw", use = "Throw", hit = "Boing", equip = "Equip" },
		bot = { use = "pad" },
	},
	-- 9. GUST FAN: fuel meter item. HOLD to blow: v229 Wind Fan cone (22 studs, dot 0.72, 9-17 every 0.45 s, lift 0.12).
	-- 3 s of fuel, never refills. Owner immune.
	GustFan = {
		tool = "Gust Fan", kind = "meter", v2 = true, uses = 0, cooldown = 0.2,
		range = 22, coneDot = 0.72, gustMax = 17, gustMin = 9, lift = 0.12, pulse = 0.45,
		action = "act_wind", ui = { action = "act_wind", rarity = "Common", verb = "hold to blow people back" },
		color = Color3.fromRGB(110, 200, 235),
		desc = "Hold to blow: everyone in front of you is pushed back in steady gusts. 3 s of wind.",
		anims = { idle = "HoldShared", use = "HoldShared", equip = "HoldSharedEquip" },
		sounds = { use = "Wind", equip = "Equip" },
		bot = { use = "gust", range = 15, hold = { 1.0, 1.6 } },
	},
	-- 10. SWAP BLASTER: v229 Swapper. Shielded target = fizzle, charge kept.
	SwapBlaster = {
		tool = "Swap Blaster", kind = "target", uses = 1, cooldown = 0.5, range = 120, coneDeg = 9,
		action = "act_aim", ui = { action = "act_aim", rarity = "Epic", verb = "swap places with who you aim at" },
		color = Color3.fromRGB(175, 120, 255),
		desc = "Aim at someone and click to swap places with them.",
		anims = { idle = "HoldShared", use = "GunFire", equip = "HoldSharedEquip" },
		sounds = { use = "Swap", equip = "Equip" },
		bot = { range = 110 },
	},
	-- 11. TURBO SODA: v229 Energy Drink (effect "energy"): 8 s of speed x1.35 and jump x1.5. Sprint pauses during it.
	TurboSoda = {
		tool = "Turbo Soda", kind = "self", effect = "energy", uses = 1, cooldown = 0.5, useTime = 0.75,
		duration = 8, speedMult = 1.35, jumpMult = 1.5,
		action = "act_drink", ui = { action = "act_drink", rarity = "Common", verb = "run faster and jump higher for 8 s" },
		color = Color3.fromRGB(140, 235, 70),
		desc = "Drink it: run 35% faster and jump 50% higher for 8 s.",
		anims = { idle = "HoldShared", use = "Drink", equip = "HoldSharedEquip" },
		sounds = { use = "Drink", open = "CanOpen", done = "PowerUp", equip = "Equip" },
		bot = {},
	},
	-- 12. BLACK HOLE BOMB: v229 Gravity Bomb. Pull 16 studs for 1.1 s, then pop 20-36. Owner immune (was "blast").
	BlackHoleBomb = {
		tool = "Black Hole Bomb", kind = "throw", uses = 1, cooldown = 0.8, chargeTime = 0.55, minCharge = 0.4,
		proj = { speedMin = 45, speedMax = 90, gravity = 60, radius = 0.7, life = 3.5, visual = "GravityBomb",
			onHit = "gravity", pullRadius = 16, pullTime = 1.1, pullSpeed = 21, blastRadius = 9, blastMax = 36, blastMin = 20, lift = 0.6,
			trail = Color3.fromRGB(170, 110, 255), glow = Color3.fromRGB(150, 80, 255) },
		action = "act_throw", ui = { action = "act_throw", rarity = "Epic", verb = "pulls everyone in, then pops them out" },
		color = Color3.fromRGB(140, 80, 230),
		desc = "Throw it: a mini black hole PULLS everyone nearby in for a second, then pops them all out.",
		anims = { idle = "HoldShared", charge = "ThrowCharge", fire = "ThrowRelease", equip = "HoldSharedEquip" },
		sounds = { charge = nil, fire = "Throw", hit = "Pow", equip = "Equip", hum = "GravHum" },
		bot = { range = 75, min = 19, minCharge = 0.55, maxCharge = 1.0 },
	},
	-- 13. BANANA PEEL: v229 numbers, owner immune (was "grace").
	-- v329 (the owner: "you should be able to throw the banana and if it hits someone it knocks them back just a little though but
	-- if it doesn't it just hits the floor"): THROWN like the Fireball. Hits someone = a SMALL knock (14, lift 0.2: the Sword is
	-- 40, the Slam Hammer 38) and the peel is used up; misses = it lands and is the same slip trap there (same v328 model), set
	-- down 1.5x bigger (3.31 -> 4.97 studs wide) with the slip area scaled the same (radius 2.0 -> 3.0). Slip numbers unchanged.
	-- Bots still drop it ahead (phase "use").
	BananaPeel = {
		tool = "Banana Peel", kind = "throw", uses = 2, cooldown = 0.6, useTime = 0.25, chargeTime = 0.5, minCharge = 0.4,
		proj = { speedMin = 40, speedMax = 85, gravity = 60, radius = 0.6, life = 3.5, visual = "BananaPeelThrown", spin = 540,
			onHit = "peel", knock = 14, lift = 0.2, trail = Color3.fromRGB(255, 210, 30) },
		place = { kind = "banana", ahead = 3, armTime = 0.5, life = 30, radius = 3.0, slip = 38, lift = 0.15, stun = 0.9, maxPerOwner = 2,
			scale = 3.823, scaleY = 2.2 }, -- v330: the new 1.3-stud model is scaled to the same 4.97-wide placed peel (2 studs tall)
		action = "act_throw", ui = { action = "act_throw", rarity = "Common", verb = "small knock, or a slip trap where it lands" },
		color = Color3.fromRGB(250, 220, 70),
		desc = "Throw it (2 peels). Hit someone = a small knock back. Miss = it lands as a slip trap: whoever steps on it slides away. Never you.",
		anims = { idle = "HoldShared", charge = "ThrowCharge", fire = "ThrowRelease", use = "ThrowRelease", equip = "HoldSharedEquip" },
		sounds = { fire = "Throw", use = "Throw", hit = "Whoosh", equip = "Equip" },
		bot = { use = "self" },
	},
	-- 14. FREEZE RAY: v229 numbers. Frozen 1.5 s; the next hit shatters the ice (x1.4). Shielded = fizzle, charge kept.
	FreezeRay = {
		tool = "Freeze Ray", kind = "target", effect = "freeze", uses = 2, cooldown = 1.5, range = 45, coneDeg = 12,
		duration = 1.5, shatter = 1.4,
		action = "act_aim", ui = { action = "act_aim", rarity = "Rare", verb = "freeze them, then shatter the ice" },
		color = Color3.fromRGB(120, 220, 255),
		desc = "Freeze someone in a block of ice for 1.5 s. Hit the ice and it shatters, sending them flying - and their fresh cracks need a moment before ice can hold them again! 2 zaps.",
		anims = { idle = "HoldShared", use = "GunFire", equip = "HoldSharedEquip" },
		sounds = { use = "Zap", equip = "Equip" },
		bot = { use = "zap", range = 42 },
	},
}

-- v194 flight tables (same numbers as v229 for each ancestor): merged into Items[id].proj below, so the server
-- (authoritative hits), the aim arc, every client's projectile visual and the bots all fly the same numbers.
Defs.Ballistics = {
	Hookshot = { speedMin = 125, speedMax = 150, gravity = 0, assist = 1, cat = "straight", why = "Claw fired on a cable: straight line to the spot you point at." },
	Longbow = { speedMin = 60, speedMax = 175, gravity = 12, assist = 1, cat = "precise", why = "Arrow: fast and fin-stabilised. Slight visible arc, fully corrected." },
	Fireball = { speedMin = 45, speedMax = 95, gravity = 18, assist = 1, cat = "precise", why = "Magic fireball: magic carries it, a gentle sag that is fully corrected." },
	BlackHoleBomb = { speedMin = 45, speedMax = 90, gravity = 60, assist = 0.4, cat = "lob", why = "Grenade-style bomb: real grenade arc." },
	BananaPeel = { speedMin = 40, speedMax = 85, gravity = 60, assist = 0.4, cat = "lob", why = "v329 thrown peel: a soft lob like the bomb." },
	LaunchPad = { speedMin = 35, speedMax = 75, gravity = 65, assist = 0.4, cat = "lob", why = "v329 thrown pad: a heavier lob." },
}
for id, b in pairs(Defs.Ballistics) do
	local it = Defs.Items[id]
	local p = it and it.proj
	if p then
		p.speedMin, p.speedMax, p.gravity, p.assist, p.aimCat = b.speedMin, b.speedMax, b.gravity, b.assist, b.cat
	end
end

Defs.ByTool = {}
for id, d in pairs(Defs.Items) do
	d.id = id
	Defs.ByTool[d.tool] = id
end

function Defs.get(id) return Defs.Items[id] end
function Defs.idForTool(tool)
	if not tool then return nil end
	local a = tool:GetAttribute("ItemId")
	if a and Defs.Items[a] then return a end
	return Defs.ByTool[tool.Name]
end

Defs.Sounds = { -- every id checked live in this place (AssetTypeId 3, PreloadAsync Success, TimeLength > 0)
	Equip = { id = "rbxassetid://17208323435", vol = 0.45 },
	Unsheath = { id = "rbxassetid://9119742750", vol = 0.4 },
	BowDraw = { id = "rbxassetid://9125405369", vol = 0.35 },
	BowFire = { id = "rbxassetid://9114000974", vol = 0.55 },
	ArrowHit = { id = "rbxassetid://9113162463", vol = 0.6 },
	SwordSwing = { id = "rbxassetid://9120742729", vol = 0.5 },
	SwordHit = { id = "rbxassetid://9119746598", vol = 0.6 },
	CanOpen = { id = "rbxassetid://6315580910", vol = 0.55 },
	Drink = { id = "rbxassetid://9114172109", vol = 0.5 },
	PowerUp = { id = "rbxassetid://9116422213", vol = 0.45 },
	ShieldUp = { id = "rbxassetid://9116418035", vol = 0.4 },
	ShieldBlock = { id = "rbxassetid://9119072674", vol = 0.5 },
	Swap = { id = "rbxassetid://9116421550", vol = 0.55 },
	HitMarker = { id = "rbxassetid://87437544236708", vol = 0.3 },
	Whoosh = { id = "rbxassetid://9126229490", vol = 0.4 },
	Punch = { id = "rbxassetid://9117969687", vol = 0.6 },
	Pow = { id = "rbxassetid://9117969892", vol = 0.6 },
	Throw = { id = "rbxassetid://9126229490", vol = 0.45 },
	SnowHit = { id = "rbxassetid://9119312304", vol = 0.6 },
	Fire = { id = "rbxassetid://9114446852", vol = 0.5 },
	Boom = { id = "rbxassetid://9117982785", vol = 0.55 },
	Fuse = { id = "rbxassetid://9119165650", vol = 0.4 },
	TrapSnap = { id = "rbxassetid://121048689086757", vol = 0.6 },
	Flap = { id = "rbxassetid://9120776015", vol = 0.45 },
	Sling = { id = "rbxassetid://9119215650", vol = 0.55 },
	Warp = { id = "rbxassetid://9125648137", vol = 0.5 },
	Rocket = { id = "rbxassetid://12222065", vol = 0.5 },
	Pan = { id = "rbxassetid://9125782644", vol = 0.6 },
	BatHit = { id = "rbxassetid://9125380872", vol = 0.6 },
	Pickup = { id = "rbxassetid://17208319162", vol = 0.4 },
	ArrowWhoosh = { id = "rbxassetid://9113166206", vol = 0.35 },
	-- v107 (checked live in this place: AssetTypeId 3, PreloadAsync Success; loudness measured)
	Squeak = { id = "rbxassetid://9125994570", vol = 0.5 }, -- ProSoundEffects squeeze toy, 0.5 s
	Boing = { id = "rbxassetid://2772396665", vol = 0.38 }, -- cartoon jump boing, 0.8 s
	Reel = { id = "rbxassetid://9114452629", vol = 0.6 }, -- ProSoundEffects fishing reel, 1.3 s
	-- v111 (ProSoundEffects, checked live in this place: AssetTypeId 3, PreloadAsync Success)
	Chain = { id = "rbxassetid://9113763590", vol = 0.45 }, -- chain rattle, 0.9 s (grapple)
	Bubbles = { id = "rbxassetid://9112872239", vol = 0.5 }, -- small bubbles pop, 0.8 s
	BubblePop = { id = "rbxassetid://9113263647", vol = 0.45 }, -- balloon pop, 0.5 s
	Wind = { id = "rbxassetid://9114374049", vol = 0.5 }, -- airy whooshes, 2.2 s
	GravHum = { id = "rbxassetid://9125550012", vol = 0.4 }, -- slow pulsing energy hum (stopped when the well pops)
	Zap = { id = "rbxassetid://9114237487", vol = 0.45 }, -- v112 electric arcing (Lightning Staff)
	Thunder = { id = "rbxassetid://9126082854", vol = 0.35 }, -- v112 synth thunder crack
	Whip = { id = "rbxassetid://9113611449", vol = 0.5 }, -- v113 light whip crack (Lasso)
	Splat = { id = "rbxassetid://9117283181", vol = 0.55 }, -- v113 watery splat (Glue Bomb)
	Shrink = { id = "rbxassetid://9117869243", vol = 0.5 }, -- v113 power down (Shrink Ray)
	Drum = { id = "rbxassetid://9125514370", vol = 0.35, speed = 0.9 }, -- v113 tom drum single hit, -10 LUFS peak (Thunder Drum)
}

Defs.Anims = {
	R6 = {
		BatSwing = "rbxassetid://97756526655747",
		BowDraw = "rbxassetid://114205185379393",
		BowEquip = "rbxassetid://73413276146504",
		BowFire = "rbxassetid://126057539544937",
		BowIdle = "rbxassetid://84818351078376",
		BoxIdle = "rbxassetid://99341584175309",
		Drink = "rbxassetid://111889892023887",
		FeatherUse = "rbxassetid://85823298184446",
		GunEquip = "rbxassetid://95659442714361",
		GunFire = "rbxassetid://86895644613558",
		GunIdle = "rbxassetid://86409604307242",
		HammerSlam = "rbxassetid://131566131220537",
		HoldEquip = "rbxassetid://116284602648909",
		HoldIdle = "rbxassetid://99102198505126",
		LBowDraw = "rbxassetid://116936649256584",
		LBowEquip = "rbxassetid://103897330877436",
		LBowFire = "rbxassetid://108886293338625",
		LBowIdle = "rbxassetid://123584864271717",
		LSlingDraw = "rbxassetid://74697180944556",
		LSlingEquip = "rbxassetid://131684113063779",
		LSlingFire = "rbxassetid://137612276608781",
		LSlingIdle = "rbxassetid://77104442528547",
		Punch = "rbxassetid://134346064154728",
		ShieldBlock = "rbxassetid://113520980641499",
		ShieldEquip = "rbxassetid://103764976381160",
		ShieldIdle = "rbxassetid://106660350106837",
		SpearIdle = "rbxassetid://97088117549244",
		SpearThrust = "rbxassetid://135569406444629",
		SwordEquip = "rbxassetid://139698509123743",
		SwordIdle = "rbxassetid://106947771345217",
		SwordSlash1 = "rbxassetid://133036783858316",
		SwordSlash2 = "rbxassetid://93294264712633",
		ThrowCharge = "rbxassetid://139665218779670",
		ThrowEquip = "rbxassetid://98078565840178",
		ThrowIdle = "rbxassetid://73917839781222",
		ThrowRelease = "rbxassetid://137534543761710",
		HoldShared = "rbxassetid://90561316656933", -- v326 (the owner Oct 18): ONE shared item hold, keys ONLY the right shoulder (Action, loop)
		HoldSharedEquip = "rbxassetid://105768628908554", -- v326: its 0.3 s raise (Action2, right shoulder only)
	},
	R15 = {
		BatSwing = "rbxassetid://100194392427498",
		BowDraw = "rbxassetid://73430009201432",
		BowEquip = "rbxassetid://115805305186887",
		BowFire = "rbxassetid://110752903287156",
		BowIdle = "rbxassetid://104960996395535",
		BoxIdle = "rbxassetid://94968178337669",
		Drink = "rbxassetid://73808426274908",
		FeatherUse = "rbxassetid://126477690203894",
		GunEquip = "rbxassetid://102964363182835",
		GunFire = "rbxassetid://125909131951950",
		GunIdle = "rbxassetid://140502715542680",
		HammerSlam = "rbxassetid://114993850618247",
		HoldEquip = "rbxassetid://101880291586314",
		HoldIdle = "rbxassetid://110555180261912",
		LBowDraw = "rbxassetid://108814945239666",
		LBowEquip = "rbxassetid://79883811049932",
		LBowFire = "rbxassetid://94498829118503",
		LBowIdle = "rbxassetid://124093300934869",
		LSlingDraw = "rbxassetid://123496476127542",
		LSlingEquip = "rbxassetid://96924022542945",
		LSlingFire = "rbxassetid://134652239028077",
		LSlingIdle = "rbxassetid://138759861750269",
		Punch = "rbxassetid://83016303915761",
		ShieldBlock = "rbxassetid://104350781607690",
		ShieldEquip = "rbxassetid://96074295898778",
		ShieldIdle = "rbxassetid://114624412729470",
		SpearIdle = "rbxassetid://76519316906783",
		SpearThrust = "rbxassetid://72605161886030",
		SwordEquip = "rbxassetid://87901736652688",
		SwordIdle = "rbxassetid://133551626001931",
		SwordSlash1 = "rbxassetid://104993169141017",
		SwordSlash2 = "rbxassetid://107278817280429",
		ThrowCharge = "rbxassetid://91900084482488",
		ThrowEquip = "rbxassetid://82215949422261",
		ThrowIdle = "rbxassetid://76970815065310",
		ThrowRelease = "rbxassetid://109822983715711",
		HoldShared = "rbxassetid://110555180261912", -- v326: R15 stand-in (the game runs R6; the shared hold is authored for R6)
		HoldSharedEquip = "rbxassetid://101880291586314", -- v326
	},
}


-- ===================== [ItemsLab] the lab weapons (assistant items lab, lane B, Oct 15 2026) =====================
-- Six weapons from the owner's low-poly weapon pack, each with its own mechanic. kind = "lab": ItemClient leaves their input
-- alone (LabItemsClient drives them), v2 = true routes the server action to ItemHandler.v2Perform -> LabItemsServer.
-- Numbers are in each entry's `lab` table. Pushes go through ItemHandler.push (the game's knockback, untouched).
do
	local LAB = {
		ThunderBat = {
			-- v286 (the owner 4:05 PM Oct 15): a "crazy" melee keeps ammo and EVERY swing costs one, hit or miss (LabItemsServer)
			tool = "Thunder Bat", kind = "lab", v2 = true, uses = 6, cooldown = 1.0,
			action = "act_sword", ui = { action = "act_sword", rarity = "Epic", verb = "hold to charge, let go to SMASH" },
			color = Color3.fromRGB(255, 214, 40),
			desc = "Hold to charge, let go to swing. A full charge calls lightning on whoever you hit, with a shockwave and a chain to the next enemy. 6 swings, hit or miss.",
			anims = { idle = "HoldShared", equip = "HoldSharedEquip", charge = "LabBatCharge", swing = { "LabBatSwing" } },
			sounds = { equip = "Equip" },
			lab = { mech = "thunderbat", chargeTime = 0.9, cooldown = 1.0, impact = 0.1, range = 9, arcDot = 0.15,
				knockMin = 30, knockMax = 56, liftMin = 0.4, liftMax = 0.6, ringRadius = 7, ringKnock = 26, chainRange = 14, chainKnock = 34 },
			bot = { use = "melee", range = 8 },
		},
		FrostAxe = {
			tool = "Frost Axe", kind = "lab", v2 = true, uses = 4, cooldown = 0.4,
			action = "act_throw", ui = { action = "act_throw", rarity = "Rare", verb = "throw it: it freezes, then comes back" },
			color = Color3.fromRGB(140, 215, 255),
			desc = "Throw it and it spins out and boomerangs back. On the way out it FREEZES whoever it hits for 1 s; on the way back it smashes them. 4 throws.",
			anims = { idle = "HoldShared", equip = "HoldSharedEquip", swing = { "LabAxeThrow" } },
			sounds = { equip = "Equip" },
			lab = { mech = "frostaxe", speedOut = 72, outTime = 0.5, speedBack = 80, maxFlight = 1.9, catchRadius = 3.5, catchCooldown = 0.35,
				hitRadius = 3.2, freeze = 1.0, shatter = 1.35, backKnock = 30, backLift = 0.35 },
			bot = { use = "melee", range = 30 },
		},
		ShadowKnife = {
			-- v286 (the owner 4:05 PM Oct 15): a "crazy" melee keeps ammo; the miss (the shadow dash) costs one too (LabItemsServer)
			tool = "Shadow Knife", kind = "lab", v2 = true, uses = 4, cooldown = 1.4,
			action = "act_dash", ui = { action = "act_dash", rarity = "Epic", verb = "blink behind someone and stab" },
			color = Color3.fromRGB(176, 92, 255),
			desc = "Click: blink BEHIND the nearest enemy in front of you and stab them back the way you came. Nobody close? A quick shadow dash. 4 uses (a dash counts).",
			anims = { idle = "HoldShared", equip = "HoldSharedEquip", swing = { "LabKnifeStab" } },
			sounds = { equip = "Unsheath" },
			lab = { mech = "shadowknife", range = 24, coneDot = 0.55, behind = 3, stabDelay = 0.1, knock = 46, lift = 0.4, cooldown = 1.4,
				dashSpeed = 62, dashTime = 0.18, dashCooldown = 0.9 },
			bot = { use = "melee", range = 18 },
		},
		MagmaWrench = {
			tool = "Magma Wrench", kind = "lab", v2 = true, uses = 3, cooldown = 1.8,
			action = "act_slam", ui = { action = "act_slam", rarity = "Epic", verb = "SLAM: a line of fire geysers" },
			color = Color3.fromRGB(255, 110, 30),
			desc = "Wind up and SLAM: a line of 4 fire geysers bursts out in front of you and pops everyone it catches up into the air. 3 slams.",
			anims = { idle = "HoldShared", equip = "HoldSharedEquip", swing = { "LabWrenchSlam" } },
			sounds = { equip = "Equip" },
			lab = { mech = "magmawrench", windup = 0.38, count = 4, first = 4.5, gap = 4.6, step = 0.08, radius = 4.2, height = 9,
				knock = 34, lift = 0.95, cooldown = 1.8 },
			bot = { use = "melee", range = 14 },
		},
		-- (v360) CYCLONE MACHETE left the roster: a never-ending copy of the Slam Hammer's blast all around you.
		WindSword = {
			-- v286 (the owner 4:05 PM Oct 15): a basic melee = NO ammo, only its cooldown (was uses = 6); never runs out
			tool = "Wind Sword", kind = "lab", v2 = true, uses = 0, cooldown = 0.9,
			action = "act_wind", ui = { action = "act_wind", rarity = "Rare", verb = "slash a wind wave forward" },
			color = Color3.fromRGB(110, 235, 205),
			desc = "Slash: hits close up AND sends a wide wind wave forward that shoves everyone it passes. No ammo: just a cooldown.",
			anims = { idle = "HoldShared", equip = "HoldSharedEquip", swing = { "LabSwordSlash" } },
			sounds = { equip = "Unsheath" },
			lab = { mech = "windsword", impact = 0.08, range = 8, arcDot = 0.3, maxTargets = 3, knock = 34, lift = 0.4, cooldown = 0.9,
				waveSpeed = 70, waveRange = 42, waveHalfWidth = 5.5, waveHeight = 6, waveKnock = 30, waveLift = 0.3 },
			bot = { use = "melee", range = 16 },
		},
	}
	-- animations: the lab's own (uploaded R6 + R15 KeyframeSequences); until an id exists, a close existing one stands in
	local ANIM = {
		R6 = { LabBatIdle = "SwordIdle", LabBatCharge = "BatSwing", LabBatSwing = "BatSwing", LabAxeIdle = "SwordIdle", LabAxeThrow = "ThrowRelease",
			LabKnifeIdle = "SwordIdle", LabKnifeStab = "SpearThrust", LabWrenchIdle = "SwordIdle", LabWrenchSlam = "HammerSlam",
			LabSwordIdle = "SwordIdle", LabSwordSlash = "SwordSlash1", LabMacheteIdle = "SwordIdle", LabMacheteSpin = "SwordSlash1" },
	}
	ANIM.R15 = ANIM.R6
	local LAB_ANIM_IDS = { -- the lab's own KeyframeSequences (anims_spec_lab.json), uploaded + Approved Oct 15 2026
		R6 = { LabAxeIdle = "rbxassetid://89219471618534", LabAxeThrow = "rbxassetid://80893648294656", LabBatCharge = "rbxassetid://105453346201293", LabBatIdle = "rbxassetid://83635439612834", LabBatSwing = "rbxassetid://111466433028058", LabKnifeIdle = "rbxassetid://82957710528744", LabKnifeStab = "rbxassetid://109889176796481", LabMacheteIdle = "rbxassetid://115327758763962", LabMacheteSpin = "rbxassetid://102335050254715", LabSwordIdle = "rbxassetid://129254054314297", LabSwordSlash = "rbxassetid://132404485940502", LabWrenchIdle = "rbxassetid://138878629788734", LabWrenchSlam = "rbxassetid://120652649285973" },
		R15 = { LabAxeIdle = "rbxassetid://133781072694753", LabAxeThrow = "rbxassetid://93118975602294", LabBatCharge = "rbxassetid://123787586571611", LabBatIdle = "rbxassetid://130837138686870", LabBatSwing = "rbxassetid://138057186705635", LabKnifeIdle = "rbxassetid://99173019136387", LabKnifeStab = "rbxassetid://95982043239686", LabMacheteIdle = "rbxassetid://129594120313427", LabMacheteSpin = "rbxassetid://108463735494394", LabSwordIdle = "rbxassetid://93681942543567", LabSwordSlash = "rbxassetid://73418473661349", LabWrenchIdle = "rbxassetid://109318877669439", LabWrenchSlam = "rbxassetid://113702686938970" },
	}
	for rig, map in pairs(ANIM) do
		Defs.Anims[rig] = Defs.Anims[rig] or {}
		for name, stand in pairs(map) do
			if not Defs.Anims[rig][name] then Defs.Anims[rig][name] = LAB_ANIM_IDS[rig][name] or Defs.Anims[rig][stand] end
		end
	end
	Defs.Sounds = Defs.Sounds or {}
	local SND = {
		LabSwing = { id = "rbxassetid://9120742729", vol = 0.55 }, LabBatWhack = { id = "rbxassetid://9125380872", vol = 0.6 },
		LabZap = { id = "rbxassetid://9114277757", vol = 0.55 }, LabThunder = { id = "rbxassetid://9126082854", vol = 0.5 },
		LabArc = { id = "rbxassetid://9114237705", vol = 0.35 }, LabThrow = { id = "rbxassetid://9126229490", vol = 0.35 },
		LabFreeze = { id = "rbxassetid://9125611419", vol = 0.6 }, LabIceCrack = { id = "rbxassetid://9114858583", vol = 0.55 },
		LabBlink = { id = "rbxassetid://9125648137", vol = 0.45 }, LabStab = { id = "rbxassetid://9116197517", vol = 0.7 },
		LabClang = { id = "rbxassetid://9125672562", vol = 0.45 }, LabFire = { id = "rbxassetid://9117985933", vol = 0.55 },
		LabWind = { id = "rbxassetid://9120769331", vol = 0.45 }, LabWhirl = { id = "rbxassetid://9120769331", vol = 0.55 }, LabPow = { id = "rbxassetid://9117969892", vol = 0.45 },
	}
	for k, v in pairs(SND) do if not Defs.Sounds[k] then Defs.Sounds[k] = v end end
	Defs.LabOrder = { "ThunderBat", "FrostAxe", "ShadowKnife", "MagmaWrench", "WindSword" }
	for _, id in ipairs(Defs.LabOrder) do
		local d = LAB[id]
		d.id = id
		Defs.Items[id] = d
		Defs.ByTool[d.tool] = id
		local seen = false
		for _, o in ipairs(Defs.Order) do if o == id then seen = true end end
		if not seen then table.insert(Defs.Order, id) end
	end
end
-- ===================== [/ItemsLab] =====================
-- ===================== [ItemsLabR4] lab weapons, round 4 (assistant items lab, lane B, Oct 15 2026) =====================
-- Three more lab items in the same framework (kind = "lab", v2 = true): LabItemsR4Server adds their mechanics to
-- LabItemsServer's handler table, LabItemsR4Client drives them through LabItemsClient's extension hooks.
do
	local LAB4 = {
		BubbleWand = {
			tool = "Bubble Wand", kind = "lab", v2 = true, uses = 3, cooldown = 1.5,
			action = "act_aim", ui = { action = "act_aim", rarity = "Epic", verb = "blow a bubble that traps them and floats off" },
			color = Color3.fromRGB(255, 122, 217),
			desc = "Blow a big wobbly bubble. Whoever it touches gets trapped inside, lifted up and floated away for 1.5 s, then POP! They can wiggle the drift a little while they float. 3 bubbles.",
			anims = { idle = "HoldShared", equip = "HoldSharedEquip", swing = { "LabWandCast" } },
			sounds = { equip = "Equip" },
			lab = { mech = "bubblewand", castDelay = 0.15, speed = 30, range = 40, hitRadius = 3.4, trapTime = 1.5, rise = 7, riseTime = 0.5,
				drift = 6.5, escape = 5, popKnock = 24, popLift = 0.3, cooldown = 1.5 },
			bot = { use = "melee", range = 26 },
		},
		CometGauntlet = {
			tool = "Comet Gauntlet", kind = "lab", v2 = true, uses = 3, cooldown = 2.0,
			action = "act_slam", ui = { action = "act_slam", rarity = "Epic", verb = "LEAP to a pillar and crash down like a comet" },
			color = Color3.fromRGB(255, 150, 40),
			desc = "Leap high toward where you aim and crash down like a comet: a shockwave blasts everyone around where you land. Never jumps you into the water if there's ground ahead. 3 leaps.",
			anims = { idle = "HoldShared", equip = "HoldSharedEquip", swing = { "LabGauntletLeap" }, slam = "LabGauntletSlam" },
			sounds = { equip = "Equip" },
			lab = { mech = "comet", maxDist = 26, minDist = 6, stepDist = 2, upTol = 9, downTol = 14, flight = 0.55, flightPerStud = 0.012,
				apex = 7, apexPerStud = 0.15, maxFlight = 1.3, radius = 9, height = 7, knock = 36, lift = 0.55, cooldown = 2.0 },
			bot = { use = "melee", range = 16 },
		},
		SpringGlove = {
			-- v286 (the owner 4:05 PM Oct 15): a basic melee = NO ammo, only its cooldown (was uses = 5); never runs out
			tool = "Spring Glove", kind = "lab", v2 = true, uses = 0, cooldown = 1.1,
			action = "act_sword", ui = { action = "act_sword", rarity = "Rare", verb = "punch across the gap with a spring glove" },
			color = Color3.fromRGB(255, 70, 70),
			desc = "Click: a boxing glove shoots out on a spring and KAPOWs whoever is in its path, up to 16 studs away, even across the gap to the next pillar. No ammo: just a cooldown.",
			anims = { idle = "HoldShared", equip = "HoldSharedEquip", swing = { "LabGlovePunch" } },
			sounds = { equip = "Equip" },
			lab = { mech = "springglove", reach = 16, width = 2.6, outTime = 0.11, holdTime = 0.06, backTime = 0.18, maxTargets = 2,
				knock = 44, knock2 = 34, lift = 0.35, cooldown = 1.1 },
			bot = { use = "melee", range = 14 },
		},
	}
	local ANIM4 = { R6 = { LabWandIdle = "SwordIdle", LabWandCast = "ThrowRelease", LabGauntletIdle = "SwordIdle", LabGauntletLeap = "HammerSlam",
		LabGauntletSlam = "HammerSlam", LabGloveIdle = "SwordIdle", LabGlovePunch = "SpearThrust" } }
	ANIM4.R15 = ANIM4.R6
	local LAB4_ANIM_IDS = {
		R6 = { LabGauntletIdle = "rbxassetid://95428203383414", LabGauntletLeap = "rbxassetid://136644127967379", LabGauntletSlam = "rbxassetid://134428393253217", LabGloveIdle = "rbxassetid://73794377484213", LabGlovePunch = "rbxassetid://122884645686549", LabWandCast = "rbxassetid://109693751421492", LabWandIdle = "rbxassetid://128690542808031" },
		R15 = { LabGauntletIdle = "rbxassetid://74336269231475", LabGauntletLeap = "rbxassetid://122096684850468", LabGauntletSlam = "rbxassetid://110162765695524", LabGloveIdle = "rbxassetid://116062229217076", LabGlovePunch = "rbxassetid://131961200600966", LabWandCast = "rbxassetid://119983138606369", LabWandIdle = "rbxassetid://87845267118704" },
	}
	for rig, map in pairs(ANIM4) do
		Defs.Anims[rig] = Defs.Anims[rig] or {}
		for name, stand in pairs(map) do
			if not Defs.Anims[rig][name] then Defs.Anims[rig][name] = LAB4_ANIM_IDS[rig][name] or Defs.Anims[rig][stand] end
		end
	end
	Defs.LabOrderR4 = { "BubbleWand", "CometGauntlet", "SpringGlove" }
	Defs.LabOrder = Defs.LabOrder or {}
	for _, id in ipairs(Defs.LabOrderR4) do
		local d = LAB4[id]
		d.id = id
		Defs.Items[id] = d
		Defs.ByTool[d.tool] = id
		local seen, seenL = false, false
		for _, o in ipairs(Defs.Order) do if o == id then seen = true end end
		if not seen then table.insert(Defs.Order, id) end
		for _, o in ipairs(Defs.LabOrder) do if o == id then seenL = true end end
		if not seenL then table.insert(Defs.LabOrder, id) end
	end
end
-- ===================== [/ItemsLabR4] =====================
-- SHORT one-line descriptions (BackpackUI hover tooltip; the ItemsV2 receive card shows ui.verb).
Defs.ShortDesc = {}
for id, d in pairs(Defs.Items) do
	local v = d.ui and d.ui.verb or ""
	Defs.ShortDesc[id] = (v:sub(1, 1):upper() .. v:sub(2))
end

-- Owner safety (ITEMS-REBUILD rule 7): NO item ever affects its owner. v229 had Fireball / Gravity Bomb as "blast" and
-- Banana Peel as "grace"; the rebuild drops them all. (The Launch Pad still launches its owner if they CHOOSE to step on it:
-- that is the pad itself, not an AOE.) CombatUtil reads these through ItemDefs.
Defs.SelfGrace = 1.0
Defs.SelfAffect = {}
Defs.SelfLeaveR = {}

-- ===================== [ItemRevamp] the existing items' new look (assistant items lab, item revamp, Oct 15 2026) =====================
-- VISUALS ONLY: new use animations for the revamped items and the RevampFX look table. No mechanic, damage, knockback,
-- cooldown or uses value is touched (test_revamp.luau compares every item field before/after).
do
	local RVIDS = { ["R15"] = { ["RvDrink"] = "rbxassetid://120262538595665", ["RvGunFire"] = "rbxassetid://89208590539902", ["RvHammerSlam"] = "rbxassetid://72618405171062", ["RvHammerSlamB"] = "rbxassetid://93788066132284", ["RvLBowFire"] = "rbxassetid://105021582029660", ["RvPlace"] = "rbxassetid://74879330019939", ["RvSwordSlash1"] = "rbxassetid://115260769163984", ["RvSwordSlash2"] = "rbxassetid://123357418257026", ["RvThrowCharge"] = "rbxassetid://72389198730794", ["RvThrowRelease"] = "rbxassetid://120077489330316" }, ["R6"] = { ["RvDrink"] = "rbxassetid://82348952423984", ["RvGunFire"] = "rbxassetid://90016182554204", ["RvHammerSlam"] = "rbxassetid://139792576581415", ["RvHammerSlamB"] = "rbxassetid://85326216946440", ["RvLBowFire"] = "rbxassetid://120824558637419", ["RvPlace"] = "rbxassetid://138328884251830", ["RvSwordSlash1"] = "rbxassetid://98564309425304", ["RvSwordSlash2"] = "rbxassetid://78554426086757", ["RvThrowCharge"] = "rbxassetid://118747453949161", ["RvThrowRelease"] = "rbxassetid://96339958263064" } }
	local REMAP = { ["BananaPeel"] = { ["use"] = "RvPlace", ["charge"] = "RvThrowCharge", ["fire"] = "RvThrowRelease" }, ["BlackHoleBomb"] = { ["charge"] = "RvThrowCharge", ["fire"] = "RvThrowRelease" }, ["Fireball"] = { ["charge"] = "RvThrowCharge", ["fire"] = "RvThrowRelease" }, ["FreezeRay"] = { ["use"] = "RvGunFire" }, ["Hookshot"] = { ["fire"] = "RvGunFire" }, ["LaunchPad"] = { ["use"] = "RvPlace", ["charge"] = "RvThrowCharge", ["fire"] = "RvThrowRelease" }, ["Longbow"] = { ["fire"] = "RvLBowFire" }, ["SlamHammer"] = { ["swing"] = { "RvHammerSlamB" } }, ["SwapBlaster"] = { ["use"] = "RvGunFire" }, ["Sword"] = { ["swing"] = { "RvSwordSlash1", "RvSwordSlash2" } }, ["TurboSoda"] = { ["use"] = "RvDrink" } }
	for rig, t in pairs(RVIDS) do
		Defs.Anims[rig] = Defs.Anims[rig] or {}
		for n, idv in pairs(t) do Defs.Anims[rig][n] = idv end
	end
	for id, m in pairs(REMAP) do
		local d = Defs.Items[id]
		if d and d.anims then
			for k, v in pairs(m) do
				local names = type(v) == "table" and v or { v }
				local ok = true
				for _, n in ipairs(names) do if not (RVIDS.R6[n] and RVIDS.R15[n]) then ok = false end end
				if ok then d.anims[k] = v end
			end
		end
	end
	local C = Color3.fromRGB
	Defs.Revamp = {
		Sword = { color = C(53, 238, 255), hot = C(220, 255, 255), word = "SLASH!", tex = "streak", n = 12 },
		SlamHammer = { color = C(255, 138, 30), hot = C(255, 224, 122), word = "BONK!", tex = "glow", n = 16, bigAt = 30,
			slam = { color = C(255, 138, 30), hot = C(255, 224, 122), r = 8, at = 0.45, word = "SLAM!" },
			trailAnims = { "RvHammerSlamB" }, trailDur = 0.6 },
		Longbow = { color = C(107, 255, 142), hot = C(232, 255, 232), word = "THWACK!", tex = "star", n = 12, bigAt = 45 },
		Fireball = { color = C(255, 122, 26), hot = C(255, 224, 112), word = "BURN!", tex = "glow", n = 14,
			boom = { color = C(255, 106, 18), hot = C(255, 224, 112), word = "KABOOM!", tex = "glow" } },
		FreezeRay = { color = C(92, 242, 255), hot = C(232, 255, 255), word = "FROZEN!", tex = "snow", n = 14,
			zap = { color = C(92, 242, 255), hot = C(232, 255, 255), tex = "snow" } },
		Hookshot = { color = C(71, 240, 255), hot = C(232, 255, 255), word = "YOINK!", tex = "star", n = 12,
			grapple = { color = C(71, 240, 255), hot = C(255, 197, 49) } },
		SwapBlaster = { color = C(255, 72, 210), hot = C(255, 216, 244), word = "SWAP!", tex = "star", n = 12,
			swap = { color = C(255, 72, 210), color2 = C(71, 240, 255), word = "SWAP!" } },
		BlackHoleBomb = { color = C(162, 75, 255), hot = C(255, 184, 240), word = "SHLOOP!", tex = "glow", n = 14,
			gravity = { color = C(162, 75, 255), hot = C(255, 72, 210), word = "SHLOOP!" },
			boom = { color = C(162, 75, 255), hot = C(255, 156, 242), word = "BOOM!", tex = "glow", smoke = C(40, 20, 60) } },
		BananaPeel = { color = C(255, 214, 40), hot = C(255, 246, 200), word = "SLIP!", tex = "star", n = 10, placed = true },
		LaunchPad = { color = C(45, 245, 200), hot = C(224, 255, 246), word = "BOING!", tex = "star", n = 10, placed = true, pad = true },
		Shield = { color = C(71, 240, 255), hot = C(232, 255, 255), word = "BLOCKED!", tex = "star", n = 12, block = true },
		PhoenixFeather = { color = C(255, 130, 30), hot = C(255, 224, 112), word = "FLAP!", tex = "glow", n = 10, flap = true },
		GustFan = { color = C(140, 240, 255), hot = C(240, 255, 255), word = "WHOOSH!", tex = "streak", n = 10, gust = true },
		TurboSoda = { color = C(46, 200, 90), hot = C(184, 255, 200), word = "TURBO!", tex = "glow", n = 10, energy = true },
	}
end
-- ===================== [/ItemRevamp] =====================
-- ===================== [ItemOverhaul v360] the owner's overnight order (Oct 19 2026, 10:46 PM) =====================
-- "some lame items gotta go ... the sword was a good placeholder but now it's gonna be removed ... many items just are either
-- too overpowered or too weak ... I don't want it to lock on players". Plan: files/game/overnight-oct20/DESIGN-PLAN.md.
-- One block on top of the tables above (the numbers here win). Removed items leave the roster and their Tools go to
-- ServerStorage.SOPv360_Removed (kept whole, never deleted). Items are not saved anywhere, so no save changes.
do
	Defs.RemovedIds = { "Sword", "CycloneMachete" } -- v360: out of the roster (entries above removed; kept in SOPv360_Removed)
	local I = Defs.Items
	-- SPRING GLOVE: v360 made it the starter (everyone got it at GO). v367 (the owner 7:53 AM Oct 20: "nobody should start off with
	-- a weapon"): NO starter any more; it is a normal Common drop (weight 10) and counts in the 6-item cap. Unlimited, so it stays medium:
	-- knock 44 (+34 on a 2nd person) at 16 studs every 1.1 s -> 30 on ONE person at 13 studs every 1.3 s.
	local g = I.SpringGlove
	if g then
		g.starter = nil -- v367: nobody gets an item at GO (ItemsV2Server.giveStarter finds no starter and gives nothing)
		g.ui.rarity = "Common" -- v367: a normal drop (was "Starter", outside the drop pool)
		g.cooldown = 1.3
		g.lab.cooldown, g.lab.reach, g.lab.maxTargets, g.lab.knock, g.lab.knock2, g.lab.lift = 1.3, 13, 1, 30, 30, 0.3
		g.desc = "Click: a boxing glove shoots out on a spring and KAPOWs the first person in front of you, up to 13 studs away (even across a small gap). No ammo: just a cooldown."
		g.ui.verb = "punch them with a spring glove"
	end
	-- LONGBOW: the best single hit in the game was a Common with 5 arrows -> Rare, 4 arrows, 20-50
	local b = I.Longbow
	if b then
		b.uses = 4
		b.ui.rarity = "Rare"
		b.proj.knockMin, b.proj.knockMax = 20, 50
		b.desc = "Hold to draw, release to shoot. 4 arrows; a full draw flies far and hits hard."
	end
	-- FIREBALL: small nerf (a Common's blast was almost a blessing's): 24-50 -> 22-44
	if I.Fireball then I.Fireball.proj.blastMin, I.Fireball.proj.blastMax = 22, 44 end
	-- BLACK HOLE BOMB: an Epic's pop was weaker than a Common Fireball: 20-36 -> 24-42
	if I.BlackHoleBomb then I.BlackHoleBomb.proj.blastMin, I.BlackHoleBomb.proj.blastMax = 24, 42 end
	-- GUST FAN: too weak to push anyone off: gusts 9-17 -> 12-20, 3 s -> 4 s of wind (SOPMeterItem)
	local f = I.GustFan
	if f then
		f.gustMin, f.gustMax = 12, 20
		f.desc = "Hold to blow: everyone in front of you is pushed back in steady gusts. 4 s of wind."
	end
	-- THUNDER BAT: 56 + a 26 ring + a 34 chain, 6 times -> 4 swings, 28-46, no ring (Slam Hammer owns the ring), chain 26
	local t = I.ThunderBat
	if t then
		t.uses = 4
		t.lab.knockMin, t.lab.knockMax, t.lab.ringKnock, t.lab.ringRadius, t.lab.chainKnock = 28, 46, 0, 0, 26
		t.desc = "Hold to charge, let go to swing. A full charge calls lightning on whoever you hit and it jumps to the next enemy close to them. 4 swings, hit or miss."
		t.ui.verb = "hold to charge: lightning jumps to the next enemy"
	end
	-- SWAP BLASTER: no more auto-pick in a 9 deg cone (lock-on). It fires a slow purple orb; whoever it HITS swaps with you.
	local s = I.SwapBlaster
	if s then
		s.kind, s.chargeTime, s.minCharge, s.cooldown = "charge", 0.1, 1, 0.5
		s.range, s.coneDeg = nil, nil
		s.proj = { speedMin = 110, speedMax = 110, gravity = 0, assist = 1, aimCat = "straight", radius = 1.2, life = 1.0,
			ball = 1.5, ballColor = Color3.fromRGB(205, 120, 255), onHit = "swapshot",
			trail = Color3.fromRGB(71, 240, 255), glow = Color3.fromRGB(190, 90, 255) }
		s.anims.charge, s.anims.fire = s.anims.use, s.anims.use
		s.sounds.fire = s.sounds.use
		s.desc = "Aim and fire a swap orb: whoever it hits swaps places with you. You have to hit it! 1 shot."
		s.ui.verb = "shoot an orb: whoever it hits swaps with you"
		s.bot = { range = 90, minCharge = 1, maxCharge = 1 }
	end
	-- FREEZE RAY: no more auto-pick in a 12 deg cone. It fires a fast ice bolt; the first person it touches freezes
	-- (1.2 s, was 1.5), and their next hit shatters the ice (x1.4). The only freeze in the game.
	local z = I.FreezeRay
	if z then
		z.kind, z.chargeTime, z.minCharge = "charge", 0.1, 1
		z.range, z.coneDeg = nil, nil
		z.effect = nil
		z.duration = 1.2
		z.proj = { speedMin = 160, speedMax = 160, gravity = 0, assist = 1, aimCat = "straight", radius = 1.0, life = 55 / 160,
			ball = 0.9, ballColor = Color3.fromRGB(170, 240, 255), onHit = "freezebolt",
			trail = Color3.fromRGB(150, 235, 255), glow = Color3.fromRGB(120, 220, 255) }
		z.anims.charge, z.anims.fire = z.anims.use, z.anims.use
		z.sounds.fire = z.sounds.use
		z.desc = "Aim and zap an ice bolt: the first person it hits is frozen for 1.2 s, and their next hit shatters the ice and sends them flying. 2 zaps."
		z.ui.verb = "zap an ice bolt: frozen, then shatter"
		z.bot = { use = "zap", range = 50, minCharge = 1, maxCharge = 1 }
	end
	for _, id in ipairs({ "SwapBlaster", "FreezeRay" }) do
		local p = I[id] and I[id].proj
		if p then Defs.Ballistics[id] = { speedMin = p.speedMin, speedMax = p.speedMax, gravity = 0, assist = 1, cat = "straight", why = "v360 aimed shot (no lock-on)" } end
	end
	for id, d in pairs(I) do
		local v = d.ui and d.ui.verb or ""
		if Defs.ShortDesc then Defs.ShortDesc[id] = (v:sub(1, 1):upper() .. v:sub(2)) end
	end
	Defs.OverhaulVersion = 360
end
-- ===================== [/ItemOverhaul v360] =====================

-- ===================== [ItemOverhaul v361] reworks: every melee its own skill, no auto-target =====================
-- Plan: files/game/overnight-oct20/DESIGN-PLAN.md (Shadow Kunai, Comet Gauntlet, Wind Sword, Frost Axe).
do
	local I = Defs.Items
	-- SHADOW KUNAI (was Shadow Knife, which blinked behind the nearest enemy in a cone by itself = a lock-on). Now you AIM:
	-- throw a kunai; press again within 2.5 s to blink to it (behind whoever it hit, with a stab). The Judas blessing keeps
	-- "teleport behind who you aim at".
	local k = I.ShadowKnife
	if k then
		k.uses, k.cooldown = 3, 1.4
		k.action = "act_throw"
		k.ui.action, k.ui.verb = "act_throw", "throw a kunai, press again to blink to it"
		k.desc = "Throw a kunai straight where you aim (a small hit). Press again within 2.5 s to BLINK to it: behind whoever it hit, with a stab. 3 kunai."
		k.lab = { mech = "shadowknife", kunai = true, speed = 140, range = 50, hitRadius = 2.4, knock = 24, lift = 0.25, window = 2.5,
			behind = 3, stabDelay = 0.1, stabKnock = 30, stabLift = 0.4, cooldown = 1.4, rearm = 0.12, maxY = 0.35 }
		k.aim = { type = "shortfat", width = 0.34, length = 50, color = Color3.fromRGB(190, 120, 255) }
		k.bot = { use = "melee", range = 34 }
	end
	-- COMET GAUNTLET: the leap + landing blast was the Tank's Belly Flop blessing -> a COMET DASH: rocket up to 22 studs in a
	-- straight line (0.35 s); the first person you crash into is punched away (40); a small shockwave where you stop (r5, 18).
	-- Stops on the last ground ahead, so it never throws you into the water.
	local c = I.CometGauntlet
	if c then
		c.ui.verb = "DASH like a comet and punch whoever you hit"
		c.desc = "Rocket forward up to 22 studs like a comet: the first person you crash into gets punched away, and a small shockwave pops where you stop. Stops on the last ground ahead, never off into the water. 3 dashes."
		local L = c.lab
		L.dash = true
		L.maxDist, L.minDist, L.stepDist, L.upTol, L.downTol = 22, 3, 1, 4, 8
		L.flight, L.flightPerStud, L.apex, L.apexPerStud, L.maxFlight = 0.12, 0.0105, 0.8, 0.02, 0.6
		L.radius, L.height, L.knock, L.lift = 5, 5, 18, 0.3
		L.punchRadius, L.punchKnock, L.punchLift = 3.6, 40, 0.45
		c.aim = { type = "dash", width = 3, radius = 2.2, color = Color3.fromRGB(255, 170, 70) }
		c.bot = { use = "melee", range = 20 }
	end
	-- WIND SWORD: PARRY. Tap for a 0.35 s guard: anything that hits you then is cancelled and the attacker is blown away
	-- instead (shots too). Shield = hold to block; this = timing. Ready again in 0.8 s after a parry, 2.5 s after a whiff.
	local w = I.WindSword
	if w then
		w.cooldown = 2.5
		w.ui.verb = "PARRY: time it and the hit bounces back"
		w.desc = "Tap to PARRY: for a split second any item hit on you is cancelled and the attacker gets blasted away instead, even shots! Nail it and it's ready again fast; miss and wait 2.5 s. No ammo."
		w.lab = { mech = "windsword", parry = true, window = 0.35, reflectKnock = 40, reflectLift = 0.45, cooldown = 2.5, parryCooldown = 0.8 }
		w.bot = { use = "melee", range = 12 }
	end
	-- FROST AXE: a pure BOOMERANG (Freeze Ray is the only freeze now). Out: knock 20 + CHILL (40 % slower for 1.5 s);
	-- back: smash 30. 3 throws, 0.8 s.
	local a = I.FrostAxe
	if a then
		a.uses, a.cooldown = 3, 0.8
		a.lab.catchCooldown = 0.8
		a.lab.freeze, a.lab.shatter = 0, nil
		a.lab.outKnock, a.lab.outLift, a.lab.chill, a.lab.chillTime = 20, 0.15, 0.4, 1.5
		a.lab.backKnock, a.lab.backLift = 30, 0.35
		a.ui.verb = "throw it: it hits going out AND coming back"
		a.desc = "Throw it and it boomerangs: on the way out it knocks and CHILLS whoever it hits (slower for 1.5 s), and on the way back it smashes them again. 3 throws."
	end
	for id, d in pairs(I) do
		local v = d.ui and d.ui.verb or ""
		if Defs.ShortDesc then Defs.ShortDesc[id] = (v:sub(1, 1):upper() .. v:sub(2)) end
	end
	Defs.OverhaulVersion = 361
end
-- ===================== [/ItemOverhaul v361] =====================
-- ===================== [ItemOverhaul v362] new items: Firework Rocket + Rubber Ball =====================
-- DESIGN-PLAN batch 5. Both are aimed shots (no lock-on): what you see on the ground is where it goes.
do
	local I = Defs.Items
	-- FIREWORK ROCKET (Rare): fire a rocket straight ahead; at the end of its flight (or on a hit) it bursts into a
	-- 5-arm STAR of sparks. Everyone on an arm is knocked out along it. 3 rockets, 1.0 s.
	local sb = I.SwapBlaster
	I.FireworkRocket = {
		tool = "Firework Rocket", kind = "charge", uses = 3, cooldown = 1.0, chargeTime = 0.1, minCharge = 1,
		proj = { speedMin = 90, speedMax = 90, gravity = 0, assist = 1, aimCat = "straight", radius = 0.8, life = 45 / 90,
			visual = "FireworkRocketV362", onHit = "starburst", knockMin = 18, knockMax = 18, lift = 0.35,
			arms = 5, armLen = 8, armWidth = 1.7, armKnock = 22, armLift = 0.35, burstRadius = 2.4, burstHeight = 6,
			trail = Color3.fromRGB(255, 214, 90), glow = Color3.fromRGB(255, 120, 60) },
		action = "act_aim", ui = { action = "act_aim", rarity = "Rare", verb = "fire a rocket: it bursts into a 5-arm star" },
		color = Color3.fromRGB(255, 80, 70),
		desc = "Fire a rocket straight where you aim. At the end of its flight (or when it hits someone) it bursts into a 5-arm STAR of sparks that knocks everyone on the arms. 3 rockets.",
		anims = sb and table.clone(sb.anims) or { idle = "HoldShared", equip = "HoldSharedEquip" },
		sounds = { fire = "Rocket", hit = "Boom", equip = "Equip" },
		bot = { range = 44, min = 6, minCharge = 1, maxCharge = 1 },
	}
	-- RUBBER BALL (Common): a bouncy ball that bounces off pillars and the ground up to 3 times; every bounce before
	-- it hits someone makes the hit harder (26, +6 a bounce, max 44). Keeps 80 % of its speed per bounce. 3 balls, 0.7 s.
	local fb = I.Fireball
	I.RubberBall = {
		tool = "Rubber Ball", kind = "charge", uses = 3, cooldown = 0.7, chargeTime = 0.1, minCharge = 1,
		proj = { speedMin = 85 * 0.8 ^ 3, speedMax = 85, gravity = 0, assist = 1, aimCat = "straight", radius = 0.6, life = 0.6,
			visual = "RubberBallV362", onHit = "ricochet", bounces = 3, keep = 0.8, knockMin = 26, knockMax = 44, perBounce = 6, lift = 0.4,
			trail = Color3.fromRGB(255, 90, 160), glow = Color3.fromRGB(255, 120, 200) },
		action = "act_throw", ui = { action = "act_throw", rarity = "Common", verb = "bounce it off walls: trick shots hit harder" },
		color = Color3.fromRGB(255, 90, 160),
		desc = "Throw a bouncy ball: it bounces off pillars and the ground up to 3 times. Every NEW surface it banks off makes the hit harder - find fresh angles! 3 balls.",
		anims = fb and table.clone(fb.anims) or { idle = "HoldShared", equip = "HoldSharedEquip" },
		sounds = { fire = "Throw", hit = "Boing", equip = "Equip" },
		bot = { range = 50, min = 4, minCharge = 1, maxCharge = 1 },
	}
	-- this block runs after the tables above were built, so the two register themselves the same way
	for _, id in ipairs({ "FireworkRocket", "RubberBall" }) do
		local d = I[id]
		d.id = id
		Defs.ByTool[d.tool] = id
		local seen = false
		for _, o in ipairs(Defs.Order) do if o == id then seen = true end end
		if not seen then table.insert(Defs.Order, id) end
		Defs.Ballistics[id] = { speedMin = d.proj.speedMin, speedMax = d.proj.speedMax, gravity = 0, assist = 1, cat = "straight",
			why = id == "RubberBall" and "v362 bouncy ball: flies straight; full speed on the throw, 80 % kept per bounce." or "v362 rocket: flies straight to the burst point." }
		if Defs.ShortDesc then
			local v = d.ui.verb
			Defs.ShortDesc[id] = (v:sub(1, 1):upper() .. v:sub(2))
		end
	end
	Defs.OverhaulVersion = 362
end
-- ===================== [/ItemOverhaul v362] =====================
-- ===================== [ItemOverhaul v363] new items: Jelly Wall + Mirror Decoy =====================
-- DESIGN-PLAN batch 6 (placeables). Both are thrown (lob arc + what they become where they land); no lock-on.
do
	local I = Defs.Items
	local bp = I.BananaPeel
	local throwAnims = bp and table.clone(bp.anims) or { idle = "HoldShared", charge = "ThrowCharge", fire = "ThrowRelease", use = "ThrowRelease", equip = "HoldSharedEquip" }
	-- JELLY WALL (Rare): throw a jelly cube; where it lands a wobbly jelly WALL (8 wide x 6 tall) pops up across your throw for 6 s.
	-- It blocks shots, and anyone who runs or flies into it BOINGS back the way they came (saves you from a knock; traps others).
	I.JellyWall = {
		tool = "Jelly Wall", kind = "throw", uses = 2, cooldown = 1.0, useTime = 0.25, chargeTime = 0.5, minCharge = 0.4,
		proj = { speedMin = 30, speedMax = 62, gravity = 65, radius = 0.7, life = 3.5, visual = "JellyWallV363", spin = 240,
			onHit = "jelly", wallW = 8, wallH = 6, wallD = 1.4, wallTime = 6, bounceKnock = 30, bounceLift = 0.3, rebounce = 0.6,
			maxPerOwner = 2, trail = Color3.fromRGB(110, 255, 170) },
		action = "act_throw", ui = { action = "act_throw", rarity = "Rare", verb = "throw it: a jelly wall that blocks shots and bounces people back" },
		color = Color3.fromRGB(110, 255, 170),
		desc = "Throw it: a wobbly jelly wall pops up where it lands, across your throw, for 6 s. It blocks shots, and anyone who runs or flies into it bounces back the way they came. 2 walls.",
		anims = throwAnims,
		sounds = { fire = "Throw", use = "Throw", hit = "Boing", equip = "Equip" },
		bot = { range = 28, min = 6, minCharge = 0.5, maxCharge = 0.9 },
	}
	-- MIRROR DECOY (Rare): throw a hand mirror; where it lands a shiny mirror COPY of you appears and runs on the way you threw
	-- for 4 s. The first enemy to touch or hit it makes it POP: a confetti blast (r6) that knocks everyone near it (30). Never you.
	I.MirrorDecoy = {
		tool = "Mirror Decoy", kind = "throw", uses = 1, cooldown = 1.0, useTime = 0.25, chargeTime = 0.45, minCharge = 0.4,
		proj = { speedMin = 30, speedMax = 60, gravity = 65, radius = 0.6, life = 3.5, visual = "MirrorDecoyV363", spin = 360,
			onHit = "decoy", runTime = 4, runSpeed = 14, touch = 3.6, popRadius = 6, popKnock = 30, popLift = 0.4,
			trail = Color3.fromRGB(170, 230, 255) },
		action = "act_dash", ui = { action = "act_dash", rarity = "Rare", verb = "throw it: a mirror copy of you runs off and pops on whoever hits it" },
		color = Color3.fromRGB(170, 230, 255),
		desc = "Throw the mirror: a shiny copy of you appears where it lands and runs the path you just took for 4 s. The first enemy to touch or hit it makes it pop in a confetti blast that knocks everyone near it back. Never you.",
		anims = throwAnims,
		sounds = { fire = "Throw", use = "Throw", hit = "BubblePop", equip = "Equip" },
		bot = { range = 30, min = 8, minCharge = 0.5, maxCharge = 0.9 },
	}
	for _, id in ipairs({ "JellyWall", "MirrorDecoy" }) do
		local d = I[id]
		d.id = id
		Defs.ByTool[d.tool] = id
		local seen = false
		for _, o in ipairs(Defs.Order) do if o == id then seen = true end end
		if not seen then table.insert(Defs.Order, id) end
		Defs.Ballistics[id] = { speedMin = d.proj.speedMin, speedMax = d.proj.speedMax, gravity = d.proj.gravity, assist = 0.4, cat = "lob",
			why = id == "JellyWall" and "v363 jelly cube: a short heavy lob; the wall stands where it lands." or "v363 hand mirror: a short lob; the copy appears where it lands." }
		d.proj.assist, d.proj.aimCat = 0.4, "lob"
		if Defs.ShortDesc then
			local v = d.ui.verb
			Defs.ShortDesc[id] = (v:sub(1, 1):upper() .. v:sub(2))
		end
	end
	Defs.OverhaulVersion = 363
end
-- ===================== [/ItemOverhaul v363] =====================
-- ===================== [Overnight Nov 2 2026, job B] ExtraDefs hook =====================
-- New items register from their own ModuleScripts next to this one: every ModuleScript child of ItemSystem whose name starts
-- with "ExtraDefs_" returns function(Defs) that adds its entries the same way the blocks above do (Items, ByTool, Order,
-- Ballistics, ShortDesc). A broken extra module is skipped (warn) so the core roster always loads.
do
	-- ovnB qa2: on a client the extra modules could in theory replicate after the first require; wait briefly for the known ones.
	if game:GetService("RunService"):IsClient() then
		for _, n in ipairs({ "ExtraDefs_Combat", "ExtraDefs_Movement" }) do
			if not script.Parent:FindFirstChild(n) then pcall(function() script.Parent:WaitForChild(n, 3) end) end
		end
	end
	local ok, kids = pcall(function() return script.Parent:GetChildren() end)
	if ok and kids then
		table.sort(kids, function(a, b) return a.Name < b.Name end)
		for _, m in ipairs(kids) do
			if m:IsA("ModuleScript") and string.sub(m.Name, 1, 10) == "ExtraDefs_" then
				local okR, reg = pcall(require, m)
				if okR and type(reg) == "function" then
					local okC, err = pcall(reg, Defs)
					if not okC then warn("[ItemDefs] " .. m.Name .. " failed: " .. tostring(err)) end
				else
					warn("[ItemDefs] " .. m.Name .. " did not load: " .. tostring(reg))
				end
			end
		end
	end
end
-- ===================== [/ExtraDefs hook] =====================
-- Nov 12 (assistant, overnight lead): the OG Shield is a FORWARD BARRIER while ReplicatedStorage.ShieldBarrierNov12 is true (MeterItemServer,
-- CombatUtil.barrierBlocks). Its words say exactly what the code does: front only, durability, shatters, recharges.
do
	local ok, sw = pcall(function() return game:GetService("ReplicatedStorage"):FindFirstChild("ShieldBarrierNov12") end)
	local s = Defs.Items and Defs.Items.Shield
	if ok and sw and sw:IsA("BoolValue") and sw.Value and s then
		s.ui.verb = "hold to block hits from the front"
		s.desc = "Hold to raise a big see-through wall in front of you. It blocks hits and shots from the front; hits from behind or the side still get you. It cracks as it blocks and shatters at 0, then recharges. You move slower while it's up."
		s.bot = { use = "defend", hold = { 1.6, 2.8 }, minMeter = 45 }
	end
end
return Defs
