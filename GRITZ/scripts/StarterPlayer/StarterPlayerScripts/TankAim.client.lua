-- READ-ONLY EXPORT of Survive On Pillars (SOP Test) live v564, 2026-10-30.
-- Instance: StarterPlayer.StarterPlayerScripts.TankAim (LocalScript). Editing this file changes nothing in the game.
-- Owner names, user ids and redeem codes are redacted; everything else is the real source.

-- TankAim (Tab, SOP Test v350, Oct 19 2026; v351: lower aim arc, stronger circle): HOLD TO AIM the Tank's Belly Flop (the owner, 6:18 PM: "he should be able to aim it with
-- his ability if you hold it down and aim, it should be a 3d version and look like this 3d aiming thing brawl stars had").
--   PC:     hold Q -> aim with the mouse (where the mouse points on the ground, 4-28 studs from him); let go of Q = belly flop there.
--           A quick tap of Q (< 0.2 s) = flop forward (~10 studs). Right-click while aiming = cancel.
--   Phones: hold the BLESSING button and drag like a joystick (direction + how far = where he lands); let go = flop. Drag back to the
--           middle of the button = cancel. A tap = flop forward.
-- v353 (the owner 7:36 PM: "the aiming thing for it might be off for mobile and console so check that out too"):
--   Phones:     the drag now reaches the full 4-28 range inside the room a phone has next to the button (56 px button at
--               844x390 / 667x375: full range at ~90 px of drag, was 140 px, past the screen edge to the right); the finger's
--               dead zone is small (30% of the button); a quick tap (< 0.2 s) is always a forward flop even if the finger slid a bit.
--   Controller: hold Y -> aim with the RIGHT stick (direction from the camera, push farther = lands farther, 4-28 studs; stick
--               left alone = forward 10); let go of Y = belly flop. Quick press of Y = flop forward. B while aiming = cancel.
--               While aiming, the right stick does not turn the camera; the left stick still walks.
--   All:        the guide arc starts at his belly and its hump grows with the distance (v354: 0.8-4 studs), so at the normal close
--               camera it stays low and readable (the real flight is unchanged: still 18-22 studs high).
-- Looks only, on THIS player's screen only (everything lives under the local camera, nothing replicates): a white see-through 3D arc
-- from him to the landing spot and a soft white circle the size of the knock zone with a brighter rim, lying on the ground. Nothing
-- red here (the red danger circle is for the other players: BellyFlopFeel). The server (KitAbilityHandler) checks the range, the
-- cooldown and the round, clamps the point, and does the flying; this script only says where he wants to land.
local Players = game:GetService("Players")
local RS = game:GetService("ReplicatedStorage")
local UIS = game:GetService("UserInputService")
local RunService = game:GetService("RunService")
local CAS = game:GetService("ContextActionService")
local GuiService = game:GetService("GuiService")
local player = Players.LocalPlayer
local KitAbilities = require(RS:WaitForChild("KitAbilities", 10))
local remote = RS:WaitForChild("UseKitAbility", 10)
local MIN, MAX, TAP_DIST, TAP_T = 4, 100, 10, 0.2 -- (task 1bcaddee, Oct 23 2026: 28 -> 100, reaches the next pillar; same as KitAbilityHandler)
local DEF = KitAbilities.Tank or {}
local RADIUS = DEF.radius or 18
local WHITE = Color3.new(1, 1, 1)
local cooldownUntil = 0
if remote then
	remote.OnClientEvent:Connect(function(kitName, duration)
		if kitName == "Tank" and type(duration) == "number" then cooldownUntil = os.clock() + duration end
	end)
end
local function isTank()
	local kit = player:GetAttribute("CurrentKit")
	return kit ~= nil and KitAbilities[kit] ~= nil and KitAbilities[kit].kind == "bellyflop"
end
local function alive()
	local char = player.Character
	local hum = char and char:FindFirstChildOfClass("Humanoid")
	local root = char and char:FindFirstChild("HumanoidRootPart")
	return hum ~= nil and hum.Health > 0 and root ~= nil, root, char
