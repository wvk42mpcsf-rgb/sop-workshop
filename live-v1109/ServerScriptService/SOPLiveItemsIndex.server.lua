-- SOPLiveItemsIndex (assistant, Nov 10 2026, the owner "Bet do all 3"): the Index Items tab lists only the items you can actually get.
-- The round item pool is the Tools in ServerStorage.Items (the clients can't see ServerStorage), so this script publishes their names
-- on ReplicatedStorage.IndexLiveItemsOnly as the attribute "Tools" ("Bridge Roll|Bounce Pad|..."), and keeps it current if a Tool
-- is moved in or out (un-shelving items from ServerStorage.ShelvedItems_Nov9 makes them show up again, no list to edit).
-- Look only: no data, no remote, nothing a client sends is read.
-- SWITCH: ReplicatedStorage.IndexLiveItemsOnly (BoolValue). true = Index shows only live items; false = every defined item (before Nov 10).
-- ROLLBACK: set the switch false (or delete this script: with no "Tools" attribute the Index shows every item, as before).
local RS = game:GetService("ReplicatedStorage")
local SS = game:GetService("ServerStorage")

local sw = RS:WaitForChild("IndexLiveItemsOnly", 30)
if not (sw and sw:IsA("BoolValue")) then return end

local queued = false
local function publish()
	queued = false
	local f = SS:FindFirstChild("Items")
	if not f then sw:SetAttribute("Tools", nil) return end
	local names = {}
	for _, c in ipairs(f:GetChildren()) do
		if c:IsA("Tool") and not table.find(names, c.Name) then table.insert(names, c.Name) end
	end
	table.sort(names)
	local s = table.concat(names, "|")
	if sw:GetAttribute("Tools") ~= s then sw:SetAttribute("Tools", s) end
end
local function soon() if not queued then queued = true task.defer(publish) end end

local hooked = nil
local conns = {}
local function hook()
	local f = SS:FindFirstChild("Items")
	if f == hooked then return end
	for _, c in ipairs(conns) do c:Disconnect() end
	table.clear(conns)
	hooked = f
	if f then
		table.insert(conns, f.ChildAdded:Connect(soon))
		table.insert(conns, f.ChildRemoved:Connect(soon))
	end
	soon()
end
SS.ChildAdded:Connect(function(c) if c.Name == "Items" then hook() end end)
SS.ChildRemoved:Connect(function(c) if c == hooked then hooked = nil hook() end end)
hook()
