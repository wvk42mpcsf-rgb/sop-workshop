-- PhantomClient (assistant, SOP Test, Oct 23 2026, task 4bf8c332; Nov 9 2026 task 62f92cb9): PHANTOM's invisibility, his own view only.
-- PhantomServer hides him from everyone else; on HIS screen he stays a see-through ghost (60% see-through) so he knows he is invisible.
-- (Nov 9: the camera kick on start and the BOO shake + violet flash were removed with the rest of the old Phase Walk.)
local Players = game:GetService("Players")
local RS = game:GetService("ReplicatedStorage")
local player = Players.LocalPlayer
local ev = RS:WaitForChild("PhantomEvent", 60)
if not ev then return end
local GHOST = 0.6 -- how see-through he looks to himself (0 = solid, 1 = gone)
local ghostConn, ghostChar = nil, nil
local function apply(char, d)
	if not (d:IsA("BasePart") or d:IsA("Decal") or d:IsA("Texture")) or d.Name == "HumanoidRootPart" then return end
	local orig = d:GetAttribute("SOPPhantomT") -- the server keeps each part's real transparency here while he is hidden
	if type(orig) ~= "number" then return end
	if d.Transparency >= 0.99 then d.Transparency = 1 - (1 - orig) * (1 - GHOST) end -- a part that is see-through by design stays so
end
local function ghostOn(char)
	ghostChar = char
	task.defer(function()
		if ghostChar ~= char then return end
		for _, d in ipairs(char:GetDescendants()) do apply(char, d) end
		if ghostConn then ghostConn:Disconnect() end
		ghostConn = char.DescendantAdded:Connect(function(d) task.delay(0.1, function() if ghostChar == char and char:GetAttribute("Phased") then apply(char, d) end end) end)
	end)
end
local function ghostOff()
	ghostChar = nil
	if ghostConn then ghostConn:Disconnect() ghostConn = nil end
end
ev.OnClientEvent:Connect(function(what, who)
	if who ~= player then return end
	if what == "on" and player.Character then
		ghostOn(player.Character)
		task.delay(0.12, function()
			local char = player.Character
			if char and char:GetAttribute("Phased") then for _, d in ipairs(char:GetDescendants()) do apply(char, d) end end
		end)
	elseif what == "off" then
		ghostOff()
	end
end)
