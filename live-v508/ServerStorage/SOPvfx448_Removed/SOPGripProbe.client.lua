-- SOPGripProbe (temporary diagnostic, task 1bcaddee, Oct 23 2026): logs what animations play while an item is held. Look only, no gameplay.
local Players = game:GetService("Players")
local player = Players.LocalPlayer
local last = 0
game:GetService("RunService").Heartbeat:Connect(function()
	if os.clock() - last < 2.5 then return end
	last = os.clock()
	local char = player.Character
	local tool = char and char:FindFirstChildOfClass("Tool")
	if not tool then return end
	local hum = char:FindFirstChildOfClass("Humanoid")
	local an = hum and hum:FindFirstChildOfClass("Animator")
	local torso = char:FindFirstChild("Torso")
	local rs = torso and torso:FindFirstChild("Right Shoulder")
	local parts = {}
	if an then
		for _, tr in ipairs(an:GetPlayingAnimationTracks()) do
			local id = tr.Animation and string.match(tr.Animation.AnimationId, "%d+") or "?"
			table.insert(parts, string.format("%s(%s,%s,w%.2f,s%.1f)", id, tr.Name, tr.Priority.Name, tr.WeightCurrent, tr.Speed))
		end
	end
	local grip = char:FindFirstChild("Right Arm") and char["Right Arm"]:FindFirstChild("RightGrip")
	print(string.format("[GRIPPROBE] tool=%s hum=%s rs=%s(%s) rsT=%s grip=%s tracks=%d %s", tool.Name, hum and hum.RigType.Name or "nil",
		rs and rs.ClassName or "nil", rs and tostring(rs.Enabled) or "", rs and rs:IsA("Motor6D") and string.format("%.0f", math.deg(select(3, rs.Transform:ToEulerAnglesXYZ()))) or "",
		grip and grip.ClassName or "nil", #parts, table.concat(parts, " ")))
end)
