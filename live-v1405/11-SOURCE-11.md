# v1405 source pack 11

Dated Nov 29, 2026 reference, exported Nov 29. Not the current game. Redacted placeholders must never be deployed. These are excerpts from separate scripts, not one executable file. Use the script index to find every part and its original path. No code has been changed.

## s0163-part-1

Path: `ServerScriptService/GlobalLuck.server.lua`

Class: Script. Source line 1; part 1 of 1. Full script SHA-256: `5668f33fda5e65ae2d97872dd722d34d2704778c710fe64df8b6c61b7a901f54`.

````lua
-- GlobalLuck (Tab, Oct 2026; v13): starts ServerScriptService.GlobalLuckService, which owns the world-wide
-- Global 2x Luck timer (developer product, +1 hour per buy, shared by every server via MemoryStore + MessagingService)
-- and sets workspace.GlobalLuck2x / GlobalLuckEndsAt + ReplicatedStorage.GlobalLuckEndsAt. See that module.
local SSS = game:GetService("ServerScriptService")
require(SSS:WaitForChild("GlobalLuckService")).start()
````

## s0164-part-1

Path: `ServerScriptService/GlobalLuckService.lua`

Class: ModuleScript. Source line 1; part 1 of 1. Full script SHA-256: `b060b640481984467e892d1073a1a78ad4fd3e77fdce6c50fb61b0f43859fb68`.

````lua
-- GlobalLuckService (Tab, Oct 10 2026, shop v13): the SERVER side of Global 2x Luck.
-- Global 2x Luck is a repeatable developer product (ShopConfig.Products.Global2xLuck1h). Every purchase adds
-- ShopConfig.GlobalLuck.Seconds (1 hour) to ONE world-wide end time shared by every server of the game:
--   * the end time lives in MemoryStoreService (sorted map "GlobalLuck", key "GlobalLuckEnd"), value
--     { endsAt = unix seconds, ids = { recent PurchaseIds } } -> new end = max(now, current end) + 3600 (buys stack);
--   * the write is one atomic UpdateAsync, and a PurchaseId already in ids is never applied twice (idempotent across
--     servers, so a Roblox receipt retry that lands on another server cannot add a second hour);
--   * after a write the server broadcasts on MessagingService topic "GlobalLuck" so other servers update at once,
--     and every server also re-reads the store every ~30 s as a fallback.
-- While now < endsAt, workspace attribute GlobalLuck2x = true (KitHandler doubles LEGENDARY/MYTHICAL/CELESTIAL for
-- everyone in the server). Clients read the end time from ReplicatedStorage.GlobalLuckEndsAt (NumberValue, unix
-- seconds; compare with workspace:GetServerTimeNow()) and the workspace attribute GlobalLuckEndsAt.
-- Legacy: the old Global 2x Luck GAMEPASS (owner-in-server = luck) only counts when
-- ShopConfig.GlobalLuck.LegacyPassGivesServerLuck = true (off: the shop sells the product now).
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local Config = require(ReplicatedStorage:WaitForChild("ShopConfig"))
local GLC = Config.GlobalLuck or {}
local MAP_NAME = GLC.MemoryMap or "GlobalLuck"
local KEY = GLC.MemoryKey or "GlobalLuckEnd"
local TOPIC = GLC.Topic or "GlobalLuck"
local POLL = GLC.PollSeconds or 30
local KEEP_IDS = 60
local MAX_EXPIRY = 3888000 -- MemoryStore's 45-day cap

local S = {}
S.endsAt = 0
S.lastBuyer = ""
local started = false
local map = nil
local function getMap()
	if map then return map end
	local ok, m = pcall(function() return game:GetService("MemoryStoreService"):GetSortedMap(MAP_NAME) end)
	if ok then map = m end
	return map
end
local function now() return DateTime.now().UnixTimestamp end

local endsValue
local function legacyOwner()
	if not GLC.LegacyPassGivesServerLuck then return nil end
	for _, p in ipairs(Players:GetPlayers()) do
		if p:GetAttribute("Pass_Global2xLuck") == true then return p end
	end
	return nil
end

local expiryToken = 0
function S.refresh()
	local active = now() < S.endsAt
	local owner = legacyOwner()
	workspace:SetAttribute("GlobalLuck2x", active or owner ~= nil)
	workspace:SetAttribute("GlobalLuckEndsAt", S.endsAt)
	workspace:SetAttribute("GlobalLuckOwner", owner and owner.DisplayName or (active and S.lastBuyer or ""))
	if endsValue and endsValue.Value ~= S.endsAt then endsValue.Value = S.endsAt end
	-- flip off exactly when the hour runs out
	expiryToken += 1
	local my = expiryToken
	if active then
		task.delay(math.max(0.05, S.endsAt - now() + 0.05), function()
			if my == expiryToken then S.refresh() end
		end)
	end
end

-- take a newer end time from anywhere (store read, broadcast, our own write); never moves it backwards
function S.apply(endsAt, buyer)
	endsAt = tonumber(endsAt) or 0
	if endsAt > S.endsAt then
		S.endsAt = endsAt
		if type(buyer) == "string" and buyer ~= "" then S.lastBuyer = buyer end
		S.refresh()
		return true
	end
	return false
end

function S.active() return now() < S.endsAt end
function S.remaining() return math.max(0, S.endsAt - now()) end

-- Called by ProcessReceipt. Returns the new end time ONLY after the shared write succeeded; errors otherwise
-- (the receipt then returns NotProcessedYet and Roblox retries it).
-- In Studio without API access the store can't be reached; then (Studio only) the hour is applied to this server
-- so the effect can still be tried. A live server never grants without the write.
function S.extend(purchaseId, seconds, player)
	seconds = tonumber(seconds) or 3600
	purchaseId = tostring(purchaseId or "")
	local buyer = player and player.DisplayName or ""
	local m = getMap()
	local newEnd, already = nil, false
	local ok, err = pcall(function()
		assert(m, "MemoryStore unavailable")
		m:UpdateAsync(KEY, function(old)
			already = false
			old = type(old) == "table" and old or { endsAt = 0, ids = {} }
			local ids = type(old.ids) == "table" and old.ids or {}
			local cur = tonumber(old.endsAt) or 0
			if purchaseId ~= "" and table.find(ids, purchaseId) then
				already = true
				newEnd = cur
				return nil -- this purchase was already applied: no second hour
			end
			local t = DateTime.now().UnixTimestamp
			newEnd = math.max(t, cur) + seconds
			table.insert(ids, purchaseId)
			while #ids > KEEP_IDS do table.remove(ids, 1) end
			return { endsAt = newEnd, ids = ids, by = buyer }
		end, MAX_EXPIRY)
	end)
	if not ok or not newEnd then
		if RunService:IsStudio() then
			warn("[GlobalLuck] MemoryStore write failed in Studio (" .. tostring(err) .. "); applying to this server only")
			newEnd = math.max(now(), S.endsAt) + seconds
			S.apply(newEnd, buyer)
			return newEnd, false
		end
		error("GlobalLuck write failed: " .. tostring(err))
	end
	S.apply(newEnd, buyer)
	if not already then
		pcall(function()
			game:GetService("MessagingService"):PublishAsync(TOPIC, { endsAt = newEnd, by = buyer })
		end)
	end
	return newEnd, already
end

function S.poll()
	local m = getMap()
	if not m then return end
	local ok, v = pcall(function() return m:GetAsync(KEY) end)
	if ok and type(v) == "table" then S.apply(v.endsAt, v.by) end
end

function S.start()
	if started then return S end
	started = true
	endsValue = ReplicatedStorage:FindFirstChild("GlobalLuckEndsAt")
	if not (endsValue and endsValue:IsA("NumberValue")) then
		endsValue = Instance.new("NumberValue")
		endsValue.Name = "GlobalLuckEndsAt"
		endsValue.Parent = ReplicatedStorage
	end
	endsValue.Value = S.endsAt
	-- legacy gamepass owners (only when switched on)
	local function hook(p)
		p:GetAttributeChangedSignal("Pass_Global2xLuck"):Connect(S.refresh)
		S.refresh()
	end
	for _, p in ipairs(Players:GetPlayers()) do hook(p) end
	Players.PlayerAdded:Connect(hook)
	Players.PlayerRemoving:Connect(function() task.defer(S.refresh) end)
	S.refresh()
	-- live updates from other servers
	task.spawn(function()
		local ok, err = pcall(function()
			game:GetService("MessagingService"):SubscribeAsync(TOPIC, function(msg)
				local d = msg and msg.Data
				if type(d) == "table" then S.apply(d.endsAt, d.by) end
			end)
		end)
		if not ok then warn("[GlobalLuck] MessagingService subscribe failed: " .. tostring(err)) end
	end)
	-- fallback poll (also picks up a running hour when this server starts)
	task.spawn(function()
		while true do
			local okP, errP = pcall(S.poll) -- v68: one failed poll can't stop the global-luck refresh for good
			if not okP then warn("[GlobalLuck] v68: poll failed: " .. tostring(errP)) end
			task.wait(POLL)
		end
	end)
	return S
end

return S
````

## s0165-part-1

Path: `ServerScriptService/GroundItemSweeper.server.lua`

Class: Script. Source line 1; part 1 of 1. Full script SHA-256: `09bfa62aca12a4eaf34f210eb61b9b89782975cd3354f7c982456be80ce8abaf`.

````lua
-- GroundItemSweeper (Tab, Nov 8 2026, overnight job B; owner 12:32 AM: "items every 5 seconds is a good addition").
-- With an item every 5 s, round items reach the ground more often (a pickup past the 6-item cap is put back on the ground by
-- ItemCap, and three Tools could still be dropped). A Tool lying loose in the Workspace never went away before this.
--   * a loose Tool (a direct child of Workspace) despawns LIFE seconds after it lands there, with a short fade
--   * at most MAX loose Tools at once: past it the oldest goes first
--   * every loose Tool is cleared at intermission (the round is over)
--   * the three round Tools that were still droppable (Tide Wave, Pillar Pop, Gull Call) are made not droppable like the
--     other 80 (ServerStorage.Items), so a stray Backspace no longer throws one into the sea
-- Nothing else is touched: Tools held, in a Backpack, inside the centre loot orb, or in a bot's BotBackpack are not loose.
-- ROLLBACK: delete this script.
local Workspace = game:GetService("Workspace")
local SS = game:GetService("ServerStorage")
local SSS = game:GetService("ServerScriptService")

local LIFE = 25
local MAX = 8
local FADE = 0.6

do
	local items = SS:FindFirstChild("Items")
	if items then
		for _, t in ipairs(items:GetChildren()) do
			if t:IsA("Tool") and t.CanBeDropped then t.CanBeDropped = false end
		end
	end
end

local loose = {} -- array of { tool = Tool, at = os.clock() } oldest first
local function forget(tool)
	for i = #loose, 1, -1 do if loose[i].tool == tool then table.remove(loose, i) end end
end
local fading = {} -- tool -> this fade's original part transparencies
local function restoreFade(tool)
	local parts = fading[tool]
	if not parts then return end
	fading[tool] = nil
	for _, e in ipairs(parts) do pcall(function() e[1].Transparency = e[2] end) end
end
local function sweep(tool, why)
	forget(tool)
	if not (tool and tool.Parent == Workspace) then return end
	restoreFade(tool)
	-- a quick fade so it doesn't just blink out (only parts that were visible)
	local parts = {}
	for _, d in ipairs(tool:GetDescendants()) do
		if d:IsA("BasePart") and d.Transparency < 1 then table.insert(parts, { d, d.Transparency }) end
	end
	fading[tool] = parts
	task.spawn(function()
		local t0 = os.clock()
		while fading[tool] == parts and os.clock() - t0 < FADE and tool.Parent == Workspace do
			local k = (os.clock() - t0) / FADE
			for _, e in ipairs(parts) do e[1].Transparency = e[2] + (1 - e[2]) * k end
			task.wait(0.05)
		end
		if fading[tool] ~= parts then return end
		if tool.Parent == Workspace then
			fading[tool] = nil
			tool:Destroy()
		else
			restoreFade(tool)
		end
	end)
end
local function onAdded(c)
	if not c:IsA("Tool") then return end
	restoreFade(c)
	forget(c)
	local entry = { tool = c, at = os.clock() }
	table.insert(loose, entry)
	while #loose > MAX do
		local old = loose[1]
		sweep(old.tool, "cap")
	end
	task.delay(LIFE, function()
		if c.Parent == Workspace and table.find(loose, entry) then sweep(c, "life") end
	end)
end
Workspace.ChildAdded:Connect(onAdded)
Workspace.ChildRemoved:Connect(function(c) if c:IsA("Tool") then restoreFade(c) forget(c) end end)
for _, c in ipairs(Workspace:GetChildren()) do onAdded(c) end

local rse = SSS:FindFirstChild("RoundStateEvent") or SSS:WaitForChild("RoundStateEvent", 10)
if rse then
	rse.Event:Connect(function(state)
		if state == "Intermission" then
			for _, e in ipairs(table.clone(loose)) do sweep(e.tool, "intermission") end
		end
	end)
end
````

## s0166-part-1

Path: `ServerScriptService/HotPotatoServer.server.lua`

Class: Script. Source line 1; part 1 of 1. Full script SHA-256: `db8fd5ae74d1b1d6ed88e30a8fcf83e8232b85fd3fcd35b6f0804775067adbd1`.

