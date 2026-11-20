-- SOPTestLogView (assistant, Nov 8 2026): SOP Test only. Prints the server lines SOPTestItemCycle relays ("[SRV] ...") into this
-- client's output, so a playtest can read server script errors. Inert anywhere else and for every other player.
if game.PlaceId ~= 0 --[[ID]] then return end
local RS = game:GetService("ReplicatedStorage")
local ev = RS:WaitForChild("SOPTestLog", 30)
if not ev then return end
ev.OnClientEvent:Connect(function(batch)
	if type(batch) ~= "table" then return end
	for _, line in ipairs(batch) do print("[SRV] " .. tostring(line)) end
end)
