# v1388 source pack 36

Dated Nov 28, 2026 reference, exported Nov 28. Not the current game. Redacted placeholders must never be deployed. These are excerpts from separate scripts, not one executable file. Use the script index to find every part and its original path. No code has been changed.

## s0429-part-1

Path: `StarterPlayer/StarterPlayerScripts/AbilityFeel.client.lua`

Class: LocalScript. Source line 1; part 1 of 1. Full script SHA-256: `f99656acf97fa531a63a5da9a822c21078c2f4e4ffb910f1fbe9a083f0f809c7`.

````lua
-- v335 (Tab worker 3fff780a, Oct 19 2026; real Roblox app s07: a stray default "Label" text flashed by the ability button on the first
-- Super Jump): every TextLabel here now starts with Text = "" (Roblox's default text is "Label"). Look only.
-- AbilityFeel (Tab, Oct 10 2026, SOP Test v55): LOOK-ONLY feel for the in-round ability button (KitAbilityUI.AbilityBtn).
-- Nothing about the ability, cooldown, Q binding or remotes changes. Adds: a press squish, a punch when the ability fires
-- (the cooldown overlay appears), a gold ring + pop when it's READY again (the overlay goes away), a small shake on the
-- "No target!" fail text. Honors Settings > Reduced Motion. ROLLBACK: StarterPlayerScripts.AbilityFeel.Disabled = true.
local Players = game:GetService("Players")
local TS = game:GetService("TweenService")
local player = Players.LocalPlayer
local pg = player:WaitForChild("PlayerGui")
local gui = pg:WaitForChild("KitAbilityUI", 60)
local btn = gui and gui:WaitForChild("AbilityBtn", 20)
local cd = btn and btn:WaitForChild("Cooldown", 20)
if not (btn and cd) then return end

local function reduced() return player:GetAttribute("ReducedMotion") == true end
local function tw(o, t, props, style, dir)
	local x = TS:Create(o, TweenInfo.new(t, style or Enum.EasingStyle.Quad, dir or Enum.EasingDirection.Out), props)
	x:Play()
	return x
end

local sc = btn:FindFirstChild("FeelScale") or Instance.new("UIScale")
sc.Name = "FeelScale"
sc.Scale = 1
sc.Parent = btn

-- press squish (same feel as the HUD tiles / shop buttons)
local down = false
btn.MouseButton1Down:Connect(function() down = true tw(sc, 0.07, { Scale = 0.9 }) end)
btn.MouseButton1Up:Connect(function() if down then down = false tw(sc, 0.14, { Scale = 1 }, Enum.EasingStyle.Back) end end)
btn.MouseLeave:Connect(function() if down then down = false tw(sc, 0.2, { Scale = 1 }) end end)

-- READY ring
local ring = Instance.new("Frame")
ring.Name = "FeelReadyRing"
ring.AnchorPoint = Vector2.new(0.5, 0.5)
ring.Position = UDim2.fromScale(0.5, 0.5)
ring.Size = UDim2.fromScale(1, 1)
ring.BackgroundTransparency = 1
ring.ZIndex = 15
ring.Visible = false
ring.Active = false
ring.Parent = btn
local rc = Instance.new("UICorner") rc.CornerRadius = UDim.new(0, 18) rc.Parent = ring
local rs = Instance.new("UIStroke") rs.Thickness = 4 rs.Color = Color3.fromRGB(255, 226, 58) rs.Parent = ring

local seq = 0
local function ready()
	if not btn.Visible then return end
	seq += 1
	local my = seq
	ring.Visible = true
	ring.Size = UDim2.fromScale(1, 1)
	rs.Transparency = 0
	if not reduced() then
		tw(ring, 0.45, { Size = UDim2.fromScale(1.5, 1.5) })
		sc.Scale = 1.15
		tw(sc, 0.15, { Scale = 1 }, Enum.EasingStyle.Back)
	end
	tw(rs, 0.45, { Transparency = 1 }).Completed:Connect(function()
		if my == seq then ring.Visible = false end
	end)
end
local function cast()
	if reduced() or not btn.Visible then return end
	sc.Scale = 0.85
	tw(sc, 0.15, { Scale = 1 }, Enum.EasingStyle.Back)
end
local was = cd.Visible
cd:GetPropertyChangedSignal("Visible"):Connect(function()
	local now = cd.Visible
	if now and not was then cast() elseif was and not now then ready() end
	was = now
end)

-- "No target!" shake
task.spawn(function()
	local toast = btn:WaitForChild("AbilityFailToast", 30)
	if not toast then return end
	toast:GetPropertyChangedSignal("Text"):Connect(function()
		if reduced() or toast.Text == "" then return end
		task.spawn(function()
			for _, r in ipairs({ -6, 6, -4, 4, 0 }) do
				toast.Rotation = r
				task.wait(0.04)
			end
		end)
	end)
end)

-- v57: Necromancer's skeleton charges as a small badge on the button ("x3"), so "Can't raise right now!" makes sense.
local badge = Instance.new("TextLabel")
badge.Name = "FeelChargeBadge"
badge.AnchorPoint = Vector2.new(0, 1)
badge.Position = UDim2.new(0, -6, 1, 6)
badge.Size = UDim2.fromOffset(34, 22)
badge.BackgroundColor3 = Color3.fromRGB(40, 36, 60)
badge.Font = Enum.Font.FredokaOne
badge.TextSize = 15
badge.TextColor3 = Color3.new(1, 1, 1)
badge.Text = "" -- v335
badge.ZIndex = 16
badge.Visible = false
badge.Parent = btn
local bc = Instance.new("UICorner") bc.CornerRadius = UDim.new(0, 8) bc.Parent = badge
local bs = Instance.new("UIStroke") bs.Thickness = 2 bs.Color = Color3.fromRGB(21, 19, 31) bs.ApplyStrokeMode = Enum.ApplyStrokeMode.Border bs.Parent = badge
-- Nov 10 2026 TUNE (TuneNov10b, the owner 4:44 PM: "Necromancer ability gui has a green x1 thing and a white one"): ONE charge badge on
-- every device. This badge already follows whichever blessing button is on screen (PC/console square, phone/tablet BLESSING button),
-- so it is the one kept, in the house style of the blessing buttons (white pill, navy number, gold ring; grey number at x0), and
-- SOPNecroV2FX no longer adds its own. TuneNov10b = false -> the old green badge (+ SOPNecroV2FX's phone badge) as in v1001.
local RSb = game:GetService("ReplicatedStorage")
local function tunedB() local b = RSb:FindFirstChild("TuneNov10b") return b ~= nil and b:IsA("BoolValue") and b.Value == true end
local function styleBadge(on)
	if on then
		badge.AnchorPoint = Vector2.new(1, 1)
		badge.Position = UDim2.fromScale(1.08, 1.08)
		badge.Size = UDim2.fromScale(0.46, 0.3)
		badge.TextScaled = true
		badge.BackgroundColor3 = Color3.fromRGB(255, 255, 255)
		bs.Color = Color3.fromRGB(245, 183, 59)
		badge.ZIndex = 30
		local pad = badge:FindFirstChild("TunePad") or Instance.new("UIPadding")
		pad.Name = "TunePad" pad.PaddingTop = UDim.new(0.12, 0) pad.PaddingBottom = UDim.new(0.12, 0) pad.Parent = badge
		bc.CornerRadius = UDim.new(0.5, 0)
	else
		badge.AnchorPoint = Vector2.new(0, 1)
		badge.Position = UDim2.new(0, -6, 1, 6)
		badge.Size = UDim2.fromOffset(34, 22)
		badge.TextScaled = false
		badge.TextSize = 15
		badge.TextColor3 = Color3.new(1, 1, 1)
		bs.Color = Color3.fromRGB(21, 19, 31)
		badge.ZIndex = 16
		local pad = badge:FindFirstChild("TunePad") if pad then pad:Destroy() end
		bc.CornerRadius = UDim.new(0, 8)
	end
end
local styledB = nil
local function refreshBadge()
	local n = player:GetAttribute("SkeletonCharges")
	local isNecro = player:GetAttribute("CurrentKit") == "Necromancer"
	local tb = tunedB()
	if styledB ~= tb then styledB = tb styleBadge(tb) end
	badge.Visible = isNecro and type(n) == "number"
	if badge.Visible then
		badge.Text = "x" .. tostring(n)
		if tb then
			badge.BackgroundColor3 = Color3.fromRGB(255, 255, 255)
			badge.TextColor3 = n > 0 and Color3.fromRGB(30, 42, 74) or Color3.fromRGB(90, 103, 133)
		else
			badge.BackgroundColor3 = n > 0 and Color3.fromRGB(60, 170, 90) or Color3.fromRGB(90, 90, 100)
		end
	end
end
task.spawn(function()
	local b = RSb:FindFirstChild("TuneNov10b") or RSb:WaitForChild("TuneNov10b", 30)
	if b then b:GetPropertyChangedSignal("Value"):Connect(refreshBadge) refreshBadge() end
end)
player:GetAttributeChangedSignal("SkeletonCharges"):Connect(refreshBadge)
player:GetAttributeChangedSignal("CurrentKit"):Connect(refreshBadge)
refreshBadge()

-- v57: Phantom sees that they're invisible (a soft purple screen edge + "INVISIBLE" over the button while Phased)
local phase = Instance.new("TextLabel")
phase.Name = "FeelPhased"
phase.AnchorPoint = Vector2.new(0.5, 1)
phase.Position = UDim2.new(0.5, 0, 0, -36)
phase.Size = UDim2.fromOffset(150, 26)
phase.BackgroundTransparency = 1
phase.Font = Enum.Font.FredokaOne
phase.TextSize = 18
phase.Text = "     INVISIBLE" -- v237: room for our ghost glyph (SOPIcons emo_ghost) instead of the Roblox emoji
phase.TextColor3 = Color3.fromRGB(200, 170, 255)
phase.TextStrokeColor3 = Color3.fromRGB(21, 19, 31)
phase.TextStrokeTransparency = 0
phase.ZIndex = 17
phase.Visible = false
phase.Parent = btn
do
	local okI, Icons = pcall(function() return require(game:GetService("ReplicatedStorage"):WaitForChild("SOPIcons", 5)) end)
	local g = Instance.new("ImageLabel")
	g.Name = "Ghost"
	g.BackgroundTransparency = 1
	g.AnchorPoint = Vector2.new(0, 0.5)
	g.Position = UDim2.new(0, 2, 0.5, 0)
	g.Size = UDim2.fromOffset(24, 24)
	g.ScaleType = Enum.ScaleType.Fit
	g.Image = (okI and Icons) and Icons.get("emo_ghost") or ""
	g.ZIndex = 18
	g.Parent = phase
end
local edge = Instance.new("Frame")
edge.Name = "FeelPhaseEdge"
edge.Size = UDim2.fromScale(1, 1)
edge.BackgroundTransparency = 1
edge.Visible = false
edge.Active = false
edge.Parent = gui
local es = Instance.new("UIStroke") es.Thickness = 18 es.Color = Color3.fromRGB(150, 110, 255) es.Transparency = 0.55 es.Parent = edge
local charConn
local function bindChar(char)
	if charConn then charConn:Disconnect() charConn = nil end
	phase.Visible = false edge.Visible = false
	if not char then return end
	charConn = char:GetAttributeChangedSignal("Phased"):Connect(function()
		local on = char:GetAttribute("Phased") == true
		phase.Visible = on
		edge.Visible = false -- Nov 9 2026 (task 62f92cb9): no purple screen edge any more; Phantom is invisibility only (his see-through body shows it)
	end)
end
player.CharacterAdded:Connect(bindChar)
if player.Character then bindChar(player.Character) end
-- v295 (bug lab): on phones / tablets KitAbilityUI hides this square (the action HUD's BLESSING button replaces it), so
-- Necromancer's "x3" skeleton charges and Phantom's "INVISIBLE" label sat on a hidden button and never showed.
-- They now sit on whichever blessing button is on screen.
local function homeLabels()
	local hud = pg:FindFirstChild("SOPActionHUD")
	local bb = hud and hud:IsA("ScreenGui") and hud.Enabled and hud:FindFirstChild("BlessingButton")
	local home = (bb and not btn.Visible) and bb or btn
	if badge.Parent ~= home then badge.Parent = home end
	if phase.Parent ~= home then phase.Parent = home end
end
btn:GetPropertyChangedSignal("Visible"):Connect(homeLabels)
pg.ChildAdded:Connect(function(c) if c.Name == "SOPActionHUD" then task.defer(homeLabels) end end)
task.defer(homeLabels)

-- v292 (bug lab): Phantom Phase hides the body on the server (parts, decals, name tags) but not particles, trails, beams or
-- lights on the body / held item (lab weapon auras, item glows, ItemJuice), so a sparkle cloud showed where the "invisible"
-- Phantom was, and a tool equipped during the 3 s showed in full. On every OTHER client those are switched off locally
-- while the character is Phased (new ones too) and put back after. Look only: the server's Phase itself is unchanged.
do
	local PH_FX = { ParticleEmitter = true, Trail = true, Beam = true, PointLight = true, SpotLight = true, SurfaceLight = true,
		Fire = true, Smoke = true, Sparkles = true } -- (Highlights left alone: hit blinks toggle their own)
	local phasedChars = {} -- [character] = { saved = { [instance] = "E" | "T" }, conn }
	local function phHide(st, d)
		if st.saved[d] then return end
		if PH_FX[d.ClassName] then
			if d.Enabled then st.saved[d] = "E" d.Enabled = false end
		elseif d:IsA("BasePart") and d.Name ~= "HumanoidRootPart" and d.Transparency < 1 and d.LocalTransparencyModifier < 1 then
			st.saved[d] = "T" d.LocalTransparencyModifier = 1 -- a part the server didn't hide (a tool equipped mid-phase)
		end
	end
	local function phaseOff(char)
		local st = phasedChars[char]
		if not st then return end
		phasedChars[char] = nil
		if st.conn then st.conn:Disconnect() end
		for d, how in pairs(st.saved) do
			if d.Parent then
				if how == "E" then d.Enabled = true else d.LocalTransparencyModifier = 0 end
			end
		end
	end
	local function phaseOn(char)
		if phasedChars[char] then return end
		local st = { saved = {} }
		phasedChars[char] = st
		for _, d in ipairs(char:GetDescendants()) do phHide(st, d) end
		st.conn = char.DescendantAdded:Connect(function(d) if phasedChars[char] == st then phHide(st, d) end end)
		task.delay(6, function() if phasedChars[char] == st then phaseOff(char) end end) -- safety net (Phase is 3 s)
	end
	local function phWatch(char)
		if not char then return end
		local function upd() if char:GetAttribute("Phased") == true then phaseOn(char) else phaseOff(char) end end
		char:GetAttributeChangedSignal("Phased"):Connect(upd)
		char.AncestryChanged:Connect(function(_, parent) if not parent then phaseOff(char) end end)
		upd()
	end
	local function phPlayer(p)
		if p == player then return end -- your own view is left alone (first-person camera owns your parts' local transparency)
		if p.Character then task.spawn(phWatch, p.Character) end
		p.CharacterAdded:Connect(phWatch)
	end
	for _, p in ipairs(Players:GetPlayers()) do phPlayer(p) end
	Players.PlayerAdded:Connect(phPlayer)
end
````

## s0430-part-1

Path: `StarterPlayer/StarterPlayerScripts/AnimsNov11Client.client.lua`

Class: LocalScript. Source line 1; part 1 of 1. Full script SHA-256: `e50244204f1e610300b75bdac676ce106e702a89120fea4a6ce00a234e08c9c6`.

````lua
-- AnimsNov11Client (Tab, Nov 11 2026, SOP Test): the client half of the Nov 11 keyframed animations (the owner 11:25 AM Nov 11:
-- "improve the animations in the game ... All the animations I mean everything").
--   * Hover Board: while a board ride's look is out under a character, that character plays the new side-on surfer stance
--     loop (N11BoardRide). Your own character's track replicates to everyone; a bot's is played on each client.
--   * Hit reaction: a punchy flinch (front or back) on the body that just took a knock (its damage % went up).
--   * Sounds on key frames: the new clips carry "sfx" markers (the release whoosh of a throw, the squeak as the duck is set down,
--     the shove thump ...); every client plays them at that character's hand, quietly, from the game's own sound list.
-- Behind ReplicatedStorage.AnimsNov11 (BoolValue; false = nothing here runs, and the ride stance stops at once).
-- LOOK + SOUND ONLY: nothing is sent to the server, no item, movement or ride value is read or written.
local Players = game:GetService("Players")
local RS = game:GetService("ReplicatedStorage")
local flag = RS:WaitForChild("AnimsNov11", 30)
if not (flag and flag:IsA("BoolValue")) then return end
local Defs
pcall(function() Defs = require(RS:WaitForChild("ItemSystem"):WaitForChild("ItemDefs")) end)
local N = Defs and Defs.AnimsNov11
local player = Players.LocalPlayer
local function dbg(...) end -- (test-place debug prints removed Nov 11)

-- ===================== key-frame sounds =====================
local mine = {}
if N then for _, set in ipairs({ N.new, N.new15 or {} }) do for _, idv in pairs(set) do local n = tonumber(string.match(idv, "%d+")) if n then mine[n] = true end end end end
local soundVol = 0.6 -- of the sound's own volume: these sit under the item's own use sound
local hooked = setmetatable({}, { __mode = "k" })
local function playSfx(char, name)
	if not flag.Value then return end
	local s = Defs and Defs.Sounds and Defs.Sounds[name]
	local at = char and (char:FindFirstChild("Right Arm") or char:FindFirstChild("RightHand") or char:FindFirstChild("HumanoidRootPart"))
	if not (s and at) then return end
	local snd = Instance.new("Sound")
	snd.SoundId = s.id
	snd.Volume = (s.vol or 0.5) * soundVol
	snd.PlaybackSpeed = (s.speed or 1) * (0.95 + math.random() * 0.1)
	snd.RollOffMinDistance = 6 snd.RollOffMaxDistance = 70
	snd.Parent = at
	snd:Play()
	game:GetService("Debris"):AddItem(snd, 3)
end
local function hookAnimator(animator, char)
	if hooked[animator] then return end
	hooked[animator] = true
	animator.AnimationPlayed:Connect(function(track)
		if not flag.Value then return end
		local ok, n = pcall(function() return tonumber(string.match(track.Animation.AnimationId, "%d+")) end)
		if not (ok and n and mine[n]) then return end
		local c = track:GetMarkerReachedSignal("sfx"):Connect(function(param) playSfx(char, param) end)
		track.Stopped:Once(function() c:Disconnect() end)
	end)
end
local function watchChar(char)
	if not char then return end
	local function try(d) if d:IsA("Animator") then hookAnimator(d, char) end end
	for _, d in ipairs(char:GetDescendants()) do try(d) end
	char.DescendantAdded:Connect(try)
end
local function watchPlayer(p)
	p.CharacterAdded:Connect(watchChar)
	if p.Character then watchChar(p.Character) end
end
Players.PlayerAdded:Connect(watchPlayer)
for _, p in ipairs(Players:GetPlayers()) do watchPlayer(p) end
task.spawn(function()
	local bots = workspace:WaitForChild("Bots", 60)
	if not bots then return end
	bots.ChildAdded:Connect(watchChar)
	for _, b in ipairs(bots:GetChildren()) do watchChar(b) end
end)

-- ===================== hover board ride stance =====================
local rideId = N and N.new.N11BoardRide
local rideId15 = N and N.new15 and N.new15.N11BoardRide
local riding = setmetatable({}, { __mode = "k" }) -- [char] = track
local function rootOf(c) return c and c:FindFirstChild("HumanoidRootPart") end
local function ownerOfBoard(m)
	local p = m.PrimaryPart or m:FindFirstChildWhichIsA("BasePart")
	if not p then return nil end
	local best, bd = nil, 7
	local cands = {}
	for _, pl in ipairs(Players:GetPlayers()) do if pl.Character then table.insert(cands, pl.Character) end end
	local bots = workspace:FindFirstChild("Bots")
	if bots then for _, b in ipairs(bots:GetChildren()) do table.insert(cands, b) end end
	for _, c in ipairs(cands) do
		local r = rootOf(c)
		if r then
			local d = r.Position - p.Position
			local flat = Vector3.new(d.X, 0, d.Z).Magnitude
			if flat < bd and d.Y > -1 and d.Y < 6 then best, bd = c, flat end
		end
	end
	return best
end
local function startRide(m)
	if not (flag.Value and rideId) then return end
	task.wait(0.1) -- the look positions itself under its rider on the next frames
	if not m.Parent then return end
	local char = ownerOfBoard(m)
	if not char then dbg("board: no rider found") return end
	local isMine = (char == player.Character)
	local isBot = not Players:GetPlayerFromCharacter(char)
	if not (isMine or isBot) then return end -- another player's own client plays (and replicates) theirs
	local hum = char:FindFirstChildOfClass("Humanoid")
	local animator = hum and hum:FindFirstChildOfClass("Animator")
	if not animator then return end
	local old = riding[char]
	if old then pcall(function() old:Stop(0.1) end) end
	local a = Instance.new("Animation")
	a.AnimationId = (hum.RigType == Enum.HumanoidRigType.R15 and rideId15) or rideId
	if hum.RigType == Enum.HumanoidRigType.R15 and not rideId15 then return end
	local ok, tr = pcall(function() return animator:LoadAnimation(a) end)
	if not (ok and tr) then return end
	tr.Priority = Enum.AnimationPriority.Action2
	tr.Looped = true
	tr:Play(0.18)
	riding[char] = tr
	dbg("ride stance on", char.Name)
	local function stop()
		if riding[char] == tr then riding[char] = nil end
		pcall(function() tr:Stop(0.2) end)
	end
	m.AncestryChanged:Connect(function() if not m:IsDescendantOf(workspace) then stop() end end)
	if hum then hum.Died:Once(stop) end
	task.delay(12, stop) -- a ride is 6 s: never leave the stance on
end
workspace.ChildAdded:Connect(function(c)
	if c.Name == "MvHoverBoard" and c:IsA("Model") then task.spawn(startRide, c) end
end)

-- ===================== hit reaction (Smash-style damage %) =====================
-- Every time a knock lands (the fighter's SOPDamagePct goes up), that body snaps into a quick flinch: from the front it is
-- thrown back (arms and legs fling forward), from behind it folds forward. Your own body's track replicates to everyone;
-- a bot's plays on each client. The knock itself (push, %, timing) is the server's and is not touched.
local HIT = { front = N and N.new.N11HitFront, back = N and N.new.N11HitBack }
local HIT15 = { front = N and N.new15 and N.new15.N11HitFront, back = N and N.new15 and N.new15.N11HitBack }
local hitTracks = setmetatable({}, { __mode = "k" }) -- [animator] = { front = track, back = track }
local lastHit = setmetatable({}, { __mode = "k" })
local function attackerOf(victim)
	local nm = victim:GetAttribute("LastHitBy")
	if type(nm) ~= "string" then return nil end
	local p = Players:FindFirstChild(nm)
	if p and p:IsA("Player") and p.Character then return p.Character end
	local bots = workspace:FindFirstChild("Bots")
	return bots and bots:FindFirstChild(nm) or nil
end
local function flinch(char)
	if not (flag.Value and HIT.front) then return end
	local isMine = (char == player.Character)
	local isBot = not Players:GetPlayerFromCharacter(char)
	if not (isMine or isBot) then return end
	local t = os.clock()
	if lastHit[char] and t - lastHit[char] < 0.25 then return end
	lastHit[char] = t
	local hum = char:FindFirstChildOfClass("Humanoid")
	local animator = hum and hum:FindFirstChildOfClass("Animator")
	local root = rootOf(char)
	if not (animator and root) or hum.Health <= 0 then return end
	local r15 = hum.RigType == Enum.HumanoidRigType.R15 -- the R15 bots get the R15 copy of the same flinch
	if r15 and not HIT15.front then return end
	local side = "front"
	local atk = attackerOf(char)
	local ar = atk and rootOf(atk)
	if ar then
		local d = ar.Position - root.Position
		d = Vector3.new(d.X, 0, d.Z)
		if d.Magnitude > 0.1 and d.Unit:Dot(root.CFrame.LookVector) < -0.2 then side = "back" end
	end
	local set = hitTracks[animator]
	if not set then set = {} hitTracks[animator] = set end
	local tr = set[side]
	if not tr then
		local a = Instance.new("Animation")
		a.AnimationId = (r15 and HIT15 or HIT)[side]
		local ok, x = pcall(function() return animator:LoadAnimation(a) end)
		if not (ok and x) then return end
		x.Priority = Enum.AnimationPriority.Action4
		x.Looped = false
		tr = x set[side] = x
	end
	pcall(function() tr:Play(0.03, 1, 1) end)
end
local hitHooked = setmetatable({}, { __mode = "k" })
local function hookHits(char)
	if not char or hitHooked[char] then return end
	hitHooked[char] = true
	local last = char:GetAttribute("SOPDamagePct") or 0
	char:GetAttributeChangedSignal("SOPDamagePct"):Connect(function()
		local v = char:GetAttribute("SOPDamagePct") or 0
		local up = type(v) == "number" and type(last) == "number" and v > last
		last = v
		if up then task.defer(flinch, char) end
	end)
end
for _, p in ipairs(Players:GetPlayers()) do
	if p.Character then hookHits(p.Character) end
	p.CharacterAdded:Connect(hookHits)
end
Players.PlayerAdded:Connect(function(p) p.CharacterAdded:Connect(hookHits) end)
task.spawn(function()
	local bots = workspace:WaitForChild("Bots", 60)
	if not bots then return end
	bots.ChildAdded:Connect(hookHits)
	for _, b in ipairs(bots:GetChildren()) do hookHits(b) end
end)

-- ===================== Keyboard Warrior: key-cap catch =====================
-- When her passive key caps catch her in the air (the server sets her AirWalking attribute), she lands on them: knees give,
-- arms flare out for balance, a little wobble, settle. Her own track replicates to everyone. Looks only.
local CATCH = N and N.new.N11KeyCatch
local catchTracks = setmetatable({}, { __mode = "k" })
player:GetAttributeChangedSignal("AirWalking"):Connect(function()
	if not (flag.Value and CATCH) or player:GetAttribute("AirWalking") ~= true then return end
	local char = player.Character
	local hum = char and char:FindFirstChildOfClass("Humanoid")
	local animator = hum and hum:FindFirstChildOfClass("Animator")
	if not animator or hum.Health <= 0 then return end
	local tr = catchTracks[animator]
	if not tr then
		local a = Instance.new("Animation")
		a.AnimationId = (hum.RigType == Enum.HumanoidRigType.R15 and N.new15 and N.new15.N11KeyCatch) or CATCH
		local ok, x = pcall(function() return animator:LoadAnimation(a) end)
		if not (ok and x) then return end
		x.Priority = Enum.AnimationPriority.Action
		x.Looped = false
		tr = x catchTracks[animator] = x
	end
	pcall(function() tr:Play(0.05, 1, 1) end)
end)

flag.Changed:Connect(function()
	if not flag.Value then for c, tr in pairs(riding) do pcall(function() tr:Stop(0.1) end) riding[c] = nil end end
end)
dbg("ready", N and "on" or "off (flag false at load)")
````

## s0431-part-1

Path: `StarterPlayer/StarterPlayerScripts/BarrierProximity.client.lua`

Class: LocalScript. Source line 1; part 1 of 1. Full script SHA-256: `36cac990e186332177e691f83bb925ea79c1bc28167929663b4b6393722ff3ea`.

````lua
-- BarrierProximity (v42, Tab, Oct 10 2026) — out-of-bounds barrier warning, CLIENT VISUALS ONLY.
-- The barrier walls (Workspace.Arena.ArenaBarrier + anything tagged "SOP_Barrier") stay exactly as they
-- are physically. Their big tiled "BarrierSigns"/"BarrierFlash" SurfaceGuis are switched OFF, and instead a
-- small local "warning patch" of red barrier icons appears on the wall right where the player is, only when
-- they are super close. Tune with this script's attributes:
--   FullDist   (6)   studs: fully visible at or inside this distance
--   FadeDist   (12)  studs: starts fading in at this distance (invisible beyond)
--   PatchSize  (24)  studs: width/height of the warning patch
--   IconStuds  (6)   studs: size of one icon cell in the patch
--   ScanHz     (10)  distance checks per second while nothing is close
--   MaxOpacity (0.9) icon opacity at full visibility (0..1)
-- Distance is to the CLOSEST POINT of each barrier part (walls are 700+ studs, so never the centre).
-- Handles walls streaming in/out (StreamingEnabled) and barriers added/removed mid-round.
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local CollectionService = game:GetService("CollectionService")

local TAG = "SOP_Barrier"
local ICON = "rbxassetid://135836561793492"
local plr = Players.LocalPlayer
local me = script

local function attr(name, default)
	local v = me:GetAttribute(name)
	if type(v) == "number" then return v end
	return default
end

local cfg = {}
local function readConfig()
	cfg.full = math.max(0, attr("FullDist", 6))
	cfg.fade = math.max(cfg.full + 0.01, attr("FadeDist", 12))
	cfg.patch = math.max(4, attr("PatchSize", 24))
	cfg.icon = math.max(1, attr("IconStuds", 6))
	cfg.hz = math.clamp(attr("ScanHz", 10), 1, 60)
	cfg.maxOp = math.clamp(attr("MaxOpacity", 0.9), 0, 1)
end
readConfig()

local holder = Instance.new("Folder")
holder.Name = "BarrierWarnings_Local"
holder.Parent = workspace

local walls = {}   -- [BasePart] = entry
local nWalls = 0

local function hideOriginal(part)
	for _, n in ipairs({ "BarrierSigns", "BarrierFlash" }) do
		local g = part:FindFirstChild(n)
		if g and g:IsA("SurfaceGui") then g.Enabled = false end
	end
end

local function buildPatch(entry)
	if entry.patch then entry.patch:Destroy() end
	local size = cfg.patch
	local p = Instance.new("Part")
	p.Name = "BarrierWarningPatch"
	p.Anchored = true
	p.CanCollide = false
	p.CanQuery = false
	p.CanTouch = false
	p.CastShadow = false
	p.Transparency = 1
	p.Size = Vector3.new(size, size, 0.05)
	local sg = Instance.new("SurfaceGui")
	sg.Name = "Warning"
	sg.Face = Enum.NormalId.Front
	sg.SizingMode = Enum.SurfaceGuiSizingMode.PixelsPerStud
	sg.PixelsPerStud = 12
	sg.LightInfluence = 0
	sg.AlwaysOnTop = false
	sg.MaxDistance = cfg.fade + 40
	sg.ResetOnSpawn = false
	sg.Adornee = p
	sg.Parent = p
	local n = math.max(1, math.floor(size / cfg.icon + 0.5))
	local cell = 1 / n
	local cells = {}
	local R = 0.5 * math.sqrt(2) * 0.92
	for i = 0, n - 1 do
		for j = 0, n - 1 do
			local cx, cy = (i + 0.5) * cell - 0.5, (j + 0.5) * cell - 0.5
			local r = math.sqrt(cx * cx + cy * cy) / R
			local w = math.clamp(1.1 - r * r, 0, 1)   -- soft round edge: centre strongest
			if w > 0.02 then
				local bg = Instance.new("Frame")
				bg.BorderSizePixel = 0
				bg.BackgroundColor3 = Color3.fromRGB(235, 40, 50)
				bg.BackgroundTransparency = 1
				bg.Size = UDim2.fromScale(cell, cell)
				bg.Position = UDim2.fromScale(i * cell, j * cell)
				bg.Parent = sg
				local img = Instance.new("ImageLabel")
				img.BackgroundTransparency = 1
				img.Image = ICON
				img.ScaleType = Enum.ScaleType.Fit
				img.ImageTransparency = 1
				img.Size = UDim2.fromScale(0.86, 0.86)
				img.Position = UDim2.fromScale(0.07, 0.07)
				img.Parent = bg
				table.insert(cells, { bg = bg, img = img, w = w })
			end
		end
	end
	entry.patch, entry.gui, entry.cells, entry.builtSize, entry.builtIcon = p, sg, cells, size, cfg.icon
	entry.shownAlpha = -1
end

local function addWall(part)
	if walls[part] or not part:IsA("BasePart") then return end
	local entry = { part = part, alpha = 0, target = 0, dist = math.huge, conns = {} }
	walls[part] = entry
	nWalls += 1
	hideOriginal(part)
	table.insert(entry.conns, part.ChildAdded:Connect(function(c)
		if c.Name == "BarrierSigns" or c.Name == "BarrierFlash" then hideOriginal(part) end
	end))
	table.insert(entry.conns, part.AncestryChanged:Connect(function(_, parent)
		if parent == nil or not part:IsDescendantOf(workspace) then
			local e = walls[part]
			if e then
				for _, c in ipairs(e.conns) do c:Disconnect() end
				if e.patch then e.patch:Destroy() end
				walls[part] = nil
				nWalls -= 1
			end
		end
	end))
end

local function removeWall(part)
	local e = walls[part]
	if not e then return end
	for _, c in ipairs(e.conns) do c:Disconnect() end
	if e.patch then e.patch:Destroy() end
	walls[part] = nil
	nWalls -= 1
end

local function isBarrierPart(inst)
	if not inst:IsA("BasePart") then return false end
	if CollectionService:HasTag(inst, TAG) then return true end
	local par = inst.Parent
	return par ~= nil and par.Name == "ArenaBarrier"
end

-- sources: the tag (works for anything a round clones in) + any "ArenaBarrier" folder's children
for _, p in ipairs(CollectionService:GetTagged(TAG)) do if p:IsDescendantOf(workspace) then addWall(p) end end
CollectionService:GetInstanceAddedSignal(TAG):Connect(function(p) if p:IsDescendantOf(workspace) then addWall(p) end end)
CollectionService:GetInstanceRemovedSignal(TAG):Connect(function(p)
	if not (p.Parent and p.Parent.Name == "ArenaBarrier") then removeWall(p) end
end)

local hooked = setmetatable({}, { __mode = "k" }) -- SOAK (Nov 10): weak keys, old barrier walls are not kept in memory after they are gone
local function hookFolder(f)
	if hooked[f] then return end
	hooked[f] = true
	for _, c in ipairs(f:GetChildren()) do if c:IsA("BasePart") then addWall(c) end end
	f.ChildAdded:Connect(function(c) if c:IsA("BasePart") then addWall(c) end end)
	f.ChildRemoved:Connect(function(c) if not CollectionService:HasTag(c, TAG) then removeWall(c) end end)
end
for _, d in ipairs(workspace:GetDescendants()) do
	if d.Name == "ArenaBarrier" and not d:IsA("BasePart") then hookFolder(d) end
end
workspace.DescendantAdded:Connect(function(d)
	if d.Name == "ArenaBarrier" and not d:IsA("BasePart") then hookFolder(d) end
end)

-- geometry ------------------------------------------------------------------------------------
local function closest(part, pos)
	local cf, half = part.CFrame, part.Size * 0.5
	local lp = cf:PointToObjectSpace(pos)
	local c = Vector3.new(math.clamp(lp.X, -half.X, half.X), math.clamp(lp.Y, -half.Y, half.Y), math.clamp(lp.Z, -half.Z, half.Z))
	return (pos - cf:PointToWorldSpace(c)).Magnitude, lp, c, half
end

-- the patch sits on the face of the wall the player is on, centred on the closest point
local function placePatch(entry, pos)
	local part = entry.part
	local _, lp, c, half = closest(part, pos)
	local ax = "X"
	if half.Y <= half.X and half.Y <= half.Z then ax = "Y" elseif half.Z <= half.X and half.Z <= half.Y then ax = "Z" end
	local hs = entry.builtSize * 0.5
	local function along(v, h) if h > hs then return math.clamp(v, -h + hs, h - hs) end return 0 end
	local x, y, z = along(c.X, half.X), along(c.Y, half.Y), along(c.Z, half.Z)
	local nrm
	if ax == "X" then local s = (lp.X >= 0) and 1 or -1; x = s * (half.X + 0.12); nrm = Vector3.new(s, 0, 0)
	elseif ax == "Y" then local s = (lp.Y >= 0) and 1 or -1; y = s * (half.Y + 0.12); nrm = Vector3.new(0, s, 0)
	else local s = (lp.Z >= 0) and 1 or -1; z = s * (half.Z + 0.12); nrm = Vector3.new(0, 0, s) end
	local cf = part.CFrame
	local world = cf:PointToWorldSpace(Vector3.new(x, y, z))
	local n = cf:VectorToWorldSpace(nrm)
	local up = Vector3.new(0, 1, 0)
	if math.abs(n.Y) > 0.9 then
		local camf = workspace.CurrentCamera and workspace.CurrentCamera.CFrame.LookVector or Vector3.new(0, 0, -1)
		up = Vector3.new(camf.X, 0, camf.Z)
		if up.Magnitude < 0.1 then up = Vector3.new(0, 0, -1) else up = up.Unit end
	end
	-- explicit basis (same result as CFrame.lookAt(world, world + n, up)); Front face = n, toward the player
	local right = n:Cross(up).Unit
	entry.patch.CFrame = CFrame.fromMatrix(world, right, right:Cross(n), -n)
end

local function targetFor(d)
	if d <= cfg.full then return 1 end
	if d >= cfg.fade then return 0 end
	local t = 1 - (d - cfg.full) / (cfg.fade - cfg.full)
	return t * t * (3 - 2 * t)   -- smoothstep
end

-- update loop: cheap scan at ScanHz; per-frame work only for walls that are actually showing ---------
local acc, pulse = 0, 0
local anyActive = false

local function scan(pos)
	readConfig()
	anyActive = false
	for _, e in pairs(walls) do
		if pos then
			e.dist = closest(e.part, pos)
			e.target = targetFor(e.dist)
		else
			e.dist, e.target = math.huge, 0
		end
		if e.target > 0 or e.alpha > 0.001 then anyActive = true end
	end
end

local function render(e, pos, dt)
	local k = math.clamp(dt * 12, 0, 1)
	e.alpha = e.alpha + (e.target - e.alpha) * k
	if math.abs(e.alpha - e.target) < 0.01 then e.alpha = e.target end
	if e.alpha <= 0 then
		if e.patch and e.patch.Parent then e.patch.Parent = nil end
		return
	end
	if not e.patch or e.builtSize ~= cfg.patch or e.builtIcon ~= cfg.icon then buildPatch(e) end
	if pos then placePatch(e, pos) end
	if e.patch.Parent ~= holder then e.patch.Parent = holder end
	local close = (e.dist <= cfg.full) and 1 or 0
	local glow = close * (0.55 + 0.45 * math.sin(pulse * math.pi * 2 * 2.2))
	for _, cell in ipairs(e.cells) do
		local a = e.alpha * cell.w
		cell.img.ImageTransparency = 1 - cfg.maxOp * a
		cell.bg.BackgroundTransparency = 1 - (0.12 + 0.18 * glow) * a
	end
end

RunService.Heartbeat:Connect(function(dt)
	if nWalls == 0 then return end
	local char = plr.Character
	local root = char and char:FindFirstChild("HumanoidRootPart")
	local hum = char and char:FindFirstChildOfClass("Humanoid")
	local pos = (root and (not hum or hum.Health > 0)) and root.Position or nil
	acc += dt
	if acc >= 1 / cfg.hz then
		acc = 0
		scan(pos)
	end
	if not anyActive then return end
	pulse += dt
	local still = false
	for _, e in pairs(walls) do
		if e.target > 0 or e.alpha > 0 then
			if pos then e.dist = closest(e.part, pos); e.target = targetFor(e.dist) end
			render(e, pos, dt)
			if e.alpha > 0 or e.target > 0 then still = true end
		end
	end
	anyActive = still
end)
````

## s0432-part-1

Path: `StarterPlayer/StarterPlayerScripts/BellyFlopFeel.client.lua`

Class: LocalScript. Source line 1; part 1 of 1. Full script SHA-256: `5655ecc825353b3df11065313983bfe7bd194af66fe0401ae8b403605f5b4b23`.

````lua
-- BellyFlopFeel (Tab, Oct 20 2026, SOP Test v347): the camera shake when a Tank's BELLY FLOP hits the ground near you (the owner, Oct 19:
-- "he will belly flop in a place that knocks people back"). Looks only: listens to ReplicatedStorage.BellyFlopImpact (fired by
-- KitAbilityHandler at the impact, every client), shakes harder the closer you are (the Tank himself gets a solid jolt), nothing beyond
-- 2.5x the knock radius (v347 smoke pass: a bit stronger and longer). Off with Reduced Motion / Camera Shake off, and never while the kill cam owns the camera.
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local RS = game:GetService("ReplicatedStorage")
local player = Players.LocalPlayer
local DUR = 0.55
local serial = 0
local function reduced()
	return player:GetAttribute("ReducedMotion") == true or player:GetAttribute("CameraShake") == false or _G.SOPKillCamActive == true
end
local function shake(amp)
	serial += 1
	local my = serial
	local t0 = os.clock()
	local rng = Random.new()
	local name = "SOPBellyFlopShake"
	pcall(function() RunService:UnbindFromRenderStep(name) end)
	RunService:BindToRenderStep(name, Enum.RenderPriority.Camera.Value + 2, function()
		local cam = workspace.CurrentCamera
		local e = os.clock() - t0
		if my ~= serial or e >= DUR or reduced() or not cam then
			if my == serial then pcall(function() RunService:UnbindFromRenderStep(name) end) end
			return
		end
		local k = (1 - e / DUR) ^ 2 * amp
		local bounce = math.sin(e * 55) * 0.5
		cam.CFrame = cam.CFrame * CFrame.new(rng:NextNumber(-1, 1) * 0.35 * k, (bounce - 0.6 * (1 - e / DUR)) * 0.45 * k, 0)
			* CFrame.Angles(math.rad(rng:NextNumber(-1, 1) * 1.4 * k), 0, math.rad(rng:NextNumber(-1, 1) * 1.8 * k))
	end)
end

-- v349 (Tab, Oct 19 2026): the Belly Flop SMOKE CLOUD drawn here on every player's own screen (the owner: "a smoky kinda gassy land").
-- The real client showed that the server's smoke particles get throttled to a few puffs at low graphics levels, so the cloud is built
-- from billboard smoke puffs (our own soft puff image 106341189476668), which draw the same at every graphics level: a thick ring
-- rolling out low along the ground (~14 studs), a core billowing up from his belly, a quick sideways blast; light grey-white with a
-- faint greenish-tan gas tint; grows, drifts up, hangs ~1.5 s, fades; 28 puffs, all removed after 2.2 s. Looks only, not affected by
-- Reduced Motion (that only turns the shake off).
local SMOKE_IMG = "rbxassetid://106341189476668"
local GAS = { Color3.fromRGB(246, 244, 236), Color3.fromRGB(226, 228, 206), Color3.fromRGB(204, 210, 178) }
local LN2 = math.log(2)
local function smokeCloud(pos, caster, radius)
	local g = pos - Vector3.new(0, 2.6, 0)
	local okR, hit = pcall(function()
		local rp = RaycastParams.new()
		rp.FilterType = Enum.RaycastFilterType.Exclude
		local ex = {}
		for _, p in ipairs(Players:GetPlayers()) do if p.Character then table.insert(ex, p.Character) end end
		local fxf = workspace:FindFirstChild("AbilityFX")
		if fxf then table.insert(ex, fxf) end
		rp.FilterDescendantsInstances = ex
		return workspace:Raycast(pos + Vector3.new(0, 1, 0), Vector3.new(0, -14, 0), rp)
	end)
	if okR and hit then g = hit.Position end
	local look = Vector3.new(0, 0, -1)
	local cr = typeof(caster) == "Instance" and caster:IsA("Player") and caster.Character and caster.Character:FindFirstChild("HumanoidRootPart")
	if cr then look = Vector3.new(cr.CFrame.LookVector.X, 0, cr.CFrame.LookVector.Z) end
	if look.Magnitude < 0.1 then look = Vector3.new(0, 0, -1) end
	look = look.Unit
	local side = Vector3.new(-look.Z, 0, look.X)
	local holder = Instance.new("Part")
	holder.Name = "BellyFlopSmokeLocal"
	holder.Anchored, holder.CanCollide, holder.CanTouch, holder.CanQuery, holder.CastShadow = true, false, false, false, false
	holder.Transparency = 1
	holder.Size = Vector3.new(0.2, 0.2, 0.2)
	holder.CFrame = CFrame.new(g)
	holder.Parent = workspace
	game:GetService("Debris"):AddItem(holder, 2.4)
	local rng = Random.new()
	local puffs = {}
	local function add(dir, v0, drag, up, s0, s1, life, a0, y0)
		local att = Instance.new("Attachment")
		att.Position = Vector3.new(0, y0, 0)
		att.Parent = holder
		local bb = Instance.new("BillboardGui")
		bb.Size = UDim2.fromScale(s0, s0)
		bb.LightInfluence = 0.25
		bb.MaxDistance = 300
		bb.ResetOnSpawn = false
		bb.Parent = att
		local im = Instance.new("ImageLabel")
		im.BackgroundTransparency = 1
		im.Size = UDim2.fromScale(1, 1)
		im.Image = SMOKE_IMG
		im.ImageColor3 = GAS[rng:NextInteger(1, 3)]
		im.ImageTransparency = 1
		im.Rotation = rng:NextNumber(0, 360)
		im.Parent = bb
		table.insert(puffs, { att = att, bb = bb, im = im, dir = dir, v0 = v0, k = LN2 * drag, up = up, s0 = s0, s1 = s1, life = life, a0 = a0,
			y0 = y0, rs = rng:NextNumber(-40, 40) })
	end
	-- v352 (the owner: "the knock back radius is way too big ... kinda fitting the gas"): knock radius 18 -> 10; the cloud scales with it
	-- (fr = radius / 18): the ring puffs settle ~8-10 studs out so the cloud's soft edge sits on the hit edge
	local fr = ((type(radius) == "number" and radius > 0) and radius or 10) / 18
	local sz = 0.5 + 0.5 * fr
	for i = 1, 18 do
		local a = (i / 18) * math.pi * 2 + rng:NextNumber(-0.15, 0.15)
		add(Vector3.new(math.cos(a), 0.1, math.sin(a)), rng:NextNumber(26, 34) * fr * 0.9, 2.3, 1.3, 3, rng:NextNumber(9, 11.5) * sz, rng:NextNumber(1.3, 1.7), 0.15, 0.9)
	end
	for _ = 1, 6 do
		local a = rng:NextNumber(0, math.pi * 2)
		add(Vector3.new(math.cos(a) * 0.5, 1, math.sin(a) * 0.5).Unit, rng:NextNumber(3, 7), 1.6, 1.8, 5 * sz, rng:NextNumber(11, 13) * sz, rng:NextNumber(1.5, 1.8), 0.12, 1.2)
	end
	for _, sgn in ipairs({ 1, -1, 1, -1 }) do
		add((side * sgn + Vector3.new(0, 0.08, 0) + look * rng:NextNumber(-0.25, 0.25)).Unit, rng:NextNumber(40, 48) * fr, 5, 0.6, 2.5, 6.5 * sz, rng:NextNumber(0.6, 0.75), 0.1, 1.0)
	end
	local t0 = os.clock()
	local conn
	conn = RunService.RenderStepped:Connect(function()
		local t = os.clock() - t0
		if t > 2.0 or not holder.Parent then
			conn:Disconnect()
			if holder.Parent then holder:Destroy() end
			return
		end
		for _, p in ipairs(puffs) do
			local u = t / p.life
			if u >= 1 then
				p.im.ImageTransparency = 1
			else
				local dist = p.v0 / p.k * (1 - math.exp(-p.k * t))
				p.att.Position = p.dir * dist + Vector3.new(0, p.y0 + 0.5 * p.up * t * t, 0)
				local s = p.s0 + (p.s1 - p.s0) * (1 - (1 - u) ^ 2)
				p.bb.Size = UDim2.fromScale(s, s)
				local fade = u < 0.45 and 0 or ((u - 0.45) / 0.55) ^ 1.2
				local fin = math.min(1, t / 0.05)
				p.im.ImageTransparency = 1 - (1 - (p.a0 + (1 - p.a0) * fade)) * fin
				p.im.Rotation += p.rs * (1 / 60)
			end
		end
	end)
end
task.spawn(function()
	local ev = RS:WaitForChild("BellyFlopImpact", 30)
	if not ev or not ev:IsA("RemoteEvent") then return end
	ev.OnClientEvent:Connect(function(pos, radius, caster)
		if typeof(pos) ~= "Vector3" then return end
		radius = (type(radius) == "number" and radius > 0) and radius or 10
		pcall(smokeCloud, pos, caster, radius)
		if reduced() then return end
		local char = player.Character
		local root = char and char:FindFirstChild("HumanoidRootPart")
		local from = root and root.Position or (workspace.CurrentCamera and workspace.CurrentCamera.CFrame.Position)
		if not from then return end
		local reach = radius * 2.5
		local d = (from - pos).Magnitude
		if caster == player then d = 0 end
		if d > reach then return end
		shake(math.clamp(1 - d / reach, 0.3, 1) * 2.2)
	end)
end)

-- v350 (Tab, Oct 19 2026; the owner 6:18 PM: "to enemies it should also be visible the circle when the ability lands and it should be like
-- a laser red to show danger, the tank view doesn't need anything red"): the moment a Tank's aimed Belly Flop is accepted
-- (ReplicatedStorage.BellyFlopCast, fired by KitAbilityHandler with the server's landing point and timings), every OTHER player sees a
-- glowing laser-red danger circle the size of the knock zone flat on the ground where he will land: a pulsing neon red disc, a bright
-- red rim and a ring that closes in until the moment he hits. It vanishes at touchdown. The Tank himself never sees it (TankAim shows
-- him his white circle). Looks only; local parts under the camera.
local RED = Color3.fromRGB(255, 28, 28)
local dangerOf = {} -- [caster] = { parts }
local function clearDanger(caster)
	local d = dangerOf[caster]
	dangerOf[caster] = nil
	if d then for _, p in ipairs(d.parts) do if p.Parent then p:Destroy() end end if d.conn then d.conn:Disconnect() end end
end
local function dangerCircle(caster, g, radius, life, grounded)
	clearDanger(caster)
	local cam = workspace.CurrentCamera
	if not cam then return end
	local disc = Instance.new("Part")
	disc.Name = "SOPFlopDanger"
	disc.Anchored, disc.CanCollide, disc.CanTouch, disc.CanQuery, disc.CastShadow = true, false, false, false, false
	disc.Shape = Enum.PartType.Cylinder
	disc.Material = Enum.Material.Neon
	disc.Color = RED
	disc.Transparency = 0.55
	disc.Size = Vector3.new(0.1, radius * 2, radius * 2)
	disc.CFrame = CFrame.new(g + Vector3.new(0, 0.07, 0)) * CFrame.Angles(0, 0, math.rad(90))
	disc.Parent = cam
	local top = Instance.new("Part")
	top.Name = "SOPFlopDangerRim"
	top.Anchored, top.CanCollide, top.CanTouch, top.CanQuery, top.CastShadow = true, false, false, false, false
	top.Transparency = 1
	top.Size = Vector3.new(radius * 2, 0.05, radius * 2)
	top.CFrame = CFrame.new(g + Vector3.new(0, 0.14, 0))
	top.Parent = cam
	local sg = Instance.new("SurfaceGui")
	sg.Face = Enum.NormalId.Top
	sg.SizingMode = Enum.SurfaceGuiSizingMode.PixelsPerStud
	sg.PixelsPerStud = 14
	sg.LightInfluence = 0
	sg.Brightness = 2
	sg.Adornee = top
	sg.Parent = top
	local function ring(name, scale, thick, tr)
		local f = Instance.new("Frame")
		f.Name = name
		f.AnchorPoint = Vector2.new(0.5, 0.5)
		f.Position = UDim2.fromScale(0.5, 0.5)
		f.Size = UDim2.fromScale(scale, scale)
		f.BackgroundTransparency = 1
		f.Parent = sg
		local c = Instance.new("UICorner") c.CornerRadius = UDim.new(0.5, 0) c.Parent = f
		local s = Instance.new("UIStroke") s.Color = RED s.Thickness = thick s.Transparency = tr s.Parent = f
		return f, s
	end
	local _, rimS = ring("Rim", 1, 10, 0)
	local closing = ring("Closing", 1, 7, 0.15)
	local dot = Instance.new("Frame") -- the bullseye where his belly lands
	dot.AnchorPoint = Vector2.new(0.5, 0.5)
	dot.Position = UDim2.fromScale(0.5, 0.5)
	dot.Size = UDim2.fromScale(0.12, 0.12)
	dot.BackgroundColor3 = RED
	dot.BackgroundTransparency = 0.25
	dot.Parent = sg
	local dc = Instance.new("UICorner") dc.CornerRadius = UDim.new(0.5, 0) dc.Parent = dot
	if not grounded then disc.Transparency = 0.75 end
	local t0 = os.clock()
	local d = { parts = { disc, top } }
	dangerOf[caster] = d
	d.conn = RunService.RenderStepped:Connect(function()
		local t = os.clock() - t0
		if t >= life or not disc.Parent then clearDanger(caster) return end
		local pulse = 0.5 + 0.5 * math.sin(t * 14)
		disc.Transparency = (grounded and 0.5 or 0.72) + 0.22 * pulse
		rimS.Transparency = 0.25 * pulse
		local k = math.clamp(1 - t / life, 0.08, 1)
		closing.Size = UDim2.fromScale(k, k)
	end)
	game:GetService("Debris"):AddItem(disc, life + 1)
	game:GetService("Debris"):AddItem(top, life + 1)
end
task.spawn(function()
	local ev = RS:WaitForChild("BellyFlopCast", 30)
	if not ev or not ev:IsA("RemoteEvent") then return end
	ev.OnClientEvent:Connect(function(caster, _, land, _, windup, air, radius, ground)
		if caster == player or typeof(land) ~= "Vector3" then return end -- the Tank himself: nothing red
		local g = typeof(ground) == "Vector3" and ground or (land - Vector3.new(0, 3, 0))
		radius = (type(radius) == "number" and radius > 0) and radius or 10
		local life = math.clamp((type(windup) == "number" and windup or 0.35) + (type(air) == "number" and air or 1.6), 0.3, 4)
		pcall(dangerCircle, caster, g, radius, life, typeof(ground) == "Vector3")
	end)
	local imp = RS:WaitForChild("BellyFlopImpact", 30)
	if imp and imp:IsA("RemoteEvent") then
		imp.OnClientEvent:Connect(function(_, _, caster) if caster ~= nil then clearDanger(caster) end end)
	end
	Players.PlayerRemoving:Connect(clearDanger)
end)
````

## s0433-part-1

Path: `StarterPlayer/StarterPlayerScripts/BlessingSignatureFX.client.lua`

Class: LocalScript. Source line 1; part 1 of 1. Full script SHA-256: `3c7f5f0082f17e69feaaf7fb9e9116288f6c7daba552f7d96a8291915b578d75`.

````lua
-- BlessingSignatureFX (Tab, SOP Test v512+, Oct 27 2026, step 4 of the overnight avatar run): extra signature VFX for the new
-- blessing avatars. LOOKS ONLY, client side: it listens to remotes/attributes the blessing servers ALREADY send to everyone and
-- draws local parts. It never fires a remote, never touches gameplay, damage or anyone's data. Every effect part is anchored,
-- non-colliding, non-queryable and removed by Debris; per-character connections are dropped when the character goes away.
-- Only characters wearing a new avatar (attribute BlessingAvatar on the KitRigs model) get these effects.
-- v512 Phantom (ghost afterimage + wisps). v513 Judas (spinning coin flick), Keyboard Warrior (keycap bursts on each smash),
-- Necromancer (summoning circle + soul wisps), Flash (lightning afterimages along the dash).
-- v514 Web Shooter (thwip strands), Builderman (hammer sparks + block pop), Phoenix (flame afterimage + embers), Seraph (take-off halo ring + feathers).
-- v515 Hot Potato (fire burst off the throwing hand), Berserker (rage aura pulses + fist-slam ring).
-- v516 Chronos (cyan clock rings off his palm at the freeze).
local Players = game:GetService("Players")
local TweenService = game:GetService("TweenService")
local Debris = game:GetService("Debris")
local Workspace = game:GetService("Workspace")
local RS = game:GetService("ReplicatedStorage")

local LIVE_CAP = 90 -- never more than this many effect parts alive on this client
local live = 0
local fxFolder = Instance.new("Folder")
fxFolder.Name = "BlessingSignatureFX_Local"
fxFolder.Parent = Workspace

local function track(p, life)
	live += 1
	Debris:AddItem(p, life)
	p.Destroying:Connect(function() live -= 1 end)
end
local function canSpawn(n)
	local me = Players.LocalPlayer
	return not (me and me:GetAttribute("DisableVisualEffects") == true) and live + (n or 1) <= LIVE_CAP
end
local function tween(p, t, props, style, dir)
	TweenService:Create(p, TweenInfo.new(t, style or Enum.EasingStyle.Quad, dir or Enum.EasingDirection.Out), props):Play()
end
local function fxPart(props, life)
	local p = Instance.new("Part")
	p.Anchored = true p.CanCollide = false p.CanQuery = false p.CanTouch = false p.CastShadow = false
	p.Material = Enum.Material.Neon
	p.TopSurface = Enum.SurfaceType.Smooth p.BottomSurface = Enum.SurfaceType.Smooth
	for k, v in pairs(props) do p[k] = v end
	p.Parent = fxFolder
	track(p, life or 1)
	return p
end
local function alive(char)
	local h = char and char.Parent and char:FindFirstChildOfClass("Humanoid")
	return h and h.Health > 0
end
local function isAvatar(char, kit) return char ~= nil and char.Parent ~= nil and char:GetAttribute("BlessingAvatar") == kit end

-- a glowing see-through copy of the avatar's skin meshes at their current pose (no scripts, no welds, nothing physical)
local function afterimage(char, color, life, rise, startT)
	local parts = {}
	for _, d in ipairs(char:GetChildren()) do
		if d:IsA("MeshPart") and string.sub(d.Name, 1, 5) == "Skin_" then table.insert(parts, d) end
	end
	if #parts == 0 or not canSpawn(#parts) then return end
	for _, src in ipairs(parts) do
		local ok, g = pcall(function() return src:Clone() end)
		if ok and g then
			for _, c in ipairs(g:GetChildren()) do c:Destroy() end
			g.Anchored = true g.CanCollide = false g.CanQuery = false g.CanTouch = false g.CastShadow = false g.Massless = true
			g.Material = Enum.Material.Neon
			g.Color = color
			pcall(function() g.TextureID = "" end)
			g.Transparency = startT or 0.55
			g.Name = "Afterimage"
			g.CFrame = src.CFrame
			g.Parent = fxFolder
			track(g, life + 0.1)
			tween(g, life, { CFrame = src.CFrame + Vector3.new(0, rise, 0), Transparency = 1 })
		end
	end
end
local function wispBurst(at, color, count, up)
	if not canSpawn(count) then return end
	for i = 1, count do
		local a = (i / count) * math.pi * 2
		local p = fxPart({ Name = "Wisp", Shape = Enum.PartType.Ball, Size = Vector3.new(0.45, 0.45, 0.45), Color = color, Transparency = 0.1,
			CFrame = CFrame.new(at + Vector3.new(math.cos(a) * 0.8, -1.2 + (i % 3) * 0.6, math.sin(a) * 0.8)) }, 1)
		local out = Vector3.new(math.cos(a + 0.9) * 3.2, (up or 2.2) + (i % 2), math.sin(a + 0.9) * 3.2)
		tween(p, 0.8, { CFrame = CFrame.new(at + out), Size = Vector3.new(0.1, 0.1, 0.1), Transparency = 1 })
	end
end
local function ring(at, r0, r1, t, color, transp)
	if not canSpawn(1) then return end
	local p = fxPart({ Name = "Ring", Shape = Enum.PartType.Cylinder, Size = Vector3.new(0.12, r0 * 2, r0 * 2), Color = color,
		Transparency = transp or 0.2, CFrame = CFrame.new(at) * CFrame.Angles(0, 0, math.pi / 2) }, t + 0.1)
	tween(p, t, { Size = Vector3.new(0.05, r1 * 2, r1 * 2), Transparency = 1 })
end
local function feetOf(char)
	local root = char:FindFirstChild("HumanoidRootPart")
	return root and (root.Position - Vector3.new(0, 2.95, 0)) or nil
end
local function handOf(char, side)
	local arm = char:FindFirstChild(side == "L" and "Left Arm" or "Right Arm")
	return arm and (arm.CFrame * CFrame.new(0, -1.1, 0)) or nil
end

local VIOLET = Color3.fromRGB(168, 110, 255)
local PALE = Color3.fromRGB(225, 210, 255)
local SILVER = Color3.fromRGB(225, 228, 235)
local GOLD = Color3.fromRGB(255, 205, 80)
local NECRO = Color3.fromRGB(90, 255, 140)
local NECRO2 = Color3.fromRGB(150, 60, 220)
local VOLT = Color3.fromRGB(255, 225, 60)
local CYAN = Color3.fromRGB(110, 215, 255)

-- ===== Phantom (character attribute "Phased", set by PhantomServer) =====
local CHAR_HANDLERS = {}
CHAR_HANDLERS.Phantom = function(char, conns)
	local was = char:GetAttribute("Phased") == true
	table.insert(conns, char:GetAttributeChangedSignal("Phased"):Connect(function()
		local p = char:GetAttribute("Phased") == true
		local root = char:FindFirstChild("HumanoidRootPart")
		if p and not was then
			afterimage(char, VIOLET, 0.9, 1.6, 0.45)
			if root then wispBurst(root.Position, PALE, 8) end
		elseif was and not p and root then
			wispBurst(root.Position, VIOLET, 10)
		end
		was = p
	end))
end

-- ===== Judas: the coin he flicks as he melts into shadow (JudasEvent "cloak") =====
local function judasCoin(char)
	local h = handOf(char, "R")
	if not h or not canSpawn(2) then return end
	local start = h.Position
	local coin = fxPart({ Name = "JudasCoin", Shape = Enum.PartType.Cylinder, Size = Vector3.new(0.12, 0.7, 0.7), Color = SILVER,
		Material = Enum.Material.Metal, Reflectance = 0.35, CFrame = CFrame.new(start) }, 1.6)
	local glint = fxPart({ Name = "JudasGlint", Shape = Enum.PartType.Ball, Size = Vector3.new(0.9, 0.9, 0.9), Color = GOLD, Transparency = 0.55,
		CFrame = CFrame.new(start) }, 1.6)
	local t0 = os.clock()
	local conn
	conn = game:GetService("RunService").RenderStepped:Connect(function()
		local t = os.clock() - t0
		if t > 1.45 or not coin.Parent then if conn then conn:Disconnect() conn = nil end return end
		-- up 4.5 studs and back down, spinning edge over edge
		local y = 4.5 * math.sin(math.min(t / 1.2, 1) * math.pi)
		local cf = CFrame.new(start + Vector3.new(0, y, 0)) * CFrame.Angles(t * 22, 0, math.pi / 2)
		coin.CFrame = cf
		glint.CFrame = CFrame.new(cf.Position)
		glint.Transparency = 0.55 + 0.4 * math.abs(math.sin(t * 11))
		if t > 1.1 then coin.Transparency = (t - 1.1) / 0.35 glint.Transparency = 1 end
	end)
end

-- ===== Necromancer: summoning circle + soul wisps when a skeleton is raised (player attribute SkeletonCharges goes down) =====
local function necroCircle(char)
	local f = feetOf(char)
	if not f or not canSpawn(4) then return end
	local at = f + Vector3.new(0, 0.12, 0)
	local disc = fxPart({ Name = "NecroCircle", Shape = Enum.PartType.Cylinder, Size = Vector3.new(0.08, 1, 1), Color = NECRO, Transparency = 0.35,
		CFrame = CFrame.new(at) * CFrame.Angles(0, 0, math.pi / 2) }, 1.7)
	tween(disc, 0.35, { Size = Vector3.new(0.08, 9, 9) })
	task.delay(1.1, function() if disc.Parent then tween(disc, 0.5, { Transparency = 1 }) end end)
	local inner = fxPart({ Name = "NecroRing", Shape = Enum.PartType.Cylinder, Size = Vector3.new(0.1, 1, 1), Color = NECRO2, Transparency = 0.2,
		CFrame = CFrame.new(at + Vector3.new(0, 0.05, 0)) * CFrame.Angles(0, 0, math.pi / 2) }, 1.7)
	tween(inner, 0.45, { Size = Vector3.new(0.1, 6, 6) })
	task.delay(1.1, function() if inner.Parent then tween(inner, 0.5, { Transparency = 1 }) end end)
	-- the rune ticks around the rim, slowly turning
	local ticks = {}
	for i = 1, 8 do
		if not canSpawn(1) then break end
		local p = fxPart({ Name = "NecroRune", Size = Vector3.new(0.35, 0.1, 0.9), Color = NECRO, Transparency = 0.1, CFrame = CFrame.new(at) }, 1.7)
		table.insert(ticks, p)
	end
	local t0 = os.clock()
	local conn
	conn = game:GetService("RunService").RenderStepped:Connect(function()
		local t = os.clock() - t0
		if t > 1.6 then if conn then conn:Disconnect() conn = nil end return end
		local r = math.min(t / 0.35, 1) * 4.2
		for i, p in ipairs(ticks) do
			if p.Parent then
				local a = (i / #ticks) * math.pi * 2 + t * 1.6
				p.CFrame = CFrame.new(at + Vector3.new(math.cos(a) * r, 0.06, math.sin(a) * r)) * CFrame.Angles(0, -a, 0)
				if t > 1.1 then p.Transparency = 0.1 + (t - 1.1) / 0.5 end
			end
		end
	end)
	task.delay(0.8, function() if char.Parent then wispBurst(at + Vector3.new(0, 1.2, 0), NECRO, 10, 4) end end)
end

-- ===== Flash: lightning afterimages along the dash (FlashEvent "dash") =====
local function flashTrail(char)
	for i = 0, 3 do
		task.delay(i * 0.08, function()
			if char.Parent and alive(char) then afterimage(char, (i % 2 == 0) and VOLT or CYAN, 0.45, 0, 0.45) end
		end)
	end
end


-- ===== v514: Web Shooter, Builderman, Phoenix, Seraph =====
local WEBW = Color3.fromRGB(250, 250, 255)
local FLAME = Color3.fromRGB(255, 140, 40)
local EMBER = Color3.fromRGB(255, 70, 30)
local HOLY = Color3.fromRGB(255, 236, 165)

-- Web Shooter: a white "thwip" star of short strands out of the wrist as the web fires (WebShooterEvent "shoot")
local function webThwip(char, side)
	local h = handOf(char, side)
	if not h or not canSpawn(7) then return end
	local at = h.Position
	for i = 1, 6 do
		local a = (i / 6) * math.pi * 2
		local dir = (h.RightVector * math.cos(a) + h.LookVector * math.sin(a) - h.UpVector * 0.6).Unit
		local s = fxPart({ Name = "WebStrand", Size = Vector3.new(0.07, 0.07, 0.4), Color = WEBW, Transparency = 0.05,
			CFrame = CFrame.lookAt(at, at + dir) * CFrame.new(0, 0, -0.2) }, 0.4)
		tween(s, 0.3, { Size = Vector3.new(0.03, 0.03, 2.2), CFrame = CFrame.lookAt(at, at + dir) * CFrame.new(0, 0, -1.3), Transparency = 1 })
	end
	local star = fxPart({ Name = "WebStar", Shape = Enum.PartType.Ball, Size = Vector3.new(0.5, 0.5, 0.5), Color = WEBW, Transparency = 0.2, CFrame = CFrame.new(at) }, 0.3)
	tween(star, 0.2, { Size = Vector3.new(1.6, 1.6, 1.6), Transparency = 1 })
end

-- Builderman: gold sparks off the hammer hand + a block outline popping into place at each of his 3 strikes (BuildermanEvent "build")
local function bmStrike(char)
	local h = handOf(char, "R")
	local root = char:FindFirstChild("HumanoidRootPart")
	if not h or not root or not canSpawn(8) then return end
	local at = h.Position
	for i = 1, 6 do
		local d = Vector3.new(math.random() - 0.5, math.random() * 0.8 + 0.2, math.random() - 0.5).Unit * (1.5 + math.random() * 1.5)
		local s = fxPart({ Name = "BuildSpark", Shape = Enum.PartType.Ball, Size = Vector3.new(0.22, 0.22, 0.22), Color = GOLD, CFrame = CFrame.new(at) }, 0.45)
		tween(s, 0.4, { CFrame = CFrame.new(at + d), Size = Vector3.new(0.05, 0.05, 0.05), Transparency = 1 })
	end
	local bp = (root.CFrame * CFrame.new(0, -1.6, -3)).Position
	local blk = fxPart({ Name = "BuildBlock", Size = Vector3.new(2.6, 0.5, 2.6), Color = GOLD, Transparency = 0.45, CFrame = CFrame.new(bp + Vector3.new(0, 0.9, 0)) * root.CFrame.Rotation }, 0.6)
	tween(blk, 0.18, { CFrame = CFrame.new(bp) * root.CFrame.Rotation }, Enum.EasingStyle.Back, Enum.EasingDirection.In)
	task.delay(0.2, function() if blk.Parent then tween(blk, 0.35, { Transparency = 1, Size = Vector3.new(3.1, 0.3, 3.1) }) end end)
end

-- Phoenix: a flame afterimage + ember burst at the wing flare (PhoenixEvent "cast" at 2.3x, "rebirth" at 1x)
local function pxFlare(char)
	local root = char:FindFirstChild("HumanoidRootPart")
	if not root or not alive(char) then return end
	afterimage(char, FLAME, 0.6, 1.2, 0.4)
	wispBurst(root.Position, EMBER, 12, 3)
	ring(root.Position - Vector3.new(0, 2.8, 0), 1, 6, 0.4, FLAME, 0.2)
end

-- Seraph: golden ring + halo flash + a few falling feathers as she takes off (character attribute "Flying")
CHAR_HANDLERS.Seraph = function(char, conns)
	local was = char:GetAttribute("Flying") == true
	table.insert(conns, char:GetAttributeChangedSignal("Flying"):Connect(function()
		local f = char:GetAttribute("Flying") == true
		if f and not was then
			task.delay(0.28, function()
				local root = char:FindFirstChild("HumanoidRootPart")
				local head = char:FindFirstChild("Head")
				if not root or not alive(char) then return end
				ring(root.Position - Vector3.new(0, 2.9, 0), 1, 8, 0.6, HOLY, 0.15)
				if head then ring(head.Position + Vector3.new(0, 1.2, 0), 0.6, 2.6, 0.45, HOLY, 0.05) end
				for i = 1, 6 do
					if not canSpawn(1) then break end
					local p0 = root.Position + Vector3.new((math.random() - 0.5) * 4, 1 + math.random(), (math.random() - 0.5) * 4)
					local fe = fxPart({ Name = "Feather", Size = Vector3.new(0.12, 0.05, 0.6), Color = Color3.fromRGB(255, 252, 240), Material = Enum.Material.SmoothPlastic,
						CFrame = CFrame.new(p0) * CFrame.Angles(math.random() * 6, math.random() * 6, 0) }, 1.6)
					tween(fe, 1.5, { CFrame = CFrame.new(p0 - Vector3.new(0, 3.5, 0)) * CFrame.Angles(math.random() * 9, math.random() * 9, 0), Transparency = 1 }, Enum.EasingStyle.Sine)
				end
			end)
		end
		was = f
	end))
end


-- ===== v515: Hot Potato, Berserker =====
local CRIMSON = Color3.fromRGB(200, 20, 40)
-- Hot Potato: a burst of fire off his throwing hand when the bomb leaves it (character attribute HPBombUntil clears on a throw)
-- v517: Hot Potato's signature is now a 3x self-bonk (1.93 s); hits at 0.37 / 0.73 / 1.17 s (fire burst on the 3rd)
local HP_SIG_ID = "134109620723223"
local HP_SIG_HITS = { 0.3667, 0.7333, 1.1667 }
local function hpSigTrack(char)
	local hum = char:FindFirstChildOfClass("Humanoid")
	local an = hum and hum:FindFirstChildOfClass("Animator")
	if not an then return nil end
	for _, t in ipairs(an:GetPlayingAnimationTracks()) do
		local a = t.Animation
		if a and string.find(a.AnimationId, HP_SIG_ID, 1, true) then return t end
	end
	return nil
end
CHAR_HANDLERS["Hot Potato"] = function(char, conns)
	local had = char:GetAttribute("HPBombUntil") ~= nil
	local blastedAt = 0
	table.insert(conns, char:GetAttributeChangedSignal("HPBlastedAt"):Connect(function() blastedAt = os.clock() end))
	table.insert(conns, char:GetAttributeChangedSignal("HPBombUntil"):Connect(function()
		local has = char:GetAttribute("HPBombUntil") ~= nil
		if had and not has and os.clock() - blastedAt > 0.4 and alive(char) then
			-- v517: on his own avatar the throw plays the 3x self-bonk signature; the small puffs land on hits 1-2 and the fire
			-- burst on the 3rd hit (1.1667 s into the clip), timed off the playing track. No signature track (a touch pass,
			-- anyone else) -> the old burst off his hand right away.
			task.spawn(function()
				local tr
				for _ = 1, 8 do tr = hpSigTrack(char) if tr then break end task.wait(0.05) end
				if tr then
					local t0 = os.clock() - (tr.TimePosition or 0)
					for i, at in ipairs(HP_SIG_HITS) do
						task.delay(math.max(0, at - (os.clock() - t0)), function()
							if not alive(char) then return end
							local hd = char:FindFirstChild("Head")
							if not hd then return end
							local p = hd.Position + Vector3.new(0, 1.0, 0)
							if i == #HP_SIG_HITS then
								wispBurst(p, FLAME, 10, 2.5)
								ring(hd.Position + Vector3.new(0, 0.6, 0), 0.4, 3, 0.3, EMBER, 0.1)
							else
								wispBurst(p, EMBER, 4, 1.2)
							end
						end)
					end
				else
					local h = handOf(char, "R")
					if h and alive(char) then
						wispBurst(h.Position + Vector3.new(0, 1.2, 0), FLAME, 10, 2.5)
						ring(h.Position, 0.4, 3, 0.3, EMBER, 0.1)
					end
				end
			end)
		end
		had = has
	end))
end
-- Berserker: a crimson rage aura pulsing off his body through the roar, then an ember burst at his feet (BerserkerRage set; v527)
CHAR_HANDLERS.Berserker = function(char, conns)
	local was = char:GetAttribute("BerserkerRage") ~= nil
	table.insert(conns, char:GetAttributeChangedSignal("BerserkerRage"):Connect(function()
		local on = char:GetAttribute("BerserkerRage") ~= nil
		if on and not was then
			for i, t in ipairs({ 0.38, 0.6, 0.82 }) do
				task.delay(t, function() if alive(char) then afterimage(char, (i == 2) and EMBER or CRIMSON, 0.45, 0.3, 0.5) end end)
			end
			-- v527: the leap + slam are gone (Rage is now a 10 s buff); a last ember burst at his feet as the rage kicks in
			task.delay(0.36, function()
				local f = feetOf(char)
				if f and alive(char) then
					wispBurst(f + Vector3.new(0, 1.2, 0), EMBER, 8, 1.5)
				end
			end)
		end
		was = on
	end))
end


-- ===== v516: Chronos — cyan clock rings off his raised palm at the freeze (character attribute StasisCast) =====
local ICE = Color3.fromRGB(120, 230, 255)
CHAR_HANDLERS.Chronos = function(char, conns)
	local was = char:GetAttribute("StasisCast") ~= nil
	table.insert(conns, char:GetAttributeChangedSignal("StasisCast"):Connect(function()
		local on = char:GetAttribute("StasisCast") ~= nil
		if on and not was then
			task.delay(0.78, function()
				if not alive(char) or char:GetAttribute("StasisCast") == nil then return end
				local h = handOf(char, "R")
				if not h then return end
				local root = char:FindFirstChild("HumanoidRootPart")
				local fwd = root and root.CFrame.LookVector or Vector3.new(0, 0, -1)
				for i = 0, 2 do
					task.delay(i * 0.12, function()
						if not canSpawn(1) then return end
						local at = h.Position + fwd * 0.6
						local p = fxPart({ Name = "ClockRing", Shape = Enum.PartType.Cylinder, Size = Vector3.new(0.08, 0.8, 0.8), Color = ICE, Transparency = 0.15,
							CFrame = CFrame.lookAt(at, at + fwd) * CFrame.Angles(0, math.pi / 2, 0) }, 0.7)
						tween(p, 0.6, { Size = Vector3.new(0.04, 4.5, 4.5), Transparency = 1 })
					end)
				end
				wispBurst(h.Position, ICE, 8, 1.5)
			end)
		end
		was = on
	end))
end

-- ===== wiring =====
local function hook(char)
	if not char then return end
	local kit = char:GetAttribute("BlessingAvatar")
	local h = kit and CHAR_HANDLERS[kit]
	if not h then return end
	local conns = {}
	local function drop()
		for _, c in ipairs(conns) do pcall(function() c:Disconnect() end) end
		table.clear(conns)
	end
	local ok, err = pcall(h, char, conns)
	if not ok then warn("[BlessingSignatureFX] " .. tostring(err)) end
	table.insert(conns, char.AncestryChanged:Connect(function(_, parent) if parent == nil then drop() end end))
end
local function watch(plr)
	if plr.Character then task.spawn(hook, plr.Character) end
	plr.CharacterAdded:Connect(hook)
	local last = plr:GetAttribute("SkeletonCharges")
	plr:GetAttributeChangedSignal("SkeletonCharges"):Connect(function()
		local v = plr:GetAttribute("SkeletonCharges")
		if typeof(v) == "number" and typeof(last) == "number" and v == last - 1 then
			local c = plr.Character
			if isAvatar(c, "Necromancer") then local ok, e = pcall(necroCircle, c) if not ok then warn("[BlessingSignatureFX] " .. tostring(e)) end end
		end
		last = v
	end)
end
for _, plr in ipairs(Players:GetPlayers()) do watch(plr) end
Players.PlayerAdded:Connect(watch)

local function listen(remoteName, fn)
	task.spawn(function()
		local r = RS:WaitForChild(remoteName, 60)
		if r and r:IsA("RemoteEvent") then
			r.OnClientEvent:Connect(function(...)
				local ok, e = pcall(fn, ...)
				if not ok then warn("[BlessingSignatureFX] " .. remoteName .. ": " .. tostring(e)) end
			end)
		end
	end)
end
local function charIfAvatar(plr, kit)
	if typeof(plr) ~= "Instance" or not plr:IsA("Player") then return nil end
	local c = plr.Character
	return isAvatar(c, kit) and c or nil
end
listen("JudasEvent", function(what, plr)
	if what ~= "cloak" then return end
	local c = charIfAvatar(plr, "Judas")
	if c then task.delay(0.22, function() if c.Parent then judasCoin(c) end end) end
end)
listen("FlashEvent", function(what, plr)
	if what ~= "dash" then return end
	local c = charIfAvatar(plr, "Flash")
	if c then flashTrail(c) end
end)

listen("WebShooterEvent", function(what, plr)
	if what ~= "shoot" then return end
	local c = charIfAvatar(plr, "Web Shooter")
	if c then task.delay(0.12, function() if c.Parent then webThwip(c, "R") end end) end
end)
listen("BuildermanEvent", function(what, plr)
	if what ~= "build" then return end
	local c = charIfAvatar(plr, "Builderman")
	if not c then return end
	for _, t in ipairs({ 0.48, 0.98, 1.5 }) do task.delay(t, function() if c.Parent then bmStrike(c) end end) end
end)
listen("PhoenixEvent", function(what, plr)
	if what ~= "cast" and what ~= "rebirth" then return end
	local c = charIfAvatar(plr, "Phoenix")
	if c then task.delay(what == "cast" and 0.3 or 0.8, function() if c.Parent then pxFlare(c) end end) end
end)
````

## s0434-part-1

Path: `StarterPlayer/StarterPlayerScripts/BotChatClient.client.lua`

Class: LocalScript. Source line 1; part 1 of 1. Full script SHA-256: `58ad1c03f3af79318526dc2d3b62cc64338a1fa2b5da59f5f88fb05a41a2f3da`.

````lua
-- BotChatClient (Tab, v64, Oct 10 2026): shows a bot's chat line like a player's — "Name: message" in the chat
-- window with the classic name colour, and a bubble over its head.
local RS = game:GetService("ReplicatedStorage")
local TextChatService = game:GetService("TextChatService")
local remote = RS:WaitForChild("BotChatMessage", 60)
if not remote then return end

-- Roblox's classic name-colour pick (the same palette the default chat uses for player names)
local NAME_COLORS = {
	Color3.new(253 / 255, 41 / 255, 67 / 255), Color3.new(1 / 255, 162 / 255, 255 / 255), Color3.new(2 / 255, 184 / 255, 87 / 255),
	BrickColor.new("Bright violet").Color, BrickColor.new("Bright orange").Color, BrickColor.new("Bright yellow").Color,
	BrickColor.new("Light reddish violet").Color, BrickColor.new("Brick yellow").Color,
}
local function nameValue(name)
	local value = 0
	for i = 1, #name do
		local c = string.byte(name, i)
		local rev = #name - i + 1
		if #name % 2 == 1 then rev -= 1 end
		if rev % 4 >= 2 then c = -c end
		value += c
	end
	return value
end
local function esc(s) return (s:gsub("&", "&amp;"):gsub("<", "&lt;"):gsub(">", "&gt;")) end

local me = game:GetService("Players").LocalPlayer
remote.OnClientEvent:Connect(function(head, user, display, text)
	if type(text) ~= "string" or type(display) ~= "string" then return end
	if me and me:GetAttribute("ShowBotChat") == false then return end -- v96x (GUI helper): Settings > Bot Chat off (line + bubble)
	local col = NAME_COLORS[(nameValue(user or display) % #NAME_COLORS) + 1]
	local line = string.format('<font color="#%s">%s:</font> <font color="#FFFFFF">%s</font>', col:ToHex(), esc(display), esc(text))
	pcall(function()
		local channels = TextChatService:FindFirstChild("TextChannels")
		local general = channels and channels:FindFirstChild("RBXGeneral")
		if general then general:DisplaySystemMessage(line) end
	end)
	if typeof(head) == "Instance" and head.Parent then
		pcall(function() TextChatService:DisplayBubble(head, text) end)
	end
end)
````

## s0435-part-1

Path: `StarterPlayer/StarterPlayerScripts/BuildermanClient.client.lua`

Class: LocalScript. Source line 1; part 1 of 1. Full script SHA-256: `43003057ef1d48981bd9b92171068707a1dc55fcbcefcb903d6eabceaf65a0d7`.

````lua
-- BuildermanClient (Tab, SOP Test, Oct 23 2026): Builderman's own side of "Bridge Builder" (BuildermanServer): sends where his camera
-- looks while he is Builderman in a round (the bridge goes to the pillar he's looking at). Looks only.
local Players = game:GetService("Players")
local RS = game:GetService("ReplicatedStorage")
local UIS = game:GetService("UserInputService")
local RunService = game:GetService("RunService")
local player = Players.LocalPlayer
local ev = RS:WaitForChild("BuildermanEvent", 30)
if not ev then return end
local aimSenderActive = true
script.Destroying:Connect(function() aimSenderActive = false end)
local function mine() return aimSenderActive and player:GetAttribute("CurrentKit") == "Builderman" and player:GetAttribute("InRound") == true end
local function sendAim() local cam = workspace.CurrentCamera if cam then pcall(function() ev:FireServer("aim", cam.CFrame.LookVector) end) end end
task.spawn(function()
	local last, lastSentAt = nil, -math.huge
	while true do
		task.wait(0.12)
		if not aimSenderActive then return end
		if mine() then
			local cam = workspace.CurrentCamera
			local v = cam and cam.CFrame.LookVector
			if v and (not last or (v - last).Magnitude > 0.02 or os.clock() - lastSentAt >= 0.3) then last = v lastSentAt = os.clock() sendAim() end
		else last = nil end
	end
end)
UIS.InputBegan:Connect(function(io)
	if not mine() then return end
	if io.KeyCode == Enum.KeyCode.Q or io.KeyCode == Enum.KeyCode.ButtonY or io.UserInputType == Enum.UserInputType.Touch then sendAim() end
end)

-- task 1bcaddee: a small camera kick on his own hammer blows
local function __sopMotionOff() -- v97x (Tab bug hunt, Nov 10): Settings > Camera Shake off / Reduced Motion = no camera shake or FOV kick here
	local p = game:GetService("Players").LocalPlayer
	return p ~= nil and (p:GetAttribute("ReducedMotion") == true or p:GetAttribute("CameraShake") == false)
end
local function shake(mag, dur)
	if __sopMotionOff() then return end
	local t0 = os.clock()
	local name = "BuildShake" .. tostring(t0)
	RunService:BindToRenderStep(name, Enum.RenderPriority.Camera.Value + 3, function()
		local u = (os.clock() - t0) / dur
		if u >= 1 then RunService:UnbindFromRenderStep(name) return end
		local m = mag * (1 - u) ^ 2
		local cam = workspace.CurrentCamera
		if cam then cam.CFrame = cam.CFrame * CFrame.Angles(math.rad((math.random() - 0.5) * m), math.rad((math.random() - 0.5) * m), 0) end
	end)
end
ev.OnClientEvent:Connect(function(what, who)
	if what == "build" and who == player then
		shake(0.9, 0.15)
		task.delay(0.24, function() shake(0.9, 0.15) end)
	end
end)
````

## s0436-part-1

Path: `StarterPlayer/StarterPlayerScripts/CenterPopupV2.client.lua`

Class: LocalScript. Source line 1; part 1 of 1. Full script SHA-256: `9be0fcdf4368c1a0e981cd81faad8f59a7bd09f1f9a9b9c51e3798b95ab0219f`.

````lua
-- CenterPopupV2 (Tab, gui2 lane round 2, Oct 14 2026): FULL redesign of the round's centre popups.
-- Look: 3 / 2 / 1 / GO! are a chunky white badge with a gold (lime for GO!) gradient disc, a huge number and spinning rays.
-- FIGHT!, SUDDEN DEATH!, WATER IS RISING!, ELIMINATED! (and any other word) are a folded ribbon: a gradient card with ink
-- outline and hard drop, darker folded tails at both ends, our icon at each end (burst / skull / water / splash) and the
-- word in big Fredoka. FIGHT! has a red comic burst spinning behind it. Your placing ("#4 OF 12") sits in a white chip under it.
-- Signature: STAMP SLAM - every popup slams in (0.2 -> 1.15 -> 1 with a -6 deg tilt settling), a coloured ring blasts
-- out and the popup does a short 3-hit shake; it leaves by puffing up and vanishing.
-- How it hooks in (look-only): RoundUILocalScript is NOT edited. It still decides WHEN and WHAT (its CenterPopup frame
-- keeps its timing); this script keeps that frame's children invisible and mirrors its word / placing / visibility into
-- its own PlayerGui.CenterPopupGUI (ResetOnSpawn false). A popup carried over RoundUI's respawn rebuild is not re-slammed.
-- No remotes, no DataStore code. Custom icons only (night/ICON-IDS.json + SopUI art), FredokaOne only.
-- v395 (Tab, Oct 22; real-client playtest: the round countdown showed "2" for 3 s, never "3" or "1"): the 3 / 2 / 1 / GO! badge is
-- now driven straight from the server's "Countdown" messages (one second apart), each shown for 0.85 s, instead of mirrored
-- through RoundUI's popup frame (which is rebuilt when your body is swapped at round start and could miss / hold a number).
-- RoundUI's own count words are ignored by the mirror; every other popup is mirrored exactly as before.
-- ROLLBACK: disable/delete StarterPlayer.StarterPlayerScripts.CenterPopupV2 (RoundUI's own popup shows again on the next build).
local Players = game:GetService("Players")
local RS = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")

local K = require(RS:WaitForChild("SopUI"))
local DP = require(RS:WaitForChild("DeviceProfile"))
local player = Players.LocalPlayer
local pg = player:WaitForChild("PlayerGui")
local ART = K.Art
local hex, WHITE, NAVY = K.hex, K.WHITE, K.NAVY
local otext, frame, corner, stroke, img, new, ptext = K.otext, K.frame, K.corner, K.stroke, K.img, K.new, K.ptext
local ICON = {
	hud_skull = "rbxassetid://84972506199296",
	hud_water = "rbxassetid://129695365434330",
	hud_splash = "rbxassetid://112071342623441",
	fx_burst = "rbxassetid://122297289894991",
	fx_ring = "rbxassetid://96543115647296",
	fx_star4 = "rbxassetid://99065666106233",
	hud_timer = "rbxassetid://80031726661097",
	hud_alive = "rbxassetid://112165457602369", -- v251 FINAL 3 / FINAL 2 callouts (night/ICON-IDS.json)
	hud_trophy = "rbxassetid://125136464314563",
}
local function bugfixNov11() local v = game:GetService("ReplicatedStorage"):FindFirstChild("BugfixNov11") return v ~= nil and v:IsA("BoolValue") and v.Value == true end -- Nov 11 bugfix switch (false = v1041)
-- v(Nov 11 bugfix 4): no skull art anywhere on the ribbon. With BugfixNov11 on, SUDDEN DEATH! (and the ribbon's starting
-- picture) use the game's own water icon (already used by WATER IS RISING!): the water is what kills in sudden death. Off: skulls.
local function noSkull(id) if id == ICON.hud_skull and bugfixNov11() then return ICON.hud_water end return id end
local function tween(o, t, props, style, dir)
	local tw = TweenService:Create(o, TweenInfo.new(t, style or Enum.EasingStyle.Quad, dir or Enum.EasingDirection.Out), props)
	tw:Play()
	return tw
end

local old = pg:FindFirstChild("CenterPopupGUI")
if old then old:Destroy() end
local gui = new("ScreenGui", { Name = "CenterPopupGUI", ResetOnSpawn = false, IgnoreGuiInset = true, DisplayOrder = 51,
	ZIndexBehavior = Enum.ZIndexBehavior.Sibling })
gui.Parent = pg

local BW, BH = 600, 200
local root = frame(gui, { Name = "Popup", AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.38), Size = UDim2.fromOffset(BW, BH),
	ZIndex = 40, Visible = false })
local hudScale = new("UIScale", { Name = "HudScale", Scale = 1 }, root)
local inner = frame(root, { Name = "Inner", AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.fromScale(1, 1), ZIndex = 40 })
local popScale = new("UIScale", { Name = "PopScale", Scale = 1 }, inner)
local okHP_, HP_ = pcall(function() return require(game:GetService("ReplicatedStorage"):WaitForChild("HudPlan", 10)) end)
local function gfx() return okHP_ and HP_ ~= nil and HP_.on() end -- GuiFixNov11b (task e3b33d95): the HUD screen plan (ReplicatedStorage.HudPlan)
local function fitHud()
	local s = DP.HudScale or 1
	-- GuiFixNov11b (real client, phone sizes: the 3-2-1 badge / FIGHT! ribbon covered the round intro chip, the stats pill
	-- and the sprint button): on phones the pop-ups are drawn at 0.58 and centred lower (45 % down), under the
	-- top-centre banner lane, so the badge and the chips above it no longer cross
	if gfx() and DP.IsPhone then
		s = math.min(s, 0.58)
		root.Position = UDim2.fromScale(0.5, 0.45)
	elseif gfx() then
		root.Position = UDim2.fromScale(0.5, 0.38)
	end
	local cam = workspace.CurrentCamera
	if cam then
		local vp = cam.ViewportSize
		if vp.X > 0 then s = math.min(s, (vp.X - 24) / (BW + 40)) end
	end
	hudScale.Scale = s
end
fitHud()
pcall(function() workspace.CurrentCamera:GetPropertyChangedSignal("ViewportSize"):Connect(fitHud) end)

-- blast ring (signature)
local ring = img(inner, ICON.fx_ring, { Name = "SlamRing", AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.fromOffset(60, 60),
	ImageTransparency = 1, ZIndex = 40 })
local rays = img(inner, ART.rays_card, { Name = "Rays", AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.fromOffset(400, 400),
	ImageTransparency = 0.35, ScaleType = Enum.ScaleType.Stretch, ZIndex = 41, Visible = false })
local burst = img(inner, ICON.fx_burst, { Name = "Burst", AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.fromOffset(300, 300),
	ImageColor3 = hex("F2423C"), ZIndex = 41, Visible = false })

-- ===== count badge (3 / 2 / 1 / GO!) =====
local CB = 186
local count = frame(inner, { Name = "CountBadge", AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.fromOffset(CB, CB), ZIndex = 42, Visible = false })
local cDrop = frame(count, { Name = "Drop", AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.new(0.5, 0, 0.5, 6), Size = UDim2.fromScale(1, 1),
	BackgroundColor3 = hex("0A0A19"), BackgroundTransparency = 0.5, ZIndex = 42 })
corner(cDrop, CB / 2)
local cOuter = frame(count, { Name = "Outer", AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.fromScale(1, 1), BackgroundColor3 = WHITE, ZIndex = 43 })
corner(cOuter, CB / 2) stroke(cOuter, 5)
local cDisc = frame(cOuter, { Name = "Disc", AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.fromOffset(CB - 22, CB - 22), BackgroundColor3 = WHITE, ZIndex = 44 })
corner(cDisc, (CB - 22) / 2) stroke(cDisc, 4)
local cGrad = new("UIGradient", { Rotation = 90, Color = K.seq(K.cols3("gold"), { 0, 0.55, 1 }) }, cDisc)
K.gloss(cDisc, CB - 22, (CB - 22) / 2, 45)
local _, setCount, cDropT = otext(cDisc, { name = "CountText", text = "3", x = 0, y = -4, w = CB - 22, h = CB - 22, size = 110, sw = 12, sh = 5, z = 47 })
local countL = cDisc:FindFirstChild("CountText")

-- ===== folded ribbon =====
local RW, RH = 520, 96
local ribbon = frame(inner, { Name = "Ribbon", AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.new(0.5, 0, 0.5, -14), Size = UDim2.fromOffset(RW, RH), ZIndex = 42, Visible = false })
local tails = {}
for _, side in ipairs({ -1, 1 }) do
	local tail = frame(ribbon, { Name = side < 0 and "TailL" or "TailR", AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.new(0.5, side * (RW / 2 + 6), 0.5, 16),
		Size = UDim2.fromOffset(90, RH - 18), Rotation = side * -8, BackgroundColor3 = WHITE, ZIndex = 42 })
	corner(tail, 14) stroke(tail, 4)
	local tg = new("UIGradient", { Rotation = 90, Color = K.seq(K.cols3("red"), { 0, 0.55, 1 }) }, tail)
	local shadeF = frame(tail, { Name = "FoldShade", Size = UDim2.fromScale(1, 1), BackgroundColor3 = hex("000000"), BackgroundTransparency = 0.72, ZIndex = 43 })
	corner(shadeF, 14)
	table.insert(tails, tg)
end
local rDrop = frame(ribbon, { Name = "Drop", Position = UDim2.fromOffset(0, 6), Size = UDim2.fromScale(1, 1), BackgroundColor3 = hex("0A0A19"), BackgroundTransparency = 0.5, ZIndex = 44 })
corner(rDrop, 22)
local rFace = frame(ribbon, { Name = "Face", Size = UDim2.fromScale(1, 1), BackgroundColor3 = WHITE, ZIndex = 45, ClipsDescendants = true })
corner(rFace, 22) stroke(rFace, 5)
local rGrad = new("UIGradient", { Rotation = 90, Color = K.seq(K.cols3("red"), { 0, 0.55, 1 }) }, rFace)
K.gloss(rFace, RH, 22, 46)
K.shade(rFace, RH, 22, 46, 6, 0.14)
local shineF = frame(rFace, { Name = "Shine", Size = UDim2.fromScale(1, 1), BackgroundColor3 = WHITE, ZIndex = 47 })
local shineG = new("UIGradient", { Rotation = 20, Offset = Vector2.new(-1.4, 0), Transparency = NumberSequence.new({
	NumberSequenceKeypoint.new(0, 1), NumberSequenceKeypoint.new(0.40, 0.9), NumberSequenceKeypoint.new(0.50, 0.4),
	NumberSequenceKeypoint.new(0.60, 0.9), NumberSequenceKeypoint.new(1, 1) }) }, shineF)
local icons = {}
for _, side in ipairs({ -1, 1 }) do
	local w = K.shadowedImg(ribbon, noSkull(ICON.hud_skull), (side < 0) and -38 or (RW - 62), math.floor((RH - 100) / 2), 100, 100, 50, 4, 0.55, side < 0 and "IconL" or "IconR")
	w.Rotation = side * 10
	table.insert(icons, w)
end
local _, setWord = otext(rFace, { name = "WordText", text = "", x = 60, y = -2, w = RW - 120, h = RH, size = 58, sw = 12, sh = 5, z = 50 })
local wordL = rFace:FindFirstChild("WordText")
local wordDrop = rFace:FindFirstChild("WordTextDrop")
-- placing chip
local chip = frame(inner, { Name = "SubChip", AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.new(0.5, 0, 0.5, RH / 2 + 2), Size = UDim2.fromOffset(240, 46),
	BackgroundColor3 = WHITE, ZIndex = 52, Visible = false })
corner(chip, 14) stroke(chip, 4)
local chipDrop = frame(inner, { Name = "SubChipDrop", AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.new(0.5, 0, 0.5, RH / 2 + 5), Size = UDim2.fromOffset(240, 46),
	BackgroundColor3 = hex("0A0A19"), BackgroundTransparency = 0.6, ZIndex = 51, Visible = false })
corner(chipDrop, 14)
chip:GetPropertyChangedSignal("Visible"):Connect(function() chipDrop.Visible = chip.Visible end)
chip:GetPropertyChangedSignal("Size"):Connect(function() chipDrop.Size = chip.Size end)
local chipT = ptext(chip, { name = "SubText", text = "", x = 0, y = 0, w = 240, h = 46, size = 28, color = NAVY, z = 53 })

-- ===== kinds =====
local KINDS = {
	["FIGHT!"] = { pal = "red", icon = ICON.fx_burst, burst = true, ring = "F2423C" },
	["SUDDEN DEATH!"] = { pal = "red", icon = ICON.hud_skull, ring = "C8172E" },
	["WATER IS RISING!"] = { pal = "blue", icon = ICON.hud_water, ring = "4FAAF8" },
	["ELIMINATED!"] = { pal = "red", icon = ICON.hud_splash, ring = "F2423C" },
	["FINAL 3!"] = { pal = "orange", icon = ICON.hud_alive, ring = "FF9A2E" }, -- v251
	["FINAL 2!"] = { pal = "purple", icon = ICON.hud_trophy, burst = true, burstCol = "FFD43B", ring = "A95CF5" }, -- v251
}
local function sopPolishOn() -- Nov 10 polish (task 53686cfc): ReplicatedStorage BoolValue "NewPlayerPolish"; missing or true = on, false = as before
	local v = RS:FindFirstChild("NewPlayerPolish")
	return not (v and v:IsA("BoolValue") and v.Value == false)
end
-- Nov 10 polish (task 53686cfc, after the journey QA): GO! was a lime-green disc (the owner: no lime green). It is now the same gold
-- set as 3 / 2 / 1 (same top + bottom stops), with the game's gold #F5B73B in the middle and as its ring. Same white number, ink outline.
local GO_GOLD = { "FFD43B", "F5B73B", "FF8A0A" }
local function kindOf(word)
	if word == "3" or word == "2" or word == "1" then return "count", { pal = "gold", ring = "FFD43B" } end
	if word == "GO!" and sopPolishOn() then return "count", { pal = GO_GOLD, ring = "F5B73B" } end
	if word == "GO!" then return "count", { pal = "lime", ring = "8EE83A" } end
	return "ribbon", KINDS[word] or { pal = "gold", icon = ICON.hud_timer, ring = "FFAE1F" }
end

-- ===== show / hide =====
local seq, shownWord, loopConn = 0, nil, nil
local function stopLoop() if loopConn then loopConn:Disconnect() loopConn = nil end end
local function startLoop(withShake)
	stopLoop()
	if K.reduced() then return end
	local t0 = os.clock()
	loopConn = RunService.RenderStepped:Connect(function()
		local t = os.clock() - t0
		if rays.Visible then rays.Rotation = (t * 40) % 360 end
		if burst.Visible then burst.Rotation = (t * 25) % 360 end
		shineG.Offset = Vector2.new(-1.4 + ((t * 1.6) % 3.2), 0)
		if withShake and t < 0.3 then
			local a = (1 - t / 0.3) * 7
			inner.Position = UDim2.new(0.5, math.sin(t * 70) * a, 0.5, math.cos(t * 55) * a * 0.4)
		else
			inner.Position = UDim2.fromScale(0.5, 0.5)
		end
		for i, w in ipairs(icons) do w.Rotation = (i == 1 and -10 or 10) + math.sin(t * 4 + i) * 6 end
	end)
end

local function show(word, sub, subCol, carried)
	word = tostring(word or "")
	if word == "" then return end
	if carried and root.Visible and shownWord == word then return end -- a carry-over of what is already up: no re-slam
	seq += 1
	shownWord = word
	local kind, st = kindOf(word)
	count.Visible = kind == "count"
	ribbon.Visible = kind == "ribbon"
	rays.Visible = kind == "count"
	burst.Visible = st.burst == true
	burst.ImageColor3 = hex(st.burstCol or "F2423C") -- v251: FINAL 2! has a gold burst behind its purple ribbon
	if kind == "count" then
		cGrad.Color = K.seq(K.cols3(st.pal), { 0, 0.55, 1 })
		setCount(word)
		local sz = (#word > 1) and 66 or 110
		countL.TextSize = sz
		if cDropT then cDropT.TextSize = sz end
		chip.Visible = false
	else
		rGrad.Color = K.seq(K.cols3(st.pal), { 0, 0.55, 1 })
		for _, tg in ipairs(tails) do tg.Color = K.seq(K.cols3(st.pal), { 0, 0.55, 1 }) end
		for _, w in ipairs(icons) do for _, ch in ipairs(w:GetChildren()) do if ch:IsA("ImageLabel") then ch.Image = noSkull(st.icon) end end end
		local sz = 58
		local tw = K.textW(word, sz)
		local maxW = RW - 130
		if tw > maxW then sz = math.max(26, math.floor(sz * maxW / tw)) end
		wordL.TextSize = sz
		if wordDrop then wordDrop.TextSize = sz end
		setWord(word)
		local hasSub = type(sub) == "string" and sub ~= ""
		chip.Visible = hasSub
		if hasSub then
			chipT.Text = sub
			local w = math.max(160, K.textW(sub, 28) + 44)
			chip.Size = UDim2.fromOffset(w, 46)
			chipT.Size = UDim2.fromOffset(w, 46)
			local c = subCol
			local bright = typeof(c) == "Color3" and (c.R + c.G + c.B) > 2.6
			chipT.TextColor3 = (typeof(c) == "Color3" and not bright) and c or NAVY
		end
	end
	root.Visible = true
	fitHud()
	if carried or K.reduced() then
		popScale.Scale = 1
		inner.Rotation = 0
		ring.ImageTransparency = 1
		startLoop(false)
		return
	end
	-- STAMP SLAM
	popScale.Scale = 0.2
	inner.Rotation = -6
	tween(popScale, 0.13, { Scale = 1.15 }, Enum.EasingStyle.Back).Completed:Connect(function() tween(popScale, 0.09, { Scale = 1 }) end)
	tween(inner, 0.22, { Rotation = 0 }, Enum.EasingStyle.Back)
	ring.ImageColor3 = hex(st.ring)
	ring.Size = UDim2.fromOffset(60, 60)
	ring.ImageTransparency = 0.05
	task.delay(0.1, function() tween(ring, 0.35, { Size = UDim2.fromOffset(kind == "count" and 360 or 640, kind == "count" and 360 or 640), ImageTransparency = 1 }) end)
	startLoop(true)
end

local function hide()
	local my = seq
	if not root.Visible then return end
	if K.reduced() then root.Visible = false shownWord = nil stopLoop() return end
	tween(popScale, 0.12, { Scale = 1.3 }, Enum.EasingStyle.Quad, Enum.EasingDirection.In)
	task.delay(0.12, function()
		if my ~= seq then return end
		root.Visible = false
		shownWord = nil
		popScale.Scale = 1
		stopLoop()
	end)
end

-- ===== v395: the countdown badge, straight from the server =====
local COUNT_WORDS = { ["3"] = true, ["2"] = true, ["1"] = true, ["GO!"] = true }
local countUntil = -1e9 -- while the badge is ours, RoundUI's frame going invisible doesn't hide it
task.spawn(function()
	local ev = RS:WaitForChild("RoundUIEvent", 30)
	if ev then
		ev.OnClientEvent:Connect(function(action, text)
			if action ~= "Countdown" or not COUNT_WORDS[text] then return end
			if player:GetAttribute("InRound") ~= true then return end -- round-phase popups only for players in the round (as RoundUI v304)
			local ok, err = pcall(show, text, "", nil, false)
			if not ok then warn("[CenterPopupV2] count: " .. tostring(err)) return end
			countUntil = os.clock() + 0.9
			local my = seq
			task.delay(0.85, function() if my == seq then hide() end end)
		end)
	end
end)

-- ===== mirror RoundUI's CenterPopup (RoundUI rebuilds PlayerGui.RoundUI on every respawn) =====
local current = nil
local function hookPopup(cp)
	if not (cp:IsA("GuiObject") and cp.Name == "CenterPopup") then return end
	current = cp
	-- RoundUI parents the frame before it builds the word / placing / rays inside it
	local function keepHidden(ch)
		if not ch:IsA("GuiObject") then return end
		ch.Visible = false
		ch:GetPropertyChangedSignal("Visible"):Connect(function() if ch.Visible then ch.Visible = false end end)
	end
	for _, ch in ipairs(cp:GetChildren()) do keepHidden(ch) end
	cp.ChildAdded:Connect(keepHidden)
	local word = cp:FindFirstChild("PopupText") or cp:WaitForChild("PopupText", 3)
	local sub = cp:FindFirstChild("PopupSubText") or cp:WaitForChild("PopupSubText", 1)
	local bornAt = os.clock()
	local function sync(force)
		if current ~= cp then return end
		if cp.Visible and word and COUNT_WORDS[word.Text] then return end -- v395: the count badge is driven above
		if not cp.Visible and os.clock() < countUntil then return end -- v395: RoundUI's count fading out isn't ours to hide
		if cp.Visible and word then
			local carried = (os.clock() - bornAt) < 1.0 and root.Visible and shownWord == word.Text
			if force or shownWord ~= word.Text or not root.Visible then
				show(word.Text, sub and sub.Text or "", sub and sub.TextColor3, carried)
			end
		elseif not cp.Visible then
			hide()
		end
	end
	cp:GetPropertyChangedSignal("Visible"):Connect(function() sync(false) end)
	if word then word:GetPropertyChangedSignal("Text"):Connect(function() if cp.Visible then sync(true) end end) end
	if sub then sub:GetPropertyChangedSignal("Text"):Connect(function() if cp.Visible and root.Visible and shownWord == (word and word.Text) then
		local s = sub.Text
		chip.Visible = s ~= "" and ribbon.Visible
		if s ~= "" then chipT.Text = s end
	end end) end
	cp.AncestryChanged:Connect(function()
		if cp.Parent == nil and current == cp then
			-- RoundUI is being rebuilt: give its carry-over 1.5 s to pick the popup up, else let it go
			local my = seq
			task.delay(1.5, function() if my == seq and current == cp then hide() end end)
		end
	end)
	if cp.Visible then sync(false) end -- a fresh build that isn't showing anything must not cut a carried popup short
end
local function watchRoundUI(rg)
	if not (rg:IsA("ScreenGui") and rg.Name == "RoundUI") then return end
	for _, c in ipairs(rg:GetChildren()) do task.spawn(hookPopup, c) end
	rg.ChildAdded:Connect(function(c) task.spawn(hookPopup, c) end)
end
for _, c in ipairs(pg:GetChildren()) do watchRoundUI(c) end
pg.ChildAdded:Connect(watchRoundUI)
````

## s0437-part-1

Path: `StarterPlayer/StarterPlayerScripts/ChatPlacement.client.lua`

Class: LocalScript. Source line 1; part 1 of 1. Full script SHA-256: `5cd6917f76f6a8f54a2ee06be797b86912501cb23c8d0de4e7cc97f65e5b97b0`.

````lua
-- ChatPlacement (Tab, lane A, SOP Test v299, Oct 16 2026; v300 Oct 17). Look-only LocalScript.
-- v299: real client, PC: Roblox's chat window opens in the top-left corner, right over the game's Shop / Roll / Pass buttons,
-- and takes their clicks. On mouse + keyboard screens the chat window sits in the BOTTOM-left corner instead (Roblox's own
-- TextChatService.ChatWindowConfiguration alignment). Phones / tablets (the thumbstick lives bottom-left) and consoles keep
-- Roblox's default spot. While a game panel is open the chat is off (ReplicatedStorage.PanelHud).
-- v300 (real-client retest of v299: bottom-left, the chat's top edge sat on the SPECTATE button and grew over it on hover, and
-- the spectate panel's left arrow sat under it). Now, on PC:
--   * the chat window is made just short enough (Roblox's own HeightScale, 0.45 .. 1) that its top, with the input bar that
--     appears on hover, stays below the lowest lobby button (Spectate) with a margin; measured from the chat's own
--     AbsolutePosition / AbsoluteSize when Roblox gives them, else from Roblox's default chat size;
--   * while the Spectate panel is open (its arrows are at the bottom centre) the chat is also made just narrow enough
--     (WidthScale, 0.45 .. 1) to end left of the panel;
--   * if even the shortest / narrowest chat can't fit, it sits in the BOTTOM-RIGHT corner (same size rules, right of the
--     panel) instead.
-- Re-checked on any screen-size / device change, when the HUD or the Spectate panel opens / closes, and every 2 s.
-- v301 (real-client retest of v300: the chat window's real rect also has an invisible TABS row above the window, so
-- the fitted chat still reached the SPECTATE button and took its clicks). The SPECTATE button itself now lives at the
-- bottom centre (DeviceLayout v301), out of the chat's corner. Here: the tabs row (48 px) is counted in the chat's
-- height; the left column's buttons the chat must stay under are only the ones in the chat's own corner (SPECTATE is
-- no longer one of them); and the chat is never wider than the room left of (or, bottom-right, right of) SPECTATE.
-- v658 (Nov 3 2026): SPECTATE is back under the left icon column (DeviceLayout v658): it counts in buttonsBottom again
-- (the chat, tabs row included, stays below it) and the bottom-centre width cap is off.
local okTCS, TextChatService = pcall(function() return game:GetService("TextChatService") end)
if not okTCS or not TextChatService then return end
local UserInputService = game:GetService("UserInputService")
local GuiService = game:GetService("GuiService")
local Players = game:GetService("Players")
local RS = game:GetService("ReplicatedStorage")
local Workspace = game:GetService("Workspace")

local okDP, DP = pcall(function() return require(RS:WaitForChild("DeviceProfile", 10)) end)
local function isPC()
	if okDP and DP and DP.IsTouch ~= nil then return not DP.IsTouch and not DP.IsConsole end
	return UserInputService.KeyboardEnabled and UserInputService.MouseEnabled and not UserInputService.TouchEnabled
end

local cfg = TextChatService:FindFirstChildOfClass("ChatWindowConfiguration") or TextChatService:WaitForChild("ChatWindowConfiguration", 10)
if not cfg then return end
local bar = TextChatService:FindFirstChildOfClass("ChatInputBarConfiguration")
local base = { v = cfg.VerticalAlignment, h = cfg.HorizontalAlignment, hs = 1, ws = 1 }
pcall(function() base.hs = cfg.HeightScale end)
pcall(function() base.ws = cfg.WidthScale end)

local ChatPlacement = {}
ChatPlacement.MARGIN = 12        -- px between the chat (incl. its hover input bar) and the lowest lobby button
ChatPlacement.EDGE = 8           -- px Roblox keeps between the chat and the screen edge
ChatPlacement.BAR = 44           -- px of the input bar that appears under the window on hover / focus
ChatPlacement.TABS = 48          -- v301: px of the (invisible until hovered) channel tabs row above the window
ChatPlacement.MIN_HS = 0.45      -- shortest chat we'll use before moving it to the right
ChatPlacement.MIN_PX = 150       -- v658: fewer px of chat window than this on the left (under SPECTATE) -> the chat goes right
ChatPlacement.MIN_WS = 0.45      -- narrowest chat we'll use next to the Spectate panel
ChatPlacement.MIN_HOT_WS = 0.3   -- v307: narrowest chat we'll use beside the hotbar (a narrow chat beats one over slot 1)
ChatPlacement.DEFAULT_W = 0.4    -- Roblox's default chat window width as a share of the screen (used only if unmeasured)
ChatPlacement.DEFAULT_H = 0.3    -- Roblox's default chat window height as a share of the screen (used only if unmeasured)

local player = Players.LocalPlayer
local function viewport()
	local cam = Workspace.CurrentCamera
	return cam and cam.ViewportSize or Vector2.new(1280, 720)
end

-- y (screen pixels from the very top) of a ScreenGui's local y = 0: CoreUISafeInsets guis start under Roblox's top bar,
-- DeviceSafeInsets / IgnoreGuiInset ones at the top of the screen (the HUD: DeviceLayout notes)
local function guiTop(sg)
	local ok, top = pcall(function()
		if sg.IgnoreGuiInset then return 0 end
		local ins = sg.ScreenInsets
		if ins == Enum.ScreenInsets.DeviceSafeInsets or ins == Enum.ScreenInsets.None then return 0 end
		return GuiService:GetGuiInset().Y
	end)
	return ok and top or 0
end

local function shown(o, sg)
	local x = o
	while x and x ~= sg do
		if x:IsA("GuiObject") and not x.Visible then return false end
		x = x.Parent
	end
	return sg.Enabled
end

-- lowest bottom edge (screen y) of the lobby buttons the chat must stay under (HUD left column incl. SPECTATE)
function ChatPlacement.buttonsBottom(pg)
	local hud = pg and pg:FindFirstChild("HUD")
	if not (hud and hud:IsA("ScreenGui") and hud.Enabled) then return nil end
	local icons = hud:FindFirstChild("Icons")
	if not (icons and icons:IsA("GuiObject") and shown(icons, hud)) then return nil end
	local top = guiTop(hud)
	local low = nil
	-- v301: only buttons in the chat's corner (left of the widest chat); SPECTATE sits bottom-centre now
	local cornerR = ChatPlacement.EDGE + viewport().X * 0.8
	pcall(function() cornerR = ChatPlacement.EDGE + (select(1, ChatPlacement.fullSizeFn(viewport()))) end)
	for _, c in ipairs(icons:GetChildren()) do
		if c:IsA("GuiObject") and c.Visible and c.AbsoluteSize.Y > 1 and c.AbsolutePosition.X < cornerR then -- v658: SPECTATE is back in the left column, so it counts again
			local b = c.AbsolutePosition.Y + c.AbsoluteSize.Y + top
			if not low or b > low then low = b end
		end
	end
	return low
end

-- v301: the SPECTATE button's left / right edges (screen x) while the lobby HUD shows it, else nil
function ChatPlacement.spectateButton(pg)
	local hud = pg and pg:FindFirstChild("HUD")
	if not (hud and hud:IsA("ScreenGui") and hud.Enabled) then return nil end
	local icons = hud:FindFirstChild("Icons")
	local b = icons and icons:FindFirstChild("SpectateIconPanel")
	if not (b and b:IsA("GuiObject") and shown(b, hud) and b.AbsoluteSize.X > 1) then return nil end
	return { l = b.AbsolutePosition.X, r = b.AbsolutePosition.X + b.AbsoluteSize.X }
end

-- v307 (real Roblox app at 800x600, v306: the chat window, bottom-left, covered hotbar slot 1 in a round): the hotbar's
-- left / right edges (screen x) while our hotbar shows, else nil. The chat is made just narrow enough to end left of it.
function ChatPlacement.hotbar(pg)
	local bp = pg and pg:FindFirstChild("BackpackHUD")
	if not (bp and bp:IsA("ScreenGui") and bp.Enabled) then return nil end
	local hot = bp:FindFirstChild("Hotbar")
	if not (hot and hot:IsA("GuiObject") and shown(hot, bp) and hot.AbsoluteSize.X > 1) then return nil end
	return { l = hot.AbsolutePosition.X, r = hot.AbsolutePosition.X + hot.AbsoluteSize.X }
end

-- the Spectate panel's left / right edges (screen x) while it is open, else nil
local function spectatePanel(pg)
	local sp = pg and pg:FindFirstChild("SpectateGUI")
	if not (sp and sp:IsA("ScreenGui") and sp.Enabled) then return nil end
	local main = sp:FindFirstChild("Main")
	if not (main and main:IsA("GuiObject") and main.Visible) then return nil end
	local l, r = nil, nil
	for _, o in ipairs(main:GetDescendants()) do
		if o:IsA("GuiButton") and o.AbsoluteSize.X > 1 and shown(o, sp) then
			local a, b = o.AbsolutePosition.X, o.AbsolutePosition.X + o.AbsoluteSize.X
			if not l or a < l then l = a end
			if not r or b > r then r = b end
		end
	end
	if not l then l, r = main.AbsolutePosition.X, main.AbsolutePosition.X + main.AbsoluteSize.X end
	return { l = l, r = r }
end

-- the chat window's size in pixels at Height/WidthScale 1. Measured from Roblox's own AbsoluteSize only while both scales
-- are 1 (right after we change a scale Roblox may not have re-laid the window out yet), kept as a share of the screen, and
-- only if it looks like a chat window (5..60 % of the height, 15..80 % of the width); else Roblox's default share.
local measured = nil
local function fullSize(vp)
	if not measured then
		pcall(function()
			local sz = cfg.AbsoluteSize
			if typeof(sz) == "Vector2" and math.abs(cfg.HeightScale - 1) < 0.001 and math.abs(cfg.WidthScale - 1) < 0.001 then
				local fw, fh = sz.X / math.max(1, vp.X), sz.Y / math.max(1, vp.Y)
				if fh >= 0.05 and fh <= 0.6 and fw >= 0.15 and fw <= 0.8 then measured = { fw = fw, fh = fh } end
			end
		end)
	end
	local fw = measured and measured.fw or ChatPlacement.DEFAULT_W
	local fh = measured and measured.fh or ChatPlacement.DEFAULT_H
	return vp.X * fw, vp.Y * fh
end
ChatPlacement.fullSizeFn = fullSize

-- pure decision (also used by the tests): side ("left" / "right"), HeightScale, WidthScale
-- v658: rightBottom = lowest bottom (screen y) of our things on the right edge the chat must stay under on the right side
-- (the Quests tab); the left side also needs room for at least MIN_PX of chat window (real client at 800x600: Roblox draws
-- the window ~150 px tall whatever HeightScale says, so a "fitted" left chat still covered SPECTATE and took its clicks).
function ChatPlacement.decide(vp, buttonsBottom, panel, wFull, hFull, spect, hot, rightBottom)
	local hs = 1
	if buttonsBottom then
		local free = vp.Y - ChatPlacement.EDGE - ChatPlacement.BAR - ChatPlacement.TABS - (buttonsBottom + ChatPlacement.MARGIN)
		hs = math.min(1, free / math.max(1, hFull))
	end
	local ws, side = 1, "left"
	if panel then
		local wl = math.min(1, (panel.l - ChatPlacement.MARGIN - ChatPlacement.EDGE) / math.max(1, wFull))
		local wr = math.min(1, (vp.X - panel.r - ChatPlacement.MARGIN - ChatPlacement.EDGE) / math.max(1, wFull))
		if wl >= ChatPlacement.MIN_WS then ws = wl
		else side, ws, hs = "right", wr, 1 end -- (no lobby buttons on the right)
	end
	if side == "left" and (hs < ChatPlacement.MIN_HS or (buttonsBottom and hs * hFull < ChatPlacement.MIN_PX)) then
		side, hs = "right", 1
		-- v658: on the right, beside an open Spectate panel: only the room right of it (was: the left side's width)
		if panel then ws = math.min(1, (vp.X - panel.r - ChatPlacement.MARGIN - ChatPlacement.EDGE) / math.max(1, wFull)) end
	end
	if side == "right" and rightBottom then -- v658: stay under the Quests tab on the right edge
		local freeR = vp.Y - ChatPlacement.EDGE - ChatPlacement.BAR - ChatPlacement.TABS - (rightBottom + ChatPlacement.MARGIN)
		hs = math.max(ChatPlacement.MIN_HS, math.min(hs, freeR / math.max(1, hFull)))
	end
	-- v301: never as wide as the SPECTATE button (bottom-centre): end MARGIN px before it on the chat's side
	-- (v658: SPECTATE is back in the left column; apply() passes spect = nil, kept for the tests)
	if spect then
		local room = side == "left" and (spect.l - ChatPlacement.MARGIN - ChatPlacement.EDGE) or (vp.X - spect.r - ChatPlacement.MARGIN - ChatPlacement.EDGE)
		ws = math.min(ws, room / math.max(1, wFull))
	end
	-- v307: in a round, never over the hotbar (bottom-centre): end MARGIN px before its first / last slot
	if hot then
		local room = side == "left" and (hot.l - ChatPlacement.MARGIN - ChatPlacement.EDGE) or (vp.X - hot.r - ChatPlacement.MARGIN - ChatPlacement.EDGE)
		ws = math.min(ws, room / math.max(1, wFull))
		ws = math.max(ws, ChatPlacement.MIN_HOT_WS)
	else
		ws = math.max(ws, ChatPlacement.MIN_WS)
	end
	return side, math.floor(hs * 100) / 100, math.floor(ws * 100) / 100
end

-- v658: the Quests tab's bottom edge (screen y) while it shows on the right edge, else nil
function ChatPlacement.rightBottom(pg)
	local q = pg and pg:FindFirstChild("QuestsGUI")
	if not (q and q:IsA("ScreenGui") and q.Enabled) then return nil end
	local c = q:FindFirstChild("Container")
	if not (c and c:IsA("GuiObject") and shown(c, q) and c.AbsoluteSize.Y > 1) then return nil end
	local vp = viewport()
	if c.AbsolutePosition.X >= vp.X or c.AbsolutePosition.X + c.AbsoluteSize.X < vp.X * 0.5 then return nil end
	return c.AbsolutePosition.Y + c.AbsoluteSize.Y + guiTop(q)
end

local function apply()
	pcall(function()
		if not isPC() then
			cfg.HorizontalAlignment = base.h
			cfg.VerticalAlignment = base.v
			pcall(function() cfg.HeightScale = base.hs end)
			pcall(function() cfg.WidthScale = base.ws end)
			return
		end
		local pg = player and player:FindFirstChildOfClass("PlayerGui")
		local vp = viewport()
		local wFull, hFull = fullSize(vp)
		local bb, panel, spb = ChatPlacement.buttonsBottom(pg), spectatePanel(pg), nil -- v658: SPECTATE is in the left column again (counted in bb), no bottom-centre width cap
		local hot = ChatPlacement.hotbar(pg)
		local side, hs, ws = ChatPlacement.decide(vp, bb, panel, wFull, hFull, spb, hot, ChatPlacement.rightBottom(pg))
		-- (what was measured, for anyone checking a live client: an attribute on Roblox's own chat config, this device only)
		pcall(function() cfg:SetAttribute("SOPChatFit", string.format("%s hs=%.2f ws=%.2f btnBottom=%s panel=%s full=%dx%d vp=%dx%d",
			side, hs, ws, tostring(bb and math.floor(bb)), panel and (math.floor(panel.l) .. "-" .. math.floor(panel.r)) or "-", wFull, hFull, vp.X, vp.Y)) end)
		cfg.VerticalAlignment = Enum.VerticalAlignment.Bottom
		cfg.HorizontalAlignment = side == "right" and Enum.HorizontalAlignment.Right or Enum.HorizontalAlignment.Left
		pcall(function() if math.abs(cfg.HeightScale - hs) > 0.005 then cfg.HeightScale = hs end end)
		pcall(function() if math.abs(cfg.WidthScale - ws) > 0.005 then cfg.WidthScale = ws end end)
	end)
end
apply()
if okDP and DP and DP.Changed then DP.Changed:Connect(function() task.defer(apply) end)
else UserInputService.LastInputTypeChanged:Connect(function() task.defer(apply) end) end
pcall(function()
	local cam = Workspace.CurrentCamera
	if cam then cam:GetPropertyChangedSignal("ViewportSize"):Connect(function() task.defer(apply) end) end
end)
task.spawn(function()
	local pg = player and player:WaitForChild("PlayerGui", 30)
	if not pg then return end
	local function watch(name)
		task.spawn(function()
			local g = pg:WaitForChild(name, 30)
			if g and g:IsA("ScreenGui") then g:GetPropertyChangedSignal("Enabled"):Connect(function() task.defer(apply) end) end
		end)
	end
	watch("SpectateGUI") watch("HUD") watch("QuestsGUI")
	-- v307: the hotbar shows / hides with your items: re-fit the chat right then (not only on the 2 s check)
	task.spawn(function()
		while true do
			local g = pg:FindFirstChild("BackpackHUD")
			local hot = g and g:FindFirstChild("Hotbar")
			if hot and hot:IsA("GuiObject") then
				hot:GetPropertyChangedSignal("Visible"):Connect(function() task.defer(apply) end)
				task.defer(apply)
				repeat task.wait(1) until hot.Parent == nil or g.Parent == nil -- (a new life builds a new hotbar)
			else
				task.wait(1)
			end
		end
	end)
	task.wait(1)
	apply()
	while true do
		task.wait(2)
		apply()
	end
end)
````

## s0438-part-1

Path: `StarterPlayer/StarterPlayerScripts/ClientErrorReporter.client.lua`

Class: LocalScript. Source line 1; part 1 of 1. Full script SHA-256: `9d0edd5802179ea60aa8b97127f6a9292020343f4f12d049721e3a7f7af552dc`.

````lua
-- Capture early client errors before the reporting remote has replicated.
-- Payload sizes and send rate remain bounded; nothing is evaluated from error text.
local Players = game:GetService("Players")
local ScriptContext = game:GetService("ScriptContext")
local RS = game:GetService("ReplicatedStorage")
local UIS = game:GetService("UserInputService")
local device = (UIS.TouchEnabled and not UIS.MouseEnabled) and "touch" or (UIS.GamepadEnabled and not UIS.MouseEnabled) and "gamepad" or "pc"
local ev
local pending, sent, lastSame = {}, {}, {}
local function prune(t)
	while sent[1] and t - sent[1] > 60 do table.remove(sent, 1) end
	for msg, at in pairs(lastSame) do
		if t - at >= 30 then lastSame[msg] = nil end
	end
end
local function send(report, t)
	prune(t)
	if not ev or not ev.Parent or #sent >= 20 then return false end
	table.insert(sent, t)
	return pcall(function() ev:FireServer(report.msg, report.trace, report.where, device) end)
end
ScriptContext.Error:Connect(function(message, trace, scr)
	local t = os.clock()
	prune(t)
	if #sent + #pending >= 20 then return end
	local msg = string.sub(tostring(message or ""), 1, 300)
	if lastSame[msg] then return end
	lastSame[msg] = t
	local where = ""
	pcall(function() where = scr and scr:GetFullName() or "" end)
	local report = { msg = msg, trace = string.sub(tostring(trace or ""), 1, 600), where = string.sub(where, 1, 120) }
	if ev and ev.Parent then send(report, t) else table.insert(pending, report) end
end)
local function attach(candidate)
	if not candidate or candidate.Name ~= "ClientErrorReport" or not candidate:IsA("RemoteEvent") then return end
	ev = candidate
	local buffered = pending
	pending = {}
	for _, report in ipairs(buffered) do send(report, os.clock()) end
end
RS.ChildAdded:Connect(attach)
attach(RS:FindFirstChild("ClientErrorReport"))
````

## s0439-part-1

Path: `StarterPlayer/StarterPlayerScripts/ClosingPillarsClient.client.lua`

Class: LocalScript. Source line 1; part 1 of 1. Full script SHA-256: `642c8d1a7484eccc2414250d7897838434238a98ac293e7286fa7c0974b1f98c`.

````lua
-- ClosingPillarsClient (Tab, Nov 4 2026) — client half of the TEST feature ServerScriptService.ClosingPillars.
-- Does nothing unless the server is sliding pillars (ReplicatedStorage.ClosingPillars on + a round running).
--  * renders each step smoothly every frame from the server's schedule (Workspace SOPCPT0/From/To/Dur = studs travelled,
--    each pillar's SOPCPDir and each part's SOPCPHomePos), so the pillar glides instead of stepping with network updates.
--    It renders before the frame AND again right before physics, so the server's (older) network copy of the pillar never
--    reaches the screen or your feet (v2: that fight is what made v1 look steppy).
--  * carries you: while you stand on (or jump above) a sliding pillar, you move with it exactly
--  * a "PILLARS CLOSING!" pop-up and a soft rumble on every step (v681: every step, was first step only)
--  * test only (creator / SOP_Tester8): "/cpcam on|off" parks the camera to the side of your pillar so a clip can show
--    your own pillar moving (the normal camera rides along with you, so your pillar always looks still)
--  * "/closing on|off" in chat for the creator / test alt (the server checks who you are)
-- ROLLBACK: delete this LocalScript (with ServerScriptService.ClosingPillars).
local Players = game:GetService("Players")
local RS = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")
local Workspace = game:GetService("Workspace")
local player = Players.LocalPlayer

local okHP_, HP_ = pcall(function() return require(game:GetService("ReplicatedStorage"):WaitForChild("HudPlan", 10)) end)
local function gfx() return okHP_ and HP_ ~= nil and HP_.on() end -- GuiFixNov11b (task e3b33d95): the HUD screen plan (ReplicatedStorage.HudPlan)
-- GuiFixNov11b (the owner's iPhone, Nov 11: the huge PILLARS CLOSING text owned the top of the screen): on short screens
-- (phones) the three closing-pillars texts are smaller, and all three live in the shared top-centre lane under the status
-- row (HudPlan "announce"), so they stack with the other round banners instead of drawing over them / the stats pill.
local function shortScreen() local c = workspace.CurrentCamera return c ~= nil and c.ViewportSize.Y < 500 end
local function gsz(x, y, px, py) if gfx() and shortScreen() then return UDim2.fromScale(px, py) end return UDim2.fromScale(x, y) end
local function gmax(lim, v, pv) if gfx() and shortScreen() then lim.MaxTextSize = pv else lim.MaxTextSize = v end end
local cmd = RS:WaitForChild("ClosingPillarsCmd", 30)
local arena = Workspace:WaitForChild("Arena", 30)
if not arena then return end

-- chat command -> server (the server decides if you may)
local camOn
local function onText(t)
	local low = string.lower(tostring(t or ""))
	local w = string.match(low, "^/closing%s+(%a+)%s*$")
	if w and cmd then cmd:FireServer("set", w) end
	local cw = string.match(low, "^/cpcam%s+(%a+)%s*$")
	if cw and camOn then camOn(cw == "on") end
end
pcall(function()
	game:GetService("TextChatService").SendingMessage:Connect(function(m) onText(m.Text) end)
end)
pcall(function() player.Chatted:Connect(onText) end)

---------------------------------------------------------------------------------------------------------------------
-- banner
---------------------------------------------------------------------------------------------------------------------
local gui, label
local function banner(text, color)
	local pg = player:FindFirstChildOfClass("PlayerGui")
	if not pg then return end
	if not gui or not gui.Parent then
		gui = Instance.new("ScreenGui")
		gui.Name = "ClosingPillarsBanner"
		gui.ResetOnSpawn = false
		gui.IgnoreGuiInset = true
		gui.DisplayOrder = 40
		label = Instance.new("TextLabel")
		label.AnchorPoint = Vector2.new(0.5, 0.5)
		label.Position = UDim2.fromScale(0.5, 0.3)
		label.Size = UDim2.fromScale(0.6, 0.08)
		label.BackgroundTransparency = 1
		label.Font = Enum.Font.FredokaOne
		label.TextScaled = true
		label.TextColor3 = Color3.fromRGB(255, 214, 64)
		label.TextStrokeTransparency = 1
		local stroke = Instance.new("UIStroke")
		stroke.Name = "Stroke"
		stroke.Thickness = 3
		stroke.Color = Color3.fromRGB(60, 30, 10)
		stroke.Parent = label
		local lim = Instance.new("UITextSizeConstraint")
		lim.MaxTextSize = 54
		lim.MinTextSize = 14
		gmax(lim, 54, 30)
		lim.Parent = label
		label.Parent = gui
		gui.Parent = pg
		if gfx() then HP_.join("announce", label, 1) end
	end
	label.Text = text
	label.TextColor3 = color or Color3.fromRGB(255, 214, 64)
	label.TextTransparency = 0
	label.Visible = true
	local st = label:FindFirstChild("Stroke")
	if st then st.Transparency = 0 end
	label.Size = gsz(0.45, 0.06, 0.33, 0.049)
	TweenService:Create(label, TweenInfo.new(0.35, Enum.EasingStyle.Back, Enum.EasingDirection.Out), { Size = gsz(0.6, 0.08, 0.44, 0.065) }):Play()
	task.delay(2.2, function()
		if label.Text == text then
			TweenService:Create(label, TweenInfo.new(0.5), { TextTransparency = 1 }):Play()
			local s2 = label:FindFirstChild("Stroke")
			if s2 then TweenService:Create(s2, TweenInfo.new(0.5), { Transparency = 1 }):Play() end
			-- hide it for good after the fade (an outline stayed on screen all round in the v674 test)
			task.delay(0.6, function() if label.Text == text then label.Visible = false end end)
		end
	end)
end
if cmd then
	cmd.OnClientEvent:Connect(function(action, on, status)
		if action == "cam" then
			if camOn then camOn(on == true) end
			return
		end
		if action == "ack" then
			local tail = (status and status ~= "ready") and (" [" .. tostring(status) .. "]") or ""
			banner((on and "Closing pillars: ON (next round)" or "Closing pillars: OFF") .. tail, on and Color3.fromRGB(120, 255, 140) or Color3.fromRGB(255, 140, 140))
		end
	end)
end
---------------------------------------------------------------------------------------------------------------------
-- "PILLARS CLOSING!" alert on EVERY step (owner ask, Nov 4 9:04 AM). Only fires while the server is sliding pillars,
-- i.e. ClosingPillars on + a round running (the server only sets SOPCPStage then). Pop in, hold, fade: ~1.7 s total.
---------------------------------------------------------------------------------------------------------------------
local alertGui, alertLabel, alertScale, alertStroke
local alertSeq = 0
local function closingAlert()
	local pg = player:FindFirstChildOfClass("PlayerGui")
	if not pg then return end
	if not alertGui or not alertGui.Parent then
		alertGui = Instance.new("ScreenGui")
		alertGui.Name = "ClosingPillarsAlert"
		alertGui.ResetOnSpawn = false
		alertGui.IgnoreGuiInset = true
		alertGui.DisplayOrder = 41
		alertLabel = Instance.new("TextLabel")
		alertLabel.Name = "Alert"
		alertLabel.AnchorPoint = Vector2.new(0.5, 0.5)
		alertLabel.Position = UDim2.fromScale(0.5, 0.2)
		alertLabel.Size = gsz(0.34, 0.052, 0.3, 0.05)
		alertLabel.BackgroundTransparency = 0.08
		alertLabel.BackgroundColor3 = Color3.fromRGB(200, 44, 48)
		alertLabel.Font = Enum.Font.FredokaOne
		alertLabel.Text = "PILLARS CLOSING!"
		alertLabel.TextScaled = true
		alertLabel.TextColor3 = Color3.new(1, 1, 1)
		alertLabel.TextStrokeTransparency = 1
		local ac = Instance.new("UICorner")
		ac.CornerRadius = UDim.new(0.5, 0)
		ac.Parent = alertLabel
		local apad = Instance.new("UIPadding")
		apad.PaddingLeft = UDim.new(0.06, 0)
		apad.PaddingRight = UDim.new(0.06, 0)
		apad.PaddingTop = UDim.new(0.12, 0)
		apad.PaddingBottom = UDim.new(0.12, 0)
		apad.Parent = alertLabel
		alertStroke = Instance.new("UIStroke")
		alertStroke.Thickness = 2.5
		alertStroke.Color = Color3.fromRGB(255, 226, 150)
		alertStroke.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
		alertStroke.Parent = alertLabel
		local lim = Instance.new("UITextSizeConstraint")
		lim.MaxTextSize = 26
		lim.MinTextSize = 12
		gmax(lim, 26, 20)
		lim.Parent = alertLabel
		alertScale = Instance.new("UIScale")
		alertScale.Parent = alertLabel
		alertLabel.Parent = alertGui
		alertGui.Parent = pg
		if gfx() then HP_.join("announce", alertLabel, 3) end
	end
	alertSeq += 1
	local my = alertSeq
	alertLabel.Visible = true
	alertLabel.TextTransparency = 0
	alertLabel.BackgroundTransparency = 0.08
	alertStroke.Transparency = 0
	alertScale.Scale = 0.55
	TweenService:Create(alertScale, TweenInfo.new(0.28, Enum.EasingStyle.Back, Enum.EasingDirection.Out), { Scale = 1 }):Play()
	task.delay(1.25, function()
		if my ~= alertSeq then return end
		local ti = TweenInfo.new(0.4, Enum.EasingStyle.Quad, Enum.EasingDirection.In)
		TweenService:Create(alertLabel, ti, { TextTransparency = 1, BackgroundTransparency = 1 }):Play()
		TweenService:Create(alertStroke, ti, { Transparency = 1 }):Play()
		TweenService:Create(alertScale, ti, { Scale = 1.08 }):Play()
		task.delay(0.45, function() if my == alertSeq then alertLabel.Visible = false end end)
	end)
end
local RUMBLE_ID = "rbxassetid://9118749929" -- SOPAudio.Rumble, already in the game (PillarCollapse uses it)
Workspace:GetAttributeChangedSignal("SOPCPStage"):Connect(function()
	local st = Workspace:GetAttribute("SOPCPStage")
	-- Nov 8 (job C): only for players in the round (like RoundUI's banners since v302/v304); the lobby got the pop-up + rumble too
	if type(st) == "number" and st > 0 and player:GetAttribute("InRound") == true then
		closingAlert()
		local s = Instance.new("Sound")
		s.SoundId = RUMBLE_ID
		s.Volume = 0.3
		s.Parent = Workspace.CurrentCamera or Workspace
		s:Play()
		game:GetService("Debris"):AddItem(s, 5)
	end
end)

---------------------------------------------------------------------------------------------------------------------
-- smooth slide + carry
---------------------------------------------------------------------------------------------------------------------
local pillars = {}  -- { model, parts, home, dir }
local byModel = {}
local function collect()
	pillars, byModel = {}, {}
	for _, m in ipairs(arena:GetChildren()) do
		if m:IsA("Model") and string.match(m.Name, "^Outer%d+$") then
			local dir = m:GetAttribute("SOPCPDir")
			if typeof(dir) == "Vector3" then
				local e = { model = m, parts = {}, home = {}, dir = dir }
				for _, d in ipairs(m:GetDescendants()) do
					-- PlatformCover is left to PillarCrumbling's sudden-death jitter (it follows the server's OriginalPos)
					if d:IsA("BasePart") and d.Name ~= "PlatformCover" then
						local h = d:GetAttribute("SOPCPHomePos")
						if typeof(h) == "Vector3" then
							table.insert(e.parts, d)
							table.insert(e.home, CFrame.new(h) * d.CFrame.Rotation) -- slides never rotate a pillar
						end
					end
				end
				if #e.parts > 0 then table.insert(pillars, e) byModel[m] = e end
			end
		end
	end
end
local ray = RaycastParams.new()
ray.FilterType = Enum.RaycastFilterType.Include

local function smooth(u) return (1 - math.cos(math.pi * u)) / 2 end -- sine in-out (same as the server)
local function downed(m) return m:GetAttribute("SOPCollapsing") ~= nil or m:GetAttribute("SOPCollapsed") ~= nil end
local lastOff = {}
local wasActive = false

local function frame()
	local t0 = Workspace:GetAttribute("SOPCPT0")
	if type(t0) ~= "number" then
		if wasActive then wasActive = false lastOff = {} end
		return
	end
	if not wasActive then
		wasActive = true
		collect()
		local inc = {}
		for _, e in ipairs(pillars) do table.insert(inc, e.model) end
		ray.FilterDescendantsInstances = inc
	end
	local fFrom = tonumber(Workspace:GetAttribute("SOPCPFrom")) or 0
	local fTo = tonumber(Workspace:GetAttribute("SOPCPTo")) or 0
	local dur = tonumber(Workspace:GetAttribute("SOPCPDur")) or 4
	local u = math.clamp((Workspace:GetServerTimeNow() - t0) / dur, 0, 1)
	local f = fFrom + (fTo - fFrom) * smooth(u)

	-- what am I standing on, or jumping above (before this frame's move)
	local char = player.Character
	local root = char and char:FindFirstChild("HumanoidRootPart")
	local support = nil
	if root and not root.Anchored then
		local hit = Workspace:Raycast(root.Position, Vector3.new(0, -14, 0), ray)
		if hit then
			local m = hit.Instance
			while m and not byModel[m] do m = m.Parent end
			support = m
		end
	end
	local newOff = {}
	for _, e in ipairs(pillars) do
		if e.model.Parent and not downed(e.model) then
			local off = e.dir * f
			newOff[e.model] = off
			local cfs = table.create(#e.parts)
			for i, h in ipairs(e.home) do cfs[i] = h + off end
			pcall(function() Workspace:BulkMoveTo(e.parts, cfs, Enum.BulkMoveMode.FireCFrameChanged) end)
		end
	end
	-- carry: move you by exactly what your pillar moved since the last time this ran (no slip, idle, walking or mid-jump)
	if support and root and lastOff[support] and newOff[support] then
		local d = newOff[support] - lastOff[support]
		if d.Magnitude > 0 and d.Magnitude < 5 then root.CFrame = root.CFrame + d end
	end
	lastOff = newOff
end
RunService:BindToRenderStep("ClosingPillars", Enum.RenderPriority.First.Value, frame)
-- again right before physics: network updates of the pillars land between the two, and this puts them back
pcall(function() RunService.PreSimulation:Connect(frame) end)

---------------------------------------------------------------------------------------------------------------------
-- Nov 8 (job C): a clear WARNING before every step. The server publishes Workspace.SOPCPNextAt (server time the next step
-- starts). For the last 3 s: "PILLARS CLOSING IN 3 / 2 / 1" with the game's own soft beep each second, and a glowing gold
-- rim around the top edge of every outer pillar that is about to move (it pulses gold-orange). The rim stays on, steady, while
-- the pillars slide, then fades out. Then the usual "PILLARS CLOSING!" pop-up shows as the step starts.
-- Pooled: 4 thin bars per outer pillar made once (48 parts: anchored, no collision / touch / query / shadow), moved with
-- BulkMoveTo and only while shown. Nothing here moves a pillar or a player.
---------------------------------------------------------------------------------------------------------------------
do
	local WARN_LEAD = 3
	-- POLISH (clip): the edge warning is RED now (it was gold and read like a pickup): the top edge of every pillar that is
	-- about to move pulses red-to-orange, thicker bars so it reads from across the arena, steady red while it slides.
	local GOLD = Color3.fromRGB(255, 70, 60)
	local HOT = Color3.fromRGB(255, 150, 60)
	local BEEP_ID = "rbxassetid://7743999789" -- SoundManager.Beep, already in the game
	local rims, rimParts, rimCFs = {}, {}, {}
	local rimFolder
	local function capOf(m)
		local best, by = nil, -math.huge
		for _, d in ipairs(m:GetDescendants()) do
			if d:IsA("BasePart") and d.Name ~= "PlatformCover" and d.Position.Y + d.Size.Y / 2 > by then
				best, by = d, d.Position.Y + d.Size.Y / 2
			end
		end
		return best
	end
	local function buildRims()
		if rimFolder and rimFolder.Parent then return true end
		rims, rimParts, rimCFs = {}, {}, {}
		rimFolder = Instance.new("Folder")
		rimFolder.Name = "SOPClosingRims"
		for _, m in ipairs(arena:GetChildren()) do
			if m:IsA("Model") and string.match(m.Name, "^Outer%d+$") then
				local cap = capOf(m)
				if cap then
					local w = math.max(cap.Size.X, cap.Size.Z) -- the capital's footprint (slides never rotate a pillar)
					local r = { model = m, cap = cap, h = w / 2, bars = {}, tr = -1 }
					for i = 1, 4 do
						local b = Instance.new("Part")
						b.Name = "Rim"
						b.Anchored = true
						b.CanCollide = false
						b.CanTouch = false
						b.CanQuery = false
						b.CastShadow = false
						b.Massless = true
						b.Material = Enum.Material.Neon
						b.Color = GOLD
						b.Transparency = 1
						b.Size = (i <= 2) and Vector3.new(w + 1.2, 0.5, 1.2) or Vector3.new(1.2, 0.5, w + 1.2)
						b.Parent = rimFolder
						r.bars[i] = b
						table.insert(rimParts, b)
						table.insert(rimCFs, CFrame.new())
					end
					table.insert(rims, r)
				end
			end
		end
		rimFolder.Parent = Workspace
		return #rims > 0
	end
	local SIDE = { Vector3.new(0, 0, 1), Vector3.new(0, 0, -1), Vector3.new(1, 0, 0), Vector3.new(-1, 0, 0) }

	-- countdown label (made once)
	local cdGui, cdLabel, cdScale, cdStroke
	local function cdMake()
		local pg = player:FindFirstChildOfClass("PlayerGui")
		if not pg then return false end
		if cdGui and cdGui.Parent then return true end
		cdGui = Instance.new("ScreenGui")
		cdGui.Name = "ClosingPillarsCountdown"
		cdGui.ResetOnSpawn = false
		cdGui.IgnoreGuiInset = true
		cdGui.DisplayOrder = 41
		cdLabel = Instance.new("TextLabel")
		cdLabel.Name = "Countdown"
		cdLabel.AnchorPoint = Vector2.new(0.5, 0.5)
		cdLabel.Position = UDim2.fromScale(0.5, 0.2)
		-- POLISH (clip): a small pill banner under the timer instead of a big bare text; the HudPlan "announce" lane still
		-- owns its position. Dark pill, red stroke, white text in the game's font.
		cdLabel.Size = gsz(0.34, 0.052, 0.3, 0.05)
		cdLabel.BackgroundTransparency = 0.12
		cdLabel.BackgroundColor3 = Color3.fromRGB(34, 18, 28)
		cdLabel.Font = Enum.Font.FredokaOne
		cdLabel.TextScaled = true
		cdLabel.TextColor3 = Color3.new(1, 1, 1)
		cdLabel.TextStrokeTransparency = 1
		cdLabel.Visible = false
		local cc = Instance.new("UICorner")
		cc.CornerRadius = UDim.new(0.5, 0)
		cc.Parent = cdLabel
		local pad = Instance.new("UIPadding")
		pad.PaddingLeft = UDim.new(0.06, 0)
		pad.PaddingRight = UDim.new(0.06, 0)
		pad.PaddingTop = UDim.new(0.12, 0)
		pad.PaddingBottom = UDim.new(0.12, 0)
		pad.Parent = cdLabel
		cdStroke = Instance.new("UIStroke")
		cdStroke.Thickness = 2.5
		cdStroke.Color = Color3.fromRGB(255, 76, 64)
		cdStroke.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
		cdStroke.Parent = cdLabel
		local lim = Instance.new("UITextSizeConstraint")
		lim.MaxTextSize = 24
		lim.MinTextSize = 12
		gmax(lim, 24, 20)
		lim.Parent = cdLabel
		cdScale = Instance.new("UIScale")
		cdScale.Parent = cdLabel
		cdLabel.Parent = cdGui
		cdGui.Parent = pg
		if gfx() then HP_.join("announce", cdLabel, 4) end
		return true
	end
	local beep = Instance.new("Sound")
	beep.Name = "ClosingPillarsBeep"
	beep.SoundId = BEEP_ID
	beep.Volume = 0.3
	beep.Parent = game:GetService("SoundService")
	local function showCount(n)
		if not cdMake() then return end
		cdLabel.Text = "PILLARS CLOSING IN " .. tostring(n)
		cdLabel.TextTransparency = 0
		cdLabel.BackgroundTransparency = 0.12
		cdStroke.Transparency = 0
		cdLabel.Visible = true
		-- a pulse every second: the pill pops, flashes red, then settles (harder on the last second)
		cdScale.Scale = (n <= 1) and 1.22 or 1.12
		cdLabel.BackgroundColor3 = Color3.fromRGB(190, 40, 44)
		TweenService:Create(cdScale, TweenInfo.new(0.28, Enum.EasingStyle.Back, Enum.EasingDirection.Out), { Scale = 1 }):Play()
		TweenService:Create(cdLabel, TweenInfo.new(0.55, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), { BackgroundColor3 = Color3.fromRGB(34, 18, 28) }):Play()
		pcall(function() game:GetService("SoundService"):PlayLocalSound(beep) end)
	end
	local function hideCount()
		if cdLabel then cdLabel.Visible = false end
	end

	local lastCount, rimOn, fade, ready = nil, false, 0, false
	RunService:BindToRenderStep("ClosingPillarsRims", Enum.RenderPriority.First.Value + 1, function(dt)
		local nextAt = Workspace:GetAttribute("SOPCPNextAt")
		local now = Workspace:GetServerTimeNow()
		local lead = (type(nextAt) == "number") and (nextAt - now) or nil
		local warnOn = lead ~= nil and lead > 0 and lead <= WARN_LEAD
		local sliding = type(Workspace:GetAttribute("SOPCPT0")) == "number"
		local inRound = player:GetAttribute("InRound") == true
		if warnOn and inRound then
			local n = math.ceil(lead)
			if n ~= lastCount then lastCount = n showCount(n) end
		elseif lastCount then
			lastCount = nil
			hideCount()
		end
		local pulse = 0.5 + 0.5 * math.cos(now * math.pi * 4)
		local target
		if warnOn then
			target = 0.1 + 0.4 * pulse
			fade = 0
		elseif sliding then
			target = 0.3
			fade = 0
		elseif rimOn then
			fade += dt
			target = math.min(1, 0.3 + 0.7 * fade / 0.6)
		end
		if not target then return end
		if not rimOn then
			rimOn = true
			ready = buildRims()
		end
		if not ready then rimOn = false return end
		local col = warnOn and GOLD:Lerp(HOT, pulse) or GOLD
		local k = 0
		for _, r in ipairs(rims) do
			local cap = r.cap
			local hidden = (not cap.Parent) or (not r.model.Parent) or downed(r.model)
			local tr = hidden and 1 or (math.floor(target * 50 + 0.5) / 50)
			local p = cap.Position
			local y = p.Y + cap.Size.Y / 2 + 0.1
			for i, b in ipairs(r.bars) do
				k += 1
				if r.tr ~= tr then b.Transparency = tr end
				if not hidden then b.Color = col end
				local s = SIDE[i] * r.h
				rimCFs[k] = CFrame.new(p.X + s.X, y, p.Z + s.Z)
			end
			r.tr = tr
		end
		pcall(function() Workspace:BulkMoveTo(rimParts, rimCFs, Enum.BulkMoveMode.FireCFrameChanged) end)
		if target >= 1 then
			rimOn = false
			for _, r in ipairs(rims) do
				for _, b in ipairs(r.bars) do b.Transparency = 1 end
				r.tr = 1
			end
		end
	end)
end

---------------------------------------------------------------------------------------------------------------------
-- test-only side camera (creator / SOP_Tester8)
---------------------------------------------------------------------------------------------------------------------
local CREATOR_ID = <owner user id>
if player.UserId == CREATOR_ID or player.Name == "SOP_Tester8" then
	local camCF = nil
	camOn = function(on)
		local cam = Workspace.CurrentCamera
		if not cam then return end
		pcall(function() RunService:UnbindFromRenderStep("ClosingPillarsTestCam") end)
		if not on then camCF = nil cam.CameraType = Enum.CameraType.Custom return end
		local char = player.Character
		local root = char and char:FindFirstChild("HumanoidRootPart")
		local mid = arena:FindFirstChild("MiddlePillar")
		if not (root and mid) then return end
		local c = mid:GetPivot().Position
		local p = root.Position
		local inward = Vector3.new(c.X - p.X, 0, c.Z - p.Z)
		if inward.Magnitude < 1 then return end
		inward = inward.Unit
		local side = Vector3.new(-inward.Z, 0, inward.X)
		local at = p + inward * 30 - Vector3.new(0, 10, 0)
		camCF = CFrame.lookAt(p + side * 95 - inward * 25 + Vector3.new(0, 45, 0), at)
		cam.CameraType = Enum.CameraType.Scriptable
		-- after every other camera script, every frame, so nothing pulls it back while it is on
		RunService:BindToRenderStep("ClosingPillarsTestCam", Enum.RenderPriority.Last.Value + 1, function()
			if camCF then
				if cam.CameraType ~= Enum.CameraType.Scriptable then cam.CameraType = Enum.CameraType.Scriptable end
				cam.CFrame = camCF
			end
		end)
	end
end
````

## s0440-part-1

Path: `StarterPlayer/StarterPlayerScripts/CollapseChoicesClient.client.lua`

Class: LocalScript. Source line 1; part 1 of 1. Full script SHA-256: `a26c4557c7f699c53ef4d1c454788f7e55fd72e84e3d367ddd86f75185383963`.

````lua
-- Reads actual server protection selection. No target arrows, route promise, layout or gameplay writes.
local Players=game:GetService("Players")
local RS=game:GetService("ReplicatedStorage")
local Workspace=game:GetService("Workspace")
local RunService=game:GetService("RunService")
local player=Players.LocalPlayer
local Cue=require(RS:WaitForChild("ItemSystem"):WaitForChild("CollapseCue"))
local arena=Workspace:WaitForChild("Arena",30)
if not player or not arena then return end
local function makeRoot()
 local folder=Instance.new("Folder")
 folder.Name="SOPCollapseChoices"
 folder.Parent=Workspace.CurrentCamera or Workspace
 return folder
end
local rootFolder=makeRoot()
local views={}
local function remove(model)
 local view=views[model]
 if view then view.folder:Destroy();views[model]=nil end
end
local function clear()
 for model in pairs(views)do remove(model)end
end
local function topPart(model)
 local best,topY
 for _,part in ipairs(model:GetDescendants())do
  if part:IsA("BasePart")and part.CanCollide and part.CFrame.UpVector.Y>.95 then
   local y=part.Position.Y+part.Size.Y*.5
   if not topY or y>topY then best,topY=part,y end
  end
 end
 return best
end
local function make(model,top)
 local folder=Instance.new("Folder");folder.Name=model.Name;folder.Parent=rootFolder
 local view={folder=folder,top=top,parts={},size=top.Size}
 for _,segment in ipairs(Cue.segments(top.Size))do
  local p=Instance.new("Part");p.Name="DelayBracket";p.Size=segment.size;p.Anchored=true
  p.CanCollide=false;p.CanQuery=false;p.CanTouch=false;p.CastShadow=false
  p.Material=Enum.Material.Neon;p.Color=Cue.COLOR;p.Transparency=.25;p.Parent=folder
  table.insert(view.parts,{part=p,offset=segment.position})
 end
 local anchor=Instance.new("Part");anchor.Name="Meaning";anchor.Size=Vector3.new(.1,.1,.1);anchor.Transparency=1
 anchor.Anchored=true;anchor.CanCollide=false;anchor.CanQuery=false;anchor.CanTouch=false;anchor.Parent=folder
 local gui=Instance.new("BillboardGui");gui.Name="CollapseOnly";gui.Adornee=anchor
 gui.Size=UDim2.fromOffset(268,43);gui.AlwaysOnTop=false;gui.MaxDistance=180;gui.LightInfluence=0;gui.Parent=anchor
 local title=Instance.new("TextLabel");title.Size=UDim2.new(1,0,0,22);title.BackgroundTransparency=1
 title.TextColor3=Cue.COLOR;title.TextStrokeColor3=Color3.fromRGB(21,25,30);title.TextStrokeTransparency=.1
 title.Font=Enum.Font.GothamBold;title.TextSize=14;title.Parent=gui
 local sub=title:Clone();sub.Position=UDim2.fromOffset(0,22);sub.Size=UDim2.new(1,0,0,18);sub.Font=Enum.Font.GothamMedium
 sub.TextSize=10;sub.TextColor3=Color3.fromRGB(244,230,205);sub.Parent=gui
 view.anchor=anchor;view.gui=gui;view.title=title;view.sub=sub;views[model]=view
 return view
end
local function update()
 if not rootFolder.Parent then clear();rootFolder=makeRoot()end
 local char=player.Character
 local hum=char and char:FindFirstChildOfClass("Humanoid")
 local root=char and char:FindFirstChild("HumanoidRootPart")
 local inRound=player:GetAttribute("InRound")==true and hum and hum.Health>0 and root~=nil
 local pct=tonumber(Workspace:GetAttribute("SOPWaterPct"))
 local startsAt=Workspace:GetAttribute("SOPCollapseCueStartsAt")
 local untilPct=Workspace:GetAttribute("SOPCollapseCueUntil")
 local seen={}
 local labelModel,labelDistance=nil,math.huge
 if inRound then for _,model in ipairs(arena:GetChildren())do
  if model:IsA("Model")and model.Name:match("^Outer%d+$")and Cue.active(inRound,pct,startsAt,untilPct,model:GetAttribute("SOPCollapseProtected"),model:GetAttribute("SOPCollapsing"),model:GetAttribute("SOPCollapsed"))then
   local view=views[model];local top=view and view.top
   if not top or not top.Parent or not top.CanCollide then remove(model);view=nil;top=topPart(model)end
   if top then
    if view and view.size~=top.Size then remove(model);view=nil end
    view=view or make(model,top);seen[model]=true
    for _,entry in ipairs(view.parts)do entry.part.CFrame=top.CFrame*CFrame.new(entry.offset)end
    view.anchor.CFrame=top.CFrame*CFrame.new(0,top.Size.Y*.5+2,0)
    view.title.Text,view.sub.Text=Cue.label(untilPct)
    local distance=(top.Position-root.Position).Magnitude
    if distance<labelDistance or (distance==labelDistance and (not labelModel or model.Name<labelModel.Name))then
     labelModel,labelDistance=model,distance
    end
   end
  end
 end end
 -- One explanation label prevents overlapping billboard text between the protected pair.
 for model,view in pairs(views)do
  if not seen[model]then remove(model)else view.gui.Enabled=model==labelModel end
 end
 if Workspace.CurrentCamera and rootFolder.Parent~=Workspace.CurrentCamera then rootFolder.Parent=Workspace.CurrentCamera end
end
local elapsed=0
RunService.Heartbeat:Connect(function(dt)
 elapsed+=dt
 if elapsed<.1 then return end
 elapsed=0;update()
end)
player.CharacterRemoving:Connect(clear)
player:GetAttributeChangedSignal("InRound"):Connect(function()if player:GetAttribute("InRound")~=true then clear()end end)
Workspace:GetAttributeChangedSignal("SOPWaterPct"):Connect(function()if Workspace:GetAttribute("SOPWaterPct")==nil then clear()end end)
script.Destroying:Connect(function()clear();rootFolder:Destroy()end)
````
