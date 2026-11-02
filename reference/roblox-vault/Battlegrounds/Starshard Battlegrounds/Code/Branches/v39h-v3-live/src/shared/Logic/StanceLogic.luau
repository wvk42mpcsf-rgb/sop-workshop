--!strict
-- Gap 5 (Claude, Starshard Feel Gap Review + Starshard Hero Stance Spec 2026-10-23; branch codex/guard-feedback):
-- per-hero idle stances (K1 / K2 loop + an occasional K3 accent) and an upper-body run style, plus the gap 3 Guard
-- pose weight. Procedural Motor6D.Transform values drawn by client Vfx/Stance, UNDER CombatFx's attack poses: an
-- attack pose blends FROM this frame's stance value and hands back to it over Config.Feel.Stance.Return
-- (smoothstep). Presentation only: a hero's walkSpeed is read to normalise speed, never written. Pure: every
-- time is passed in, so the Lune specs run it.
--
-- Angles are degrees on R15 joint names (the spec's §1 sign conventions); "Root" also carries `lift` in studs
-- (negative = lower). Every value is a STARTING value for Lead Dev to tune in Studio, not a final key.

export type StanceConfig = {
	Enabled: boolean,
	BreathAmp: number,
	BreathWaist: number,
	StanceFrom: number,
	StanceTo: number,
	RunFrom: number,
	RunTo: number,
	WeightRate: number,
	Return: number,
	LodCore: number,
	LodOff: number,
}

export type GuardConfig = {
	LowFraction: number,
	SnapIn: number,
	Release: number,
	ShimmerTransparency: number,
	ShimmerForward: number,
}

export type Angles = { x: number, y: number, z: number, lift: number? } -- degrees (+ studs on Root)
export type Key = { [string]: Angles }

export type Run = {
	joints: Key, -- upper body only (Waist, Neck, shoulders, elbows, wrists)
	gainRight: number, -- RightShoulder X -= gainRight x LeftHip X (as the Animator wrote it)
	gainLeft: number, -- LeftShoulder X -= gainLeft x RightHip X
	rootRoll: number, -- Root Z = rootRoll x RightHip X (Rubblefist's lumber)
	bounce: number, -- studs of Root lift on every second step (Skipstep's skip)
}

export type Stance = {
	id: string,
	loop: number, -- s for one pass of `keys`
	keys: { Key }, -- cyclic, equal spacing, sine-eased (K1, K2 for most; K1, K2, K1', K2 for Skipstep)
	accent: { Key }, -- K3 key sequence (base -> each -> base), empty = none
	accentEvery: number, -- every Nth loop (1 = every loop)
	accentAt: number, -- s into that loop
	accentLength: number,
	breath: boolean, -- false: the hero's own bounce IS the breathing
	run: Run,
}

export type Weights = { stance: number, run: number }
export type Lod = "full" | "core" | "off"

local StanceLogic = {}

local function a(x: number, y: number?, z: number?): Angles
	return table.freeze({ x = x, y = y or 0, z = z or 0 })
end

local function root(lift: number, x: number?, y: number?, z: number?): Angles
	return table.freeze({ x = x or 0, y = y or 0, z = z or 0, lift = lift })
end

-- `over` on top of `base` (the spec's "as K1" / "as K2").
local function merge(base: Key, over: Key?): Key
	local out = table.clone(base)
	for joint, value in (over or {}) :: Key do
		out[joint] = value
	end
	return table.freeze(out)
end

type Spec = {
	loop: number,
	k1: Key,
	k2: Key, -- overrides on k1
	k1m: Key?, -- Skipstep: a full mirrored K1 (4-beat loop)
	k3: { Key }?, -- overrides on k3From
	k3From: "k1" | "k2"?,
	accentEvery: number?,
	accentAt: number?,
	accentLength: number?,
	breath: boolean?,
	run: Key,
	gainRight: number,
	gainLeft: number,
	rootRoll: number?,
	bounce: number?,
}

local function stance(id: string, spec: Spec): Stance
	local k1 = merge(spec.k1)
	local k2 = merge(k1, spec.k2)
	local keys = if spec.k1m then { k1, k2, merge(spec.k1m), k2 } else { k1, k2 }
	local from = if spec.k3From == "k2" then k2 else k1
	local accent = {}
	for _, over in (spec.k3 or {}) :: { Key } do
		table.insert(accent, merge(from, over))
	end
	return table.freeze({
		id = id,
		loop = spec.loop,
		keys = table.freeze(keys),
		accent = table.freeze(accent),
		accentEvery = spec.accentEvery or 0,
		accentAt = spec.accentAt or 0,
		accentLength = spec.accentLength or 0,
		breath = spec.breath ~= false,
		run = table.freeze({
			joints = merge(spec.run),
			gainRight = spec.gainRight,
			gainLeft = spec.gainLeft,
			rootRoll = spec.rootRoll or 0,
			bounce = spec.bounce or 0,
		}),
	})
end

-- Code ids (display names in the comments), §3 of the stance spec.
StanceLogic.STANCES = table.freeze({
	-- 3.1 Rubblefist: widest and lowest, ball fists low in front of the thighs. Loop 2.8 s; K3 knuckle bump.
	Stone = stance("Stance.Stone", {
		loop = 2.8,
		k1 = {
			Root = root(-0.25),
			Waist = a(-12),
			Neck = a(8),
			RightShoulder = a(25, 0, 18),
			LeftShoulder = a(25, 0, -18),
			RightElbow = a(35),
			LeftElbow = a(35),
			RightHip = a(30, 0, 10),
			LeftHip = a(30, 0, -10),
			RightKnee = a(-60),
			LeftKnee = a(-60),
			RightAnkle = a(30),
			LeftAnkle = a(30),
		},
		k2 = {
			Root = root(-0.21),
			Waist = a(-8),
			Neck = a(5),
			RightShoulder = a(22, 0, 24),
			LeftShoulder = a(22, 0, -24),
			RightElbow = a(32),
			LeftElbow = a(32),
			RightHip = a(28, 0, 10),
			LeftHip = a(28, 0, -10),
			RightKnee = a(-56),
			LeftKnee = a(-56),
			RightAnkle = a(28),
			LeftAnkle = a(28),
		},
		k3 = {
			{
				Waist = a(-10),
				Neck = a(2),
				RightShoulder = a(60, 0, -10),
				LeftShoulder = a(60, 0, 10),
				RightElbow = a(60),
				LeftElbow = a(60),
			},
		},
		accentEvery = 3,
		accentLength = 0.6,
		run = {
			Waist = a(-15),
			Neck = a(8),
			RightShoulder = a(10, 0, 20),
			LeftShoulder = a(10, 0, -20),
			RightElbow = a(40),
			LeftElbow = a(40),
		},
		gainRight = 0.5,
		gainLeft = 0.5,
		rootRoll = -0.15,
	}),
	-- 3.2 Cinderstreak: bladed, on the toes, fists by the chin. A 0.5 s bounce is the breathing; K3 shakes out.
	Ember = stance("Stance.Ember", {
		loop = 0.5,
		k1 = {
			Root = root(-0.16, 0, -25, 0),
			Waist = a(-6),
			Neck = a(0, 22, 0),
			LeftShoulder = a(55, 0, 6),
			LeftElbow = a(110),
			RightShoulder = a(40, 0, -6),
			RightElbow = a(125),
			LeftHip = a(35),
			LeftKnee = a(-40),
			LeftAnkle = a(5),
			RightHip = a(5, 0, 4),
			RightKnee = a(-45),
			RightAnkle = a(25),
		},
		k2 = {
			Root = root(-0.04, 0, -25, 0),
			Waist = a(-4),
			LeftShoulder = a(50, 0, 6),
			RightShoulder = a(35, 0, -6),
			LeftHip = a(15),
			LeftKnee = a(-15),
			LeftAnkle = a(-12),
			RightHip = a(-5, 0, 4),
			RightKnee = a(-20),
			RightAnkle = a(-12),
		},
		k3From = "k2",
		k3 = { -- the right hand shaken loose at the side: RW Z +-20 (4 swings in 0.4 s, the spec's 8 Hz shake)
			{
				Waist = a(-4),
				Neck = a(0, 22, 10),
				RightShoulder = a(20, 0, 15),
				RightElbow = a(30),
				RightWrist = a(0, 0, 20),
			},
			{
				Waist = a(-4),
				Neck = a(0, 22, 10),
				RightShoulder = a(20, 0, 15),
				RightElbow = a(30),
				RightWrist = a(0, 0, -20),
			},
			{
				Waist = a(-4),
				Neck = a(0, 22, 10),
				RightShoulder = a(20, 0, 15),
				RightElbow = a(30),
				RightWrist = a(0, 0, 20),
			},
			{
				Waist = a(-4),
				Neck = a(0, 22, 10),
				RightShoulder = a(20, 0, 15),
				RightElbow = a(30),
				RightWrist = a(0, 0, -20),
			},
		},
		accentEvery = 4,
		accentLength = 0.4,
		breath = false,
		run = { -- sprinter lean, knife-hand arms at 90 degrees (shoulder base unstated in the spec: 0, 0, +-6)
			Waist = a(-20),
			Neck = a(12),
			RightShoulder = a(0, 0, 6),
			LeftShoulder = a(0, 0, -6),
			RightElbow = a(90),
			LeftElbow = a(90),
		},
		gainRight = 1.0,
		gainLeft = 1.0,
	}),
	-- 3.3 Shieldwright: buckler up and forward at chest height, right fist low behind it. Loop 2.2 s; K3 rim tap.
	Shield = stance("Stance.Shield", {
		loop = 2.2,
		k1 = {
			Root = root(-0.10, 0, -15, 0),
			Waist = a(-5),
			Neck = a(0, 12, 0),
			LeftShoulder = a(65, -90, -12),
			LeftElbow = a(20),
			RightShoulder = a(-10, 0, 10),
			RightElbow = a(80),
			LeftHip = a(28, 0, -4),
			LeftKnee = a(-40),
			LeftAnkle = a(15),
			RightHip = a(-5, 0, 4),
			RightKnee = a(-30),
			RightAnkle = a(20),
		},
		k2 = { Root = root(-0.08, 0, -15, 0), Waist = a(-3), LeftShoulder = a(70, -90, -12) },
		k3 = {
			{
				Neck = a(-6, 12, 0),
				LeftShoulder = a(55, -90, -18),
				RightShoulder = a(45, 0, -30),
				RightElbow = a(95),
			},
		},
		accentEvery = 3,
		accentLength = 0.7,
		run = { -- shield-first: buckler stays up (gain 0); the right arm swings (base unstated: 0, 0, 8 / elbow 60)
			Waist = a(-10),
			LeftShoulder = a(50, -90, -10),
			LeftElbow = a(20),
			RightShoulder = a(0, 0, 8),
			RightElbow = a(60),
		},
		gainRight = 0.7,
		gainLeft = 0,
	}),
	-- 3.4 Prismshade: tallest and calmest, elbows-out diamond, palms open. Loop 3.0 s; K3 turns the pane.
	Prism = stance("Stance.Prism", {
		loop = 3.0,
		k1 = {
			Root = root(-0.01),
			Waist = a(2),
			Neck = a(-3),
			RightShoulder = a(50, 0, 25),
			LeftShoulder = a(50, 0, -25),
			RightElbow = a(70),
			LeftElbow = a(70),
			RightWrist = a(-30),
			LeftWrist = a(-30),
			RightHip = a(0, 0, 3),
			LeftHip = a(0, 0, -3),
			RightKnee = a(-6),
			LeftKnee = a(-6),
		},
		k2 = {
			Root = root(0),
			Waist = a(4),
			RightShoulder = a(52, 0, 30),
			LeftShoulder = a(52, 0, -30),
			RightElbow = a(68),
			LeftElbow = a(68),
			RightKnee = a(-4),
			LeftKnee = a(-4),
		},
		k3 = {
			{
				Waist = a(2, 8, 0),
				Neck = a(-3, -6, 0),
				RightShoulder = a(60, 0, 15),
				LeftShoulder = a(40, 0, -35),
				RightElbow = a(75),
				LeftElbow = a(60),
				RightWrist = a(-30, 0, 15),
				LeftWrist = a(-30, 0, -15),
			},
		},
		accentEvery = 2,
		accentLength = 1.0,
		run = { -- a glide: torso upright, arms low and back (never past -25 + swing: gain 0.2)
			Waist = a(0),
			RightShoulder = a(-25, 0, 15),
			LeftShoulder = a(-25, 0, -15),
			RightElbow = a(10),
			LeftElbow = a(10),
		},
		gainRight = 0.2,
		gainLeft = 0.2,
	}),
	-- 3.5 Jadewind: the spear diagonal from a wide front stance, left hand open in front. Loop 2.4 s; K3 wind check.
	Tenfold = stance("Stance.Tenfold", {
		loop = 2.4,
		k1 = {
			Root = root(-0.15, 0, -20, 0),
			Waist = a(-5),
			Neck = a(0, 18, 0),
			RightShoulder = a(5, 0, 12),
			RightElbow = a(25),
			RightWrist = a(0),
			LeftShoulder = a(65, 0, 8),
			LeftElbow = a(30),
			LeftHip = a(30, 0, -6),
			LeftKnee = a(-35),
			LeftAnkle = a(5),
			RightHip = a(-15, 0, 8),
			RightKnee = a(-35),
			RightAnkle = a(25),
		},
		k2 = { Root = root(-0.13, 0, -20, 0), Waist = a(-3), RightWrist = a(4, 0, 3), LeftShoulder = a(62, 0, 8) },
		k3 = { { Waist = a(-3, 6, 0), Neck = a(-4, 45, 0), LeftShoulder = a(40, 0, -30), LeftElbow = a(20) } },
		accentEvery = 3,
		accentLength = 0.9,
		run = { -- spear charge: spear level at the hip (gain 0); the left arm swings (base unstated: 0, 0, -8)
			Waist = a(-18),
			RightShoulder = a(0, 0, 10),
			RightElbow = a(10),
			LeftShoulder = a(0, 0, -8),
			LeftElbow = a(30),
		},
		gainRight = 0,
		gainLeft = 0.8,
	}),
	-- 3.6 Talonix: the shortest, a deep predator crouch, head up. Loop 1.6 s; K3 head scan + a wrist flick.
	Talonix = stance("Stance.Talonix", {
		loop = 1.6,
		k1 = {
			Root = root(-0.40),
			Waist = a(-25),
			Neck = a(20),
			RightShoulder = a(35, 0, -10),
			LeftShoulder = a(35, 0, 10),
			RightElbow = a(70),
			LeftElbow = a(70),
			RightHip = a(40, 0, 12),
			LeftHip = a(40, 0, -12),
			RightKnee = a(-80),
			LeftKnee = a(-80),
			RightAnkle = a(25),
			LeftAnkle = a(25),
		},
		k2 = {
			Root = root(-0.36),
			Waist = a(-22),
			Neck = a(18),
			RightShoulder = a(33, 0, -10),
			LeftShoulder = a(33, 0, 10),
			RightElbow = a(68),
			LeftElbow = a(68),
			RightHip = a(37, 0, 12),
			LeftHip = a(37, 0, -12),
			RightKnee = a(-74),
			LeftKnee = a(-74),
			RightAnkle = a(22),
			LeftAnkle = a(22),
		},
		k3 = {
			{ Neck = a(20, 25, 0), RightWrist = a(0, 0, 20) },
			{ Neck = a(20, -25, 0) } :: Key,
		},
		accentEvery = 3,
		accentLength = 0.8,
		run = {
			Waist = a(-28),
			Neck = a(20),
			RightShoulder = a(-30, 0, 10),
			LeftShoulder = a(-30, 0, -10),
			RightElbow = a(20),
			LeftElbow = a(20),
		},
		gainRight = 0.4,
		gainLeft = 0.4,
	}),
	-- 3.7 Ferrovane: tall and still, arms out and down, palms down. Loop 3.2 s (slowest); K3 polarity flip.
	Ferrovane = stance("Stance.Ferrovane", {
		loop = 3.2,
		k1 = {
			Root = root(0),
			Waist = a(3),
			Neck = a(-4),
			RightShoulder = a(0, 90, 20),
			LeftShoulder = a(0, -90, -20),
			RightElbow = a(15),
			LeftElbow = a(15),
			RightHip = a(0, 0, 6),
			LeftHip = a(0, 0, -6),
			RightKnee = a(-5),
			LeftKnee = a(-5),
		},
		k2 = {
			Waist = a(5),
			RightShoulder = a(0, 90, 26),
			LeftShoulder = a(0, -90, -26),
			RightElbow = a(12),
			LeftElbow = a(12),
		},
		k3 = { { Neck = a(-8), RightShoulder = a(0, -90, 22), LeftShoulder = a(0, 90, -22) } },
		accentEvery = 2,
		accentLength = 1.2,
		run = { -- a deliberate glide: no swing, arms slightly out and back, no roll
			Waist = a(-5),
			RightShoulder = a(-15, 90, 20),
			LeftShoulder = a(-15, -90, -20),
			RightElbow = a(15),
			LeftElbow = a(15),
		},
		gainRight = 0,
		gainLeft = 0,
	}),
	-- 3.8 Hexcharge: lopsided, weight on the right hip, left hand on the hip, right hand up with a chip.
	-- Loop 1.8 s; K3 chip flick every loop at 0.35 s, a 0.12 s snap, no flash.
	Hexcharge = stance("Stance.Hexcharge", {
		loop = 1.8,
		k1 = {
			Root = root(-0.04, 0, 10, -4),
			Waist = a(0, -6, 4),
			Neck = a(0, 0, -6),
			LeftShoulder = a(-10, 0, -35),
			LeftElbow = a(100),
			RightShoulder = a(40, 0, 10),
			RightElbow = a(120),
			RightWrist = a(0),
			RightHip = a(0, 0, 4),
			RightKnee = a(-5),
			LeftHip = a(12, 0, -8),
			LeftKnee = a(-25),
			LeftAnkle = a(10),
		},
		k2 = { Root = root(-0.03, 0, 10, -2), Waist = a(0, -6, 3), Neck = a(0, 0, -4), RightElbow = a(125) },
		k3 = {
			{ Neck = a(-6, 0, -6), RightWrist = a(-40) },
			{ Neck = a(-6, 0, -6), RightWrist = a(20) },
		},
		accentEvery = 1,
		accentAt = 0.35,
		accentLength = 0.12,
		run = { -- cocky jog: chip hand stays at the shoulder (gain 0); the left arm swings (base unstated)
			Waist = a(-12),
			RightShoulder = a(40, 0, 10),
			RightElbow = a(120),
			LeftShoulder = a(0, 0, -8),
			LeftElbow = a(30),
		},
		gainRight = 0,
		gainLeft = 0.8,
	}),
	-- 3.9 Skipstep: a hop in place on alternate feet, arms out, tail swishing. 1.33 s = two hops (1.5 Hz);
	-- K2 lifts Root 0.05 (cosmetic airtime on Root.Transform only). K3 looks back over the shoulder.
	Hopscotch = stance("Stance.Hopscotch", {
		loop = 1.33,
		k1 = {
			Root = root(-0.12, 0, 6, 0),
			Waist = a(-4, 0, 3),
			Neck = a(0),
			RightShoulder = a(10, 0, 30),
			LeftShoulder = a(-10, 0, -20),
			RightElbow = a(40),
			LeftElbow = a(40),
			LeftHip = a(15, 0, -4),
			LeftKnee = a(-40),
			LeftAnkle = a(25),
			RightHip = a(-8, 0, 4),
			RightKnee = a(-50),
			RightAnkle = a(10),
		},
		k2 = {
			Root = root(0.05),
			Waist = a(0),
			Neck = a(5),
			RightShoulder = a(0, 0, 35),
			LeftShoulder = a(0, 0, -35),
			RightElbow = a(30),
			LeftElbow = a(30),
			LeftHip = a(5, 0, -4),
			LeftKnee = a(-10),
			LeftAnkle = a(-25),
			RightHip = a(5, 0, 4),
			RightKnee = a(-10),
			RightAnkle = a(-25),
		},
		k1m = {
			Root = root(-0.12, 0, -6, 0),
			Waist = a(-4, 0, -3),
			Neck = a(0),
			RightShoulder = a(-10, 0, 20),
			LeftShoulder = a(10, 0, -30),
			RightElbow = a(40),
			LeftElbow = a(40),
			LeftHip = a(-8, 0, -4),
			LeftKnee = a(-50),
			LeftAnkle = a(10),
			RightHip = a(15, 0, 4),
			RightKnee = a(-40),
			RightAnkle = a(25),
		},
		k3From = "k2",
		k3 = { -- "as K2, but feet on the floor"
			{
				Root = root(-0.04),
				Waist = a(0, 10, 0),
				Neck = a(0, 45, 0),
				RightShoulder = a(0, 0, 25),
				LeftShoulder = a(0, 0, -25),
				LeftAnkle = a(5),
				RightAnkle = a(5),
			},
		},
		accentEvery = 4,
		accentLength = 0.8,
		breath = false,
		run = {
			Waist = a(-8),
			RightShoulder = a(0, 0, 12),
			LeftShoulder = a(0, 0, -12),
			RightElbow = a(30),
			LeftElbow = a(30),
		},
		gainRight = 1.2,
		gainLeft = 1.2,
		bounce = 0.12,
	}),
	-- Roster homage pass (2026-10-23): starting stances for the six new heroes (Lead Dev tunes in Studio).
	-- Stormanvil: tall and planted, maul hand low and back, chin up. Loop 2.6 s; K3 a maul-shoulder roll.
	Storm = stance("Stance.Storm", {
		loop = 2.6,
		k1 = {
			Root = root(-0.1),
			Waist = a(-4),
			Neck = a(-6),
			RightShoulder = a(-10, 0, 20),
			LeftShoulder = a(20, 0, -14),
			RightElbow = a(15),
			LeftElbow = a(40),
			RightHip = a(12, 0, 8),
			LeftHip = a(12, 0, -8),
			RightKnee = a(-22),
			LeftKnee = a(-22),
		},
		k2 = { Root = root(-0.14), RightShoulder = a(-8, 0, 22), LeftElbow = a(44) },
		k3 = { { RightShoulder = a(40, 0, 30), Neck = a(-10, 10, 0) } },
		accentEvery = 4,
		accentLength = 0.7,
		run = { Waist = a(-10), RightShoulder = a(-5, 0, 18), LeftElbow = a(40) },
		gainRight = 0.3,
		gainLeft = 0.9,
	}),
	-- Steel Genius: light, upright, palms half-raised and open. Loop 1.9 s; K3 a quick wrist check.
	Steel = stance("Stance.Steel", {
		loop = 1.9,
		k1 = {
			Root = root(-0.05),
			Waist = a(-6),
			Neck = a(4),
			RightShoulder = a(45, 0, 6),
			LeftShoulder = a(45, 0, -6),
			RightElbow = a(55),
			LeftElbow = a(55),
			RightWrist = a(-30),
			LeftWrist = a(-30),
			RightHip = a(8, 0, 6),
			LeftHip = a(8, 0, -6),
			RightKnee = a(-14),
			LeftKnee = a(-14),
		},
		k2 = { RightShoulder = a(48, 0, 6), LeftShoulder = a(48, 0, -6) },
		k3 = { { LeftShoulder = a(70, 0, -20), LeftElbow = a(90), Neck = a(10, -20, 0) } },
		accentEvery = 3,
		accentLength = 0.6,
		run = { Waist = a(-14), RightElbow = a(70), LeftElbow = a(70) },
		gainRight = 0.7,
		gainLeft = 0.7,
	}),
	-- Rift Sage: calm and centred, left hand raised with the light panel, right hand low. Loop 3.0 s.
	Rift = stance("Stance.Rift", {
		loop = 3.0,
		k1 = {
			Root = root(0),
			Waist = a(0),
			Neck = a(2),
			RightShoulder = a(10, 0, 14),
			LeftShoulder = a(60, 0, -20),
			RightElbow = a(20),
			LeftElbow = a(70),
			LeftWrist = a(0, 0, -15),
			RightHip = a(4, 0, 4),
			LeftHip = a(4, 0, -4),
		},
		k2 = { Root = root(0.05), LeftShoulder = a(64, 0, -22), RightShoulder = a(12, 0, 16) },
		k3 = { { RightShoulder = a(60, 0, 20), RightElbow = a(70) } },
		accentEvery = 4,
		accentLength = 0.9,
		run = { Waist = a(-6), LeftShoulder = a(40, 0, -16), LeftElbow = a(60) },
		gainRight = 0.8,
		gainLeft = 0.2,
	}),
	-- Rune Emperor: regal, chest out, both fists at the hips, chin raised. Loop 3.2 s; K3 a slow head turn.
	Rune = stance("Stance.Rune", {
		loop = 3.2,
		k1 = {
			Root = root(0),
			Waist = a(6),
			Neck = a(-10),
			RightShoulder = a(-5, 0, 28),
			LeftShoulder = a(-5, 0, -28),
			RightElbow = a(60),
			LeftElbow = a(60),
			RightHip = a(2, 0, 10),
			LeftHip = a(2, 0, -10),
		},
		k2 = { Waist = a(7), Neck = a(-11) },
		k3 = { { Neck = a(-10, 30, 0) }, { Neck = a(-10, -30, 0) } :: Key },
		accentEvery = 3,
		accentLength = 1.2,
		run = { Waist = a(-4), RightElbow = a(50), LeftElbow = a(50) },
		gainRight = 0.4,
		gainLeft = 0.4,
	}),
	-- Wild Claw: low and wide, both gauntlets forward and out, shoulders rolling. Loop 1.4 s.
	Claw = stance("Stance.Claw", {
		loop = 1.4,
		k1 = {
			Root = root(-0.3),
			Waist = a(-20),
			Neck = a(16),
			RightShoulder = a(40, 0, 25),
			LeftShoulder = a(40, 0, -25),
			RightElbow = a(45),
			LeftElbow = a(45),
			RightHip = a(30, 0, 16),
			LeftHip = a(30, 0, -16),
			RightKnee = a(-55),
			LeftKnee = a(-55),
			RightAnkle = a(15),
			LeftAnkle = a(15),
		},
		k2 = { Root = root(-0.34), RightShoulder = a(44, 0, 22), LeftShoulder = a(36, 0, -28) },
		k3 = { { RightShoulder = a(70, 0, 10), RightElbow = a(20) } },
		accentEvery = 3,
		accentLength = 0.5,
		run = { Waist = a(-22), RightShoulder = a(30, 0, 20), LeftShoulder = a(30, 0, -20) },
		gainRight = 1.0,
		gainLeft = 1.0,
	}),
	-- Sky Swinger: springy and side-on, one wrist launcher up, weight on the toes. Loop 1.2 s.
	Swing = stance("Stance.Swing", {
		loop = 1.2,
		k1 = {
			Root = root(-0.15, 0, 20, 0),
			Waist = a(-10, -10, 0),
			Neck = a(6, 15, 0),
			RightShoulder = a(70, 0, 10),
			LeftShoulder = a(20, 0, -12),
			RightElbow = a(30),
			LeftElbow = a(50),
			RightWrist = a(-40),
			RightHip = a(20, 0, 10),
			LeftHip = a(20, 0, -10),
			RightKnee = a(-36),
			LeftKnee = a(-36),
			RightAnkle = a(20),
			LeftAnkle = a(20),
		},
		k2 = { Root = root(-0.05, 0, 20, 0), RightKnee = a(-26), LeftKnee = a(-26) },
		k3 = { { RightShoulder = a(150, 0, 0), RightElbow = a(5) } },
		accentEvery = 4,
		accentLength = 0.6,
		run = { Waist = a(-16), RightShoulder = a(50, 0, 10), RightElbow = a(30) },
		gainRight = 0.4,
		gainLeft = 1.1,
	}),
})

-- An unknown or future hero: a neutral ready stance (still never the default Animate idle).
StanceLogic.DEFAULT = stance("Stance.Default", {
	loop = 2.4,
	k1 = { Root = root(0), RightShoulder = a(20, 0, 8), LeftShoulder = a(20, 0, -8) },
	k2 = { RightShoulder = a(18, 0, 10), LeftShoulder = a(18, 0, -10) },
	run = { Waist = a(-10) },
	gainRight = 0.6,
	gainLeft = 0.6,
})

-- Gap 3: the Guard pose (CombatFx's POSES.Guard: both forearms up across the chest).
StanceLogic.GUARD = table.freeze({
	LeftShoulder = a(80, 0, 40),
	RightShoulder = a(80, 0, -40),
})

-- Rule 5: the run layer never touches hips, knees or ankles (Animate keeps the real step cadence).
StanceLogic.UPPER = table.freeze({
	Waist = true,
	Neck = true,
	LeftShoulder = true,
	RightShoulder = true,
	LeftElbow = true,
	RightElbow = true,
	LeftWrist = true,
	RightWrist = true,
})

-- Rule 9: beyond LodCore only these are written.
StanceLogic.CORE = table.freeze({ Root = true, Waist = true, LeftShoulder = true, RightShoulder = true })

function StanceLogic.forHero(heroId: string?): Stance
	local found = if heroId then (StanceLogic.STANCES :: { [string]: Stance })[heroId] else nil
	return found or StanceLogic.DEFAULT
end

-- Every joint a stance's keys / accent / run name (what the rig must have).
function StanceLogic.joints(s: Stance): { [string]: boolean }
	local out: { [string]: boolean } = {}
	for _, key in s.keys do
		for joint in key do
			out[joint] = true
		end
	end
	for _, key in s.accent do
		for joint in key do
			out[joint] = true
		end
	end
	for joint in s.run.joints do
		out[joint] = true
	end
	return out
end

function StanceLogic.maxAngle(s: Stance): number
	local most = 0
	for _, key in s.keys do
		for _, v in key do
			most = math.max(most, math.abs(v.x), math.abs(v.y), math.abs(v.z))
		end
	end
	return most
end

function StanceLogic.smoothstep(e0: number, e1: number, x: number): number
	if x ~= x then
		return 0
	end
	if e1 <= e0 then
		return if x >= e1 then 1 else 0
	end
	local t = math.clamp((x - e0) / (e1 - e0), 0, 1)
	return t * t * (3 - 2 * t)
end

local function sine(t: number): number
	return (1 - math.cos(math.pi * math.clamp(t, 0, 1))) / 2
end

local ZERO = a(0)

function StanceLogic.lerpAngles(p: Angles?, q: Angles?, t: number): Angles
	local u, w = p or ZERO, q or ZERO
	local lift = if u.lift ~= nil or w.lift ~= nil then (u.lift or 0) + ((w.lift or 0) - (u.lift or 0)) * t else nil
	return { x = u.x + (w.x - u.x) * t, y = u.y + (w.y - u.y) * t, z = u.z + (w.z - u.z) * t, lift = lift }
end

local function blendKeys(p: Key, q: Key, t: number): Key
	local out: Key = {}
	for joint, value in p do
		out[joint] = StanceLogic.lerpAngles(value, q[joint], t)
	end
	for joint, value in q do
		if not p[joint] then
			out[joint] = StanceLogic.lerpAngles(nil, value, t)
		end
	end
	return out
end

-- The K3 envelope at `local` s into the accent window: base -> accent[1] -> ... -> base, each leg sine-eased.
local function accentPose(s: Stance, base: Key, at: number): Key
	local seq = { base }
	for _, key in s.accent do
		table.insert(seq, key)
	end
	table.insert(seq, base)
	local legs = #seq - 1
	local p = math.clamp(at / s.accentLength, 0, 1) * legs
	local leg = math.min(math.floor(p), legs - 1)
	return blendKeys(seq[leg + 1], seq[leg + 2], sine(p - leg))
end

-- True while `t` (s since the rig's stance started) is inside an accent window.
function StanceLogic.inAccent(s: Stance, t: number): (boolean, number)
	if #s.accent == 0 or s.accentEvery <= 0 or s.accentLength <= 0 or s.loop <= 0 then
		return false, 0
	end
	local loopIndex = math.floor(t / s.loop)
	if loopIndex % s.accentEvery ~= s.accentEvery - 1 then
		return false, 0
	end
	local at = (t - loopIndex * s.loop) - s.accentAt
	return at >= 0 and at <= s.accentLength, at
end

-- The idle stance at `t` s since it started (K1 at 0): keys sine-eased in a cycle, the accent on its loops, plus
-- breathing (Root +-BreathAmp studs, Waist X +-BreathWaist degrees over the loop).
function StanceLogic.sample(s: Stance, t: number, cfg: StanceConfig): Key
	local n = #s.keys
	-- Clamped: float `%` can land a hair below 0 on an exact loop boundary (7.8 % 2.6), which would index key 0.
	local phase = if s.loop > 0 then math.clamp((t % s.loop) / s.loop, 0, 1) else 0
	local p = phase * n
	local index = math.clamp(math.floor(p), 0, n - 1)
	local pose = blendKeys(s.keys[index + 1], s.keys[(index + 1) % n + 1], sine(p - index))
	local accent, at = StanceLogic.inAccent(s, t)
	if accent then
		pose = accentPose(s, pose, at)
	end
	if s.breath then
		local wave = math.sin(2 * math.pi * phase)
		local r = pose.Root or ZERO
		pose.Root = { x = r.x, y = r.y, z = r.z, lift = (r.lift or 0) + cfg.BreathAmp * wave }
		local w = pose.Waist or ZERO
		pose.Waist = { x = w.x + cfg.BreathWaist * wave, y = w.y, z = w.z }
	end
	return pose
end

-- Rule 5: the run style. `rightHip` / `leftHip` are the hips' X in degrees as the Animator wrote them this frame;
-- each arm swings against the opposite leg, so arms stay in step at any speed with no clock of their own.
function StanceLogic.runPose(s: Stance, rightHip: number, leftHip: number): Key
	local run = s.run
	local out: Key = {}
	for joint, value in run.joints do
		out[joint] = { x = value.x, y = value.y, z = value.z }
	end
	local rs, ls = out.RightShoulder, out.LeftShoulder
	if rs then
		rs.x -= run.gainRight * leftHip
	end
	if ls then
		ls.x -= run.gainLeft * rightHip
	end
	if run.rootRoll ~= 0 or run.bounce ~= 0 then
		local step = math.clamp(rightHip / 30, 0, 1) -- right leg forward: every second step
		out.Root = { x = 0, y = 0, z = run.rootRoll * rightHip, lift = run.bounce * step }
	end
	return out
end

function StanceLogic.newWeights(): Weights
	return { stance = 0, run = 0 } -- a new rig starts from identity and blends in (respawn, swap)
end

-- Moves `current` toward `target` at a full sweep per `seconds` (linear: a bounded per-frame step, no pop).
function StanceLogic.approach(current: number, target: number, dt: number, seconds: number): number
	if seconds <= 0 or dt ~= dt then
		return target
	end
	local stepSize = math.max(dt, 0) / seconds
	if current < target then
		return math.min(target, current + stepSize)
	end
	return math.max(target, current - stepSize)
end

-- Rule 4 targets for v = horizontal speed / the hero's own walkSpeed (never a fixed 14).
function StanceLogic.targets(speed: number, walkSpeed: number, suppressed: boolean, cfg: StanceConfig): (number, number)
	if suppressed or not cfg.Enabled then
		return 0, 0
	end
	local moving = if speed == speed then math.max(speed, 0) else 0
	local v = if walkSpeed > 0 then moving / walkSpeed else 0
	return 1 - StanceLogic.smoothstep(cfg.StanceFrom, cfg.StanceTo, v),
		StanceLogic.smoothstep(cfg.RunFrom, cfg.RunTo, v)
end

-- One frame of the weights. `suppressed`: airborne, ragdolled, stunned (a flinch), the Surge cinematic or Guard.
-- Attack poses do NOT suppress: they blend from the stance and hand back to it.
function StanceLogic.step(
	w: Weights,
	speed: number,
	walkSpeed: number,
	suppressed: boolean,
	dt: number,
	cfg: StanceConfig
): Weights
	local stanceTarget, runTarget = StanceLogic.targets(speed, walkSpeed, suppressed, cfg)
	w.stance = StanceLogic.approach(w.stance, stanceTarget, dt, cfg.WeightRate)
	w.run = StanceLogic.approach(w.run, runTarget, dt, cfg.WeightRate)
	return w
end

-- Rule 3: how far a joint is back from an attack pose's last value to the stance, `elapsed` s after the pose ended.
function StanceLogic.returnAlpha(elapsed: number, cfg: StanceConfig): number
	return StanceLogic.smoothstep(0, cfg.Return, elapsed)
end

-- Rule 9: what a rig `distance` studs from the camera gets (your own fighter is always "full").
function StanceLogic.lod(distance: number, own: boolean, cfg: StanceConfig): Lod
	if own then
		return "full"
	end
	if distance ~= distance or distance > cfg.LodOff then
		return "off"
	end
	return if distance > cfg.LodCore then "core" else "full"
end

-- Gap 3: one frame of the Guard pose weight (snap in over SnapIn, out over Release).
function StanceLogic.guardStep(current: number, guarding: boolean, dt: number, cfg: GuardConfig): number
	return StanceLogic.approach(current, if guarding then 1 else 0, dt, if guarding then cfg.SnapIn else cfg.Release)
end

-- Gap 3, server side: what the replicated attributes say for a fighter's phase and guard.
function StanceLogic.guardAttributes(
	phase: string,
	guard: number,
	guardMax: number,
	cfg: GuardConfig
): (boolean, boolean)
	local guarding = phase == "Blocking"
	local low = guarding and guardMax > 0 and guard / guardMax < cfg.LowFraction
	return guarding, low
end

-- Gap 5 fix (Claude's Gap Branch Spec Check, YELLOW): the server mirrors the fighter's existing stun phase onto the
-- model as `Stunned` (written by CombatService.syncGuard next to Guarding), so every client holds the stance off for
-- the WHOLE stun (a guard break's 1.0 s, a parry's 0.6 s), not just the ~0.3 s flinch. Reads the phase only; no
-- stun duration changes. Ragdolled / KO rigs are limp and handled by PoseCurveLogic.limp.
function StanceLogic.stunnedAttribute(phase: string): boolean
	return phase == "Stunned"
end

-- Whether a rig's stance and run weights are held at 0 this frame (Stance Spec rule 4): a flinch is playing, the
-- replicated `Stunned` attribute is on, or the Surge activation cinematic is running.
function StanceLogic.suppressed(flinching: boolean, stunned: any, cinematic: boolean): boolean
	return flinching or stunned == true or cinematic
end

return StanceLogic
