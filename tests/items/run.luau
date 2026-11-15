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
test("roster is 20 and the five roles", function()
	local names = P.rosterNames()
	eq(#names, 20, "roster size")
	local counts = P.roleCounts()
	eq(counts.MOVE, 4)
	eq(counts.KNOCK, 5)
	eq(counts.CONTROL, 4)
	eq(counts.GUARD, 5)
	eq(counts.EVENT, 2)
	for _, name in ipairs(names) do
		local card = P.ROSTER[name]
		eq(type(card.counter), "string")
		eq(type(card.telegraph), "string")
		if card.counter == "" or card.telegraph == "" then error("empty card " .. name) end
	end
end)

test("shelved list is disjoint and includes the known cuts", function()
	eq(#P.SHELVED, 49, "shelved count")
	local seen = {}
	for _, name in ipairs(P.SHELVED) do
		if P.inRoster(name) then error(name .. " is both roster and shelved") end
		if seen[name] then error("duplicate shelved " .. name) end
		seen[name] = true
	end
	for _, name in ipairs({
		"Tether Ball", "Magnet Mitt", "Firework Jar", "Geyser Whistle", "Rocket Ride",
		"Swap", "Decoy Duck", "Shuffle", "Snow Globe", "Star Shower", "Whale Call",
		"Rolling Log", "Boomerang", "Meteor Mitt", "Hover Board", "Bridge Roll",
		"Foam Bat", "Cherry Bomb", "Shield",
	}) do
		if not seen[name] then error("missing shelved " .. name) end
	end
	if seen["Banana Peel"] then error("Banana Peel is a live item") end
	if seen["Bonk Hammer"] then error("Bonk Hammer was shelved") end
	if not P.inRoster("Snap Trap") or not P.inRoster("Ice Wall") then error("kept names missing") end
end)

test("shelf moves park non-roster tools and restore only Phase1 shelves", function()
	local tools = {
		{ name = "Bonk Hammer", starter = false, shelved = false, roster20 = true },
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
	eq(parked["Bonk Hammer"], nil)
	eq(parked["Sword"], nil)
	local off = P.planShelfMoves({
		{ name = "Rocket Ride", shelved = true, phase1 = true },
		{ name = "Old Nov12", shelved = true, phase1 = false },
		{ name = "Bonk Hammer", shelved = false, phase1 = false, roster20 = true },
	}, false)
	eq(#off, 2)
	local back = {}
	for _, m in ipairs(off) do
		back[m.name] = m.to
	end
	eq(back["Rocket Ride"], "items")
	eq(back["Bonk Hammer"], "shelf")
end)

test("pool filter and cap ignore the starter sword", function()
	eq(P.allowedInPool("Bonk Hammer", true, false), true)
	eq(P.allowedInPool("Rocket Ride", true, false), false)
	eq(P.allowedInPool("Foam Bat", true, false), false)
	eq(P.allowedInPool("Rocket Ride", false, false), true)
	eq(P.allowedInPool("Bonk Hammer", true, true), false)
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
	eq(tuned.Items.shock.role, nil)
	eq(tuned.Items.bat.role, nil)
	near(tuned.Items.shock.lab.power, 73)
	near(tuned.Items.shock.lab.radius, 17)
	near(tuned.Items.shock.lab.lift, 0.62)
	near(tuned.Items.whale.lab.power, 70.5)
	near(tuned.Items.whale.lab.warn, 1.3)
	eq(tuned.Items.whale.timed, nil)
	near(tuned.Items.boom.lab.outPower, 38)
	near(tuned.Items.boom.lab.backPower, 33)
	eq(tuned.Items.boom.lab.power, 46)
	eq(tuned.Items.leaf.ui.rarity, "Rare")
	eq(tuned.Items.leaf.tier, nil)
	eq(tuned.Items.bat.lab.power, 24)
	eq(tuned.Items.geyser.cooldown, 2)
	eq(tuned.Items.geyser.lab.cooldown, 2)
	eq(tuned.Items.shock.anims, shockAnims)
	eq(tuned.Items.shock.sounds, shockSounds)
	local plain = sample()
	P.overlay(plain, { tune = false })
	eq(plain.Items.shock.lab.power, 98)
	eq(plain.Items.shock.role, nil)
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

test("role bag repeats, keeps events rare, skips shelved names, and the first draw is not epic", function()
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
		counts[name] = (counts[name] or 0) + 1
		roles[card.role] += 1
	end
	if roles.KNOCK < 3500 or roles.KNOCK > 7000 then error("knock share " .. roles.KNOCK) end
	if roles.EVENT > 1200 then error("events too common " .. roles.EVENT) end
	if roles.EVENT < 50 then error("events never showed up " .. roles.EVENT) end
	if (counts["Bonk Hammer"] or 0) < 500 then error("Bonk Hammer too rare to learn: " .. tostring(counts["Bonk Hammer"])) end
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
	local roster = fs.readFile("current-v1157/scripts/ReplicatedStorage/ItemSystem/ItemRoster20.lua")
	local assets = fs.readFile("current-v1157/scripts/ReplicatedStorage/ItemSystem/ItemAssets.lua")
	local vfxData = fs.readFile("current-v1157/scripts/ReplicatedStorage/ItemSystem/ItemVFXData.lua")
	local vfx = fs.readFile("current-v1157/scripts/ReplicatedStorage/ItemSystem/ItemVFX_Roster20.lua")
	local server = fs.readFile("current-v1157/scripts/ServerScriptService/Roster20Server.server.lua")
	local tools = fs.readFile("current-v1157/scripts/ServerScriptService/Roster20Tools.lua")
	local client = fs.readFile("current-v1157/scripts/StarterPlayer/StarterPlayerScripts/Roster20Client.client.lua")
	local defs = fs.readFile("current-v1157/scripts/ReplicatedStorage/ItemSystem/ExtraDefs_Roster20.lua")
	has(roster, "Bonk Hammer")
	has(roster, "Tornado Fan")
	has(assets, "meshId = \"\"")
	has(vfxData, "M.SNAP = 0.06")
	has(vfx, "EasingStyle.Back")
	has(server, "N9.hit")
	has(server, "R20Bubble")
	has(tools, "R20Accent")
	has(client, "fromLegacy")
	has(defs, "Phase1.overlay")
	has(boot, "Roster20Tools")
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
		"current-v1157/scripts/ReplicatedStorage/ItemSystem/ItemCombat.lua",
		"current-v1157/scripts/ReplicatedStorage/ItemSystem/ItemModels.lua",
		"art/ai/asset_ids.lua",
		"current-v1157/scripts/ReplicatedStorage/ItemSystem/ItemRoster20.lua",
		"current-v1157/scripts/ReplicatedStorage/ItemSystem/ItemAssets.lua",
		"current-v1157/scripts/ReplicatedStorage/ItemSystem/ItemVFXData.lua",
		"current-v1157/scripts/ReplicatedStorage/ItemSystem/ItemVFX_Roster20.lua",
		"current-v1157/scripts/ReplicatedStorage/ItemSystem/VfxAssets.lua",
		"current-v1157/scripts/ReplicatedStorage/ItemSystem/ItemAnims_Roster20.lua",
		"art/ai/vfx_assets.lua",
		"current-v1157/scripts/ReplicatedStorage/ItemSystem/ExtraDefs_Roster20.lua",
		"current-v1157/scripts/ServerScriptService/Roster20Server.server.lua",
		"current-v1157/scripts/ServerScriptService/Roster20Loot.server.lua",
		"current-v1157/scripts/ServerScriptService/Roster20Tools.lua",
		"current-v1157/scripts/StarterPlayer/StarterPlayerScripts/Roster20Client.client.lua",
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

-- ---------- roster 20 numbers, assets, vfx rules ----------
local R20 = require("../../current-v1157/scripts/ReplicatedStorage/ItemSystem/ItemRoster20")
local Assets = require("../../current-v1157/scripts/ReplicatedStorage/ItemSystem/ItemAssets")
local VFX = require("../../current-v1157/scripts/ReplicatedStorage/ItemSystem/ItemVFXData")

test("every live item has a card, a cap-legal hit, a windup and ten vfx rules", function()
	eq(#R20.ITEMS, 20)
	local cats = { Combat = 0, Mobility = 0, Trap = 0, Buff = 0, Event = 0 }
	for _, item in ipairs(R20.ITEMS) do
		eq(P.inRoster(item.tool), true)
		eq(type(item.control), "string")
		eq(type(item.desc), "string")
		eq(type(item.source), "string")
		eq(type(item.sounds), "table")
		eq(type(item.anim), "string")
		if not R20.powerOk(item) then error(item.tool .. " power over the tier cap") end
		if not R20.verticalOk(item) then error(item.tool .. " vertical over the cap") end
		if not R20.ccOk(item) then error(item.tool .. " cc over 1.5s") end
		if not R20.windupOk(item) then error(item.tool .. " windup out of range") end
		if not R20.rulesOk(item) then error(item.tool .. " needs 10 vfx rule lines") end
		cats[item.category] = (cats[item.category] or 0) + 1
		local comp = VFX.get(item.vfx)
		if not comp then error(item.tool .. " missing vfx composition") end
		if not VFX.timingOk(comp) then error(item.tool .. " vfx timing") end
		if math.abs(comp.anticipation - item.windup) > 1e-6 then
			error(item.tool .. " windup does not match its vfx anticipation")
		end
		local spec = Assets.get(item.tool)
		if not spec then error(item.tool .. " missing asset") end
		if not Assets.idsEmpty(spec) then error(item.tool .. " mesh id should start empty") end
		if not Assets.fallbackOk(spec) then error(item.tool .. " procedural fallback is incomplete") end
	end
	eq(cats.Combat, 5)
	eq(cats.Mobility, 4)
	eq(cats.Trap, 4)
	eq(cats.Buff, 5)
	eq(cats.Event, 2)
	eq(R20.get("Snap Trap").lab.root, 1.5)
	eq(R20.get("Boom Blaster").lab.fuse, 0.5)
	eq(R20.get("Meteor Strike").lab.delay, 1.2)
	eq(R20.get("Bonk Hammer").mech, "n15_foambat")
	eq(R20.get("Rocket Dash").mech, "n15_dash")
	eq(R20.get("Meteor Strike").mech, "n15_comet")
	eq(R20.get("Grapple Hook").mech, "r20_grapple")
end)

local Combat = require("../../current-v1157/scripts/ReplicatedStorage/ItemSystem/ItemCombat")

test("grapple pulls to a surface and yanks a player", function()
	local miss = Combat.grapplePlan("miss")
	eq(miss.ok, false)
	eq(miss.mode, "miss")
	local pull = Combat.grapplePlan("surface")
	eq(pull.ok, true)
	eq(pull.mode, "pull")
	local x, y, z = Combat.grapplePoint(10, 2, 4, 0, 1, 0, pull.standoff)
	near(x, 10)
	near(y, 2 + pull.standoff)
	near(z, 4)
	local yank = Combat.grapplePlan("player")
	eq(yank.mode, "yank")
	eq(yank.standoff, 4)
	local server = fs.readFile("current-v1157/scripts/ServerScriptService/Roster20Server.server.lua")
	has(server, "pullModel")
	has(server, "rayHook")
	has(server, "mode == \"yank\"")
	local vfx = fs.readFile("current-v1157/scripts/ReplicatedStorage/ItemSystem/ItemVFX_Roster20.lua")
	has(vfx, "GrappleRope")
	has(vfx, "function M.rope")
end)

test("bubble blocks every knockback source", function()
	for _, source in ipairs(Combat.KNOCK_SOURCES) do
		eq(Combat.bubbleBlocks(source), true, source)
	end
	eq(Combat.bubbleBlocks(nil), true)
	local server = fs.readFile("current-v1157/scripts/ServerScriptService/Roster20Server.server.lua")
	has(server, "N9.hit")
	has(server, "ih.push")
	has(server, "ih.pushItem")
	has(server, "R20Bubble")
end)

test("giant uses ScaleTo and falls back to R15 BodyScale", function()
	local scaled = Combat.giantScale(1, 1.45, true)
	eq(scaled.method, "ScaleTo")
	near(scaled.scale, 1.45)
	eq(Combat.scaleStuck(1.45, 1.45), true)
	eq(Combat.scaleStuck(1.45, 1), false)
	eq(Combat.scaleStuck(1.45, nil), false)
	local body = Combat.giantScale(1, 1.45, false)
	eq(body.method, "BodyScale")
	near(body.BodyWidthScale, 1.45)
	near(body.BodyHeightScale, 1.45)
	near(body.BodyDepthScale, 1.45)
	near(body.HeadScale, 1.45)
	local server = fs.readFile("current-v1157/scripts/ServerScriptService/Roster20Server.server.lua")
	has(server, "ScaleTo")
	has(server, "BodyWidthScale")
	has(server, "BodyHeightScale")
	has(server, "BodyDepthScale")
	has(server, "HeadScale")
end)

test("tornado is a continuous cone, not four full hits", function()
	eq(Combat.inCone(0, 5, 0, 0, -1, 0, 5, -10, 24, 0.55, 6), true)
	eq(Combat.inCone(0, 5, 0, 0, -1, 10, 5, 0, 24, 0.55, 6), false)
	eq(Combat.inCone(0, 5, 0, 0, -1, 0, 5, -30, 24, 0.55, 6), false)
	near(Combat.fanImpulse(18, 0.016), 18 * 0.016)
	eq(Combat.fanImpulse(18, 0), 0)
	local server = fs.readFile("current-v1157/scripts/ServerScriptService/Roster20Server.server.lua")
	has(server, "WindVolume")
	has(server, "stepFans")
	has(server, "fanImpulse")
	if string.find(server, "for i = 0, ticks - 1", 1, true) then
		error("fan still uses discrete ticks")
	end
end)

test("centre loot weights favour common over legendary", function()
	local entries = {
		{ name = "Bonk Hammer", tier = "Common" },
		{ name = "Meteor Strike", tier = "Legendary" },
	}
	local counts = { ["Bonk Hammer"] = 0, ["Meteor Strike"] = 0 }
	local n = 0
	local function rng()
		n += 1
		return (n % 11) / 11
	end
	for _ = 1, 11 do
		local name = Combat.weightedPick(entries, rng)
		counts[name] += 1
	end
	eq(counts["Bonk Hammer"], 10)
	eq(counts["Meteor Strike"], 1)
	eq(Combat.lootWeight("Rare"), 5)
	eq(Combat.lootWeight("Epic"), 2)
	eq(Combat.weightedPick({}, rng), nil)
	local loot = fs.readFile("current-v1157/scripts/ServerScriptService/Roster20Loot.server.lua")
	has(loot, "weightedPick")
	has(loot, "CenterLoot")
	if fs.isFile("current-v1157/scripts/ServerScriptService/CenterLootSpawner.server.lua") then
		error("centre loot spawner must stay the locked script")
	end
end)

test("each item has its own sfx key aliased to an existing clip", function()
	local seen = {}
	for _, item in ipairs(R20.ITEMS) do
		for _, slot in ipairs({ "swing", "hit", "equip" }) do
			local key = item.sounds[slot]
			if type(key) ~= "string" or string.sub(key, 1, 4) ~= "r20_" then
				error(item.tool .. " " .. slot .. " is not a roster key")
			end
			if seen[key] then error("duplicate sfx key " .. key) end
			seen[key] = true
			local clip = R20.resolveSfx(key)
			if type(clip) ~= "string" or clip == key then
				error(item.tool .. " " .. slot .. " has no placeholder clip")
			end
		end
	end
	eq(R20.resolveSfx(R20.get("Bonk Hammer").sounds.swing), "Whoosh")
	eq(R20.resolveSfx(R20.get("Grapple Hook").sounds.hit), "Chain")
	local client = fs.readFile("current-v1157/scripts/StarterPlayer/StarterPlayerScripts/Roster20Client.client.lua")
	has(client, "resolveSfx")
end)

test("mesh ids stay empty and document the AI orientation", function()
	local assets = fs.readFile("current-v1157/scripts/ReplicatedStorage/ItemSystem/ItemAssets.lua")
	has(assets, "meshId = \"\"")
	has(assets, "MeshId = \"\"")
	has(assets, "The FBX is Z-up, 1 unit tall, centred on the ground, with -Y forward.")
	local tools = fs.readFile("current-v1157/scripts/ServerScriptService/Roster20Tools.lua")
	has(tools, "math.rad(-90), math.rad(180), 0")
	local readme = fs.readFile("art/ai/README.md")
	local slugs = {
		"bonk-hammer", "boom-blaster", "punch-glove-gun", "thunder-staff", "stomp-boots",
		"rocket-dash", "grapple-hook", "bounce-pad", "blink-crystal", "banana-peel",
		"snap-trap", "spring-mine", "fake-item-box", "giant-potion", "bubble-shield",
		"speed-soda", "angel-wings", "ice-wall", "meteor-strike", "tornado-fan",
	}
	eq(#slugs, 20)
	for _, slug in ipairs(slugs) do
		has(readme, slug)
	end
	for _, item in ipairs(R20.ITEMS) do
		local spec = Assets.get(item.tool)
		eq(spec.MeshId, "")
		eq(spec.TextureId, "")
		if not Assets.idsEmpty(spec) then error(item.tool .. " ids should be empty") end
	end
end)

test("every item vfx has a cast, an impact and an end", function()
	local vfx = fs.readFile("current-v1157/scripts/ReplicatedStorage/ItemSystem/ItemVFX_Roster20.lua")
	has(vfx, "function M.cast")
	has(vfx, "function M.impact")
	has(vfx, "function M.ending")
	has(vfx, "EasingStyle.Back")
	has(vfx, "Size = full * 0.04")
	for _, item in ipairs(R20.ITEMS) do
		local comp = VFX.get(item.vfx)
		if comp.cast == nil or comp.impact == nil or comp.ending ~= "shrink" then
			error(item.tool .. " missing cast, impact, or end")
		end
	end
end)

test("vfx snap is one to two frames and dissipation shrinks", function()
	eq(VFX.SNAP, 0.06)
	if VFX.DISSIPATE < 0.5 then error("dissipate too short") end
	local vfx = fs.readFile("current-v1157/scripts/ReplicatedStorage/ItemSystem/ItemVFX_Roster20.lua")
	has(vfx, "EasingStyle.Back")
	has(vfx, "Size = full * 0.04")
	has(vfx, "PointLight")
	has(vfx, "ParticleEmitter")
	has(vfx, "Highlight")
	local assets = fs.readFile("current-v1157/scripts/ReplicatedStorage/ItemSystem/ItemAssets.lua")
	has(assets, "No outline")
	has(vfx, "PickupGlow")
end)

local Models = require("../../current-v1157/scripts/ReplicatedStorage/ItemSystem/ItemModels")
local AssetIds = require("../../art/ai/asset_ids")

test("a missing or failed model asset falls back to the procedural tool", function()
	eq(Models.visualPlan(0, true, ""), "procedural")
	eq(Models.visualPlan(0, false, "rbxassetid://1"), "mesh")
	eq(Models.visualPlan(42, false, "rbxassetid://1"), "procedural")
	eq(Models.visualPlan(42, true, ""), "model")
	eq(Models.shouldLoad(0), false)
	eq(Models.shouldLoad(42), true)
	eq(Models.idOf(AssetIds, "bonk-hammer"), 126422002120031)
	eq(Models.idOf({ bonk_hammer = 15.5 }, "bonk_hammer"), 0)
	eq(Models.idOf({ bonk_hammer = 15 }, "bonk_hammer"), 15)
	local uploaded = {
		stomp_boots = 72474491813129,
		bonk_hammer = 126422002120031,
		boom_blaster = 110118816648900,
		punch_glove_gun = 94947882463166,
		thunder_staff = 111131356780540,
		rocket_dash = 95674252333596,
		grapple_hook = 84221015122453,
		bounce_pad = 78988805859377,
		blink_crystal = 97863725251465,
		banana_peel = 90902320845898,
		snap_trap = 91188450737821,
		spring_mine = 89491372379008,
		fake_item_box = 124305375730339,
		giant_potion = 75362957903059,
		tornado_fan = 128716490919985,
	}
	for slug, id in pairs(uploaded) do
		eq(AssetIds[slug], id)
		eq(Models.shouldLoad(id), true)
	end
	for _, slug in ipairs({ "speed_soda", "angel_wings", "ice_wall", "meteor_strike", "bubble_shield" }) do
		eq(AssetIds[slug], 0)
		eq(Models.shouldLoad(Models.idOf(AssetIds, slug)), false)
	end
	for _, slug in ipairs({ "speed_soda", "angel_wings", "ice_wall", "meteor_strike" }) do
		eq(Models.UNMADE[slug], true)
	end
	local count = 0
	for tool, slug in pairs(Models.SLUG) do
		count += 1
		local spec = Assets.get(tool)
		eq(spec.ModelAssetId, AssetIds[slug])
		eq(spec.slug, slug)
		local grip = Models.gripFor(slug)
		eq(type(grip.hold[2]), "number")
	end
	eq(count, 20)
	if Models.gripFor("bonk_hammer").hold[2] <= 0.5 then
		error("the hammer head should sit above the hand")
	end
	eq(Models.gripFor("punch_glove_gun").attach, "hand")
	eq(Models.gripFor("boom_blaster").attach, "hand")
	eq(Models.gripFor("stomp_boots").attach, "feet")
	eq(Models.gripFor("angel_wings").attach, "back")
	local _, sy = Models.scaleOf(Assets.get("Bonk Hammer").meshSize)
	near(sy, 3.2)
	local tools = fs.readFile("current-v1157/scripts/ServerScriptService/Roster20Tools.lua")
	has(tools, "InsertService")
	has(tools, "LoadAsset")
	has(tools, "procedural tool")
	local vfx = fs.readFile("current-v1157/scripts/ReplicatedStorage/ItemSystem/ItemVFX_Roster20.lua")
	has(vfx, "EasingStyle.Quint")
	has(vfx, "MAX_FX")
	has(vfx, "function M.bubbleDome")
	has(vfx, "function M.crescent")
	has(vfx, "function M.spiral")
	has(vfx, "function M.brickBurst")
	has(vfx, "OutlineTransparency = 1")
end)

test("uploaded vfx ids, grips, and poses are wired", function()
	Vector3 = require("./vector3")
	local manifest = require("../../art/ai/vfx_assets")
	local same = require("../../current-v1157/scripts/ReplicatedStorage/ItemSystem/VfxAssets")
	eq(manifest.textures.slash_strip, 78706882295643)
	eq(manifest.textures.flip_lightning, 124320809586458)
	eq(manifest.meshes.slash_arc_h, 84962781526872)
	eq(manifest.models.tornado_cone, 80030596667583)
	eq(manifest.models.slash_arc_h, 134884663206437)
	eq(manifest.icons.bonk_hammer, 129478990223079)
	eq(manifest.icons.bubble_shield, 128658399211587)
	eq(manifest.icons.meteor_strike, 95195287232648)
	eq(manifest.flipbooks.flip_star_flash, true)
	eq(manifest.flipbooks.flip_smoke_puff, true)
	eq(manifest.meshSizes.shockwave_flat.Y, 0)
	eq(manifest.meshSizes.slash_arc_v.X, 0)
	eq(same.icons.stomp_boots, manifest.icons.stomp_boots)
	local function axis(v, s)
		return math.max(v * s, 0.05)
	end
	near(axis(manifest.meshSizes.shockwave_flat.Y, 3), 0.05)
	near(axis(manifest.meshSizes.slash_arc_h.Y, 2), 0.2)
	local seen = {}
	for _, slug in pairs(Models.SLUG) do
		local g = Models.gripFor(slug)
		local key = table.concat(g.rot, ",")
		if seen[key] then error("grip rotation is shared: " .. slug) end
		seen[key] = true
		eq(type(g.pos[1]), "number")
		eq(type(g.pose), "string")
	end
	local hold, axisName = Models.boundsHold({ 1, 4, 1 })
	eq(axisName, "y")
	near(hold[2], 2)
	local Anims = require("../../current-v1157/scripts/ReplicatedStorage/ItemSystem/ItemAnims_Roster20")
	eq(Anims.SEQUENCE[1].dur >= 0.12, true)
	eq(Anims.SEQUENCE[2].dur, 0.05)
	eq(Anims.SEQUENCE[2].ease, "BackOut")
	eq(Anims.SEQUENCE[3].phase, "hold")
	eq(Anims.SEQUENCE[3].dur, 0.06)
	near(Anims.ease("BackOut", 1), 1)
	near(Anims.ease("QuintOut", 0), 0)
	eq(Anims.styleOf("bonk_hammer"), "heavy")
	eq(Anims.styleOf("stomp_boots"), "stomp")
	eq(Anims.styleOf("giant_potion"), "drink")
	eq(Anims.styleForAction("glove"), "pistol")
	local vfx = fs.readFile("current-v1157/scripts/ReplicatedStorage/ItemSystem/ItemVFX_Roster20.lua")
	has(vfx, "LoadAsset")
	has(vfx, "CreateMeshPartAsync")
	has(vfx, "TextureID")
	has(vfx, "slash_strip")
	has(vfx, "slash_eroded")
	has(vfx, "swirl_streaks")
	has(vfx, "beam_spiral")
	has(vfx, "facet_hex")
	has(vfx, "ring_halo")
	has(vfx, "shockwave_ring")
	has(vfx, "FlipbookLayout")
	has(vfx, "Grid4x4")
	has(vfx, "0.05")
	has(vfx, "MeshId")
	has(vfx, "sparkles_main.dds")
	has(vfx, "smoke_main.dds")
	has(vfx, "fire_main.dds")
	local client = fs.readFile("current-v1157/scripts/StarterPlayer/StarterPlayerScripts/Roster20Client.client.lua")
	has(client, "ItemVFX_Roster20")
	has(client, "R20Pose")
	local server = fs.readFile("current-v1157/scripts/ServerScriptService/Roster20Server.server.lua")
	has(server, "Roster20Anim")
	has(server, "Roster20VfxTemplates")
	local ui = fs.readFile("current-v1157/scripts/StarterPlayer/StarterCharacterScripts/BackpackUI.client.lua")
	has(ui, "RosterIcon")
	has(ui, "LightDirection")
	if string.find(client, 'WaitForChild("ItemVFX")', 1, true) then
		error("client still requires the live ItemVFX module")
	end
	if string.find(vfx, 'WaitForChild("ItemAnims")', 1, true) then
		error("effects still require the live ItemAnims module")
	end
	has(vfx, "ItemAnims_Roster20")
	has(vfx, "RegisterKeyframeSequence")
	has(vfx, "swingTrail")
	has(vfx, "crackLinger")
end)

test("every roster item is big, readable, and has a verb", function()
	local Roster = require("../../current-v1157/scripts/ReplicatedStorage/ItemSystem/ItemRoster20")
	local Anims = require("../../current-v1157/scripts/ReplicatedStorage/ItemSystem/ItemAnims_Roster20")
	eq(#Roster.ITEMS, 20)
	for _, item in ipairs(Roster.ITEMS) do
		local spec = Assets.get(item.tool)
		if not spec then error(item.tool .. " has no asset") end
		local target = spec.targetLength
		if item.tool == "Bonk Hammer" then
			near(target, 5)
		elseif item.tool == "Stomp Boots" then
			near(target, 2.2)
		elseif type(target) ~= "number" or target < 3.5 or target > 5 then
			error(item.tool .. " targetLength should sit between 3.5 and 5")
		end
		if type(item.shout) ~= "string" or not string.find(item.shout, ":", 1, true) then
			error(item.tool .. " needs a short shout")
		end
		if type(item.cooldown) ~= "number" or item.cooldown <= 0 then
			error(item.tool .. " needs a cooldown")
		end
		if type(item.telegraph) ~= "string" or item.telegraph == "" then
			error(item.tool .. " needs a telegraph")
		end
		if type(item.vfx) ~= "string" then error(item.tool .. " needs vfx") end
		if not (item.sounds and item.sounds.swing and item.sounds.hit) then
			error(item.tool .. " needs swing and hit sounds")
		end
		local style = Anims.styleOf(spec.slug)
		if not Anims.STYLES[style] then error(item.tool .. " has no pose") end
		local clip = Anims.buildClip(style)
		if #clip < 4 then error(style .. " clip is too short") end
		if not Anims.angles(style, "windup").RootJoint then
			error(style .. " is missing the body lean")
		end
	end
	local sx, sy, sz = Models.fitSize({ X = 1, Y = 2, Z = 1 }, 5)
	near(math.max(sx, sy, sz), 5)
	near(sy, 5)
	local tools = fs.readFile("current-v1157/scripts/ServerScriptService/Roster20Tools.lua")
	has(tools, "targetLength")
	has(tools, "ItemId")
	has(tools, "1.6")
	local server = fs.readFile("current-v1157/scripts/ServerScriptService/Roster20Server.server.lua")
	has(server, "GetPartBoundsInRadius")
	has(server, "PlatformStand")
	has(server, "TrapLabel")
	has(server, "AssemblyLinearVelocity")
	has(server, "n15_foambat")
	local vfx = fs.readFile("current-v1157/scripts/ReplicatedStorage/ItemSystem/ItemVFX_Roster20.lua")
	has(vfx, "Trail")
	has(vfx, "LightEmission = 1")
	has(vfx, "ground_crack")
	local client = fs.readFile("current-v1157/scripts/StarterPlayer/StarterPlayerScripts/Roster20Client.client.lua")
	has(client, "R20Shout")
	has(client, "TrapLabel")
	has(client, "r20_wall")
end)

print(string.format("items fixtures: %d passed, %d failed", passed, failed))
if failed > 0 then
	process.exit(1)
end
