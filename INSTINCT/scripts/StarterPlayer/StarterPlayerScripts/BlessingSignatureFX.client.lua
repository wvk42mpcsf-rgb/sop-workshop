-- READ-ONLY EXPORT of Survive On Pillars (SOP Test) live v564, 2026-10-30.
-- Instance: StarterPlayer.StarterPlayerScripts.BlessingSignatureFX (LocalScript). Editing this file changes nothing in the game.
-- Owner names, user ids and redeem codes are redacted; everything else is the real source.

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
local function canSpawn(n) return live + (n or 1) <= LIVE_CAP end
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
local RAGE = Color3.fromRGB(255, 50, 60)
local KEYW = Color3.fromRGB(245, 245, 245)
local KEYD = Color3.fromRGB(40, 40, 48)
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

-- ===== Keyboard Warrior: keycaps + red sparks on each smash (KeyboardWarriorEvent "slam") =====
local function kwSmash(char)
	local root = char:FindFirstChild("HumanoidRootPart")
	if not root or not alive(char) then return end
	local at = (root.CFrame * CFrame.new(0, -1.4, -2.4)).Position
	ring(at, 0.6, 4.2, 0.3, RAGE, 0.15)
	for i = 1, 6 do
		if not canSpawn(1) then break end
		local k = fxPart({ Name = "Keycap", Size = Vector3.new(0.5, 0.28, 0.5), Color = (i % 2 == 0) and KEYD or KEYW, Material = Enum.Material.SmoothPlastic,
			CFrame = CFrame.new(at) * CFrame.Angles(math.random() * 6, math.random() * 6, math.random() * 6) }, 0.75)
		local d = Vector3.new(math.random() - 0.5, 0, math.random() - 0.5)
		d = (d.Magnitude > 0.01 and d.Unit or Vector3.new(1, 0, 0)) * (2 + math.random() * 2.5) + Vector3.new(0, 2.2 + math.random() * 2, 0)
		tween(k, 0.7, { CFrame = CFrame.new(at + d) * CFrame.Angles(math.random() * 9, math.random() * 9, 0), Transparency = 1 })
		local s = fxPart({ Name = "Spark", Shape = Enum.PartType.Ball, Size = Vector3.new(0.3, 0.3, 0.3), Color = RAGE, CFrame = CFrame.new(at) }, 0.4)
		tween(s, 0.35, { CFrame = CFrame.new(at + d * 0.7), Size = Vector3.new(0.05, 0.05, 0.05), Transparency = 1 })
	end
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
listen("KeyboardWarriorEvent", function(what, plr)
	if what ~= "slam" then return end
	local c = charIfAvatar(plr, "Keyboard Warrior")
	if not c then return end
	for _, t in ipairs({ 0.3, 0.45, 0.62 }) do task.delay(t, function() if c.Parent then kwSmash(c) end end) end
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