end
local function canAim()
	local ok = alive()
	return ok and isTank() and player:GetAttribute("InRound") == true and not player:GetAttribute("RoundFrozen") and os.clock() >= cooldownUntil
		and not (player.Character and player.Character:GetAttribute("BellyFlop"))
end
-- the same arc as the server flies (KitAbilityHandler flopPath): straight line + a parabola bump; apex 18-22 studs, higher if farther
local function apex(dist) return 18 + math.clamp(dist, 0, MAX) / MAX * 20 end

-- ===== visuals (local only: parented to the camera) =====
local vis = nil
local function makeDisc(parent, name)
	local p = Instance.new("Part")
	p.Name = name
	p.Anchored, p.CanCollide, p.CanTouch, p.CanQuery, p.CastShadow = true, false, false, false, false
	p.Transparency = 1
	p.Size = Vector3.new(RADIUS * 2, 0.05, RADIUS * 2)
	p.Parent = parent
	local sg = Instance.new("SurfaceGui")
	sg.Name = "Disc"
	sg.Face = Enum.NormalId.Top
	sg.SizingMode = Enum.SurfaceGuiSizingMode.PixelsPerStud
	sg.PixelsPerStud = 14
	sg.LightInfluence = 0
	sg.AlwaysOnTop = false
	sg.ResetOnSpawn = false
	sg.Adornee = p
	sg.Parent = p
	local fill = Instance.new("Frame")
	fill.Name = "Fill"
	fill.AnchorPoint = Vector2.new(0.5, 0.5)
	fill.Position = UDim2.fromScale(0.5, 0.5)
	fill.Size = UDim2.fromScale(1, 1)
	fill.BackgroundColor3 = WHITE
	fill.BackgroundTransparency = 0.62
	fill.BorderSizePixel = 0
	fill.Parent = sg
	local c = Instance.new("UICorner") c.CornerRadius = UDim.new(0.5, 0) c.Parent = fill
	local rim = Instance.new("UIStroke")
	rim.Name = "Rim"
	rim.Color = WHITE
	rim.Thickness = 12
	rim.Transparency = 0.05
	rim.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
	rim.Parent = fill
	return p, fill, rim
end
local function build()
	if vis and vis.folder.Parent then return vis end
	local cam = workspace.CurrentCamera
	local folder = Instance.new("Folder")
	folder.Name = "SOPTankAim"
	local anchor = Instance.new("Part")
	anchor.Name = "ArcAnchor"
	anchor.Anchored, anchor.CanCollide, anchor.CanTouch, anchor.CanQuery, anchor.CastShadow = true, false, false, false, false
	anchor.Transparency = 1
	anchor.Size = Vector3.new(0.2, 0.2, 0.2)
	anchor.CFrame = CFrame.new()
	anchor.Parent = folder
	local a0 = Instance.new("Attachment") a0.Name = "A0" a0.Parent = anchor
	local a1 = Instance.new("Attachment") a1.Name = "A1" a1.Parent = anchor
	local beam = Instance.new("Beam")
	beam.Name = "Arc"
	beam.Attachment0, beam.Attachment1 = a0, a1
	beam.Segments = 32
	beam.Width0, beam.Width1 = 1.1, 1.2
	beam.FaceCamera = true
	beam.Color = ColorSequence.new(WHITE)
	beam.Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.62), NumberSequenceKeypoint.new(0.25, 0.48), NumberSequenceKeypoint.new(1, 0.42) })
	beam.LightEmission = 0.6
	beam.LightInfluence = 0
	beam.Parent = anchor
	local core = beam:Clone() -- a thinner brighter core line down the middle of the band
	core.Name = "ArcCore"
	core.Width0, core.Width1 = 0.35, 0.3
	core.Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.5), NumberSequenceKeypoint.new(1, 0.25) })
	core.Parent = anchor
	local disc, fill, rim = makeDisc(folder, "LandingDisc")
	folder.Parent = cam
	vis = { folder = folder, a0 = a0, a1 = a1, beam = beam, core = core, disc = disc, fill = fill, rim = rim }
	return vis
