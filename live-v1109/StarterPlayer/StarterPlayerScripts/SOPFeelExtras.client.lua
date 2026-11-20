-- SOPFeelExtras (StarterPlayerScripts, LocalScript) - assistant, Nov 10 2026 overnight, SOP Test. CLIENT LOOK/SOUND ONLY.
-- Owner, Nov 9 10:57 PM: "Add SFX, some VFX if needed, animations etc to everything to make it all good and clean for the items,
-- lobby GUI, everything basically in the game". The v287 sound pass + the v944 feel pass already cover panels, buttons, hits,
-- rolls, claims, purchases, countdown and the win. This fills the gaps the Nov 10 audit found (files/game/overnight-nov10/SFX_VFX.md):
--  * ITEM EQUIP: picking an item from the hotbar (Backpack -> hand) gives a short equip tick. All 13 round items were silent there
--    (their equip hooks are empty). An item that lands straight in your hand (the 5 s give) already has its pickup sound: skipped.
--  * LUCK OBBY: a hop whoosh when the entry / exit circle moves you, a chime + gold ring at the halfway checkpoint, a soft swoosh +
--    sparkle when a fall is caught and you are put back.
--  * 2x LUCK ORB: holding its prompt = a soft charge-up (stops when you let go); taking it = a magic chime + a burst of
--    sparkles in the orb's own colour + a ring + a soft edge glow.
--  * QUEST DONE: when a daily quest's bar fills (DailyQuestUpdate), a bell + chime and a gold ring on the Quests tab. A quest
--    finished during a round chimes once you are back in the lobby (the Quests tab is hidden in rounds).
--  * CENTRE LOOT: the gold orb on the middle pillar now chimes and pops in when it appears; whoever grabs it gets a sparkle
--    burst + pickup sound where it was (and a gold edge glow if it was YOU). An orb that times out just fades in a small poof.
--  * SPECTATE: a soft whoosh when the spectate camera moves to another fighter.
-- It only LISTENS (attributes the game already sets, remotes' answers to this client, objects appearing / leaving). It sends
-- nothing, changes no item, cooldown, knockback, odds, price, reward or data. Every sound is an id the game already uses
-- (SOPAudio.LIB / ItemDefs.Sounds), played through SOPAudio's mix (Settings: Game / Effects / UI volume, UI Sounds switch).
-- Every 3D effect is a local part under the camera (nobody else's screen, never collides, never queried) and is destroyed
-- within ~1.5 s. Settings: Disable Visual Effects = sounds only; Low Detail Mode = 40 % of the sparkles; Particles Low = half; Reduced Motion = no edge glow.
-- OFF SWITCHES: disable this LocalScript (everything), or add a BoolValue ReplicatedStorage.FeelExtras = false (everything), or
-- give that BoolValue an attribute Equip / Obby / Orb / Quest / Loot / Spectate = false (that part only).
local Players = game:GetService("Players")
local RS = game:GetService("ReplicatedStorage")
local Workspace = game:GetService("Workspace")
local TweenService = game:GetService("TweenService")
local Debris = game:GetService("Debris")

local player = Players.LocalPlayer
if not player then return end
local okF, F = pcall(function() return require(RS:WaitForChild("SOPFeelCore", 20)) end)
if not okF or type(F) ~= "table" then return end

local X = { count = {} }
_G.SOPFeelExtras = X -- (test handle)
local function bump(k) X.count[k] = (X.count[k] or 0) + 1 end
local function on(part)
	local v = RS:FindFirstChild("FeelExtras")
	if v and v:IsA("BoolValue") then
		if v.Value == false then return false end
		if part and v:GetAttribute(part) == false then return false end
	end
	return true
end
local function id(n) return "rbxassetid://" .. tostring(n) end
X.EQUIP = id(17208323435) -- ItemDefs.Sounds.Equip
X.PICKUP = id(17208319162) -- ItemDefs.Sounds.Pickup
X.GOLD = Color3.fromHex("F5B73B")
X.SPARK = "rbxasset://textures/particles/sparkles_main.dds" -- built-in Roblox texture (no upload)
local function snd(key, vol, kind, opt) bump("snd") return F.sound(key, vol, kind or "SFX", opt) end

-- ===================== tiny 3D effects (local parts under the camera, cleaned up) =====================
local fxFolder
local function folder()
	if fxFolder and fxFolder.Parent then return fxFolder end
	fxFolder = Instance.new("Folder")
	fxFolder.Name = "SOPFeelExtrasFX"
	local f = fxFolder
	if not pcall(function() f.Parent = Workspace.CurrentCamera or Workspace end) then
		if not pcall(function() f.Parent = Workspace end) then fxFolder = nil return nil end
	end
	return fxFolder
end
local function part(shape, color, cf, size, trans)
	local p = Instance.new("Part")
	p.Name = "FX"
	p.Anchored, p.CanCollide, p.CanQuery, p.CanTouch, p.CastShadow = true, false, false, false, false
	p.Shape = shape
	p.Material = Enum.Material.Neon
	p.Color = color
	p.Size = size
	p.CFrame = cf
	p.Transparency = trans
	return p
end
X.live = 0
local function track(p, life)
	X.live += 1
	Debris:AddItem(p, life)
	p.AncestryChanged:Connect(function(_, par) if par == nil then X.live -= 1 end end)
end
function X.sparkle(pos, color, n, speed, size)
	if F.vfxOff() or typeof(pos) ~= "Vector3" then return 0 end
	n = (n or 14) * (F.lowDetail() and 0.4 or 1)
	if player:GetAttribute("ParticleQuality") == "Low" then n *= 0.5 end -- Settings > Particles Low
	n = math.floor(n)
	if n <= 0 then return 0 end
	local p = part(Enum.PartType.Block, color or X.GOLD, CFrame.new(pos), Vector3.new(0.2, 0.2, 0.2), 1)
	local e = Instance.new("ParticleEmitter")
	e.Texture = X.SPARK
	e.Rate = 0
	e.Lifetime = NumberRange.new(0.35, 0.75)
	local sp = speed or 8
	e.Speed = NumberRange.new(sp, sp * 1.6)
	e.SpreadAngle = Vector2.new(180, 180)
	e.Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, size or 0.6), NumberSequenceKeypoint.new(1, 0) })
	e.Transparency = NumberSequence.new(0, 1)
	e.Color = ColorSequence.new(color or X.GOLD)
	e.LightEmission = 0.8
	e.Drag = 4
	e.Acceleration = Vector3.new(0, -6, 0)
	e.Parent = p
	local fo = folder()
	if not fo then p:Destroy() return 0 end
	p.Parent = fo
	track(p, 1.2)
	e:Emit(n)
	bump("sparkle")
	return n
