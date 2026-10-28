-- R133: place-file settings and a static audit for writes Studio refuses at runtime.
-- v11 crashed on boot in Studio: WorldService wrote Workspace.FallenPartsDestroyHeight, which needs the
-- PluginOrOpenCloud capability. It now lives in default.project.json; these cases keep it there and keep src/
-- free of other script writes to properties only Studio (or a plugin) may set. The runtime harness also refuses
-- such writes as they happen (tests/runtime/harness/Instance.luau + the generated Capabilities.luau).
local fs = require("@lune/fs")
local serde = require("@lune/serde")

local Capabilities = require("./runtime/harness/Capabilities")
local Config = require("../src/shared/Config")
local expect = require("./lib/expect")

local cases = {}

local function project(): any
	return serde.decode("json", fs.readFile("default.project.json"))
end

local function blocked(className: string, prop: string): string?
	local current: string? = className
	while current do
		local entry = (Capabilities :: any)[current]
		if not entry then
			return nil
		end
		if entry.blocked[prop] then
			return entry.blocked[prop]
		end
		current = entry.super
	end
	return nil
end

cases["Workspace.FallenPartsDestroyHeight is set in the place file and matches Config.Map.KillHeight"] = function()
	local props = project().tree.Workspace["$properties"]
	expect.truthy(props.FallenPartsDestroyHeight ~= nil, "default.project.json Workspace $properties lacks it")
	expect.equal(props.FallenPartsDestroyHeight, Config.Map.KillHeight)
end

-- graphics-r1: Rojo 7.7.1 sets the place-only Lighting properties (scripts can't: PluginOrOpenCloud), so they live
-- in default.project.json and never in src/ (the scanner below flags any `Lighting.LightingStyle = ...`).
-- R300: plus the legacy Technology = Future (whose unified mapping is Realistic + true), so a Studio that still runs
-- the Technology migration lands on the same values (tests/R300Lighting.spec.luau checks the built XML).
cases["Lighting is LightingStyle Realistic + PrioritizeLightingQuality in the place file, Technology Future"] = function()
	local props = project().tree.Lighting["$properties"]
	expect.equal(props.LightingStyle, "Realistic")
	expect.equal(props.PrioritizeLightingQuality, true)
	expect.equal(props.Technology, "Future")
	expect.truthy(blocked("Lighting", "LightingStyle"), "scripts can't write LightingStyle")
	expect.truthy(blocked("Lighting", "PrioritizeLightingQuality"), "scripts can't write PrioritizeLightingQuality")
end

cases["the capability table knows the properties that broke or could break the boot"] = function()
	expect.truthy(blocked("Workspace", "FallenPartsDestroyHeight"), "FallenPartsDestroyHeight")
	expect.truthy(blocked("Workspace", "StreamingEnabled"), "StreamingEnabled")
	expect.truthy(blocked("Lighting", "Technology"), "Technology")
	expect.truthy(blocked("MeshPart", "MeshId"), "MeshId")
	expect.equal(blocked("Workspace", "Gravity"), nil)
	expect.equal(blocked("Players", "CharacterAutoLoads"), nil)
	expect.equal(blocked("Humanoid", "UseJumpPower"), nil)
end

-- Every `<service>.<Property> = ...` in src/ (services by their `local X = game:GetService("X")` name, plus
-- `workspace`), and a few properties that are refused on every class that has them.
local ALWAYS = { "MeshId", "Source", "RunContext", "RenderFidelity", "CollisionFidelity", "LevelOfDetail" }

local function luauFiles(dir: string, out: { string })
	for _, name in fs.readDir(dir) do
		local path = `{dir}/{name}`
		if fs.isDir(path) then
			if not string.find(path, "/shared/Net", 1, true) then
				luauFiles(path, out)
			end
		elseif string.match(name, "%.luau$") and name ~= "Net.luau" then
			table.insert(out, path)
		end
	end
	return out
end

cases["src/ never writes a property Studio refuses at runtime (static audit)"] = function()
	local problems = {}
	for _, path in luauFiles("src", {}) do
		local source = fs.readFile(path)
		local services: { [string]: string } = { workspace = "Workspace", Workspace = "Workspace" }
		for name, className in string.gmatch(source, 'local%s+(%w+)%s*=%s*game:GetService%("(%w+)"%)') do
			services[name] = className
		end
		local lineNumber = 0
		for line in string.gmatch(source .. "\n", "([^\n]*)\n") do
			lineNumber += 1
			for object, prop in string.gmatch(line, "([%w_]+)%.([%w_]+)%s*=[^=]") do
				local className = services[object]
				local reason = if className then blocked(className, prop) else nil
				if not reason and table.find(ALWAYS, prop) then
					reason = "refused on every class"
				end
				if reason then
					table.insert(problems, `{path}:{lineNumber} {object}.{prop} ({reason})`)
				end
			end
		end
	end
	expect.truthy(#problems == 0, "script writes Studio refuses:\n  " .. table.concat(problems, "\n  "))
end

cases["Main.server starts every service through the protected start helper"] = function()
	local source = fs.readFile("src/server/Main.server.luau")
	for _, name in
		{ "WorldService", "DataService", "CombatService", "HeroService", "MonetizationService", "DummyService" }
	do
		expect.truthy(string.find(source, `start("{name}", {name})`, 1, true), `{name} not started via start()`)
		expect.truthy(not string.find(source, `\n{name}.start()`, 1, true), `{name}.start() called bare`)
	end
end

return cases
