# v1275 source pack 43

Dated Nov 19, 2026 reference, exported Nov 20. Not the current game. Redacted placeholders must never be deployed. These are excerpts from separate scripts, not one executable file. Use the script index to find every part and its original path. No code has been changed.

## s0454-part-1

Path: `StarterPlayer/StarterPlayerScripts/ItemFXNov11Client.client.lua`

Class: LocalScript. Source line 1; part 1 of 1. Full script SHA-256: `0a60b8e892c2b4324658305886a7c11ddeda6aed8e9cee89dc9b717e05f242bb`.

````lua
-- ItemFXNov11Client (Tab, Nov 11 2026, SOP Test): held-item feel for the five Nov 11 item models (Soap Bar, Hover Board,
-- Decoy Duck, Bridge Roll, Rolling Log), for every player's hands, drawn on each client:
--   * equip / pick up: the model pops into the hand with a squash-and-stretch and a few sparkles in the item's colour;
--   * held: a small idle bob + sway (an engine tween on the model's own weld, nothing runs per frame);
--   * put away: everything back exactly as it was.
-- Behind ReplicatedStorage.ItemFXNov11 (BoolValue; false = nothing here runs). LOOK ONLY: the Handle, Grip, hitboxes and
-- every item stat are untouched (only the welded look-mesh N11Mesh moves, by a few hundredths of a stud).
local Players = game:GetService("Players")
local RS = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")
local IS = RS:WaitForChild("ItemSystem")
local flag = RS:WaitForChild("ItemFXNov11", 30)
if not flag then return end
local N11
local function lib()
	if N11 == nil then
		local m = IS:WaitForChild("ItemFXNov11", 10)
		local ok, r = pcall(require, m)
		N11 = (ok and type(r) == "table") and r or false
	end
	return N11 or nil
end
local C = Color3.fromRGB
local ITEMS = {
	["Soap Bar"] = { col = C(170, 236, 242), bob = 0.07, sway = 5, per = 0.85 },
	["Hover Board"] = { col = C(54, 214, 231), bob = 0.06, sway = 3, per = 1.0 },
	["Decoy Duck"] = { col = C(255, 207, 46), bob = 0.08, sway = 6, per = 0.75 },
	["Bridge Roll"] = { col = C(236, 206, 152), bob = 0.06, sway = 4, per = 0.95 },
	["Rolling Log"] = { col = C(176, 120, 72), bob = 0.06, sway = 4, per = 0.95 },
}
local held = setmetatable({}, { __mode = "k" }) -- [tool] = state
local function restore(tool)
	local st = held[tool]
	if not st then return end
	held[tool] = nil
	for _, x in ipairs(st.tweens) do pcall(function() x:Cancel() end) end
	if st.weld and st.weld.Parent then st.weld.C0 = st.c0 end
	if st.mesh and st.mesh.Parent then st.mesh.Size = st.size end
end
local function onEquip(tool, char)
	if not flag.Value then return end
	local cfg = ITEMS[tool.Name]
	if not cfg or held[tool] then return end
	local mesh = tool:FindFirstChild("N11Mesh")
	local weld = mesh and mesh:FindFirstChild("ModelWeld")
	if not (mesh and mesh:IsA("BasePart") and weld and weld:IsA("Weld")) then return end
	local st = { mesh = mesh, weld = weld, c0 = weld.C0, size = mesh.Size, tweens = {} }
	held[tool] = st
	-- pop in: small -> overshoot -> settle
	mesh.Size = st.size * 0.5
	local pop = TweenService:Create(mesh, TweenInfo.new(0.32, Enum.EasingStyle.Back, Enum.EasingDirection.Out, 0, false, 0), { Size = st.size })
	pop:Play()
	table.insert(st.tweens, pop)
	local N = lib()
	if N and N.sparkles then
		task.defer(function() if mesh.Parent then pcall(N.sparkles, mesh.Position, cfg.col, 4, 0.8) end end)
	end
	-- idle: a gentle bob + sway on the look-mesh's own weld (engine tween, loops until put away)
	task.delay(0.34, function()
		if held[tool] ~= st or not weld.Parent then return end
		local a11 = game:GetService("ReplicatedStorage"):FindFirstChild("AnimsNov11") -- (Tab, Nov 11) with the keyframed item anims on,
		if a11 and a11:IsA("BoolValue") and a11.Value then return end -- the hand-keyed hold carries the motion, so no tween bob on top
		local idle = TweenService:Create(weld, TweenInfo.new(cfg.per, Enum.EasingStyle.Sine, Enum.EasingDirection.InOut, -1, true),
			{ C0 = st.c0 * CFrame.new(0, cfg.bob, 0) * CFrame.Angles(0, 0, math.rad(cfg.sway)) })
		idle:Play()
		table.insert(st.tweens, idle)
	end)
end
local function watchChar(char)
	if not char then return end
	char.ChildAdded:Connect(function(c)
		if c:IsA("Tool") and ITEMS[c.Name] then task.defer(onEquip, c, char) end
	end)
	char.ChildRemoved:Connect(function(c)
		if c:IsA("Tool") and held[c] then restore(c) end
	end)
	for _, c in ipairs(char:GetChildren()) do if c:IsA("Tool") and ITEMS[c.Name] then task.defer(onEquip, c, char) end end
end
local function watchPlayer(p)
	p.CharacterAdded:Connect(watchChar)
	if p.Character then watchChar(p.Character) end
end
Players.PlayerAdded:Connect(watchPlayer)
for _, p in ipairs(Players:GetPlayers()) do watchPlayer(p) end
flag.Changed:Connect(function()
	if not flag.Value then for t in pairs(held) do restore(t) end end
end)
print("[ItemFXNov11Client] ready")
````

## s0455-part-1

Path: `StarterPlayer/StarterPlayerScripts/ItemFXNov12Client.client.lua`

Class: LocalScript. Source line 1; part 1 of 1. Full script SHA-256: `b0b7982638e96fc3420b8853dc89d64023441536592bd5f4f2e91f958a49bcd8`.

````lua
-- ItemFXNov12Client (Tab, Nov 12 2026 overnight, SOP Test): the always-on half of ItemSystem.ItemFXNov12.
--   * keeps a kept item's use pose playing through its used-up break (a one-use Tool is removed ~0.4 s after the use and the
--     unequip stopped every item track: the Leaf Blower's braced hold, the moments' summon and the Nov 11 throws were cut at 0.4 s);
--   * keeps a copy of the Leaf Blower in the blower's hand for the stream (the stream used to come out of an empty hand);
--   * cleans up its own effects on death / respawn / round reset (the snow, the wind).
-- Behind ReplicatedStorage.ItemFXNov12 (BoolValue; false = nothing here runs). LOOK ONLY: nothing is sent to the server.
local Players = game:GetService("Players")
local RS = game:GetService("ReplicatedStorage")
local flag = RS:WaitForChild("ItemFXNov12", 30)
if not (flag and flag:IsA("BoolValue")) then return end
local IS = RS:WaitForChild("ItemSystem")
local okM, M = pcall(function() return require(IS:WaitForChild("ItemFXNov12", 20)) end)
if not (okM and type(M) == "table" and M.ready) then return end
local Defs
pcall(function() Defs = require(IS:WaitForChild("ItemDefs")) end)
local player = Players.LocalPlayer

-- the use clips that should finish even when their tool is gone
local KEEP = { "N12Summon", "N12HornCall", "N12Blower", "N12BoomThrow", "N12PlungerShot", "N12SwapZap",
	"N11SoapThrow", "N11BoardHop", "N11DuckPlace", "N11BridgeRoll", "N11LogShove", "N11OrbSlam", "N11HammerSlam" }
local function refreshKeep()
	if not (Defs and Defs.Anims) then return end
	for _, rig in ipairs({ "R6", "R15" }) do
		for _, n in ipairs(KEEP) do
			local v = Defs.Anims[rig] and Defs.Anims[rig][n]
			local id = v and tonumber(string.match(tostring(v), "%d+"))
			if id then M.keepClips[id] = true end
		end
	end
end
refreshKeep()

local function toolIn(char)
	return char and char:FindFirstChildOfClass("Tool") or nil
end
local function watchChar(char)
	if not char then return end
	local hum = char:WaitForChild("Humanoid", 10)
	if not hum then return end
	local function hookAnimator(an)
		an.AnimationPlayed:Connect(function(track)
			if not flag.Value then return end
			pcall(M.watchTrack, track, an, toolIn(char))
		end)
	end
	local an = hum:FindFirstChildOfClass("Animator")
	if an then hookAnimator(an) end
	hum.ChildAdded:Connect(function(c) if c:IsA("Animator") then hookAnimator(c) end end)
	hum.Died:Connect(function() pcall(M.snowOff) pcall(M.gustEnd) end)
end
player.CharacterAdded:Connect(function(c) pcall(M.snowOff) pcall(M.gustEnd) watchChar(c) end)
if player.Character then task.spawn(watchChar, player.Character) end
flag:GetPropertyChangedSignal("Value"):Connect(function()
	if not flag.Value then pcall(M.snowOff) pcall(M.gustEnd) end
end)
````

## s0456-part-1

Path: `StarterPlayer/StarterPlayerScripts/ItemJuice.client.lua`

Class: LocalScript. Source line 1; part 1 of 1. Full script SHA-256: `abe93243a43b6c64f4a5ffcb5ccfb8794f5cf74c0bae9d135c85b492a3149dcd`.

````lua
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
````

## s0457-part-1

Path: `StarterPlayer/StarterPlayerScripts/ItemVFXBoost.client.lua`

Class: LocalScript. Source line 1; part 1 of 1. Full script SHA-256: `e7b09219f4a9e55e9359a5c44a59d769007ae375b9ffe5ffc0d248663910bc03`.

````lua
-- StarterPlayer.StarterPlayerScripts.ItemVFXBoost
-- ItemVFXBoost (LocalScript, StarterPlayer.StarterPlayerScripts) - overnight job B, vfx lane, Nov 2 2026.
-- The owner (Nov 1): "work on the effects and improve the vfx of every item to make it crazier". LOOK ONLY: this layers a
-- louder, premium-but-readable set of effects ON TOP of the existing item looks (RevampFX, LabFX, ItemFeel, ItemJuice keep
-- running exactly as before) for all 25 round items, using the shared budgeted helper ReplicatedStorage.ItemSystem.ItemVFX:
--   * HOLD GLOW: a few glitter specks around every held item (everyone sees it) + a small pop when it is equipped
--   * CHARGE-UP: energy pulled into the item while its charge / draw / wind-up animation plays (Bow, throws, Hookshot,
--     Firework Rocket, Rubber Ball, Thunder Bat, lab wind-ups), gold when fully charged, a burst on release
--   * LAUNCH: a muzzle burst where every projectile leaves the hand + a bright colour trail with sparkles on it in flight
--   * IMPACT: flash + light, spark burst, upright shockwave ring, falling sparks, debris chunks (by the item's hit weight),
--     on every hit, wall/floor stop and explosion; the victim gets a ring + stars
--   * per-item finishers: Slam Hammer / Magma Wrench / Comet Gauntlet ground slams, Fireball / Black Hole / Firework
--     explosions, Swap Blaster portals, Freeze Ray beam, Hookshot zip trail, Launch Pad / Spring / Jelly bounces, Turbo Soda
--     and Phoenix Feather trails, Shadow Knife blinks, Wind Sword parries, Bubble Wand pops, and more (see onItemFX / onLab)
--   * a LIGHT camera shake only for impacts near you (falls off with distance; Settings Camera Shake off / Reduced Motion =
--     none). Settings Disable Visual Effects = none of this; Low Detail / Particles Low / slow phones = 40% particles.
-- It only LISTENS to the remotes the servers already fire (ItemRemotes.ItemFX, LabItemsFX); it sends nothing, changes no
-- number, and everything it makes is local and cleaned up by Debris. ROLLBACK: delete this LocalScript.
local Players = game:GetService("Players")
local RS = game:GetService("ReplicatedStorage")
local Workspace = game:GetService("Workspace")
local Debris = game:GetService("Debris")
local player = Players.LocalPlayer
local IS = RS:WaitForChild("ItemSystem")
local V = require(IS:WaitForChild("ItemVFX"))
local Defs = require(IS:WaitForChild("ItemDefs"))
local Feel = nil
pcall(function() Feel = require(IS:WaitForChild("ItemFeel", 5)) end)
local PFX = nil
pcall(function() PFX = require(IS:WaitForChild("ProjectileFX", 5)) end)

local Boost = { counts = {}, VERSION = "vfx3-r9", HUD = {} }
_G.SOPItemVFXBoost = Boost
local WHITE = Color3.new(1, 1, 1)
local GOLD = Color3.fromRGB(255, 205, 70)
local function count(k) Boost.counts[k] = (Boost.counts[k] or 0) + 1 end
local function weight(id) return (Feel and Feel.class and Feel.class(id)) or "medium" end
local function col(id) return (V.colors(id)) end
local function rootOf(m) return typeof(m) == "Instance" and m:FindFirstChild("HumanoidRootPart") or nil end
local function v3(p) return typeof(p) == "Vector3" and p or nil end
local function heldTool(char)
	local t = typeof(char) == "Instance" and char:FindFirstChildOfClass("Tool")
	return t or nil
end
local function idOf(tool)
	if not tool then return nil end
	local id = tool:GetAttribute("ItemId")
	if not id and Defs.ByTool then id = Defs.ByTool[tool.Name] end
	return id
end
local function handleOf(tool) return tool and (tool:FindFirstChild("Handle") or tool:FindFirstChildWhichIsA("BasePart", true)) or nil end
local function mineOrNear(pos, r)
	local me = rootOf(player.Character)
	return me and typeof(pos) == "Vector3" and (me.Position - pos).Magnitude <= (r or 25)
end
-- timed trail on a character's root (zip / boost / ride); one at a time per character
local trails = setmetatable({}, { __mode = "k" })
local function rootTrail(char, color, dur, width)
	local r = rootOf(char)
	if not r then return end
	local old = trails[r]
	if old and old.Parent then old:Destroy() end
	local a = r:FindFirstChild("VFXTrailA") if a then a:Destroy() end
	local b = r:FindFirstChild("VFXTrailB") if b then b:Destroy() end
	local tr = V.trail(r, color, { width = width or 1.6, life = 0.35 })
	if not tr then return end
	trails[r] = tr
	local a0, a1 = tr.Attachment0, tr.Attachment1
	task.delay(math.clamp(tonumber(dur) or 1, 0.2, 8), function()
		if tr.Parent then tr.Enabled = false end
		local sp = a0 and a0:FindFirstChild("VFXTrailSparkle") if sp then sp.Enabled = false end
		Debris:AddItem(tr, 0.5) if a0 then Debris:AddItem(a0, 0.5) end if a1 then Debris:AddItem(a1, 0.5) end
	end)
end
Boost.rootTrail = rootTrail

-- ===================== 1. HOLD GLOW + equip pop (every character) =====================
local function holdGlow(tool)
	local id = idOf(tool)
	if not id or V.off() then return end
	local h = handleOf(tool)
	if not h or h:FindFirstChild("VFXHoldGlow") then return end
	local c, hot = V.colors(id)
	count("equip")
	V.burst(h.Position, c, 0.45)
	if V.low() then return end
	local pe = Instance.new("ParticleEmitter")
	pe.Name = "VFXHoldGlow"
	pe.Texture = V.TEX.spark
	pe.Color = ColorSequence.new(hot, c)
	pe.LightEmission = 1 pe.LightInfluence = 0
	pe.Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0), NumberSequenceKeypoint.new(0.3, 0.32), NumberSequenceKeypoint.new(1, 0) })
	pe.Transparency = NumberSequence.new(0.15, 1)
	pe.Lifetime = NumberRange.new(0.45, 0.7)
	pe.Speed = NumberRange.new(0.4, 1.2)
	pe.SpreadAngle = Vector2.new(180, 180)
	pe.Acceleration = Vector3.new(0, 1.5, 0)
	pe.Rate = 5 -- ~3 alive per held item
	pe.Shape = Enum.ParticleEmitterShape.Box
	pe.Parent = h
	tool.AncestryChanged:Connect(function()
		if not tool.Parent or not tool.Parent:FindFirstChildOfClass("Humanoid") then if pe.Parent then pe:Destroy() end end
	end)
end
local function watchChar(ch)
	if not ch then return end
	ch.ChildAdded:Connect(function(c) if c:IsA("Tool") then task.defer(holdGlow, c) end end)
	for _, c in ipairs(ch:GetChildren()) do if c:IsA("Tool") then task.defer(holdGlow, c) end end
end