end
-- a flat glowing disc at pos that widens and fades (r0 -> r1 studs over t)
function X.ring(pos, color, r0, r1, t)
	if F.vfxOff() or typeof(pos) ~= "Vector3" then return false end
	local flat = CFrame.Angles(0, 0, math.rad(90))
	local p = part(Enum.PartType.Cylinder, color or X.GOLD, CFrame.new(pos) * flat, Vector3.new(0.12, r0 * 2, r0 * 2), 0.3)
	local fo = folder()
	if not fo then p:Destroy() return false end
	p.Parent = fo
	t = t or 0.45
	TweenService:Create(p, TweenInfo.new(t, Enum.EasingStyle.Quad, Enum.EasingDirection.Out),
		{ Size = Vector3.new(0.04, r1 * 2, r1 * 2), Transparency = 1 }):Play()
	track(p, t + 0.1)
	bump("ring")
	return true
end
-- a glow ball that pops from s0 to s1 studs and fades
function X.glow(pos, color, s0, s1, t, a0)
	if F.vfxOff() or typeof(pos) ~= "Vector3" then return false end
	local p = part(Enum.PartType.Ball, color or Color3.new(1, 1, 1), CFrame.new(pos), Vector3.one * s0, a0 or 0.4)
	local fo = folder()
	if not fo then p:Destroy() return false end
	p.Parent = fo
	t = t or 0.35
	TweenService:Create(p, TweenInfo.new(t, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), { Size = Vector3.one * s1, Transparency = 1 }):Play()
	track(p, t + 0.1)
	bump("glow")
	return true
end
local function myRoot()
	local c = player.Character
	return c and c:FindFirstChild("HumanoidRootPart")
end
local function feet()
	local r = myRoot()
	return r and (r.Position - Vector3.new(0, 2.7, 0)) or nil
end
local function inRound() return player:GetAttribute("InRound") == true end

