# v1398 source pack 57

Dated Nov 29, 2026 reference, exported Nov 29. Not the current game. Redacted placeholders must never be deployed. These are excerpts from separate scripts, not one executable file. Use the script index to find every part and its original path. No code has been changed.

## s0537-part-1

Path: `StarterPlayer/StarterPlayerScripts/SOPDistantWaterNov15.client.lua`

Class: LocalScript. Source line 1; part 1 of 1. Full script SHA-256: `648200e7df0881ed4404e820df4b92db2308ae3811171a6ad07bee33ca5912b9`.

````lua
-- Native water remains visible inside the arena. Only the far, non-playable horizon is a flat fill.
-- No Glass layers, collision, touch, queries, shadow, remotes, terrain writes or per-frame movement.
local Workspace = game:GetService("Workspace")
local RS = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local enabled = RS:WaitForChild("ArenaLookNov10", 15)
local v2 = RS:WaitForChild("ArenaLookNov10b", 15)
if not (enabled and enabled.Value and v2 and v2.Value) then return end
local CX, CZ, INNER, NATIVE_FAR, FAR = 200, 0, 360, 2048, 6784
local folder = Instance.new("Folder")
folder.Name = "SOPDistantWaterNov15"
local parts = {}
local function ring(inner, outer, floodOnly)
 local tiles = {}
 for _,s in ipairs({{-outer,outer,inner,outer},{-outer,outer,-outer,-inner},{inner,outer,-inner,inner},{-outer,-inner,-inner,inner}}) do
  local nx=math.ceil((s[2]-s[1])/2048)
  local nz=math.ceil((s[4]-s[3])/2048)
  for i=0,nx-1 do for j=0,nz-1 do
   local x0=s[1]+(s[2]-s[1])*i/nx
   local x1=s[1]+(s[2]-s[1])*(i+1)/nx
   local z0=s[3]+(s[4]-s[3])*j/nz
   local z1=s[3]+(s[4]-s[3])*(j+1)/nz
   tiles[#tiles+1]={(x0+x1)/2,(z0+z1)/2,x1-x0,z1-z0}
  end end
 end
 for _,s in ipairs(tiles) do
  local p=Instance.new("Part")
  p.Name=floodOnly and "FloodHorizon" or "FarHorizon"
  p.Anchored=true; p.CanCollide=false; p.CanTouch=false; p.CanQuery=false; p.CastShadow=false
  p.Material=Enum.Material.SmoothPlastic; p.Reflectance=0
  p.Size=Vector3.new(s[3],.2,s[4]); p.CFrame=CFrame.new(CX+s[1],-.12,CZ+s[2])
  p.Transparency=floodOnly and 1 or 0
  p.Color=Workspace.Terrain.WaterColor
  p.Parent=folder
  table.insert(parts,{part=p,floodOnly=floodOnly,x=CX+s[1],z=CZ+s[2]})
 end
end
ring(INNER,NATIVE_FAR,true)
ring(NATIVE_FAR,FAR,false)
folder.Parent=Workspace
local function recolor()
 for _,e in ipairs(parts) do e.part.Color=Workspace.Terrain.WaterColor end
end
Workspace.Terrain:GetPropertyChangedSignal("WaterColor"):Connect(recolor)
local rings={}; local pending=false; local lastY=nil
local function refresh()
 pending=false
 local top=0
 for p in pairs(rings) do
  if p.Parent then top=math.max(top,p.Position.Y+p.Size.Y/2) else rings[p]=nil end
 end
 -- Match WaterTerrain's grid, never the continuously moving kill plane.
 local y=math.max(0,math.floor(top/4+.5)*4)
 if y==lastY then return end
 lastY=y
 for _,e in ipairs(parts) do
  e.part.CFrame=CFrame.new(e.x,y-.12,e.z)
  e.part.Transparency=e.floodOnly and (y>0 and 0 or 1) or 0
 end
end
local function queue() if not pending then pending=true;task.defer(refresh) end end
local function hook(p)
 if rings[p] or not p:IsA("BasePart") or p.Name~="RisingWaterRing" then return end
 rings[p]=true
 p:GetPropertyChangedSignal("CFrame"):Connect(queue)
 p:GetPropertyChangedSignal("Size"):Connect(queue)
 p.AncestryChanged:Connect(queue)
 queue()
end
local function watch(holder)
 for _,p in ipairs(holder:GetChildren()) do hook(p) end
 holder.ChildAdded:Connect(hook)
end
watch(Workspace)
local arena=Workspace:FindFirstChild("Arena") or Workspace:WaitForChild("Arena",30)
if arena then watch(arena) end
queue()
````

## s0538-part-1

Path: `StarterPlayer/StarterPlayerScripts/SOPFeelAbility.client.lua`

Class: LocalScript. Source line 1; part 1 of 1. Full script SHA-256: `bcef4b4540039d5a593b07e2570a2cdc8d141214450ed01b22a0d641bc891c0e`.

````lua
-- SOPFeelAbility (StarterPlayerScripts, LocalScript) - Tab, v944 "juice everything" pass, Nov 9 2026. CLIENT LOOK ONLY.
-- Already in the game and unchanged: AbilityFeel (press squish on the blessing button, a punch when it fires, a gold ring
-- when it is ready again, a shake on "No target!") and SOPKitSoundFeel / the blessings' own sounds.
-- This ADDS the screen layer the moment your blessing actually fires (UseKitAbility's answer to you with a cooldown and no
-- fail message; KitAbilityUI / SOPActionHUD are locked and not edited): a short screen-edge pulse in your blessing's
-- rarity colour, a small FOV punch and a tiny camera nudge. Ability logic, numbers and cooldowns are untouched.
-- Settings: Camera Shake off / Reduced Motion = no FOV/nudge; Disable Visual Effects = no pulse. ROLLBACK: delete.
local Players = game:GetService("Players")
local RS = game:GetService("ReplicatedStorage")
local player = Players.LocalPlayer
if not player then return end
local F = require(RS:WaitForChild("SOPFeelCore", 20))

local RAR = { kangaroo = "COMMON", flash = "COMMON", tank = "COMMON", swimmer = "RARE", hotpotato = "RARE", sloth = "RARE",
	phantom = "EPIC", webshooter = "EPIC", builderman = "EPIC", keyboardwarrior = "LEGENDARY", phoenix = "LEGENDARY",
	judas = "LEGENDARY", berserker = "MYTHICAL", infinity = "MYTHICAL", necromancer = "MYTHICAL", seraph = "CELESTIAL",
	chronos = "CELESTIAL" }
local function colorOf(kit)
	local k = string.lower(string.gsub(tostring(kit or ""), "[%s_%-]", ""))
	for name, r in pairs(RAR) do if string.find(k, name, 1, true) then return F.RARITY[r], F.RANK[r] end end
	return F.GOLD, 2
end

local last = 0
task.spawn(function()
	local remote = RS:WaitForChild("UseKitAbility", 30)
	if not (remote and remote:IsA("RemoteEvent")) then return end
	remote.OnClientEvent:Connect(function(kitName, duration, failMsg)
		if failMsg then return end
		if type(duration) ~= "number" or duration <= 0 then return end
		local now = os.clock()
		if now - last < 0.3 then return end
		last = now
		local col, rk = colorOf(kitName or player:GetAttribute("CurrentKit"))
		F.edge(col, 0.28 + 0.03 * rk, 0.4)
		F.fov(2.5 + 0.3 * rk, 0.05, 0.3)
		F.kick(0.25)
	end)
end)
````

## s0539-part-1

Path: `StarterPlayer/StarterPlayerScripts/SOPFeelExtras.client.lua`

Class: LocalScript. Source line 1; part 1 of 1. Full script SHA-256: `e42e3586a41b8eba76f20cc612e4c8871c9658b8653e6d7edc008492f4a63521`.

````lua
-- SOPFeelExtras (StarterPlayerScripts, LocalScript) - Tab, Nov 10 2026 overnight, SOP Test. CLIENT LOOK/SOUND ONLY.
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

````

## s0540-part-1

Path: `StarterPlayer/StarterPlayerScripts/SOPFeelHits.client.lua`

Class: LocalScript. Source line 1; part 1 of 1. Full script SHA-256: `ecbef1aa91d0f1f9fc2df13815257507d54807c70d8b2af6f3fff355497ecea0`.

````lua
-- SOPFeelHits (StarterPlayerScripts, LocalScript) - Tab, v944 "juice everything" pass, Nov 9 2026. CLIENT LOOK/SOUND ONLY.
-- Owner, Nov 9: hits must feel scary and punchy (no health bar: knock-off only, only the water kills; that stays).
-- Nothing here touches knockback, hits, physics, remotes, kill credit or who wins. Trigger = the server's KnockTag stamp
-- (LastHitTime / LastHitBy on the body), the same one ImpactFX, KnockoffFX and KillCam read; strength = how fast the body
-- is actually flying right after the hit (HumanoidRootPart horizontal speed).
--  * YOU GET HIT: a punchy body-impact thud, a red edge vignette + a quick white flash, a short camera shake scaled to the
--    hit (mild on phone), a small FOV punch on big hits, and while you fly fast: a wind whoosh + a white trail behind you.
--  * YOU HIT SOMEONE (blessing pushes; item hits already get ItemFeel's hit-stop/kick/sound, so they are skipped here when
--    you hold an item): a camera nudge + a short metal confirm tick.
--  * ANYONE knocked flying near you: a white trail behind their body while they fly (item knocks already have ItemJuice's
--    streak, so those are skipped). The hit sparks everyone sees are ImpactFX's (already in the game).
--  * YOU ARE ELIMINATED (water): the screen drains of colour for a beat, a heavy red vignette, a camera dip (FOV) and a low
--    power-down sting, on top of the existing ELIMINATED! banner, splash, drown shake and kill cam.
-- Settings: Camera Shake off / Reduced Motion = no shake/FOV; Disable Visual Effects = no vignette/flash/trail; Low Detail =
-- no trail. ROLLBACK: delete this LocalScript (place v943).
local Players = game:GetService("Players")
local RS = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local Lighting = game:GetService("Lighting")
local Workspace = game:GetService("Workspace")
local TweenService = game:GetService("TweenService")

local player = Players.LocalPlayer
if not player then return end
local F = require(RS:WaitForChild("SOPFeelCore", 20))

local function rootOf(m) return m and (m:FindFirstChild("HumanoidRootPart") or (m:IsA("Model") and m.PrimaryPart)) end
local function hSpeed(r)
	if not r then return 0 end
	local v = r.AssemblyLinearVelocity
	return math.sqrt(v.X * v.X + v.Z * v.Z), v
end
local function holdsItem(char) return char and char:FindFirstChildOfClass("Tool") ~= nil end
local function itemKnock(r) return r and r:FindFirstChild("SOPItemKnock") ~= nil end

-- ===== trails (one per body, made once, reused) =====
local TRAIL_MAX = 6
local trails = {} -- body -> { t = Trail, untilT }
local active = 0
local function trailFor(body, r)
	local e = trails[body]
	if e and e.t.Parent then return e end
	local a0 = Instance.new("Attachment") a0.Name = "SOPFeelTrailA" a0.Position = Vector3.new(0, 0.9, 0) a0.Parent = r
	local a1 = Instance.new("Attachment") a1.Name = "SOPFeelTrailB" a1.Position = Vector3.new(0, -0.9, 0) a1.Parent = r
	local t = Instance.new("Trail")
	t.Name = "SOPFeelTrail"
	t.Attachment0, t.Attachment1 = a0, a1
	t.Lifetime = 0.28
	t.MinLength = 0.2
	t.FaceCamera = true
	t.LightEmission = 0.6
	t.Color = ColorSequence.new(Color3.new(1, 1, 1), Color3.fromRGB(220, 235, 255))
	t.Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.25), NumberSequenceKeypoint.new(1, 1) })
	t.WidthScale = NumberSequence.new({ NumberSequenceKeypoint.new(0, 1), NumberSequenceKeypoint.new(1, 0.1) })
	t.Enabled = false
	t.Parent = r
	e = { t = t, on = false }
	trails[body] = e
	-- v952: the count is given back ONCE (the flying loop below used to give it back a second time -> the 6-trail cap drifted)
	body.AncestryChanged:Connect(function(_, p)
		if p then return end
		local cur = trails[body]
		if cur and cur.on then cur.on = false active = math.max(0, active - 1) end
		trails[body] = nil
	end)
	return e
end
-- This producer owns the temporary trail's desired state, even while settings hold it off.
local function setTrailEnabled(body, e, enabled)
 local t = e.t
 if not t.Parent then return end
 local hideOthers = player:GetAttribute("HideOthersFX") == true and body ~= player.Character
  and Players:GetPlayerFromCharacter(body) ~= nil
 local lowDetail = player:GetAttribute("LowDetailMode") == true
 local vfxOff = player:GetAttribute("DisableVisualEffects") == true
 for mark, held in pairs({ __SOPHideOthers = hideOthers, __origEnabled_LD = lowDetail, __origEnabled = vfxOff }) do
  if held or t:GetAttribute(mark) ~= nil then t:SetAttribute(mark, enabled) end
 end
 t.Enabled = enabled and not (hideOthers or lowDetail or vfxOff)
end
local function flyTrail(body)
	if F.lowDetail() then return end
	local r = rootOf(body)
	if not r or itemKnock(r) then return end
	local cam = Workspace.CurrentCamera
	if cam and (cam.CFrame.Position - r.Position).Magnitude > 160 then return end
	task.spawn(function()
		-- wait for the push to show up in the body's speed (at most ~0.2 s)
		local t0 = os.clock()
		local sp = 0
		repeat sp = hSpeed(r) if sp >= 40 then break end task.wait(0.03) until os.clock() - t0 > 0.2
		if sp < 40 or itemKnock(r) or not r.Parent or F.lowDetail() then return end
		local e = trailFor(body, r)
		if not e or e.on then return end
		if active >= TRAIL_MAX then return end
		e.on = true active += 1
		setTrailEnabled(body, e, true)
		local s0 = os.clock()
		while r.Parent and os.clock() - s0 < 1.4 do
			if hSpeed(r) < 22 and os.clock() - s0 > 0.25 then break end
			task.wait(0.05)
		end
		setTrailEnabled(body, e, false)
		if e.on then e.on = false active = math.max(0, active - 1) end
	end)
end

-- ===== you got hit =====
local lastVictim = 0
local wind = nil
local function victim()
	local now = os.clock()
	if now - lastVictim < 0.15 then return end
	lastVictim = now
	local char = player.Character
	local r = rootOf(char)
	-- instant layer: thud + red edge + white blink + a small shake
	F.sound("BodyImpact2", 0.6, "SFX", { var = 0.08 })
	F.edge(F.RED, 0.34, 0.38)
	F.flash(F.WHITE, 0.12, 0.12)
	F.shake(0.45, 0.18)
	task.spawn(function()
		local t0 = os.clock()
		local best = 0
		while os.clock() - t0 < 0.18 do
			local sp = hSpeed(r)
			if sp > best then best = sp end
			task.wait(0.03)
		end
		local s = math.clamp((best - 12) / 68, 0, 1)
		if s > 0.15 then
			F.shake(0.45 + 0.95 * s, 0.22 + 0.25 * s)
			F.edge(F.RED, 0.3 + 0.35 * s, 0.35 + 0.3 * s)
			if s > 0.35 then F.fov(3 + 4 * s, 0.07, 0.35 + 0.2 * s) end
			if s > 0.55 then F.sound("FallThud1", 0.35 + 0.3 * s, "SFX", { var = 0.06 }) end
		end
		if best >= 45 then
			F.sound("ClothWhoosh", 0.5, "SFX", { var = 0.08 })
			if wind and wind.Parent then wind:Destroy() end
			wind = F.sound("WindLoop", 0.35 + 0.3 * s, "SFX", { fade = { 0.35 + 0.5 * s, 0.6 }, gap = 0 })
		end
	end)
end

-- ===== you hit someone =====
local lastConfirm = 0
local function attacker(body)
	local now = os.clock()
	if now - lastConfirm < 0.1 then return end
	local char = player.Character
	if holdsItem(char) then return end -- ItemFeel already gave the hit-stop, kick and impact sound
	local r = rootOf(body)
	if r and itemKnock(r) then return end
	lastConfirm = now
	F.kick(0.5)
	F.fov(-1.5, 0.04, 0.16)
	F.sound("MetalClick", 0.4, "SFX", { var = 0.1 })
end

-- ===== watch bodies =====
local bound = setmetatable({}, { __mode = "k" })
local function bindBody(body)
	if not body or bound[body] then return end
	bound[body] = true
	body:GetAttributeChangedSignal("LastHitTime"):Connect(function()
		if body:GetAttribute("LastHitTime") == nil then return end
		local char = player.Character
		local by = body:GetAttribute("LastHitBy")
		if body == char then
			if by ~= char.Name then victim() end
		elseif char and by == char.Name then
			attacker(body)
		end
		flyTrail(body)
	end)
end
local function bindPlayer(p)
	p.CharacterAdded:Connect(bindBody)
	if p.Character then bindBody(p.Character) end
end
Players.PlayerAdded:Connect(bindPlayer)
for _, p in ipairs(Players:GetPlayers()) do bindPlayer(p) end
task.spawn(function()
	local bots = Workspace:WaitForChild("Bots", 60)
	if not bots then return end
	bots.ChildAdded:Connect(function(c) if c:IsA("Model") then bindBody(c) end end)
	for _, c in ipairs(bots:GetChildren()) do if c:IsA("Model") then bindBody(c) end end
end)

-- ===== you are eliminated =====
local cc = nil
local lastOut = 0
local function eliminated()
	local now = os.clock()
	if now - lastOut < 4 then return end
	lastOut = now
	F.sound("PowerDown", 0.5, "Round", { var = 0.03 })
	F.edge(Color3.fromRGB(200, 30, 60), 0.6, 0.9, 0.35)
	F.fov(-6, 0.12, 0.9)
	if not F.vfxOff() then
		if not (cc and cc.Parent) then
			cc = Instance.new("ColorCorrectionEffect")
			cc.Name = "SOPFeelCC"
			cc.Parent = Lighting
		end
		cc.Enabled = true
		cc.Saturation = -0.75
		cc.Contrast = 0.12
		cc.TintColor = Color3.fromRGB(255, 225, 230)
		local x = TweenService:Create(cc, TweenInfo.new(1.5, Enum.EasingStyle.Quad, Enum.EasingDirection.In),
			{ Saturation = 0, Contrast = 0, TintColor = Color3.new(1, 1, 1) })
		x:Play()
	end
end
task.spawn(function()
	local ev = RS:WaitForChild("RoundUIEvent", 30)
	if not (ev and ev:IsA("RemoteEvent")) then return end
	ev.OnClientEvent:Connect(function(action, text)
		if type(text) ~= "string" then return end
		local me = player.Name
		if action == "WaterDeath" and string.sub(text, 1, #me + 1) == me .. " " then eliminated()
		elseif action == "KillFeed" and string.sub(text, 1, #me + 16) == me .. " was eliminated!" then eliminated()
		elseif action == "Intermission" or action == "RoundStart" then
			if cc and cc.Parent then cc.Saturation = 0 cc.Contrast = 0 cc.TintColor = Color3.new(1, 1, 1) end
		end
	end)
end)
````

## s0541-part-1

Path: `StarterPlayer/StarterPlayerScripts/SOPFeelRewards.client.lua`

Class: LocalScript. Source line 1; part 1 of 1. Full script SHA-256: `534e774befc03cd55845b594d3cdb19307f7408e3243d17f8daa802fad37a00b`.

````lua
-- SOPFeelRewards (StarterPlayerScripts, LocalScript) - Tab, v944 "juice everything" pass, Nov 9 2026. CLIENT LOOK/SOUND ONLY.
-- Reads only: leaderstats.Coins, the claim remotes' own answers to this client (ClaimDailyReward "Claimed", InviteRewards
-- "claimed", BattlePassClaimed) and MarketplaceService's client "purchase finished" signals. No purchase, reward, amount,
-- data or remote logic is touched or sent.
--  * CASH: when your coins go up, the HUD cash number rolls up to the new amount (~0.5 s) instead of jumping; the final
--    number is exactly what CurrencyUpdater shows. (The "+N" pop beside the box is HudFeel's, the coin jingle is
--    SOPAudioDirector's, both already in the game.) Spending still updates at once.
--  * CLAIMS (Daily reward, Free Rolls, Battle Pass tier): a white pop ring + a gold edge glow + a short confetti burst/rain
--    + a soft bell on top of each panel's own claim sound (the Battle Pass already has its own confetti, so it gets the
--    ring + glow + bell only).
--  * PURCHASE FINISHED (game pass or product, wasPurchased = true): pop ring + gold flash + confetti burst + rain (the
--    purchase chime is SOPAudioDirector's; the cash/rolls fly-to-counter is ShopRewardFX's).
-- Settings: Disable Visual Effects = no confetti/rings; UI Sounds off = no bell. ROLLBACK: delete (place v943).
local Players = game:GetService("Players")
local RS = game:GetService("ReplicatedStorage")
local MarketplaceService = game:GetService("MarketplaceService")
local player = Players.LocalPlayer
if not player then return end
local F = require(RS:WaitForChild("SOPFeelCore", 20))
local pg = player:WaitForChild("PlayerGui")
local joinedAt = os.clock()

-- Cash count-up is owned by the persistent cash-return presenter.

-- ===== celebrations =====
local function center()
	local cam = workspace.CurrentCamera
	local vs = cam and cam.ViewportSize or Vector2.new(1280, 720)
	return Vector2.new(vs.X / 2, vs.Y * 0.42)
end
local lastCel = 0
local function celebrate(kind)
	local now = os.clock()
	if now - lastCel < 0.4 then return end
	lastCel = now
	local o = center()
	F.ring(o, F.WHITE, 300, 0.45)
	task.delay(0.08, function() F.ring(o, F.GOLD, 380, 0.55) end)
	F.edge(F.GOLD, 0.35, 0.6)
	if kind == "purchase" then
		F.flash(F.GOLD, 0.16, 0.35)
		F.confetti(50, o, nil, { spread = 300, life = 1.3 })
		task.delay(0.2, function() F.confetti(35, nil, nil, { life = 1.3 }) end)
	elseif kind == "bp" then
		F.sound("BellDing", 0.3, "UI")
	else
		F.flash(F.WHITE, 0.12, 0.25)
		F.confetti(40, o, nil, { spread = 260, life = 1.2 })
		F.sound("BellDing", 0.3, "UI")
	end
end

task.spawn(function()
	local ev = RS:WaitForChild("ClaimDailyReward", 30)
	if ev and ev:IsA("RemoteEvent") then
		ev.OnClientEvent:Connect(function(action) if action == "Claimed" then celebrate("daily") end end)
	end
end)
task.spawn(function()
	local ev = RS:WaitForChild("InviteRewards", 30)
	if ev and ev:IsA("RemoteEvent") then
		ev.OnClientEvent:Connect(function(status) if status == "claimed" then celebrate("freerolls") end end)
	end
end)
task.spawn(function()
	local ev = RS:WaitForChild("BattlePassClaimed", 30)
	if ev and ev:IsA("RemoteEvent") then
		ev.OnClientEvent:Connect(function(results)
			if type(results) == "table" and next(results) == nil then return end
			celebrate("bp")
		end)
	end
end)
MarketplaceService.PromptGamePassPurchaseFinished:Connect(function(plr, _, wasPurchased)
	if plr == player and wasPurchased == true then celebrate("purchase") end
end)
MarketplaceService.PromptProductPurchaseFinished:Connect(function(userId, _, isPurchased)
	if userId == player.UserId and isPurchased == true then celebrate("purchase") end
end)
````

## s0542-part-1

Path: `StarterPlayer/StarterPlayerScripts/SOPFeelRolls.client.lua`

Class: LocalScript. Source line 1; part 1 of 1. Full script SHA-256: `fcc662825ff3ed447ffd3e7aa0f62713d62caa943bbccb944b4b3c1535fc0c88`.

````lua
-- SOPFeelRolls (StarterPlayerScripts, LocalScript) - Tab, v944 "juice everything" pass, Nov 9 2026. CLIENT LOOK ONLY.
-- The Roll screen (RollUI.RollView, locked) already does a lot on a reveal (reel tick, tile slam, rings, reel flash, sparks,
-- panel glow, Legendary+ banner, SOPAudio.reveal sounds) and the Daily Spin already has ticks, confetti, a flash on the
-- jackpot and its result card. This ADDS the screen-wide layer on top, without editing either script (it only watches
-- their UI: the ReelTick sounds, the "ResultName" label, the "RarityTag" chip, the Daily Spin "Result" card):
--  * BUILD-UP: every reel tick pulses a soft gold edge glow that grows as the reel runs.
--  * REVEAL: a full-screen flash tinted to the rarity colour + rarity confetti bursting out of the result, bigger for rarer:
--    Common = a tiny white blink; Rare = small burst; Epic = medium burst + edge glow; Legendary+ = big burst + a confetti
--    rain + a held edge glow + a short camera shake (Mythical / Celestial shake harder; Celestial rains rainbow confetti).
--  * DAILY SPIN: the jackpot card (Legendary / Mythical) adds a rarity edge glow, a tinted flash and a camera shake; a normal
--    prize card adds a soft gold edge glow.
-- Odds, rolls, the reel, prices, the remote and every purchase line are untouched (nothing is read but on-screen text).
-- Settings: Reduced Motion / Camera Shake off = no shake; Disable Visual Effects = none of it. ROLLBACK: delete (place v943).
local Players = game:GetService("Players")
local RS = game:GetService("ReplicatedStorage")
local player = Players.LocalPlayer
if not player then return end
local F = require(RS:WaitForChild("SOPFeelCore", 20))
local pg = player:WaitForChild("PlayerGui")

local BY_NAME = { -- RollView's own blessing list (display only; used when the rarity chip can't be read)
	Kangaroo = "COMMON", Flash = "COMMON", Tank = "COMMON", Swimmer = "RARE", ["Hot Potato"] = "RARE", Sloth = "RARE",
	Phantom = "EPIC", ["Web Shooter"] = "EPIC", Builderman = "EPIC", ["Keyboard Warrior"] = "LEGENDARY", Phoenix = "LEGENDARY",
	Judas = "LEGENDARY", Berserker = "MYTHICAL", Infinity = "MYTHICAL", Necromancer = "MYTHICAL", Seraph = "CELESTIAL", Chronos = "CELESTIAL",
}
local RAINBOW = { F.RARITY.CELESTIAL, F.RARITY.MYTHICAL, F.RARITY.LEGENDARY, F.RARITY.EPIC, F.RARITY.RARE, F.WHITE }

