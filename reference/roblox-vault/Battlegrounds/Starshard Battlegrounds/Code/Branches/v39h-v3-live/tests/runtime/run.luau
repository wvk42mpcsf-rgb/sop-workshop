-- Runtime scenario runner: `lune run tests/runtime/run.luau` (check.sh stage "runtime (lune)").
-- Each case gets a FRESH fake server (tests/runtime/harness/World) running the real src/ modules.
local fs = require("@lune/fs")
local process = require("@lune/process")

local World = require("./harness/World")

local files = {}
for _, name in fs.readDir("tests/runtime") do
	if string.match(name, "%.scenario%.luau$") then
		table.insert(files, name)
	end
end
table.sort(files)

local passed, failed = 0, 0
local frames, casts = 0, 0
local only = process.args[1]
for _, file in files do
	local cases = (require :: any)("./" .. string.gsub(file, "%.luau$", ""))
	local names = {}
	for name in cases do
		if only == nil or string.find(name, only, 1, true) then
			table.insert(names, name)
		end
	end
	table.sort(names)
	for _, name in names do
		local world = World.new()
		local ok, err = pcall(cases[name], world)
		if ok and #world.errors > 0 then
			ok = false
			err = `server thread error(s):\n          ` .. table.concat(world.errors, "\n          ---\n          ")
		end
		frames += world.frames
		casts += world.raycasts or 0
		if ok then
			passed += 1
			print(`  PASS  {file} :: {name}`)
		else
			failed += 1
			print(`  FAIL  {file} :: {name}\n        {err}`)
		end
	end
end

print(`\n{passed} scenarios passed, {failed} failed ({frames} simulated frames, {casts} raycasts)`)
process.exit(if failed == 0 then 0 else 1)