-- ===================== 1. item equip (hotbar -> hand) =====================
local seen = setmetatable({}, { __mode = "k" })
local lastEquip = 0
local function isItem(t) return t:IsA("Tool") and t:GetAttribute("ItemId") ~= nil end
function X.onHand(t)
	if not isItem(t) or not on("Equip") then return false end
	if not seen[t] then seen[t] = true return false end -- landed straight in the hand: the pickup sound already played
	local now = os.clock()
	if now - lastEquip < 0.12 then return false end
	lastEquip = now
	bump("equip")
	snd(X.EQUIP, 0.32, "SFX", { var = 0.05, gap = 0.1 })
	return true
end
local function hookBackpack(bp)
	if not bp then return end
	for _, t in ipairs(bp:GetChildren()) do if isItem(t) then seen[t] = true end end
	bp.ChildAdded:Connect(function(t) if isItem(t) then seen[t] = true end end)
end
local function hookChar(char)
	for _, t in ipairs(char:GetChildren()) do if isItem(t) then seen[t] = true end end
	char.ChildAdded:Connect(function(t) if t:IsA("Tool") then X.onHand(t) end end)
end
hookBackpack(player:FindFirstChildOfClass("Backpack"))
player.ChildAdded:Connect(function(c) if c:IsA("Backpack") then hookBackpack(c) end end)
if player.Character then hookChar(player.Character) end
player.CharacterAdded:Connect(hookChar)

-- ===================== 2. luck obby =====================
local lastHop = 0
function X.obbyHop(entering)
	if not on("Obby") or inRound() then return false end
	local now = os.clock()
	if now - lastHop < 0.8 then return false end
	lastHop = now
	bump(entering and "obbyIn" or "obbyOut")
	snd("ClothWhoosh", 0.35, "SFX", { var = 0.05 })
	snd("Boing", 0.18, "SFX", { speed = entering and 1.2 or 1.0, var = 0.03 })
	task.delay(0.12, function()
		local p = feet()
		if p then X.ring(p, Color3.new(1, 1, 1), 1.2, 4.5, 0.35) X.sparkle(p + Vector3.new(0, 1, 0), X.GOLD, 10, 6, 0.5) end
	end)
	return true
end
local wasOn = player:GetAttribute("LuckObbyOn") == true
player:GetAttributeChangedSignal("LuckObbyOn"):Connect(function()
	local nowOn = player:GetAttribute("LuckObbyOn") == true
	if nowOn ~= wasOn then X.obbyHop(nowOn) end
	wasOn = nowOn
end)
local lastCP = tonumber(player:GetAttribute("LuckObbyCP")) or 0
function X.obbyCheckpoint()
	if not on("Obby") then return false end
	bump("obbyCP")
	snd("Chime", 0.4, "SFX", { var = 0 })
	snd("BellDing", 0.22, "SFX", { var = 0, speed = 1.1 })
	local p = feet()
	if p then
		X.ring(p, X.GOLD, 1.5, 7, 0.5)
		X.sparkle(p + Vector3.new(0, 1.5, 0), X.GOLD, 18, 9, 0.6)
	end
	return true
end
player:GetAttributeChangedSignal("LuckObbyCP"):Connect(function()
	local cp = tonumber(player:GetAttribute("LuckObbyCP")) or 0
	if cp > lastCP and cp > 0 then X.obbyCheckpoint() end
	lastCP = cp
end)
local lastFalls = tonumber(player:GetAttribute("LuckObbyFalls")) or 0
function X.obbyCaught()
	if not on("Obby") then return false end
	bump("obbyFall")
	snd("MagicSwoosh", 0.28, "SFX", { var = 0.04 })
	task.delay(0.1, function()
		local p = feet()
		if p then X.glow(p + Vector3.new(0, 2.5, 0), Color3.new(1, 1, 1), 2, 7, 0.4, 0.5) X.sparkle(p + Vector3.new(0, 2, 0), Color3.new(1, 1, 1), 12, 7, 0.5) end
	end)
	return true
end
player:GetAttributeChangedSignal("LuckObbyFalls"):Connect(function()
	local n = tonumber(player:GetAttribute("LuckObbyFalls")) or 0
	if n > lastFalls then X.obbyCaught() end
	lastFalls = n
end)