local function centerOf(o)
	if not (o and o:IsA("GuiObject")) then return nil end
	local p, s = o.AbsolutePosition, o.AbsoluteSize
	-- IgnoreGuiInset of the owner decides the offset; our layer ignores the inset, so add it back when the owner doesn't
	local sg = o:FindFirstAncestorOfClass("ScreenGui")
	local inset = 0
	if sg and not sg.IgnoreGuiInset then
		local ok, v = pcall(function() return game:GetService("GuiService"):GetGuiInset() end)
		if ok and v then inset = v.Y end
	end
	return Vector2.new(p.X + s.X / 2, p.Y + s.Y / 2 + inset)
end

local function celebrate(rar, origin, opts)
	opts = opts or {}
	local rk = F.RANK[rar] or 1
	local col = F.RARITY[rar] or F.WHITE
	local cols = { col, col, F.WHITE, col:Lerp(F.WHITE, 0.4) }
	if rk <= 1 then
		F.flash(F.WHITE, 0.08, 0.15)
		return
	end
	if rk == 2 then
		F.flash(col, 0.14, 0.3)
		F.confetti(16, origin, cols, { spread = 150, life = 1.0 })
	elseif rk == 3 then
		F.flash(col, 0.2, 0.35)
		F.edge(col, 0.4, 0.6)
		F.confetti(36, origin, cols, { spread = 220, life = 1.2 })
	else
		F.flash(col, rk >= 5 and 0.36 or 0.3, 0.5)
		F.edge(col, 0.55, 0.9, 0.3)
		F.confetti(60, origin, cols, { spread = 300, life = 1.4 })
		task.delay(0.25, function() F.confetti(rk >= 6 and 45 or 30, nil, rk >= 6 and RAINBOW or cols, { life = 1.4 }) end)
		F.shake(rk >= 5 and 1.2 or 0.9, rk >= 5 and 0.55 or 0.4)
		if rk >= 6 then task.delay(0.5, function() F.edge(F.RARITY.CELESTIAL, 0.45, 0.9) end) end
	end
end

-- ===== Roll screen =====
local lastTick, ticks = 0, 0
local function onTick()
	local now = os.clock()
	if now - lastTick > 1.2 then ticks = 0 end
	lastTick = now
	ticks += 1
	F.edge(F.GOLD, math.min(0.05 + ticks * 0.007, 0.2), 0.16)
end
local function rarityFromChip(root)
	local tag = root:FindFirstChild("RarityTag", true)
	if tag then
		for _, d in ipairs(tag:GetDescendants()) do
			if d:IsA("TextLabel") then local r = F.rarityOf(d.Text) if r then return r end end
		end
	end
	return nil
end
local hookedRoll = setmetatable({}, { __mode = "k" })
local function hookRoll(gui)
	if hookedRoll[gui] then return end
	hookedRoll[gui] = true
	local function hookSound(s)
		if s:IsA("Sound") and s.Name == "ReelTick" then s.Played:Connect(onTick) end
	end
	local function hookName(l)
		if not (l:IsA("TextLabel") and l.Name == "ResultName") then return end
		local last = ""
		l:GetPropertyChangedSignal("Text"):Connect(function()
			local t = l.Text
			if t == last then return end
			last = t
			if not gui.Enabled or os.clock() - lastTick > 2.5 then return end -- only right after a real reel spin
			local name = string.match(t, "^(.-)!")
			if not name then return end
			task.defer(function() -- the chip text is set in the same frame as the name
				local rar = rarityFromChip(gui) or BY_NAME[name] or "COMMON"
				celebrate(rar, centerOf(l))
			end)
		end)
	end
	for _, d in ipairs(gui:GetDescendants()) do hookSound(d) hookName(d) end
	gui.DescendantAdded:Connect(function(d) hookSound(d) hookName(d) end)
end

-- ===== Daily Spin result card =====
local hookedSpin = setmetatable({}, { __mode = "k" })
local function hookSpin(gui)
	if hookedSpin[gui] then return end
	hookedSpin[gui] = true
	local function hookResult(f)
		if not (f:IsA("Frame") and f.Name == "Result") then return end
		f:GetPropertyChangedSignal("Visible"):Connect(function()
			if not f.Visible then return end
			task.defer(function()
				local rar = nil
				for _, d in ipairs(f:GetDescendants()) do
					if d:IsA("TextLabel") and string.sub(d.Text, -2) == "!!" then rar = F.rarityOf(d.Text) break end
				end
				if rar and (F.RANK[rar] or 1) >= 4 then
					local col = F.RARITY[rar]
					F.edge(col, 0.5, 0.9, 0.25)
					F.flash(col, 0.18, 0.4)
					F.shake((F.RANK[rar] or 4) >= 5 and 1.1 or 0.85, 0.45)
				else
					F.edge(F.GOLD, 0.3, 0.5)
				end
			end)
		end)
	end
	for _, d in ipairs(gui:GetDescendants()) do hookResult(d) end
	gui.DescendantAdded:Connect(hookResult)
end

local function onGui(c)
	if not c:IsA("ScreenGui") then return end
	if c.Name == "RollUI" then hookRoll(c) elseif c.Name == "DailySpinPanel" then hookSpin(c) end
end
for _, c in ipairs(pg:GetChildren()) do onGui(c) end
pg.ChildAdded:Connect(onGui)
````

## s0543-part-1

Path: `StarterPlayer/StarterPlayerScripts/SOPFeelRound.client.lua`

Class: LocalScript. Source line 1; part 1 of 1. Full script SHA-256: `ba7a94dc444f638b627cbcd38a463d675ed6726d2a3d66225263ae8b0e5712a1`.

````lua
-- SOPFeelRound (StarterPlayerScripts, LocalScript) - Tab, v944 "juice everything" pass, Nov 9 2026. CLIENT LOOK ONLY.
-- What already exists and stays as it is: the 3 / 2 / 1 / GO! stamp-slam badges (CenterPopupV2) with the climbing beeps and
-- the GO! whistle (SOPAudio.round), the win sting + crowd + Victory track, KnockoffFX's win flash, the podium and the 3D
-- celebration particles, the collapse rumble/boom sounds (PillarCollapse, server) and the closing-pillars rumble.
-- This ADDS the camera/screen layer (listening only: RoundUIEvent's Countdown / Winner messages, the SOPCollapsing /
-- SOPCollapseFallAt attributes PillarCollapse already puts on the pillar models, Workspace.SOPCPT0 from ClosingPillars):
--  * 3, 2, 1: a small FOV punch + a soft white edge each number (growing); GO!: a big FOV kick-out, a gold edge burst and a
--    short shake.
--  * PILLAR COLLAPSE near you (within ~110 studs): a rumble shake when it starts shaking, scaled by distance, and a heavy
--    jolt + orange edge when the pillar under YOU crumbles.
--  * CLOSING PILLARS: a light rumble shake each time the pillars start sliding (in a round only).
--  * YOU WIN: a big confetti burst + a long confetti rain, two gold pop rings, a held gold edge glow and an FOV punch.
-- Nothing in RoundSystem / PillarCollapse / ClosingPillars / RoundUI is edited or read beyond those signals.
-- Settings: Camera Shake off / Reduced Motion = no shake/FOV; Disable Visual Effects = no confetti/edges. ROLLBACK: delete.
local Players = game:GetService("Players")
local RS = game:GetService("ReplicatedStorage")
local Workspace = game:GetService("Workspace")
local player = Players.LocalPlayer
if not player then return end
local F = require(RS:WaitForChild("SOPFeelCore", 20))

local function myPos()
	local c = player.Character
	local r = c and c:FindFirstChild("HumanoidRootPart")
	return r and r.Position
end

-- ===== countdown / win =====
local CD = { ["3"] = 1, ["2"] = 2, ["1"] = 3 }
local lastWin = 0
local function win()
	local now = os.clock()
	if now - lastWin < 5 then return end
	lastWin = now
	local cam = Workspace.CurrentCamera
	local vs = cam and cam.ViewportSize or Vector2.new(1280, 720)
	local o = Vector2.new(vs.X / 2, vs.Y * 0.4)
	F.ring(o, F.GOLD, 420, 0.6)
	task.delay(0.12, function() F.ring(o, F.WHITE, 520, 0.7) end)
	F.edge(F.GOLD, 0.5, 1.2, 0.8)
	F.confetti(70, o, nil, { spread = 360, life = 1.5 })
	task.delay(0.3, function() F.confetti(60, nil, nil, { life = 1.6 }) end)
	task.delay(1.4, function() F.confetti(45, nil, nil, { life = 1.6 }) end)
	F.fov(6, 0.1, 0.9)
end
task.spawn(function()
	local ev = RS:WaitForChild("RoundUIEvent", 30)
	if not (ev and ev:IsA("RemoteEvent")) then return end
	ev.OnClientEvent:Connect(function(action, text)
		if action == "Countdown" then
			if not F.inRound() then return end
			local n = CD[text]
			if n then
				F.fov(-1.5 - n * 0.8, 0.05, 0.3)
				F.edge(F.WHITE, 0.12 + n * 0.06, 0.45)
			elseif text == "GO!" then
				F.fov(7, 0.06, 0.6)
				F.edge(F.GOLD, 0.45, 0.7)
				F.shake(0.5, 0.25)
			end
		elseif action == "Winner" and type(text) == "string" then
			local me = player.Name
			if string.sub(text, 1, #me + 1) == me .. " " and string.find(text, "won the round", 1, true) then win() end
		end
	end)
end)

-- ===== pillar collapse rumble =====
local hooked = setmetatable({}, { __mode = "k" })
local lastRumble = 0
local function near(m, maxD)
	local p = myPos()
	if not p then return nil end
	local ok, piv = pcall(function() return m:GetPivot().Position end)
	if not ok then return nil end
	local d = Vector3.new(p.X - piv.X, 0, p.Z - piv.Z).Magnitude
	if d > maxD then return nil end
	return 1 - d / maxD
end
local function hookPillar(m)
	if hooked[m] or not m:IsA("Model") then return end
	hooked[m] = true
	m:GetAttributeChangedSignal("SOPCollapsing"):Connect(function()
		if m:GetAttribute("SOPCollapsing") ~= true or not F.inRound() then return end
		local k = near(m, 110)
		if not k then return end
		local now = os.clock()
		if now - lastRumble < 0.5 then return end
		lastRumble = now
		F.shake(0.3 + 0.7 * k, 0.6 + 0.6 * k)
	end)
end
task.spawn(function()
	local arena = Workspace:WaitForChild("Arena", 120)
	if not arena then return end
	for _, m in ipairs(arena:GetChildren()) do hookPillar(m) end
	arena.ChildAdded:Connect(hookPillar)
end)

-- the pillar you stand on crumbles under you (PillarCollapse marks your body SOPCollapseFallAt): a heavy jolt
local function hookChar(c)
	c:GetAttributeChangedSignal("SOPCollapseFallAt"):Connect(function()
		if c:GetAttribute("SOPCollapseFallAt") == nil then return end
		F.shake(1.2, 0.5)
		F.fov(-3, 0.05, 0.4)
		F.edge(Color3.fromRGB(255, 102, 0), 0.35, 0.6)
	end)
end
player.CharacterAdded:Connect(hookChar)
if player.Character then hookChar(player.Character) end

-- ===== closing pillars =====
Workspace:GetAttributeChangedSignal("SOPCPT0"):Connect(function()
	if type(Workspace:GetAttribute("SOPCPT0")) ~= "number" or not F.inRound() then return end
	F.shake(0.3, 0.4)
end)
````

## s0544-part-1

Path: `StarterPlayer/StarterPlayerScripts/SOPFloodSkirt.client.lua`

Class: LocalScript. Source line 1; part 1 of 1. Full script SHA-256: `1ec3354087346d499b2f3611120c916bbb84e97ba86ca65160517e1d379d2431`.

````lua
-- SOPFloodSkirt (Tab, Nov 9 2026). the owner 7:31 PM Nov 8: "the items location, I can see a split in the water surface bro it
-- looks so fucking ugly". VISUAL ONLY, this client only.
-- While the sudden-death water rises, the flood (terrain water + the smooth SOPRiseSurface sheet) only reaches 360 studs from the
-- centre (just past the barriers); past that the sea stays at y 0, so from the pillars the bright flood surface ended in a hard,
-- straight edge against the darker sea behind it, right behind the centre item pillar: that was the split.
-- This lays ONE thin ring of the SAME surface (same material, colour, transparency and height as SOPRiseSurface, read every
-- frame) from 360 out to 640 studs, so the flood reads as one continuous surface out into the fog. It is hidden whenever the rise
-- sheet is hidden (normal sea level). 4 anchored parts, no collision / touch / query / shadow, moved once per frame.
-- Nothing here touches terrain, RoundSystem, the KillPlane, drowning, the rise timing or any Water* script; it only READS the
-- rise sheet that WaterRiseSurface draws. ROLLBACK: delete this LocalScript.
local RunService = game:GetService("RunService")

local CX, CZ = 200, 0
local IN_HALF, OUT_HALF = 360, 640 -- inner = WaterRiseSurface's 720 x 720 sheet edge; outer = the widened sea (SOPSeaRing)
local W = OUT_HALF - IN_HALF
local MID = IN_HALF + W / 2
local SPECS = { -- offset x, offset z, size x, size z
	{ 0, MID, OUT_HALF * 2, W },
	{ 0, -MID, OUT_HALF * 2, W },
	{ MID, 0, W, IN_HALF * 2 },
	{ -MID, 0, W, IN_HALF * 2 },
}

local old = workspace:FindFirstChild("SOPFloodSkirt")
if old then old:Destroy() end
local folder = Instance.new("Folder")
folder.Name = "SOPFloodSkirt"
folder.Parent = workspace
local parts = {}
for i, s in ipairs(SPECS) do
	local p = Instance.new("Part")
	p.Name = "Skirt" .. i
	p.Anchored = true
	p.CanCollide = false
	p.CanTouch = false
	p.CanQuery = false
	p.CastShadow = false
	p.Massless = true
	p.Locked = true
	p.Material = Enum.Material.Glass
	p.Reflectance = 0.2
	p.Transparency = 1
	p.TopSurface = Enum.SurfaceType.Smooth
	p.BottomSurface = Enum.SurfaceType.Smooth
	p.Size = Vector3.new(s[3], 0.2, s[4])
	p.CFrame = CFrame.new(CX + s[1], -20, CZ + s[2])
	p.Parent = folder
	parts[i] = p
end

local sheet, nextLook, shown = nil, 0, false
RunService.RenderStepped:Connect(function()
	local now = os.clock()
	if (not sheet or not sheet.Parent) and now >= nextLook then
		sheet = workspace:FindFirstChild("SOPRiseSurface") or workspace.Terrain:FindFirstChild("SOPRiseSurface")
		nextLook = now + 1
	end
	local on = sheet ~= nil and sheet.Parent ~= nil and sheet.Transparency < 1
	if not on then
		if shown then
			shown = false
			for _, p in ipairs(parts) do p.Transparency = 1 p.CFrame = CFrame.new(p.Position.X, -20, p.Position.Z) end
		end
		return
	end
	local y = sheet.Position.Y
	for i, p in ipairs(parts) do
		if not shown then
			p.Material = sheet.Material
			p.Color = sheet.Color
			p.Reflectance = sheet.Reflectance
			p.Transparency = sheet.Transparency
		end
		local s = SPECS[i]
		p.CFrame = CFrame.new(CX + s[1], y, CZ + s[2])
	end
	shown = true
end)
````

## s0545-part-1

Path: `StarterPlayer/StarterPlayerScripts/SOPGuiProbe.client.lua`

Class: LocalScript. Source line 1; part 1 of 1. Full script SHA-256: `ed270e31c714d66dc3d29f3ca0e63b0cda28e57e4196e2ed0bc498639ddac239`.

````lua
-- SOPGuiProbe (task 082312e6, Nov 11 2026): READ-ONLY layout probe for the GUI-on-all-devices pass.
-- Runs ONLY for the test account SOP_Tester8 and only while ReplicatedStorage.GuiLayoutProbe is true. It never changes a GUI:
-- it prints the REAL engine's numbers (viewport, top-bar inset, safe-area rects, every visible GUI object's absolute rect,
-- TextFits) to the client log, so layout is checked from what Roblox itself computed, not from guessed offsets.
local Players = game:GetService("Players")
local RS = game:GetService("ReplicatedStorage")
local GuiService = game:GetService("GuiService")
local player = Players.LocalPlayer
if player.UserId ~= 11820914401 then return end
local flag = RS:WaitForChild("GuiLayoutProbe", 30)
if not flag or flag.Value ~= true then return end
local pg = player:WaitForChild("PlayerGui")
local function r4(p, s) return string.format("%d,%d,%d,%d", math.floor(p.X + 0.5), math.floor(p.Y + 0.5), math.floor(s.X + 0.5), math.floor(s.Y + 0.5)) end
local function rect(r) return string.format("%d,%d,%d,%d", math.floor(r.Min.X), math.floor(r.Min.Y), math.floor(r.Max.X), math.floor(r.Max.Y)) end
local function effVisible(o, g)
	local x = o
	while x and x ~= g do
		if x:IsA("GuiObject") and not x.Visible then return false end
		x = x.Parent
	end
	return true
end
local seq = 0
local function dump(reason)
	seq += 1
	local cam = workspace.CurrentCamera
	local vp = cam and cam.ViewportSize or Vector2.zero
	local tl, br = GuiService:GetGuiInset()
	local core, dev = "?", "?"
	pcall(function() core = rect(GuiService:GetInsetArea(Enum.ScreenInsets.CoreUISafeInsets)) end)
	pcall(function() dev = rect(GuiService:GetInsetArea(Enum.ScreenInsets.DeviceSafeInsets)) end)
	local tb = "?" pcall(function() tb = rect(GuiService.TopbarInset) end)
	print(string.format("GP|%d|VP|%d,%d|inset %d,%d,%d,%d|topbar %s|core %s|device %s|%s", seq, vp.X, vp.Y, tl.X, tl.Y, br.X, br.Y, tb, core, dev, reason))
	local n = 0
	for _, g in ipairs(pg:GetChildren()) do
		if g:IsA("ScreenGui") and g.Enabled then
			local ins = "?" pcall(function() ins = g.ScreenInsets.Name end)
			print(string.format("GP|%d|G|%s|%s|%s|DO=%d", seq, g.Name, ins, r4(g.AbsolutePosition, g.AbsoluteSize), g.DisplayOrder))
			for _, o in ipairs(g:GetDescendants()) do
				if o:IsA("GuiObject") and n < 2500 then
					local s = o.AbsoluteSize
					if s.X >= 3 and s.Y >= 3 and effVisible(o, g) then
						local isBtn = o:IsA("GuiButton")
						local isTxt = (o:IsA("TextLabel") or o:IsA("TextButton")) and o.Text ~= "" and o.TextTransparency < 0.9
						local top = o.Parent == g
						if isBtn or isTxt or top or o:IsA("ScrollingFrame") then
							n += 1
							local fits = ""
							if isTxt then fits = (o.TextFits and "F" or "NOFIT") .. ":" .. string.sub(string.gsub(o.Text, "[|\n]", " "), 1, 32) end
							local path = o.Name
							local p = o.Parent
							local d = 0
							while p and p ~= g and d < 3 do path = p.Name .. "/" .. path p = p.Parent d += 1 end
							print(string.format("GP|%d|E|%s|%s|%s|%s|%s", seq, g.Name, path, o.ClassName, r4(o.AbsolutePosition, s), fits))
						end
					end
				end
			end
		end
	end
	print(string.format("GP|%d|END|%d", seq, n))
end
-- dump when the screen size or the set of open screens changes (debounced), and on demand every 20 s
local last, lastAt = "", 0
local function sig()
	local cam = workspace.CurrentCamera
	local vp = cam and cam.ViewportSize or Vector2.zero
	local t = { string.format("%d,%d", vp.X, vp.Y) }
	for _, g in ipairs(pg:GetChildren()) do
		if g:IsA("ScreenGui") and g.Enabled then
			local vis = 0
			for _, c in ipairs(g:GetChildren()) do if c:IsA("GuiObject") and c.Visible then vis += 1 end end
			table.insert(t, g.Name .. vis)
		end
	end
	return table.concat(t, ";")
end
task.spawn(function()
	task.wait(8)
	local pending, since = nil, 0
	while true do
		task.wait(0.5)
		local s = sig()
		if s ~= last then
			if pending ~= s then pending, since = s, os.clock() end
			if os.clock() - since >= 1.5 then last = s pending = nil dump("change") lastAt = os.clock() end
		elseif os.clock() - lastAt > 20 then
			lastAt = os.clock() dump("tick")
		end
	end
end)
````

## s0546-part-1

Path: `StarterPlayer/StarterPlayerScripts/SOPGuiRedesignNov15.client.lua`

Class: LocalScript. Source line 1; part 1 of 1. Full script SHA-256: `446df261da0a1659d718c527893613f9e49e9b091f8bee5bbd02a66a7572c632`.

````lua
--!nocheck
-- SOPGuiRedesignNov15 (GUI redesign pass, Nov 15 2026). LOOK + LAYOUT ONLY, applied at runtime on top of the existing GUIs.
-- Nothing is reparented, renamed or rewired: every remote, purchase prompt, price and product id stays exactly where it was.
--
-- KILL SWITCH: ReplicatedStorage.GuiRedesignNov15 (BoolValue). false = every value this script changed is put back (it keeps a
-- journal of the first value it saw) and the little extras it created are destroyed. The same switch gates the small source
-- edits in DeviceLayout (HUD row), QuestsView (jump-button clearance), DailySpinClient (phone layout) and BlessingsView (tabs).
-- Pillar colours have their OWN switch: ReplicatedStorage.PillarLookNov15.
-- HARD OFF: delete this LocalScript (or set Disabled) and set the BoolValue to false.
--
-- What it does (each pass is wrapped in pcall; a failing pass never stops the others):
--   contrast   grey / slate description text that fails 4.5:1 on its light card is darkened toward navy (Blessings, Items, Roll, ...)
--   titles     panel titles ("Shop!" etc.): outline capped at 4 px so the bubble look matches the rest; same for ROUND OVER
--   close X    SopUI close buttons 22 % bigger (the tap area grows with them)
--   settings   slider track 14 -> 20 and knob 34 -> 46 (design px), same rounded ends
--   roll       Pity + Odds go behind an "i" button; a compact "next guaranteed" line stays in their place; Recent line un-squished
--   pass       tier line gets room under the XP bar; PREMIUM ACTIVE becomes a flat status badge (not a gradient button)
--   items      "Go to Codes" centred and right-aligned inside its banner
--   stats      the FPS | ms pill (Settings > Show FPS & Ping, off by default) is small, translucent and moved left of the cash bar when it is on
--   pillars    (PillarLookNov15) pillar shaft / capital / abacus colours lifted toward white so the arena reads brighter
local Players = game:GetService("Players")
local RS = game:GetService("ReplicatedStorage")
local player = Players.LocalPlayer
local pg = player:WaitForChild("PlayerGui")
local sw = RS:WaitForChild("GuiRedesignNov15", 30)
if not (sw and sw:IsA("BoolValue")) then return end
local pillarSw = RS:FindFirstChild("PillarLookNov15")

local INK = Color3.fromRGB(21, 19, 31)
local NAVY = Color3.fromRGB(27, 31, 59)
local SLATE = Color3.fromRGB(70, 82, 112)
local WHITE = Color3.new(1, 1, 1)

local function on() return sw.Value == true end
local function pillarsOn() return on() and pillarSw ~= nil and pillarSw:IsA("BoolValue") and pillarSw.Value == true end

-- ===== undo journal =====
local journal = setmetatable({}, { __mode = "k" }) -- inst -> { prop = { original } }
local created = {}                                  -- instances this script made (destroyed when the switch goes off)
local seen = setmetatable({}, { __mode = "k" })     -- contrast pass: labels already judged

local function orig(inst, prop)
	local j = journal[inst]
	if j and j[prop] then return j[prop][1] end
	return inst[prop]
end
local function set(inst, prop, value)
	if not inst or not inst.Parent then return end
	local j = journal[inst]
	if not j then j = {} journal[inst] = j end
	if not j[prop] then
		local ok, v = pcall(function() return inst[prop] end)
		if not ok then return end
		j[prop] = { v }
	end
	pcall(function() inst[prop] = value end)
end
local function restoreInst(inst)
	local j = journal[inst]
	if not j then return end
	for prop, box in pairs(j) do pcall(function() inst[prop] = box[1] end) end
	journal[inst] = nil
end
local function restoreAll()
	for inst in pairs(journal) do restoreInst(inst) end
	for _, c in ipairs(created) do pcall(function() c:Destroy() end) end
	table.clear(created)
	table.clear(seen)
end
local function make(class, props, parent)
	local o = Instance.new(class)
	for k, v in pairs(props) do o[k] = v end
	o.Parent = parent
	table.insert(created, o)
	return o
end
local function find(root, name) return root and root:FindFirstChild(name, true) end

-- ===== colour helpers =====
local function lin(v) return v <= 0.03928 and v / 12.92 or ((v + 0.055) / 1.055) ^ 2.4 end
local function lum(c) return 0.2126 * lin(c.R) + 0.7152 * lin(c.G) + 0.0722 * lin(c.B) end
local function ratio(a, b)
	local la, lb = lum(a), lum(b)
	if la < lb then la, lb = lb, la end
	return (la + 0.05) / (lb + 0.05)
end
-- the solid colour behind a label (nil when a gradient / image makes it unknowable)
local function bgOf(o)
	local p = o.Parent
	while p and not p:IsA("LayerCollector") do
		if p:IsA("GuiObject") and p.BackgroundTransparency < 0.5 then
			local g = p:FindFirstChildOfClass("UIGradient")
			if g and g.Enabled then return nil end
			return p.BackgroundColor3
		end
		p = p.Parent
	end
	return nil
end
local function hasOutline(l)
	for _, c in ipairs(l:GetChildren()) do
		if c:IsA("UIStroke") and c.Enabled and c.Thickness >= 1.5 and c.Transparency < 0.5 then return true end
	end
	return false
end

-- ===== passes =====
local function passContrast(gui)
	for _, d in ipairs(gui:GetDescendants()) do
		if d:IsA("TextLabel") and not seen[d] and d.Text ~= "" then
			seen[d] = true
			local c = d.TextColor3
			local _, s = c:ToHSV()
			if d.TextTransparency <= 0.2 and s < 0.35 and lum(c) > 0.12 and not hasOutline(d) then
				local bg = bgOf(d)
				if bg and lum(bg) > 0.55 and ratio(c, bg) < 4.5 then
					local t, out = 0.15, c
					while t <= 1 do
						out = c:Lerp(NAVY, t)
						if ratio(out, bg) >= 4.5 then break end
						t += 0.15
					end
					set(d, "TextColor3", out)
				end
			end
		end
	end
end

local function passTitles(gui)
	for _, d in ipairs(gui:GetDescendants()) do
		if d:IsA("TextLabel") and (d.Name == "Title" or d.Name == "TitleDrop") then
			for _, c in ipairs(d:GetChildren()) do
				if c:IsA("UIStroke") and c.Thickness > 4 then set(c, "Thickness", 4) end
			end
		end
	end
