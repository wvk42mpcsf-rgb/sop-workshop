# v1387 source pack 44

Dated Nov 28, 2026 reference, exported Nov 28. Not the current game. Redacted placeholders must never be deployed. These are excerpts from separate scripts, not one executable file. Use the script index to find every part and its original path. No code has been changed.

## s0467-part-1

Path: `StarterPlayer/StarterPlayerScripts/KnockoffFX.client.lua`

Class: LocalScript. Source line 1; part 1 of 1. Full script SHA-256: `5e2029f0f03f1e1ed7155a131bef2e9f349255e6fe404a0c7517895b87650ae7`.

````lua
-- KnockoffFX (Tab, Oct 13 2026, SOP Test v227; v228: the splash is now WaterFX's layered realistic one; the owner 8:36 PM: knock-offs "more exaggerated and clip worthy ... but it
-- shouldn't be too easy to knock people off"). CLIENT ONLY, VISUALS ONLY: nothing here touches knockback, hits, damage,
-- cooldowns, physics or who wins. Everything it makes is local (workspace.SOPKnockFX, PlayerGui.KnockoffFXGui).
--   * knocked off = the server's KnockTag marked a hit on that body (LastHitTime) and within 3 s the body drops well below
--     where it was hit, falling fast. Then:
--       - other people's / bots' bodies TUMBLE: their root joint's C0 spins on YOUR screen only (their physics are not ours
--         and are untouched); your own body never gets the spin, so your own movement is exactly as before
--       - a "KNOCKED OFF!" pop over the falling body; if YOU did it, a "YOU KNOCKED <name> OFF!" pop on your screen;
--         if it is you, a "KNOCKED OFF!" pop on yours
--       - when that body hits the water: WaterFX's layered realistic splash (v228), one per impact, with its heavy sound
--   * the round's final elimination (the "Winner" event): ~1 s slow-mo feel on every client: a camera FOV punch, the last
--     splash's particles and the last tumble run at a fraction of the speed, a low splash sound, and a bright win flash.
-- Works with KillCam (v226): the kill cam shows the knocker; this script only paints effects. Reduced Motion: no FOV
-- punch, no screen flash, no tumble (pops and splashes stay).
-- v229 (the owner 9:45 PM, kill credit = the last hitter, no time limit): the knock-off also triggers for ANY body that has
--   a recorded hitter this life (the server's LastHitBy) when it drops 12+ studs below where it last stood while falling
--   fast, or at the latest when it hits the water - not only within 3 s of the hit. Nobody hit it this life -> nothing.
-- v395 (Tab, Oct 22; real-client playtest bug: sudden-death drownings were labelled "KNOCKED OFF!"): a body the rising water
--   reaches while it is standing (not falling, no hit in the last 3 s) is a DROWNING, not a knock-off: no "KNOCKED OFF!", and
--   when the server says "<name> drowned!" it gets a "DROWNED!" pop instead. shared.SOPIsRiseDrown(model) / SOPRiseDrownedNames
--   let the kill feed and the kill cam use the same rule. Look only; who gets the kill (the server's KnockTag) is unchanged.
-- ROLLBACK: StarterPlayerScripts.KnockoffFX.Disabled = true (or delete it).
-- Nov 23 (game feel: KO reward pill + streaks + REVENGE): when YOU get a KO, a small "+50  •  +25 XP" pill shows
-- (the v1344 KO reward: 50 coins + 25 BP XP — it used to show only on the results card). Killstreaks: DOUBLE KO (2),
-- TRIPLE KO (3), RAMPAGE (4+) in the same round; REVENGE when you KO the one who last KO'd you. Small pills only —
-- the big screenPop stays gated by QuietHUD. The pill is gated on the server's 15 s KO window (EconomyNov10.KO_WINDOW)
-- so it never shows a reward the server did not pay. Client look only; no economy or kill credit changes.
local Players = game:GetService("Players")
local RS = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")
local Debris = game:GetService("Debris")

local player = Players.LocalPlayer
local pg = player:WaitForChild("PlayerGui")

local SEA_Y = 0
local KNOCK_WINDOW = 3     -- s after a hit in which a big drop counts as a knock-off
local DROP = 12            -- studs below the spot you were hit at (more than a hop down to a lower pillar)
local FALL_SPEED = -22     -- studs/s downward
local SPIN_TIME = 2.6      -- s max tumble
local POP_RANGE = 260      -- studs: world pops only near the camera
local INK = Color3.fromRGB(17, 17, 21)
local WHITE = Color3.fromRGB(255, 255, 255)
local CORAL = Color3.fromRGB(242, 66, 60)
local YELLOW = Color3.fromRGB(255, 190, 30)
local FONT = Enum.Font.FredokaOne
local SND_SPLASH = "rbxassetid://126105529228330"
local SND_SPLASH_HEAVY = "rbxassetid://9120585252" -- v228: big water splash (same as WaterFX bodies)
local SND_WHOOSH = "rbxassetid://9126229255"
local SND_KO = "rbxassetid://79476956608476"
-- QuietHUD (Tab, helper #10, Nov 10 2026; owner Nov 9 10:57 PM: the big "You knocked off" text is "so big and incessant and the
-- kill cam is Alr there and so is the top right kill count"): with ReplicatedStorage.QuietHUD (BoolValue) true or missing, the
-- big knock-off / drowned pops are off. Sounds, tumble, splashes, hit flash and shake stay. UNDO: set QuietHUD.Value = false.
local function quietHUD() local q = RS:FindFirstChild("QuietHUD") return not (q and q:IsA("BoolValue") and q.Value == false) end

local function reduced() return player:GetAttribute("ReducedMotion") == true end

-- Nov 23: per-round KO count + who last KO'd you (for REVENGE). Reset on Intermission / RoundStart below.
local myKOs = 0
local lastKiller = nil
local KO_WINDOW = 15 -- mirrors EconomyNov10.KO_WINDOW (server pays the KO reward only inside this window)

local old = workspace:FindFirstChild("SOPKnockFX")
if old then old:Destroy() end
local folder = Instance.new("Folder")
folder.Name = "SOPKnockFX"
if not pcall(function() folder.Parent = workspace end) then folder.Parent = workspace.Terrain end

local function vpart(name, size, cf)
	local p = Instance.new("Part")
	p.Name = name p.Size = size p.CFrame = cf
	p.Anchored = true p.CanCollide = false p.CanTouch = false p.CanQuery = false p.CastShadow = false p.Massless = true
	p.Transparency = 1 p.Material = Enum.Material.SmoothPlastic
	p.Parent = folder
	return p
end
local function ns(t) local k = {} for i = 1, #t, 2 do table.insert(k, NumberSequenceKeypoint.new(t[i], t[i + 1])) end return NumberSequence.new(k) end
local function emitter(parent, props)
	local e = Instance.new("ParticleEmitter")
	e.Rate = 0 e.LightInfluence = 1
	for k, v in pairs(props) do e[k] = v end
	e.Parent = parent
	return e
end
local function sound(id, parent, vol, speed)
	local s = Instance.new("Sound")
	s.SoundId = id s.Volume = vol or 1 s.PlaybackSpeed = speed or 1
	s.RollOffMinDistance = 30 s.RollOffMaxDistance = 600
	s.Parent = parent
	pcall(function() s:Play() end)
	Debris:AddItem(s, 6)
	return s
end

---------------------------------------------------------------- where the water is (read only, same rule as WaterFX)
local killPlane, nextLook = nil, 0
local function surfaceY()
	local now = os.clock()
	if (not killPlane or not killPlane.Parent) and now >= nextLook then
		nextLook = now + 2
		local arena = workspace:FindFirstChild("Arena")
		local wc = arena and arena:FindFirstChild("WaterController")
		killPlane = wc and wc:FindFirstChild("KillPlane")
	end
	if killPlane and killPlane.Parent and killPlane.Position.Y > -40 then return math.max(SEA_Y, killPlane.Position.Y - 1) end
	return SEA_Y
end

---------------------------------------------------------------- screen pops (Shop style: chunky FredokaOne, ink stroke)
local gui = Instance.new("ScreenGui")
gui.Name = "KnockoffFXGui"
gui.ResetOnSpawn = false
gui.IgnoreGuiInset = true
gui.DisplayOrder = 25
gui.Parent = pg
local okDP, DP = pcall(function() return require(RS:WaitForChild("DeviceProfile", 10)) end)
if not okDP then DP = nil end

local popSeq = 0
local popLabel = Instance.new("TextLabel")
popLabel.Name = "Pop"
popLabel.AnchorPoint = Vector2.new(0.5, 0.5)
popLabel.Position = UDim2.fromScale(0.5, 0.3)
popLabel.Size = UDim2.fromOffset(640, 70)
popLabel.BackgroundTransparency = 1
popLabel.Font = FONT
popLabel.TextScaled = true
popLabel.TextColor3 = WHITE
popLabel.Visible = false
popLabel.Parent = gui
local popStroke = Instance.new("UIStroke") popStroke.Thickness = 5 popStroke.Color = INK popStroke.LineJoinMode = Enum.LineJoinMode.Round popStroke.Parent = popLabel
local popGrad = Instance.new("UIGradient") popGrad.Rotation = 90 popGrad.Parent = popLabel
local popScale = Instance.new("UIScale") popScale.Parent = popLabel
local function screenPop(text, top, bottom)
	popSeq += 1
	local my = popSeq
	local hs = (DP and DP.HudScale) or 1
	popLabel.Text = text
	popGrad.Color = ColorSequence.new(top, bottom)
	popLabel.Visible = true
	popLabel.TextTransparency = 0 popStroke.Transparency = 0
	popLabel.Rotation = math.random(-4, 4)
	popScale.Scale = 0.4 * hs
	TweenService:Create(popScale, TweenInfo.new(0.15, Enum.EasingStyle.Back, Enum.EasingDirection.Out), { Scale = hs }):Play()
	task.delay(1.1, function()
		if my ~= popSeq then return end
		TweenService:Create(popScale, TweenInfo.new(0.12, Enum.EasingStyle.Quad, Enum.EasingDirection.In), { Scale = 1.25 * hs }):Play()
		TweenService:Create(popLabel, TweenInfo.new(0.12), { TextTransparency = 1 }):Play()
		TweenService:Create(popStroke, TweenInfo.new(0.12), { Transparency = 1 }):Play()
		task.delay(0.13, function() if my == popSeq then popLabel.Visible = false end end)
	end)
end

-- Nov 23: small KO reward / streak pill. NOT the big screenPop (QuietHUD gates that one off for a reason).
-- Small, brief, informative — it stays even when QuietHUD is on (it is information, not noise).
local function smallPop(text, color, y)
	local lbl = Instance.new("TextLabel")
	lbl.Name = "KOPill"
	lbl.AnchorPoint = Vector2.new(0.5, 0.5)
	lbl.Position = UDim2.fromScale(0.5, y or 0.42)
	lbl.Size = UDim2.fromOffset(360, 36)
	lbl.BackgroundTransparency = 1
	lbl.Font = FONT
	lbl.TextScaled = true
	lbl.Text = text
	lbl.TextColor3 = color or YELLOW
	lbl.Visible = true
	lbl.Parent = gui
	local st = Instance.new("UIStroke") st.Thickness = 3 st.Color = INK st.LineJoinMode = Enum.LineJoinMode.Round st.Parent = lbl
	local sc = Instance.new("UIScale") sc.Scale = 0.6 sc.Parent = lbl
	TweenService:Create(sc, TweenInfo.new(0.12, Enum.EasingStyle.Back, Enum.EasingDirection.Out), { Scale = 1 }):Play()
	TweenService:Create(lbl, TweenInfo.new(0.9, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), { Position = UDim2.fromScale(0.5, (y or 0.42) - 0.04), TextTransparency = 1 }):Play()
	TweenService:Create(st, TweenInfo.new(0.9), { Transparency = 1 }):Play()
	Debris:AddItem(lbl, 1.0)
end

-- a "KNOCKED OFF!" pop that rides over a falling body
local function worldPop(root, word, top, bottom)
	local cam = workspace.CurrentCamera
	if not cam or (cam.CFrame.Position - root.Position).Magnitude > POP_RANGE then return end
	local bb = Instance.new("BillboardGui")
	bb.Name = "KnockedOffPop"
	bb.Size = UDim2.fromOffset(230, 56)
	bb.StudsOffsetWorldSpace = Vector3.new(0, 4.5, 0)
	bb.AlwaysOnTop = true
	bb.LightInfluence = 0
	bb.MaxDistance = POP_RANGE
	bb.Adornee = root
	local t = Instance.new("TextLabel")
	t.Size = UDim2.fromScale(1, 1) t.BackgroundTransparency = 1 t.Font = FONT t.TextScaled = true
	t.Text = word or "KNOCKED OFF!" t.TextColor3 = WHITE t.Rotation = math.random(-6, 6)
	t.Parent = bb
	local st = Instance.new("UIStroke") st.Thickness = 4 st.Color = INK st.LineJoinMode = Enum.LineJoinMode.Round st.Parent = t
	local gr = Instance.new("UIGradient") gr.Rotation = 90 gr.Color = ColorSequence.new(top or Color3.fromRGB(255, 225, 90), bottom or YELLOW:Lerp(CORAL, 0.55)) gr.Parent = t
	local sc = Instance.new("UIScale") sc.Scale = 0.3 sc.Parent = t
	bb.Parent = pg -- (a BillboardGui in PlayerGui with an Adornee renders in the world)
	TweenService:Create(sc, TweenInfo.new(0.15, Enum.EasingStyle.Back, Enum.EasingDirection.Out), { Scale = 1 }):Play()
	task.delay(1.2, function()
		TweenService:Create(t, TweenInfo.new(0.2), { TextTransparency = 1 }):Play()
		TweenService:Create(st, TweenInfo.new(0.2), { Transparency = 1 }):Play()
	end)
	Debris:AddItem(bb, 1.5)
end

-- Batch 45 (floating KO reward, batch8 4d + game-feel §3; BedWars/Rivals
-- floating-numbers pattern): the HUD pill says what you earned, this says
-- WHERE. Gold "+50" + purple "+25 XP" float up from the spot the victim
-- went off. Killer-only (called from the same branch as the pill).
-- World-anchored on an invisible part at the KO spot, not on the victim's
-- Head — the character is destroyed on respawn, so a Head-parented
-- billboard would die with it (game-feel §3 pitfall).
local XP_PURPLE = Color3.fromRGB(196, 132, 255) -- SOP's XP colour (HudFeel xp)
local function rewardFloat(root)
	local cam = workspace.CurrentCamera
	if not cam or not root or not root.Parent then return end
	if (cam.CFrame.Position - root.Position).Magnitude > POP_RANGE then return end
	local spot = vpart("KORewardSpot", Vector3.new(0.5, 0.5, 0.5), CFrame.new(root.Position))
	local bb = Instance.new("BillboardGui")
	bb.Name = "KORewardFloat"
	bb.Size = UDim2.fromOffset(200, 64)
	bb.StudsOffsetWorldSpace = Vector3.new(0, 3.5, 0)
	bb.AlwaysOnTop = true
	bb.LightInfluence = 0
	bb.MaxDistance = POP_RANGE
	bb.Adornee = spot
	local function rewardLabel(text, color, y)
		local t = Instance.new("TextLabel")
		t.Size = UDim2.new(1, 0, 0.5, 0) t.Position = UDim2.new(0, 0, y, 0)
		t.BackgroundTransparency = 1 t.Font = FONT t.TextScaled = true
		t.Text = text t.TextColor3 = color
		t.Parent = bb
		local st = Instance.new("UIStroke") st.Thickness = 3 st.Color = INK st.LineJoinMode = Enum.LineJoinMode.Round st.Parent = t
		return t
	end
	local gold = rewardLabel("+50", YELLOW, 0)
	local xp = rewardLabel("+25 XP", XP_PURPLE, 0.5)
	bb.Parent = pg -- (a BillboardGui in PlayerGui with an Adornee renders in the world)
	TweenService:Create(bb, TweenInfo.new(1.0, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), { StudsOffsetWorldSpace = Vector3.new(0, 6.5, 0) }):Play()
	TweenService:Create(gold, TweenInfo.new(1.0, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), { TextTransparency = 1 }):Play()
	TweenService:Create(xp, TweenInfo.new(1.0, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), { TextTransparency = 1 }):Play()
	Debris:AddItem(bb, 1.1)
	Debris:AddItem(spot, 1.1)
end

---------------------------------------------------------------- the splash (v228: WaterFX's layered realistic splash)
-- v228: the knock-off splash IS WaterFX's realistic splash (spray crown + column, droplets, foam ring, mist, ripples,
-- heavy sound), sized by the impact speed. WaterFX also splashes every body that hits the water; it recognises the same
-- impact and hands back the one splash, so they never double up. v227's own geyser/spray/shock ring are gone.
local lastSplash = nil -- { t, ems, pos, holder }
local function bigSplash(pos, speed)
	if not _G.SOPWaterSplash then return end
	local s = _G.SOPSplashScale and _G.SOPSplashScale(speed) or math.clamp(1.0 + math.max(0, -speed) / 85, 1.0, 2.4)
	local ok, h = pcall(_G.SOPWaterSplash, pos.X, pos.Z, s, nil, true, { sound = true })
	if ok and type(h) == "table" and h.holder then
		lastSplash = { t = os.clock(), ems = h.ems or {}, pos = pos, holder = h.holder }
	end
end

---------------------------------------------------------------- tracking bodies
local tracked = {} -- [model] = state
-- v395c: declared here so the water-contact latch below can record the name (kill feed / kill cam read it by name)
local riseNames = {} -- [kill-feed name] = os.clock() it drowned in the rising water
local function feedNameOf(model)
	local plr = Players:GetPlayerFromCharacter(model)
	if plr then return plr.Name end
	return model:GetAttribute("BotName") or model.Name
end
-- v407 (collapse retune; two drownings were labelled "KNOCKED OFF BY ..."): (a) a body whose pillar crumbled under it (the
--   server's PillarCollapse stamps SOPCollapseFallAt) drowned, it wasn't knocked off; (b) when the water reaches within DROP
--   studs of where the body last stood, the water came to it (a flood), even if someone hit it in the last 3 s. Look only.
local function v407CollapseFall(model)
	local at = model and model:GetAttribute("SOPCollapseFallAt")
	return type(at) == "number" and workspace:GetServerTimeNow() - at < 8
end
-- v395: the rising water reached this body while it stood (no fall, no fresh hit) = a drowning, not a knock-off
local function v395RiseDrown(st, now)
	if st and st.model and v407CollapseFall(st.model) then return true end -- v407 (a)
	if not st or st.knocked then return false end
	if st.standY and st.lastPos and st.lastPos.Y < st.standY + 2 and surfaceY() >= st.standY - DROP and now - (st.lastStandAt or -1e9) < 1.5 then return true end -- v407 (b)
	if st.riseDrownAt and now - st.riseDrownAt < 10 then return true end
	return now - (st.lastStandAt or -1e9) < 0.6 and now - st.hitAt >= KNOCK_WINDOW
end
local lastTumble = nil
local function rootJoint(model)
	local hrp = model:FindFirstChild("HumanoidRootPart")
	local j = hrp and hrp:FindFirstChild("RootJoint")
	if j and j:IsA("Motor6D") then return j end
	local lt = model:FindFirstChild("LowerTorso")
	j = lt and lt:FindFirstChild("Root")
	if j and j:IsA("Motor6D") then return j end
	return nil
end
local function nameOf(model)
	local plr = Players:GetPlayerFromCharacter(model)
	if plr then return plr.DisplayName end
	return model:GetAttribute("BotDisplayName") or model:GetAttribute("BotName") or model.Name
end
local function inRound(model)
	local plr = Players:GetPlayerFromCharacter(model)
	if plr then return plr:GetAttribute("InRound") == true end
	return model:GetAttribute("IsBot") == true
end

local function endTumble(st)
	local sp = st.spin
	st.spin = nil
	if sp and sp.joint and sp.joint.Parent then pcall(function() sp.joint.C0 = sp.c0 end) end
end
local function startTumble(st, model)
	if reduced() then return end
	endTumble(st)
	local j = rootJoint(model)
	if not j then return end
	local axis = Vector3.new(math.random() - 0.5, 0, math.random() - 0.5)
	if axis.Magnitude < 0.1 then axis = Vector3.new(1, 0, 0) end
	st.spin = { joint = j, c0 = j.C0, axis = axis.Unit, twist = (math.random() < 0.5 and -1 or 1), angle = 0, t0 = os.clock(), rate = 1 }
	lastTumble = st.spin
end

local function knockedOff(model, st, root)
	st.knocked = true
	st.fallingSince = os.clock()
	local isMe = model == player.Character
	local quiet = quietHUD() -- QuietHUD: no KNOCKED OFF! / YOU KNOCKED X OFF! text (kill cam + kill feed say it)
	if isMe then
		if st.hitBy then lastKiller = st.hitBy end -- Nov 23: remember who got you, for REVENGE
		if not quiet then screenPop("KNOCKED OFF!", Color3.fromRGB(255, 225, 90), CORAL) end
	else
		startTumble(st, model)
		if not quiet then worldPop(root) end
		if st.hitBy and player.Character and st.hitBy == player.Character.Name then
			if not quiet then screenPop("YOU KNOCKED " .. string.upper(nameOf(model)) .. " OFF!", Color3.fromRGB(255, 240, 120), YELLOW) end
			sound(SND_KO, gui, 0.7)
			-- Nov 23: KO reward pill + streaks + REVENGE (client look only; the 50 coins + 25 BP XP are paid server-side in v1344)
			if os.clock() - st.hitAt < KO_WINDOW then -- same 15 s window the server pays inside; never show a reward it did not pay
				myKOs += 1
				smallPop("+50  •  +25 XP", YELLOW, 0.42)
				rewardFloat(root) -- Batch 45: the same reward, floating at the KO spot
				if lastKiller and lastKiller == feedNameOf(model) then
					smallPop("REVENGE!", CORAL, 0.48)
					lastKiller = nil
				elseif myKOs == 2 then
					smallPop("DOUBLE KO!", YELLOW, 0.48)
				elseif myKOs == 3 then
					smallPop("TRIPLE KO!", YELLOW, 0.48)
				elseif myKOs >= 4 then
					smallPop("RAMPAGE!", CORAL, 0.48)
				end
			end
		end
	end
	sound(SND_WHOOSH, root, 0.9, 0.85 + math.random() * 0.3)
end

local function track(model)
	if tracked[model] then return end
	local st = { hitAt = -1e9, hitY = 0, knocked = false, standY = nil, inWater = false, model = model } -- v407: model
	tracked[model] = st
	st.conn = model:GetAttributeChangedSignal("LastHitTime"):Connect(function()
		local r = model:FindFirstChild("HumanoidRootPart")
		if not r then return end
		st.hitBy = model:GetAttribute("LastHitBy")
		if st.fallingSince then return end -- already flying off: keep the current knock-off going
		st.hitAt = os.clock()
		st.hitY = r.Position.Y
		st.knocked = false
	end)
end
-- v229: is there something solid between this body and the water (a lower pillar, a platform)? Then it's a hop, not a knock-off.
local rayParams = nil
local function groundBelow(model, pos, sy)
	if not rayParams then
		local okP, rp = pcall(function()
			local p = RaycastParams.new()
			p.FilterType = Enum.RaycastFilterType.Exclude
			p.RespectCanCollide = true
			return p
		end)
		if not okP then return false end
		rayParams = rp
	end
	local ex = { model }
	for _, p in ipairs(Players:GetPlayers()) do if p.Character then table.insert(ex, p.Character) end end
	local bots = workspace:FindFirstChild("Bots") if bots then table.insert(ex, bots) end
	local fx = workspace:FindFirstChild("SOPKnockFX") if fx then table.insert(ex, fx) end
	rayParams.FilterDescendantsInstances = ex
	local depth = pos.Y - (sy + 1)
	if depth <= 0 then return false end
	local ok, hit = pcall(function() return workspace:Raycast(pos, Vector3.new(0, -depth, 0), rayParams) end)
	return ok and hit ~= nil and not (hit.Instance and hit.Instance:IsA("Terrain"))
end
local function untrack(model)
	local st = tracked[model]
	if not st then return end
	-- the body was removed mid-fall right at the water (an instant respawn): still give it its splash
	if st.fallingSince and st.lastPos and st.lastPos.Y < surfaceY() + 14 then
		st.fallingSince = nil
		pcall(bigSplash, st.lastPos, st.lastVy or -60)
	end
	endTumble(st)
	if st.conn then st.conn:Disconnect() end
	tracked[model] = nil
end

local function scan()
	for _, p in ipairs(Players:GetPlayers()) do if p.Character then track(p.Character) end end
	local bots = workspace:FindFirstChild("Bots")
	if bots then for _, b in bots:GetChildren() do if b:IsA("Model") then track(b) end end end
	for m in pairs(tracked) do if not m.Parent then untrack(m) end end
end

local acc = 0
RunService.Heartbeat:Connect(function(dt)
	acc += dt
	if acc >= 0.5 then acc = 0 scan() end
	local now = os.clock()
	local sy = surfaceY()
	for model, st in pairs(tracked) do
		local r = model:FindFirstChild("HumanoidRootPart")
		if r then
			local pos = r.Position
			st.lastPos = pos
			local vyNow = 0
			pcall(function() vyNow = r.AssemblyLinearVelocity.Y end)
			if math.abs(vyNow) < 2 and pos.Y > sy + 3 then st.standY = pos.Y end -- v229: where this body last stood (or topped out)
			if vyNow > -8 then st.lastStandAt = now end -- v395: not falling (standing / walking / swimming)
			local hitter = model:GetAttribute("LastHitBy") -- v229: the server's last hitter this life (nil = nobody)
			if type(hitter) ~= "string" or hitter == "" then hitter = nil end
			if not st.knocked and pos.Y > sy + 2 and vyNow < FALL_SPEED and inRound(model) and not v407CollapseFall(model) then -- v407: a crumbling pillar isn't a knock-off
				local recent = now - st.hitAt < KNOCK_WINDOW and pos.Y < st.hitY - DROP
				local anyLife = hitter ~= nil and st.standY ~= nil and pos.Y < st.standY - DROP -- v229: no time limit
				if anyLife and not recent and groundBelow(model, pos, sy) then anyLife = false end -- dropping onto a lower pillar, not into the sea
				if recent or anyLife then
					if hitter then st.hitBy = hitter end
					knockedOff(model, st, r)
				end
			end
			-- v229: a body with a recorded hitter that reaches the water without having been caught above: knock-off now
			local wet = pos.Y < sy + 2.5
			if wet and not st.inWater and not st.knocked and inRound(model) and v395RiseDrown(st, now) then -- v395c: latch at water contact
				st.riseDrownAt = now
				pcall(function() riseNames[feedNameOf(model)] = now end)
			end
			if wet and not st.inWater and not st.knocked and hitter and inRound(model) and not v395RiseDrown(st, now) then
				st.hitBy = hitter
				knockedOff(model, st, r)
				st.fallingSince = nil
				endTumble(st)
				bigSplash(pos, vyNow)
			end
			if wet then st.inWater = true
			elseif st.inWater and pos.Y > sy + 6 then st.inWater = false st.knocked = false end -- back out (revived): re-armed
			if st.knocked and st.fallingSince then
				local vy = 0
				pcall(function() vy = r.AssemblyLinearVelocity.Y end)
				st.lastVy = vy
				if pos.Y < sy + 2.5 then
					st.fallingSince = nil
					endTumble(st)
					bigSplash(pos, vy)
				elseif st.spin and vy > -4 and now - st.spin.t0 > 0.3 then
					endTumble(st) -- landed on something (a lower pillar, a jelly, a parachute): stop spinning
				elseif now - st.fallingSince > 6 then
					st.fallingSince = nil -- saved (parachute, jelly, double-jump...): no splash
					st.knocked = false -- v229: re-armed (the same life's hitter still counts if they go in later)
					endTumble(st)
				end
			end
		end
		local sp = st.spin
		if sp then
			if not sp.joint.Parent or now - sp.t0 > SPIN_TIME then endTumble(st)
			else
				sp.angle += dt * 13 * sp.rate -- ~2 turns a second, slowed during the final slow-mo
				pcall(function() sp.joint.C0 = sp.c0 * CFrame.fromAxisAngle(sp.axis, sp.angle) * CFrame.Angles(0, sp.angle * 0.35 * sp.twist, 0) end)
			end
		end
	end
end)

---------------------------------------------------------------- the final elimination: ~1 s slow-mo feel + win flash
local flash = Instance.new("Frame")
flash.Name = "WinFlash" flash.Size = UDim2.fromScale(1, 1) flash.BackgroundColor3 = WHITE flash.BackgroundTransparency = 1
flash.BorderSizePixel = 0 flash.Visible = false flash.ZIndex = 1 flash.Parent = gui
local edge = Instance.new("Frame")
edge.Name = "WinGlow" edge.Size = UDim2.fromScale(1, 1) edge.BackgroundColor3 = Color3.fromRGB(255, 214, 80) edge.BackgroundTransparency = 1
edge.BorderSizePixel = 0 edge.Visible = false edge.ZIndex = 1 edge.Parent = gui
local eg = Instance.new("UIGradient")
eg.Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.1), NumberSequenceKeypoint.new(0.25, 0.85), NumberSequenceKeypoint.new(0.75, 0.85), NumberSequenceKeypoint.new(1, 0.1) })
eg.Parent = edge

local slowSeq = 0
local function finalSlowMo()
	slowSeq += 1
	local my = slowSeq
	local now = os.clock()
	-- slow the last splash and the last tumble (only things this script owns)
	if lastSplash and now - lastSplash.t < 2 then
		for _, e in ipairs(lastSplash.ems) do pcall(function() e.TimeScale = 0.25 end) end
		sound(SND_SPLASH_HEAVY, lastSplash.holder, 1.3, 0.5) -- v228: the heavy splash, slowed right down
		local ls = lastSplash
		task.delay(1.0, function() for _, e in ipairs(ls.ems) do pcall(function() e.TimeScale = 1 end) end end)
	end
	if lastTumble and lastTumble.joint and lastTumble.joint.Parent then
		local lt = lastTumble
		lt.rate = 0.25
		task.delay(1.0, function() lt.rate = 1 end)
	end
	if reduced() then return end
	local cam = workspace.CurrentCamera
	if cam and player:GetAttribute("CameraShake") ~= false then
		local f0 = cam.FieldOfView
		-- v271: if sprint started or stopped during the slow-mo, SprintClient skipped its own FOV tween (we held the FOV),
		-- so restore to the FOV sprint wants NOW (its kick is on the camera), not the stale one from before.
		local function sprintKick() local v = cam:GetAttribute("SOPSprintFovKick") return type(v) == "number" and v or 0 end
		local k0 = sprintKick()
		TweenService:Create(cam, TweenInfo.new(0.12, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), { FieldOfView = math.max(30, f0 - 14) }):Play()
		task.delay(0.15, function()
			if my ~= slowSeq then return end
			local f1 = f0 - k0 + sprintKick()
			local tw = TweenService:Create(cam, TweenInfo.new(0.85, Enum.EasingStyle.Sine, Enum.EasingDirection.InOut), { FieldOfView = f1 })
			tw:Play()
			tw.Completed:Connect(function() if my == slowSeq then cam.FieldOfView = f0 - k0 + sprintKick() end end)
		end)
	end
	if player:GetAttribute("ScreenFlash") == false then return end -- v96x (GUI helper): Settings > Screen Flash off = no win flash / edge
	flash.Visible = true flash.BackgroundTransparency = 0.35
	edge.Visible = true edge.BackgroundTransparency = 0
	TweenService:Create(flash, TweenInfo.new(0.45, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), { BackgroundTransparency = 1 }):Play()
	TweenService:Create(edge, TweenInfo.new(1.1, Enum.EasingStyle.Sine, Enum.EasingDirection.Out), { BackgroundTransparency = 1 }):Play()
	task.delay(1.15, function() if my == slowSeq then flash.Visible = false edge.Visible = false end end)
end

-- v395: the kill feed / kill cam ask the same question
shared.SOPRiseDrownedNames = riseNames
shared.SOPIsRiseDrown = function(model)
	local st = model and tracked[model]
	return st ~= nil and v395RiseDrown(st, os.clock())
end
-- v395c (real client on v394: the kill feed / kill cam asked before the "drowned!" message was handled, and the kill cam
-- asked about the NEW character after the respawn, so they said "knocked off by <old hitter>" under a DROWNED! pop):
-- the answer is latched by name the moment the water reaches the body, and anyone can ask by name.
shared.SOPIsRiseDrownName = function(who)
	if type(who) ~= "string" then return false end
	local now = os.clock()
	if type(riseNames[who]) == "number" and now - riseNames[who] < 15 then return true end
	for model, st in pairs(tracked) do
		if feedNameOf(model) == who and v395RiseDrown(st, now) then return true end
	end
	return false
end
local function onDrowned(text)
	local who = type(text) == "string" and string.match(text, "^(.-) drowned!$")
	if not who then return end
	for model, st in pairs(tracked) do
		if model.Parent and feedNameOf(model) == who then
			local now = os.clock()
			if v395RiseDrown(st, now) then
				st.riseDrownAt = now
				riseNames[who] = now
				local r = model:FindFirstChild("HumanoidRootPart")
				if quietHUD() then -- QuietHUD: no DROWNED! pops (the kill cam says DROWNED!)
				elseif model == player.Character then
					shared.SOP_OwnDrownPopAt = os.clock() -- v427: RoundUI holds your ELIMINATED! card until this pop has had its moment
					screenPop("DROWNED!", Color3.fromRGB(150, 225, 255), Color3.fromRGB(40, 120, 230))
				elseif r then
					worldPop(r, "DROWNED!", Color3.fromRGB(150, 225, 255), Color3.fromRGB(40, 120, 230))
				end
			end
			return
		end
	end
end

local ev = RS:WaitForChild("RoundUIEvent", 30)
if ev then
	ev.OnClientEvent:Connect(function(action, text)
		if action == "Winner" and type(text) == "string" and string.find(text, "won the round", 1, true) then
			finalSlowMo()
		elseif action == "WaterDeath" then
			pcall(onDrowned, text) -- v395
		elseif action == "Intermission" or action == "RoundStart" then
			table.clear(riseNames) -- v395
			myKOs = 0 -- Nov 23: new round, new streak
			lastKiller = nil
		end
	end)
end
````

## s0468-part-1

Path: `StarterPlayer/StarterPlayerScripts/LabItemsClient.client.lua`

Class: LocalScript. Source line 1; part 1 of 1. Full script SHA-256: `5bbd5b21423b48918f9d1815f7a355d78b7ad62dcad522774cfcf418d1fcdaa8`.

````lua
local AimFeel=require(game:GetService("ReplicatedStorage"):WaitForChild("ItemSystem"):WaitForChild("AimFeelCore"))
-- LabItemsClient (StarterPlayerScripts LocalScript) — Tab items lab (lane B), Oct 15 2026.
-- Input + feel for the lab weapons (ItemDefs kind = "lab"): ItemClient still equips them (idle anim, equip sound) and says
-- "Wait for GO!", but leaves their input to this script. Press / release come from the tool (mouse click, screen tap),
-- the ITEM button and the X key (ControlSystem -> _G.SOPItemInput, wrapped here only while a lab weapon is held).
-- The server (LabItemsServer) decides every hit; this script plays the animation, sound and trail at once (so the
-- swing feels instant), shows the aim helpers (bat charge meter, knife target, wrench geyser line, axe throw line) and
-- draws every effect the server announces on ReplicatedStorage.LabItemsFX for everyone in the server.
local Players = game:GetService("Players")
local RS = game:GetService("ReplicatedStorage")
local Workspace = game:GetService("Workspace")
local RunService = game:GetService("RunService")
local UIS = game:GetService("UserInputService")
local GuiService = game:GetService("GuiService")
local Debris = game:GetService("Debris")

local player = Players.LocalPlayer
local IS = RS:WaitForChild("ItemSystem")
local Defs = require(IS:WaitForChild("ItemDefs"))
local Anims = require(IS:WaitForChild("ItemAnims"))
local FX = require(IS:WaitForChild("LabFX"))
-- v287 HIT FEEL: hit-stop / camera kick / white blink / palette sparks scaled by weight class (ItemSystem.ItemFeel). Optional.
local Feel = nil
pcall(function() local m = IS:FindFirstChild("ItemFeel") if m then Feel = require(m) end end)
local remotes = RS:WaitForChild("ItemRemotes")
local actionEv = remotes:WaitForChild("ItemAction")
local fxEv = RS:WaitForChild("LabItemsFX")
local cooldownEv = RS:FindFirstChild("ItemCooldown")

local PressBuffer = require(IS:WaitForChild("CombatPressBuffer"))
local pressBuffer = {}
local Lab = { readyAt = {}, sent = 0 }
_G.SOPLabClient = Lab -- (test handle)
-- extension hooks (round 4 lab items, LabItemsR4Client): Lab.ext[mech] = { fire(c), aim(c, root, ok), equip(c), unequip(c) }
Lab.ext = Lab.ext or {}
Lab.api = {}
local WHITE = Color3.new(1, 1, 1)
local function now() return os.clock() end
local function labDef(tool)
	local id = tool and Defs.idForTool(tool)
	local d = id and Defs.Items[id]
	if d and d.kind == "lab" and d.lab then return d, id end
	return nil
end
local function canAct()
	if player:GetAttribute("InRound") == true and not player:GetAttribute("RoundFrozen") then return true end
	-- v(Nov 11 bugfix 3): GO! has landed (SOPDenyToast.goNow, BugfixNov11 on) but RoundFrozen has not cleared here yet: the
	-- server already unfroze this player in the same frame it sent GO!, so the press goes through instead of "round hasn't started"
	local ok, go = pcall(function() local T = _G.SOPDenyToast return T and T.goNow and T.goNow() end)
	return ok and go == true
end
local function headOf(model) return model and (model:FindFirstChild("Head") or model:FindFirstChild("HumanoidRootPart")) end
local function rootOf(model) return model and model:FindFirstChild("HumanoidRootPart") end
local function handleOf(tool) return tool and tool:FindFirstChild("Handle") end
local function myChar() return player.Character end
-- Nov 2 2026 (the owner: "every crosshair and aiming system should be like the bow"): lab items aim where the shared crosshair is
-- (the cursor on a free PC mouse, the screen centre on touch / controller / shift lock): the direction from your head to the point
-- the crosshair ray hits (AimController), never a pick of whoever is near
local AimCtl, AimX = nil, nil
pcall(function() AimCtl = require(IS:WaitForChild("AimController", 10)) end)
pcall(function() AimX = require(IS:WaitForChild("AimCrosshair", 10)) end)
local function camLook()
	local char = player.Character
	local head = char and (char:FindFirstChild("Head") or char:FindFirstChild("HumanoidRootPart"))
	if AimCtl and AimCtl.aimDirFrom and head then
		local ok, dir = pcall(AimCtl.aimDirFrom, head.Position)
		if ok and typeof(dir) == "Vector3" and dir.Magnitude > 0.5 then return dir.Unit end
	end
	local cam = Workspace.CurrentCamera
	return cam and cam.CFrame.LookVector or Vector3.new(0, 0, -1)
end
local function flat(v) return Vector3.new(v.X, 0, v.Z) end

if cooldownEv then
	cooldownEv.OnClientEvent:Connect(function(id, dur, deadline)
		local d = Defs.Items[id]
		if d and d.kind == "lab" and type(dur) == "number" then
   local remaining=dur
   if d.roster20 and dur>=0 and dur<1e12 and type(deadline)=="number" and deadline==deadline and math.abs(deadline)<1e12 then
    remaining=math.clamp(deadline-Workspace:GetServerTimeNow(),0,dur)
   end
   Lab.readyAt[id]=now()+remaining
  end
	end)
end
local function ready(id) return now() >= (Lab.readyAt[id] or 0) end
-- Nov 8 (Tab, denied-press feedback; owner: "do all of them"): a refused press says why in the small white toast
-- (ReplicatedStorage.SOPDenyToast: about 1.2 s, the same reason at most once per 0.5 s). Look only.
local DenyToast = nil
pcall(function() DenyToast = require(RS:WaitForChild("SOPDenyToast", 5)) end)
local function labDeny(c, text, key)
	if not (DenyToast and DenyToast.show) then return end
	pcall(DenyToast.show, text, key, c and c.def and c.def.tool or nil)
end
Lab.deny = labDeny

-- ===================== aim helpers (UI) =====================
local pg = player:WaitForChild("PlayerGui")
local gui = Instance.new("ScreenGui")
gui.Name = "LabItemsGui"
gui.ResetOnSpawn = false
gui.IgnoreGuiInset = true
gui.DisplayOrder = 6
gui.Parent = pg
-- the bat's charge meter: a pill under the crosshair that fills, then glows gold + "MAX!" at full charge
local meter = Instance.new("Frame")
meter.Name = "ChargeMeter"
meter.AnchorPoint = Vector2.new(0.5, 0.5)
meter.Position = UDim2.new(0.5, 0, 0.5, 64)
meter.Size = UDim2.fromOffset(150, 16)
meter.BackgroundColor3 = Color3.fromRGB(20, 20, 24)
meter.BackgroundTransparency = 0.25
meter.Visible = false
meter.Parent = gui
do
	local c = Instance.new("UICorner") c.CornerRadius = UDim.new(1, 0) c.Parent = meter
	local s = Instance.new("UIStroke") s.Thickness = 2.5 s.Color = WHITE s.Parent = meter
end
local fill = Instance.new("Frame")
fill.Name = "Fill"
fill.Size = UDim2.fromScale(0, 1)
fill.BackgroundColor3 = Color3.fromRGB(255, 220, 60)
fill.Parent = meter
do local c = Instance.new("UICorner") c.CornerRadius = UDim.new(1, 0) c.Parent = fill end
local maxLbl = Instance.new("TextLabel")
maxLbl.Name = "Max"
maxLbl.BackgroundTransparency = 1
maxLbl.AnchorPoint = Vector2.new(0.5, 1)
maxLbl.Position = UDim2.new(0.5, 0, 0, -2)
maxLbl.Size = UDim2.fromOffset(120, 26)
maxLbl.Font = Enum.Font.FredokaOne
maxLbl.TextSize = 22
maxLbl.Text = "MAX!"
maxLbl.TextColor3 = Color3.fromRGB(255, 225, 70)
maxLbl.Visible = false
maxLbl.Parent = meter
do local s = Instance.new("UIStroke") s.Thickness = 2.5 s.Color = Color3.fromRGB(20, 20, 24) s.Parent = maxLbl end
Lab.meter = meter
-- hit marker (a small white X that pops at the crosshair when your hit lands)
local hm = Instance.new("TextLabel")
hm.Name = "LabHitmarker"
hm.BackgroundTransparency = 1
hm.AnchorPoint = Vector2.new(0.5, 0.5)
hm.Position = UDim2.fromScale(0.5, 0.5)
hm.Size = UDim2.fromOffset(40, 40)
hm.Font = Enum.Font.FredokaOne
hm.Text = "\u{2715}"
hm.TextSize = 30
hm.TextColor3 = WHITE
hm.TextTransparency = 1
hm.Parent = gui
do local s = Instance.new("UIStroke") s.Thickness = 2 s.Color = Color3.fromRGB(20, 20, 24) s.Transparency = 1 s.Name = "S" s.Parent = hm end
local function hitmarker(big)
 if AimFeel.on() then
  if AimX then AimX.flash(big) end
  FX.sound("HitMarker",nil,.7)
  return
 end
	hm.TextColor3 = big and Color3.fromRGB(255, 225, 70) or WHITE
	hm.TextSize = big and 38 or 30
	hm.TextTransparency = 0
	hm.S.Transparency = 0
	FX.tween(hm, 0.35, { TextTransparency = 1 })
	FX.tween(hm.S, 0.35, { Transparency = 1 })
	FX.sound("HitMarker", nil, 0.7)
end

-- world helpers: the knife's target marker, the wrench's geyser line, the axe's throw line (only you see them)
local helper = Instance.new("Folder")
helper.Name = "LabAimHelpers"
local knifeMark, wrenchDots, axeLine = nil, {}, nil
local WRENCH_SEG = 18
local function ensureHelpers()
	-- A camera replacement destroys this folder and locks its Parent. Retire the stale cache first.
	if knifeMark and knifeMark.Parent ~= helper then
		helper:Destroy()
		helper = Instance.new("Folder")
		helper.Name = "LabAimHelpers"
		knifeMark, wrenchDots, axeLine = nil, {}, nil
	end
	helper.Parent = Workspace.CurrentCamera
	if not knifeMark then
		knifeMark = Instance.new("Highlight")
		knifeMark.Name = "LabKnifeTarget"
		knifeMark.FillColor = Color3.fromRGB(176, 92, 255)
		knifeMark.FillTransparency = 0.6
		knifeMark.OutlineColor = Color3.fromRGB(230, 200, 255)
		knifeMark.OutlineTransparency = 0
		knifeMark.DepthMode = Enum.HighlightDepthMode.AlwaysOnTop
		knifeMark.Enabled = false
		knifeMark.Parent = helper
	end
	if #wrenchDots == 0 then
		-- Nov 2 day 2: each geyser spot is a THIN white dashed ring (was a filled 8.4-stud disc that read as a fat band)
		for i = 1, 4 do
			local m = Instance.new("Model")
			m.Name = "LabGeyserRing" .. i
			for k = 1, WRENCH_SEG do
				local p = Instance.new("Part")
				p.Name = "S" .. k
				p.Anchored = true p.CanCollide = false p.CanQuery = false p.CanTouch = false p.CastShadow = false
				p.Material = Enum.Material.Neon
				p.Color = Color3.new(1, 1, 1)
				p.Transparency = 1
				p.Size = Vector3.new(0.14, 0.04, 1)
				p.Parent = m
			end
			m.Parent = helper
			wrenchDots[i] = m
		end
	end
	if not axeLine then
		axeLine = Instance.new("Part")
		axeLine.Name = "LabAxeLine"
		axeLine.Anchored = true axeLine.CanCollide = false axeLine.CanQuery = false axeLine.CanTouch = false axeLine.CastShadow = false
		axeLine.Material = Enum.Material.Neon
		axeLine.Color = Color3.new(1, 1, 1) -- Nov 2: clean white aim helpers
		axeLine.Transparency = 1
		axeLine.Size = Vector3.new(0.18, 0.05, 36)
		axeLine.Parent = helper
	end
end
-- v361: the shared aim indicators (AimIndicators = the Belly Flop look) for the reworked lab items (kunai line, comet dash strip)
local AimI, AimC = nil, nil
pcall(function()
	local ma, mb = IS:FindFirstChild("AimIndicators"), IS:FindFirstChild("AimCore")
	if ma and mb then AimI, AimC = require(ma), require(mb) end
end)
local aimShown = false
function Lab.aimDraw(id, def, root, ok, extra)
	if not (AimI and AimC and root) then return false end
	local spec = AimC.indicatorFor(id, def)
	if not ok then spec.color = Color3.fromRGB(150, 150, 150) end
	local look = flat(camLook())
	look = look.Magnitude > 0.1 and look.Unit or flat(root.CFrame.LookVector).Unit
	local d = { ground = root.Position - Vector3.new(0, 2.95, 0), look = look }
	if extra then for k, v in pairs(extra) do d[k] = v end end
	local drew = pcall(AimI.draw, spec, d)
	aimShown = aimShown or drew
	return drew
end
function Lab.aimHide()
	if aimShown and AimI then pcall(AimI.hide) end
	aimShown = false
end
local function hideHelpers()
	if knifeMark then knifeMark.Enabled = false knifeMark.Adornee = nil end
	for _, m in ipairs(wrenchDots) do for _, p in ipairs(m:GetChildren()) do p.Transparency = 1 end end
	if axeLine then axeLine.Transparency = 1 end
	meter.Visible = false
	Lab.aimHide()
end
Lab.hideHelpers = hideHelpers

-- the same target rule the server uses for the knife (nearest enemy in front, in range, line of sight)
local function fighters()
	local list = {}
	for _, p in ipairs(Players:GetPlayers()) do
		if p ~= player and p:GetAttribute("InRound") and p.Character then
			local r, h = rootOf(p.Character), p.Character:FindFirstChildOfClass("Humanoid")
			if r and h and h.Health > 0 then table.insert(list, { model = p.Character, root = r }) end
		end
	end
	local bots = Workspace:FindFirstChild("Bots")
	if bots then
		for _, m in ipairs(bots:GetChildren()) do
			local r, h = rootOf(m), m:FindFirstChildOfClass("Humanoid")
			if r and h and h.Health > 0 then table.insert(list, { model = m, root = r }) end
		end
	end
	return list
end
function Lab.knifeTarget(def)
	local char = myChar()
	local root = rootOf(char)
	if not root then return nil end
	local look = flat(camLook())
	look = look.Magnitude > 0.1 and look.Unit or flat(root.CFrame.LookVector).Unit
	local best, bd = nil, def.lab.range
	for _, e in ipairs(fighters()) do
		local to = e.root.Position - root.Position
		local f = flat(to)
		if math.abs(to.Y) < 12 and f.Magnitude < bd and f.Magnitude > 1 and (f.Unit:Dot(look) >= def.lab.coneDot) then best, bd = e, f.Magnitude end
	end
	return best
end

-- ===================== using the held lab weapon =====================
local cur = nil -- { tool, id, def, hum, char, holding, chargeT0 }
local function playSwing(c)
	local list = c.def.anims.swing
	if list then Anims.play(c.hum, list[1], 0.04, 1) end
end
local function send(id, a)
	Lab.sent += 1
	Lab.lastSent = { id = id, a = a }
	if a.phase == "release" or a.phase == "swing" or a.phase == "use" then
		pcall(function() if AimX then AimX.pulse() end end) -- Nov 5: fire pop on the shared crosshair
	end
	actionEv:FireServer(id, a)
end
local function press()
 if GuiService.MenuIsOpen or UIS:GetFocusedTextBox() then return end
	local c = cur
	if not c or c.hum.Health <= 0 then return end
	c.holding = true
	if not canAct() then labDeny(c, player:GetAttribute("InRound") == true and "round hasn't started" or "items work in a round", "round") return end
	if c.tool:GetAttribute("UsedUp") then labDeny(c, "used up", "used:" .. tostring(c.id)) return end
	if not ready(c.id) then
		-- v731c: a Snow Plow already out can be HEAVED early - this press must reach the server even during the
		-- swing cooldown. The server does the authoritative check (it spends nothing on an early heave).
		local ch = player.Character
		if not (c.id == "SnowPlow" and ch and (ch:GetAttribute("SOPPlowUntil") or 0) > now()) then
			local left = (Lab.readyAt[c.id] or 0) - now()
            if PressBuffer.request(pressBuffer,c,now(),Lab.readyAt[c.id] or 0) then return end
			if left > 0.25 then labDeny(c, DenyToast and DenyToast.cooldownText and DenyToast.cooldownText(left) or "cooling down", "cd:" .. tostring(c.id)) end
			return
		end
	end
	PressBuffer.clear(pressBuffer)
	local mech = c.def.lab.mech
	if mech == "thunderbat" then
		if c.chargeT0 then return end
		c.chargeT0 = now()
		Anims.play(c.hum, c.def.anims.charge, 0.1)
		meter.Visible = true
		maxLbl.Visible = false
		fill.Size = UDim2.fromScale(0, 1)
		FX.aura(c.tool, true, 12)
		send(c.id, { phase = "start" })
	else
		Lab.fire(c)
	end
end
function Lab.fire(c, charge)
	local id, def = c.id, c.def
	Lab.readyAt[id] = now() + (def.lab.cooldown or def.cooldown or 0.5)
	local mech = def.lab.mech
	if mech == "thunderbat" then
		Anims.stop(c.hum, def.anims.charge, 0.05)
		playSwing(c)
		FX.sound("LabSwing", handleOf(c.tool), 0.9, charge and charge >= 0.95 and 0.85 or 1)
		FX.trail(c.tool, true)
		task.delay(0.3, function() FX.trail(c.tool, false) FX.aura(c.tool, true, 3) end)
		send(id, { phase = "release", dir = camLook(), charge = charge })
	elseif mech == "frostaxe" then
		playSwing(c)
		FX.sound("LabThrow", handleOf(c.tool), 1)
		send(id, { phase = "release", dir = camLook() })
	elseif mech == "shadowknife" then
		playSwing(c)
		send(id, { phase = "release", dir = camLook() })
	elseif mech == "magmawrench" then
		playSwing(c)
		FX.aura(c.tool, true, 40)
		task.delay(0.6, function() FX.aura(c.tool, true, 6) end)
		send(id, { phase = "release", dir = camLook() })
	elseif mech == "cyclone" then
		playSwing(c)
		FX.sound("LabWhirl", handleOf(c.tool), 1, 0.9)
		FX.trail(c.tool, true)
		FX.aura(c.tool, true, 40)
		local dur = def.lab.first + def.lab.pulseGap * (def.lab.pulses - 1) + 0.15
		task.delay(dur, function() FX.trail(c.tool, false) FX.aura(c.tool, true, 6) end)
		send(id, { phase = "release", dir = camLook() })
	elseif mech == "windsword" then
		playSwing(c)
		FX.sound("LabSwing", handleOf(c.tool), 0.9, 1.1)
		FX.trail(c.tool, true)
		task.delay(0.25, function() FX.trail(c.tool, false) end)
		send(id, { phase = "release", dir = camLook() })
	else
		local x = Lab.ext[mech]
		if x and x.fire then x.fire(c, charge) end
	end
end
local function release()
	local c = cur
	if not c then return end
	c.holding = false
	if c.def.lab.mech == "thunderbat" and c.chargeT0 then
		local charge = math.clamp((now() - c.chargeT0) / c.def.lab.chargeTime, 0, 1)
		c.chargeT0 = nil
		meter.Visible = false
		Lab.fire(c, charge)
	end
end
Lab.press, Lab.release = press, release

local function unequip()
    PressBuffer.clear(pressBuffer)
	local c = cur
	if not c then return end
	cur = nil
	for _, cn in ipairs(c.conns) do cn:Disconnect() end
	if c.chargeT0 then send(c.id, { phase = "cancel" }) c.chargeT0 = nil end
	local x = Lab.ext[c.def.lab.mech]
	if x and x.unequip then pcall(x.unequip, c) end
	FX.aura(c.tool, false)
	FX.trail(c.tool, false)
	hideHelpers()
	if AimX then pcall(AimX.release, "LabItems") end -- Nov 2
end
local function equip(tool)
	unequip()
	local def, id = labDef(tool)
	local char = myChar()
	local hum = char and char:FindFirstChildOfClass("Humanoid")
	if not def or not hum then return end
	local c = { tool = tool, id = id, def = def, hum = hum, char = char, conns = {}, holding = false }
	cur = c
	ensureHelpers()
	if AimX then pcall(AimX.acquire, "LabItems") end -- Nov 2: the shared crosshair while a lab item is in hand
	FX.aura(tool, true, def.lab.mech == "thunderbat" and 3 or 6)
	table.insert(c.conns, tool.Activated:Connect(function()
  if AimFeel.on() then
   if (cur and (cur.aimHeld or cur.directRecoveryBlock)) or AimFeel.touching() then return end
   if cur and cur.aimCancelled then
    local c = cur
    -- InputBegan and Tool.Activated can arrive in either callback order.
    -- A fresh physical press must exist after cancellation, not just Activated.
    task.defer(function()
     if cur ~= c or not c.aimCancelled or not c.directInputReady then return end
     if GuiService.MenuIsOpen or UIS:GetFocusedTextBox() or AimFeel.touching() or c.aimHeld then return end
     local input = c.directInputReady
     c.directInputReady = nil
     c.directRecoveryBlock = true
     c.aimCancelled = nil
     press()
     if input.UserInputState == Enum.UserInputState.End then release() end
    end)
    return
   end
  end
  press()
 end))
	table.insert(c.conns, tool.Deactivated:Connect(release))
	local x = Lab.ext[def.lab.mech]
	if x and x.equip then pcall(x.equip, c) end
	-- the sword: hold to keep slashing (phones)
	if def.lab.mech == "windsword" and not def.lab.parry then -- (v361: the parry is a tap, never held)
		task.spawn(function()
			while cur == c do
				task.wait(0.05)
				if cur == c and c.holding and ready(id) and canAct() then Lab.fire(c) end
			end
		end)
	end
end
Lab.equip, Lab.unequip = equip, unequip
function Lab.current() return cur end

local function aimedButton(c)
 local a=c.def.ui and c.def.ui.action or c.def.action
 return a=="act_aim" or a=="act_throw" or a=="act_grapple" or c.def.lab.mech=="bubblewand" or c.def.lab.mech=="r11a_blow"
end
local function cancelInput()
 PressBuffer.clear(pressBuffer)
 local c = cur
 if not c then return false end
 local wasHeld = c.aimHeld or c.holding or c.chargeT0 ~= nil
 c.aimHeld = nil
 c.aimCancelled = true
 c.directInputReady = nil
 c.directRecoveryBlock = nil
 c.holding = false
 if c.chargeT0 then
  send(c.id, { phase = "cancel" })
  c.chargeT0 = nil
  if c.def.anims and c.def.anims.charge then Anims.stop(c.hum, c.def.anims.charge, 0.05) end
  meter.Visible = false
  maxLbl.Visible = false
  FX.aura(c.tool, true, 3)
 end
 return wasHeld == true
end
Lab.cancelInput = cancelInput
_G.SOPLabAimCancel=function()
 if not AimFeel.on() or not cur or not cur.aimHeld then return false end
 return cancelInput()
end
-- UI/app focus cancels a held action. A later release must never fire it.
local function cancelForUI()
 cancelInput()
 AimFeel.reset()
end
UIS.WindowFocusReleased:Connect(cancelForUI)
UIS.TextBoxFocused:Connect(cancelForUI)
GuiService.MenuOpened:Connect(cancelForUI)
UIS.InputBegan:Connect(function(input, processed)
 if processed or not cur or GuiService.MenuIsOpen or UIS:GetFocusedTextBox() then return end
 if input.UserInputType ~= Enum.UserInputType.MouseButton1 and input.KeyCode ~= Enum.KeyCode.ButtonR2 then return end
 if cur.aimCancelled then
  cur.directInputReady = input
 else
  cur.directRecoveryBlock = nil
 end
end)
player:GetAttributeChangedSignal("InRound"):Connect(function()
 if player:GetAttribute("InRound") ~= true then cancelInput() end
end)
player:GetAttributeChangedSignal("RoundFrozen"):Connect(function()
 if player:GetAttribute("RoundFrozen") == true then cancelInput() end
end)
_G.SOPLabAimDrag=function(dx,dy)
 if not AimFeel.on() or not cur or not cur.aimHeld then return end
 local cam=Workspace.CurrentCamera
 if not cam or not AimC then return end
 local y,p=AimC.buttonDragToTurn(dx,dy)
 local look=AimC.applyRotation(cam.CFrame.LookVector,y,p)
 cam.CFrame=CFrame.lookAt(cam.CFrame.Position,cam.CFrame.Position+look)
end
-- the ITEM button / X key: only while a lab weapon is in hand, everything else goes to ItemClient as before
local wrapped, innerInput = nil, nil
wrapped = function(down)
 if down and cur and (GuiService.MenuIsOpen or UIS:GetFocusedTextBox()) then cancelForUI() return end
	if cur then
        if AimFeel.on() then
         if not down and cur.aimCancelled then cur.aimCancelled=nil;return end
         if down then cur.aimCancelled=nil end
         if down and AimFeel.touching() and aimedButton(cur) then cur.aimHeld=true;return end
         if not down and cur.aimHeld then cur.aimHeld=nil;press();release();return end
        end
		if down then press() else release() end
		return
	end
	-- ovnB qa2: meter items (Shield / Phoenix Feather / Gust Fan) get their press here too, so it never depends on which of the two
	-- wrappers ended up outermost (MeterItemClient wraps this entry point once; see the loop below)
	local mp = _G.SOPMeterItemPress
	if type(mp) == "function" and mp(down) then return end
	if innerInput then return innerInput(down) end
end
Lab.inputWrapper = wrapped
task.spawn(function()
	while true do
		if _G.SOPItemInput ~= wrapped then
			local g = _G.SOPItemInput
			if g ~= nil and g == _G.SOPMeterItemWrapped then
				-- ovnB qa2: MeterItemClient's wrapper is outermost; if it wrapped OUR wrapper, storing it as our inner made the two
				-- call each other forever (stack overflow on every ITEM-button press of a normal item, in 3 of 6 start orders).
				-- Take what IT wraps instead (unless that is us), and reach the meter through _G.SOPMeterItemPress above.
				if _G.SOPMeterItemInner ~= wrapped then innerInput = _G.SOPMeterItemInner end
			else
				innerInput = g
			end
			_G.SOPItemInput = wrapped
		end
		task.wait(1)
	end
end)

-- the per-frame aim helpers + charge meter
RunService.RenderStepped:Connect(function()
	local c = cur
	if not c or not c.tool.Parent or c.tool.Parent ~= c.char or player.Character ~= c.char or c.hum.Health <= 0 then
		if c then unequip() end
		return
	end
	local root = rootOf(c.char)
	if not root then PressBuffer.clear(pressBuffer);return end
    local bufferValid = canAct() and not c.tool:GetAttribute("UsedUp")
        and not GuiService.MenuIsOpen and GuiService.SelectedObject==nil and UIS:GetFocusedTextBox()==nil
        and not root.Anchored and type(c.char:GetAttribute("ChronosStasis"))~="number"
    if PressBuffer.take(pressBuffer,c,now(),Lab.readyAt[c.id] or 0,bufferValid) then
        Lab.fire(c) -- one committed late press; same path/server gates as an on-time press
    end
	local mech = c.def.lab.mech
	local ok = ready(c.id) and canAct()
	if mech == "thunderbat" and c.chargeT0 then
		local k = math.clamp((now() - c.chargeT0) / c.def.lab.chargeTime, 0, 1)
		fill.Size = UDim2.fromScale(k, 1)
		local full = k >= 0.95
		fill.BackgroundColor3 = full and Color3.fromRGB(255, 245, 160) or Color3.fromRGB(255, 220, 60)
		if full and not maxLbl.Visible then
			maxLbl.Visible = true
			FX.sound("LabZap", handleOf(c.tool), 0.5, 1.4)
			FX.burst(handleOf(c.tool) and handleOf(c.tool).Position or root.Position, { color = FX.COL.ThunderBat.main, n = 10, speed = 14, life = 0.3, size = 0.6 })
		end
		FX.aura(c.tool, true, 6 + 40 * k)
	elseif mech == "shadowknife" and c.def.lab.kunai then -- v361: no target pick any more: the kunai's line where you aim
		if knifeMark then knifeMark.Enabled = false knifeMark.Adornee = nil end
		Lab.aimDraw(c.id, c.def, root, ok)
	elseif mech == "shadowknife" then
		local t = ok and Lab.knifeTarget(c.def) or nil
		knifeMark.Adornee = t and t.model or nil
		knifeMark.Enabled = t ~= nil
	elseif mech == "magmawrench" then
		local look = flat(camLook())
		look = look.Magnitude > 0.1 and look.Unit or flat(root.CFrame.LookVector).Unit
		local L = c.def.lab
		local r = L.radius
		local seg = 2 * math.pi * r / WRENCH_SEG
		for i, m in ipairs(wrenchDots) do
			local at = root.Position + look * (L.first + L.gap * (i - 1)) - Vector3.new(0, 2.95, 0)
			for k = 1, WRENCH_SEG do
				local p = m:FindFirstChild("S" .. k)
				if p then
					local a = (k - 0.5) / WRENCH_SEG * math.pi * 2
					local q = at + Vector3.new(math.cos(a) * r, 0.06, math.sin(a) * r)
					p.Size = Vector3.new(0.14, 0.04, seg * 0.6)
					p.CFrame = CFrame.lookAt(q, q + Vector3.new(-math.sin(a), 0, math.cos(a)))
					p.Color = ok and Color3.new(1, 1, 1) or Color3.fromRGB(150, 150, 150)
					p.Transparency = ok and 0.35 or 0.8
				end
			end
		end
	elseif mech == "frostaxe" then
		local look = flat(camLook())
		look = look.Magnitude > 0.1 and look.Unit or flat(root.CFrame.LookVector).Unit
		local len = c.def.lab.speedOut * c.def.lab.outTime
		axeLine.Size = Vector3.new(0.2, 0.05, len)
		axeLine.CFrame = CFrame.lookAt(root.Position - Vector3.new(0, 2.9, 0) + look * (len / 2 + 1), root.Position - Vector3.new(0, 2.9, 0) + look * (len + 1))
		axeLine.Transparency = ok and 0.55 or 0.85
	else
		local x = Lab.ext[mech]
		if x and x.aim then x.aim(c, root, ok) end
	end
end)

local function hookChar(char)
	char.ChildAdded:Connect(function(t) if t:IsA("Tool") and labDef(t) then equip(t) end end)
	char.ChildRemoved:Connect(function(t) if cur and cur.tool == t then unequip() end end)
	for _, t in ipairs(char:GetChildren()) do if t:IsA("Tool") and labDef(t) then equip(t) end end
end
if player.Character then hookChar(player.Character) end
player.CharacterAdded:Connect(hookChar)

-- ===================== effects everyone sees (from the server) =====================
local charges = setmetatable({}, { __mode = "k" }) -- [char] = arc sound
local axes = {} -- [token] = projectile
local COL = FX.COL
local function toolOf(model) return model and model:FindFirstChildOfClass("Tool") end
local function isMe(model) return model ~= nil and model == myChar() end
local function victimFeel(model, power)
	if isMe(model) then FX.shake(math.clamp((power or 30) / 20, 1, 3.5), 0.28) end
end
local function attackerFeel(ownerId, big, id, felt)
	if ownerId == player.UserId then
		hitmarker(big)
		if felt then return end -- v287: Feel.hit already did the kick + hit-stop for this weapon's weight
		if Feel and pcall(Feel.confirm, id, big) then return end -- v287: weight-scaled kick + hit-stop
		FX.shake(big and 1.6 or 0.8, 0.15)
		local ch = myChar()
		FX.hitstop(ch and ch:FindFirstChildOfClass("Humanoid"), big and 0.09 or 0.06)
	end
end

local H = {}
H.charge = function(id, char, on)
	local tool = toolOf(char)
	if on then
		if not isMe(char) then FX.aura(tool, true, 30) end
		local old = charges[char] -- (a second charge-on without an off: drop the first loop instead of orphaning it)
		if old then old:Destroy() charges[char] = nil end
		local s = FX.sound("LabArc", handleOf(tool) or rootOf(char), 0.8, 1, 4)
		if s then s.Looped = true charges[char] = s end
	else
		local s = charges[char]
		if s then s:Destroy() charges[char] = nil end
		if not isMe(char) then FX.aura(tool, true, 3) end
	end
end
H.swing = function(id, char, charge)
	local tool = toolOf(char)
	local col = COL[id] or { main = WHITE, hot = WHITE }
	local root = rootOf(char)
	if not isMe(char) then
		FX.sound("LabSwing", handleOf(tool) or root, 0.8)
		FX.trail(tool, true)
		task.delay(0.28, function() FX.trail(tool, false) end)
	end
	if root then -- the swing's smear: a crescent arc in front of them
		local cf = CFrame.lookAt(root.Position, root.Position + flat(root.CFrame.LookVector)) * CFrame.new(0, 0.6, -2.2) * CFrame.Angles(0, 0, math.rad(id == "ThunderBat" and -12 or 14))
		task.delay(id == "ThunderBat" and 0.06 or 0.03, function()
			FX.crescent(cf, (charge or 0) >= 0.95 and col.hot or col.main, id == "ThunderBat" and 7 or 6.5, 0.18)
		end)
	end
end
H.whiff = function() end
H.hit = function(id, model, pos, ownerId, power, tag)
	if not model then return end
	local col = COL[id] or { main = WHITE, hot = WHITE, edge = WHITE }
	local root = rootOf(model)
	local p = root and root.Position or pos
	local big = (power or 0) >= 50 or tag == "full" or tag == "behind"
	-- v287 HIT FEEL: the attacker's hit-stop + camera kick, the target's white blink (pooled) and palette sparks at the contact
	-- point, all scaled by this weapon's weight class. The impact sounds below play on the same (hit-stop) frame.
	local felt = Feel ~= nil and pcall(Feel.hit, id, model, p, ownerId, power, big, { noSound = true, noVictim = true })
	if not felt then FX.flash(model, Color3.fromRGB(255,77,87), big and 0.22 or 0.16) end
	FX.pop(p, col.hot, big and 6 or 4, 0.14)
	FX.light(p, col.main, big and 8 or 5, big and 18 or 12, 0.25)
	-- the spark cone out the far side (the hit direction)
	local from = pos
	local own = ownerId and Players:GetPlayerByUserId(ownerId)
	if own and own.Character and rootOf(own.Character) then from = rootOf(own.Character).Position end
	local d = flat(p - from)
	local cf = d.Magnitude > 0.2 and CFrame.lookAt(p, p + d) or CFrame.new(p)
	FX.burst(p, { cf = cf, color = col.hot, color2 = col.main, n = big and 26 or 16, speed = big and 55 or 38, life = 0.35, size = big and 1.1 or 0.8, spread = 35, tex = "star" })
	FX.burst(p, { color = col.main, n = 10, speed = 16, life = 0.5, size = 1.4, tex = "glow" })
	if id == "ThunderBat" then
		FX.sound("LabBatWhack", p, big and 1 or 0.8)
		FX.sound("LabZap", p, big and 1 or 0.6)
		FX.word(root or p, big and "ZAP!" or "BONK!", col.main, big)
	elseif id == "FrostAxe" then
		if tag == "back" then FX.sound("LabIceCrack", p, 1) FX.word(root or p, "SMASH!", col.main, true) else FX.sound("LabPow", p, 0.7) end
	elseif id == "ShadowKnife" then
		FX.sound("LabStab", p, 1)
		FX.word(root or p, "BEHIND YOU!", col.main, true)
		FX.crescent(CFrame.lookAt(p, p + (d.Magnitude > 0.2 and d.Unit or Vector3.new(0, 0, -1))) * CFrame.Angles(0, 0, math.rad(70)), col.hot, 5, 0.16, 1.4)
	elseif id == "MagmaWrench" then
		FX.sound("LabPow", p, 0.8)
		FX.word(root or p, "BOOM!", col.main, true)
	elseif id == "CycloneMachete" then
		FX.sound("LabPow", p, 0.8)
		FX.word(root or p, "WHIRL!", col.main, false)
	elseif id == "WindSword" then
		FX.sound("LabPow", p, 0.8)
		if tag == "wave" then FX.word(root or p, "WHOOSH!", col.main, false) end
	end
	victimFeel(model, power)
	attackerFeel(ownerId, big, id, felt)
end
H.block = function(id, model, pos)
	FX.burst(pos, { color = Color3.fromRGB(120, 210, 255), n = 14, speed = 22, life = 0.35, tex = "star" })
	FX.ring(pos, Color3.fromRGB(150, 220, 255), 1, 5, 0.25, CFrame.new(pos) * CFrame.Angles(math.rad(90), 0, 0), 0.3)
	FX.sound("ShieldBlock", pos, 1)
end
H.bolt = function(id, char, model, pos)
	local col = COL.ThunderBat
	local top = pos + Vector3.new(math.random(-4, 4), 46, math.random(-4, 4))
	FX.bolt(top, pos, col.main, 0.55, 12)
	task.delay(0.05, function() FX.bolt(top + Vector3.new(1, 0, -1), pos, col.edge, 0.3, 10) end)
	FX.light(pos, col.hot, 14, 30, 0.35)
	FX.pop(pos, col.hot, 9, 0.2)
	FX.burst(pos, { color = col.hot, color2 = col.main, n = 30, speed = 60, life = 0.45, size = 1.2, tex = "streak", orient = Enum.ParticleOrientation.VelocityParallel })
	FX.sound("LabThunder", pos, 1, 1, 5)
	local me = rootOf(myChar())
	if me and (me.Position - pos).Magnitude < 60 then FX.shake(2.4, 0.35) end
	if isMe(model) then FX.tint(Color3.fromRGB(255, 250, 200), 0.35) end
end
H.chain = function(id, fromPos, model)
	local r = rootOf(model)
	if not r then return end
	FX.bolt(fromPos, r.Position, COL.ThunderBat.edge, 0.3, 8)
	FX.sound("LabZap", r.Position, 0.8, 1.2)
end
H.ring = function(id, pos, radius)
	local col = COL.ThunderBat
	FX.ring(pos + Vector3.new(0, 0.3, 0), col.hot, 1.5, radius + 2, 0.32, nil, 0.6)
	task.delay(0.05, function() FX.ring(pos + Vector3.new(0, 0.4, 0), col.edge, 1, radius, 0.4, nil, 0.3) end)
	FX.burst(pos + Vector3.new(0, 0.5, 0), { color = col.main, n = 18, speed = 30, life = 0.4, size = 0.7, spread = 80, tex = "streak",
		cf = CFrame.new(pos) * CFrame.Angles(math.rad(90), 0, 0), orient = Enum.ParticleOrientation.VelocityParallel })
end

-- FROST AXE: the spinning axe, simulated here on the same path as the server's
-- the held axe disappears from the hand while its copy is flying, and comes back on the catch (every client)
local function heldShown(tool, on)
	if not tool then return end
	for _, d in ipairs(tool:GetDescendants()) do
		if d:IsA("BasePart") and d.Name ~= "Handle" then d.LocalTransparencyModifier = on and 0 or 1 end
	end
end
Lab.heldShown = heldShown
H.axeThrow = function(id, char, pos, dir, speedOut, outTime, speedBack, token)
	local col = COL.FrostAxe
	-- v283: the rev3 Frost Axe flies (LabAssets.FrostAxeThrown: an invisible root with the old mesh's size and axes, the rev3
	-- parts welded to it). Same path, spin and timing; look only. No template = the old single mesh, as before.
	local m = FX.mesh("FrostAxeThrown", nil, CFrame.new(pos), nil, 1)
	local rev3 = m.Name == "FrostAxeThrown"
	if not rev3 then
		m:Destroy()
		m = FX.mesh("FrostAxe", nil, CFrame.new(pos), nil, 0)
		if m:IsA("BasePart") and m.Name ~= "FrostAxe" then m.Size = Vector3.new(0.3, 3.2, 1) m.Color = col.main end
	end
	local topY = rev3 and tonumber(m:GetAttribute("TrailTop")) or 1.4
	local lowY = rev3 and tonumber(m:GetAttribute("TrailLow")) or 0.4
	local a0 = Instance.new("Attachment") a0.Position = Vector3.new(0, topY, 0) a0.Parent = m
	local a1 = Instance.new("Attachment") a1.Position = Vector3.new(0, lowY, 0) a1.Parent = m
	local tr = Instance.new("Trail")
	tr.Attachment0, tr.Attachment1 = a0, a1
	tr.Color = ColorSequence.new(col.hot, col.main)
	tr.Transparency = NumberSequence.new(0.1, 1)
	tr.Lifetime = 0.22
	tr.LightEmission = 1
	tr.FaceCamera = true
	tr.Parent = m
	local pe = Instance.new("ParticleEmitter")
	pe.Texture = FX.TEX.snow
	pe.Color = ColorSequence.new(col.hot)
	pe.LightEmission = 0.6
	pe.Size = NumberSequence.new(0.5, 0)
	pe.Lifetime = NumberRange.new(0.4, 0.7)
	pe.Rate = FX.lowFx() and 8 or 30
	pe.Speed = NumberRange.new(1, 3)
	pe.SpreadAngle = Vector2.new(180, 180)
	pe.Parent = a0
	local light = Instance.new("PointLight") light.Color = col.main light.Brightness = 2 light.Range = 10 light.Parent = m
	local snd = FX.sound("LabThrow", m, 0.8, 1.15, 3)
	local p = { m = m, pos = pos, dir = dir, t0 = now(), out = true, outTime = outTime, speedOut = speedOut, speedBack = speedBack, char = char, spin = 0 }
	axes[token] = p
	Debris:AddItem(m, 3)
	p.tool = toolOf(char)
	heldShown(p.tool, false)
	task.delay(3, function() if axes[token] == nil or axes[token] == p then heldShown(p.tool, true) end end) -- (safety: never stays hidden)
end
H.axeBounce = function(id, char, pos, token)
	local p = axes[token]
	if p then p.out = false p.pos = pos end
	FX.burst(pos, { color = COL.FrostAxe.hot, n = 10, speed = 24, life = 0.3, tex = "star" })
	FX.sound("LabClang", pos, 0.6, 1.3)
end
H.axeEnd = function(id, char, pos, token)
	local p = axes[token]
	axes[token] = nil
	if p and p.m then p.m:Destroy() end
	if p then heldShown(p.tool, true) end
	heldShown(toolOf(char), true)
	local tool = toolOf(char)
	local h = handleOf(tool)
	if h then FX.burst(h.Position, { color = COL.FrostAxe.hot, n = 8, speed = 10, life = 0.3, tex = "snow", size = 0.6 }) end
end
H.freeze = function(id, model, dur)
	local root = rootOf(model)
	if not root then return end
	local col = COL.FrostAxe
	local ice = FX.mesh("IceCluster", Vector3.new(5.2, 6, 4.2), root.CFrame * CFrame.new(0, -0.2, 0), nil, 0.25)
	ice.Color = Color3.fromRGB(175, 230, 255)
	ice.Material = Enum.Material.Glass
	ice.Transparency = 0.35
	ice.Size = Vector3.new(1, 1, 1)
	FX.tween(ice, 0.12, { Size = Vector3.new(5.2, 6, 4.2) }, Enum.EasingStyle.Back)
	local w = Instance.new("WeldConstraint") w.Part0 = ice w.Part1 = root w.Parent = ice
	ice.Anchored = false ice.Massless = true
	FX.flash(model, col.main, dur)
	FX.burst(root.Position, { color = col.hot, n = 20, speed = 18, life = 0.6, tex = "snow", size = 0.9 })
	FX.sound("LabFreeze", root.Position, 1, 1, 3)
	FX.word(root, "FROZEN!", col.main, true)
	if isMe(model) then FX.tint(Color3.fromRGB(170, 220, 255), dur) end
	task.delay(dur, function()
		if ice.Parent then
			local at = ice.CFrame.Position
			ice:Destroy()
			FX.burst(at, { color = col.hot, color2 = col.main, n = 24, speed = 30, life = 0.45, tex = "star", size = 0.9, accel = Vector3.new(0, -60, 0) })
			FX.sound("LabIceCrack", at, 0.8)
		end
	end)
	Debris:AddItem(ice, dur + 0.5)
end

-- SHADOW KNIFE
local function smoke(pos, big)
	local col = COL.ShadowKnife
	FX.burst(pos, { color = col.edge, color2 = Color3.fromRGB(30, 10, 50), n = big and 22 or 14, speed = big and 14 or 10, life = 0.7, size = big and 3.2 or 2.4, tex = "smoke", light = 0, drag = 4 })
	FX.burst(pos, { color = col.main, n = 12, speed = 20, life = 0.35, size = 0.7, tex = "star" })
end
H.dash = function(id, char, from, look)
	smoke(from, false)
	FX.sound("LabBlink", from, 0.7, 1.2)
end
H.blink = function(id, char, from, dest, target)
	local col = COL.ShadowKnife
	smoke(from, true)
	task.delay(0.03, function() smoke(dest, true) end)
	-- the afterimage streak from where you were to where you appear
	local mid = (from + dest) / 2
	local len = (dest - from).Magnitude
	if len > 0.5 then
		local s = FX.part({ Size = Vector3.new(0.7, 0.7, len), CFrame = CFrame.lookAt(mid, dest), Color = col.main, Transparency = 0.25 })
		FX.tween(s, 0.25, { Size = Vector3.new(0.05, 0.05, len), Transparency = 1 })
		Debris:AddItem(s, 0.35)
	end
	FX.sound("LabBlink", dest, 1)
	if isMe(char) then FX.shake(1, 0.12) end
end

-- MAGMA WRENCH
H.windup = function(id, char, dur)
	local tool = toolOf(char)
	FX.aura(tool, true, 45)
	local h = handleOf(tool)
	if h then FX.light(h.Position, COL.MagmaWrench.main, 5, 12, dur + 0.1) end
	FX.sound("LabSwing", h or rootOf(char), 0.7, 0.75)
end
H.slam = function(id, char, pos)
	local col = COL.MagmaWrench
	FX.ring(pos + Vector3.new(0, 0.3, 0), col.hot, 1, 7, 0.3, nil, 0.5)
	FX.burst(pos + Vector3.new(0, 0.5, 0), { color = Color3.fromRGB(120, 100, 90), n = 16, speed = 22, life = 0.5, size = 1.6, tex = "smoke", light = 0, spread = 70,
		cf = CFrame.new(pos) * CFrame.Angles(math.rad(90), 0, 0) })
	FX.sound("LabClang", pos, 1, 0.8)
	local me = rootOf(myChar())
	if me and (me.Position - pos).Magnitude < 40 then FX.shake(isMe(char) and 1.8 or 1.2, 0.25) end
	local tool = toolOf(char)
	task.delay(0.4, function() FX.aura(tool, true, 6) end)
end
H.geyser = function(id, spot, radius, i, grounded)
	local col = COL.MagmaWrench
	local hgt = 11
	-- scorch ring on the ground, then the fire column shoots up and burns out
	FX.ring(spot + Vector3.new(0, 0.2, 0), col.main, radius * 0.5, radius * 1.2, 0.5, nil, 0.3)
	local col1 = FX.mesh("FlameColumn", Vector3.new(radius * 1.6, 0.5, radius * 1.6), CFrame.new(spot + Vector3.new(0, 0.25, 0)), col.main, 0.05)
	local col2 = FX.mesh("FlameColumn", Vector3.new(radius * 0.9, 0.5, radius * 0.9), CFrame.new(spot + Vector3.new(0, 0.25, 0)) * CFrame.Angles(0, math.rad(90), 0), col.hot, 0)
	FX.tween(col1, 0.12, { Size = Vector3.new(radius * 1.6, hgt, radius * 1.6), CFrame = CFrame.new(spot + Vector3.new(0, hgt / 2, 0)) }, Enum.EasingStyle.Back)
	FX.tween(col2, 0.1, { Size = Vector3.new(radius * 0.9, hgt * 1.1, radius * 0.9), CFrame = CFrame.new(spot + Vector3.new(0, hgt * 0.55, 0)) * CFrame.Angles(0, math.rad(90), 0) })
	task.delay(0.22, function()
		for _, c in ipairs({ col1, col2 }) do
			if c.Parent then FX.tween(c, 0.35, { Transparency = 1, Size = c.Size * Vector3.new(1.3, 1.15, 1.3) }) end
		end
	end)
	Debris:AddItem(col1, 0.7) Debris:AddItem(col2, 0.7)
	FX.light(spot + Vector3.new(0, 4, 0), col.main, 10, 22, 0.45)
	FX.burst(spot + Vector3.new(0, 1, 0), { color = col.hot, color2 = col.edge, n = 22, speed = 45, life = 0.7, size = 0.6, tex = "glow", spread = 22,
		cf = CFrame.new(spot) * CFrame.Angles(math.rad(90), 0, 0), accel = Vector3.new(0, -40, 0) })
	FX.burst(spot + Vector3.new(0, 1, 0), { color = Color3.fromRGB(90, 70, 60), n = 8, speed = 8, life = 1.0, size = 3, tex = "smoke", light = 0, accel = Vector3.new(0, 6, 0) })
	if i == 1 or i == 3 then FX.sound("LabFire", spot, 1) end
end


-- CYCLONE MACHETE: the spin (other players see the trail + whirl) and the 3 growing cyclone pulses
H.spin = function(id, char, dur)
	local tool = toolOf(char)
	local root = rootOf(char)
	if not isMe(char) then
		FX.sound("LabWhirl", handleOf(tool) or root, 0.9, 0.9)
		FX.trail(tool, true)
		task.delay(dur, function() FX.trail(tool, false) end)
	end
end
H.pulse = function(id, char, c, r, i)
	local col = COL.CycloneMachete
	local floor = c - Vector3.new(0, 2.6, 0)
	-- a ring of wind on the ground, two tilted crescent slashes circling, petals flung outward
	FX.ring(floor, i == 3 and col.hot or col.main, r * 0.45, r, 0.32, nil, 0.5)
	for k = 0, 2 do
		local ang = math.rad(i * 70 + k * 120)
		local cf = CFrame.new(c) * CFrame.Angles(0, ang, 0) * CFrame.new(0, -0.6 + 0.5 * k, -r * 0.55) * CFrame.Angles(0, 0, math.rad(k == 1 and -10 or 10))
		FX.crescent(cf, k == 1 and col.hot or col.main, r * 0.9, 0.22, 1.3)
	end
	FX.burst(c, { color = col.hot, color2 = col.main, n = i == 3 and 26 or 14, speed = 28 + 6 * i, life = 0.45, size = 0.7, spread = 180, tex = "star" })
	FX.light(c, col.main, 4 + 2 * i, r * 2, 0.25)
	if i == 3 then
		FX.sound("LabWind", c, 1, 1.2)
		local me = rootOf(myChar())
		if me and (me.Position - c).Magnitude < 30 then FX.shake(isMe(char) and 0.9 or 1.4, 0.2) end
	end
end

-- WIND SWORD: the travelling wind wave
local waves = {}
H.wave = function(id, char, pos, dir, speed, range, halfWidth)
	local col = COL.WindSword
	local w = halfWidth * 2
	local m = FX.mesh("Crescent", Vector3.new(w, 0.5, w * 0.38), CFrame.lookAt(pos, pos + dir), col.hot, 0.15)
	m.Material = Enum.Material.Neon
	local m2 = FX.mesh("Crescent", Vector3.new(w * 0.8, 0.3, w * 0.3), CFrame.lookAt(pos, pos + dir) * CFrame.new(0, 1.2, 0.8), col.main, 0.35)
	local a0 = Instance.new("Attachment") a0.Parent = m
	local pe = Instance.new("ParticleEmitter")
	pe.Texture = FX.TEX.streak
	pe.Color = ColorSequence.new(col.hot)
	pe.LightEmission = 0.7
	pe.Size = NumberSequence.new(1.6, 0)
	pe.Lifetime = NumberRange.new(0.2, 0.35)
	pe.Rate = FX.lowFx() and 15 or 60
	pe.Speed = NumberRange.new(4, 8)
	pe.SpreadAngle = Vector2.new(60, 10)
	pe.Orientation = Enum.ParticleOrientation.VelocityParallel
	pe.EmissionDirection = Enum.NormalId.Back
	pe.Parent = a0
	FX.sound("LabWind", m, 0.9, 1.15, 2)
	table.insert(waves, { m = m, m2 = m2, pos = pos, start = pos, dir = dir, speed = speed, range = range, char = char, t0 = now() })
	Debris:AddItem(m, 2) Debris:AddItem(m2, 2)
end
H.waveEnd = function(id, char, pos)
	for i = #waves, 1, -1 do
		local w = waves[i]
		if w.char == char then
			table.remove(waves, i)
			for _, m in ipairs({ w.m, w.m2 }) do if m.Parent then FX.tween(m, 0.15, { Transparency = 1 }) Debris:AddItem(m, 0.2) end end
			FX.burst(pos, { color = COL.WindSword.hot, n = 12, speed = 18, life = 0.35, tex = "streak", orient = Enum.ParticleOrientation.VelocityParallel })
			break
		end
	end
end

Lab.api = { send = send, playSwing = playSwing, camLook = camLook, handleOf = handleOf, rootOf = rootOf, headOf = headOf, myChar = myChar,
	isMe = isMe, ready = ready, canAct = canAct, victimFeel = victimFeel, attackerFeel = attackerFeel, hitmarker = hitmarker, flat = flat,
	fighters = fighters, toolOf = toolOf, aimDraw = Lab.aimDraw, aimHide = Lab.aimHide }
-- v361 SHADOW KUNAI: the thrown kunai (on the server's path), where it sticks (a glowing mark), the blink window
local kunaiFx = {}
Lab.kunaiFx = kunaiFx
H.kunai = function(id, char, pos, dir, speed, range, token)
	local col = COL.ShadowKnife
	local u = (typeof(dir) == "Vector3" and dir.Magnitude > 0.01) and dir.Unit or Vector3.new(0, 0, -1)
	local m = FX.mesh("ShadowKunaiThrown", nil, CFrame.lookAt(pos, pos + u), nil, 0)
	if m.Name ~= "ShadowKunaiThrown" then
		m.Size = Vector3.new(0.28, 0.28, 1.9)
		m.Color = col.main
		m.Material = Enum.Material.Neon
	end
	local a0 = Instance.new("Attachment") a0.Position = Vector3.new(0, 0.18, 0.7) a0.Parent = m
	local a1 = Instance.new("Attachment") a1.Position = Vector3.new(0, -0.18, 0.7) a1.Parent = m
	local tr = Instance.new("Trail")
	tr.Attachment0, tr.Attachment1 = a0, a1
	tr.Color = ColorSequence.new(col.hot, col.main)
	tr.Transparency = NumberSequence.new(0.15, 1)
	tr.Lifetime = 0.2
	tr.LightEmission = 1
	tr.FaceCamera = true
	tr.Parent = m
	kunaiFx[token] = { m = m, pos = pos, dir = u, speed = speed or 140, range = range or 50, start = pos, flying = true, char = char }
	Debris:AddItem(m, 4.5)
	FX.sound("LabThrow", pos, 0.7, 1.5)
end
H.kunaiStick = function(id, char, token, model, pos, normal)
	local col = COL.ShadowKnife
	local k = kunaiFx[token]
	if k and k.m and k.m.Parent then
		k.flying = false
		k.pos = pos
		k.m.CFrame = CFrame.lookAt(pos, pos + k.dir)
		local r = model and rootOf(model)
		if r then k.stuckTo, k.offset = r, r.CFrame:ToObjectSpace(k.m.CFrame) end
		local l = Instance.new("PointLight") l.Color = col.main l.Brightness = 3 l.Range = 9 l.Shadows = false l.Parent = k.m
		local pe = Instance.new("ParticleEmitter")
		pe.Texture = FX.TEX.glow pe.Color = ColorSequence.new(col.main, col.edge) pe.LightEmission = 1
		pe.Size = NumberSequence.new(1.2, 0) pe.Lifetime = NumberRange.new(0.3, 0.5) pe.Rate = FX.lowFx() and 6 or 24
		pe.Speed = NumberRange.new(0.5, 2) pe.SpreadAngle = Vector2.new(180, 180)
		pe.Parent = k.m
	end
	if typeof(pos) == "Vector3" then FX.burst(pos, { color = col.hot, color2 = col.main, n = 10, speed = 14, life = 0.3, tex = "star" }) end
	FX.sound("LabStab", pos, 0.6, 1.4)
	if isMe(char) then
		local r = rootOf(char)
		if r then FX.word(r, "TAP AGAIN: BLINK!", col.main, false) end
	end
end
H.kunaiEnd = function(id, char, token, why)
	local k = kunaiFx[token]
	kunaiFx[token] = nil
	if k and k.m and k.m.Parent then
		if why == "blink" or why == "blocked" or why == "gone" then k.m:Destroy()
		else
			FX.tween(k.m, 0.3, { Transparency = 1 })
			Debris:AddItem(k.m, 0.35)
		end
	end
end
-- v361 WIND SWORD PARRY: the guard (a wind swirl for the window) and the PARRY! (white crescent + ring + the blow sent back)
H.guard = function(id, char, window)
	local root = rootOf(char)
	if not root then return end
	local col = COL.WindSword or { main = WHITE, hot = WHITE, edge = WHITE }
	local w = tonumber(window) or 0.35
	FX.ring(root.Position, col.main, 2.6, 4.4, w, CFrame.new(root.Position) * CFrame.Angles(math.rad(90), 0, 0), 0.25)
	local look = flat(root.CFrame.LookVector)
	look = look.Magnitude > 0.1 and look.Unit or Vector3.new(0, 0, -1)
	FX.crescent(CFrame.lookAt(root.Position, root.Position + look) * CFrame.new(0, 0.4, -1.8), col.edge, 5.5, w)
	FX.sound("LabSwing", root, 0.6, 0.75)
	local tool = toolOf(char)
	if tool then FX.trail(tool, true) task.delay(w, function() FX.trail(tool, false) end) end
end
H.parry = function(id, model, pos, attacker, apos)
	local col = COL.WindSword or { main = WHITE, hot = WHITE, edge = WHITE }
	local root = rootOf(model)
	local p = root and root.Position or pos
	if typeof(p) ~= "Vector3" then return end
	local toA = typeof(apos) == "Vector3" and flat(apos - p) or Vector3.zero
	local face = toA.Magnitude > 0.2 and toA.Unit or (root and flat(root.CFrame.LookVector).Unit) or Vector3.new(0, 0, -1)
	FX.crescent(CFrame.lookAt(p, p + face) * CFrame.new(0, 0.6, -2), WHITE, 8, 0.2, 1.5)
	FX.ring(p, WHITE, 1, 10, 0.3, CFrame.new(p) * CFrame.Angles(math.rad(90), 0, 0), 0.5)
	FX.pop(p, col.hot, 7, 0.16)
	FX.light(p, col.main, 10, 20, 0.3)
	FX.burst(p, { color = WHITE, color2 = col.main, n = 24, speed = 50, life = 0.35, size = 1, tex = "star" })
	FX.word(root or p, "PARRY!", col.main, true)
	FX.sound("LabClang", p, 1, 1.2)
	if typeof(apos) == "Vector3" then FX.bolt(p + Vector3.new(0, 1, 0), apos, col.edge, 0.25, 6) end
	if isMe(model) then FX.shake(1.2, 0.12) end
end
RunService.Heartbeat:Connect(function(dt)
	dt = math.min(dt, 0.1)
	for token, k in pairs(kunaiFx) do
		if not k.m or not k.m.Parent then kunaiFx[token] = nil
		elseif k.flying then
			local nx = k.pos + k.dir * k.speed * dt
			if (nx - k.start).Magnitude > k.range then nx = k.start + k.dir * k.range end
			k.pos = nx
			k.m.CFrame = CFrame.lookAt(nx, nx + k.dir)
		elseif k.stuckTo and k.stuckTo.Parent then
			k.m.CFrame = k.stuckTo.CFrame * k.offset
		end
	end
end)

fxEv.OnClientEvent:Connect(function(kind, ...)
	local f = H[kind]
	if f then
		local ok, err = pcall(f, ...)
		if not ok then warn("[LabItemsClient] " .. tostring(kind) .. ": " .. tostring(err)) end
	end
end)
Lab.H = H

-- moving things: the axes (out, then home to the thrower) and the wind waves
RunService.Heartbeat:Connect(function(dt)
	dt = math.min(dt, 0.1)
	for token, p in pairs(axes) do
		if not p.m.Parent then axes[token] = nil
		else
			local t = now() - p.t0
			if p.out and t >= p.outTime then p.out = false end
			if p.out then p.pos = p.pos + p.dir * p.speedOut * dt
			else
				local r = rootOf(p.char)
				if r then
					local to = (r.Position + Vector3.new(0, 1, 0)) - p.pos
					if to.Magnitude > 0.5 then p.pos = p.pos + to.Unit * math.min(to.Magnitude, p.speedBack * dt) end
				end
			end
			p.spin += dt * 26
			p.m.CFrame = CFrame.lookAt(p.pos, p.pos + flat(p.dir).Unit) * CFrame.Angles(-p.spin, 0, 0) * CFrame.Angles(0, 0, math.rad(90))
		end
	end
	for i = #waves, 1, -1 do
		local w = waves[i]
		if not w.m.Parent then table.remove(waves, i)
		else
			w.pos = w.pos + w.dir * w.speed * dt
			local k = (w.pos - w.start).Magnitude / w.range
			local cf = CFrame.lookAt(w.pos, w.pos + w.dir)
			w.m.CFrame = cf
			w.m2.CFrame = cf * CFrame.new(0, 1.2, 0.8)
			w.m.Transparency = 0.15 + 0.7 * k * k
			w.m2.Transparency = 0.35 + 0.6 * k
			if k >= 1.05 then
				table.remove(waves, i)
				w.m:Destroy() w.m2:Destroy()
			end
		end
	end
end)

return nil
````

## s0469-part-1

Path: `StarterPlayer/StarterPlayerScripts/LabItemsNov15Client.client.lua`

Class: LocalScript. Source line 1; part 1 of 1. Full script SHA-256: `d0033b9567a7f4ac3f06a40589dc16e11d5ca7c32fec3211b709d43f6c277a84`.

````lua
-- LabItemsNov15Client (StarterPlayerScripts LocalScript, Nov 15 2026 overnight, content lane): client side of the
-- 30 ExtraDefs_OvernightNov15 items. Plugs into LabItemsClient through _G.SOPLabClient.ext (input/aim, keyed by
-- def.lab.mech) and adds one dispatcher to the shared FX table (Lab.H["n15"]; ServerScriptService.LabItemsNov15Server
-- fires LabItemsFX with kind "n15"). Look-only: every hit is decided on the server. Every clip/sound played here is an
-- EXISTING uploaded asset referenced by the def (no new uploads); all geometry is client-side primitive parts, cut by
-- Low Detail / Visual Effects Off / Particles Low, calmed by Reduced-Motion. No core/shared source edited.
local Players = game:GetService("Players")
local RS = game:GetService("ReplicatedStorage")
local Workspace = game:GetService("Workspace")
local RunService = game:GetService("RunService")
local Debris = game:GetService("Debris")

local player = Players.LocalPlayer
local IS = RS:WaitForChild("ItemSystem")
local Defs = require(IS:WaitForChild("ItemDefs"))
local FX = require(IS:WaitForChild("LabFX"))
local Sh = require(IS:WaitForChild("N15Shared"))
-- batch 19 (overnight): the server's refuse reasons ("no ground there", ...) arrive
-- on the "n15" FX channel and were swallowed by A.refuse below. Show them in the
-- same small white deny toast LabItemsClient uses for refused presses (Nov 8, Tab).
-- Same pcall + WaitForChild pattern as LabItemsClient; if the module is missing the
-- handler stays quiet instead of erroring.
local DenyToast = nil
pcall(function() DenyToast = require(RS:WaitForChild("SOPDenyToast", 5)) end)

local Lab = _G.SOPLabClient
for _ = 1, 600 do
	if Lab and Lab.H and Lab.api and Lab.api.send then break end
	task.wait(0.1)
	Lab = _G.SOPLabClient
end
if not (Lab and Lab.H and Lab.api and Lab.api.send) then warn("[LabItemsNov15Client] LabItemsClient is not running") return nil end
local api, H = Lab.api, Lab.H

local selfMoves = {} -- [conn] = true: live self-motion connections (balloon ride, dashMove); cancelled by clearLocalFx
local N15C = { projs = {}, tethers = {}, zones = {}, walls = {}, selfMoves = selfMoves, version = 1 }
_G.SOPLabNov15Client = N15C -- test handle
local function now() return os.clock() end
local function calm() return player:GetAttribute("ReducedMotion") == true end
local function fewer() return FX.lowFx() or player:GetAttribute("ParticleQuality") == "Low" end
local function myChar() return player.Character end
local rootOf, isMe, handleOf, flat = api.rootOf, api.isMe, api.handleOf, api.flat
local function defOf(id) return Defs.Items and Defs.Items[id] end
local function colOf(id)
	local d = defOf(id)
	return (d and d.color) or Color3.fromRGB(255, 255, 255)
end
local function camGroundSpot(maxDist)
	local cam = Workspace.CurrentCamera
	if not cam then return nil end
	local u = cam.CFrame.LookVector
	local r = Workspace:Raycast(cam.CFrame.Position, u * (maxDist or 120))
	if r and r.Normal.Y > 0.5 then return r.Position end
	return nil
end

-- ===================== input: one single-press "use" for every Nov 15 item =====================
-- thunderbat is the only charge mech in LabItemsClient; all 30 of ours are single-press (a design choice recorded in
-- the delivery notes). fire plays the def's EXISTING swing clip + swing sound instantly (the feel), then sends.
local function n15fire(c)
	-- Hammer uses the server-confirmed heavy tell instead of starting a conflicting legacy swing.
	if c.id ~= "R20_BonkHammer" then api.playSwing(c) end
	local snd = c.def.sounds and c.def.sounds.swing
	if snd then FX.sound(snd, handleOf(c.tool), 0.9) end
	api.send(c.id, { phase = "use", dir = api.camLook() })
end

-- aim helper parts (only you see them): a thin line and a flat ring
local aimFolder = nil
local aimCache = {}
local function aimPart(name, shape)
	local cam = Workspace.CurrentCamera
	if not aimFolder or aimFolder.Parent ~= cam then
		if aimFolder then aimFolder:Destroy() end
		table.clear(aimCache)
		aimFolder = Instance.new("Folder")
		aimFolder.Name = "N15AimHelpers"
		aimFolder.Parent = cam
	end
	local p = aimCache[name]
	if p and p.Parent ~= aimFolder then
		p:Destroy()
		p = nil
	end
	if not p then
		p = Instance.new("Part")
		p.Name = name
		p.Anchored = true p.CanCollide = false p.CanQuery = false p.CanTouch = false p.CastShadow = false
		p.Material = Enum.Material.Neon
		p.Color = Color3.new(1, 1, 1)
		p.Transparency = 1
		p.Shape = shape or Enum.PartType.Block
		p.Parent = aimFolder
		aimCache[name] = p
	end
	return p
end
local function hideAim()
	for _, p in pairs(aimCache) do p.Transparency = 1 end
	if api.aimHide then api.aimHide() end
end
local function aimLook(root)
	local look = flat(api.camLook())
	if look.Magnitude < 0.1 then look = flat(root.CFrame.LookVector) end
	return look.Magnitude > 0.01 and look.Unit or Vector3.new(0, 0, -1)
end
local function lineAim(c, root, ok, len)
	local look = aimLook(root)
	local line = aimPart("N15Line")
	line.Shape = Enum.PartType.Block
	line.Size = Vector3.new(0.18, 0.05, len)
	local a = root.Position - Vector3.new(0, 2.9, 0) + look * (len / 2 + 1)
	line.CFrame = CFrame.lookAt(a, a + look)
	line.Transparency = ok and 0.55 or 0.85
end
local aimRayParams = nil
local function aimParams()
	if not aimRayParams then
		aimRayParams = RaycastParams.new()
		aimRayParams.FilterType = Enum.RaycastFilterType.Exclude
	end
	-- mirrors the server's rayExcl(char): every player character + bots/FX folders + own char
	local ex = {}
	for _, pl in ipairs(Players:GetPlayers()) do if pl.Character then table.insert(ex, pl.Character) end end
	for _, n in ipairs({ "Bots", "LabFX", "MovementItems", "Nov9Items", "B1Items", "R11CItems", "N12Items" }) do
		local f = Workspace:FindFirstChild(n) if f then table.insert(ex, f) end
	end
	local ch = myChar() if ch then table.insert(ex, ch) end
	aimRayParams.FilterDescendantsInstances = ex
	return aimRayParams
end
local function ringAim(c, root, ok, r, maxDist)
	-- mirrors the server's pickSpot EXACTLY: ray from the character's HEAD along the aim (Normal.Y > 0.6), then the
	-- same flat-walk fallback (probes from +4, 30 down, steps of -4). No spot -> ring hides (server would refuse).
	local range = maxDist or 120
	local look3 = api.camLook()
	if look3.Magnitude < 0.1 then look3 = root.CFrame.LookVector end
	look3 = look3.Unit -- the server's a.dir: real 3D aim, pitch included
	local look = flat(look3)
	look = look.Magnitude > 0.01 and look.Unit or Vector3.new(0, 0, -1) -- server's unitFlat fallback
	local ch = myChar()
	local head = ch and ch:FindFirstChild("Head")
	local origin = (head and head.Position) or (root.Position + Vector3.new(0, 1.5, 0))
	local spot = nil
	local direct = Workspace:Raycast(origin, look3 * range, aimParams())
	if direct and direct.Normal.Y > 0.6 then spot = direct.Position end
	if not spot then
		for d = range, 10, -4 do -- server's groundAt: probe from +4 down 30, ANY surface counts (slopes included)
			local probe = root.Position + look * d + Vector3.new(0, 4, 0)
			local hit = Workspace:Raycast(probe, Vector3.new(0, -30, 0), aimParams())
			if hit then spot = hit.Position break end
		end
	end
	local ring = aimPart("N15Ring", Enum.PartType.Cylinder)
	if not spot then ring.Transparency = 1 return end
	ring.Size = Vector3.new(0.12, r * 2, r * 2)
	ring.CFrame = CFrame.new(spot + Vector3.new(0, 0.08, 0)) * CFrame.Angles(0, 0, math.rad(90))
	ring.Transparency = ok and 0.6 or 0.88
end
local aimRayParams = nil
local function arcAim(c, root, ok)
	-- the server's own throw: N15Shared.solveV0 origin + velocity + gravity, walked in steps, stopped by a raycast
	-- where the real shot would stop. Direction + real path only: no landing marker is promised.
	local T = c.def.lab
	local ch = myChar()
	local head = ch and ch:FindFirstChild("Head")
	-- the server's spawnProj: aimOf HEAD origin -> Sh.solveV0(origin, dir, speed); rayExcl filter. Sampled path of the
	-- same v0/gravity family, segment-walked with the same style of LOS ray: direction and honest path, not a landing promise.
	local origin, v0 = Sh.solveV0((head and head.Position) or (root.Position + Vector3.new(0, 1.5, 0)), api.camLook(), T.speed or 55)
	local grav = T.grav or 60
	local pos, stoppedAt = origin, nil
	local step = 0.09
	local dots = 8
	for i = 1, dots do
		local dot = aimPart("N15Arc" .. i, Enum.PartType.Ball)
		if stoppedAt then
			dot.Transparency = 1
		else
			local nextPos = origin + v0 * (step * i) + Vector3.new(0, -0.5 * grav * (step * i) ^ 2, 0)
			local hit = Workspace:Raycast(pos, nextPos - pos, aimParams())
			if hit then stoppedAt = hit.Position nextPos = hit.Position end
			dot.Size = Vector3.new(0.35, 0.35, 0.35)
			dot.CFrame = CFrame.new(nextPos)
			dot.Transparency = ok and (0.35 + i * 0.07) or 0.9
			pos = nextPos
		end
	end
end
local function snapAim(c, root, ok)
	-- batch 18 (overnight): the Snap Trap is a feet-plant, not a throw. The server's
	-- placeTrap plants it 2.5 studs ahead of the root, ground-rayed (groundAt +3, depth
	-- 10, i.e. ray from +7 down 10). The old arc fallback drew a lobbed projectile path
	-- to wherever the camera aimed, which is where the trap never lands. Ring = the real
	-- trigger radius from the def (4.5 live); no ground under the plant spot hides it,
	-- matching the server refusing with "no ground there".
	local look = aimLook(root)
	local origin = root.Position + look * 2.5 + Vector3.new(0, 7, 0)
	local hit = Workspace:Raycast(origin, Vector3.new(0, -10, 0), aimParams())
	local ring = aimPart("N15Ring", Enum.PartType.Cylinder)
	if not hit then ring.Transparency = 1 return end
	local r = (c.def.lab and c.def.lab.trig) or 4.5
	ring.Size = Vector3.new(0.12, r * 2, r * 2)
	ring.CFrame = CFrame.new(hit.Position + Vector3.new(0, 0.08, 0)) * CFrame.Angles(0, 0, math.rad(90))
	ring.Transparency = ok and 0.6 or 0.88
end
local function selfRingAim(c, root, ok, r)
	local ring = aimPart("N15Ring", Enum.PartType.Cylinder)
	ring.Size = Vector3.new(0.12, r * 2, r * 2)
	ring.CFrame = CFrame.new(root.Position - Vector3.new(0, 2.8, 0)) * CFrame.Angles(0, 0, math.rad(90))
	ring.Transparency = ok and 0.7 or 0.9
end

-- per-mech aim: what you see while the item is in hand (matches the server's real shape)
local AIM = {
	n15_foambat = function(c, root, ok) lineAim(c, root, ok, c.def.lab.range or 6.5) end,
	n15_meteormitt = function(c, root, ok) lineAim(c, root, ok, (c.def.lab.dash or 7) + (c.def.lab.reach or 5.5)) end,
	n15_tidetrident = function(c, root, ok) lineAim(c, root, ok, c.def.lab.range or 7.5) end,
	n15_stormrod = function(c, root, ok) selfRingAim(c, root, ok, c.def.lab.range or 18) end,
	n15_snowball = function(c, root, ok) lineAim(c, root, ok, 20) end,
	n15_dash = function(c, root, ok) lineAim(c, root, ok, c.def.lab.dist or 12) end,
	n15_web = function(c, root, ok) lineAim(c, root, ok, c.def.lab.range or 22) end,
	n15_magnet = function(c, root, ok) selfRingAim(c, root, ok, c.def.lab.range or 18) end,
	n15_comet = function(c, root, ok) ringAim(c, root, ok, c.def.lab.blastR or 7, c.def.lab.range or 60) end,
	n15_geyser = function(c, root, ok) ringAim(c, root, ok, c.def.lab.r or 5, c.def.lab.range or 45) end,
	n15_boombox = function(c, root, ok) selfRingAim(c, root, ok, c.def.lab.blastR or 8) end,
	n15_party = function(c, root, ok) selfRingAim(c, root, ok, c.def.lab.blastR or 5) end,
	n15_slime = function(c, root, ok) arcAim(c, root, ok) end,
	n15_smoke = function(c, root, ok) arcAim(c, root, ok) end,
	n15_totem = function(c, root, ok) selfRingAim(c, root, ok, c.def.lab.zoneR or 7) end,
	n15_snaptrap = function(c, root, ok) snapAim(c, root, ok) end, -- batch 18: ground ring at the real 2.5-ahead plant spot, not the arc
	n15_echo = function(c, root, ok) hideAim() end, -- the bell marks where you stand: nothing to aim
	n15_spring = function(c, root, ok) hideAim() end,
	n15_balloon = function(c, root, ok) hideAim() end,
	n15_pogo = function(c, root, ok) selfRingAim(c, root, ok, c.def.lab.shockR or 5) end,
}
-- everything else (the throwers) gets the arc preview by default
local EXT = {}
for id, d in pairs(Defs.Items or {}) do
	if d.nov15 and d.kind == "lab" and d.lab and d.lab.mech then
		local mech = d.lab.mech
		if not EXT[mech] then
			EXT[mech] = {
				fire = n15fire,
				aim = function(c, root, ok)
					local f = AIM[mech]
					if f then f(c, root, ok) else arcAim(c, root, ok) end
				end,
				unequip = hideAim,
			}
		end
	end
end
for k, v in pairs(EXT) do Lab.ext[k] = v end
N15C.EXT = EXT

-- ===================== effects everyone sees (fired by the server with kind "n15") =====================
local function snd(name, at, vol, pitch) if name then FX.sound(name, at, vol or 0.8, pitch) end end
local function hitSound(id, at)
	local d = defOf(id)
	snd(d and d.sounds and d.sounds.hit or "Pow", at, 0.9)
end
local projs = N15C.projs -- list of { part, pos, vel, grav, til, id, token, tracked }
local projsByToken = {}
local function dropProj(i)
	local p = projs[i]
	if p.token then projsByToken[p.token] = nil end
	if p.part.Parent then p.part:Destroy() end
	table.remove(projs, i)
end
local function flyProj(id, pos, vel, grav, life, radius, token, scaleMul)
	if fewer() and #projs > 24 then return end
	local size = math.clamp((radius or 0.7) * 2 * (scaleMul or 1), 0.3, 2.2)
	local b = FX.part({ Shape = Enum.PartType.Ball, Size = Vector3.new(size, size, size), Color = colOf(id), Parent = FX.folder() })
	b.Material = Enum.Material.Neon
	b.CFrame = CFrame.new(pos)
	local entry = { part = b, pos = pos, vel = vel, grav = grav or 60, til = now() + math.min(life or 3, 5) + 0.4, id = id, token = token, size = size }
	table.insert(projs, entry)
	if token then projsByToken[token] = entry end
	Debris:AddItem(b, math.min(life or 3, 5) + 0.7)
end
local function popAt(id, pos, r, soundName, big)
	local col = colOf(id)
	FX.burst(pos, { color = col, n = fewer() and 8 or math.clamp(10 + r * 2, 10, 30), speed = 10 + r * 2, life = 0.4 })
	FX.ring(pos, col, 0.5, r or 4, 0.35)
	if big then FX.pop(pos, col, (r or 4) * 0.8, 0.3) end
	snd(soundName, pos, 0.9)
end
local function markAt(id, pos, r, dur, label)
	-- the pre-strike warning ring (same thin white dashed language as the wrench's geyser marks)
	local col = colOf(id)
	local n = fewer() and 10 or 18
	local model = Instance.new("Model")
	model.Name = "N15Mark"
	for k = 1, n do
		local a = (k - 0.5) / n * math.pi * 2
		local p = FX.part({ Size = Vector3.new(0.14, 0.04, (2 * math.pi * r / n) * 0.6), Color = col, Parent = model })
		local q = pos + Vector3.new(math.cos(a) * r, 0.06, math.sin(a) * r)
		p.CFrame = CFrame.lookAt(q, q + Vector3.new(-math.sin(a), 0, math.cos(a)))
		p.Transparency = 0.35
	end
	model.Parent = FX.folder()
	Debris:AddItem(model, dur + 0.1)
	task.delay(math.max(dur - 0.25, 0.05), function()
		for _, p in ipairs(model:GetChildren()) do FX.tween(p, 0.25, { Transparency = 1 }) end
	end)
	if label and not calm() then FX.ring(pos, col, r * 0.4, r, math.min(dur, 0.8)) end
end
local tethers = N15C.tethers -- [token] = { beam, a0, a1 }
local function tetherBeam(id, charA, charB, time, token)
	local ra, rb = rootOf(charA), rootOf(charB)
	if not (ra and rb) then return end
	tetherBeamEnd(id)
	local a0 = Instance.new("Attachment") a0.Parent = ra
	local a1 = Instance.new("Attachment") a1.Parent = rb
	local beam = Instance.new("Beam")
	beam.Color = ColorSequence.new(colOf(id))
	beam.Width0, beam.Width1 = 0.25, 0.25
	beam.FaceCamera = true
	beam.Attachment0, beam.Attachment1 = a0, a1
	beam.Parent = ra
	tethers[token or id] = { beam = beam, a0 = a0, a1 = a1 }
	task.delay(time or 4, function() tetherBeamEnd(token or id) end)
end
function tetherBeamEnd(token)
	local t = tethers[token]
	if not t then return end
	tethers[token] = nil
	for _, o in ipairs({ t.beam, t.a0, t.a1 }) do if o and o.Parent then o:Destroy() end end
end
local zones = N15C.zones -- list of { model, til }
-- round end / character removal: every local effect drops with no pop, self-movement cancels. The server's
-- RoundStateEvent clears server state; RoundUIEvent (Winner/ResetToLobby/Intermission/RoundStart) is the client signal.
local roundLive = true -- a round may already be live when this script starts; RoundStart/Winner/etc. correct it
local charRemoving = false
local cleanupHooks = {} -- late-bound cleaners (held-motion lives below clearLocalFx)
local function clearLocalFx()
	for _, f in ipairs(cleanupHooks) do f() end
	for i = #projs, 1, -1 do -- backward: safe removal; destroys the ACTUAL part, clears the token map
		local p = projs[i]
		if p.token then projsByToken[p.token] = nil end
		if p.part and p.part.Parent then p.part:Destroy() end
		table.remove(projs, i)
	end
	for token in pairs(tethers) do tetherBeamEnd(token) end
	for i = #zones, 1, -1 do
		local z = zones[i]
		if z.model and z.model.Parent then z.model:Destroy() end
		table.remove(zones, i)
	end
	for conn in pairs(selfMoves) do if conn.Connected then conn:Disconnect() end selfMoves[conn] = nil end
	for _, p in pairs(aimCache) do p.Transparency = 1 end -- the aim helpers hide; nothing is orphaned
	if api.aimHide then api.aimHide() end
end
local roundUI = RS:FindFirstChild("RoundUIEvent")
if roundUI and roundUI:IsA("RemoteEvent") then
	roundUI.OnClientEvent:Connect(function(kind)
		-- round-live latch, grounded in the 1155 client handler (RoundUILocalScript): RoundStart opens;
		-- Intermission/ResetToLobby/Winner close. EVERY other kind (AliveCount, TimerUpdate, TimerWarning,
		-- WaterLevel, KillFeed, SuddenDeath, Countdown, RoundBanner, WaterRising, Beep, Whoosh) leaves it alone.
		if kind == "RoundStart" then roundLive = true
		elseif kind == "Intermission" or kind == "Winner" or kind == "ResetToLobby" then roundLive = false end
		if kind == "Intermission" or kind == "Winner" or kind == "ResetToLobby" or kind == "RoundStart" then clearLocalFx() end
	end)
end
player.CharacterRemoving:Connect(function()
	charRemoving = true -- latched: the old char can stay "current" with the Tool parented; no held restart until respawn
	clearLocalFx()
end)
-- the item switch is a REPLICATED BoolValue (ReplicatedStorage.NewItemsNov15, owned by NewItemsNov15ToolsBoot):
-- the same source the server's liveOn() reads. OFF clears local FX/held motion immediately. The value can be
-- created AFTER this script loads or REPLACED, so bind the current one and watch for the next.
local function switchOff()
	local sw = RS:FindFirstChild("NewItemsNov15")
	return sw ~= nil and sw.Value == false -- nil-tolerant, exactly like the server's liveOn(): missing = on
end
local boundSwitch = nil
local function bindSwitch(sw)
	if boundSwitch == sw then return end
	boundSwitch = sw
	sw:GetPropertyChangedSignal("Value"):Connect(function()
		if sw.Value == false then clearLocalFx() end
	end)
	if sw.Value == false then clearLocalFx() end -- bound late or replaced while already OFF: clear now
end
do
	local sw0 = RS:FindFirstChild("NewItemsNov15")
	if sw0 then bindSwitch(sw0) end
	RS.ChildAdded:Connect(function(c)
		if c.Name == "NewItemsNov15" and c:IsA("BoolValue") then bindSwitch(c) end
	end)
end
player:GetAttributeChangedSignal("InRound"):Connect(function()
	if player:GetAttribute("InRound") ~= true then clearLocalFx() end -- the server's charActive reads the same attribute
end)
local function hookDeath(ch)
	local hum = ch:WaitForChild("Humanoid", 5)
	if hum then hum.Died:Connect(function() clearLocalFx() end) end
end
if player.Character then task.spawn(hookDeath, player.Character) end
player.CharacterAdded:Connect(function(char) charRemoving = false hookDeath(char) end)
local function pruneZones()
	local t = now()
	for i = #zones, 1, -1 do
		local z = zones[i]
		if (z.til and t > z.til) or not (z.model and z.model.Parent) then
			if z.model and z.model.Parent then z.model:Destroy() end
			table.remove(zones, i)
		end
	end
end
local function zoneFx(kind2, id, pos, r, life)
	pruneZones()
	-- no id-level dedupe: every cast (any player's, same item or not) gets its own zone visual; one insert per call
	local col = colOf(id)
	local disc = FX.part({ Shape = Enum.PartType.Cylinder, Size = Vector3.new(0.2, r * 2, r * 2), Color = col, Parent = FX.folder() })
	disc.CFrame = CFrame.new(pos + Vector3.new(0, 0.1, 0)) * CFrame.Angles(0, 0, math.rad(90))
	disc.Transparency = 1
	disc.Material = Enum.Material.Neon
	if kind2 == "smoke" and not fewer() then
		local pe = Instance.new("ParticleEmitter")
		pe.Texture = FX.TEX.glow
		pe.Color = ColorSequence.new(col)
		pe.Size = NumberSequence.new(2.5, 4)
		pe.Transparency = NumberSequence.new(0.6, 1)
		pe.Lifetime = NumberRange.new(0.8, 1.4)
		pe.Rate = 14
		pe.Speed = NumberRange.new(1, 3)
		pe.SpreadAngle = Vector2.new(180, 180)
		pe.Parent = disc
	end
	Debris:AddItem(disc, life + 0.2)
	FX.tween(disc, 0.25, { Transparency = kind2 == "smoke" and 0.82 or 0.6 })
	table.insert(zones, { model = disc, til = now() + life, id = id, base = disc.CFrame })
	task.delay(math.max(life - 0.3, 0.1), function()
		if disc.Parent then FX.tween(disc, 0.3, { Transparency = 1 }) end
	end)
end
local function charFlash(id, model, soundName)
	local r = rootOf(model)
	if r then FX.burst(r.Position, { color = colOf(id), n = fewer() and 6 or 12, speed = 12, life = 0.3 }) end
	hitSound(id, r and r.Position or nil)
end

local A = {}
A.shot = function(id, pos, vel, grav, life, radius, token) flyProj(id, pos, vel, grav, life, radius, token) end
A.mini = function(id, pos, vel, grav, life, token) flyProj(id, pos, vel, grav, life, 0.35, token, 1) end
A.shotEnd = function(token, pos, why)
	-- the server's authoritative impact/expire: the visual pops HERE, never flies on past a real collision
	local p = token and projsByToken[token]
	if not p then return end
	for i, q in ipairs(projs) do if q == p then dropProj(i) break end end
	if typeof(pos) == "Vector3" and why ~= "round" and why ~= "gone" then
		FX.burst(pos, { color = colOf(p.id), n = fewer() and 4 or 8, speed = 8, life = 0.25 })
	end
end
A.shotPos = function(token, pos, size)
	-- steered/grounded shots (bee, snowball): the SERVER owns the path; the visual follows, growing as told
	local p = token and projsByToken[token]
	if not p or not p.part.Parent then return end
	p.tracked = true
	if typeof(pos) == "Vector3" then p.pos = pos p.vel = Vector3.new() end
	if type(size) == "number" then
		p.size = math.clamp(size, 0.3, 4)
		p.part.Size = Vector3.new(p.size, p.size, p.size)
	end
end
A.blast = function(id, pos, r) popAt(id, pos, r or 6, "Boom", true) end
A.crater = function(id, pos, r) popAt(id, pos, r, "Pow", true) end
A.splash = function(id, pos) popAt(id, pos, 3, "Splat") end
A.fizzle = function(id, pos) FX.burst(pos, { color = colOf(id), n = 5, speed = 6, life = 0.25 }) snd("Splat", pos, 0.5, 0.8) end
A.snowBreak = function(id, pos, size) popAt(id, pos, size or 2, "SnowHit") end
A.miniPop = function(id, pos) popAt(id, pos, 1.5, "Pow") end
A.totemPop = function(id, pos, r) popAt(id, pos, r, "Wind", true) end
A.bassDrop = function(id, pos, r) popAt(id, pos, r, "Drum", true) if not calm() then FX.shake(1.2, 0.2) end end
A.cometHit = function(id, pos, r) popAt(id, pos, r, "Boom", true) FX.light(pos, colOf(id), 4, (r or 6) * 2, 0.4) end
A.geyser = function(id, pos, r)
	popAt(id, pos, r, "Splash", true)
	if not fewer() then
		for i = 1, 3 do
			local jet = FX.part({ Size = Vector3.new(r * 0.5, r * (1 + i * 0.5), r * 0.5), Color = colOf(id), Parent = FX.folder() })
			jet.Material = Enum.Material.Neon
			jet.Transparency = 0.4
			jet.CFrame = CFrame.new(pos + Vector3.new(0, r * (1 + i * 0.5) / 2, 0))
			FX.tween(jet, 0.4 + i * 0.1, { Transparency = 1, Size = Vector3.new(r * 0.7, 0.5, r * 0.7) })
			Debris:AddItem(jet, 0.6 + i * 0.1)
		end
	end
end
A.confetti = function(id, pos, r)
	popAt(id, pos, r, "Pow")
	if not fewer() then
		for i = 1, 4 do
			local col = Color3.fromHSV(i / 4, 0.85, 1)
			FX.burst(pos + Vector3.new(0, i * 0.4, 0), { color = col, n = 8, speed = 16, life = 0.6 })
		end
	end
end
A.melee = function(id, char, victim) charFlash(id, victim) end
A.sting = function(id, model, pos) charFlash(id, model) snd("Zap", pos, 0.6, 1.4) end
A.spring = function(id, pos, model) charFlash(id, model) snd("Boing", pos, 0.9) end
A.snap = function(id, pos, model, time) charFlash(id, model) snd("TrapSnap", pos, 0.9) FX.ring(pos, colOf(id), 0.5, 3, 0.3) end
A.thrust = function(id, char, look, range)
	local r = rootOf(char)
	if r and typeof(look) == "Vector3" then FX.bolt(r.Position + Vector3.new(0, 1.5, 0), r.Position + Vector3.new(0, 1.5, 0) + look.Unit * (range or 7), colOf(id), 0.3, 3) end
	snd("Whoosh", r and r.Position or nil, 0.7, 1.2)
end
A.zap = function(id, a, b, model)
	if typeof(a) == "Vector3" and typeof(b) == "Vector3" then FX.bolt(a, b, colOf(id), 0.25, 4) end
	snd("Zap", b, 0.8)
end
A.dash = function(char, look, dist, id)
	local r = rootOf(char)
	if not r then return end
	if not fewer() and typeof(look) == "Vector3" then
		local strip = FX.part({ Size = Vector3.new(0.6, 0.1, dist or 10), Color = colOf(id), Parent = FX.folder() })
		strip.Material = Enum.Material.Neon
		strip.Transparency = 0.5
		local mid = r.Position - Vector3.new(0, 2.5, 0) + look.Unit * (dist or 10) / 2
		strip.CFrame = CFrame.lookAt(mid, mid + look.Unit)
		FX.tween(strip, 0.3, { Transparency = 1 })
		Debris:AddItem(strip, 0.35)
	end
	if isMe(char) then snd("Whoosh", nil, 0.8, 1.3) if not calm() then FX.shake(0.7, 0.15) end end
end
A.pogo = function(char, up)
	local r = rootOf(char)
	if r then FX.ring(r.Position - Vector3.new(0, 2.5, 0), colOf("N15_PogoStick"), 0.5, 4, 0.3) end
	snd("Boing", r and r.Position or nil, 0.9)
	if isMe(char) and not calm() then FX.shake(0.6, 0.15) end
end
A.buff = function(id, char, time)
	local r = rootOf(char)
	if r then FX.burst(r.Position, { color = colOf(id), n = 10, speed = 8, life = 0.5 }) end
	snd("PowerUp", r and r.Position or nil, 0.7)
end
A.balloonUp = function(char, time)
	local r = rootOf(char)
	if r then FX.burst(r.Position, { color = colOf("N15_BalloonBuddy"), n = 8, speed = 6, life = 0.5 }) end
	snd("Bubbles", r and r.Position or nil, 0.6, 1.3)
end
A.magnet = function(id, char, from)
	local r = rootOf(char)
	if r and typeof(from) == "Vector3" then FX.bolt(from, r.Position, colOf(id), 0.2, 4) end
	snd("Pickup", r and r.Position or nil, 0.8)
end
A.web = function(id, origin, pos, model, time)
	if typeof(origin) == "Vector3" and typeof(pos) == "Vector3" then FX.bolt(origin, pos, Color3.new(1, 1, 1), 0.3, 5) end
	charFlash(id, model)
	snd("Splat", pos, 0.7, 0.8)
end
A.gum = function(id, model, time) charFlash(id, model) snd("Splat", nil, 0.7, 0.7) end
A.freeze = function(id, model, time) charFlash(id, model) snd("SnowHit", nil, 0.8) end
A.wallUp = function(id, base, axis, life)
	if typeof(base) == "Vector3" then FX.ring(base, colOf(id), 0.5, 6, 0.4) FX.burst(base, { color = colOf(id), n = 10, speed = 10, life = 0.4 }) end
	snd("SnowHit", base, 0.8, 0.8)
end
A.whiff = function(id, char) snd("Whoosh", rootOf(char) and rootOf(char).Position or nil, 0.5, 0.8) end
A.place = function(id, spot) snd("Equip", spot, 0.7) FX.ring(spot, colOf(id), 0.3, 2, 0.3) end
A.zone = function(kind2, id, pos, r, life) zoneFx(kind2, id, pos, r, life) end
A.tetherStart = function(id, charA, charB, time, token) tetherBeam(id, charA, charB, time, token) snd("Chain", rootOf(charA) and rootOf(charA).Position or nil, 0.7) end
A.tetherEnd = function(id, token) tetherBeamEnd(token or id) end
A.anchorSet = function(char, pos, time)
	snd("Chain", pos, 0.8)
	if typeof(pos) == "Vector3" then FX.ring(pos, colOf("N15_AnchorLine"), 0.3, 2.5, 0.4) end
end
A.anchorSave = function(char, pos)
	local r = rootOf(char)
	snd("Warp", pos, 0.9)
	if r and typeof(pos) == "Vector3" then FX.bolt(r.Position, pos, colOf("N15_AnchorLine"), 0.3, 4) end
	if isMe(char) and not calm() then FX.shake(1, 0.25) end
end
A.anchorGone = function(char) if isMe(char) then snd("Splat", nil, 0.6, 0.7) end end
A.anchorFizzle = function(char, pos) snd("Splat", pos, 0.5, 0.7) end
A.echoMark = function(char, pos, window)
	snd("Warp", pos, 0.7, 1.2)
	if typeof(pos) == "Vector3" then FX.ring(pos, colOf("N15_EchoBell"), 0.4, 3, 0.5) end
end
A.echoBack = function(char, pos)
	local r = rootOf(char)
	snd("Warp", pos, 0.9)
	if r then FX.burst(r.Position, { color = colOf("N15_EchoBell"), n = 12, speed = 10, life = 0.4 }) end
end
A.echoFizzle = function(char) snd("Splat", rootOf(char) and rootOf(char).Position or nil, 0.5, 0.7) end
A.cometMark = function(id, spot, r, delay) markAt(id, spot, r or 7, delay or 1.1, true) snd("Rocket", spot, 0.6, 0.8) end
A.geyserMark = function(id, spot, r, delay) markAt(id, spot, r or 5, delay or 0.9, true) end
A.boomboxSet = function(id, spot, delay) snd("Drum", spot, 0.7, 0.9) end
A.refuse = function(text)
	-- batch 19 (overnight): the server refused the use AFTER the client already
	-- played the swing (n15fire plays clip + sound, then sends), and refuse() returns
	-- before spend(), so no cooldown is set and no local deny toast fires. The only
	-- live reachable refuse is the Snap Trap's "no ground there" (placeTrap): without
	-- this the player sees a swing, hears a swing, and nothing happens with no reason.
	-- The toast dedupes the same reason to once per 0.5 s and shows it 1.2 s; its
	-- module suppresses "cooling down..." reasons, but a refuse never carries one.
	-- Key is per-reason so different refuses don't suppress each other.
	if type(text) ~= "string" or text == "" then return end
	if DenyToast and DenyToast.show then pcall(DenyToast.show, text, "n15:" .. text) end
end

-- self-flight, asked of the owning client only (bots are flown by the server)
A.balloon = function(rise, time)
	-- the server's Player state + item switch are authoritative: a late packet after either closes never starts motion
	if player:GetAttribute("InRound") ~= true or switchOff() then return end
	local char = myChar()
	local r = rootOf(char)
	if not r then return end
	local t0 = now()
	local conn
	conn = RunService.Heartbeat:Connect(function()
		local hum = char and char:FindFirstChildOfClass("Humanoid")
		local out = player:GetAttribute("InRound") ~= true or switchOff() or (char ~= nil and char:GetAttribute("InRound") == false)
		if now() - t0 > (time or 2.5) or not r.Parent or out or (hum and hum.Health <= 0) then
			conn:Disconnect() selfMoves[conn] = nil return
		end
		local v = r.AssemblyLinearVelocity
		r.AssemblyLinearVelocity = Vector3.new(v.X * 0.7, rise or 14, v.Z * 0.7)
	end)
	selfMoves[conn] = true
end
A.dashMove = function(look, dist, id)
	-- Only the server-confirmed, enabled Rocket Dash bypasses the retired pool switch.
	local function dashOff()
		if not switchOff() then return false end
		local d = id == "R20_RocketDash" and defOf(id)
		return not (d and d.roster20 == true and require(IS:WaitForChild("EnabledItems")).isEnabled("rocket_dash"))
	end
	-- the server asked THIS client to fly its own body: a short burst along the dash direction
	if player:GetAttribute("InRound") ~= true or dashOff() then return end -- late packet while out of round or switched off: refuse
	local char = myChar()
	local r = rootOf(char)
	if not r or typeof(look) ~= "Vector3" then return end
	local t0 = now()
	local dur = math.clamp((dist or 10) / 55, 0.12, 0.3)
	local conn
	conn = RunService.Heartbeat:Connect(function()
		local hum = char and char:FindFirstChildOfClass("Humanoid")
		local out = player:GetAttribute("InRound") ~= true or dashOff() or (char ~= nil and char:GetAttribute("InRound") == false)
		if now() - t0 > dur or not r.Parent or out or (hum and hum.Health <= 0) then
			conn:Disconnect() selfMoves[conn] = nil return
		end
		local v = r.AssemblyLinearVelocity
		r.AssemblyLinearVelocity = Vector3.new(look.Unit.X * 55, v.Y * 0.4, look.Unit.Z * 55)
	end)
	selfMoves[conn] = true
end
A.hop = function(up)
	local r = rootOf(myChar())
	if not r then return end
	local v = r.AssemblyLinearVelocity
	r.AssemblyLinearVelocity = Vector3.new(v.X, up or 55, v.Z)
end
H["n15"] = function(action, ...)
	local f = A[action]
	if f then pcall(f, ...) end
end

-- projectile visuals fly on their own clock
RunService.Heartbeat:Connect(function(dt)
	dt = math.min(dt or 0.016, 0.05)
	for i = #projs, 1, -1 do
		local p = projs[i]
		if now() > p.til or not p.part.Parent then
			dropProj(i)
		elseif not p.tracked then -- tracked paths are placed by A.shotPos (the server's real position)
			p.vel = p.vel + Vector3.new(0, -p.grav * dt, 0)
			p.pos = p.pos + p.vel * dt
			p.part.CFrame = CFrame.new(p.pos)
		end
	end
end)

-- ===================== the manifests' motion field: named parts on the HELD tool + local FX =====================
-- Spec v2.1: motion = { { part, kind spin/bob/wobble, axis, speed | amp, hz } }. Two honest consumers:
-- (1) HELD TOOL: the NAMED welded part is animated client-side only. WeldConstraints preserve the placed relative
--     frame, so every Heartbeat (after the solver) the part is re-placed at handleRel * offset(mo, t); the weld's
--     snap-back lands between frames and is re-corrected on the next Heartbeat. Speed/amplitude clamped, Reduced-
--     Motion restores the placed frame and stills everything, unequip/death restores too. Server never animates.
-- (2) LOCAL FX: our single-part projectile/zone visuals take a simple generic spin/bob/wobble from the same
--     entries (first matching kind); that is generic FX motion, NOT the art's named-part animation.
local Models = nil
pcall(function() Models = require(IS:WaitForChild("Nov15ItemModels", 5)) end)
local motionById = {}
local motionByTool = {}
if type(Models) == "table" then
	for toolName, m in pairs(Models) do
		if type(m) == "table" and type(m.motion) == "table" then motionByTool[toolName] = m.motion end
	end
	for id, d in pairs(Defs.Items or {}) do
		if d.nov15 and d.tool and motionByTool[d.tool] then motionById[id] = motionByTool[d.tool] end
	end
end
local function motionOf(id, kind)
	for _, mo in ipairs(motionById[id] or {}) do if mo.kind == kind then return mo end end
	return nil
end
local heldAnim = {} -- [tool] = { handle, parts = { { orig, clone, rel, mo } } }
N15C.heldAnim = heldAnim -- fixture introspection, same pattern as selfMoves
local mtc = 0 for _ in pairs(motionByTool) do mtc += 1 end N15C.motionToolCount = mtc
-- HELD MOTION VIA CLIENT-VISUAL CLONES: direct CFrame writes on a WeldConstraint part move the WHOLE connected
-- assembly (official WeldConstraint repositioning behavior), so the physical tool is NEVER touched. For each
-- motion entry we clone the named part (Anchored, non-colliding, not in any weld assembly), hide the original
-- client-locally (LocalTransparencyModifier), and place the clone at handle.CFrame * rel * offset(mo, t) every
-- Heartbeat. The clone follows the hand through the handle's own CFrame. Cleanup restores/destroys everything.
local function heldStop(tool)
	local h = heldAnim[tool] if not h then return end
	for _, e in ipairs(h.parts) do
		if e.clone and e.clone.Parent then e.clone:Destroy() end
		if e.orig and e.orig.Parent then e.orig.LocalTransparencyModifier = e.oldLtm or 0 end -- the EXACT prior value
	end
	heldAnim[tool] = nil
end
local function heldStart(tool)
	if heldAnim[tool] then return end
	local list = motionByTool[tool.Name] if not list then return end
	local handle = tool:FindFirstChild("Handle") if not handle then return end
	local parts = {}
	for _, mo in ipairs(list) do
		local orig = type(mo.part) == "string" and tool:FindFirstChild(mo.part, true)
		if orig and orig:IsA("BasePart") and orig ~= handle then
			local clone = orig:Clone()
			for _, d in ipairs(clone:GetDescendants()) do -- strip joints/scripts: the clone joins NO assembly
				if d:IsA("WeldConstraint") or d:IsA("Weld") or d:IsA("Motor6D") or d:IsA("Snap")
					or d:IsA("Script") or d:IsA("LocalScript") or d:IsA("ModuleScript") then d:Destroy() end
			end
			clone.Anchored = true clone.CanCollide = false clone.CanQuery = false clone.CanTouch = false
			clone.CFrame = orig.CFrame
			clone.Parent = FX.folder()
			local oldLtm = orig.LocalTransparencyModifier
			orig.LocalTransparencyModifier = 1
			table.insert(parts, { orig = orig, clone = clone, rel = handle.CFrame:Inverse() * orig.CFrame, mo = mo, oldLtm = oldLtm })
		end
	end
	if #parts > 0 then heldAnim[tool] = { handle = handle, parts = parts } end
end
local function heldEligible(char)
	-- every condition required before held motion starts or continues. The switch IS client-readable:
	-- ReplicatedStorage.NewItemsNov15 (BoolValue, owned by NewItemsNov15ToolsBoot), the same source the server's
	-- liveOn() reads - nil-tolerant exactly like liveOn (missing switch = on).
	if charRemoving or not roundLive then return false end
	if switchOff() then return false end
	if player:GetAttribute("InRound") ~= true then return false end
	if player:GetAttribute("ReducedMotion") == true then return false end
	if not char or not char.Parent then return false end -- char comes from myChar(): it IS the current character
	local hum = char:FindFirstChildOfClass("Humanoid")
	if not hum or hum.Health <= 0 then return false end
	return true
end
N15C.eligDbg = function()
	local char = myChar()
	return { removing = charRemoving, live = roundLive, inRound = player:GetAttribute("InRound"),
		rm = player:GetAttribute("ReducedMotion"), hasChar = char ~= nil, parented = char ~= nil and char.Parent ~= nil,
		isCurrent = char == player.Character, toolChild = char ~= nil and char:FindFirstChild("Balloon Buddy") ~= nil }
end
local function heldScan()
	local char = myChar()
	for tool in pairs(heldAnim) do if tool.Parent ~= char then heldStop(tool) end end
	if not heldEligible(char) then return end
	for _, ch in ipairs(char:GetChildren()) do
		if ch:IsA("Tool") and motionByTool[ch.Name] then heldStart(ch) end
	end
end
table.insert(cleanupHooks, function() for tool in pairs(heldAnim) do heldStop(tool) end end) -- round/InRound/death clean up too
local function heldMotionTick(t)
	if not heldEligible(myChar()) then for tool in pairs(heldAnim) do heldStop(tool) end return end -- ineligible: stop, never restart
	heldScan()
	for _, h in pairs(heldAnim) do
		if h.handle.Parent then
			for _, e in ipairs(h.parts) do
				if e.clone.Parent and e.orig.Parent then
					local mo, off = e.mo, CFrame.new()
					if mo.kind == "spin" then
						local a = math.clamp(mo.speed or 2, -6, 6) * t
						if mo.axis == "x" then off = CFrame.Angles(a, 0, 0)
						elseif mo.axis == "z" then off = CFrame.Angles(0, 0, a)
						else off = CFrame.Angles(0, a, 0) end
					elseif mo.kind == "bob" then
						off = CFrame.new(0, math.clamp(mo.amp or 0.1, 0, 0.5) * math.sin((mo.hz or 1) * 6.28318 * t), 0)
					elseif mo.kind == "wobble" then
						local a = math.clamp(mo.amp or 0.05, 0, 0.4) * math.sin((mo.hz or 3) * 6.28318 * t)
						off = CFrame.Angles(a, 0, a)
					end
					e.clone.CFrame = h.handle.CFrame * e.rel * off
				end
			end
		end
	end
end
RunService.Heartbeat:Connect(function()
	if calm() then for tool in pairs(heldAnim) do heldStop(tool) end return end
	local t = now()
	heldMotionTick(t)
	for _, p in ipairs(projs) do
		if p.part.Parent then
			local sp = motionOf(p.id, "spin")
			local bo = motionOf(p.id, "bob")
			local cf = CFrame.new(p.pos)
			if sp then
				local a = (sp.speed or 2) * t
				if sp.axis == "x" then cf = cf * CFrame.Angles(a, 0, 0)
				elseif sp.axis == "z" then cf = cf * CFrame.Angles(0, 0, a)
				else cf = cf * CFrame.Angles(0, a, 0) end
			end
			if bo then cf = cf + Vector3.new(0, (bo.amp or 0.1) * math.sin((bo.hz or 1) * 6.28318 * t), 0) end
			p.part.CFrame = cf
		end
	end
	for _, z in ipairs(zones) do
		if z.model.Parent then
			local wb = motionOf(z.id, "wobble")
			if wb then
				local a = (wb.amp or 0.05) * math.sin((wb.hz or 3) * 6.28318 * t)
				z.model.CFrame = z.base * CFrame.Angles(a, 0, a)
			end
		end
	end
end)

print("[LabItemsNov15Client] 30 overnight items wired (input, aim, FX, ground-tool motion)")
````

## s0470-part-1

Path: `StarterPlayer/StarterPlayerScripts/LabItemsR4Client.client.lua`

Class: LocalScript. Source line 1; part 1 of 1. Full script SHA-256: `46813f67bac8283534a2b25119ebd8b56ef7e075071d6709a9a9742f9928ac00`.

````lua
-- LabItemsR4Client (Tab items lab, lane B, round 4, Oct 15 2026): the client side of the 3 round-4 lab weapons.
-- It plugs into LabItemsClient (same input path: ITEM button / X key / click, same cooldown ring, same FX module) through its
-- extension hooks (_G.SOPLabClient.ext) and adds its own FX handlers to the shared LabItemsFX event table (Lab.H).
-- Look-only: every hit is decided on the server. Low Detail / Visual Effects Off / Particles Low cut the extras.
local Players = game:GetService("Players")
local RS = game:GetService("ReplicatedStorage")
local Workspace = game:GetService("Workspace")
local RunService = game:GetService("RunService")
local Debris = game:GetService("Debris")

local player = Players.LocalPlayer
local IS = RS:WaitForChild("ItemSystem")
local Defs = require(IS:WaitForChild("ItemDefs"))
local Anims = require(IS:WaitForChild("ItemAnims"))
local FX = require(IS:WaitForChild("LabFX"))

local Lab = _G.SOPLabClient
for _ = 1, 600 do
	if Lab and Lab.H and Lab.api and Lab.api.send then break end
	task.wait(0.1)
	Lab = _G.SOPLabClient
end
if not (Lab and Lab.H and Lab.api and Lab.api.send) then warn("[LabItemsR4Client] LabItemsClient is not running") return nil end
local api, H = Lab.api, Lab.H
local WHITE = Color3.new(1, 1, 1)
FX.COL.BubbleWand = { main = Color3.fromRGB(255, 122, 217), hot = Color3.fromRGB(255, 236, 250), edge = Color3.fromRGB(120, 230, 255) }
FX.COL.CometGauntlet = { main = Color3.fromRGB(255, 179, 26), hot = Color3.fromRGB(255, 246, 220), edge = Color3.fromRGB(96, 72, 230) } -- v284: rev3 gold + indigo (was orange/red)
FX.COL.SpringGlove = { main = Color3.fromRGB(255, 70, 70), hot = Color3.fromRGB(255, 236, 150), edge = Color3.fromRGB(255, 200, 60) }
local COL = FX.COL
local R4 = { bubbles = {}, traps = {}, gloves = {}, leaps = {} }
_G.SOPLabR4Client = R4 -- (test handle)
local function now() return os.clock() end
local flat, rootOf, isMe, handleOf = api.flat, api.rootOf, api.isMe, api.handleOf
local function lowFx() return FX.lowFx() end
local function fewer() return lowFx() or player:GetAttribute("ParticleQuality") == "Low" end
local function calm() return player:GetAttribute("ReducedMotion") == true end
local function assets() return IS:FindFirstChild("LabAssets") end

-- a ball part (bubbles): glassy body + an iridescent ForceField shimmer shell (the shell is skipped on low detail)
local function ball(size, color, parent)
	local m = Instance.new("Model")
	m.Name = "LabBubble"
	local b = FX.part({ Shape = Enum.PartType.Ball, Size = Vector3.new(size, size, size), Color = color, Transparency = 0.62, Parent = m })
	b.Material = Enum.Material.Glass
	b.Reflectance = 0.2
	b.Name = "Body"
	local rim = FX.part({ Shape = Enum.PartType.Ball, Size = Vector3.new(size * 0.28, size * 0.28, size * 0.28), Color = WHITE, Transparency = 0.25, Parent = m })
	rim.Name = "Shine"
	if not lowFx() then
		local sh = FX.part({ Shape = Enum.PartType.Ball, Size = Vector3.new(size * 1.04, size * 1.04, size * 1.04), Color = COL.BubbleWand.main, Transparency = 0, Parent = m })
		sh.Material = Enum.Material.ForceField
		sh.Name = "Shimmer"
		local l = Instance.new("PointLight")
		l.Color = COL.BubbleWand.edge l.Brightness = 1.2 l.Range = size * 2.2 l.Shadows = false
		l.Parent = b
	end
	m.Parent = parent or FX.folder()
	return m
end
local function placeBall(m, pos, size, t)
	local wob = calm() and 0 or 0.06
	local sx = size * (1 + wob * math.sin(t * 9))
	local sy = size * (1 - wob * math.sin(t * 9))
	for _, p in ipairs(m:GetChildren()) do
		if p:IsA("BasePart") then
			if p.Name == "Shine" then
				p.CFrame = CFrame.new(pos + Vector3.new(-size * 0.22, size * 0.24, 0))
			else
				local k = p.Name == "Shimmer" and 1.04 or 1
				p.Size = Vector3.new(sx * k, sy * k, sx * k)
				p.CFrame = CFrame.new(pos)
			end
		end
	end
end

-- ===================== aim helpers (only while a round-4 item is in hand) =====================
local aimFolder = nil
local function aimPart(name, color)
	if not aimFolder or not aimFolder.Parent then
		aimFolder = Instance.new("Folder")
		aimFolder.Name = "LabR4Aim"
		aimFolder.Parent = Workspace.CurrentCamera or Workspace
	end
	local p = aimFolder:FindFirstChild(name)
	if not p then
		p = FX.part({ Size = Vector3.new(0.2, 0.05, 1), Color = color, Transparency = 1, Parent = aimFolder })
		p.Name = name
	end
	return p
end
local function hideAim()
	if aimFolder then aimFolder:Destroy() aimFolder = nil end
end
R4.hideAim = hideAim

-- the comet's landing spot: the same search as the server (farthest solid ground along the aim, else right here)
local function rayParams()
	local p = RaycastParams.new()
	p.FilterType = Enum.RaycastFilterType.Exclude
	local ex = {}
	for _, pl in ipairs(Players:GetPlayers()) do if pl.Character then table.insert(ex, pl.Character) end end
	local bots = Workspace:FindFirstChild("Bots") if bots then table.insert(ex, bots) end
	local fx = Workspace:FindFirstChild("LabFX") if fx then table.insert(ex, fx) end
	if aimFolder then table.insert(ex, aimFolder) end
	p.FilterDescendantsInstances = ex
	return p
end
function R4.cometSpot(root, look, T)
	local feetY = root.Position.Y - 3
	local params = rayParams()
	local d = T.maxDist
	while d >= T.minDist do
		local q = root.Position + look * d
		local r = Workspace:Raycast(Vector3.new(q.X, feetY + T.upTol, q.Z), Vector3.new(0, -(T.upTol + T.downTol), 0), params)
		if r and r.Normal.Y > 0.6 then return r.Position, d end
		d -= T.stepDist
	end
	return Vector3.new(root.Position.X, feetY, root.Position.Z), 0
end

local function aimLook(root)
	local look = flat(api.camLook())
	return look.Magnitude > 0.1 and look.Unit or flat(root.CFrame.LookVector).Unit
end
local gloveCommitted = setmetatable({}, {__mode="k"})
local function bubbleAction()
 local action={phase="release",dir=api.camLook()}
 local flag=RS:FindFirstChild("Options123Nov12")
 if flag and flag.Value then
  local aim=IS:FindFirstChild("AimController")
  local ok,point=pcall(function() return aim and require(aim).aimPoint() end)
  if ok and typeof(point)=="Vector3" then action.aimPos=point end
 end
 return action
end
-- Preview follows the existing server muzzle and direction, not a made-up gravity arc.
local PreviewLine = require(IS:WaitForChild("ItemAimLine"))
local function bubblePreview(c, root)
	local a = bubbleAction()
	local d = a.dir.Unit
	local look = flat(d)
	if look.Magnitude < 0.1 then look = flat(root.CFrame.LookVector) end
	look = look.Magnitude > 0.1 and look.Unit or Vector3.new(0,0,-1)
	local y = math.clamp(d.Y, -0.25, 0.25)
	local dir = (look * math.sqrt(1-y*y) + Vector3.new(0,y,0)).Unit
	local origin = root.Position + Vector3.new(0,1,0) + look * 2.5
	local flag = RS:FindFirstChild("Options123Nov12")
	if flag and flag.Value then
		if typeof(a.aimPos) == "Vector3" and (a.aimPos-origin).Magnitude >= 0.5 then dir = (a.aimPos-origin).Unit else dir = d end
	end
	local prm = RaycastParams.new()
	prm.FilterType = Enum.RaycastFilterType.Exclude
	local ex = { player.Character, Workspace.CurrentCamera }
	local bots = Workspace:FindFirstChild("Bots") if bots then table.insert(ex,bots) end
	local fx = Workspace:FindFirstChild("LabFX") if fx then table.insert(ex,fx) end
	for _, p in ipairs(Players:GetPlayers()) do if p.Character then table.insert(ex,p.Character) end end
	prm.FilterDescendantsInstances = ex
	local delta = dir * c.def.lab.range
	local hit = Workspace:Raycast(origin,delta,prm)
	PreviewLine.draw("BubbleWand", {origin,hit and hit.Position or origin+delta})
end
local EXT = {}
EXT.bubblewand = {
	fire = function(c)
		api.playSwing(c)
		FX.sound("Bubbles", handleOf(c.tool), 0.8, 1.15)
		FX.aura(c.tool, true, 30)
		task.delay(0.4, function() FX.aura(c.tool, true, 6) end)
		api.send(c.id, bubbleAction())
	end,
	aim = function(c, root, ok)
		bubblePreview(c, root)
	end,
	unequip = function() PreviewLine.hide("BubbleWand") hideAim() end,
}
EXT.comet = {
	fire = function(c)
		api.playSwing(c)
		FX.sound("Rocket", handleOf(c.tool), 0.7, 1.1)
		FX.aura(c.tool, true, 40)
		task.delay(0.9, function() FX.aura(c.tool, true, 6) end)
		api.send(c.id, { phase = "release", dir = api.camLook() })
	end,
	aim = function(c, root, ok)
		local T = c.def.lab
		local spot, d = R4.cometSpot(root, aimLook(root), T)
		if T.dash and api.aimDraw then -- v361 COMET DASH: the dash strip to where you stop + the stop box (AimIndicators)
			if api.aimDraw(c.id, c.def, root, ok, { dashLen = math.max(0.5, d) }) then return end
		end
		local ring = aimPart("CometSpot", COL.CometGauntlet.main)
		ring.Shape = Enum.PartType.Cylinder
		ring.Size = Vector3.new(0.12, T.radius * 2, T.radius * 2)
		ring.CFrame = CFrame.new(spot + Vector3.new(0, 0.08, 0)) * CFrame.Angles(0, 0, math.rad(90))
		ring.Transparency = ok and (d > 0 and 0.72 or 0.86) or 0.93
		local dot = aimPart("CometDot", COL.CometGauntlet.hot)
		dot.Shape = Enum.PartType.Cylinder
		dot.Size = Vector3.new(0.14, 2.2, 2.2)
		dot.CFrame = CFrame.new(spot + Vector3.new(0, 0.1, 0)) * CFrame.Angles(0, 0, math.rad(90))
		dot.Transparency = ok and 0.45 or 0.9
	end,
	unequip = hideAim,
}
EXT.springglove = {
	fire = function(c)
		api.playSwing(c)
		FX.sound("LabSwing", handleOf(c.tool), 0.6, 1.2)
		api.send(c.id, { phase = "release", dir = api.camLook() })
	end,
	aim = function(c, root, ok)
		local pending=gloveCommitted[player.Character]
		if pending then hideAim() if api.aimHide then api.aimHide() end return end
		-- Nov 2: the glove's reach as the shared thin white outline (AimIndicators "shortfat"), not a red line
		if api.aimDraw and api.aimDraw(c.id, c.def, root, ok) then return end
		local look = aimLook(root)
		local L = c.def.lab.reach
		local line = aimPart("GloveLine", COL.SpringGlove.main)
		line.Size = Vector3.new(0.22, 0.05, L)
		local a = root.Position - Vector3.new(0, 2.9, 0) + look * (L / 2 + 1.4)
		line.CFrame = CFrame.lookAt(a, a + look)
		line.Transparency = ok and 0.5 or 0.86
		local tip = aimPart("GloveTip", COL.SpringGlove.hot)
		tip.Size = Vector3.new(1.4, 0.06, 0.3)
		local b = root.Position - Vector3.new(0, 2.88, 0) + look * (L + 1.4)
		tip.CFrame = CFrame.lookAt(b, b + look)
		tip.Transparency = ok and 0.35 or 0.86
	end,
	unequip = hideAim,
}
for k, v in pairs(EXT) do Lab.ext[k] = v end
R4.EXT = EXT

-- ===================== effects everyone sees (from the server) =====================
-- BUBBLE WAND: the flying bubble, the trap around the victim, the pop
H.bubbleShot = function(id, char, pos, dir, speed, range, token, delay)
	local m = ball(3.2, Color3.fromRGB(200, 245, 255))
	local b = { m = m, pos = pos, dir = dir, speed = speed, range = range, t0 = now() + (delay or 0), born = now(), travelled = 0, char = char }
	R4.bubbles[token] = b
	placeBall(m, pos, 0.6, 0)
	if not fewer() then
		local at = Instance.new("Attachment") at.Parent = m:FindFirstChild("Body")
		local pe = Instance.new("ParticleEmitter")
		pe.Texture = FX.TEX.star pe.Color = ColorSequence.new(COL.BubbleWand.hot, COL.BubbleWand.edge)
		pe.LightEmission = 1 pe.Size = NumberSequence.new(0.35, 0) pe.Lifetime = NumberRange.new(0.3, 0.6)
		pe.Rate = 18 pe.Speed = NumberRange.new(0.5, 2) pe.SpreadAngle = Vector2.new(180, 180)
		pe.Parent = at
	end
	FX.sound("Bubbles", pos, 0.7, 1.1)
	Debris:AddItem(m, (delay or 0) + range / math.max(speed, 1) + 1.5)
end
H.bubbleEnd = function(id, token, pos, caught)
	local b = R4.bubbles[token]
	R4.bubbles[token] = nil
	if b and b.m.Parent then b.m:Destroy() end
	if not caught then
		FX.burst(pos, { color = COL.BubbleWand.hot, color2 = COL.BubbleWand.edge, n = 10, speed = 14, life = 0.3, size = 0.5, tex = "glow" })
		FX.ring(pos, COL.BubbleWand.edge, 0.8, 2.6, 0.22, CFrame.new(pos) * CFrame.Angles(math.rad(90), 0, 0), 0.25)
		FX.sound("BubblePop", pos, 0.6, 1.3)
	end
end
local function opt123On()
 local f = RS:FindFirstChild("Options123Nov12") return f and f.Value == true
end
H.bubbleTrap = function(id, model, dur, token, ownerId)
	local root = rootOf(model)
	if not root then return end
	local old = R4.traps[model]
	if old and old.m.Parent then old.m:Destroy() end
	local m = ball(7, Color3.fromRGB(190, 240, 255))
	R4.traps[model] = { m = m, root = root, t0 = now(), dur = dur }
	placeBall(m, root.Position, 7, 0)
	if not opt123On() then FX.flash(model, COL.BubbleWand.main, 0.3) end
	FX.pop(root.Position, COL.BubbleWand.hot, 8, 0.18)
	FX.burst(root.Position, { color = COL.BubbleWand.hot, color2 = COL.BubbleWand.main, n = 18, speed = 20, life = 0.4, size = 0.7, tex = "star" })
	FX.word(root, "BUBBLED!", COL.BubbleWand.main, true)
	if not opt123On() then
  FX.sound("Bubbles", root, 1, 0.9)
  if isMe(model) then FX.tint(Color3.fromRGB(255, 200, 245), 0.4) FX.shake(1.2, 0.2) end
  api.attackerFeel(ownerId, false)
 end
	Debris:AddItem(m, (dur or 1.5) + 1)
end
H.bubblePop = function(id, model, pos, ownerId)
	local tr = R4.traps[model]
	R4.traps[model] = nil
	if tr and tr.m.Parent then tr.m:Destroy() end
	local col = COL.BubbleWand
	FX.pop(pos, col.hot, 9, 0.16)
	FX.ring(pos, col.edge, 2, 7, 0.28, CFrame.new(pos) * CFrame.Angles(math.rad(90), 0, 0), 0.35)
	FX.ring(pos, col.main, 1.5, 6, 0.3, nil, 0.3)
	FX.burst(pos, { color = col.hot, color2 = col.edge, n = 26, speed = 30, life = 0.45, size = 0.6, spread = 180, tex = "glow" })
	FX.light(pos, col.edge, 5, 14, 0.25)
	if not opt123On() then FX.sound("BubblePop", pos, 1, 0.95) end
end

-- COMET GAUNTLET: the comet trail while flying, a warning marker where it lands, then the crash
H.leap = function(id, char, from, to, T, h, dist, rad, isDash)
	local root = rootOf(char)
	local col = COL.CometGauntlet
	local feet = from - Vector3.new(0, 3, 0)
	FX.ring(feet + Vector3.new(0, 0.3, 0), col.hot, 1, 5, 0.3, nil, 0.4)
	FX.burst(feet, { color = col.hot, color2 = col.main, n = 14, speed = 20, life = 0.35, size = 0.8, spread = 70, tex = "smoke",
		cf = CFrame.new(feet) * CFrame.Angles(math.rad(90), 0, 0) })
	FX.sound("Rocket", root or from, 0.8, 1.05, 2)
	-- the landing warning: an orange disc on the ground that closes in as the comet comes down (everyone sees it)
	local spot = to - Vector3.new(0, 3, 0)
	local dd = (tonumber(rad) or 9) * 2 -- v361: the disc is the real blast size (the dash's is small)
	local warnDisc = FX.part({ Shape = Enum.PartType.Cylinder, Size = Vector3.new(0.12, dd, dd), Color = col.edge, Transparency = 0.6,
		CFrame = CFrame.new(spot + Vector3.new(0, 0.12, 0)) * CFrame.Angles(0, 0, math.rad(90)) })
	FX.tween(warnDisc, T, { Size = Vector3.new(0.12, 3, 3), Transparency = 0.25 }, Enum.EasingStyle.Quad, Enum.EasingDirection.In)
	Debris:AddItem(warnDisc, T + 0.1)
	if not root then return end
	local a0 = Instance.new("Attachment") a0.Name = "LabCometA0" a0.Position = Vector3.new(0, 1.2, 0) a0.Parent = root
	local a1 = Instance.new("Attachment") a1.Name = "LabCometA1" a1.Position = Vector3.new(0, -1.2, 0) a1.Parent = root
	local tr = Instance.new("Trail")
	tr.Attachment0, tr.Attachment1 = a0, a1
	tr.Color = ColorSequence.new(col.hot, col.edge)
	tr.Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.1), NumberSequenceKeypoint.new(1, 1) })
	tr.LightEmission = 1 tr.LightInfluence = 0 tr.Lifetime = 0.35 tr.FaceCamera = true
	tr.Parent = a0
	local list = { a0, a1 }
	if not fewer() then
		local pe = Instance.new("ParticleEmitter")
		pe.Texture = FX.TEX.glow pe.Color = ColorSequence.new(col.hot, col.edge) pe.LightEmission = 1
		pe.Size = NumberSequence.new(1.6, 0) pe.Lifetime = NumberRange.new(0.25, 0.45) pe.Rate = 60
		pe.Speed = NumberRange.new(1, 3) pe.SpreadAngle = Vector2.new(25, 25)
		pe.Parent = a1
		local l = Instance.new("PointLight") l.Color = col.main l.Brightness = 3 l.Range = 14 l.Shadows = false l.Parent = a0
	end
	R4.leaps[char] = list
	task.delay(T + 0.15, function()
		if R4.leaps[char] == list then R4.leaps[char] = nil end
		for _, o in ipairs(list) do if o.Parent then o:Destroy() end end
	end)
end
H.crash = function(id, char, pos, radius)
	local col = COL.CometGauntlet
	local list = R4.leaps[char]
	if list then
		R4.leaps[char] = nil
		for _, o in ipairs(list) do if o.Parent then o:Destroy() end end
	end
	if isMe(char) then
		local hum = char:FindFirstChildOfClass("Humanoid")
		local d = Defs.Items[id]
		if hum and d and d.anims and d.anims.slam then
			pcall(function() Anims.stop(hum, d.anims.swing[1], 0.02) end)
			Anims.play(hum, d.anims.slam, 0.02, 1)
		end
	end
	local g = pos + Vector3.new(0, 0.25, 0)
	FX.pop(g, col.hot, 10, 0.18)
	FX.ring(g, col.hot, 1.5, radius + 3, 0.34, nil, 0.7)
	task.delay(0.05, function() FX.ring(g + Vector3.new(0, 0.1, 0), col.edge, 1, radius + 1, 0.42, nil, 0.4) end)
	task.delay(0.1, function() FX.ring(g + Vector3.new(0, 0.2, 0), WHITE, 1, radius * 0.6, 0.3, nil, 0.25) end)
	FX.burst(g, { color = col.hot, color2 = col.main, n = 30, speed = 48, life = 0.45, size = 1.1, spread = 75, tex = "streak",
		cf = CFrame.new(g) * CFrame.Angles(math.rad(90), 0, 0), orient = Enum.ParticleOrientation.VelocityParallel })
	FX.burst(g, { color = Color3.fromRGB(255, 220, 190), n = 14, speed = 14, life = 0.7, size = 2.4, spread = 85, tex = "smoke",
		cf = CFrame.new(g) * CFrame.Angles(math.rad(90), 0, 0) })
	FX.light(g, col.main, 10, radius * 3, 0.35)
	FX.sound("Boom", g, 0.9, 1.1, 3)
	FX.sound("LabPow", g, 0.8, 0.8)
	FX.word(g + Vector3.new(0, 2, 0), "CRASH!", col.main, true)
	local me = rootOf(api.myChar())
	if me then
		local dd = (me.Position - g).Magnitude
		if isMe(char) then FX.shake(2.0, 0.3) elseif dd < 40 then FX.shake(math.clamp(2.6 - dd / 16, 0.6, 2.4), 0.3) end
	end
end

-- SPRING GLOVE: the glove flies out on its stretching spring and snaps back; the one in the hand hides meanwhile
local GLOVE_KEYS = { "_glove_", "_cuff_", "_seam_", "_star_", "_spring_" }
local function isGlovePart(p)
	for _, k in ipairs(GLOVE_KEYS) do if string.find(p.Name, k, 1, true) then return true end end
	return false
end
local function showHeldGlove(tool, on)
	if not tool then return end
	for _, p in ipairs(tool:GetDescendants()) do
		if p:IsA("BasePart") and isGlovePart(p) then p.LocalTransparencyModifier = on and 0 or 1 end
	end
end
R4.showHeldGlove = showHeldGlove
local function easeOutBack(k) local c1 = 1.9 local c3 = c1 + 1 return 1 + c3 * (k - 1) ^ 3 + c1 * (k - 1) ^ 2 end
H.punch = function(id, char, from, dir, reach, outT, holdT, backT, wall, committed, token)
	local tool = api.toolOf(char)
	local col = COL.SpringGlove
	local A = assets()
	local tpl = A and A:FindFirstChild("SpringGloveHead")
	local m = Instance.new("Model")
	m.Name = "LabGlove"
	local parts = {}
	local spring = nil
	if tpl then
		local pivot = tpl:FindFirstChild("Pivot")
		for _, p in ipairs(tpl:GetChildren()) do
			if p:IsA("BasePart") and p ~= pivot then
				local q = p:Clone()
				q.Anchored = true q.CanCollide = false q.CanQuery = false q.CanTouch = false
				for _, ch in ipairs(q:GetChildren()) do if not ch:IsA("SpecialMesh") then ch:Destroy() end end
				q.Parent = m
				if string.find(p.Name, "_spring_", 1, true) then spring = { part = q, rel = pivot.CFrame:Inverse() * p.CFrame, size = p.Size }
				else table.insert(parts, { part = q, rel = pivot.CFrame:Inverse() * p.CFrame }) end
			end
		end
	end
	if #parts == 0 then -- (no template: a plain red ball stands in)
		local q = FX.part({ Shape = Enum.PartType.Ball, Size = Vector3.new(1.2, 1.2, 1.2), Color = col.main, Transparency = 0, Parent = m })
		q.Material = Enum.Material.SmoothPlastic
		table.insert(parts, { part = q, rel = CFrame.new() })
	end
	local glow = FX.part({ Shape = Enum.PartType.Ball, Size = Vector3.new(1.6, 1.6, 1.6), Color = col.hot, Transparency = 0.7, Parent = m })
	table.insert(parts, { part = glow, rel = CFrame.new(0, 0, -0.5) })
	m.Parent = FX.folder()
	showHeldGlove(tool, false)
	FX.sound("Boing", from, 0.8, 1.15)
	R4.gloves[m] = { m = m, parts = parts, spring = spring, char = char, tool = tool, from = from, dir = dir.Unit, reach = reach,
		committed = committed, token = token, t0 = now(), outT = outT, holdT = holdT, backT = backT, wall = wall, bonked = false }
	Debris:AddItem(m, outT + holdT + backT + 1)
end
function R4.placeGlove(g, t)
	local k
	if t < g.outT then k = easeOutBack(t / g.outT)
	elseif t < g.outT + g.holdT then k = 1
	else k = 1 - math.clamp((t - g.outT - g.holdT) / g.backT, 0, 1) ^ 2 end
	k = math.max(0, k)
	local muzzle = g.from
	local h = g.tool and handleOf(g.tool)
	if not g.committed and h and g.tool.Parent then
		for _, p in ipairs(g.tool:GetChildren()) do
			if p:IsA("BasePart") and string.find(p.Name, "_muzzle_", 1, true) then muzzle = p.Position break end
		end
	end
	local tip = muzzle + g.dir * (g.reach * k)
	local cf = CFrame.lookAt(tip, tip + g.dir)
	for _, q in ipairs(g.parts) do q.part.CFrame = cf * q.rel end
	if g.spring then
		local len = math.max(0.3, (tip - muzzle).Magnitude)
		local mid = muzzle + (tip - muzzle) / 2
		g.spring.part.Size = Vector3.new(g.spring.size.X, g.spring.size.Y, len)
		g.spring.part.CFrame = CFrame.lookAt(mid, mid + g.dir)
	end
	return tip, k
end

-- OFFLINE CANDIDATE: bounded local built-in compression cue, max 12 reusable slots / 36 Parts.
local gloveCues = {}
local function cueClear(s)
	s.char=nil s.token=nil s.tool=nil
	if s.parts then for _,p in ipairs(s.parts) do if p.Parent then p.Transparency=1 end end end
end
local function cueParts(s)
	if s.parts and s.parts[1].Parent then return end
	if s.parts then for _,p in ipairs(s.parts) do p:Destroy() end end
	s.parts={}
	for i=1,3 do
		local p=Instance.new("Part") p.Name="GloveCompression" p.Anchored=true p.CanCollide=false p.CanTouch=false p.CanQuery=false
		p.Material=Enum.Material.SmoothPlastic p.Color=COL.SpringGlove.hot p.Transparency=1 p.Size=Vector3.new(0.65,0.65,0.12)
		p.Parent=FX.folder() table.insert(s.parts,p)
	end
end
H.gloveWind=function(id,char,dir,duration,token,tool)
	if id~="SpringGlove" or not rootOf(char) or typeof(dir)~="Vector3" or dir.Magnitude<0.5 then return end
	if gloveCommitted[char] and gloveCommitted[char].token>=token then return end
	gloveCommitted[char]={token=token,t0=now(),tool=tool}
	if player:GetAttribute("DisableVisualEffects")==true then return end
	local cam=Workspace.CurrentCamera if cam and (cam.CFrame.Position-rootOf(char).Position).Magnitude>120 then return end
	local slot
	for _,s in ipairs(gloveCues) do if s.char==char then slot=s break elseif not s.char and not slot then slot=s end end
	if not slot and #gloveCues<12 then slot={} table.insert(gloveCues,slot) end
	if not slot then return end -- hard cap: never evict another user's active warning
	cueClear(slot) cueParts(slot)
	slot.char=char slot.dir=dir.Unit slot.t0=now() slot.duration=duration slot.token=token slot.tool=tool
end
H.gloveWindEnd=function(id,char,token,cancelled)
	if gloveCommitted[char] and gloveCommitted[char].token==token then gloveCommitted[char]=nil end
	for _,s in ipairs(gloveCues) do if s.char==char and s.token==token then cueClear(s) end end
	if cancelled then for m,g in pairs(R4.gloves) do if g.token==token and g.char==char then
		R4.gloves[m]=nil if m.Parent then m:Destroy() end showHeldGlove(g.tool,true)
	end end end
end
local function stepGloveCues(t)
	for ch,p in pairs(gloveCommitted) do local hum=ch:FindFirstChildOfClass("Humanoid") if not ch.Parent or not rootOf(ch) or not hum or hum.Health<=0 or not p.tool or p.tool.Parent~=ch then gloveCommitted[ch]=nil end end
	for _,s in ipairs(gloveCues) do if s.char then
		local root=rootOf(s.char) local hum=s.char:FindFirstChildOfClass("Humanoid")
		if not root or not hum or hum.Health<=0 or not s.tool or s.tool.Parent~=s.char
			or player:GetAttribute("DisableVisualEffects")==true then cueClear(s)
		else
			local k=math.clamp((t-s.t0)/math.max(s.duration,0.01),0,1)
			local base=root.Position+Vector3.new(0,0.6,0)+flat(s.dir).Unit*1.4
			local count=lowFx() and 1 or 3
			for i,p in ipairs(s.parts) do
				p.Transparency=i<=count and 0.2 or 1
				local spacing=calm() and 0.3 or (0.8-0.55*k)
				local pos=base+s.dir*(0.3+(i-1)*spacing)
				p.CFrame=CFrame.lookAt(pos,pos+s.dir)
			end
		end
	end end
end
R4.gloveCues=gloveCues

-- the R4 items' own impact words / sounds on top of LabItemsClient's shared hit (flash, pop, light, sparks)
local baseHit = H.hit
H.hit = function(id, model, pos, ownerId, power, tag)
	baseHit(id, model, pos, ownerId, power, tag)
	if id ~= "BubbleWand" and id ~= "CometGauntlet" and id ~= "SpringGlove" then return end
	local root = rootOf(model)
	local p = root and root.Position or pos
	local col = COL[id]
	if id == "BubbleWand" then
		FX.word(root or p, "POP!", col.main, true)
	elseif id == "CometGauntlet" then
		FX.sound("LabPow", p, 0.8, 0.9)
	elseif id == "SpringGlove" then
		FX.sound("Punch", p, 1, 1)
		FX.word(root or p, tag == "punch" and "KAPOW!" or "POW!", col.main, tag == "punch")
		FX.ring(p, col.edge, 1, 4.5, 0.2, CFrame.new(p) * CFrame.Angles(math.rad(90), 0, 0), 0.3)
	end
end
R4.baseHit = baseHit

-- moving things: bubbles (wobble + travel), traps (follow the victim), gloves (out, hold, back)
RunService.Heartbeat:Connect(function(dt)
	dt = math.min(dt, 0.1)
	local t = now()
	stepGloveCues(t)
	for token, b in pairs(R4.bubbles) do
		if not b.m.Parent then R4.bubbles[token] = nil
		else
			local grow = math.clamp((t - b.born) / math.max(0.05, b.t0 - b.born + 0.05), 0, 1)
			if t >= b.t0 then
				b.pos = b.pos + b.dir * b.speed * dt
				b.travelled += b.speed * dt
			end
			local bob = calm() and 0 or 0.25 * math.sin((t - b.born) * 6)
			placeBall(b.m, b.pos + Vector3.new(0, bob, 0), 0.6 + 2.6 * grow, t - b.born)
			if b.travelled > b.range + 4 then R4.bubbles[token] = nil b.m:Destroy() end
		end
	end
	for model, tr in pairs(R4.traps) do
		if not tr.m.Parent or not tr.root.Parent then
			R4.traps[model] = nil
			if tr.m.Parent then tr.m:Destroy() end
		else
			placeBall(tr.m, tr.root.Position + Vector3.new(0, 0.2, 0), 7, t - tr.t0)
		end
	end
	for m, g in pairs(R4.gloves) do
		local age = t - g.t0
		if not m.Parent or age >= g.outT + g.holdT + g.backT or (g.committed and (not g.char.Parent or not g.tool or g.tool.Parent ~= g.char or not rootOf(g.char))) then
			R4.gloves[m] = nil
			if m.Parent then m:Destroy() end
			showHeldGlove(g.tool, true)
		else
			local tip = R4.placeGlove(g, age)
			if g.wall and not g.bonked and age >= g.outT then
				g.bonked = true
				FX.burst(tip, { color = COL.SpringGlove.hot, n = 8, speed = 16, life = 0.25, size = 0.5, tex = "star" })
				FX.sound("LabClang", tip, 0.5, 1.4)
			end
		end
	end
end)

return nil
````

## s0471-part-1

Path: `StarterPlayer/StarterPlayerScripts/LobbyArenaScreenClient.client.lua`

Class: LocalScript. Source line 1; part 1 of 1. Full script SHA-256: `7084fa37ce807d64004e4e28c14cc03eed1315b294e565b21440070ea6e4f115`.

````lua
-- LobbyArenaScreenClient (Tab overnight lane, Nov 7 2026, SOP Test): draws the ARENA LIVE screen (Workspace.LobbyArenaScreen,
-- built by ServerScriptService.LobbyArenaScreen) and adds its two prompts for this player.
-- The face is the Shop's look on a dark screen: white FredokaOne with thick ink outlines, white cards with 3-stop gradients,
-- ink outlines and hard drops (ReplicatedStorage.SopUI primitives). What it shows comes ONLY from what the game already sends
-- every client: RoundUIEvent (Intermission / Countdown / RoundStart / TimerUpdate / AliveCount / KillFeed / WaterDeath / Winner /
-- WaterLevel / SuddenDeath / ResetToLobby) and ReplicatedStorage.SpectateFocusEvent's "Alive" attribute (who is still standing).
-- Prompts: "Watch Live" = this player's own Spectate panel (PlayerGui.SpectateGUI, same as the HUD Spectate button; only while a
-- round is live and you are not in it), "How to Play" = PlayerGui.HowToPlayGUI. Nothing is sent to the server. Says "blessing".
-- ROLLBACK: delete this script (the screen stays dark) and ServerScriptService.LobbyArenaScreen (no screen).
local Players = game:GetService("Players")
local RS = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")

local player = Players.LocalPlayer
local pg = player:WaitForChild("PlayerGui")
local K = require(RS:WaitForChild("SopUI"))
local frame, corner, stroke, otext, img, new, hex = K.frame, K.corner, K.stroke, K.otext, K.img, K.new, K.hex
local WHITE, INK = Color3.new(1, 1, 1), Color3.fromRGB(21, 19, 31)
local FONT = Enum.Font.FredokaOne

local model = workspace:WaitForChild("LobbyArenaScreen", 60)
if not model then return end
local face = model:WaitForChild("Screen", 20)
local lamp = model:FindFirstChild("LiveLamp")
local anchor = model:WaitForChild("PromptAnchor", 20)
local crestFace = model:FindFirstChild("CrestFace")
if not face then return end

local PPS = 40
local CW, CH = math.floor((face:GetAttribute("SurfaceW") or 24) * PPS), math.floor((face:GetAttribute("SurfaceH") or 13.5) * PPS)
local sg = new("SurfaceGui", { Name = "ArenaLiveFace", Face = Enum.NormalId.Front, SizingMode = Enum.SurfaceGuiSizingMode.PixelsPerStud,
	PixelsPerStud = PPS, LightInfluence = 0, Brightness = 1.4, ZIndexBehavior = Enum.ZIndexBehavior.Sibling, ResetOnSpawn = false,
	MaxDistance = 260, Adornee = face, ClipsDescendants = true }, pg)
local root = frame(sg, { Name = "Root", Size = UDim2.fromScale(1, 1), BackgroundColor3 = hex("1B1F3B") })
new("UIGradient", { Rotation = 90, Color = ColorSequence.new(hex("262B52"), hex("141733")) }, root)

-- ---------- helpers ----------
local function card(parent, x, y, w, h, pal, r, z, name)
	local holder = frame(parent, { Name = name or "Card", Position = UDim2.fromOffset(x, y), Size = UDim2.fromOffset(w, h), ZIndex = z })
	local d = frame(holder, { Name = "Drop", Position = UDim2.fromOffset(0, 6), Size = UDim2.fromScale(1, 1), BackgroundColor3 = hex("0A0A19"),
		BackgroundTransparency = 0.35, ZIndex = z })
	corner(d, r)
	local f = frame(holder, { Name = "Face", Size = UDim2.fromScale(1, 1), BackgroundColor3 = WHITE, ZIndex = z + 1, ClipsDescendants = true })
	corner(f, r)
	stroke(f, 4)
	local g = K.grad(f, pal or "grey")
	K.gloss(f, h, r, z + 1)
	return f, holder, g
end
local function setPal(g, pal) g.Color = K.seq(K.cols3(pal), { 0, 0.55, 1 }) end
local function fitText(l, s, size, maxW)
	local w = K.textW(s, size)
	l.TextSize = w > maxW and math.max(10, math.floor(size * maxW / w)) or size
end
local function label(parent, p)
	local l, set, sh = otext(parent, p)
	return function(txt, col)
		if p.fit then fitText(l, txt, p.size, p.w - 6) if sh then sh.TextSize = l.TextSize end end
		set(txt, col)
	end, l, sh
end

-- ---------- header: ARENA title + state pill ----------
local setTitle = label(root, { name = "Title", text = "ARENA LIVE", x = 26, y = 14, w = 460, h = 70, size = 56, sw = 12, sh = 5, z = 5,
	alignX = Enum.TextXAlignment.Left })
local pillF, pillH, pillG = card(root, CW - 26 - 330, 18, 330, 62, "grey", 31, 5, "StatePill")
local setPill = label(pillF, { name = "PillText", text = "WAITING", x = 0, y = -1, w = 322, h = 56, size = 32, sw = 8, sh = 3, z = 10, fit = true })

-- ---------- body panes ----------
local body = frame(root, { Name = "Body", Position = UDim2.fromOffset(0, 96), Size = UDim2.new(1, 0, 1, -96), ZIndex = 2 })
local livePane = frame(root, { Name = "Live", Size = UDim2.fromScale(1, 1), BackgroundColor3 = hex("15161C"), ZIndex = 30, Visible = false })
local idlePane = frame(body, { Name = "Idle", Size = UDim2.fromScale(1, 1), ZIndex = 2, Visible = true })
local BH = CH - 96

-- LIVE board replacement. Schematic only: no avatar/model asset cloning or gameplay-world changes.
local function mapText(parent, name, text, x, y, w, h, size, color, align)
 return new("TextLabel", {Name=name, Text=text, Position=UDim2.fromOffset(x,y), Size=UDim2.fromOffset(w,h),
  BackgroundTransparency=1, BorderSizePixel=0, Font=FONT, TextSize=size, TextColor3=color or WHITE,
  TextXAlignment=align or Enum.TextXAlignment.Center, TextYAlignment=Enum.TextYAlignment.Center,
  ZIndex=42}, parent)
end
new("UIGradient", {Rotation=90, Color=ColorSequence.new(hex("24252D"),hex("15161C"))},livePane)
frame(livePane,{Name="HeaderRule",Position=UDim2.fromOffset(26,94),Size=UDim2.new(1,-52,0,2),BackgroundColor3=hex("373841"),ZIndex=40})
mapText(livePane,"MapTitle","ARENA",30,14,214,70,54,WHITE,Enum.TextXAlignment.Left)
local liveDot=frame(livePane,{Name="LiveDot",Position=UDim2.fromOffset(253,36),Size=UDim2.fromOffset(18,18),BackgroundColor3=hex("FF5265"),ZIndex=42}) corner(liveDot,9)
mapText(livePane,"LiveWord","LIVE",286,27,100,42,26,hex("FF7C88"),Enum.TextXAlignment.Left)
local mapTimeBox=frame(livePane,{Name="MapTimeBox",Position=UDim2.fromOffset(CW-192,21),Size=UDim2.fromOffset(164,55),BackgroundColor3=hex("30313A"),ZIndex=41}) corner(mapTimeBox,18) stroke(mapTimeBox,1,hex("484954"))
local mapTime=mapText(mapTimeBox,"MapTime","",0,0,164,55,39)
-- Batch 17: latest-eliminations ticker. pushFeed() has collected KillFeed/WaterDeath
-- since Nov 7 but nothing ever displayed it; the LIVE board never said WHO went out.
-- One right-aligned label in the free header space between LIVE and the timer, last 2 outs.
local mapFeed=mapText(livePane,"MapFeed","",400,24,CW-192-400-16,48,20,hex("FFD166"),Enum.TextXAlignment.Right)
local countHolder=frame(livePane,{Name="MapCountHolder",Position=UDim2.fromOffset(38,139),Size=UDim2.fromOffset(204,163),ZIndex=42})
local countScaled=frame(countHolder,{Name="CountScaled",Position=UDim2.fromScale(0.5,0.5),AnchorPoint=Vector2.new(0.5,0.5),Size=UDim2.fromOffset(204/1.54,163/1.54),ZIndex=42})
new("UIScale",{Scale=1.54},countScaled)
local mapCount=mapText(countScaled,"MapRemaining","0",0,0,204/1.54,163/1.54,100)
mapText(livePane,"MapStanding","STANDING",38,284,204,40,27,hex("C9CAD2"))
local mapWater=frame(livePane,{Name="MapWater",Position=UDim2.fromOffset(38,374),Size=UDim2.fromOffset(214,161),BackgroundColor3=hex("23252E"),ZIndex=41}) corner(mapWater,20) stroke(mapWater,1,hex("3C404B"))
-- Two short strokes are a water signal, not an extra instruction panel.
for i,dy in ipairs({0,8})do
 local wave=frame(mapWater,{Name="WaterWave"..i,Position=UDim2.fromOffset(26,36+dy),Size=UDim2.fromOffset(40,3),BackgroundColor3=hex("70CBF1"),Rotation=-5,ZIndex=42}) corner(wave,2)
end
local mapWaterWord=mapText(mapWater,"MapWaterWord","CALM",80,19,122,42,25,hex("ADE4FA"),Enum.TextXAlignment.Left)
local mapTrack=frame(mapWater,{Name="MapWaterTrack",Position=UDim2.fromOffset(24,84),Size=UDim2.fromOffset(166,20),BackgroundColor3=hex("141A25"),ZIndex=42}) corner(mapTrack,10)
local mapFill=frame(mapTrack,{Name="MapWaterFill",Size=UDim2.fromScale(0,1),BackgroundColor3=hex("70CBF1"),ZIndex=43}) corner(mapFill,10)
local mapPercent=mapText(mapWater,"MapPercent","0%",24,114,166,36,23,hex("A8B4C6"))
local MW,MH=CW-330,CH-180
local mapView=new("ViewportFrame",{Name="ArenaDiagram",Position=UDim2.fromOffset(310,116),Size=UDim2.fromOffset(MW,MH),
 BackgroundTransparency=1,BorderSizePixel=0,Ambient=Color3.new(0.58,0.58,0.58),LightColor=Color3.new(1,1,1),LightDirection=Vector3.new(-1,-1,-1),ZIndex=41},livePane)
local mapWorld=new("WorldModel",{Name="DiagramWorld"},mapView)
local mapCamera=new("Camera",{Name="DiagramCamera"},mapView)
mapView.CurrentCamera=mapCamera
local mapOverlay=frame(livePane,{Name="DiagramMarkers",Position=mapView.Position,Size=mapView.Size,ClipsDescendants=true,ZIndex=43})
local legendDot=frame(livePane,{Name="FighterLegendDot",Position=UDim2.fromOffset(CW/2+83,CH-50),Size=UDim2.fromOffset(14,14),BackgroundColor3=WHITE,ZIndex=42}) corner(legendDot,7)
mapText(livePane,"FighterLegend","FIGHTERS",CW/2+110,CH-65,150,44,22,hex("C9CDD7"),Enum.TextXAlignment.Left)
local function diagramPart(name,size,color)
 return new("Part",{Name=name,Size=size,Color=color,Material=Enum.Material.SmoothPlastic,Anchored=true,
 CanCollide=false,CanTouch=false,CanQuery=false,CastShadow=false,TopSurface=Enum.SurfaceType.Smooth,BottomSurface=Enum.SurfaceType.Smooth},mapWorld)
end
local mapGround=diagramPart("DiagramWater",Vector3.new(0.6,440,440),hex("1B2B36"))
mapGround.Shape=Enum.PartType.Cylinder
mapGround.CFrame=CFrame.new(0,0,0)*CFrame.Angles(0,0,math.rad(90))
local mapCaps,mapMarkers={},{}
local mapCenterX,mapCenterZ,mapExtent=200,0,220
local function mapCameraFit()
 local yaw=math.rad(28);local distance=mapExtent*24
 local horizontal=distance*math.sqrt(1-0.586^2)
 mapCamera.FieldOfView=math.deg(2*math.atan((mapExtent*2.22*MH/MW)/(2*distance)))
 local position=Vector3.new(math.sin(yaw)*horizontal,distance*0.586,math.cos(yaw)*horizontal)
 local back=(position-Vector3.new(0,8,0)).Unit
 local right=Vector3.yAxis:Cross(back).Unit
 local up=back:Cross(right).Unit
 mapCamera.CFrame=CFrame.fromMatrix(position,right,up,back)
end
mapCameraFit()
local function markerAt(index)
 local m=mapMarkers[index]
 if m then return m end
 m=frame(mapOverlay,{Name="Fighter"..index,AnchorPoint=Vector2.new(0.5,1),Size=UDim2.fromOffset(20,29),ZIndex=44,Visible=false})
 local stem=frame(m,{Name="Stem",Position=UDim2.fromOffset(8,16),Size=UDim2.fromOffset(4,10),BackgroundColor3=WHITE,ZIndex=44}) corner(stem,2)
 local head=frame(m,{Name="Head",Position=UDim2.fromOffset(1,0),Size=UDim2.fromOffset(18,18),BackgroundColor3=WHITE,ZIndex=45}) corner(head,9) stroke(head,2,hex("1C2230"))
 local dot=frame(head,{Name="Dot",Position=UDim2.fromOffset(6,6),Size=UDim2.fromOffset(6,6),BackgroundColor3=hex("596574"),ZIndex=46}) corner(dot,3)
 mapMarkers[index]=m
 return m
end
local function finiteMapNumber(n)return type(n)=="number"and n==n and n>-math.huge and n<math.huge end
local function readMapFighters()
 local ev=RS:FindFirstChild("SpectateFocusEvent")
 local raw=ev and ev:GetAttribute("Alive")or""
 local list,seen={},{}
 if type(raw)~="string"then return list end
 for line in raw:gmatch("[^\n]+")do
  local key,name,coords=line:match("^([^\t]+)\t([^\t]*)\t([^\t]+)$")
  if key and #key<=80 and not seen[key]then
   local valid=key:match("^P%d+$")~=nil or(key:sub(1,1)=="B"and#key>1)
   local xs,ys,zs=coords:match("^(%-?%d+),(%-?%d+),(%-?%d+)$")
   local x,y,z=tonumber(xs),tonumber(ys),tonumber(zs)
   if valid and finiteMapNumber(x)and finiteMapNumber(y)and finiteMapNumber(z)then
    seen[key]=true
    if #list<12 then table.insert(list,{key=key,name=name,x=x,y=y,z=z})end
   end
  end
 end
 return list
end
local function drawArenaDiagram(list)
 local arena=workspace:FindFirstChild("Arena")
 local middle=arena and arena:FindFirstChild("MiddlePillar")
 local middleTop=middle and middle:FindFirstChild("capital_geom",true)
 if middleTop and middleTop:IsA("BasePart")then mapCenterX,mapCenterZ=middleTop.CFrame.Position.X,middleTop.CFrame.Position.Z end
 local seen={};local needExtent=220
 if arena then
  for _,model in ipairs(arena:GetChildren())do
   local index=tonumber(model.Name:match("^Outer(%d+)$"))
   if model.Name=="MiddlePillar"or(index and index>=1 and index<=12 and index%1==0)then
    local top=model:FindFirstChild("capital_geom",true)
    if top and top:IsA("BasePart")then
     local cap=mapCaps[model.Name]
     if not cap then cap=diagramPart("Pillar_"..model.Name,Vector3.new(49,14,49),top.Color)mapCaps[model.Name]=cap end
     local dx,dz=top.CFrame.Position.X-mapCenterX,top.CFrame.Position.Z-mapCenterZ
     local h=model.Name=="MiddlePillar"and 26 or 13
     cap.Size=Vector3.new(top.Size.X,14,top.Size.Z)
     cap.CFrame=CFrame.new(dx,h,dz)
     cap.Color=top.Color
     cap.Transparency=model:GetAttribute("SOPCollapsed")==true and 1 or top.Transparency
     seen[model.Name]=true
     needExtent=math.max(needExtent,math.sqrt(dx*dx+dz*dz)+math.max(top.Size.X,top.Size.Z)/2+24)
    end
   end
  end
 end
 for name,cap in pairs(mapCaps)do if not seen[name]then cap.Transparency=1 end end
 -- Never zoom in as pillars close. No prediction or new server cadence is introduced.
 if needExtent>mapExtent then mapExtent=needExtent end
 mapCameraFit()
 mapGround.Size=Vector3.new(0.6,mapExtent*2,mapExtent*2)
 local aspect=MW/MH;local tangent=math.tan(math.rad(mapCamera.FieldOfView)/2)
 for i,e in ipairs(list)do
  local marker=markerAt(i)
  local dx,dz=e.x-mapCenterX,e.z-mapCenterZ
  local y=dx*dx+dz*dz<25*25 and 44 or 31
  local p=mapCamera.CFrame:PointToObjectSpace(Vector3.new(dx,y,dz))
  local depth=-p.Z
  if depth>0 then
   local x=0.5+p.X/(2*depth*tangent*aspect)
   local yy=0.5-p.Y/(2*depth*tangent)
   marker.Position=UDim2.fromScale(x,yy)
   marker.Visible=x>=0 and x<=1 and yy>=0 and yy<=1
  else marker.Visible=false end
 end
 for i=#list+1,#mapMarkers do mapMarkers[i].Visible=false end
end

-- IDLE (waiting / next round / winner): a big hero line + a sub line + the last winner card
local heroF, _, heroG = card(idlePane, 26, 4, CW - 52, 210, "blue", 26, 3, "HeroCard")
local setHero = label(heroF, { name = "Hero", text = "WAITING FOR PLAYERS", x = 0, y = 18, w = CW - 60, h = 100, size = 84, sw = 16, sh = 6, z = 10, fit = true })
local setSub = label(heroF, { name = "Sub", text = "", x = 20, y = 124, w = CW - 100, h = 70, size = 32, sw = 8, sh = 3, z = 10, fit = true })
local winF = card(idlePane, 26, 232, CW - 52, BH - 232 - 18, "gold", 22, 3, "LastWinner")
local winShot = img(winF, "", { Name = "WinShot", Position = UDim2.fromOffset(14, 12), Size = UDim2.fromOffset(BH - 232 - 50, BH - 232 - 50), ZIndex = 11 })
corner(winShot, 60)
local winRing = frame(winF, { Name = "WinRing", Position = winShot.Position, Size = winShot.Size, ZIndex = 12 })
corner(winRing, 60) stroke(winRing, 4)
local setWinTop = label(winF, { name = "WinTop", text = "LAST WINNER", x = BH - 232 - 20, y = 10, w = 600, h = 40, size = 30, sw = 8, sh = 3, z = 10,
	alignX = Enum.TextXAlignment.Left })
local setWinName = label(winF, { name = "WinName", text = "No winner yet", x = BH - 232 - 20, y = 48, w = CW - 52 - (BH - 232) - 30, h = 60, size = 52, sw = 12, sh = 4,
	z = 10, alignX = Enum.TextXAlignment.Left, fit = true })

-- ---------- state ----------
local state = "waiting" -- waiting | countdown | live | winner
local lastWinner, lastWinnerShot = nil, ""
local roundOutcome = "ROUND OVER"
local feed = {}
local aliveCount, aliveMax = 0, 0
local timerSecs, waterPct, sudden = nil, 0, false

local function headshot(userId) return "rbxthumb://type=AvatarHeadShot&id=" .. tostring(userId) .. "&w=150&h=150" end
local CHIP_PALS = { "sky", "pink", "green", "orange", "purple", "teal", "codes", "gold" }
local function nameHash(s) local h = 0 for i = 1, #s do h = (h * 31 + string.byte(s, i)) % 997 end return h end

local function mmss(s) s = math.max(0, math.floor(s)) return string.format("%d:%02d", math.floor(s / 60), s % 60) end
local lampTween
local function setLamp(on)
	if not lamp then return end
	if lampTween then lampTween:Cancel() lampTween = nil end
	if on then
		lamp.Material = Enum.Material.Neon
		lamp.Color = hex("FF3B4E")
		lampTween = TweenService:Create(lamp, TweenInfo.new(0.7, Enum.EasingStyle.Sine, Enum.EasingDirection.InOut, -1, true), { Color = hex("9C1C2C") })
		lampTween:Play()
	else
		lamp.Material = Enum.Material.SmoothPlastic
		lamp.Color = hex("5A2430")
	end
end

local function redraw()
	local live = state == "live"
	livePane.Visible = live
	idlePane.Visible = not live
	setLamp(live)
	if live then
		setPill("LIVE  " .. (timerSecs and mmss(timerSecs) or ""))
		setPal(pillG, "red")
		local list = readMapFighters()
		if #list > 0 then aliveCount = #list end
		mapCount.Text = tostring(aliveCount)
		mapTime.Text = timerSecs and mmss(timerSecs) or "LIVE"
		local w = math.clamp(waterPct or 0, 0, 100)
		mapWaterWord.Text = w > 0 and "RISING" or (sudden and "COMING" or "CALM")
		mapFill.Size = UDim2.fromScale(w / 100, 1)
		mapFill.Visible = w > 0
		mapPercent.Text = tostring(math.floor(w)) .. "%"
		local f1, f2 = feed[#feed] or "", feed[#feed - 1] or ""
		mapFeed.Text = f2 ~= "" and (f2 .. "\n" .. f1) or f1
		drawArenaDiagram(list)
	else
		if state == "countdown" then
			setPill(timerSecs and ("NEXT ROUND " .. timerSecs) or "GET READY")
			setPal(pillG, "green")
			setPal(heroG, "green")
			setHero(timerSecs and ("NEXT ROUND IN " .. timerSecs) or "GET READY!")
			setSub("Stay in the lobby: you'll be dropped onto a pillar. Knock others off, last one standing wins!")
		elseif state == "winner" then
			setPill("ROUND OVER")
			setPal(pillG, "gold")
			setPal(heroG, "gold")
			setHero(roundOutcome)
			setSub("Next round starts soon. Spin the Daily Wheel or check the Champions while you wait!")
		else
			setPill("WAITING")
			setPal(pillG, "grey")
			setPal(heroG, "blue")
			setHero("WAITING FOR PLAYERS")
			setSub("A round starts as soon as enough players are ready. Hold the prompt below to learn how to play!")
		end
		setWinName(lastWinner or "No winner yet")
		winShot.Image = lastWinnerShot or ""
		winShot.BackgroundTransparency = (lastWinnerShot ~= nil and lastWinnerShot ~= "") and 1 or 0
		winShot.BackgroundColor3 = hex("2A2747")
	end
end

local function pushFeed(s)
	s = string.gsub(tostring(s or ""), "%s+$", "")
	if s == "" then return end
	table.insert(feed, s)
	while #feed > 6 do table.remove(feed, 1) end
end

local roundEvent = RS:WaitForChild("RoundUIEvent", 30)
if roundEvent then
	roundEvent.OnClientEvent:Connect(function(kind, msg)
		if kind == "Intermission" then
			state = "waiting"
			if type(msg) == "string" and string.find(msg, "Get ready", 1, true) then state = "countdown" end
			timerSecs = nil
		elseif kind == "Countdown" then
			local n = type(msg) == "string" and tonumber(string.match(msg, "Starting in (%d+)")) or nil
			if n then state = "countdown" timerSecs = n end
			-- Batch 75: after the last "Starting in N..." the server fires
			-- "Round will start..." (RoundSystem_7 L429, 1 s) and then, while it
			-- waits for a roll cutscene, "Waiting for a cutscene..." every second
			-- (RoundSystem_7 L450, up to 20 s). Neither carries a number, so the
			-- hero/pill kept showing the stale "NEXT ROUND IN 1" for the whole
			-- hold. Clear the number; redraw() falls back to the existing
			-- "GET READY!" line. No new text, no new behaviour.
			if type(msg) == "string" and (string.find(msg, "Waiting for a cutscene", 1, true)
				or string.find(msg, "Round will start", 1, true)) then
				state = "countdown" timerSecs = nil
			end
		elseif kind == "RoundStart" or kind == "RoundBanner" then
			state = "live" feed = {} aliveMax = 0 sudden = false waterPct = 0 timerSecs = nil
		elseif kind == "TimerUpdate" then
			if state ~= "live" then state = "live" end
			timerSecs = tonumber(msg)
		elseif kind == "AliveCount" then
			aliveCount = tonumber(string.match(tostring(msg), "^(%d+)")) or aliveCount
			if state ~= "winner" then state = "live" end
		elseif kind == "KillFeed" or kind == "WaterDeath" then
			pushFeed(string.gsub(tostring(msg), " was eliminated! .*$", " is out!"))
		elseif kind == "WaterLevel" then
			waterPct = tonumber(msg) or waterPct
		elseif kind == "SuddenDeath" then
			sudden = true
		elseif kind == "Winner" then
			state = "winner"
			timerSecs = nil
			local name = type(msg) == "string" and string.match(msg, "^(.-) won the round!$") or nil
			-- The last-winner card is history; the headline describes this round, including draws.
			roundOutcome = name and (name .. " WON!") or "ROUND OVER"
			if not name and type(msg) == "string" and string.find(string.lower(msg), "draw", 1, true) then
				roundOutcome = "DRAW! NO WINNER"
			elseif msg == "Round ended early" then
				roundOutcome = "ROUND ENDED EARLY"
			end
			if name then
				lastWinner = name
				lastWinnerShot = ""
				for _, p in ipairs(Players:GetPlayers()) do
					if p.Name == name or p.DisplayName == name then lastWinnerShot = headshot(p.UserId) break end
				end
			end
		elseif kind == "ResetToLobby" then
			if state == "live" then state = "waiting" end
		else
			return
		end
		redraw()
	end)
end
-- v749: the server's own water % (Workspace SOPWaterPct) is the truth; the event alone missed sudden death
workspace:GetAttributeChangedSignal("SOPWaterPct"):Connect(function()
	local v = tonumber(workspace:GetAttribute("SOPWaterPct"))
	if v and state == "live" and v ~= waterPct then waterPct = v redraw() end
end)
do
	local ev = RS:WaitForChild("SpectateFocusEvent", 30)
	if ev then ev:GetAttributeChangedSignal("Alive"):Connect(function() if state == "live" then redraw() end end) end
end
-- a player who joins mid-round: the server is already sending TimerUpdate every second, so the screen goes LIVE within 1 s.

-- ---------- crest text ----------
if crestFace then
	local cg = new("SurfaceGui", { Name = "CrestText", Face = Enum.NormalId.Front, SizingMode = Enum.SurfaceGuiSizingMode.PixelsPerStud,
		PixelsPerStud = 50, LightInfluence = 0, ResetOnSpawn = false, Adornee = crestFace, MaxDistance = 220 }, pg)
	otext(cg, { name = "Crest", text = "ARENA", x = 0, y = 2, w = 220, h = 52, size = 44, sw = 10, sh = 4, z = 2 })
end

-- ---------- prompts (local to this player) ----------
local function makePrompt(name, action, object, key, order)
	local p = Instance.new("ProximityPrompt")
	p.Name = name
	p.ActionText = action
	p.ObjectText = object
	p.HoldDuration = 0.4
	p.MaxActivationDistance = 14
	p.RequiresLineOfSight = false
	p.KeyboardKeyCode = key
	p.UIOffset = Vector2.new(0, order * 72)
	p.Parent = anchor
	return p
end
if anchor then
	local watch = makePrompt("WatchLive", "Watch Live", "Arena Screen", Enum.KeyCode.E, 0)
	local learn = makePrompt("HowToPlay", "How to Play", "Arena Screen", Enum.KeyCode.R, 1)
	learn.GamepadKeyCode = Enum.KeyCode.ButtonL3
	local function refreshPrompts()
		watch.Enabled = state == "live" and player:GetAttribute("InRound") ~= true
		learn.UIOffset = watch.Enabled and Vector2.new(0, -72) or Vector2.zero -- v749: Watch Live on top
	end
	watch.Triggered:Connect(function()
		if player:GetAttribute("InRound") == true then return end
		local sp = pg:FindFirstChild("SpectateGUI")
		if sp then sp.Enabled = true end
	end)
	learn.Triggered:Connect(function()
		local h = pg:FindFirstChild("HowToPlayGUI")
		if h and player:GetAttribute("InRound") ~= true then h.Enabled = true end
	end)
	player:GetAttributeChangedSignal("InRound"):Connect(refreshPrompts)
	if roundEvent then roundEvent.OnClientEvent:Connect(function() task.defer(refreshPrompts) end) end
	refreshPrompts()
end

redraw()
````

## s0472-part-1

Path: `StarterPlayer/StarterPlayerScripts/LobbyChampionsCrownFx.client.lua`

Class: LocalScript. Source line 1; part 1 of 1. Full script SHA-256: `77d40b18044da9825746bf8828d42350375e8e16e205db1d56caab7e1eaf6088`.

````lua
-- LobbyChampionsCrownFx (Tab, Nov 7 2026, SOP Test v753): the owner asked for the Champions crown to "float slowly up and down
-- and shine". Client-side only (smooth, no network): bobs the crown +-0.35 studs on a 3.2 s sine and turns it once every ~14 s
-- around the "Home" pivot the server's LobbyChampions script stores on it. Visual only; touches nothing else.
-- ROLLBACK: delete this script (the crown then just sits still).
local RunService = game:GetService("RunService")
local crown, home
local function find()
	local m = workspace:FindFirstChild("LobbyChampions")
	local c = m and m:FindFirstChild("Crown")
	if c and c:IsA("Model") then return c end
	return nil
end
RunService.RenderStepped:Connect(function()
	if not crown or not crown.Parent then
		crown = find()
		if not crown then return end
	end
	home = crown:GetAttribute("Home")
	if typeof(home) ~= "CFrame" then return end
	local t = os.clock()
	crown:PivotTo(home * CFrame.new(0, 0.35 * math.sin(t * 2 * math.pi / 3.2), 0) * CFrame.Angles(0, (t * 0.45) % (2 * math.pi), 0))
end)
````

## s0473-part-1

Path: `StarterPlayer/StarterPlayerScripts/LobbyExploreBoardClient.client.lua`

Class: LocalScript. Source line 1; part 1 of 1. Full script SHA-256: `2d09561da28eb74cd89232cf7756de2753460cd5ebdc417895a7599ce3044235`.

````lua
-- Quiet Explore board: icon, one label, existing buttons and gates.
-- LobbyExploreBoardClient (Tab overnight lane, Nov 7 2026, SOP Test v750): draws the EXPLORE board's face
-- (Workspace.LobbyExploreBoard, built by ServerScriptService.LobbyExploreBoard) for this player: five tap cards in the Shop's
-- card look (saturated 3-stop gradient, ink outline, gloss, hard drop, white FredokaOne with thick ink outlines) with the game's
-- own panel icons. A tap opens the game's OWN panel exactly the way its HUD button does (nothing else is touched):
--   Shop = PlayerGui.ShopGui.Enabled, Index = IndexGUI.Enabled, Quests = QuestsGUI "ToggleQuests" attribute (its drawer),
--   Daily Rewards = DailyRewardsGUI.Enabled, Battle Pass = BattlePassUI.Enabled.
-- Only from the lobby (not in a round) and within 45 studs of the board. Sends nothing to the server.
-- v751: a red "!" on Daily / Battle Pass / Quests whenever the HUD shows its own "!" for them.
-- ROLLBACK: delete this script (the board stays blank) and ServerScriptService.LobbyExploreBoard (no board).
local Players = game:GetService("Players")
local RS = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")

local player = Players.LocalPlayer
local pg = player:WaitForChild("PlayerGui")
local K = require(RS:WaitForChild("SopUI"))
local frame, corner, new, hex = K.frame, K.corner, K.new, K.hex
local IVORY = hex("F4F7F1")
local ART = K.Art

local model = workspace:WaitForChild("LobbyExploreBoard", 60)
if not model then return end
local face = model:WaitForChild("Face", 20)
local crestFace = model:FindFirstChild("CrestFace")
if not face then return end

local PPS = 50
local CW, CH = math.floor((face:GetAttribute("SurfaceW") or 22) * PPS), math.floor((face:GetAttribute("SurfaceH") or 7.6) * PPS)
local sg = new("SurfaceGui", { Name = "ExploreBoardFace", Face = Enum.NormalId.Front, SizingMode = Enum.SurfaceGuiSizingMode.PixelsPerStud,
	PixelsPerStud = PPS, LightInfluence = 0, Brightness = 1.3, ZIndexBehavior = Enum.ZIndexBehavior.Sibling, ResetOnSpawn = false,
	MaxDistance = 220, Adornee = face, ClipsDescendants = true }, pg)
local root = frame(sg, { Name = "Root", Size = UDim2.fromScale(1, 1), BackgroundColor3 = hex("0D161E") })

-- the HUD's own Shop icon (HudSkin may have swapped it), else the shop icon from SopUI
local function hudShopIcon()
	local hud = pg:FindFirstChild("HUD")
	if hud then
		for _, d in ipairs(hud:GetDescendants()) do
			if d:IsA("LocalScript") and d.Name == "OpenShop" and d.Parent:IsA("ImageButton") and d.Parent.Image ~= "" then return d.Parent.Image end
		end
	end
	return K.Icon.shop
end

local function open(key)
	if key == "quests" then
		local q = pg:FindFirstChild("QuestsGUI")
		if q and q:GetAttribute("QuestsOpen") ~= true then q:SetAttribute("ToggleQuests", os.clock()) end
		return
	end
	local name = ({ shop = "ShopGui", index = "IndexGUI", daily = "DailyRewardsGUI", pass = "BattlePassUI" })[key]
	local gui = name and pg:FindFirstChild(name)
	if gui and not gui.Enabled then gui.Enabled = true end
end

local CARDS = {
	{ key = "shop", title = "SHOP", pal = "gold", icon = function() return hudShopIcon() end },
	{ key = "index", title = "INDEX", pal = "blue", icon = function() return ART.ic_index end },
	{ key = "quests", title = "QUESTS", pal = "green", icon = function() return ART.ic_quests end },
	{ key = "daily", title = "DAILY", pal = "pink", icon = function() return ART.ic_daily end },
	{ key = "pass", title = "BATTLE PASS", pal = "purple", icon = function() return ART.ic_pass end },
}

local PIPS = {}
-- Matte pillar faces. Keep each destination's color as a small identification cue rather than painting five whole buttons bright.
local CARD_COLOR = {
 gold = {"272522","BB8A49","4D3828"}, blue = {"18232E","6E95B6","273C50"},
 green = {"122830","70BCAF","244950"}, pink = {"2B232B","B47B8A","493443"}, purple = {"242335","9B89B7","3B3450"},
}
local function paint(parent,name,x,y,w,h,color,z,angle)
 return frame(parent, {Name=name,Position=UDim2.fromOffset(x,y),Size=UDim2.fromOffset(w,h),
  BorderSizePixel=0,BackgroundColor3=hex(color),Active=false,Selectable=false,ZIndex=z,Rotation=angle or 0})
end
-- Fill a flat chamfer without relying on masking, images, or clipping of rotated children.
-- The two angled squares stay entirely within the face bounding box.
local function shoulder(parent,w,h,cut,mid,cap)
 paint(parent,"PillarBody",0,cut,w,h-cut,mid,4)
 paint(parent,"PillarCrown",cut,0,w-2*cut,cut+1,cap,5)
 local side=2*math.floor(cut*math.sqrt(2)/2)
 paint(parent,"BevelL",cut-side/2,cut-side/2,side,side,cap,4,45)
 paint(parent,"BevelR",w-cut-side/2,cut-side/2,side,side,cap,4,45)
end
local function simpleText(parent,name,txt,x,y,w,h,z)
 return new("TextLabel", {Name = name, Text = txt, Font = Enum.Font.GothamBold, TextColor3 = IVORY,
  TextScaled = true, TextWrapped = false, BackgroundTransparency = 1, Active = false, Selectable = false,
  Position = UDim2.fromOffset(x,y), Size = UDim2.fromOffset(w,h), ZIndex = z}, parent)
end
local M = 18
local cw = math.floor((CW - M * (#CARDS + 1)) / #CARDS)
local chh = CH - M * 2 - 8
local dressed = cw >= 90 and chh >= 140
if dressed then
 -- One continuous brass lintel and aqua rim. Stationary, outside the original tap rects.
 paint(root,"StormLintel",M,4,CW-2*M,7,"C49154",2)
 paint(root,"StormLintelFace",M,11,CW-2*M,4,"6B5037",2)
 paint(root,"TideSill",M,CH-17,CW-2*M,11,"23656D",2)
 paint(root,"TideEdge",M,CH-17,CW-2*M,4,"73C9BB",2)
end
local function near()
	local ch = player.Character
	local hrp = ch and ch:FindFirstChild("HumanoidRootPart")
	return hrp ~= nil and (hrp.Position - face.Position).Magnitude <= 45
end

for i, c in ipairs(CARDS) do
	local x = M + (i - 1) * (cw + M)
	local holder = frame(root, { Name = "Card_" .. c.key, Position = UDim2.fromOffset(x + cw / 2, M + chh / 2), AnchorPoint = Vector2.new(0.5, 0.5),
		Size = UDim2.fromOffset(cw, chh), ZIndex = 3 })
	local sc = new("UIScale", { Scale = 1 }, holder)
 local col = CARD_COLOR[c.pal]
 local f = frame(holder,{Name="Face",Size=UDim2.fromScale(1,1),BackgroundColor3=hex(col[1]),
  BackgroundTransparency=dressed and 1 or 0,ZIndex=4,ClipsDescendants=true})
 if dressed then
  local cut = math.min(26, math.floor(cw*.14), math.floor(chh*.09))
  shoulder(f,cw,chh,cut,col[1],col[3])
  -- The lower edge reads as a single aqua rim across the board; the thumb target doesn't change.
  paint(f,"TideRim",0,chh-10,cw,7,"3D9299",6)
 else
  corner(f,10); corner(holder,10)
 end
 local ring = new("UIStroke", {Thickness = 0, Color = hex(col[2]), Transparency = 0, LineJoinMode = Enum.LineJoinMode.Round}, holder)
 local iz = math.min(cw-32, math.floor(chh*.50))
 local art = new("ImageLabel", {Name="Icon", BackgroundTransparency=1, Image=c.icon(), ScaleType=Enum.ScaleType.Fit,
  Position=UDim2.fromOffset((cw-iz)/2,math.floor(chh*.14)), Size=UDim2.fromOffset(iz,iz), ZIndex=8},f)
 simpleText(f,"Title",c.title,12,math.floor(chh*.69),cw-24,math.floor(chh*.135),10)
	local hitB = K.hit(holder, "Hit", 30)
	local function scaleTo(s, t) TweenService:Create(sc, TweenInfo.new(t or 0.12, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), { Scale = s }):Play() end
	hitB.MouseEnter:Connect(function() scaleTo(1.04) ring.Thickness = 4 end)
	hitB.MouseLeave:Connect(function() scaleTo(1) ring.Thickness = 0 end)
	hitB.MouseButton1Down:Connect(function() scaleTo(0.94, 0.06) end)
	hitB.MouseButton1Up:Connect(function() scaleTo(1) end)
	hitB.Activated:Connect(function()
		if player:GetAttribute("InRound") == true or not near() then return end
		K.sfx("Click", 0.5)
		scaleTo(1.06, 0.08)
		task.delay(0.1, function() scaleTo(1) end)
		open(c.key)
	end)
 -- Keep claim readiness; one small static dot instead of a second outlined symbol and spring.
 if c.key == "daily" or c.key == "pass" or c.key == "quests" then
  local pip = frame(holder, {Name="Pip",AnchorPoint=Vector2.new(.5,.5),Position=UDim2.new(1,-21,0,21),
   Size=UDim2.fromOffset(19,19),BackgroundColor3=hex("FFD18D"),ZIndex=40,Visible=false})
  corner(pip,19)
  PIPS[c.key]=pip
 end
 if c.key=="shop" then task.delay(4, function() if art.Parent then art.Image=hudShopIcon() end end) end

end

-- ---------- v751: mirror the HUD's "!" pips ----------
local function pipIn(holder)
	for _, d in ipairs(holder:GetChildren()) do
		if d.Name == "SkinPip" and d:IsA("GuiObject") then return d.Visible end
	end
	return false
end
-- the HUD grid tile whose IconLabel reads `label` (HudSkin keys its tiles the same way), or a named HUD button
local function hudPipVisible(label, buttonName)
	local hud = pg:FindFirstChild("HUD")
	if not hud then return false end
	if buttonName then
		local b = hud:FindFirstChild(buttonName, true)
		return b ~= nil and pipIn(b)
	end
	local icons = hud:FindFirstChild("Icons")
	if not icons then return false end
	for _, p in ipairs(icons:GetChildren()) do
		if p:IsA("Frame") and p.Name == "IconPanel" then
			local lbl = p:FindFirstChild("IconLabel", true)
			if lbl and lbl:IsA("TextLabel") and string.lower(lbl.Text) == label then return pipIn(p) end
		end
	end
	return false
end
local function questsBadge()
	local q = pg:FindFirstChild("QuestsGUI")
	if not q then return false end
	for _, d in ipairs(q:GetDescendants()) do
		if d.Name == "Badge" and d:IsA("GuiObject") then return d.Visible end
	end
	return false
end
local WANT = {
	daily = function() return hudPipVisible(nil, "DailyRewardsButton") end,
	pass = function() return hudPipVisible("pass") end,
	quests = questsBadge,
}
task.spawn(function()
	while sg.Parent do
		for key, fn in pairs(WANT) do
			local p = PIPS[key]
			local ok, on = pcall(fn)
			on = ok and on == true
			if p then p.Visible = on end
		end
		task.wait(2)
	end
end)

-- crest text
if crestFace then
	local cg = new("SurfaceGui", { Name = "ExploreCrest", Face = Enum.NormalId.Front, SizingMode = Enum.SurfaceGuiSizingMode.PixelsPerStud,
		PixelsPerStud = 50, LightInfluence = 0, ResetOnSpawn = false, Adornee = crestFace, MaxDistance = 220 }, pg)
	local crest = simpleText(cg,"Crest","EXPLORE",4,4,272,45,2)
	crest.TextColor3 = hex("F4CD86")
end
````

## s0474-part-1

Path: `StarterPlayer/StarterPlayerScripts/MeterItemClient.client.lua`

Class: LocalScript. Source line 1; part 1 of 1. Full script SHA-256: `e116ec6daecd07cca115501d411a6b62290d2b19e86f268ab7ac096193d67da5`.

````lua
-- MeterItemClient (StarterPlayer.StarterPlayerScripts LocalScript) — Tab, lane C, Oct 14 2026.
-- Input + the small % bar for meter items (Shield first). HOLD to use, release to stop:
--   PC: hold left mouse (the Tool's Activated/Deactivated) · controller: hold R2 (same) · touch: hold the action HUD's
--   ITEM button (_G.SOPItemInput, wrapped here for meter items only; every other item still goes to ItemClient).
-- The meter pill (GUI-SYSTEM 6.14): 220x34 above the hotbar centre; glyph chip + fill + "72%"; white flash on a blocked hit;
-- red pulse under 20 %; moving stripes + "RECHARGING" while refilling; red + "BROKEN 2.5" countdown when broken.
-- Shows only while a meter item is equipped. The server owns the numbers (Tool attributes MeterValue / MeterState ...).
local Players = game:GetService("Players")
local RS = game:GetService("ReplicatedStorage")
local UIS = game:GetService("UserInputService")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")

local player = Players.LocalPlayer
local pg = player:WaitForChild("PlayerGui")
local Meter = require(RS:WaitForChild("SOPMeterItem"))
local Icons = nil
pcall(function() Icons = require(RS:WaitForChild("SOPIcons", 5)) end)
local DP = nil
pcall(function() DP = require(RS:WaitForChild("DeviceProfile", 5)) end)
local ItemDefs = nil
pcall(function()
	local is = RS:FindFirstChild("ItemSystem")
	local m = is and is:WaitForChild("ItemDefs", 5)
	if m then ItemDefs = require(m) end
end)
local remote = RS:WaitForChild("SOPMeterItemAction", 30)
if not remote then warn("[MeterItemClient] no SOPMeterItemAction remote (is MeterItemServer installed?)") return end

local INK = Color3.fromRGB(21, 19, 31)
local RED = Color3.fromRGB(242, 66, 60)

local function meterTool()
	local char = player.Character
	local tool = char and char:FindFirstChildOfClass("Tool")
	if not tool then return nil end
	local id = tool:GetAttribute("ItemId")
	local cfg = Meter.config(id)
	if not cfg then return nil end
	if ItemDefs and ItemDefs.Items and ItemDefs.Items[id] and ItemDefs.Items[id].kind ~= "meter" then return nil end
	return tool, cfg
end

-- ===== input =====
local holding = nil
local function press(down)
	local tool = meterTool()
	if not tool then return false end
	if down then
		holding = tool
		remote:FireServer(tool, "start")
	elseif holding then
		remote:FireServer(holding, "stop")
		holding = nil
	end
	return true
end
-- touch (action HUD) and the X key: wrap ItemClient's entry point for meter items only
task.spawn(function()
	local t0 = os.clock()
	while _G.SOPItemInput == nil and os.clock() - t0 < 30 do task.wait(0.2) end
	local inner = _G.SOPItemInput
	if type(inner) == "function" and not (type(_G.SOPMeterItemWrapped) == "function" and _G.SOPMeterItemWrapped == inner) then
		local wrapped = function(down)
			if meterTool() or (not down and holding) then press(down) return end
			return inner(down)
		end
		_G.SOPItemInput = wrapped
		_G.SOPMeterItemWrapped = wrapped
		_G.SOPMeterItemInner = inner -- ovnB qa2: LabItemsClient reads this so the two wrappers never wrap each other in a loop
	end
end)
-- ovnB qa2: a direct "is this a meter press?" entry for LabItemsClient's wrapper (true = handled here), whatever the wrap order
_G.SOPMeterItemPress = function(down)
	if meterTool() or (not down and holding) then press(down) return true end
	return false
end

-- ===== GUI: the meter pill =====
for _, g in ipairs(pg:GetChildren()) do if g.Name == "SOPMeterBar" then g:Destroy() end end
local gui = Instance.new("ScreenGui")
gui.Name = "SOPMeterBar"
gui.ResetOnSpawn = false
gui.IgnoreGuiInset = true
gui.DisplayOrder = 215
gui.Enabled = false
gui.Parent = pg

local pill = Instance.new("Frame")
pill.Name = "Pill"
pill.AnchorPoint = Vector2.new(0.5, 1)
pill.Position = UDim2.new(0.5, 0, 1, -118)
pill.Size = UDim2.fromOffset(220, 34)
pill.BackgroundColor3 = Color3.new(0, 0, 0) -- v253: jump-button look (see-through dark, thin white ring)
pill.BackgroundTransparency = 0.5
pill.Parent = gui
local scale = Instance.new("UIScale") scale.Parent = pill
do
	local c = Instance.new("UICorner") c.CornerRadius = UDim.new(0, 14) c.Parent = pill
	local s = Instance.new("UIStroke") s.Thickness = 2 s.Color = Color3.new(1, 1, 1) s.Transparency = 0.3 s.ApplyStrokeMode = Enum.ApplyStrokeMode.Border s.Parent = pill
end
local drop = Instance.new("Frame") -- hard ink drop (3 px), never blur
drop.Name = "Drop"
drop.BackgroundColor3 = INK
drop.BackgroundTransparency = 1 -- v253: no hard drop
drop.Visible = false
drop.Size = UDim2.fromScale(1, 1)
drop.Position = UDim2.fromOffset(0, 3)
drop.ZIndex = 0
drop.Parent = pill
do local c = Instance.new("UICorner") c.CornerRadius = UDim.new(0, 14) c.Parent = drop end
local track = Instance.new("Frame")
track.Name = "Track"
track.BackgroundColor3 = Color3.fromRGB(70, 72, 86)
track.BackgroundTransparency = 0.2
track.Position = UDim2.fromOffset(40, 7)
track.Size = UDim2.new(1, -48, 1, -14)
track.ClipsDescendants = true
track.ZIndex = 2
track.Parent = pill
do local c = Instance.new("UICorner") c.CornerRadius = UDim.new(0, 8) c.Parent = track end
local fill = Instance.new("Frame")
fill.Name = "Fill"
fill.BackgroundColor3 = Color3.fromRGB(59, 163, 255)
fill.Size = UDim2.fromScale(1, 1)
fill.ZIndex = 3
fill.Parent = track
do local c = Instance.new("UICorner") c.CornerRadius = UDim.new(0, 8) c.Parent = fill end
local stripes = Instance.new("UIGradient") -- moving diagonal stripes while recharging
stripes.Name = "Stripes"
stripes.Rotation = 35
stripes.Enabled = false
do
	local kp = {}
	for i = 0, 10 do
		local x = i / 10
		table.insert(kp, NumberSequenceKeypoint.new(x, (i % 2 == 0) and 0 or 0.35))
	end
	stripes.Transparency = NumberSequence.new(kp)
end
stripes.Parent = fill
local flash = Instance.new("Frame")
flash.Name = "Flash"
flash.BackgroundColor3 = Color3.new(1, 1, 1)
flash.BackgroundTransparency = 1
flash.Size = UDim2.fromScale(1, 1)
flash.ZIndex = 4
flash.Parent = track
local label = Instance.new("TextLabel")
label.Name = "Pct"
label.BackgroundTransparency = 1
label.Size = UDim2.fromScale(1, 1)
label.Font = Enum.Font.FredokaOne
label.TextScaled = true
label.TextColor3 = Color3.new(1, 1, 1)
label.ZIndex = 5
label.Parent = track
do local s = Instance.new("UIStroke") s.Thickness = 2 s.Color = INK s.Parent = label end
local chip = Instance.new("ImageLabel")
chip.Name = "Glyph"
chip.BackgroundTransparency = 1
chip.Position = UDim2.fromOffset(4, 1)
chip.Size = UDim2.fromOffset(32, 32)
chip.ScaleType = Enum.ScaleType.Fit
chip.ZIndex = 5
chip.Parent = pill

pcall(function()
	if DP and DP.onChange then DP.onChange(function() scale.Scale = DP.HudScale or 1 end) end
end)

local shown, cfgShown, lastSeq, brokenAt, brokenLeft0 = nil, nil, nil, 0, 0
local function setTool(tool, cfg)
	shown, cfgShown = tool, cfg
	brokenAt = 0 -- v279: a new item starts its own BROKEN countdown (switching broken -> broken kept the old item's timer)
	gui.Enabled = tool ~= nil
	if not tool then return end
	lastSeq = tool:GetAttribute("MeterBlockSeq")
	fill.BackgroundColor3 = cfg.color or fill.BackgroundColor3
	chip.Image = (Icons and Icons.get(cfg.icon)) or ""
	pill.Position = UDim2.new(0.5, 0, 1, -118 - ((DP and DP.Safe and DP.Safe.Bottom) or 0))
	-- slide up 0.1 s
	scale.Scale = (DP and DP.HudScale or 1) * 0.85
	TweenService:Create(scale, TweenInfo.new(0.1, Enum.EasingStyle.Back, Enum.EasingDirection.Out), { Scale = DP and DP.HudScale or 1 }):Play()
end

local function render()
	local tool = shown
	if not tool then return end
	local pct = tool:GetAttribute("MeterValue") or 100
	local st = tool:GetAttribute("MeterState") or "ready"
	if st == "broken" and brokenAt == 0 then brokenAt, brokenLeft0 = os.clock(), tool:GetAttribute("MeterBrokenLeft") or 0 end
	if st ~= "broken" then brokenAt = 0 end
	local left = brokenAt > 0 and (brokenLeft0 - (os.clock() - brokenAt)) or 0
	fill.Size = UDim2.fromScale(math.clamp(pct / 100, 0, 1), 1)
	label.Text = Meter.text(st, pct, left)
	stripes.Enabled = st == "recharging" or st == "waiting"
	if stripes.Enabled then stripes.Offset = Vector2.new((os.clock() * 0.6) % 0.2, 0) end
	local low = pct < 20 and st == "active"
	if st == "broken" then
		fill.BackgroundColor3 = RED
		track.BackgroundColor3 = Color3.fromRGB(120, 40, 46)
	else
		track.BackgroundColor3 = Color3.fromRGB(70, 72, 86)
		fill.BackgroundColor3 = low and ((math.floor(os.clock() * 4) % 2 == 0) and RED or cfgShown.color) or cfgShown.color
	end
	local seq = tool:GetAttribute("MeterBlockSeq")
	if seq ~= lastSeq then
		lastSeq = seq
		flash.BackgroundTransparency = 0.1
		TweenService:Create(flash, TweenInfo.new(0.25), { BackgroundTransparency = 1 }):Play()
	end
end

local function refresh()
	local tool, cfg = meterTool()
	if tool ~= shown then
		if holding and holding ~= tool then remote:FireServer(holding, "stop") holding = nil end
		setTool(tool, cfg)
	end
	render()
end

local bound = setmetatable({}, { __mode = "k" })
local function bindTool(t)
	if bound[t] then return end
	bound[t] = true
	t.Activated:Connect(function() if meterTool() == t then press(true) end end) -- PC hold mouse / controller R2
	t.Deactivated:Connect(function() if holding == t then press(false) end end)
end
-- bug hunt 2 (Nov 10): the old body's two watchers are cut on respawn (they stayed connected to every old body before)
local charConns = {}
local function bindChar(char)
	if not char or bound[char] then return end
	bound[char] = true
	for _, c in ipairs(charConns) do c:Disconnect() end
	charConns = {
		char.ChildAdded:Connect(function(ch) if ch:IsA("Tool") then bindTool(ch) task.defer(refresh) end end),
		char.ChildRemoved:Connect(function(ch) if ch:IsA("Tool") then task.defer(refresh) end end),
	}
	for _, ch in ipairs(char:GetChildren()) do if ch:IsA("Tool") then bindTool(ch) end end
end
player.CharacterAdded:Connect(function(ch) holding = nil bindChar(ch) task.defer(refresh) end)
if player.Character then bindChar(player.Character) end
RunService.RenderStepped:Connect(function() if shown then render() end end)
task.spawn(function() while gui.Parent do task.wait(0.5) refresh() end end)
refresh()
````
