-- READ-ONLY EXPORT of Survive On Pillars (SOP Test) live v564, 2026-10-30.
-- Instance: StarterPlayer.StarterPlayerScripts.OwnPillarMarker (LocalScript). Editing this file changes nothing in the game.
-- Owner names, user ids and redeem codes are redacted; everything else is the real source.

-- v334 (Tab worker 3fff780a, Oct 19 2026; real Roblox app: the YOU tag drew over the v333 DRAW screen's title): while the player's
-- attribute SOPResultScreen is true (RoundPodium sets it while the DRAW screen / podium is up) the tag stays hidden; back after.
-- OwnPillarMarker (Tab, lane A, SOP Test v303, rewritten v304 Oct 17 2026). Look-only LocalScript, client side only.
-- When a round begins, the pillar you are standing on (Workspace.Arena.OuterN) gets a white OUTLINE (a Highlight, outline
-- only, plus a thin white rim on the edge of its top so it shows on every device; the pillar's own colour never changes)
-- and a small floating "YOU" tag above it. Nothing is sent to the server and nothing in the place is changed: everything
-- is made here and destroyed here.
-- v304 (real-client retest of v303: 4 of 4 round starts showed nothing):
--  * the v303 tag was adorned to PlatformCover, which in this place is the BOTTOM block of each pillar (~150 studs under
--    you), so it was drawn far below the screen. The tag and rim now sit on the TOP part of your pillar (its highest part).
--  * the server teleports everyone during "ROUND STARTING... 1", 4-5 s before 3-2-1-GO, and with streaming the arena can
--    load a moment late ("Gameplay Paused"). The marker no longer looks once at one event: from the first sign of a round
--    (InRound turning on as you are teleported, the countdown, FIGHT!, GO!, RoundStart, a new character) it checks every
--    0.2 s for up to 12 s (again on each later sign) whether you are standing on an Arena.OuterN (ray down from your feet, or the pillar's top footprint), and
--    shows the marker the moment you are.
--  * it stays until 3 s after GO! (the owner: 3 s), or 3 s from when it appeared if that is later; at most 12 s.
--  * still removed at once if you die, leave the round, respawn, or the round ends / resets (Intermission / Winner /
--    ResetToLobby). Never shown in the lobby (needs InRound and an arena pillar under your feet). Once per round.
local Players = game:GetService("Players")
local RS = game:GetService("ReplicatedStorage")
local Workspace = game:GetService("Workspace")

local player = Players.LocalPlayer
local SHOW_AFTER_GO = 3   -- seconds after GO! (the owner's word: 3 s)
local MIN_SHOW = 3        -- at least this long once shown
local MAX_SHOW = 12       -- safety cap
local POLL_STEP = 0.2
local POLL_FOR = 12       -- keep looking this long after the round's first sign
local FOOT_SLACK = 4      -- studs past the top's edge that still count as standing on it
local MARK_NAME, TAG_NAME, RIM_NAME = "SOPOwnPillarMarker", "SOPOwnPillarYou", "SOPOwnPillarRim"
-- v307 (real Roblox app, v306 round start: the camera sits right behind you on your pillar, so a tag 11 studs above the
-- pillar was drawn at the very top of the screen, over Roblox's own top-bar buttons). Every frame the tag checks where it
-- lands on screen: it stays on its pillar, but comes down (11 -> 2 studs above the top) until its top edge is below
-- Roblox's top bar; if even 2 studs is still up in that bar it hides for that frame (the white outline + rim stay).
local TAG_H = 66            -- px: the tag's height on screen (BillboardGui offset size, box + pointer)
local TAG_UP, TAG_LOW = 11, 2 -- studs above the pillar's top: preferred, lowest
local TOPBAR_MIN = 64       -- px: the top band kept clear even when Roblox reports a smaller inset
local RunService = game:GetService("RunService")
local GuiService = game:GetService("GuiService")

local ev = RS:WaitForChild("RoundUIEvent", 30)

local gen = 0          -- bumps on every clear / new round: stale loops stop
local current = nil    -- { hl, tag, rim, shownAt }
local doneThisRound = false
local polling = false
local goAt = nil       -- os.clock() of this round's GO!
local ended = false    -- Winner / ResetToLobby seen: no new marker until the next round's first sign

local function now() return os.clock() end
local function inRound() return player:GetAttribute("InRound") == true end

local function clear()
	gen += 1
	polling = false
	local c = current
	current = nil
	if c and c.conn then pcall(function() c.conn:Disconnect() end) end
	if c then
		for _, o in { c.hl, c.tag, c.rim } do
			if o then pcall(function() o:Destroy() end) end
		end
	end
end

local function newRound()
	clear()
	doneThisRound = false
	goAt = nil
end

-- the part of a pillar model whose top is highest, and that top's world Y
local function topOf(model)
	local best, bestY = nil, nil
	for _, d in model:GetDescendants() do
		if d:IsA("BasePart") and d.Name ~= RIM_NAME then
			local cf, h = d.CFrame, d.Size * 0.5
			local y = -math.huge
			for _, sx in { -1, 1 } do
				for _, sy in { -1, 1 } do
					for _, sz in { -1, 1 } do
						local p = cf * Vector3.new(h.X * sx, h.Y * sy, h.Z * sz)
						if p.Y > y then y = p.Y end
					end
				end
			end
			if bestY == nil or y > bestY then best, bestY = d, y end
		end
	end
	return best, bestY
end

local function pillarModelOf(inst, arena)
	local m = inst
	while m and m.Parent ~= arena do m = m.Parent end
	if m and m:IsA("Model") and string.match(m.Name, "^Outer%d+$") then return m end
	return nil
end

-- is this position standing on top of the given pillar? (footprint of its top part, in that part's own frame)
local function standsOn(model, pos)
	local top, topY = topOf(model)
	if not top then return false end
	local rel = top.CFrame:Inverse() * pos
	local hx, hz = top.Size.X / 2 + FOOT_SLACK, top.Size.Z / 2 + FOOT_SLACK
	return math.abs(rel.X) <= hx and math.abs(rel.Z) <= hz and pos.Y >= topY - 1 and pos.Y <= topY + 14, top, topY
end

local function findOwnPillar()
	local char = player.Character
	local root = char and char:FindFirstChild("HumanoidRootPart")
	if not root then return nil end
	local arena = Workspace:FindFirstChild("Arena")
	if not arena then return nil end
	local pos = root.CFrame.Position
	-- 1) ray straight down from the feet, arena parts only
	local okR, hit = pcall(function()
		local rp = RaycastParams.new()
		rp.FilterType = Enum.RaycastFilterType.Include
		rp.FilterDescendantsInstances = { arena }
		return Workspace:Raycast(pos, Vector3.new(0, -30, 0), rp)
	end)
	if okR and hit and hit.Instance then
		local m = pillarModelOf(hit.Instance, arena)
		if m then
			local _, top, topY = standsOn(m, pos)
			if not top then top, topY = topOf(m) end
			if top then return m, top, topY end
		end
	end
	-- 2) streaming-safe fallback: whichever loaded OuterN's top footprint you are standing in
	for _, m in arena:GetChildren() do
		if m:IsA("Model") and string.match(m.Name, "^Outer%d+$") then
			local on, top, topY = standsOn(m, pos)
			if on then return m, top, topY end
		end
	end
	return nil
end

local function makeTag(top, topY)
	local bb = Instance.new("BillboardGui")
	bb.Name = TAG_NAME
	bb.Adornee = top
	bb.AlwaysOnTop = true
	bb.LightInfluence = 0
	bb.ResetOnSpawn = false
	bb.Size = UDim2.fromOffset(96, 66)
	bb.StudsOffsetWorldSpace = Vector3.new(0, (topY - top.CFrame.Position.Y) + TAG_UP, 0)
	bb.MaxDistance = 100000
	-- little pointer under the box (a turned square, drawn first so the box covers its top half)
	local tip = Instance.new("Frame")
	tip.Name = "Tip"
	tip.AnchorPoint = Vector2.new(0.5, 0.5)
	tip.Position = UDim2.new(0.5, 0, 0, 46)
	tip.Size = UDim2.fromOffset(16, 16)
	tip.Rotation = 45
	tip.BackgroundColor3 = Color3.new(1, 1, 1)
	tip.BorderSizePixel = 0
	local ts = Instance.new("UIStroke")
	ts.Color = Color3.fromRGB(17, 17, 21)
	ts.Thickness = 3
	ts.Parent = tip
	tip.Parent = bb
	local box = Instance.new("TextLabel")
	box.Name = "Box"
	box.AnchorPoint = Vector2.new(0.5, 0)
	box.Position = UDim2.new(0.5, 0, 0, 3)
	box.Size = UDim2.fromOffset(88, 44)
	box.BackgroundColor3 = Color3.new(1, 1, 1)
	box.BorderSizePixel = 0
	box.Font = Enum.Font.FredokaOne
	box.Text = "YOU"
	box.TextSize = 30
	box.TextColor3 = Color3.fromRGB(17, 17, 21)
	box.ZIndex = 2
	local corner = Instance.new("UICorner")
	corner.CornerRadius = UDim.new(0, 12)
	corner.Parent = box
	local bs = Instance.new("UIStroke")
	bs.Color = Color3.fromRGB(17, 17, 21)
	bs.Thickness = 3
	bs.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
	bs.Parent = box
	box.Parent = bb
	return bb
end

-- thin white bars along the edge of the pillar's top face (local parts: no collision, no queries, no shadow)
local function makeRim(model, top)
	local rim = Instance.new("Model")
	rim.Name = RIM_NAME
	local sx, sy, sz = top.Size.X, top.Size.Y, top.Size.Z
	local W, H = 1.1, 0.4
	local function bar(cx, cz, lx, lz)
		local p = Instance.new("Part")
		p.Name = RIM_NAME
		p.Anchored = true
		p.CanCollide = false
		p.CanQuery = false
		p.CanTouch = false
		p.CastShadow = false
		p.Material = Enum.Material.SmoothPlastic
		p.Color = Color3.new(1, 1, 1)
		p.TopSurface = Enum.SurfaceType.Smooth
		p.BottomSurface = Enum.SurfaceType.Smooth
		p.Size = Vector3.new(lx, H, lz)
		p.CFrame = top.CFrame * CFrame.new(cx, sy / 2 + H / 2 - 0.05, cz)
		p.Parent = rim
	end
	bar(0, sz / 2 - W / 2, sx, W)
	bar(0, -(sz / 2 - W / 2), sx, W)
	bar(sx / 2 - W / 2, 0, W, sz - 2 * W)
	bar(-(sx / 2 - W / 2), 0, W, sz - 2 * W)
	rim.Parent = model
	return rim
end

local function deadline(c)
	local t = c.shownAt + MIN_SHOW
	if goAt then t = math.max(t, goAt + SHOW_AFTER_GO) else t = math.max(t, c.shownAt + MAX_SHOW) end
	return math.min(t, c.shownAt + MAX_SHOW)
end

local function show(model, top, topY)
	if current then return end
	local my = gen
	local hl = Instance.new("Highlight")
	hl.Name = MARK_NAME
	hl.Adornee = model
	hl.FillTransparency = 1 -- outline only: the pillar keeps its own colour
	hl.FillColor = Color3.new(1, 1, 1)
	hl.OutlineColor = Color3.new(1, 1, 1)
	hl.OutlineTransparency = 0
	hl.DepthMode = Enum.HighlightDepthMode.Occluded
	hl.Parent = model
	local rim = nil
	pcall(function() rim = makeRim(model, top) end)
	local gui = player:FindFirstChildOfClass("PlayerGui") or player:WaitForChild("PlayerGui", 5)
	local tag = makeTag(top, topY)
	tag.Parent = gui
	current = { hl = hl, tag = tag, rim = rim, shownAt = now() }
	-- v307: keep the tag out of Roblox's top bar (see TAG_H / TAG_UP above)
	local base = topY - top.CFrame.Position.Y
	local function keepOutOfTopBar()
		local cam = Workspace.CurrentCamera
		if not cam or not tag.Parent or not top.Parent then return end
		local safe = TOPBAR_MIN
		pcall(function() safe = math.max(safe, GuiService:GetGuiInset().Y + 6) end)
		pcall(function()
			local r = GuiService.TopbarInset
			if r and r.Height > 0 then safe = math.max(safe, r.Max.Y + 6) end
		end)
		local tp = top.CFrame.Position
		local chosen = nil
		for up = TAG_UP, TAG_LOW, -1 do
			local sp, onScreen = cam:WorldToViewportPoint(tp + Vector3.new(0, base + up, 0))
			if sp.Z > 0 and (sp.Y - TAG_H / 2) >= safe then chosen = up break end
			if not onScreen and sp.Z <= 0 then break end
		end
		if player:GetAttribute("SOPResultScreen") == true then chosen = nil end -- v334: the round's result screen is up: no tag over it
		if chosen then
			local off = Vector3.new(0, base + chosen, 0)
			if tag.StudsOffsetWorldSpace ~= off then tag.StudsOffsetWorldSpace = off end
			if not tag.Enabled then tag.Enabled = true end
		elseif tag.Enabled then
			tag.Enabled = false
		end
		tag:SetAttribute("SOPv307Up", chosen or -1)
	end
	pcall(keepOutOfTopBar)
	current.conn = RunService.RenderStepped:Connect(function()
		local ok = pcall(keepOutOfTopBar)
		if not ok then tag.Enabled = player:GetAttribute("SOPResultScreen") ~= true end
	end)
	task.spawn(function()
		while gen == my and current do
			if now() >= deadline(current) then
				doneThisRound = true
				clear()
				return
			end
			task.wait(POLL_STEP)
		end
	end)
end

-- start looking for the pillar under your feet (once per round, while you are in it)
local function arm()
	if polling or current or doneThisRound or ended or not inRound() then return end
	polling = true
	local my = gen
	local started = now()
	task.spawn(function()
		while gen == my and polling do
			if not inRound() then polling = false return end
			local m, top, topY = findOwnPillar()
			if m and top then
				polling = false
				show(m, top, topY)
				return
			end
			if now() - started > POLL_FOR then polling = false return end
			task.wait(POLL_STEP)
		end
	end)
end

local function onDied()
	doneThisRound = true
	clear()
end

if ev then
	ev.OnClientEvent:Connect(function(kind, text)
		if kind == "Intermission" or kind == "Winner" or kind == "ResetToLobby" then
			newRound()
			if kind ~= "Intermission" then ended = true end
		elseif kind == "Countdown" then
			ended = false
			if text == "GO!" then goAt = goAt or now() end
			if text == "3" or text == "2" or text == "1" or text == "GO!" then arm() end
		elseif kind == "RoundBanner" then
			ended = false
			arm()
		elseif kind == "RoundStart" then
			goAt = goAt or (now() - 1) -- the server sends RoundStart 1 s after GO!
			arm()
		end
	end)
end

player:GetAttributeChangedSignal("InRound"):Connect(function()
	if inRound() then
		ended = false -- you were just put into a round
		arm()
	else
		newRound()
	end
end)

local function hookCharacter(char)
	if not char then return end
	local hum = char:WaitForChild("Humanoid", 10)
	if hum then hum.Died:Connect(onDied) end
	arm()
end
if player.Character then task.spawn(hookCharacter, player.Character) end
player.CharacterAdded:Connect(function(char)
	clear()
	hookCharacter(char)
end)
player.CharacterRemoving:Connect(clear)
-- belt and braces: a round already running when this script starts
task.defer(arm)