end

local function passClose(gui)
	for _, d in ipairs(gui:GetDescendants()) do
		if d.Name == "CloseX" and d:IsA("GuiObject") then
			local sz, ps = orig(d, "Size"), orig(d, "Position")
			if sz.X.Scale == 0 and sz.Y.Scale == 0 then
				local nx, ny = math.floor(sz.X.Offset * 1.22 + 0.5), math.floor(sz.Y.Offset * 1.22 + 0.5)
				set(d, "Size", UDim2.new(0, nx, 0, ny))
				set(d, "Position", ps - UDim2.fromOffset(math.floor((nx - sz.X.Offset) / 2), math.floor((ny - sz.Y.Offset) / 2)))
			end
		end
	end
end

local function passSettings(gui)
	for _, trk in ipairs(gui:GetDescendants()) do
		if trk.Name == "Track" and trk:IsA("Frame") and trk.Parent and trk.Parent:FindFirstChild("Grab") then
			set(trk, "Size", UDim2.new(orig(trk, "Size").X.Scale, orig(trk, "Size").X.Offset, 0, 20))
			for _, c in ipairs(trk:GetChildren()) do
				if c:IsA("UICorner") then set(c, "CornerRadius", UDim.new(0, 10)) end
				if c.Name == "Fill" then
					local cc = c:FindFirstChildOfClass("UICorner")
					if cc then set(cc, "CornerRadius", UDim.new(0, 10)) end
				end
				if c.Name == "Knob" or c.Name == "KnobShadow" then
					set(c, "Size", UDim2.fromOffset(46, 46))
					local cc = c:FindFirstChildOfClass("UICorner")
					if cc then set(cc, "CornerRadius", UDim.new(0, 23)) end
				end
			end
		end
	end
end

-- Roll: Pity + Odds behind an "i"
local rollInfoOpen = false
local function passRoll(gui)
	local eq, pity, odds = find(gui, "EquippedCard"), find(gui, "PityCard"), find(gui, "OddsCard")
	if not (eq and pity and odds) then return end
	local par = eq.Parent
	-- Stormbreak Roll presentation; the existing info expansion, counters and visibility are unchanged.
	local rollDeck = Color3.fromRGB(35, 48, 64)
	local rollLine = Color3.fromRGB(91, 115, 137)
	local rollText = Color3.fromRGB(244, 247, 250)
	local rollMuted = Color3.fromRGB(190, 206, 220)
	local rollGold = Color3.fromRGB(243, 201, 131)
	local pos, size = orig(eq, "Position"), orig(eq, "Size")
	if pos.X.Scale ~= 0 or size.X.Scale ~= 0 then return end
	-- the summary line that takes the place of the two big cards
	local sum = par:FindFirstChild("GR15Summary")
	if not sum then
		sum = make("Frame", { Name = "GR15Summary", BackgroundColor3 = rollDeck, BorderSizePixel = 0, ZIndex = eq.ZIndex,
			Position = UDim2.fromOffset(pos.X.Offset, pos.Y.Offset + size.Y.Offset + 12), Size = UDim2.fromOffset(size.X.Offset, 200) }, par)
		make("UICorner", { CornerRadius = UDim.new(0, 24) }, sum)
		make("UIStroke", { Thickness = 1.5, Color = rollLine, ApplyStrokeMode = Enum.ApplyStrokeMode.Border }, sum)
		make("TextLabel", { Name = "Cap", BackgroundTransparency = 1, Font = Enum.Font.FredokaOne, Text = "NEXT GUARANTEED", TextSize = 18,
			TextColor3 = rollMuted, TextXAlignment = Enum.TextXAlignment.Left, Position = UDim2.fromOffset(20, 10), Size = UDim2.new(1, -40, 0, 24), ZIndex = eq.ZIndex + 2 }, sum)
		local rows = {}
		for i, def in ipairs({ { "LegendaryPityCounter", 100, "Legendary", rollGold, Color3.fromRGB(255, 179, 0) },
			{ "MythicPityCounter", 250, "Mythical", Color3.fromRGB(255, 174, 193), Color3.fromRGB(255, 77, 109) } }) do
			local y = 44 + (i - 1) * 74
			local l = make("TextLabel", { Name = def[3], BackgroundTransparency = 1, Font = Enum.Font.FredokaOne, Text = "", TextSize = 24,
				TextColor3 = def[4], TextXAlignment = Enum.TextXAlignment.Left, Position = UDim2.fromOffset(20, y), Size = UDim2.new(1, -40, 0, 30), ZIndex = eq.ZIndex + 2 }, sum)
			local tr = make("Frame", { Name = def[3] .. "Track", BackgroundColor3 = Color3.fromRGB(21, 29, 41), BorderSizePixel = 0,
				Position = UDim2.fromOffset(20, y + 38), Size = UDim2.new(1, -40, 0, 16), ZIndex = eq.ZIndex + 2 }, sum)
			make("UICorner", { CornerRadius = UDim.new(0, 8) }, tr)
			local fl = make("Frame", { Name = "Fill", BackgroundColor3 = def[5], BorderSizePixel = 0, Size = UDim2.fromScale(0, 1), ZIndex = eq.ZIndex + 3 }, tr)
			make("UICorner", { CornerRadius = UDim.new(0, 8) }, fl)
			rows[i] = { attr = def[1], max = def[2], label = l, fill = fl, name = def[3] }
		end
		local function upd()
			for _, r in ipairs(rows) do
				local have = math.clamp(tonumber(player:GetAttribute(r.attr)) or 0, 0, r.max)
				local left = r.max - have
				r.label.Text = left <= 1 and (r.name .. ": next roll!") or (r.name .. " in " .. left .. " rolls")
				r.fill.Size = UDim2.fromScale(have / r.max, 1)
			end
		end
		upd()
		player:GetAttributeChangedSignal("LegendaryPityCounter"):Connect(upd)
		player:GetAttributeChangedSignal("MythicPityCounter"):Connect(upd)
	end
	local btn = par:FindFirstChild("GR15Info")
	if not btn then
		btn = make("TextButton", { Name = "GR15Info", AutoButtonColor = false, Font = Enum.Font.FredokaOne, Text = "Odds", TextSize = 20, TextColor3 = rollText,
			BackgroundColor3 = rollDeck, BorderSizePixel = 0, ZIndex = eq.ZIndex + 12,
			AnchorPoint = Vector2.new(1, 0), Position = UDim2.fromOffset(pos.X.Offset + size.X.Offset - 10, pos.Y.Offset + 4), Size = UDim2.fromOffset(94, 44) }, par)
		make("UICorner", { CornerRadius = UDim.new(1, 0) }, btn)
		make("UIStroke", { Thickness = 2.5, Color = INK, ApplyStrokeMode = Enum.ApplyStrokeMode.Border }, btn)
		btn.Activated:Connect(function()
			rollInfoOpen = not rollInfoOpen
			local g = btn:FindFirstAncestorOfClass("ScreenGui")
			if g then passRoll(g) end
		end)
	end
	btn.Text = rollInfoOpen and "Hide odds" or "Odds"
	btn.BackgroundColor3 = rollInfoOpen and rollGold or rollDeck
	btn.TextColor3 = rollInfoOpen and NAVY or rollText
	set(pity, "Visible", rollInfoOpen)
	set(odds, "Visible", rollInfoOpen)
	sum.Visible = not rollInfoOpen
	-- the Recent line: bigger, darker, with room
	local rc, re = find(gui, "RecentCaption"), find(gui, "RecentEmpty")
	if rc then set(rc, "TextSize", 22) set(rc, "Size", UDim2.fromOffset(112, orig(rc, "Size").Y.Offset)) set(rc, "TextColor3", rollMuted) end
	if re then
		set(re, "Position", UDim2.fromOffset(132, orig(re, "Position").Y.Offset))
		set(re, "Size", UDim2.fromOffset(380, orig(re, "Size").Y.Offset))
		set(re, "TextSize", 20)
		set(re, "TextColor3", rollMuted)
	end
end

-- Battle Pass: tier line room + PREMIUM ACTIVE as a status badge
local bpWired = setmetatable({}, { __mode = "k" })
local function passBP(gui)
	local bl = find(gui, "BarLeft")
	if bl then
		local p = orig(bl, "Position")
		set(bl, "Position", p + UDim2.fromOffset(0, 8))
		set(bl, "TextSize", 22)
		set(bl, "TextColor3", NAVY)
	end
	local gp = find(gui, "GetPremium")
	local face = gp and gp:FindFirstChild("Face")
	local txt = face and face:FindFirstChild("Text")
	if not txt then return end
	if not bpWired[txt] then
		bpWired[txt] = true
		txt:GetPropertyChangedSignal("Text"):Connect(function()
			if on() then task.defer(function() local g = gp:FindFirstAncestorOfClass("ScreenGui") if g and on() then passBP(g) end end) end
		end)
	end
	local active = string.find(txt.Text, "PREMIUM ACTIVE", 1, true) ~= nil
	local grad, drop, gloss = face:FindFirstChildOfClass("UIGradient"), gp:FindFirstChild("Drop"), face:FindFirstChild("Gloss")
	local badgeStroke = face:FindFirstChild("GR15Badge")
	if active then
		local sz = orig(gp, "Size")
		set(gp, "Size", UDim2.fromOffset(math.floor(sz.X.Offset * 0.86), 46))
		set(face, "BackgroundColor3", Color3.fromRGB(224, 248, 238))
		if grad then set(grad, "Enabled", false) end
		if drop then set(drop, "Visible", false) end
		if gloss then set(gloss, "Visible", false) end
		set(txt, "TextColor3", Color3.fromRGB(10, 110, 80))
		local ts = txt:FindFirstChildOfClass("UIStroke")
		if ts then set(ts, "Thickness", 0) end
		if not badgeStroke then
			badgeStroke = make("UIStroke", { Name = "GR15Badge", Thickness = 2.5, Color = Color3.fromRGB(14, 138, 102), ApplyStrokeMode = Enum.ApplyStrokeMode.Border }, face)
		end
		badgeStroke.Enabled = true
	else
		for _, o in ipairs({ gp, face, txt, grad, drop, gloss, txt:FindFirstChildOfClass("UIStroke") }) do if o then restoreInst(o) end end
		if badgeStroke then badgeStroke.Enabled = false end
	end
end

-- Items: "Go to Codes" centred + right-aligned inside the codes banner
local function passItems(gui)
	local gc, banner = find(gui, "GoCodes"), find(gui, "CodesBanner")
	if not (gc and banner and gc.Parent == banner.Parent) then return end
	local bp, bs, gs = orig(banner, "Position"), orig(banner, "Size"), orig(gc, "Size")
	if bp.X.Scale ~= 0 or bs.X.Scale ~= 0 or gs.X.Scale ~= 0 then return end
	set(gc, "AnchorPoint", Vector2.new(0.5, 0.5))
	set(gc, "Position", UDim2.fromOffset(bp.X.Offset + bs.X.Offset - 14 - gs.X.Offset / 2, bp.Y.Offset + bs.Y.Offset / 2))
end

-- ROUND OVER: lighter outline
local function passRound(gui)
	for _, d in ipairs(gui:GetDescendants()) do
		if d:IsA("TextLabel") and d.Name == "Title" and (d.Text == "ROUND OVER" or d.Text == "DRAW!") then
			for _, c in ipairs(d:GetChildren()) do
				if c:IsA("UIStroke") then set(c, "Thickness", 1.5) set(c, "Color", Color3.fromRGB(150, 70, 6)) end
			end
			set(d, "TextSize", 22)
		end
	end
end

local function passStats(gui)
	local pill = find(gui, "StatsPill")
	if not pill then return end
	set(pill, "Size", UDim2.fromOffset(112, 24))
	-- left of the cash bar instead of the top-right corner, where it sat on top of the Quests drawer title (AnchorPoint stays 1,0)
	set(pill, "Position", UDim2.new(1, -258, 0, 10))
	set(pill, "BackgroundTransparency", 0.3)
	local t = find(pill, "StatsText")
	if t then set(t, "TextSize", 13) end
	local s = pill:FindFirstChildOfClass("UIStroke")
	if s then set(s, "Thickness", 2) end
	local c = pill:FindFirstChildOfClass("UICorner")
	if c then set(c, "CornerRadius", UDim.new(0, 12)) end
end

-- ===== pillars (own switch) =====
local ours = setmetatable({}, { __mode = "k" })
local pendingPart = setmetatable({}, { __mode = "k" })
-- Stormbreak: use the face hierarchy, not brighter global lighting. The authored pillar hue remains the majority.
local pillarTone = {
	shaft_geom = { Color3.fromRGB(63, 78, 96), 0.30 },
	capital_geom = { Color3.fromRGB(220, 230, 235), 0.34 },
	abacus_geom = { Color3.fromRGB(64, 75, 86), 0.23 },
}
local function lift(d)
	local tone = pillarTone[d.Name]
	if ours[d] and ours[d] == d.Color then return end
	-- a server / round recolour replaced our value: that is the new original
	if journal[d] and journal[d].Color then journal[d].Color = nil end
	local c = d.Color
	local out = c:Lerp(tone[1], tone[2])
	set(d, "Color", out)
	ours[d] = d.Color
end
local function wirePart(d)
	if pendingPart[d] ~= nil then return end
	pendingPart[d] = false
	d:GetPropertyChangedSignal("Color"):Connect(function()
		if not pillarsOn() or pendingPart[d] or ours[d] == d.Color then return end
		pendingPart[d] = true
		task.delay(0.5, function() pendingPart[d] = false if pillarsOn() and d.Parent then pcall(lift, d) end end)
	end)
end
local function passPillars()
	local arena = workspace:FindFirstChild("Arena")
	if not arena then return end
	for _, m in ipairs(arena:GetChildren()) do
		if m:IsA("Model") and (string.match(m.Name, "^Outer%d+$") or m.Name == "MiddlePillar") then
			for _, d in ipairs(m:GetDescendants()) do
				if d:IsA("BasePart") and (d.Name == "shaft_geom" or d.Name == "capital_geom" or d.Name == "abacus_geom") then
					wirePart(d)
					if pillarsOn() then lift(d) end
				end
			end
		end
	end
end

-- ===== wiring =====
local PASSES = {
	RollUI = { passContrast, passTitles, passClose, passRoll },
	SettingsGUI = { passContrast, passTitles, passClose, passSettings },
	BlessingsGUI = { passContrast, passTitles, passClose },
	InventoryGUI = { passContrast, passTitles, passClose, passItems },
	BattlePassUI = { passContrast, passTitles, passClose, passBP },
	ShopGui = { passContrast, passTitles, passClose },
	DailyRewardsGUI = { passContrast, passTitles, passClose },
	QuestsGUI = { passContrast, passTitles },
	IndexGUI = { passContrast, passTitles, passClose },
	BrainrotUI = { passContrast, passTitles, passClose },
	SOPStats = { passStats },
}
local warned = {}
local function runGui(gui)
	local list = PASSES[gui.Name]
	if not list and string.find(gui.Name, "Podium", 1, true) then list = { passRound } end
	if not list then return end
	for i, fn in ipairs(list) do
		local ok, err = pcall(fn, gui)
		if not ok and not warned[gui.Name .. i] then warned[gui.Name .. i] = true warn("[GuiRedesignNov15] " .. gui.Name .. " pass " .. i .. ": " .. tostring(err)) end
	end
end
local watched, pending = {}, {}
local function schedule(gui)
	if pending[gui] then return end
	pending[gui] = true
	task.delay(0.4, function()
		pending[gui] = nil
		if on() and gui.Parent then runGui(gui) end
	end)
end
local function watch(gui)
	if not gui:IsA("ScreenGui") then return end
	if not (PASSES[gui.Name] or string.find(gui.Name, "Podium", 1, true)) then return end
	if not watched[gui] then
		watched[gui] = true
		gui.DescendantAdded:Connect(function() if on() then schedule(gui) end end)
		gui:GetPropertyChangedSignal("Enabled"):Connect(function() if on() then schedule(gui) end end)
	end
	if on() then schedule(gui) end
end
for _, g in ipairs(pg:GetChildren()) do watch(g) end
pg.ChildAdded:Connect(watch)

local function applyAll()
	if on() then
		for g in pairs(watched) do if g.Parent then schedule(g) end end
		pcall(passPillars)
	else
		restoreAll()
	end
end
sw.Changed:Connect(applyAll)
if pillarSw then
	pillarSw.Changed:Connect(function()
		if pillarsOn() then pcall(passPillars)
		else
			for d in pairs(ours) do restoreInst(d) end
			table.clear(ours)
		end
	end)
end
task.defer(function()
	task.wait(2)
	if on() then pcall(passPillars) end
end)
local arenaWatch = workspace:FindFirstChild("Arena")
if arenaWatch then
	arenaWatch.DescendantAdded:Connect(function(d)
		if d:IsA("BasePart") and (d.Name == "shaft_geom" or d.Name == "capital_geom" or d.Name == "abacus_geom") and pillarsOn() then
			task.delay(0.5, function() pcall(passPillars) end)
		end
	end)
end
````

## s0547-part-1

Path: `StarterPlayer/StarterPlayerScripts/SOPKitSoundFeel.client.lua`

Class: LocalScript. Source line 1; part 1 of 1. Full script SHA-256: `9e10ce5a6a54ff1ac8de490d12d505ea8bcb5890a3810c5bf647f5ed441f4930`.

````lua
-- SOPKitSoundFeel (Tab kit sound lab, Oct 15 2026, SOP Test v288): CLIENT-ONLY sound + feel for all 17 kits.
-- Data: ReplicatedStorage.SOPKitSoundDefs. Changes NO ability logic: no damage, cooldown, duration, knockback, remote args.
-- Hooks (read-only): UseKitAbility.OnClientEvent (own cast, cd > 0 = success), GrappleStart.OnClientEvent (own web),
-- the generic AbilityFX one-shot Sound that the server parents to a caster's HumanoidRootPart (any player's cast: muted
-- LOCALLY and replaced by that kit's own set), attributes Phased / SlothImmune / AirWalking / WaterMeter / ActiveKit.
-- Sounds route through the v287 mix: SOPAudio.group("SFX") = SoundService.SOPMaster.SOP_SFX (it applies the sliders).
-- Feel (own casts only): FOV punch + tiny camera nudge (skipped with Reduced Motion or Camera Shake off) and a soft
-- screen flash in the kit colour (skipped with Low Detail / visual effects off). One feel at a time, never stacked.
-- ROLLBACK: StarterPlayerScripts.SOPKitSoundFeel.Disabled = true (the generic AbilityFX sounds come back by themselves).
local Players = game:GetService("Players")
local RS = game:GetService("ReplicatedStorage")
local SoundService = game:GetService("SoundService")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")
local player = Players.LocalPlayer
local okD, D = pcall(function() return require(RS:WaitForChild("SOPKitSoundDefs", 15)) end)
if not okD or type(D) ~= "table" then return end
local okA, Abil = pcall(function() return require(RS:WaitForChild("KitAbilities", 15)) end)
if not okA then Abil = {} end

-- ===== mix =====
-- v288 (lane A): routed to the v287 mix, ReplicatedStorage.SOPAudio's SFX group (SoundService.SOPMaster > SOP_SFX, under
-- the SOPLimiter compressor). That group already follows Settings Game Volume x Effects Volume (SOPAudio.applyVolumes),
-- so the cue volumes are NOT scaled by the sliders a second time here. No SoundService.SFX group is made.
-- Only if SOPAudio is missing (an older place) do the sounds play ungrouped and scale by the sliders themselves.
local okSA, SOPA = pcall(function() return require(RS:WaitForChild("SOPAudio", 10)) end)
local group = nil
if okSA and type(SOPA) == "table" and type(SOPA.group) == "function" then
	local okG, g = pcall(SOPA.group, "SFX")
	if okG and typeof(g) == "Instance" and g:IsA("SoundGroup") then group = g end
end
local groupScales = group ~= nil
local function settingVol()
	if groupScales then return 1 end -- SOP_SFX already applies Game x Effects volume
	local g = player:GetAttribute("GameVolume")
	local s = player:GetAttribute("SFXVolume")
	g = type(g) == "number" and math.clamp(g, 0, 1) or 1
	s = type(s) == "number" and math.clamp(s, 0, 1) or 1
	return g * s
end
local rng = Random.new()
local function pitchOf(centre) return (centre or 1) * (1 + rng:NextNumber(-D.PITCH_VAR, D.PITCH_VAR)) end
local function make(cue, parent, looped)
	local s = Instance.new("Sound")
	s.Name = "SOPKitSfx"
	s.SoundId = "rbxassetid://" .. tostring(cue.id)
	s.Volume = (cue.vol or 0.5) * settingVol()
	s.PlaybackSpeed = pitchOf(cue.pitch)
	s.SoundGroup = group
	s.Looped = looped == true
	s.RollOffMaxDistance = 120
	s:SetAttribute("SOPKitSound", true)
	s.Parent = parent or SoundService
	return s
end
local function playCue(cue, parent)
	local function go()
		if parent and not parent.Parent then return end
		local s = make(cue, parent, false)
		s:Play()
		s.Ended:Connect(function() s:Destroy() end)
		if cue.len then
			task.delay(cue.len / math.max(s.PlaybackSpeed, 0.1), function()
				if s.Parent then TweenService:Create(s, TweenInfo.new(0.15), { Volume = 0 }):Play() end
			end)
		end
		task.delay(8, function() if s.Parent then s:Destroy() end end)
	end
	if cue.delay and cue.delay > 0 then task.delay(cue.delay, go) else go() end
end
local function playSet(list, parent)
	if type(list) ~= "table" then return end
	for _, cue in ipairs(list) do playCue(cue, parent) end
end
local function rootOf(p)
	local c = p and p.Character
	return c and c:FindFirstChild("HumanoidRootPart")
end

-- ===== feel (own casts only) =====
local function reduced() return player:GetAttribute("ReducedMotion") == true or player:GetAttribute("CameraShake") == false end
local function lowDetail()
	return player:GetAttribute("LowDetailMode") == true or player:GetAttribute("DisableVisualEffects") == true
end
local flashGui, flashFrame
local function ensureFlash()
	if flashFrame and flashFrame.Parent and flashGui.Parent then return flashFrame end
	local pg = player:FindFirstChildOfClass("PlayerGui")
	if not pg then return nil end
	flashGui = Instance.new("ScreenGui")
	flashGui.Name = "SOPKitFeelFlash"
	flashGui.IgnoreGuiInset = true
	flashGui.ResetOnSpawn = false
	flashGui.DisplayOrder = 2
	flashGui.Parent = pg
	flashFrame = Instance.new("Frame")
	flashFrame.Name = "Flash"
	flashFrame.Size = UDim2.fromScale(1, 1)
	flashFrame.BorderSizePixel = 0
	flashFrame.BackgroundTransparency = 1
	flashFrame.Active = false
	flashFrame.Parent = flashGui
	return flashFrame
end
local feelGen = 0
local nudge = CFrame.new()
local baseFov
-- v289 BUG FIX (camera creep): the nudge is taken back off just before Roblox's camera scripts run (they read the camera's
-- CFrame back each frame, so a nudge left on it became a permanent tilt). Only undone if nothing else moved the camera.
local kitApplied = nil
RunService:BindToRenderStep("SOPKitFeelUndo", Enum.RenderPriority.Camera.Value - 1, function()
	local ap = kitApplied
	kitApplied = nil
	if not ap then return end
	local cam = workspace.CurrentCamera
	if cam and cam == ap.cam then
		local c = cam.CFrame
		if (c.Position - ap.set.Position).Magnitude < 1e-3 and c.LookVector:Dot(ap.set.LookVector) > 0.999999 and c.UpVector:Dot(ap.set.UpVector) > 0.999999 then
			cam.CFrame = ap.set * ap.off:Inverse()
		end
	end
end)
RunService:BindToRenderStep("SOPKitFeel", Enum.RenderPriority.Camera.Value + 2, function()
	if reduced() then nudge = CFrame.new() end
	if nudge ~= CFrame.new() and not _G.SOPKillCamActive then
		local cam = workspace.CurrentCamera
		if cam then
			local off = nudge
			local set = cam.CFrame * off
			cam.CFrame = set
			kitApplied = { cam = cam, set = set, off = off }
		end
	end
end)
local function feel(def)
	if not def then return end
	feelGen += 1
	nudge = CFrame.new()
	local gen = feelGen
	local tier = def.tier or 1
	-- v97x (Tab bug hunt): Settings > Screen Flash off = no kit-colour screen flash (the sound and the camera feel stay)
	if not lowDetail() and player:GetAttribute("ScreenFlash") ~= false then
		local f = ensureFlash()
		if f then
			f.BackgroundColor3 = def.col or Color3.new(1, 1, 1)
			f.BackgroundTransparency = 1 - (0.06 + 0.05 * tier)
			TweenService:Create(f, TweenInfo.new(0.22 + 0.06 * tier), { BackgroundTransparency = 1 }):Play()
		end
	end
	if reduced() or _G.SOPKillCamActive then return end
	local cam = workspace.CurrentCamera
	if cam and def.fov and def.fov ~= 0 then
		baseFov = baseFov or cam.FieldOfView
		local from = baseFov
		cam.FieldOfView = from + def.fov
		local tw = TweenService:Create(cam, TweenInfo.new(0.35, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), { FieldOfView = from })
		tw:Play()
		tw.Completed:Connect(function() if gen == feelGen then baseFov = nil end end)
	end
	local amp = def.shake or 0
	if amp > 0 then
		task.spawn(function()
			local t0 = os.clock()
			local dur = 0.12 + 0.05 * tier
			while gen == feelGen and not reduced() and os.clock() - t0 < dur do
				local k = 1 - (os.clock() - t0) / dur
				local up = def.dir == "up" and 0.6 or 0
				nudge = CFrame.new(rng:NextNumber(-1, 1) * amp * 0.25 * k, (rng:NextNumber(-1, 1) * 0.25 + up) * amp * k, 0)
					* CFrame.Angles(math.rad(rng:NextNumber(-1, 1) * amp * 1.2 * k), 0, math.rad(rng:NextNumber(-1, 1) * amp * 1.5 * k))
				RunService.RenderStepped:Wait()
			end
			if gen == feelGen then nudge = CFrame.new() end
		end)
	end
end

-- ===== sustain / end =====
local active = {} -- [player] = { gen, loop }
local function stopSustain(p, playEnd)
	local a = active[p]
	if not a then return end
	active[p] = nil
	if a.loop then a.loop:Destroy() end
	if playEnd and a.def and a.def.finish then playSet(a.def.finish, rootOf(p)) end
