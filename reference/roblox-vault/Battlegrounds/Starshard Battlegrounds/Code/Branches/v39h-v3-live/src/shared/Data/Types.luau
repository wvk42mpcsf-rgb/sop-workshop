--!strict
-- The shape of hero and move data. Hero files in Data/Heroes/ are plain tables of these types, so a new
-- hero is a data module (this shape) plus a behavior module in src/server/Heroes/ for anything special.
-- All times are seconds after the move starts; damage is percent of a 100 HP bar.

-- RGB 0-255. Plain numbers so the data loads in Lune tests (Color3 doesn't exist there).
export type Rgb = { number }

-- A hitbox in front of the attacker: a box of full size (x, y, z) whose centre sits `forward` studs ahead
-- of the root (and `up` studs above it).
export type Box = {
	x: number,
	y: number,
	z: number,
	forward: number,
	up: number?,
	maxTargets: number?, -- nearest N only (from Lead Dev's Codex HitboxService, R027); default: everyone in the box
}

export type StatusKind =
	"Armor" -- incoming damage x (1 - value)
	| "Counter" -- the next hit (front or back) is negated and the attacker is stunned and hit for `value`
	| "Shield" -- absorbs `value` damage
	| "Fade" -- near-invisible; ends early when the owner attacks
	| "Reflect" -- projectiles that touch the owner bounce back at their thrower
	| "Slow" -- walk speed x (1 - value)
	| "Weaken" -- outgoing damage x (1 - value)
	| "Mark" -- incoming damage x (1 + value)
	| "Hover" -- flight: no gravity for the duration
	| "WallPinned" -- codex/movement-optin gap 9a: pinned against a wall by an M1 finisher (marker only)

export type Status = {
	kind: StatusKind,
	duration: number,
	value: number?,
}

export type Hit = {
	at: number, -- when the hitbox checks (seconds after the move starts)
	damage: number,
	stun: number, -- hit-stun on the victim
	knockback: number?, -- horizontal launch speed (studs/s) away from the attacker
	lift: number?, -- vertical launch speed (studs/s)
	ragdoll: number?, -- ragdoll seconds (counts as stun for combo purposes)
	guardDamage: number?, -- guard drained if blocked (default: damage x Block.DefaultGuardDamage)
	box: Box?, -- defaults to the move's box
	pull: number?, -- studs/s toward the attacker instead of away (grabs and lassos)
	onHit: Status?, -- status applied to the victim when this hit connects
	ender: boolean?, -- big finisher: the combo ends and the victim is protected until they stand up
	-- R327: the airborne M1 Downslam. One per ragdoll from any attacker: it never re-ragdolls a target who is
	-- already down, and the knockdown it causes ends in the usual wake-up immunity (CombatRules.applyHit).
	downslam: boolean?,
}

export type Projectile = {
	at: number, -- launch time
	speed: number,
	range: number,
	radius: number,
	damage: number,
	stun: number,
	knockback: number?,
	lift: number?,
	ragdoll: number?,
	count: number?, -- several at once, fanned by `spread` degrees
	spread: number?,
	bounces: number?, -- re-targets the nearest other fighter this many times
	returns: boolean?, -- flies back to the thrower after its last hit or at max range
	pierce: boolean?, -- keeps flying through targets
	maxTargets: number?, -- stop after this many fighters (R033); default 1 + bounces, or 8 when piercing
	wallBounces: number?, -- bounces off map surfaces this many times before ending (Hexcharge chips)
	onHit: Status?,
	guardDamage: number?,
}

export type MoveKind = "Melee" | "Projectile" | "Self" | "Rush" | "Grab"

-- A move that can be pressed again for extra steps (R050): Skipstep's (id Hopscotch) chained blinks (armed automatically)
-- and Hexcharge's detonation (armed by the server while chips are live). Steps ignore the cooldown but still
-- need the fighter to be free to act, and each step's hits count in the combo cap (ComboSim).
export type FollowUp = {
	presses: number, -- extra presses allowed after the first
	window: number, -- seconds each step stays available after the previous one
	duration: number, -- busy time of each extra step
	hits: { Hit }?, -- hits[n] belongs to step n (server-applied by the behavior module)
	auto: boolean?, -- armed by the first press (otherwise the behavior arms it)
}

export type Move = {
	id: string,
	name: string,
	kind: MoveKind,
	hint: string, -- one-line description for the HUD and character select
	duration: number, -- the attacker can't start another move until this has passed
	cooldown: number,
	hits: { Hit }?,
	box: Box?,
	projectiles: { Projectile }?,
	rush: number?, -- the attacker lunges this many studs forward over the move's first hit time
	unblockable: boolean?,
	guardBreak: boolean?, -- a blocked hit breaks guard immediately
	armor: number?, -- damage reduction while the move plays (0..1)
	selfStatus: Status?, -- applied to the attacker when the move starts
	followUp: FollowUp?,
	effect: string?, -- name of a handler in the hero's behavior module (src/server/Heroes/<Hero>.luau)
	glyph: string, -- short icon text for the skill button
}

export type M1Set = {
	chain: { Move }, -- hits 1..4 (some heroes have 5)
	launcher: Move, -- after hit 3 with Jump held
	slam: Move, -- after hit 3 while airborne
}

export type Weight = "Light" | "Medium" | "Heavy"
export type Role = "Bruiser" | "Striker" | "Speedster" | "Blaster" | "Controller" | "Trickster" | "Support"

export type Gear = {
	attach: string, -- body part name: "Head", "UpperTorso", "LeftHand", "RightHand", "HumanoidRootPart", ...
	shape: "Block" | "Ball" | "Cylinder" | "Wedge",
	size: { number },
	offset: { number },
	rotation: { number }?, -- degrees, XYZ
	color: "primary" | "secondary" | "glow" | "trim",
	neon: boolean?,
	transparency: number?,
}

-- Client VFX motif (Client/Vfx/Auras): particle style and shape language. "Cyclone" uses spirals, never rings.
export type Motif = "Sunburst" | "Ember" | "Stone" | "Prism" | "Cyclone"

export type Hero = {
	id: string,
	name: string,
	role: Role,
	tagline: string,
	difficulty: number, -- 1..3 stars
	walkSpeed: number,
	weight: Weight,
	tier: number, -- 0 = free starter, 1..3 = Shards price tier
	motif: Motif,
	palette: {
		primary: Rgb,
		secondary: Rgb,
		trim: Rgb,
		glow: Rgb,
		skin: Rgb,
		aura: Rgb, -- second VFX color for pedestals and the Surge aura (Client/Vfx/Auras)
	},
	gear: { Gear },
	m1: M1Set,
	skills: { Move },
	surge: {
		name: string,
		m1Multiplier: number,
		skills: { Move },
	},
	counters: { strong: string, weak: string },
}

return {}