end
local function hide()
	if vis and vis.folder.Parent then vis.folder.Parent = nil end
end
local function show()
	local v = build()
	local cam = workspace.CurrentCamera
	if v.folder.Parent ~= cam then v.folder.Parent = cam end
	return v
end
local function rayParams()
	local rp = RaycastParams.new()
	rp.FilterType = Enum.RaycastFilterType.Exclude
	local ex = { workspace.CurrentCamera }
	for _, p in ipairs(Players:GetPlayers()) do if p.Character then table.insert(ex, p.Character) end end
	for _, n in ipairs({ "Bots", "AbilityFX" }) do local f = workspace:FindFirstChild(n) if f then table.insert(ex, f) end end
	rp.FilterDescendantsInstances = ex
	pcall(function() rp.RespectCanCollide = true end)
	return rp
end
local function isWater(hit)
	return hit.Material == Enum.Material.Water or (hit.Instance ~= nil and string.find(string.lower(hit.Instance.Name), "water", 1, true) ~= nil)
end
local function groundY(x, z, fromY, rp)
	local hit = workspace:Raycast(Vector3.new(x, fromY + 22, z), Vector3.new(0, -120, 0), rp)
	if hit and not isWater(hit) then return hit.Position.Y end
	return nil
end
local function feetOffset(root, rp)
	local g = groundY(root.Position.X, root.Position.Z, root.Position.Y - 2, rp)
	if g and root.Position.Y - g > 1.5 and root.Position.Y - g < 6 then return root.Position.Y - g end
	return 3
end
-- task 4bf8c332 (Oct 23 2026): pillar snap, the same rule as the server (KitAbilityHandler flopSnap): no ground at the aimed point =
-- the circle jumps to the nearest safe spot on a pillar top within 30 degrees of the aim and inside the reach.
local function safeAt(x, z, gy, fromY, rp)
	for _, o in ipairs({ Vector3.new(3, 0, 0), Vector3.new(-3, 0, 0), Vector3.new(0, 0, 3), Vector3.new(0, 0, -3) }) do
		local g2 = groundY(x + o.X, z + o.Z, fromY, rp)
		if not g2 or math.abs(g2 - gy) > 2.5 then return false end
	end
	return true
end
local function settle(x, z, gy, here, rp)
	if safeAt(x, z, gy, here.Y, rp) then return x, z, gy end
	for _, r in ipairs({ 3, 6, 9 }) do
		for a = 0, 315, 45 do
			local px, pz = x + math.cos(math.rad(a)) * r, z + math.sin(math.rad(a)) * r
			local g2 = groundY(px, pz, here.Y, rp)
			if g2 and g2 <= here.Y + 20 and math.abs(g2 - gy) < 4 and safeAt(px, pz, g2, here.Y, rp) then return px, pz, g2 end
		end
	end
	return x, z, gy
end
local snapCache = { key = nil, t = 0, res = nil }
local function snap(here, dir, want, rp, haveGround, gy0)
	local key = string.format("%d,%d,%d,%d", math.floor(here.X / 2), math.floor(here.Z / 2), math.floor(want.X / 2), math.floor(want.Z / 2))
	if snapCache.key == key and os.clock() - snapCache.t < 0.25 then return snapCache.res end
	local res = nil
	if haveGround then
		local x, z, gy = settle(want.X, want.Z, gy0, here, rp)
		res = { x, z, gy, (Vector3.new(x, 0, z) - Vector3.new(here.X, 0, here.Z)).Magnitude }
	else
		local best, bestD = nil, math.huge
		for a = -30, 30, 5 do
			local d2 = (CFrame.Angles(0, math.rad(a), 0) * dir)
			for r = MIN + 8, MAX, 4 do
				local x, z = here.X + d2.X * r, here.Z + d2.Z * r
				local gy = groundY(x, z, here.Y, rp)
				if gy and gy <= here.Y + 20 then
					local dd = (Vector3.new(x, 0, z) - Vector3.new(want.X, 0, want.Z)).Magnitude
					if dd < bestD then best, bestD = { x = x, z = z, gy = gy }, dd end
				end
			end
		end
		if best then
			local x, z, gy = settle(best.x, best.z, best.gy, here, rp)
			res = { x, z, gy, (Vector3.new(x, 0, z) - Vector3.new(here.X, 0, here.Z)).Magnitude }
		end
	end
	snapCache.key, snapCache.t, snapCache.res = key, os.clock(), res
	return res