end
local function sustain(p, kit, def)
	stopSustain(p, false)
	if not (def.loop or def.tick or def.finish) then return end
	local a = { def = def }
	active[p] = a
	local root = rootOf(p)
	local mine = p == player
	if mine and def.loop and root then
		a.loop = make(def.loop, root, true)
		a.loop:Play()
	end
	local ab = Abil[kit] or {}
	local dur = ab.duration or 4
	if def.tick and mine then
		task.spawn(function()
			local t0 = os.clock()
			while active[p] == a and os.clock() - t0 < dur do
				playCue(def.tick, rootOf(p))
				task.wait(0.5)
			end
		end)
	end
	if def.loopFor == "duration" then
		task.delay(dur, function() if active[p] == a then stopSustain(p, true) end end)
	else
		task.delay(12, function() if active[p] == a then stopSustain(p, true) end end) -- safety net
	end
end

-- ===== casts =====
local lastCast = {}
local function onCast(p, kit, fromServerSound)
	local def = D.KITS[kit]
	if not def then return end
	local now = os.clock()
	if lastCast[p] and now - lastCast[p] < 0.5 then return end
	lastCast[p] = now
	local root = rootOf(p)
	playSet(def.activate, root)
	sustain(p, kit, def)
	if p == player then
		feel(def)
		if def.land then
			local hum = p.Character and p.Character:FindFirstChildOfClass("Humanoid")
			if hum then
				local conn
				conn = hum.StateChanged:Connect(function(_, new)
					if new == Enum.HumanoidStateType.Landed then
						conn:Disconnect()
						playSet(def.land, rootOf(p))
					end
				end)
				task.delay(5, function() if conn.Connected then conn:Disconnect() end end)
			end
		end
	elseif def.victim then
		local me, them = rootOf(player), root
		local ab = Abil[kit] or {}
		if me and them and (me.Position - them.Position).Magnitude <= (ab.radius or 20) + D.VICTIM_RADIUS_PAD then
			playSet(def.victim, me)
		end
	end
end

local remote = RS:WaitForChild("UseKitAbility", 20)
if remote then
	remote.OnClientEvent:Connect(function(kitName, cd, failMsg)
		if type(kitName) ~= "string" or failMsg then return end
		if type(cd) == "number" and cd > 0 then onCast(player, kitName, false) end
	end)
end
local grapple = RS:FindFirstChild("GrappleStart") or RS:WaitForChild("GrappleStart", 5)
if grapple then
	grapple.OnClientEvent:Connect(function()
		local def = D.KITS["Web Shooter"]
		if def and def.attach then task.delay(0.12, function() playSet(def.attach, rootOf(player)) end) end
	end)
end

-- the server's generic AbilityFX one-shot on a caster's root: hide it here, play the kit's own set instead
local SUP = {}
for _, id in ipairs(D.SUPPRESS or {}) do SUP["rbxassetid://" .. tostring(id)] = true end
local lastFx = {}
task.spawn(function()
	local fx = workspace:WaitForChild("AbilityFX", 30)
	if not fx then return end
	fx.ChildAdded:Connect(function(part)
		if not part:IsA("BasePart") then return end
		local now = os.clock()
		for _, p in ipairs(Players:GetPlayers()) do
			local r = rootOf(p)
			if r and (r.Position - part.Position).Magnitude < 9 then lastFx[p] = now end
		end
	end)
end)
local function castEvidence(p, kit)
	if p == player then return lastCast[p] ~= nil and os.clock() - lastCast[p] < 0.6 end
	if kit == "Web Shooter" or kit == "Phoenix" then return true end
	if kit == "Sloth" and p:GetAttribute("SlothImmune") == true then return true end
	return lastFx[p] ~= nil and os.clock() - lastFx[p] < 0.4
