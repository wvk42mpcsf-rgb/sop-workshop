--!strict
-- codex/ui-roster-combined: the screenshot / UI-check dev hooks (SetSurge, StarshardDevUi) only exist behind the
-- same RunService:IsStudio() gate as the R133 StarshardDev hooks, so a live server or client never creates them.
local fs = require("@lune/fs")
local expect = require("./lib/expect")

local cases = {}

local function gatedBlock(source: string, marker: string): string?
	local gate = string.find(source, "if RunService:IsStudio() then", 1, true)
	if not gate then
		return nil
	end
	local stop = string.find(source, "\nend\n", gate, true)
	local block = string.sub(source, gate, stop or #source)
	return if string.find(block, marker, 1, true) then block else nil
end

cases["SetLightingVariant lives inside the server's Studio-only StarshardDev block and only accepts known looks"] = function()
	local source = fs.readFile("src/server/Main.server.luau")
	local block = gatedBlock(source, '"SetLightingVariant"')
	expect.truthy(block ~= nil, "SetLightingVariant is created inside if RunService:IsStudio()")
	expect.truthy(string.find(block :: string, "Config.LightingVariants", 1, true) ~= nil, "validated against config")
	local _, count = string.gsub(source, '"SetLightingVariant"', "")
	expect.equal(count, 1)
end

cases["SetSurge lives inside the server's Studio-only StarshardDev block and clamps to the meter max"] = function()
	local source = fs.readFile("src/server/Main.server.luau")
	local block = gatedBlock(source, '"SetSurge"')
	expect.truthy(block ~= nil, "SetSurge is created inside if RunService:IsStudio()")
	expect.truthy(string.find(block :: string, "math.clamp(value, 0, Config.Surge.Max)", 1, true) ~= nil, "clamped")
	local _, count = string.gsub(source, '"SetSurge"', "")
	expect.equal(count, 1)
end

cases["StarshardDevUi lives inside the client's Studio-only dev block and only drives HUD state (combo counter, Shop / Settings open)"] = function()
	local source = fs.readFile("src/client/Main.client.luau")
	local block = gatedBlock(source, '"StarshardDevUi"')
	expect.truthy(block ~= nil, "StarshardDevUi is created inside if RunService:IsStudio()")
	expect.truthy(string.find(block :: string, "State.comboHit:fire", 1, true) ~= nil, "display only")
	local _, count = string.gsub(source, '"StarshardDevUi"', "")
	expect.equal(count, 1)
end

return cases
