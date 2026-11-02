-- codex/r309-polish-2: obsidian pro's R355 cheap perf items. #7 the HUD's RenderStepped and #10 the nameplates'
-- Heartbeat write only on change; #11 CombatFx's steady glow / shock ring reuse parked parts.
local FxPartPool = require("../src/shared/Logic/FxPartPool")
local WriteOnChange = require("../src/shared/Logic/WriteOnChange")
local expect = require("./lib/expect")
local fs = require("@lune/fs")
local roblox = require("@lune/roblox")

local cases = {}

local function section(src: string, from: string, to: string): string
	local a = string.find(src, from, 1, true)
	assert(a, `missing {from}`)
	local b = string.find(src, to, a + #from, true)
	assert(b, `missing {to}`)
	return string.sub(src, a, b)
end

cases["#7 WriteOnChange writes once per value; equal values (also fresh UDim2 / Color3) are skipped"] = function()
	local put, stats = WriteOnChange.new()
	local writes = 0
	local target = setmetatable({}, {
		__newindex = function(t, k, v)
			writes += 1
			rawset(t, "_" .. k, v)
		end,
	})
	-- 60 frames of an idle HUD: one write per property, then nothing
	for _ = 1, 60 do
		put(target, "Visible", true)
		put(target, "Text", "100")
		put(target, "Size", roblox.UDim2.fromScale(1, 0.5))
		put(target, "TextColor3", roblox.Color3.fromRGB(255, 200, 0))
	end
	expect.equal(writes, 4, "4 props, written once each")
	expect.equal(stats.skipped, 236, "the other 59 frames skip")
	put(target, "Text", "99")
	put(target, "Size", roblox.UDim2.fromScale(1, 0.25))
	expect.equal(writes, 6, "a change writes")
	expect.equal(rawget(target, "_Text"), "99")
	-- separate targets keep separate caches
	local other = {}
	expect.equal(put(other, "Text", "99"), true, "first write on another target")
	expect.equal(other.Text, "99")
end

cases["#7 the HUD RenderStepped routes its GUI writes through put() and caches Show HP Numbers"] = function()
	local src = fs.readFile("src/client/UI/Hud.luau")
	local loop = section(src, "RunService.RenderStepped:Connect(function(dt: number)", "\n\tend)")
	expect.equal(string.find(loop, "GetAttribute", 1, true), nil, "no GetAttribute per frame")
	-- no direct GUI property writes left in the loop (plain Lua fields such as slot.cooling are fine)
	local GUI = { "pickerHint", "hpText", "hp.frame", "guard.frame", "evasiveFill", "surgeFill", "surgeLabel" }
	for _, extra in { "surgeGlow", "slot.drain", "slot.timer", "comboFrame", "stunHint" } do
		table.insert(GUI, extra)
	end
	for _, name in GUI do
		local pattern = "\n%s*" .. string.gsub(name, "%.", "%%.") .. "%.%a+%s*="
		expect.equal(string.match(loop, pattern), nil, `direct write to {name} in the HUD loop`)
		expect.truthy(string.find(loop, `put({name}, "`, 1, true) ~= nil, `{name} goes through put`)
	end
	local puts = 0
	for _ in string.gmatch(loop, "put%(") do
		puts += 1
	end
	expect.truthy(puts >= 20, `HUD loop writes via put ({puts})`)
	expect.truthy(string.find(src, 'GetAttributeChangedSignal("Set_ShowHpNumbers")', 1, true) ~= nil)
	-- the bar setters the loop calls every frame also skip equal writes
	local theme = fs.readFile("src/client/UI/Theme.luau")
	expect.truthy(string.find(theme, "if label.Text ~= nextText then", 1, true) ~= nil, "bar label")
	expect.truthy(string.find(theme, "if trail.Size ~= size then", 1, true) ~= nil, "bar trail")
	expect.truthy(string.find(theme, "if fill.BackgroundColor3 ~= next then", 1, true) ~= nil, "bar colour")
end

cases["#10 nameplate tick: cached Humanoid, bar written only when health or max health changed"] = function()
	local src = fs.readFile("src/client/UI/Nameplates.luau")
	local tick = section(src, "local function tick()", "\nend\n")
	expect.equal(string.find(tick, "FindFirstChild", 1, true), nil, "no FindFirstChild* per frame")
	expect.truthy(string.find(tick, "plate.humanoid", 1, true) ~= nil, "uses the cached Humanoid")
	expect.truthy(string.find(tick, "humanoid.Parent ~= model", 1, true) ~= nil, "drops a removed Humanoid")
	local skip = string.find(tick, "if hp == plate.lastHp and max == plate.lastMax then", 1, true)
	local write = string.find(tick, "plate.fill.Size =", 1, true)
	expect.truthy(skip ~= nil and write ~= nil and skip < write, "the unchanged check runs before the writes")
	-- assign and release reset the cache (a reused plate redraws for its new model)
	expect.truthy(string.find(src, "p.humanoid = humanoid\n\t\t\tp.lastHp = nil", 1, true) ~= nil, "assign resets")
	expect.truthy(string.find(src, "plate.humanoid = nil\n\tplate.lastHp = nil", 1, true) ~= nil, "release resets")
end

cases["#11 FxPartPool: reuse parked parts, cap the spares, ignore a double release"] = function()
	local pool = FxPartPool.new(2)
	expect.equal(FxPartPool.take(pool), nil, "empty pool")
	-- a burst of 5 overlapping rings builds 5, then parks 2 and destroys 3
	local live = {}
	for i = 1, 5 do
		expect.equal(FxPartPool.take(pool), nil)
		FxPartPool.made(pool)
		live[i] = { id = i }
	end
	local kept = 0
	for _, part in live do
		if FxPartPool.give(pool, part) then
			kept += 1
		end
	end
	expect.equal(kept, 2, "cap 2 spares")
	expect.equal(FxPartPool.give(pool, live[2]), false, "full")
	-- 100 later rings, one at a time, build nothing new
	for _ = 1, 100 do
		local part = FxPartPool.take(pool)
		expect.truthy(part ~= nil, "reused")
		FxPartPool.give(pool, part)
	end
	expect.equal(pool.made, 5, "no new parts after the burst")
	expect.equal(pool.reused, 100)
	local one = FxPartPool.new(4)
	local item = { id = 1 }
	FxPartPool.give(one, item)
	FxPartPool.give(one, item)
	expect.equal(#one.free, 1, "double release parks once")
	expect.equal(FxPartPool.CAP, 8)
end

cases["#11 CombatFx steadyGlow / shockRing take pooled parts, no per-call Instance.new or Debris"] = function()
	local src = fs.readFile("src/client/Controllers/CombatFx.luau")
	local glow = section(src, "local function steadyGlow(", "\nend\n")
	local ring = section(src, "local function shockRing(", "\nend\n")
	for name, body in { steadyGlow = glow, shockRing = ring } do
		expect.equal(string.find(body, "Instance.new", 1, true), nil, `{name}: no Instance.new`)
		expect.equal(string.find(body, "Debris", 1, true), nil, `{name}: no Debris`)
		expect.truthy(string.find(body, "pooledPart(", 1, true) ~= nil, `{name}: pooled`)
		expect.truthy(string.find(body, "parkLater(", 1, true) ~= nil, `{name}: parked after`)
	end
	-- behaviour kept: Flashing Lights OFF glow is SmoothPlastic at 0.75, the ring claims budget first
	expect.truthy(string.find(glow, "Enum.Material.SmoothPlastic", 1, true) ~= nil)
	expect.truthy(string.find(glow, "ball.Transparency = 0.75", 1, true) ~= nil)
	expect.truthy(string.find(ring, "if not VfxBudget.claim(0.4) then", 1, true) ~= nil)
	local park = section(src, "local function parkLater(", "\nend\n")
	expect.truthy(string.find(park, "if part.Parent == nil then", 1, true) ~= nil, "a cleared part is dropped")
	expect.truthy(string.find(park, "part:Destroy()", 1, true) ~= nil, "over the cap: destroyed")
end

return cases