end
-- bug hunt 2 (Nov 10): per-player / per-body connections are kept and cut on respawn and on leave (they used to pile up: one
-- more root watcher per respawn of every player, and the attribute watchers + lastFx of players who left stayed for the server's life)
local charConns = {} -- [player] = { conn } for the current body
local playerConns = {} -- [player] = { conn } on the Player itself
local function cutAll(t) if t then for _, c in ipairs(t) do pcall(function() c:Disconnect() end) end end end
local function watchRoot(p, root)
	charConns[p] = charConns[p] or {}
	table.insert(charConns[p], root.ChildAdded:Connect(function(ch)
		if not ch:IsA("Sound") or ch:GetAttribute("SOPKitSound") or not SUP[ch.SoundId] then return end
		local kit = p:GetAttribute("CurrentKit")
		if not D.KITS[kit] then return end
		if not Abil[kit] and kit ~= "Phoenix" then return end
		local v = ch.Volume
		ch.Volume = 0 -- hide the generic one-shot here; give it back if this turns out not to be a kit cast
		local function decide()
			if castEvidence(p, kit) then
				if p ~= player then onCast(p, kit, true) end -- own casts are played from UseKitAbility
				return true
			end
			return false
		end
		if not decide() then
			task.delay(0.15, function()
				if not decide() and ch.Parent then ch.Volume = v end
			end)
		end
	end))
end
local function watchPlayer(p)
	if playerConns[p] then return end
	local pc = {}
	playerConns[p] = pc
	local function onChar(c)
		stopSustain(p, false)
		cutAll(charConns[p])
		charConns[p] = {}
		task.spawn(function()
			local root = c:WaitForChild("HumanoidRootPart", 10)
			if root and p.Character == c and playerConns[p] == pc then watchRoot(p, root) end
		end)
		pcall(function() -- v288 lane A: guarded (a stand-in character without attribute signals must not stop the watcher)
			table.insert(charConns[p], c:GetAttributeChangedSignal("Phased"):Connect(function()
				if c:GetAttribute("Phased") ~= true and active[p] and active[p].def.loopFor == "Phased" then stopSustain(p, true) end
			end))
		end)
	end
	table.insert(pc, p.CharacterAdded:Connect(onChar))
	if p.Character then onChar(p.Character) end
	table.insert(pc, p:GetAttributeChangedSignal("SlothImmune"):Connect(function()
		if p:GetAttribute("SlothImmune") ~= true and active[p] and active[p].def.loopFor == "SlothImmune" then stopSustain(p, true) end
	end))
	-- Keyboard Warrior air-walk (passive): keyboard clatter on, soft typing while walking (own only), close on end
	local typing = 0
	table.insert(pc, p:GetAttributeChangedSignal("AirWalking"):Connect(function()
		local def = D.KITS["Keyboard Warrior"]
		if p:GetAttribute("AirWalking") == true then
			playSet(def.start, rootOf(p))
			if p == player then
				feel({ tier = 1, col = def.col, shake = def.shake })
				typing += 1
				local my = typing
				task.spawn(function()
					while my == typing and p:GetAttribute("AirWalking") == true do
						local hum = p.Character and p.Character:FindFirstChildOfClass("Humanoid")
						if hum and hum.MoveDirection.Magnitude > 0.1 then playCue(def.type, rootOf(p)) end
						task.wait(0.22 + rng:NextNumber(0, 0.08))
					end
				end)
			end
		else
			typing += 1
			playSet(def.finish, rootOf(p))
		end
	end))
	-- morph in / out (any kit), from the replicated ActiveKit attribute
	table.insert(pc, p:GetAttributeChangedSignal("ActiveKit"):Connect(function()
		local k = p:GetAttribute("ActiveKit")
		task.delay(0.15, function()
			local r = rootOf(p)
			if k then
				playSet(D.MORPH_IN, r)
				if p == player then local def = D.KITS[k] feel({ tier = 1, col = def and def.col, shake = 0.08 }) end
			else
				playSet(D.MORPH_OUT, r)
			end
		end)
	end))
end
for _, p in ipairs(Players:GetPlayers()) do watchPlayer(p) end
Players.PlayerAdded:Connect(watchPlayer)
Players.PlayerRemoving:Connect(function(p)
	stopSustain(p, false)
	lastCast[p] = nil
	lastFx[p] = nil
	cutAll(charConns[p]) charConns[p] = nil
	cutAll(playerConns[p]) playerConns[p] = nil
end)

-- Swimmer water meter (passive, own only): bubbles when the meter starts draining, a beep at low, a pop when empty
do
	local def = D.KITS.Swimmer
	local last, warned = nil, false
	player:GetAttributeChangedSignal("WaterMeter"):Connect(function()
		local m = player:GetAttribute("WaterMeter")
		if type(m) ~= "number" or player:GetAttribute("InRound") ~= true then last = m return end
		if last and m < last then
			if last >= 4.9 then playSet(def.start, rootOf(player)) warned = false end
			if not warned and m <= 1.5 and m > 0 then warned = true playSet(def.low, rootOf(player)) feel({ tier = 1, col = def.col }) end
			if m <= 0 and last > 0 then playSet(def.empty, rootOf(player)) end
		elseif last and m > last then
			warned = false
		end
		last = m
	end)
end
````

## s0548-part-1

Path: `StarterPlayer/StarterPlayerScripts/SOPLeaderboard.client.lua`

Class: LocalScript. Source line 1; part 1 of 1. Full script SHA-256: `4a0dd81711ef69c60e5a8228f8e6cb1cd9f825e40a28327e4e168c4246b856d9`.

````lua
-- SOPLeaderboard (Tab, Oct 23 2026, nextpass task ee7ad545): the People / Wins / Coins board starts COLLAPSED.
-- Why: Roblox's own player list opens by itself on every PC join and sat over the top-right "Starting in" banner and the
-- podium card (fix-pass sweep P2-9). Roblox gives games no way to start its list closed, so the list is switched off here
-- and this compact board stands in for it: a small trophy pill in the top-right corner of the top bar, tap/click it (or
-- press Tab, like Roblox's) to open the same People / Wins / Coins table, tap it again (or Tab) to close. Reads the same
-- leaderstats (Wins, Coins), nothing written anywhere. Rollback: delete this LocalScript (Roblox's list comes back).
local Players = game:GetService("Players")
local StarterGui = game:GetService("StarterGui")
local UIS = game:GetService("UserInputService")
local GuiService = game:GetService("GuiService")
local TweenService = game:GetService("TweenService")
local player = Players.LocalPlayer

task.spawn(function() -- SetCoreGuiEnabled can fail until the core scripts are up
	for _ = 1, 40 do
		if pcall(function() StarterGui:SetCoreGuiEnabled(Enum.CoreGuiType.PlayerList, false) end) then break end
		task.wait(0.25)
	end
end)

local function hex(h) return Color3.fromRGB(tonumber(h:sub(1, 2), 16), tonumber(h:sub(3, 4), 16), tonumber(h:sub(5, 6), 16)) end
-- Nov 2 2026 (overnight job B, lane gui2b; the owner Nov 1: every GUI in the Shop GUI's colour scheme): the dark board takes the Shop's
-- white "balance box" look - white face, ink outline, navy text, a light-gold row for you, orange wins. Look only.
local D0, D1, D2, GOLD, TXT, DIM = hex("FFFFFF"), hex("E9EDF6"), hex("FFE7A3"), hex("F0700F"), hex("1B1F3B"), hex("6B7090")
local FONT = Enum.Font.FredokaOne

local function new(cls, props, kids)
	local o = Instance.new(cls)
	for k, v in pairs(props) do o[k] = v end
	for _, c in ipairs(kids or {}) do c.Parent = o end
	return o
end
local function corner(r) return new("UICorner", { CornerRadius = UDim.new(0, r) }) end
local function stroke(t, c) return new("UIStroke", { Thickness = t + 0.5, Color = c or hex("15131F"), ApplyStrokeMode = Enum.ApplyStrokeMode.Border }) end

local gui = new("ScreenGui", { Name = "SOPLeaderboardGui", ResetOnSpawn = false, IgnoreGuiInset = true, DisplayOrder = 6,
	ZIndexBehavior = Enum.ZIndexBehavior.Sibling })

local function topInset()
	local ok, a = pcall(function() return GuiService:GetGuiInset() end)
	local h = (ok and a and a.Y) or 0
	if h < 30 then h = 36 end
	return h
end

local pill = new("TextButton", { Name = "BoardPill", AnchorPoint = Vector2.new(1, 0.5), BackgroundColor3 = D0, AutoButtonColor = false,
	Text = "", Size = UDim2.fromOffset(44, 32), Parent = gui }, { corner(16), stroke(2) })
-- Nov 10 journey QA (task b069d3e3): the pill showed the trophy EMOJI (looks different per device, not the game's style);
-- now the game's own trophy icon (hud_trophy, already used by the HUD, Quests, Index and the win screen)
local pillIcon = new("ImageLabel", { Name = "TrophyIcon", BackgroundTransparency = 1, AnchorPoint = Vector2.new(0.5, 0.5),
	Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.fromScale(0.62, 0.78), Image = "rbxassetid://125136464314563",
	ScaleType = Enum.ScaleType.Fit, ImageColor3 = Color3.new(1, 1, 1), Parent = pill })

local panel = new("Frame", { Name = "Board", AnchorPoint = Vector2.new(1, 0), BackgroundColor3 = D0, BackgroundTransparency = 0,
	Size = UDim2.fromOffset(300, 64), Visible = false, Parent = gui }, { corner(12), stroke(2) })
local header = new("Frame", { BackgroundColor3 = D1, Size = UDim2.new(1, 0, 0, 32), Parent = panel }, { corner(12) })
local function col(parent, text, x, w, align, color, size)
	return new("TextLabel", { BackgroundTransparency = 1, Position = UDim2.new(x, 0, 0, 0), Size = UDim2.new(w, 0, 1, 0), Font = FONT,
		Text = text, TextColor3 = color, TextSize = size or 14, TextXAlignment = align, TextTruncate = Enum.TextTruncate.AtEnd, Parent = parent })
end
col(header, "  People", 0, 0.45, Enum.TextXAlignment.Left, TXT, 14)
col(header, "Wins", 0.45, 0.20, Enum.TextXAlignment.Center, TXT, 14)
col(header, "Coins", 0.65, 0.33, Enum.TextXAlignment.Center, TXT, 14)
local list = new("ScrollingFrame", { BackgroundTransparency = 1, Active = true, ClipsDescendants = true, BorderSizePixel = 0, CanvasSize = UDim2.fromOffset(0, 0),
	AutomaticCanvasSize = Enum.AutomaticSize.Y, ScrollingDirection = Enum.ScrollingDirection.Y, ScrollBarThickness = 4,
	Position = UDim2.fromOffset(0, 34), Size = UDim2.new(1, 0, 1, -36), Parent = panel },
	{ new("UIListLayout", { SortOrder = Enum.SortOrder.LayoutOrder, Padding = UDim.new(0, 2) }) })

new("UIGradient", { Rotation = 90, Color = ColorSequence.new(Color3.fromHex("FFF3D2"), D1), Parent = header })
local ROW = 24
local rows = {}
local function stat(p, n)
	local ls = p:FindFirstChild("leaderstats")
	local v = ls and ls:FindFirstChild(n)
	return (v and (v:IsA("IntValue") or v:IsA("NumberValue"))) and v.Value or 0
end
local function fmt(n)
	local s = tostring(math.floor(n))
	local out = s:reverse():gsub("(%d%d%d)", "%1,"):reverse()
	if out:sub(1, 1) == "," then out = out:sub(2) end
	return out
end
local open = false
local function boardSize(n)
 local cam = workspace.CurrentCamera
 local height = cam and cam.ViewportSize.Y or 720
 local available = math.max(64, height - topInset() - 20)
 return UDim2.fromOffset(300, math.min(38 + n * (ROW + 2), available))
end
local function refresh()
	if not open then return end
	local ps = Players:GetPlayers()
	table.sort(ps, function(a, b)
		local wa, wb = stat(a, "Wins"), stat(b, "Wins")
		if wa ~= wb then return wa > wb end
		return a.DisplayName:lower() < b.DisplayName:lower()
	end)
	for p, r in pairs(rows) do if not p.Parent then r:Destroy() rows[p] = nil end end
	for i, p in ipairs(ps) do
		local r = rows[p]
		if not r then
			r = new("Frame", { BackgroundColor3 = (p == player) and D2 or D1, BackgroundTransparency = (p == player) and 0 or 0.15,
				Size = UDim2.new(1, -8, 0, ROW), Position = UDim2.fromOffset(4, 0), Parent = list }, { corner(8) })
			col(r, "  " .. p.DisplayName, 0, 0.45, Enum.TextXAlignment.Left, TXT, 14).Name = "N"
			col(r, "0", 0.45, 0.20, Enum.TextXAlignment.Center, GOLD, 14).Name = "W"
			col(r, "0", 0.65, 0.33, Enum.TextXAlignment.Center, TXT, 14).Name = "C"
			rows[p] = r
		end
		r.LayoutOrder = i
		r.W.Text = fmt(stat(p, "Wins"))
		r.C.Text = fmt(stat(p, "Coins"))
	end
	panel.Size = boardSize(#ps)
end

local function place()
	local h = topInset()
	pill.Position = UDim2.new(1, -10, 0, h / 2)
	pill.Size = UDim2.fromOffset(44, math.clamp(h - 10, 26, 40))
	panel.Position = UDim2.new(1, -10, 0, h + 4)
 panel.Size = boardSize(#Players:GetPlayers())
end
local function setOpen(v)
	open = v
	panel.Visible = v
	pillIcon.ImageColor3 = v and Color3.fromRGB(215, 220, 232) or Color3.new(1, 1, 1)
	pill.BackgroundColor3 = v and D2 or D0
	if v then refresh() end
end
pill.Activated:Connect(function() setOpen(not open) end)
UIS.InputBegan:Connect(function(input, processed)
	if processed then return end
	if input.KeyCode == Enum.KeyCode.Tab then setOpen(not open) end
end)
-- GuiFixNov11b (the owner's iPhone, Nov 11 7:41 PM: in the countdown the trophy had grown and covered the cash box's +): on touch
-- screens every tap / camera swipe over the pill fires MouseEnter but often no MouseLeave, and the hover grew the pill by
-- 4x2 px from its CURRENT size each time, so it kept growing. Now the hover is mouse-only, grows from the fixed resting
-- size (never stacks) and the resting size is put back. Switch off = the old hover.
local function fixOn() local b = game:GetService("ReplicatedStorage"):FindFirstChild("GuiFixNov11b") return b ~= nil and b.Value == true end
local function restSize() local h = topInset() return UDim2.fromOffset(44, math.clamp(h - 10, 26, 40)) end
pill.MouseEnter:Connect(function()
	if fixOn() then
		if UIS.TouchEnabled and not UIS.MouseEnabled then return end
		TweenService:Create(pill, TweenInfo.new(0.1), { Size = restSize() + UDim2.fromOffset(4, 2) }):Play()
		return
	end
	TweenService:Create(pill, TweenInfo.new(0.1), { Size = pill.Size + UDim2.fromOffset(4, 2) }):Play()
end)
pill.MouseLeave:Connect(function() place() end)
pill.Activated:Connect(function() if fixOn() then task.delay(0.12, place) end end) -- a tap never leaves it grown

place()
pcall(function() workspace.CurrentCamera:GetPropertyChangedSignal("ViewportSize"):Connect(place) end)
gui.Parent = player:WaitForChild("PlayerGui")
setOpen(false) -- starts collapsed on every join
task.spawn(function()
	while gui.Parent do
		task.wait(1)
		if open then pcall(refresh) end
	end
end)
````

## s0549-part-1

Path: `StarterPlayer/StarterPlayerScripts/SOPLobbyDecor.client.lua`

Class: LocalScript. Source line 1; part 1 of 1. Full script SHA-256: `f2f608d29b8d587e861434e5e066487f0064ea20566472837cf8f90b63bbabf5`.

````lua
-- SOPLobbyDecor (Tab, Nov 9 2026 overnight, SOP Test): lobby dressing, built on THIS client from Parts (no uploads, no images).
-- Owner, Nov 8 11:00 PM: "improve the lobby visually". LobbyHub is locked, so nothing of it is touched: this builds a separate
-- Model Workspace.SOPLobbyDecor around the lobby platform (centre 200, 480, 0; 120 x 120).
-- v934 (Owner, Nov 9 4:14 PM: "remove all the yellow orbs and misc pillars decorations in the lobby"): REMOVED the 4 grand corner
-- columns (each with a gold orb), the ring of 12 floating sky pillars (4 with gold orbs), the 16 drifting lantern orbs and the 2 gold
-- orbs on the welcome sign. KEPT: the pearl + gold rim just outside the platform edge (below the floor), the welcome sign on its two
-- posts, and the light lobby-only colour grade.
-- Everything: Anchored, CanCollide / CanTouch / CanQuery off, CastShadow off. Rollback: disable or delete this LocalScript.
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local Lighting = game:GetService("Lighting")
local player = Players.LocalPlayer

local C0 = Vector3.new(200, 480, 0)
local HALF = 60
local FLOOR = 481.5
local WHITE = Color3.new(1, 1, 1)
local function hex(s) return Color3.fromHex(s) end
local PEARL, PEARL2, MARBLE_D = hex("F3F6FB"), hex("E4EAF4"), hex("C9D4E6")
local GOLD, GOLDL, NAVY = hex("F5B73B"), hex("FFD67A"), hex("1E2A4A")

local function lowDetail() return player:GetAttribute("LowDetailMode") == true or player:GetAttribute("DisableVisualEffects") == true end
local function reduced() return player:GetAttribute("ReducedMotion") == true end

local old = workspace:FindFirstChild("SOPLobbyDecor")
if old then old:Destroy() end
local model = Instance.new("Model")
model.Name = "SOPLobbyDecor"

local function part(name, size, cf, color, mat, shape, parent)
	local p = Instance.new("Part")
	p.Name = name
	p.Anchored = true
	p.CanCollide = false
	p.CanTouch = false
	p.CanQuery = false
	p.CastShadow = false
	p.TopSurface = Enum.SurfaceType.Smooth
	p.BottomSurface = Enum.SurfaceType.Smooth
	if shape then p.Shape = shape end
	p.Size = size
	p.CFrame = cf
	p.Color = color
	p.Material = mat or Enum.Material.SmoothPlastic
	p.Parent = parent or model
	return p
end
local function cyl(name, len, d, pos, color, mat, parent)
	return part(name, Vector3.new(len, d, d), CFrame.new(pos) * CFrame.Angles(0, 0, math.rad(90)), color, mat, Enum.PartType.Cylinder, parent)
end
local function ball(name, d, pos, color, mat, parent)
	return part(name, Vector3.new(d, d, d), CFrame.new(pos), color, mat, Enum.PartType.Ball, parent)
end

local lights, emitters, bobbers = {}, {}, {}

-- Stormbreak's layered edge, below the deck. The original glass/platform stays intact.
local BASALT, OXIDE, TIDE = hex("21363E"), hex("9B714A"), hex("88C3BA")
for _, s in ipairs({ {0,-1}, {0,1}, {-1,0}, {1,0} }) do
 local along = s[1] == 0
 local n = Vector3.new(s[1],0,s[2])
 local c = Vector3.new(C0.X,FLOOR-1.37,C0.Z)+n*(HALF+.91)
 local function band(name,pos,w,h,l,color)
  local size=along and Vector3.new(l,h,w) or Vector3.new(w,h,l)
  part(name,size,CFrame.new(pos),color,Enum.Material.SmoothPlastic)
 end
 band("Rim",c,1.68,1.90,121.82,BASALT)
 band("RimSeam",c+n*.86+Vector3.new(0,.55,0),.095,.22,121.82,TIDE)
 band("RimUnder",c-n*.30+Vector3.new(0,-1.17,0),1.18,.42,121.16,hex("152930"))
 band("RimRebate",c+n*.69+Vector3.new(0,-.66,0),.11,.18,121.63,OXIDE)
end

-- Welcome sign assembly removed; lobby rim and lighting retained.

-- ===== practice pad ring (batch 82, practice pad 43a) =====
-- Marks the pad spot in the empty NW corner of the platform, where 43b will
-- clone a DummyTemplates dummy. Flat gold ring + navy centre + pearl dot, at
-- floor level, no collision, same palette as the rim above. Purely visual
-- today: no dummy stands in the world yet, so the % tag (SOPDamagePercentClient)
-- has nothing to attach to until 43b. Kept clear of the spin wheel (SE),
-- champions (S), arena screen (W), explore board (E), obby entry (NE) and
-- the centre spawn. Discs step up (0.12 / 0.18 / 0.24) so no faces z-fight.
local PAD = Vector3.new(152, FLOOR, -48)
cyl("PadRing", 0.12, 12, PAD + Vector3.new(0, 0.06, 0), GOLD, Enum.Material.SmoothPlastic)
cyl("PadCentre", 0.18, 9.2, PAD + Vector3.new(0, 0.09, 0), NAVY, Enum.Material.SmoothPlastic)
cyl("PadDot", 0.24, 2.4, PAD + Vector3.new(0, 0.12, 0), PEARL, Enum.Material.SmoothPlastic)

model.Parent = workspace

-- ===== lobby-only light colour grade =====
local grade = Instance.new("ColorCorrectionEffect")
grade.Name = "SOPLobbyGrade"
grade.Brightness = 0.02
grade.Contrast = 0.06
grade.Saturation = 0.1
grade.TintColor = Color3.fromRGB(255, 251, 244)
grade.Enabled = false
grade.Parent = Lighting
local function inRound() return player:GetAttribute("InRound") == true end
local function nearLobby()
	local ch = player.Character
	local hrp = ch and ch:FindFirstChild("HumanoidRootPart")
	if not hrp then return not inRound() end
	return (hrp.Position - C0).Magnitude < 260
end

-- ===== settings: Low Detail / Particle FX off = no sparkles, no lights =====
local function applyDetail()
	local ld = lowDetail()
	for _, e in ipairs(emitters) do e.Enabled = not ld end
	for _, l in ipairs(lights) do l.Enabled = not ld end
end
applyDetail()
player:GetAttributeChangedSignal("LowDetailMode"):Connect(applyDetail)
player:GetAttributeChangedSignal("DisableVisualEffects"):Connect(applyDetail)

-- ===== motion: gentle bobbing, only while the lobby is near (saves the round's frame time) =====
local t, acc = 0, 0
RunService.Heartbeat:Connect(function(dt)
	acc += dt
	if acc < 1 / 30 then return end
	local step = acc
	acc = 0
	local near = nearLobby()
	grade.Enabled = near and not inRound()
	if not near or reduced() then return end
	t += step
	for _, b in ipairs(bobbers) do
		local dy = math.sin(t * b.speed + b.ph) * b.amp
		for k, p in ipairs(b.parts) do p.CFrame = b.base[k] + Vector3.new(0, dy, 0) end
	end
end)
````

## s0550-part-1

Path: `StarterPlayer/StarterPlayerScripts/SOPLuckOrbClient.client.lua`

Class: LocalScript. Source line 1; part 1 of 1. Full script SHA-256: `723258fd6e5ee9bf0975d35ce1391f13ea3a4adde2323aafd6a6822f2a899a33`.

````lua
-- SOPLuckOrbClient (StarterPlayerScripts LocalScript) - Tab, Nov 9 2026, SOP Test. The player's side of the lobby Luck Orb
-- (ServerScriptService.SOPLuckObby): toasts, the prompt's countdown text, the "2x LUCK" badge on the Roll button (and on the
-- roll screen) while a charge is waiting, and the orb's gentle bob. Look only: every rule lives on the server.
-- Style: white panel #FFFFFF, navy #1E2A4A text, slate #5A6785, gold #F5B73B, FredokaOne. ROLLBACK: delete this script.
local Players = game:GetService("Players")
local RS = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")
local player = Players.LocalPlayer

local function hex(s) return Color3.fromHex(s) end
local WHITE, NAVY, SLATE, GOLD = hex("FFFFFF"), hex("1E2A4A"), hex("5A6785"), hex("F5B73B")
local GREEN, GREENL, GREEND = hex("2EE88A"), hex("A8FFD0"), hex("12B866")
local FONT = Enum.Font.FredokaOne
local COOLDOWN = 300

local function now() return workspace:GetServerTimeNow() end
local function hasCharge() return player:GetAttribute("LuckOrbCharge") == true end
local function left() return math.max(0, (tonumber(player:GetAttribute("LuckOrbReadyAt")) or 0) - now()) end
local function mmss(sec) sec = math.ceil(sec) return string.format("%d:%02d", sec // 60, sec % 60) end

-- ===== toast =====
local pg = player:WaitForChild("PlayerGui")
local gui = Instance.new("ScreenGui")
gui.Name = "SOPLuckOrbUI"
gui.ResetOnSpawn = false
gui.IgnoreGuiInset = true
gui.DisplayOrder = 520 -- above the roll screen (500)
gui:SetAttribute("PanelHudKeep", true) -- PanelHud switches every other ScreenGui off while a panel (the roll screen) is open
gui.Parent = pg

-- v941: a bigger, clearer toast (the owner, 5:49 PM Nov 9: "it's super small ... add like luck gui icon"), at 0.34 of the screen height.
-- v942 (the owner, 6:12 PM Nov 9: "give sum more space for the 2x luck then for the gui, the clover luck icon rn is sum random one u
-- made i dont want that, use the 2x luck icon in the Shop GUI instead"): the home-made clover is gone; the icon is the Shop's own
-- 2x Luck pass art (ShopConfig.Art.luck2x, the image the Shop's "2x LUCK" pass card shows; an already-approved image, no upload),
-- with the Shop's soft drop shadow. The panel is laid out by hand from the real text sizes (TextService), wider, with 26 px between
-- the icon and the text, 40 px after the text and 22 px above and below, so the words never touch or clip the panel; on a small
-- screen the whole toast shrinks to fit inside 92 % of the screen width.
local TextService = game:GetService("TextService")
local LUCK_ICON = "rbxassetid://121521400614244" -- = ReplicatedStorage.ShopConfig Art.luck2x (Shop pass card "2x LUCK"), no ImageRect
local NAVYD = hex("040D29")
local PAD_L, ICON, GAP, PAD_R, PAD_Y, LINE_GAP, MIN_W = 24, 84, 26, 40, 22, 4, 470
local TITLE_SIZE, SUB_SIZE = 32, 19
local shadow = Instance.new("Frame")
shadow.Name = "ToastShadow"
shadow.AnchorPoint = Vector2.new(0.5, 0.5)
shadow.BackgroundColor3 = NAVYD
shadow.BackgroundTransparency = 0.82
shadow.BorderSizePixel = 0
shadow.Visible = false
shadow.ZIndex = 1
shadow.Parent = gui
local shadowCorner = Instance.new("UICorner") shadowCorner.CornerRadius = UDim.new(0, 22) shadowCorner.Parent = shadow

local toast = Instance.new("Frame")
toast.Name = "Toast"
toast.AnchorPoint = Vector2.new(0.5, 0.5)
toast.Position = UDim2.fromScale(0.5, 0.34)
toast.Size = UDim2.fromOffset(MIN_W, 124)
toast.BackgroundColor3 = WHITE
toast.BorderSizePixel = 0
toast.ClipsDescendants = false
toast.Visible = false
toast.ZIndex = 2
toast.Parent = gui
local toastCorner = Instance.new("UICorner") toastCorner.CornerRadius = UDim.new(0, 20) toastCorner.Parent = toast
local tStroke = Instance.new("UIStroke") tStroke.Thickness = 3 tStroke.Color = GREEND tStroke.ApplyStrokeMode = Enum.ApplyStrokeMode.Border tStroke.Parent = toast

-- the Shop's 2x Luck icon, square, Fit, with the Shop's hard drop shadow under it
local icon = Instance.new("Frame")
icon.Name = "LuckIcon"
icon.AnchorPoint = Vector2.new(0.5, 0.5)
icon.Size = UDim2.fromOffset(ICON, ICON)
icon.BackgroundTransparency = 1
icon.ZIndex = 2
icon.Parent = toast
local iconDrop = Instance.new("ImageLabel")
iconDrop.Name = "Drop"
iconDrop.BackgroundTransparency = 1
iconDrop.Image = LUCK_ICON
iconDrop.ScaleType = Enum.ScaleType.Fit
iconDrop.ImageColor3 = Color3.fromRGB(10, 10, 25)
iconDrop.ImageTransparency = 0.72
iconDrop.Size = UDim2.fromScale(1, 1)
iconDrop.Position = UDim2.fromOffset(0, 4)
iconDrop.ZIndex = 3
iconDrop.Parent = icon
local iconImg = Instance.new("ImageLabel")
iconImg.Name = "Art"
iconImg.BackgroundTransparency = 1
iconImg.Image = LUCK_ICON
iconImg.ScaleType = Enum.ScaleType.Fit
iconImg.Size = UDim2.fromScale(1, 1)
iconImg.ZIndex = 4
iconImg.Parent = icon
local iconScale = Instance.new("UIScale") iconScale.Parent = icon

local function lbl(name, size, color)
	local l = Instance.new("TextLabel")
	l.Name = name
	l.BackgroundTransparency = 1
	l.Font = FONT l.TextSize = size l.TextColor3 = color l.Text = ""
	l.TextXAlignment = Enum.TextXAlignment.Left l.TextYAlignment = Enum.TextYAlignment.Center
	l.TextWrapped = false
	l.ZIndex = 3
	l.Parent = toast
	return l
end
local tTitle = lbl("Title", TITLE_SIZE, NAVY)
local tSub = lbl("Sub", SUB_SIZE, SLATE)
local tScale = Instance.new("UIScale") tScale.Parent = toast
local sScale = Instance.new("UIScale") sScale.Parent = shadow
local function textSize(s, size)
	if s == "" then return Vector2.zero end
	local ok, v = pcall(function() return TextService:GetTextSize(s, size, FONT, Vector2.new(4000, 400)) end)
	return ok and v or Vector2.new(#s * size * 0.56, size * 1.2)
end
-- lays the panel out from the text actually showing: [pad][icon][gap][text][pad], the panel as wide as it needs (never under MIN_W)
local panelW, panelH = MIN_W, 124
local holdW = 0 -- a toast never shrinks while it shows (the countdown's digits change width), so it doesn't wobble
local function layout()
	local a = textSize(tTitle.Text, TITLE_SIZE)
	local b = tSub.Visible and textSize(tSub.Text, SUB_SIZE) or Vector2.zero
	local textW = math.ceil(math.max(a.X, b.X)) + 4
	local textH = math.ceil(a.Y + (b.Y > 0 and (LINE_GAP + b.Y) or 0))
	panelW = math.max(MIN_W, PAD_L + ICON + GAP + textW + PAD_R, holdW)
	holdW = panelW
	panelH = math.max(ICON, textH) + 2 * PAD_Y
	toast.Size = UDim2.fromOffset(panelW, panelH)
	icon.Position = UDim2.fromOffset(PAD_L + ICON / 2, panelH / 2)
	local x = PAD_L + ICON + GAP
	local y = (panelH - textH) / 2
	tTitle.Size = UDim2.fromOffset(textW, math.ceil(a.Y))
	tTitle.Position = UDim2.fromOffset(x, y)
	tSub.Size = UDim2.fromOffset(textW, math.ceil(b.Y))
	tSub.Position = UDim2.fromOffset(x, y + math.ceil(a.Y) + LINE_GAP)
end
-- phones: shrink with the screen (never below 0.62, never above 1), and always small enough to sit inside 92 % of the width
local function fitScale()
	local cam = workspace.CurrentCamera
	local vp = cam and cam.ViewportSize or Vector2.new(1280, 720)
	local s = math.clamp(math.min(vp.X / 1100, vp.Y / 620), 0.62, 1)
	return math.min(s, vp.X * 0.92 / panelW)
end
local function syncShadow()
	shadow.Size = UDim2.fromOffset(panelW, panelH)
	shadow.Position = UDim2.new(0.5, 0, 0.34, 5 * tScale.Scale)
	sScale.Scale = tScale.Scale
	shadow.Visible = toast.Visible
end
local seq = 0
local liveCooldown = false -- the recharging toast counts down while it shows
local function setTitle(s)
	if tTitle.Text ~= s then tTitle.Text = s layout() syncShadow() end
end
local function showToast(title, sub, good, secs, counting)
	seq += 1
	local my = seq
	liveCooldown = counting == true
	tTitle.Text = title
	tSub.Text = sub or ""
	tSub.Visible = sub ~= nil and sub ~= ""
	tStroke.Color = good and GREEND or hex("C9D4E6")
	holdW = 0
	layout()
	toast.Visible = true
	local fit = fitScale()
	tScale.Scale = fit * 0.85
	syncShadow()
	TweenService:Create(tScale, TweenInfo.new(0.18, Enum.EasingStyle.Back, Enum.EasingDirection.Out), { Scale = fit }):Play()
	iconScale.Scale = 0.8
	TweenService:Create(iconScale, TweenInfo.new(0.35, Enum.EasingStyle.Back, Enum.EasingDirection.Out), { Scale = 1 }):Play()
	task.delay(secs or 2.6, function() if my == seq then toast.Visible = false liveCooldown = false syncShadow() end end)
end
tScale:GetPropertyChangedSignal("Scale"):Connect(syncShadow)

local ev = RS:WaitForChild("SOPLuckOrbEvent", 30)
if ev then
	ev.OnClientEvent:Connect(function(kind, a)
		if kind == "granted" then
			showToast("2x Luck active for your next spin!", "Roll a blessing to use it", true, 3.6)
		elseif kind == "cooldown" then
			showToast("Luck Orb recharging: " .. mmss(tonumber(a) or left()), "One 2x Luck every 5 minutes", false, 3, true)
		elseif kind == "stacked" then
			showToast("Your 2x Luck is already waiting!", "Use it on your next spin first", false, 2.4)
		elseif kind == "used" then
			showToast("2x Luck used on this roll!", "Every rarity above Common had double the chance", true, 4)
		elseif kind == "wait" then
			showToast("The Luck Orb is waking up", "Try again in a moment", false, 2)
		end
	end)
end

-- ===== the prompt's text (local only: shows YOUR countdown) + the orb dims while it is not ready for you =====
local obby = workspace:WaitForChild("SOPLuckObby", 60)
local orbModel = obby and obby:WaitForChild("LuckOrb", 10)
local orb = orbModel and orbModel:WaitForChild("Orb", 10)
local prompt = orb and orb:WaitForChild("PromptAttachment", 10)
prompt = prompt and prompt:WaitForChild("LuckPrompt", 10)
local halo = orbModel and orbModel:FindFirstChild("Halo")
local light = orb and orb:FindFirstChildOfClass("PointLight")
local sparkles = orb and orb:FindFirstChild("FX") and orb.FX:FindFirstChild("Sparkles")

local function lowDetail() return player:GetAttribute("LowDetailMode") == true or player:GetAttribute("DisableVisualEffects") == true end

-- gentle bob (client side, look only; v941: the gold bead rings are gone)
local basePos = orb and orb.Position

local lastText = ""
local function refresh()
	if not prompt then return end
	local txt
	local ready = false
	if hasCharge() then
		txt = "2x Luck (waiting)"
	elseif left() > 0 then
		txt = "2x Luck (" .. mmss(left()) .. ")"
	else
		txt = "2x Luck"
		ready = true
	end
	if txt ~= lastText then prompt.ActionText = txt lastText = txt end
	if orb then
		orb.Color = ready and GREEN or hex("8FD9B4")
		if halo then halo.Transparency = ready and 0.25 or 0.7 end
		if light then light.Enabled = not lowDetail() light.Brightness = ready and 2.2 or 0.7 end
		if sparkles then sparkles.Enabled = ready and not lowDetail() end
	end
end

-- ===== "2x LUCK" badge on the Roll button and on the roll screen while a charge is waiting =====
local badges = {}
local function makeBadge(parent, scale)
	local b = Instance.new("Frame")
	b.Name = "SOPLuckBadge"
	b.AnchorPoint = Vector2.new(0.5, 0.5)
	b.BackgroundColor3 = WHITE
	b.BorderSizePixel = 0
	b.ZIndex = 50
	b.Visible = false
	b.Parent = parent
	local bCorner = Instance.new("UICorner") bCorner.CornerRadius = UDim.new(1, 0) bCorner.Parent = b
	local st = Instance.new("UIStroke") st.Color = GREEND st.Thickness = 2.5 st.ApplyStrokeMode = Enum.ApplyStrokeMode.Border st.Parent = b
	local g = Instance.new("UIGradient") g.Color = ColorSequence.new(GREENL, GREEN) g.Rotation = 90 g.Parent = b
	local t = Instance.new("TextLabel")
	t.BackgroundTransparency = 1 t.Size = UDim2.fromScale(0.9, 0.86) t.Position = UDim2.fromScale(0.05, 0.07)
	t.Font = FONT t.TextScaled = true t.Text = "2x LUCK" t.TextColor3 = WHITE t.ZIndex = 51 t.Parent = b
	local ts = Instance.new("UIStroke") ts.Color = hex("0E6B3E") ts.Thickness = 1.6 ts.Parent = t
	table.insert(badges, b)
	return b
end
-- v943: the Roll badge lives INSIDE the Roll tile (the HUD's IconPanel frame that holds the Roll icon button), so it moves
-- with the tile in every slide / layout and can never drift into the gap between tiles. It is a small pill centred on the
-- tile's bottom edge, below the "Roll" label (never over the dice or the text). No position-follow loop any more; the
-- 0.2 s refresh only re-attaches it if the tile was rebuilt. The tile panel has a 6 px UIPadding, so positions are taken
-- from the padded content box: content bottom + 6 = the tile's bottom edge.
local rollBtn, rollTile
local function findRollButton()
	local hud = pg:FindFirstChild("HUD")
	if not hud then return nil end
	for _, d in ipairs(hud:GetDescendants()) do
		if d.Name == "OpenRoll" and d:IsA("LocalScript") and d.Parent and d.Parent:IsA("GuiButton") then
			local btn = d.Parent
			local tile = btn.Parent
			if tile and tile:IsA("GuiObject") and tile.Name == "IconPanel" then return btn, tile end
			return btn, btn
		end
	end
	return nil
end
local rollBtnBadge = makeBadge(nil)
rollBtnBadge.Name = "SOPLuckBadge"
rollBtnBadge.AnchorPoint = Vector2.new(0.5, 0.5)
rollBtnBadge.Size = UDim2.new(0.9, 0, 0, 13)
rollBtnBadge.ZIndex = 50
do
	local st = rollBtnBadge:FindFirstChildOfClass("UIStroke")
	if st then st.Thickness = 1.5 end
end
for _, d in ipairs(rollBtnBadge:GetDescendants()) do
	if d:IsA("GuiObject") then d.ZIndex = 51 end
end
local function padBottom(tile)
	local pad = tile:FindFirstChildOfClass("UIPadding")
	return pad and pad.PaddingBottom.Offset or 0
end
local function attachRollBadge()
	if not (rollBtn and rollBtn.Parent and rollTile and rollTile.Parent and rollBtn:IsDescendantOf(rollTile)) then
		rollBtn, rollTile = findRollButton()
	end
	if not rollTile then rollBtnBadge.Parent = nil return false end
	if rollBtnBadge.Parent ~= rollTile then rollBtnBadge.Parent = rollTile end
	local pos = UDim2.new(0.5, 0, 1, padBottom(rollTile) + 1) -- centred on the tile's bottom edge, just under the icon button's box
	if rollBtnBadge.Position ~= pos then rollBtnBadge.Position = pos end
	return true
end
local function placeRollBadge(on)
	local ok = attachRollBadge()
	rollBtnBadge.Visible = on and ok
end
do
	local hud = pg:FindFirstChild("HUD")
	if hud then hud.DescendantAdded:Connect(function(d)
		if d.Name == "OpenRoll" then task.defer(function() rollBtn, rollTile = nil, nil placeRollBadge(hasCharge()) end) end
	end) end
end
local screenBadge = makeBadge(gui)
screenBadge.Size = UDim2.fromOffset(170, 40)
screenBadge.Position = UDim2.new(0.5, 0, 0, 54)
local screenSub = Instance.new("TextLabel")
screenSub.BackgroundTransparency = 1 screenSub.Size = UDim2.fromOffset(260, 18) screenSub.AnchorPoint = Vector2.new(0.5, 0)
screenSub.Position = UDim2.new(0.5, 0, 1, 4) screenSub.Font = FONT screenSub.TextSize = 15 screenSub.TextColor3 = WHITE
screenSub.Text = "active on your next roll" screenSub.Parent = screenBadge
local ss = Instance.new("UIStroke") ss.Color = NAVY ss.Thickness = 1.5 ss.Parent = screenSub

local function refreshBadges()
	local on = hasCharge()
	placeRollBadge(on)
	local rollUI = pg:FindFirstChild("RollUI")
	screenBadge.Visible = on and rollUI ~= nil and rollUI:IsA("ScreenGui") and rollUI.Enabled
end
player:GetAttributeChangedSignal("LuckOrbCharge"):Connect(function() refresh() refreshBadges() end)
player:GetAttributeChangedSignal("LuckOrbReadyAt"):Connect(refresh)

local t, acc, slow = 0, 0, 0
RunService.Heartbeat:Connect(function(dt)
	acc += dt
	slow += dt
	if slow >= 0.2 then
		slow = 0
		refresh()
		refreshBadges()
		if liveCooldown and toast.Visible then
			local l = left()
			setTitle(l > 0 and ("Luck Orb recharging: " .. mmss(l)) or "Luck Orb is ready!")
		end
	end
	if acc < 1 / 30 or not orb or not basePos then return end
	local step = acc acc = 0
	local ch = player.Character
	local hrp = ch and ch:FindFirstChild("HumanoidRootPart")
	if not hrp or (hrp.Position - basePos).Magnitude > 220 then return end -- only animate near the obby
	t += step
	if player:GetAttribute("ReducedMotion") == true then return end
	local bob = math.sin(t * 1.4) * 0.35
	local c = basePos + Vector3.new(0, bob, 0)
	orb.CFrame = CFrame.new(c)
	if halo then halo.CFrame = CFrame.new(c) end
end)
refresh()
refreshBadges()
````

## s0551-part-1

Path: `StarterPlayer/StarterPlayerScripts/SOPNecroV2FX.client.lua`

Class: LocalScript. Source line 1; part 1 of 1. Full script SHA-256: `ef474cef5fd55d87c6283113545f8516354c528947fcc7c6975f2d70f599d433`.

````lua
-- SOPNecroV2FX (StarterPlayerScripts, LocalScript) - Tab, SOP Test, Nov 10 2026 (task 24045f21, NecroV2).
-- Owner, Nov 10 10:34 AM: the Necromancer's skeletons should "rise from the dead" with "rlly good vfx of it rising". LOOKS + SOUNDS ONLY.
-- Listens to ReplicatedStorage.SOPNecroFX (fired by ServerScriptService.Necromancer for NecroV2 skeletons) and draws, on every client:
--   rise   : the ground cracks open in green (8 cracks + a glowing rift disc), soul light, dust + little bone bits pop up, a crack, a rumble
--            and a magic swoosh; then dirt bursts as the skeleton claws out
--   swing  : a light trail on its wooden sword + a whoosh;   hit: a spark star + a small green ring + a hit sound
--   leap / land: dust puff + whoosh / bone-dust ring + thud;   crumble: bones scatter, green smoke, a crumble sound
-- Each skeleton also gets (locally): a soft soul-fire on its chest, glowing eyes, and a quiet bone rattle now and then when you are near.
-- On the Necromancer's own phone/tablet BLESSING button: a small charge badge ("x2"), like the PC button's (AbilityFeel).
-- Settings: Particles Off = nothing drawn; Low Detail = rings/discs/cracks only (no particles, no lights, no rattle dressing);
-- Particles Low = half; Screen Flash off = no light flash; Reduced Motion / Camera Shake off = no shake. At most CAP effect parts alive.
-- It never fires a remote and never changes anything about the skeletons. ROLLBACK: this script's Disabled = true (or NecroV2 = false).
local Players = game:GetService("Players")
local RS = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")
local Debris = game:GetService("Debris")
local Workspace = game:GetService("Workspace")
local lp = Players.LocalPlayer
if not lp then return end
local okF, F = pcall(function() return require(RS:WaitForChild("SOPFeelCore", 20)) end)
if not okF or type(F) ~= "table" then F = nil end
local okA, A = pcall(function() return require(RS:WaitForChild("SOPAudio", 20)) end)
if not okA or type(A) ~= "table" then A = nil end

local function st(a) return lp:GetAttribute(a) end
local function visOff() return st("DisableVisualEffects") == true end
local function lowDetail() return st("LowDetailMode") == true end
local function flashOff() return st("ScreenFlash") == false end
local function motionOff() return st("ReducedMotion") == true or st("CameraShake") == false end
local function devMul() return (F and F.devMul and F.devMul()) or 1 end
local function pMul()
	if visOff() or lowDetail() then return 0 end
	return (st("ParticleQuality") == "Low" and 0.5 or 1) * math.clamp(devMul() + 0.15, 0.5, 1)
end
local SOUL, SOUL_DK, PURPLE = Color3.fromRGB(80, 255, 140), Color3.fromRGB(20, 120, 60), Color3.fromRGB(150, 90, 255)
local BONE, DIRT = Color3.fromRGB(238, 232, 214), Color3.fromRGB(92, 78, 64)
local FLAT = CFrame.Angles(0, 0, math.rad(90))
local TEX = { spark = "rbxasset://textures/particles/sparkles_main.dds", smoke = "rbxasset://textures/particles/smoke_main.dds", fire = "rbxasset://textures/particles/fire_main.dds" }

local CAP = 34
local live = 0
local folder = Instance.new("Folder") folder.Name = "SOPNecroV2FX_Local" folder.Parent = Workspace
local function room(n) return not visOff() and live + (n or 1) <= CAP end
local function tw(o, t, props, style, dir) local x = TweenService:Create(o, TweenInfo.new(t, style or Enum.EasingStyle.Quad, dir or Enum.EasingDirection.Out), props) x:Play() return x end
local function part(props, life)
	local p = Instance.new("Part")
	p.Anchored = true p.CanCollide = false p.CanTouch = false p.CanQuery = false p.CastShadow = false p.Massless = true
	p.Material = Enum.Material.Neon p.TopSurface = Enum.SurfaceType.Smooth p.BottomSurface = Enum.SurfaceType.Smooth
	for k, v in pairs(props) do p[k] = v end
	p.Parent = folder
	live += 1
	p.Destroying:Connect(function() live -= 1 end)
	Debris:AddItem(p, life)
	return p
end
local function disc(pos, color, r0, r1, t, transp, mat)
	if not pos or not room(1) then return end
	local p = part({ Name = "Disc", Shape = Enum.PartType.Cylinder, Size = Vector3.new(0.1, r0 * 2, r0 * 2), Color = color, Transparency = transp or 0.3,
		Material = mat or Enum.Material.Neon, CFrame = CFrame.new(pos) * FLAT }, t + 0.1)
	tw(p, t, { Size = Vector3.new(0.05, r1 * 2, r1 * 2), Transparency = 1 })
	return p
end
local function ring(pos, color, r0, r1, t)
	if not pos or not room(1) then return end
	local p = part({ Name = "Ring", Shape = Enum.PartType.Cylinder, Size = Vector3.new(0.12, r0 * 2, r0 * 2), Color = color, Transparency = 0.15,
		CFrame = CFrame.new(pos + Vector3.new(0, 0.08, 0)) * FLAT }, t + 0.1)
	tw(p, t, { Size = Vector3.new(0.04, r1 * 2, r1 * 2), Transparency = 1 })
end
local function light(pos, color, range, bright, t)
	if not pos or lowDetail() or flashOff() or not room(1) then return end
	local p = part({ Name = "Light", Size = Vector3.new(0.2, 0.2, 0.2), Transparency = 1, CFrame = CFrame.new(pos) }, t + 0.1)
	local l = Instance.new("PointLight") l.Color = color l.Range = range l.Brightness = bright l.Shadows = false l.Parent = p
	tw(l, t, { Brightness = 0 })
end
local function burst(pos, color, n, opt)
	opt = opt or {}
	n = math.floor((n or 10) * pMul() + 0.5)
	if not pos or n <= 0 or not room(1) then return end
	local life = opt.life or 0.6
	local p = part({ Name = "Burst", Size = Vector3.new(0.2, 0.2, 0.2), Transparency = 1, CFrame = CFrame.new(pos) }, life + 0.4)
	local e = Instance.new("ParticleEmitter")
	e.Texture = TEX[opt.tex or "spark"] e.Color = opt.colors or ColorSequence.new(color) e.LightEmission = opt.emission or 0.7 e.LightInfluence = 0
	e.Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, opt.size or 1), NumberSequenceKeypoint.new(1, 0) })
	e.Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.1), NumberSequenceKeypoint.new(1, 1) })
	e.Lifetime = NumberRange.new(life * 0.6, life) e.Speed = NumberRange.new((opt.speed or 10) * 0.5, opt.speed or 10)
	e.SpreadAngle = opt.up and Vector2.new(35, 35) or Vector2.new(180, 180) e.Acceleration = Vector3.new(0, -(opt.gravity or 6), 0)
	if opt.up then e.EmissionDirection = Enum.NormalId.Top end
	e.Drag = 3 e.Rotation = NumberRange.new(0, 360) e.RotSpeed = NumberRange.new(-120, 120) e.Rate = 0 e.Enabled = false e.Parent = p
	e:Emit(n)
end
-- little bone bits that pop up and fall (skipped on Low Detail)
local function bits(pos, n, up, out, t)
	if not pos or lowDetail() then return end
	n = math.floor(n * math.clamp(devMul() + 0.2, 0.5, 1) + 0.5)
	for i = 1, n do
		if not room(1) then return end
		local ang = (i / n) * math.pi * 2 + math.random() * 0.6
		local dir = Vector3.new(math.cos(ang), 0, math.sin(ang))
		local s = 0.18 + math.random() * 0.12
		local p = part({ Name = "Bit", Size = Vector3.new(s, s, s * 3), Color = (i % 3 == 0) and DIRT or BONE, Material = Enum.Material.SmoothPlastic,
			CFrame = CFrame.new(pos + dir * 0.6) * CFrame.Angles(math.random() * 6, math.random() * 6, 0) }, t + 0.15)
		local apex = pos + dir * (out * 0.5) + Vector3.new(0, up * (0.6 + math.random() * 0.5), 0)
		local land = pos + dir * out * (0.7 + math.random() * 0.5) + Vector3.new(0, -0.2, 0)
		tw(p, t * 0.45, { CFrame = CFrame.new(apex) * CFrame.Angles(math.random() * 6, math.random() * 6, math.random() * 6) }, Enum.EasingStyle.Quad, Enum.EasingDirection.Out)
			.Completed:Connect(function() if p.Parent then tw(p, t * 0.55, { CFrame = CFrame.new(land) * CFrame.Angles(0, math.random() * 6, math.rad(90)), Transparency = 1 }, Enum.EasingStyle.Quad, Enum.EasingDirection.In) end end)
	end
end
-- the ground cracking open: short jagged cracks (two segments, a kink), a thin green glow in the first segment, growing out from the spot
local function cracks(pos, look, t, hold)
	if not pos then return end
	local n = lowDetail() and 4 or 6
	for i = 1, n do
		if not room(3) then return end
		local ang = (i / n) * math.pi * 2 + math.random() * 0.5
		local l1 = 0.7 + math.random() * 0.45
		local l2 = 0.45 + math.random() * 0.35
		local kink = (math.random() < 0.5 and -1 or 1) * (0.35 + math.random() * 0.35)
		local c1 = CFrame.new(pos + Vector3.new(0, 0.04, 0)) * CFrame.Angles(0, ang, 0) * CFrame.new(0, 0, -0.45)
		local c2 = c1 * CFrame.new(0, 0, -l1) * CFrame.Angles(0, kink, 0)
		local life = t + hold + 0.6
		local d1 = part({ Name = "Crack", Size = Vector3.new(0.2, 0.05, 0.05), Color = Color3.fromRGB(30, 24, 30), Material = Enum.Material.SmoothPlastic, Transparency = 0.05, CFrame = c1 }, life)
		local g1 = part({ Name = "CrackGlow", Size = Vector3.new(0.07, 0.07, 0.05), Color = (i % 3 == 0) and PURPLE or SOUL, Transparency = 0.1, CFrame = c1 * CFrame.new(0, 0.01, 0) }, life)
		local d2 = part({ Name = "Crack", Size = Vector3.new(0.14, 0.05, 0.05), Color = Color3.fromRGB(30, 24, 30), Material = Enum.Material.SmoothPlastic, Transparency = 0.05, CFrame = c2 }, life)
		tw(d1, t * 0.6, { Size = Vector3.new(0.2, 0.05, l1), CFrame = c1 * CFrame.new(0, 0, -l1 / 2) }, Enum.EasingStyle.Quart)
		tw(g1, t * 0.6, { Size = Vector3.new(0.07, 0.07, l1 * 0.85), CFrame = c1 * CFrame.new(0, 0.01, -l1 * 0.45) }, Enum.EasingStyle.Quart)
		task.delay(t * 0.5, function() if d2.Parent then tw(d2, t * 0.5, { Size = Vector3.new(0.14, 0.05, l2), CFrame = c2 * CFrame.new(0, 0, -l2 / 2) }, Enum.EasingStyle.Quart) end end)
		task.delay(t + hold, function()
			for _, p in ipairs({ d1, g1, d2 }) do if p.Parent then tw(p, 0.5, { Transparency = 1 }) end end
		end)
	end
end
-- sounds: through the game's SFX group so the Effects volume applies
local SND = { swoosh = 9116412767, crack = 9113524237, rumble = 9118749929, thud = 9113480917, whoosh = 9113840530, swing = 9120742729, hit = 9119746598, clack = 16480551554 }
local sndN, sndT = 0, 0
local function sfx(key, pos, vol, speed)
	if not pos then return end
	local now = os.clock()
	if now - sndT > 0.5 then sndN, sndT = 0, now end
	if sndN >= 7 then return end
	sndN += 1
	local terr = Workspace:FindFirstChildOfClass("Terrain")
	local holder
	if terr then holder = Instance.new("Attachment") holder.Name = "NecroV2Snd" holder.Position = pos holder.Parent = terr -- no part needed for a positional sound
	else holder = Instance.new("Part") holder.Anchored = true holder.CanCollide = false holder.CanQuery = false holder.CanTouch = false holder.Transparency = 1
		holder.Size = Vector3.new(0.2, 0.2, 0.2) holder.CFrame = CFrame.new(pos) holder.Parent = Workspace end
	local s = Instance.new("Sound") s.SoundId = "rbxassetid://" .. SND[key] s.Volume = vol or 0.5 s.PlaybackSpeed = (speed or 1) * (0.96 + math.random() * 0.08)
	s.RollOffMinDistance = 10 s.RollOffMaxDistance = 140
	pcall(function() local g = A and A.group and A.group("SFX") if g then s.SoundGroup = g end end)
	s.Parent = holder s:Play()
	Debris:AddItem(holder, 4)
end
local function shake(m, t, pos)
	if motionOff() or not F or not F.shake then return end
	local ch = lp.Character local r = ch and ch:FindFirstChild("HumanoidRootPart")
	if not r or (r.Position - pos).Magnitude > 30 then return end
	pcall(F.shake, m, t)
end

-- ===== the effects =====
local function onRise(sk, spot, info)
	if visOff() or typeof(spot) ~= "Vector3" then return end
	local tc = (type(info) == "table" and info.crack) or 0.35
	local tr = (type(info) == "table" and info.rise) or 0.75
	cracks(spot, nil, tc, tr * 0.6)
	disc(spot + Vector3.new(0, 0.05, 0), Color3.fromRGB(18, 30, 22), 0.6, 2.6, tc + tr, 0.15, Enum.Material.SmoothPlastic)
	disc(spot + Vector3.new(0, 0.07, 0), SOUL, 0.4, 2.2, tc + tr * 0.6, 0.35)
	ring(spot, SOUL, 0.8, 4.5, tc + 0.25)
	light(spot + Vector3.new(0, 1.5, 0), SOUL, 16, 3, tc + tr)
	burst(spot, SOUL, 10, { tex = "fire", size = 1.1, speed = 6, life = 0.7, gravity = -5, emission = 1, up = true })
	sfx("crack", spot, 0.55, 1.35)
	sfx("rumble", spot, 0.4, 1.3)
	shake(0.18, 0.3, spot)
	task.delay(tc, function()
		bits(spot, 7, 3.2, 3, 0.75)
		burst(spot, DIRT, 12, { tex = "smoke", size = 1.6, speed = 7, life = 0.8, gravity = 2, emission = 0, colors = ColorSequence.new(DIRT, Color3.fromRGB(140, 130, 115)) })
		burst(spot + Vector3.new(0, 0.5, 0), SOUL, 8, { tex = "spark", size = 0.5, speed = 12, life = 0.6, gravity = 4, emission = 1, up = true })
		sfx("swoosh", spot, 0.5, 0.75)
	end)
end
local function onRisen(sk, spot)
	if visOff() or typeof(spot) ~= "Vector3" then return end
	ring(spot, SOUL_DK, 1, 3.5, 0.4)
	burst(spot, DIRT, 6, { tex = "smoke", size = 1.2, speed = 4, life = 0.6, gravity = 1, emission = 0 })
	sfx("thud", spot, 0.3, 1.5)
end
local trails = {}
local function swordTrail(sk)
	if trails[sk] and trails[sk].Parent then return trails[sk] end
	local blade = sk and sk:FindFirstChild("SwordBlade")
	local a0, a1 = blade and blade:FindFirstChild("BladeA"), blade and blade:FindFirstChild("BladeB")
	if not (a0 and a1) then return nil end
	local t = Instance.new("Trail") t.Name = "V2SwordTrail" t.Attachment0 = a0 t.Attachment1 = a1 t.Lifetime = 0.16 t.MinLength = 0.05
	t.Color = ColorSequence.new(Color3.fromRGB(255, 240, 210), SOUL) t.LightEmission = 0.6
	t.Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.35), NumberSequenceKeypoint.new(1, 1) })
	t.WidthScale = NumberSequence.new(1, 0.3) t.FaceCamera = true t.Enabled = false t.Parent = blade
	trails[sk] = t
	return t
end
local function onSwing(sk, pos)
	if visOff() or typeof(sk) ~= "Instance" or not sk.Parent then return end
	if not lowDetail() then
		local t = swordTrail(sk)
		if t then t.Enabled = true task.delay(0.42, function() if t.Parent then t.Enabled = false end end) end
	end
	sfx("swing", pos, 0.42, 1.2)
end
local function onHit(sk, pos)
	if visOff() or typeof(pos) ~= "Vector3" then return end
	burst(pos, Color3.fromRGB(255, 245, 210), 9, { tex = "spark", size = 0.7, speed = 16, life = 0.35, gravity = 0, emission = 1 })
	burst(pos, SOUL, 5, { tex = "spark", size = 0.5, speed = 9, life = 0.4, gravity = 0, emission = 1 })
	if room(1) then
		local p = part({ Name = "HitStar", Shape = Enum.PartType.Ball, Size = Vector3.new(0.6, 0.6, 0.6), Color = Color3.fromRGB(255, 250, 230), Transparency = 0.2, CFrame = CFrame.new(pos) }, 0.25)
		tw(p, 0.18, { Size = Vector3.new(2.6, 2.6, 2.6), Transparency = 1 })
	end
	sfx("hit", pos, 0.5, 1.1)
	shake(0.22, 0.2, pos)
end
local function onLeap(sk, pos)
	if visOff() or typeof(pos) ~= "Vector3" then return end
	burst(pos, SOUL_DK, 8, { tex = "smoke", size = 1.4, speed = 5, life = 0.5, gravity = 0, emission = 0.3 })
	ring(pos, SOUL, 0.5, 2.5, 0.3)
	sfx("whoosh", pos, 0.45, 1.3)
end
local function onLand(sk, pos, r)
	if visOff() or typeof(pos) ~= "Vector3" then return end
	r = type(r) == "number" and r or 7
	ring(pos, SOUL, 2, r * 2.2, 0.4)
	disc(pos, SOUL_DK, 1, r, 0.35, 0.4)
	burst(pos + Vector3.new(0, 0.8, 0), BONE, 14, { tex = "smoke", size = 2, speed = 9, life = 0.7, gravity = 1, emission = 0, colors = ColorSequence.new(BONE, SOUL_DK) })
	bits(pos, 5, 2, 3, 0.6)
	sfx("thud", pos, 0.7, 1.1)
	sfx("crack", pos, 0.5, 1.4)
	shake(0.3, 0.25, pos)
end
local function onCrumble(_, pos, visible)
	if visOff() or typeof(pos) ~= "Vector3" or visible == false then return end
	burst(pos, SOUL_DK, 12, { tex = "smoke", size = 2.2, speed = 5, life = 0.9, gravity = -2, emission = 0.4, colors = ColorSequence.new(SOUL_DK, Color3.fromRGB(70, 66, 60)) })
	burst(pos, SOUL, 6, { tex = "fire", size = 0.8, speed = 4, life = 0.6, gravity = -6, emission = 1, up = true })
	bits(pos - Vector3.new(0, 0.8, 0), 8, 1.5, 2.5, 0.7)
	sfx("rumble", pos, 0.35, 1.7)
	sfx("clack", pos, 0.35, 1.9)
end

-- ===== per-skeleton dressing (soul fire, eye glow, rattle) =====
local dressed = {}
local nDressed = 0
local function dress(sk)
	if dressed[sk] or visOff() then return end
	dressed[sk] = true
	sk.Destroying:Connect(function() if dressed[sk] == true then nDressed -= 1 end dressed[sk] = nil trails[sk] = nil end)
	nDressed += 1
	if lowDetail() or nDressed > 8 then return end
	local torso = sk:WaitForChild("Torso", 3)
	if torso and pMul() > 0 then
		local e = Instance.new("ParticleEmitter") e.Name = "V2SoulFire" e.Texture = TEX.fire e.Color = ColorSequence.new(SOUL, SOUL_DK) e.LightEmission = 1 e.LightInfluence = 0
		e.Size = NumberSequence.new(0.7, 0) e.Transparency = NumberSequence.new(0.45, 1) e.Lifetime = NumberRange.new(0.25, 0.5)
		e.Rate = math.floor(10 * pMul() + 0.5) e.Speed = NumberRange.new(0.3, 1.5) e.Acceleration = Vector3.new(0, 4, 0) e.Parent = torso
	end
	local eye = sk:FindFirstChild("SoulEye", true)
	if eye and not flashOff() then
		local l = Instance.new("PointLight") l.Color = SOUL l.Range = 5 l.Brightness = 1.2 l.Shadows = false l.Parent = eye
	end
	-- a quiet bone rattle now and then, only when you are close
	task.spawn(function()
		task.wait(1.5 + math.random() * 2)
		while sk.Parent do
			local ch = lp.Character local r = ch and ch:FindFirstChild("HumanoidRootPart")
			local sr = sk:FindFirstChild("HumanoidRootPart")
			if r and sr and (r.Position - sr.Position).Magnitude < 45 and not visOff() then
				for i = 1, 3 do if sk.Parent then sfx("clack", sr.Position, 0.16, 2.1 + i * 0.12) task.wait(0.07) end end
			end
			task.wait(4 + math.random() * 4)
		end
	end)
end
Workspace.ChildAdded:Connect(function(c)
	if c.Name == "Skeleton" and c:IsA("Model") then
		task.defer(function() if c.Parent and c:GetAttribute("NecroV2") then pcall(dress, c) end end)
	end
end)
for _, c in ipairs(Workspace:GetChildren()) do if c.Name == "Skeleton" and c:IsA("Model") and c:GetAttribute("NecroV2") then pcall(dress, c) end end

local H = { rise = onRise, risen = onRisen, swing = onSwing, hit = onHit, leap = onLeap, land = onLand, crumble = onCrumble }
task.spawn(function()
	local r = RS:WaitForChild("SOPNecroFX", 60)
	if not (r and r:IsA("RemoteEvent")) then return end
	r.OnClientEvent:Connect(function(kind, sk, pos, extra)
		local f = H[kind]
		if f then local ok, err = pcall(f, sk, pos, extra) if not ok then warn("[SOPNecroV2FX] " .. tostring(err)) end end
	end)
end)

-- ===== charge badge on the phone / tablet BLESSING button (SOPActionHUD is locked: this only adds a child label) =====
task.spawn(function()
	local pg = lp:WaitForChild("PlayerGui", 30)
	if not pg then return end
	local badge
	local function refresh()
		if not (badge and badge.Parent) then return end
		local n = lp:GetAttribute("SkeletonCharges")
		local on = lp:GetAttribute("CurrentKit") == "Necromancer" and type(n) == "number"
		local sw = RS:FindFirstChild("NecroV2")
		local tb = RS:FindFirstChild("TuneNov10b") -- TuneNov10b: AbilityFeel's badge is the only one now (it follows the button on every device)
		badge.Visible = on and (sw == nil or sw.Value == true) and not (tb and tb:IsA("BoolValue") and tb.Value == true)
		if badge.Visible then
			badge.Text = "x" .. tostring(n)
			badge.TextColor3 = n > 0 and Color3.fromRGB(30, 42, 74) or Color3.fromRGB(90, 103, 133)
		end
	end
	local function hook(btn)
		if btn:FindFirstChild("NecroV2Badge") then badge = btn.NecroV2Badge refresh() return end
		local b = Instance.new("TextLabel") b.Name = "NecroV2Badge" b.Text = "" b.AnchorPoint = Vector2.new(1, 1) b.Position = UDim2.fromScale(1.08, 1.08)
		b.Size = UDim2.fromScale(0.46, 0.3) b.BackgroundColor3 = Color3.fromRGB(255, 255, 255) b.Font = Enum.Font.FredokaOne b.TextScaled = true
		b.TextColor3 = Color3.fromRGB(30, 42, 74) b.ZIndex = 30 b.Visible = false b.Active = false
		local c = Instance.new("UICorner") c.CornerRadius = UDim.new(0.5, 0) c.Parent = b
		local s = Instance.new("UIStroke") s.Color = Color3.fromRGB(245, 183, 59) s.Thickness = 2 s.ApplyStrokeMode = Enum.ApplyStrokeMode.Border s.Parent = b
		local pad = Instance.new("UIPadding") pad.PaddingTop = UDim.new(0.12, 0) pad.PaddingBottom = UDim.new(0.12, 0) pad.Parent = b
		b.Parent = btn
		badge = b
		refresh()
	end
	local function scan(d)
		if d.Name == "BlessingButton" and d:IsA("GuiObject") and d:FindFirstAncestor("SOPActionHUD") then local ok, e = pcall(hook, d) if not ok then warn("[SOPNecroV2FX] badge: " .. tostring(e)) end end
	end
	for _, d in ipairs(pg:GetDescendants()) do scan(d) end
	pg.DescendantAdded:Connect(scan)
	lp:GetAttributeChangedSignal("SkeletonCharges"):Connect(refresh)
	lp:GetAttributeChangedSignal("CurrentKit"):Connect(refresh)
	local tb = RS:FindFirstChild("TuneNov10b") or RS:WaitForChild("TuneNov10b", 30)
	if tb then tb:GetPropertyChangedSignal("Value"):Connect(refresh) refresh() end
end)
````

## s0552-part-1

Path: `StarterPlayer/StarterPlayerScripts/SOPPerfGuard.client.lua`

Class: LocalScript. Source line 1; part 1 of 1. Full script SHA-256: `1fb9cdd04528d8dba06b6ac7bf8af93de61bf8e7dd2b3dccdd7073a78cee6cfe`.

````lua
-- SOPPerfGuard (v291 perf pass, rewritten v295): keeps particles cheap on low-end phones. Client only, no gameplay.
-- The ONE owner of particle-emitter Rate scaling on this client (v295: Settings > Particles Low used to scale the same
-- emitters on its own; now it is just one of the reasons for low mode here, and the two never stack).
-- Low mode = graphics quality 1-3, or Low Detail / Disable Visual Effects / Particles Low setting on, or (Automatic quality)
-- the frame rate stays under 35 fps. In low mode every ParticleEmitter's Rate is cut to 40% (max 60/s).
-- Normal mode restores the exact rate. No per-frame scans: emitters are tracked as they appear.
-- v295 fix (the owner's iPhone, v294: 119,830 "Maximum event re-entrancy depth exceeded for Object.RateChanged" errors at
-- line 48 in 30 min): the place runs Workspace.SignalBehavior = Deferred, so the Rate-changed handler ran AFTER the old
-- `writing` flag was already false, saw the guard's own write as "another script set a new rate", took the cut rate as
-- the new base and cut it again, forever (the rate fell toward 0 and every step threw). Now each emitter remembers the
-- exact value the guard wrote; a change to that value is our own echo and is ignored, so the base is only ever taken from
-- a value some OTHER script wrote. Works the same with Immediate or Deferred signals.
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local Workspace = game:GetService("Workspace")
local player = Players.LocalPlayer

local MULT, CAP = 0.4, 60
local tracked = setmetatable({}, { __mode = "k" }) -- emitter -> { base = their own rate, wrote = the value we wrote or nil }
local perfLow = false -- quality / settings / frame rate say low
local isLow = false   -- perfLow or Settings > Particles Low

local function quality()
	local ok, q = pcall(function() return UserSettings().GameSettings.SavedQualityLevel.Value end)
	return ok and q or 0
end
local function settingLow()
	return player:GetAttribute("LowDetailMode") == true or player:GetAttribute("DisableVisualEffects") == true
end
local function particlesLow() return player:GetAttribute("ParticleQuality") == "Low" end

local function same(a, b) return math.abs(a - b) < 1e-3 end

-- put emitter e at the rate the current mode wants (writes only when the value really changes)
local function shape(e)
	local t = tracked[e]
	if not t then return end
	if isLow then
		local v = math.min(t.base * MULT, CAP)
		if t.wrote ~= nil and same(t.wrote, v) and same(e.Rate, v) then return end
		t.wrote = v
		if not same(e.Rate, v) then pcall(function() e.Rate = v end) end
	elseif t.wrote ~= nil then
		local w = t.wrote
		t.wrote = nil
		if same(e.Rate, w) then pcall(function() e.Rate = t.base end) end -- only restore if nobody changed it since
	end
end

local function onRate(e)
	local t = tracked[e]
	if not t then return end
	local r = e.Rate
	if t.wrote ~= nil and same(r, t.wrote) then return end -- our own write coming back (Deferred signals): ignore
	if not isLow and t.wrote == nil and same(r, t.base) then return end
	-- another script set a new rate: that is the new base
	t.base = r
	t.wrote = nil
	if isLow then shape(e) end
end

local function track(e)
	if tracked[e] or not e:IsA("ParticleEmitter") then return end
	tracked[e] = { base = e.Rate }
	e:GetPropertyChangedSignal("Rate"):Connect(function() onRate(e) end)
	shape(e)
end

local function refresh()
	local v = perfLow or particlesLow()
	if v == isLow then return end
	isLow = v
	for e in pairs(tracked) do
		if e.Parent then shape(e) end
	end
end
local function setPerfLow(v)
	if v == perfLow then return end
	perfLow = v
	refresh()
end

for _, d in ipairs(Workspace:GetDescendants()) do track(d) end
Workspace.DescendantAdded:Connect(track)
player:GetAttributeChangedSignal("ParticleQuality"):Connect(refresh)
refresh()

-- frame-time check: count frames, decide every 2 s, with hysteresis
local frames, acc, slow, fast = 0, 0, 0, 0
RunService.Heartbeat:Connect(function(dt)
	frames += 1
	acc += dt
	if acc < 2 then return end
	local fps = frames / acc
	frames, acc = 0, 0
	local q = quality()
	if settingLow() or (q >= 1 and q <= 3) then
		setPerfLow(true)
		return
	end
	if q == 0 then
		if fps < 35 then slow += 1; fast = 0 elseif fps > 50 then fast += 1; slow = 0 end
		if slow >= 2 then setPerfLow(true) elseif fast >= 3 then setPerfLow(false) end
	else
		setPerfLow(false)
	end
end)
````

## s0553-part-1

Path: `StarterPlayer/StarterPlayerScripts/SOPPerfLog.client.lua`

Class: LocalScript. Source line 1; part 1 of 1. Full script SHA-256: `2c835560fba470ad33f6043dbb88075aab7f1e4af5024b59a53c40089f2bfcc3`.

````lua
-- SOPPerfLog (Tab, Nov 11 2026, lag pass LAG_NOV11): TEST-ONLY measurement logger. Runs ONLY for the game's creator and
-- the test alt, and only while ReplicatedStorage.PerfProbeLog is true. Every 5 s it prints one "SOPPERF" line to the client
-- log (frame times, memory by tag, engine counts, what is in the Workspace, the server's numbers from SOPPerfProbeSrv).
-- Reads only; changes nothing for anyone. ROLLBACK: PerfProbeLog = false, or delete this script + SOPPerfProbeSrv.
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local RS = game:GetService("ReplicatedStorage")
local Workspace = game:GetService("Workspace")
local S = game:GetService("Stats")
local player = Players.LocalPlayer
local ALLOW = { SOP_Tester8 = true }
local function allowed()
	if ALLOW[player.Name] then return true end
	local ok, yes = pcall(function() return game.CreatorType == Enum.CreatorType.User and player.UserId == game.CreatorId end)
	return ok and yes
end
if not allowed() then return end
local sw = RS:WaitForChild("PerfProbeLog", 20)
if not (sw and sw:IsA("BoolValue") and sw.Value) then return end
local dts, n = table.create(1024), 0
RunService.RenderStepped:Connect(function(dt) n += 1 dts[n] = dt end)
local function g(f) local ok, v = pcall(f) return ok and tonumber(v) or -1 end
local function tag(name) return g(function() return S:GetMemoryUsageMbForTag(Enum.DeveloperMemoryTag[name]) end) end
local TAGS = { "Instances", "LuaHeap", "Script", "PhysicsCollision", "PhysicsParts", "GraphicsSolidModels", "GraphicsMeshParts",
	"GraphicsParticles", "GraphicsParts", "GraphicsSpatialHash", "GraphicsTerrain", "GraphicsTexture", "GraphicsTextureCharacter",
	"Sounds", "TerrainVoxels", "Gui", "Animation", "Internal", "Signals" }

-- ===== BENCH (tester only, RS.PerfProbeAblate): from t=120 s the tester's camera is held still just behind and above a pillar looking
-- across the arena (the view in the owner's phone screenshot), and each cost is switched OFF/ON in turns (6 pairs of 3.5 s
-- windows, the first second of each window thrown away) so slow changes in the box's load cancel out. Every toggle is LOCAL
-- to the tester's client and is restored. One "SOPBENCH" line per toggle: median frame ms with it ON (normal) and OFF.
local AB = "none"
local Lighting = game:GetService("Lighting")
local function setMany(list, prop, v) local undo = {} for _, o in ipairs(list) do local ok, cur = pcall(function() return o[prop] end) if ok and cur ~= v then pcall(function() o[prop] = v end) table.insert(undo, { o, cur }) end end return function() for _, u in ipairs(undo) do pcall(function() u[1][prop] = u[2] end) end end end
local function wsOf(pred) local t = {} for _, d in ipairs(Workspace:GetDescendants()) do if pred(d) then table.insert(t, d) end end return t end
local CX, CZ = 200, 0
local function ringFill(inner, far, mat)
	local slabs = { { -far, far, inner, far }, { -far, far, -far, -inner }, { inner, far, -inner, inner }, { -far, -inner, -inner, inner } }
	for _, s in ipairs(slabs) do
		local w, d = s[2] - s[1], s[4] - s[3] local nx, nz = math.ceil(w / 512), math.ceil(d / 512) local tw, td = w / nx, d / nz
		for i = 0, nx - 1 do for j = 0, nz - 1 do
			Workspace.Terrain:FillBlock(CFrame.new(CX + s[1] + tw * (i + 0.5), -20, CZ + s[3] + td * (j + 0.5)), Vector3.new(tw, 40, td), mat)
		end end
	end
end
local function farTog(inner) return function() local far = tonumber(Workspace:GetAttribute("SOPSeaFarHalf")) or 0 if far <= inner then return function() end end ringFill(inner, far, Enum.Material.Air) return function() ringFill(inner, far, Enum.Material.Water) end end end
local TOGGLES = {
	{ "farsea700", farTog(700) },
	{ "farsea1300", farTog(1300) },
	{ "shadows", function() return setMany({ Lighting }, "GlobalShadows", false) end },
	{ "post", function() return setMany(Lighting:GetChildren(), "Enabled", false) end },
	{ "atmo", function() local a = Lighting:FindFirstChildOfClass("Atmosphere") if not a then return function() end end local d = a.Density a.Density = 0 return function() a.Density = d end end },
	{ "lights", function() return setMany(wsOf(function(d) return d:IsA("Light") end), "Enabled", false) end },
	{ "particles", function() return setMany(wsOf(function(d) return d:IsA("ParticleEmitter") or d:IsA("Beam") or d:IsA("Trail") end), "Enabled", false) end },
	{ "waves", function() local T = Workspace.Terrain local a, b = T.WaterWaveSize, T.WaterReflectance T.WaterWaveSize = 0 T.WaterReflectance = 0 return function() T.WaterWaveSize = a T.WaterReflectance = b end end },
	{ "chars", function()
		local list = {}
		for _, m in ipairs(Workspace:GetDescendants()) do if m:IsA("Humanoid") and m.Parent ~= player.Character then for _, p in ipairs(m.Parent:GetDescendants()) do if p:IsA("BasePart") or p:IsA("Decal") then table.insert(list, p) end end end end
		return setMany(list, "LocalTransparencyModifier", 1) end },
	{ "horizon", function() local f = Workspace:FindFirstChild("SOPArenaHorizonNov10b", true) local l = {} if f then for _, p in ipairs(f:GetDescendants()) do if p:IsA("BasePart") then table.insert(l, p) end end end return setMany(l, "LocalTransparencyModifier", 1) end },
	{ "gui", function() local pg = player:FindFirstChildOfClass("PlayerGui") local l = {} if pg then for _, s in ipairs(pg:GetChildren()) do if s:IsA("LayerCollector") then table.insert(l, s) end end end return setMany(l, "Enabled", false) end },
}

-- Nov 11 sub-bench: which GUI costs? closed panels (no visible top-level frame) vs the visible HUD; bots alone
local function guiSplit(wantHidden)
	local pg = player:FindFirstChildOfClass("PlayerGui") local l = {}
	if pg then for _, s in ipairs(pg:GetChildren()) do if s:IsA("LayerCollector") and s.Enabled then
		local vis = false
		for _, ch in ipairs(s:GetChildren()) do if ch:IsA("GuiObject") and ch.Visible then vis = true break end end
		if (not vis) == wantHidden then table.insert(l, s) end
	end end end
	return setMany(l, "Enabled", false)
end
table.insert(TOGGLES, 1, { "guihidden", function() return guiSplit(true) end })
table.insert(TOGGLES, 2, { "guihud", function() return guiSplit(false) end })
table.insert(TOGGLES, 3, { "gui2", TOGGLES[#TOGGLES][2] })
table.insert(TOGGLES, 4, { "bots", function() local b = Workspace:FindFirstChild("Bots") local l = {} if b then for _, p in ipairs(b:GetDescendants()) do if p:IsA("BasePart") then table.insert(l, p) end end end return setMany(l, "LocalTransparencyModifier", 1) end })
for i = #TOGGLES, 5, -1 do table.remove(TOGGLES, i) end -- only these four this run
local benchDts, benchOn = {}, false
RunService.RenderStepped:Connect(function(dt) if benchOn then table.insert(benchDts, dt) end end)
local function window(sec)
	task.wait(1) benchDts = {} benchOn = true task.wait(sec - 1) benchOn = false
	local a = benchDts table.sort(a) if #a == 0 then return 0 end return a[math.ceil(#a / 2)] * 1000
end
local abSw = RS:FindFirstChild("PerfProbeAblate")
if abSw and abSw.Value then
	task.delay(120, function()
		local cam = Workspace.CurrentCamera
		local CF = CFrame.lookAt(Vector3.new(395, 158, 5), Vector3.new(0, 110, -40))
		RunService:BindToRenderStep("SOPPerfBenchCam", Enum.RenderPriority.Last.Value, function() cam.CameraType = Enum.CameraType.Scriptable cam.CFrame = CF end)
		task.wait(3)
		for _, tg in ipairs(TOGGLES) do
			local onT, offT = {}, {}
			for cyc = 1, 6 do
				AB = tg[1] .. ":on" table.insert(onT, window(3.5))
				local ok, undo = pcall(tg[2])
				AB = tg[1] .. ":off" table.insert(offT, ok and window(3.5) or -1)
				if ok and undo then pcall(undo) end
			end
			local function med(t) local c = table.clone(t) table.sort(c) return (c[3] + c[4]) / 2 end
			local mOn, mOff = med(onT), med(offT)
			local mem = 0 pcall(function() mem = S:GetTotalMemoryUsageMb() end)
			print(string.format("SOPBENCH %s on=%.1fms off=%.1fms saves=%.1f%% q=%s mem=%.0f on[%s] off[%s]", tg[1], mOn, mOff, mOn > 0 and (mOn - mOff) / mOn * 100 or 0,
				tostring(g(function() return UserSettings().GameSettings.SavedQualityLevel.Value end)), mem,
				table.concat((function() local s = {} for i, v in ipairs(onT) do s[i] = string.format("%.0f", v) end return s end)(), ","),
				table.concat((function() local s = {} for i, v in ipairs(offT) do s[i] = string.format("%.0f", v) end return s end)(), ",")))
		end
		RunService:UnbindFromRenderStep("SOPPerfBenchCam")
		cam.CameraType = Enum.CameraType.Custom
		AB = "done"
	end)
end
task.delay(60, function()
	local t = {}
	for _, ch in ipairs(Workspace:GetChildren()) do table.insert(t, { ch.Name, #ch:GetDescendants() }) end
	table.sort(t, function(a, b) return a[2] > b[2] end)
	local s = {} for i = 1, math.min(14, #t) do s[i] = t[i][1] .. "=" .. t[i][2] end
	print("SOPWS " .. table.concat(s, " "))
	local pg = player:FindFirstChildOfClass("PlayerGui")
	if pg then local u = {} for _, ch in ipairs(pg:GetChildren()) do table.insert(u, { ch.Name, #ch:GetDescendants() }) end table.sort(u, function(a, b) return a[2] > b[2] end)
		local s2 = {} for i = 1, math.min(10, #u) do s2[i] = u[i][1] .. "=" .. u[i][2] end print("SOPPG " .. table.concat(s2, " ")) end
end)


-- ===== BOT ASSETS per round (tester only): 12 s after each round starts, every clothes / mesh / texture id worn by the bots is
-- counted; "new" = ids this screen had not seen before this session (each one is a download + decode on the device).
local seenIds, roundN = {}, 0
local function botIds()
	local ids, nb = {}, 0
	local bots = Workspace:FindFirstChild("Bots")
	if not bots then return ids, 0 end
	for _, b in ipairs(bots:GetChildren()) do
		if b:IsA("Model") then nb += 1 end
		for _, d in ipairs(b:GetDescendants()) do
			local function add(v) if type(v) == "string" and v ~= "" then ids[v] = true end end
			if d:IsA("Shirt") then add(d.ShirtTemplate) elseif d:IsA("Pants") then add(d.PantsTemplate)
			elseif d:IsA("MeshPart") then add(d.MeshId) add(d.TextureID)
			elseif d:IsA("SpecialMesh") then add(d.MeshId) add(d.TextureId)
			elseif d:IsA("Decal") then add(d.Texture) end
		end
	end
	return ids, nb
end
player:GetAttributeChangedSignal("InRound"):Connect(function()
	if player:GetAttribute("InRound") ~= true then return end
	roundN += 1
	local myRound = roundN
	task.delay(12, function()
		local ids, nb = botIds()
		local total, new = 0, 0
		for id in pairs(ids) do total += 1 if not seenIds[id] then new += 1 seenIds[id] = true end end
		local mem = 0 pcall(function() mem = S:GetTotalMemoryUsageMb() end)
		print(string.format("SOPBOTS round=%d bots=%d ids=%d new=%d mem=%.0f lagfix=%s", myRound, nb, total, new, mem, tostring((RS:FindFirstChild("LagFixNov11") or {}).Value)))
	end)
end)

local t0, tick = os.clock(), 0
local wsLine = ""
local function wsCount()
	local c = { parts = 0, mesh = 0, emit = 0, rate = 0, beams = 0, trails = 0, lights = 0, snd = 0, hum = 0, bb = 0, sg = 0 }
	for _, d in ipairs(Workspace:GetDescendants()) do
		if d:IsA("BasePart") then c.parts += 1 if d:IsA("MeshPart") then c.mesh += 1 end
		elseif d:IsA("ParticleEmitter") then if d.Enabled then c.emit += 1 c.rate += d.Rate end
		elseif d:IsA("Beam") then if d.Enabled then c.beams += 1 end
		elseif d:IsA("Trail") then if d.Enabled then c.trails += 1 end
		elseif d:IsA("Light") then if d.Enabled then c.lights += 1 end
		elseif d:IsA("Sound") then if d.IsPlaying then c.snd += 1 end
		elseif d:IsA("Humanoid") then c.hum += 1
		elseif d:IsA("BillboardGui") then c.bb += 1
		elseif d:IsA("SurfaceGui") then c.sg += 1 end
	end
	return string.format("ws parts=%d mesh=%d emit=%d rate=%.0f beams=%d trails=%d lights=%d snd=%d hum=%d bb=%d sg=%d", c.parts, c.mesh, c.emit, c.rate, c.beams, c.trails, c.lights, c.snd, c.hum, c.bb, c.sg)
end
task.spawn(function()
	while true do
		task.wait(5)
		tick += 1
		local k = n
		local arr = table.move(dts, 1, k, 1, table.create(k))
		n = 0
		table.sort(arr)
		local sum = 0 for i = 1, k do sum += arr[i] end
		local function pct(p) if k == 0 then return 0 end return arr[math.clamp(math.ceil(k * p), 1, k)] * 1000 end
		local fps = k > 0 and k / sum or 0
		if tick % 3 == 1 then wsLine = wsCount() end
		local q = g(function() return UserSettings().GameSettings.SavedQualityLevel.Value end)
		local cam = Workspace.CurrentCamera
		local hum = player.Character and player.Character:FindFirstChildOfClass("Humanoid")
		local spec = cam and hum and cam.CameraSubject ~= hum
		local ph = (player:GetAttribute("InRound") == true) and "round" or (spec and "spec" or "lobby")
		local camPos = cam and cam.CFrame.Position or Vector3.zero
		print(string.format("SOPPERF ab=%s t=%.0f ph=%s q=%s fps=%.1f p50=%.1f p95=%.1f p99=%.1f max=%.1f n=%d mem=%.0f cpu=%.1f gpu=%.1f hb=%.2f phys=%.2f inst=%d prim=%d moving=%d contacts=%d rx=%.1f prx=%.1f ping=%.0f water=%s cam=%.0f,%.0f,%.0f | %s | %s | srv %s",
			AB, os.clock() - t0, ph, tostring(q), fps, pct(0.5), pct(0.95), pct(0.99), pct(1), k,
			g(function() return S:GetTotalMemoryUsageMb() end), g(function() return S.RenderCPUFrameTime end), g(function() return S.RenderGPUFrameTime end),
			g(function() return S.HeartbeatTimeMs end), g(function() return S.PhysicsStepTimeMs end), g(function() return S.InstanceCount end),
			g(function() return S.PrimitivesCount end), g(function() return S.MovingPrimitivesCount end), g(function() return S.ContactsCount end),
			g(function() return S.DataReceiveKbps end), g(function() return S.PhysicsReceiveKbps end), g(function() return player:GetNetworkPing() * 1000 end),
			tostring(Workspace:GetAttribute("SOPWaterPct")), camPos.X, camPos.Y, camPos.Z,
			"", wsLine, tostring(RS:GetAttribute("SOPPerfSrv"))))
	end
end)
````

## s0554-part-1

Path: `StarterPlayer/StarterPlayerScripts/SOPPerfStats.client.lua`

Class: LocalScript. Source line 1; part 1 of 1. Full script SHA-256: `30826f13defe6481d9787f6053ea54c4646b0ac1dce838e33566e50e334cc43a`.

````lua
-- SOPPerfStats (Tab, overnight release lane, Nov 4 2026): a TEST-ONLY performance readout for the lag pass.
-- Only the game's creator and the test alt can turn it on (chat "/perf" or F7); nobody else ever sees or runs it.
-- Shows client FPS (avg + worst over 3 s), what is in the Workspace right now (parts, mesh parts, enabled particle
-- emitters / beams / trails / lights, humanoids) and the client's memory. Reads only; changes nothing.
-- ROLLBACK: delete StarterPlayer.StarterPlayerScripts.SOPPerfStats.
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local UIS = game:GetService("UserInputService")
local Workspace = game:GetService("Workspace")
local player = Players.LocalPlayer
local ALLOW = { SOP_Tester8 = true }
local function allowed()
	if ALLOW[player.Name] then return true end
	local ok, yes = pcall(function() return game.CreatorType == Enum.CreatorType.User and player.UserId == game.CreatorId end)
	return ok and yes
end
if not allowed() then return end
-- DeviceProfile for the phone layout (batch 60): pcall-guarded so a missing
-- module can never break the perf readout; layout() falls back to the old spot.
local DP = nil
pcall(function()
	DP = require(game:GetService("ReplicatedStorage"):WaitForChild("DeviceProfile", 10))
end)
local pg = player:WaitForChild("PlayerGui")
local gui, lbl, conn, loopOn = nil, nil, nil, false
-- Batch 60 (the owner's iPhone): the old fixed 560x140 box at (0.5, -280, 0, 96)
-- sat in the middle of a phone screen — over the intermission banner (RoundUI
-- banner y 16-~125, box y 96-236) and on the aim point (screen centre, y 215
-- of 430), and 85 px off each edge in portrait (390 < 560). Phones get a
-- compact box, truly centred (AnchorPoint, not the -280 offset), docked by its
-- bottom just above the hotbar/meters stack, clear of the banner, the
-- timer/alive pills, the aim point and the hotbar. PC / tablet / console keep
-- the centred-top spot, now anchored properly so it is truly centred.
local function layout()
	if not gui or not lbl then return end
	if DP and DP.IsPhone then
		local vp = DP.Viewport
		local s = DP.HudScale or 1
		-- bottom clearance: the meters sit at -(80*s + 26) above the bottom
		-- edge (KitAbilityUI WaterMeter/AirMeter), plus an 8 px gap
		local bottomClear = 80 * s + 26 + 8 + (DP.Safe and DP.Safe.Bottom or 0)
		-- keep the top below the aim point (screen centre) and the width on screen
		local topMin = vp.Y * 0.5 + 8
		local availH = math.max(40, (vp.Y - bottomClear) - topMin)
		local availW = vp.X - (DP.Safe and DP.Safe.Left or 0) - (DP.Safe and DP.Safe.Right or 0) - 12
		s = math.max(0.4, math.min(s, availH / 140, availW / 560))
		lbl.AnchorPoint = Vector2.new(0.5, 1)
		lbl.Position = UDim2.new(0.5, 0, 1, -math.floor(bottomClear))
		lbl.Size = UDim2.fromOffset(560, 140)
		local us = lbl:FindFirstChild("DeviceScale")
		if not us then
			us = Instance.new("UIScale")
			us.Name = "DeviceScale"
			us.Parent = lbl
		end
		us.Scale = s
	else
		lbl.AnchorPoint = Vector2.new(0.5, 0)
		lbl.Position = UDim2.new(0.5, 0, 0, 96)
		lbl.Size = UDim2.fromOffset(560, 140)
		local us = lbl:FindFirstChild("DeviceScale")
		if us then us:Destroy() end
	end
end
if DP then DP.onChange(layout) end
local function build()
	gui = Instance.new("ScreenGui")
	gui.Name = "SOPPerfStats"
	gui.ResetOnSpawn = false
	gui.DisplayOrder = 999
	gui.IgnoreGuiInset = true
	lbl = Instance.new("TextLabel")
	lbl.BackgroundColor3 = Color3.new(0, 0, 0)
	lbl.BackgroundTransparency = 0.25
	lbl.TextColor3 = Color3.new(1, 1, 0.4)
	lbl.Font = Enum.Font.Code
	lbl.TextSize = 14
	lbl.TextXAlignment = Enum.TextXAlignment.Left
	lbl.TextYAlignment = Enum.TextYAlignment.Top
	lbl.Text = "perf: measuring..."
	lbl.Parent = gui
	gui.Parent = pg
end
local function count()
	local c = { parts = 0, mesh = 0, emit = 0, beams = 0, trails = 0, lights = 0, hum = 0, rate = 0 }
	for _, d in ipairs(Workspace:GetDescendants()) do
		if d:IsA("BasePart") then
			c.parts += 1
			if d:IsA("MeshPart") then c.mesh += 1 end
		elseif d:IsA("ParticleEmitter") then if d.Enabled then c.emit += 1 c.rate += d.Rate end
		elseif d:IsA("Beam") then if d.Enabled then c.beams += 1 end
		elseif d:IsA("Trail") then if d.Enabled then c.trails += 1 end
		elseif d:IsA("Light") then if d.Enabled then c.lights += 1 end
		elseif d:IsA("Humanoid") then c.hum += 1 end
	end
	return c
end
local runGeneration = 0
local function start()
	if loopOn then return end
	loopOn = true
	runGeneration += 1
	local myRun = runGeneration
	if not gui then build() end
	gui.Enabled = true
	layout() -- re-anchor on every toggle (rotation while off is covered by DP.onChange)
	local frames, worst, t0 = 0, 0, os.clock()
	conn = RunService.RenderStepped:Connect(function(dt)
		frames += 1
		if dt > worst then worst = dt end
	end)
	task.spawn(function()
		while loopOn and myRun == runGeneration do
			task.wait(3)
			if not loopOn or myRun ~= runGeneration then break end
			local el = os.clock() - t0
			local fps = frames / math.max(el, 0.001)
			local minfps = worst > 0 and 1 / worst or 0
			frames, worst, t0 = 0, 0, os.clock()
			local c = count()
			local mem = 0
			pcall(function() mem = game:GetService("Stats"):GetTotalMemoryUsageMb() end)
			local q = 0
			pcall(function() q = UserSettings().GameSettings.SavedQualityLevel.Value end)
			local S = game:GetService("Stats")
			local function g(f) local ok, v = pcall(f) return ok and tonumber(v) or -1 end
			local cpu = g(function() return S.RenderCPUFrameTime end)
			local gpu = g(function() return S.RenderGPUFrameTime end)
			local hb = g(function() return S.HeartbeatTimeMs end)
			local ph = g(function() return S.PhysicsStepTimeMs end)
			local ping = g(function() return player:GetNetworkPing() * 1000 end)
			local rx = g(function() return S.DataReceiveKbps end)
			local function tag(t) return g(function() return S:GetMemoryUsageMbForTag(t) end) end
			local mScript, mTex, mMesh, mAnim, mSnd = tag(Enum.DeveloperMemoryTag.Script), tag(Enum.DeveloperMemoryTag.GraphicsTexture),
				tag(Enum.DeveloperMemoryTag.GraphicsMeshParts), tag(Enum.DeveloperMemoryTag.Animation), tag(Enum.DeveloperMemoryTag.Sounds)
			-- v1384 (batch 83, code-quality lane): gcinfo() is deprecated Lua 5.1
			-- (removed in 5.2) — collectgarbage("count") returns the same Lua heap
			-- size in KB, which is what luaKB/1024 displays as MB below.
			local luaKB = g(function() return collectgarbage("count") end)
			local nW = #Workspace:GetDescendants()
			local pgui = player:FindFirstChildOfClass("PlayerGui")
			local nPG = pgui and #pgui:GetDescendants() or -1
			local top = {}
			if pgui then
				for _, sg in ipairs(pgui:GetChildren()) do table.insert(top, { sg.Name, #sg:GetDescendants() }) end
				table.sort(top, function(a, b) return a[2] > b[2] end)
			end
			local topS = ""
			for i = 1, math.min(6, #top) do topS ..= string.format("%s %d  ", top[i][1], top[i][2]) end
			local extra = string.format("\nhb %.1f phys %.1f ms  ping %.0f  rx %.0f KB/s\nlua %.1f MB  inst ws %d gui %d  mem script %.0f tex %.0f",
				hb, ph, ping, rx, luaKB / 1024, nW, nPG, mScript, mTex) .. "\n" .. topS
			lbl.Text = string.format("FPS %.0f  worst %.0f   gfx %s   mem %d MB\nparts %d  mesh %d  humanoids %d\nemitters %d (rate %.0f/s)  beams %d  trails %d  lights %d   InRound %s",
				fps, minfps, tostring(q), mem, c.parts, c.mesh, c.hum, c.emit, c.rate, c.beams, c.trails, c.lights, tostring(player:GetAttribute("InRound") == true)) .. extra
		end
	end)
end
local function stop()
	loopOn = false
	if conn then conn:Disconnect() conn = nil end
	if gui then gui.Enabled = false end
end
local function toggle() if loopOn then stop() else start() end end
UIS.InputBegan:Connect(function(input, gp)
	if input.KeyCode == Enum.KeyCode.F7 then toggle() end
end)
local lastTextToggle = 0
local function onText(t)
	t = string.lower(tostring(t or ""))
	-- SendingMessage and Chatted can both fire for one message: debounce so /perf doesn't toggle twice
	if t == "/perf" and os.clock() - lastTextToggle > 1 then lastTextToggle = os.clock() toggle() end
end
pcall(function()
	local TCS = game:GetService("TextChatService")
	TCS.SendingMessage:Connect(function(m) onText(m.Text) end)
end)
pcall(function() player.Chatted:Connect(onText) end)
````

## s0555-part-1

Path: `StarterPlayer/StarterPlayerScripts/SOPPillarFoamLine.client.lua`

Class: LocalScript. Source line 1; part 1 of 1. Full script SHA-256: `eaaae8e0ac6d228fdc37382d5ca535321dec9221ffee6009208ea9dc595fec0e`.

````lua
-- SOPPillarFoamLine (Tab, SOP Test, Nov 8 2026, overnight job C). the owner 12:32 AM: "improve water and everything".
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
````

## s0556-part-1

Path: `StarterPlayer/StarterPlayerScripts/SOPPolishClient.client.lua`

Class: LocalScript. Source line 1; part 1 of 1. Full script SHA-256: `75542cf43a27c68b3f685df95b0dd0d80dfa6754ed1b512e3189411805cd216a`.

````lua
-- SOPPolishClient (StarterPlayerScripts LocalScript). Nov 15 2026 polish pass from the owner's 82 s mobile clip.
-- CLIENT FEEL ONLY. Nothing here touches knockback, damage, cooldowns, items, odds or who wins. Every piece is wrapped so a
-- failure in one cannot stop the others, and every piece honours Reduced Motion / Visual Effects Off / Low Detail.
--   1. WATER CAMERA CLAMP: in the clip the camera followed a drowning body under the sea and showed the underside of the map for
--      3+ s. The camera is now held above the water line (sea 0, or the rising KillPlane) and keeps looking at the body.
--   2. HIT FOV PUNCH: a short FOV kick when YOU are knocked (scaled by the hit's power) and a smaller one when YOUR hit lands.
--      It rides the server's existing "knockFeel" event, the same one KnockFeelClient uses for the flash / hitstop / trail.
--   3. KO STREAK CHIP: a small pill for a streak of 2+ knock-offs in a row ("DOUBLE KO", "TRIPLE KO" ...) with a rising sting.
--      A single knock-off still shows nothing extra (the owner asked for less "You knocked off" text on Nov 9).
-- Switch: ReplicatedStorage.PolishNov15 (BoolValue) = false turns all of it off (missing = on).
local Players = game:GetService("Players")
local RS = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")
local Workspace = game:GetService("Workspace")
local Debris = game:GetService("Debris")

local player = Players.LocalPlayer
if not player then return end

local function enabled()
	local v = RS:FindFirstChild("PolishNov15")
	if v and v:IsA("BoolValue") then return v.Value end
	return true
end
local function calm()
	return player:GetAttribute("ReducedMotion") == true
end
local function noFx()
	return player:GetAttribute("DisableVisualEffects") == true or player:GetAttribute("LowDetailMode") == true
end

---------------------------------------------------------------------------------------------------------------------
-- 1. water camera clamp
---------------------------------------------------------------------------------------------------------------------
do
	local SEA_Y = 0
	local LOBBY_MIN_Y = 250
	local ABOVE = 2.2 -- studs the camera is held over the surface
	local killPlane, nextLook = nil, 0
	local function surfaceY()
		local now = os.clock()
		if (not killPlane or not killPlane.Parent) and now >= nextLook then
			nextLook = now + 1
			local arena = Workspace:FindFirstChild("Arena")
			local wc = arena and arena:FindFirstChild("WaterController")
			killPlane = wc and wc:FindFirstChild("KillPlane")
		end
		if killPlane and killPlane.Parent then
			local y = killPlane.Position.Y - 1 -- RoundSystem: KillPlane = surface + 1
			if y > SEA_Y + 0.5 and y < 400 then return y end
		end
		return SEA_Y
	end
	local ok = pcall(function()
		RunService:BindToRenderStep("SOPPolishWaterClamp", Enum.RenderPriority.Last.Value - 20, function()
			if not enabled() then return end
			local cam = Workspace.CurrentCamera
			if not cam then return end
			local p = cam.CFrame.Position
			if p.Y > 80 then return end -- the lobby (and anything high up) is nowhere near the sea
			local char = player.Character
			local root = char and char:FindFirstChild("HumanoidRootPart")
			-- the camera may only be clamped while it is around the sea; the arena is at Y ~ 5 and the lobby at 480
			if root and root.Position.Y > LOBBY_MIN_Y then return end
			local minY = surfaceY() + ABOVE
			if p.Y >= minY or p.Y < SEA_Y - 70 then return end
			local focus = cam.Focus.Position
			local pos = Vector3.new(p.X, minY, p.Z)
			if (focus - pos).Magnitude < 0.5 then return end
			cam.CFrame = CFrame.lookAt(pos, focus)
		end)
	end)
	if not ok then warn("[SOPPolish] water clamp not bound") end
end

---------------------------------------------------------------------------------------------------------------------
-- 2. FOV punch on knock (own knock, own hit)
---------------------------------------------------------------------------------------------------------------------
-- Shared additive FOV mixer (the same block lives in SOPPolishClient). State is in _G.SOPFov so every contributor adds its own
-- offset on top of the lens instead of saving/restoring an absolute value (which drifted when hits overlapped). If another script
-- tweened the lens in between (Sprint, KnockoffFX ...) our old offset is already gone, so it is not subtracted a second time.
local FovMix = _G.SOPFov
if not FovMix then FovMix = { parts = {}, applied = 0, last = nil }; _G.SOPFov = FovMix end
local function fovSet(key, value)
	local cam = Workspace.CurrentCamera
	if FovMix.camera ~= cam then
		local previous = FovMix.camera
		if previous and FovMix.last and math.abs(previous.FieldOfView - FovMix.last) < 1e-3 then
			previous.FieldOfView -= FovMix.applied
		end
		table.clear(FovMix.parts)
		FovMix.applied = 0
		FovMix.last = nil
		FovMix.camera = cam
	end
	if not cam then return end
	FovMix.parts[key] = (value ~= 0) and value or nil
	local total = 0
	for _, v in FovMix.parts do total += v end
	local cur = cam.FieldOfView
	local base = cur
	if FovMix.last and math.abs(cur - FovMix.last) < 1e-3 then base = cur - FovMix.applied end
	cam.FieldOfView = math.clamp(base + total, 20, 120)
	FovMix.last = cam.FieldOfView
	FovMix.applied = cam.FieldOfView - base
end

local punchUntil, punchPeak, punchAt = 0, 0, 0
local function fovPunch(peak, dur)
	if calm() or not enabled() then return end
	local now = os.clock()
	-- never stack: a new punch only replaces a weaker one that is still running
	if now < punchUntil and peak <= punchPeak * (punchUntil - now) / math.max(0.01, punchUntil - punchAt) then return end
	punchAt, punchUntil, punchPeak = now, now + dur, peak
end
pcall(function()
	RunService:BindToRenderStep("SOPPolishFov", Enum.RenderPriority.Last.Value - 19, function()
		local cam = Workspace.CurrentCamera
		if not cam then return end
		local now = os.clock()
		local want = 0
		if now < punchUntil then
			local k = 1 - (now - punchAt) / math.max(0.01, punchUntil - punchAt)
			want = punchPeak * k * k
		end
		if want ~= 0 or FovMix.parts.polish then fovSet("polish", want) end
	end)
end)

local ItemRemotes = RS:WaitForChild("ItemRemotes", 30)
local ItemFX = ItemRemotes and ItemRemotes:WaitForChild("ItemFX", 30)
local lastKnock = setmetatable({}, { __mode = "k" }) -- victim model -> os.clock() of MY last confirmed knock on it
if ItemFX then
	ItemFX.OnClientEvent:Connect(function(kind, a, b, c, d, e, f, g)
		if not enabled() then return end
		if kind == "knockFeel" then
			-- (kind, model, pos, dir, ownerId, pct, hold, power)
			local model, ownerId, power = a, d, tonumber(g) or 40
			local mine = player.Character
			if model and model == mine then
				fovPunch(math.clamp(3 + power / 7, 4, 11), 0.28)
			elseif ownerId == player.UserId then
				fovPunch(math.clamp(2 + power / 14, 2.5, 5.5), 0.2)
			end
		elseif kind == "knockOK" then
			-- (kind, victimModel, seq, userId, boot): the server confirms a knock I made
			if typeof(a) == "Instance" then lastKnock[a] = os.clock() end
		end
	end)
end

---------------------------------------------------------------------------------------------------------------------
-- 3. KO streak chip
---------------------------------------------------------------------------------------------------------------------
local streak, streakAt = 0, 0
local STREAK_WINDOW = 14
local NAMES = { [2] = "DOUBLE KO", [3] = "TRIPLE KO", [4] = "QUAD KO", [5] = "RAMPAGE", [6] = "UNSTOPPABLE" }
local chipGui, chip, chipScale, chipStroke, chipSeq = nil, nil, nil, nil, 0
local function buildChip()
	if chipGui and chipGui.Parent then return true end
	local pg = player:FindFirstChildOfClass("PlayerGui")
	if not pg then return false end
	chipGui = Instance.new("ScreenGui")
	chipGui.Name = "SOPPolishKO"
	chipGui.ResetOnSpawn = false
	chipGui.IgnoreGuiInset = true
	chipGui.DisplayOrder = 60
	chip = Instance.new("TextLabel")
	chip.Name = "Chip"
	chip.AnchorPoint = Vector2.new(0.5, 0.5)
	chip.Position = UDim2.fromScale(0.5, 0.31)
	chip.Size = UDim2.fromOffset(250, 38)
	chip.BackgroundColor3 = Color3.fromRGB(30, 24, 52)
	chip.BackgroundTransparency = 0.08
	chip.Font = Enum.Font.FredokaOne
	chip.TextSize = 24
	chip.TextColor3 = Color3.fromRGB(255, 214, 72)
	chip.Text = ""
	chip.Visible = false
	local cc = Instance.new("UICorner")
	cc.CornerRadius = UDim.new(0.5, 0)
	cc.Parent = chip
	chipStroke = Instance.new("UIStroke")
	chipStroke.Thickness = 2.5
	chipStroke.Color = Color3.fromRGB(255, 214, 72)
	chipStroke.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
	chipStroke.Parent = chip
	chipScale = Instance.new("UIScale")
	chipScale.Parent = chip
	chip.Parent = chipGui
	chipGui.Parent = pg
	return true
end
local chipFades = {}
local function showStreak(n)
	if not buildChip() then return end
	for _, fade in ipairs(chipFades) do fade:Cancel() end
	table.clear(chipFades)
	chipSeq += 1
	local my = chipSeq
	chip.Text = (NAMES[math.min(n, 6)] or "UNSTOPPABLE") .. "  x" .. tostring(n)
	chip.TextTransparency = 0
	chip.BackgroundTransparency = 0.08
	chipStroke.Transparency = 0
	chip.Visible = true
	if calm() then
		chipScale.Scale = 1
	else
		chipScale.Scale = 1.35
		TweenService:Create(chipScale, TweenInfo.new(0.3, Enum.EasingStyle.Back, Enum.EasingDirection.Out), { Scale = 1 }):Play()
	end
	pcall(function()
		local s = Instance.new("Sound")
		s.SoundId = "rbxassetid://7743999789" -- SoundManager.Beep, already in the game
		s.Volume = 0.5
		s.PlaybackSpeed = math.min(1 + 0.14 * n, 2)
		s.Parent = Workspace.CurrentCamera or Workspace
		s:Play()
		Debris:AddItem(s, 2)
	end)
	task.delay(1.5, function()
		if my ~= chipSeq or not chip then return end
		local ti = TweenInfo.new(0.35, Enum.EasingStyle.Quad, Enum.EasingDirection.In)
		chipFades = {
			TweenService:Create(chip, ti, { TextTransparency = 1, BackgroundTransparency = 1 }),
			TweenService:Create(chipStroke, ti, { Transparency = 1 }),
		}
		for _, fade in ipairs(chipFades) do fade:Play() end
		task.delay(0.4, function() if my == chipSeq and chip then chip.Visible = false end end)
	end)
end

local function lower(s) return string.lower(tostring(s or "")) end
local function victimFromName(name)
	local want = lower(name)
	if want == "" then return nil end
	for model, t in pairs(lastKnock) do
		if model and model.Parent and os.clock() - t < STREAK_WINDOW + 6 then
			local hum = model:FindFirstChildOfClass("Humanoid")
			local pl = Players:GetPlayerFromCharacter(model)
			if lower(model.Name) == want or (pl and (lower(pl.DisplayName) == want or lower(pl.Name) == want))
				or (hum and lower(hum.DisplayName) == want) then
				return model
			end
		end
	end
	return nil
end

local roundEvent = RS:WaitForChild("RoundUIEvent", 30)
if roundEvent then
	roundEvent.OnClientEvent:Connect(function(action, text)
		if not enabled() then return end
		if action == "Intermission" or action == "ResetToLobby" or action == "RoundStart" then
			streak = 0
		elseif action == "KillFeed" and type(text) == "string" then
			local who = string.match(text, "^(.-) was eliminated!") or string.match(text, "^(.-) was knocked off by")
				or string.match(text, "^(.-) drowned!")
			if not who then return end
			-- if I am the one out, my streak is over
			if lower(who) == lower(player.Name) or lower(who) == lower(player.DisplayName) then
				streak = 0
				return
			end
			local victim = victimFromName(who)
			if victim then
				local now = os.clock()
				if now - streakAt > STREAK_WINDOW then streak = 0 end
				streak += 1
				streakAt = now
				lastKnock[victim] = nil
				if streak >= 2 then pcall(showStreak, streak) end
			end
		end
	end)
end
player.CharacterAdded:Connect(function() streak = 0 end)
````

## s0557-part-1

Path: `StarterPlayer/StarterPlayerScripts/SOPRoVFXClient.client.lua`

Class: LocalScript. Source line 1; part 1 of 1. Full script SHA-256: `d0db8f96ee178acccedbeac6cd9df3c466fd834604d0e2c705a40a27c4d41ae4`.

````lua
-- Client-only, bounded bursts adapted from the three approved RoVFX sources.
local Players = game:GetService("Players")
local RS = game:GetService("ReplicatedStorage")
local Workspace = game:GetService("Workspace")
local Debris = game:GetService("Debris")
local ContentProvider = game:GetService("ContentProvider")
local TweenService = game:GetService("TweenService")
local player = Players.LocalPlayer
local assets = RS:WaitForChild("SOPRoVFXAssets", 20)
if not player or not assets then return end
local V = require(RS:WaitForChild("ItemSystem"):WaitForChild("ItemVFX"))
local live, last = {}, {}
local recent = {}
local nature = RS:WaitForChild("SOPDiscordNatureAssets", 20)
local iceSource = nature and nature:FindFirstChild("IceShard")
local iceReady = false
if iceSource then task.spawn(function()
 local failed = false
 local ok = pcall(function() ContentProvider:PreloadAsync({iceSource}, function(_,status)
  if status ~= Enum.AssetFetchStatus.Success then failed = true end
 end) end)
 iceReady = ok and not failed
end) end
local fireworkReady = false
local fireworkSource = assets:FindFirstChild("Firework")
if fireworkSource then task.spawn(function()
 local failed = false
 local ok = pcall(function() ContentProvider:PreloadAsync(fireworkSource:GetDescendants(), function(_,status)
  if status ~= Enum.AssetFetchStatus.Success then failed = true end
 end) end)
 fireworkReady = ok and not failed
end) end
local generation = 0
local function finite(v)
 return typeof(v) == "Vector3" and v.X == v.X and v.Y == v.Y and v.Z == v.Z and math.abs(v.X) < 100000 and math.abs(v.Y) < 100000 and math.abs(v.Z) < 100000
end
local function clear()
 generation += 1
 table.clear(recent)
 for p in pairs(live) do p:Destroy() end
 table.clear(live)
 table.clear(last)
end
local function baseBusy(pos, low)
 -- Count only the existing named VFX containers, not characters or the whole world.
 local limit, count = low and 14 or 28, 0
 for _, name in ipairs({"Roster20FX", "FlashStormFX"}) do
  local folder = Workspace:FindFirstChild(name)
  if folder then
   for _, child in ipairs(folder:GetChildren()) do
    if child:IsA("BasePart") and (child.Position - pos).Magnitude < 18 then
     count += 1
     if count >= limit then return true end
    end
   end
  end
 end
 return false
end
local function burst(kind, pos, direction)
 if not finite(pos) or V.off() then return false end
 if kind == "Firework" and not fireworkReady then return false end
 local camera = Workspace.CurrentCamera
 if not camera or (camera.CFrame.Position - pos).Magnitude > 120 then return false end
 local now = os.clock()
 if last[kind] and now - last[kind] < 0.12 then return false end
 local low = V.low() or player:GetAttribute("ReducedMotion") == true
 if baseBusy(pos, low) then return false end
 for i = #recent, 1, -1 do
  local r = recent[i]
  if now - r.at >= 0.18 then table.remove(recent, i)
  elseif (r.pos - pos).Magnitude < 10 then return false end
 end
 local n = 0
 for _ in pairs(live) do n += 1 end
 if n >= (low and 2 or 4) then return false end
 if kind == "Ice" then
  if low or not iceReady or not iceSource then return false end
  last[kind] = now
  table.insert(recent, {at=now,pos=pos})
  local shard = iceSource:Clone()
  shard.Name = "SOPRoVFX_Ice"
  shard.CFrame = CFrame.new(pos + Vector3.new(1.35,-2.35,0)) * CFrame.Angles(0,math.rad(35),math.rad(-12))
  live[shard] = true
  shard.Destroying:Connect(function() live[shard] = nil end)
  shard.Parent = Workspace
  TweenService:Create(shard,TweenInfo.new(0.45),{Transparency=1}):Play()
  Debris:AddItem(shard,0.5)
  return true,0
 end
 local template = assets:FindFirstChild(kind)
 if not template then return false end
 -- Existing effects get first call on this shared budget through queueBurst below.
 if type(V._budget) ~= "function" or type(V._grant) ~= "function" then return false end
 local budget = V._budget()
 last[kind] = now
 table.insert(recent, {at = now, pos = pos})
 local p = Instance.new("Part")
 p.Name = "SOPRoVFX_" .. kind
 p.Size = Vector3.new(0.1, 0.1, 0.1)
 p.Anchored = true
 p.CanCollide = false
 p.CanQuery = false
 p.CanTouch = false
 p.CastShadow = false
 p.Transparency = 1
 p.CFrame = finite(direction) and direction.Magnitude > 0.01 and CFrame.lookAt(pos, pos + direction.Unit) or CFrame.new(pos)
 live[p] = true
 p.Destroying:Connect(function() live[p] = nil end)
 p.Parent = Workspace
 Debris:AddItem(p, 1.35)
 local total = 0
 for index, src in ipairs(template:GetChildren()) do
  if src:IsA("ParticleEmitter") and (not low or index <= 3) then
   local e = src:Clone()
   e.Enabled = false
   e.Rate = 0
   e.Parent = p
   local count = math.clamp(tonumber(e:GetAttribute("SOPBurstCount")) or 1, 1, low and 2 or 4)
   count = V._grant(budget, count, e.Lifetime.Max)
   if count > 0 then e:Emit(count) end
   total += count
  end
 end
 if total == 0 then p:Destroy() end
 return total > 0, total
end
local function queueBurst(kind, pos, direction)
 local gen = generation
 task.defer(function()
  if generation == gen then burst(kind, pos, direction) end
 end)
end
local function connect(name, fn)
 task.spawn(function()
  local ev = RS:WaitForChild(name, 30)
  if ev and ev:IsA("RemoteEvent") then ev.OnClientEvent:Connect(fn) end
 end)
end
connect("FlashEvent", function(action, who, pos)
 if action ~= "dash" or typeof(who) ~= "Instance" or not who:IsA("Player") then return end
 local c = who.Character
 local r = c and c:FindFirstChild("HumanoidRootPart")
 if r and finite(pos) then queueBurst("Lightning", pos, r.CFrame.LookVector) end
end)
connect("Roster20FX", function(action, a, b)
 if action == "boomBlast" then queueBurst("Spark", a)
 elseif action == "thunderHit" then queueBurst("Elemental", b) end
end)
task.spawn(function()
 local rem = RS:WaitForChild("ItemRemotes", 30)
 local ev = rem and rem:WaitForChild("ItemFX", 30)
 if ev then ev.OnClientEvent:Connect(function(action, id, pos)
  if action == "starBurst" and id == "FireworkRocket" then queueBurst("Firework", pos)
  elseif action == "freeze" and typeof(id) == "Instance" and id:IsA("Model") then
   local root = id:FindFirstChild("HumanoidRootPart")
   if root and root:IsA("BasePart") then queueBurst("Ice", root.Position) end
  elseif action == "boom" and id == "Fireball" then queueBurst("Elemental", pos)
  elseif action == "hit" and (id == "Slingshot" or id == "Bow" or id == "RubberBall") then queueBurst("Spark", pos) end
 end) end
end)
player.CharacterRemoving:Connect(clear)
player:GetAttributeChangedSignal("DisableVisualEffects"):Connect(function() if V.off() then clear() end end)
connect("RoundUIEvent", function(action)
 if action == "RoundStart" or action == "ResetToLobby" then clear() end
end)
````

## s0558-part-1

Path: `StarterPlayer/StarterPlayerScripts/SOPRoundPlates.client.lua`

Class: LocalScript. Source line 1; part 1 of 1. Full script SHA-256: `f68f29a3798a5934fe9b57c9f8059277458b8e0963c25f98ac66d3b92185f1d1`.

````lua
-- SOPRoundPlates (task d4ad5080, Oct 23 2026; the owner 3:46 PM (C): "general UI polish, non-locked UI"). LOOK ONLY.
-- Nov 2 2026 (overnight job B, lane gui2b; the owner Nov 1 10:56 PM: every GUI gets "the same design color scheme and methods from
-- Shop GUI"): the Oct 23 dark plates are retired. The round HUD now wears the SHOP look on every RoundUI build: the timer and
-- players-left pills, the intermission / round-starting banner and the winner card get the Shop's white face (a soft tint of each
-- one's own colour), the Shop's thick ink outline (#15131F) and a top gloss; dark text is the Shop's navy with a white outline,
-- the coloured icon plates / header / warning colours (orange, red, water blue) stay exactly as RoundUILocalScript sets them.
-- The Shop's tiled icon pattern stays Shop-only (owner rule, Oct 14 2026), so it is kept hidden on the winner card.
-- RoundUILocalScript (builds PlayerGui.RoundUI, owns every text and state) and RoundUISkin (icons) are untouched; this runs after
-- them on each RoundUI, once, by name. (The script keeps its old name so nothing that refers to it breaks.)
-- Stormbreak (Nov 18, local): only the top cards and lobby/starting banner use the new finish. Popup/winner code below remains legacy.
-- Restore this original Source to roll back Stormbreak without disabling the existing layer.
local Players = game:GetService("Players")
local player = Players.LocalPlayer
local pg = player:WaitForChild("PlayerGui")

local WHITE = Color3.new(1, 1, 1)
local INK = Color3.fromRGB(21, 19, 31)
local NAVY = Color3.fromRGB(27, 31, 59)
local BOX_B = Color3.fromRGB(243, 245, 250)

local function lum(c) return 0.299 * c.R + 0.587 * c.G + 0.114 * c.B end
local function child(o, cls) return o and o:FindFirstChildOfClass(cls) end
-- the Shop's white "balance box" face + ink outline (tint = a soft wash of the plate's own colour at the bottom)
local function shopPlate(f, thick, tint)
	if not f then return end
	f.BackgroundColor3 = WHITE
	local g = child(f, "UIGradient")
	if g then g.Color = ColorSequence.new(WHITE, tint and WHITE:Lerp(tint, 0.14) or BOX_B) g.Rotation = 90 end
	for _, s in ipairs(f:GetChildren()) do
		if s:IsA("UIStroke") and s.ApplyStrokeMode == Enum.ApplyStrokeMode.Border then s.Color = INK s.Transparency = 0 s.Thickness = math.max(s.Thickness, thick or 4) end
	end
	for _, im in ipairs(f:GetChildren()) do
		if im:IsA("ImageLabel") and im.Name == "Pattern" then im.ImageTransparency = 1 end -- Shop-only pattern (owner rule)
	end
end
-- dark text -> the Shop's navy with a white outline; coloured (warning / water) text stays as RoundUI sets it
local function shopText(t)
	if not t or not t:IsA("TextLabel") then return end
	local function fix()
		local c = t.TextColor3
		if lum(c) < 0.3 then t.TextColor3 = NAVY end
	end
	fix()
	t:GetPropertyChangedSignal("TextColor3"):Connect(fix)
	if lum(t.TextColor3) < 0.5 or t.TextColor3 == NAVY then
		for _, s in ipairs(t:GetChildren()) do
			if s:IsA("UIStroke") and s.ApplyStrokeMode == Enum.ApplyStrokeMode.Contextual then s.Color = WHITE end
		end
	end
	t.Font = Enum.Font.FredokaOne
end

-- Stormbreak A: two top HUD cards and the existing lobby/starting banner. No clock/skip/round inputs owned here.
-- Mount sizes/insets and the RoundUI owner's phase/tween logic stay intact. The neutral steel tint is not a warning.
local SB = {
	panel = Color3.fromRGB(21, 29, 41), deck = Color3.fromRGB(35, 48, 64),
	edge = Color3.fromRGB(91, 115, 137), seam = Color3.fromRGB(147, 171, 191),
	text = Color3.fromRGB(244, 247, 250), quiet = Color3.fromRGB(190, 206, 220),
	steel = Color3.fromRGB(154, 204, 242), amber = Color3.fromRGB(255, 198, 129),
	coral = Color3.fromRGB(255, 155, 146), warmDeck = Color3.fromRGB(59, 48, 44),
	hotDeck = Color3.fromRGB(63, 39, 46), key = Color3.fromRGB(243, 201, 131),
}
local rgb = Color3.fromRGB
local function trimDeco(o)
	for _, c in o:GetChildren() do
		if c:IsA("GuiObject") and (c.Name == "SopGloss" or c.Name == "Gloss" or c.Name == "Sunburst" or c.Name == "Pattern") then
			c.Visible = false
		end
	end
end
local function line(o, px, edge)
	for _, c in o:GetChildren() do
		if c:IsA("UIStroke") and c.ApplyStrokeMode == Enum.ApplyStrokeMode.Border then
			c.Color, c.Thickness, c.Transparency = edge, px, 0
		elseif c:IsA("UIStroke") and o:IsA("GuiObject") then
			c.Transparency = 1
		end
	end
end
local function slab(o, radius, color, edge, px)
	o.BackgroundColor3 = color
	local grad = child(o, "UIGradient")
	if grad then grad.Enabled = false end
	local round = child(o, "UICorner")
	if round then round.CornerRadius = UDim.new(0, radius) end
	line(o, px or 1.5, edge or SB.edge)
	trimDeco(o)
end
local function typeTone(t, color, weight, maxSize)
	if not t then return end
	t.Font = weight
	t.TextColor3 = color
	line(t, 1, SB.edge)
	local limit = child(t, "UITextSizeConstraint")
	if limit and maxSize then limit.MaxTextSize = maxSize end
end
local function bindTone(instance, prop, palette)
	local function apply()
		local observed = instance[prop]
		for original, next in pairs(palette) do
			if observed == original and observed ~= next then instance[prop] = next; return end
		end
	end
	instance:GetPropertyChangedSignal(prop):Connect(apply)
	apply()
end
local function withBevel(parent)
	local seam = Instance.new("Frame")
	seam.Name, seam.BorderSizePixel = "StormbreakSeam", 0
	seam.BackgroundColor3, seam.BackgroundTransparency = SB.seam, 0.48
	seam.Position, seam.Size = UDim2.fromOffset(12, 1), UDim2.new(1, -24, 0, 1)
	seam.Active, seam.Selectable, seam.ZIndex = false, false, parent.ZIndex + 1
	seam.Parent = parent
end
local function statusCard(card, name)
	if not card then return end
	slab(card, 13, SB.panel)
	withBevel(card)
	local timer = name == "TimerText"
	local label = card:FindFirstChild(name)
	if label then
		line(label, 1, SB.edge)
		label.Font = Enum.Font.GothamBold
		local limit = child(label, "UITextSizeConstraint")
		if limit then limit.MaxTextSize = timer and 27 or 21 end
		if timer then
			-- Exact colors written by RoundUILocalScript at normal / <=25 s / <=10 s / water %.
			bindTone(label, "TextColor3", {
				[rgb(25, 30, 45)] = SB.text, [rgb(27, 31, 59)] = SB.text,
				[rgb(255, 160, 20)] = SB.amber, [rgb(255, 45, 65)] = SB.coral, [rgb(20, 120, 230)] = SB.steel,
			})
		else
			label.TextColor3 = SB.text
		end
	end
	for _, plate in card:GetChildren() do
		if plate:IsA("Frame") and plate.Size == UDim2.fromOffset(38, 38) then
			local old = plate.BackgroundColor3
			slab(plate, 9, old, SB.edge, 1)
			local icon = plate:FindFirstChild("SopIcon")
			if icon and icon:IsA("ImageLabel") then icon.Size = UDim2.fromOffset(29, 29) end
			if timer then
				bindTone(plate, "BackgroundColor3", {
					[rgb(30, 145, 245)] = SB.deck, [rgb(255, 160, 20)] = SB.warmDeck, [rgb(255, 45, 65)] = SB.hotDeck,
				})
			else
				plate.BackgroundColor3 = SB.deck
			end
		end
	end
end
local function lobbyBar(bar)
	if not bar then return end
	slab(bar, 17, SB.panel)
	local header = bar:FindFirstChild("Header")
	if header then
		local old = header.BackgroundColor3
		slab(header, 11, old, SB.edge, 1)
		bindTone(header, "BackgroundColor3", {[rgb(40, 180, 255)] = SB.deck, [rgb(255, 160, 20)] = SB.warmDeck})
		typeTone(header:FindFirstChild("TitleText"), SB.quiet, Enum.Font.GothamBold)
	end
	typeTone(bar:FindFirstChild("MsgText"), SB.text, Enum.Font.GothamBold, 26)
	local skip = bar:FindFirstChild("SkipBtn")
	if skip then
		slab(skip, 11, SB.deck, SB.seam, 1.5)
		typeTone(skip, SB.text, Enum.Font.GothamBold)
	end
	-- Remove only the corner illustration; the existing layout still owns badge visibility.
	local badge = bar:FindFirstChild("PillarBadge")
	if badge then
		for _, c in badge:GetChildren() do
			if c:IsA("ImageLabel") then c.ImageTransparency = 1 end
		end
	end
end

local function polish(ui)
	if ui:GetAttribute("SopPlates") then return end
	ui:SetAttribute("SopPlates", true)
	task.wait(0.4) -- after RoundUISkin's pass on the same RoundUI
	local ms = ui:WaitForChild("MatchStatusContainer", 5)
	if ms then
		statusCard(ms:FindFirstChild("TimerCard"), "TimerText")
		statusCard(ms:FindFirstChild("AliveCard"), "AliveText")
	end
	lobbyBar(ui:FindFirstChild("IntermissionBar"))
	local pop = ui:FindFirstChild("CenterPopup")
	if pop then
		for _, d in ipairs(pop:GetDescendants()) do
			if d:IsA("TextLabel") then
				for _, s in ipairs(d:GetChildren()) do if s:IsA("UIStroke") then s.Color = INK end end
			end
		end
	end
	local wm = ui:FindFirstChild("WinnerModal", true)
	if wm and wm:IsA("GuiObject") then
		if wm.BackgroundTransparency < 0.9 then shopPlate(wm, 5) end
		for _, d in ipairs(wm:GetDescendants()) do
			if d:IsA("ImageLabel") and d.Name == "Pattern" then d.ImageTransparency = 1 end
			if d:IsA("TextLabel") and d.TextTransparency < 1 then shopText(d) end
			if d:IsA("Frame") and d.Name ~= "Sunburst" and d.BackgroundTransparency < 0.5 and lum(d.BackgroundColor3) > 0.85 then shopPlate(d, 3) end
		end
	end
end

local function try(c) if c.Name == "RoundUI" and c:IsA("ScreenGui") then task.spawn(function() pcall(polish, c) end) end end
pg.ChildAdded:Connect(try)
for _, c in ipairs(pg:GetChildren()) do try(c) end
````
