-- SOPTestItemCycle (assistant, Nov 8 2026, overnight job B): a PLAYTEST tool for SOP Test only, like SOPTestItemGiver.
-- Inert anywhere else (returns at once unless this is the SOP Test place); only the game's creator and the test alt count.
--   /tc cycle <n>  puts every round item in your hand one at a time, from number n (alphabetical), 4 s each, and prints
--                  "[ItemCycle] i/N <name> used=<yes|no> uses a->b" so a playtest can see which items do nothing
--   /tc auto       every round you are in, cycles the items not yet seen used (2 tries each); /tc report lists them
--   /tc stop       stops it
--   /tc log on|off relays this SERVER's script errors and warnings to your client output as "[SRV] ..." (default on for you)
if game.PlaceId ~= 0 --[[ID]] then return end
local Players = game:GetService("Players")
local RS = game:GetService("ReplicatedStorage")
local SS = game:GetService("ServerStorage")
local TCS = game:GetService("TextChatService")
local LogService = game:GetService("LogService")
local ALT = 0 --[[ID]]
local function allowed(p)
	if not p then return false end
	if p.UserId == ALT then return true end
	return game.CreatorType == Enum.CreatorType.User and p.UserId == game.CreatorId
end

local ev = RS:FindFirstChild("SOPTestLog")
if not ev then ev = Instance.new("RemoteEvent") ev.Name = "SOPTestLog" ev.Parent = RS end