-- ===================== 3. the 2x Luck orb =====================
local orbPart = nil
task.spawn(function()
	local obby = Workspace:WaitForChild("SOPLuckObby", 60)
	local m = obby and obby:WaitForChild("LuckOrb", 10)
	orbPart = m and m:WaitForChild("Orb", 10)
end)
function X.orbGranted()
	if not on("Orb") then return false end
	bump("orb")
	snd("Rare", 0.42, "SFX", { var = 0 })
	snd("Chime", 0.32, "SFX", { var = 0 })
	local pos = (orbPart and orbPart:IsA("BasePart") and orbPart.Position) or nil
	local col = (orbPart and orbPart:IsA("BasePart") and orbPart.Color) or Color3.fromRGB(90, 230, 120)
	if pos then
		X.glow(pos, col, 3, 11, 0.45, 0.35)
		X.sparkle(pos, col, 30, 14, 0.8)
		X.sparkle(pos, X.GOLD, 12, 10, 0.5)
		X.ring(pos - Vector3.new(0, 2, 0), col, 2, 12, 0.55)
	end
	if not F.reduced() then pcall(F.edge, col, 0.22, 0.7) end
	return true
end
-- holding the orb's "2x Luck" prompt: a soft charge-up that stops the moment you let go (the server's answer then chimes)
local holdSnd = nil
local function stopHold()
	local s = holdSnd
	holdSnd = nil
	if s and s.Parent then
		pcall(function() TweenService:Create(s, TweenInfo.new(0.12), { Volume = 0 }):Play() end)
		Debris:AddItem(s, 0.2)
	end
end
X.stopHold = stopHold
function X.holdBegan()
	stopHold()
	if not on("Orb") then return false end
	bump("orbHold")
	holdSnd = snd("Charge", 0.2, "SFX", { var = 0, life = 3, gap = 0.05 })
	return true
end
task.spawn(function()
	local t0 = os.clock()
	while not orbPart and os.clock() - t0 < 75 do task.wait(1) end
	local att = orbPart and orbPart:WaitForChild("PromptAttachment", 10)
	local pr = att and att:WaitForChild("LuckPrompt", 10)
	if not (pr and pr:IsA("ProximityPrompt")) then return end
	pr.PromptButtonHoldBegan:Connect(function() X.holdBegan() end)
	pr.PromptButtonHoldEnded:Connect(stopHold)
	pr.Triggered:Connect(stopHold)
	pr.PromptHidden:Connect(stopHold)
end)
task.spawn(function()
	local ev = RS:WaitForChild("SOPLuckOrbEvent", 30)
	if ev then ev.OnClientEvent:Connect(function(kind) if kind == "granted" then X.orbGranted() end end) end
end)

-- ===================== 4. quest done =====================
local doneIds, primed, pendingQuest = {}, false, false
local function questTab()
	local pg = player:FindFirstChildOfClass("PlayerGui")
	local g = pg and pg:FindFirstChild("QuestsGUI")
	local c = g and g:FindFirstChild("Container")
	if not c then return nil end
	local best
	for _, d in ipairs(c:GetDescendants()) do
		if d:IsA("GuiButton") and d.Visible and d.AbsoluteSize.X > 4 and d.AbsoluteSize.X < 200 then
			if not best or d.AbsolutePosition.X < best.AbsolutePosition.X then best = d end
		end
	end
	return best
end
function X.questChime()
	if not on("Quest") then return false end
	if inRound() then pendingQuest = true return false end
	pendingQuest = false
	bump("quest")
	snd("BellDing", 0.32, "UI", { var = 0 })
	task.delay(0.18, function() snd("Chime", 0.26, "UI", { var = 0 }) end)
	local t = questTab()
	if t then
		local sg = t:FindFirstAncestorOfClass("ScreenGui")
		local gi = (sg and sg.IgnoreGuiInset) and Vector2.zero or game:GetService("GuiService"):GetGuiInset()
		local c = t.AbsolutePosition + t.AbsoluteSize / 2 + gi
		pcall(F.ring, c, X.GOLD, 120, 0.45)
	end
	return true
end
function X.onQuests(data)
	if type(data) ~= "table" then return 0 end
	local fresh = 0
	for _, q in ipairs(data) do
		if type(q) == "table" and q.id ~= nil then
			local goal = math.max(tonumber(q.goal) or 1, 1)
			local done = (tonumber(q.progress) or 0) >= goal and q.claimed ~= true
			local k = tostring(q.id)
			if done and not doneIds[k] then fresh += 1 end
			doneIds[k] = done or (q.claimed == true and doneIds[k]) or nil
		end
	end
	local wasPrimed = primed
	primed = true
	if wasPrimed and fresh > 0 then X.questChime() end -- the first list after joining only sets the baseline
	return fresh
