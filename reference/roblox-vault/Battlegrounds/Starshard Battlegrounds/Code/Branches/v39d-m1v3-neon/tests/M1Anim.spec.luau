-- v39b/v39c (codex/v39-m1-anim): the authored M1 clips. The pure gate / clip map / speed (M1AnimLogic), the flag
-- (on for the v39c private test build), the published ids (Config.Feel.M1Anim.Clips: one valid rbxassetid per clip,
-- a length equal to the source file's), and the source clip files themselves (assets/animations/<set>, so a v3 set is
-- held to the same rules): R15 joints in the R15 hierarchy, one "Hit" marker on the move's own contact share, a
-- length that fits the move at pace 1, Action priority, no loop, nothing but KeyframeSequence / Keyframe / Pose /
-- KeyframeMarker, no scripts and no asset references. Plus a source audit: ids only (no temp-id route, no
-- StudioAnims in the place), the CombatFx fallback, and the server never touching the clips.
local Common = require("../src/shared/Data/Heroes/Common")
local Config = require("../src/shared/Config")
local HeroRegistry = require("../src/shared/Data/HeroRegistry")
local M1AnimLogic = require("../src/shared/Logic/M1AnimLogic")
local expect = require("./lib/expect")
local fs = require("@lune/fs")
local roblox = require("@lune/roblox")
local serde = require("@lune/serde")

local cfg = Config.Feel.M1Anim :: M1AnimLogic.AnimConfig
local cases = {}

-- R15 part -> the part its Pose must sit under (HumanoidRootPart is the root Pose).
local R15_PARENT: { [string]: string } = {
	LowerTorso = "HumanoidRootPart",
	UpperTorso = "LowerTorso",
	Head = "UpperTorso",
	RightUpperArm = "UpperTorso",
	RightLowerArm = "RightUpperArm",
	RightHand = "RightLowerArm",
	LeftUpperArm = "UpperTorso",
	LeftLowerArm = "LeftUpperArm",
	LeftHand = "LeftLowerArm",
	RightUpperLeg = "LowerTorso",
	RightLowerLeg = "RightUpperLeg",
	RightFoot = "RightLowerLeg",
	LeftUpperLeg = "LowerTorso",
	LeftLowerLeg = "LeftUpperLeg",
	LeftFoot = "LeftLowerLeg",
}
local ALLOWED = { KeyframeSequence = true, Keyframe = true, Pose = true, KeyframeMarker = true }

local function allClips(): { string }
	local list = table.clone(M1AnimLogic.CHAIN)
	table.insert(list, M1AnimLogic.LAUNCHER)
	table.insert(list, M1AnimLogic.SLAM)
	return list
end

local SET_DIRS: { [string]: string } = { M1v2 = "assets/animations/m1-v2", M1v3 = "assets/animations/m1-v3" }

-- The pace-1 move each clip is authored for (Common.m1 timings).
local function referenceMoves(): { [string]: any }
	local m1 = Common.m1({ prefix = "T", names = {} })
	return {
		[M1AnimLogic.CHAIN[1]] = m1.chain[1],
		[M1AnimLogic.CHAIN[2]] = m1.chain[2],
		[M1AnimLogic.CHAIN[3]] = m1.chain[3],
		[M1AnimLogic.CHAIN[4]] = m1.chain[4],
		[M1AnimLogic.LAUNCHER] = m1.launcher,
		[M1AnimLogic.SLAM] = m1.slam,
	}
end

function cases.onForTheTestBuild()
	expect.equal(cfg.Enabled, true, "Config.Feel.M1Anim.Enabled is on for the v39c private test build")
	expect.equal(cfg.Attribute, "StarshardM1Anim", "Workspace attribute name")
	expect.truthy(cfg.FadeIn > 0 and cfg.FadeIn <= 0.1, "fade-in is short (clips are 0.32 s)")
end

function cases.gate()
	local off = table.clone(cfg)
	off.Enabled = false
	local on = table.clone(cfg)
	on.Enabled = true
	expect.equal(M1AnimLogic.active(off, nil), false, "flag off, no attribute: off")
	expect.equal(M1AnimLogic.active(off, true), true, "flag off + attribute: on")
	expect.equal(M1AnimLogic.active(on, nil), true, "flag on: on")
	expect.equal(M1AnimLogic.active(off, "true"), false, "a string attribute is not a boolean true")
	expect.equal(M1AnimLogic.active(off, 1), false, "a number attribute is not a boolean true")
end

