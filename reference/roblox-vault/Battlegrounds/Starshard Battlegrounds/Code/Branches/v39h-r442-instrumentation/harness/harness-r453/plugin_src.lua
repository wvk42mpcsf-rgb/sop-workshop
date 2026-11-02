-- TEMPORARY v39h R442 two-client launcher (Grok Bot, 2026-10-24 local). Acts ONLY in a place whose name contains
-- "starshard-v39h-temp". Never saves, never publishes; removed after the run.
local STS = game:GetService("StudioTestService")
local RunService = game:GetService("RunService")
local SS = game:GetService("ServerStorage")
local MARK = "starshard-v39h-temp"
local function log(s) warn("LNCH P " .. s) end
if not RunService:IsRunning() then
	local t0 = os.clock()
	while not string.find(string.lower(game.Name), MARK, 1, true) do
		if os.clock() - t0 > 240 then return end
		task.wait(1)
	end
	task.wait(12)
	log("EDIT ready place=" .. game.Name .. " version=" .. version())
	local ok, res = pcall(function() return STS:ExecuteMultiplayerTestAsync(2, { mark = MARK }) end)
	log("edit: multiplayer returned " .. tostring(ok) .. " " .. string.sub(tostring(res), 1, 300))
	task.wait(3)
	log("ALLDONE")
	return
end
if RunService:IsServer() and not RunService:IsClient() then
	local args
	local okA = pcall(function() args = STS:GetTestArgs() end)
	log("server args ok=" .. tostring(okA) .. " mark=" .. tostring(type(args) == "table" and args.mark))
	if type(args) ~= "table" or args.mark ~= MARK then return end
	local t0 = os.clock()
	while os.clock() - t0 < 960 do
		local r = SS:GetAttribute("R442Done")
		if r then
			log("server EndTest " .. tostring(r))
			STS:EndTest(tostring(r))
			return
		end
		task.wait(0.5)
	end
	STS:EndTest("plugin-timeout")
end
