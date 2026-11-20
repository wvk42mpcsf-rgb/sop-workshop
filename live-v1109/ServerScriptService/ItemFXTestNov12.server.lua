-- ItemFXTestNov12 (assistant FX-C, Nov 12 2026) — PLAYTEST helper, SOP Test place + the test alt ONLY, and only until
-- ReplicatedStorage.ItemFXNov12's AltTestUntil time (unix; a ~45 min window after it was published), then inert forever.
-- While the alt is in a round it is handed the kept items one at a time (equipped) and its client helper presses the game's own
-- ITEM button once, so a scripted real client sees each item's real sequence. It pauses the Shield helper (AltTest) while it runs
-- and gives it back after. Nobody else is ever touched; it never runs in the live game.
if game.PlaceId ~= 0 --[[ID]] then return end
local Players = game:GetService("Players")
local RS = game:GetService("ReplicatedStorage")
local SS = game:GetService("ServerStorage")
local ALT = 0 --[[ID]]
local sw = RS:WaitForChild("ItemFXNov12", 30)
if not sw then return end
local function on() return sw.Value and os.time() < (sw:GetAttribute("AltTestUntil") or 0) end
if not on() then return end
local ev = RS:FindFirstChild("ItemFXTestNov12")
if not ev then ev = Instance.new("RemoteEvent") ev.Name = "ItemFXTestNov12" ev.Parent = RS end
local ORDER = { "Shockwave Orb", "Star Shower", "Leaf Blower", "Boomerang", "Big Gust", "Snow Globe", "Shuffle", "Swap", "Grapple Plunger", "Whale Call" }
local running = {}
local function clear(p)
	for _, c in ipairs({ p.Character, p:FindFirstChildOfClass("Backpack") }) do
		if c then for _, t in ipairs(c:GetChildren()) do if t:IsA("Tool") and t:GetAttribute("N12Test") then t:Destroy() end end end
	end
end
local function run(p)
	if running[p] then return end
	running[p] = true
	local shield = RS:FindFirstChild("ShieldBarrierNov12")
	local was = shield and shield:GetAttribute("AltTest")
	if shield then shield:SetAttribute("AltTest", false) end
	task.wait(4)
	local i = 0
	while p.Parent and p:GetAttribute("InRound") and on() and i < #ORDER * 2 do
		local char = p.Character
		local hum = char and char:FindFirstChildOfClass("Humanoid")
		if hum and hum.Health > 0 then
			i += 1
			local name = ORDER[(i - 1) % #ORDER + 1]
			clear(p)
			local src = SS:FindFirstChild("Items") and SS.Items:FindFirstChild(name)
			local bp = p:FindFirstChildOfClass("Backpack")
			if src and bp then
				local t = src:Clone()
				t:SetAttribute("R11Rolled", true) t:SetAttribute("N12Test", true)
				t.Parent = bp
				task.wait(0.3)
				if t.Parent then pcall(function() hum:EquipTool(t) end) end
				ev:FireClient(p, "use", name, i)
			end
		end
		task.wait(7)
	end
	clear(p)
	if shield then shield:SetAttribute("AltTest", was) end
	running[p] = nil
end
local function watch(p)
	if p.UserId ~= ALT then return end
	p:GetAttributeChangedSignal("InRound"):Connect(function() if p:GetAttribute("InRound") and on() then task.spawn(run, p) end end)
	if p:GetAttribute("InRound") and on() then task.spawn(run, p) end
end
Players.PlayerAdded:Connect(watch)
for _, p in ipairs(Players:GetPlayers()) do watch(p) end