end
-- clamp a wanted point into range; returns the flat target point + whether there is ground there + the ground point
local function solve(root, want, rp)
	local here = root.Position
	local d = Vector3.new(want.X - here.X, 0, want.Z - here.Z)
	local look = Vector3.new(root.CFrame.LookVector.X, 0, root.CFrame.LookVector.Z)
	look = look.Magnitude > 0.01 and look.Unit or Vector3.new(0, 0, -1)
	local dir = d.Magnitude > 0.05 and d.Unit or look
	local dist = math.clamp(d.Magnitude, MIN, MAX)
	local x, z = here.X + dir.X * dist, here.Z + dir.Z * dist
	local gy = groundY(x, z, here.Y, rp)
	if gy and gy > here.Y + 20 then gy = nil end
	if d.Magnitude > MIN + 6 then
		local s = snap(here, dir, Vector3.new(x, 0, z), rp, gy ~= nil, gy)
		if s then x, z, gy, dist = s[1], s[2], s[3], s[4] end
	end
	local foff = feetOffset(root, rp)
	return Vector3.new(x, gy or (here.Y - foff), z), gy ~= nil, dist, foff
end
local function draw(root, g, grounded, dist, foff)
	local v = show()
	local p3 = g + Vector3.new(0, 0.25, 0)
	-- v353: the guide arc starts at his belly (1.5 studs off the ground, 1.5 studs in front of him); v351's 4 + 0.3 x distance from
	-- his chest gave a short aim a tall, near-vertical loop right in front of the close camera. v354: hump 0.15 x the distance
	-- (0.8-4 studs; v353 had 0.28 x, up to 7): seen from behind him the ground distance shrinks with depth but the height does not,
	-- so a far aim's arc still stood up like a wall at the normal close camera. Only the guide: the real flight still goes 18-22 up.
	local flat = Vector3.new(p3.X - root.Position.X, 0, p3.Z - root.Position.Z)
	local fwd = flat.Magnitude > 0.05 and flat.Unit or Vector3.new(0, 0, 0)
	local p0 = Vector3.new(root.Position.X, root.Position.Y - (foff or 3) + 1.5, root.Position.Z) + fwd * math.min(1.5, flat.Magnitude * 0.3)
	local hb = math.clamp(0.15 * dist, 0.8, 4)
	local d = p3 - p0
	local up = Vector3.new(0, 4 * hb / 3, 0)
	local v0 = d / 3 + up       -- first bezier handle (from the start)
	local v1 = d / 3 - up       -- P3 - second handle
	local function frame(pos, x)
		if x.Magnitude < 1e-4 then x = Vector3.new(0, 1, 0) end
		x = x.Unit
		local helper = math.abs(x.Y) > 0.95 and Vector3.new(1, 0, 0) or Vector3.new(0, 1, 0)
		local zv = x:Cross(helper).Unit
		local yv = zv:Cross(x).Unit
		return CFrame.fromMatrix(pos, x, yv, zv)
	end
	v.a0.WorldCFrame = frame(p0, v0)
	v.a1.WorldCFrame = frame(p3, v1)
	v.beam.CurveSize0, v.beam.CurveSize1 = v0.Magnitude, v1.Magnitude
	v.core.CurveSize0, v.core.CurveSize1 = v0.Magnitude, v1.Magnitude
	v.disc.CFrame = CFrame.new(g + Vector3.new(0, 0.08, 0))
	v.fill.BackgroundTransparency = grounded and 0.62 or 0.88
	v.rim.Transparency = grounded and 0.05 or 0.6
