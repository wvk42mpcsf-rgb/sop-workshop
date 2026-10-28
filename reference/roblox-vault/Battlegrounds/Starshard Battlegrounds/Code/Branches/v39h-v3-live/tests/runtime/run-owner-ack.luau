-- Author: Lead Dev's Codex. Separate opt-in runner; the existing default flag-OFF runner is untouched.
-- `lune run tests/runtime/run-owner-ack.luau [case-name-filter]`
local fs = require("@lune/fs")
local process = require("@lune/process")
local Harness = require("./harness/OwnerAckHarness")
local files = {}
for _, name in fs.readDir("tests/runtime") do
	if string.match(name, "%.scenario%.luau$") then
		table.insert(files, name)
	end
end
table.sort(files)
local passed, failed, adapted = 0, 0, 0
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
		local world = Harness.new()
		local ok, err = pcall(cases[name], world)
		if ok and #world.errors > 0 then
			ok = false
			err = table.concat(world.errors, "\n")
		end
		adapted += world.ownerAckInputs.adapted
		if ok then
			passed += 1
			print(`PASS owner-ack ON :: {file} :: {name}`)
		else
			failed += 1
			print(`FAIL owner-ack ON :: {file} :: {name}\n{err}`)
		end
	end
end
print(`OwnerAck ON: {passed} passed, {failed} failed; {adapted} legacy intents adapted`)
-- An empty filter match must not be reported as a passing suite.
process.exit(if failed == 0 and passed > 0 then 0 else 1)
