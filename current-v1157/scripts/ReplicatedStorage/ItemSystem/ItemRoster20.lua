-- ItemRoster20. The live 20-item roster. Pure data: no game services, no Instances.
-- ItemPhase1.ROSTER is built from this table. ExtraDefs_Roster20 copies the numbers onto ItemDefs.
-- Each item has its own SFX keys. M.SFX maps those keys onto existing clips. Nothing here uploads audio.
local M = {}

M.POWER_CAP = { Common = 42, Rare = 48, Epic = 54, Legendary = 56 }
M.VERTICAL_CAP = 80
M.CC_CAP = 1.5
-- FLEX draws: 15% event, otherwise the old even split of knock and move.
M.FLEX_EVENT = 0.15

local function lab(mech, fields, cd)
	fields.mech = mech
	fields.cooldown = cd
	return fields
end

local function rules(a, b, c, d, e, f, g, h, i, j)
	return { a, b, c, d, e, f, g, h, i, j }
end

-- One card per live tool. `power` is the horizontal knock used for the tier cap (nil when the item does not knock).
-- `vertical` is a launch, capped separately. `windup` is the anticipation before the hit.
-- `marked` strikes warn longer than 0.5 s so a pillar can be left. `trap` items are visible on the ground before they fire.
M.ITEMS = {
	{
		id = "R20_BonkHammer", tool = "Bonk Hammer", category = "Combat", role = "KNOCK", tier = "Common", timed = true,
		uses = 4, cooldown = 0.7, power = 40, windup = 0.28, melee = true, cc = 0,
		control = "Click. Aim with the camera.",
		verb = "smash and launch whoever you hit",
		counter = "step back out of the hammer",
		telegraph = "the hammer cocks, then a crack ring hits the ground",
		source = "Foam Bat",
		mech = "n15_foambat",
		action = "act_sword", anim = "N15Slam",
		sounds = { swing = "Whoosh", hit = "BatHit", equip = "Equip" },
		color = { 214, 122, 48 }, accent = { 72, 220, 255 }, dark = { 62, 40, 28 },
		vfx = "bonk",
		desc = "A giant hammer smash. Whoever it hits is launched, and a crack ring bursts at your feet.",
		bot = { use = "melee", range = 8 },
		lab = lab("n15_foambat", { range = 14, dot = 0.05, power = 40, lift = 0.9 }, 0.7),
		rules = rules(
			"Volume is a smash wedge plus a ground crack ring. Sparks are the only particles.",
			"Crack marks are hard bars, on or off, never a soft disc.",
			"The smash wedge scales from 0 to full in 0.06 s (Back Out).",
			"The crack and the chips shrink to nothing as they fade.",
			"Anticipation 0.28 s hammer glow, then a white flash, shake and FOV kick, then 0.55 s shrink.",
			"Orange hammer, cyan crack. One accent.",
			"No outline. Silhouette, smooth bevels, colour contrast, and one emissive accent carry the read.",
			"Slate chips fly out of the crack and shrink as they fall.",
			"The crack ring is stuck to the ground at your feet.",
			"A cyan orbit ring spins on the hammer head while it is held."
		),
	},
	{
		id = "R20_BoomBlaster", tool = "Boom Blaster", category = "Combat", role = "KNOCK", tier = "Common", timed = true,
		uses = 2, cooldown = 1.0, power = 40, windup = 0.5, cc = 0,
		control = "Click to lob. Aim with the camera.",
		verb = "lob a bouncy bomb that blows up",
		counter = "run out of the ring while the fuse burns",
		telegraph = "the bomb bounces, then a shrinking fuse ring",
		source = "Cherry Bomb",
		mech = "r20_boom",
		action = "act_throw", anim = "N15Throw",
		sounds = { swing = "Throw", hit = "Boom", equip = "Equip" },
		color = { 214, 48, 56 }, accent = { 255, 196, 48 }, dark = { 48, 18, 22 },
		vfx = "boom",
		desc = "Lob a bouncy bomb. It hops, burns a fuse, then pops a shockwave dome.",
		bot = { use = "zap", range = 40, min = 10 },
		lab = lab("r20_boom", { speed = 46, grav = 70, blastR = 10, power = 40, lift = 0.75, fuse = 0.5, bounces = 2 }, 1.0),
		rules = rules(
			"The blast is a cluster of hard low-poly spheres. Embers are particles.",
			"Each bubble in the cloud is a hard shell.",
			"The dome snaps to full size in 0.06 s.",
			"The cloud shrinks away instead of only fading.",
			"Fuse ring 0.5 s, then flash, shake and FOV kick, then 0.55 s shrink.",
			"Crimson bomb, gold fuse.",
			"No outline. Silhouette, smooth bevels, colour contrast, and one emissive accent carry the read.",
			"Brick chunks fly out and shrink.",
			"A shockwave ring sits on the ground under the dome.",
			"The fuse tip orbits a tiny ember while the bomb is held."
		),
	},
	{
		id = "R20_PunchGlove", tool = "Punch Glove Gun", category = "Combat", role = "KNOCK", tier = "Rare", timed = true,
		uses = 3, cooldown = 0.85, power = 46, windup = 0.22, cc = 0,
		control = "Click. Aim with the camera.",
		verb = "fire one huge boxing glove",
		counter = "sidestep the glove",
		telegraph = "the spring coils, then the glove flies",
		source = "Tide Trident",
		mech = "r20_glove",
		action = "act_aim", anim = "N15Uppercut",
		sounds = { swing = "Whoosh", hit = "Pow", equip = "Equip" },
		color = { 220, 48, 52 }, accent = { 255, 210, 64 }, dark = { 28, 28, 32 },
		vfx = "glove",
		desc = "A spring glove shoots out and clocks the first rival in front. One huge hit, then it snaps back.",
		bot = { use = "melee", range = 16 },
		lab = lab("r20_glove", { range = 18, dot = 0.72, power = 46, lift = 0.5 }, 0.85),
		rules = rules(
			"The glove is a mesh that extends. The impact is a hard punch disc, not a particle puff.",
			"The disc is a hard-edged cylinder.",
			"The punch disc snaps open in 0.06 s.",
			"Glove and disc shrink back to the barrel.",
			"Spring gather 0.22 s, flash and shake on the hit, then 0.55 s shrink.",
			"Red glove, black gun, gold spring.",
			"No outline. Silhouette, smooth bevels, colour contrast, and one emissive accent carry the read.",
			"Small hard star chips burst at the fist.",
			"A contact ring stamps the ground under the person who was hit.",
			"A gold ring orbits the barrel while the gun is held."
		),
	},
	{
		id = "R20_ThunderStaff", tool = "Thunder Staff", category = "Combat", role = "KNOCK", tier = "Rare", timed = true,
		uses = 3, cooldown = 1.0, power = 34, windup = 0.24, cc = 0.55,
		control = "Click. Aim with the camera.",
		verb = "zap the nearest rival in front",
		counter = "step out of the staff's cone while the rune gathers",
		telegraph = "a rune locks onto them, then the bolt",
		source = "Storm Rod",
		mech = "r20_thunder",
		action = "act_aim", anim = "N15Point",
		sounds = { swing = "Zap", hit = "Thunder", equip = "Equip" },
		color = { 54, 64, 82 }, accent = { 88, 214, 255 }, dark = { 24, 28, 38 },
		vfx = "thunder",
		desc = "A bolt zaps the nearest rival you are facing, stuns them briefly, and pops them backward.",
		bot = { use = "zap", range = 36 },
		lab = lab("r20_thunder", { range = 38, dot = 0.62, power = 34, lift = 0.65, stun = 0.55 }, 1.0),
		rules = rules(
			"The bolt is a chain of flat jagged meshes. A thin beam is only the core accent.",
			"Each lightning shard is a hard wedge.",
			"The bolt snaps in over 0.06 s.",
			"Shards shrink out.",
			"Ground rune on the target for 0.24 s, then flash, shake, then 0.55 s shrink.",
			"Cyan bolt on a dark staff, gold bands.",
			"No outline. Silhouette, smooth bevels, colour contrast, and one emissive accent carry the read.",
			"Crystal shards spit out of the impact and shrink.",
			"The warning rune is flat on the ground under the target.",
			"The crystal on the staff orbits while held."
		),
	},
	{
		id = "R20_StompBoots", tool = "Stomp Boots", category = "Combat", role = "KNOCK", tier = "Epic", timed = true,
		uses = 2, cooldown = 1.2, power = 50, windup = 0.42, cc = 0,
		control = "Click to jump, then you slam.",
		verb = "jump and slam a shockwave",
		counter = "leave the ring or jump as you land",
		telegraph = "you leave the ground, then the ring",
		source = "Shockwave Orb",
		mech = "r20_stomp",
		action = "act_slam", anim = "N15OrbSlam",
		sounds = { swing = "Whoosh", hit = "Pow", equip = "Equip" },
		color = { 245, 196, 48 }, accent = { 255, 92, 36 }, dark = { 48, 32, 24 },
		vfx = "stomp",
		desc = "Jump, then slam. A shockwave ring launches everyone around the landing.",
		bot = { use = "pulse", range = 14 },
		lab = lab("r20_stomp", { radius = 15, power = 50, lift = 0.85, hop = 62, air = 0.42 }, 1.2),
		rules = rules(
			"The shockwave is a mesh ring plus short ground pillars. Dust motes are particles.",
			"The ring and pillars are hard shells.",
			"The ring snaps to full radius in 0.06 s.",
			"Ring and pillars shrink into the ground.",
			"The jump is the 0.42 s anticipation, then flash, shake and FOV kick, then 0.55 s shrink.",
			"Yellow boot, orange shock.",
			"No outline. Silhouette, smooth bevels, colour contrast, and one emissive accent carry the read.",
			"Rock chunks burst outward and shrink as they fall.",
			"The ring is anchored to the landing point.",
			"An orange rune orbits the sole while the boot is held."
		),
	},
	{
		id = "R20_RocketDash", tool = "Rocket Dash", category = "Mobility", role = "MOVE", tier = "Common", timed = true,
		uses = 3, cooldown = 0.7, power = 26, windup = 0.2, cc = 0,
		control = "Click. You dash where the camera looks.",
		verb = "jet forward on a fire trail",
		counter = "step off the fire line",
		telegraph = "the nozzle flares, then you go",
		source = "Dash Sneakers",
		mech = "n15_dash",
		action = "act_dash", anim = "N15Swing",
		sounds = { swing = "Rocket", hit = "Whoosh", equip = "Equip" },
		color = { 236, 240, 244 }, accent = { 255, 106, 32 }, dark = { 40, 40, 46 },
		vfx = "rocket",
		desc = "A forward jet burst with a fire trail. Anyone in the lane gets bumped.",
		bot = { use = "plow", range = 22 },
		lab = lab("n15_dash", { dist = 32, width = 7, power = 36, lift = 0.55 }, 0.7),
		rules = rules(
			"The trail is a row of hard flame meshes. Embers are particles.",
			"Each flame chunk has a hard edge.",
			"The ignition puff snaps open in 0.06 s.",
			"Flame chunks shrink behind you.",
			"Nozzle gather 0.2 s, flash, then the trail shrinks over 0.55 s.",
			"White body, orange fire.",
			"No outline. Silhouette, smooth bevels, colour contrast, and one emissive accent carry the read.",
			"Ember chunks drop and shrink.",
			"A scorch line of hard marks sticks to the ground along the dash.",
			"An orange ring orbits the nozzle while held."
		),
	},
	{
		id = "R20_GrappleHook", tool = "Grapple Hook", category = "Mobility", role = "MOVE", tier = "Rare", timed = true,
		uses = 2, cooldown = 0.75, windup = 0.2, cc = 0,
		control = "Click. Aim at a surface or a player.",
		verb = "pull yourself to a surface, or yank a player",
		counter = "break the line of sight before it latches",
		telegraph = "the hook flies, then you zip",
		source = "Grapple Plunger",
		mech = "r20_grapple",
		action = "act_aim", anim = "N15Throw",
		sounds = { swing = "Whoosh", hit = "Chain", equip = "Equip" },
		color = { 36, 168, 156 }, accent = { 255, 204, 72 }, dark = { 24, 48, 52 },
		vfx = "grapple",
		desc = "A rope pulls you to the hook. Hitting a player yanks them to you. A miss keeps the use.",
		bot = { use = "zap", range = 80 },
		lab = lab("r20_grapple", { range = 180 }, 0.75),
		rules = rules(
			"The hook and the rope are meshes. A beam is only the bright core of the rope.",
			"The rope is a hard segmented bar.",
			"The latch flash snaps in over 0.06 s.",
			"The rope shrinks away after you arrive.",
			"A 0.2 s aim glint, latch flash and shake, then the rope shrinks over 0.55 s.",
			"Teal hook, gold spool.",
			"No outline. Silhouette, smooth bevels, colour contrast, and one emissive accent carry the read.",
			"A few chips pop off the latch point and shrink.",
			"A rune ring stamps the surface you grabbed.",
			"A gold ring orbits the spool while held."
		),
	},
	{
		id = "R20_BouncePad", tool = "Bounce Pad", category = "Mobility", role = "MOVE", tier = "Common", timed = true,
		uses = 2, cooldown = 0.8, vertical = 78, windup = 0.2, cc = 0,
		control = "Click to drop it in front of you.",
		verb = "drop a spring that launches anyone up",
		counter = "do not land on the pad",
		telegraph = "the pad sits there, coil glowing",
		source = "Trampoline",
		mech = "r20_bounce",
		action = "act_place", anim = "N15Place",
		sounds = { swing = "Boing", hit = "Boing", equip = "Equip" },
		color = { 255, 92, 168 }, accent = { 255, 220, 64 }, dark = { 72, 24, 48 },
		vfx = "bounce",
		desc = "Drop a spring pad. Anyone who lands on it, including you, is launched upward.",
		bot = { use = "decoy" },
		lab = lab("r20_bounce", { life = 10, radius = 4.5, up = 78 }, 0.8),
		rules = rules(
			"The coil is a mesh that squashes and pops. Confetti cubes are physical parts.",
			"The pop ring is a hard disc.",
			"The launch ring snaps open in 0.06 s.",
			"The ring and the cubes shrink.",
			"Coil squash 0.2 s as someone lands, flash, then 0.55 s shrink.",
			"Pink pad, yellow spring.",
			"No outline. Silhouette, smooth bevels, colour contrast, and one emissive accent carry the read.",
			"Hard cubes fly up and shrink.",
			"The pad is a placed model sitting on the ground.",
			"A yellow ring orbits the spring while the pad is held, and while it sits."
		),
	},
	{
		id = "R20_BlinkCrystal", tool = "Blink Crystal", category = "Mobility", role = "MOVE", tier = "Rare", timed = true,
		uses = 2, cooldown = 0.65, windup = 0.2, cc = 0,
		control = "Click. You blink where the camera looks.",
		verb = "teleport a short step forward",
		counter = "hit them in the gather before they vanish",
		telegraph = "the crystal flares, then two sparkle pops",
		source = "Warp Pearl",
		mech = "r20_blink",
		action = "act_use", anim = "N15Use",
		sounds = { swing = "Warp", hit = "Warp", equip = "Equip" },
		color = { 168, 92, 255 }, accent = { 255, 230, 120 }, dark = { 36, 20, 56 },
		vfx = "blink",
		desc = "A short forward teleport. A sparkle pop marks where you left and where you arrive.",
		bot = { use = "self", range = 16 },
		lab = lab("r20_blink", { dist = 18 }, 0.65),
		rules = rules(
			"Each end is a burst of crystal meshes, not a soft glow ball.",
			"Crystals are hard facets.",
			"Both pops snap to full size in 0.06 s.",
			"Crystals shrink to a point.",
			"Gather 0.2 s on the held crystal, flash at both ends, then 0.55 s shrink.",
			"Void purple crystal, gold cap.",
			"No outline. Silhouette, smooth bevels, colour contrast, and one emissive accent carry the read.",
			"Crystal shards scatter and shrink at both ends.",
			"A rune ring marks the ground at the departure and the arrival.",
			"A gold ring orbits the crystal while it is held."
		),
	},
	{
		id = "R20_BananaPeel", tool = "Banana Peel", category = "Trap", role = "CONTROL", tier = "Common", timed = true,
		uses = 3, cooldown = 0.6, windup = 0.2, trap = true, cc = 0.8,
		control = "Click to drop it in front of you.",
		verb = "drop a peel that spins them",
		counter = "walk around the peel",
		telegraph = "a bright peel is sitting on the ground",
		source = "Soap Bar",
		mech = "r20_banana",
		action = "act_place", anim = "N15Place",
		sounds = { swing = "Squeak", hit = "Splat", equip = "Equip" },
		color = { 255, 214, 48 }, accent = { 120, 72, 32 }, dark = { 92, 64, 16 },
		vfx = "banana",
		desc = "Drop a banana peel. Anyone who steps on it spins and slides.",
		bot = { use = "decoy" },
		lab = lab("r20_banana", { life = 8, radius = 2.4, slide = 36, spin = 14 }, 0.6),
		rules = rules(
			"The peel is a placed mesh. The slip is a swirl of hard ribbon meshes.",
			"Ribbons are hard curves, not soft smoke.",
			"The swirl snaps open in 0.06 s when someone slips.",
			"Ribbons shrink as they spin out.",
			"The peel itself is the tell. The slip flash is instant, then 0.55 s of shrinking ribbons.",
			"Yellow peel, brown stem.",
			"No outline. Silhouette, smooth bevels, colour contrast, and one emissive accent carry the read.",
			"Peel bits fly out and shrink.",
			"The peel lies flat on the ground where everyone can see it.",
			"A small ring orbits the stem while it is held."
		),
	},
	{
		id = "R20_SnapTrap", tool = "Snap Trap", category = "Trap", role = "CONTROL", tier = "Common", timed = true,
		uses = 2, cooldown = 0.9, windup = 0.6, trap = true, cc = 1.5,
		control = "Click to plant it in front of you.",
		verb = "clamp someone for 1.5 seconds",
		counter = "walk around the jaws, or block the snap",
		telegraph = "open jaws and an armed ring",
		source = "Snap Trap",
		mech = "n15_snaptrap",
		action = "act_place", anim = "N15Place",
		sounds = { swing = "Squeak", hit = "TrapSnap", equip = "Equip" },
		color = { 168, 174, 184 }, accent = { 220, 48, 48 }, dark = { 48, 52, 58 },
		vfx = "snap",
		desc = "Plant a trap. The first rival who steps on it is clamped in place for 1.5 seconds.",
		bot = { use = "decoy" },
		lab = lab("n15_snaptrap", { arm = 0.45, life = 20, trig = 4.5, root = 1.5 }, 0.9),
		rules = rules(
			"The jaws are meshes that clamp shut. A ring on the ground shows the trigger.",
			"Jaw edges stay hard.",
			"The jaws snap shut in 0.06 s.",
			"When the trap ends, the jaws shrink away.",
			"Armed ring while it waits. On trip: flash and shake, then the clamp, then shrink.",
			"Steel jaws, red base.",
			"No outline. Silhouette, smooth bevels, colour contrast, and one emissive accent carry the read.",
			"Metal chips spit out when the jaws close.",
			"The trap model sits on the ground, visible to everyone.",
			"A red ring orbits the jaws while held."
		),
	},
	{
		id = "R20_SpringMine", tool = "Spring Mine", category = "Trap", role = "CONTROL", tier = "Rare", timed = true,
		uses = 2, cooldown = 1.0, vertical = 72, windup = 0.35, trap = true, cc = 0,
		control = "Click to plant it in front of you.",
		verb = "launch someone sky-high",
		counter = "do not step on the mine",
		telegraph = "a coiled mine with a glowing cap",
		source = "Jack Box",
		mech = "r20_spring",
		action = "act_place", anim = "N15Place",
		sounds = { swing = "Squeak", hit = "Boing", equip = "Equip" },
		color = { 150, 72, 220 }, accent = { 255, 220, 48 }, dark = { 40, 24, 56 },
		vfx = "spring",
		desc = "Plant a mine. The first rival who steps on it is launched sky-high.",
		bot = { use = "decoy" },
		lab = lab("r20_spring", { arm = 0.35, life = 18, trig = 2.6, upPower = 72, lift = 1.15 }, 1.0),
		rules = rules(
			"The coil is a mesh that punches upward. The casing bursts into pieces.",
			"Casing pieces are hard chunks.",
			"The launch ring snaps open in 0.06 s.",
			"Casing pieces shrink as they fall.",
			"The glowing cap is the tell. Trip flash, shake, then 0.55 s shrink.",
			"Purple mine, yellow coil.",
			"No outline. Silhouette, smooth bevels, colour contrast, and one emissive accent carry the read.",
			"The casing throws real chunks that shrink.",
			"The mine sits on the ground in plain sight.",
			"A yellow ring orbits the cap while held and while armed."
		),
	},
	{
		id = "R20_FakeBox", tool = "Fake Item Box", category = "Trap", role = "CONTROL", tier = "Rare", timed = true,
		uses = 1, cooldown = 1.2, power = 36, windup = 0.2, trap = true, cc = 0,
		control = "Click to place the fake loot.",
		verb = "place a gift that explodes if grabbed",
		counter = "do not touch the gift",
		telegraph = "it looks like loot, then a short squash",
		source = "Boombox",
		mech = "r20_fake",
		action = "act_place", anim = "N15Place",
		sounds = { swing = "Equip", hit = "Boom", equip = "Equip" },
		color = { 255, 196, 48 }, accent = { 255, 92, 168 }, dark = { 72, 48, 16 },
		vfx = "fake",
		desc = "Place a gift box that looks like loot. Whoever grabs it gets a shockwave.",
		bot = { use = "decoy" },
		lab = lab("r20_fake", { life = 16, blastR = 8, power = 36, lift = 0.6, grace = 0.8 }, 1.2),
		rules = rules(
			"The box is a real placed mesh. The blast is a hard sphere cluster.",
			"Box panels and blast bubbles are hard-edged.",
			"The blast dome snaps open in 0.06 s.",
			"The dome and the panels shrink.",
			"The box sits as the tell. A 0.2 s squash, then flash, shake, then 0.55 s shrink.",
			"Gold box, pink ribbon. It reads as loot.",
			"No outline. Silhouette, smooth bevels, colour contrast, and one emissive accent carry the read.",
			"Panel bricks fly out and shrink.",
			"The crate sits on the ground. A crack ring stamps the floor on the blast.",
			"A pink ring orbits the question mark while held and while the box waits."
		),
	},
	{
		id = "R20_GiantPotion", tool = "Giant Potion", category = "Buff", role = "GUARD", tier = "Rare", timed = true,
		uses = 1, cooldown = 1.0, windup = 0.25, cc = 0,
		control = "Click to drink.",
		verb = "grow big, hit harder, get knocked less",
		counter = "wait it out, or knock them before they drink",
		telegraph = "you visibly grow and a rune rings your feet",
		source = "new",
		mech = "r20_giant",
		action = "act_use", anim = "N15Use",
		sounds = { swing = "Drink", hit = "Pow", equip = "Equip" },
		color = { 64, 200, 72 }, accent = { 180, 255, 96 }, dark = { 24, 64, 32 },
		vfx = "giant",
		desc = "Drink it and you grow for 8 seconds. Hits hit harder and knocks move you less. R15 uses ScaleTo, then BodyScale.",
		bot = { use = "self" },
		lab = lab("r20_giant", { time = 8, scale = 1.45, hitMult = 1.35, kbMult = 0.55 }, 1.0),
		rules = rules(
			"The growth is the volume. A rune ring on the ground is a mesh, not a particle circle.",
			"The rune is hard wedges.",
			"The growth ring snaps out in 0.06 s as you scale up.",
			"When the buff ends, the ring shrinks and you shrink back.",
			"Bottle glow 0.25 s, flash as you grow, ring holds, then shrinks.",
			"Toxic green bottle and aura.",
			"No outline. Silhouette, smooth bevels, colour contrast, and one emissive accent carry the read.",
			"Green droplets pop off and shrink when you drink.",
			"The rune stays on the ground under your feet for the buff.",
			"A green ring orbits the bottle while held, and orbits you while you are big."
		),
	},
	{
		id = "R20_BubbleShield", tool = "Bubble Shield", category = "Buff", role = "GUARD", tier = "Rare", timed = true,
		uses = 1, cooldown = 0.8, power = 34, windup = 0.2, cc = 0,
		control = "Click to raise the bubble.",
		verb = "block one hit and bounce them",
		counter = "wait for the pop, then hit",
		telegraph = "a big bubble is around you",
		source = "Shield",
		mech = "r20_bubble",
		action = "act_use", anim = "N15Shield",
		sounds = { swing = "Equip", hit = "Pow", equip = "Equip" },
		color = { 120, 220, 255 }, accent = { 255, 255, 255 }, dark = { 24, 64, 88 },
		vfx = "bubble",
		desc = "A bubble blocks the next knockback from any source and bounces the attacker. One hit, then it pops.",
		bot = { use = "defend" },
		lab = lab("r20_bubble", { time = 8, reflect = 34, lift = 0.6 }, 0.8),
		rules = rules(
			"The bubble is a faceted mesh sphere around you.",
			"Facets stay hard. Transparency steps, it does not blur.",
			"The bubble snaps to full size in 0.06 s.",
			"On the pop, shards shrink to nothing.",
			"Shimmer 0.2 s, pop flash and shake, then 0.55 s of shrinking shards.",
			"Cyan bubble, white flash.",
			"No outline. Silhouette, smooth bevels, colour contrast, and one emissive accent carry the read.",
			"Shard meshes fly out of the pop.",
			"A ring sits on the ground under the bubble.",
			"A white ring orbits the charm while held, and the bubble idles with a slow spin."
		),
	},
	{
		id = "R20_SpeedSoda", tool = "Speed Soda", category = "Buff", role = "GUARD", tier = "Common", timed = true,
		uses = 2, cooldown = 0.7, windup = 0.2, cc = 0,
		control = "Click to drink.",
		verb = "run fast with speed lines",
		counter = "you are still hittable; aim where they are going",
		telegraph = "speed lines trail off you",
		source = "new",
		mech = "r20_speed",
		action = "act_use", anim = "N15Use",
		sounds = { swing = "Drink", hit = "Whoosh", equip = "Equip" },
		color = { 220, 40, 56 }, accent = { 88, 220, 255 }, dark = { 40, 16, 24 },
		vfx = "speed",
		desc = "Drink it and you run fast for 5 seconds, with speed lines trailing behind you.",
		bot = { use = "self" },
		lab = lab("r20_speed", { time = 5, mult = 1.7 }, 0.7),
		rules = rules(
			"Speed lines are stretched hard meshes behind you. Streak particles are only accents.",
			"Each line is a hard bar.",
			"The first burst of lines snaps out in 0.06 s.",
			"Lines shrink as they fall behind.",
			"Can flash 0.2 s, then lines for the buff, then they shrink off.",
			"Red can, cyan lines.",
			"No outline. Silhouette, smooth bevels, colour contrast, and one emissive accent carry the read.",
			"Droplet meshes hop off the can and shrink.",
			"Short tick marks stamp the ground under the run.",
			"A cyan ring orbits the can while held."
		),
	},
	{
		id = "R20_AngelWings", tool = "Angel Wings", category = "Buff", role = "GUARD", tier = "Epic", timed = true,
		uses = 1, cooldown = 1.0, windup = 0.3, cc = 0,
		control = "Click to wear the wings.",
		verb = "one save that floats you back up",
		counter = "bait the save, then hit them again",
		telegraph = "wings are on your back",
		source = "Anchor Line",
		mech = "r20_wings",
		action = "act_use", anim = "N15Feather",
		sounds = { swing = "Wind", hit = "Wind", equip = "Equip" },
		color = { 245, 245, 250 }, accent = { 255, 214, 96 }, dark = { 64, 56, 40 },
		vfx = "wings",
		desc = "One save. If a knock carries you off the pillar within 12 seconds, the wings float you back up.",
		bot = { use = "self" },
		lab = lab("r20_wings", { time = 12, drop = 10, up = 74 }, 1.0),
		rules = rules(
			"The wings are meshes. The save is stacked hard rings, like a short ascension.",
			"Rings are hard tori, not soft glows.",
			"The rings snap in over 0.06 s when the save fires.",
			"Rings shrink as you rise.",
			"Wings unfold over 0.3 s. The save is a flash, shake, then 0.55 s of shrinking rings.",
			"White wings, gold halo.",
			"No outline. Silhouette, smooth bevels, colour contrast, and one emissive accent carry the read.",
			"Feather meshes drift off and shrink.",
			"A gold ring stamps the ground where the save catches you.",
			"A halo orbits above the charm while held, and above you while the save is armed."
		),
	},
	{
		id = "R20_IceWall", tool = "Ice Wall", category = "Buff", role = "GUARD", tier = "Rare", timed = true,
		uses = 2, cooldown = 1.1, windup = 0.25, cc = 0,
		control = "Click. The wall appears in front of you.",
		verb = "raise a wall that blocks shots",
		counter = "walk around it",
		telegraph = "the wall grows up out of the ground",
		source = "Ice Wall",
		mech = "r20_wall",
		action = "act_use", anim = "N15Throw",
		sounds = { swing = "Whoosh", hit = "SnowHit", equip = "Equip" },
		color = { 186, 230, 248 }, accent = { 120, 210, 255 }, dark = { 40, 72, 96 },
		vfx = "wall",
		desc = "An ice wall pops up in front of you and blocks shots and people for 6 seconds.",
		bot = { use = "decoy" },
		lab = lab("r20_wall", { width = 10, height = 6.5, thick = 1.3, life = 6, ahead = 4.5 }, 1.1),
		rules = rules(
			"The wall is a stack of ice-brick meshes that rise.",
			"Brick edges are hard.",
			"Bricks snap up to full height in 0.06 s after a short rise.",
			"When it ends, bricks shrink and drop.",
			"A ground line for 0.25 s, rise, flash, then the wall holds and later shrinks.",
			"Ice cyan, white frost.",
			"No outline. Silhouette, smooth bevels, colour contrast, and one emissive accent carry the read.",
			"Ice bricks spill out and shrink when the wall breaks.",
			"The wall is planted on the ground. A frost rune marks its base.",
			"A cyan ring orbits the held ice seed."
		),
	},
	{
		id = "R20_MeteorStrike", tool = "Meteor Strike", category = "Event", role = "EVENT", tier = "Epic", timed = true,
		uses = 1, cooldown = 1.6, power = 52, windup = 1.2, marked = true, cc = 0,
		control = "Click the spot you are aiming at.",
		verb = "drop a meteor on a marked spot",
		counter = "leave the warning circle",
		telegraph = "a warning circle fills, then the meteor",
		source = "Comet Caller",
		mech = "n15_comet",
		action = "act_aim", anim = "N15Point",
		sounds = { swing = "GravHum", hit = "Thunder", equip = "Equip" },
		color = { 48, 36, 40 }, accent = { 255, 120, 32 }, dark = { 24, 16, 18 },
		vfx = "meteor",
		desc = "Mark a spot. A warning circle fills, then a meteor hits and blasts everyone there.",
		bot = { use = "cannon", range = 60 },
		lab = lab("n15_comet", { range = 70, delay = 1.2, blastR = 11, power = 52, lift = 0.7 }, 1.6),
		rules = rules(
			"The meteor is a mesh that dives in. Lava cracks are meshes. Sparks are accents.",
			"Cracks are hard glowing bars.",
			"The impact crater snaps to full size in 0.06 s.",
			"Meteor chunks and the crater shrink.",
			"Warning circle fills for 1.2 s (long enough to leave), then flash, heavy shake, FOV kick, then 0.55 s shrink.",
			"Dark rock, orange lava, gold ring.",
			"No outline. Silhouette, smooth bevels, colour contrast, and one emissive accent carry the read.",
			"Rock debris throws out and shrinks as it falls.",
			"The warning circle and the lava cracks are flat on the ground.",
			"A gold ring orbits the held charm."
		),
	},
	{
		id = "R20_TornadoFan", tool = "Tornado Fan", category = "Event", role = "EVENT", tier = "Epic", timed = true,
		uses = 1, cooldown = 1.4, power = 18, windup = 0.25, cc = 0,
		control = "Click. The wind goes where the camera looks.",
		verb = "blow everyone in a cone",
		counter = "step sideways out of the cone",
		telegraph = "a wind cone pours out of the fan",
		source = "Leaf Blower",
		mech = "r20_fan",
		action = "act_aim", anim = "N15Point",
		sounds = { swing = "Wind", hit = "Wind", equip = "Equip" },
		color = { 48, 180, 96 }, accent = { 210, 255, 220 }, dark = { 20, 48, 32 },
		vfx = "fan",
		desc = "A wind volume pushes everyone in the cone for as long as it blows.",
		bot = { use = "pulse", range = 22 },
		lab = lab("r20_fan", { length = 24, dot = 0.55, time = 1.6, every = 0.4, power = 18, lift = 0.2, ticks = 4 }, 1.4),
		rules = rules(
			"The tornado is a low-poly funnel mesh with cubes orbiting it. Gust particles are accents.",
			"Funnel panels and cubes are hard.",
			"The funnel snaps out to full length in 0.06 s.",
			"The funnel shrinks back into the fan.",
			"Gather 0.25 s, flash at the muzzle, shake, wind holds, then 0.55 s shrink.",
			"Toxic green fan, white blades.",
			"No outline. Silhouette, smooth bevels, colour contrast, and one emissive accent carry the read.",
			"Leaf cubes orbit out and shrink.",
			"A swirl ring stays on the ground along the cone.",
			"A pale ring orbits the fan hub while it is held."
		),
	},
}

