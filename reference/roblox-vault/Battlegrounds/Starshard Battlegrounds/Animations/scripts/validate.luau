--!strict
-- Checks every out/*.rbxmx against spec.luau and the live hero data. Exit code 1 on any failure.
-- Run from the repo root: lune run animations/roblox-dev/validate.luau
-- Checks: one KeyframeSequence per file, Priority, Loop off, length, sorted keyframes from t=0, required
-- markers in order, Hit time = move data (+-1 frame), Smear brackets the Hit, valid R15 pose tree, full-body
-- keys, sane values, and per-hero playback speed keeping Hit on hits[1].at.
local fs = require("@lune/fs")
local process = require("@lune/process")
local roblox = require("@lune/roblox")
local Spec = require("./spec")
local Clips = require("./poses")
local HeroRegistry = require("../../src/shared/Data/HeroRegistry")

local OUT = "animations/roblox-dev/out"
local FRAME = 1 / 60
local TOL = FRAME / 2 + 1e-4

local PARENT: { [string]: string } = {
	LowerTorso = "HumanoidRootPart",
	UpperTorso = "LowerTorso",
	Head = "UpperTorso",
	LeftUpperArm = "UpperTorso",
	LeftLowerArm = "LeftUpperArm",
	LeftHand = "LeftLowerArm",
	RightUpperArm = "UpperTorso",
	RightLowerArm = "RightUpperArm",
	RightHand = "RightLowerArm",
	LeftUpperLeg = "LowerTorso",
	LeftLowerLeg = "LeftUpperLeg",
	LeftFoot = "LeftLowerLeg",
	RightUpperLeg = "LowerTorso",
	RightLowerLeg = "RightUpperLeg",
	RightFoot = "RightLowerLeg",
}
local JOINTS = 15

local failures, checks = 0, 0
local function check(ok: boolean, msg: string)
	checks += 1
	if not ok then
		failures += 1
		print(`  FAIL {msg}`)
	end
end

local kindByName: { [string]: string } = {}
for _, clip in Clips do
	kindByName[clip.name] = clip.kind
end

local function walkPoses(pose: any, parentName: string, count: { n: number }, file: string)
	for _, child in pose:GetChildren() do
		if child.ClassName == "Pose" then
			count.n += 1
			check(PARENT[child.Name] == parentName, `{file}: pose {child.Name} under {parentName}`)
			local cf = child.CFrame
			local x, y, z = cf.Position.X, cf.Position.Y, cf.Position.Z
			check(x == x and y == y and z == z, `{file}: {child.Name} position is NaN`)
			check(math.abs(x) <= 2 and math.abs(y) <= 2 and math.abs(z) <= 2, `{file}: {child.Name} moves > 2 studs`)
			check(child.Weight == 1, `{file}: {child.Name} weight {child.Weight}`)
			walkPoses(child, child.Name, count, file)
		end
	end
end

local clipLength: { [string]: number } = {}
local clipHit: { [string]: number } = {}

local files = {}
for _, name in fs.readDir(OUT) do
	if string.match(name, "%.rbxmx$") then
		table.insert(files, name)
	end
end
table.sort(files)
check(#files == #Clips, `expected {#Clips} clips in out/, found {#files} (run build.luau)`)

for _, file in files do
	print(file)
	local roots = roblox.deserializeModel(fs.readFile(`{OUT}/{file}`))
	check(#roots == 1 and roots[1].ClassName == "KeyframeSequence", `{file}: one KeyframeSequence root`)
	local seq = roots[1]
	local kind = kindByName[seq.Name]
	check(kind ~= nil and `{seq.Name}.rbxmx` == file, `{file}: name {seq.Name} not in poses.luau`)
	if not kind then
		continue
	end
	local spec = Spec[kind]
	check(seq.Priority.Name == spec.priority, `{file}: priority {seq.Priority.Name}, want {spec.priority}`)
	check(seq.Priority.Value >= 2 and seq.Priority.Value <= 5, `{file}: combat clips need Action..Action4`)
	check(seq.Loop == false, `{file}: Loop must be off`)

	local frames = seq:GetChildren()
	table.sort(frames, function(a, b)
		return a.Time < b.Time
	end)
	check(#frames >= 3, `{file}: at least 3 keyframes`)
	check(math.abs(frames[1].Time) < 1e-6, `{file}: first keyframe at 0`)
	local last = frames[#frames].Time
	clipLength[kind] = last
	if spec.maxLength then
		check(last <= spec.maxLength + TOL, `{file}: length {last} over cap {spec.maxLength}`)
	end
	check(math.abs(last - spec.length) <= TOL, `{file}: length {last}, want {spec.length}`)

	local markers: { { name: string, t: number } } = {}
	local prev = -1
	for _, frame in frames do
		check(frame.ClassName == "Keyframe", `{file}: child {frame.Name} is a {frame.ClassName}`)
		check(frame.Time > prev, `{file}: duplicate keyframe time {frame.Time}`)
		prev = frame.Time
		local poses = 0
		for _, child in frame:GetChildren() do
			if child.ClassName == "KeyframeMarker" then
				table.insert(markers, { name = child.Name, t = frame.Time })
			elseif child.ClassName == "Pose" then
				check(child.Name == "HumanoidRootPart", `{file}: root pose is {child.Name}`)
				local count = { n = 0 }
				walkPoses(child, "HumanoidRootPart", count, file)
				check(count.n == JOINTS, `{file}: keyframe {frame.Time} has {count.n}/{JOINTS} joints`)
				poses += 1
			end
		end
		check(poses <= 1, `{file}: keyframe {frame.Time} has {poses} root poses`)
	end

	-- Required markers, in order.
	local idx = 1
	for _, m in markers do
		if spec.markers[idx] == m.name then
			idx += 1
		end
	end
	check(idx > #spec.markers, `{file}: markers out of order or missing (want {table.concat(spec.markers, ", ")})`)

	local hits, smearOn, smearOff, recover = {}, nil, nil, nil
	for _, m in markers do
		if m.name == "Hit" then
			table.insert(hits, m.t)
		elseif m.name == "SmearOn" then
			smearOn = m.t
		elseif m.name == "SmearOff" then
			smearOff = m.t
		elseif m.name == "Recover" then
			recover = m.t
		end
	end
	if spec.hit then
		check(#hits == 1, `{file}: {#hits} Hit markers, want 1`)
		local h = hits[1] or -1
		clipHit[kind] = h
		check(math.abs(h - spec.hit) <= TOL, `{file}: Hit at {h}, move data says {spec.hit}`)
		check(smearOn ~= nil and smearOn < h, `{file}: SmearOn must come before Hit`)
		check(smearOff ~= nil and smearOff > h, `{file}: SmearOff must come after Hit`)
		check(recover ~= nil and recover > h, `{file}: Recover must come after Hit`)
		check(h >= 6 * FRAME, `{file}: Hit before frame 6 leaves no readable wind-up`)
	else
		check(#hits == 0, `{file}: reaction clips carry no Hit marker`)
	end
end

-- Per-hero playback: speed = clip length / move duration must keep Hit proportional to hits[1].at.
print("per-hero playback speed")
local SLOTS = { "M1_1", "M1_2", "M1_3", "M1_4" }
for _, hero in HeroRegistry.order do
	local speeds = {}
	local moves: { [string]: any } = {
		M1_1 = hero.m1.chain[1],
		M1_2 = hero.m1.chain[2],
		M1_3 = hero.m1.chain[3],
		M1_4 = hero.m1.chain[4],
		Launcher = hero.m1.launcher,
		Slam = hero.m1.slam,
	}
	for _, kind in { "M1_1", "M1_2", "M1_3", "M1_4", "Launcher", "Slam" } do
		local move, len, hit = moves[kind], clipLength[kind], clipHit[kind]
		if move and len and hit then
			local speed = len / move.duration
			local played = hit / speed
			check(
				math.abs(played - move.hits[1].at) <= TOL,
				`{hero.id} {kind}: Hit plays at {played}, data {move.hits[1].at}`
			)
			if table.find(SLOTS, kind) then
				table.insert(speeds, string.format("%.2f", speed))
			end
		end
	end
	print(`  {hero.id}: M1 track speed {table.concat(speeds, " / ")}`)
end

print(`{checks} checks, {failures} failed`)
process.exit(if failures == 0 then 0 else 1)
