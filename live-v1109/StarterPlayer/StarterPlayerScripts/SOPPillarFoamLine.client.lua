-- SOPPillarFoamLine (assistant, SOP Test, Nov 8 2026, overnight job C). the owner 12:32 AM: "improve water and everything".
-- VISUAL ONLY, this client only. While the flood rises, every pillar still standing gets a soft white foam collar right where the
-- water meets it, plus a thin dark wet band just above it, so you can SEE the water climbing the pillars (on the flat sea sheet
-- the height was hard to read). The collar rides the same smooth water line the rise sheet uses (the server's KillPlane - 1),
-- follows each pillar as it slides in, gently breathes, and hides on a pillar that is collapsing.
-- Pooled: 3 parts per pillar made once (anchored, no collision / touch / query / shadow), moved with one BulkMoveTo per frame,
-- and only while the water is above the normal sea. No terrain writes, no sounds, nothing replicates, no gameplay.
-- Off with Low Detail Mode / Disable Visual Effects. Nothing here decides drowning (RoundSystem, WaterDeath, KillPlane untouched).
-- ROLLBACK: delete this LocalScript.
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local Workspace = game:GetService("Workspace")
local player = Players.LocalPlayer

local SEA_Y = 0 -- normal sea level (same as the rise sheet)
local FOAM = Color3.fromRGB(236, 248, 255)
local WET = Color3.fromRGB(18, 66, 84)

local arena = Workspace:WaitForChild("Arena", 30)
if not arena then return end
local function fxOff() return player:GetAttribute("LowDetailMode") == true or player:GetAttribute("DisableVisualEffects") == true end
local function downed(m) return m:GetAttribute("SOPCollapsing") ~= nil or m:GetAttribute("SOPCollapsed") ~= nil end

local folder = nil
local cols = {}   -- { model, shaft, cap, ring, slab, band, phase }
local parts, cfs = {}, {}
local function mk(name, shape, size, color, tr)
	local p = Instance.new("Part")
	p.Name = name
	p.Shape = shape
	p.Anchored = true
	p.CanCollide = false
	p.CanTouch = false
	p.CanQuery = false
	p.CastShadow = false
	p.Massless = true
	p.Material = Enum.Material.SmoothPlastic
	p.TopSurface = Enum.SurfaceType.Smooth
	p.BottomSurface = Enum.SurfaceType.Smooth
	p.Color = color
	p.Size = size
	p.Transparency = 1
	p.CFrame = CFrame.new(0, SEA_Y - 60, 0)
	p:SetAttribute("Tr", tr)
	p.Parent = folder
	return p
end
local function build()
	if folder and folder.Parent then return #cols > 0 end
	folder = Instance.new("Folder")
	folder.Name = "SOPPillarFoam"
	cols, parts, cfs = {}, {}, {}
	for _, m in ipairs(arena:GetChildren()) do
		if m:IsA("Model") and (string.match(m.Name, "^Outer%d+$") or m.Name == "MiddlePillar") then
			local shaft, cap, tallest, top = nil, nil, -1, -math.huge
			for _, d in ipairs(m:GetDescendants()) do
				if d:IsA("BasePart") and d.Name ~= "PlatformCover" and d.CanCollide then
					if string.find(string.lower(d.Name), "shaft") or (not shaft and d.Size.Y > tallest) then
						if string.find(string.lower(d.Name), "shaft") or d.Size.Y > tallest then shaft = d tallest = d.Size.Y end
					end
					local t = d.Position.Y + d.Size.Y / 2
					if t > top then top, cap = t, d end
				end
			end
			if shaft and cap and shaft ~= cap then
				local sw = math.min(shaft.Size.X, shaft.Size.Z)
				local cw = math.max(cap.Size.X, cap.Size.Z)
				local e = { model = m, shaft = shaft, cap = cap, sw = sw, cw = cw, phase = #cols * 0.7 }
				e.ring = mk("Foam", Enum.PartType.Cylinder, Vector3.new(0.4, sw + 4.6, sw + 4.6), FOAM, 0.2)
				e.band = mk("Wet", Enum.PartType.Cylinder, Vector3.new(2.4, sw + 1.0, sw + 1.0), WET, 0.45)
				e.slab = mk("FoamTop", Enum.PartType.Block, Vector3.new(cw + 2.6, 0.35, cw + 2.6), FOAM, 0.3)
				table.insert(cols, e)
				for _, p in ipairs({ e.ring, e.band, e.slab }) do table.insert(parts, p) table.insert(cfs, p.CFrame) end
			end
		end
	end
	folder.Parent = Workspace
	return #cols > 0
end

local UP = CFrame.Angles(0, 0, math.pi / 2) -- a Cylinder's axis is X: stand it up
local killPlane, nextLook = nil, 0
local smoothY = SEA_Y
local shown, ready = false, false
local function findKP()
	local wc = arena:FindFirstChild("WaterController")
	return wc and wc:FindFirstChild("KillPlane")
end
local function hideAll()
	for _, p in ipairs(parts) do p.Transparency = 1 end
end
RunService.RenderStepped:Connect(function(dt)
	local now = os.clock()
	if (not killPlane or not killPlane.Parent) and now >= nextLook then killPlane = findKP() nextLook = now + 1 end
	local target = nil
	if killPlane and killPlane.Parent and not fxOff() then
		local y = killPlane.Position.Y - 1 -- the server's continuous water line (KillPlane = surface + 1)
		if y > SEA_Y + 0.5 then target = y end
	end
	if not target then
		if shown then shown = false hideAll() end
		smoothY = SEA_Y
		return
	end
	if not shown then
		shown = true
		ready = build()
		smoothY = math.max(SEA_Y, math.min(smoothY, target))
	end
	if not ready then return end
	local k = math.min(1, dt * 6)
	smoothY += (target - smoothY) * k
	local y = smoothY
	local i = 0
	for _, e in ipairs(cols) do
		local sp, cp = e.shaft.Position, e.cap.Position
		local shaftTop = sp.Y + e.shaft.Size.Y / 2
		local capTop = cp.Y + e.cap.Size.Y / 2
		local gone = downed(e.model) or not e.model.Parent or y > capTop - 0.3
		local onShaft = (not gone) and y < shaftTop - 1
		local onCap = (not gone) and not onShaft
		local b = 0.5 + 0.5 * math.sin(now * 1.6 + e.phase) -- slow breathing
		-- ring (round, around the shaft)
		e.ring.Transparency = onShaft and (0.12 + 0.16 * b) or 1
		e.band.Transparency = onShaft and 0.45 or 1
		e.slab.Transparency = onCap and (0.15 + 0.16 * b) or 1
		local grow = 0.5 + 0.9 * b
		if onShaft then
			local s = e.sw + 3.6 + grow * 1.4
			if math.abs(e.ring.Size.Y - s) > 0.05 then e.ring.Size = Vector3.new(0.4, s, s) end
		end
		i += 1 cfs[i] = CFrame.new(sp.X, y + 0.05, sp.Z) * UP
		i += 1 cfs[i] = CFrame.new(sp.X, y + 1.3, sp.Z) * UP
		i += 1 cfs[i] = CFrame.new(cp.X, y + 0.05, cp.Z)
	end
	pcall(function() Workspace:BulkMoveTo(parts, cfs, Enum.BulkMoveMode.FireCFrameChanged) end)
end)