end

-- ===== aiming =====
local aim = nil -- { mode = "key"|"touch"|"pad", t0, input, center, left, want, ... }
local STICK_ACTION = "SOPTankAimStick"
local function camAxes()
	local cam = workspace.CurrentCamera
	local f = Vector3.new(cam.CFrame.LookVector.X, 0, cam.CFrame.LookVector.Z)
	f = f.Magnitude > 0.01 and f.Unit or Vector3.new(0, 0, -1)
	return f, Vector3.new(-f.Z, 0, f.X) -- camera forward and camera right, flat on the ground
end
local function forwardTap(root)
	local look = Vector3.new(root.CFrame.LookVector.X, 0, root.CFrame.LookVector.Z)
	if look.Magnitude > 0.01 then return root.Position + look.Unit * TAP_DIST end
	return nil
end
local function mouseWant(root, rp)
	local cam = workspace.CurrentCamera
	local mp = UIS:GetMouseLocation()
	local ray = cam:ViewportPointToRay(mp.X, mp.Y)
	local hit = workspace:Raycast(ray.Origin, ray.Direction * 600, rp)
	if hit then return hit.Position end
	local feetY = root.Position.Y - 3
	if math.abs(ray.Direction.Y) > 1e-3 then
		local t = (feetY - ray.Origin.Y) / ray.Direction.Y
		if t > 0 then return ray.Origin + ray.Direction * t end
	end
	return ray.Origin + ray.Direction * MAX
