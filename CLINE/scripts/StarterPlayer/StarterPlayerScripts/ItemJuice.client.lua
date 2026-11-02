-- READ-ONLY EXPORT of Survive On Pillars (SOP Test) live v564, 2026-10-30.
-- Instance: StarterPlayer.StarterPlayerScripts.ItemJuice (LocalScript). Editing this file changes nothing in the game.
-- Owner names, user ids and redeem codes are redacted; everything else is the real source.

-- ItemJuice (Tab, items lab lane B, Oct 15 2026): one shared "you got LAUNCHED" layer for EVERY item hit in the game
-- (the 14 existing items and the lab weapons). Every knock is ItemHandler.push -> a BodyVelocity "SOPItemKnock" on the
-- victim's HumanoidRootPart, which replicates. On that, every client draws a white launch streak behind the flying
-- player (0.45 s) and a pop ring they fly out of. LOOK-ONLY: no remotes, nothing on the server, nobody flies further.
-- Low-detail players (DisableVisualEffects / LowDetailMode) get the streak only. ROLLBACK: delete this LocalScript.
local RS = game:GetService("ReplicatedStorage")
local Workspace = game:GetService("Workspace")
local Debris = game:GetService("Debris")
local FX = require(RS:WaitForChild("ItemSystem"):WaitForChild("LabFX"))
local last = setmetatable({}, { __mode = "k" })
local Juice = { count = 0 }
function Juice.onKnock(bv)
	local root = bv and bv.Parent
	if not root or root.Name ~= "HumanoidRootPart" then return end
	local t = os.clock()
	if last[root] and t - last[root] < 0.15 then return end -- one streak per hit (re-pushes in the same beat are one hit)
	local v = bv.Velocity
	if typeof(v) ~= "Vector3" or v.Magnitude < 8 then return end
	last[root] = t
	Juice.count += 1
	local old = root:FindFirstChild("JuiceStreak")
	if old then old:Destroy() end
	local a0 = Instance.new("Attachment") a0.Name = "JuiceA0" a0.Position = Vector3.new(0, 0.9, 0) a0.Parent = root
	local a1 = Instance.new("Attachment") a1.Name = "JuiceA1" a1.Position = Vector3.new(0, -0.9, 0) a1.Parent = root
	local tr = Instance.new("Trail")
	tr.Name = "JuiceStreak"
	tr.Attachment0, tr.Attachment1 = a0, a1
	tr.Color = ColorSequence.new(Color3.new(1, 1, 1), Color3.fromRGB(200, 230, 255))
	tr.Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.25), NumberSequenceKeypoint.new(1, 1) })
	tr.WidthScale = NumberSequence.new({ NumberSequenceKeypoint.new(0, 1), NumberSequenceKeypoint.new(1, 0.1) })
	tr.Lifetime = 0.3
	tr.LightEmission = 0.6
	tr.FaceCamera = true
	tr.MinLength = 0.1
	tr.Parent = root
	task.delay(0.45, function() if tr.Parent then tr.Enabled = false end end)
	Debris:AddItem(tr, 1) Debris:AddItem(a0, 1) Debris:AddItem(a1, 1)
	if not FX.lowFx() then
		local pos = root.Position
		local look = CFrame.lookAt(pos, pos + v.Unit) * CFrame.Angles(math.rad(90), 0, 0) -- the ring faces the way they fly
		FX.ring(pos, Color3.new(1, 1, 1), 1.2, 3 + math.min(v.Magnitude, 80) / 20, 0.25, look, 0.3)
	end
end
local ok = pcall(function()
	Workspace.DescendantAdded:Connect(function(d)
		if d.Name == "SOPItemKnock" and d:IsA("BodyVelocity") then task.defer(Juice.onKnock, d) end
	end)
end)
Juice.hooked = ok
_G.SOPItemJuice = Juice