-- One short line on the hotbar tooltip and the equip shout. Name is added by the tool.
M.SHOUT = {
	R20_BonkHammer = "SMASH: launch everyone near",
	R20_BoomBlaster = "LOB: bomb that blows up",
	R20_PunchGlove = "PUNCH: fire a huge glove",
	R20_ThunderStaff = "ZAP: shock the one ahead",
	R20_StompBoots = "STOMP: slam a shockwave",
	R20_RocketDash = "DASH: jet straight forward",
	R20_GrappleHook = "PULL: reel to a surface",
	R20_BouncePad = "LAUNCH: spring anyone upward",
	R20_BlinkCrystal = "BLINK: step instantly forward",
	R20_BananaPeel = "SLIP: spin them off course",
	R20_SnapTrap = "CLAMP: freeze whoever steps",
	R20_SpringMine = "POP: fling them skyward",
	R20_FakeBox = "TRICK: gift that explodes",
	R20_GiantPotion = "GROW: get huge and heavy",
	R20_BubbleShield = "BLOCK: bounce the next hit",
	R20_SpeedSoda = "SPRINT: run much faster",
	R20_AngelWings = "SAVE: float back onto land",
	R20_IceWall = "WALL: raise a shot blocker",
	R20_MeteorStrike = "METEOR: bomb the marked spot",
	R20_TornadoFan = "BLOW: push the cone away",
}

