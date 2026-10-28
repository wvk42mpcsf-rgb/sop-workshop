-- Lune test runner: `lune run tests/run.luau`. Finds tests/**/*.spec.luau and runs every case.
local fs = require("@lune/fs")
local process = require("@lune/process")

local specs = {}
local function walk(dir: string)
	for _, name in fs.readDir(dir) do
		local path = `{dir}/{name}`
		if fs.isDir(path) then
			walk(path)
		elseif string.match(name, "%.spec%.luau$") then
			table.insert(specs, path)
		end
	end
end
walk("tests")
table.sort(specs)

local passed, failed = 0, 0
for _, path in specs do
	-- require() is relative to this file (tests/), so strip the "tests/" prefix.
	local modPath = "./" .. string.gsub(string.sub(path, #"tests/" + 1), "%.luau$", "")
	local cases = (require :: any)(modPath)
	local names = {}
	for name in cases do
		table.insert(names, name)
	end
	table.sort(names)
	for _, name in names do
		local ok, err = pcall(cases[name])
		if ok then
			passed += 1
			print(`  PASS  {path} :: {name}`)
		else
			failed += 1
			print(`  FAIL  {path} :: {name}\n        {err}`)
		end
	end
end

print(`\n{passed} passed, {failed} failed`)
process.exit(if failed == 0 then 0 else 1)
