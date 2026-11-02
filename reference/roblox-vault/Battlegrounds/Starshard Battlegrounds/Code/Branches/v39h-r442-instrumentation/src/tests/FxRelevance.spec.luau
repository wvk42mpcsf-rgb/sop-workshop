-- codex/fx-cull (R355 Performance Hotspot Read #2, obsidian pro 2026-10-23): relevance culling for HitFx / MoveFx /
-- WallPin. Pure rules (Shared/Logic/FxRelevance), Config.Vfx.Relevance, and the wiring: the server FireLists, the
-- client asks VfxBudget (the owner), and nothing else in the effect path decides on its own.
local fs = require("@lune/fs")
local roblox = require("@lune/roblox")
local Config = require("../src/shared/Config")
local FxRelevance = require("../src/shared/Logic/FxRelevance")
local expect = require("./lib/expect")

local Vector3 = roblox.Vector3
local cfg = Config.Vfx.Relevance
local cases = {}

local function strip(path: string): string
	return (string.gsub(fs.readFile(path), "%-%-[^\n]*", ""))
end

cases["config: N lives in Config.Vfx.Relevance; server radius above the desktop radius above the phone radius"] = function()
	expect.truthy(type(cfg.ServerRadius) == "number" and type(cfg.Desktop) == "number", "numbers")
	expect.truthy(cfg.ServerRadius > cfg.Desktop, "server sends wider than any client plays")
	expect.truthy(cfg.Desktop > cfg.Phone, "phones cull closer")
	expect.truthy(
		cfg.OffscreenNear > 0 and cfg.OffscreenNear < cfg.Phone,
		"off-screen near band inside the phone radius"
	)
	expect.truthy(table.isfrozen(Config), "Config stays frozen")
end

cases["server: recipients = within radius, plus involved players, plus anyone with no live fighter"] = function()
	local near, far, attacker, victim, picker = {}, {}, {}, {}, {}
	local origin = Vector3.new(0, 3, 0)
	local list = FxRelevance.recipients(origin, {
		{ player = near, position = Vector3.new(100, 3, 0) },
		{ player = far, position = Vector3.new(cfg.ServerRadius + 1, 3, 0) },
		{ player = attacker, position = Vector3.new(900, 3, 0) }, -- involved: always (e.g. a long-range hit)
		{ player = victim, position = Vector3.new(0, 3, 2) },
		{ player = picker, position = nil }, -- no live root: never culled
	}, cfg.ServerRadius, { [attacker] = true, [victim] = true })
	local set = {}
	for _, p in list do
		set[p] = true
	end
	expect.truthy(set[near] and set[attacker] and set[victim] and set[picker], "kept")
	expect.truthy(set[far] == nil, "beyond the radius: not sent")
	-- the boundary itself is in
	local edge = {}
	local onEdge = FxRelevance.recipients(
		origin,
		{ { player = edge, position = Vector3.new(cfg.ServerRadius, 3, 0) } },
		cfg.ServerRadius,
		{}
	)
	expect.equal(#onEdge, 1, "exactly at the radius is still sent")
end

cases["client: involved always full; far = skip; off-screen beyond the near band = audio; else full"] = function()
	local r = FxRelevance.clientRadius(false, "High", cfg)
	expect.equal(r, cfg.Desktop, "desktop High")
	expect.equal(FxRelevance.clientRadius(true, "High", cfg), cfg.Phone, "phone")
	expect.equal(FxRelevance.clientRadius(false, "Low", cfg), cfg.Phone, "Low tier uses the phone radius")
	expect.equal(FxRelevance.decide(true, false, 10000, r, cfg), "full", "my own hit, anywhere")
	expect.equal(FxRelevance.decide(false, true, r + 0.01, r, cfg), "skip", "beyond N")
	expect.equal(FxRelevance.decide(false, true, r, r, cfg), "full", "on-screen at N")
	expect.equal(FxRelevance.decide(false, false, cfg.OffscreenNear + 1, r, cfg), "audio", "off-screen, not close")
	expect.equal(FxRelevance.decide(false, false, cfg.OffscreenNear, r, cfg), "full", "off-screen but right beside me")
	expect.equal(FxRelevance.decide(false, false, math.huge, r, cfg), "skip", "no camera = nowhere")
end

cases["wiring: server FireLists HitFx / MoveFx / WallPin through fxRecipients; KO feed, Poof, Surge stay FireAll"] = function()
	local server = strip("src/server/Services/CombatService.luau")
	for _, name in { "HitFx", "MoveFx", "WallPin" } do
		expect.truthy(string.find(server, `Net.{name}.FireAll`, 1, true) == nil, `{name} is no longer FireAll`)
		expect.truthy(string.find(server, `Net.{name}.FireList(`, 1, true), `{name} is FireList`)
	end
	local _, viaHelper = string.gsub(server, "Net%.%w+%.FireList%(%s*fxRecipients%(", "")
	expect.truthy(viaHelper >= 3, `every FireList goes through fxRecipients ({viaHelper})`)
	for _, name in { "KoFeed", "Poof", "SurgeCinematic", "ProjectileSpawn", "ProjectileEnd" } do
		expect.truthy(string.find(server, `Net.{name}.FireAll`, 1, true), `{name} stays FireAll`)
	end
	expect.truthy(string.find(server, "fxRelevance.ServerRadius", 1, true), "the server radius comes from Config")
end

cases["wiring: VfxBudget owns the client decision; CombatFx gates the HitFx / MoveFx / WallPin / shot-end visuals"] = function()
	local budget = strip("src/client/Vfx/VfxBudget.luau")
	local at = string.find(budget, "function VfxBudget.relevance(", 1, true)
	assert(at, "VfxBudget.relevance exists")
	local body = string.sub(budget, at, (string.find(budget, "\nend", at, true)))
	expect.truthy(string.find(body, "look(workspace.CurrentCamera", 1, true), "camera sample through look()")
	expect.truthy(
		string.find(body, "FxRelevance.clientRadius(isPhone(), Quality.tier()", 1, true),
		"phone / tier radius"
	)
	local fx = strip("src/client/Controllers/CombatFx.luau")
	expect.truthy(string.find(fx, "FxRelevance", 1, true) == nil, "CombatFx never decides on its own")
	local _, asks = string.gsub(fx, "VfxBudget%.relevance%(", "")
	expect.equal(asks, 4, "HitFx, MoveFx, WallPin and ProjectileEnd ask VfxBudget")
	-- The local player's own combo count (HUD) is behind `involved`, which is always "full".
	local hit = string.find(fx, "Net.HitFx.On(function(data)", 1, true)
	assert(hit)
	local h = string.sub(fx, hit, hit + 6000)
	local rel = string.find(h, "VfxBudget.relevance(data.Position, involved)", 1, true)
	-- R447: the contact ball goes through contactFlash, which claims in every branch (VfxBudget.spec).
	local flash = string.find(h, "if visible then", 1, true)
		and string.find(h, "contactFlash(data.Position, color, big)", 1, true)
	local combo = string.find(h, "State.comboHit:fire(data.Combo)", 1, true)
	assert(rel and flash and combo, "relevance, the gated flash and the combo feed are all there")
	expect.truthy(rel < flash and flash < combo, "decided before any part is built")
	expect.truthy(string.find(h, "HitAudio.cues(", 1, true), "audio-only still plays the hit sounds")
	-- Reduced Effects / caps stay where they were: every built flash still claims.
	expect.truthy(
		string.find(fx, 'VfxBudget.relevance(data.Position, false) == "full" and VfxBudget.claim(0.2)', 1, true),
		"shot end"
	)
end

cases["cheap R355 fixes: cached raycast params (Hitboxes, landing) and no Surge PointLight on Low / phones"] = function()
	local hb = strip("src/server/Combat/Hitboxes.luau")
	local _, news = string.gsub(hb, "RaycastParams%.new%(", "")
	expect.equal(news, 1, "one RaycastParams constructor, reused")
	expect.truthy(string.find(hb, "Registry.version()", 1, true), "rebuilt only when the fighter set changes")
	local feel = strip("src/client/Vfx/Feel.luau")
	local w = string.find(feel, "function Feel.watchLanding", 1, true)
	assert(w)
	local body = string.sub(feel, w, (string.find(feel, "\nend", w, true)))
	local made = string.find(body, "RaycastParams.new()", 1, true)
	local loop = string.find(body, "Heartbeat", 1, true) or string.find(body, "Connect(", 1, true)
	assert(made and loop, "params and the per-frame watcher")
	expect.truthy(made < loop, "landing params are made once per watch, not per landing")
	local auras = strip("src/client/Vfx/Auras.luau")
	expect.truthy(
		string.find(
			auras,
			"if budget.auras and not VfxBudget.phone() then light(attachment, glow, 3, 14) else nil",
			1,
			true
		),
		"Surge body light: auras tier and not phone"
	)
end

return cases