M.BY_TOOL = {}
M.BY_ID = {}
-- Each item keeps its own sound keys. The value is the existing clip those keys play
-- until a dedicated upload replaces it. ItemPhase1.overlay does not rewrite this table.
M.SFX = {}
for _, item in ipairs(M.ITEMS) do
	item.shout = M.SHOUT[item.id] or item.verb
	M.BY_TOOL[item.tool] = item
	M.BY_ID[item.id] = item
	local slug = string.lower(string.gsub(item.id, "^R20_", ""))
	local src = item.sounds
	item.sounds = {
		swing = "r20_" .. slug .. "_swing",
		hit = "r20_" .. slug .. "_hit",
		equip = "r20_" .. slug .. "_equip",
	}
	M.SFX[item.sounds.swing] = src.swing
	M.SFX[item.sounds.hit] = src.hit
	M.SFX[item.sounds.equip] = src.equip
end

function M.resolveSfx(key)
	if type(key) ~= "string" then
		return key
	end
	return M.SFX[key] or key
end

-- Everything that must leave the live pool. The 28 Phase 1 cuts, minus Banana Peel (it is back),
-- plus the 11 owner deletes and the old tool names this roster replaces.
-- 27 + 11 + 11 = 49. planShelfMoves also shelves any other non-roster Tool.
M.SHELVED = {
	"Rocket Ride", "Fishing Rod", "Bubble Wand",
	"Anchor Line", "Balloon Buddy", "Boombox", "Coco Cannon", "Dash Sneakers", "Echo Bell",
	"Firework Jar", "Frost Shard", "Geyser Whistle", "Gum Wad", "Jack Box", "Magnet Mitt",
	"Party Popper", "Pogo Stick", "Slime Puddle", "Smoke Puff", "Snowball Roll", "Spring Boots",
	"Storm Rod", "Tether Ball", "Tide Trident", "Tornado Totem", "Web Shot", "Zippy Bee",
	"Swap", "Decoy Duck", "Shuffle", "Snow Globe", "Star Shower", "Whale Call", "Rolling Log",
	"Boomerang", "Meteor Mitt", "Hover Board", "Bridge Roll",
	"Foam Bat", "Cherry Bomb", "Shockwave Orb", "Grapple Plunger", "Warp Pearl", "Trampoline",
	"Soap Bar", "Shield", "Comet Caller", "Leaf Blower", "Big Gust",
}

