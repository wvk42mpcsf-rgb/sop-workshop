-- Phase 1 item fixtures. Run from the repo root: lune run tests/items/run.luau
local fs = require("@lune/fs")
local process = require("@lune/process")
local luau = require("@lune/luau")

local P = require("../../current-v1157/scripts/ReplicatedStorage/ItemSystem/ItemPhase1")

local passed, failed = 0, 0
local function test(name, fn)
	local ok, err = pcall(fn)
	if ok then
		passed += 1
	else
		failed += 1
		print("FAIL " .. name .. "\n  " .. tostring(err))
	end
end

local function eq(a, b, msg)
	if a ~= b then
		error((msg or "expected equal") .. " (" .. tostring(a) .. " vs " .. tostring(b) .. ")")
	end
end

local function near(a, b, msg)
	if math.abs(a - b) > 1e-9 then
		error((msg or "expected near") .. " (" .. tostring(a) .. " vs " .. tostring(b) .. ")")
	end
end

local function has(hay, needle)
	if not string.find(hay, needle, 1, true) then
		error("missing snippet: " .. needle)
	end
end

-- ---------- roster ----------
test("roster is 24 and the five roles", function()
	local names = P.rosterNames()
	eq(#names, 24, "roster size")
	local counts = P.roleCounts()
	eq(counts.MOVE, 6)
	eq(counts.KNOCK, 7)
	eq(counts.CONTROL, 4)
	eq(counts.GUARD, 2)
	eq(counts.EVENT, 5)
	for _, name in ipairs(names) do
		local card = P.ROSTER[name]
		eq(type(card.counter), "string")
		eq(type(card.telegraph), "string")
		if card.counter == "" or card.telegraph == "" then error("empty card " .. name) end
	end
end)

test("shelved list is disjoint and includes the known cuts", function()
	eq(#P.SHELVED, 28, "shelved count")
	local seen = {}
	for _, name in ipairs(P.SHELVED) do
		if P.inRoster(name) then error(name .. " is both roster and shelved") end
		if seen[name] then error("duplicate shelved " .. name) end
		seen[name] = true
	end
	for _, name in ipairs({ "Tether Ball", "Magnet Mitt", "Firework Jar", "Geyser Whistle", "Rocket Ride", "Banana Peel" }) do
		if not seen[name] then error("missing shelved " .. name) end
	end
end)

test("shelf moves park non-roster tools and restore only Phase1 shelves", function()
	local tools = {
		{ name = "Foam Bat", starter = false, shelved = false },
		{ name = "Rocket Ride", starter = false, shelved = false },
		{ name = "Sword", starter = true, shelved = false },
		{ name = "Longbow", starter = false, shelved = false },
	}
	local on = P.planShelfMoves(tools, true)
	eq(#on, 2)
	local parked = {}
	for _, m in ipairs(on) do
		parked[m.name] = m.to
	end
	eq(parked["Rocket Ride"], "shelf")
	eq(parked["Longbow"], "shelf")
	eq(parked["Foam Bat"], nil)
	eq(parked["Sword"], nil)
	local off = P.planShelfMoves({
		{ name = "Rocket Ride", shelved = true, phase1 = true },
		{ name = "Old Nov12", shelved = true, phase1 = false },
		{ name = "Foam Bat", shelved = false, phase1 = false },
	}, false)
	eq(#off, 1)
	eq(off[1].name, "Rocket Ride")
	eq(off[1].to, "items")
end)

test("pool filter and cap ignore the starter sword", function()
	eq(P.allowedInPool("Foam Bat", true, false), true)
	eq(P.allowedInPool("Rocket Ride", true, false), false)
	eq(P.allowedInPool("Rocket Ride", false, false), true)
	eq(P.allowedInPool("Foam Bat", true, true), false)
	eq(P.cap(true), 4)
	eq(P.cap(false), 6)
	local tools = { { starter = true }, { starter = false }, { starter = false }, { starter = false }, { starter = false } }
	eq(P.heldCount(tools), 4)
	eq(P.isFull(tools, true), true)
	eq(P.isFull(tools, false), false)
end)

-- ---------- nerfs ----------
test("nerfs are halfway between current and the plan", function()
	for _, item in pairs(P.NERF_NOTES) do
		for _, row in pairs(item) do
			near(row.shipped, (row.old + row.planned) / 2, "halfway")
		end
	end
	near(P.TUNING["Shockwave Orb"].power, 73)
	near(P.TUNING["Shockwave Orb"].radius, 17)
	near(P.TUNING["Whale Call"].power, 70.5)
	near(P.TUNING["Whale Call"].warn, 1.3)
	near(P.TUNING["Boomerang"].outPower, 38)
	near(P.TUNING["Boomerang"].backPower, 33)
	eq(P.boomerangPower({ power = 46, outPower = 38, backPower = 33 }, 0.2), 38)
	eq(P.boomerangPower({ power = 46, outPower = 38, backPower = 33 }, 0.8), 33)
	eq(P.boomerangPower({ power = 46 }, 0.2), 46)
	eq(P.boomerangPower({ power = 46 }, 0.9), 46)
	-- KnockFixNov10c, when on, already hits these at 56. Halfway from that live number, not from the def.
	near(P.blendToPlan("Shockwave Orb", "power", nil), 73)
	near(P.blendToPlan("Shockwave Orb", "power", 56), 52)
	near(P.blendToPlan("Whale Call", "power", nil), 70.5)
	near(P.blendToPlan("Whale Call", "power", 56), 56)
end)

test("overlay sets cards and tune, and does not touch anims or sounds", function()
	local function sample()
		return {
			Items = {
				shock = { tool = "Shockwave Orb", lab = { power = 98, radius = 20, lift = 0.62 }, anims = { swing = { "RvHammerSlamB" } }, sounds = { equip = "Equip" }, ui = { rarity = "Epic" } },
				whale = { tool = "Whale Call", lab = { power = 85, warn = 1.1, lift = 1.35 }, anims = { idle = "HoldShared" }, sounds = { equip = "Equip" }, ui = { rarity = "Legendary" } },
				boom = { tool = "Boomerang", lab = { power = 46, out = 48 }, anims = { swing = { "RvThrowRelease" } }, sounds = { equip = "Equip" }, ui = { rarity = "Rare" } },
				leaf = { tool = "Leaf Blower", lab = { power = 13 }, anims = { swing = { "RvGunFire" } }, sounds = { equip = "Equip" }, ui = { rarity = "Epic" } },
				geyser = { tool = "Geyser Whistle", cooldown = 1.3, lab = { cooldown = 2.0, power = 40 }, anims = { swing = { "N15Use" } }, sounds = { swing = "Wind" } },
				bat = { tool = "Foam Bat", lab = { power = 24 }, anims = { swing = { "N15Bat" } }, sounds = { swing = "Whoosh" }, ui = { rarity = "Common" } },
			},
		}
	end
	local tuned = sample()
	local shockAnims = tuned.Items.shock.anims
	local shockSounds = tuned.Items.shock.sounds
	P.overlay(tuned, { tune = true })
	eq(tuned.Items.shock.role, "KNOCK")
	eq(tuned.Items.shock.tier, "Epic")
	eq(type(tuned.Items.shock.counter), "string")
	near(tuned.Items.shock.lab.power, 73)
	near(tuned.Items.shock.lab.radius, 17)
	near(tuned.Items.shock.lab.lift, 0.62)
	near(tuned.Items.whale.lab.power, 70.5)
	near(tuned.Items.whale.lab.warn, 1.3)
	eq(tuned.Items.whale.timed, false)
	near(tuned.Items.boom.lab.outPower, 38)
	near(tuned.Items.boom.lab.backPower, 33)
	eq(tuned.Items.boom.lab.power, 46)
	eq(tuned.Items.leaf.ui.rarity, "Rare")
	eq(tuned.Items.leaf.tier, "Rare")
	eq(tuned.Items.bat.lab.power, 24)
	eq(tuned.Items.geyser.cooldown, 2)
	eq(tuned.Items.geyser.lab.cooldown, 2)
	eq(tuned.Items.shock.anims, shockAnims)
	eq(tuned.Items.shock.sounds, shockSounds)
	local plain = sample()
	P.overlay(plain, { tune = false })
	eq(plain.Items.shock.lab.power, 98)
	eq(plain.Items.shock.role, "KNOCK")
	eq(plain.Items.leaf.ui.rarity, "Epic")
	eq(plain.Items.geyser.cooldown, 2)
	eq(plain.Items.geyser.lab.cooldown, 2)
end)

-- ---------- economy ----------
test("cap 4 pauses the timer and wastes nothing", function()
	local state = P.newGrantState(nil)
	local held = 1 -- spawn already given
	local grants = { 0 }
	local wasted = 0
	local opts = { interval = 5, cap = 4 }
	P.stepGrant(state, 0, held, opts)
	for t = 1, 40 do
		local r = P.stepGrant(state, t, held, opts)
		if r.grant then
			held += 1
			grants[#grants + 1] = t
			r = P.stepGrant(state, t, held, opts)
		end
		if r.wasted then wasted += 1 end
	end
	eq(#grants, 4, "grants until full")
	eq(grants[2], 5)
	eq(grants[3], 10)
	eq(grants[4], 15)
	eq(held, 4)
	eq(wasted, 0)
	eq(state.paused, true)
end)

test("using an item resumes the saved remainder", function()
	local state = P.newGrantState(15)
	local r = P.stepGrant(state, 12, 4, { interval = 5, cap = 4 })
	eq(r.paused, true)
	near(state.remain, 3)
	local again = P.stepGrant(state, 14, 4, { interval = 5, cap = 4 })
	eq(again.grant, false)
	near(state.remain, 3, "paused ticks must not eat the remainder")
	local resume = P.stepGrant(state, 18, 3, { interval = 5, cap = 4 })
	eq(resume.paused, false)
	eq(resume.grant, false)
	near(state.nextAt, 21)
end)

test("legacy drip wastes grants and keeps the timer moving", function()
	local state = P.newGrantState(nil)
	local held = 0
	local grants, wasted = 0, 0
	local opts = { interval = 5, cap = 6 }
	for t = 0, 60 do
		local r = P.legacyTick(state, t, held, opts)
		if r.grant then
			grants += 1
			held += 1
		elseif r.wasted then
			wasted += 1
		end
	end
	eq(grants, 6)
	eq(held, 6)
	if wasted < 6 then error("expected wasted legacy grants, got " .. wasted) end
	if state.nextAt <= 60 then error("legacy timer did not keep advancing") end
end)

test("role bag repeats, skips events and shelved names, and the first draw is not epic", function()
	local names = P.rosterNames()
	for _, extra in ipairs(P.SHELVED) do
		names[#names + 1] = extra
	end
	local rng = P.rngFrom(1157)
	local state = P.newGrantState(nil)
	local counts = {}
	local roles = { KNOCK = 0, MOVE = 0, CONTROL = 0, GUARD = 0, EVENT = 0 }
	for _ = 1, 10000 do
		local name = P.pickName(state, names, { economyOn = true, rng = rng })
		local card = P.ROSTER[name]
		if not card then error("drew a non-roster name " .. tostring(name)) end
		if card.role == "EVENT" then error("event in a timed draw: " .. name) end
		counts[name] = (counts[name] or 0) + 1
		roles[card.role] += 1
	end
	if roles.KNOCK < 3500 or roles.KNOCK > 7000 then error("knock share " .. roles.KNOCK) end
	if (counts["Foam Bat"] or 0) < 500 then error("Foam Bat too rare to learn: " .. tostring(counts["Foam Bat"])) end
	local repeats = 0
	for _ = 1, 400 do
		local st = P.newGrantState(nil)
		local seen, repeated = {}, false
		local drawRng = P.rngFrom(9000 + _)
		for _d = 1, 13 do
			local name = P.pickName(st, P.rosterNames(), { economyOn = true, rng = drawRng })
			if seen[name] then repeated = true end
			seen[name] = true
		end
		if repeated then repeats += 1 end
	end
	if repeats < 280 then error("only " .. repeats .. "/400 fighters saw a repeat in 13 draws") end
	for i = 1, 300 do
		local st = P.newGrantState(nil)
		local name = P.pickName(st, P.rosterNames(), { economyOn = true, spawn = true, rng = P.rngFrom(i) })
		local card = P.ROSTER[name]
		if card.tier == "Epic" or card.role == "EVENT" then error("spawn drew " .. name) end
	end
end)

test("economy off is uniform, including a shelved name", function()
	local rng = P.rngFrom(3)
	local state = P.newGrantState(nil)
	local sawRocket, sawFoam = false, false
	for _ = 1, 80 do
		local name = P.pickName(state, { "Foam Bat", "Rocket Ride" }, { economyOn = false, rng = rng })
		if name == "Rocket Ride" then sawRocket = true end
		if name == "Foam Bat" then sawFoam = true end
	end
	if not sawRocket or not sawFoam then error("uniform draw collapsed") end
end)

test("grants equip only an empty hand when the economy is on", function()
	eq(P.placeGrant(true, true), "backpack")
	eq(P.placeGrant(false, true), "equip")
	eq(P.placeGrant(true, false), "force")
	eq(P.placeGrant(false, false), "force")
end)

-- ---------- lifecycle and bug helpers ----------
test("projectile spawns during a step are not visited until the next step", function()
	local live = { a = true, b = true }
	local step = P.beginStep(live)
	local seen = {}
	for _, key in ipairs(step.keys) do
		if seen[key] then error("double step " .. tostring(key)) end
		seen[key] = true
		if key == "a" then P.noteSpawn(step, "mini") end
	end
	if seen.mini then error("mini was stepped in the tick it was born") end
	P.endStep(live, step)
	eq(live.mini, true)
	local step2 = P.beginStep(live)
	local n = 0
	local seen2 = {}
	for _, key in ipairs(step2.keys) do
		if seen2[key] then error("double step on the next tick") end
		seen2[key] = true
		n += 1
	end
	eq(n, 3)
	eq(seen2.mini, true)
end)

test("a dead owner cancels the strike and its telegraph exactly once", function()
	local strike = P.newStrike()
	local cancels = 0
	local situation = {
		stopped = false,
		genMatch = true,
		liveOn = true,
		hasOwner = true,
		ownerActive = false,
		onCancel = function() cancels += 1 end,
	}
	eq(P.releaseStrike(strike, situation), "cancel")
	eq(cancels, 1)
	eq(P.releaseStrike(strike, situation), "noop")
	eq(cancels, 1)
	local live = P.newStrike()
	eq(P.releaseStrike(live, {
		stopped = false, genMatch = true, liveOn = true, hasOwner = true, ownerActive = true,
	}), "fire")
	eq(P.releaseStrike(live, {
		stopped = true, genMatch = false, liveOn = false, hasOwner = true, ownerActive = false,
	}), "noop")
end)

test("zones owned by a dead fighter are the ones cleared, and bots are hooked", function()
	local owner, other = {}, {}
	local zones = { { owner = owner }, { owner = other }, { owner = owner } }
	local ix = P.ownedIndexes(zones, owner)
	eq(#ix, 2)
	eq(ix[1], 1)
	eq(ix[2], 3)
	local bodies = P.bodiesToHook({ "playerChar" }, { "botA", "botB" })
	eq(#bodies, 3)
	eq(bodies[1], "playerChar")
	eq(bodies[3], "botB")
end)

test("projectile LOS keeps the movement exclusion list and adds the target", function()
	local decoy, shooter, target = "decoy", "shooter", "target"
	local list = P.losExclude({ shooter, decoy, "LabFX" }, target)
	local have = {}
	for _, v in ipairs(list) do have[v] = true end
	eq(have[shooter], true)
	eq(have[decoy], true)
	eq(have[target], true)
	eq(#list, 4)
end)

test("a Shield-blocked trap is not consumed", function()
	eq(P.trapShouldConsume(true), false)
	eq(P.trapShouldConsume(false), true)
	eq(P.trapShouldConsume(nil), true)
end)

test("geyser parity cooldown is the server value", function()
	eq(P.PARITY["Geyser Whistle"].cooldown, 2)
end)

-- ---------- N15Shared ----------
test("N15Shared lane, tether, cone, and echo", function()
	local V = require("./vector3")
	local source = fs.readFile("9-SOP-v1157-ReplicatedStorage__ItemSystem__N15Shared.lua")
	local env = {
		Vector3 = V,
		math = math,
		typeof = typeof,
		type = type,
		string = string,
		ipairs = ipairs,
		pairs = pairs,
		tostring = tostring,
		error = error,
		getmetatable = getmetatable,
	}
	local chunk = luau.load(source, { debugName = "N15Shared", environment = setmetatable(env, { __index = _G }) })
	local Sh = chunk()
	local a = V.new(0, 0, 0)
	local dir = V.new(1, 0, 0)
	local hit = V.new(5, 1, 0.5)
	local ok = Sh.inLane(a, dir, 10, hit, 2, 6)
	eq(ok, true)
	local miss = Sh.inLane(a, dir, 10, V.new(5, 0, 5), 2, 6)
	eq(miss, false)
	local va, vb = Sh.tetherPull(V.new(0, 0, 0), V.new(20, 0, 0), 14, 24)
	if va.Magnitude < 1 then error("tether pull collapsed") end
	if va.X <= 0 then error("tether should pull A toward B") end
	if vb.X >= 0 then error("tether should pull B toward A") end
	local best = Sh.conePick(V.new(0, 2, 0), V.new(1, 0, 0), {
		{ pos = V.new(10, 2, 1) },
		{ pos = V.new(4, 2, 8) },
	}, 30, 0.5, 7)
	eq(best.pos.X, 10)
	eq(Sh.echoOk(V.new(1, 2, 3), V.new(4, 2, 3), 10), true)
	eq(Sh.echoOk(V.new(0, 0, 0), V.new(0, 500, 0), 1000), false)
	eq(Sh.finite({ X = 1, Y = 2, Z = 3 }), false)
	eq(Sh.finite(V.new(1, 2, 3)), true)
end)

-- ---------- wiring: the live sources call the helpers ----------
test("kept sources call the phase 1 helpers", function()
	local server = fs.readFile("11-SOP-v1157-ServerScriptService__LabItemsNov15Server.server.lua")
	local client = fs.readFile("14-SOP-v1157-StarterPlayer__StarterPlayerScripts__LabItemsNov15Client.client.lua")
	local defs = fs.readFile("8-SOP-v1157-ReplicatedStorage__ItemSystem__ExtraDefs_OvernightNov15.lua")
	local round = fs.readFile("current-v1157/scripts/ServerScriptService/RoundSystem.server.lua")
	local pace = fs.readFile("current-v1157/scripts/ServerScriptService/ItemPace5s.server.lua")
	local cap = fs.readFile("current-v1157/scripts/ServerScriptService/ItemCap.lua")
	local rehaul = fs.readFile("current-v1157/scripts/ServerScriptService/SOPItemRehaulSwitch.server.lua")
	local boom = fs.readFile("current-v1157/scripts/ServerScriptService/PillarItemsB1Server.server.lua")
	local nov9 = fs.readFile("current-v1157/scripts/ServerScriptService/PillarItemsNov9Server.server.lua")
	local boot = fs.readFile("current-v1157/scripts/ServerScriptService/ItemPhase1Boot.server.lua")
	local overlay = fs.readFile("current-v1157/scripts/ReplicatedStorage/ItemSystem/ExtraDefs_Phase1.lua")
	local hud = fs.readFile("current-v1157/scripts/StarterPlayer/StarterCharacterScripts/BackpackUI.client.lua")
	for _, needle in ipairs({
		"Phase1.beginStep", "Phase1.noteSpawn", "Phase1.endStep", "queueProj",
		"Phase1.releaseStrike", "Phase1.losExclude", "Phase1.trapShouldConsume",
		"Phase1.bodiesToHook", "Phase1.ownedIndexes", "runCharCancels", "strikeCancel",
	}) do
		has(server, needle)
	end
	has(client, "A.strikeCancel")
	has(client, "strikeMarks")
	has(defs, 'tool = "Geyser Whistle", kind = "lab", v2 = true, uses = 2, cooldown = 2.0')
	has(round, "Phase1.stepGrant")
	has(round, "Phase1.placeGrant")
	has(round, "Phase1.pickName")
	has(pace, "if economyOn() then return end")
	has(cap, "ItemCap.MAX = 4")
	has(rehaul, "if economyOn() then")
	has(boom, "Phase1.boomerangPower")
	has(nov9, "Phase1.blendToPlan")
	has(nov9, "tunedHit(\"Shockwave Orb\", \"power\"")
	has(nov9, "tunedHit(\"Whale Call\", \"power\"")
	has(boot, "Phase1.planShelfMoves")
	has(boot, "Phase1Shelved")
	has(overlay, "Phase1.overlay")
	has(hud, "SOPItemCap")
	if fs.isFile("current-v1157/scripts/ServerScriptService/CenterLootSpawner.server.lua") then
		error("centre loot was edited; Phase 1 keeps the current orb")
	end
end)

test("edited sources parse as Luau", function()
	local files = {
		"current-v1157/scripts/ReplicatedStorage/ItemSystem/ItemPhase1.lua",
		"current-v1157/scripts/ReplicatedStorage/ItemSystem/ExtraDefs_Phase1.lua",
		"current-v1157/scripts/ServerScriptService/ItemPhase1Boot.server.lua",
		"current-v1157/scripts/ServerScriptService/RoundSystem.server.lua",
		"current-v1157/scripts/ServerScriptService/ItemPace5s.server.lua",
		"current-v1157/scripts/ServerScriptService/ItemCap.lua",
		"current-v1157/scripts/ServerScriptService/SOPItemRehaulSwitch.server.lua",
		"current-v1157/scripts/ServerScriptService/PillarItemsB1Server.server.lua",
		"current-v1157/scripts/StarterPlayer/StarterCharacterScripts/BackpackUI.client.lua",
		"current-v1157/scripts/ServerScriptService/PillarItemsNov9Server.server.lua",
		"11-SOP-v1157-ServerScriptService__LabItemsNov15Server.server.lua",
		"14-SOP-v1157-StarterPlayer__StarterPlayerScripts__LabItemsNov15Client.client.lua",
		"8-SOP-v1157-ReplicatedStorage__ItemSystem__ExtraDefs_OvernightNov15.lua",
		"9-SOP-v1157-ReplicatedStorage__ItemSystem__N15Shared.lua",
	}
	for _, path in ipairs(files) do
		local ok, err = pcall(function()
			luau.load(fs.readFile(path), { debugName = path })
		end)
		if not ok then error(path .. ": " .. tostring(err)) end
	end
end)

test("licensed zip has no executable hooks or installers", function()
	local result = process.spawn("python3", { "tests/items/check_zip.py" })
	if not result.ok then
		error(result.stderr ~= "" and result.stderr or result.stdout)
	end
end)

print(string.format("items fixtures: %d passed, %d failed", passed, failed))
if failed > 0 then
	process.exit(1)
end
