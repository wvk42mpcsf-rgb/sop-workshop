-- AnimsNov11Client (assistant, Nov 11 2026, SOP Test): the client half of the Nov 11 keyframed animations (the owner 11:25 AM Nov 11:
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
