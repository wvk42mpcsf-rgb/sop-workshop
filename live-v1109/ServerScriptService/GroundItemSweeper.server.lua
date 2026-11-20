-- GroundItemSweeper (assistant, Nov 8 2026, overnight job B; owner 12:32 AM: "items every 5 seconds is a good addition").
-- With an item every 5 s, round items reach the ground more often (a pickup past the 6-item cap is put back on the ground by
-- ItemCap, and three Tools could still be dropped). A Tool lying loose in the Workspace never went away before this.
--   * a loose Tool (a direct child of Workspace) despawns LIFE seconds after it lands there, with a short fade
--   * at most MAX loose Tools at once: past it the oldest goes first
--   * every loose Tool is cleared at intermission (the round is over)
--   * the three round Tools that were still droppable (Tide Wave, Pillar Pop, Gull Call) are made not droppable like the
--     other 80 (ServerStorage.Items), so a stray Backspace no longer throws one into the sea
-- Nothing else is touched: Tools held, in a Backpack, inside the centre loot orb, or in a bot's BotBackpack are not loose.
-- ROLLBACK: delete this script.
local Workspace = game:GetService("Workspace")
local SS = game:GetService("ServerStorage")
local SSS = game:GetService("ServerScriptService")

local LIFE = 25
local MAX = 8
local FADE = 0.6

do
	local items = SS:FindFirstChild("Items")
	if items then
		for _, t in ipairs(items:GetChildren()) do
			if t:IsA("Tool") and t.CanBeDropped then t.CanBeDropped = false end
		end
	end
end

local loose = {} -- array of { tool = Tool, at = os.clock() } oldest first
local function forget(tool)
	for i = #loose, 1, -1 do if loose[i].tool == tool then table.remove(loose, i) end end
end
local function sweep(tool, why)
	forget(tool)
	if not (tool and tool.Parent == Workspace) then return end
	-- a quick fade so it doesn't just blink out (only parts that were visible)
	local parts = {}
	for _, d in ipairs(tool:GetDescendants()) do
		if d:IsA("BasePart") and d.Transparency < 1 then table.insert(parts, { d, d.Transparency }) end
	end
	task.spawn(function()
		local t0 = os.clock()
		while os.clock() - t0 < FADE and tool.Parent == Workspace do
			local k = (os.clock() - t0) / FADE
			for _, e in ipairs(parts) do e[1].Transparency = e[2] + (1 - e[2]) * k end
			task.wait(0.05)
		end
		if tool.Parent == Workspace then tool:Destroy() end
	end)
end
local function onAdded(c)
	if not c:IsA("Tool") then return end
	forget(c)
	local entry = { tool = c, at = os.clock() }
	table.insert(loose, entry)
	while #loose > MAX do
		local old = loose[1]
		sweep(old.tool, "cap")
	end
	task.delay(LIFE, function()
		if c.Parent == Workspace and table.find(loose, entry) then sweep(c, "life") end
	end)
end
Workspace.ChildAdded:Connect(onAdded)
Workspace.ChildRemoved:Connect(function(c) if c:IsA("Tool") then forget(c) end end)
for _, c in ipairs(Workspace:GetChildren()) do onAdded(c) end

local rse = SSS:FindFirstChild("RoundStateEvent") or SSS:WaitForChild("RoundStateEvent", 10)
if rse then
	rse.Event:Connect(function(state)
		if state == "Intermission" then
			for _, e in ipairs(table.clone(loose)) do sweep(e.tool, "intermission") end
		end
	end)
end