function cases.publishedIds()
	local seen: { [string]: true } = {}
	local count = 0
	for name, ref in cfg.Clips do
		count += 1
		expect.truthy(table.find(allClips(), name) ~= nil, `{name}: a known clip name`)
		expect.truthy(M1AnimLogic.validId(ref.id), `{name}: {ref.id} is rbxassetid://<digits>`)
		expect.truthy(not seen[ref.id], `{name}: id not shared with another clip`)
		seen[ref.id] = true
	end
	expect.equal(count, #allClips(), "one id per clip")
	expect.equal(M1AnimLogic.validId("rbxassetid://123"), true, "digits id")
	expect.equal(M1AnimLogic.validId("rbxassetid://"), false, "empty id")
	expect.equal(M1AnimLogic.validId("http://www.roblox.com/asset/?id=1"), false, "url form rejected")
	expect.equal(M1AnimLogic.validId("rbxassetid://12a"), false, "non-digits rejected")
	expect.equal(M1AnimLogic.validId(123), false, "a number is not an id")
	expect.equal(M1AnimLogic.validId(nil), false, "nil")
end

function cases.clipForEveryHero()
	for _, hero in HeroRegistry.order do
		local chain = hero.m1.chain
		for index, move in chain do
			local want = if index == #chain then M1AnimLogic.CHAIN[4] else M1AnimLogic.CHAIN[(index - 1) % 3 + 1]
			expect.equal(M1AnimLogic.clipFor(hero, move), want, `{move.id}`)
		end
		expect.equal(M1AnimLogic.clipFor(hero, hero.m1.launcher), M1AnimLogic.LAUNCHER, `{hero.id} launcher`)
		expect.equal(M1AnimLogic.clipFor(hero, hero.m1.slam), M1AnimLogic.SLAM, `{hero.id} slam`)
		for _, list in { hero.skills, hero.surge.skills } do
			for _, move in list do
				expect.equal(M1AnimLogic.clipFor(hero, move), nil, `{move.id}: not an M1, no clip`)
			end
		end
	end
	local other = HeroRegistry.order[2]
	expect.equal(M1AnimLogic.clipFor(HeroRegistry.order[1], other.m1.chain[1]), nil, "another hero's M1: no clip")
end

function cases.speedFitsTheMove()
	for _, hero in HeroRegistry.order do
		for _, move in hero.m1.chain do
			local base = if move == hero.m1.chain[#hero.m1.chain] then 0.5 else 0.32
			local speed = M1AnimLogic.speed(base, move.duration)
			expect.truthy(math.abs(base / speed - move.duration) < 1e-9, `{move.id}: clip ends on the move's end`)
		end
	end
	expect.equal(M1AnimLogic.speed(0.32, 0.32), 1, "pace 1")
	expect.equal(M1AnimLogic.speed(0, 0.32), 1, "empty clip")
	expect.equal(M1AnimLogic.speed(0.32, 0), 1, "zero duration")
	expect.equal(M1AnimLogic.speed(0 / 0, 0.32), 1, "NaN length")
	expect.equal(M1AnimLogic.speed(0.32, 0 / 0), 1, "NaN duration")
end

-- v39d: every source set is held to the same rules; only the published set must match Config's lengths.
local function auditSet(set: string, published: boolean)
	local dir = SET_DIRS[set]
	expect.truthy(dir ~= nil, `set {set} has a source folder`)
	local reference = referenceMoves()
	for _, name in allClips() do
		local path = `{dir}/{name}.rbxmx`
		expect.truthy(fs.isFile(path), `{path} exists`)
		local text = fs.readFile(path)
		expect.truthy(not string.find(text, "rbxasset", 1, true), `{name}: no asset references`)
		expect.truthy(not string.find(text, "<Content", 1, true), `{name}: no Content properties`)
		expect.truthy(not string.find(text, "Script", 1, true), `{name}: no scripts`)
		expect.truthy(not string.find(text, "ProtectedString", 1, true), `{name}: no script source`)
		local _, httpCount = string.gsub(text, "http", "")
		expect.equal(httpCount, 1, `{name}: the only http is the xmlns header`)

		local roots = roblox.deserializeModel(text)
		expect.equal(#roots, 1, `{name}: one root`)
		local sequence = roots[1]
		expect.equal(sequence.ClassName, "KeyframeSequence", `{name}: a KeyframeSequence`)
		expect.equal(sequence.Name, name, `{name}: named like the clip (the swap contract)`)
		expect.equal(sequence.Loop, false, `{name}: no loop`)
		expect.equal(sequence.Priority, roblox.Enum.AnimationPriority.Action, `{name}: Action priority`)

		local length, markers, hitAt = 0, 0, nil
		for _, d in sequence:GetDescendants() do
			expect.truthy(ALLOWED[d.ClassName], `{name}: unexpected {d.ClassName}`)
			if d.ClassName == "Keyframe" then
				length = math.max(length, d.Time)
			elseif d.ClassName == "KeyframeMarker" then
				markers += 1
				expect.equal(d.Name, M1AnimLogic.MARKER, `{name}: marker name`)
				hitAt = d.Parent.Time
			elseif d.ClassName == "Pose" then
				if d.Parent.ClassName == "Keyframe" then
					expect.equal(d.Name, "HumanoidRootPart", `{name}: root pose`)
				else
					local want = R15_PARENT[d.Name]
					expect.truthy(want ~= nil, `{name}: {d.Name} is not an R15 part`)
					expect.equal(d.Parent.Name, want, `{name}: {d.Name} sits under {want}`)
				end
			end
		end
		local move = reference[name]
		if published then
			expect.truthy(math.abs(cfg.Clips[name].length - length) < 1e-6, `{name}: Config length matches the file`)
		end
		expect.equal(markers, 1, `{name}: exactly one Hit marker`)
		expect.truthy(math.abs(length - move.duration) < 0.005, `{name}: length {length} vs {move.duration}`)
		expect.truthy(
			hitAt ~= nil and math.abs(hitAt - move.hits[1].at) < 0.005,
			`{set}/{name}: Hit at {hitAt} vs contact {move.hits[1].at}`
		)
	end
end

function cases.clipFilesAreSafeR15()
	auditSet(cfg.Set, true)
end

function cases.reviewSetIsSafeR15()
	expect.equal(cfg.Review.Set, "M1v3", "the Studio review set")
	expect.truthy(cfg.Review.Set ~= cfg.Set, "the review set is not the published set")
	auditSet(cfg.Review.Set, false)
end

function cases.reviewGate()
	expect.equal(cfg.Review.Attribute, "StarshardM1v3", "review attribute name")
	expect.equal(M1AnimLogic.reviewOn(true, true), true, "Studio + attribute: review set")
	expect.equal(M1AnimLogic.reviewOn(false, true), false, "a live server never plays the review set")
	expect.equal(M1AnimLogic.reviewOn(true, nil), false, "Studio, no attribute: published set")
	expect.equal(M1AnimLogic.reviewOn(true, "true"), false, "a string is not a boolean true")
end

function cases.sourceAudit()
	local player = fs.readFile("src/client/Vfx/M1Anim.luau")
	-- v39d: the temp-id route exists for the Studio review set only, behind IsStudio + the review attribute.
	local _, registers = string.gsub(player, ":RegisterKeyframeSequence%(", "")
	expect.equal(registers, 1, "one temp-id call site")
	expect.truthy(string.find(player, "M1AnimLogic.reviewOn(isStudio", 1, true), "review set is Studio-gated")
	expect.truthy(string.find(player, "ContentProvider:PreloadAsync", 1, true), "published clips are preloaded")
	expect.truthy(string.find(player, "RunService.Stepped", 1, true), "R423: interrupted clips stop")
	expect.truthy(string.find(player, "M1AnimLogic.validId(ref.id)", 1, true), "ids are validated before use")
	expect.truthy(string.find(player, "M1AnimLogic.active", 1, true), "play goes through the gate")
	-- R430 loader port: only a ready track (Length > 0) plays; cold clips fall back now, never play late.
	expect.truthy(string.find(player, "loaded.Length > 0", 1, true), "R430: a cold track falls back to the pose")
	expect.truthy(string.find(player, "not usable(model)", 1, true), "R430: no clip on a stunned / dead rig")
	expect.truthy(string.find(player, "workspace.DescendantAdded", 1, true), "R430: dummies and NPCs warm too")
	expect.truthy(string.find(player, ":IsDescendantOf(model)", 1, true), "R430: a replaced Animator's clip stops")
	local _, loads = string.gsub(player, ":Play%(", "")
	expect.equal(loads, 1, "R430: one Play call site (no deferred playback from a warm-up)")

	local fx = fs.readFile("src/client/Controllers/CombatFx.luau")
	local startAt = string.find(fx, "local function startPose", 1, true)
	local playAt = string.find(fx, "M1Anim.play(model, hero, move)", 1, true)
	local curveAt = string.find(fx, "PoseCurveLogic.enabled(hero.id, curveConfig)", 1, true)
	expect.truthy(startAt and playAt and curveAt, "startPose, the clip hook and the curve path exist")
	expect.truthy(startAt < playAt and playAt < curveAt, "the clip is tried first, the curve / pose path stays")
	local _, plays = string.gsub(fx, "M1Anim%.play%(", "")
	expect.equal(plays, 1, "one clip call site")
	expect.truthy(string.find(fx, "M1Anim.isPlaying(model)", 1, true), "a playing clip suppresses the stance")

	local main = fs.readFile("src/server/Main.server.luau")
	local stripAt = string.find(main, "StudioAnims", 1, true)
	expect.truthy(stripAt ~= nil, "the server strips StudioAnims")
	expect.truthy(string.find(main, "IsStudio()", 1, true), "the strip runs outside Studio")
	expect.truthy(not string.find(main, "M1Anim", 1, true), "the server never reads the clips")
	expect.truthy(string.find(fx, "M1Anim.start()", 1, true), "CombatFx starts the preload")
	expect.truthy(string.find(fx, "M1Anim.stop(mine)", 1, true), "R423: a refused press stops its clip")
	local project = serde.decode("json", fs.readFile("default.project.json"))
	local folder = project.tree.ReplicatedStorage.StudioAnims
	expect.truthy(folder ~= nil and folder.M1v3 ~= nil, "the review clips ride in StudioAnims (stripped live)")
end

return cases
