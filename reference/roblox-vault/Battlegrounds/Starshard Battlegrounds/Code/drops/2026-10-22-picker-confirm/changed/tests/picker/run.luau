-- Standalone: lune run tests/picker/run.luau, from the project root.
local suites = { require("../Picker.spec"), require("./SelectionService.spec") }
local passed, failed = 0, 0
for _, cases in suites do
	local names = {}
	for name in cases do
		table.insert(names, name)
	end
	table.sort(names)
	for _, name in names do
		local ok, err = pcall(cases[name])
		if ok then
			passed += 1
			print("PASS " .. name)
		else
			failed += 1
			print("FAIL " .. name .. ": " .. tostring(err))
		end
	end
end
print(`{passed} passed, {failed} failed`)
assert(failed == 0, "picker regression failure")