end
task.spawn(function()
	local ev = RS:WaitForChild("DailyQuestUpdate", 30)
	-- GuiFixNov11b (the owner, Nov 11 7:41 PM: "it said no quests available"): the server sends the quest list ONCE on join; this
	-- script starts before the Quests menu, so it was the only one to get that first list and the menu showed "No quests right
	-- now!". The latest list is kept in `shared` for the menu to read. Read-only copy; nothing is sent anywhere.
	if ev then ev.OnClientEvent:Connect(function(data)
		local b = RS:FindFirstChild("GuiFixNov11b")
		if b and b.Value == true and type(data) == "table" then shared.SOPQuestList = data end
		pcall(X.onQuests, data)
	end) end
end)
player:GetAttributeChangedSignal("InRound"):Connect(function()
	if not inRound() and pendingQuest then task.delay(1.5, function() if not inRound() and pendingQuest then X.questChime() end end) end
end)

-- ===================== 5. centre loot orb =====================
local function bodyNear(pos, r)
	local best, bestD = nil, r
	local function check(m)
		local root = m and m:FindFirstChild("HumanoidRootPart")
		local hum = m and m:FindFirstChildOfClass("Humanoid")
		if root and hum and hum.Health > 0 then
			local d = (root.Position - pos).Magnitude
			if d <= bestD then best, bestD = m, d end
		end
	end
	for _, p in ipairs(Players:GetPlayers()) do check(p.Character) end
	local bots = Workspace:FindFirstChild("Bots")
	if bots then for _, b in ipairs(bots:GetChildren()) do if b:IsA("Model") then check(b) end end end
	return best
end
function X.lootSpawn(orb)
	if not on("Loot") then return false end
	local pos = orb.Position
	bump("lootIn")
	snd("MagicSwoosh", 0.3, "SFX", { at = orb, var = 0.03 })
	snd("Chime", 0.32, "SFX", { at = orb, var = 0 })
	X.glow(pos, X.GOLD, 1, 9, 0.4, 0.3)
	X.sparkle(pos, X.GOLD, 16, 10, 0.6)
	return true
end
X.LOOT_LIFE = 15 -- CenterLootSpawner removes an unclaimed orb after 15 s
function X.lootGone(pos, age)
	if not on("Loot") or typeof(pos) ~= "Vector3" then return nil end
	local who = ((age or 0) < X.LOOT_LIFE - 0.4) and bodyNear(pos, 8) or nil
	if who then
		bump("lootClaim")
		snd(X.PICKUP, 0.5, "SFX", { at = pos, var = 0.03 })
		X.sparkle(pos, X.GOLD, 26, 14, 0.7)
		X.ring(pos - Vector3.new(0, 2, 0), X.GOLD, 1.5, 9, 0.45)
		if who == player.Character then
			snd("Success", 0.35, "SFX", { var = 0 })
			if not F.reduced() then pcall(F.edge, X.GOLD, 0.25, 0.6) end
			return "me"
		end
		return "other"
	end
	bump("lootExpire")
	X.sparkle(pos, Color3.new(1, 1, 1), 8, 5, 0.4)
	return "expired"
end
local function hookLoot(o)
	if o.Name ~= "CenterLoot" or not o:IsA("BasePart") then return end
	local pos, born = o.Position, os.clock()
	task.defer(function() if o.Parent then pcall(X.lootSpawn, o) end end)
	o.AncestryChanged:Connect(function(_, par)
		if par == nil then pcall(X.lootGone, pos, os.clock() - born) end
	end)
end
Workspace.ChildAdded:Connect(hookLoot)
for _, o in ipairs(Workspace:GetChildren()) do if o.Name == "CenterLoot" then hookLoot(o) end end

-- ===================== 6. spectate: camera moves to another fighter =====================
task.spawn(function()
	local pg = player:WaitForChild("PlayerGui", 20)
	local sg = pg and pg:WaitForChild("SpectateGUI", 30)
	local main = sg and sg:WaitForChild("Main", 10)
	if not main then return end
	local last, lastAt = main:GetAttribute("TargetKey"), 0
	main:GetAttributeChangedSignal("TargetKey"):Connect(function()
		local k = main:GetAttribute("TargetKey")
		if k == nil or k == last then last = k return end
		last = k
		if not on("Spectate") then return end
		local now = os.clock()
		if now - lastAt < 0.35 then return end
		lastAt = now
		bump("spectate")
		snd("MagicSwoosh", 0.18, "UI", { var = 0.05, speed = 1.15 })
	end)
end)

