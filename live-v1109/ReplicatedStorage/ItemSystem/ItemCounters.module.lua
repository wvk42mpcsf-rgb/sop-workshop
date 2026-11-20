-- ItemCounters (ReplicatedStorage.ItemSystem ModuleScript) - assistant, Nov 8 2026. Owner (the owner, 3:54 PM Nov 8): "do all of them"
-- (denied-press toasts, counter lines, late-round items).
-- 1. COUNTER LINES: one short line per round item (keyed by ItemId) saying what it beats or is good for. Read from each item's
--    own def (ItemDefs, ExtraDefs_Combat, ExtraDefs_Movement, ExtraDefs_Nov7) so it says what the item really does. Shown on the
--    item's name card (ItemsV2Client, hover a hotbar slot / the ITEM button, or press-and-hold a slot on touch) and on
--    BackpackUI's small fallback tooltip.
-- 2. LATE-ROUND ITEMS: while the water is high (Workspace attribute SOPWaterPct, RoundSystem's rise %, at or over
--    Late.threshold) the items in Late.items last Late.mult times as long. Read by MovementItemsServer (Cloud in a Bottle,
--    Pillar Pop) and PillarExtrasServer (Lily Pad). Lifetime only: no push, no HP, no spawn, odds, cap or price change.
-- ROLLBACK: delete this module (the card shows no counter line, the three items keep their normal lifetimes).
local Workspace = game:GetService("Workspace")
local M = {}

M.Lines = {
	AnvilDrop = "beats: rivals standing still",
	BalloonBundle = "good for: drifting back after a knock",
	BananaPeel = "beats: rushers, if dropped at your edge",
	BearTrap = "beats: runners and rushers",
	BlackHoleBomb = "beats: groups standing near an edge",
	BlinkCrystal = "good for: escaping to the next pillar",
	Bola = "beats: jumpers and runners",
	BounceHelmet = "good for: hopping head to head",
	BowlingBall = "beats: rivals lined up in a lane",
	BubbleShield = "beats: pushes, pulls and freezes for 5 s",
	BubbleWand = "beats: anyone sitting safe on a pillar",
	BumperPost = "beats: rushers coming at your edge",
	CactusSuit = "beats: rushers trying to get close",
	ClimbingClaws = "beats: knock-offs: climb back up",
	CloudBottle = "saves falls; lasts longer when water's high",
	CloudWalkers = "good for: walking straight across a gap",
	CometGauntlet = "good for: leaping pillars and landing a hit",
	DashBoots = "good for: dashing back after a hit",
	Fireball = "beats: crowds bunched on one pillar",
	FireworkRocket = "beats: groups at mid range",
	FlashBomb = "beats: aimers looking your way",
	FreezeRay = "beats: dodgers: freeze, then shatter",
	FrogCharm = "good for: jumping back after a hit",
	FrostAxe = "good for: freeze-then-smash from range",
	FryingPan = "beats: any hit, if you time it",
	GlueBottle = "beats: dodgers: glue the edge first",
	GrabbyHand = "beats: anyone right in front of you",
	GullCall = "beats: the nearest rival who stands still",
	GustFan = "beats: players walking up to push you",
	Hookshot = "good for: crossing gaps, yanking edge-campers",
	HoverBoard = "good for: surfing across gaps",
	IronAnchor = "beats: big hits for 6 s",
	JellyWall = "beats: shots and rushers coming your way",
	Jetpack = "good for: crossing one gap fast",
	KickMeSign = "good for: setting up a big knockoff",
	Lasso = "beats: edge-campers up to 26 studs away",
	LaunchPad = "good for: launching across a gap fast",
	LifeBuoy = "beats: your next knock-off, one save",
	LilyPad = "beats the flood; lasts longer when water's high",
	Longbow = "good for: long-range knockoffs",
	MagmaWrench = "beats: rivals lined up in front",
	MirrorDecoy = "beats: whoever is hunting you",
	MoonMilk = "good for: dodging and drifting back",
	PaperGlider = "good for: sailing between pillars",
	PhoenixFeather = "good for: saving yourself after a knock",
	PillarCannon = "good for: reaching far pillars safely",
	PillarPop = "saves falls; lasts longer when water's high",
	PlankBridge = "good for: crossing a gap, anyone can",
	PogoStick = "good for: bouncing over heads and gaps",
	PoleVault = "good for: clearing wide gaps at a sprint",
	RecallBell = "beats: a knock-off: ring to warp back",
	RewindHourglass = "beats: a knock-off: rewind 3 s",
	RopeLadder = "beats: knock-offs from your pillar",
	RubberBall = "good for: bank shots off pillars",
	ShadowKnife = "beats: campers standing in front of you",
	Shield = "beats: every push, pull, swap and freeze",
	ShockwaveDrum = "beats: grounded crowds, even next pillar",
	ShortDash = "good for: dodging a hit",
	SkyStairs = "good for: reaching higher pillars",
	SlamHammer = "beats: anyone rushing you up close",
	SmokeBomb = "beats: rivals aiming at you",
	SnowPlow = "beats: rivals between you and the edge",
	SpringBoots = "beats: slams and ground shockwaves",
	SpringGlove = "beats: rivals on the next pillar",
	SpudBomb = "good for: chaos in a crowd",
	StickyBomb = "beats: a rival standing in a crowd",
	StompBoots = "beats: crowds close around you",
	SwapBlaster = "good for: stealing someone's safer spot",
	SwingHook = "good for: swinging across a gap",
	ThunderBat = "beats: two rivals standing close together",
	ThunderCloud = "beats: rivals camping one spot",
	TideWave = "beats: crowds around you on the ground",
	TornadoJar = "beats: up to 3 rivals at once",
	Trampoline = "good for: reaching higher pillars",
	TripWire = "beats: sprinters crossing your edge",
	TurboSoda = "good for: outrunning and higher jumps",
	UpdraftVent = "beats: falling: catches anyone below it",
	WarpPads = "good for: escape routes and traps",
	WhoopeeCushion = "beats: rivals walking your path",
	WindSword = "beats: groups in front of you",
	WindUpChomper = "beats: rivals on flat ground ahead",
	WreckingBall = "beats: everyone in one lane",
	ZiplineGun = "good for: crossing far gaps",
}

M.Late = { threshold = 60, mult = 1.5, items = { LilyPad = true, PillarPop = true, CloudBottle = true },
	activeLine = "water's high: lasts 50% longer now" }

function M.waterPct()
	local p = tonumber(Workspace:GetAttribute("SOPWaterPct"))
	return p
end
function M.waterHigh()
	local p = M.waterPct()
	return p ~= nil and p >= M.Late.threshold
end
-- how much longer this item lasts right now (1 = normal)
function M.lateMult(id)
	if id and M.Late.items[id] and M.waterHigh() then return M.Late.mult end
	return 1
end
-- the card's line for an item: (text, boostedNow)
function M.lineFor(id)
	local l = id and M.Lines[id]
	if not l then return nil, false end
	if M.Late.items[id] and M.waterHigh() then return M.Late.activeLine, true end
	return l, false
end
return M