M.DELETED = {
	"Swap", "Decoy Duck", "Shuffle", "Snow Globe", "Star Shower", "Whale Call", "Rolling Log",
	"Boomerang", "Meteor Mitt", "Hover Board", "Bridge Roll",
}

function M.get(name)
	return M.BY_TOOL[name]
end

function M.toolNames()
	local names = {}
	for _, item in ipairs(M.ITEMS) do
		names[#names + 1] = item.tool
	end
	return names
end

-- Phase 1 card shape (role, tier, counter, telegraph, timed) plus the category for the HUD.
function M.cards()
	local out = {}
	for _, item in ipairs(M.ITEMS) do
		out[item.tool] = {
			role = item.role,
			tier = item.tier,
			counter = item.counter,
			telegraph = item.telegraph,
			timed = item.timed,
			category = item.category,
			id = item.id,
		}
	end
	return out
end

function M.flexRole(rng)
	local roll = rng()
	if roll < M.FLEX_EVENT then return "EVENT" end
	if roll < 0.15 + 0.425 then return "KNOCK" end
	return "MOVE"
end

function M.powerOk(item)
	if item.power == nil then return true end
	local cap = M.POWER_CAP[item.tier] or 56
	return item.power <= cap
end

function M.verticalOk(item)
	if item.vertical == nil then return true end
	return item.vertical <= M.VERTICAL_CAP
end

function M.ccOk(item)
	return (item.cc or 0) <= M.CC_CAP
end

function M.windupOk(item)
	local w = item.windup or 0
	if item.marked then return w >= 1.0 end
	if item.trap then return w >= 0.2 and w <= 0.8 end
	return w >= 0.2 and w <= 0.5
end

function M.rulesOk(item)
	if type(item.rules) ~= "table" or #item.rules ~= 10 then return false end
	for i = 1, 10 do
		if type(item.rules[i]) ~= "string" or item.rules[i] == "" then return false end
	end
	return true
end

return M
