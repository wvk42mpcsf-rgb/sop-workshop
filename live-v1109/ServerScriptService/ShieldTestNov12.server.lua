-- ShieldTestNov12 (assistant, Nov 12 2026, overnight lead) — PLAYTEST helper, SOP Test place + the test alt ONLY (inert anywhere else).
-- Lets a scripted real client check the OG Shield's forward barrier: while the alt is in a round it is handed one Shield (equipped);
-- while the alt holds it raised, every 1.6 s a small TEST hit is sent through the game's own push (ItemHandler.pushItem) alternately
-- from the FRONT and from BEHIND, and the result goes to the alt's client log ("[ShieldTest] front blocked=true pct=…").
-- Nobody else is ever touched. Off with ReplicatedStorage.ShieldBarrierNov12 attribute AltTest = false.
if game.PlaceId ~= 0 --[[ID]] then return end
local Players = game:GetService("Players")
local RS = game:GetService("ReplicatedStorage")
local SS = game:GetService("ServerStorage")
local ALT = 0 --[[ID]]
local sw = RS:WaitForChild("ShieldBarrierNov12", 30)
if not sw then return end
local ev = RS:FindFirstChild("ShieldTestNov12Log")
if not ev then ev = Instance.new("RemoteEvent") ev.Name = "ShieldTestNov12Log" ev.Parent = RS end
local function on() return sw.Value and sw:GetAttribute("AltTest") ~= false end
local function say(p, s) pcall(function() ev:FireClient(p, s) end) end
local running = {}
local lastGive = {}
local roundsRun = {}
local function shieldIn(char)
	for _, t in ipairs(char:GetChildren()) do if t:IsA("Tool") and t:GetAttribute("ItemId") == "Shield" then return t end end
	return nil
end
local function run(p)
	if running[p] then return end
	running[p] = true
	task.wait(3)
	local n = 0
	roundsRun[p] = (roundsRun[p] or 0) + 1
	if roundsRun[p] > 2 then running[p] = nil return end -- only the first 2 rounds of a session, and 80 s each, so other tests can use the alt after
	local t0 = os.clock()
	while p.Parent and p:GetAttribute("InRound") and on() and os.clock() - t0 < 80 do
		local char = p.Character
		local hum = char and char:FindFirstChildOfClass("Humanoid")
		local root = char and char:FindFirstChild("HumanoidRootPart")
		if hum and root and hum.Health > 0 then
			local t = shieldIn(char)
			if not t then
				local bp = p:FindFirstChildOfClass("Backpack")
				t = bp and bp:FindFirstChild("Shield")
				if not t and (os.clock() - (lastGive[p] or 0)) > 8 then
					lastGive[p] = os.clock()
					local src = SS:FindFirstChild("Items") and SS.Items:FindFirstChild("Shield")
					if src then t = src:Clone() t:SetAttribute("R11Rolled", true) t.Parent = bp say(p, "given Shield") end
				end
				if t then pcall(function() hum:EquipTool(t) end) end
			elseif char:GetAttribute("SOPBarrierUp") == true then
				n += 1
				local front = (n % 3 ~= 0) -- 2 of 3 from the front, so a held wall reaches the break in a test session
				local lv = root.CFrame.LookVector
				local look = Vector3.new(lv.X, 0, lv.Z).Unit
				local dir = front and -look or look -- a push from the front points backward
				local ih = _G.SOPItemHandler
				local ok, res = false, nil
				if ih and ih.pushItem then ok, res = pcall(ih.pushItem, root, dir, 6, 0, nil) end
				say(p, string.format("%s landed=%s pct=%s state=%s", front and "front" or "back", tostring(ok and res), tostring(t:GetAttribute("MeterValue")), tostring(t:GetAttribute("MeterState"))))
			end
		end
		task.wait(1.6)
	end
	running[p] = nil
end
local function watch(p)
	if p.UserId ~= ALT then return end
	p:GetAttributeChangedSignal("InRound"):Connect(function() if p:GetAttribute("InRound") and on() then task.spawn(run, p) end end)
	if p:GetAttribute("InRound") and on() then task.spawn(run, p) end
end
Players.PlayerAdded:Connect(watch)
for _, p in ipairs(Players:GetPlayers()) do watch(p) end
