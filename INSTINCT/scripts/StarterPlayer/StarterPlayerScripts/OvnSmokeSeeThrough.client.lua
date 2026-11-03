-- READ-ONLY EXPORT of Survive On Pillars (SOP Test) live v635, 2026-11-02.
-- Instance: StarterPlayer.StarterPlayerScripts.OvnSmokeSeeThrough (LocalScript). Editing this file changes nothing in the game.
-- Owner names, user ids and redeem codes are redacted; everything else is the real source.

-- OvnSmokeSeeThrough (overnight Nov 2 2026, job B integrator): the Smoke Bomb cloud (client FX models named "CombatSmoke") hid the
-- whole screen from anyone whose third-person CAMERA was outside-but-near the cloud (the thrower above all). For the local camera
-- within (cloud size + 14) studs, the cloud's balls are hidden locally (LocalTransparencyModifier 1; 0.82 still stacked to a white wall in the real client, v604) and its smoke particles thin
-- out; everyone farther away still sees the dense cloud that hides the people inside.
local RunService = game:GetService("RunService")
local cam = workspace.CurrentCamera
local tracked = {} -- model -> { parts = {}, emitters = { [pe] = origTransparency } }
local function track(m)
	if tracked[m] then return end
	local rec = { parts = {}, emitters = {} }
	tracked[m] = rec
	m.AncestryChanged:Connect(function(_, parent) if not parent then tracked[m] = nil end end)
end
workspace.DescendantAdded:Connect(function(d)
	if d:IsA("Model") and d.Name == "CombatSmoke" then track(d) end
end)
for _, d in ipairs(workspace:GetDescendants()) do
	if d:IsA("Model") and d.Name == "CombatSmoke" then track(d) end
end
local HAZE = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.85), NumberSequenceKeypoint.new(0.25, 0.55), NumberSequenceKeypoint.new(0.75, 0.62), NumberSequenceKeypoint.new(1, 1) })
-- Day 2 (after v616 live): inside your own cloud the particles alone still read as no smoke in the real client (low
-- graphics levels thin particles out), so a soft grey screen tint fades in while your camera is in or near a cloud:
-- desaturated and a little flatter, never a white wall. Local only; gone 0.4 s after you leave.
local Lighting = game:GetService("Lighting")
local tint = nil
local tintK = 0
-- Day 3: the ColorCorrection alone may be skipped at the lowest graphics levels, so a soft grey screen veil (under the HUD,
-- at most 22 % opaque, a mid grey, never white) fades in with it.
local Players = game:GetService("Players")
local veilGui, veil = nil, nil
local function setVeil(k)
	if k <= 0.001 then
		if veilGui then veilGui.Enabled = false end
		return
	end
	if not veilGui or not veilGui.Parent then
		local pg = Players.LocalPlayer and Players.LocalPlayer:FindFirstChildOfClass("PlayerGui")
		if not pg then return end
		veilGui = Instance.new("ScreenGui")
		veilGui.Name = "SOPSmokeVeil"
		veilGui.IgnoreGuiInset = true
		veilGui.ResetOnSpawn = false
		veilGui.DisplayOrder = -20
		veil = Instance.new("Frame")
		veil.Name = "Veil"
		veil.BorderSizePixel = 0
		veil.Size = UDim2.fromScale(1, 1)
		veil.BackgroundColor3 = Color3.fromRGB(150, 153, 162)
		veil.BackgroundTransparency = 1
		veil.Active = false
		pcall(function() veil.Interactable = false end)
		veil.Parent = veilGui
		veilGui.Parent = pg
	end
	veilGui.Enabled = true
	veil.BackgroundTransparency = 1 - 0.22 * k
end
local function setTint(k)
	setVeil(k)
	if k <= 0.001 then
		if tint then tint.Enabled = false end
		return
	end
	if not tint or not tint.Parent then
		tint = Instance.new("ColorCorrectionEffect")
		tint.Name = "SOPSmokeHaze"
		tint.Parent = Lighting
	end
	tint.Enabled = true
	tint.Saturation = -0.5 * k
	tint.Contrast = -0.3 * k
	tint.Brightness = 0.04 * k
	tint.TintColor = Color3.new(1, 1, 1):Lerp(Color3.fromRGB(205, 205, 215), k)
end
local acc = 0
RunService.RenderStepped:Connect(function(dt)
	acc += dt
	if acc < 0.05 then return end
	local step = acc
	acc = 0
	if not next(tracked) then
		if tintK > 0 then tintK = math.max(0, tintK - step / 0.4) setTint(tintK) end
		return
	end
	cam = workspace.CurrentCamera or cam
	if not cam then return end
	local cpos = cam.CFrame.Position
	local anyNear = false
	for m, rec in pairs(tracked) do
		if not m.Parent then tracked[m] = nil continue end
		local okP, piv = pcall(function() return m:GetBoundingBox() end)
		if not okP then continue end
		local _, size = m:GetBoundingBox()
		local reach = math.max(size.X, size.Z) * 0.5 + 14
		local near = (piv.Position - cpos).Magnitude <= reach
		if near then anyNear = true end
		for _, d in ipairs(m:GetDescendants()) do
			if d:IsA("BasePart") then
				d.LocalTransparencyModifier = near and 1 or 0
			elseif d:IsA("ParticleEmitter") then
				if rec.emitters[d] == nil then rec.emitters[d] = d.Transparency end
				-- Nov 2 day: a light haze stays visible up close (0.92 read as no smoke at all, 0.8 still very faint live; day 2: 0.7 mid
				-- still read as no smoke from inside the cloud in the real client on v615, now 0.55 mid).
				-- Day 2 fix: the old line kept "or rec.emitters[d]" inside its comment, so far away it assigned a boolean
				-- (an error every 0.05 s while any cloud was out) and never gave the dense cloud back. Never a whiteout: the
				-- cloud's balls stay hidden up close, only these particles show, and they stay mostly see-through.
				local want = near and HAZE or rec.emitters[d]
				if want and d.Transparency ~= want then d.Transparency = want end
			end
		end
	end
	local goal = anyNear and 1 or 0
	if tintK ~= goal then
		tintK = goal > tintK and math.min(goal, tintK + step / 0.3) or math.max(goal, tintK - step / 0.4)
		setTint(tintK)
	end
end)