local relayOn = {}
local queue, sentThisSec, secAt = {}, 0, os.clock()
local last, lastN = nil, 0
local busy = false
LogService.MessageOut:Connect(function(msg, typ)
	if busy then return end
	local keep = typ == Enum.MessageType.MessageError or typ == Enum.MessageType.MessageWarning or string.sub(msg, 1, 11) == "[ItemCycle]"
	if not keep then return end
	if string.find(msg, "MatteSkin", 1, true) then return end
	local tag = typ == Enum.MessageType.MessageError and "E " or (typ == Enum.MessageType.MessageWarning and "W " or "")
	local line = tag .. string.sub(msg, 1, 400)
	if line == last then lastN += 1 return end
	if lastN > 0 then table.insert(queue, "(x" .. lastN .. " more of the line above)") end
	last, lastN = line, 0
	table.insert(queue, line)
end)
task.spawn(function()
	while true do
		task.wait(0.25)
		if #queue > 0 then
			if os.clock() - secAt >= 1 then secAt, sentThisSec = os.clock(), 0 end
			busy = true
			for _, p in ipairs(Players:GetPlayers()) do
				if relayOn[p] ~= false and allowed(p) then
					local batch = {}
					for i = 1, math.min(#queue, 30 - sentThisSec) do table.insert(batch, queue[i]) end
					if #batch > 0 then pcall(function() ev:FireClient(p, batch) end) end
				end
			end
			local n = math.min(#queue, 30 - sentThisSec)
			sentThisSec += n
			for _ = 1, n do table.remove(queue, 1) end
			if #queue > 200 then queue = { "(log relay dropped " .. #queue .. " lines)" } end
			busy = false
		end
	end
end)

local cycling = {}
local auto = {}      -- [player] = true while "/tc auto" is on
local tried = {}     -- [player] = { [name] = tries in a live round }
local passed = {}    -- [player] = { [name] = true once used=yes }
local function clearAll(p)
	for _, c in ipairs({ p:FindFirstChildOfClass("Backpack"), p.Character }) do
		if c then for _, t in ipairs(c:GetChildren()) do if t:IsA("Tool") then t:Destroy() end end end
	end
end
local function names()
	local out = {}
	local items = SS:FindFirstChild("Items")
	if items then for _, t in ipairs(items:GetChildren()) do if t:IsA("Tool") then table.insert(out, t.Name) end end end
	table.sort(out)
	return out
end
local function cycle(p, from, autoMode)
	local token = {}
	cycling[p] = token
	local list = names()
	tried[p] = tried[p] or {}
	passed[p] = passed[p] or {}
	print(string.format("[ItemCycle] start %d of %d%s", from, #list, autoMode and " (auto)" or ""))
	for i = from, #list do
		if cycling[p] ~= token then return end
		if autoMode and (passed[p][list[i]] or (tried[p][list[i]] or 0) >= 2) then continue end
		if autoMode and p:GetAttribute("InRound") ~= true then print(string.format("[ItemCycle] paused at %d (not in round)", i)) cycling[p] = nil return end
		local char = p.Character
		local hum = char and char:FindFirstChildOfClass("Humanoid")
		if not (hum and hum.Health > 0) then print(string.format("[ItemCycle] stopped at %d (no live body)", i)) cycling[p] = nil return end
		clearAll(p)
		local tmpl = SS.Items:FindFirstChild(list[i])
		local c = tmpl:Clone()
		c:SetAttribute("R11Rolled", true)
		c.Parent = p:FindFirstChildOfClass("Backpack") or char
		task.wait(0.2)
		if c.Parent and c.Parent ~= char then pcall(function() hum:EquipTool(c) end) end
		local u0 = c:GetAttribute("Uses")
		local a0 = c:GetAttributes()
		print(string.format("[ItemCycle] hand %d %s", i, list[i]))
		task.wait(4)
		local gone = c.Parent == nil
		local u1 = (not gone) and c:GetAttribute("Uses") or nil
		local used = gone or (u0 ~= nil and u1 ~= nil and u1 < u0)
		if not used and not gone and u0 == nil then -- meter items (no Uses): any change of the tool's own state counts
			for k, v in pairs(c:GetAttributes()) do if a0[k] ~= v then used = true end end
		end
		if p:GetAttribute("InRound") == true and hum.Health > 0 then tried[p][list[i]] = (tried[p][list[i]] or 0) + 1 end
		if used then passed[p][list[i]] = true end
		print(string.format("[ItemCycle] %d/%d %s used=%s uses %s->%s inRound=%s", i, #list, list[i], used and "yes" or "no", tostring(u0), gone and "gone" or tostring(u1), tostring(p:GetAttribute("InRound"))))
	end
	print("[ItemCycle] done")
	cycling[p] = nil
end
local function run(p, text)
	if not allowed(p) then return end
	local arg = string.match(text or "", "^%s*/tc%s+(.+)$")
	if not arg then return end
	local n = tonumber(string.match(arg, "^cycle%s*(%d*)") or "") or (string.match(arg, "^cycle") and 1)
	if n then task.spawn(cycle, p, math.max(1, n)) return end
	if arg == "stop" then cycling[p] = nil auto[p] = nil print("[ItemCycle] stopped by chat") return end
	local af = tonumber(string.match(arg, "^auto%s+(%d+)$") or "")
	if af then
		passed[p] = passed[p] or {}
		for k, nm in ipairs(names()) do if k < af then passed[p][nm] = true end end
		arg = "auto"
	end
	if arg == "auto" then
		auto[p] = true
		print("[ItemCycle] auto on: every round you are in, the items not yet used get cycled")
		if p:GetAttribute("InRound") == true then task.spawn(cycle, p, 1, true) end
		return
	end
	if arg == "report" then
		local yes, no = {}, {}
		for _, nm in ipairs(names()) do
			if passed[p] and passed[p][nm] then table.insert(yes, nm) elseif tried[p] and tried[p][nm] then table.insert(no, nm .. "x" .. tried[p][nm]) end
		end
		print("[ItemCycle] REPORT used " .. #yes .. ": " .. table.concat(yes, ", "))
		print("[ItemCycle] REPORT not used " .. #no .. ": " .. table.concat(no, ", "))
		return
	end
	local w = string.match(arg, "^log%s+(%a+)")
	if w == "on" then relayOn[p] = true elseif w == "off" then relayOn[p] = false end
end
pcall(function()
	local cmd = Instance.new("TextChatCommand")
	cmd.Name = "SOPTestItemCycleCmd"
	cmd.PrimaryAlias = "/tc"
	cmd.Parent = TCS
	cmd.Triggered:Connect(function(src, text)
		local p = src and Players:GetPlayerByUserId(src.UserId)
		run(p, text)
	end)
end)
Players.PlayerRemoving:Connect(function(p) cycling[p] = nil relayOn[p] = nil auto[p] = nil tried[p] = nil passed[p] = nil end)
-- auto mode: a round you join starts the cycle 3 s after you are in it
local function hookAuto(p)
	p:GetAttributeChangedSignal("InRound"):Connect(function()
		if auto[p] and p:GetAttribute("InRound") == true then
			task.delay(3, function()
				if auto[p] and p:GetAttribute("InRound") == true and not cycling[p] then cycle(p, 1, true) end
			end)
		end
	end)
end
Players.PlayerAdded:Connect(hookAuto)
for _, p in ipairs(Players:GetPlayers()) do hookAuto(p) end