end
-- phones: a joystick on the BLESSING button. v353: sized from the button (56 px on a phone, 83 px on a 1280x720 tablet), read once
-- when the finger lands (the button's press animation shrinks it 10%): dead zone 30% of the button (at least 14 px), full range at
-- 1.6 x the button (84-120 px), which fits in the ~100 px between the button and the right edge of a phone.
local DEAD, REACH, REACH_MIN, REACH_MAX, DEAD_MIN = 0.3, 1.6, 84, 120, 14
local function touchWant(root)
	local off = aim.pos - aim.center
	aim.maxOff = math.max(aim.maxOff or 0, off.Magnitude)
	if off.Magnitude <= aim.dead then return nil end
	local k = math.clamp((off.Magnitude - aim.dead) / (aim.reach - aim.dead), 0, 1)
	local f, r = camAxes()
	local dir = (r * off.X - f * off.Y).Unit -- finger up the screen = away from the camera
	return root.Position + dir * (MIN + (MAX - MIN) * k)
end
-- controllers: the right stick while Y is held. Direction from the camera, how far it is pushed = how far he lands (4-28);
-- a stick left in the middle = forward 10. When the stick springs back to the middle in the same moment Y is let go, the last
-- pushed aim is kept for a short moment so the flop still goes where it was aimed.
local PAD_DEAD, PAD_KEEP = 0.25, 0.18
local function padStick()
	if aim.stick then return aim.stick end
	local ok, st = pcall(function() return UIS:GetGamepadState(aim.pad or Enum.UserInputType.Gamepad1) end)
	if ok and type(st) == "table" then
		for _, io in ipairs(st) do
			if io.KeyCode == Enum.KeyCode.Thumbstick2 then return Vector2.new(io.Position.X, io.Position.Y) end
		end
	end
	return Vector2.new(0, 0)
end
local function padWant(root)
	local s = padStick()
	local m = math.min(s.Magnitude, 1)
	if m < PAD_DEAD then
		if aim.lastPad and os.clock() - aim.lastPadT < PAD_KEEP then return aim.lastPad end
		aim.lastPad = nil
		return forwardTap(root)
	end
	local f, r = camAxes()
	local dir = (r * s.X + f * s.Y).Unit -- stick up = away from the camera
	local k = math.clamp((m - PAD_DEAD) / (1 - PAD_DEAD), 0, 1)
	local w = root.Position + dir * (MIN + (MAX - MIN) * k)
	aim.lastPad, aim.lastPadT = w, os.clock()
	return w
end
local function stickAction(_, state, io)
	if not aim or aim.mode ~= "pad" then return Enum.ContextActionResult.Pass end
	if state == Enum.UserInputState.End or state == Enum.UserInputState.Cancel then
		aim.stick = Vector2.new(0, 0)
	else
		aim.stick = Vector2.new(io.Position.X, io.Position.Y)
	end
	return Enum.ContextActionResult.Sink -- the camera does not turn while he aims
end
local function stopAim()
	local a = aim
	aim = nil
	if a and a.mode == "pad" then pcall(function() CAS:UnbindAction(STICK_ACTION) end) end
	return a
end
local function cast(want)
	hide()
	if not canAim() then return end
	if remote then
		if want then remote:FireServer(nil, want) else remote:FireServer() end
	end
end
local function cancel() stopAim() hide() end
local function begin(mode, input, button)
	if aim or not canAim() then return false end
	aim = { mode = mode, t0 = os.clock(), input = input, button = button, left = false }
	if mode == "touch" then
		-- the joystick's centre is where the finger first touched the button (same coordinates as the drag, whatever the GUI inset)
		aim.center = Vector2.new(input.Position.X, input.Position.Y)
		aim.pos = aim.center
		local size = 56
		if button then
			local sc = button:FindFirstChildOfClass("UIScale")
			local k = (sc and sc.Scale > 0.05) and sc.Scale or 1
			size = math.max(button.AbsoluteSize.X, button.AbsoluteSize.Y) / k
			if size < 20 then size = 56 end
		end
		aim.size = size
		aim.dead = math.max(size * DEAD, DEAD_MIN)
		aim.reach = math.clamp(size * REACH, REACH_MIN, REACH_MAX)
	elseif mode == "pad" then
		aim.pad = input.UserInputType
		pcall(function()
			CAS:BindActionAtPriority(STICK_ACTION, stickAction, false, Enum.ContextActionPriority.High.Value + 50, Enum.KeyCode.Thumbstick2)
		end)
	end
	return true
end
local function finish()
	local a = stopAim()
	if not a then return end
	local held = os.clock() - a.t0
	if a.mode == "key" or a.mode == "pad" then
		if held < TAP_T or not a.want then hide() cast(nil) return end
		cast(a.want)
	else
		-- never dragged out, or a quick tap where the finger slid a little = forward
		local quick = held < TAP_T and (a.maxOff or 0) < a.dead * 2.2
		if not a.left or quick then hide() cast(nil) return end
		if not a.want then cancel() return end -- dragged back to the middle: cancel
		cast(a.want)
	end
	a.done = os.clock()
end
local lastTouchEnd = 0
RunService.RenderStepped:Connect(function()
	if not aim then return end
	local ok, root = alive()
	if not ok or not isTank() or player:GetAttribute("InRound") ~= true or player:GetAttribute("RoundFrozen") then cancel() return end
	local rp = rayParams()
	local want
	if aim.mode == "key" then
		want = mouseWant(root, rp)
	elseif aim.mode == "pad" then
		want = padWant(root)
	else
		want = touchWant(root)
		if want then aim.left = true end
		if not want and not aim.left and os.clock() - aim.t0 >= TAP_T then -- holding in the middle: preview the forward tap
			want = forwardTap(root)
		end
	end
	if not want then aim.want = nil hide() return end
	local g, grounded, dist, foff = solve(root, want, rp)
	if aim.mode == "touch" and not aim.left then aim.want = nil else aim.want = g end
	if (aim.mode == "key" or aim.mode == "pad") and os.clock() - aim.t0 < 0.08 then return end -- a quick tap shows nothing
	draw(root, g, grounded, dist, foff)
end)
local function padFree()
	return GuiService.SelectedObject == nil -- a controller moving through a menu is not aiming
end
UIS.InputBegan:Connect(function(input, processed)
	if input.KeyCode == Enum.KeyCode.Q then
		if processed or not isTank() then return end
		begin("key", input)
		return
	end
	if input.KeyCode == Enum.KeyCode.ButtonY then
		if processed or not isTank() or not padFree() then return end
		begin("pad", input)
		return
	end
	if input.UserInputType == Enum.UserInputType.MouseButton2 and aim and aim.mode == "key" then cancel() return end
	if input.KeyCode == Enum.KeyCode.ButtonB and aim and aim.mode == "pad" then cancel() return end
end)
-- phones: the touch starts ON the action HUD's BLESSING button (its own InputBegan, like the HUD's press animation). The button
-- is a TextButton, so that finger is the GUI's: Roblox's camera never pans with it and the move stick keeps its own finger.
local hooked = setmetatable({}, { __mode = "k" })
local function hook(b)
	if not b or hooked[b] then return end
	hooked[b] = true
	b.InputBegan:Connect(function(input)
		if input.UserInputType == Enum.UserInputType.Touch and isTank() then begin("touch", input, b) end
	end)