````lua
-- HotPotatoServer (Tab, SOP Test, Oct 23 2026): HOT POTATO's blessing "Bomb Pass" (Poke directive #3: Bomb Maniac, ticking bomb,
-- 15-stud pass, 8 s fuse). Press the blessing (Q / BLESSING button) with someone within 15 studs: a lit bomb appears in your hand and
-- you throw it to the nearest player or bot (nobody that close = "No one in range!", nothing used). Whoever holds it can pass it on by
-- running into someone (no instant pass-back); a Hot Potato holding one can throw it again. When the 8 s fuse runs out it blows up on
-- whoever is holding it: they get blasted off (kill credit = whoever handed it to them), people right next to them get a smaller knock.
-- v419: it used to light first and wait for a second press; with spawn pillars ~40+ studs apart that blew owners off their own pillar.
-- Hooks: listens on ReplicatedStorage.UseKitAbility beside KitAbilityHandler (its kind "hotpotato" has no entry in that handler's
-- table, so the handler returns without doing anything); cooldown messages go back on the same remote the way TemporalStasisServer
-- does (KitAbilityUI / SOPActionHUD untouched). Fuse + flight wait out a Chronos freeze (SOPWorldClock). Knockback goes through
-- ItemHandler.push (shields, Tank weight and every item rule apply), with a plain impulse if that handle is missing.
-- Numbers: ReplicatedStorage.KitAbilities["Hot Potato"] (range, fuse, cooldown). Look: ServerStorage.HotPotatoBlessing.Bomb.
-- ROLLBACK: disable this script and restore KitAbilities from ServerStorage.SOPhotpotato_Removed.
-- v427 fix pass: a bomb that comes back to a Hot Potato can be thrown during his cooldown (cdSync), his button no longer flashes
-- "ready" after throwing someone else's bomb, and the holder's banner holds still during a Chronos freeze (HPBombLeft).
-- v426 copy: ServerStorage.SOPv427_Removed.HotPotatoServer_v426.
local Players = game:GetService("Players")
local RS = game:GetService("ReplicatedStorage")
local SSS = game:GetService("ServerScriptService")
local SS = game:GetService("ServerStorage")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")
local Workspace = game:GetService("Workspace")

local KIT = "Hot Potato"
local KitManager = require(SSS:WaitForChild("KitManager", 10))
local CombatUtil = require(SSS:WaitForChild("CombatUtil", 10))
local AntiCheat = require(SSS:WaitForChild("AntiCheat", 5))
local KitAbilities = require(RS:WaitForChild("KitAbilities", 10))
local KnockTag = nil
pcall(function() KnockTag = require(SSS:WaitForChild("KnockTag", 5)) end)
local WorldClock = nil
pcall(function() WorldClock = require(SSS:WaitForChild("SOPWorldClock", 5)) end)

local DEF = KitAbilities[KIT] or {}
local CFG = {
	RANGE = DEF.range or 15, FUSE = DEF.fuse or 8, COOLDOWN = DEF.cooldown or 16,
	TOUCH = 4.5, BOT_TOUCH = 5.5, WINDUP = 0.35, NO_PASSBACK = 1.5, PASS_COOL = 0.6, FLIGHT = 0.4, ARC = 4,
	HOLDER_POWER = 88, HOLDER_LIFT = 0.75, SPLASH_R = 8, SPLASH_POWER = 46, SPLASH_LIFT = 0.5,
	SCALE = 0.85,
}
local ANIM = { hold = "rbxassetid://90561316656933", raise = "rbxassetid://105768628908554", throw = "rbxassetid://137534543761710",
	sig = "rbxassetid://134109620723223" } -- v515 (Oct 27): sig = the new Hot Potato avatar's signature; v517: now his 3x self-bonk (old v515 throw sig 133993823755177) (only on his own avatar; anyone else passing a bomb keeps "throw")
local N11A = (function() local f = game:GetService("ReplicatedStorage"):FindFirstChild("AnimsNov11") return f ~= nil and f:IsA("BoolValue") and f.Value == true end)() -- Nov 11 (Tab, the owner "improve the animations ... everything"): the Blender-keyed bomb toss behind RS.AnimsNov11 (read at server start); false = the old clip, speed and start point exactly
local N11THROW, N11THROW15 = "rbxassetid://117700303253385", "rbxassetid://123043110454918" -- arm whips over and lets go at 0.12 s (the bomb leaves at 0.12 s)
local SND = { tick = "rbxassetid://7743999789", fuse = "rbxassetid://9114446852", boom = "rbxassetid://9117982785", throw = "rbxassetid://9126229490", light = "rbxassetid://9116422213" }

local abilityRemote = RS:WaitForChild("UseKitAbility", 30)
local function now() return os.clock() end
local function held(t0) if WorldClock and WorldClock.heldSince then local ok, s = pcall(WorldClock.heldSince, t0) if ok and type(s) == "number" then return s end end return 0 end
local function stopped() if WorldClock and WorldClock.stopped then local ok, s = pcall(WorldClock.stopped) return ok and s end return false end

local bombs = {} -- list of { owner, model, body, gui, label, holder, passer, prev, prevUntil, passCool, t0, flying, tracks, ownerCooled }
local readyAt = {} -- [Player] = os.clock() when the blessing is ready again
local HotPotato = { bombs = bombs, CFG = CFG }
_G.SOPHotPotato = HotPotato -- harness / live-smoke handle

local function sendCooldown(player, seconds, msg, label)
	if abilityRemote then pcall(function() abilityRemote:FireClient(player, KIT, seconds, msg, label) end) end
end
local function fighter(model)
	if typeof(model) ~= "Instance" or not model.Parent then return nil end
	local root = model:FindFirstChild("HumanoidRootPart")
	local hum = model:FindFirstChildOfClass("Humanoid")
	if not root or not hum or hum.Health <= 0 then return nil end
	local pl = Players:GetPlayerFromCharacter(model)
	if pl and (not pl:GetAttribute("InRound") or pl:GetAttribute("RoundFrozen")) then return nil end
	return root, hum, pl
end
local function remaining(b) return CFG.FUSE - (now() - b.t0 - held(b.t0)) end
local function bombOf(model) for _, b in ipairs(bombs) do if b.holder == model then return b end end return nil end
HotPotato.bombOf = bombOf
-- v427 (fix pass, sweep bugs 2 + G): a Hot Potato holding a bomb can always throw it. KitAbilityUI / SOPActionHUD (locked) gate
-- Q / the BLESSING button on the client's own cooldown clock, so a bomb that came back to him during his 16 s cooldown could not
-- be thrown (the banner said "Press Q"). Now, while he holds a bomb, the server tells his button it is ready; the moment the bomb
-- leaves his hands (throw, touch pass, blast) it shows his real remaining cooldown again. Throwing someone else's bomb no longer
-- flashes "ready" while his own cooldown runs. Server-side only; the press path below already threw a held bomb.
local function cdSync(model)
	local pl = typeof(model) == "Instance" and Players:GetPlayerFromCharacter(model)
	if not pl or not pl.Parent or KitManager:getKitName(pl) ~= KIT then return end
	local left = (readyAt[pl] or 0) - now()
	if left <= 0.05 then return end
	local b = bombOf(model)
	if b and not b.flying then sendCooldown(pl, 0.05, true) else sendCooldown(pl, left, true) end
end
HotPotato.cdSync = cdSync

-- ===== the bomb model =====
local function template()
	local f = SS:FindFirstChild("HotPotatoBlessing")
	return f and f:FindFirstChild("Bomb")
end
-- ===== VFX pass (task 1bcaddee, Oct 23 2026, the owner 1:36 PM "Improve visuals for ... hot potato"): look only =====
-- the lit bomb: bigger fuse sparks + a fuse flame, a smoke trail (it follows the bomb through the air), and a heat shell + glow
-- that build up as the fuse runs down and flash on every tick; the blast: layered fireball, two shock rings on the ground,
-- smoke puffs, flying debris and embers, sparks, and a screen shake + flash for players close by (HotPotatoFX client).
local hpFX = RS:FindFirstChild("HotPotatoFX")
if not hpFX then hpFX = Instance.new("RemoteEvent") hpFX.Name = "HotPotatoFX" hpFX.Parent = RS end
local function seqN(a, b) return NumberSequence.new(a, b) end
local function dressBomb(m, body)
	if not body then return end
	local spark = m:FindFirstChild("Bomb_Spark", true) or body
	local sp = spark:FindFirstChild("Sparks")
	if sp and sp:IsA("ParticleEmitter") then
		sp.Rate = math.max(sp.Rate, 45) sp.LightEmission = 1
		sp.Speed = NumberRange.new(4, 9) sp.Lifetime = NumberRange.new(0.25, 0.5)
		sp.Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.32), NumberSequenceKeypoint.new(1, 0) })
	end
	local att = Instance.new("Attachment") att.Name = "HPFxAtt" att.Parent = spark
	local fire = Instance.new("ParticleEmitter") fire.Name = "HPFuseFire"
	fire.Texture = "rbxasset://textures/particles/fire_main.dds"
	fire.Color = ColorSequence.new(Color3.fromRGB(255, 230, 120), Color3.fromRGB(255, 90, 20))
	fire.LightEmission = 1 fire.Size = seqN(0.55, 0.1) fire.Transparency = seqN(0.1, 1)
	fire.Lifetime = NumberRange.new(0.18, 0.3) fire.Rate = 40 fire.Speed = NumberRange.new(2, 4) fire.SpreadAngle = Vector2.new(25, 25)
	fire.EmissionDirection = Enum.NormalId.Top fire.Parent = att
	local smoke = Instance.new("ParticleEmitter") smoke.Name = "HPSmoke"
	smoke.Texture = "rbxasset://textures/particles/smoke_main.dds"
	smoke.Color = ColorSequence.new(Color3.fromRGB(90, 86, 84), Color3.fromRGB(40, 38, 38))
	smoke.Size = seqN(0.45, 1.8) smoke.Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.55), NumberSequenceKeypoint.new(1, 1) })
	smoke.Lifetime = NumberRange.new(0.8, 1.3) smoke.Rate = 22 smoke.Speed = NumberRange.new(1, 2.5) smoke.SpreadAngle = Vector2.new(30, 30)
	smoke.Acceleration = Vector3.new(0, 3, 0) smoke.RotSpeed = NumberRange.new(-60, 60) smoke.LockedToPart = false smoke.Parent = att
	local shell = Instance.new("Part") shell.Name = "HPHeat" shell.Shape = Enum.PartType.Ball shell.Material = Enum.Material.Neon
	shell.Color = Color3.fromRGB(255, 120, 30) shell.Size = body.Size * 1.14 shell.Transparency = 1
	shell.CanCollide = false shell.CanQuery = false shell.CanTouch = false shell.Massless = true shell.CastShadow = false
	shell.CFrame = body.CFrame shell.Parent = m
	local w = Instance.new("WeldConstraint") w.Part0 = body w.Part1 = shell w.Parent = shell
	local light = Instance.new("PointLight") light.Name = "HPHeatLight" light.Color = Color3.fromRGB(255, 120, 40) light.Range = 10 light.Brightness = 0.5 light.Parent = body
end
local function heatTick(b, left, step)
	local m = b.model
	if not m then return end
	local shell = m:FindFirstChild("HPHeat")
	local light = b.body and b.body:FindFirstChild("HPHeatLight")
	local frac = math.clamp(1 - left / CFG.FUSE, 0, 1)
	local col = Color3.fromRGB(255, 150, 40):Lerp(Color3.fromRGB(255, 30, 20), frac)
	if shell then
		local base = 1 - 0.5 * frac ^ 1.4
		shell.Color = col
		shell.Transparency = 0.12 + 0.25 * (1 - frac)
		TweenService:Create(shell, TweenInfo.new(math.max(0.1, step * 0.75), Enum.EasingStyle.Quad, Enum.EasingDirection.Out), { Transparency = base }):Play()
	end
	if light then
		light.Color = col light.Range = 10 + 10 * frac light.Brightness = 3 + 6 * frac
		TweenService:Create(light, TweenInfo.new(math.max(0.1, step * 0.75)), { Brightness = 0.6 + 2 * frac }):Play()
	end
	local spark = m:FindFirstChild("Bomb_Spark", true)
	local sp = spark and spark:FindFirstChild("Sparks")
	if sp then sp.Rate = 45 + 110 * frac end
	local att = spark and spark:FindFirstChild("HPFxAtt")
	local fire = att and att:FindFirstChild("HPFuseFire")
	if fire then fire.Rate = 40 + 60 * frac end
end
local function fxPart(name, shape, color, size, cf, mat, transp)
	local p = Instance.new("Part") p.Name = name p.Shape = shape or Enum.PartType.Ball p.Anchored = true p.CanCollide = false p.CanQuery = false p.CanTouch = false p.CastShadow = false
	p.Material = mat or Enum.Material.Neon p.Color = color p.Size = size p.CFrame = cf p.Transparency = transp or 0 p.Parent = Workspace
	return p
end
local function tw(p, t, props, style) TweenService:Create(p, TweenInfo.new(t, style or Enum.EasingStyle.Quad, Enum.EasingDirection.Out), props):Play() end

local function makeBomb()
	local tpl = template()
	local m
	if tpl then
		m = tpl:Clone()
	else
		m = Instance.new("Model")
		local p = Instance.new("Part") p.Name = "Bomb_Body" p.Shape = Enum.PartType.Ball p.Size = Vector3.new(1.4, 1.4, 1.4)
		p.Color = Color3.fromRGB(43, 45, 66) p.Material = Enum.Material.SmoothPlastic p.Parent = m m.PrimaryPart = p
	end
	m.Name = "SOPBlessingBomb"
	for _, p in ipairs(m:GetDescendants()) do
		if p:IsA("BasePart") then p.Anchored = false p.CanCollide = false p.CanQuery = false p.CanTouch = false p.Massless = true p.CastShadow = false end
	end
	if tpl and CFG.SCALE ~= 1 then pcall(function() m:ScaleTo(CFG.SCALE) end) end
	local body = m.PrimaryPart or m:FindFirstChild("Bomb_Body")
	pcall(dressBomb, m, body)
	local gui = body:FindFirstChild("Countdown")
	local label = gui and gui:FindFirstChild("Num", true)
	return m, body, gui, label
