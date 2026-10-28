--!strict
-- Tiny assertion helpers for Lune tests (no Roblox needed).
local expect = {}

function expect.equal<T>(actual: T, expected: T, msg: string?)
	if actual ~= expected then
		error(`{msg or "expected equal"}: expected {tostring(expected)}, got {tostring(actual)}`, 2)
	end
end

function expect.truthy(value: any, msg: string?)
	if not value then
		error(msg or "expected truthy value", 2)
	end
end

function expect.errors(fn: () -> (), msg: string?)
	if pcall(fn) then
		error(msg or "expected function to error", 2)
	end
end

return expect