end
task.spawn(function()
	while true do
		local pg = player:FindFirstChildOfClass("PlayerGui")
		local hud = pg and pg:FindFirstChild("SOPActionHUD")
		local b = hud and hud:FindFirstChild("BlessingButton", true)
		if b and b:IsA("GuiObject") then hook(b) end
		task.wait(1)
	end
end)
UIS.InputChanged:Connect(function(input)
	if aim and aim.mode == "touch" and input == aim.input then aim.pos = Vector2.new(input.Position.X, input.Position.Y) end
end)
UIS.InputEnded:Connect(function(input)
	if not aim then return end
	if aim.mode == "key" and input.KeyCode == Enum.KeyCode.Q then finish()
	elseif aim.mode == "pad" and input.KeyCode == Enum.KeyCode.ButtonY then finish()
	elseif aim.mode == "touch" and input == aim.input then lastTouchEnd = os.clock() finish() end
end)
player:GetAttributeChangedSignal("CurrentKit"):Connect(function() if aim then cancel() end end)

-- his own landing spot while he flies: the same white circle (no arc, nothing red), gone when he lands
task.spawn(function()
	local ev = RS:WaitForChild("BellyFlopCast", 30)
	if not ev or not ev:IsA("RemoteEvent") then return end
	ev.OnClientEvent:Connect(function(caster, _, land, _, windup, air, radius, ground)
		if caster ~= player or typeof(land) ~= "Vector3" then return end
		hide()
		local g = typeof(ground) == "Vector3" and ground or (land - Vector3.new(0, 3, 0))
		local cam = workspace.CurrentCamera
		local p, fill, rim = makeDisc(cam, "SOPTankLanding")
		if type(radius) == "number" and radius > 0 then p.Size = Vector3.new(radius * 2, 0.05, radius * 2) end
		p.CFrame = CFrame.new(g + Vector3.new(0, 0.08, 0))
		fill.BackgroundTransparency = typeof(ground) == "Vector3" and 0.78 or 0.9
		rim.Transparency = typeof(ground) == "Vector3" and 0.15 or 0.6
		local life = (type(windup) == "number" and windup or 0.35) + (type(air) == "number" and air or 1.6)
		game:GetService("Debris"):AddItem(p, math.clamp(life, 0.5, 4))
	end)
end)

-- KitAbilityUI's on-screen square / the action HUD's BLESSING button call this for the Belly Flop: a touch-aim that just ran (or is
-- running) already handled the press; anything else (a click on the PC square) is a quick tap = flop forward.
_G.SOPTankAim = {
	fromButton = function()
		if aim and aim.mode == "touch" then return end
		if os.clock() - lastTouchEnd < 0.5 then return end
		cast(nil)
	end,
	aiming = function() return aim ~= nil end,
}