end
local function soundAt(part, id, vol, pitch)
	local s = Instance.new("Sound")
	s.SoundId = id s.Volume = vol or 0.6 s.PlaybackSpeed = pitch or 1
	s.RollOffMode = Enum.RollOffMode.InverseTapered s.RollOffMinDistance = 10 s.RollOffMaxDistance = 90
	s.Parent = part
	s:Play()
	s.Ended:Connect(function() s:Destroy() end)
	task.delay(6, function() if s.Parent then s:Destroy() end end)
	return s
end

-- ===== holding =====
local function stopTracks(b)
	for _, t in ipairs(b.tracks or {}) do pcall(function() t:Stop(0.15) end) end
	b.tracks = {}
end
local function playOn(model, id, looped, prio, fade)
	local hum = model and model:FindFirstChildOfClass("Humanoid")
	if not hum then return nil end
	local animator = hum:FindFirstChildOfClass("Animator")
	if not animator then return nil end
	local ok, track = pcall(function()
		local a = Instance.new("Animation") a.AnimationId = id
		local t = animator:LoadAnimation(a)
		t.Looped = looped and true or false
		t.Priority = prio or Enum.AnimationPriority.Action
		t:Play(fade or 0.12)
		return t
	end)
	return ok and track or nil
end
local function holdCF(model)
	-- in his right hand (raised by the hold anims); with an item out the item's own hold anim owns that arm, so the bomb floats
	-- over his head instead (readable for everyone either way). Bots / anything without a right arm: over the head too.
	local arm = model:FindFirstChild("Right Arm")
	local tool = model:FindFirstChildOfClass("Tool")
	if arm and arm:IsA("BasePart") and not tool then return arm, CFrame.new(0.05, -1.55, -0.1), "hand" end
	local head = model:FindFirstChild("Head")
	if head and head:IsA("BasePart") then return head, CFrame.new(0, 2.0, 0), "head" end
	local root = model:FindFirstChild("HumanoidRootPart")
	return root, CFrame.new(0, 3.3, 0), "head"
end
local function attach(b, model)
	local m = b.model
	for _, w in ipairs(b.body:GetChildren()) do if w.Name == "HPHold" then w:Destroy() end end
	m.Parent = model
	for _, p in ipairs(m:GetDescendants()) do if p:IsA("BasePart") then p.Anchored = false end end
	local part, off, mode = holdCF(model)
	if not part then return false end
	b.mode = mode
	b.body.CFrame = part.CFrame * off
	local w = Instance.new("Weld")
	w.Name = "HPHold" w.Part0 = part w.Part1 = b.body w.C0 = off w.C1 = CFrame.new()
	w.Parent = b.body
	stopTracks(b)
	if mode == "hand" then
		local r = playOn(model, ANIM.raise, false, Enum.AnimationPriority.Action2, 0.05)
		local h = playOn(model, ANIM.hold, true, Enum.AnimationPriority.Action, 0.15)
		b.tracks = { r, h }
	end
	return true
end
local function setHolder(b, model, passer)
	local old = b.holder
	if b.holder and b.holder.Parent then pcall(function() b.holder:SetAttribute("HPBombUntil", nil) b.holder:SetAttribute("HPBombOwn", nil) b.holder:SetAttribute("HPBombLeft", nil) end) end
	if b.holder then b.prev, b.prevUntil = b.holder, now() + CFG.NO_PASSBACK end -- (after a throw, throw() already set prev = the thrower)
	b.holder = model
	if passer then b.passer = passer end
	b.passCool = now() + CFG.PASS_COOL
	attach(b, model)
	pcall(function()
		model:SetAttribute("HPBombUntil", Workspace:GetServerTimeNow() + math.max(0, remaining(b)))
		model:SetAttribute("HPBombOwn", b.owner and b.owner.Character == model or false)
	end)
	if old and old ~= model then pcall(cdSync, old) end -- v427
	pcall(cdSync, model) -- v427
end
local function ownerPassed(b)
	if b.ownerCooled or not b.owner or not b.owner.Parent then return end
	b.ownerCooled = true
	local effCd = KitManager.effAbilityCooldown(b.owner, KIT, CFG.COOLDOWN)
	readyAt[b.owner] = now() + effCd
	sendCooldown(b.owner, effCd)
end
local function knockerOf(model)
	if typeof(model) ~= "Instance" then return nil end
	return Players:GetPlayerFromCharacter(model) or model
end

-- ===== cleanup / explosion =====
local function removeBomb(b, why)
	for i, o in ipairs(bombs) do if o == b then table.remove(bombs, i) break end end
	stopTracks(b)
	if b.holder and b.holder.Parent then pcall(function() b.holder:SetAttribute("HPBombUntil", nil) b.holder:SetAttribute("HPBombOwn", nil) b.holder:SetAttribute("HPBombLeft", nil) end) end
	if b.model and b.model.Parent then b.model:Destroy() end
	if b.holder then pcall(cdSync, b.holder) end -- v427: back to his real cooldown
	if b.owner and not b.ownerCooled and b.owner.Parent then -- he never got rid of it: the cooldown starts now
		b.ownerCooled = true
		local effCd = KitManager.effAbilityCooldown(b.owner, KIT, CFG.COOLDOWN)
		readyAt[b.owner] = now() + effCd
		sendCooldown(b.owner, effCd, true)
	end
end
local function push(root, dir, power, lift, knocker)
	local ih = rawget(_G, "SOPItemHandler")
	local kfBefore = (CombatUtil and CombatUtil.dmgPct) and CombatUtil.dmgPct(root.Parent) or nil -- KNOCKFIX Nov 10c
	if type(ih) == "table" and type(ih.push) == "function" then
		local ok, res = pcall(ih.push, root, dir, power, lift, knocker)
		if ok then return res end
	end
	local model = root.Parent
	if CombatUtil.isProtected(model) then return false end
	if knocker and KnockTag and not CombatUtil.isSelfKnock(model, knocker) then KnockTag:tag(model, knocker) end
	local flat = Vector3.new(dir.X, 0, dir.Z)
	flat = flat.Magnitude > 0.01 and flat.Unit or Vector3.new(1, 0, 0)
	local s = CombatUtil.knockbackScale(model)
	-- KNOCKFIX Nov 10c (Tab, the owner 10:18 PM Nov 10 'fix 2 1 and 3'; switch ReplicatedStorage.KnockFixNov10c, false = v1012 exactly)
	-- backup push: now x(1 + %/100) x KnockbackScale and adds % like every other push (Tank / Berserker / shields / Sloth as before)
	if CombatUtil and CombatUtil.kfFallbackMult then s *= CombatUtil.kfFallbackMult(model, power, kfBefore) end
	local bv = Instance.new("BodyVelocity")
	bv.Velocity = (flat * power + Vector3.new(0, power * lift, 0)) * s
	bv.MaxForce = Vector3.new(1e5, 1e5, 1e5) bv.P = 3000 bv.Parent = root
	game:GetService("Debris"):AddItem(bv, 0.4)
	return true
end
local function arenaCenter()
	local arena = Workspace:FindFirstChild("Arena")
	local mid = arena and arena:FindFirstChild("MiddlePillar")
	if mid then local ok, cf = pcall(function() return mid:GetPivot() end) if ok then return cf.Position end end
	return nil
end
local function flash(pos)
	-- the blast (VFX pass): white-hot core, orange fireball, dark-red outer burst, two shock rings on the ground, smoke puffs,
	-- debris + embers, sparks, the engine Explosion (no pressure) and a screen shake + flash for players close by
	local R = CFG.SPLASH_R
	local core = fxPart("HPBoom", Enum.PartType.Ball, Color3.fromRGB(255, 244, 200), Vector3.new(2, 2, 2), CFrame.new(pos))
	local ball = fxPart("HPBoomFire", Enum.PartType.Ball, Color3.fromRGB(255, 150, 30), Vector3.new(3, 3, 3), CFrame.new(pos), Enum.Material.Neon, 0.05)
	local outer = fxPart("HPBoomOuter", Enum.PartType.Ball, Color3.fromRGB(200, 30, 20), Vector3.new(4, 4, 4), CFrame.new(pos), Enum.Material.Neon, 0.35)
	tw(core, 0.22, { Size = Vector3.one * R * 1.5, Transparency = 1 })
	tw(ball, 0.45, { Size = Vector3.one * R * 2.6, Transparency = 1, Color = Color3.fromRGB(255, 80, 20) })
	tw(outer, 0.6, { Size = Vector3.one * R * 3.2, Transparency = 1 })
	local light = Instance.new("PointLight") light.Color = Color3.fromRGB(255, 150, 40) light.Range = 40 light.Brightness = 10 light.Parent = core
	-- ground under the blast
	local rp = RaycastParams.new() rp.FilterType = Enum.RaycastFilterType.Exclude
	local ex = { core, ball, outer } for _, pl in ipairs(Players:GetPlayers()) do if pl.Character then table.insert(ex, pl.Character) end end
	local bots = Workspace:FindFirstChild("Bots") if bots then table.insert(ex, bots) end
	rp.FilterDescendantsInstances = ex
	local g = Workspace:Raycast(pos, Vector3.new(0, -14, 0), rp)
	local gy = g and g.Position.Y + 0.25 or pos.Y - 2.5
	local ringCF = CFrame.new(pos.X, gy, pos.Z) * CFrame.Angles(0, 0, math.rad(90))
	local ring = fxPart("HPBoomRing", Enum.PartType.Cylinder, Color3.fromRGB(255, 220, 120), Vector3.new(0.35, 3, 3), ringCF)
	local ring2 = fxPart("HPBoomRing2", Enum.PartType.Cylinder, Color3.fromRGB(217, 4, 41), Vector3.new(0.3, 2, 2), ringCF, Enum.Material.Neon, 0.1)
	tw(ring, 0.5, { Size = Vector3.new(0.35, R * 4.5, R * 4.5), Transparency = 1 })
	task.delay(0.08, function() tw(ring2, 0.6, { Size = Vector3.new(0.3, R * 3.4, R * 3.4), Transparency = 1 }) end)
	-- a scorch on the ground
	local scorch = fxPart("HPScorch", Enum.PartType.Cylinder, Color3.fromRGB(30, 24, 22), Vector3.new(0.1, R * 1.6, R * 1.6), CFrame.new(pos.X, gy - 0.12, pos.Z) * CFrame.Angles(0, 0, math.rad(90)), Enum.Material.SmoothPlastic, 0.35)
	tw(scorch, 2.4, { Transparency = 1 }, Enum.EasingStyle.Linear)
	-- smoke puffs rising
	for i = 1, 7 do
		local a = math.rad(i * 51 + math.random(0, 30))
		local off = Vector3.new(math.cos(a), 0, math.sin(a)) * math.random(10, 30) / 10
		local s = fxPart("HPSmokePuff", Enum.PartType.Ball, Color3.fromRGB(70, 64, 62), Vector3.one * 3, CFrame.new(pos + off), Enum.Material.SmoothPlastic, 0.25)
		tw(s, 1.5 + math.random() * 0.5, { Size = Vector3.one * (7 + math.random() * 4), Transparency = 1, CFrame = CFrame.new(pos + off * 2 + Vector3.new(0, 6 + math.random() * 6, 0)) }, Enum.EasingStyle.Sine)
		task.delay(2.2, function() s:Destroy() end)
	end
	-- debris + embers flying out
	for i = 1, 12 do
		local ember = i % 3 == 0
		local d = Instance.new("Part") d.Name = "HPDebris" d.Anchored = false d.CanCollide = false d.CanQuery = false d.CanTouch = false d.CastShadow = false d.Massless = true
		d.Size = ember and Vector3.new(0.35, 0.35, 0.35) or Vector3.new(0.5 + math.random() * 0.6, 0.3 + math.random() * 0.4, 0.5 + math.random() * 0.5)
		d.Material = ember and Enum.Material.Neon or Enum.Material.Slate
		d.Color = ember and Color3.fromRGB(255, 160, 40) or Color3.fromRGB(45, 42, 48)
		d.CFrame = CFrame.new(pos) * CFrame.Angles(math.random() * 6, math.random() * 6, 0)
		d.Parent = Workspace
		local a = math.rad(i * 30 + math.random(0, 20))
		d.AssemblyLinearVelocity = Vector3.new(math.cos(a), 0, math.sin(a)) * (22 + math.random() * 18) + Vector3.new(0, 26 + math.random() * 16, 0)
		d.AssemblyAngularVelocity = Vector3.new(math.random() * 20, math.random() * 20, 0)
		pcall(function() d:SetNetworkOwner(nil) end)
		tw(d, 1.4, { Transparency = 1 }, Enum.EasingStyle.Linear)
		task.delay(1.5, function() d:Destroy() end)
	end
	-- sparks
	local att = Instance.new("Attachment") att.Parent = core
	local sp = Instance.new("ParticleEmitter") sp.Texture = "rbxasset://textures/particles/sparkles_main.dds"
	sp.Color = ColorSequence.new(Color3.fromRGB(255, 240, 160), Color3.fromRGB(255, 90, 20)) sp.LightEmission = 1
	sp.Size = NumberSequence.new(0.6, 0) sp.Lifetime = NumberRange.new(0.4, 0.8) sp.Speed = NumberRange.new(30, 55) sp.SpreadAngle = Vector2.new(180, 180)
	sp.Acceleration = Vector3.new(0, -40, 0) sp.Drag = 2 sp.Rate = 0 sp.Parent = att
	sp:Emit(60)
	local e = Instance.new("Explosion")
	e.BlastPressure = 0 e.BlastRadius = R e.DestroyJointRadiusPercent = 0 e.ExplosionType = Enum.ExplosionType.NoCraters
	e.Position = pos e.Visible = true e.Parent = Workspace
	task.delay(2, function() e:Destroy() end)
	soundAt(core, SND.boom, 1.0, 1.0)
	soundAt(core, SND.boom, 0.7, 0.65)
	pcall(function() hpFX:FireAllClients("boom", pos) end)
	task.delay(1.4, function() core:Destroy() ball:Destroy() outer:Destroy() ring:Destroy() ring2:Destroy() end)
	task.delay(2.5, function() scorch:Destroy() end)