-- ===================== 2. CHARGE-UP (animation driven, so everyone sees everyone's) =====================
local chargeAnim = {} -- anim asset number -> { [itemId] = true }
local function animNums(name)
	local out = {}
	for _, rig in ipairs({ "R6", "R15" }) do
		local v = Defs.Anims and Defs.Anims[rig] and Defs.Anims[rig][name]
		local num = v and tonumber(string.match(tostring(v), "%d+"))
		if num then table.insert(out, num) end
	end
	return out
end
for id, d in pairs(Defs.Items or {}) do
	local a = type(d) == "table" and d.anims
	if a then
		for _, key in ipairs({ "charge", "draw", "windup" }) do
			local v = a[key]
			for _, n in ipairs(type(v) == "table" and v or { v }) do
				if type(n) == "string" then
					for _, num in ipairs(animNums(n)) do chargeAnim[num] = chargeAnim[num] or {} chargeAnim[num][id] = true end
				end
			end
		end
	end
end
Boost.chargeAnim = chargeAnim
local charging = setmetatable({}, { __mode = "k" }) -- char -> stop()
local function startCharge(char, id, full, dur)
	if not char or charging[char] then return nil end
	local tool = heldTool(char)
	local h = handleOf(tool)
	if not h then return nil end
	local tip = tool:FindFirstChild("RodTip", true)
	count("charge")
	local stop = V.charge((tip and tip:IsA("Attachment")) and tip or h, col(id), { full = full or 0.9, dur = dur, size = 1 })
	charging[char] = stop
	if dur then task.delay(dur, function() if charging[char] == stop then charging[char] = nil end end) end
	return stop
end
local function endCharge(char, fire)
	local s = char and charging[char]
	if s then charging[char] = nil pcall(s, fire) end
end
Boost.startCharge, Boost.endCharge = startCharge, endCharge
local hooked = setmetatable({}, { __mode = "k" })
local function hookHum(hum)
	if hooked[hum] then return end
	local animator = hum:FindFirstChildOfClass("Animator") or hum:WaitForChild("Animator", 5)
	if not animator then return end
	hooked[hum] = true
	animator.AnimationPlayed:Connect(function(track)
		local an = track and track.Animation
		local num = an and tonumber(string.match(tostring(an.AnimationId), "%d+"))
		local set = num and chargeAnim[num]
		if not set then return end
		local char = hum.Parent
		local id = idOf(heldTool(char))
		if not id or not set[id] then return end
		local stop = startCharge(char, id, 0.9)
		if not stop then return end
		track.Stopped:Connect(function() if charging[char] == stop then endCharge(char, true) end end)
	end)
end
local charHooked = setmetatable({}, { __mode = "k" })
local function hookChar(ch)
	if not ch or charHooked[ch] then return end
	charHooked[ch] = true
	watchChar(ch)
	local hum = ch:FindFirstChildOfClass("Humanoid") or ch:WaitForChild("Humanoid", 5)
	if hum then hookHum(hum) end
	ch.ChildRemoved:Connect(function(c) if c:IsA("Tool") then endCharge(ch, false) end end)
end
local function hookPlayer(p)
	p.CharacterAdded:Connect(function(ch) task.spawn(hookChar, ch) end)
	if p.Character then task.spawn(hookChar, p.Character) end
end
Players.PlayerAdded:Connect(hookPlayer)
for _, p in ipairs(Players:GetPlayers()) do task.spawn(hookPlayer, p) end
-- bots / dummies (models with a Humanoid that are not players) also get hold glow + charge when they show up in Workspace
Workspace.ChildAdded:Connect(function(m)
	if m:IsA("Model") and not Players:GetPlayerFromCharacter(m) then
		task.delay(0.2, function() if m.Parent and m:FindFirstChildOfClass("Humanoid") then hookChar(m) end end)
	end
end)

-- ===================== 3. LAUNCH + TRAIL for every projectile ProjectileFX draws =====================
local projItem = {} -- server projectile id -> item id (from "proj"), for projEnd
local function onProjectileModel(m)
	if not PFX or not PFX._live then return end
	local entry
	for _, p in pairs(PFX._live) do if p.model == m then entry = p break end end
	if not entry then return end
	local id = entry.itemId
	local c = col(id)
	local main = m:IsA("BasePart") and m or (m:IsA("Model") and (m.PrimaryPart or m:FindFirstChildWhichIsA("BasePart", true)))
	count("launch")
	local w = weight(id)
	local size = (w == "huge" and 1.4) or (w == "heavy" and 1.2) or (w == "medium" and 1) or 0.8
	if typeof(entry.origin) == "Vector3" then V.muzzle(entry.origin, entry.v0, c, size) end
	if main then
		local ext = (main.Size.X + main.Size.Y) / 2
		V.trail(main, c, { width = math.clamp(ext * 1.2, 0.35, 1.6), life = 0.3, rate = 18 })
	end
end
do -- ProjectileFX makes Workspace.SOPItemFX lazily on the first shot; make it now (same name, it reuses it) so the hook is always on
	local f = Workspace:FindFirstChild("SOPItemFX")
	if not f then
		f = Instance.new("Folder")
		f.Name = "SOPItemFX"
		f.Parent = Workspace
	end
	f.ChildAdded:Connect(function(m) task.defer(onProjectileModel, m) end)
	Boost.projHook = true
end

-- ===================== 4. the server's item broadcasts =====================

-- ===================== feel2 r2: each item's SIGNATURE hit (its own shape, not the same burst recoloured) =====================
-- Used by hitFx for the item that landed the hit; items without one keep the r1 preset (V.impact by weight).
local UP = Vector3.new(0, 1, 0)
local function headOf(model)
	return typeof(model) == "Instance" and (model:FindFirstChild("Head") or model:FindFirstChild("HumanoidRootPart")) or nil
end
local function feetOf(model, pos)
	local r = rootOf(model)
	return r and (r.Position - Vector3.new(0, 2.8, 0)) or pos
end
local function nearShake(i, pos, r) V.shake(i, pos, r or 18) end
local SIG = {}
local SIG_OWN = { BubbleWand = true }
SIG.Longbow = function(pos, c, dir, model, power) -- a clean PIERCE; how HARD you drew reads on the target: a light shot is a thin streak, a full draw punches through gold with a bullseye
	local p = type(power) == "number" and power or 35 -- knock 20 (barely drawn) .. 50 (full draw)
	local t = math.clamp((p - 20) / 30, 0, 1)
	local gold = Color3.fromRGB(255, 215, 80)
	V.rays(pos, t > 0.8 and gold or WHITE, 0.9 + t * 0.6, { dir = dir, spread = 18 - t * 6, n = 5 + math.floor(t * 4) })
	V.ring(pos, 1.6 + t * 1.2, WHITE, { normal = dir, dur = 0.2, thick = 0.2 })
	task.delay(0.05, function() V.ring(pos + (dir or UP) * (1.5 + t * 2), 1.2 + t * 0.8, c, { normal = dir, dur = 0.2, thick = 0.2 }) end)
	if t > 0.8 then -- full draw: the bullseye, two rings snapping inward onto the hit
		task.delay(0.1, function() V.ring(pos, 3.4, gold, { normal = dir, dur = 0.16, thick = 0.15 }) end)
		task.delay(0.16, function() V.ring(pos, 1.7, gold, { normal = dir, dur = 0.14, thick = 0.15 }) end)
	end
end
SIG.RubberBall = function(pos, c) -- BOING: two bouncy rings one after the other + a little pastel star
	task.delay(0.08, function() V.ring(pos, 4.2, WHITE, { dur = 0.28, thick = 0.25 }) end)
	task.delay(0.16, function() V.ring(pos, 5.6, c, { dur = 0.3, thick = 0.2 }) end)
	V.pow(pos, c, 0.8, { points = 6 })
end
SIG.SpringGlove = function(pos, c, dir) -- comic POW: big yellow star + speed lines along the punch
	V.pow(pos, Color3.fromRGB(255, 220, 60), 1.5, { points = 8 })
	V.rays(pos, c, 1.2, { dir = dir, spread = 45, n = 7 })
end
SIG.SlamHammer = function(pos, c, dir, model) -- BONK: a star on the head + dizzy stars circling it
	local h = headOf(model)
	V.pow((h and h.Position + UP) or pos, c, 1.1, { points = 7 })
	if h then V.dizzy(h, Color3.fromRGB(255, 230, 100), 1.1) end
	nearShake(0.25, pos)
end
SIG.ThunderBat = function(pos, c) -- a forked bolt drops out of the sky onto them + scorch cracks
	local top = pos + Vector3.new((math.random() - 0.5) * 6, 18, (math.random() - 0.5) * 6)
	V.bolt(top, pos, c, { segs = 7, width = 0.4 })
	V.cracks(pos - Vector3.new(0, 2.6, 0), 5, c, 6)
	nearShake(0.3, pos, 24)
end
SIG.FrostAxe = function(pos, c, dir, model) -- ice: shards flying off + crystal spikes jutting out of the floor around them
	V.shards(pos, Color3.fromRGB(170, 235, 255), 6, { dir = dir, size = 1.4 })
	V.spikes(feetOf(model, pos), Color3.fromRGB(150, 225, 255), 7, 2.8, { height = 4.2 })
end
SIG.ShadowKnife = function(pos, c, dir) -- an X of two dark slashes + a wisp of shadow
	V.slash(pos, dir, c, 0.9, { roll = 45 })
	task.delay(0.05, function() V.slash(pos, dir, Color3.fromRGB(230, 200, 255), 0.9, { roll = -45 }) end)
	V.smoke(pos, Color3.fromRGB(40, 20, 60), 0.7)
end
SIG.MagmaWrench = function(pos, c, dir, model) -- molten: lava spikes out of the floor + embers spraying up
	V.spikes(feetOf(model, pos), Color3.fromRGB(255, 110, 20), 6, 2.6, { height = 3.6 })
	V.sparks(pos, Color3.fromRGB(255, 150, 40), 10, UP, { speed = 40, spread = 30 })
end
SIG.WindSword = function(pos, c, dir) -- a wide crescent slash + white wind lines carrying on past them
	V.slash(pos, dir, c, 1.4, { arc = 170 })
	task.delay(0.06, function() V.slash(pos, dir, WHITE, 1.1, { arc = 140, roll = 20 }) end)
end
SIG.BubbleWand = function(pos, c) -- a soap POP: bubbles spray out and float up + a glinting ring
	V.bubbles(pos, c, 14, { size = 0.8 })
	V.ring(pos, 3, WHITE, { normal = UP, dur = 0.3, thick = 0.2 })
	nearShake(0.15, pos)
end
SIG.CometGauntlet = function(pos, c, dir) -- a meteor hit: hot core + star sparks + streaks up
	V.collapse(pos, 5, Color3.fromRGB(255, 220, 140), { dur = 0.15 })
	V.sparks(pos, Color3.fromRGB(255, 230, 140), 10, UP, { speed = 46, spread = 50 })
	V.pow(pos + UP * 1.5, Color3.fromRGB(255, 200, 90), 1.1, { points = 6 })
end
SIG.FreezeRay = function(pos, c, dir) -- ice crack: glassy shards + a frost ring
	V.shards(pos, Color3.fromRGB(190, 240, 255), 8, { size = 1.2 })
end
SIG.Hookshot = function(pos, c, dir) -- CLANK: metal chips + sparks off the claw
	V.shards(pos, Color3.fromRGB(210, 215, 225), 6, { dir = dir and -dir, size = 0.8, dist = 5 })
end
Boost.SIG = SIG

-- ===================== r4: WHERE DID THAT COME FROM? =====================
-- A small chevron at the screen edge points at whoever just hit YOU (any old item or lab hit), tracks them for ~1 s and fades.
-- HUD info, not decoration: it shows even with Visual Effects off. One per attacker (a second hit refreshes it), at most 4.
-- Item lanes can call _G.SOPItemVFXBoost.hitDir(fromPos | attackerUserId) for their own hits.
local HD_MAX, HD_LIFE, HD_HOLD = 4, 1.0, 0.35
local HD_COL = Color3.fromRGB(255, 72, 56)
local hd = { slots = {}, gui = nil, conn = nil }
-- pure: the on-screen angle (radians, 0 = top of the screen, clockwise) of a world point for a camera CFrame
function Boost.hitDirAngle(camCF, fromPos)
	-- yaw only (flattened camera axes), so looking up or down never flips it
	local d = fromPos - camCF.Position
	local lk, rt = camCF.LookVector, camCF.RightVector
	local fwd = Vector3.new(lk.X, 0, lk.Z)
	if fwd.Magnitude < 1e-3 then fwd = Vector3.new(camCF.UpVector.X, 0, camCF.UpVector.Z) * (lk.Y > 0 and -1 or 1) end
	if fwd.Magnitude < 1e-6 then return nil end
	fwd = fwd.Unit
	local right = Vector3.new(-fwd.Z, 0, fwd.X)
	local x, z = d:Dot(right), d:Dot(fwd)
	if math.abs(x) < 1e-6 and math.abs(z) < 1e-6 then return nil end
	return math.atan2(x, z)
end
local function hdGui()
	if hd.gui and hd.gui.Parent then return hd.gui end
	local pg = nil
	pcall(function() pg = player:FindFirstChildOfClass("PlayerGui") end)
	if not pg then return nil end
	local g = Instance.new("ScreenGui")
	g.Name = "SOPHitDir"
	g.IgnoreGuiInset = true
	g.ResetOnSpawn = false
	g.DisplayOrder = 5
	g.Parent = pg
	hd.gui = g
	return g
end
local function hdChevron(g)
	local c = Instance.new("Frame")
	c.Name = "Chevron"
	c.AnchorPoint = Vector2.new(0.5, 0.5)
	c.Size = UDim2.fromOffset(50, 20)
	c.BackgroundTransparency = 1
	c.Parent = g
	local bars = {}
	for i, s in ipairs({ -1, 1 }) do
		local b = Instance.new("Frame")
		b.AnchorPoint = Vector2.new(0.5, 0.5)
		b.Size = UDim2.fromOffset(28, 6)
		b.Position = UDim2.new(0.5, s * 10, 0.5, 3)
		b.Rotation = s * 36 -- left bar "/", right bar "\": a ^ whose tip points at the attacker
		b.BorderSizePixel = 0
		b.BackgroundColor3 = HD_COL
		b.Parent = c
		local st = Instance.new("UIStroke")
		st.Color = Color3.new(0, 0, 0)
		st.Transparency = 0.3
		st.Thickness = 1.5
		st.Parent = b
		Instance.new("UICorner", b).CornerRadius = UDim.new(1, 0)
		bars[i] = { b, st }
	end
	return { frame = c, bars = bars }
end
local function hdStep()
	local cam = Workspace.CurrentCamera
	if not cam then return end
	local vp = cam.ViewportSize
	local R = math.min(vp.X, vp.Y) * 0.3
	local now = os.clock()
	local alive = 0
	for key, s in pairs(hd.slots) do
		local age = now - s.t0
		if age > HD_LIFE or not s.ui.frame.Parent then
			s.ui.frame:Destroy()
			hd.slots[key] = nil
		else
			alive += 1
			local from = s.pos
			if s.owner then
				local op = Players:GetPlayerByUserId(s.owner)
				local r = op and rootOf(op.Character)
				if r then from = r.Position s.pos = from end
			end
			local a = from and Boost.hitDirAngle(cam.CFrame, from)
			if a then
				s.ui.frame.Position = UDim2.fromOffset(vp.X / 2 + math.sin(a) * R, vp.Y / 2 - math.cos(a) * R)
				s.ui.frame.Rotation = math.deg(a)
			end
			local k = age < HD_HOLD and 0 or (age - HD_HOLD) / (HD_LIFE - HD_HOLD)
			local pop = age < 0.08 and (1.35 - age / 0.08 * 0.35) or 1
			s.ui.frame.Size = UDim2.fromOffset(50 * pop, 20 * pop)
			for _, b in ipairs(s.ui.bars) do
				b[1].BackgroundTransparency = k
				b[2].Transparency = 0.3 + 0.7 * k
			end
		end
	end
	if alive == 0 and hd.conn then hd.conn:Disconnect() hd.conn = nil end
end
function Boost.hitDir(from)
	local ok, err = pcall(function()
		local owner, pos = nil, nil
		if type(from) == "number" then
			owner = from
			local op = Players:GetPlayerByUserId(from)
			if op == player then return end
			local r = op and rootOf(op.Character)
			pos = r and r.Position
		elseif typeof(from) == "Vector3" then
			pos = from
		end
		if not pos then return end
		local g = hdGui()
		if not g then return end
		local key = owner or "pos"
		local s = hd.slots[key]
		if not s then
			local n = 0
			for _ in pairs(hd.slots) do n += 1 end
			if n >= HD_MAX then return end
			s = { ui = hdChevron(g) }
			hd.slots[key] = s
		end
		s.t0, s.pos, s.owner = os.clock(), pos, owner
		count("hitDir")
		if not hd.conn then hd.conn = game:GetService("RunService").RenderStepped:Connect(hdStep) end
		hdStep()
	end)
	if not ok then count("errors") Boost.lastError = "hitDir: " .. tostring(err) end
	return ok
end

-- it hit ME -> point at who did it (tracks their live position); nobody to point at (unknown attacker / my own blast) = nothing
function Boost.hitOnMe(model, ownerId)
	if typeof(model) ~= "Instance" or not player or model ~= player.Character then return end
	if type(ownerId) == "number" and ownerId == player.UserId then return end
	local op = type(ownerId) == "number" and Players:GetPlayerByUserId(ownerId)
	if op and rootOf(op.Character) then Boost.hitDir(ownerId) return end
	-- Nov 2 day 2: a BOT's hit (ownerId 0 / no player) showed no chevron at all, and bots are most opponents in small
	-- servers. The push itself says where it came from: a knock sends you AWAY from its source, so once your body is
	-- moving (a few frames after the hit) the chevron points back along that motion. No guessing at who did it.
	if Boost._hitMeBusy then return end
	Boost._hitMeBusy = true
	task.spawn(function()
		local r0 = rootOf(model)
		local p0 = r0 and r0.Position
		local t0 = os.clock()
		while os.clock() - t0 < 0.3 do
			task.wait()
			local r = rootOf(model)
			if not r then break end
			local v = r.AssemblyLinearVelocity
			local f = Vector3.new(v.X, 0, v.Z)
			if f.Magnitude < 10 and p0 then
				local d = r.Position - p0
				f = Vector3.new(d.X, 0, d.Z)
				if f.Magnitude < 1.5 then f = Vector3.zero end
			end
			if f.Magnitude > 0.1 then
				pcall(Boost.hitDir, r.Position - f.Unit * 10)
				break
			end
		end
		Boost._hitMeBusy = false
	end)
end

local function hitFx(id, pos, model, ownerId, power)
	pos = v3(pos)
	if not pos then return end
	count("hit")
	local c = col(id)
	local dir
	local op = ownerId and Players:GetPlayerByUserId(ownerId)
	local ar = op and rootOf(op.Character)
	if ar then
		local d = pos - ar.Position
		d = Vector3.new(d.X, 0, d.Z)
		if d.Magnitude > 0.1 then dir = d.Unit end
	end
	local s = SIG[id]
	-- the r1 punch (flash, burst, ring, rays) stays under every hit; the item's own SIGNATURE shape goes on top of it
	-- (signature shapes are mostly parts, so they never fight the particle budget); BubbleWand's pop is its own thing
	if not (s and SIG_OWN[id]) then V.impact(pos, c, weight(id), { dir = dir, shakeRadius = 18, debris = s == nil }) end
	if s then count("sig") s(pos, c, dir, model, power) end
	if typeof(model) == "Instance" then V.hitFeedback(model, c, power) end
	Boost.hitOnMe(model, ownerId)
end
Boost.hitFx = hitFx

local function slamFx(pos, radius, color, fire)
	pos = v3(pos)
	if not pos then return end
	count("slam")
	radius = radius or 8
	V.shockwave(pos, radius * 1.3, color)
	V.cracks(pos, radius * 0.9, color, 7)
	V.rays(pos + Vector3.new(0, 0.5, 0), color, 1.3, { dir = Vector3.new(0, 1, 0), spread = 75, n = 10 })
	V.dust(pos, nil, math.clamp(radius / 5, 1, 2.6))
	V.debris(pos + Vector3.new(0, 0.4, 0), Color3.fromRGB(150, 140, 125), 7, 0.75, { up = 38, out = 20 })
	if fire then V.sparks(pos, color, 14, Vector3.new(0, 1, 0), { speed = 40, spread = 40 }) end
	V.flash(pos + Vector3.new(0, 0.6, 0), color, 1)
	V.shake(0.7, pos, (radius or 8) * 3)
end
Boost.slamFx = slamFx

local ItemFXH = {}
ItemFXH.hit = function(id, pos, model, ownerId, power) hitFx(id, pos, model, ownerId, power) end
ItemFXH.boom = function(id, pos, R, ownerId)
	pos = v3(pos) if not pos then return end
	count("boom")
	local c = col(id)
	if id == "BlackHoleBomb" then -- feel2: the well COLLAPSES inward first, then the dark burst
		V.collapse(pos, (tonumber(R) or 8) * 1.3, c, { dur = 0.22 })
		task.delay(0.2, function()
			V.explosion(pos, (tonumber(R) or 8), c, { fire = false, smoke = Color3.fromRGB(18, 24, 34), debrisColor = Color3.fromRGB(60, 66, 80) })
		end)
	else
		V.explosion(pos, tonumber(R) or 8, c, {})
		if id == "Fireball" then -- feel2: a scorch mark left on the ground + a column of embers rising out of it
			local g = pos - Vector3.new(0, 1.5, 0)
			V.splat(g, Color3.fromRGB(40, 26, 20), 1.6, UP, { drops = 0 })
			V.sparks(g, Color3.fromRGB(255, 140, 40), 12, UP, { speed = 24, spread = 25, life = 1.1, size = 0.3 })
			V.ring(g, (tonumber(R) or 9) * 0.4, Color3.fromRGB(255, 220, 120), { dur = 0.22, thick = 0.2 }) -- the launch core (matches the marker's inner ring)
		end
	end
end
-- FIREBALL landing marker (OFFLINE TRIAL): while the fireball is in the air, its predicted ground landing shows a faint zone: the wide
-- ring = the edge shove (blastRadius), the bright inner ring = the launch core (40% of the radius, where the linear falloff is strongest).
-- Prediction only: same origin/v0/gravity the server sent, floor-facing hit or a fighter; a fighter in the way earlier changes where it lands.
local fbMarkers, fbLive = {}, 0
local function fbClear(sid)
	local m = fbMarkers[sid]
	if not m then return end
	fbMarkers[sid] = nil
	fbLive = math.max(0, fbLive - 1)
	for _, p in ipairs(m) do if p.Parent then p:Destroy() end end
end
local function fbMark(sid, origin, v0, g, shooter)
	if typeof(origin) ~= "Vector3" or typeof(v0) ~= "Vector3" or type(g) ~= "number" or fbMarkers[sid] then return end
	if fbLive >= (V.low() and 1 or 3) then return end -- at most 3 markers at once (1 in Low Detail); extras are simply not drawn
	local def = Defs and Defs.Items and Defs.Items.Fireball
	local pr = def and def.proj
	if not pr then return end
	local R = pr.blastRadius or 9
	local life = pr.life or 3.5
	local rp = RaycastParams.new()
	rp.FilterType = Enum.RaycastFilterType.Exclude
	local ex = { V.folder() }
	if typeof(shooter) == "Instance" then ex[2] = shooter end
	rp.FilterDescendantsInstances = ex
	rp.IgnoreWater = true
	local prev, land, tHit = origin, nil, nil
	for i = 1, math.floor(life / 0.05) do
		local t = i * 0.05
		local p = origin + v0 * t + Vector3.new(0, -0.5 * g * t * t, 0)
		local res = Workspace:Raycast(prev, p - prev, rp)
		if res then
			local m = res.Instance and res.Instance:FindFirstAncestorOfClass("Model")
			if res.Normal.Y > 0.5 or (m and m:FindFirstChildOfClass("Humanoid")) then land, tHit = res.Position, t end
			break -- a wall/ceiling hit lands there too, but no ground zone is drawn for it
		end
		prev = p
	end
	if not land then return end
	fbLive += 1
	local parts = {}
	fbMarkers[sid] = parts
	local function disc(radius, transp, color)
		local d = Instance.new("Part")
		d.Anchored, d.CanCollide, d.CanQuery, d.CanTouch, d.CastShadow = true, false, false, false, false
		d.Shape = Enum.PartType.Cylinder
		d.Material = Enum.Material.Neon
		d.Color = color
		d.Transparency = transp
		d.Size = Vector3.new(0.12, radius * 2, radius * 2)
		d.CFrame = CFrame.new(land + Vector3.new(0, 0.12, 0)) * CFrame.Angles(0, 0, math.rad(90))
		d.Parent = V.folder()
		Debris:AddItem(d, tHit + 0.4) -- cleaned up by Debris even if projEnd never arrives
		table.insert(parts, d)
	end
	disc(R, 0.88, Color3.fromRGB(255, 120, 40))
	disc(R * 0.4, 0.7, Color3.fromRGB(255, 200, 90))
	task.delay(tHit + 0.4, function() if fbMarkers[sid] == parts then fbMarkers[sid] = nil fbLive = math.max(0, fbLive - 1) end end)
end
ItemFXH.proj = function(serverId, id, origin, v0, g, shooter)
	if serverId then
		projItem[serverId] = id
		task.delay(15, function() projItem[serverId] = nil end)
		if id == "Fireball" then pcall(fbMark, serverId, origin, v0, g, shooter) end
	end
end
ItemFXH.projEnd = function(serverId, pos, normal, how, model)
	pos = v3(pos) if not pos then return end
	local id = projItem[serverId]
	projItem[serverId] = nil
	fbClear(serverId)
	count("projEnd")
	if how == "water" then
		V.ring(pos, 2.6, Color3.fromRGB(200, 240, 255), { dur = 0.35 })
		V.burst(pos, Color3.fromRGB(190, 235, 255), 0.5, { dir = Vector3.new(0, 1, 0), spread = 35 })
		return
	end
	if how == "reflect" then V.burst(pos, GOLD, 0.7) return end
	if how ~= "world" then return end -- "char" = the "hit" broadcast draws it; "block" = the shield's; expire/boomerang: nothing
	local c = id and col(id) or WHITE
	local n = typeof(normal) == "Vector3" and normal.Magnitude > 0.01 and normal.Unit or Vector3.new(0, 1, 0)
	V.impact(pos, c, id and weight(id) == "light" and "light" or "medium", { dir = n, debrisColor = Color3.fromRGB(150, 140, 125), shakeMul = 0.6, shakeRadius = 14 })
end
ItemFXH.swing = function(id, char)
	if id ~= "SlamHammer" then return end
	local r = rootOf(char) if not r then return end
	task.delay(0.45, function() -- the slam frame (same timing RevampFX uses)
		if not r.Parent then return end
		slamFx(r.Position - Vector3.new(0, 2.8, 0) + r.CFrame.LookVector * 2, 8, col(id), false)
	end)
end
ItemFXH.ray = function(id, from, to)
	from, to = v3(from), v3(to)
	if not to then return end
	count("ray")
	local c = col(id)
	if from then V.beam(from, to, c, 0.45, 0.2) V.muzzle(from, to - from, c, 0.8) end
	V.impact(to, c, "light", { debris = false, shakeRadius = 10 })
end
ItemFXH.zap = function(id, pts)
	if type(pts) ~= "table" or #pts < 2 then return end
	local c = col(id)
	for i = 1, math.min(#pts - 1, 6) do V.beam(pts[i], pts[i + 1], c, 0.4, 0.2) end
	V.burst(pts[#pts], c, 0.8)
end
ItemFXH.grapple = function(char, dest, pos, dur)
	count("grapple")
	local c = col("Hookshot")
	if v3(pos) then -- feel2: the claw bites: metal chips + a tight ring (CLANK), not a generic burst
		V.flash(pos, c, 0.45)
		V.shards(pos, Color3.fromRGB(210, 215, 225), 5, { size = 0.6, dist = 4 })
		V.ring(pos, 1.8, c, { dur = 0.2, thick = 0.25 })
	end
	rootTrail(char, c, (tonumber(dur) or 0.6) + 0.2, 1.4)
	if char == player.Character then V.shake(0.2) end
	if v3(dest) then task.delay(math.clamp(tonumber(dur) or 0.6, 0.1, 3), function() V.dust(dest, nil, 0.9) end) end
end
ItemFXH.swap = function(myPos, theirPos)
	count("swap")
	local c = col("SwapBlaster")
	for i, p in ipairs({ myPos, theirPos }) do
		p = v3(p)
		if p then
			local cc = i == 1 and c or Color3.fromRGB(255, 106, 26)
			V.flash(p, cc, 1.1)
			V.collapse(p - Vector3.new(0, 2.6, 0), 4.5, cc, { dur = 0.25 }) -- feel2: a portal that sucks in, then the swap ring
			V.ring(p, 3.2, cc, { normal = Vector3.new(1, 0, 0), dur = 0.35 })
			V.ring(p - Vector3.new(0, 2.6, 0), 3, cc, { dur = 0.35 })
			V.sparks(p, cc, 10)
		end
	end
	if v3(myPos) and v3(theirPos) then V.beam(myPos, theirPos, c, 0.25, 0.25) end
	V.shake(0.3, v3(myPos), 20)
end
ItemFXH.gravity = function(id, spot, radius, t)
	spot = v3(spot) if not spot then return end
	count("gravity")
	local c = col(id)
	local h = V.part({ Transparency = 1, CFrame = CFrame.new(spot), Name = "VFXWell" }, (tonumber(t) or 1.1) + 0.6)
	V.charge(h, c, { dur = tonumber(t) or 1.1, full = tonumber(t) or 1.1, size = math.clamp((tonumber(radius) or 16) / 6, 1, 4), noFullColor = true })
	V.ring(spot, tonumber(radius) or 16, c, { dur = 0.5, thick = 0.5 })
	V.vortex(spot, c, (tonumber(radius) or 16) * 0.7, math.clamp(tonumber(t) or 1.1, 0.3, 2.5), { pop = false }) -- feel2: motes spiral in
end
ItemFXH.placed = function(id, spot)
	spot = v3(spot) if not spot then return end
	count("placed")
	V.dust(spot, nil, 0.8)
	V.burst(spot, col(id), 0.6, { dir = Vector3.new(0, 1, 0), spread = 60 })
end
ItemFXH.pad = function(id, pos, model)
	pos = v3(pos) if not pos then return end
	count("pad")
	local c = col(id)
	V.burst(pos, c, 1.1, { dir = Vector3.new(0, 1, 0), spread = 30 })
	V.ringColumn(pos, c, 4, 12, { radius = 3.2 }) -- feel2: a column of rings springing up with them (BOING)
	V.dust(pos, nil, 1)
	if typeof(model) == "Instance" then rootTrail(model, c, 1, 1.4) end
	V.shake(0.25, pos, 14)
end
ItemFXH.slip = function(model)
	local r = rootOf(model) if not r then return end
	count("slip")
	local c = col("BananaPeel")
	V.splat(r.Position - Vector3.new(0, 2.8, 0), Color3.fromRGB(255, 225, 60), 0.8, UP, { drops = 4 }) -- feel2: SPLAT + dizzy stars
	V.pow(r.Position + Vector3.new(0, 1, 0), c, 0.8, { points = 6 })
	local h = headOf(model)
	if h then V.dizzy(h, Color3.fromRGB(255, 230, 90), 1.3) end
end
ItemFXH.trap = function(id, pos, model)
	pos = v3(pos) if not pos then return end
	V.impact(pos, col(id), "medium", { shakeRadius = 12 })
end
ItemFXH.freeze = function(model)
	local r = rootOf(model) if not r then return end
	count("freeze")
	local c = col("FreezeRay")
	V.burst(r.Position, c, 1, {})
	V.spikes(r.Position - Vector3.new(0, 2.8, 0), Color3.fromRGB(190, 240, 255), 6, 1.8, { height = 3.6, glass = true }) -- feel2: an ice cage
	V.ring(r.Position - Vector3.new(0, 2.4, 0), 3.5, c, { dur = 0.4 })
	V.sparks(r.Position, Color3.fromRGB(230, 250, 255), 10, nil, { size = 0.3 })
end
ItemFXH.block = function(pos, model)
	pos = v3(pos) if not pos then return end
	count("block")
	local c = col("Shield")
	local r = rootOf(model)
	V.dome(pos, c, 0.9) -- feel2: a force-field dome with hex chips (a BLOCK reads as a block)
	V.ring(pos, 3.4, c, { normal = r and r.CFrame.LookVector or Vector3.new(0, 0, 1), dur = 0.25 })
	V.sparks(pos, GOLD, 12)
	V.flash(pos, c, 0.7)
end
ItemFXH.energy = function(char, dur)
	count("energy")
	local r = rootOf(char) if not r then return end
	local c = col("TurboSoda")
	V.burst(r.Position - Vector3.new(0, 2, 0), c, 1, { dir = Vector3.new(0, 1, 0), spread = 40 })
	V.ring(r.Position - Vector3.new(0, 2.6, 0), 5, c, { dur = 0.35 })
	V.bubbles(r.Position, c, 10, { size = 0.5, speed = 14, rise = 10, life = 0.8 }) -- feel2: the soda FIZZ
	rootTrail(char, c, math.min(tonumber(dur) or 6, 8), 1.2)
end
ItemFXH.feather = function(char, dur)
	count("feather")
	rootTrail(char, col("PhoenixFeather"), math.min(tonumber(dur) or 4, 8), 2.2)
	local r = rootOf(char) -- feel2: a ring of flame + feathers drifting off as the wings open
	if r then
		V.feathers(r.Position + Vector3.new(0, 1, 0), col("PhoenixFeather"), 8)
		V.ring(r.Position, 4, Color3.fromRGB(255, 140, 50), { dur = 0.35, thick = 0.4 })
	end
end
-- GUST FAN pulse bands (OFFLINE TRIAL): the server pushes in PULSES (GustFan.pulse, 0.45 s) with gaps between, but the fan only ever
-- showed one steady stream. While it blows, each pulse now sends two thin bands rolling out along the fan's facing (near, then far)
-- plus wind streaks, so you can SEE the beat and the gap between pushes. Visual only, wall-clock timed (same task.wait style as the
-- server pulse loop); it does not change who gets pushed or when. Not tied to the exact server pulse instant: expect small drift.
local gustLoops = setmetatable({}, { __mode = "k" })
ItemFXH.gust = function(id, char, dur)
	local r = rootOf(char) if not r then return end
	count("gust")
	V.muzzle(r.Position + r.CFrame.LookVector * 2, r.CFrame.LookVector, col(id), 1.2)
	V.rays(r.Position + r.CFrame.LookVector * 3, WHITE, 1, { dir = r.CFrame.LookVector, spread = 18, n = 10 }) -- feel2: long white wind lines
	local def = Defs and Defs.Items and Defs.Items[id or "GustFan"]
	local pulse = math.clamp((def and def.pulse) or 0.45, 0.2, 1)
	local range = (def and def.range) or 22
	local tok = {}
	gustLoops[char] = tok
	task.spawn(function()
		local t0 = os.clock()
		local limit = (tonumber(dur) or 4) + 0.6 -- a safety stop if gustEnd never arrives
		while gustLoops[char] == tok and os.clock() - t0 < limit do
			local root = rootOf(char)
			if not (char.Parent and root) then break end
			local look = Vector3.new(root.CFrame.LookVector.X, 0, root.CFrame.LookVector.Z)
			if look.Magnitude > 0.1 then
				look = look.Unit
				local base = root.Position
				local c = col(id)
				local steps = V.low() and { 0.5 } or { 0.3, 0.65 }
				for i, f in ipairs(steps) do
					task.delay((i - 1) * 0.07, function()
						if gustLoops[char] ~= tok then return end
						local p = base + look * (range * f)
						V.ring(p, math.clamp(range * f * 0.35, 2, 7), c, { normal = look, dur = 0.22, thick = 0.12 })
						if not V.low() then V.rays(p, WHITE, 0.7, { dir = look, spread = 30, n = 5 }) end
					end)
				end
			end
			task.wait(pulse)
		end
		if gustLoops[char] == tok then gustLoops[char] = nil end
	end)
end
ItemFXH.gustEnd = function(id, char)
	if typeof(char) == "Instance" then gustLoops[char] = nil end
end
ItemFXH.warp = function(from, dest)
	for _, p in ipairs({ v3(from), v3(dest) }) do if p then V.flash(p, Color3.fromRGB(190, 120, 255), 1) V.ring(p - Vector3.new(0, 2.5, 0), 3, Color3.fromRGB(190, 120, 255), {}) end end
end
ItemFXH.reflect = function(pos) pos = v3(pos) if pos then V.burst(pos, GOLD, 0.9) V.ring(pos, 2.6, GOLD, { normal = Vector3.new(0, 0, 1) }) end end
ItemFXH.fireworkBurst = function(pos)
	pos = v3(pos) if not pos then return end
	count("firework")
	local cols = { Color3.fromRGB(255, 80, 80), Color3.fromRGB(80, 200, 255), Color3.fromRGB(255, 220, 60), Color3.fromRGB(150, 255, 120) }
	V.flash(pos, WHITE, 1.4)
	for i = 1, (V.low() and 2 or 4) do V.burst(pos, cols[i], 1.1) end
	V.confetti(pos, 24) -- feel2: confetti fluttering down after the bang
	V.sparks(pos, Color3.fromRGB(255, 200, 120), 18, nil, { speed = 46, life = 0.9 })
	V.shockwave(pos, 7, col("FireworkRocket"))
	V.shake(0.5, pos, 30)
end
ItemFXH.fireworkRide = function(model) if typeof(model) == "Instance" then rootTrail(model, col("FireworkRocket"), 1.4, 1.6) end end
ItemFXH.jellyWall = function(pos) pos = v3(pos) if pos then V.dust(pos, nil, 1.2) V.burst(pos + Vector3.new(0, 2, 0), col("JellyWall"), 1) end end
ItemFXH.jellyBoing = function(pos, model, dir)
	pos = v3(pos) if not pos then return end
	V.splat(pos, col("JellyWall"), 1, v3(dir) and -v3(dir) or UP, { drops = 6, mat = Enum.Material.Glass }) -- feel2: a wobbly jelly SPLAT
	V.ring(pos, 3.4, col("JellyWall"), { normal = v3(dir), dur = 0.3 })
	V.shake(0.3, pos, 14)
	if typeof(model) == "Instance" then rootTrail(model, col("JellyWall"), 0.8, 1.2) end
end
ItemFXH.jellyGone = function(pos) pos = v3(pos) if pos then V.burst(pos, col("JellyWall"), 0.7) end end
ItemFXH.decoyIn = function(pos) pos = v3(pos) if pos then V.flash(pos, col("MirrorDecoy"), 0.9) V.ring(pos - Vector3.new(0, 2.5, 0), 3, col("MirrorDecoy"), {}) end end
ItemFXH.decoyGone = function(pos) pos = v3(pos) if pos then V.burst(pos, col("MirrorDecoy"), 0.7) end end
ItemFXH.decoyPop = function(pos, _, r)
	pos = v3(pos) if not pos then return end
	V.flash(pos, col("MirrorDecoy"), 1.2)
	V.shards(pos, Color3.fromRGB(225, 240, 255), 9, { glass = true, size = 1.2, dist = 8 }) -- feel2: the mirror SHATTERS
	V.shockwave(pos - Vector3.new(0, 2, 0), tonumber(r) or 6, col("MirrorDecoy"))
	V.shake(0.35, pos, 20)
end
ItemFXH.ballBounce = function(pos, n, first)
	pos = v3(pos) if not pos then return end
	count("ballBounce")
	V.ring(pos, 2.4, col("RubberBall"), { dur = 0.25 })
	task.delay(0.06, function() V.ring(pos, 3.4, WHITE, { dur = 0.22, thick = 0.2 }) end) -- feel2: double BOING ring
	V.burst(pos, col("RubberBall"), first and 0.8 or 0.55, { dir = Vector3.new(0, 1, 0), spread = 70 })
end
ItemFXH.mirror = function(char) local r = rootOf(char) if r then V.flash(r.Position, col("MirrorDecoy"), 1) V.ring(r.Position - Vector3.new(0, 2.5, 0), 4, col("MirrorDecoy"), {}) end end
Boost.ItemFXH = ItemFXH

-- ===================== 5. the lab weapons' broadcasts (LabItemsFX: lab + round-4 weapons) =====================
local LabH = {}
LabH.hit = function(id, model, pos, ownerId, power) hitFx(id, pos, model, ownerId, power) end
LabH.windup = function(id, char, dur) startCharge(char, id, tonumber(dur) or 0.4, math.clamp(tonumber(dur) or 0.4, 0.1, 3)) end
LabH.charge = function(id, char, on) if on then startCharge(char, id, 1.2) else endCharge(char, true) end end
LabH.swing = function(id, char)
	endCharge(char, true)
	local r = rootOf(char) if not r then return end
	count("labSwing")
	local look = r.CFrame.LookVector
	V.burst(r.Position + look * 3, col(id), 0.6, { dir = look, spread = 35 })
end
LabH.bolt = function(id, char, model, pos)
	pos = v3(pos) if not pos then return end
	local c = col(id)
	local r = rootOf(char)
	if r then V.beam(r.Position + Vector3.new(0, 1, 0), pos, c, 0.5, 0.15) end
	V.bolt(pos + Vector3.new((math.random() - 0.5) * 8, 26, (math.random() - 0.5) * 8), pos, c, { segs = 8, width = 0.45 }) -- feel2: sky bolt
	V.impact(pos, c, "huge", { shakeRadius = 24 })
end
LabH.chain = function(id, fromPos, model)
	local r = rootOf(model) if not r then return end
	if v3(fromPos) then V.beam(fromPos, r.Position, col(id), 0.3, 0.15) end
	V.burst(r.Position, col(id), 0.7)
end
LabH.slam = function(id, char, pos) slamFx(pos, 9, col(id), id == "MagmaWrench") end
LabH.crash = function(id, char, pos, radius) -- feel2: Comet: the crater pulls in (collapse ring) then the slam + star sparks
	slamFx(pos, tonumber(radius) or 10, col(id), true)
	local p = v3(pos)
	if p then
		V.collapse(p + Vector3.new(0, 0.2, 0), (tonumber(radius) or 10) * 1.2, Color3.fromRGB(255, 220, 140), { dur = 0.18 })
		V.sparks(p, Color3.fromRGB(255, 240, 170), 14, UP, { speed = 52, spread = 35, life = 0.9 })
	end
end
LabH.leap = function(id, char, from, to, T)
	if v3(from) then V.dust(from, nil, 1.1) end
	rootTrail(char, col(id), math.clamp(tonumber(T) or 0.8, 0.2, 3), 1.6)
end
LabH.punch = function(id, char, from, dir)
	if v3(from) then V.muzzle(from, v3(dir) or Vector3.new(0, 0, -1), col(id), 1) end
end
LabH.dash = function(id, char, from, look)
	if v3(from) then V.muzzle(from, -(v3(look) or Vector3.new(0, 0, 1)), col(id), 0.8) end
	rootTrail(char, col(id), 0.5, 1.4)
end
LabH.blink = function(id, char, from, dest)
	local c = col(id)
	for _, p in ipairs({ v3(from), v3(dest) }) do if p then V.flash(p, c, 1) V.burst(p, c, 0.8) end end
	if v3(dest) then V.ring(dest - Vector3.new(0, 2.5, 0), 3.2, c, {}) end
	if v3(dest) and v3(from) then V.slash(dest, dest - from, c, 1, { roll = 30 }) V.smoke(from, Color3.fromRGB(40, 20, 60), 0.8) end -- feel2
end
LabH.wave = function(id, char, pos, dir) if v3(pos) then V.muzzle(pos, v3(dir) or Vector3.new(0, 0, -1), col(id), 1.2) end end
LabH.kunai = function(id, char, pos, dir) if v3(pos) then V.muzzle(pos, v3(dir) or Vector3.new(0, 0, -1), col(id), 0.7) end end
LabH.axeThrow = function(id, char, pos, dir) endCharge(char, true) if v3(pos) then V.muzzle(pos, v3(dir) or Vector3.new(0, 0, -1), col(id), 0.9) end end
LabH.geyser = function(id, spot, radius, i, grounded)
	spot = v3(spot) if not spot or grounded == false then return end
	V.sparks(spot, col(id), 10, Vector3.new(0, 1, 0), { speed = 44, spread = 20 })
	V.spikes(spot, Color3.fromRGB(255, 120, 30), 4, math.clamp((tonumber(radius) or 4) * 0.5, 1, 3), { height = 2.2, max = 4 }) -- feel2: molten spikes
	V.dust(spot, Color3.fromRGB(120, 90, 80), 0.9)
	V.shake(0.25, spot, 16)
end
LabH.parry = function(id, model, pos)
	pos = v3(pos) if not pos then return end
	V.flash(pos, WHITE, 1.3)
	V.dome(pos, col(id), 0.8) -- feel2: a parry DOME + a counter slash
	V.slash(pos, Vector3.new(0, 0, -1), WHITE, 1.1, { arc = 200 })
	V.ring(pos, 4, col(id), { normal = Vector3.new(0, 0, 1), dur = 0.3 })
	V.sparks(pos, GOLD, 16)
	V.shake(0.45, pos, 18)
end
LabH.guard = function(id, char) local r = rootOf(char) if r then V.ring(r.Position, 3.2, col(id), { normal = r.CFrame.LookVector, dur = 0.3 }) end end
LabH.ring = function(id, pos, radius) if v3(pos) then V.ring(pos, tonumber(radius) or 6, col(id), { dur = 0.4, thick = 0.5 }) end end
LabH.pulse = function(id, char, c, r) if v3(c) then V.ring(c, tonumber(r) or 6, col(id), { dur = 0.35 }) end end
LabH.freeze = function(id, model) ItemFXH.freeze(model) end
LabH.bubbleShot = function(id, char, pos, dir) if v3(pos) then V.muzzle(pos, v3(dir) or Vector3.new(0, 0, -1), col(id), 0.7) end end
LabH.bubblePop = function(id, model, pos) pos = v3(pos) if pos then V.bubbles(pos, col(id), 14, { size = 0.9 }) V.ring(pos, 3, col(id), { normal = Vector3.new(0, 0, 1) }) end end -- feel2
LabH.bubbleEnd = function(id, token, pos, caught) pos = v3(pos) if pos and not caught then V.burst(pos, col(id), 0.5) end end
Boost.LabH = LabH

local function dispatch(tbl, tag)
	return function(kind, ...)
		local f = tbl[kind]
		local hud = tag == "LabItemsFX" and Boost.HUD[kind] -- vfx3: HUD info (hit direction) for the new items, also with effects off
		if hud then local okh, eh = pcall(hud, ...) if not okh then Boost.lastError = "HUD." .. tostring(kind) .. ": " .. tostring(eh) count("errors") end end
		if V.off() then
			-- Visual Effects off: no effects, but the hit-direction chevron is HUD info and stays
			if kind == "hit" then
				local a = table.pack(...)
				if tag == "ItemFX" then pcall(Boost.hitOnMe, a[3], a[4]) else pcall(Boost.hitOnMe, a[2], a[4]) end
			end
			return
		end
		if not f then return end
		local ok, err = pcall(f, ...)
		if not ok then Boost.lastError = tag .. "." .. tostring(kind) .. ": " .. tostring(err) count("errors") end
	end
end
task.spawn(function()
	local rem = RS:WaitForChild("ItemRemotes", 30)
	local ev = rem and rem:WaitForChild("ItemFX", 30)
	if ev then ev.OnClientEvent:Connect(dispatch(ItemFXH, "ItemFX")) Boost.itemFX = true end
end)
task.spawn(function()
	local ev = RS:WaitForChild("LabItemsFX", 30)
	if ev then ev.OnClientEvent:Connect(dispatch(LabH, "LabItemsFX")) Boost.labFX = true end
end)
Boost.dispatchItemFX, Boost.dispatchLab = dispatch(ItemFXH, "ItemFX"), dispatch(LabH, "LabItemsFX")
-- vfx3 (Nov 2): a signature moment for each of tonight's ~45 new items (movement + combat), on the same LabItemsFX
-- dispatcher (ReplicatedStorage.ItemSystem.ItemVFXNew adds its kinds to Boost.LabH). Optional: missing module = no change.
task.spawn(function()
	local m = IS:FindFirstChild("ItemVFXNew") or IS:WaitForChild("ItemVFXNew", 10)
	if not m then return end
	local ok, err = pcall(function() require(m)(Boost, V) end)
	if not ok then Boost.lastError = "ItemVFXNew: " .. tostring(err) count("errors") end
end)
````

## s0458-part-1

Path: `StarterPlayer/StarterPlayerScripts/ItemsV2Client.client.lua`

Class: LocalScript. Source line 1; part 1 of 1. Full script SHA-256: `66999173ef0ad419c50cbde9c495b1385fb8a637691a6fa86be2df5cf30379af`.

````lua
-- ItemsV2Client (StarterPlayer.StarterPlayerScripts LocalScript) — Tab, lane C2, Oct 14 2026.
-- The feedback layer of the 14-item rebuild (night/ITEMS-REBUILD.md, rule 2 "the feedback contract"). ItemClient keeps
-- input, aiming, projectiles and its effects; MeterItemClient keeps the % pill. This adds what makes every item READ:
--   * RECEIVE CARD: slides up above the hotbar for 2.5 s: the item's own icon + NAME + one verb line; "+REFILL" chip
--   * CHARGE PIPS: gold dots above the hotbar for items with uses (Longbow 5, Fireball 2 ...)
--   * USED-UP: the item breaks in the hand (shards + poof + pop) and a toast "LONGBOW used up". Nothing just vanishes.
--   * SHIELD: light-blue rim glow while raised, "BLOCK!" pop + sparks + clang per blocked hit, shards on BROKEN, shine at full
--   * PHOENIX FEATHER: ember trail while gliding, a wing burst on every flap · GUST FAN: the cone outline while blowing
--   * SLAM HAMMER: a floor ring at the real 8-stud reach during the wind-up (everyone sees it: dodge it)
--   * SWAP BLASTER / FREEZE RAY: whoever you'd hit is outlined (purple / ice blue) before you fire
--   * LAUNCH PAD / BANANA PEEL: a ghost where it will land · TURBO SODA: a buff chip with the seconds left
-- Look: the Shop family (GUI-SYSTEM.md): white, INK (#15131F) strokes, hard drops, FredokaOne, custom icons only.
local Players = game:GetService("Players")
local RS = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")
local Debris = game:GetService("Debris")
local Workspace = game:GetService("Workspace")

local player = Players.LocalPlayer
local pg = player:WaitForChild("PlayerGui")
local Defs = require(RS:WaitForChild("ItemSystem"):WaitForChild("ItemDefs"))
local Icons = nil
pcall(function() Icons = require(RS:WaitForChild("SOPIcons", 5)) end)
local ev = RS:WaitForChild("ItemsV2Event", 30)
local remotes = RS:WaitForChild("ItemRemotes", 30)
local fx = remotes and remotes:WaitForChild("ItemFX", 30)

local INK = Color3.fromRGB(21, 19, 31)
local NAVY = Color3.fromRGB(27, 31, 59)
local GOLD = Color3.fromRGB(255, 190, 30)
local WHITE = Color3.new(1, 1, 1)
local FONT = Enum.Font.FredokaOne
local C = {} -- what the tests read

local function icon(name) return Icons and Icons.get(name) or "" end
local function corner(p, r) local c = Instance.new("UICorner") c.CornerRadius = UDim.new(0, r) c.Parent = p return c end
local function stroke(p, t, col) local s = Instance.new("UIStroke") s.Thickness = t s.Color = col or INK s.ApplyStrokeMode = Enum.ApplyStrokeMode.Border s.Parent = p return s end
local function label(parent, text, size, color)
	local l = Instance.new("TextLabel")
	l.BackgroundTransparency = 1 l.Font = FONT l.Text = text l.TextSize = size l.TextColor3 = color or INK
	l.TextXAlignment = Enum.TextXAlignment.Left
	l.Parent = parent
	return l
end
local function drop(parent, r, off)
	local d = Instance.new("Frame") d.Name = "Drop" d.BackgroundColor3 = INK d.BackgroundTransparency = 0.45
	d.Size = UDim2.fromScale(1, 1) d.Position = UDim2.fromOffset(0, off or 4) d.ZIndex = 0 d.Parent = parent corner(d, r)
end
local function sound(name, parent, vol)
	local s = Defs.Sounds and Defs.Sounds[name]
	if not s then return end
	local snd = Instance.new("Sound")
	snd.SoundId = s.id snd.Volume = (vol or 1) * (s.vol or 0.5) snd.PlaybackSpeed = s.speed or 1
	snd.Parent = parent or Workspace
	pcall(function() snd:Play() end)
	Debris:AddItem(snd, 3)
end
local function nameOf(id) local d = Defs.Items[id] return d and string.upper(d.tool) or string.upper(tostring(id)) end

-- ===================== screen GUI =====================
for _, g in ipairs(pg:GetChildren()) do if g.Name == "SOPItemsV2" then g:Destroy() end end
local gui = Instance.new("ScreenGui")
gui.Name = "SOPItemsV2"
gui.ResetOnSpawn = false
gui.IgnoreGuiInset = true
gui.DisplayOrder = 214
gui.Parent = pg
C.gui = gui

-- Stormbreak item info: the same hold/hover API, with one compact, inert info card above the fight controls.
local function glaze(frame, top, bottom)
	local g = Instance.new("UIGradient")
	g.Rotation = 90
	g.Color = ColorSequence.new(top, bottom)
	g.Parent = frame
end
local function plate(frame, radius)
	frame.BackgroundColor3 = WHITE
	frame.BorderSizePixel = 0
	frame.Active = false
	corner(frame, radius)
	stroke(frame, 2, Color3.fromRGB(20, 34, 51))
	glaze(frame, Color3.fromRGB(59, 87, 116), Color3.fromRGB(36, 56, 80))
end
local card = Instance.new("Frame")
card.Name = "Card"
card.AnchorPoint = Vector2.new(0.5, 1)
card.Size = UDim2.fromOffset(308, 58)
card.Visible = false card.ClipsDescendants = true card.Parent = gui
plate(card, 11)
Instance.new("UIScale").Parent = card -- the legacy mount's scale hook stays available
local tile = Instance.new("Frame")
tile.Name = "ArtTile" tile.Position = UDim2.fromOffset(8, 7) tile.Size = UDim2.fromOffset(44, 44)
tile.BackgroundColor3 = WHITE tile.BorderSizePixel = 0 tile.ZIndex = 2 tile.Active = false tile.Parent = card
corner(tile, 9) glaze(tile, Color3.fromRGB(67, 128, 180), Color3.fromRGB(39, 73, 121))
local stripe = stroke(tile, 1.5, Color3.fromRGB(117, 174, 211)) stripe.Name = "ItemAccent"
local cIcon = Instance.new("ImageLabel") cIcon.Name = "Icon" cIcon.BackgroundTransparency = 1 cIcon.Size = UDim2.fromOffset(42, 42)
cIcon.Position = UDim2.fromOffset(9, 8) cIcon.ZIndex = 3 cIcon.Active = false cIcon.Parent = card
local cMark = label(card, "", 15, WHITE) cMark.Name = "ArtFallback" cMark.Position = tile.Position cMark.Size = tile.Size
cMark.TextXAlignment = Enum.TextXAlignment.Center cMark.ZIndex = 3 cMark.Visible = false
local cName = label(card, "", 20, Color3.fromRGB(249, 252, 255)) cName.Name = "ItemName"
cName.Position = UDim2.fromOffset(62, 6) cName.Size = UDim2.new(1, -72, 0, 24) cName.ZIndex = 3
cName.TextScaled = true cName.TextTruncate = Enum.TextTruncate.AtEnd
local cap = Instance.new("UITextSizeConstraint") cap.MinTextSize = 12 cap.MaxTextSize = 20 cap.Parent = cName
local cVerb = label(card, "", 15, Color3.fromRGB(236, 243, 249)) cVerb.Name = "Verb"
cVerb.Position = UDim2.fromOffset(62, 30) cVerb.Size = UDim2.new(1, -72, 0, 19) cVerb.ZIndex = 3
cVerb.TextYAlignment = Enum.TextYAlignment.Top cVerb.TextWrapped = true cVerb.TextScaled = true
local verbCap = Instance.new("UITextSizeConstraint") verbCap.MinTextSize = 12 verbCap.MaxTextSize = 15 verbCap.Parent = cVerb
local function recoverCardArt()
	local loaded = cIcon.Image ~= "" and cIcon.IsLoaded == true
	cIcon.ImageTransparency = loaded and 0 or 1
	cMark.Visible = not loaded
end
local Counters = nil
pcall(function() Counters = require(RS:WaitForChild("ItemSystem"):WaitForChild("ItemCounters", 5)) end)
local okTS, TextService = pcall(function() return game:GetService("TextService") end)
if not okTS then TextService = nil end
local COUNTER_GOLD = Color3.fromRGB(255, 222, 160)
local COUNTER_LATE = Color3.fromRGB(176, 233, 240)
local rule = Instance.new("Frame") rule.Name = "InfoDivider" rule.Position = UDim2.fromOffset(8, 55)
rule.Size = UDim2.new(1, -16, 0, 1) rule.BackgroundColor3 = Color3.fromRGB(131, 165, 190)
rule.BackgroundTransparency = 0.4 rule.BorderSizePixel = 0 rule.ZIndex = 2 rule.Active = false rule.Visible = false rule.Parent = card
local cCounter = label(card, "", 14, COUNTER_GOLD) cCounter.Name = "Counter" cCounter.Position = UDim2.fromOffset(9, 58)
cCounter.Size = UDim2.new(1, -18, 0, 18) cCounter.ZIndex = 3 cCounter.TextWrapped = true
cCounter.TextYAlignment = Enum.TextYAlignment.Top cCounter.TextTruncate = Enum.TextTruncate.AtEnd cCounter.Visible = false
C.counter = cCounter
-- Read only mounted, visible neighbors; translate their bounds into this screen's own canvas.
local function hudRect(screenName, frameName, childName)
	local layer = pg:FindFirstChild(screenName)
	if not (layer and layer:IsA("ScreenGui") and layer.Enabled) then return end
	local frame = layer:FindFirstChild(frameName)
	if not (frame and frame:IsA("GuiObject") and frame.Visible) then return end
	local obj = childName and frame:FindFirstChild(childName) or frame
	if childName and obj == frame then return end
	if not (obj and obj:IsA("GuiObject") and obj.Visible) then return end
	local size = obj.AbsoluteSize
	if size.X <= 4 or size.Y <= 4 then return end
	local at = obj.AbsolutePosition - gui.AbsolutePosition
	return at.X, at.Y, at.X + size.X, at.Y + size.Y
end
local GuiService = game:GetService("GuiService")
local function horizontalSafe(view)
	local edgeL, edgeR = 8, view.X - 8
	pcall(function()
		local safe = GuiService:GetInsetArea(Enum.ScreenInsets.DeviceSafeInsets)
		local origin = gui.AbsolutePosition.X
		edgeL = math.max(edgeL, safe.Min.X - origin + 8)
		edgeR = math.min(edgeR, safe.Max.X - origin - 8)
	end)
	return edgeL, edgeR
end
local measuredLine, measuredWidth, measuredRows
local function sizeCard(line)
	local view = gui.AbsoluteSize
	local w = math.min(view.X >= 900 and 336 or 308, math.max(1, view.X - 24))
	local br = view.Y - math.clamp(math.floor(view.Y * 0.23), 79, 115)
	local left, right = (view.X - w) * 0.5, (view.X + w) * 0.5
	local x = view.X * 0.5
	local function avoid(layer, frame)
		local x0, y0, x1 = hudRect(layer, frame)
		if x0 and left < x1 + 6 and right > x0 - 6 and y0 >= view.Y * 0.5 then br = math.min(br, y0 - 8) end
	end
	avoid("BackpackHUD", "Hotbar")
	avoid("BackpackHUD", "NextItemTimer")
	local dx, dy, dr, db = hudRect("SOPDamagePercentHUD", "Panel")
	local worstH = line and line ~= "" and 97 or 58
	if dx and left < dr + 6 and right > dx - 6 and dy < br + 8 and db > br - worstH - 8 then
		if dy - 8 - worstH < view.Y * 0.29 then
			local edgeL, edgeR = horizontalSafe(view)
			local roomL, roomR = dx - edgeL - 8, edgeR - dr - 8
			if math.max(roomL, roomR) >= 206 then
				if roomL >= roomR then w = math.min(w, math.floor(roomL)) x = dx - 8 - w / 2
				else w = math.min(w, math.floor(roomR)) x = dr + 8 + w / 2 end
			else br = math.min(br, dy - 8) end
		else br = math.min(br, dy - 8) end
	end
	local lines = 0
	if line and line ~= "" then
		if line ~= measuredLine or w ~= measuredWidth then
			local tw = #line * 7.5
			if TextService then pcall(function() tw = TextService:GetTextSize(line, 14, FONT, Vector2.new(2000, 100)).X end) end
			measuredLine, measuredWidth, measuredRows = line, w, tw > w - 24 and 2 or 1
		end
		lines = measuredRows
	end
	local h = lines == 0 and 58 or (lines == 1 and 80 or 97)
	local size = UDim2.fromOffset(w, h) if card.Size ~= size then card.Size = size end
	local verbBox = w < 275 and UDim2.new(1, -72, 0, 31) or UDim2.new(1, -72, 0, 23)
	local verbAt = UDim2.fromOffset(62, w < 275 and 25 or 30)
	if cVerb.Size ~= verbBox then cVerb.Size = verbBox end
	if cVerb.Position ~= verbAt then cVerb.Position = verbAt end
	local tail = UDim2.new(1, -18, 0, 17 * lines) if cCounter.Size ~= tail then cCounter.Size = tail end
	local at = UDim2.new(0.5, x - view.X * 0.5, 0, math.floor(math.clamp(br, math.min(h + 12, view.Y), view.Y)))
	if card.Position ~= at then card.Position = at end
end
local chip = Instance.new("TextLabel") chip.Name = "Refill" chip.Font = FONT chip.Text = "+REFILL" chip.TextSize = 14 chip.TextColor3 = INK
chip.BackgroundColor3 = GOLD chip.AnchorPoint = Vector2.new(1, 0.5) chip.Position = UDim2.new(1, -6, 0, 0) chip.Size = UDim2.fromOffset(78, 24)
chip.ZIndex = 3 chip.Visible = false chip.Parent = card corner(chip, 12) stroke(chip, 2)
C.card = card
local cardTok = 0
-- v254 (the owner 5:21 PM Oct 14: "it shouldn't say a description and name of the item, it should only show that part if a
-- player hovers over it on pc or like a mobile player clicks and holds on it"): the card NEVER pops up on pickup or equip
-- any more. Getting an item just plays its little sound; the card is shown only while a mouse hovers a hotbar slot / the
-- ITEM button, or while a finger press-and-holds a hotbar slot (BackpackUI), through _G.SOPItemCard.show / hide.
local function fillCard(id, refill)
	local d = Defs.Items[id]
	if not d then return false end
	-- ovnB qa2: the item's own picture, the same one its hotbar slot shows (BackpackUI shares them; the items added since v597
	-- also carry def.icon); the action glyph only if neither is there
	local pic = nil
	pcall(function() local P = type(shared) == "table" and shared.SOPItemPics if type(P) == "table" and type(P[id]) == "string" and P[id] ~= "" then pic = P[id] end end)
	if not pic and type(d.icon) == "string" and string.match(d.icon, "^rbxassetid://%d+$") then pic = d.icon end
	cIcon.Image = pic or icon(d.action)
	cName.Text = nameOf(id)
	local mark = ""
	for word in cName.Text:gmatch("[%w]+") do
		mark ..= word:sub(1, 1)
		if #mark == 2 then break end
	end
	cMark.Text = mark ~= "" and mark or "?"
	recoverCardArt()
	cVerb.Text = (d.ui and d.ui.verb) or ""
	-- Nov 8: the counter line (what it beats / is good for); mint "water's high" while a late-round item is boosted
	local line, late = nil, false
	if Counters and Counters.lineFor then pcall(function() line, late = Counters.lineFor(id) end) end
	cCounter.Text = line or ""
	cCounter.TextColor3 = late and COUNTER_LATE or COUNTER_GOLD
	cCounter.Visible = line ~= nil and line ~= ""
	rule.Visible = cCounter.Visible
	sizeCard(line)
	-- v370 (the owner 10:13 AM Oct 20: "No rarity for the items. Only blessings have rarities."): the item's own colour, no rarity
	stripe.Color = d.color or Color3.fromRGB(117, 174, 211)
	chip.Visible = refill == true
	return true
end
C.lastPickup = nil
function C.showCard(id, refill) -- the server's "card" event (an item landed / was topped up): sound only, no card
	if not Defs.Items[id] then return end
	cardTok += 1
	C.lastPickup = { id = id, refill = refill == true, t = os.clock() }
	sound(refill and "PowerUp" or "Equip", nil, 0.8)
end
local peekOwner = nil
function C.peek(what, owner)
	local id = what
	if typeof(what) == "Instance" then
		local ok, v = pcall(function() return what:GetAttribute("ItemId") end)
		id = ok and v or nil
	end
	if not id or not fillCard(id, false) then return false end
	cardTok += 1
	peekOwner = owner or true
	card.Visible = true -- intentional peek only; no movement over the arena
	return true
end
function C.hidePeek(owner)
	if owner ~= nil and peekOwner ~= nil and peekOwner ~= true and owner ~= peekOwner then return end
	peekOwner = nil
	card.Visible = false
end
_G.SOPItemCard = { show = C.peek, hide = C.hidePeek, card = card }
player.CharacterAdded:Connect(function() C.hidePeek() end)

-- toast ("SHIELD used up")
local toast = Instance.new("Frame")
toast.Name = "Toast" toast.AnchorPoint = Vector2.new(0.5, 0.5) toast.Position = UDim2.fromScale(0.5, 0.3)
toast.Size = UDim2.fromOffset(250, 40) toast.BackgroundColor3 = WHITE toast.Visible = false toast.Parent = gui
corner(toast, 20) stroke(toast, 3) drop(toast, 20, 3)
local tIcon = Instance.new("ImageLabel") tIcon.Name = "Icon" tIcon.BackgroundTransparency = 1 tIcon.Size = UDim2.fromOffset(28, 28) tIcon.Position = UDim2.fromOffset(10, 6) tIcon.ZIndex = 2 tIcon.Parent = toast
local tText = label(toast, "", 18) tText.Name = "Text" tText.Position = UDim2.fromOffset(44, 0) tText.Size = UDim2.new(1, -52, 1, 0) tText.ZIndex = 2
C.toast = toast
local toastTok = 0
-- POLISH (the owner, playtest clip): no more white "BOOM BLASTER used up" box over the screen. C.showToast stays (tests and
-- other scripts call it) but it is silent now; the used-up moment is a small icon that pops up over the hotbar and fades.
function C.showToast(text, ic)
	toastTok += 1
	toast.Visible = false
	if player:GetAttribute("LowDetailMode") == true or player:GetAttribute("DisableVisualEffects") == true or player:GetAttribute("ReducedMotion") == true then return end
	local pop = Instance.new("ImageLabel")
	pop.Name = "UsedUpPop"
	pop.BackgroundTransparency = 1
	pop.AnchorPoint = Vector2.new(0.5, 0.5)
	pop.Position = UDim2.new(0.5, 0, 1, -118)
	pop.Size = UDim2.fromOffset(46, 46)
	pop.Image = icon(ic or "fx_burst")
	pop.ZIndex = 5
	pop.Parent = gui
	pcall(function()
		TweenService:Create(pop, TweenInfo.new(0.16, Enum.EasingStyle.Back, Enum.EasingDirection.Out), { Size = UDim2.fromOffset(62, 62) }):Play()
		task.delay(0.16, function()
			if not pop.Parent then return end
			TweenService:Create(pop, TweenInfo.new(0.38, Enum.EasingStyle.Quad, Enum.EasingDirection.In), {
				Size = UDim2.fromOffset(0, 0), Position = UDim2.new(0.5, 0, 1, -150), ImageTransparency = 1,
			}):Play()
		end)
	end)
	game:GetService("Debris"):AddItem(pop, 0.7)
end

-- AMMO BAR (v286, ammo lab; was round gold "charge pips"). One chunky white box with a black outline, docked just above
-- the hotbar (it follows the hotbar's DeviceScale on phones, never below 0.82), BackpackUI's NEXT ITEM pill docks above it:
--   [ 3 /5 ][■■■□□]  big number + small max, one segment per shot in the item's own rev3 colour (SOPAmmoCore.Colors)
--   * a shot: the spent segment flashes white and snaps out, the number punches (no rebuild, so nothing jumps)
--   * the last shot: the number goes red, the last segment pulses, a "LAST" tag + one soft tick
--   * empty (0 left, the item is about to break): every socket empty, red "0" + "EMPTY" tag, a shake + a dry double click
--   * a refill: segments fill back left to right with a pop
-- Low Detail / Visual Effects Off / Reduced Motion: no shake, punch, pulse or stagger (the states still show).
-- Presentation only: it reads the Tool's "Uses" / "MaxUses" (set by the server) and changes nothing.
-- Kept for the tests and anything else that reads it: gui.Pips (the bar), its Frame children Pip1..PipN with the
-- "Filled" attribute, C.setPips(left, max[, id]), C.pips.
local Ammo = nil -- ReplicatedStorage.SOPAmmoCore (the shared rules + colours), loaded below; until then a minimal fallback
local AmmoFallback = {
	Config = { INK = INK, WHITE = WHITE, SOCKET = Color3.fromRGB(226, 229, 236), LOW = Color3.fromRGB(242, 66, 60), FALLBACK = GOLD,
		H = 36, Pad = 7, CountW = 30, MaxW = 22, Gap = 4, SegMax = 22, SegMin = 7, SegH = 16, SegRun = 132, DockGap = 8,
		MinScale = 0.82, MaxScale = 1.25, Fallback = { 0.5, -122 }, PulseHz = 2.2 },
	colorFor = function(id, def) return (def and typeof(def.color) == "Color3") and def.color or GOLD end,
	state = function(l, m) if type(m) ~= "number" or m <= 0 or type(l) ~= "number" then return "hidden" end if l <= 0 then return "empty" end
		if l == 1 and m >= 2 then return "low" end return l >= m and "full" or "ok" end,
	shake = function(t) if t < 0 or t >= 0.32 then return 0 end return math.sin(t * 60) * 7 * (1 - t / 0.32) end,
	pulse = function(t) return 0.5 + 0.5 * math.sin(t * 2.2 * 2 * math.pi) end,
	tagFor = function(s) return (s == "empty" and "EMPTY") or (s == "low" and "LAST") or nil end,
	countColor = function(s) return (s == "empty" or s == "low") and Color3.fromRGB(242, 66, 60) or INK end,
	scaleFor = function(d) return math.clamp(type(d) == "number" and d or 1, 0.82, 1.25) end,
	dockBottom = function(top, s) return top - 8 * (s or 1) end,
}
function AmmoFallback.layout(max)
	local K = AmmoFallback.Config
	max = math.max(1, math.floor(max or 1))
	local seg = math.clamp(math.floor((K.SegRun - K.Gap * (max - 1)) / max), K.SegMin, K.SegMax)
	local x0 = K.Pad + K.CountW + K.MaxW + 6
	local xs = {} for i = 1, max do xs[i] = x0 + (i - 1) * (seg + K.Gap) end
	return { seg = seg, segH = K.SegH, xs = xs, w = x0 + max * seg + (max - 1) * K.Gap + K.Pad + 2, h = K.H, countX = K.Pad, maxX = K.Pad + K.CountW }
end
local function A() return Ammo or AmmoFallback end
do
	local m = RS:FindFirstChild("SOPAmmoCore")
	if m then local ok, v = pcall(require, m) if ok then Ammo = v end end
	if not Ammo then task.spawn(function()
		local mm = RS:WaitForChild("SOPAmmoCore", 20)
		if mm then local ok, v = pcall(require, mm) if ok then Ammo = v end end
	end) end
end
local function calmFx()
	return player:GetAttribute("LowDetailMode") == true or player:GetAttribute("DisableVisualEffects") == true
		or player:GetAttribute("ReducedMotion") == true
end
local function soundAt(name, vol, speed)
	local s = Defs.Sounds and Defs.Sounds[name]
	if not s then return end
	local snd = Instance.new("Sound")
	snd.SoundId = s.id snd.Volume = (vol or 1) * (s.vol or 0.5) snd.PlaybackSpeed = speed or s.speed or 1
	snd.Parent = gui -- (a 2D UI sound: only you hear it)
	pcall(function() snd:Play() end)
	Debris:AddItem(snd, 2)
end

local pips = Instance.new("Frame")
pips.Name = "Pips" pips.AnchorPoint = Vector2.new(0.5, 1) pips.Position = UDim2.new(0.5, 0, 1, -122)
pips.Size = UDim2.fromOffset(96, 36) pips.BackgroundColor3 = WHITE pips.BorderSizePixel = 0 pips.Visible = false
pips.ZIndex = 5 pips.Parent = gui
corner(pips, 7)
local pipStroke = stroke(pips, 3)
pipStroke.LineJoinMode = Enum.LineJoinMode.Miter
local pipScale = Instance.new("UIScale") pipScale.Name = "DeviceScale" pipScale.Scale = 1 pipScale.Parent = pips
local pipDrop = Instance.new("ImageLabel") -- the hard drop (an ImageLabel, so the bar's Frame children stay its segments)
pipDrop.Name = "Drop" pipDrop.BackgroundColor3 = INK pipDrop.BackgroundTransparency = 0.5 pipDrop.Image = "" pipDrop.BorderSizePixel = 0
pipDrop.Size = UDim2.fromScale(1, 1) pipDrop.Position = UDim2.fromOffset(0, 4) pipDrop.ZIndex = 4 pipDrop.Parent = pips corner(pipDrop, 7)
local countLbl = Instance.new("TextLabel")
countLbl.Name = "Count" countLbl.BackgroundTransparency = 1 countLbl.Font = FONT countLbl.TextSize = 26 countLbl.TextColor3 = INK
countLbl.TextXAlignment = Enum.TextXAlignment.Right countLbl.Text = "0" countLbl.ZIndex = 7 countLbl.Parent = pips
countLbl.Size = UDim2.new(0, 30, 1, 0) countLbl.Position = UDim2.fromOffset(7, 0)
local countPop = Instance.new("UIScale") countPop.Name = "Pop" countPop.Scale = 1 countPop.Parent = countLbl
local maxLbl = Instance.new("TextLabel")
maxLbl.Name = "Max" maxLbl.BackgroundTransparency = 1 maxLbl.Font = FONT maxLbl.TextSize = 15 maxLbl.TextColor3 = Color3.fromRGB(120, 124, 138)
maxLbl.TextXAlignment = Enum.TextXAlignment.Left maxLbl.Text = "/0" maxLbl.ZIndex = 7 maxLbl.Parent = pips
maxLbl.Size = UDim2.new(0, 22, 0, 16) maxLbl.Position = UDim2.new(0, 38, 0.5, -3)
local tagLbl = Instance.new("TextLabel") -- "LAST" / "EMPTY", sits on the bar's top-right corner
tagLbl.Name = "Tag" tagLbl.AnchorPoint = Vector2.new(1, 0.5) tagLbl.Position = UDim2.new(1, 6, 0, -1) tagLbl.Size = UDim2.fromOffset(52, 18)
tagLbl.BackgroundColor3 = WHITE tagLbl.Font = FONT tagLbl.TextSize = 13 tagLbl.TextColor3 = Color3.fromRGB(242, 66, 60) tagLbl.Text = ""
tagLbl.Visible = false tagLbl.ZIndex = 9 tagLbl.Parent = pips corner(tagLbl, 5)
local tagStroke = stroke(tagLbl, 2.5, Color3.fromRGB(242, 66, 60))
C.pips = pips
-- v306 (the owner, Oct 17: "too much layers of the ammo and next item ... the ammo thing needs to be less visible and take up
-- less space ... like Bedwars, x19"): the separate ammo / cooldown bar over the hotbar is OFF. The count is the "x19" in the
-- hotbar slot's corner (BackpackUI) and melee cooldown is the slot's own sweep. The bar's bookkeeping, LOW / EMPTY sounds and
-- events still run; only its frame stays hidden.
local SHOW_AMMO_BAR = false
C.SHOW_AMMO_BAR = SHOW_AMMO_BAR
C.ammo = { left = nil, max = nil, id = nil, state = "hidden", shakeAt = -10, lowAt = -10, cue = nil } -- (what the tests read)
local segs = {} -- [i] = { frame, fill }
local ammoPeak = setmetatable({}, { __mode = "k" }) -- [tool] = the biggest max this tool has shown
local function buildSegs(max, id, def)
	for _, c in ipairs(pips:GetChildren()) do if c:IsA("Frame") then c:Destroy() end end
	table.clear(segs)
	local L = A().layout(max)
	local col = A().colorFor(id, def)
	pips.Size = UDim2.fromOffset(L.w, L.h)
	for i = 1, max do
		local f = Instance.new("Frame") f.Name = "Pip" .. i
		f.AnchorPoint = Vector2.new(0, 0.5) f.Position = UDim2.new(0, L.xs[i], 0.5, 0) f.Size = UDim2.fromOffset(L.seg, L.segH)
		f.BackgroundColor3 = A().Config.SOCKET f.BorderSizePixel = 0 f.ZIndex = 6
		f:SetAttribute("Filled", false)
		corner(f, 3)
		local st = stroke(f, 2) st.LineJoinMode = Enum.LineJoinMode.Miter
		local fill = Instance.new("Frame") fill.Name = "Fill" fill.AnchorPoint = Vector2.new(0, 0.5) fill.Position = UDim2.fromScale(0, 0.5)
		fill.Size = UDim2.fromScale(0, 1) fill.BackgroundColor3 = col fill.BorderSizePixel = 0 fill.ZIndex = 7 fill.Parent = f corner(fill, 2)
		local bevel = Instance.new("Frame") bevel.Name = "Bevel" -- the lit top edge (hard, chunky look)
		bevel.Size = UDim2.new(1, 0, 0.36, 0) bevel.BackgroundColor3 = WHITE bevel.BackgroundTransparency = 0.55 bevel.BorderSizePixel = 0
		bevel.ZIndex = 8 bevel.Parent = fill corner(bevel, 2)
		f.Parent = pips
		segs[i] = { frame = f, fill = fill, col = col }
	end
	countLbl.Size = UDim2.new(0, L.maxX - L.countX, 1, 0) countLbl.Position = UDim2.fromOffset(L.countX, 0)
end
local function tween(obj, t, props, style)
	if calmFx() then for k, v in pairs(props) do obj[k] = v end return end
	pcall(function() TweenService:Create(obj, TweenInfo.new(t, style or Enum.EasingStyle.Quad, Enum.EasingDirection.Out), props):Play() end)
end
local function paintSeg(i, on, how, delay)
	local s = segs[i]
	if not s then return end
	s.frame:SetAttribute("Filled", on)
	local function go()
		if on then
			s.fill.BackgroundColor3 = s.col
			if how == "refill" then s.fill.Size = UDim2.fromScale(0, 1) tween(s.fill, 0.16, { Size = UDim2.fromScale(1, 1) }, Enum.EasingStyle.Back)
			else s.fill.Size = UDim2.fromScale(1, 1) end
		else
			if how == "spend" and not calmFx() then
				s.fill.BackgroundColor3 = WHITE -- the spent shot flashes white, then snaps out
				tween(s.fill, 0.14, { Size = UDim2.fromScale(0, 1) })
			else s.fill.Size = UDim2.fromScale(0, 1) end
		end
	end
	if delay and delay > 0 and not calmFx() then task.delay(delay, function() if segs[i] == s then go() end end) else go() end
end
local function punch()
	if calmFx() then countPop.Scale = 1 return end
	countPop.Scale = 1.3
	tween(countPop, 0.18, { Scale = 1 }, Enum.EasingStyle.Back)
end
local function setState(st)
	local a = C.ammo
	a.state = st
	countLbl.TextColor3 = A().countColor(st)
	local tag = A().tagFor(st)
	tagLbl.Visible = tag ~= nil
	tagLbl.Text = tag or ""
	if st == "empty" then
		tagLbl.BackgroundColor3 = Color3.fromRGB(242, 66, 60) tagLbl.TextColor3 = WHITE tagStroke.Color = INK
		pipStroke.Color = Color3.fromRGB(242, 66, 60)
	else
		tagLbl.BackgroundColor3 = WHITE tagLbl.TextColor3 = Color3.fromRGB(242, 66, 60) tagStroke.Color = Color3.fromRGB(242, 66, 60)
		pipStroke.Color = INK
	end
end
local cdParts = nil -- { bar, fill, pop, ready }  (v498, Oct-24 C1: declared before C.setPips, which resets it; was declared below it, so the reset made a stray global)
function C.setPips(left, max, id)
	local a = C.ammo
	if a.mode == "cooldown" then a.mode, a.id, a.cdFrac = "ammo", nil, nil cdParts = nil end -- v286: leaving the cooldown bar rebuilds the segments
	if not max or max <= 0 then
		pips.Visible = false
		a.barOn = false
		a.left, a.max, a.id, a.state = nil, nil, nil, "hidden"
		return
	end
	left = math.clamp(math.floor(left or 0), 0, max)
	local def = id and Defs.Items[id]
	local fresh = (a.id ~= id) or (a.max ~= max) or not a.barOn -- v306: the frame stays hidden, so remember "built" separately
	local prev = a.left
	if fresh then
		buildSegs(max, id, def)
		for i = 1, max do paintSeg(i, i <= left, nil) end
		prev = nil
	else
		local dir = (prev ~= nil and prev ~= left) and (left < prev and "down" or "up") or nil
		if dir == "down" then
			for i = left + 1, prev do paintSeg(i, false, "spend") end
			punch()
		elseif dir == "up" then
			local n = 0
			for i = prev + 1, left do paintSeg(i, true, "refill", n * 0.05) n += 1 end
			punch()
			a.cue = "refill"
		end
	end
	a.left, a.max, a.id = left, max, id
	countLbl.Text = tostring(left)
	maxLbl.Text = "/" .. tostring(max)
	local old = a.state
	local st = A().state(left, max)
	setState(st)
	a.barOn = true
	pips.Visible = SHOW_AMMO_BAR -- v306: off
	if st ~= old and prev ~= nil then
		if st == "empty" then
			a.shakeAt = os.clock() a.cue = "empty"
			soundAt("HitMarker", 1.6, 0.5)
			task.delay(0.09, function() if C.ammo.state == "empty" then soundAt("HitMarker", 1.4, 0.42) end end)
		elseif st == "low" then
			a.lowAt = os.clock() a.cue = "low"
			soundAt("HitMarker", 1.1, 0.8)
		end
	elseif st == "low" and fresh then a.lowAt = os.clock() end
end
-- v286 MELEE RULE (the owner 4:05 PM Oct 15: "some melee stuff should just have a cooldown not ammo ... unless it's a crazy
-- melee"): a swing weapon with NO ammo (ItemDefs uses = 0: Sword, Wind Sword, Cyclone Machete, Spring Glove) shows the same
-- white box with a drawn infinity mark (two chunky rings, so it never depends on a font glyph) and ONE long bar in the
-- item's colour that drains on a swing and refills over the item's cooldown (the server's ItemCooldown event, the same one
-- the hotbar slot's sweep uses). Never a number, never LAST / EMPTY. Meter items (Shield, Phoenix, Gust Fan) keep their pill.
local CD_RUN, CD_INF = 96, 34
local function cooldownOnly(d) return type(d) == "table" and (d.uses or 0) <= 0 and (d.kind == "melee" or d.kind == "lab") end
C.cooldownOnly = cooldownOnly
local cdOf = {} -- [itemId] = { t0 = os.clock(), dur = s }
C.cdOf = cdOf
task.spawn(function()
	pcall(function()
		local ev = RS:FindFirstChild("ItemCooldown") or RS:WaitForChild("ItemCooldown", 10)
		if ev and ev:IsA("RemoteEvent") then
			ev.OnClientEvent:Connect(function(id, dur, deadline)
    if type(id)=="string" then
     local start=os.clock()
     local d=Defs.Items and Defs.Items[id]
     if d and d.roster20 and type(dur)=="number" and dur>=0 and dur<1e12 and type(deadline)=="number" and deadline==deadline and math.abs(deadline)<1e12 then
      local remaining=math.clamp(deadline-Workspace:GetServerTimeNow(),0,dur)
      start=start-(dur-remaining)
     end
     cdOf[id]={t0=start,dur=tonumber(dur)or 0}
    end
			end)
		end
	end)
end)
cdParts = nil -- (v498: declared above C.setPips)
function C.setCooldownBar(id)
	local a = C.ammo
	for _, c in ipairs(pips:GetChildren()) do if c:IsA("Frame") then c:Destroy() end end
	table.clear(segs)
	local K = A().Config
	local def = Defs.Items[id]
	local col = A().colorFor(id, def)
	local pad, segH = K.Pad or 7, K.SegH or 16
	local x0 = pad + CD_INF + 6
	pips.Size = UDim2.fromOffset(x0 + CD_RUN + pad + 2, K.H or 36)
	local inf = Instance.new("Frame") inf.Name = "Infinity" inf.BackgroundTransparency = 1 inf.AnchorPoint = Vector2.new(0, 0.5)
	inf.Position = UDim2.new(0, pad, 0.5, 0) inf.Size = UDim2.fromOffset(CD_INF, 18) inf.ZIndex = 7 inf.Parent = pips
	for i = 0, 1 do
		local r = Instance.new("Frame") r.Name = "Ring" .. (i + 1) r.BackgroundTransparency = 1 r.BorderSizePixel = 0
		r.Position = UDim2.fromOffset(i * 15, 1) r.Size = UDim2.fromOffset(18, 16) r.ZIndex = 7 r.Parent = inf
		corner(r, 8) stroke(r, 3.5)
	end
	local pop = Instance.new("UIScale") pop.Name = "Pop" pop.Scale = 1 pop.Parent = inf
	local bar = Instance.new("Frame") bar.Name = "CooldownBar" bar.AnchorPoint = Vector2.new(0, 0.5) bar.Position = UDim2.new(0, x0, 0.5, 0)
	bar.Size = UDim2.fromOffset(CD_RUN, segH) bar.BackgroundColor3 = K.SOCKET bar.BorderSizePixel = 0 bar.ZIndex = 6 bar.Parent = pips
	corner(bar, 3)
	local bs = stroke(bar, 2) bs.LineJoinMode = Enum.LineJoinMode.Miter
	local fill = Instance.new("Frame") fill.Name = "Fill" fill.AnchorPoint = Vector2.new(0, 0.5) fill.Position = UDim2.fromScale(0, 0.5)
	fill.Size = UDim2.fromScale(1, 1) fill.BackgroundColor3 = col fill.BorderSizePixel = 0 fill.ZIndex = 7 fill.Parent = bar corner(fill, 2)
	local bevel = Instance.new("Frame") bevel.Name = "Bevel"
	bevel.Size = UDim2.new(1, 0, 0.36, 0) bevel.BackgroundColor3 = WHITE bevel.BackgroundTransparency = 0.55 bevel.BorderSizePixel = 0
	bevel.ZIndex = 8 bevel.Parent = fill corner(bevel, 2)
	cdParts = { bar = bar, fill = fill, pop = pop, ready = true }
	countLbl.Text = "" maxLbl.Text = ""
	tagLbl.Visible = false tagLbl.Text = ""
	pipStroke.Color = INK
	a.left, a.max, a.id, a.mode, a.state, a.cdFrac = nil, nil, id, "cooldown", "ready", 1
	a.barOn = true
	pips.Visible = SHOW_AMMO_BAR -- v306: off
end
local function cooldownFrame(a)
	if a.mode ~= "cooldown" or not cdParts then return end
	local c = cdOf[a.id or ""]
	local f = 1
	if c and c.dur > 0 then f = math.clamp((os.clock() - c.t0) / c.dur, 0, 1) end
	a.cdFrac = f
	cdParts.fill.Size = UDim2.fromScale(f, 1)
	local ready = f >= 1
	if ready ~= cdParts.ready then
		cdParts.ready = ready
		a.state = ready and "ready" or "cooldown"
		cdParts.fill.BackgroundTransparency = ready and 0 or 0.3
		if ready then
			a.cue = "ready"
			if not calmFx() then cdParts.pop.Scale = 1.25 tween(cdParts.pop, 0.18, { Scale = 1 }, Enum.EasingStyle.Back) end
		end
	end
end
-- every frame: dock above the hotbar (and follow its device scale), the low pulse and the empty shake
local function ammoFrame()
	if not pips.Visible then return end
	local a = C.ammo
	local K = A().Config
	local placed = false
	local bp = pg:FindFirstChild("BackpackHUD")
	local hot = bp and bp:FindFirstChild("Hotbar")
	if hot and hot.Visible then
		local ok, hp, hs = pcall(function() return hot.AbsolutePosition, hot.AbsoluteSize end)
		if ok and typeof(hp) == "Vector2" and typeof(hs) == "Vector2" and hs.Y > 0 then
			local sc = hot:FindFirstChild("DeviceScale")
			local s = A().scaleFor(sc and sc:IsA("UIScale") and sc.Scale or 1)
			pipScale.Scale = s
			local gp = gui.AbsolutePosition or Vector2.zero
			local gs = gui.AbsoluteSize or Vector2.zero
			local cx = (gs.X > 0) and (gs.X * 0.5) or (hp.X + hs.X * 0.5 - gp.X)
			local w, h = pips.Size.X.Offset * s, pips.Size.Y.Offset * s
			local bottom = A().dockBottom(hp.Y, s)
			-- glide above whatever else lives in the hotbar's centre column (the inventory arrow, the kit water / air meter)
			local blockers = { bp:FindFirstChild("Toggle") }
			local ka = pg:FindFirstChild("KitAbilityUI")
			if ka and ka.Enabled ~= false then
				for _, n in ipairs({ "WaterMeter", "AirMeter" }) do local m = ka:FindFirstChild(n) if m then table.insert(blockers, m) end end
			end
			local acx = gp.X + cx
			for _ = 1, 4 do
				local moved = false
				for _, b in ipairs(blockers) do
					local okb, p2, s2 = pcall(function() return b.AbsolutePosition, b.AbsoluteSize end)
					if okb and b.Visible and typeof(p2) == "Vector2" and typeof(s2) == "Vector2" and s2.Y > 0
						and p2.X < acx + w * 0.5 + 4 and p2.X + s2.X > acx - w * 0.5 - 4 and p2.Y < bottom and p2.Y + s2.Y > bottom - h then
						bottom = p2.Y - K.DockGap * s * 0.75
						moved = true
					end
				end
				if not moved then break end
			end
			bottom -= gp.Y
			local dx = calmFx() and 0 or A().shake(os.clock() - a.shakeAt)
			pips.Position = UDim2.fromOffset(math.floor(cx + dx + 0.5), math.floor(bottom + 0.5))
			placed = true
		end
	end
	if not placed then
		local dx = calmFx() and 0 or A().shake(os.clock() - a.shakeAt)
		pips.Position = UDim2.new(K.Fallback[1], math.floor(dx + 0.5), 1, K.Fallback[2])
	end
	-- the last shot pulses (its fill breathes between its colour and white)
	if a.state == "low" and segs[1] and segs[1].frame:GetAttribute("Filled") then
		local p = calmFx() and 1 or A().pulse(os.clock() - a.lowAt)
		segs[1].fill.BackgroundTransparency = 0.55 * (1 - p)
		tagLbl.Rotation = calmFx() and 0 or (p - 0.5) * 6
	else
		if segs[1] then segs[1].fill.BackgroundTransparency = 0 end
		tagLbl.Rotation = 0
	end
	cooldownFrame(a) -- v286: the cooldown-only weapons' refilling bar
end
C.ammoFrame = ammoFrame

-- The existing speed boost only: a quiet status tag, not another pickup announcement.
local buff = Instance.new("Frame")
buff.Name = "Buff" buff.AnchorPoint = Vector2.new(0.5, 0)
buff.Size = UDim2.fromOffset(111, 32) buff.Visible = false buff.Parent = gui
plate(buff, 9)
local bIcon = Instance.new("ImageLabel") bIcon.Name = "Icon" bIcon.BackgroundTransparency = 1 bIcon.Size = UDim2.fromOffset(19, 19)
bIcon.Position = UDim2.fromOffset(6, 3) bIcon.ZIndex = 3 bIcon.Parent = buff bIcon.Image = icon("act_drink")
local bText = label(buff, "TURBO", 13, Color3.fromRGB(212, 243, 242)) bText.Name = "Text"
bText.Position = UDim2.fromOffset(27, 2) bText.Size = UDim2.fromOffset(47, 20) bText.ZIndex = 3
local clock = label(buff, "", 16, WHITE) clock.Name = "Seconds" clock.Position = UDim2.fromOffset(75, 2)
clock.Size = UDim2.fromOffset(30, 20) clock.TextXAlignment = Enum.TextXAlignment.Right clock.ZIndex = 3
local track = Instance.new("Frame") track.Name = "Track" track.BackgroundColor3 = Color3.fromRGB(20, 41, 59)
track.Position = UDim2.fromOffset(7, 24) track.Size = UDim2.new(1, -14, 0, 4) track.BorderSizePixel = 0 track.ZIndex = 2 track.Parent = buff
corner(track, 3)
local bBar = Instance.new("Frame") bBar.Name = "Bar" bBar.BackgroundColor3 = Color3.fromRGB(108, 224, 212)
bBar.Size = UDim2.fromScale(1, 1) bBar.BorderSizePixel = 0 bBar.ZIndex = 3 bBar.Parent = track corner(bBar, 3)
C.buff = buff
local buffUntil, buffDur = 0, 8
local function placeBuff()
	local view = gui.AbsoluteSize
	local y = view.Y < 360 and 58 or 69
	local function below(frame, child)
		local x0, y0, x1, y1 = hudRect("RoundUI", frame, child)
		if x0 and x0 < view.X * 0.5 + 62 and x1 > view.X * 0.5 - 62 and y0 < y + 38 and y1 > y - 6 and y1 < view.Y * 0.47 then
			y = math.max(y, y1 + 7)
		end
	end
	below("MatchStatusContainer", "TimerCard")
	below("MatchStatusContainer", "AliveCard")
	below("IntermissionBar")
	local offset = 0
	if card.Visible then
		local ca, cs = card.AbsolutePosition - gui.AbsolutePosition, card.AbsoluteSize
		if ca.Y < y + 38 and ca.Y + cs.Y > y - 6 then
			local edgeL, edgeR = horizontalSafe(view)
			local bw = buff.Size.X.Offset
			local left = math.floor(ca.X - 6 - bw)
			local right = math.ceil(ca.X + cs.X + 6)
			if right + bw <= edgeR then offset = right + bw / 2 - view.X / 2
			elseif left >= edgeL then offset = left + bw / 2 - view.X / 2 end
		end
	end
	local pos = UDim2.new(0.5, offset, 0, math.ceil(y))
	if buff.Position ~= pos then buff.Position = pos end
end
local function updateBuff(now)
	local left = buffUntil - now
	if left <= 0 then buff.Visible = false return end
	local seconds = ("%ds"):format(math.ceil(left))
	if clock.Text ~= seconds then clock.Text = seconds end
	local size = UDim2.fromScale(math.clamp(left / buffDur, 0, 1), 1)
	if bBar.Size ~= size then bBar.Size = size end
end
-- v268 (bug sweep): a new life starts clean. The Turbo chip kept counting down after you were knocked off (the new body
-- has no buff), and a Gust Fan that was blowing when you died left C.coneOn stuck on: the server's "gustEnd" names the
-- old body, which is no longer player.Character, so the next fan you held showed its cone while it was not blowing.
player.CharacterAdded:Connect(function()
	C.coneOn = false
	buffUntil = 0
	buff.Visible = false
end)

-- ===================== world effects =====================
local function burst(pos, color, n, speed)
	for i = 1, n do
		local p = Instance.new("Part")
		p.Name = "SOPShard" p.Size = Vector3.new(0.28, 0.28, 0.28) p.Color = color p.Material = Enum.Material.SmoothPlastic
		p.CanCollide = false p.CanQuery = false p.CanTouch = false p.Anchored = false
		p.CFrame = CFrame.new(pos)
		local a = (i / n) * math.pi * 2
		p.AssemblyLinearVelocity = Vector3.new(math.cos(a) * speed, speed * 0.9, math.sin(a) * speed)
		p.Parent = Workspace
		Debris:AddItem(p, 0.8)
	end
end
local function poof(pos, color, size)
	local s = Instance.new("Part")
	s.Name = "SOPPoof" s.Shape = Enum.PartType.Ball s.Anchored = true s.CanCollide = false s.CanQuery = false s.CanTouch = false
	s.Material = Enum.Material.Neon s.Color = color or WHITE s.Size = Vector3.new(0.6, 0.6, 0.6) s.CFrame = CFrame.new(pos) s.Transparency = 0.2
	s.Parent = Workspace
	pcall(function() TweenService:Create(s, TweenInfo.new(0.35), { Size = Vector3.new(size, size, size), Transparency = 1 }):Play() end)
	Debris:AddItem(s, 0.4)
	return s
end
local function ring(pos, radius, color, dur)
	local r = Instance.new("Part")
	r.Name = "SOPRing" r.Shape = Enum.PartType.Cylinder r.Anchored = true r.CanCollide = false r.CanQuery = false r.CanTouch = false
	r.Material = Enum.Material.Neon r.Color = color or WHITE r.Transparency = 0.45
	r.Size = Vector3.new(0.12, radius * 2, radius * 2)
	r.CFrame = CFrame.new(pos) * CFrame.Angles(0, 0, math.pi / 2)
	r.Parent = Workspace
	Debris:AddItem(r, dur or 0.5)
	return r
end
C.hitWords = false -- v329 (the owner: "I don't like the text whenever you hit someone with an item"): floating hit words are off; the hit, its sounds and its non-text effects stay
local function pop(adornee, text, color)
	if not C.hitWords then return end -- v329
	if not adornee then return end
	local bb = Instance.new("BillboardGui")
	bb.Name = "SOPPop" bb.Size = UDim2.fromOffset(120, 40) bb.StudsOffset = Vector3.new(0, 2.5, 0) bb.AlwaysOnTop = true bb.Adornee = adornee
	local l = Instance.new("TextLabel") l.BackgroundTransparency = 1 l.Size = UDim2.fromScale(1, 1) l.Font = FONT l.TextScaled = true
	l.Text = text l.TextColor3 = color or WHITE l.TextStrokeColor3 = INK l.TextStrokeTransparency = 0 l.Parent = bb
	bb.Parent = adornee
	Debris:AddItem(bb, 0.6)
	return bb
end
C.burst, C.poof, C.ring, C.pop = burst, poof, ring, pop

local function handleOf(tool) local h = tool and tool:FindFirstChild("Handle") return (h and h:IsA("BasePart")) and h or nil end

-- the used-up moment: the model breaks in the hand, then a toast for its owner
function C.usedUp(id, model, pos, why)
	local d = Defs.Items[id]
	local color = d and d.color or WHITE
	local tool = nil
	if model then for _, t in ipairs(model:GetChildren()) do if t:IsA("Tool") and t:GetAttribute("ItemId") == id then tool = t end end end
	local h = handleOf(tool)
	local at = (h and h.Position) or (typeof(pos) == "Vector3" and pos) or Vector3.zero
	if tool then
		for _, p in ipairs(tool:GetDescendants()) do
			if p:IsA("BasePart") and p.Name ~= "Handle" then
				pcall(function() TweenService:Create(p, TweenInfo.new(0.35), { LocalTransparencyModifier = 1 }):Play() end)
			end
		end
	end
	burst(at, color, 8, 14)
	poof(at, (id == "PhoenixFeather" or id == "Fireball") and Color3.fromRGB(255, 154, 46) or WHITE, 3.2)
	sound("Pow", h, 0.5)
	if model and model == player.Character then
		C.showToast(nameOf(id) .. " used up", d and d.action)
	end
end

-- ===================== events =====================
if ev then ev.OnClientEvent:Connect(function(kind, a, b, c, dd)
	if kind == "card" then C.showCard(a, b)
	elseif kind == "usedUp" then C.usedUp(a, b, c, dd)
	elseif kind == "flap" then
		local r = a and a:FindFirstChild("HumanoidRootPart")
		if r then burst(r.Position - Vector3.new(0, 0.5, 0), Color3.fromRGB(255, 154, 46), 10, 10) poof(r.Position, Color3.fromRGB(255, 200, 90), 4) sound("Flap", r, 0.9) end
	elseif kind == "glide" then
		local r = a and a:FindFirstChild("HumanoidRootPart")
		if r then
			local e = r:FindFirstChild("SOPEmbers")
			if b and not e then
				e = Instance.new("ParticleEmitter") e.Name = "SOPEmbers" e.Rate = 40
				e.Color = ColorSequence.new(Color3.fromRGB(255, 154, 46), Color3.fromRGB(255, 220, 120))
				e.Lifetime = NumberRange.new(0.4, 0.8) e.Speed = NumberRange.new(1, 3) e.LightEmission = 0.8
				e.Size = NumberSequence.new(0.35, 0) e.Parent = r
			elseif not b and e then e:Destroy() end
		end
	end
end) end

local mySlamRing = nil
if fx then fx.OnClientEvent:Connect(function(kind, a, b, c, d)
	if kind == "swing" then -- a = id, b = char: the Slam Hammer's reach shows during its wind-up
		local def = Defs.Items[a]
		local r = b and b:FindFirstChild("HumanoidRootPart")
		if def and def.slam and r then
			ring(r.Position - Vector3.new(0, 2.8, 0), def.range, WHITE, def.windup or 0.45)
			sound("Whoosh", r, 0.6)
		end
	elseif kind == "energy" then -- a = char, b = duration (Turbo Soda)
		if a == player.Character then
			local now = os.clock()
			buffDur = b or 8 buffUntil = now + buffDur
			placeBuff()
			buff.Visible = buffDur > 0
			if buff.Visible then updateBuff(now) end
		end
	elseif kind == "gust" then
		if b == player.Character then C.coneOn = true end
	elseif kind == "gustEnd" then
		if b == player.Character then C.coneOn = false end
	elseif kind == "miss" then -- a = id (the engine only sends its owner a text note): a miss still SHOWS and SOUNDS
		C.missFx(a)
	end
end) end

-- a miss: target items fire a short fizzling beam along the aim; anything else puffs grey at the hand
function C.missFx(id)
	local d = Defs.Items[id]
	local ch = player.Character
	local root = ch and ch:FindFirstChild("HumanoidRootPart")
	if not (d and root) then return end
	local head = ch:FindFirstChild("Head") or root
	local cam = Workspace.CurrentCamera
	local dir = (cam and cam.CFrame.LookVector) or root.CFrame.LookVector
	local from = head.Position + dir * 1.5
	if d.kind == "target" then
		local len = math.min(d.range or 30, 30)
		local b = Instance.new("Part")
		b.Name = "SOPMissBeam" b.Anchored = true b.CanCollide = false b.CanQuery = false b.CanTouch = false
		b.Material = Enum.Material.Neon b.Transparency = 0.25
		b.Color = (d.effect == "freeze") and Color3.fromRGB(150, 225, 255) or Color3.fromRGB(175, 120, 255)
		b.Size = Vector3.new(0.18, 0.18, len)
		b.CFrame = CFrame.lookAt(from + dir * (len / 2), from + dir * len)
		b.Parent = Workspace
		pcall(function() TweenService:Create(b, TweenInfo.new(0.3), { Transparency = 1, Size = Vector3.new(0.02, 0.02, len) }):Play() end)
		Debris:AddItem(b, 0.35)
		poof(from + dir * len, Color3.fromRGB(200, 205, 215), 1.6)
		sound("Zap", root, 0.5)
	else
		poof(root.Position + Vector3.new(root.CFrame.LookVector.X, 0, root.CFrame.LookVector.Z) * 2.5, Color3.fromRGB(200, 205, 215), 1.8)
		sound("Squeak", root, 0.5)
	end
	C.lastMiss = id
end

-- ===================== the shield / meter watcher (every fighter, 10 Hz) =====================
local seen = setmetatable({}, { __mode = "k" }) -- [tool] = { seq, state }
local function fighters()
	local out = {}
	for _, p in ipairs(Players:GetPlayers()) do if p.Character then table.insert(out, p.Character) end end
	local bots = Workspace:FindFirstChild("Bots")
	if bots then for _, m in ipairs(bots:GetChildren()) do table.insert(out, m) end end
	return out
end
local barrierSw12 = game:GetService("ReplicatedStorage"):FindFirstChild("ShieldBarrierNov12") -- Nov 12: ShieldBarrierClient draws the barrier's feedback
function C.scanMeters()
	if barrierSw12 and barrierSw12.Value then return end
	for _, ch in ipairs(fighters()) do
		for _, t in ipairs(ch:GetChildren()) do
			if t:IsA("Tool") and t:GetAttribute("ItemId") == "Shield" then
				local s = seen[t]
				local seq, st = t:GetAttribute("MeterBlockSeq") or 0, t:GetAttribute("MeterState")
				if not s then s = { seq = seq, st = st } seen[t] = s end
				local h = handleOf(t)
				if seq ~= s.seq then
					s.seq = seq
					if h then burst(h.Position, WHITE, 12, 12) pop(h, "BLOCK!", WHITE) sound("ShieldBlock", h, 1) end
				end
				if st ~= s.st then
					local was = s.st
					s.st = st
					local glow = h and h:FindFirstChild("SOPRimGlow")
					if st == "active" then
						if h and not glow then glow = Instance.new("PointLight") glow.Name = "SOPRimGlow" glow.Color = Color3.fromRGB(140, 210, 255) glow.Range = 8 glow.Brightness = 2 glow.Parent = h end
						sound("ShieldUp", h, 0.8)
					elseif glow then glow:Destroy() end
					if st == "broken" and h then burst(h.Position, Color3.fromRGB(200, 205, 215), 8, 16) pop(h, "BROKEN", Color3.fromRGB(242, 66, 60)) sound("Pow", h, 0.8) end
					if st == "ready" and (was == "recharging" or was == "broken") and h then poof(h.Position, Color3.fromRGB(190, 230, 255), 2.4) end
				end
			end
		end
	end
end

-- ===================== my equipped item: pips, target outline, place ghost, fan cone =====================
local outline = nil
local ghost = nil
local cone = nil
local function myTool()
	local ch = player.Character
	return ch and ch:FindFirstChildOfClass("Tool"), ch
end
local function clearOutline() if outline then outline:Destroy() outline = nil end C.outlined = nil end
local function clearGhost() if ghost then ghost:Destroy() ghost = nil end end
local outlineFor, ghostFor = nil, nil -- v278: which item the outline / ghost was made for (a direct switch rebuilds them)
-- the same cone the server's pickTarget uses: nearest fighter within range whose direction is inside coneDeg of the aim
function C.pickTarget(origin, dir, range, coneDeg)
	local best, bestD = nil, math.huge
	local cosMax = math.cos(math.rad(coneDeg))
	for _, ch in ipairs(fighters()) do
		if ch ~= player.Character then
			local r = ch:FindFirstChild("HumanoidRootPart")
			local hum = ch:FindFirstChildOfClass("Humanoid")
			if r and hum and hum.Health > 0 then
				local to = r.Position - origin
				local dist = to.Magnitude
				if dist <= range and dist > 0.1 and to.Unit:Dot(dir) >= cosMax and dist < bestD then best, bestD = ch, dist end
			end
		end
	end
	return best
end
local lastPipKey = nil
function C.update()
	local tool, ch = myTool()
	local id = tool and tool:GetAttribute("ItemId")
	local d = id and Defs.Items[id]
	-- ammo bar (v286): (left, max) from the tool's Uses / MaxUses, ItemDefs uses as the fallback; a refill past max grows it
	local key = nil
	if d and (d.uses or 0) > 0 then
		local u, mx = tool:GetAttribute("Uses"), tool:GetAttribute("MaxUses")
		if type(mx) ~= "number" or mx <= 0 then mx = d.uses end
		if type(u) ~= "number" then u = d.uses end
		mx = math.max(math.floor(mx), math.floor(u), ammoPeak[tool] or 0) -- (a grown bar stays grown for this tool: no jump back)
		ammoPeak[tool] = mx
		key = id .. ":" .. tostring(u) .. ":" .. tostring(mx)
		if key ~= lastPipKey then lastPipKey = key C.setPips(u, mx, id) end
	elseif cooldownOnly(d) then
		-- v286 melee rule: no ammo, just a cooldown -> the infinity mark + the refilling cooldown bar
		if lastPipKey ~= "cd:" .. id then lastPipKey = "cd:" .. id C.setCooldownBar(id) end
	elseif lastPipKey ~= nil then
		lastPipKey = nil
		C.setPips(0, 0)
	end
	pcall(ammoFrame)
	local root = ch and ch:FindFirstChild("HumanoidRootPart")
	local head = ch and ch:FindFirstChild("Head") or root
	local cam = Workspace.CurrentCamera
	-- target outline (Swap Blaster / Freeze Ray)
	-- Nov 2 2026 (the owner: "doesn't lock in on players"): no "who it would pick" outline any more (it read as a lock-on);
	-- the shared crosshair is the aim and the server only takes who the aim ray really hits
	if false and d and d.kind == "target" and head and not tool:GetAttribute("UsedUp") then
		local dir = (cam and cam.CFrame.LookVector) or root.CFrame.LookVector
		local tgt = C.pickTarget(head.Position, dir, d.range or 45, d.coneDeg or 10)
		if tgt ~= C.outlined or (tgt and outlineFor ~= id) then
			clearOutline()
			if tgt then
				outline = Instance.new("Highlight")
				outline.Name = "SOPTargetOutline"
				outline.FillTransparency = 0.85
				outline.OutlineColor = (d.effect == "freeze") and Color3.fromRGB(150, 225, 255) or Color3.fromRGB(175, 120, 255)
				outline.FillColor = outline.OutlineColor
				outline.Adornee = tgt
				outline.Parent = gui
				C.outlined = tgt
				outlineFor = id
			end
		end
	else
		clearOutline()
	end
	-- place ghost (Launch Pad / Banana Peel)
	if d and d.kind == "place" and root and not tool:GetAttribute("UsedUp") then
		local look = Vector3.new(root.CFrame.LookVector.X, 0, root.CFrame.LookVector.Z)
		look = look.Magnitude > 0.1 and look.Unit or Vector3.new(0, 0, -1)
		local from = root.Position + look * ((d.place and d.place.ahead) or 3)
		local hit = Workspace:Raycast(from, Vector3.new(0, -12, 0))
		if hit then
			if ghost and ghostFor ~= id then clearGhost() end
			if not ghost then
				ghost = Instance.new("Part")
				ghost.Name = "SOPPlaceGhost" ghost.Anchored = true ghost.CanCollide = false ghost.CanQuery = false ghost.CanTouch = false
				ghost.Material = Enum.Material.ForceField ghost.Color = d.color or WHITE ghost.Transparency = 0.4
				ghost.Shape = Enum.PartType.Cylinder
				local w = (d.place and d.place.kind == "pad") and 4 or 1.8
				ghost.Size = Vector3.new(0.2, w, w)
				ghost.Parent = Workspace
				ghostFor = id
			end
			ghost.CFrame = CFrame.new(hit.Position + Vector3.new(0, 0.1, 0)) * CFrame.Angles(0, 0, math.pi / 2)
		else
			clearGhost()
		end
	else
		clearGhost()
	end
	-- fan cone outline on the floor while I'm blowing
	if C.coneOn and d and d.coneDot and root then
		if not cone then
			cone = Instance.new("Model") cone.Name = "SOPFanCone"
			for i = 1, 2 do
				local b = Instance.new("Part") b.Name = "Edge" .. i b.Anchored = true b.CanCollide = false b.CanQuery = false b.CanTouch = false
				b.Material = Enum.Material.Neon b.Color = Color3.fromRGB(143, 211, 255) b.Transparency = 0.5 b.Size = Vector3.new(0.15, 0.08, d.range)
				b.Parent = cone
			end
			cone.Parent = Workspace
		end
		local half = math.acos(math.clamp(d.coneDot, -1, 1))
		local base = CFrame.new(root.Position - Vector3.new(0, 2.9, 0)) * CFrame.Angles(0, math.atan2(-root.CFrame.LookVector.X, -root.CFrame.LookVector.Z), 0)
		for i, b in ipairs({ cone:FindFirstChild("Edge1"), cone:FindFirstChild("Edge2") }) do
			if b then b.CFrame = base * CFrame.Angles(0, (i == 1 and 1 or -1) * half, 0) * CFrame.new(0, 0, -d.range / 2) end
		end
	elseif cone then
		cone:Destroy() cone = nil
	end
	if buff.Visible then updateBuff(os.clock()) end
end

local acc = 0
RunService.Heartbeat:Connect(function(dt)
	C.update()
	acc += dt or 0
	if acc >= 0.1 then
		acc = 0
		C.scanMeters()
		if gui.Enabled then
			if card.Visible then sizeCard(cCounter.Text) recoverCardArt() end
			if buff.Visible then placeBuff() end
		end
	end
end)

_G.SOPItemsV2Client = C
````

## s0459-part-1

Path: `StarterPlayer/StarterPlayerScripts/JudasClient.client.lua`

Class: LocalScript. Source line 1; part 1 of 1. Full script SHA-256: `ec12969d7d09827d536d4f77e2c6471da50b0f7f2f7ed8c4ae6b60eda67b4312`.

````lua
-- JudasClient (Tab, SOP Test, Oct 23 2026): Judas's own side of "Betrayal" (JudasServer).
-- * While he is Judas in a round, sends his aim ray: the mouse on PC, the screen centre on a phone / console (the same rule the old
--   aimed teleport used), so the server can pick the player he's pointing at. The server only uses it to choose among targets.
-- * Feel: a quick dark vignette + FOV punch when he steps through the shadows, a jolt for the victim. Looks only; the button and
--   cooldown stay KitAbilityUI / SOPActionHUD's.
local Players = game:GetService("Players")
local RS = game:GetService("ReplicatedStorage")
local UIS = game:GetService("UserInputService")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")
local player = Players.LocalPlayer
local ev = RS:WaitForChild("JudasEvent", 30)
if not ev then return end

local aimSenderActive = true
script.Destroying:Connect(function() aimSenderActive = false end)
local function padLast()
	local ok, t = pcall(function() return UIS:GetLastInputType() end)
	if ok and t then
		local n = t.Name
		if string.sub(n, 1, 7) == "Gamepad" then return true end
		if n ~= "None" then return false end
	end
	return UIS.GamepadEnabled and not UIS.KeyboardEnabled and not UIS.TouchEnabled
end
local function aimRay()
	local cam = workspace.CurrentCamera
	if not cam then return nil end
	local vs = cam.ViewportSize
	local x, y = vs.X / 2, vs.Y * 0.42
	if UIS.MouseEnabled and not UIS.TouchEnabled and not padLast() then
		local mp = UIS:GetMouseLocation()
		x, y = mp.X, mp.Y
	end
	return cam:ViewportPointToRay(x, y)
end
task.spawn(function()
	local lastD, lastSentAt = nil, -math.huge
	while true do
		task.wait(0.1)
		if not aimSenderActive then return end
		if player:GetAttribute("CurrentKit") == "Judas" and player:GetAttribute("InRound") == true then
			local ok, ray = pcall(aimRay)
			if ok and ray and (not lastD or (ray.Direction.Unit - lastD).Magnitude > 0.01 or os.clock() - lastSentAt >= 0.3) then
				lastD = ray.Direction.Unit
				lastSentAt = os.clock()
				pcall(function() ev:FireServer("aim", ray.Origin, ray.Direction.Unit) end)
			end
		else
			lastD = nil
		end
	end
end)
-- the aim is also sent the instant Q / Y / the button is pressed, so a quick flick-and-press still picks the right one
UIS.InputBegan:Connect(function(io, gp)
	if not aimSenderActive or player:GetAttribute("CurrentKit") ~= "Judas" or player:GetAttribute("InRound") ~= true then return end
	if io.KeyCode == Enum.KeyCode.Q or io.KeyCode == Enum.KeyCode.ButtonY or io.UserInputType == Enum.UserInputType.Touch then
		local ok, ray = pcall(aimRay)
		if ok and ray then pcall(function() ev:FireServer("aim", ray.Origin, ray.Direction.Unit) end) end
	end
end)

local function vignette(color, a0, t)
	local pg = player:FindFirstChildOfClass("PlayerGui")
	if not pg then return end
	local g = Instance.new("ScreenGui") g.Name = "JudasShade" g.IgnoreGuiInset = true g.ResetOnSpawn = false g.DisplayOrder = 20
	local f = Instance.new("Frame") f.Size = UDim2.fromScale(1, 1) f.BackgroundColor3 = color f.BackgroundTransparency = a0 f.BorderSizePixel = 0 f.Parent = g
	g.Parent = pg
	TweenService:Create(f, TweenInfo.new(t, Enum.EasingStyle.Quad), { BackgroundTransparency = 1 }):Play()
	game:GetService("Debris"):AddItem(g, t + 0.1)
end
local function __sopMotionOff() -- v97x (Tab bug hunt, Nov 10): Settings > Camera Shake off / Reduced Motion = no camera shake or FOV kick here
	local p = game:GetService("Players").LocalPlayer
	return p ~= nil and (p:GetAttribute("ReducedMotion") == true or p:GetAttribute("CameraShake") == false)
end
local function fovPunch(d, t)
	if __sopMotionOff() then return end
	local cam = workspace.CurrentCamera
	if not cam then return end
	local base = cam.FieldOfView
	cam.FieldOfView = base + d
	TweenService:Create(cam, TweenInfo.new(t, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), { FieldOfView = base }):Play()
end
local function jolt(mag, dur)
	if __sopMotionOff() then return end
	local t0 = os.clock()
	local name = "JudasJolt" .. tostring(t0)
	RunService:BindToRenderStep(name, Enum.RenderPriority.Camera.Value + 3, function()
		local u = (os.clock() - t0) / dur
		if u >= 1 then RunService:UnbindFromRenderStep(name) return end
		local m = mag * (1 - u) ^ 2
		local cam = workspace.CurrentCamera
		if cam then cam.CFrame = cam.CFrame * CFrame.Angles(math.rad((math.random() - 0.5) * m), math.rad((math.random() - 0.5) * m), 0) end
	end)
end
ev.OnClientEvent:Connect(function(what, who, pos, target)
	if what == "arrive" and who == player then vignette(Color3.fromRGB(30, 8, 40), 0.25, 0.35) fovPunch(-12, 0.35)
	elseif what == "stab" then
		if who == player then jolt(1.2, 0.2)
		elseif target == player.Character then vignette(Color3.fromRGB(170, 10, 30), 0.45, 0.5) jolt(2.5, 0.35) end
	end
end)
````

## s0460-part-1

Path: `StarterPlayer/StarterPlayerScripts/KangarooClient.client.lua`

Class: LocalScript. Source line 1; part 1 of 1. Full script SHA-256: `c5a614eb9592b870ade6df98ef21d64d05787ef1107957a0ab9770d8583f36da`.

````lua
-- KangarooClient (Tab, SOP Test, Oct 23 2026, task 1bcaddee): Kangaroo's own side of his blessing (KangarooServer): Super Jump since Nov 10.
-- Sends where his camera looks while he is Web Shooter in a round (the web goes to the pillar there); on his screen: an FOV kick
-- when the web yanks him and a small shake when he lands. The webs themselves are server parts everyone sees. Looks only.
local Players = game:GetService("Players")
local RS = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")
local UIS = game:GetService("UserInputService")
local player = Players.LocalPlayer
local ev = RS:WaitForChild("KangarooEvent", 30)
if not ev then return end
-- Nov 10 2026 (task 97204762): with the plain Super Jump on (ReplicatedStorage.KangarooSuperJump) the server needs no aim, so the
-- camera direction is no longer sent (it was up to 8 messages a second while he played). Shake/FOV below are unchanged.
local function superJumpOn() local v = RS:FindFirstChild("KangarooSuperJump") return not (v and v:IsA("BoolValue") and v.Value == false) end
local function mine() return player:GetAttribute("CurrentKit") == "Kangaroo" and player:GetAttribute("InRound") == true and not superJumpOn() end
local function sendAim()
	local cam = workspace.CurrentCamera
	if cam then pcall(function() ev:FireServer("aim", cam.CFrame.LookVector) end) end
end
task.spawn(function()
	local last
	while true do
		task.wait(0.12)
		if mine() then
			local cam = workspace.CurrentCamera
			local v = cam and cam.CFrame.LookVector
			if v and (not last or (v - last).Magnitude > 0.02) then last = v sendAim() end
		else last = nil end
	end
end)
UIS.InputBegan:Connect(function(io)
	if not mine() then return end
	if io.KeyCode == Enum.KeyCode.Q or io.KeyCode == Enum.KeyCode.ButtonY or io.UserInputType == Enum.UserInputType.Touch then sendAim() end
end)
local function __sopMotionOff() -- v97x (Tab bug hunt, Nov 10): Settings > Camera Shake off / Reduced Motion = no camera shake or FOV kick here
	local p = game:GetService("Players").LocalPlayer
	return p ~= nil and (p:GetAttribute("ReducedMotion") == true or p:GetAttribute("CameraShake") == false)
end
local function fov(d, t)
	if __sopMotionOff() then return end
	local cam = workspace.CurrentCamera
	if not cam then return end
	local base = cam.FieldOfView
	TweenService:Create(cam, TweenInfo.new(0.08), { FieldOfView = base + d }):Play()
	task.delay(0.1, function() TweenService:Create(cam, TweenInfo.new(t, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), { FieldOfView = base }):Play() end)
end
local function shake(mag, dur)
	if __sopMotionOff() then return end
	local t0 = os.clock()
	local name = "FlashShake" .. tostring(t0)
	RunService:BindToRenderStep(name, Enum.RenderPriority.Camera.Value + 3, function()
		local u = (os.clock() - t0) / dur
		if u >= 1 then RunService:UnbindFromRenderStep(name) return end
		local m = mag * (1 - u) ^ 2
		local cam = workspace.CurrentCamera
		if cam then cam.CFrame = cam.CFrame * CFrame.Angles(math.rad((math.random() - 0.5) * m), math.rad((math.random() - 0.5) * m), 0) end
	end)
end
ev.OnClientEvent:Connect(function(what, who, a, b)
	if who ~= player then return end
	if what == "superjump" then
		-- Nov 10 (task 97204762, real client R1): his own client owns his body, so the lift is made HERE (0.4 s straight up at a
		-- studs/s; his rig's Animate sees this BodyVelocity and plays the Super Jump flip) and the server is told, so it doesn't push too.
		local c = player.Character
		local root = c and c:FindFirstChild("HumanoidRootPart")
		local vy, t = tonumber(a), tonumber(b)
		if root and vy and t and vy > 0 and vy < 400 and t > 0 and t <= 1 then
			local old = root:FindFirstChild("RooJumpBV") if old then old:Destroy() end
			local bv = Instance.new("BodyVelocity") bv.Name = "RooJumpBV" bv.MaxForce = Vector3.new(0, 1e6, 0) bv.P = 1e4 bv.Velocity = Vector3.new(0, vy, 0)
			bv.Parent = root
			pcall(function() local h = c:FindFirstChildOfClass("Humanoid") if h then h:ChangeState(Enum.HumanoidStateType.Freefall) end end)
			pcall(function() ev:FireServer("jumped") end)
			-- the lift ends early if the jump is cut (death, round end, a Chronos freeze, blessing change, the server says stop)
			local t0 = os.clock()
			local hb
			hb = RunService.Heartbeat:Connect(function()
				local h = c:FindFirstChildOfClass("Humanoid")
				if os.clock() - t0 >= t or not bv.Parent or not c.Parent or (h and h.Health <= 0) or c:GetAttribute("ChronosStasis")
					or player:GetAttribute("InRound") ~= true or player:GetAttribute("RoundFrozen") or player:GetAttribute("CurrentKit") ~= "Kangaroo" then
					hb:Disconnect()
					if bv.Parent then bv:Destroy() end
				end
			end)
		end
		return
	elseif what == "superjumpstop" then
		local c = player.Character
		local root = c and c:FindFirstChild("HumanoidRootPart")
		local bv = root and root:FindFirstChild("RooJumpBV")
		if bv then bv:Destroy() end
		return
	end
	if what == "crouch" then shake(0.4, 0.1) fov(12, 0.8)
	elseif what == "land" then shake(2.2, 0.3) end
end)
````

## s0461-part-1

Path: `StarterPlayer/StarterPlayerScripts/KangarooLookPreload.client.lua`

Class: LocalScript. Source line 1; part 1 of 1. Full script SHA-256: `f636d7ca5e7dd34d2613a6121e2698e269c35d314dc9196561028a4193b31873`.

````lua
-- v416 (Tab, Oct 23 2026): the Chronos entries are the new mage avatar's 8 textures.
-- KangarooLookPreload (Tab, SOP v409 + v410 fix, Oct 22 2026 — the owner 4:46 PM "Fix #1 and #2", #2 = "Kangaroo spawns white before his colours load").
-- Why it happened: the Kangaroo rig lives in ServerStorage, so a client has never seen its 8 meshes' colour textures until the
-- morph clone appears in Workspace. Its MeshParts are plain white (Color 1,1,1) under their SurfaceAppearance, so for the
-- ~1 s the textures take to arrive (again at a later round start, once the client has let them go) he showed up WHITE.
-- The fix (look only, client only, nothing about the model changes):
--   1) at join, fetch Kangaroo's textures in the background (ContentProvider:PreloadAsync), so they are usually ready;
--   2) whenever a Kangaroo body appears (anyone's, at any round start), its Skin_ meshes are drawn see-through on THIS
--      client until ContentProvider:PreloadAsync says their textures are loaded (max MAX_HIDE s), then shown at once,
--      with their colours. The server's values are untouched (a local-only Transparency change, restored exactly).
-- v412 (Tab, Oct 22 2026 — the owner 5:16 PM "ok fix it", bug 3 of the sweep): Tank, Sloth, Swimmer and Chronos are built the same
-- way (white MeshParts under a SurfaceAppearance, rig in ServerStorage), so they could flash white too. The same mechanism now covers
-- EVERY textured kit body: any character Model with a Skin_ MeshPart that carries a SurfaceAppearance. On such a body every MeshPart
-- with a SurfaceAppearance (the Skin_ meshes, plus e.g. Chronos's Staff) is hidden until its textures load. For Kangaroo this is the
-- exact same 8 parts as v410. The join warm-up now fetches all five rigs' textures. Nothing about any model changes.
local ContentProvider = game:GetService("ContentProvider")
local RunService = game:GetService("RunService")

local HIDE_T = 0.999         -- rendered (so the engine still wants its texture) but invisible
local MAX_HIDE = 2.5         -- s: never keep him hidden longer than this, loaded or not
-- every texture of the textured kit rigs (SurfaceAppearance colour / normal / metalness / roughness maps). The v412 test checks this
-- list against ServerStorage.KitRigs, so a rig update that changes a texture fails the test instead of going stale.
local TEXTURES = {
	-- Kangaroo (v409 list)
	"rbxassetid://88218493692793",  -- Skin_Head
	"rbxassetid://101408115796368", -- Skin_Torso
	"rbxassetid://104677573822574", -- Skin_Left Arm
	"rbxassetid://128255833603612", -- Skin_Right Arm
	"rbxassetid://119779914166293", -- Skin_Left Leg + Skin_Right Leg
	"rbxassetid://109821759444915", -- Skin_Tail
	"rbxassetid://121558523625536", -- Skin_Joey
	"rbxassetid://70625986062410",  -- RoughnessMap (Kangaroo, Tank, Sloth)
	-- Tank
	"rbxassetid://102087536816683", -- Skin_Head
	"rbxassetid://70706649482635",  -- Skin_Head roughness
	"rbxassetid://116885372833615", -- Skin_Torso
	"rbxassetid://106683681918123", -- Skin_Left Arm
	"rbxassetid://111757629392819", -- Skin_Right Arm
	"rbxassetid://91245573965645",  -- Skin_Left Leg
	"rbxassetid://72011260786444",  -- Skin_Right Leg
	-- Sloth
	"rbxassetid://91845498149103",  -- Skin_Head
	"rbxassetid://140036923246306", -- Skin_Torso + Skin_RightShoe
	"rbxassetid://73467690887942",  -- Skin_Left Arm
	"rbxassetid://123241947156873", -- Skin_Right Arm
	"rbxassetid://114552027304008", -- Skin_Left Leg
	"rbxassetid://117199787575864", -- Skin_Right Leg
	-- Swimmer
	"rbxassetid://109867302226032", -- Skin_Head
	"rbxassetid://125818572646480", -- Skin_Torso
	"rbxassetid://97444030670761",  -- Skin_Left Arm
	"rbxassetid://118456227474936", -- Skin_Right Arm
	"rbxassetid://110847829324136", -- Skin_Left Leg
	"rbxassetid://79168212029928",  -- Skin_Right Leg
	"rbxassetid://79790371405792",  -- RoughnessMap (all 6)
	-- Chronos (v416 mage avatar; the 5 old v390 Chronos textures were dead weight since v414 and are gone)
	"rbxassetid://81544800366763", -- Skin_Head
	"rbxassetid://119161802220934", -- Skin_Torso
	"rbxassetid://80062545738634", -- Skin_Left Arm
	"rbxassetid://96739119282530", -- Skin_Right Arm
	"rbxassetid://114131440759898", -- Skin_Left Leg
	"rbxassetid://75109491293701", -- Skin_Right Leg
	"rbxassetid://100292192148752", -- HourglassBody
	"rbxassetid://116929062709154", -- PocketWatch
}

-- 1) background warm-up at join
task.spawn(function()
	pcall(function() ContentProvider:PreloadAsync(TEXTURES) end)
end)

-- a part whose look comes only from a texture (v412: any MeshPart with a SurfaceAppearance on a kit body, e.g. Chronos's Staff)
local function isTextured(d)
	return d:IsA("MeshPart") and d:FindFirstChildOfClass("SurfaceAppearance") ~= nil
end
-- a kit-rig skin mesh: marks the body as a textured kit body (all five textured rigs name their skins Skin_<part>)
local function isSkin(d)
	return isTextured(d) and string.sub(d.Name, 1, 5) == "Skin_"
end
local function isKitBody(m)
	for _, c in ipairs(m:GetChildren()) do if isSkin(c) then return true end end
	return false
end

local handled = setmetatable({}, { __mode = "k" })
local onModel
-- a body whose parts are still arriving: look again when its first skin mesh lands (for 1 s)
local function watchLate(m)
	local c
	c = m.ChildAdded:Connect(function(ch) if isSkin(ch) then c:Disconnect() onModel(m) end end)
	task.delay(1, function() c:Disconnect() end)
end
-- 2) hide a textured kit body (Kangaroo, Tank, Sloth, Swimmer, Chronos) until its textures are in, then show it
function onModel(m)
	if not m:IsA("Model") or handled[m] then return end
	if not isKitBody(m) then
		if m:FindFirstChildOfClass("Humanoid") or m:FindFirstChild("HumanoidRootPart") then watchLate(m) end
		return
	end
	handled[m] = true
	local saved = {} -- [part] = the server's Transparency
	local done = false
	local function hide(p)
		if done or saved[p] ~= nil or not isTextured(p) then return end
		saved[p] = p.Transparency
		p.Transparency = HIDE_T
	end
	for _, d in ipairs(m:GetDescendants()) do hide(d) end
	local addConn = m.DescendantAdded:Connect(hide)
	local t0 = os.clock()
	local function show()
		if done then return end
		done = true
		addConn:Disconnect()
		for p, tr in pairs(saved) do
			-- v410: Transparency is stored as a 32-bit float, so it reads back as 0.99900001..., never == 0.999 (in v409 that kept
			-- him see-through for good); compare with a tolerance. Leave it if the server changed it since.
			if p.Parent and math.abs(p.Transparency - HIDE_T) < 1e-4 then p.Transparency = tr end
		end
		m:SetAttribute("SOPLookShownAfter", os.clock() - t0) -- local only: how long this client hid him (the v409 check reads it)
	end
	task.delay(MAX_HIDE, show)
	task.spawn(function()
		local list = {}
		for p in pairs(saved) do
			table.insert(list, p)
			local sa = p:FindFirstChildOfClass("SurfaceAppearance")
			if sa then table.insert(list, sa) end
		end
		pcall(function() ContentProvider:PreloadAsync(list) end)
		pcall(function() ContentProvider:PreloadAsync(TEXTURES) end)
		RunService.RenderStepped:Wait() -- one frame for the loaded textures to reach the renderer
		show()
	end)
end

workspace.ChildAdded:Connect(onModel)
for _, c in ipairs(workspace:GetChildren()) do task.spawn(onModel, c) end
````

## s0462-part-1

Path: `StarterPlayer/StarterPlayerScripts/KeyboardWarriorClient.client.lua`

Class: LocalScript. Source line 1; part 1 of 1. Full script SHA-256: `01f59229d50ed9066c95b5c8870a2220589fd9cd9fbdc999ce1b79d3260e7ab1`.

````lua
-- KeyboardWarriorClient: emptied Nov 9 2026 (Tab, task b298affa). It was the client side of Keyboard Warrior's CAPS LOCK shot
-- (aim + camera kick), and CAPS LOCK was removed (the owner 8:02 AM Nov 9). Her blessing is the key caps (ServerScriptService.AirWalk).
-- ROLLBACK: SOP Test v881.
````

## s0463-part-1

Path: `StarterPlayer/StarterPlayerScripts/KillCam.client.lua`

Class: LocalScript. Source line 1; part 1 of 1. Full script SHA-256: `6ff3350afffb41308361aabcbbcefa809c008f223be5518bccda1fdf60a538f4`.

````lua
-- KillCam (Tab, Oct 13 2026, SOP Test v226; the owner 8:42 PM: a kill cam). CLIENT ONLY, LOOK ONLY.
-- When YOU are eliminated:
--   * someone (player OR bot) hit/pushed you this life (v229: no time limit, the LAST hitter) -> the camera glides to a third-person follow-cam on them for
--     3 s with a "KNOCKED OFF BY <name>" banner (+ their kit and its rarity colour), then hands the camera back.
--   * nobody did (self-fall, water rise, kill plane) -> the camera holds on your own fall/splash for 1.5 s with "YOU FELL!".
-- Who hit you comes from the attributes the server's KnockTag already writes on your character every time an item, kit or
-- bot push lands (LastHitBy / LastHitTime); this script only reads them. No remotes, no server code, no physics, no balance.
-- Never blocks anything: respawn / lobby teleport happen as normal underneath; it stops early if a new round starts, if
-- another script takes the camera (Spectate), or if the killer disappears. Reduced Motion: banner only, camera untouched.
-- v229 (the owner 9:45 PM): the killer is the LAST person who hit you this life, no matter how long the fall took. The record
-- is cleared when the server clears it (new round / lobby), on Intermission / ResetToLobby / the 3-2-1, and after your
-- elimination. If the killer has left the server (or their body is gone) the camera holds on your own splash, still with
-- "KNOCKED OFF BY <name>". Nobody hit you this life -> "YOU FELL!" as before.
-- v395 (Tab, Oct 22; playtest bug: sudden-death drownings said "knocked off"): the rising water reaching you while you stood
-- (KnockoffFX's rule, shared.SOPIsRiseDrown) shows "DROWNED!" on your own splash instead of "KNOCKED OFF BY <old hitter>".
-- ROLLBACK: StarterPlayerScripts.KillCam.Disabled = true (or delete it).
local Players = game:GetService("Players")
local RS = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")
local UIS = game:GetService("UserInputService")

local player = Players.LocalPlayer
local pg = player:WaitForChild("PlayerGui")

local HIT_WINDOW = math.huge -- v229: no time limit (was 5 s); the last hitter this life is your killer
local FOLLOW_TIME = 3     -- s on the killer
local FELL_TIME = 1.5     -- s on your own splash
local BIND = "SOPKillCam"

local okDP, DP = pcall(function() return require(RS:WaitForChild("DeviceProfile", 10)) end)
if not okDP then DP = nil end
local okBC, BC = pcall(function() return require(RS:WaitForChild("BlessingCatalog", 10)) end)
if not okBC then BC = nil end

local INK = Color3.fromRGB(17, 17, 21)
local WHITE = Color3.fromRGB(255, 255, 255)
local CORAL = Color3.fromRGB(242, 66, 60)
local BLUE = Color3.fromRGB(33, 150, 243)
local FONT = Enum.Font.FredokaOne

---------------------------------------------------------------- who hit me last (read from my own character)
local lastHitName, lastHitAt, lastHitDisplay = nil, -1e9, nil
local hitConn
local resolveKiller -- (below)
local function clearHit() lastHitName, lastHitAt, lastHitDisplay = nil, -1e9, nil end
local function hookChar(c)
	if hitConn then hitConn:Disconnect() hitConn = nil end
	if not c then return end
	-- (no clear here: a Kangaroo/Tank/Seraph body is replaced the instant it dies, before the elimination message arrives)
	hitConn = c:GetAttributeChangedSignal("LastHitTime"):Connect(function()
		local n = c:GetAttribute("LastHitBy")
		if type(n) == "string" and n ~= "" and n ~= player.Name then
			lastHitName, lastHitAt = n, os.clock()
			local okR, k = pcall(resolveKiller, n) -- v229: remember the name now, in case they leave before you land
			lastHitDisplay = (okR and k and k.display) or n
		elseif n == nil and c:GetAttribute("LastHitTime") == nil and c == player.Character then
			clearHit() -- v229: the server wiped this life's record (new round / lobby)
		end
	end)
end
player.CharacterAdded:Connect(hookChar)
if player.Character then hookChar(player.Character) end

-- v296 (Tab): where my last body went out. A Kangaroo / Tank / Seraph morph body is swapped for a fresh lobby body the instant
-- it dies (KitMorph: Died -> unequip -> LoadCharacter), BEFORE the elimination message reaches this script, so player.Character
-- was already the new lobby body when the kill cam started and the 1.5 s "YOU FELL!" shot looked at you standing in the lobby
-- instead of at your fall. Remember the old body's spot when it dies / is removed, and aim there.
local FELL_MEMORY = 4 -- s: an old body's spot counts as "where I fell" this long
local lastBodyPos, lastBodyAt = nil, -1e9
local diedConn
local function noteBody(c)
	local r = c and (c:FindFirstChild("HumanoidRootPart") or c:FindFirstChild("Torso") or c:FindFirstChild("UpperTorso"))
	if r and r:IsA("BasePart") then lastBodyPos, lastBodyAt = r.Position, os.clock() end
end
local function hookDied(c)
	if diedConn then diedConn:Disconnect() diedConn = nil end
	if not c then return end
	task.spawn(function()
		local h = c:WaitForChild("Humanoid", 5)
		if h and h:IsA("Humanoid") and c == player.Character then
			if diedConn then diedConn:Disconnect() end
			diedConn = h.Died:Connect(function() noteBody(c) end)
		end
	end)
end
player.CharacterRemoving:Connect(noteBody)
player.CharacterAdded:Connect(hookDied)
if player.Character then hookDied(player.Character) end

resolveKiller = function(name)
	local plr = Players:FindFirstChild(name)
	if plr and plr:IsA("Player") then
		if plr == player then return nil end
		local kit = plr:GetAttribute("CurrentKit") or plr:GetAttribute("ActiveKit")
		return { model = plr.Character, plr = plr, display = plr.DisplayName, kit = (type(kit) == "string" and kit ~= "" and kit ~= "Default") and kit or nil }
	end
	local bots = workspace:FindFirstChild("Bots")
	local m = bots and bots:FindFirstChild(name)
	if not m and bots then
		for _, b in bots:GetChildren() do if b:GetAttribute("BotName") == name then m = b break end end
	end
	if m then return { model = m, display = m:GetAttribute("BotDisplayName") or m:GetAttribute("BotName") or m.Name } end
	return nil
end
local function rarityOf(kit)
	if not (BC and BC.List and kit) then return nil, nil end
	for _, e in ipairs(BC.List) do
		if e.name == kit then return e.rarity, BC.RarityColors and BC.RarityColors[e.rarity] end
	end
	return nil, nil
end

---------------------------------------------------------------- banner (Shop style: white card, ink outline, colour pill)
local gui = Instance.new("ScreenGui")
gui.Name = "KillCamGui"
gui.ResetOnSpawn = false
gui.IgnoreGuiInset = true
gui.DisplayOrder = 30
gui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
gui.Enabled = false
gui.Parent = pg

local function new(cls, props, parent)
	local o = Instance.new(cls)
	for k, v in pairs(props) do o[k] = v end
	if parent then o.Parent = parent end
	return o
end
local function stroke(o, t) new("UIStroke", { Thickness = t, Color = INK, LineJoinMode = Enum.LineJoinMode.Round, ApplyStrokeMode = Enum.ApplyStrokeMode.Contextual }, o) end

-- v312 (real client: in the lobby the banner at 74 % height sat over the SPECTATE button): docked at the bottom centre
local holder = new("Frame", { Name = "Holder", AnchorPoint = Vector2.new(0.5, 1), Position = UDim2.new(0.5, 0, 1, -14),
	Size = UDim2.fromOffset(420, 132), BackgroundTransparency = 1 }, gui)
local scale = new("UIScale", { Scale = 1 }, holder)
local shadow = new("Frame", { Name = "Shadow", Position = UDim2.fromOffset(0, 24), Size = UDim2.new(1, 0, 1, -18),
	BackgroundColor3 = Color3.new(0, 0, 0), BackgroundTransparency = 0.55, BorderSizePixel = 0, ZIndex = 1 }, holder)
new("UICorner", { CornerRadius = UDim.new(0, 22) }, shadow)
local card = new("Frame", { Name = "Card", Position = UDim2.fromOffset(0, 18), Size = UDim2.new(1, 0, 1, -18),
	BackgroundColor3 = Color3.fromRGB(21, 29, 41), BorderSizePixel = 0, ZIndex = 2 }, holder)
new("UICorner", { CornerRadius = UDim.new(0, 22) }, card)
new("UIStroke", { Thickness = 1.5, Color = Color3.fromRGB(104, 131, 157), LineJoinMode = Enum.LineJoinMode.Round }, card)
new("UIGradient", { Rotation = 90, Color = ColorSequence.new(WHITE, Color3.fromRGB(211, 225, 235)) }, card)
local pill = new("Frame", { Name = "Header", AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.new(0.5, 0, 0, 18),
	Size = UDim2.fromOffset(250, 40), BackgroundColor3 = CORAL, BorderSizePixel = 0, ZIndex = 4 }, holder)
new("UICorner", { CornerRadius = UDim.new(1, 0) }, pill)
new("UIStroke", { Thickness = 4.5, Color = INK, LineJoinMode = Enum.LineJoinMode.Round }, pill)
local pillGrad = new("UIGradient", { Rotation = 90, Color = ColorSequence.new(Color3.fromRGB(255, 120, 105), CORAL) }, pill)
local gloss = new("Frame", { Name = "Gloss", Position = UDim2.new(0.08, 0, 0.12, 0), Size = UDim2.new(0.84, 0, 0.32, 0), BackgroundColor3 = WHITE,
	BackgroundTransparency = 0.94, BorderSizePixel = 0, ZIndex = 5 }, pill)
new("UICorner", { CornerRadius = UDim.new(1, 0) }, gloss)
local title = new("TextLabel", { Name = "Title", Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1, Font = FONT, Text = "KNOCKED OFF BY",
	TextColor3 = WHITE, TextSize = 24, ZIndex = 6 }, pill)
stroke(title, 3)
local nameL = new("TextLabel", { Name = "Who", Position = UDim2.new(0, 16, 0, 44), Size = UDim2.new(1, -32, 0, 42), BackgroundTransparency = 1,
	Font = FONT, Text = "", TextColor3 = Color3.fromRGB(244, 247, 250), TextScaled = true, ZIndex = 4 }, holder)
new("UITextSizeConstraint", { MaxTextSize = 38 }, nameL)
local kitL = new("TextLabel", { Name = "Kit", Position = UDim2.new(0, 16, 0, 88), Size = UDim2.new(1, -32, 0, 28), BackgroundTransparency = 1,
	Font = FONT, RichText = false, Text = "", TextColor3 = Color3.fromRGB(255, 160, 20), TextScaled = true, ZIndex = 4 }, holder)
new("UITextSizeConstraint", { MaxTextSize = 24 }, kitL)
stroke(kitL, 2.5)

-- v237 signature (GUI-SYSTEM 6.22): COMIC IMPACT BURST + SPEED LINES. A jagged white burst (SOPIcons fx_burst, ink outline)
-- pops and turns slowly behind the card, with a 4-point star in the killer's rarity colour inside it; thin white speed lines
-- streak across the bottom third while the camera follows the killer. "YOU FELL!" gets our splash icon on the pill and a
-- small downward wobble instead. Reduced Motion: the burst stays still and there are no speed lines.
local okI, Icons = pcall(function() return require(RS:WaitForChild("SOPIcons", 10)) end)
local function ic(n) return (okI and Icons) and Icons.get(n) or "" end
local burst = new("ImageLabel", { Name = "Burst", AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.new(0.5, 0, 0.5, 10),
	Size = UDim2.fromOffset(300, 300), BackgroundTransparency = 1, Image = ic("fx_burst"), ScaleType = Enum.ScaleType.Fit,
	ImageTransparency = 0.05, ZIndex = 0 }, holder)
local burstStar = new("ImageLabel", { Name = "BurstStar", AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5),
	Size = UDim2.fromScale(0.55, 0.55), BackgroundTransparency = 1, Image = ic("fx_star4"), ScaleType = Enum.ScaleType.Fit,
	ImageColor3 = Color3.fromRGB(255, 196, 40), ZIndex = 0 }, burst)
local splashIcon = new("ImageLabel", { Name = "SplashIcon", AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.new(0, 4, 0.5, 0),
	Size = UDim2.fromOffset(46, 46), BackgroundTransparency = 1, Image = ic("hud_splash"), ScaleType = Enum.ScaleType.Fit,
	Rotation = -10, Visible = false, ZIndex = 7 }, pill)
local speed = new("Frame", { Name = "SpeedLines", AnchorPoint = Vector2.new(0, 1), Position = UDim2.fromScale(0, 1), Size = UDim2.fromScale(1, 0.34),
	BackgroundTransparency = 1, ClipsDescendants = true, Visible = false, ZIndex = 0 }, gui)
local lines = {}
for i = 1, 9 do
	local ln = new("Frame", { Name = "Line", AnchorPoint = Vector2.new(0, 0.5), Size = UDim2.new(0.22 + (i % 3) * 0.08, 0, 0, (i % 2 == 0) and 3 or 2),
		Position = UDim2.new(1, 0, (i - 0.5) / 9, 0), BackgroundColor3 = WHITE, BackgroundTransparency = 0.35, BorderSizePixel = 0, ZIndex = 0 }, speed)
	new("UICorner", { CornerRadius = UDim.new(1, 0) }, ln)
	lines[i] = ln
end
local fxTweens = {}
local bannerTween = nil
local bannerBaseScale = nil
local function stopBannerTween()
 if bannerTween then bannerTween:Cancel() bannerTween = nil end
end
local function stopFx()
	for _, t in ipairs(fxTweens) do pcall(function() t:Cancel() end) end
	table.clear(fxTweens)
	speed.Visible = false
 holder.Rotation = 0
	burst.Rotation = 0
end
local function playFx(mode, color)
	stopFx()
	local reduced = player:GetAttribute("ReducedMotion") == true
	local fell = mode == "fell"
	burst.Visible = not fell
	splashIcon.Visible = fell
	burstStar.ImageColor3 = color or Color3.fromRGB(255, 196, 40)
	if fell then
		if not reduced then
			holder.Rotation = -3
			local t = TweenService:Create(holder, TweenInfo.new(0.45, Enum.EasingStyle.Elastic, Enum.EasingDirection.Out), { Rotation = 0 })
			t:Play() table.insert(fxTweens, t)
		end
		return
	end
	holder.Rotation = 0
	if reduced then return end
	burst.Size = UDim2.fromOffset(170, 170)
	local t1 = TweenService:Create(burst, TweenInfo.new(0.22, Enum.EasingStyle.Back, Enum.EasingDirection.Out), { Size = UDim2.fromOffset(300, 300) })
	local t2 = TweenService:Create(burst, TweenInfo.new(6, Enum.EasingStyle.Linear), { Rotation = 25 })
	t1:Play() t2:Play()
	table.insert(fxTweens, t1) table.insert(fxTweens, t2)
	speed.Visible = true
	for i, ln in ipairs(lines) do
		ln.Position = UDim2.new(1, 0, (i - 0.5) / 9, 0)
		local t = TweenService:Create(ln, TweenInfo.new(0.42 + (i % 4) * 0.09, Enum.EasingStyle.Linear, Enum.EasingDirection.In, -1, false, (i % 5) * 0.07),
			{ Position = UDim2.new(-0.5, 0, (i - 0.5) / 9, 0) })
		t:Play() table.insert(fxTweens, t)
	end
end

local okHP_, HP_ = pcall(function() return require(game:GetService("ReplicatedStorage"):WaitForChild("HudPlan", 10)) end)
local function gfx() return okHP_ and HP_ ~= nil and HP_.on() end -- GuiFixNov11b (task e3b33d95): the HUD screen plan (ReplicatedStorage.HudPlan)
local function place()
	local hs = DP and DP.HudScale or 1
	scale.Scale = hs * ((DP and DP.IsPhone) and 0.85 or 1)
	-- GuiFixNov11b (real client 874x402: the KNOCKED OFF BY card sat on the hotbar): when the hotbar is on screen the
	-- card docks 8 px above it (and above the next-item bar over it); otherwise at the bottom centre as before
	holder.Position = UDim2.new(0.5, 0, 1, -14)
	if gfx() then
		pcall(function()
			local top = nil
			local bp = pg:FindFirstChild("BackpackHUD")
			for _, n in ipairs({ "Hotbar", "NextItemTimer" }) do
				local o = bp and bp.Enabled and bp:FindFirstChild(n, true)
				if o and HP_.shown(o) and o.AbsoluteSize.Y > 4 then
					local _, y0 = HP_.rect(o)
					top = top and math.min(top, y0) or y0
				end
			end
			if top then
				local _, ly = HP_.toLocal(gui, 0, top - 8)
				holder.Position = UDim2.new(0.5, 0, 0, math.floor(ly))
			end
		end)
	end
end
place()
if DP and DP.onChange then pcall(function() DP.onChange(place) end) end

local bannerSeq = 0
local bannerUntil = -1e9 -- v312: when the banner must be gone at the latest (a watchdog, whatever its timers did)
local function showBanner(head, headColor, who, kitText, kitColor, dur)
	bannerSeq += 1
	local my = bannerSeq
	bannerUntil = os.clock() + dur + 0.6
	title.Text = head
	pill.BackgroundColor3 = headColor:Lerp(Color3.fromRGB(21, 29, 41), 0.61)
	pillGrad.Color = ColorSequence.new(WHITE, Color3.fromRGB(218, 230, 240))
	nameL.Text = who or ""
	kitL.Text = kitText or ""
	kitL.Visible = kitText ~= nil
	kitL.TextColor3 = (kitColor or Color3.fromRGB(243, 201, 131)):Lerp(WHITE, 0.34)
	if kitText == nil then holder.Size = UDim2.fromOffset(420, 104) else holder.Size = UDim2.fromOffset(420, 132) end
	place()
	pcall(playFx, (head == "YOU FELL!" or head == "DROWNED!") and "fell" or "knock", kitColor)
 local base = scale.Scale
 bannerBaseScale = base
 stopBannerTween()
 local reduced = player:GetAttribute("ReducedMotion") == true
 scale.Scale = reduced and base or base * 0.7
 gui.Enabled = true
 if not reduced then
  bannerTween = TweenService:Create(scale, TweenInfo.new(0.15, Enum.EasingStyle.Back, Enum.EasingDirection.Out), { Scale = base })
  bannerTween:Play()
 end
 task.delay(dur, function()
  if my ~= bannerSeq then return end
  stopBannerTween()
  if player:GetAttribute("ReducedMotion") ~= true then
   bannerTween = TweenService:Create(scale, TweenInfo.new(0.12, Enum.EasingStyle.Quad, Enum.EasingDirection.In), { Scale = base * 0.7 })
   bannerTween:Play()
  end
  task.delay(0.13, function() if my == bannerSeq then stopBannerTween() gui.Enabled = false scale.Scale = base pcall(stopFx) end end)
 end)
end
local function hideBanner()
 stopBannerTween()
	bannerSeq += 1
	bannerUntil = -1e9
	gui.Enabled = false
	pcall(stopFx)
end
RunService.Heartbeat:Connect(function()
	if gui.Enabled and os.clock() > bannerUntil then hideBanner() end
end)

---------------------------------------------------------------- the camera
local cam = workspace.CurrentCamera
local active, camSeq = false, 0
local function rootOf(m)
	return m and (m:FindFirstChild("HumanoidRootPart") or m:FindFirstChild("Torso") or m:FindFirstChild("UpperTorso") or (m:IsA("Model") and m.PrimaryPart))
end
-- v296: the spot to look at for "YOU FELL!": my body, or where my last body went out when it was just replaced (morph kits)
local function myFallPos()
	local r = rootOf(player.Character)
	local now = (r and r:IsA("BasePart")) and r.Position or nil
	if lastBodyPos and os.clock() - lastBodyAt <= FELL_MEMORY and (not now or (now - lastBodyPos).Magnitude > 25) then
		return lastBodyPos
	end
	return now
end
local function stopCam(restore)
	if not active then return end
	active = false
	_G.SOPKillCamActive = nil
	pcall(function() RunService:UnbindFromRenderStep(BIND) end)
	if restore then
		cam = workspace.CurrentCamera
		if cam and cam.CameraType == Enum.CameraType.Scriptable then
			cam.CameraType = Enum.CameraType.Custom
			local c = player.Character
			local h = c and c:FindFirstChildOfClass("Humanoid")
			if h then cam.CameraSubject = h end
		end
	end
end
_G.SOPKillCamStop = function() stopCam(true) hideBanner() end

-- An active camera follows preference changes too; the result banner stays visible.
local function applyCameraPreference()
 if player:GetAttribute("ReducedMotion") == true then
  stopFx()
  stopBannerTween()
  if bannerBaseScale then scale.Scale = bannerBaseScale end
 end
	if player:GetAttribute("ReducedMotion") == true or player:GetAttribute("ShowKillCam") == false then
		stopCam(true)
	end
end
player:GetAttributeChangedSignal("ReducedMotion"):Connect(applyCameraPreference)
player:GetAttributeChangedSignal("ShowKillCam"):Connect(applyCameraPreference)

-- Nov12: leave the active camera early. Banner-only accessibility modes stay unchanged.
local skip = new("TextButton", {Name="Skip", AnchorPoint=Vector2.new(0.5, 1), Size=UDim2.fromOffset(176, 44), BackgroundColor3=Color3.fromRGB(35, 48, 64), TextColor3=Color3.fromRGB(244, 247, 250), Font=FONT, TextSize=19, Text="Skip [E / B]", Visible=false, ZIndex=20}, gui)
new("UICorner", {CornerRadius=UDim.new(0, 16)}, skip)
new("UIStroke", {Color=INK, Thickness=3, ApplyStrokeMode=Enum.ApplyStrokeMode.Border}, skip)
local function skipAllowed()
 return active and gui.Enabled and player:GetAttribute("InRound") ~= true
end
local function skipNow()
 if not skipAllowed() then return end
 camSeq += 1
 stopCam(true)
 hideBanner()
 skip.Visible = false
end
skip.Activated:Connect(skipNow)
UIS.InputBegan:Connect(function(input, processed)
 if processed or UIS:GetFocusedTextBox() then return end
 if input.KeyCode == Enum.KeyCode.E or input.KeyCode == Enum.KeyCode.ButtonB then skipNow() end
end)
RunService.Heartbeat:Connect(function()
 skip.Visible = skipAllowed()
 if not skip.Visible then return end
 -- Absolute pixels: never shrink the touch target with the banner's UIScale animation.
 local x = holder.AbsolutePosition.X - gui.AbsolutePosition.X + holder.AbsoluteSize.X / 2
 local y = holder.AbsolutePosition.Y - gui.AbsolutePosition.Y - 10
 skip.Position = UDim2.fromOffset(x, y)
 skip.Text = UIS.TouchEnabled and "Skip" or (UIS.GamepadEnabled and "Skip [B]" or "Skip [E]")
end)

local function runCam(mode, target, dur, focusPos)
	cam = workspace.CurrentCamera
	if not cam then return end
	stopCam(false)
	camSeq += 1
	local my = camSeq
	active = true
	_G.SOPKillCamActive = true
	local started = os.clock()
	local camCF = cam.CFrame
	local lastPos = focusPos or (rootOf(target) and rootOf(target).Position) or camCF.Position
	local lostAt = nil
	cam.CameraType = Enum.CameraType.Scriptable
	local back = mode == "follow" and 13 or 18
	local up = mode == "follow" and 6 or 10
	-- "fell": look at the splash from where the camera already is, pulled back and up a bit
	local fellFrom = nil
	if mode == "fell" then
		local flat = Vector3.new(camCF.Position.X - lastPos.X, 0, camCF.Position.Z - lastPos.Z)
		if flat.Magnitude < 1 then flat = Vector3.new(0, 0, 1) end
		fellFrom = lastPos + flat.Unit * back + Vector3.new(0, up, 0)
	end
	RunService:BindToRenderStep(BIND, Enum.RenderPriority.Camera.Value + 5, function(dt)
		if my ~= camSeq or not active then return end
		local c = workspace.CurrentCamera
		if not c then stopCam(false) return end
		-- someone else took the camera (Spectate etc.): let them have it
		if c.CameraType ~= Enum.CameraType.Scriptable then stopCam(false) hideBanner() return end
		local t = os.clock() - started
		local goal
		if mode == "follow" then
			local r = target and target.Parent and rootOf(target)
			local h = target and target:FindFirstChildOfClass("Humanoid")
			if r and r.Parent and (not h or h.Health > 0) then
				lostAt = nil
				lastPos = r.Position
				local look = r.CFrame.LookVector
				local flat = Vector3.new(look.X, 0, look.Z)
				if flat.Magnitude < 0.1 then flat = Vector3.new(0, 0, -1) end
				local eye = lastPos - flat.Unit * back + Vector3.new(0, up, 0)
				goal = CFrame.lookAt(eye, lastPos + Vector3.new(0, 2, 0))
			else
				-- the killer left / died / respawned: hold where they were, then hand back early
				lostAt = lostAt or os.clock()
				goal = CFrame.lookAt(camCF.Position, lastPos)
				if os.clock() - lostAt > 0.6 then stopCam(true) hideBanner() return end
			end
		else
			goal = CFrame.lookAt(fellFrom, lastPos + Vector3.new(0, 1, 0))
		end
		local a = 1 - math.exp(-dt * (t < 0.4 and 7 or 9))
		camCF = camCF:Lerp(goal, a)
		c.CFrame = camCF
		if t >= dur then stopCam(true) end
	end)
end

---------------------------------------------------------------- elimination -> kill cam
local lastRun = -1e9
local function onMyElimination()
	if os.clock() - lastRun < 6 then return end
	lastRun = os.clock()
	-- v96x (GUI helper): Settings > Kill Cam off = the "KNOCKED OFF BY" banner only, your camera is not moved (same as Reduced Motion)
	local reduced = player:GetAttribute("ReducedMotion") == true or player:GetAttribute("ShowKillCam") == false
	local killer = nil
	local hitName = (lastHitName and os.clock() - lastHitAt <= HIT_WINDOW) and lastHitName or nil
	local riseDrown = false -- v395
	pcall(function() riseDrown = shared.SOPIsRiseDrown ~= nil and shared.SOPIsRiseDrown(player.Character) == true end)
	-- v395c: by now player.Character is usually the NEW body (KitMorph respawns first); ask by name (latched at water contact)
	if not riseDrown then pcall(function() riseDrown = shared.SOPIsRiseDrownName ~= nil and shared.SOPIsRiseDrownName(player.Name) == true end) end
	if riseDrown then hitName = nil end
	if hitName then
		local okR, k = pcall(resolveKiller, hitName)
		killer = okR and k or nil
		if not killer then killer = { display = lastHitDisplay or hitName } end -- v229: the killer left the server / their bot is gone
	end
	if killer then
		local kitText, kitColor = nil, nil
		if killer.kit then
			local rar, col = rarityOf(killer.kit)
			kitText = rar and (string.upper(killer.kit) .. "  •  " .. rar) or string.upper(killer.kit)
			kitColor = col
		end
		showBanner("KNOCKED OFF BY", CORAL, killer.display, kitText, kitColor, FOLLOW_TIME)
		if not reduced then
			if killer.model and rootOf(killer.model) then runCam("follow", killer.model, FOLLOW_TIME)
			else -- v229: nobody to follow: hold on your own splash, still with their name
				local p = myFallPos() -- v296: not the lobby body a morph kit was just swapped for
				if p then runCam("fell", nil, FELL_TIME, p) end
			end
		end
	else
		showBanner(riseDrown and "DROWNED!" or "YOU FELL!", BLUE, "Better luck next round!", nil, nil, FELL_TIME)
		local p = myFallPos() -- v296: not the lobby body a morph kit was just swapped for
		if not reduced and p then runCam("fell", nil, FELL_TIME, p) end
	end
	clearHit()
end

local ev = RS:WaitForChild("RoundUIEvent", 30)
if not ev then return end
local function isMe(text)
	return type(text) == "string" and string.sub(text, 1, #player.Name + 1) == player.Name .. " "
end
-- v312: put on a pillar for the next round (InRound / RoundFrozen set by the server) = the last life's banner and camera go
local function newRoundHide()
	if player:GetAttribute("InRound") == true or player:GetAttribute("RoundFrozen") == true then
		if active then stopCam(true) end
		hideBanner()
	end
end
player:GetAttributeChangedSignal("InRound"):Connect(newRoundHide)
player:GetAttributeChangedSignal("RoundFrozen"):Connect(newRoundHide)
ev.OnClientEvent:Connect(function(action, text)
	if action == "WaterDeath" or action == "KillFeed" then
		if isMe(text) then onMyElimination() end
	elseif action == "ResetToLobby" then
		clearHit() -- v229: back to the lobby = that life's hitter is gone (the camera/banner are left alone: Winner fires the same frame)
	elseif action == "RoundStart" or action == "Intermission" or action == "RoundBanner" or action == "Countdown" then
		-- v312: ANY countdown hides it ("Starting in 10..." in the lobby, the pillar countdown) - the real client showed
		-- "YOU FELL!" over the next round's lobby countdown and pillar for ~3 s
		-- v229: a new round = a new life: forget the last one's hitter (not on RoundStart/GO!, hits can already land then)
		if action == "Intermission" or (action == "Countdown" and (text == "3" or text == "2" or text == "1")) then clearHit() end
		if active then stopCam(true) end
		hideBanner()
	elseif action == "Winner" then
		-- the win modal takes the middle of the screen: the banner steps aside after a beat (the camera keeps going)
		local my = bannerSeq
		task.delay(1, function() if my == bannerSeq then hideBanner() end end)
	end
end)
````

## s0464-part-1

Path: `StarterPlayer/StarterPlayerScripts/KitAbilitySkin.client.lua`

Class: LocalScript. Source line 1; part 1 of 1. Full script SHA-256: `05d636d35285085dfd0ff8ffb385cfbfb8cf74359b45a4150193d8dfb9ea0deb`.

````lua
-- KitAbilitySkin (Tab, Oct 10 2026, SOP Test v32): the in-round ability button in the shop's look. LOOK-ONLY.
-- KitAbilityUI is untouched (same button, Q binding, click, cooldown, tooltip, meters). This only restyles its AbilityBtn once:
-- the equipped blessing's own custom icon (the v18 art) in place of the emoji, sunburst rays, gloss, a dark "Q" key cap and
-- a shade gradient that keeps the script's state colours (e.g. Keyboard Warrior's teal air-walk highlight).
-- Kits without custom art show KitAbilityUI's custom KitIcon (v237; no emoji any more). ROLLBACK: StarterPlayerScripts.KitAbilitySkin.Disabled = true.
local Players = game:GetService("Players")
local RS = game:GetService("ReplicatedStorage")
local player = Players.LocalPlayer
local pg = player:WaitForChild("PlayerGui")
local okK, K = pcall(function() return require(RS:WaitForChild("SopUI", 10)) end)
if not okK or not K then return end
local ART, INK, WHITE = K.Art, K.INK, K.WHITE
local BL_ART = {
	["Kangaroo"] = "rbxassetid://105227867047922", ["Flash"] = "rbxassetid://97114264630066", ["Tank"] = "rbxassetid://138243221736016",
	["Swimmer"] = "rbxassetid://97772569775814", ["Hot Potato"] = "rbxassetid://88392394927831", ["Sloth"] = "rbxassetid://87577031608451",
	["Phantom"] = "rbxassetid://91381023193869", ["Web Shooter"] = "rbxassetid://71891550094851", ["Builderman"] = "rbxassetid://80337170892137",
	["Keyboard Warrior"] = "rbxassetid://72461600563111", ["Phoenix"] = "rbxassetid://79409599997087", ["Judas"] = "rbxassetid://135712896651908",
	["Berserker"] = "rbxassetid://85770690157443", ["Infinity"] = "rbxassetid://111298084331375", ["Necromancer"] = "rbxassetid://93440338143132",
	["Seraph"] = "rbxassetid://73056765683371", ["Chronos"] = "rbxassetid://115864487614744",
}

local gui = pg:WaitForChild("KitAbilityUI", 30)
local btn = gui and gui:WaitForChild("AbilityBtn", 10)
if not btn or btn:GetAttribute("SopSkin") then return end
btn:SetAttribute("SopSkin", true)

local emoji, keyLbl
for _, c in ipairs(btn:GetChildren()) do
	if c:IsA("TextLabel") then
		if c.Text == "Q" then keyLbl = c elseif not emoji then emoji = c end
	end
end
local st = btn:FindFirstChildOfClass("UIStroke")
if st then st.Thickness = 4 st.LineJoinMode = Enum.LineJoinMode.Round end
-- a shade (white -> grey) so the script's BackgroundColor3 states still read
if not btn:FindFirstChildOfClass("UIGradient") then
	K.new("UIGradient", { Rotation = 90, Color = ColorSequence.new(Color3.new(1, 1, 1), Color3.fromRGB(175, 175, 195)) }, btn)
end
local rays = K.img(btn, ART.rays_card, { Name = "SopRays", AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5),
	Size = UDim2.fromScale(1.6, 1.6), ImageTransparency = 0.55, ScaleType = Enum.ScaleType.Stretch, ZIndex = 10 })
rays.Active = false
local clip = K.frame(btn, { Name = "SopClip", Size = UDim2.fromScale(1, 1), ClipsDescendants = true, ZIndex = 10 })
K.corner(clip, 16)
rays.Parent = clip
local gl = K.gloss(btn, 68, 16, 10)
gl.Active = false
local art = K.img(btn, "", { Name = "BlessingArt", AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.52),
	Size = UDim2.fromScale(0.86, 0.86), ZIndex = 11 })
art.Active = false
if keyLbl then
	-- a dark key cap behind the existing white "Q" label (the label itself only changes colour/size/place)
	local cap = K.frame(btn, { Name = "SopKeyCap", AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.new(1, -4, 0, 4),
		Size = UDim2.fromOffset(24, 24), BackgroundColor3 = INK, ZIndex = 14 })
	cap.BackgroundTransparency = 0
	cap.Active = false
	K.corner(cap, 8)
	K.stroke(cap, 2.5, WHITE)
	keyLbl.AnchorPoint = Vector2.new(0.5, 0.5)
	keyLbl.Position = UDim2.new(1, -4, 0, 3)
	keyLbl.Size = UDim2.fromOffset(24, 24)
	keyLbl.TextColor3 = WHITE
	keyLbl.TextSize = 16
	keyLbl.ZIndex = 15
end

local function refresh()
	local kit = player:GetAttribute("CurrentKit") or "Default"
	local a = BL_ART[kit]
	art.Image = a or ""
	art.Visible = a ~= nil
	if emoji then emoji.TextTransparency = a and 1 or 0 end
	local fb = btn:FindFirstChild("KitIcon") -- v237: KitAbilityUI's custom fallback icon, hidden when the blessing has its own art
	if fb then fb.Visible = a == nil end
end
player:GetAttributeChangedSignal("CurrentKit"):Connect(refresh)
if emoji then emoji:GetPropertyChangedSignal("Text"):Connect(refresh) end
refresh()
````

## s0465-part-1

Path: `StarterPlayer/StarterPlayerScripts/KitAbilityUI.client.lua`

Class: LocalScript. Source line 1; part 1 of 1. Full script SHA-256: `38a2ff478683cb24ab70c3d9c6900567c3223a3fa1418e3269c0b4b80905a110`.

````lua
-- v355 (Tab worker bffbaaa3, Oct 20 2026): CONTROLLER. No gamepad button fired a blessing except the Tank (TankAim, hold Y) and
-- Seraph's flight (her Flight script, Y). ButtonY now fires the blessing exactly like Q / a tap on this button (same tryUse path:
-- cooldown, Web Shooter swings at the screen centre, Judas targets the player at the screen centre). Tank and Seraph are skipped
-- here (their own scripts own Y, unchanged). The key cap shows "Y" while the last input was a controller, "Q" otherwise.
-- v335 (Tab worker 3fff780a, Oct 19 2026; real Roblox app s07: a stray default "Label" text flashed by the ability button on the first
-- Super Jump): every TextLabel here now starts with Text = "" (Roblox's default text is "Label"). Look only.
-- KitAbilityUI — shows the current kit's signature ability + Q keybind + cooldown.
local Players = game:GetService("Players")
local RS = game:GetService("ReplicatedStorage")
local UIS = game:GetService("UserInputService")
local RunService = game:GetService("RunService")
local GuiService = game:GetService("GuiService") -- v355: a controller in a menu (selected button) does not fire the blessing

local KitAbilities = require(RS:WaitForChild("KitAbilities", 10))
local remote = RS:WaitForChild("UseKitAbility", 10)
local grappleRemote = RS:WaitForChild("GrappleStart", 10)

-- client-side grapple (runs locally on OUR character = smooth, no replication lag)
local GrappleMain = nil
pcall(function()
	local gs = workspace:WaitForChild("GrapplingSystem", 5)
	GrappleMain = require(gs:WaitForChild("grappleMain", 5))
end)
local activeGrapple = nil
local GRAPPLE_CONFIG = {
	Acceleration = 60,
	PullForce = 30,
	MaxSpeed = 220,
	ReelSpeed = 70,
	MinLength = 6,
	ArriveDistance = 5,
	InitialSlack = 4,
	RopeThickness = 0.35,
	LaunchBoost = 70,
	LaunchUp = 30,
}
grappleRemote.OnClientEvent:Connect(function(targetPos)
	if not GrappleMain then return end
	local lp = Players.LocalPlayer
	local char = lp.Character
	if not char then return end
	if activeGrapple then pcall(function() activeGrapple:Detach() end) activeGrapple = nil end
	activeGrapple = GrappleMain.new(char, GRAPPLE_CONFIG)
	activeGrapple:Attach(targetPos)
end)
-- v92: a swing still running when the round ended kept steering the player toward the arena web point for up to 4 s after
-- the server put them back in the lobby (a Web Shooter WINNER could be yanked off the lobby). End it when the round
-- ends for us or the body goes.
local function dropGrapple()
	if activeGrapple then pcall(function() activeGrapple:Detach() end) activeGrapple = nil end
end
Players.LocalPlayer:GetAttributeChangedSignal("InRound"):Connect(function()
	if Players.LocalPlayer:GetAttribute("InRound") ~= true then dropGrapple() end
end)
Players.LocalPlayer.CharacterRemoving:Connect(dropGrapple)

local pl = Players.LocalPlayer
local pg = pl:WaitForChild("PlayerGui")

local function rgb(r,g,b) return Color3.fromRGB(r,g,b) end
local INK = rgb(30,24,54)
local WHITE = rgb(255,255,255)

local screen = Instance.new("ScreenGui")
screen.Name = "KitAbilityUI"
screen.ResetOnSpawn = false
screen.IgnoreGuiInset = true
screen.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
screen.DisplayOrder = 6
screen.Parent = pg

local btn = Instance.new("TextButton")
btn.Name = "AbilityBtn"
btn.AnchorPoint = Vector2.new(1, 1)
btn.Position = UDim2.new(1, -24, 1, -104)
btn.Size = UDim2.fromOffset(68, 68)
btn.BackgroundColor3 = rgb(90, 70, 160)
btn.BorderSizePixel = 0
btn.Text = ""
btn.AutoButtonColor = false
btn.Visible = false
btn.ZIndex = 10
btn.Parent = screen
local c = Instance.new("UICorner") c.CornerRadius = UDim.new(0, 16) c.Parent = btn
local s = Instance.new("UIStroke") s.Thickness = 3 s.Color = INK s.Parent = btn

local icon = Instance.new("TextLabel")
icon.BackgroundTransparency = 1
icon.Size = UDim2.fromScale(1,1)
icon.Font = Enum.Font.FredokaOne
icon.TextSize = 30
icon.TextColor3 = WHITE
icon.Text = "" -- v335
icon.ZIndex = 11
icon.Parent = btn
-- v237 (Tab, lane A): no Roblox emoji on the blessing square. The KitAbilities emoji is never drawn; this custom icon
-- (SOPIcons act_blessing) is the fallback, and KitAbilitySkin lays each blessing's own art over it (and hides this).
local kitIcon = Instance.new("ImageLabel")
kitIcon.Name = "KitIcon"
kitIcon.BackgroundTransparency = 1
kitIcon.AnchorPoint = Vector2.new(0.5, 0.5)
kitIcon.Position = UDim2.fromScale(0.5, 0.5)
kitIcon.Size = UDim2.fromScale(0.72, 0.72)
kitIcon.ScaleType = Enum.ScaleType.Fit
kitIcon.ZIndex = 11
kitIcon.Active = false
do
	local okI, Icons = pcall(function() return require(game:GetService("ReplicatedStorage"):WaitForChild("SOPIcons", 5)) end)
	kitIcon.Image = (okI and Icons) and Icons.get("act_blessing") or ""
end
kitIcon.Parent = btn

local keyLbl = Instance.new("TextLabel")
keyLbl.BackgroundTransparency = 1
keyLbl.AnchorPoint = Vector2.new(1,0)
keyLbl.Position = UDim2.new(1,-4,0,3)
keyLbl.Size = UDim2.fromOffset(16,16)
keyLbl.Font = Enum.Font.FredokaOne
keyLbl.Text = "Q"
keyLbl.TextSize = 13
keyLbl.TextColor3 = WHITE
keyLbl.ZIndex = 12
keyLbl.Name = "KeyHint" -- v355
keyLbl.Parent = btn

-- cooldown overlay (fills top-down)
local cd = Instance.new("Frame")
cd.Name = "Cooldown"
cd.AnchorPoint = Vector2.new(0.5, 0)
cd.Position = UDim2.new(0.5, 0, 0, 0)
cd.Size = UDim2.new(1, 0, 0, 0)
cd.BackgroundColor3 = INK
cd.BackgroundTransparency = 0.15
cd.BorderSizePixel = 0
cd.ZIndex = 13
cd.Visible = false
cd.Parent = btn
local cdCorner = Instance.new("UICorner") cdCorner.CornerRadius = UDim.new(0, 16) cdCorner.Parent = cd

local cdText = Instance.new("TextLabel")
cdText.BackgroundTransparency = 1
cdText.Size = UDim2.fromScale(1,1)
cdText.Font = Enum.Font.FredokaOne
cdText.TextSize = 22
cdText.TextColor3 = WHITE
cdText.Text = "" -- v335: never the default "Label"
cdText.ZIndex = 14
cdText.Parent = cd

-- hover tooltip
local tooltip = Instance.new("Frame")
tooltip.Name = "Tooltip"
tooltip.AnchorPoint = Vector2.new(1, 1)
tooltip.Position = UDim2.new(1, -24, 1, -178)
tooltip.AutomaticSize = Enum.AutomaticSize.XY
tooltip.BackgroundColor3 = INK
tooltip.BackgroundTransparency = 0.1
tooltip.BorderSizePixel = 0
tooltip.Visible = false
tooltip.ZIndex = 20
tooltip.Parent = screen
local ttc = Instance.new("UICorner") ttc.CornerRadius = UDim.new(0, 10) ttc.Parent = tooltip
local ttp = Instance.new("UIPadding")
ttp.PaddingLeft = UDim.new(0, 12) ttp.PaddingRight = UDim.new(0, 12)
ttp.PaddingTop = UDim.new(0, 8) ttp.PaddingBottom = UDim.new(0, 8)
ttp.Parent = tooltip
local ttLabel = Instance.new("TextLabel")
ttLabel.BackgroundTransparency = 1
ttLabel.AutomaticSize = Enum.AutomaticSize.XY
ttLabel.Font = Enum.Font.FredokaOne
ttLabel.TextSize = 15
ttLabel.TextColor3 = WHITE
ttLabel.TextXAlignment = Enum.TextXAlignment.Right
ttLabel.RichText = true
ttLabel.Text = "" -- v335
ttLabel.ZIndex = 21
ttLabel.Parent = tooltip

-- ===== WATER METER (Swimmer etc.) — bold, centered, smooth =====
local meterMax = 5 -- v67: Swimmer water meter is 5 s (WaterImmune.METER_MAX)

local waterBar = Instance.new("Frame")
waterBar.Name = "WaterMeter"
waterBar.AnchorPoint = Vector2.new(0.5, 1)
waterBar.Position = UDim2.new(0.5, 0, 1, -98) -- a bit higher, above the hotbar
waterBar.Size = UDim2.fromOffset(360, 18)
waterBar.BackgroundColor3 = Color3.fromRGB(18, 14, 38)
waterBar.BackgroundTransparency = 0.15
waterBar.BorderSizePixel = 0
waterBar.Visible = false
waterBar.ClipsDescendants = true
waterBar.ZIndex = 15
waterBar.Parent = screen
local wc = Instance.new("UICorner") wc.CornerRadius = UDim.new(1, 0) wc.Parent = waterBar
local ws = Instance.new("UIStroke") ws.Thickness = 3 ws.Color = INK ws.Parent = waterBar

local waterFill = Instance.new("Frame")
waterFill.Name = "Fill"
waterFill.AnchorPoint = Vector2.new(0, 0.5)
waterFill.Position = UDim2.new(0, 0, 0.5, 0)
waterFill.Size = UDim2.fromScale(1, 1)
waterFill.BackgroundColor3 = Color3.fromRGB(70, 170, 255)
waterFill.BorderSizePixel = 0
waterFill.ZIndex = 16
waterFill.Parent = waterBar
-- match the bar's rounded shape so the blue never "cuts in" against the outline
local wfillCorner = Instance.new("UICorner")
wfillCorner.CornerRadius = UDim.new(1, 0)
wfillCorner.Parent = waterFill
local wgrad = Instance.new("UIGradient")
wgrad.Color = ColorSequence.new(Color3.fromRGB(150, 220, 255), Color3.fromRGB(40, 130, 240))
wgrad.Rotation = 90
wgrad.Parent = waterFill
-- top gloss for a bolder, juicier look
local wgloss = Instance.new("Frame")
wgloss.Size = UDim2.new(1, 0, 0.45, 0)
wgloss.BackgroundColor3 = WHITE
wgloss.BackgroundTransparency = 0.72
wgloss.BorderSizePixel = 0
wgloss.ZIndex = 17
wgloss.Parent = waterFill

-- Smooth the bar: the server only updates the attribute every ~0.3s, so we ease
-- the displayed value toward it each frame -> buttery continuous drain.
local shownMeter = 0
local hasMeter = false

local function refreshWater()
	local m = pl:GetAttribute("WaterMeter")
	local wasVisible = hasMeter
	-- v277: only in a round. The server fills WaterMeter at round start and never clears it at round end, so a Swimmer
	-- who won (or survived to a draw) kept a full water bar over the hotbar all through the lobby, even after a kit swap.
	hasMeter = (type(m) == "number" and m > 0) and pl:GetAttribute("InRound") == true
	if hasMeter then
		waterBar.Visible = true
		if not wasVisible then shownMeter = m end -- snap to full when the meter (re)appears (no fill-up glitch)
	else
		waterBar.Visible = false
		shownMeter = 0
		waterFill.Size = UDim2.new(0, 0, 1, 0)
	end
end
pl:GetAttributeChangedSignal("WaterMeter"):Connect(refreshWater)
pl:GetAttributeChangedSignal("InRound"):Connect(refreshWater) -- v277
refreshWater()

-- ===== AIR-WALK METER (Keyboard Warrior) — same style, keyboard vibe =====
local airMax = 4
local airBar = Instance.new("Frame")
airBar.Name = "AirMeter"
airBar.AnchorPoint = Vector2.new(0.5, 1)
airBar.Position = UDim2.new(0.5, 0, 1, -98)
airBar.Size = UDim2.fromOffset(360, 18)
airBar.BackgroundColor3 = Color3.fromRGB(18, 14, 38)
airBar.BackgroundTransparency = 0.15
airBar.BorderSizePixel = 0
airBar.Visible = false
airBar.ClipsDescendants = true
airBar.ZIndex = 15
airBar.Parent = screen
local ac = Instance.new("UICorner") ac.CornerRadius = UDim.new(1, 0) ac.Parent = airBar
local as = Instance.new("UIStroke") as.Thickness = 3 as.Color = INK as.Parent = airBar

local airFill = Instance.new("Frame")
airFill.Name = "Fill"
airFill.AnchorPoint = Vector2.new(0, 0.5)
airFill.Position = UDim2.new(0, 0, 0.5, 0)
airFill.Size = UDim2.fromScale(1, 1)
airFill.BackgroundColor3 = Color3.fromRGB(120, 230, 190)
airFill.BorderSizePixel = 0
airFill.ZIndex = 16
airFill.Parent = airBar
local afc = Instance.new("UICorner") afc.CornerRadius = UDim.new(1, 0) afc.Parent = airFill
local agrad = Instance.new("UIGradient")
agrad.Color = ColorSequence.new(Color3.fromRGB(170, 250, 210), Color3.fromRGB(40, 190, 150))
agrad.Rotation = 90
agrad.Parent = airFill
local agloss = Instance.new("Frame")
agloss.Size = UDim2.new(1, 0, 0.45, 0)
agloss.BackgroundColor3 = WHITE
agloss.BackgroundTransparency = 0.72
agloss.BorderSizePixel = 0
agloss.ZIndex = 17
agloss.Parent = airFill

local shownAir = 0
local hasAir = false
local function refreshAir()
	local m = pl:GetAttribute("AirMeter")
	local walking = pl:GetAttribute("AirWalking") == true
	local kit = pl:GetAttribute("CurrentKit") or "Default"
	local isKw = (kit == "Keyboard Warrior")

	-- Update button active highlight when toggled
	if isKw and btn.Visible then
		if walking then
			btn.BackgroundColor3 = rgb(40, 180, 140)
			s.Color = rgb(150, 255, 220)
		else
			btn.BackgroundColor3 = rgb(90, 70, 160)
			s.Color = INK
		end
	end

	-- Show only while air-walking, or while refilling until full
	local shouldShow = isKw and pl:GetAttribute("InRound") == true and (walking or (type(m) == "number" and m > 0 and m < airMax - 0.05))
	local wasVisible = hasAir
	hasAir = shouldShow
	if shouldShow then
		airBar.Visible = true
		if not wasVisible then shownAir = type(m) == "number" and m or airMax end
	else
		airBar.Visible = false
		shownAir = 0
		airFill.Size = UDim2.new(0, 0, 1, 0)
	end
end
pl:GetAttributeChangedSignal("AirWalking"):Connect(refreshAir)
pl:GetAttributeChangedSignal("AirMeter"):Connect(refreshAir)
pl:GetAttributeChangedSignal("CurrentKit"):Connect(refreshAir)
pl:GetAttributeChangedSignal("InRound"):Connect(refreshAir)
refreshAir()

local cooldownUntil = 0
local cooldownDur = 1
local cooldownLabel = nil
local currentKit = nil
local cooldownByKit = {}
local function selectKitCooldown(kit)
 local state = cooldownByKit[kit]
 cooldownUntil = state and state.untilTime or 0
 cooldownDur = state and state.duration or 1
 cooldownLabel = state and state.label or nil
 if cooldownUntil <= os.clock() then
  cd.Visible = false
  cd.Size = UDim2.new(1, 0, 1, 0)
  cdText.Size = UDim2.new(1, 0, 1, 0)
  cdText.Text = ""
 end
end

local function refreshKit()
	local kit = pl:GetAttribute("CurrentKit") or "Default"
	if currentKit ~= kit then selectKitCooldown(kit) end
	currentKit = kit
	local def = KitAbilities[kit]
	local inRound = pl:GetAttribute("InRound") == true
	if def then
		icon.Text = "" -- v237: was def.emoji (Roblox emoji); KitIcon / KitAbilitySkin art shows instead
		-- [lane C] SOPActionHUD: on touch the HUD's BLESSING button replaces this square
		btn.Visible = inRound and not (UIS.TouchEnabled and pg:FindFirstChild("SOPActionHUD") ~= nil)
		ttLabel.Text = "<b>"..def.name.."</b>\n"..(def.desc or "")
	else
		btn.Visible = false
	end
end

local cam = workspace.CurrentCamera
local tryGrappleAtScreen -- defined below
local padLast -- v355, defined below
local showFail -- defined below
-- v56: Judas teleports behind the player you're AIMING at (mouse on PC, screen centre on touch/console); the server
-- already checked range and falls back to the nearest. The client used to send no target, so it was always the nearest.
-- v355: was the last input a controller? (a console before any input counts as one)
function padLast()
	local ok, t = pcall(function() return UIS:GetLastInputType() end)
	if ok and t then
		local n = t.Name
		if string.sub(n, 1, 7) == "Gamepad" then return true end
		if n ~= "None" then return false end
	end
	return UIS.GamepadEnabled and not UIS.KeyboardEnabled and not UIS.TouchEnabled
end
local function aimedUserId()
	local char = pl.Character
	local vs = cam.ViewportSize
	local x, y = vs.X / 2, vs.Y * 0.42
	if UIS.MouseEnabled and not UIS.TouchEnabled and not padLast() then -- v355: a controller player aims with the screen centre
		local mp = UIS:GetMouseLocation()
		x, y = mp.X, mp.Y
	end
	local ray = cam:ViewportPointToRay(x, y)
	local params = RaycastParams.new()
	params.FilterType = Enum.RaycastFilterType.Exclude
	params.FilterDescendantsInstances = { char }
	local hit = workspace:Raycast(ray.Origin, ray.Direction * 300, params)
	local m = hit and hit.Instance and hit.Instance:FindFirstAncestorOfClass("Model")
	local p = m and Players:GetPlayerFromCharacter(m)
	return (p and p ~= pl) and p.UserId or nil
end

local function tryUse()
	if not currentKit or not KitAbilities[currentKit] then return end
	if os.clock() < cooldownUntil then return end
	local kind = KitAbilities[currentKit].kind
	if kind == "grapple" then
		-- v56: the on-screen button (phones) swings at where the camera looks; it used to send no target and nothing happened
		local vs = cam.ViewportSize
		if tryGrappleAtScreen and not tryGrappleAtScreen(vs.X / 2, vs.Y * 0.42) then
			-- v295 (bug lab): on phones this square is hidden (the action HUD's BLESSING button replaces it), so its
			-- "Aim at a surface!" toast was never seen; show it on the button the player actually pressed
			local hud = _G.SOPActionHUD
			if not btn.Visible and hud and hud.toast then hud.toast("Aim at a surface!") elseif showFail then showFail("Aim at a surface!") end
		end
		return
	end
	if kind == "judas" then
		local ok, uid = pcall(aimedUserId)
		remote:FireServer(ok and uid or nil)
		return
	end
	-- SOP v350: the Tank's Belly Flop: a phone's hold-and-drag on the BLESSING button already aimed it (TankAim); a click on this
	-- square is a quick tap = flop forward
	if kind == "bellyflop" and _G.SOPTankAim and _G.SOPTankAim.fromButton then _G.SOPTankAim.fromButton() return end
	-- SOP v389: Infinity's Hollow Singularity is hold-to-charge (StarterPlayerScripts.InfinitySingularity owns the hold); a plain click = a tap shot
	if kind == "singularity" and _G.SOPInfinitySingularity then _G.SOPInfinitySingularity.fromButton() return end
	if kind == "stasis" and _G.SOPTemporalStasis then _G.SOPTemporalStasis.use() return end -- SOP v390: Chronos's Temporal Stasis (StarterPlayerScripts.TemporalStasis)
	remote:FireServer()
end

-- [lane C] the mobile action HUD's BLESSING button uses this exact path (grapple aim, Judas target, cooldown gate)
_G.SOPKitAbility = { use = function() tryUse() end, kit = function() return currentKit end }
pg.ChildAdded:Connect(function(c) if c.Name == "SOPActionHUD" then task.defer(refreshKit) end end)

-- ===== WEB SWINGER (Web Shooter) — click a surface within range to swing =====
function tryGrappleAtScreen(sx, sy)
	if not currentKit or not KitAbilities[currentKit] then return end
	if KitAbilities[currentKit].kind ~= "grapple" then return false end
	if os.clock() < cooldownUntil then return false end
	local char = pl.Character
	local root = char and char:FindFirstChild("HumanoidRootPart")
	if not root then return false end
	local range = KitAbilities[currentKit].range or 160
	local ray = cam:ViewportPointToRay(sx, sy)
	local params = RaycastParams.new()
	params.FilterType = Enum.RaycastFilterType.Exclude
	params.FilterDescendantsInstances = { char }
	local result = workspace:Raycast(ray.Origin, ray.Direction * range, params)
	if not result then return false end
	if (result.Position - root.Position).Magnitude > range then return false end
	remote:FireServer(nil, result.Position)
	return true
end

-- v80 (Tab): the tooltip used to stay up on its own after the button hid (round over / eliminated while hovering), and on
-- phones a tap fires MouseEnter with no MouseLeave, so it stuck there. It now hides with the button and, on touch, after 2.5 s.
local ttSeq = 0
btn.MouseEnter:Connect(function()
	if not btn.Visible then return end
	tooltip.Visible = true
	ttSeq += 1
	local my = ttSeq
	if UIS.TouchEnabled then
		task.delay(2.5, function() if my == ttSeq then tooltip.Visible = false end end)
	end
end)
btn.MouseLeave:Connect(function() ttSeq += 1 tooltip.Visible = false end)
btn:GetPropertyChangedSignal("Visible"):Connect(function()
	if not btn.Visible then ttSeq += 1 tooltip.Visible = false end
end)
btn.MouseButton1Click:Connect(tryUse)
-- v56: on touch screens, a tap on the world swings (Web Shooter); taps on buttons / the thumbstick are "processed"
UIS.TouchTap:Connect(function(positions, processed)
	if processed or not positions or not positions[1] then return end
	if currentKit and KitAbilities[currentKit] and KitAbilities[currentKit].kind == "grapple" then
		local p = positions[1]
		tryGrappleAtScreen(p.X, p.Y)
	end
end)
UIS.InputBegan:Connect(function(input, processed)
	if processed then return end
	if input.KeyCode == Enum.KeyCode.Q then
		-- For Seraph, Q is the FLIGHT toggle (Flight system), not the kit ability.
		if currentKit == "Seraph" then return end
		-- Web Shooter is click-to-swing, not a Q ability.
		if currentKit and KitAbilities[currentKit] and KitAbilities[currentKit].kind == "grapple" then return end
		-- SOP v350: the Tank's Belly Flop is hold-to-aim; StarterPlayerScripts.TankAim handles Q down / up itself
		if currentKit and KitAbilities[currentKit] and KitAbilities[currentKit].kind == "bellyflop" and _G.SOPTankAim then return end
		if currentKit and KitAbilities[currentKit] and KitAbilities[currentKit].kind == "singularity" and _G.SOPInfinitySingularity then return end -- SOP v389
		tryUse()
	end
	-- v355: controller Y = the blessing, exactly like Q (Tank: TankAim owns Y for hold-to-aim; Seraph: her Flight script owns Y)
	if input.KeyCode == Enum.KeyCode.ButtonY then
		if GuiService.SelectedObject ~= nil then return end
		if not currentKit or not KitAbilities[currentKit] then return end
		if currentKit == "Seraph" then return end
		if KitAbilities[currentKit].kind == "bellyflop" and _G.SOPTankAim then return end
		if KitAbilities[currentKit].kind == "singularity" and _G.SOPInfinitySingularity then return end -- SOP v389
		tryUse()
		return
	end
	-- left click = swing (Web Shooter) when not clicking the GUI
	if input.UserInputType == Enum.UserInputType.MouseButton1 then
		if currentKit and KitAbilities[currentKit] and KitAbilities[currentKit].kind == "grapple" then
			local mp = UIS:GetMouseLocation()
			tryGrappleAtScreen(mp.X, mp.Y)
		end
	end
end)

-- v355: the key cap reads "Y" (Xbox yellow) after controller input, "Q" otherwise. KitAbilitySkin finds this label by its text
-- "Q" when it styles the button, so the first switch waits until the skin has run (or 3 s).
local PAD_Y = rgb(255, 205, 60)
local hintReady = false
local function applyHint()
	local pad = padLast()
	local want = pad and "Y" or "Q"
	if keyLbl.Text ~= want then keyLbl.Text = want end
	local col = pad and PAD_Y or WHITE
	if keyLbl.TextColor3 ~= col then keyLbl.TextColor3 = col end
end
task.spawn(function()
	local t0 = os.clock()
	while not btn:GetAttribute("SopSkin") and os.clock() - t0 < 3 do task.wait(0.1) end
	task.wait()
	hintReady = true
	applyHint()
end)
UIS.LastInputTypeChanged:Connect(function() if hintReady then applyHint() end end)

local TweenService = game:GetService("TweenService")
-- v44: when an ability fails the server refunds the cooldown (duration 0) and sends a reason, shown above the button
local failToast = Instance.new("TextLabel")
failToast.Name = "AbilityFailToast"
failToast.AnchorPoint = Vector2.new(0.5, 1)
failToast.Position = UDim2.new(0.5, 0, 0, -10)
failToast.Size = UDim2.fromOffset(190, 30)
failToast.BackgroundTransparency = 1
failToast.Font = Enum.Font.FredokaOne
failToast.TextSize = 20
failToast.TextColor3 = rgb(255, 90, 90)
failToast.TextStrokeColor3 = INK
failToast.TextStrokeTransparency = 0
failToast.Text = ""
failToast.Visible = false
failToast.ZIndex = 22 -- v409: above the hover tooltip (20/21)
failToast.Parent = btn
local toastSeq = 0
function showFail(msg)
	toastSeq += 1
	local my = toastSeq
	-- v409 (the owner 4:46 PM, bug #1 "Infinity cooldown shows a 9"): the hover tooltip sat right on top of this toast, so when
	-- Infinity's charge was cancelled by a hit the player saw only a dark button with a 4 under the mouse pointer (read as a "9")
	-- and never the red "Interrupted!". The tooltip now steps aside whenever a toast shows, and the toast draws above it.
	ttSeq += 1
	tooltip.Visible = false
	failToast.Text = msg
	failToast.TextTransparency = 0
	failToast.TextStrokeTransparency = 0
	failToast.Visible = true
	task.delay(1.4, function()
		if my ~= toastSeq then return end
		TweenService:Create(failToast, TweenInfo.new(0.15), { TextTransparency = 1, TextStrokeTransparency = 1 }):Play()
		task.delay(0.32, function() if my == toastSeq then failToast.Visible = false end end)
	end)
end

-- v56: Glide (Seraph's button) runs here, on the client that owns the character. The server's old velocity writes on a
-- player-owned character didn't apply. Same rule as before: falling is capped at -2 studs/s for the glide's duration.
local glideUntil = 0
local function startGlide(dur)
	glideUntil = os.clock() + dur
	task.spawn(function()
		while os.clock() < glideUntil do
			local char = pl.Character
			local root = char and char:FindFirstChild("HumanoidRootPart")
			if not root or pl:GetAttribute("InRound") ~= true then break end
			local v = root.AssemblyLinearVelocity
			if v.Y < -2 then root.AssemblyLinearVelocity = Vector3.new(v.X, -2, v.Z) end
			RunService.Heartbeat:Wait()
		end
	end)
end
remote.OnClientEvent:Connect(function(kitName, duration, failMsg, label)
 local key = type(kitName) == "string" and kitName or currentKit
 if key then
  cooldownByKit[key] = {
   untilTime = os.clock() + (duration or 1),
   duration = math.max(duration or 1, 0.05),
   label = (type(label) == "string" and label ~= "") and label or nil,
  }
 end
 if key ~= currentKit then return end
	if (duration or 0) > 0 and kitName and KitAbilities[kitName] and KitAbilities[kitName].kind == "glide" then
		startGlide(KitAbilities[kitName].duration or 4)
	end
	cooldownUntil = os.clock() + (duration or 1)
	cooldownDur = math.max(duration or 1, 0.05) -- v55: never divide by a 0 s cooldown
	cooldownLabel = (type(label) == "string" and label ~= "") and label or nil
	-- v411 (bug #1, the "9" blip): put the overlay in its first-frame state right now (full, the starting number), so the
	-- first frame drawn never shows the last cycle's leftovers (a thin sliver + its last number, e.g. "1" or "9")
	if (duration or 0) > 0 then
		cd.Size = UDim2.new(1, 0, 1, 0)
		cdText.Size = UDim2.new(1, 0, 1, 0)
		cdText.TextScaled = cooldownLabel ~= nil
		cdText.Text = cooldownLabel or string.format("%.0f", math.ceil(duration))
	end
	if type(failMsg) == "string" and failMsg ~= "" then showFail(failMsg) end
end)

RunService.RenderStepped:Connect(function(dt)
	-- smooth water meter (server updates the attribute in steps; we ease it)
	if hasMeter then
		local target = pl:GetAttribute("WaterMeter") or 0
		-- ease toward the target quickly but visibly smoothly
		shownMeter = shownMeter + (target - shownMeter) * math.clamp(dt * 12, 0, 1)
		if math.abs(shownMeter - target) < 0.005 then shownMeter = target end
		waterFill.Size = UDim2.new(math.clamp(shownMeter / meterMax, 0, 1), 0, 1, 0)
	end

	if hasAir then
		local target = pl:GetAttribute("AirMeter") or 0
		shownAir = shownAir + (target - shownAir) * math.clamp(dt * 12, 0, 1)
		if math.abs(shownAir - target) < 0.005 then shownAir = target end
		airFill.Size = UDim2.new(math.clamp(shownAir / airMax, 0, 1), 0, 1, 0)
	end

	local remain = cooldownUntil - os.clock()
	if remain > 0 then
		cd.Visible = true
		local f = cooldownLabel and 1 or math.clamp(remain / cooldownDur, 0.02, 1) -- v407: a label keeps the overlay full
		cd.Size = UDim2.new(1, 0, f, 0)
		-- v55: keep the countdown number centred on the button (it used to ride the shrinking overlay up to the top edge)
		cdText.Size = UDim2.new(1, 0, 1 / f, 0)
		cdText.TextScaled = cooldownLabel ~= nil
		cdText.Text = cooldownLabel or string.format("%.0f", math.ceil(remain))
	elseif cd.Visible then
		-- v411: clear on the way out too, so nothing stale is left for the next cooldown's first frame
		cd.Visible = false
		cd.Size = UDim2.new(1, 0, 1, 0)
		cdText.Size = UDim2.new(1, 0, 1, 0)
		cdText.Text = ""
	end
end)

pl:GetAttributeChangedSignal("CurrentKit"):Connect(refreshKit)
pl:GetAttributeChangedSignal("InRound"):Connect(refreshKit)
pl.ChildAdded:Connect(function(ch)
	if ch.Name == "leaderstats" then task.defer(refreshKit) end
end)
task.defer(refreshKit)
````

## s0466-part-1

Path: `StarterPlayer/StarterPlayerScripts/KitMorphCamera.client.lua`

Class: LocalScript. Source line 1; part 1 of 1. Full script SHA-256: `4325cd12436455eb6d98f3518c1f41e067db7ee8be604b3888de51aca896ded9`.

````lua
-- KitMorphCamera — re-points the camera when the server swaps our character into a kit morph.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local player = Players.LocalPlayer
local event = ReplicatedStorage:WaitForChild("KitMorphCamera", 10)
if not event then return end

event.OnClientEvent:Connect(function(newChar)
	if not newChar or player.Character ~= newChar then return end
	local hum = newChar:WaitForChild("Humanoid", 5)
	local cam = workspace.CurrentCamera
	if hum and cam and player.Character == newChar then
		cam.CameraSubject = hum
	end
end)
````

## s0467-part-1

Path: `StarterPlayer/StarterPlayerScripts/KnockFeelClient.client.lua`

Class: LocalScript. Source line 1; part 1 of 1. Full script SHA-256: `ac9dc2131b882c15947cc6e6eb6297fb52957c81bc7fb75e05228cccb5da91cc`.

````lua
-- Server-confirmed item impact paint. No new GUI, uploads, damage or input authority.
local RS=game:GetService("ReplicatedStorage")
local Players=game:GetService("Players")
local RunService=game:GetService("RunService")
local Debris=game:GetService("Debris")
local player=Players.LocalPlayer
local IS=RS:WaitForChild("ItemSystem")
local FX=require(IS:WaitForChild("LabFX"))
local Feel=require(IS:WaitForChild("ItemFeel"))
local Anims=require(IS:WaitForChild("ItemAnims"))
local tumble=setmetatable({},{__mode="k"})
local impacts=setmetatable({},{__mode="k"})
local function on()
 local v=RS:FindFirstChild("KnockFeelNov12")
 return v and v:IsA("BoolValue") and v.Value==true
end
local function setting(name) return player:GetAttribute(name) end
local function trail(root,pct)
 if setting("DisableVisualEffects")==true or setting("LowDetailMode")==true then return end
 for _,n in ipairs({"KnockFeelTrail","KnockFeelTrailA","KnockFeelTrailB"}) do local old=root:FindFirstChild(n) if old then old:Destroy() end end
 local a=Instance.new("Attachment");a.Name="KnockFeelTrailA";a.Position=Vector3.new(-.65,0,0);a.Parent=root
 local b=Instance.new("Attachment");b.Name="KnockFeelTrailB";b.Position=Vector3.new(.65,0,0);b.Parent=root
 local t=Instance.new("Trail");t.Name="KnockFeelTrail";t.Attachment0=a;t.Attachment1=b
 t.Lifetime=.12+.2*math.clamp(pct/200,0,1);t.MinLength=.08;t.FaceCamera=true
 t.Color=ColorSequence.new(Color3.new(1,1,1),Color3.fromRGB(255,190,100))
 t.Transparency=NumberSequence.new({NumberSequenceKeypoint.new(0,.35-.25*math.clamp(pct/200,0,1)),NumberSequenceKeypoint.new(1,1)})
 t.Parent=root
 task.delay(.55,function() if t.Parent then t.Enabled=false end end)
 Debris:AddItem(t,1);Debris:AddItem(a,1);Debris:AddItem(b,1)
end
local function sameCF(a,b) return (a.Position-b.Position).Magnitude<.0001 and (a.LookVector-b.LookVector).Magnitude<.0001 and (a.UpVector-b.UpVector).Magnitude<.0001 end
local function spin(model,root,delay,heavy)
 if setting("ReducedMotion")==true then return end
 local torso=model:FindFirstChild("Torso") or model:FindFirstChild("LowerTorso")
 local joint=root:FindFirstChild("RootJoint") or (torso and torso:FindFirstChild("Root"))
 if not joint or not joint:IsA("Motor6D") then return end
 local prior=tumble[joint]
 if prior then prior.cancelled=true end
 local state={base=prior and prior.base or joint.C0,expected=joint.C0};tumble[joint]=state
 local conn
 local function finish()
  if conn then conn:Disconnect();conn=nil end
  if tumble[joint]==state then
   tumble[joint]=nil
   if joint.Parent and sameCF(joint.C0,state.last or state.expected) then joint.C0=state.base end
  end
 end
 state.finish=finish
 task.delay(delay,function()
  if state.cancelled or setting("ReducedMotion")==true or not on() or not joint.Parent or not model.Parent then finish();return end
  if not sameCF(joint.C0,state.expected) then if tumble[joint]==state then tumble[joint]=nil end return end
  local t0=os.clock()
  conn=RunService.RenderStepped:Connect(function()
   if state.cancelled or setting("ReducedMotion")==true or not on() or not joint.Parent or not model.Parent then finish();return end
   if state.last and not sameCF(joint.C0,state.last) then finish();return end
   -- POLISH: a heavy hit (item power 40+, or 100%+) is a real tumble: a full forward flip over 0.5 s with a roll, not the
   -- 0.32 s sideways twist. Cosmetic only (the root joint's C0); the body's physics are untouched.
   local k=math.clamp((os.clock()-t0)/(heavy and .5 or .32),0,1)
   if k>=1 then finish();return end
   if heavy then
    state.last=state.base*CFrame.Angles(-k*math.pi*2,0,math.sin(k*math.pi)*.5)
   else
    state.last=state.base*CFrame.Angles(math.sin(k*math.pi)*.6,0,k*math.pi*2)
   end
   joint.C0=state.last
   state.last=joint.C0
  end)
 end)
end
player:GetAttributeChangedSignal("ReducedMotion"):Connect(function()
 if setting("ReducedMotion")~=true then return end
 for _,state in pairs(tumble) do
  state.cancelled=true
  if state.finish then state.finish() end
 end
end)

RS:WaitForChild("ItemRemotes"):WaitForChild("ItemFX").OnClientEvent:Connect(function(kind,model,pos,dir,ownerId,pct,hold,power,movement)
 if kind~="knockFeel" or not on() or not model or not model.Parent then return end
 local root=model:FindFirstChild("HumanoidRootPart");local hum=model:FindFirstChildOfClass("Humanoid")
 if not root or not hum or hum.Health<=0 then return end
 impacts[model]=(impacts[model] or 0)+1;local seq=impacts[model]
 local torso=model:FindFirstChild("Torso") or model:FindFirstChild("LowerTorso")
 local joint=root:FindFirstChild("RootJoint") or (torso and torso:FindFirstChild("Root"))
 local prior=joint and tumble[joint]
 if prior then prior.cancelled=true;if prior.last and sameCF(joint.C0,prior.last) then joint.C0=prior.base end;tumble[joint]=nil end
 pct=math.clamp(tonumber(pct) or 0,0,999);hold=math.clamp(tonumber(hold) or .05,.05,.2)
 if setting("DisableVisualEffects")~=true and setting("ScreenFlash")~=false then
  Feel.flash(model,Color3.fromRGB(255,77,87),4/60,0)
 end
 if setting("ReducedMotion")~=true then
  if model==player.Character or not Players:GetPlayerFromCharacter(model) then
   local localDir=root.CFrame:VectorToObjectSpace(dir)
   local tr=Anims.play(hum,localDir.Z>0 and "N11HitFront" or "N11HitBack",.025)
   if tr then tr.Priority=Enum.AnimationPriority.Action4;task.delay(hold+.32,function() if tr.IsPlaying then tr:Stop(.08) end end) end
   Feel.hitstop(model,hold)
  end
  if ownerId==player.UserId and player.Character and player.Character~=model then Feel.hitstop(player.Character,hold) end
 end
 if model==player.Character or ownerId==player.UserId then FX.shake(math.clamp(.45+pct/100,.45,2.8),.14+.04*math.clamp(pct/200,0,1)) end
 task.delay(hold,function()
  if impacts[model]~=seq or not on() or not root.Parent or not model.Parent or hum.Health<=0 then return end
  local cam=game:GetService("Workspace").CurrentCamera
  if not cam or (root.Position-cam.CFrame.Position).Magnitude>300 then return end
  trail(root,pct)
 end)
 if (pct>=100 or (tonumber(power) or 0)>=40) and not movement then spin(model,root,hold,(tonumber(power) or 0)>=40 or pct>=150) end
end)
````

