-- S17 · gap 5 fix (Claude's Starshard Gap Branch Spec Check 2026-10-23, RED; branch codex/guard-feedback): on the
-- joints an attack curve drives, the curve pose REPLACES the hero's stance after the 60 ms entry instead of being
-- composed on top of it (24ac1ac wrote Stance.base * lift * curve, so Shieldwright's -90 deg buckler twist swung
-- JabLeft / Heavy sideways and Rubblefist's Heavy went past vertical). Runs the REAL shared modules with Roblox
-- CFrames: for every curve hero, every move with a curve, every joint and every frame after the entry, the final
-- Transform CombatFx writes (PoseCurveLogic.compose over Vfx/Stance's stance layer) must sit within 1 deg (and
-- 0.01 studs) of the pure curve pose at that frame's strike.
local roblox = require("@lune/roblox")

local CFrame = roblox.CFrame
local FRAME = 1 / 60
local TOLERANCE_DEG = 1

local cases = {}

-- Vfx/Stance's `angles`: the stance layer for one joint at full stance weight.
local function stanceLayer(v: any): any
	return CFrame.new(0, v.lift or 0, 0) * CFrame.Angles(math.rad(v.x), math.rad(v.y), math.rad(v.z))
end

-- The pure curve pose (no stance), as pose-curves wrote it before the stance existed.
local function pureCurve(a: any, strike: number, dip: number, isRoot: boolean): any
	local lift = if isRoot and dip ~= 0 then CFrame.new(0, -dip, 0) else CFrame.new()
	return lift * CFrame.Angles(math.rad(a.x * strike), math.rad(a.y * strike), math.rad(a.z * strike))
end

local function angleBetween(p: any, q: any): number
	local _, angle = (p:Inverse() * q):ToAxisAngle()
	return math.deg(math.abs(angle))
end

local function curveMoves(world: any, heroId: string): { { move: any, pose: string, curve: any, curvePose: any } }
	local HeroRegistry = world.require("ReplicatedStorage.Shared.Data.HeroRegistry")
	local PoseCurveLogic = world.require("ReplicatedStorage.Shared.Logic.PoseCurveLogic")
	local FeelLogic = world.require("ReplicatedStorage.Shared.Logic.FeelLogic")
	local Config = world.require("ReplicatedStorage.Shared.Config")
	local hero = HeroRegistry.get(heroId)
	local moves = {}
	for _, m in hero.m1.chain do
		table.insert(moves, m)
	end
	table.insert(moves, hero.m1.launcher)
	table.insert(moves, hero.m1.slam)
	for _, m in hero.skills do
		table.insert(moves, m)
	end
	for _, m in hero.surge.skills do
		table.insert(moves, m)
	end
	local list = {}
	for _, move in moves do
		local poseName = PoseCurveLogic.poseFor(move, move.id)
		local curvePose = PoseCurveLogic.POSES[poseName]
		if curvePose then
			local weight = PoseCurveLogic.moveWeight(move, FeelLogic.chainIndexOf(hero, move))
			local curve = PoseCurveLogic.curve(move, weight, PoseCurveLogic.maxAngle(curvePose), Config.Feel.PoseCurves)
			if curve then
				table.insert(list, { move = move, pose = poseName, curve = curve, curvePose = curvePose })
			end
		end
	end
	return list
end

cases["S17 gap 5 fix: every curve hero's attack joints land on the curve pose, not stance x curve"] = function(world)
	local Config = world.require("ReplicatedStorage.Shared.Config")
	local PoseCurveLogic = world.require("ReplicatedStorage.Shared.Logic.PoseCurveLogic")
	local StanceLogic = world.require("ReplicatedStorage.Shared.Logic.StanceLogic")
	local curveCfg = Config.Feel.PoseCurves
	local entry = curveCfg.Entry
	assert(entry == 0.06, `the entry is the legacy 60 ms blend-in, got {entry}`)
	local heroes = {}
	for id, on in curveCfg.Heroes do
		if on then
			table.insert(heroes, id)
		end
	end
	table.sort(heroes)
	assert(#heroes == 2 and heroes[1] == "Shield" and heroes[2] == "Stone", "curves are on Stone and Shield only")
	local checked, worstOld = 0, 0
	local posesSeen: { [string]: boolean } = {}
	for _, heroId in heroes do
		local stance = StanceLogic.forHero(heroId)
		local list = curveMoves(world, heroId)
		assert(#list >= 5, `{heroId}: at least the M1 chain has curves, got {#list}`)
		for _, item in list do
			posesSeen[item.pose] = true
			-- Three stance phases (the idle breathes / accents), so the result never depends on where it was.
			for _, stanceT in { 0, 0.7, 1.9 } do
				local key = StanceLogic.sample(stance, stanceT, Config.Feel.Stance)
				local age = 0
				while age <= item.curve.duration do
					local sample = PoseCurveLogic.sample(item.curve, age)
					-- R235: CombatFx's share, the stance coming back over the recover (recoverT)
					local share = PoseCurveLogic.stanceShare(age, entry, 1, PoseCurveLogic.recoverT(item.curve, age))
					-- the strike (entry .. the last contact's hold end) is pinned to the pure curve; the recover then
					-- hands back to the stance (S18 checks that end)
					local c = item.curve
					local inStrike = age < c.contacts[#c.contacts] + c.hold
					for joint, a in item.curvePose do
						local layer = if key[joint] then stanceLayer(key[joint]) else CFrame.new()
						local isRoot = joint == "Root"
						local got = PoseCurveLogic.compose(layer, a, sample.strike, sample.dip, isRoot, share)
						if age == 0 then
							-- First frame: the joint starts exactly on the stance (blend FROM it: no pop).
							local first = layer * pureCurve(a, sample.strike, sample.dip, isRoot)
							assert(
								angleBetween(got, first) < 1e-3,
								`{item.move.id} {joint}: frame 0 starts on the stance`
							)
						end
						if age >= entry and inStrike then
							local want = pureCurve(a, sample.strike, sample.dip, isRoot)
							local off = angleBetween(got, want)
							assert(
								off <= TOLERANCE_DEG,
								`{heroId} {item.move.id} ({item.pose}) {joint} at {string.format("%.3f", age)} s: {string.format(
									"%.2f",
									off
								)} deg off the curve pose (stance composed on top?)`
							)
							local drift = (got.Position - want.Position).Magnitude
							assert(
								drift <= 0.01,
								`{heroId} {item.move.id} {joint}: {drift} studs off (Root keeps only the dip)`
							)
							-- What 24ac1ac wrote, for the control below.
							local old = layer * want
							worstOld = math.max(worstOld, angleBetween(old, want))
							checked += 1
						end
					end
					age += FRAME
				end
			end
		end
	end
	assert(posesSeen.JabRight and posesSeen.JabLeft and posesSeen.Heavy, "the jabs and the heavy are all covered")
	assert(checked > 500, `enough joint-frames checked, got {checked}`)
	-- Control: the old stance x curve composition is far outside the tolerance (Shield's buckler twist is 90 deg),
	-- so this case fails on 24ac1ac's formula.
	assert(worstOld > 45, `the old composition would be off by {worstOld} deg`)
end

cases["S17 gap 5 fix: a refused prediction fades the joint back onto the stance, not identity"] = function(world)
	local PoseCurveLogic = world.require("ReplicatedStorage.Shared.Logic.PoseCurveLogic")
	local layer = CFrame.Angles(math.rad(65), math.rad(-90), math.rad(-12)) -- Shieldwright's LeftShoulder stance
	local a = PoseCurveLogic.POSES.JabLeft.LeftShoulder
	local got = PoseCurveLogic.compose(layer, a, 0, 0, false, PoseCurveLogic.stanceShare(0.3, 0.06, 0))
	assert(angleBetween(got, layer) < 1e-3, "fade 0: exactly the stance (Stance.target takes over without a jump)")
end

return cases