end

local function explode(b)
	local holder = b.holder
	local root = holder and holder.Parent and holder:FindFirstChild("HumanoidRootPart")
	local pos = (root and root.Position) or (b.body and b.body.Position)
	local credit = b.passer
	if credit and typeof(credit) == "Instance" and credit:IsA("Player") and credit.Character == holder then credit = nil end
	if credit == holder then credit = nil end
	removeBomb(b, "boom")
	if not pos then return end
	flash(pos + Vector3.new(0, 1, 0))
	if root and holder.Parent and fighter(holder) then
		local c = arenaCenter()
		local dir = c and Vector3.new(pos.X - c.X, 0, pos.Z - c.Z) or Vector3.new(0, 0, 0)
		if dir.Magnitude < 2 then local lk = root.CFrame.LookVector dir = Vector3.new(-lk.X, 0, -lk.Z) end
		push(root, dir, CFG.HOLDER_POWER, CFG.HOLDER_LIFT, credit)
		holder:SetAttribute("HPBlastedAt", Workspace:GetServerTimeNow())
	end
	for _, e in ipairs(CombatUtil.inRadius(pos, holder, CFG.SPLASH_R)) do
		local d = e.root.Position - pos
		push(e.root, Vector3.new(d.X, 0, d.Z), CFG.SPLASH_POWER, CFG.SPLASH_LIFT, credit or (b.owner and b.owner.Parent and b.owner) or nil)
	end
	HotPotato.lastBoom = { pos = pos, holder = holder, t = now() }
end

-- ===== throw =====
local function validTarget(e, b)
	if not e or not e.model then return false end
	if bombOf(e.model) then return false end
	if e.model:GetAttribute("PhantomPhase") or e.model:GetAttribute("PhantomInvisible") then return false end -- (Tab, Oct 31 sweep) a phasing Phantom is an invisible ghost: no auto-aim, no catch, no touch pass
	return true
end
local function throw(b, fromModel, target)
	b.flying = true
	stopTracks(b)
	local hpSig = fromModel:GetAttribute("BlessingAvatar") == KIT -- v515
	local throwId = ANIM.throw
	if N11A then local h = fromModel:FindFirstChildOfClass("Humanoid") throwId = (h and h.RigType == Enum.HumanoidRigType.R15) and N11THROW15 or N11THROW end
	local tr = playOn(fromModel, hpSig and ANIM.sig or throwId, false, Enum.AnimationPriority.Action2, 0.05)
	-- v517: his 3x self-bonk signature plays whole from 0 (1.93 s) and is not kept in b.tracks, so the catcher grabbing the bomb
	-- (attach -> stopTracks) does not cut it off; anyone else's throw anim is kept there as before
	if tr and not hpSig then b.tracks = { tr } end
	pcall(function() fromModel:SetAttribute("HPBombUntil", nil) fromModel:SetAttribute("HPBombOwn", nil) fromModel:SetAttribute("HPBombLeft", nil) end)
	local passer = knockerOf(fromModel)
	b.prev, b.prevUntil = fromModel, now() + CFG.NO_PASSBACK
	b.holder = nil
	pcall(cdSync, fromModel) -- v427: out of his hands: his button shows his real cooldown again
	soundAt(b.body, SND.throw, 0.7, 1.15)
	task.spawn(function()
		task.wait(0.12) -- the arm comes over first
		if not b.model.Parent then return end
		for _, w in ipairs(b.body:GetChildren()) do if w.Name == "HPHold" then w:Destroy() end end
		local p0 = b.body.Position
		b.model.Parent = Workspace
		for _, p in ipairs(b.model:GetDescendants()) do if p:IsA("BasePart") then p.Anchored = true end end
		local t0 = now()
		local spin = 0
		while true do
			local troot = target.model.Parent and target.model:FindFirstChild("HumanoidRootPart")
			if not troot then break end
			local u = (now() - t0 - held(t0)) / CFG.FLIGHT
			if u >= 1 then break end
			local p1 = troot.Position + Vector3.new(0, 1.5, 0)
			local p = p0:Lerp(p1, u) + Vector3.new(0, CFG.ARC * 4 * u * (1 - u), 0)
			spin += 0.35
			pcall(function() b.model:PivotTo(CFrame.new(p) * CFrame.Angles(spin, spin * 0.6, 0)) end)
			RunService.Heartbeat:Wait()
		end
		if not table.find(bombs, b) then return end
		b.flying = false
		if fighter(target.model) and validTarget(target, b) then
			b.prevUntil = now() + CFG.NO_PASSBACK -- the catcher can't hand it straight back
			setHolder(b, target.model, passer)
			soundAt(b.body, SND.light, 0.4, 1.4)
			pcall(function() local a = b.body:FindFirstChild("HPFxAtt", true) local s = a and a.Parent:FindFirstChild("Sparks") if s then s:Emit(25) end end)
		else
			explode(b) -- the catcher is gone: it pops where it is
		end
	end)
end
HotPotato.throw = throw
HotPotato.fx = { flash = flash, dress = dressBomb, heat = heatTick, makeBomb = makeBomb } -- (VFX pass: harness handle)

