-- SOPKitSoundFeel (assistant kit sound lab, Oct 15 2026, SOP Test v288): CLIENT-ONLY sound + feel for all 17 kits.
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
	local gen = feelGen
	local tier = def.tier or 1
	-- v97x (assistant bug hunt): Settings > Screen Flash off = no kit-colour screen flash (the sound and the camera feel stay)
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
			while gen == feelGen and os.clock() - t0 < dur do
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