-- ===== the blessing button =====
local function press(player)
	if KitManager:getKitName(player) ~= KIT then return end
	if not player:GetAttribute("InRound") or player:GetAttribute("RoundFrozen") then return end
	local char = player.Character
	local root = fighter(char)
	if not root then return end
	if type(char:GetAttribute("ChronosStasis")) == "number" then return end
	if (char:GetAttribute("SOPTimeStopUntil") or 0) > now() then return end
	local mine = bombOf(char)
	if mine then
		if mine.flying then return end
		local e = CombatUtil.nearest(root.Position, char, CFG.RANGE + 0.5, function(t) return validTarget(t, mine) end)
		if not e then sendCooldown(player, 0, "No one in range!") return end
		if mine.owner == player then ownerPassed(mine) end -- v427: (no "ready" flash for someone else's bomb; throw() syncs his cooldown)
		throw(mine, char, e)
		return
	end
	for _, b in ipairs(bombs) do if b.owner == player and not b.ownerCooled then return end end -- one bomb of his own at a time
	local left = (readyAt[player] or 0) - now()
	if left > 0.05 then sendCooldown(player, left, true) return end
	-- (playtest v418: spawn pillars sit ~40+ studs apart, so a bomb lit with nobody near just blew its owner off his own pillar)
	-- one press: only with someone within range, light it in his hand and throw it a beat later; nobody near = no bomb, no cooldown
	local target = CombatUtil.nearest(root.Position, char, CFG.RANGE + 0.5, function(t) return validTarget(t, nil) end)
	if not target then sendCooldown(player, 0, "No one in range!") return end
	local m, body, gui, label = makeBomb()
	local b = { owner = player, model = m, body = body, gui = gui, label = label, t0 = now(), passCool = 0, lastTick = 99, tracks = {} }
	b.passer = player
	b.flying = true -- (no touch passes / second press during the wind-up)
	table.insert(bombs, b)
	setHolder(b, char, player)
	pcall(function() char:SetAttribute("HPBombUntil", nil) end) -- (no "YOU HAVE THE BOMB!" banner flash during his own 0.35 s wind-up)
	b.prev, b.prevUntil = nil, 0
	soundAt(body, SND.light, 0.55, 1.2)
	local fuse = body:FindFirstChild("FuseSizzle")
	if fuse and fuse:IsA("Sound") then fuse:Play() end
	sendCooldown(player, 0.05, true)
	task.delay(CFG.WINDUP, function()
		if not table.find(bombs, b) or b.holder ~= char then return end
		b.flying = false
		local r2 = fighter(char)
		local e = target
		if not (e.model.Parent and fighter(e.model) and validTarget(e, b)) or (r2 and (e.root.Position - r2.Position).Magnitude > CFG.RANGE + 4) then
			e = r2 and CombatUtil.nearest(r2.Position, char, CFG.RANGE + 0.5, function(t) return validTarget(t, b) end)
		end
		if not r2 or not e then -- he got knocked away / everyone left range in that beat: the bomb fizzles, no cooldown
			b.ownerCooled = true
			removeBomb(b, "fizzle")
			sendCooldown(player, 0, "No one in range!")
			return
		end
		ownerPassed(b)
		throw(b, char, e)
	end)
end
HotPotato.press = press
-- test hook (cloud smoke): a bomb with no owner put straight into a model's hand; the normal fuse / passes / blast take it from there
function HotPotato.debugLight(model)
	if not fighter(model) or bombOf(model) then return nil end
	local m, body, gui, label = makeBomb()
	local b = { owner = nil, model = m, body = body, gui = gui, label = label, t0 = now(), passCool = 0, lastTick = 99, tracks = {} }
	table.insert(bombs, b)
	setHolder(b, model, nil)
	b.prev, b.prevUntil = nil, 0
	return b
end
if abilityRemote then
	abilityRemote.OnServerEvent:Connect(function(player)
		if not AntiCheat:isSane(player) then return end
		if not AntiCheat:rateLimit(player, "HotPotatoBlessing", 8, 1) then return end
		local ok, err = pcall(press, player)
		if not ok then warn("[HotPotato] " .. tostring(err)) end
	end)
end

-- ===== the fuse, touch passes, countdown =====
local acc = 0
RunService.Heartbeat:Connect(function(dt)
	if #bombs == 0 then return end
	acc += dt
	if acc < 0.05 then return end
	acc = 0
	local t = now()
	for i = #bombs, 1, -1 do
		local b = bombs[i]
		local ok, err = pcall(function()
			if not b.model or not b.model.Parent then removeBomb(b, "gone") return end
			local left = remaining(b)
			-- countdown label + ticking (faster at the end)
			if b.label then
				local n = math.max(0, math.ceil(left))
				if b.shown ~= n then
					b.shown = n
					b.label.Text = tostring(n)
					b.label.TextColor3 = n > 5 and Color3.fromRGB(255, 209, 102) or (n > 2 and Color3.fromRGB(255, 140, 40) or Color3.fromRGB(255, 70, 70))
					local sc = b.label:FindFirstChildOfClass("UIScale")
					if sc then sc.Scale = 1.35 TweenService:Create(sc, TweenInfo.new(0.25, Enum.EasingStyle.Back, Enum.EasingDirection.Out), { Scale = 1 }):Play() end
				end
			end
			if not stopped() then
				local step = left > 4 and 1 or (left > 1.5 and 0.5 or 0.25)
				local slot = math.floor(left / step)
				if slot ~= b.lastTick and left > 0 then
					b.lastTick = slot
					soundAt(b.body, SND.tick, left > 3 and 0.45 or 0.7, left > 3 and 1 or 1.25)
					pcall(heatTick, b, left, step)
				end
			end
			if left <= 0 then explode(b) return end -- (a bomb still in the air pops where it is)
			if b.flying then return end
			local h = b.holder
			local root = h and fighter(h)
			if not root then
				-- (Cline, v593, owner's call) he went in the water: the potato used to vanish with him, so
				-- whoever passed it got nothing. Now it pops where he went in - explode() credits b.passer.
				local hh = h and h:FindFirstChildOfClass("Humanoid")
				if hh and hh.Health <= 0 then explode(b) return end
				removeBomb(b, "holder gone") return
			end
			-- v427 (sweep bug B): the holder's banner (HotPotatoClient) counts to HPBombUntil, but the fuse waits out a Chronos freeze:
			-- during a freeze HPBombLeft holds the paused seconds, and HPBombUntil is kept in step so it is right the moment time runs
			do
				local lv = math.max(0, left)
				local want = Workspace:GetServerTimeNow() + lv
				local cur = h:GetAttribute("HPBombUntil")
				if type(cur) == "number" and math.abs(cur - want) > 0.15 then h:SetAttribute("HPBombUntil", want) end
				if stopped() then
					if type(h:GetAttribute("HPBombLeft")) ~= "number" then h:SetAttribute("HPBombLeft", lv) end
				elseif h:GetAttribute("HPBombLeft") ~= nil then
					h:SetAttribute("HPBombLeft", nil)
				end
			end
			do local _, _, want = holdCF(h) if want ~= b.mode then attach(b, h) end end -- item out / put away: hand <-> over the head
			if t < b.passCool or stopped() then return end -- (Tab, Oct 31; owner's yes 10:01 AM) time is stopped by Chronos: no touch passes until it runs again
			local isBot = not Players:GetPlayerFromCharacter(h)
			for _, e in ipairs(CombatUtil.inRadius(root.Position, h, isBot and CFG.BOT_TOUCH or CFG.TOUCH)) do
				if validTarget(e, b) and not (e.model == b.prev and t < (b.prevUntil or 0)) then
					if b.owner and b.owner.Character == h then ownerPassed(b) end
					setHolder(b, e.model, knockerOf(h))
					soundAt(b.body, SND.throw, 0.5, 1.4)
					break
				end
			end
		end)
		if not ok then warn("[HotPotato] " .. tostring(err)) pcall(removeBomb, b, "error") end
	end
end)

-- ===== resets =====
local function hook(player)
	player:GetAttributeChangedSignal("InRound"):Connect(function()
		if player:GetAttribute("InRound") ~= true then
			for i = #bombs, 1, -1 do local b = bombs[i] if b.owner == player and b.holder == player.Character then removeBomb(b, "round over") end end
			local had = (readyAt[player] or 0) > now()
			readyAt[player] = nil
			if had and KitManager:getKitName(player) == KIT then sendCooldown(player, 0.05, true) end
		end
	end)
	player:GetAttributeChangedSignal("CurrentKit"):Connect(function()
		for i = #bombs, 1, -1 do local b = bombs[i] if b.owner == player and b.holder == player.Character then removeBomb(b, "morph") end end
	end)
end
Players.PlayerAdded:Connect(hook)
for _, pl in ipairs(Players:GetPlayers()) do hook(pl) end
Players.PlayerRemoving:Connect(function(player)
	for i = #bombs, 1, -1 do local b = bombs[i] if b.owner == player or (b.holder and b.holder == player.Character) then removeBomb(b, "left") end end
	readyAt[player] = nil
end)
print("[HotPotatoServer] Ready")
````

## s0167-part-1

Path: `ServerScriptService/HudSeenServer.server.lua`

Class: Script. Source line 1; part 1 of 1. Full script SHA-256: `1799d5f97dc325c09d69a08357bd195513a5fd04e121cb6e5bebdb37a4595666`.

````lua
-- HudSeenServer (Tab, v250, Oct 14 2026): remembers what a player has LOOKED AT, so the lobby HUD's "!" on Blessings / Items
-- survives a rejoin. The client only says WHICH panel it opened ("blessings" | "items"); the server writes the snapshot from its
-- OWN data (InventoryManager kits / Potion_<id> attributes), never from anything the client sends. The snapshot lives in two
-- string attributes, HudSeenKits / HudSeenPotions, saved by DataManager as the optional keys hudSeenKits / hudSeenPotions.
-- Rollback: delete this script (the HUD falls back to its v249 per-session snapshot; the saved keys are simply ignored).
local Players = game:GetService("Players")
local RS = game:GetService("ReplicatedStorage")
local SSS = game:GetService("ServerScriptService")
local AntiCheat = require(SSS:WaitForChild("AntiCheat", 10))
local InventoryManager = require(SSS:WaitForChild("InventoryManager", 10))

local remote = RS:FindFirstChild("HudSeen")
if not remote then
	remote = Instance.new("RemoteEvent")
	remote.Name = "HudSeen"
	remote.Parent = RS
end

local function kitsString(player)
	local names = {}
	local ok, kits = pcall(function() return InventoryManager:getKits(player) end)
	if ok and type(kits) == "table" then
		for k, v in pairs(kits) do
			local name = type(k) == "string" and k or (type(v) == "string" and v) or nil
			if name and not string.find(name, ",", 1, true) then table.insert(names, name) end
		end
	end
	table.sort(names)
	return string.sub(table.concat(names, ","), 1, 4000)
end

local function potionsString(player)
	local parts = {}
	for name, v in pairs(player:GetAttributes()) do
		if string.sub(name, 1, 7) == "Potion_" and type(v) == "number" then
			table.insert(parts, string.sub(name, 8) .. "=" .. tostring(math.max(0, math.floor(v))))
		end
	end
	table.sort(parts)
	return string.sub(table.concat(parts, ","), 1, 1000)
end

remote.OnServerEvent:Connect(function(player, which)
	if not AntiCheat:isSane(player) then return end
	if not AntiCheat:rateLimit(player, "HudSeen", 8, 10) then return end
	if which == "blessings" then
		local s = kitsString(player)
		if player:GetAttribute("HudSeenKits") ~= s then player:SetAttribute("HudSeenKits", s) end
	elseif which == "items" then
		local s = potionsString(player)
		if player:GetAttribute("HudSeenPotions") ~= s then player:SetAttribute("HudSeenPotions", s) end
	end
end)
````

## s0168-part-1

Path: `ServerScriptService/IndexMilestoneHandler.server.lua`

Class: Script. Source line 1; part 1 of 1. Full script SHA-256: `314d93c982897674a49490a70701edaecb87f750a4568456b459c484827373c5`.

````lua
-- IndexMilestoneHandler — grants collection milestone rewards (server-authoritative).
-- Client fires ClaimIndexMilestone(index); we validate ownership + not-already-claimed.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerScriptService = game:GetService("ServerScriptService")

local Catalog = require(ReplicatedStorage:WaitForChild("BlessingCatalog", 10))
local InventoryManager = require(ServerScriptService:WaitForChild("InventoryManager", 10))
local ServerUtil = require(ServerScriptService:WaitForChild("ServerUtil", 10))
local AntiCheat = require(ServerScriptService:WaitForChild("AntiCheat", 10))

local remote = ReplicatedStorage:FindFirstChild("ClaimIndexMilestone")
if not remote then
	remote = Instance.new("RemoteEvent")
	remote.Name = "ClaimIndexMilestone"
	remote.Parent = ReplicatedStorage
end

local function ownedCount(player)
	local kits = InventoryManager:getKits(player)
	local n = 0
	for _, b in ipairs(Catalog.List) do
		if kits[b.name] then n += 1 end
	end
	return n
end

-- Push the player's claimed-milestone table to their client.
local function pushMilestones(player)
	local out = {}
	for i = 1, #Catalog.Milestones do
		if player:GetAttribute("IndexMilestone_" .. i) == true then
			out[tostring(i)] = true
		end
	end
	remote:FireClient(player, "Milestones", out)
end

remote.OnServerEvent:Connect(function(player, index)
	if type(index) ~= "number" then return end
	index = math.floor(index)
	local m = Catalog.Milestones[index]
	if not m then return end
	if not AntiCheat:isSane(player) then return end
	if not AntiCheat:rateLimit(player, "ClaimIndexMilestone", 5, 2) then return end

	local attr = "IndexMilestone_" .. index
	if player:GetAttribute(attr) == true then return end -- already claimed
	if ownedCount(player) < m.count then return end    -- not enough blessings

	-- mark FIRST so a rapid double-fire can't double-grant
	player:SetAttribute(attr, true)

	if m.reward == "coins" then
		ServerUtil:addCoins(player, m.amount)
	elseif m.reward == "rolls" then
		ServerUtil:addAttribute(player, "Rolls", m.amount, 0)
	end

	remote:FireClient(player, "Granted", index, m.label)
	pushMilestones(player)
end)

-- Send current claimed state to each player once their data is loaded.
local function onPlayerReady(player)
	task.wait(0.5)
	pushMilestones(player)
end

local loadedEvent = ServerScriptService:FindFirstChild("DataLoadedEvent")
if loadedEvent then
	loadedEvent.Event:Connect(function(player)
		task.spawn(onPlayerReady, player)
	end)
end

for _, player in ipairs(Players:GetPlayers()) do
	if player:GetAttribute("DataLoaded") then task.spawn(onPlayerReady, player) end
end

print("[IndexMilestoneHandler] Ready")
````

## s0169-part-1

Path: `ServerScriptService/IndexQuestHandler.server.lua`

Class: Script. Source line 1; part 1 of 1. Full script SHA-256: `30e5fb0067ed3838f04e8f8bfcf1cf7dd438d54e8b481d2b901938bf07ff2f12`.

````lua
-- IndexQuestHandler v1 (Gritz, Oct 31 2026): server side of the Index quest tracks (ReplicatedStorage.IndexQuests).
-- Client fires ClaimIndexQuest(trackId). The server checks the track, the next tier, and the player's real stat, marks the tier
-- FIRST (so a double fire cannot double grant), then pays Cash (coins) or Rolls. Claimed tiers are the IndexMilestone_Q_<id>
-- attributes, which DataManager already saves. No DataStore code here. Old IndexMilestoneHandler is untouched.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerScriptService = game:GetService("ServerScriptService")

local Catalog = require(ReplicatedStorage:WaitForChild("BlessingCatalog", 10))
local Q = require(ReplicatedStorage:WaitForChild("IndexQuests", 10))
local InventoryManager = require(ServerScriptService:WaitForChild("InventoryManager", 10))
local ServerUtil = require(ServerScriptService:WaitForChild("ServerUtil", 10))
local AntiCheat = require(ServerScriptService:WaitForChild("AntiCheat", 10))

local remote = ReplicatedStorage:FindFirstChild("ClaimIndexQuest")
if not remote then
	remote = Instance.new("RemoteEvent")
	remote.Name = "ClaimIndexQuest"
	remote.Parent = ReplicatedStorage
end

local function ownedCount(player)
	local ok, kits = pcall(function() return InventoryManager:getKits(player) end)
	if not ok or type(kits) ~= "table" then return 0 end
	local n = 0
	for _, b in ipairs(Catalog.List) do
		if kits[b.name] then n += 1 end
	end
	return n
end

local busy = {}
remote.OnServerEvent:Connect(function(player, id)
	if type(id) ~= "string" or #id > 20 then return end
	local t = Q.ById[id]
	if not t then return end
	if player:GetAttribute("DataLoaded") ~= true then return end
	if not AntiCheat:isSane(player) then return end
	if not AntiCheat:rateLimit(player, "ClaimIndexQuest", 6, 2) then return end
	if busy[player] then return end
	busy[player] = true
	local ok, err = pcall(function()
		local tier = Q.tier(player, id)
		if tier >= #t.goals then return end
		local goal = t.goals[tier + 1]
		local have = Q.statValue(player, t, t.stat == "blessings" and ownedCount(player) or nil)
		if have < goal then return end
		local rw = t.rewards[tier + 1]
		player:SetAttribute(Q.attr(id), tier + 1) -- mark FIRST
		if rw.kind == "cash" then
			ServerUtil:addCoins(player, rw.amount)
		elseif rw.kind == "rolls" then
			ServerUtil:addAttribute(player, "Rolls", rw.amount, 0)
		end
		remote:FireClient(player, "Granted", id, tier + 1, Q.rewardText(rw))
	end)
	busy[player] = nil
	if not ok then warn("[IndexQuestHandler] " .. tostring(err)) end
end)

Players.PlayerRemoving:Connect(function(p) busy[p] = nil end)
print("[IndexQuestHandler] Ready")
````

## s0170-part-1

Path: `ServerScriptService/InfinitySingularityServer.server.lua`

Class: Script. Source line 1; part 1 of 1. Full script SHA-256: `32a6fc447c6fb3366431cb4caaf9b1e759cce67f066a59f3b2b5d17fee73ac29`.

````lua
-- InfinitySingularityServer (Tab, SOP Test v389b candidate, Oct 21 2026; v389b: 4 s charge via the config; impact burst + hit-flash before the knockback; drift down after a shot; SingularityFireCharge for the recoil pose): INFINITY's Q blessing "HOLLOW SINGULARITY", server side.
-- the owner's spec (Oct 21, 8:04 AM) replaces Void Pull. Server-authoritative: the client only says "pressed", "aiming here" and
-- "let go"; this script runs the hover, the charge clock, the interrupt, the shot, the hits and the cooldowns.
-- Numbers + pure logic: ReplicatedStorage.InfinitySingularityConfig (tested offline). Looks: StarterPlayerScripts.InfinitySingularity
-- (every client draws the orbs / shot / impact from the attributes + events below; the kit Animate plays the poses).
--   * Hold: AlignPosition glides him HOVER_HEIGHT studs straight up (never higher than the room above him) and holds him there;
--     WalkSpeed 0 + no jump through CombatUtil (the shared, can't-get-stuck modifier). Let go / interrupt / death: the constraint is
--     removed and he drops straight back down onto the pillar he rose from.
--   * Interrupt: any hit recorded on him (KnockTag: every item, blessing and bot push writes LastKnockTime) or being shoved more than
--     SHOVE_DRIFT studs sideways off his spot -> cancelled, orbs gone, he drops, 4 s cooldown ("Interrupted!" on the button).
--   * Fire: toward the client's crosshair point (validated; falls back to where he faces). The shot is simulated here every frame;
--     the first character or wall inside its hitbox sets off the impact; everyone in the impact radius is knocked straight away from
--     it by 6..30 studs (Tank half, like every knockback; shielded / Sloth / mid-Belly-Flop players are skipped like every ability),
--     flown as a timed BodyVelocity and then braked, so nobody is flung farther than 30 studs. Kill credit through KnockTag.
--   * Cooldown 18 s after a shot (UseKitAbility's own cooldown message, so the Q square / BLESSING button count it down).
--   * Reset on death, leaving the round, round end, morphing out, leaving the game.
local task = (function() local ok, W = pcall(function() return require(game:GetService("ServerScriptService"):WaitForChild("SOPWorldClock", 10)) end) return ok and type(W) == "table" and W.task or task end)() -- v395: Chronos's freeze holds this script's timers (SOPWorldClock)
local Players = game:GetService("Players")
local RS = game:GetService("ReplicatedStorage")
local SSS = game:GetService("ServerScriptService")
local RunService = game:GetService("RunService")
local Debris = game:GetService("Debris")
Debris = (rawget(_G, "SOPWorldClock") and _G.SOPWorldClock.debris(Debris)) or Debris -- v395

local Config = require(RS:WaitForChild("InfinitySingularityConfig", 10))
local KitManager = require(SSS:WaitForChild("KitManager", 10))
local KnockTag = require(SSS:WaitForChild("KnockTag", 10))
local CombatUtil = require(SSS:WaitForChild("CombatUtil", 10))
local AntiCheat = require(SSS:WaitForChild("AntiCheat", 5))

local KIT = Config.KIT
local abilityRemote = RS:WaitForChild("UseKitAbility", 30) -- made by KitAbilityHandler; we only send it cooldown messages
local remote = RS:FindFirstChild("InfinitySingularity")
if not remote then
	remote = Instance.new("RemoteEvent")
	remote.Name = "InfinitySingularity"
	remote.Parent = RS
end
local fxRemote = RS:FindFirstChild("InfinitySingularityFX")
if not fxRemote then
	fxRemote = Instance.new("RemoteEvent")
	fxRemote.Name = "InfinitySingularityFX"
	fxRemote.Parent = RS
end

local data = {} -- [Player] = { st = State, char, root, hum, align, att, conns, aim, home, shotId }
local shotSeq = 0
local function now() return os.clock() end
local function serverNow() return workspace:GetServerTimeNow() end
local function finite(v)
	return typeof(v) == "Vector3" and v.X == v.X and v.Y == v.Y and v.Z == v.Z
		and math.abs(v.X) < 1e5 and math.abs(v.Y) < 1e5 and math.abs(v.Z) < 1e5
end
local function get(player)
	local d = data[player]
	if not d then
		d = { st = Config.newState(), conns = {} }
		data[player] = d
	end
	return d
end
local function charParts(player)
	local char = player.Character
	local root = char and char:FindFirstChild("HumanoidRootPart")
	local hum = char and char:FindFirstChildOfClass("Humanoid")
	return char, root, hum
end
local function eligible(player)
	if not player:GetAttribute("InRound") or player:GetAttribute("RoundFrozen") then return false end
	if KitManager:getKitName(player) ~= KIT then return false end
	local char, root, hum = charParts(player)
	if not (char and root and hum and hum.Health > 0) then return false end
	if char:GetAttribute("BellyFlop") then return false end
	if type(char:GetAttribute("ChronosStasis")) == "number" then return false end -- v570 (Gritz): frozen by Chronos = no charge/fire (same rule as KitAbilityHandler)
	if (tonumber(char:GetAttribute("SOPTimeStopUntil")) or 0) > now() then return false end -- (Tab, Oct 31 sweep) frozen in time by a Clock Bomb (same rule as the other blessing servers)
	return true
end
local function sendCooldown(player, seconds, msg)
	if abilityRemote then pcall(function() abilityRemote:FireClient(player, KIT, seconds, msg) end) end
end

-- ===== hover =====
local function clearHover(d)
	for _, c in ipairs(d.conns) do pcall(function() c:Disconnect() end) end
	d.conns = {}
	if d.align then pcall(function() d.align:Destroy() end) d.align = nil end
	if d.att then pcall(function() d.att:Destroy() end) d.att = nil end
	if d.hum and d.hum.Parent then pcall(CombatUtil.clearMod, d.hum, "singularity_hover") end
	if d.char and d.char.Parent then
		d.char:SetAttribute("SingularityCharge", nil)
	end
	d.char, d.root, d.hum, d.home, d.aim = nil, nil, nil, nil, nil
end
local function roomAbove(char, root)
	local p = RaycastParams.new()
	p.FilterType = Enum.RaycastFilterType.Exclude
	local ex = { char }
	local fx = workspace:FindFirstChild("AbilityFX") if fx then table.insert(ex, fx) end
	local bots = workspace:FindFirstChild("Bots") if bots then table.insert(ex, bots) end
	p.FilterDescendantsInstances = ex
	p.RespectCanCollide = true
	local res = workspace:Raycast(root.Position, Vector3.new(0, Config.HOVER_HEIGHT + 3.2, 0), p)
	if not res then return Config.HOVER_HEIGHT end
	return math.clamp(res.Distance - 3.2, 0, Config.HOVER_HEIGHT) -- keep his head under a roof
end

local interrupt, cancel, fire -- forward

local function startHover(player, d)
	local char, root, hum = charParts(player)
	d.char, d.root, d.hum = char, root, hum
	local up = roomAbove(char, root)
	d.home = root.Position
	local att = Instance.new("Attachment")
	att.Name = "SingularityHover"
	att.Parent = root
	local ap = Instance.new("AlignPosition")
	ap.Name = "SingularityHover"
	ap.Mode = Enum.PositionAlignmentMode.OneAttachment
	ap.Attachment0 = att
	ap.ApplyAtCenterOfMass = true
	ap.MaxForce = 60000
	ap.MaxVelocity = Config.HOVER_RISE_SPEED
	ap.Responsiveness = 30
	ap.Position = root.Position + Vector3.new(0, up, 0)
	ap.Parent = root
	d.att, d.align = att, ap
	CombatUtil.setMod(hum, "singularity_hover", { freeze = true, noJump = true }) -- cleared by clearHover (no duration)
	char:SetAttribute("SingularityCharge", serverNow()) -- clients: orbs + charge animation from this clock
	-- interrupt: any recorded hit on him (KnockTag never tags self-hits)
	table.insert(d.conns, char:GetAttributeChangedSignal("LastKnockTime"):Connect(function()
		if char:GetAttribute("LastKnockTime") then interrupt(player, "hit") end
	end))
	table.insert(d.conns, hum.Died:Connect(function() cancel(player, "died") end))
	table.insert(d.conns, char.AncestryChanged:Connect(function(_, parent) if parent == nil then cancel(player, "removed") end end))
end

function cancel(player, _why)
	local d = data[player]
	if not d then return end
	local was = d.st:cancel()
	if was or d.align then clearHover(d) end
end

function interrupt(player, why)
	local d = data[player]
	if not d or d.st.phase ~= "charging" then return end
	local char, root = d.char, d.root
	if not d.st:interrupt(now()) then return end
	clearHover(d)
	if char and char.Parent then
		char:SetAttribute("SingularityInterrupt", serverNow())
		fxRemote:FireAllClients("interrupt", char, root and root.Position or nil, why)
	end
	sendCooldown(player, Config.INTERRUPT_COOLDOWN, "Interrupted!")
end

-- ===== the shot =====
local function knock(e, from, dirFallback, dist, knocker)
	local baseDist = dist -- Nov 10 2026 DAMAGE %: the % gained comes from the shot's own strength (before Tank / Berserker)
	dist = math.min(dist * CombatUtil.knockbackScale(e.model), Config.MAX_KNOCK)
	if dist <= 0 then return end
	local away = e.root.Position - from
	away = Vector3.new(away.X, 0, away.Z)
	if away.Magnitude < 0.2 then away = Vector3.new(dirFallback.X, 0, dirFallback.Z) end
	if away.Magnitude < 0.05 then away = Vector3.new(1, 0, 0) end
	away = away.Unit
	local speed, t, lift = Config.knockMotion(dist)
	-- Nov 10 2026 DAMAGE %: same flight time, speed + lift x(1 + %/100) (so the travel is dist x the multiplier); gains like a push of 3x the shot (tap 6 -> 7 %, full 30 -> 17 %)
	if CombatUtil.dmgHit then
		local okD, mD = pcall(CombatUtil.dmgHit, e.model, (tonumber(baseDist) or 0) * 3)
		if okD and type(mD) == "number" and mD == mD and mD > 0 then speed *= mD lift *= mD end
	end
	local bv = Instance.new("BodyVelocity")
	bv.Name = "SingularityKnock"
	bv.Velocity = away * speed + Vector3.new(0, lift, 0)
	local ih = rawget(_G, "SOPItemHandler")
	if ih and type(ih.steerVelocity) == "function" then
		local ok, adjusted = pcall(ih.steerVelocity, e.root, bv.Velocity, knocker, baseDist)
		if ok and typeof(adjusted) == "Vector3" then bv.Velocity = adjusted end
	end
	bv.MaxForce = Vector3.new(1e5, 1e5, 1e5)
	bv.P = 3000
	bv.Parent = e.root
	task.delay(t, function()
		if bv.Parent then
			bv.Velocity = Vector3.new(0, 0, 0)
			bv.MaxForce = Vector3.new(1e5, 0, 1e5) -- brake the sideways flight (the v93 clamp): no more than `dist` studs
		end
	end)
	Debris:AddItem(bv, t + 0.15)
end

local function impact(player, casterChar, pos, dir, p, direct)
	local hit, seen, checked = {}, {}, {}
	local function canHit(e)
		if checked[e.model] ~= nil then return checked[e.model] end
		checked[e.model] = false
		if CombatUtil.isProtected(e.model) then return false end
		if CombatUtil.barrierBlocks(e.model, pos) then
			if CombatUtil.onBarrierBlock then pcall(CombatUtil.onBarrierBlock, e.model, player, (tonumber(p.knock) or 0) * 3, pos) end
			return false
		end
		checked[e.model] = true
		return true
	end
	for _, e in ipairs(CombatUtil.inRadius(pos, casterChar, p.impact, canHit)) do
		table.insert(hit, e) seen[e.model] = true
	end
	if direct and not seen[direct.model] and canHit(direct) then table.insert(hit, direct) end
	-- v389b (the owner 9:19 AM): the burst + a white/purple hit-flash show first, the knockback launches KNOCK_DELAY later
	fxRemote:FireAllClients("impact", player, pos, p.impact, p.charge)
	for _, e in ipairs(hit) do
		KnockTag:tag(e.model, player)
		local hl = Instance.new("Highlight")
		hl.Name = "SingularityHitFlash"
		hl.FillColor = Color3.fromRGB(235, 215, 255)
		hl.OutlineColor = Color3.fromRGB(170, 85, 255)
		hl.FillTransparency = 0.15
		hl.OutlineTransparency = 0
		hl.DepthMode = Enum.HighlightDepthMode.Occluded
		hl.Parent = e.model
		Debris:AddItem(hl, Config.HIT_FLASH)
		task.delay(Config.KNOCK_DELAY, function()
			if e.root and e.root.Parent then knock(e, pos, dir, p.knock, player) end
		end)
	end
	return #hit
end

local function launch(player, casterChar, origin, dir, p)
	shotSeq += 1
	local id = shotSeq
	fxRemote:FireAllClients("fire", player, id, origin, dir, p.speed, p.charge, p.life, p.hitbox, serverNow())
	local params = RaycastParams.new()
	params.FilterType = Enum.RaycastFilterType.Exclude
	local ex = { casterChar }
	local fx = workspace:FindFirstChild("AbilityFX") if fx then table.insert(ex, fx) end
	params.FilterDescendantsInstances = ex
	params.RespectCanCollide = true
	local pos, t = origin, 0
	local worldR = math.min(p.hitbox, 2.5) -- walls/pillars stop it a little before the full hitbox (no exploding on the floor you stand on)
	local conn
	conn = RunService.Heartbeat:Connect(function(dt)
		local W = rawget(_G, "SOPWorldClock") if W and W.stopped() then return end -- v395: Chronos froze time: the orb hangs where it is
		local step = p.speed * dt
		-- 1) a fighter inside the hitbox (players + bots, same list every ability uses)
		local best, bestD = nil, math.huge
		for _, e in ipairs(CombatUtil.getTargets(casterChar)) do
			-- distance from the target to this frame's segment
			local rel = e.root.Position - pos
			local along = math.clamp(rel:Dot(dir), 0, step)
			local dd = (rel - dir * along).Magnitude
			if dd <= p.hitbox + 1.5 and along < bestD then best, bestD = e, along end
		end
		if best then
			conn:Disconnect()
			impact(player, casterChar, pos + dir * bestD, dir, p, best)
			return
		end
		-- 2) the world
		local res = workspace:Spherecast(pos, worldR, dir * step, params)
		if res then
			conn:Disconnect()
			impact(player, casterChar, res.Position, dir, p, nil)
			return
		end
		pos += dir * step
		t += dt
		if t >= p.life then
			conn:Disconnect()
			fxRemote:FireAllClients("fizzle", player, id, pos)
		end
	end)
end

function fire(player, aimPoint)
	local d = data[player]
	if not d or d.st.phase ~= "charging" then return end
	local char, root = d.char, d.root
	if not (char and root and root.Parent) then cancel(player, "gone") return end
	local p = d.st:release(now())
	if not p then return end
	clearHover(d)
	-- v389b: drift back down (only the vertical speed is limited; he can steer, and a hit or landing ends it)
	local hum = char:FindFirstChildOfClass("Humanoid")
	local datt = Instance.new("Attachment")
	datt.Name = "SingularityDrift"
	datt.Parent = root
	local lv = Instance.new("LinearVelocity")
	lv.Name = "SingularityDrift"
	lv.Attachment0 = datt
	lv.VelocityConstraintMode = Enum.VelocityConstraintMode.Line
	lv.LineDirection = Vector3.new(0, 1, 0)
	lv.LineVelocity = -Config.DRIFT_SPEED
	lv.MaxForce = 40000
	lv.Parent = root
	local function endDrift() if lv.Parent then lv:Destroy() end if datt.Parent then datt:Destroy() end end
	Debris:AddItem(lv, (Config.HOVER_HEIGHT + 1) / Config.DRIFT_SPEED + 0.3)
	Debris:AddItem(datt, (Config.HOVER_HEIGHT + 1) / Config.DRIFT_SPEED + 0.3)
	local c1, c2
	c1 = char:GetAttributeChangedSignal("LastKnockTime"):Connect(function() endDrift() c1:Disconnect() if c2 then c2:Disconnect() end end)
	if hum then
		c2 = hum.StateChanged:Connect(function(_, new)
			if new == Enum.HumanoidStateType.Landed or new == Enum.HumanoidStateType.Running then endDrift() c2:Disconnect() if c1 then c1:Disconnect() end end
		end)
	end
	local look = root.CFrame.LookVector
	local origin = root.Position + Vector3.new(look.X, 0, look.Z).Unit * 2.4 + Vector3.new(0, 0.4, 0)
	local dir = nil
	if finite(aimPoint) then
		local v = aimPoint - origin
		if v.Magnitude > 0.5 and v.Magnitude < 2000 then dir = v.Unit end
	end
	if not dir then dir = look end
	char:SetAttribute("SingularityFireCharge", p.charge) -- v389b: the Animate picks the full-charge recoil pose from this
	char:SetAttribute("SingularityFire", serverNow()) -- clients: release animation
	sendCooldown(player, d.st.cooldown or Config.COOLDOWN) -- batch 170: the button counts the same effective cooldown the state machine enforces
	launch(player, char, origin, dir, p)
end

-- ===== per-frame checks while charging =====
RunService.Heartbeat:Connect(function()
	local t = now()
	for player, d in pairs(data) do
		if d.st.phase == "charging" then
			if not eligible(player) or not (d.root and d.root.Parent) then
				cancel(player, "ineligible")
			else
				local home = d.home
				local p = d.root.Position
				if home and Vector3.new(p.X - home.X, 0, p.Z - home.Z).Magnitude > Config.SHOVE_DRIFT then
					interrupt(player, "shoved")
				elseif d.st:tick(t) == "autofire" then
					fire(player, d.aim)
				end
			end
		end
	end
end)

remote.OnServerEvent:Connect(function(player, action, aimPoint)
	if not AntiCheat:isSane(player) then return end
	if not AntiCheat:rateLimit(player, "InfinitySingularity", 30, 1) then return end
	local d = get(player)
	if action == "begin" then
		if not eligible(player) then return end
		local ok = d.st:begin(now())
		if not ok then return end
		d.st.cooldown = KitManager.effAbilityCooldown(player, KIT, Config.COOLDOWN) -- batch 170: mastery (-2%/10 levels, cap -10%) + swift (-10%) on the live base (BalanceNov10: 13 s); the state machine enforces it in release()
		startHover(player, d)
	elseif action == "aim" then
		if d.st.phase == "charging" and finite(aimPoint) then d.aim = aimPoint end
	elseif action == "cancel" then
		if d.st.phase == "charging" then cancel(player, "ui") end -- free; never refund a completed shot or hit interruption
	elseif action == "release" then
		if d.st.phase == "charging" then
			if not eligible(player) then cancel(player, "ineligible") return end -- (Tab, Oct 31 sweep) frozen / out of the round this same frame: dropped, like the Heartbeat check
			fire(player, finite(aimPoint) and aimPoint or d.aim)
		end
	end
end)

-- ===== resets =====
local function hookPlayer(player)
	player:GetAttributeChangedSignal("InRound"):Connect(function()
		if player:GetAttribute("InRound") ~= true then
			cancel(player, "round over")
			local d = data[player]
			if d then
				local had = d.st.readyAt > now()
				d.st:reset()
				if had and KitManager:getKitName(player) == KIT then sendCooldown(player, 0.05) end -- (Tab, Oct 31 sweep) clear the blessing button countdown for the next round (as Chronos / Hot Potato / Berserker do)
			end
		end
	end)
	player:GetAttributeChangedSignal("RoundFrozen"):Connect(function()
		if player:GetAttribute("RoundFrozen") then cancel(player, "frozen") end
	end)
	player:GetAttributeChangedSignal("CurrentKit"):Connect(function() cancel(player, "morph") end)
	player.CharacterRemoving:Connect(function() cancel(player, "respawn") end)
end
Players.PlayerAdded:Connect(hookPlayer)
for _, pl in ipairs(Players:GetPlayers()) do hookPlayer(pl) end
Players.PlayerRemoving:Connect(function(player)
	cancel(player, "left")
	data[player] = nil
end)
````

## s0171-part-1

Path: `ServerScriptService/InventoryManager.lua`

Class: ModuleScript. Source line 1; part 1 of 1. Full script SHA-256: `7ce1d914d4b028f5660f27cd945511c64ea6e8ffaedf9b588b736d4eab259136`.

````lua
-- InventoryManager: tracks each player's unlocked kits and items
local InventoryManager = {}
local Players = game:GetService("Players")
local SSS = game:GetService("ServerScriptService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

-- BadgeManager is optional: if it is missing we simply skip badge awards.
local BadgeManager = nil
task.spawn(function()
	local m = SSS:WaitForChild("BadgeManager", 10)
	if m then
		local ok, mod = pcall(require, m)
		if ok then BadgeManager = mod end
	end
end)

-- Data: player -> {kits = {KitName = true}, items = {ItemName = count}}
local playerData = {}

-- Kit rarity definitions (must match RollUI.Builder kits)
local kitRarities = {
	Default = "COMMON", Kangaroo = "COMMON", Flash = "COMMON", Tank = "COMMON",
	Swimmer = "RARE", ["Hot Potato"] = "RARE", Sloth = "RARE",
	Phantom = "EPIC", ["Web Shooter"] = "EPIC", Builderman = "EPIC",
	["Keyboard Warrior"] = "LEGENDARY", Phoenix = "LEGENDARY", Judas = "LEGENDARY",
	Berserker = "MYTHICAL", Infinity = "MYTHICAL", Necromancer = "MYTHICAL",
	Seraph = "CELESTIAL", Chronos = "CELESTIAL"
}

-- Initialize player data on join
local function initPlayer(player)
	if not playerData[player] then
		playerData[player] = {kits = {}, items = {}}
	end
end

Players.PlayerAdded:Connect(initPlayer)
-- v73 (Tab night shift): keep a leaving player's kits for 60 s. DataManager's leave save reads them; clearing them in the
-- same PlayerRemoving moment only worked because Roblox happens to run DataManager's handler first (handlers fire newest
-- first). If that order ever changed, the leave save would have written an EMPTY kit list.
Players.PlayerRemoving:Connect(function(player)
	task.delay(60, function()
		if player.Parent ~= Players then playerData[player] = nil end
	end)
end)

-- Initialize existing players
for _, player in ipairs(Players:GetPlayers()) do
	initPlayer(player)
end

-- Replace a player's entire owned kit set (used by data persistence)
function InventoryManager:setKits(player, kitList)
	initPlayer(player)
	playerData[player].kits = {}
	for _, kitName in ipairs(kitList or {}) do
		playerData[player].kits[kitName] = true
	end
	local ev = ReplicatedStorage:FindFirstChild("InventoryUpdate")
	if ev then
		ev:FireClient(player, "FullKitList", playerData[player].kits)
	end
end

-- Add a kit to player's inventory (called when they unlock it)
function InventoryManager:addKit(player, kitName)
	initPlayer(player)
	local wasOwned = playerData[player].kits[kitName] == true
	playerData[player].kits[kitName] = true
	-- Fire remote to client to update UI
	local ev = ReplicatedStorage:FindFirstChild("InventoryUpdate")
	if ev then ev:FireClient(player, "KitAdded", kitName) end
	-- Milestone: award the Celestial Blessing badge the FIRST time a CELESTIAL kit
	-- is genuinely unlocked (not when restoring saved kits via setKits).
	if not wasOwned and kitRarities[kitName] == "CELESTIAL" and BadgeManager then
		BadgeManager:award(player, "CelestialBlessing")
	end
	return true
end

-- Check if player owns a kit
function InventoryManager:hasKit(player, kitName)
	return playerData[player] and playerData[player].kits[kitName] == true
end

-- Get all owned kits for a player
function InventoryManager:getKits(player)
	initPlayer(player)
	return playerData[player].kits
end

-- Add an item to inventory
function InventoryManager:addItem(player, itemName, amount)
	initPlayer(player)
	amount = amount or 1
	local data = playerData[player]
	data.items[itemName] = (data.items[itemName] or 0) + amount
	local ev = ReplicatedStorage:FindFirstChild("InventoryUpdate")
	if ev then ev:FireClient(player, "ItemAdded", {name = itemName, count = data.items[itemName]}) end
end

-- Remove an item
function InventoryManager:removeItem(player, itemName, amount)
	initPlayer(player)
	amount = amount or 1
	local data = playerData[player]
	if data.items[itemName] then
		data.items[itemName] = math.max(0, data.items[itemName] - amount)
		if data.items[itemName] <= 0 then data.items[itemName] = nil end
	end
end

-- Get all items
function InventoryManager:getItems(player)
	initPlayer(player)
	return playerData[player].items
end

-- NOTE: Do NOT auto-add kits on SelectKit. Owning a kit must come from
-- the roll system or reward systems only, otherwise players can unlock every
-- kit just by clicking them in the Classes UI.

return InventoryManager
````

## s0172-part-1

Path: `ServerScriptService/InventoryRequestHandler.server.lua`

Class: Script. Source line 1; part 1 of 1. Full script SHA-256: `f2c65d2dde5ab79bd47d6ca4e4dfea30947bd515e8b0cb97ee4563d4da296680`.

````lua
-- InventoryRequestHandler: sends player's unlocked kits when client requests
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local SSS = game:GetService("ServerScriptService")

local InventoryManager = require(SSS:WaitForChild("InventoryManager", 5))
local AntiCheat = require(SSS:WaitForChild("AntiCheat", 5))
local requestEvent = ReplicatedStorage:WaitForChild("RequestInventory", 5)
local updateEvent = ReplicatedStorage:WaitForChild("InventoryUpdate", 5)

requestEvent.OnServerEvent:Connect(function(player)
	if not AntiCheat:isSane(player) then return end
	if not AntiCheat:rateLimit(player, "RequestInventory", 4, 5) then return end
	local kits = InventoryManager:getKits(player)
	updateEvent:FireClient(player, "FullKitList", kits)
end)
````

## s0173-part-1

Path: `ServerScriptService/InviteRewards.server.lua`

Class: Script. Source line 1; part 1 of 1. Full script SHA-256: `de609b3657c835db85afaf2afa6792e074c3a5086ad919bfc8059424e177ab4b`.

````lua
-- InviteRewards v827 (Tab, Nov 8 2026, SOP Test): the Free Rolls panel's server.
-- Owner, Nov 8 11:23 AM: "if they js join the group and favorite and like the game they get 10 free rolls everyday ... make it so
-- it's like, favorite AND join the group not js 2 of them".
-- RULE NOW: 10 Rolls once per UTC day when the player is IN THE GROUP and HAS FAVORITED the game, both checked at the moment of the claim.
--   * group: checked here on the server, live (GroupService:GetGroupsAsync, Player:IsInGroup as the fallback), on the group id from
--     ReplicatedStorage.FreeRollsConfig.GroupId (falls back to ShopConfig.GroupId). No group id set = the step can't be done yet.
--   * favorite: Roblox has NO server-side favorite check. The client reads AvatarEditorService:GetFavorite(PlaceId) right before
--     the claim and sends what it read; the server takes that answer (same trust as before, but now re-read at every claim instead of
--     a flag saved forever, so un-favoriting stops the reward).
--   * like: no Roblox API can see a like, so it is only asked for in the panel, never required.
--   * invite: still a button in the panel (Roblox's invite prompt); it no longer gates the rolls.
-- CLOCK: once per UTC date. The claim moment is stored in the SAME saved key as before (InviteRollsLastClaim = os.time(), DataManager
--   saves it); a claim is allowed when that moment's UTC date is not today's. The +10 goes through the same path as before (Rolls attribute).
-- Before v827: invite + favorite (client flags saved once) per rolling 24 h; the group step was "coming soon" and didn't count.
local Players = game:GetService("Players")
local RS = game:GetService("ReplicatedStorage")
local SSS = game:GetService("ServerScriptService")
local GroupService = game:GetService("GroupService")
local AntiCheat = require(SSS:WaitForChild("AntiCheat", 5))

local okCfg, CFG = pcall(function() return require(RS:WaitForChild("FreeRollsConfig", 10)) end)
if not okCfg or type(CFG) ~= "table" then CFG = {} end
local REWARD = tonumber(CFG.Reward) or 10

local remote = RS:FindFirstChild("InviteRewards")
if not remote then
	remote = Instance.new("RemoteEvent")
	remote.Name = "InviteRewards"
	remote.Parent = RS
end

local function groupId()
	local id = tonumber(CFG.GroupId) or 0
	if id <= 0 then
		local ok, shop = pcall(function() return require(RS:WaitForChild("ShopConfig", 5)) end)
		id = ok and type(shop) == "table" and tonumber(shop.GroupId) or 0
	end
	return (id and id > 0) and math.floor(id) or 0
end
RS:SetAttribute("FreeRollsGroupId", groupId())

local function utcDate(t) return os.date("!%Y-%m-%d", t) end
local function untilMidnight() local now = os.time() return 86400 - (now % 86400) end
local function claimedToday(player)
	local last = tonumber(player:GetAttribute("InviteRollsLastClaim")) or 0
	return last > 0 and utcDate(last) == utcDate(os.time())
end

-- live membership read (a server-side IsInGroup is cached for the session; GetGroupsAsync sees a join made mid-game)
local function isMember(player, gid)
	local ok, groups = pcall(function() return GroupService:GetGroupsAsync(player.UserId) end)
	if ok and type(groups) == "table" then
		for _, g in ipairs(groups) do
			if type(g) == "table" and tonumber(g.Id) == gid then return true end
		end
		return false
	end
	local ok2, inGroup = pcall(function() return player:IsInGroup(gid) end)
	if ok2 then return inGroup == true end
	return nil
end
local lastGroupCheck = {}
local function refreshGroup(player, force)
	local gid = groupId()
	if gid == 0 then player:SetAttribute("InviteStep_Group", false) return false end
	local t = os.clock()
	if not force and lastGroupCheck[player] and t - lastGroupCheck[player] < 2 then return player:GetAttribute("InviteStep_Group") == true end
	lastGroupCheck[player] = t
	local m = isMember(player, gid)
	if m ~= nil then player:SetAttribute("InviteStep_Group", m) end
	return player:GetAttribute("InviteStep_Group") == true
end

local claiming = {}
remote.OnServerEvent:Connect(function(player, action, arg)
	if not AntiCheat:isSane(player) then return end
	if not AntiCheat:rateLimit(player, "InviteRewards", 8, 10) then return end
	if not player:GetAttribute("DataLoaded") then return end
	if action == "step" then
		if arg == "invite" and player:GetAttribute("InviteStep_Invite") ~= true then player:SetAttribute("InviteStep_Invite", true) end
	elseif action == "fav" then
		-- the client's live GetFavorite read (true / false)
		if type(arg) == "boolean" then player:SetAttribute("InviteStep_Favorite", arg) end
	elseif action == "group" then
		refreshGroup(player, false)
	elseif action == "claim" then
		if claiming[player] then return end
		claiming[player] = true
		local ok, err = pcall(function()
			if type(arg) == "boolean" then player:SetAttribute("InviteStep_Favorite", arg) end
			local inGroup = refreshGroup(player, true)
			local fav = player:GetAttribute("InviteStep_Favorite") == true
			if claimedToday(player) then
				remote:FireClient(player, "wait", untilMidnight())
			elseif groupId() == 0 then
				remote:FireClient(player, "nogroup")
			elseif not (inGroup and fav) then
				remote:FireClient(player, "steps", inGroup, fav)
			else
				-- mark FIRST, then grant (same order as every reward here)
				player:SetAttribute("InviteRollsLastClaim", os.time())
				player:SetAttribute("Rolls", (player:GetAttribute("Rolls") or 0) + REWARD)
				remote:FireClient(player, "claimed", REWARD, untilMidnight())
			end
		end)
		claiming[player] = nil
		if not ok then warn("[InviteRewards] claim failed: " .. tostring(err)) remote:FireClient(player, "error") end
	end
end)

local function onJoin(player)
	task.spawn(function()
		local t0 = os.clock()
		while player.Parent and not player:GetAttribute("DataLoaded") and os.clock() - t0 < 60 do task.wait(0.5) end
		if player.Parent then refreshGroup(player, true) end
	end)
end
Players.PlayerAdded:Connect(onJoin)
for _, p in ipairs(Players:GetPlayers()) do onJoin(p) end
Players.PlayerRemoving:Connect(function(player) claiming[player] = nil lastGroupCheck[player] = nil end)
````

## s0174-part-1

Path: `ServerScriptService/ItemCap.lua`

Class: ModuleScript. Source line 1; part 1 of 1. Full script SHA-256: `3f84e6631a56d05600c9fc73e72c36873039e479acc13d0a643808039b15863d`.

````lua
-- ItemCap (ItemsV2, Tab lane C2, Oct 14 2026; replaces the v60 module, same API): a fighter holds at most MAX items.
-- ITEMS-REBUILD grant pacing: cap 6 held (was 20), and the starter SWORD is not counted (everyone always has it).
-- RoundSystem's 10 s grant and the centre loot skip a full fighter; a Tool picked up off the ground past the cap is put
-- back where it was (not touchable for 3 s). Items stay droppable (the Sword can't be dropped).
local Players = game:GetService("Players")
local RS = game:GetService("ReplicatedStorage")

local ItemCap = { MAX = 6, TOAST_GAP = 15 }

local function counts(t)
	if not t:IsA("Tool") then return false end
	if t:GetAttribute("SOPStarter") then return false end -- the starter Sword
	return true
end
local function countIn(container)
	local n = 0
	if container then
		for _, t in ipairs(container:GetChildren()) do if counts(t) then n += 1 end end
	end
	return n
end
ItemCap.counts = counts

function ItemCap.count(player)
	return countIn(player:FindFirstChild("Backpack")) + countIn(player.Character)
end
function ItemCap.isFull(player) return ItemCap.count(player) >= ItemCap.MAX end
-- a bot keeps its unequipped items in its BotBackpack (ServerStorage, like a player's Backpack), holds one at a time
local BB = nil
pcall(function() BB = require(game:GetService("ServerScriptService"):WaitForChild("BotBackpack", 5)) end)
function ItemCap.countModel(model) return countIn(model) + countIn(BB and BB.get(model, false)) end
function ItemCap.isModelFull(model) return ItemCap.countModel(model) >= ItemCap.MAX end

local lastToast = {}
function ItemCap.toast(player)
	local now = os.clock()
	if lastToast[player] and now - lastToast[player] < ItemCap.TOAST_GAP then return end
	lastToast[player] = now
	local ev = RS:FindFirstChild("RoundUIEvent")
	if ev then ev:FireClient(player, "BackpackFull", "Backpack full! (" .. ItemCap.MAX .. " items)") end
end

local function onToolAdded(player, tool)
	if not counts(tool) then return end
	if ItemCap.count(player) <= ItemCap.MAX then return end
	local handle = tool:FindFirstChild("Handle")
	local cf = handle and handle:IsA("BasePart") and handle.CFrame
	tool.Parent = workspace
	if cf then
		handle.CFrame = cf
		handle.CanTouch = false
		task.delay(3, function() if handle.Parent then handle.CanTouch = true end end)
	end
	ItemCap.toast(player)
end

local function watch(player)
	local function hookBackpack(bp)
		if bp and bp:IsA("Backpack") then bp.ChildAdded:Connect(function(c) onToolAdded(player, c) end) end
	end
	hookBackpack(player:FindFirstChild("Backpack"))
	player.ChildAdded:Connect(hookBackpack)
	local function hookChar(ch) if ch then ch.ChildAdded:Connect(function(c) onToolAdded(player, c) end) end end
	hookChar(player.Character)
	player.CharacterAdded:Connect(hookChar)
end
for _, p in ipairs(Players:GetPlayers()) do watch(p) end
Players.PlayerAdded:Connect(watch)
Players.PlayerRemoving:Connect(function(p) lastToast[p] = nil end)

return ItemCap
````

## s0175-part-1

Path: `ServerScriptService/ItemGate.lua`

Class: ModuleScript. Source line 1; part 1 of 1. Full script SHA-256: `5341e5f182d14d996cd4c10f694ba07a79860ddb29cd90f7814792bc1ae91588`.

````lua
-- ItemGate (ModuleScript). Keeps every non-AI item out of the game while EnabledItems.ALL is false.
-- Layers: (1) ServerStorage.Items is swept, so loot, the RoundSystem 10 s give, ItemPace5s and bots only see enabled Tools;
-- (2) a Tool that still reaches a Backpack, a Character, a bot BotBackpack or the Workspace is removed and, for a player, swapped
-- for an enabled item. Gated Tools are parked in ServerStorage.ItemGate_Disabled, never deleted from there.
-- EnabledItems.ALL = true turns every hook into a no-op.
local Players = game:GetService("Players")
local RS = game:GetService("ReplicatedStorage")
local SS = game:GetService("ServerStorage")
local SSS = game:GetService("ServerScriptService")
local Workspace = game:GetService("Workspace")

local IS = RS:WaitForChild("ItemSystem")
local EN = require(IS:WaitForChild("EnabledItems"))
local Models = require(IS:WaitForChild("ItemModels"))

local M = {}
M.removed = 0

-- names of every item Tool that exists in the old pools, captured before anything is swept
local known = {}
local started = false

local function slugOf(tool)
	local s = tool:GetAttribute("R20Slug")
	if type(s) == "string" and s ~= "" then
		return s
	end
	return Models.slugFor(tool.Name)
end

local function isItemTool(tool)
	if known[tool.Name] then
		return true
	end
	return tool:GetAttribute("ItemId") ~= nil or tool:GetAttribute("Rarity") ~= nil or tool:GetAttribute("Roster20") == true
end

function M.allowed(tool)
	if EN.ALL then
		return true
	end
	if not (typeof(tool) == "Instance" and tool:IsA("Tool")) then
		return true
	end
	if tool:GetAttribute("SOPStarter") then
		return true
	end
	if tool:GetAttribute("Roster20") == true then
		return EN.isEnabled(slugOf(tool))
	end
	return not isItemTool(tool)
end

local function disabledFolder()
	local f = SS:FindFirstChild("ItemGate_Disabled")
	if not f then
		f = Instance.new("Folder")
		f.Name = "ItemGate_Disabled"
		f.Parent = SS
	end
	return f
end

local function noteKnown(folder)
	if not folder then
		return
	end
	for _, t in ipairs(folder:GetChildren()) do
		if t:IsA("Tool") and not t:GetAttribute("SOPStarter") then
			known[t.Name] = true
		end
	end
end

function M.sweepItems()
	if EN.ALL then
		return
	end
	local items = SS:FindFirstChild("Items")
	if not items then
		return
	end
	for _, t in ipairs(items:GetChildren()) do
		if t:IsA("Tool") and not M.allowed(t) then
			t:SetAttribute("GateDisabled", true)
			t.Parent = disabledFolder()
		end
	end
end

-- name -> Tool of the enabled items in ServerStorage.Items, read live (the cached pools in RoundSystem and ItemPace5s can be stale)
function M.livePool()
	local pool = {}
	local items = SS:FindFirstChild("Items")
	if items then
		for _, t in ipairs(items:GetChildren()) do
			if t:IsA("Tool") and M.allowed(t) then
				pool[t.Name] = t
			end
		end
	end
	return pool
end

local function replaceFor(player, wasEquipped, expectedCharacter)
	if not (player and player.Parent) or player.Character ~= expectedCharacter then
		return
	end
	local ItemCap = nil
	pcall(function()
		ItemCap = require(SSS:WaitForChild("ItemCap", 2))
	end)
	if not player.Parent or player.Character ~= expectedCharacter then return end
	if ItemCap and ItemCap.isFull(player) then
		return
	end
	local names = {}
	local pool = M.livePool()
	for name in pairs(pool) do
		names[#names + 1] = name
	end
	if #names == 0 then
		return
	end
	local clone = pool[names[math.random(1, #names)]]:Clone()
	local char = player.Character
	local hum = char and char:FindFirstChildOfClass("Humanoid")
	if wasEquipped and hum then
		clone.Parent = char
		pcall(function()
			hum:EquipTool(clone)
		end)
	else
		local bp = player:FindFirstChildOfClass("Backpack")
		if bp then
			clone.Parent = bp
		else
			clone:Destroy()
		end
	end
end

local function strip(tool, player, wasEquipped)
	if not tool.Parent or M.allowed(tool) then
		return
	end
	M.removed += 1
	warn("[ItemGate] removed non-AI item '" .. tool.Name .. "'")
	tool:Destroy()
	if player then
		task.defer(replaceFor, player, wasEquipped, player.Character)
	end
end

local function watchContainer(container, player, equipped)
	if not container then
		return
	end
	for _, c in ipairs(container:GetChildren()) do
		if c:IsA("Tool") then
			task.defer(strip, c, player, equipped)
		end
	end
	container.ChildAdded:Connect(function(c)
		if c:IsA("Tool") then
			task.defer(strip, c, player, equipped)
		end
	end)
end

local function watchPlayer(player)
	local bp = player:FindFirstChildOfClass("Backpack") or player:WaitForChild("Backpack", 10)
	watchContainer(bp, player, false)
	local function onChar(char)
		watchContainer(char, player, true)
	end
	if player.Character then
		onChar(player.Character)
	end
	player.CharacterAdded:Connect(onChar)
end

function M.start()
	if started then
		return
	end
	started = true
	local items = SS:WaitForChild("Items", 30)
	noteKnown(items)
	for _, f in ipairs(SS:GetChildren()) do
		if f:IsA("Folder") and (string.find(f.Name, "^ShelvedItems") or string.find(f.Name, "^NewItemsNov15_Off")) then
			noteKnown(f)
		end
	end
	if items then
		M.sweepItems()
		items.ChildAdded:Connect(function(c)
			if c:IsA("Tool") then
				task.defer(M.sweepItems)
			end
		end)
	end
	for _, p in ipairs(Players:GetPlayers()) do
		task.spawn(watchPlayer, p)
	end
	Players.PlayerAdded:Connect(function(p)
		task.spawn(watchPlayer, p)
	end)
	-- bots keep their items in ServerStorage.BotBackpacks.<id>
	local function watchBots(root)
		for _, f in ipairs(root:GetChildren()) do
			if f:IsA("Folder") then
				watchContainer(f, nil, false)
			end
		end
		root.ChildAdded:Connect(function(f)
			if f:IsA("Folder") then
				task.defer(watchContainer, f, nil, false)
			end
		end)
	end
	task.spawn(function()
		local bots = SS:FindFirstChild("BotBackpacks") or SS:WaitForChild("BotBackpacks", 60)
		if bots then
			watchBots(bots)
		end
	end)
	-- loot and drops lying in the world
	Workspace.DescendantAdded:Connect(function(d)
		if d.ClassName == "Tool" then
			-- a Tool held by a character is handled by the per-player watcher (it can swap in a replacement)
			local p = d.Parent
			if p and p:IsA("Model") and p:FindFirstChildOfClass("Humanoid") and Players:GetPlayerFromCharacter(p) then
				return
			end
			task.defer(strip, d, nil, false)
		end
	end)
	print("[ItemGate] AI-only item gate on; enabled slugs: " .. tostring(#(function()
		local n = {}
		for k in pairs(EN.ENABLED) do
			n[#n + 1] = k
		end
		return n
	end)()))
end

return M
````

## s0176-part-1

Path: `ServerScriptService/ItemGateServer.server.lua`

Class: Script. Source line 1; part 1 of 1. Full script SHA-256: `ee8374fa29280fcbe146debfdabf4b86dddd24b479511fc6f39909f98c143b4f`.

````lua
-- ItemGateServer. Starts ItemGate: only the 15 AI-model items (ReplicatedStorage.ItemSystem.EnabledItems) can be handed out.
-- Set EnabledItems.ALL = true to bring every old item pool back.
local Gate = require(script.Parent:WaitForChild("ItemGate"))
Gate.start()
````
