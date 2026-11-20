# v1275 source pack 42

Dated Nov 19, 2026 reference, exported Nov 20. Not the current game. Redacted placeholders must never be deployed. These are excerpts from separate scripts, not one executable file. Use the script index to find every part and its original path. No code has been changed.

## s0453-part-3

Path: `StarterPlayer/StarterPlayerScripts/ItemClient.client.lua`

Class: LocalScript. Source line 6646; part 3 of 4. Full script SHA-256: `622be0e9448cced0d55425b01a6457bea211b061c761b4917fb5ae73f96df8fb`.

````lua
	elseif kind == "dustPile" then
		local char, pile, dur = a[1], a[2], a[3] or 1.6
		if typeof(pile) == "Vector3" then
			task.spawn(function()
				local t0 = os.clock()
				while os.clock() - t0 < dur do
					burst(pile + Vector3.new(0, -1.5 + math.random() * 2, 0), Color3.fromRGB(190, 175, 140), 4, 4, 0.5)
					task.wait(0.08)
				end
			end)
			sound("Splat", pile, 0.6)
		end
	elseif kind == "moshOn" then -- v169 Jukebox: mosh pit
		local m, pos, R, dur = a[1], a[2], a[3] or 14, a[4] or 8
		if typeof(pos) == "Vector3" then
			sound("Drum", pos, 1)
			task.spawn(function()
				local t0 = os.clock()
				local n = 0
				while m and m.Parent and os.clock() - t0 < dur do
					n += 1
					local col = (n % 3 == 0) and Color3.fromRGB(255, 90, 200) or ((n % 3 == 1) and Color3.fromRGB(90, 200, 255) or Color3.fromRGB(255, 230, 90))
					ringFx(pos + Vector3.new(0, 0.3, 0), col, 1, R, 0.45)
					if n % 2 == 0 then sound("Drum", pos, 0.5) end
					task.wait(0.5)
				end
			end)
			local me = player.Character and player.Character:FindFirstChild("HumanoidRootPart")
			if me and (me.Position - pos).Magnitude < R + 4 then flashNote("MOSH PIT! stay away from each other") end
		end
	elseif kind == "moshBump" then
		local A, B, pos = a[1], a[2], a[3]
		if typeof(pos) == "Vector3" then
			sound("Pow", pos, 1.1)
			burst(pos, Color3.fromRGB(255, 120, 220), 14, 14, 0.4)
			burst(pos, Color3.fromRGB(120, 220, 255), 8, 10, 0.3)
		end
	elseif kind == "wellIn" then -- v169 Wishing Well: down the well
		local m, victim, pos, dur = a[1], a[2], a[3], a[4] or 1.5
		if typeof(pos) == "Vector3" then sound("Splat", pos, 1) burst(pos + Vector3.new(0, 1.5, 0), Color3.fromRGB(110, 170, 255), 18, 10, 0.4) end
		if victim then
			for _, q in ipairs(victim:GetDescendants()) do if q:IsA("BasePart") then q.LocalTransparencyModifier = 1 end end
			task.delay(dur, function() if victim.Parent then for _, q in ipairs(victim:GetDescendants()) do if q:IsA("BasePart") then q.LocalTransparencyModifier = 0 end end end end)
		end
		if victim == player.Character then flashNote("DOWN THE WELL! make a wish...") end
	elseif kind == "wellOut" then
		local m, victim, pos = a[1], a[2], a[3]
		if victim then for _, q in ipairs(victim:GetDescendants()) do if q:IsA("BasePart") then q.LocalTransparencyModifier = 0 end end end
		if typeof(pos) == "Vector3" then
			sound("Splat", pos, 1.2) sound("Whoosh", pos, 1)
			for k = 0, 5 do burst(pos + Vector3.new(0, 1 + k * 1.6, 0), Color3.fromRGB(120, 190, 255), 10, 12, 0.5) end
			burst(pos + Vector3.new(0, 3, 0), Color3.fromRGB(255, 215, 60), 10, 14, 0.3)
		end
	elseif kind == "lanternOn" then -- v169 Paper Lantern: lit up
		local char, victim, dur = a[1], a[2], a[3] or 8
		local head = victim and victim:FindFirstChild("Head")
		if head then
			sound("Fire", head, 0.7)
			local tpl = ItemSystem:FindFirstChild("Assets") and ItemSystem.Assets:FindFirstChild("PaperLantern")
			local lan
			if tpl then
				lan = tpl:Clone()
				for _, q in ipairs(lan:GetDescendants()) do
					if q:IsA("BasePart") then
						q.Anchored = false q.CanCollide = false q.CanQuery = false q.CanTouch = false q.Massless = true
						if q.Name == "PaperLantern_Stick" or q.Name == "PaperLantern_Grip" then q.Transparency = 1 end
					end
				end
				pcall(function() lan:ScaleTo(3) end)
				local paper = lan:FindFirstChild("PaperLantern_Paper", true)
				local off = paper and (lan:GetPivot():ToObjectSpace(paper.CFrame).Position) or Vector3.zero
				lan:PivotTo(CFrame.new(head.Position + Vector3.new(0, 2.6, 0) - off))
				for _, q in ipairs(lan:GetDescendants()) do if q:IsA("BasePart") then local w = Instance.new("WeldConstraint") w.Part0 = head w.Part1 = q w.Parent = q end end
				if paper then local pl = Instance.new("PointLight") pl.Color = Color3.fromRGB(255, 140, 80) pl.Brightness = 2 pl.Range = 12 pl.Parent = paper end
				lan.Name = "SOPLantern"
				lan.Parent = victim
				Debris:AddItem(lan, dur)
			end
			local g = Instance.new("BillboardGui") g.Size = UDim2.fromOffset(100, 30) g.StudsOffset = Vector3.new(0, 4.6, 0) g.AlwaysOnTop = true g.MaxDistance = 140
			local tl = Instance.new("TextLabel") tl.Size = UDim2.fromScale(1, 1) tl.BackgroundTransparency = 1 tl.Text = "LIT UP"
			tl.TextColor3 = Color3.fromRGB(255, 120, 70) tl.TextStrokeTransparency = 0 tl.TextScaled = true tl.Font = Enum.Font.GothamBlack tl.Parent = g
			g.Adornee = head g.Parent = head
			Debris:AddItem(g, dur)
		end
		if victim == player.Character then flashNote("LIT UP! every hit on you bursts sparks on your friends") end
	elseif kind == "lanternMiss" then
		local char, pos = a[1], a[2]
		if typeof(pos) == "Vector3" then burst(pos + Vector3.new(0, 2, 0), Color3.fromRGB(255, 120, 70), 8, 5, 0.3) end
	elseif kind == "litBurst" then
		local victim, pos, R = a[1], a[2], a[3] or 7
		if typeof(pos) == "Vector3" then
			sound("Boom", pos, 0.7) sound("Fire", pos, 1)
			ringFx(pos, Color3.fromRGB(255, 140, 60), 1, R, 0.35)
			burst(pos + Vector3.new(0, 1, 0), Color3.fromRGB(255, 200, 80), 26, 20, 0.4)
			burst(pos + Vector3.new(0, 1, 0), Color3.fromRGB(255, 80, 60), 14, 16, 0.35)
		end
	elseif kind == "banjoOn" then -- v169 Banjo: the string
		local char, victim, dur = a[1], a[2], a[3] or 6
		local r = char and char:FindFirstChild("HumanoidRootPart")
		local vr = victim and victim:FindFirstChild("HumanoidRootPart")
		if r and vr then
			sound("Whip", r, 1)
			local str = Instance.new("Part")
			str.Name = "SOPBanjoString"
			str.Anchored = true str.CanCollide = false str.CanQuery = false str.CanTouch = false str.CastShadow = false
			str.Material = Enum.Material.Neon str.Color = Color3.fromRGB(255, 220, 140)
			str.Parent = PFX.folder()
			Debris:AddItem(str, dur + 0.2)
			task.spawn(function()
				local t0 = os.clock()
				while str.Parent and r.Parent and vr.Parent and os.clock() - t0 < dur do
					local p0, p1 = r.Position, vr.Position
					local L = (p1 - p0).Magnitude
					local wob = math.sin(os.clock() * 40) * 0.06
					str.Size = Vector3.new(0.18 + math.abs(wob), 0.18, math.max(0.2, L))
					str.CFrame = CFrame.lookAt((p0 + p1) / 2, p1)
					task.wait()
				end
				if str.Parent then str:Destroy() end
			end)
		end
		if victim == player.Character then flashNote("TWANG! you're strung to them: don't let your friends touch the string") end
	elseif kind == "banjoMiss" then
		local char, pos = a[1], a[2]
		if typeof(pos) == "Vector3" then sound("Whip", pos, 0.5) end
	elseif kind == "twang" then
		local char, victim, pos = a[1], a[2], a[3]
		if typeof(pos) == "Vector3" then sound("Boing", pos, 1.4) sound("Whip", pos, 1) burst(pos, Color3.fromRGB(255, 220, 140), 14, 14, 0.35) end
	elseif kind == "banjoOff" then
		for _, c in ipairs(PFX.folder():GetChildren()) do if c.Name == "SOPBanjoString" then c:Destroy() end end
	elseif kind == "kayakRoll" then -- v169 Kayak Paddle: eskimo roll
		local char, pos, dir, T = a[1], a[2], a[3], a[4] or 0.28
		local r = char and char:FindFirstChild("HumanoidRootPart")
		if r then
			sound("Whoosh", r, 1.2) sound("Splat", r, 0.6)
			task.spawn(function()
				local t0 = os.clock()
				while r.Parent and os.clock() - t0 < T + 0.05 do
					burst(r.Position - Vector3.new(0, 1.5, 0), Color3.fromRGB(120, 190, 255), 5, 6, 0.35)
					task.wait(0.04)
				end
			end)
			if char == player.Character then
				local hum = char:FindFirstChildOfClass("Humanoid")
				if hum then local o = hum.CameraOffset task.delay(T, function() if hum.Parent then hum.CameraOffset = o end end) end
			end
		end
	elseif kind == "kayakSplash" then
		local char, victim, pos = a[1], a[2], a[3]
		if typeof(pos) == "Vector3" then sound("Splat", pos, 1.2) burst(pos, Color3.fromRGB(120, 190, 255), 18, 14, 0.4) end
	elseif kind == "snowballStart" then -- v170 Snow Cone: snowball effect
		local char, pos, look = a[1], a[2], a[3]
		if typeof(pos) == "Vector3" then
			sound("SnowHit", pos, 0.8)
			for _, c in ipairs(PFX.folder():GetChildren()) do if c.Name == "SOPSnowball" and c:GetAttribute("Owner") == (char and char.Name) then c:Destroy() end end
			local b = Instance.new("Part")
			b.Name = "SOPSnowball" b:SetAttribute("Owner", char and char.Name or "")
			b.Shape = Enum.PartType.Ball b.Anchored = true b.CanCollide = false b.CanQuery = false b.CanTouch = false
			b.Material = Enum.Material.Snow b.Color = Color3.fromRGB(245, 250, 255) b.Transparency = 0.15
			b.Size = Vector3.new(3, 3, 3) b.CFrame = CFrame.new(pos + Vector3.new(0, 1.5, 0))
			b.Parent = PFX.folder()
			Debris:AddItem(b, 4)
		end
	elseif kind == "snowballAt" then
		local char, c, r = a[1], a[2], a[3] or 1.5
		if typeof(c) == "Vector3" then
			for _, b in ipairs(PFX.folder():GetChildren()) do
				if b.Name == "SOPSnowball" and b:GetAttribute("Owner") == (char and char.Name) then
					local tw = game:GetService("TweenService"):Create(b, TweenInfo.new(0.13, Enum.EasingStyle.Linear), { CFrame = CFrame.new(c) * CFrame.Angles(os.clock() * 5, 0, 0), Size = Vector3.new(r * 2, r * 2, r * 2) })
					tw:Play()
				end
			end
			burst(c - Vector3.new(0, r * 0.9, 0), Color3.fromRGB(240, 248, 255), 3, 5, 0.3)
		end
	elseif kind == "snowballGot" then
		local char, victim, c = a[1], a[2], a[3]
		if typeof(c) == "Vector3" then sound("SnowHit", c, 1.2) burst(c, Color3.fromRGB(240, 248, 255), 14, 10, 0.4) end
		if victim == player.Character then flashNote("SCOOPED UP in a snowball!") end
	elseif kind == "snowballBurst" then
		local char, c, r = a[1], a[2], a[3] or 2
		for _, b in ipairs(PFX.folder():GetChildren()) do if b.Name == "SOPSnowball" and b:GetAttribute("Owner") == (char and char.Name) then b:Destroy() end end
		if typeof(c) == "Vector3" then
			sound("Boom", c, 0.8) sound("SnowHit", c, 1)
			ringFx(c - Vector3.new(0, r * 0.8, 0), Color3.fromRGB(230, 245, 255), 1, r + 7, 0.4)
			for k = 0, 2 do burst(c + Vector3.new(0, k, 0), Color3.fromRGB(245, 250, 255), 22, 20, 0.6) end
		end
	elseif kind == "traffic" then -- v170 Traffic Light
		local m, pos, phase, R = a[1], a[2], a[3], a[4] or 18
		if typeof(pos) == "Vector3" then
			local col = phase == "green" and Color3.fromRGB(60, 230, 90) or (phase == "red" and Color3.fromRGB(255, 50, 40) or Color3.fromRGB(255, 210, 40))
			ringFx(pos + Vector3.new(0, 0.3, 0), col, R * 0.9, R, 0.5)
			sound(phase == "red" and "Pan" or "Zap", pos, phase == "red" and 0.6 or 0.4)
			local me = player.Character and player.Character:FindFirstChild("HumanoidRootPart")
			if me and (me.Position - pos).Magnitude < R and m and m:GetAttribute("OwnerName") ~= player.Name then
				flashNote(phase == "green" and "GREEN LIGHT: GO GO GO!" or (phase == "red" and "RED LIGHT: STOP!" or "YELLOW..."))
			end
		end
	elseif kind == "roquetSwing" then -- v170 Croquet Mallet
		local char, pos, look = a[1], a[2], a[3]
		if typeof(pos) == "Vector3" then sound("Whoosh", pos, 0.9) burst(pos, Color3.fromRGB(80, 140, 240), 5, 6, 0.3) end
	elseif kind == "roquetClack" then
		local A, B, pos, n = a[1], a[2], a[3], a[4] or 1
		if typeof(pos) == "Vector3" then
			sound("BatHit", pos, 1 + n * 0.1)
			burst(pos, Color3.fromRGB(255, 255, 255), 12, 12, 0.35)
			local g = Instance.new("Part") g.Anchored = true g.CanCollide = false g.CanQuery = false g.CanTouch = false g.Transparency = 1 g.Size = Vector3.new(0.2, 0.2, 0.2) g.CFrame = CFrame.new(pos) g.Parent = PFX.folder()
			local bb = Instance.new("BillboardGui") bb.Size = UDim2.fromOffset(110, 34) bb.StudsOffset = Vector3.new(0, 2.5, 0) bb.AlwaysOnTop = true bb.MaxDistance = 140
			local tl = Instance.new("TextLabel") tl.Size = UDim2.fromScale(1, 1) tl.BackgroundTransparency = 1 tl.Text = ("CLACK x%d"):format(n + 1)
			tl.TextColor3 = Color3.fromRGB(255, 255, 255) tl.TextStrokeTransparency = 0 tl.TextScaled = true tl.Font = Enum.Font.GothamBlack tl.Parent = bb
			bb.Adornee = g bb.Parent = g
			Debris:AddItem(g, 1)
		end
	elseif kind == "fortuneTold" then -- v170 Fortune Cookie
		local char, victim, dir, T = a[1], a[2], a[3], a[4] or 3
		local head = victim and victim:FindFirstChild("Head")
		if head and typeof(dir) == "Vector3" then
			sound("Pickup", head, 0.8)
			local arrow = Instance.new("Part")
			arrow.Name = "SOPFortuneArrow"
			arrow.Anchored = true arrow.CanCollide = false arrow.CanQuery = false arrow.CanTouch = false arrow.CastShadow = false
			arrow.Material = Enum.Material.Neon arrow.Color = Color3.fromRGB(255, 200, 60)
			arrow.Size = Vector3.new(0.5, 0.3, 3)
			arrow.Parent = PFX.folder()
			local tip = Instance.new("WedgePart")
			tip.Anchored = true tip.CanCollide = false tip.CanQuery = false tip.CanTouch = false tip.CastShadow = false
			tip.Material = Enum.Material.Neon tip.Color = Color3.fromRGB(255, 200, 60) tip.Size = Vector3.new(0.3, 1.4, 1.2)
			tip.Parent = arrow
			Debris:AddItem(arrow, T)
			local g = Instance.new("BillboardGui") g.Size = UDim2.fromOffset(150, 36) g.StudsOffset = Vector3.new(0, 4.4, 0) g.AlwaysOnTop = true g.MaxDistance = 140
			local tl = Instance.new("TextLabel") tl.Size = UDim2.fromScale(1, 1) tl.BackgroundTransparency = 1 tl.Text = "YOUR FUTURE..."
			tl.TextColor3 = Color3.fromRGB(255, 220, 120) tl.TextStrokeTransparency = 0 tl.TextScaled = true tl.Font = Enum.Font.GothamBlack tl.Parent = g
			g.Adornee = head g.Parent = head
			Debris:AddItem(g, T)
			task.spawn(function()
				local t0 = os.clock()
				while arrow.Parent and head.Parent and os.clock() - t0 < T do
					local c = head.Position + Vector3.new(0, 3, 0) + Vector3.new(0, math.sin(os.clock() * 6) * 0.2, 0)
					arrow.CFrame = CFrame.lookAt(c, c + dir)
					tip.CFrame = CFrame.lookAt(c + dir * 2.1, c + dir * 3) * CFrame.Angles(0, 0, math.pi / 2) * CFrame.Angles(math.pi, 0, 0)
					task.wait()
				end
			end)
		end
		if victim == player.Character then flashNote("YOUR FUTURE: you'll fly the way the arrow points in 3 s!") end
	elseif kind == "fortuneCome" then
		local victim, pos, dir = a[1], a[2], a[3]
		for _, c in ipairs(PFX.folder():GetChildren()) do if c.Name == "SOPFortuneArrow" then c:Destroy() end end
		if typeof(pos) == "Vector3" then sound("Pow", pos, 1.1) burst(pos, Color3.fromRGB(255, 210, 90), 18, 16, 0.4) end
	elseif kind == "fortuneMiss" then
		local char, pos = a[1], a[2]
		if typeof(pos) == "Vector3" then burst(pos + Vector3.new(0, 1, 0), Color3.fromRGB(230, 180, 90), 8, 6, 0.3) end
	elseif kind == "metronomeOn" then -- v170 Metronome: the pendulum
		local m, pos, f, arcDeg, period, R, dur = a[1], a[2], a[3], a[4] or 70, a[5] or 1.6, a[6] or 11, a[7] or 8
		if typeof(pos) == "Vector3" and typeof(f) == "Vector3" then
			local arm = Instance.new("Part")
			arm.Name = "SOPPendulum"
			arm.Anchored = true arm.CanCollide = false arm.CanQuery = false arm.CanTouch = false
			arm.Material = Enum.Material.Metal arm.Color = Color3.fromRGB(200, 200, 210)
			arm.Size = Vector3.new(0.4, 0.4, R)
			arm.Parent = PFX.folder()
			local bob = Instance.new("Part")
			bob.Anchored = true bob.CanCollide = false bob.CanQuery = false bob.CanTouch = false
			bob.Material = Enum.Material.Metal bob.Color = Color3.fromRGB(220, 170, 60)
			bob.Size = Vector3.new(1.8, 1.8, 1.4)
			bob.Parent = arm
			Debris:AddItem(arm, dur + 0.2)
			local right = Vector3.new(-f.Z, 0, f.X)
			local A = math.rad(arcDeg)
			local w = math.pi * 2 / period
			local base = pos + Vector3.new(0, 1.6, 0)
			task.spawn(function()
				local t0 = os.clock()
				while arm.Parent and os.clock() - t0 < dur do
					local ang = A * math.sin((os.clock() - t0) * w)
					local d = f * math.cos(ang) + right * math.sin(ang)
					arm.CFrame = CFrame.lookAt(base + d * R / 2, base + d * R)
					bob.CFrame = CFrame.lookAt(base + d * (R - 0.6), base + d * R)
					task.wait()
				end
				if arm.Parent then arm:Destroy() end
			end)
			sound("Pan", pos, 0.5)
		end
	elseif kind == "metronomeTick" then
		local m, pos = a[1], a[2]
		if typeof(pos) == "Vector3" then sound("Pan", pos, 0.35) end
	elseif kind == "simonOn" then -- v172 Microphone: Simon says
		local char, R = a[1], a[2] or 20
		local r = char and char:FindFirstChild("HumanoidRootPart")
		if r then sound("Squeak", r, 0.8) ringFx(r.Position - Vector3.new(0, 2.8, 0), Color3.fromRGB(255, 255, 255), 1, R, 0.5) end
	elseif kind == "simonSays" then
		local char, pos, cmd, R = a[1], a[2], a[3] or "HOP", a[4] or 20
		local head = char and char:FindFirstChild("Head")
		if head then
			sound("Pow", head, 0.6)
			local g = Instance.new("BillboardGui") g.Size = UDim2.fromOffset(220, 46) g.StudsOffset = Vector3.new(0, 3.4, 0) g.AlwaysOnTop = true g.MaxDistance = 160
			local tl = Instance.new("TextLabel") tl.Size = UDim2.fromScale(1, 1) tl.BackgroundTransparency = 1 tl.Text = "SIMON SAYS: " .. tostring(cmd) .. "!"
			tl.TextColor3 = Color3.fromRGB(255, 240, 120) tl.TextStrokeTransparency = 0 tl.TextScaled = true tl.Font = Enum.Font.GothamBlack tl.Parent = g
			g.Adornee = head g.Parent = head
			Debris:AddItem(g, 1)
		end
		if typeof(pos) == "Vector3" then ringFx(pos - Vector3.new(0, 2.8, 0), Color3.fromRGB(255, 240, 120), 1, R, 0.35) end
		local me = player.Character and player.Character:FindFirstChild("HumanoidRootPart")
		if me and char ~= player.Character and typeof(pos) == "Vector3" and (me.Position - pos).Magnitude <= R then flashNote("SIMON SAYS: " .. tostring(cmd) .. "!") end
	elseif kind == "simonObey" then
		local victim, pos, cmd = a[1], a[2], a[3]
		if typeof(pos) == "Vector3" then burst(pos, Color3.fromRGB(255, 240, 120), 8, 8, 0.3) sound(cmd == "HOP" and "Boing" or "Whoosh", pos, 0.7) end
	elseif kind == "hoverOn" then -- v172 Hoverboard
		local char, dur = a[1], a[2] or 6
		local r = char and char:FindFirstChild("HumanoidRootPart")
		if r then
			sound("Zap", r, 0.8)
			local tpl = ItemSystem:FindFirstChild("Assets") and ItemSystem.Assets:FindFirstChild("Hoverboard")
			if tpl then
				local hb = tpl:Clone()
				local parts = {}
				for _, q in ipairs(hb:GetDescendants()) do if q:IsA("BasePart") then table.insert(parts, q) end end
				pcall(function() hb:ScaleTo(4.4) end)
				for _, q in ipairs(parts) do q.Anchored = false q.CanCollide = false q.CanQuery = false q.CanTouch = false q.Massless = true end
				local lk = r.CFrame.LookVector
				local feet = r.Position - Vector3.new(0, 3, 0)
				hb:PivotTo(CFrame.lookAt(feet, feet + Vector3.new(lk.X, 0, lk.Z + 1e-3)))
				for _, q in ipairs(parts) do local w = Instance.new("WeldConstraint") w.Part0 = r w.Part1 = q w.Parent = q end
				hb.Name = "SOPHoverboard"
				hb.Parent = char
				Debris:AddItem(hb, dur)
			end
			task.spawn(function()
				local t0 = os.clock()
				while r.Parent and char:FindFirstChild("SOPHoverboard") and os.clock() - t0 < dur do
					burst(r.Position - Vector3.new(0, 3.4, 0), Color3.fromRGB(90, 230, 255), 2, 3, 0.3)
					task.wait(0.08)
				end
			end)
		end
		if char == player.Character then flashNote("HOVER! you keep your height for 6 s: glide across the gap") end
	elseif kind == "hoverOff" then
		local char = a[1]
		if char then for _, c in ipairs(char:GetChildren()) do if c.Name == "SOPHoverboard" then c:Destroy() end end end
	elseif kind == "hoverZap" then
		local char, victim, pos = a[1], a[2], a[3]
		if typeof(pos) == "Vector3" then sound("Zap", pos, 1.1) burst(pos, Color3.fromRGB(90, 230, 255), 14, 12, 0.35) end
	elseif kind == "sledGot" then -- v172 Sled
		local m, victim, pos = a[1], a[2], a[3]
		if typeof(pos) == "Vector3" then sound("Whoosh", pos, 1) burst(pos + Vector3.new(0, 1, 0), Color3.fromRGB(240, 248, 255), 14, 10, 0.4) end
		if victim == player.Character then flashNote("ALL ABOARD the sled!") end
	elseif kind == "sledFling" then
		local m, victim, pos = a[1], a[2], a[3]
		if typeof(pos) == "Vector3" then sound("Boing", pos, 1) sound("Whoosh", pos, 1.2) burst(pos, Color3.fromRGB(240, 248, 255), 18, 16, 0.45) end
	elseif kind == "longShotOn" then -- v172 Telescope
		local m, owner, dur = a[1], a[2], a[3] or 10
		if m and m.Parent then sound("PowerUp", m:GetPivot().Position, 0.8) burst(m:GetPivot().Position + Vector3.new(0, 2.5, 0), Color3.fromRGB(255, 230, 140), 14, 8, 0.4) end
		if owner == player.Character then flashNote("LONG SHOT! the farther your hit lands, the harder it knocks (10 s)") end
	elseif kind == "fuseOn" then -- v172 Dynamite: fuse chase
		local char, victim, pos = a[1], a[2], a[3]
		if typeof(pos) == "Vector3" then sound("Fuse", pos, 1) end
		if victim == player.Character then flashNote("A LIT FUSE IS CHASING YOU! RUN!") end
	elseif kind == "fuseAt" then
		local char, pos = a[1], a[2]
		if typeof(pos) == "Vector3" then
			burst(pos + Vector3.new(0, 0.3, 0), Color3.fromRGB(255, 200, 60), 4, 6, 0.25)
			burst(pos + Vector3.new(0, 0.2, 0), Color3.fromRGB(70, 60, 55), 2, 2, 0.35)
		end
	elseif kind == "fuseBoom" then
		local char, pos, R = a[1], a[2], a[3] or 6
		if typeof(pos) == "Vector3" then
			sound("Boom", pos, 1.1)
			ringFx(pos + Vector3.new(0, 0.3, 0), Color3.fromRGB(255, 140, 40), 1, R + 2, 0.4)
			for k = 0, 2 do burst(pos + Vector3.new(0, 1 + k * 1.4, 0), k == 0 and Color3.fromRGB(255, 220, 90) or Color3.fromRGB(255, 110, 40), 22, 22, 0.6) end
			local me = player.Character and player.Character:FindFirstChild("HumanoidRootPart")
			if me and (me.Position - pos).Magnitude < R + 8 then shake(0.9, 0.3) end
		end
	elseif kind == "fuseFizzle" then
		local char, pos = a[1], a[2]
		if typeof(pos) == "Vector3" then sound("Fuse", pos, 0.4) burst(pos + Vector3.new(0, 0.4, 0), Color3.fromRGB(120, 120, 120), 10, 5, 0.4) end
	elseif kind == "genieOn" then -- v173 Magic Lamp: genie's puppet
		local char, victim, dur = a[1], a[2], a[3] or 3
		local r = char and char:FindFirstChild("HumanoidRootPart")
		local vr = victim and victim:FindFirstChild("HumanoidRootPart")
		if r then sound("Warp", r, 0.9) burst(r.Position + r.CFrame.LookVector * 1.5, Color3.fromRGB(170, 110, 255), 22, 10, 0.6) end
		if vr then
			task.spawn(function()
				-- v174 polish: a little genie (glowing head + smoky tail) floats over your shoulder with a magic beam to the puppet
				local genie = Instance.new("Model") genie.Name = "SOPGenieFx"
				local function ball(d, c, tr)
					local p = Instance.new("Part") p.Shape = Enum.PartType.Ball p.Size = Vector3.new(d, d, d) p.Material = Enum.Material.Neon p.Color = c
					p.Transparency = tr p.Anchored = true p.CanCollide = false p.CanQuery = false p.CanTouch = false p.CastShadow = false p.Parent = genie
					return p
				end
				local head = ball(1.3, Color3.fromRGB(110, 170, 255), 0)
				local tail = { ball(1.5, Color3.fromRGB(150, 100, 240), 0.25), ball(1.1, Color3.fromRGB(170, 110, 255), 0.4), ball(0.7, Color3.fromRGB(190, 130, 255), 0.55) }
				local a0 = Instance.new("Attachment") a0.Parent = head
				local a1 = Instance.new("Attachment") a1.Parent = vr
				local bm = Instance.new("Beam") bm.Attachment0 = a0 bm.Attachment1 = a1 bm.Width0 = 0.5 bm.Width1 = 1.2 bm.LightEmission = 1 bm.FaceCamera = true
				bm.Color = ColorSequence.new(Color3.fromRGB(120, 200, 255), Color3.fromRGB(190, 120, 255)) bm.Transparency = NumberSequence.new(0.2, 0.5) bm.Parent = head
				genie.Parent = workspace
				Debris:AddItem(genie, dur + 0.5) Debris:AddItem(a1, dur + 0.5)
				local t0 = os.clock()
				while vr.Parent and (victim:GetAttribute("SOPPuppetUntil") or 0) > os.clock() and os.clock() - t0 < dur + 0.2 do
					local t = os.clock() - t0
					local base = (r and r.Parent) and (r.CFrame * CFrame.new(1.8, 2.4 + math.sin(t * 4) * 0.25, 0.6)).Position or vr.Position + Vector3.new(0, 4, 0)
					head.CFrame = CFrame.new(base + Vector3.new(0, 1.3, 0))
					for k, q in ipairs(tail) do q.CFrame = CFrame.new(base + Vector3.new(math.sin(t * 6 + k) * 0.2 * k, 0.5 - k * 0.75, math.cos(t * 6 + k) * 0.2 * k)) end
					if math.random() < 0.35 then burst(vr.Position - Vector3.new(0, 2.6, 0), Color3.fromRGB(170, 110, 255), 3, 3, 0.45) end
					task.wait()
				end
				genie:Destroy() a1:Destroy()
			end)
		end
		if victim == player.Character then flashNote("THE GENIE HAS YOU! you're a puppet for 3 s")
		elseif char == player.Character then flashNote("GENIE'S PUPPET! turn to carry them over the void") end
	elseif kind == "genieDrop" then
		local char, victim, pos = a[1], a[2], a[3]
		if typeof(pos) == "Vector3" then sound("Whoosh", pos, 0.8) burst(pos, Color3.fromRGB(170, 110, 255), 16, 10, 0.5) end
	elseif kind == "genieMiss" or kind == "hulaMiss" then
		local char, pos = a[1], a[2]
		if typeof(pos) == "Vector3" then burst(pos, Color3.fromRGB(200, 200, 210), 8, 5, 0.4) end
		if char == player.Character then flashNote("nobody close enough") end
	elseif kind == "streakOn" then -- v173 Horseshoe: lucky streak
		local char, dur = a[1], a[2] or 10
		local r = char and char:FindFirstChild("HumanoidRootPart")
		if r then
			sound("PowerUp", r, 1.1)
			ringFx(r.Position - Vector3.new(0, 2.8, 0), Color3.fromRGB(255, 210, 60), 1, 8, 0.4)
			task.spawn(function()
				local t0 = os.clock()
				while r.Parent and os.clock() - t0 < dur do
					local n = char:GetAttribute("SOPStreak") or 0
					if n > 0 then burst(r.Position + Vector3.new(0, 1.5, 0), Color3.fromRGB(255, 210, 60), math.min(6, n), 4, 0.35) end
					task.wait(0.2)
				end
			end)
		end
		if char == player.Character then flashNote("LUCKY STREAK! every hit in a row knocks harder (10 s)") end
	elseif kind == "streakHit" then
		local char, pos, n = a[1], a[2], a[3] or 1
		if typeof(pos) == "Vector3" then
			sound("HitMarker", pos, 1 + math.min(n, 5) * 0.12)
			burst(pos, Color3.fromRGB(255, 210, 60), 8 + n * 3, 10 + n * 2, 0.4)
			local head = char and char:FindFirstChild("Head")
			if head and n >= 2 then
				local g = Instance.new("BillboardGui") g.Size = UDim2.fromOffset(160, 40) g.StudsOffset = Vector3.new(0, 3, 0) g.AlwaysOnTop = true g.MaxDistance = 120
				local tl = Instance.new("TextLabel") tl.Size = UDim2.fromScale(1, 1) tl.BackgroundTransparency = 1 tl.Text = "STREAK x" .. tostring(n)
				tl.TextColor3 = Color3.fromRGB(255, 215, 70) tl.TextStrokeTransparency = 0 tl.TextScaled = true tl.Font = Enum.Font.GothamBlack tl.Parent = g
				g.Adornee = head g.Parent = head
				Debris:AddItem(g, 0.8)
			end
		end
	elseif kind == "streakLost" then
		local char, pos = a[1], a[2]
		if typeof(pos) == "Vector3" then burst(pos + Vector3.new(0, 1, 0), Color3.fromRGB(150, 150, 150), 10, 6, 0.4) end
		if char == player.Character then flashNote("streak broken!") end
	elseif kind == "tridentOut" or kind == "tridentBack" then -- v173 Trident: throw & recall
		local char, p1, p2, T = a[1], a[2], a[3], a[4]
		local r = char and char:FindFirstChild("HumanoidRootPart")
		local from, to, dur
		if kind == "tridentOut" then from, to, dur = p1, p2, T or 0.45 else from, to, dur = p1, nil, p2 or 0.35 end
		if typeof(from) == "Vector3" then
			sound("Whoosh", from, kind == "tridentOut" and 1 or 1.3)
			local tpl = ItemSystem:FindFirstChild("Assets") and ItemSystem.Assets:FindFirstChild("Trident")
			local tr = tpl and tpl:Clone()
			if tr then
				pcall(function() tr:ScaleTo(3.2) end)
				for _, q in ipairs(tr:GetDescendants()) do if q:IsA("BasePart") then q.Anchored = true q.CanCollide = false q.CanQuery = false q.CanTouch = false end end
				for _, c in ipairs(workspace:GetChildren()) do if c.Name == "SOPTridentFx" and c:GetAttribute("Owner") == (char and char.Name or "") then c:Destroy() end end
				tr.Name = "SOPTridentFx"
				tr:SetAttribute("Owner", char and char.Name or "")
				tr.Parent = workspace
				task.spawn(function()
					local t0 = os.clock()
					while tr.Parent do
						local goal = to or (r and r.Parent and r.Position) or from
						local k = math.clamp((os.clock() - t0) / dur, 0, 1)
						local pos = from:Lerp(goal, k)
						local dir = (kind == "tridentOut") and (goal - from) or (from - goal)
						dir = Vector3.new(dir.X, 0, dir.Z)
						if dir.Magnitude < 0.1 then dir = Vector3.new(0, 0, -1) end
						tr:PivotTo(CFrame.lookAt(pos, pos + dir.Unit) * CFrame.Angles(-math.pi / 2, 0, 0))
						if math.random() < 0.6 then burst(pos, Color3.fromRGB(80, 220, 200), 2, 3, 0.35) end
						if k >= 1 then
							if kind == "tridentOut" then
								burst(goal, Color3.fromRGB(140, 230, 255), 16, 10, 0.4)
								ringFx(goal - Vector3.new(0, 1.4, 0), Color3.fromRGB(80, 220, 200), 0.5, 4, 0.3)
								Debris:AddItem(tr, 2.6)
							else
								tr:Destroy()
							end
							break
						end
						task.wait()
					end
				end)
			end
		end
		if kind == "tridentBack" and char == player.Character then flashNote("RECALL!") end
	elseif kind == "tridentDrag" then
		local char, victim, pos = a[1], a[2], a[3]
		if typeof(pos) == "Vector3" then sound("Splat", pos, 1.1) burst(pos, Color3.fromRGB(80, 220, 200), 16, 14, 0.45) end
	elseif kind == "bankOn" then -- v173 Stopwatch: time bank
		local char, dur = a[1], a[2] or 6
		local r = char and char:FindFirstChild("HumanoidRootPart")
		if r then
			sound("Squeak", r, 1.4)
			ringFx(r.Position - Vector3.new(0, 2.8, 0), Color3.fromRGB(220, 225, 235), 1, 7, 0.4)
			task.spawn(function()
				local t0 = os.clock()
				local last = -1
				-- v174 polish: a countdown over your head so everyone can see when the bank pays out
				local hd = char:FindFirstChild("Head")
				local g = Instance.new("BillboardGui") g.Size = UDim2.fromOffset(90, 44) g.StudsOffset = Vector3.new(0, 3.2, 0) g.AlwaysOnTop = true g.MaxDistance = 140
				local tl = Instance.new("TextLabel") tl.Size = UDim2.fromScale(1, 1) tl.BackgroundTransparency = 1 tl.TextColor3 = Color3.fromRGB(240, 245, 255)
				tl.TextStrokeTransparency = 0 tl.TextScaled = true tl.Font = Enum.Font.GothamBlack tl.Parent = g
				if hd then g.Adornee = hd g.Parent = hd end
				Debris:AddItem(g, dur + 0.3)
				while r.Parent and os.clock() - t0 < dur do
					local s = math.floor(os.clock() - t0)
					if s ~= last then
						last = s
						sound("HitMarker", r, 1.6)
						burst(r.Position + Vector3.new(0, 3, 0), Color3.fromRGB(230, 235, 245), 4, 3, 0.3)
						tl.Text = "DING IN " .. tostring(math.max(1, math.ceil(dur - s)))
					end
					task.wait(0.1)
				end
				g:Destroy()
			end)
		end
		if char == player.Character then flashNote("TIME BANK! your hits are saved up... until the DING (6 s)") end
	elseif kind == "bankTick" then
		local char, victim, pos, n = a[1], a[2], a[3], a[4] or 1
		if typeof(pos) == "Vector3" then
			sound("HitMarker", pos, 0.8)
			burst(pos, Color3.fromRGB(230, 235, 245), 6, 4, 0.3)
			local head = victim and victim:FindFirstChild("Head")
			if head then
				local g = head:FindFirstChild("SOPBankTag") or Instance.new("BillboardGui")
				g.Name = "SOPBankTag" g.Size = UDim2.fromOffset(150, 36) g.StudsOffset = Vector3.new(0, 3, 0) g.AlwaysOnTop = true g.MaxDistance = 140
				local tl = g:FindFirstChild("T") or Instance.new("TextLabel")
				tl.Name = "T" tl.Size = UDim2.fromScale(1, 1) tl.BackgroundTransparency = 1 tl.Text = "BANKED x" .. tostring(n)
				tl.TextColor3 = Color3.fromRGB(235, 240, 250) tl.TextStrokeTransparency = 0 tl.TextScaled = true tl.Font = Enum.Font.GothamBlack tl.Parent = g
				g.Adornee = head g.Parent = head
				Debris:AddItem(g, 7)
			end
		end
	elseif kind == "bankDing" then
		local char, pos = a[1], a[2]
		if typeof(pos) == "Vector3" then sound("Pow", pos, 1.4) ringFx(pos - Vector3.new(0, 2.8, 0), Color3.fromRGB(255, 255, 255), 1, 10, 0.35) end
		if char == player.Character then flashNote("DING! cash in") end
	elseif kind == "bankPay" then
		local victim, pos, n = a[1], a[2], a[3] or 1
		local head = victim and victim:FindFirstChild("Head")
		local tag = head and head:FindFirstChild("SOPBankTag") if tag then tag:Destroy() end
		if typeof(pos) == "Vector3" then
			sound("Boom", pos, 1.2)
			for k = 1, math.min(n, 4) do burst(pos + Vector3.new(0, k * 0.6, 0), Color3.fromRGB(255, 240, 150), 12, 14 + k * 4, 0.5) end
			local me = player.Character and player.Character:FindFirstChild("HumanoidRootPart")
			if me and (me.Position - pos).Magnitude < 14 then shake(0.6, 0.25) end
		end
	elseif kind == "hulaOn" then -- v173 Hula Hoop: hula loop
		local char, victim, dur = a[1], a[2], a[3] or 4
		local vr = victim and victim:FindFirstChild("HumanoidRootPart")
		if vr then
			sound("Boing", vr, 1.2)
			for _, c in ipairs(victim:GetChildren()) do if c.Name == "SOPHulaFx" then c:Destroy() end end
			local tpl = ItemSystem:FindFirstChild("Assets") and ItemSystem.Assets:FindFirstChild("Hula")
			local hp = tpl and tpl:Clone()
			if hp then
				local parts = {}
				for _, q in ipairs(hp:GetDescendants()) do if q:IsA("BasePart") then table.insert(parts, q) end end
				pcall(function() hp:ScaleTo(4.4) end)
				for _, q in ipairs(parts) do q.Anchored = true q.CanCollide = false q.CanQuery = false q.CanTouch = false q.Massless = true end
				hp.Name = "SOPHulaFx"
				hp.Parent = victim
				Debris:AddItem(hp, dur + 0.2)
				task.spawn(function()
					local t0 = os.clock()
					while hp.Parent and vr.Parent do
						local t = os.clock() - t0
						local off = Vector3.new(math.cos(t * 14) * 0.5, -0.6, math.sin(t * 14) * 0.5)
						hp:PivotTo(CFrame.new(vr.Position + off) * CFrame.Angles(math.sin(t * 14) * 0.18, t * 9, math.cos(t * 14) * 0.18))
						task.wait()
					end
				end)
			end
		end
		if victim == player.Character then flashNote("HULA! you can't stop wobbling round (4 s)") end
	elseif kind == "hulaOff" then
		local victim = a[1]
		if victim then for _, c in ipairs(victim:GetChildren()) do if c.Name == "SOPHulaFx" then c:Destroy() end end end
	elseif kind == "rumbleOn" then -- v175 Didgeridoo: rumble
		local char, dur, R = a[1], a[2] or 4, a[3] or 14
		local r = char and char:FindFirstChild("HumanoidRootPart")
		if r then
			sound("Drum", r, 0.45)
			task.spawn(function()
				local t0 = os.clock()
				while r.Parent and os.clock() - t0 < dur do
					ringFx(r.Position - Vector3.new(0, 2.8, 0), Color3.fromRGB(200, 120, 60), 1, R, 0.45)
					sound("Drum", r, 0.4)
					local me = player.Character and player.Character:FindFirstChild("HumanoidRootPart")
					if me and (me.Position - r.Position).Magnitude <= R then shake(0.35, 0.3) end
					task.wait(0.6)
				end
			end)
		end
		if char == player.Character then flashNote("RUMBLE! the ground shakes everyone near you (4 s)") end
	elseif kind == "rumbleShake" then
		local victim, pos = a[1], a[2]
		if typeof(pos) == "Vector3" then burst(pos - Vector3.new(0, 2.6, 0), Color3.fromRGB(150, 110, 80), 6, 6, 0.3) end
	elseif kind == "fetchOn" then -- v175 Trophy: fetch
		local char, from, spot, dur = a[1], a[2], a[3], a[4] or 2.5
		if typeof(from) == "Vector3" and typeof(spot) == "Vector3" then
			sound("Throw", from, 1)
			local tpl = ItemSystem:FindFirstChild("Assets") and ItemSystem.Assets:FindFirstChild("Trophy")
			local tr = tpl and tpl:Clone()
			if tr then
				pcall(function() tr:ScaleTo(4) end)
				for _, q in ipairs(tr:GetDescendants()) do if q:IsA("BasePart") then q.Anchored = true q.CanCollide = false q.CanQuery = false q.CanTouch = false end end
				tr.Name = "SOPTrophyFx" tr.Parent = workspace
				Debris:AddItem(tr, dur + 0.8)
				task.spawn(function()
					local t0 = os.clock()
					while tr.Parent do
						local k = math.clamp((os.clock() - t0) / 0.35, 0, 1)
						local pos = from:Lerp(spot, k) + Vector3.new(0, math.sin(k * math.pi) * 5, 0)
						tr:PivotTo(CFrame.new(pos) * CFrame.Angles(0, (os.clock() - t0) * 3, 0))
						if k >= 1 then
							if math.random() < 0.3 then burst(spot + Vector3.new(0, 2, 0), Color3.fromRGB(255, 220, 80), 3, 4, 0.4) end
						end
						task.wait()
					end
				end)
			end
		end
		if char == player.Character then flashNote("FETCH! they can't resist the trophy") end
	elseif kind == "fetchRun" then
		local victim, spot = a[1], a[2]
		if victim == player.Character then flashNote("THE TROPHY! you HAVE to grab it!") end
	elseif kind == "scootOn" then -- v175 Scooter: momentum
		local char, dur = a[1], a[2] or 7
		local r = char and char:FindFirstChild("HumanoidRootPart")
		if r then
			sound("Whoosh", r, 0.9)
			local tpl = ItemSystem:FindFirstChild("Assets") and ItemSystem.Assets:FindFirstChild("Scooter")
			if tpl then
				local sc = tpl:Clone()
				local parts = {}
				for _, q in ipairs(sc:GetDescendants()) do if q:IsA("BasePart") then table.insert(parts, q) end end
				pcall(function() sc:ScaleTo(4.2) end)
				for _, q in ipairs(parts) do q.Anchored = false q.CanCollide = false q.CanQuery = false q.CanTouch = false q.Massless = true end
				local lk = r.CFrame.LookVector
				local feet = r.Position - Vector3.new(0, 2.9, 0)
				sc:PivotTo(CFrame.lookAt(feet, feet + Vector3.new(lk.X, 0, lk.Z + 1e-3)))
				for _, q in ipairs(parts) do local w = Instance.new("WeldConstraint") w.Part0 = r w.Part1 = q w.Parent = q end
				sc.Name = "SOPScooter" sc.Parent = char
				Debris:AddItem(sc, dur + 0.2)
			end
			task.spawn(function()
				while r.Parent and char:FindFirstChild("SOPScooter") do
					local m = char:GetAttribute("SOPScootMult") or 1
					if m > 1.3 then burst(r.Position - Vector3.new(0, 2.6, 0) - r.CFrame.LookVector * 1.5, Color3.fromRGB(230, 240, 255), math.floor(m * 2), 4, 0.25) end
					task.wait(0.08)
				end
			end)
		end
		if char == player.Character then flashNote("MOMENTUM! you keep speeding up: ram them at top speed") end
	elseif kind == "scootOff" then
		local char = a[1]
		if char then for _, c in ipairs(char:GetChildren()) do if c.Name == "SOPScooter" then c:Destroy() end end end
	elseif kind == "scootRam" then
		local char, victim, pos, m = a[1], a[2], a[3], a[4] or 1
		if typeof(pos) == "Vector3" then sound("Punch", pos, 0.8 + m * 0.2) burst(pos, Color3.fromRGB(90, 210, 255), 10 + math.floor(m * 8), 12 + m * 6, 0.4) end
	elseif kind == "abacusOn" then -- v175 Abacus: line 'em up
		local char, pos, f, n = a[1], a[2], a[3], a[4] or 0
		if typeof(pos) == "Vector3" and typeof(f) == "Vector3" then
			sound("Chain", pos, 1.3)
			local cols = { Color3.fromRGB(230, 70, 60), Color3.fromRGB(255, 160, 50), Color3.fromRGB(255, 220, 60), Color3.fromRGB(90, 200, 90), Color3.fromRGB(70, 140, 255) }
			for k = 1, math.max(3, n) + 2 do
				burst(pos + f * (4.5 + (k - 1) * 2.8) - Vector3.new(0, 2, 0), cols[(k - 1) % #cols + 1], 6, 3, 0.6)
			end
			local wire = Instance.new("Part") wire.Anchored = true wire.CanCollide = false wire.CanQuery = false wire.CanTouch = false wire.Material = Enum.Material.Neon
			wire.Color = Color3.fromRGB(255, 220, 120) wire.Transparency = 0.3
			local L = 4.5 + math.max(3, n) * 2.8
			wire.Size = Vector3.new(0.15, 0.15, L)
			local mid = pos + f * (L / 2 + 1.5) - Vector3.new(0, 1, 0)
			wire.CFrame = CFrame.lookAt(mid, mid + f) wire.Parent = workspace
			Debris:AddItem(wire, 1.8)
		end
		if char == player.Character then flashNote("LINE 'EM UP! " .. tostring(n) .. " in a row") end
	elseif kind == "typeOn" then -- v175 Typewriter
		local m, pos, f, dur = a[1], a[2], a[3], a[4] or 6
		if typeof(pos) == "Vector3" then sound("Pow", pos, 1.5) end
	elseif kind == "typeKey" then
		local m, pos, f = a[1], a[2], a[3]
		if typeof(pos) == "Vector3" and typeof(f) == "Vector3" then
			sound("HitMarker", pos, 1.5 + math.random() * 0.4)
			local letters = { "A", "S", "D", "F", "J", "K", "L", "Q", "W", "E", "R", "T", "Y", "!" }
			local p = Instance.new("Part") p.Size = Vector3.new(0.9, 0.9, 0.2) p.Anchored = true p.CanCollide = false p.CanQuery = false p.CanTouch = false p.Transparency = 1
			local g = Instance.new("BillboardGui") g.Size = UDim2.fromScale(3, 3) g.AlwaysOnTop = false g.LightInfluence = 0
			local tl = Instance.new("TextLabel") tl.Size = UDim2.fromScale(1, 1) tl.BackgroundTransparency = 1 tl.Text = letters[math.random(1, #letters)]
			tl.TextColor3 = Color3.fromRGB(30, 30, 30) tl.TextStrokeColor3 = Color3.fromRGB(255, 255, 255) tl.TextStrokeTransparency = 0 tl.TextScaled = true tl.Font = Enum.Font.Arcade tl.Parent = g
			g.Parent = p p.Parent = workspace
			Debris:AddItem(p, 1)
			task.spawn(function()
				local t0 = os.clock()
				while p.Parent and os.clock() - t0 < 0.8 do
					p.CFrame = CFrame.new(pos + Vector3.new(0, 1.2, 0) + f * (os.clock() - t0) * 26)
					task.wait()
				end
				if p.Parent then p:Destroy() end
			end)
		end
	elseif kind == "typeHit" then
		local victim, pos = a[1], a[2]
		if typeof(pos) == "Vector3" then burst(pos, Color3.fromRGB(240, 240, 240), 6, 6, 0.25) end
	elseif kind == "typeDing" then
		local m, pos, f, side, L = a[1], a[2], a[3], a[4], a[5] or 20
		if typeof(pos) == "Vector3" and typeof(f) == "Vector3" and typeof(side) == "Vector3" then
			sound("Pow", pos, 2) sound("Whoosh", pos, 1.3)
			for k = 1, 6 do burst(pos + f * (k * L / 6) - side * 2, Color3.fromRGB(255, 255, 255), 8, 14, 0.35) end
			local me = player.Character and player.Character:FindFirstChild("HumanoidRootPart")
			if me and (me.Position - pos).Magnitude < L + 6 then flashNote("DING!") end
		end
	elseif kind == "crownOn" then -- v176 Crown: crowned
		local char, king, dur = a[1], a[2], a[3] or 5
		local head = king and king:FindFirstChild("Head")
		if head then
			sound("PowerUp", head, 1.2)
			local tpl = ItemSystem:FindFirstChild("Assets") and ItemSystem.Assets:FindFirstChild("Crown")
			local cr = tpl and tpl:Clone()
			if cr then
				local parts = {}
				for _, q in ipairs(cr:GetDescendants()) do if q:IsA("BasePart") then table.insert(parts, q) end end
				pcall(function() cr:ScaleTo(4.5) end)
				for _, q in ipairs(parts) do q.Anchored = false q.CanCollide = false q.CanQuery = false q.CanTouch = false q.Massless = true end
				cr:PivotTo(head.CFrame * CFrame.new(0, head.Size.Y * 0.5 - 0.05, 0))
				for _, q in ipairs(parts) do local w = Instance.new("WeldConstraint") w.Part0 = head w.Part1 = q w.Parent = q end
				cr.Name = "SOPCrownFx" cr.Parent = king
				Debris:AddItem(cr, dur + 0.3)
			end
			task.spawn(function()
				local t0 = os.clock()
				while head.Parent and os.clock() - t0 < dur do
					burst(head.Position + Vector3.new(0, 1.4, 0), Color3.fromRGB(255, 215, 70), 3, 3, 0.4)
					task.wait(0.15)
				end
			end)
		end
		if king == player.Character then flashNote("YOU'RE THE KING! ...everyone is coming to you")
		elseif char ~= player.Character then flashNote("ALL HAIL THE KING! you can't stay away") end
	elseif kind == "crownPop" then
		local king, pos, R = a[1], a[2], a[3] or 7
		if king then for _, c in ipairs(king:GetChildren()) do if c.Name == "SOPCrownFx" then c:Destroy() end end end
		if typeof(pos) == "Vector3" then
			sound("Boom", pos, 1.3)
			ringFx(pos - Vector3.new(0, 2.6, 0), Color3.fromRGB(255, 215, 70), 1, R + 2, 0.4)
			burst(pos + Vector3.new(0, 2, 0), Color3.fromRGB(255, 225, 90), 30, 22, 0.6)
			burst(pos + Vector3.new(0, 2, 0), Color3.fromRGB(220, 40, 60), 10, 18, 0.5)
		end
	elseif kind == "crownMiss" or kind == "pineMiss" or kind == "easelMiss" then
		local char, pos = a[1], a[2]
		if typeof(pos) == "Vector3" then burst(pos, Color3.fromRGB(200, 200, 210), 8, 5, 0.4) end
		if char == player.Character then flashNote("nobody close enough") end
	elseif kind == "dreamOn" then -- v176 Dreamcatcher
		local m, pos, R, dur = a[1], a[2], a[3] or 10, a[4] or 12
		if typeof(pos) == "Vector3" then
			sound("Warp", pos, 1.3)
			task.spawn(function()
				local t0 = os.clock()
				while m and m.Parent and os.clock() - t0 < dur do
					ringFx(pos + Vector3.new(0, 0.3, 0), Color3.fromRGB(170, 130, 255), R - 0.5, R, 0.6)
					burst(pos + Vector3.new(math.random() * 4 - 2, 2 + math.random() * 2, math.random() * 4 - 2), Color3.fromRGB(200, 170, 255), 2, 1, 0.8)
					task.wait(0.6)
				end
			end)
		end
	elseif kind == "dreamCatch" then
		local m, at, hub = a[1], a[2], a[3]
		if typeof(at) == "Vector3" then sound("Bubbles", at, 1.2) burst(at, Color3.fromRGB(200, 170, 255), 14, 8, 0.4) end
		if typeof(hub) == "Vector3" then ringFx(hub, Color3.fromRGB(220, 190, 255), 0.5, 3, 0.3) end
	elseif kind == "dreamFire" then
		local m, hub = a[1], a[2]
		if typeof(hub) == "Vector3" then sound("Whoosh", hub, 1.4) burst(hub, Color3.fromRGB(255, 220, 255), 12, 12, 0.35) end
	elseif kind == "pineToss" or kind == "starThrow" then -- v176 Pinecone / Shuriken in flight
		local char, from, victim, T = a[1], a[2], a[3], a[4] or 0.4
		local vr = victim and victim:FindFirstChild("HumanoidRootPart")
		if typeof(from) == "Vector3" and vr then
			local star = kind == "starThrow"
			sound(star and "ArrowWhoosh" or "Throw", from, star and 1.3 or 1)
			local tpl = ItemSystem:FindFirstChild("Assets") and ItemSystem.Assets:FindFirstChild(star and "Shuriken" or "Pinecone")
			local pr = tpl and tpl:Clone()
			if pr then
				pcall(function() pr:ScaleTo(star and 4 or 4.5) end)
				for _, q in ipairs(pr:GetDescendants()) do if q:IsA("BasePart") then q.Anchored = true q.CanCollide = false q.CanQuery = false q.CanTouch = false end end
				pr.Parent = workspace
				Debris:AddItem(pr, T + 0.3)
				task.spawn(function()
					local t0 = os.clock()
					while pr.Parent do
						local k = math.clamp((os.clock() - t0) / T, 0, 1)
						local to = vr.Parent and vr.Position or from
						local pos = from:Lerp(to, k) + Vector3.new(0, star and 0 or math.sin(k * math.pi) * 4, 0)
						pr:PivotTo(CFrame.new(pos) * CFrame.Angles(star and 0 or (os.clock() - t0) * 12, (os.clock() - t0) * (star and 30 or 6), 0))
						if star and math.random() < 0.5 then burst(pos, Color3.fromRGB(220, 225, 240), 1, 1, 0.2) end
						if k >= 1 then pr:Destroy() break end
						task.wait()
					end
				end)
			end
		end
	elseif kind == "pineBurst" then
		local victim, pos, n = a[1], a[2], a[3] or 0
		if typeof(pos) == "Vector3" then sound("Punch", pos, 0.9) burst(pos + Vector3.new(0, 1, 0), Color3.fromRGB(150, 100, 55), 18, 14, 0.45) end
	elseif kind == "pineSeed" then
		local from, victim = a[1], a[2]
		local vr = victim and victim:FindFirstChild("HumanoidRootPart")
		if typeof(from) == "Vector3" and vr then
			local s = Instance.new("Part") s.Shape = Enum.PartType.Ball s.Size = Vector3.new(0.6, 0.6, 0.6) s.Color = Color3.fromRGB(120, 75, 40) s.Material = Enum.Material.Wood
			s.Anchored = true s.CanCollide = false s.CanQuery = false s.CanTouch = false s.Parent = workspace
			Debris:AddItem(s, 0.5)
			task.spawn(function()
				local t0 = os.clock()
				while s.Parent do
					local k = math.clamp((os.clock() - t0) / 0.2, 0, 1)
					s.CFrame = CFrame.new(from:Lerp(vr.Parent and vr.Position or from, k) + Vector3.new(0, math.sin(k * math.pi) * 2.5 + 1, 0))
					if k >= 1 then burst(s.Position, Color3.fromRGB(150, 100, 55), 8, 8, 0.3) s:Destroy() break end
					task.wait()
				end
			end)
		end
	elseif kind == "starMiss" then
		local char, pos, f = a[1], a[2], a[3]
		if typeof(pos) == "Vector3" then sound("ArrowWhoosh", pos, 1.2) end
		if char == player.Character then flashNote("nobody in front of you") end
	elseif kind == "ninjaPoof" then
		local char, from, to = a[1], a[2], a[3]
		for _, p in ipairs({ from, to }) do
			if typeof(p) == "Vector3" then burst(p, Color3.fromRGB(60, 60, 70), 26, 8, 0.6) burst(p, Color3.fromRGB(200, 200, 210), 10, 6, 0.5) end
		end
		if typeof(to) == "Vector3" then sound("Warp", to, 1.5) end
		if char == player.Character then flashNote("NINJA STEP! backstab them now (2.5 s)") end
	elseif kind == "backstab" then
		local char, victim, pos = a[1], a[2], a[3]
		if typeof(pos) == "Vector3" then
			sound("SwordHit", pos, 0.8)
			burst(pos, Color3.fromRGB(255, 60, 60), 20, 18, 0.4)
			local head = victim and victim:FindFirstChild("Head")
			if head then
				local g = Instance.new("BillboardGui") g.Size = UDim2.fromOffset(180, 44) g.StudsOffset = Vector3.new(0, 3, 0) g.AlwaysOnTop = true g.MaxDistance = 140
				local tl = Instance.new("TextLabel") tl.Size = UDim2.fromScale(1, 1) tl.BackgroundTransparency = 1 tl.Text = "BACKSTAB!"
				tl.TextColor3 = Color3.fromRGB(255, 80, 80) tl.TextStrokeTransparency = 0 tl.TextScaled = true tl.Font = Enum.Font.GothamBlack tl.Parent = g
				g.Adornee = head g.Parent = head
				Debris:AddItem(g, 0.9)
			end
		end
	elseif kind == "numbersOn" then -- v176 Easel: paint by numbers
		local m, owner, list, dur = a[1], a[2], a[3], a[4] or 10
		local cols = { Color3.fromRGB(255, 90, 80), Color3.fromRGB(255, 200, 60), Color3.fromRGB(90, 200, 255) }
		if typeof(list) == "table" then
			for k, v in ipairs(list) do
				local head = typeof(v) == "Instance" and v:FindFirstChild("Head")
				if head then
					local g = Instance.new("BillboardGui") g.Name = "SOPNumberTag" g.Size = UDim2.fromOffset(70, 70) g.StudsOffset = Vector3.new(0, 3.4, 0) g.AlwaysOnTop = true g.MaxDistance = 200
					local tl = Instance.new("TextLabel") tl.Size = UDim2.fromScale(1, 1) tl.BackgroundTransparency = 1 tl.Text = tostring(k)
					tl.TextColor3 = cols[k] or Color3.new(1, 1, 1) tl.TextStrokeTransparency = 0 tl.TextScaled = true tl.Font = Enum.Font.Cartoon tl.Parent = g
					g.Adornee = head g.Parent = head
					Debris:AddItem(g, dur + 0.2)
					burst(head.Position + Vector3.new(0, 2.5, 0), cols[k] or Color3.new(1, 1, 1), 12, 6, 0.5)
				end
			end
		end
		if m and m.Parent then sound("PowerUp", m:GetPivot().Position, 1.3) end
		if owner == player.Character then flashNote("PAINT BY NUMBERS! hit 1, then 2, then 3 for bigger and bigger knocks") end
	elseif kind == "numbersHit" then
		local owner, victim, pos, n = a[1], a[2], a[3], a[4] or 1
		local head = victim and victim:FindFirstChild("Head")
		local tag = head and head:FindFirstChild("SOPNumberTag") if tag then tag:Destroy() end
		if typeof(pos) == "Vector3" then
			sound("HitMarker", pos, 1 + n * 0.2)
			local cols = { Color3.fromRGB(255, 90, 80), Color3.fromRGB(255, 200, 60), Color3.fromRGB(90, 200, 255) }
			burst(pos, cols[n] or Color3.new(1, 1, 1), 18 + n * 6, 14 + n * 4, 0.5)
		end
	elseif kind == "numbersDone" then
		local owner, pos = a[1], a[2]
		if typeof(pos) == "Vector3" then sound("PowerUp", pos, 1.5) burst(pos + Vector3.new(0, 2, 0), Color3.fromRGB(255, 255, 255), 30, 18, 0.6) end
		if owner == player.Character then flashNote("MASTERPIECE!") end
	elseif kind == "numbersOff" then
		local owner = a[1]
		for _, pl in ipairs(game:GetService("Players"):GetPlayers()) do
			local h = pl.Character and pl.Character:FindFirstChild("Head")
			local tag = h and h:FindFirstChild("SOPNumberTag") if tag then tag:Destroy() end
		end
		local bots = workspace:FindFirstChild("Bots")
		if bots then for _, b in ipairs(bots:GetChildren()) do local h = b:FindFirstChild("Head") local tag = h and h:FindFirstChild("SOPNumberTag") if tag then tag:Destroy() end end end
	elseif kind == "polarityOn" then -- v178 Raygun: polarity
		local char, A, B = a[1], a[2], a[3]
		local r = char and char:FindFirstChild("HumanoidRootPart")
		if r then sound("Zap", r, 1.2) end
		for k, m in ipairs({ A, B }) do
			local hr = typeof(m) == "Instance" and m:FindFirstChild("Head")
			if hr then
				local g = Instance.new("BillboardGui") g.Size = UDim2.fromOffset(60, 60) g.StudsOffset = Vector3.new(0, 3, 0) g.AlwaysOnTop = true g.MaxDistance = 160
				local tl = Instance.new("TextLabel") tl.Size = UDim2.fromScale(1, 1) tl.BackgroundTransparency = 1 tl.Text = k == 1 and "+" or "-"
				tl.TextColor3 = k == 1 and Color3.fromRGB(255, 80, 80) or Color3.fromRGB(80, 160, 255) tl.TextStrokeTransparency = 0 tl.TextScaled = true tl.Font = Enum.Font.GothamBlack tl.Parent = g
				g.Adornee = hr g.Parent = hr
				Debris:AddItem(g, 1.8)
				if r then
					local a0 = Instance.new("Attachment") a0.Parent = r
					local a1 = Instance.new("Attachment") a1.Parent = hr
					local bm = Instance.new("Beam") bm.Attachment0 = a0 bm.Attachment1 = a1 bm.Width0 = 0.3 bm.Width1 = 0.3 bm.LightEmission = 1 bm.FaceCamera = true
					bm.Color = ColorSequence.new(Color3.fromRGB(90, 255, 140)) bm.Parent = r
					Debris:AddItem(bm, 0.3) Debris:AddItem(a0, 0.3) Debris:AddItem(a1, 0.3)
				end
			end
		end
	elseif kind == "polarityClonk" then
		local pos = a[1]
		if typeof(pos) == "Vector3" then
			sound("Pow", pos, 0.8) sound("Zap", pos, 0.7)
			burst(pos, Color3.fromRGB(255, 90, 90), 14, 16, 0.4) burst(pos, Color3.fromRGB(90, 160, 255), 14, 16, 0.4)
			ringFx(pos - Vector3.new(0, 2, 0), Color3.fromRGB(90, 255, 140), 0.5, 6, 0.3)
			local me = player.Character and player.Character:FindFirstChild("HumanoidRootPart")
			if me and (me.Position - pos).Magnitude < 12 then shake(0.6, 0.25) end
		end
	elseif kind == "rayMiss" or kind == "congaMiss" then
		local char, pos = a[1], a[2]
		if typeof(pos) == "Vector3" then burst(pos, Color3.fromRGB(200, 200, 210), 8, 5, 0.4) end
		if char == player.Character then flashNote("nobody close enough") end
	elseif kind == "flurryOn" then -- v178 Nunchucks
		local char, dur = a[1], a[2] or 1.6
		local r = char and char:FindFirstChild("HumanoidRootPart")
		if r then
			task.spawn(function()
				local t0 = os.clock()
				while r.Parent and os.clock() - t0 < dur do
					local ang = (os.clock() - t0) * 25
					burst(r.Position + Vector3.new(math.cos(ang) * 3, 0.5, math.sin(ang) * 3), Color3.fromRGB(240, 240, 240), 2, 3, 0.2)
					sound("Whip", r, 1.3 + math.random() * 0.3)
					task.wait(0.1)
				end
			end)
		end
		if char == player.Character then flashNote("FLURRY!") end
	elseif kind == "flurryHit" then
		local char, victim, pos, last = a[1], a[2], a[3], a[4]
		if typeof(pos) == "Vector3" then
			sound("Punch", pos, last and 0.8 or 1.4)
			burst(pos, last and Color3.fromRGB(255, 220, 90) or Color3.fromRGB(255, 255, 255), last and 22 or 5, last and 18 or 6, 0.3)
		end
	elseif kind == "crescOn" then -- v178 Violin: crescendo
		local char, dur, R = a[1], a[2] or 4, a[3] or 14
		local r = char and char:FindFirstChild("HumanoidRootPart")
		if r then
			task.spawn(function()
				local t0 = os.clock()
				while r.Parent and os.clock() - t0 < dur do
					local k = (os.clock() - t0) / dur
					sound("Drum", r, 0.8 + k * 0.8)
					ringFx(r.Position - Vector3.new(0, 2.8, 0), Color3.fromRGB(255, 120 + k * 100, 200 - k * 120), 1, R, 0.5)
					local notes = math.floor(2 + k * 8)
					for _ = 1, notes do burst(r.Position + Vector3.new(math.random() * 6 - 3, 2 + math.random() * 2, math.random() * 6 - 3), Color3.fromRGB(255, 200, 120), 1, 2, 0.6) end
					task.wait(0.4)
				end
			end)
		end
		if char == player.Character then flashNote("CRESCENDO! the longer they listen, the bigger the finish") end
	elseif kind == "crescFinale" then
		local char, pos, R = a[1], a[2], a[3] or 14
		if typeof(pos) == "Vector3" then
			sound("Boom", pos, 1.4) sound("Pow", pos, 1.2)
			ringFx(pos - Vector3.new(0, 2.8, 0), Color3.fromRGB(255, 230, 120), 1, R + 4, 0.45)
			for k = 0, 2 do burst(pos + Vector3.new(0, 1 + k, 0), Color3.fromRGB(255, 210, 120), 20, 20, 0.6) end
			local me = player.Character and player.Character:FindFirstChild("HumanoidRootPart")
			if me and (me.Position - pos).Magnitude < R + 6 then shake(0.8, 0.3) end
		end
	elseif kind == "compassOn" then -- v178 Compass: off course
		local char, pos, R, n = a[1], a[2], a[3] or 16, a[4] or 0
		if typeof(pos) == "Vector3" then sound("Warp", pos, 0.9) ringFx(pos - Vector3.new(0, 2.8, 0), Color3.fromRGB(230, 190, 90), 1, R, 0.5) end
		if char == player.Character then flashNote("OFF COURSE! hits on them go sideways for 6 s") end
	elseif kind == "compassMark" then
		local victim, dur = a[1], a[2] or 6
		local head = victim and victim:FindFirstChild("Head")
		if head then
			local g = Instance.new("BillboardGui") g.Name = "SOPCompassTag" g.Size = UDim2.fromOffset(56, 56) g.StudsOffset = Vector3.new(0, 3.2, 0) g.AlwaysOnTop = true g.MaxDistance = 140
			local tl = Instance.new("TextLabel") tl.Size = UDim2.fromScale(1, 1) tl.BackgroundTransparency = 1 tl.Text = "?" tl.TextColor3 = Color3.fromRGB(240, 200, 90)
			tl.TextStrokeTransparency = 0 tl.TextScaled = true tl.Font = Enum.Font.GothamBlack tl.Parent = g
			g.Adornee = head g.Parent = head
			Debris:AddItem(g, dur)
			task.spawn(function()
				local t0 = os.clock()
				while g.Parent and os.clock() - t0 < dur do tl.Rotation = (os.clock() - t0) * 360 task.wait() end
			end)
		end
		if victim == player.Character then flashNote("you're OFF COURSE: hits on you go sideways (6 s)") end
	elseif kind == "offCourse" then
		local victim, pos, f = a[1], a[2], a[3]
		if typeof(pos) == "Vector3" and typeof(f) == "Vector3" then
			sound("Warp", pos, 1.6)
			for k = 1, 4 do burst(pos + f * k * 1.2, Color3.fromRGB(240, 200, 90), 3, 2, 0.3) end
		end
	elseif kind == "congaOn" then -- v178 Pineapple: conga
		local char, models, dur = a[1], a[2], a[3] or 4
		local r = char and char:FindFirstChild("HumanoidRootPart")
		if r then
			sound("Drum", r, 1.1)
			task.spawn(function()
				local t0 = os.clock()
				local beat = 0
				while r.Parent and os.clock() - t0 < dur do
					beat += 1
					sound("Drum", r, beat % 3 == 0 and 1.4 or 1)
					burst(r.Position + Vector3.new(0, 2.5, 0), Color3.fromRGB(255, 210, 60), 3, 4, 0.4)
					if typeof(models) == "table" then
						for _, m in ipairs(models) do
							local mr = typeof(m) == "Instance" and m:FindFirstChild("HumanoidRootPart")
							if mr then burst(mr.Position + Vector3.new(0, 2.5, 0), beat % 2 == 0 and Color3.fromRGB(255, 120, 60) or Color3.fromRGB(80, 220, 120), 2, 3, 0.3) end
						end
					end
					task.wait(0.35)
				end
			end)
		end
		if typeof(models) == "table" then for _, m in ipairs(models) do if m == player.Character then flashNote("CONGA! you can't stop following them (4 s)") end end end
		if char == player.Character then flashNote("CONGA! lead them where you want") end
	elseif kind == "congaOff" then
		local char = a[1]
	elseif kind == "breathOn" then -- v179 Snorkel: hold your breath
		local char, models, dur = a[1], a[2], a[3] or 5
		local r = char and char:FindFirstChild("HumanoidRootPart")
		if r then sound("Bubbles", r, 0.8) ringFx(r.Position - Vector3.new(0, 2.8, 0), Color3.fromRGB(60, 170, 255), 1, 14, 0.5) end
		if typeof(models) == "table" then
			for _, m in ipairs(models) do
				local head = typeof(m) == "Instance" and m:FindFirstChild("Head")
				if head then
					local g = Instance.new("BillboardGui") g.Name = "SOPBreathTag" g.Size = UDim2.fromOffset(150, 40) g.StudsOffset = Vector3.new(0, 3, 0) g.AlwaysOnTop = true g.MaxDistance = 140
					local tl = Instance.new("TextLabel") tl.Size = UDim2.fromScale(1, 1) tl.BackgroundTransparency = 1 tl.Text = "NO JUMPING!" tl.TextColor3 = Color3.fromRGB(120, 200, 255)
					tl.TextStrokeTransparency = 0 tl.TextScaled = true tl.Font = Enum.Font.GothamBlack tl.Parent = g
					g.Adornee = head g.Parent = head
					Debris:AddItem(g, dur)
					task.spawn(function()
						local t0 = os.clock()
						while g.Parent and os.clock() - t0 < dur do burst(head.Position + Vector3.new(0, 0.8, 0), Color3.fromRGB(180, 225, 255), 1, 2, 0.6) task.wait(0.3) end
					end)
				end
				if m == player.Character then flashNote("HOLD YOUR BREATH! don't jump for 5 s") end
			end
		end
	elseif kind == "breathDunk" then
		local victim, pos = a[1], a[2]
		local head = victim and victim:FindFirstChild("Head")
		local tag = head and head:FindFirstChild("SOPBreathTag") if tag then tag:Destroy() end
		if typeof(pos) == "Vector3" then sound("Splat", pos, 0.8) sound("Bubbles", pos, 1.2) burst(pos, Color3.fromRGB(80, 180, 255), 26, 16, 0.5) end
		if victim == player.Character then flashNote("DUNKED! you jumped") end
	elseif kind == "breathOff" then
		local char = a[1]
	elseif kind == "hammockIn" then -- v179 Hammock
		local m, victim, pos, rock = a[1], a[2], a[3], a[4] or 2
		if typeof(pos) == "Vector3" then sound("Boing", pos, 0.7) end
		local head = victim and victim:FindFirstChild("Head")
		if head then
			task.spawn(function()
				local t0 = os.clock()
				while head.Parent and os.clock() - t0 < rock do
					burst(head.Position + Vector3.new(0, 1.2, 0), Color3.fromRGB(200, 220, 255), 1, 1, 0.8)
					task.wait(0.4)
				end
			end)
			local g = Instance.new("BillboardGui") g.Size = UDim2.fromOffset(90, 40) g.StudsOffset = Vector3.new(0, 3, 0) g.AlwaysOnTop = true g.MaxDistance = 140
			local tl = Instance.new("TextLabel") tl.Size = UDim2.fromScale(1, 1) tl.BackgroundTransparency = 1 tl.Text = "zzz" tl.TextColor3 = Color3.fromRGB(220, 230, 255)
			tl.TextStrokeTransparency = 0 tl.TextScaled = true tl.Font = Enum.Font.Cartoon tl.Parent = g
			g.Adornee = head g.Parent = head
			Debris:AddItem(g, rock)
		end
		if victim == player.Character then flashNote("rock-a-bye... (you're stuck in the hammock)") end
	elseif kind == "hammockFlip" then
		local m, victim, pos = a[1], a[2], a[3]
		if typeof(pos) == "Vector3" then sound("Whoosh", pos, 1) sound("Boing", pos, 1.3) burst(pos, Color3.fromRGB(240, 220, 160), 18, 16, 0.45) end
	elseif kind == "mirrorOn" then -- v179 Joystick: mirror mode
		local char, c, R, moved = a[1], a[2], a[3] or 16, a[4]
		if typeof(c) == "Vector3" then
			sound("Warp", c, 1.2)
			ringFx(c - Vector3.new(0, 2.8, 0), Color3.fromRGB(255, 80, 80), 1, R, 0.35)
			ringFx(c - Vector3.new(0, 2.8, 0), Color3.fromRGB(80, 160, 255), R, 1, 0.35)
		end
		if typeof(moved) == "table" then
			for _, mv in ipairs(moved) do
				if typeof(mv) == "table" and typeof(mv.a) == "Vector3" and typeof(mv.b) == "Vector3" then
					burst(mv.a, Color3.fromRGB(255, 80, 80), 14, 6, 0.4)
					burst(mv.b, Color3.fromRGB(80, 160, 255), 14, 6, 0.4)
					for k = 1, 5 do burst(mv.a:Lerp(mv.b, k / 6), Color3.fromRGB(255, 255, 255), 1, 1, 0.3) end
				end
				if typeof(mv) == "table" and mv.m == player.Character then flashNote("MIRROR MODE! you got flipped") end
			end
		end
	elseif kind == "nutsToss" then -- v179 Acorn
		local char, from, victim, T, dur = a[1], a[2], a[3], a[4] or 0.35, a[5] or 4
		local vr = victim and victim:FindFirstChild("HumanoidRootPart")
		if typeof(from) == "Vector3" and vr then
			sound("Throw", from, 1.1)
			local tpl = ItemSystem:FindFirstChild("Assets") and ItemSystem.Assets:FindFirstChild("Acorn")
			local pr = tpl and tpl:Clone()
			if pr then
				pcall(function() pr:ScaleTo(5) end)
				for _, q in ipairs(pr:GetDescendants()) do if q:IsA("BasePart") then q.Anchored = true q.CanCollide = false q.CanQuery = false q.CanTouch = false end end
				pr.Parent = workspace
				Debris:AddItem(pr, T + 0.3)
				task.spawn(function()
					local t0 = os.clock()
					while pr.Parent do
						local k = math.clamp((os.clock() - t0) / T, 0, 1)
						local pos = from:Lerp(vr.Parent and vr.Position or from, k) + Vector3.new(0, math.sin(k * math.pi) * 4, 0)
						pr:PivotTo(CFrame.new(pos) * CFrame.Angles((os.clock() - t0) * 10, 0, 0))
						if k >= 1 then pr:Destroy() break end
						task.wait()
					end
				end)
			end
			-- the squirrel: a little brown critter that scurries after them
			task.delay(T, function()
				if not vr.Parent then return end
				-- v180: a proper little squirrel (body, head, ears, eyes, nose, big curled tail), facing the one it chases
				local sq = Instance.new("Model") sq.Name = "SOPSquirrel"
				local BR, LB, DK = Color3.fromRGB(150, 90, 45), Color3.fromRGB(190, 125, 70), Color3.fromRGB(30, 22, 18)
				local bits = {} -- { part, offset CFrame in the squirrel's own frame (facing -Z) }
				local function bit(shape, size, color, off)
					local q = Instance.new("Part") q.Shape = shape q.Size = size q.Color = color
					q.Anchored = true q.CanCollide = false q.CanQuery = false q.CanTouch = false q.CastShadow = false q.Material = Enum.Material.SmoothPlastic q.Parent = sq
					table.insert(bits, { q, off })
				end
				bit(Enum.PartType.Ball, Vector3.new(1.1, 1.1, 1.1), BR, CFrame.new(0, 0.55, 0))
				bit(Enum.PartType.Ball, Vector3.new(0.8, 0.8, 0.8), BR, CFrame.new(0, 1.1, -0.55))
				bit(Enum.PartType.Ball, Vector3.new(0.6, 0.6, 0.6), LB, CFrame.new(0, 0.45, -0.35))
				bit(Enum.PartType.Ball, Vector3.new(0.28, 0.28, 0.28), BR, CFrame.new(-0.25, 1.5, -0.5))
				bit(Enum.PartType.Ball, Vector3.new(0.28, 0.28, 0.28), BR, CFrame.new(0.25, 1.5, -0.5))
				bit(Enum.PartType.Ball, Vector3.new(0.16, 0.16, 0.16), DK, CFrame.new(-0.2, 1.2, -0.9))
				bit(Enum.PartType.Ball, Vector3.new(0.16, 0.16, 0.16), DK, CFrame.new(0.2, 1.2, -0.9))
				bit(Enum.PartType.Ball, Vector3.new(0.14, 0.14, 0.14), Color3.fromRGB(240, 120, 140), CFrame.new(0, 1.05, -0.95))
				bit(Enum.PartType.Ball, Vector3.new(0.9, 0.9, 0.9), LB, CFrame.new(0, 0.9, 0.75))
				bit(Enum.PartType.Ball, Vector3.new(0.95, 0.95, 0.95), LB, CFrame.new(0, 1.7, 0.85))
				bit(Enum.PartType.Ball, Vector3.new(0.7, 0.7, 0.7), BR, CFrame.new(0, 2.25, 0.55))
				sq.Parent = workspace
				Debris:AddItem(sq, dur + 0.3)
				local t0 = os.clock()
				while sq.Parent and vr.Parent and os.clock() - t0 < dur do
					local lk = vr.CFrame.LookVector
					local f = Vector3.new(lk.X, 0, lk.Z)
					f = f.Magnitude > 0.1 and f.Unit or Vector3.new(0, 0, -1)
					local behind = vr.Position - f * 2.4 - Vector3.new(0, 3, 0)
					local hop = math.abs(math.sin((os.clock() - t0) * 12)) * 0.6
					local base = CFrame.lookAt(behind + Vector3.new(0, hop, 0), behind + Vector3.new(0, hop, 0) + f)
					for _, b in ipairs(bits) do b[1].CFrame = base * b[2] end
					task.wait()
				end
				if sq.Parent then sq:Destroy() end
			end)
		end
		if victim == player.Character then flashNote("NUTS! a squirrel is after you") end
	elseif kind == "nutsNip" then
		local victim, pos = a[1], a[2]
		if typeof(pos) == "Vector3" then sound("Squeak", pos, 1.4) burst(pos - Vector3.new(0, 2.4, 0), Color3.fromRGB(150, 90, 45), 6, 6, 0.3) end
	elseif kind == "nutsMiss" or kind == "burgerMiss" then
		local char, pos = a[1], a[2]
		if typeof(pos) == "Vector3" then burst(pos, Color3.fromRGB(200, 200, 210), 8, 5, 0.4) end
		if char == player.Character then flashNote("nobody close enough") end
	elseif kind == "burgerLayer" then -- v179 Burger: stack attack
		local char, from, victim, k = a[1], a[2], a[3], a[4] or 1
		local vr = victim and victim:FindFirstChild("HumanoidRootPart")
		if typeof(from) == "Vector3" and vr then
			local cols = { Color3.fromRGB(215, 150, 70), Color3.fromRGB(110, 60, 35), Color3.fromRGB(255, 200, 50), Color3.fromRGB(220, 60, 50), Color3.fromRGB(90, 190, 70), Color3.fromRGB(225, 160, 80) }
			sound("Throw", from, 1 + k * 0.08)
			-- v180: the real burger layer flies (bun, patty, cheese, tomato, lettuce, top bun), spinning flat like a frisbee
			local names = { { "Burger_BunBottom" }, { "Burger_Patty" }, { "Burger_Cheese" }, { "Burger_Tomato" }, { "Burger_Lettuce" }, { "Burger_BunTop", "Burger_Seeds" } }
			local tpl = ItemSystem:FindFirstChild("Assets") and ItemSystem.Assets:FindFirstChild("Burger")
			local p = tpl and tpl:Clone()
			if p then
				local keep = {}
				for _, nm in ipairs(names[k] or names[1]) do keep[nm] = true end
				for _, q in ipairs(p:GetDescendants()) do if q:IsA("BasePart") and not keep[q.Name] then q:Destroy() end end
				pcall(function() p:ScaleTo(7) end)
				for _, q in ipairs(p:GetDescendants()) do if q:IsA("BasePart") then q.Anchored = true q.CanCollide = false q.CanQuery = false q.CanTouch = false end end
			else
				p = Instance.new("Model")
				local c = Instance.new("Part") c.Shape = Enum.PartType.Cylinder c.Size = Vector3.new(0.5, 2.2, 2.2) c.Color = cols[k] or cols[1]
				c.Anchored = true c.CanCollide = false c.CanQuery = false c.CanTouch = false c.Material = Enum.Material.SmoothPlastic c.CFrame = CFrame.Angles(0, 0, math.pi / 2) c.Parent = p
			end
			p.Parent = workspace
			Debris:AddItem(p, 0.5)
			task.spawn(function()
				local t0 = os.clock()
				local start = from + Vector3.new(0, 1, 0)
				while p.Parent do
					local kk = math.clamp((os.clock() - t0) / 0.15, 0, 1)
					local pos = start:Lerp(vr.Parent and vr.Position or start, kk) + Vector3.new(0, math.sin(kk * math.pi) * 1.5, 0)
					pcall(function() p:PivotTo(CFrame.new(pos) * CFrame.Angles(0, (os.clock() - t0) * 25, 0)) end)
					if kk >= 1 then p:Destroy() break end
					task.wait()
				end
			end)
		end
	elseif kind == "burgerHit" then
		local victim, pos, k, slam = a[1], a[2], a[3] or 1, a[4]
		if typeof(pos) == "Vector3" then
			sound(slam and "Pow" or "Splat", pos, slam and 0.9 or 1 + k * 0.1)
			burst(pos, slam and Color3.fromRGB(255, 220, 120) or Color3.fromRGB(230, 160, 80), slam and 26 or 6, slam and 18 or 6, 0.4)
		end
	elseif kind == "pianoOn" then -- v181 Piano: glissando keys on the floor
		local m, pos, dir, L, W, n = a[1], a[2], a[3], a[4] or 22, a[5] or 4, a[6] or 8
		if typeof(pos) == "Vector3" and typeof(dir) == "Vector3" then
			local f = Instance.new("Folder") f.Name = "SOPKeys"
			local kl = L / n
			local rp = RaycastParams.new() rp.FilterType = Enum.RaycastFilterType.Exclude
			local ex = { } if typeof(m) == "Instance" then table.insert(ex, m) end
			for _, pl in ipairs(Players:GetPlayers()) do if pl.Character then table.insert(ex, pl.Character) end end
			rp.FilterDescendantsInstances = ex
			for k = 1, n do
				local c = pos + dir * ((k - 0.5) * kl)
				local hit = Workspace:Raycast(c + Vector3.new(0, 4, 0), Vector3.new(0, -14, 0), rp)
				local y = hit and hit.Position.Y or (pos.Y - 2.5)
				local key = Instance.new("Part") key.Name = "Key" .. k
				key.Size = Vector3.new(W * 2, 0.2, kl - 0.25)
				key.CFrame = CFrame.lookAt(Vector3.new(c.X, y + 0.12, c.Z), Vector3.new(c.X, y + 0.12, c.Z) + dir)
				key.Color = Color3.fromRGB(250, 248, 240) key.Material = Enum.Material.SmoothPlastic
				key.Anchored = true key.CanCollide = false key.CanQuery = false key.CanTouch = false key.CastShadow = false key.Transparency = 0.15
				key.Parent = f
				local bk = Instance.new("Part") bk.Name = "Seam"
				bk.Size = Vector3.new(W * 2, 0.24, 0.22)
				bk.CFrame = key.CFrame * CFrame.new(0, 0.02, kl / 2 - 0.1)
				bk.Color = Color3.fromRGB(30, 30, 36) bk.Material = Enum.Material.SmoothPlastic
				bk.Anchored = true bk.CanCollide = false bk.CanQuery = false bk.CanTouch = false bk.CastShadow = false
				bk.Parent = f
			end
			f.Parent = Workspace
			if typeof(m) == "Instance" then f:SetAttribute("PianoOf", m:GetFullName()) local o = Instance.new("ObjectValue") o.Name = "SOPKeysRef" o.Value = f o.Parent = m end
			Debris:AddItem(f, 9.5)
			sound("Drum", pos, 0.6)
		end
	elseif kind == "pianoKey" then
		local m, pos, dir, k = a[1], a[2], a[3], a[4] or 1
		local ref = typeof(m) == "Instance" and m:FindFirstChild("SOPKeysRef")
		local f = ref and ref.Value
		local key = f and f:FindFirstChild("Key" .. k)
		local cols = { Color3.fromRGB(240, 70, 70), Color3.fromRGB(255, 150, 50), Color3.fromRGB(255, 220, 60), Color3.fromRGB(90, 210, 90), Color3.fromRGB(70, 200, 230), Color3.fromRGB(70, 140, 255), Color3.fromRGB(150, 110, 255), Color3.fromRGB(255, 100, 200) }
		if key then
			key.Color = cols[k] or cols[1] key.Material = Enum.Material.Neon
			key.CFrame = key.CFrame * CFrame.new(0, -0.08, 0)
			burst(key.Position + Vector3.new(0, 0.4, 0), cols[k] or cols[1], 6, 6, 0.4)
			local s = Defs.Sounds["Squeak"]
			if s then
				local snd = Instance.new("Sound") snd.SoundId = s.id snd.Volume = (s.vol or 0.5) * 0.7 snd.PlaybackSpeed = 0.6 + k * 0.12
				snd.RollOffMaxDistance = 140 snd.Parent = key snd:Play() Debris:AddItem(snd, 2)
			end
			task.delay(0.22, function()
				if key.Parent then key.Color = Color3.fromRGB(250, 248, 240) key.Material = Enum.Material.SmoothPlastic key.CFrame = key.CFrame * CFrame.new(0, 0.08, 0) end
			end)
		end
	elseif kind == "pianoRide" then
		local victim, pos = a[1], a[2]
		if typeof(pos) == "Vector3" then sound("Boing", pos, 0.6) end
		if victim == player.Character then flashNote("GLISSANDO! you're surfing the keys") end
	elseif kind == "tacoBite" then -- v181 Taco: too spicy
		local char, from, victim, T, fuse = a[1], a[2], a[3], a[4] or 0.35, a[5] or 1.5
		local vr = victim and victim:FindFirstChild("HumanoidRootPart")
		if typeof(from) == "Vector3" and vr then
			sound("Throw", from, 1)
			local tpl = ItemSystem:FindFirstChild("Assets") and ItemSystem.Assets:FindFirstChild("Taco")
			local pr = tpl and tpl:Clone()
			if pr then
				pcall(function() pr:ScaleTo(5) end)
				for _, q in ipairs(pr:GetDescendants()) do if q:IsA("BasePart") then q.Anchored = true q.CanCollide = false q.CanQuery = false q.CanTouch = false end end
				pr.Parent = Workspace
				Debris:AddItem(pr, T + 0.3)
				task.spawn(function()
					local t0 = os.clock()
					while pr.Parent do
						local k = math.clamp((os.clock() - t0) / T, 0, 1)
						local p = from:Lerp(vr.Parent and vr.Position or from, k) + Vector3.new(0, math.sin(k * math.pi) * 4, 0)
						pcall(function() pr:PivotTo(CFrame.new(p) * CFrame.Angles(0, (os.clock() - t0) * 12, 0)) end)
						if k >= 1 then pr:Destroy() break end
						task.wait()
					end
				end)
			end
			local head = victim:FindFirstChild("Head")
			task.delay(T, function()
				if not head or not head.Parent then return end
				sound("Squeak", head, 0.8)
				local g = Instance.new("BillboardGui") g.Size = UDim2.fromOffset(130, 44) g.StudsOffset = Vector3.new(0, 3, 0) g.AlwaysOnTop = true g.MaxDistance = 140
				local tl = Instance.new("TextLabel") tl.Size = UDim2.fromScale(1, 1) tl.BackgroundTransparency = 1 tl.Text = "SPICY..." tl.TextColor3 = Color3.fromRGB(255, 120, 40)
				tl.TextStrokeTransparency = 0 tl.TextScaled = true tl.Font = Enum.Font.GothamBlack tl.Parent = g
				g.Adornee = head g.Parent = head
				Debris:AddItem(g, fuse + 0.2)
				local t0 = os.clock()
				while head.Parent and os.clock() - t0 < fuse do
					local k = (os.clock() - t0) / fuse
					tl.Text = k < 0.5 and "SPICY..." or (k < 0.8 and "HOT! HOT!" or "AAAAH!")
					tl.TextColor3 = Color3.fromRGB(255, math.floor(160 - 120 * k), 40)
					burst(head.Position + Vector3.new(0, 0.9, 0), Color3.fromRGB(230, 230, 230), 2, 3, 0.5)
					task.wait(0.15)
				end
			end)
		end
		if victim == player.Character then flashNote("TOO SPICY! you're about to breathe fire") end
	elseif kind == "tacoFire" then
		local victim, c, f, R = a[1], a[2], a[3], a[4] or 12
		if typeof(c) == "Vector3" and typeof(f) == "Vector3" then
			sound("Fire", c, 1.2) sound("Boom", c, 0.6)
			local head = victim and victim:FindFirstChild("Head")
			local mouth = head and head.Position or (c + Vector3.new(0, 1.5, 0))
			for k = 1, 10 do
				local p = mouth + f * (k * R / 10) + Vector3.new(0, -k * 0.12, 0)
				local col = k < 4 and Color3.fromRGB(255, 230, 90) or (k < 7 and Color3.fromRGB(255, 140, 40) or Color3.fromRGB(230, 60, 30))
				task.delay(k * 0.02, function() burst(p, col, 6 + k, 6 + k, 0.5 + k * 0.08) end)
			end
			burst(c, Color3.fromRGB(120, 120, 120), 14, 10, 0.6)
		end
		if victim == player.Character then flashNote("FIRE BREATH! the recoil got you") end
	elseif kind == "tacoMiss" or kind == "knotMiss" or kind == "bellowsMiss" then
		local char, pos = a[1], a[2]
		if typeof(pos) == "Vector3" then burst(pos, Color3.fromRGB(200, 200, 210), 8, 5, 0.4) end
		if char == player.Character then flashNote("nobody close enough") end
	elseif kind == "filletDash" then -- v181 Sushi: fillet
		local char, A, B, hits = a[1], a[2], a[3], a[4] or 0
		if typeof(A) == "Vector3" and typeof(B) == "Vector3" then
			sound("Whoosh", A, 1.2)
			if hits > 0 then sound("SwordHit", B, 1) end
			local d = B - A
			if d.Magnitude > 0.5 then
				local slash = Instance.new("Part") slash.Size = Vector3.new(0.15, 2.6, d.Magnitude)
				slash.CFrame = CFrame.lookAt((A + B) / 2, B) slash.Color = Color3.fromRGB(235, 245, 255) slash.Material = Enum.Material.Neon
				slash.Anchored = true slash.CanCollide = false slash.CanQuery = false slash.CanTouch = false slash.CastShadow = false slash.Parent = Workspace
				TweenService:Create(slash, TweenInfo.new(0.35), { Transparency = 1, Size = Vector3.new(0.05, 0.4, d.Magnitude) }):Play()
				Debris:AddItem(slash, 0.4)
				for k = 0, 4 do burst(A:Lerp(B, k / 4), Color3.fromRGB(255, 150, 110), 3, 6, 0.35) end
			end
		end
		if char == player.Character and hits > 0 then flashNote(("FILLET! %d sliced"):format(hits)) end
	elseif kind == "knotOn" then -- v181 Pretzel: tied in a knot
		local char, A, B, post, dur = a[1], a[2], a[3], a[4], a[5] or 6
		local ra = A and A:FindFirstChild("HumanoidRootPart")
		local rb = B and B:FindFirstChild("HumanoidRootPart")
		if ra then
			sound("Chain", ra, 1)
			local a0 = Instance.new("Attachment") a0.Parent = ra
			local a1 = Instance.new("Attachment")
			local anchor
			if rb then a1.Parent = rb else
				anchor = Instance.new("Part") anchor.Size = Vector3.new(0.6, 3, 0.6) anchor.Anchored = true anchor.CanCollide = false anchor.CanQuery = false anchor.CanTouch = false
				anchor.Color = Color3.fromRGB(150, 95, 45) anchor.Material = Enum.Material.Wood
				anchor.CFrame = CFrame.new(typeof(post) == "Vector3" and post + Vector3.new(0, 1.5, 0) or ra.Position) anchor.Parent = Workspace
				a1.Parent = anchor
				Debris:AddItem(anchor, dur + 0.2)
			end
			local beam = Instance.new("Beam") beam.Attachment0 = a0 beam.Attachment1 = a1
			beam.Width0 = 0.45 beam.Width1 = 0.45 beam.FaceCamera = true beam.Segments = 12 beam.CurveSize0 = 1.5 beam.CurveSize1 = -1.5
			beam.Color = ColorSequence.new(Color3.fromRGB(190, 120, 50)) beam.LightEmission = 0.1 beam.Parent = ra
			Debris:AddItem(beam, dur) Debris:AddItem(a0, dur) Debris:AddItem(a1, dur)
			beam.Name = "SOPKnotBeam"
			-- v183: a big salty pretzel sits at the knot in the middle of the rope
			local tpl = ItemSystem:FindFirstChild("Assets") and ItemSystem.Assets:FindFirstChild("Pretzel")
			local pz = tpl and tpl:Clone()
			if pz then
				pcall(function() pz:ScaleTo(7) end)
				for _, q in ipairs(pz:GetDescendants()) do if q:IsA("BasePart") then q.Anchored = true q.CanCollide = false q.CanQuery = false q.CanTouch = false q.CastShadow = false end end
				pz.Parent = Workspace
				Debris:AddItem(pz, dur)
			end
			task.spawn(function()
				local t0 = os.clock()
				local nextSalt = 0
				while beam.Parent and os.clock() - t0 < dur do
					local mid = a0.WorldPosition:Lerp(a1.WorldPosition, 0.5)
					if pz and pz.Parent then pcall(function() pz:PivotTo(CFrame.new(mid + Vector3.new(0, 0.6 + math.sin(os.clock() * 4) * 0.25, 0)) * CFrame.Angles(0, os.clock() * 1.5, 0)) end) end
					if os.clock() >= nextSalt then nextSalt = os.clock() + 0.2 burst(a0.WorldPosition:Lerp(a1.WorldPosition, math.random()), Color3.fromRGB(255, 255, 255), 1, 1, 0.25) end -- salt crystals
					task.wait()
				end
				if pz and pz.Parent then pz:Destroy() end
			end)
		end
		if A == player.Character or B == player.Character then flashNote("TIED IN A KNOT! you can't get away from each other") end
	elseif kind == "knotTug" then
		local m = a[1]
		local r = m and m:FindFirstChild("HumanoidRootPart")
		if r then sound("Whip", r, 0.8) burst(r.Position, Color3.fromRGB(190, 120, 50), 5, 6, 0.4) end
	elseif kind == "knotOff" then
		local char, A = a[1], a[2]
		local ra = A and A:FindFirstChild("HumanoidRootPart")
		local b = ra and ra:FindFirstChild("SOPKnotBeam") if b then b:Destroy() end
	elseif kind == "bellowsPump" then -- v181 Bellows: raspberry
		local char, victim, pump, zip = a[1], a[2], a[3] or 1.6, a[4] or 1.6
		local cr = char and char:FindFirstChild("HumanoidRootPart")
		local vr = victim and victim:FindFirstChild("HumanoidRootPart")
		if vr then
			-- a puffy see-through balloon round them that grows while they're pumped up
			local b = Instance.new("Part") b.Shape = Enum.PartType.Ball b.Name = "SOPPuffBall"
			b.Size = Vector3.new(3, 3, 3) b.Color = Color3.fromRGB(255, 120, 160) b.Material = Enum.Material.SmoothPlastic b.Transparency = 0.6
			b.Anchored = false b.CanCollide = false b.CanQuery = false b.CanTouch = false b.Massless = true b.CastShadow = false
			b.CFrame = vr.CFrame b.Parent = victim
			local w = Instance.new("WeldConstraint") w.Part0 = vr w.Part1 = b w.Parent = b
			TweenService:Create(b, TweenInfo.new(pump, Enum.EasingStyle.Quad), { Size = Vector3.new(7.5, 7.5, 7.5) }):Play()
			Debris:AddItem(b, pump + zip + 0.3)
			task.spawn(function()
				local t0 = os.clock()
				while vr.Parent and os.clock() - t0 < pump do
					sound("Wind", vr, 0.5)
					if cr then burst(cr.Position:Lerp(vr.Position, 0.5), Color3.fromRGB(230, 240, 255), 4, 8, 0.4) end
					task.wait(0.4)
				end
			end)
		end
		if victim == player.Character then flashNote("RASPBERRY! you're being pumped full of air") end
	elseif kind == "bellowsZip" then
		local victim, pos = a[1], a[2]
		if typeof(pos) == "Vector3" then sound("Whoosh", pos, 1.2) sound("Squeak", pos, 1) end
		local vr = victim and victim:FindFirstChild("HumanoidRootPart")
		local b = victim and victim:FindFirstChild("SOPPuffBall")
		if b then TweenService:Create(b, TweenInfo.new(1.6), { Size = Vector3.new(2, 2, 2) }):Play() end
		if vr then
			task.spawn(function()
				local t0 = os.clock()
				while vr.Parent and os.clock() - t0 < 1.6 do burst(vr.Position, Color3.fromRGB(240, 240, 255), 3, 4, 0.5) task.wait(0.08) end
			end)
		end
		if victim == player.Character then flashNote("PFFFRRRT! zipping around like a balloon") end
	elseif kind == "bellowsDone" then
		local victim = a[1]
		local b = victim and victim:FindFirstChild("SOPPuffBall") if b then b:Destroy() end
	elseif kind == "melodyOn" then -- v182 Flute: melody line
		local char, dur, linger = a[1], a[2] or 6, a[3] or 2
		local r = char and char:FindFirstChild("HumanoidRootPart")
		if r then
			sound("Wind", r, 0.8)
			local f = Instance.new("Folder") f.Name = "SOPMelodyLine" f.Parent = Workspace
			local o = char:FindFirstChild("SOPMelodyRef") or Instance.new("ObjectValue") o.Name = "SOPMelodyRef" o.Value = f o.Parent = char
			f:SetAttribute("Last", r.Position - Vector3.new(0, 2.5, 0))
			Debris:AddItem(f, dur + linger + 1)
			task.spawn(function()
				local t0 = os.clock()
				while r.Parent and os.clock() - t0 < dur do
					burst(r.Position + Vector3.new(0, 1.2, -0.5), Color3.fromRGB(200, 220, 255), 1, 3, 0.4)
					task.wait(0.25)
				end
			end)
		end
	elseif kind == "melodyPt" then
		local char, p, n = a[1], a[2], a[3] or 1
		local o = char and char:FindFirstChild("SOPMelodyRef")
		local f = o and o.Value
		if f and f.Parent and typeof(p) == "Vector3" then
			local last = f:GetAttribute("Last") or p
			local cols = { Color3.fromRGB(255, 90, 90), Color3.fromRGB(255, 170, 60), Color3.fromRGB(255, 230, 70), Color3.fromRGB(90, 220, 110), Color3.fromRGB(80, 190, 255), Color3.fromRGB(170, 120, 255) }
			local d = p - last
			if d.Magnitude > 0.2 then
				local seg = Instance.new("Part") seg.Size = Vector3.new(1.4, 0.15, d.Magnitude + 0.3)
				seg.CFrame = CFrame.lookAt((p + last) / 2 + Vector3.new(0, 0.1, 0), p + Vector3.new(0, 0.1, 0))
				seg.Color = cols[(n % #cols) + 1] seg.Material = Enum.Material.Neon seg.Transparency = 0.25
				seg.Anchored = true seg.CanCollide = false seg.CanQuery = false seg.CanTouch = false seg.CastShadow = false seg.Parent = f
			end
			if n % 2 == 0 then
				local nb = Instance.new("Part") nb.Size = Vector3.new(0.2, 0.2, 0.2) nb.Transparency = 1 nb.Anchored = true nb.CanCollide = false nb.CanQuery = false nb.CanTouch = false
				nb.CFrame = CFrame.new(p + Vector3.new(0, 1.2, 0)) nb.Parent = f
				local g = Instance.new("BillboardGui") g.Size = UDim2.fromOffset(40, 40) g.AlwaysOnTop = false g.MaxDistance = 120 g.Adornee = nb g.Parent = nb
				local tl = Instance.new("TextLabel") tl.Size = UDim2.fromScale(1, 1) tl.BackgroundTransparency = 1 tl.Text = (n % 4 == 0) and "♫" or "♪" tl.TextScaled = true
				tl.TextColor3 = cols[(n % #cols) + 1] tl.TextStrokeTransparency = 0 tl.Font = Enum.Font.GothamBlack tl.Parent = g
			end
			f:SetAttribute("Last", p)
		end
	elseif kind == "melodyRide" then
		local victim, pos = a[1], a[2]
		if typeof(pos) == "Vector3" then sound("Whoosh", pos, 0.7) end
		if victim == player.Character then flashNote("MELODY LINE! you're being swept back along it") end
	elseif kind == "melodyFling" then
		local victim, pos = a[1], a[2]
		if typeof(pos) == "Vector3" then sound("Boing", pos, 1) burst(pos, Color3.fromRGB(200, 220, 255), 18, 14, 0.5) end
	elseif kind == "melodyOff" then
		local char = a[1]
		local o = char and char:FindFirstChild("SOPMelodyRef")
		local f = o and o.Value
		if f then
			for _, q in ipairs(f:GetDescendants()) do if q:IsA("BasePart") and q.Transparency < 1 then TweenService:Create(q, TweenInfo.new(0.5), { Transparency = 1 }):Play() end end
			Debris:AddItem(f, 0.6)
		end
		if o then o:Destroy() end
	elseif kind == "germOn" then -- v182 Microscope: outbreak
		local m, pos = a[1], a[2]
		if typeof(pos) == "Vector3" then sound("Zap", pos, 0.6) ringFx(pos + Vector3.new(0, 0.2, 0), Color3.fromRGB(120, 230, 120), 1, 16, 0.5) end
		-- v183: the lamp glows germ-green and pulses, with little green spores floating up off the slide
		if typeof(m) == "Instance" then
			local light, slide
			for _, q in ipairs(m:GetDescendants()) do
				if q:IsA("BasePart") then if q.Name == "Microscope_Light" then light = q elseif q.Name == "Microscope_Slide" then slide = q end end
			end
			if light then light.Color = Color3.fromRGB(120, 255, 120) local pl = Instance.new("PointLight") pl.Color = Color3.fromRGB(120, 255, 120) pl.Range = 10 pl.Brightness = 2 pl.Parent = light end
			task.spawn(function()
				local t0 = os.clock()
				while m.Parent and os.clock() - t0 < (a[3] or 14) do
					if light and light.Parent then light.Transparency = 0.15 + 0.35 * (0.5 + 0.5 * math.sin(os.clock() * 5)) end
					local sp = slide and slide.Parent and slide.Position or (typeof(pos) == "Vector3" and pos + Vector3.new(0, 2, 0))
					if sp then burst(sp + Vector3.new(0, 0.4, 0), Color3.fromRGB(130, 235, 100), 1, 2, 0.35) end
					task.wait(0.15)
				end
			end)
		end
	elseif kind == "germInfect" then
		local victim, from, dur = a[1], a[2], a[3] or 5
		local head = victim and victim:FindFirstChild("Head")
		if head then
			sound("Squeak", head, 0.6)
			if typeof(from) == "Vector3" then for k = 1, 5 do burst(from:Lerp(head.Position, k / 6), Color3.fromRGB(110, 220, 90), 2, 2, 0.4) end end
			local g = Instance.new("BillboardGui") g.Name = "SOPGermTag" g.Size = UDim2.fromOffset(110, 40) g.StudsOffset = Vector3.new(0, 3, 0) g.AlwaysOnTop = true g.MaxDistance = 140
			local tl = Instance.new("TextLabel") tl.Size = UDim2.fromScale(1, 1) tl.BackgroundTransparency = 1 tl.Text = "SICK!" tl.TextColor3 = Color3.fromRGB(130, 230, 90)
			tl.TextStrokeTransparency = 0 tl.TextScaled = true tl.Font = Enum.Font.GothamBlack tl.Parent = g
			g.Adornee = head g.Parent = head
			Debris:AddItem(g, dur)
			task.spawn(function()
				local t0 = os.clock()
				while g.Parent and os.clock() - t0 < dur do burst(head.Position + Vector3.new(math.random() - 0.5, 0.6, math.random() - 0.5), Color3.fromRGB(120, 220, 80), 2, 2, 0.5) task.wait(0.3) end
			end)
		end
		if victim == player.Character then flashNote("you caught a GERM! keep away from the others") end
	elseif kind == "germCough" then
		local victim, pos = a[1], a[2]
		if typeof(pos) == "Vector3" then sound("Pow", pos, 0.5) burst(pos + Vector3.new(0, 1.4, 0), Color3.fromRGB(150, 230, 110), 12, 9, 0.5) end
		local head = victim and victim:FindFirstChild("Head")
		local tag = head and head:FindFirstChild("SOPGermTag")
		local tl = tag and tag:FindFirstChildOfClass("TextLabel")
		if tl then tl.Text = "ACHOO!" task.delay(0.4, function() if tl.Parent then tl.Text = "SICK!" end end) end
	elseif kind == "germCured" then
		local victim = a[1]
		local head = victim and victim:FindFirstChild("Head")
		local tag = head and head:FindFirstChild("SOPGermTag") if tag then tag:Destroy() end
	elseif kind == "palmOn" then -- v182 Coconut: palm tree
		local char, base, life = a[1], a[2], a[3] or 8
		if typeof(base) == "Vector3" then
			sound("Whoosh", base, 0.8)
			local tree = Instance.new("Model") tree.Name = "SOPPalm"
			local parts = {}
			local function pp(size, color, cf, mat, shape)
				local q = Instance.new("Part") q.Size = size q.Color = color q.Material = mat or Enum.Material.SmoothPlastic
				if shape then q.Shape = shape end
				q.Anchored = true q.CanCollide = false q.CanQuery = false q.CanTouch = false q.Parent = tree
				table.insert(parts, { q, cf })
			end
			for k = 0, 5 do pp(Vector3.new(1.1 - k * 0.08, 1.75, 1.1 - k * 0.08), (k % 2 == 0) and Color3.fromRGB(150, 100, 55) or Color3.fromRGB(125, 82, 45), CFrame.new(k * 0.18, 0.9 + k * 1.7, 0) * CFrame.Angles(0, 0, -0.06 * k), Enum.Material.Wood) end
			local top = Vector3.new(1.0, 11, 0)
			for k = 1, 7 do
				local ang = k / 7 * math.pi * 2
				pp(Vector3.new(0.3, 5.2, 1.5), Color3.fromRGB(60 + k * 6, 170, 60), CFrame.new(top) * CFrame.Angles(0, ang, 0) * CFrame.new(0, 0, -2.2) * CFrame.Angles(math.rad(-65), 0, 0) * CFrame.Angles(0, 0, math.pi / 2), Enum.Material.Grass)
			end
			for k = 1, 3 do pp(Vector3.new(1, 1, 1), Color3.fromRGB(110, 70, 40), CFrame.new(top + Vector3.new(math.cos(k * 2.1) * 0.7, -0.8, math.sin(k * 2.1) * 0.7)), nil, Enum.PartType.Ball) end
			tree.Parent = Workspace
			Debris:AddItem(tree, life + 0.5)
			task.spawn(function()
				local t0 = os.clock()
				while tree.Parent do
					local k = math.clamp((os.clock() - t0) / 0.6, 0.05, 1)
					local sway = math.sin(os.clock() * 2) * 0.03
					local cf0 = CFrame.new(base) * CFrame.Angles(sway, 0, sway)
					for _, q in ipairs(parts) do q[1].CFrame = cf0 * CFrame.new(q[2].Position * k) * (q[2] - q[2].Position) end
					if os.clock() - t0 > life then break end
					task.wait()
				end
			end)
		end
	elseif kind == "palmDrop" then
		local base, victim, T = a[1], a[2], a[3] or 0.35
		local vr = victim and victim:FindFirstChild("HumanoidRootPart")
		if typeof(base) == "Vector3" and vr then
			local tpl = ItemSystem:FindFirstChild("Assets") and ItemSystem.Assets:FindFirstChild("Coconut")
			local pr = tpl and tpl:Clone()
			if pr then
				pcall(function() pr:ScaleTo(5) end)
				for _, q in ipairs(pr:GetDescendants()) do if q:IsA("BasePart") then q.Anchored = true q.CanCollide = false q.CanQuery = false q.CanTouch = false end end
				pr.Parent = Workspace
				Debris:AddItem(pr, T + 0.3)
				local from = base + Vector3.new(1, 10, 0)
				task.spawn(function()
					local t0 = os.clock()
					while pr.Parent do
						local k = math.clamp((os.clock() - t0) / T, 0, 1)
						local goal = vr.Parent and (vr.Position + Vector3.new(0, 2, 0)) or from
						pcall(function() pr:PivotTo(CFrame.new(from:Lerp(goal, k * k)) * CFrame.Angles(os.clock() * 8, 0, 0)) end)
						if k >= 1 then pr:Destroy() sound("Pan", goal, 1) burst(goal, Color3.fromRGB(255, 240, 120), 10, 8, 0.4) break end
						task.wait()
					end
				end)
			end
		end
		if victim == player.Character then flashNote("BONK! coconut") end
	elseif kind == "palmOff" then
		-- (the tree times out on its own)
	elseif kind == "stackGrow" then -- v182 Waffle: short stack
		local victim, foot, k, each = a[1], a[2], a[3] or 1, a[4] or 1.6
		if typeof(foot) == "Vector3" and typeof(victim) == "Instance" then
			local ref = victim:FindFirstChild("SOPStackRef")
			local f = ref and ref.Value
			if not f then
				f = Instance.new("Folder") f.Name = "SOPStack" f.Parent = Workspace
				ref = Instance.new("ObjectValue") ref.Name = "SOPStackRef" ref.Value = f ref.Parent = victim
				Debris:AddItem(f, 5) Debris:AddItem(ref, 5)
			end
			local tpl = ItemSystem:FindFirstChild("Assets") and ItemSystem.Assets:FindFirstChild("Waffle")
			local w = tpl and tpl:Clone()
			if w then
				pcall(function() w:ScaleTo(14) end)
				for _, q in ipairs(w:GetDescendants()) do if q:IsA("BasePart") then q.Anchored = true q.CanCollide = false q.CanQuery = false q.CanTouch = false end end
				pcall(function() w:PivotTo(CFrame.new(foot + Vector3.new(0, (k - 0.5) * each, 0)) * CFrame.Angles(math.pi / 2, k * 0.4, 0)) end)
				w.Parent = f
			end
			sound("Boing", foot, 0.5 + k * 0.1)
			burst(foot + Vector3.new(0, k * each, 0), Color3.fromRGB(240, 190, 90), 8, 6, 0.4)
		end
		if victim == player.Character and k == 1 then flashNote("SHORT STACK! you're going up...") end
	elseif kind == "stackTopple" then
		local victim, foot = a[1], a[2]
		local ref = typeof(victim) == "Instance" and victim:FindFirstChild("SOPStackRef")
		local f = ref and ref.Value
		if typeof(foot) == "Vector3" then sound("Whoosh", foot, 1) end
		if f then
			local dir = math.random() * math.pi * 2
			for _, w in ipairs(f:GetChildren()) do
				if w:IsA("Model") then
					local cf = w:GetPivot()
					local off = Vector3.new(math.cos(dir), 0, math.sin(dir)) * (cf.Position.Y - (typeof(foot) == "Vector3" and foot.Y or cf.Position.Y)) * 0.8
					task.spawn(function()
						local t0 = os.clock()
						while w.Parent and os.clock() - t0 < 0.6 do
							local k = (os.clock() - t0) / 0.6
							pcall(function() w:PivotTo(cf + off * k - Vector3.new(0, 4 * k * k, 0)) end)
							task.wait()
						end
						if w.Parent then w:Destroy() end
					end)
				end
			end
			Debris:AddItem(f, 0.8)
		end
		if ref then ref:Destroy() end
	elseif kind == "stackMiss" then
		local char, pos = a[1], a[2]
		if typeof(pos) == "Vector3" then burst(pos, Color3.fromRGB(200, 200, 210), 8, 5, 0.4) end
		if char == player.Character then flashNote("nobody close enough") end
	elseif kind == "tetherOn" then -- v182 Tetherball: wind up
		local m, pos, spin, r0, r1, v0, v1, h = a[1], a[2], a[3] or 6.5, a[4] or 9, a[5] or 2.5, a[6] or 18, a[7] or 34, a[8] or 3
		if typeof(m) == "Instance" and typeof(pos) == "Vector3" then
			local ball, rope, cap
			for _, q in ipairs(m:GetDescendants()) do
				if q:IsA("BasePart") then
					if q.Name == "Tetherball_Ball" then ball = q elseif q.Name == "Tetherball_Rope" then rope = q elseif q.Name == "Tetherball_Cap" then cap = q end
				end
			end
			if ball then
				if rope then rope.LocalTransparencyModifier = 1 rope.Transparency = 1 end
				local a0 = Instance.new("Attachment") a0.Parent = cap or ball
				if not cap then a0.WorldPosition = pos + Vector3.new(0, 6, 0) end
				local a1 = Instance.new("Attachment") a1.Parent = ball
				local beam = Instance.new("Beam") beam.Attachment0 = a0 beam.Attachment1 = a1 beam.Width0 = 0.18 beam.Width1 = 0.18 beam.FaceCamera = true
				beam.Color = ColorSequence.new(Color3.fromRGB(245, 245, 245)) beam.Parent = ball
				local top = cap and cap.Position or (pos + Vector3.new(0, 6, 0))
				ball.Anchored = true
				sound("BatHit", ball, 1)
				task.spawn(function()
					local t0 = os.clock()
					local ang, last = 0, os.clock()
					while ball.Parent and os.clock() - t0 < spin do
						local now = os.clock()
						local dt = math.min(now - last, 0.1) last = now
						local k = (now - t0) / spin
						local r = r0 + (r1 - r0) * k
						local v = v0 + (v1 - v0) * k
						ang += v / r * dt
						local bp = Vector3.new(pos.X + math.cos(ang) * r, pos.Y + h, pos.Z + math.sin(ang) * r)
						ball.CFrame = CFrame.new(bp) * CFrame.Angles(0, -ang, 0)
						if math.floor(ang / (math.pi * 2)) ~= math.floor((ang - v / r * dt) / (math.pi * 2)) then sound("Whoosh", bp, 0.5 + k * 0.6) end
						if k > 0.5 and math.random() < 0.3 then burst(bp, Color3.fromRGB(255, 230, 80), 1, 1, 0.3) end
						task.wait()
					end
					if ball.Parent then ball.CFrame = CFrame.new(top + Vector3.new(0.8, -0.8, 0)) end
				end)
			end
		end
	elseif kind == "tetherHit" then
		local victim, pos = a[1], a[2]
		if typeof(pos) == "Vector3" then sound("BatHit", pos, 1) burst(pos, Color3.fromRGB(255, 230, 80), 14, 12, 0.45) end
		if victim == player.Character then flashNote("TETHERBALL! watch the swing") end
	elseif kind == "plowOn" then -- v184 Snow Shovel: plow
		local char, dur = a[1], a[2] or 4
		local r = char and char:FindFirstChild("HumanoidRootPart")
		if r then
			sound("Whoosh", r, 0.8)
			-- v186: a pile of snow builds up on the blade in front of you (bigger with every enemy plowed)
			local pile = Instance.new("Part") pile.Name = "SOPPlowSnow" pile.Shape = Enum.PartType.Ball pile.Size = Vector3.new(2.2, 2.2, 2.2)
			pile.Color = Color3.fromRGB(245, 250, 255) pile.Material = Enum.Material.Snow
			pile.Anchored = true pile.CanCollide = false pile.CanQuery = false pile.CanTouch = false pile.Parent = Workspace
			local ref = char:FindFirstChild("SOPPlowRef") or Instance.new("ObjectValue") ref.Name = "SOPPlowRef" ref.Value = pile ref.Parent = char
			Debris:AddItem(pile, dur + 0.6) Debris:AddItem(ref, dur + 0.6)
			task.spawn(function()
				local t0 = os.clock()
				local nextPuff = 0
				while r.Parent and pile.Parent and os.clock() - t0 < dur do
					local lk = r.CFrame.LookVector
					local f = Vector3.new(lk.X, 0, lk.Z)
					f = f.Magnitude > 0.1 and f.Unit or Vector3.new(0, 0, -1)
					local sz = pile.Size.X
					pile.CFrame = CFrame.new(r.Position + f * (2.2 + sz * 0.35) - Vector3.new(0, 3 - sz * 0.3, 0))
					if os.clock() >= nextPuff then nextPuff = os.clock() + 0.12 burst(pile.Position + Vector3.new(0, sz * 0.3, 0), Color3.fromRGB(245, 250, 255), 3, 5, 0.5) end
					task.wait()
				end
				if pile.Parent then
					burst(pile.Position, Color3.fromRGB(245, 250, 255), 24, 14, 0.7)
					TweenService:Create(pile, TweenInfo.new(0.4), { Size = Vector3.new(0.4, 0.4, 0.4), Transparency = 1 }):Play()
					Debris:AddItem(pile, 0.45)
				end
			end)
		end
		if char == player.Character then flashNote("PLOW! push them to the edge") end
	elseif kind == "plowGrab" then
		local victim, pos = a[1], a[2]
		if typeof(pos) == "Vector3" then sound("SnowHit", pos, 1) burst(pos, Color3.fromRGB(245, 250, 255), 14, 8, 0.6) end
		for _, pl in ipairs(Players:GetPlayers()) do
			local ref = pl.Character and pl.Character:FindFirstChild("SOPPlowRef")
			local pile = ref and ref.Value
			if pile and pile.Parent and typeof(pos) == "Vector3" and (pile.Position - pos).Magnitude < 9 then
				local s = math.min(pile.Size.X + 1.2, 6)
				TweenService:Create(pile, TweenInfo.new(0.2), { Size = Vector3.new(s, s, s) }):Play()
			end
		end
		if victim == player.Character then flashNote("PLOWED! you're stuck on the shovel") end
	elseif kind == "plowOff" then
		-- (the snow spray stops with the loop)
	elseif kind == "skateOn" then -- v184 Rollerblade: hip check
		local char, dur = a[1], a[2] or 6
		local r = char and char:FindFirstChild("HumanoidRootPart")
		if r then
			sound("Whoosh", r, 0.7)
			local cols = { Color3.fromRGB(255, 80, 160), Color3.fromRGB(80, 200, 255), Color3.fromRGB(255, 230, 60) }
			task.spawn(function()
				local t0 = os.clock()
				local k = 0
				while r.Parent and os.clock() - t0 < dur do
					k += 1
					local lk = r.CFrame.LookVector
					local sd = Vector3.new(-lk.Z, 0, lk.X)
					burst(r.Position - Vector3.new(0, 2.8, 0) + sd * 0.6, cols[(k % 3) + 1], 1, 2, 0.35)
					burst(r.Position - Vector3.new(0, 2.8, 0) - sd * 0.6, cols[((k + 1) % 3) + 1], 1, 2, 0.35)
					task.wait(0.08)
				end
			end)
		end
		if char == player.Character then flashNote("ROLLER DERBY! skate right past them") end
	elseif kind == "hipHit" then
		local char, victim, pos = a[1], a[2], a[3]
		if typeof(pos) == "Vector3" then sound("Punch", pos, 1) burst(pos, Color3.fromRGB(255, 80, 160), 14, 12, 0.45) end
		if victim == player.Character then flashNote("HIP CHECK!") end
	elseif kind == "skateOff" then
		-- (nothing to tidy)
	elseif kind == "sweetOn" then -- v184 Gumdrop: sweet spot
		local char, from, victim, T, dur = a[1], a[2], a[3], a[4] or 0.35, a[5] or 6
		local vr = victim and victim:FindFirstChild("HumanoidRootPart")
		if typeof(from) == "Vector3" and vr then
			sound("Throw", from, 1)
			local tpl = ItemSystem:FindFirstChild("Assets") and ItemSystem.Assets:FindFirstChild("Gumdrop")
			local pr = tpl and tpl:Clone()
			if pr then
				pcall(function() pr:ScaleTo(5) end)
				for _, q in ipairs(pr:GetDescendants()) do if q:IsA("BasePart") then q.Anchored = true q.CanCollide = false q.CanQuery = false q.CanTouch = false q.CastShadow = false end end
				pr.Parent = Workspace
				Debris:AddItem(pr, T + dur + 0.5)
				task.spawn(function()
					local t0 = os.clock()
					while pr.Parent and vr.Parent do
						local k = math.clamp((os.clock() - t0) / T, 0, 1)
						local lk = vr.CFrame.LookVector
						local back = vr.CFrame * CFrame.new(0, 0.6, 0.85) -- stuck on their back
						if k < 1 then
							pcall(function() pr:PivotTo(CFrame.new(from:Lerp(back.Position, k) + Vector3.new(0, math.sin(k * math.pi) * 3, 0))) end)
						else
							if not pr:GetAttribute("Stuck") then pr:SetAttribute("Stuck", true) sound("Splat", vr, 0.8) burst(back.Position, Color3.fromRGB(90, 220, 110), 10, 6, 0.4) end
							pcall(function() pr:PivotTo(back * CFrame.Angles(0, math.pi, 0)) end)
							if os.clock() - t0 > T + dur then break end
						end
						task.wait()
					end
					if pr.Parent then pr:Destroy() end
				end)
			end
			-- a target ring on their back so everyone knows where to hit
			task.delay(T, function()
				if not vr.Parent then return end
				local g = Instance.new("BillboardGui") g.Name = "SOPSweetTag" g.Size = UDim2.fromOffset(150, 34) g.StudsOffset = Vector3.new(0, 3.2, 0) g.AlwaysOnTop = true g.MaxDistance = 140
				local tl = Instance.new("TextLabel") tl.Size = UDim2.fromScale(1, 1) tl.BackgroundTransparency = 1 tl.Text = "HIT MY BACK!" tl.TextColor3 = Color3.fromRGB(110, 235, 120)
				tl.TextStrokeTransparency = 0 tl.TextScaled = true tl.Font = Enum.Font.GothamBlack tl.Parent = g
				g.Adornee = victim:FindFirstChild("Head") or vr g.Parent = victim
				Debris:AddItem(g, dur)
			end)
		end
		if victim == player.Character then flashNote("SWEET SPOT! don't let them get behind you") end
	elseif kind == "sweetHit" then
		local victim, pos, behind = a[1], a[2], a[3]
		if typeof(pos) == "Vector3" then
			if behind then sound("Pow", pos, 1) burst(pos, Color3.fromRGB(110, 235, 120), 20, 14, 0.5) else burst(pos, Color3.fromRGB(200, 200, 210), 6, 4, 0.3) end
		end
	elseif kind == "sweetOff" then
		local victim = a[1]
		local g = victim and victim:FindFirstChild("SOPSweetTag") if g then g:Destroy() end
	elseif kind == "sweetMiss" then
		local char, pos = a[1], a[2]
		if typeof(pos) == "Vector3" then burst(pos, Color3.fromRGB(200, 200, 210), 8, 5, 0.4) end
		if char == player.Character then flashNote("nobody close enough") end
	elseif kind == "harpOn" then -- v184 Harp: strings
		local m, pos, f, L, n, fan, life = a[1], a[2], a[3], a[4] or 16, a[5] or 5, a[6] or 40, a[7] or 10
		if typeof(pos) == "Vector3" and typeof(f) == "Vector3" and typeof(m) == "Instance" then
			sound("Whip", pos, 0.6)
			local folder = Instance.new("Folder") folder.Name = "SOPHarpStrings"
			local cols = { Color3.fromRGB(255, 120, 120), Color3.fromRGB(255, 200, 90), Color3.fromRGB(255, 245, 140), Color3.fromRGB(140, 230, 255), Color3.fromRGB(200, 150, 255) }
			for k = 1, n do
				local ang = math.rad(-fan + (k - 1) * 2 * fan / math.max(n - 1, 1))
				local d = CFrame.Angles(0, ang, 0):VectorToWorldSpace(f)
				local p0 = pos + Vector3.new(0, 1.2, 0)
				local s = Instance.new("Part") s.Name = "String" .. k s.Size = Vector3.new(0.12, 0.12, L)
				s.CFrame = CFrame.lookAt(p0 + d * (L / 2), p0 + d * L)
				s.Color = cols[(k - 1) % #cols + 1] s.Material = Enum.Material.Neon s.Transparency = 0.15
				s.Anchored = true s.CanCollide = false s.CanQuery = false s.CanTouch = false s.CastShadow = false s.Parent = folder
			end
			folder.Parent = Workspace
			local o = Instance.new("ObjectValue") o.Name = "SOPHarpRef" o.Value = folder o.Parent = m
			Debris:AddItem(folder, life + 0.3)
		end
	elseif kind == "harpPluck" then
		local m, k, victim, pos = a[1], a[2] or 1, a[3], a[4]
		local ref = typeof(m) == "Instance" and m:FindFirstChild("SOPHarpRef")
		local s = ref and ref.Value and ref.Value:FindFirstChild("String" .. k)
		if typeof(pos) == "Vector3" then
			local snd = Defs.Sounds["Whip"]
			if snd then local x = Instance.new("Sound") x.SoundId = snd.id x.Volume = (snd.vol or 0.5) x.PlaybackSpeed = 0.8 + k * 0.15 x.Parent = s or Workspace.Terrain x:Play() Debris:AddItem(x, 2) end
			burst(pos, Color3.fromRGB(255, 240, 150), 14, 10, 0.45)
		end
		if s then
			local cf0 = s.CFrame
			task.spawn(function()
				local t0 = os.clock()
				while s.Parent and os.clock() - t0 < 0.5 do
					s.CFrame = cf0 * CFrame.new(math.sin((os.clock() - t0) * 60) * 0.25 * (1 - (os.clock() - t0) / 0.5), 0, 0)
					task.wait()
				end
				if s.Parent then s.CFrame = cf0 end
			end)
		end
		if victim == player.Character then flashNote("PLUCKED!") end
	elseif kind == "ropeOn" then -- v184 Unicycle: tightrope
		local char, A, B, T = a[1], a[2], a[3], a[4] or 1
		if typeof(A) == "Vector3" and typeof(B) == "Vector3" then
			local d = B - A
			local y = Vector3.new(0, -2.9, 0)
			local rope = Instance.new("Part") rope.Size = Vector3.new(0.18, 0.18, d.Magnitude)
			rope.CFrame = CFrame.lookAt((A + B) / 2 + y, B + y) rope.Color = Color3.fromRGB(240, 230, 210) rope.Material = Enum.Material.Fabric
			rope.Anchored = true rope.CanCollide = false rope.CanQuery = false rope.CanTouch = false rope.Parent = Workspace
			for _, e in ipairs({ A, B }) do
				local post = Instance.new("Part") post.Size = Vector3.new(0.4, 2.2, 0.4) post.CFrame = CFrame.new(e + y + Vector3.new(0, 1.0, 0))
				post.Color = Color3.fromRGB(230, 60, 60) post.Material = Enum.Material.SmoothPlastic post.Anchored = true post.CanCollide = false post.CanQuery = false post.CanTouch = false post.Parent = rope
			end
			Debris:AddItem(rope, T + 1.2)
			sound("Whoosh", A, 1)
			local r = char and char:FindFirstChild("HumanoidRootPart")
			local tpl = ItemSystem:FindFirstChild("Assets") and ItemSystem.Assets:FindFirstChild("Unicycle")
			local uni = tpl and r and tpl:Clone()
			if uni then
				pcall(function() uni:ScaleTo(3.4) end)
				for _, q in ipairs(uni:GetDescendants()) do if q:IsA("BasePart") then q.Anchored = true q.CanCollide = false q.CanQuery = false q.CanTouch = false q.CastShadow = false end end
				uni.Parent = Workspace
				Debris:AddItem(uni, T + 0.4)
				task.spawn(function()
					local t0 = os.clock()
					local fwd = Vector3.new(d.X, 0, d.Z).Unit
					while uni.Parent and r.Parent and os.clock() - t0 < T + 0.2 do
						pcall(function() uni:PivotTo(CFrame.lookAt(r.Position + y, r.Position + y - fwd) * CFrame.Angles(0, 0, math.sin(os.clock() * 9) * 0.08)) end)
						task.wait()
					end
					if uni.Parent then uni:Destroy() end
				end)
			end
		end
		if char == player.Character then flashNote("TIGHTROPE! don't look down") end
	elseif kind == "ropeOff" then
		-- (the rope fades on its own)
	elseif kind == "flockOn" then -- v185 Origami Crane: flock
		local char, from, victim, n, a0, circle, gap = a[1], a[2], a[3], a[4] or 5, a[5] or 0, a[6] or 1, a[7] or 0.35
		local vr = victim and victim:FindFirstChild("HumanoidRootPart")
		if vr then
			sound("Flap", vr, 1)
			local tpl = ItemSystem:FindFirstChild("Assets") and ItemSystem.Assets:FindFirstChild("OrigamiCrane")
			local cols = { Color3.fromRGB(255, 120, 150), Color3.fromRGB(120, 200, 255), Color3.fromRGB(255, 220, 90), Color3.fromRGB(140, 230, 140), Color3.fromRGB(200, 150, 255) }
			local flock = Instance.new("Folder") flock.Name = "SOPFlock" flock.Parent = Workspace
			local ref = Instance.new("ObjectValue") ref.Name = "SOPFlockRef" ref.Value = flock ref.Parent = victim
			Debris:AddItem(flock, circle + gap * n + 1) Debris:AddItem(ref, circle + gap * n + 1)
			for k = 1, n do
				local c = tpl and tpl:Clone()
				if not c then
					c = Instance.new("Model")
					local q = Instance.new("WedgePart") q.Size = Vector3.new(1.4, 0.4, 1.4) q.Parent = c
				end
				c.Name = "Crane" .. k
				pcall(function() c:ScaleTo(5) end)
				for _, q in ipairs(c:GetDescendants()) do if q:IsA("BasePart") then q.Anchored = true q.CanCollide = false q.CanQuery = false q.CanTouch = false q.CastShadow = false if k > 1 then q.Color = cols[k] end end end
				c.Parent = flock
				task.spawn(function()
					local t0 = os.clock()
					local myAng = a0 + (k - 1) * math.pi * 2 / n
					while c.Parent and vr.Parent and not c:GetAttribute("Diving") do
						local ang = myAng + (os.clock() - t0) * 2.4
						local p = vr.Position + Vector3.new(math.cos(ang) * 6, 6 + math.sin(os.clock() * 5 + k) * 0.5, math.sin(ang) * 6)
						local tang = Vector3.new(-math.sin(ang), 0, math.cos(ang))
						pcall(function() c:PivotTo(CFrame.lookAt(p, p - tang)) end)
						task.wait()
					end
				end)
			end
		end
		if victim == player.Character then flashNote("FLOCK! paper cranes are circling you") end
	elseif kind == "flockDive" then
		local victim, k, ang = a[1], a[2] or 1, a[3] or 0
		local ref = victim and victim:FindFirstChild("SOPFlockRef")
		local c = ref and ref.Value and ref.Value:FindFirstChild("Crane" .. k)
		local vr = victim and victim:FindFirstChild("HumanoidRootPart")
		if c and vr then
			c:SetAttribute("Diving", true)
			local start = c:GetPivot().Position
			local from = vr.Position + Vector3.new(math.cos(ang) * 7, 5, math.sin(ang) * 7)
			sound("Whoosh", vr, 0.7)
			task.spawn(function()
				local t0 = os.clock()
				while c.Parent and vr.Parent do
					local kk = math.clamp((os.clock() - t0) / 0.35, 0, 1)
					local p = (kk < 0.4) and start:Lerp(from, kk / 0.4) or from:Lerp(vr.Position, (kk - 0.4) / 0.6)
					pcall(function() c:PivotTo(CFrame.lookAt(p, vr.Position)) end)
					if kk >= 1 then c:Destroy() break end
					task.wait()
				end
			end)
		end
	elseif kind == "flockHit" then
		local victim, pos, k = a[1], a[2], a[3] or 1
		if typeof(pos) == "Vector3" then sound("Whip", pos, 0.8) burst(pos, Color3.fromRGB(255, 250, 240), 8 + k * 2, 8, 0.4) end
	elseif kind == "flockMiss" or kind == "gavelMiss" or kind == "paperMiss" then
		local char, pos = a[1], a[2]
		if typeof(pos) == "Vector3" then burst(pos, Color3.fromRGB(200, 200, 210), 8, 5, 0.4) end
		if char == player.Character then flashNote("nobody close enough") end
	elseif kind == "gavelOn" then -- v185 Gavel: verdict
		local char, victim, windup, revenge = a[1], a[2], a[3] or 0.8, a[4]
		local vr = victim and victim:FindFirstChild("HumanoidRootPart")
		if vr then
			local tpl = ItemSystem:FindFirstChild("Assets") and ItemSystem.Assets:FindFirstChild("Gavel")
			local gv = tpl and tpl:Clone()
			local shadow = Instance.new("Part") shadow.Shape = Enum.PartType.Cylinder shadow.Size = Vector3.new(0.2, 6, 6)
			shadow.Color = Color3.fromRGB(20, 20, 20) shadow.Transparency = 0.5 shadow.Anchored = true shadow.CanCollide = false shadow.CanQuery = false shadow.CanTouch = false shadow.Parent = Workspace
			Debris:AddItem(shadow, windup + 0.2)
			local g = Instance.new("BillboardGui") g.Size = UDim2.fromOffset(170, 44) g.StudsOffset = Vector3.new(0, 4, 0) g.AlwaysOnTop = true g.MaxDistance = 160
			local tl = Instance.new("TextLabel") tl.Size = UDim2.fromScale(1, 1) tl.BackgroundTransparency = 1 tl.Text = revenge and "GUILTY!" or "ORDER!" tl.TextColor3 = Color3.fromRGB(255, 210, 90)
			tl.TextStrokeTransparency = 0 tl.TextScaled = true tl.Font = Enum.Font.GothamBlack tl.Parent = g
			g.Adornee = victim:FindFirstChild("Head") or vr g.Parent = victim
			Debris:AddItem(g, windup + 1.2)
			if gv then
				pcall(function() gv:ScaleTo(14) end)
				for _, q in ipairs(gv:GetDescendants()) do if q:IsA("BasePart") then q.Anchored = true q.CanCollide = false q.CanQuery = false q.CanTouch = false if q.Name:find("Block") then q:Destroy() end end end
				gv.Parent = Workspace
				Debris:AddItem(gv, windup + 0.8)
			end
			task.spawn(function()
				local t0 = os.clock()
				while vr.Parent and os.clock() - t0 < windup + 0.5 do
					local k = math.clamp((os.clock() - t0) / windup, 0, 1)
					shadow.CFrame = CFrame.new(vr.Position - Vector3.new(0, 2.9, 0)) * CFrame.Angles(0, 0, math.pi / 2)
					if gv and gv.Parent then
						local swing = k < 0.75 and (-math.pi / 2 * (k / 0.75)) or (-math.pi / 2 + math.pi * 0.75 * ((k - 0.75) / 0.25))
						local pivot = vr.Position + Vector3.new(0, 1, 9)
						pcall(function() gv:PivotTo(CFrame.new(pivot) * CFrame.Angles(swing - math.pi / 4, 0, 0) * CFrame.new(0, 0, -1)) end)
					end
					task.wait()
				end
			end)
		end
		if victim == player.Character then flashNote(revenge and "GUILTY! the gavel is coming for you" or "ORDER IN THE COURT!") end
	elseif kind == "gavelSlam" then
		local victim, pos = a[1], a[2]
		if typeof(pos) == "Vector3" then sound("Boom", pos, 0.8) sound("Pan", pos, 1) ringFx(pos - Vector3.new(0, 2.8, 0), Color3.fromRGB(255, 210, 90), 1, 12, 0.4) burst(pos, Color3.fromRGB(255, 230, 150), 22, 14, 0.5) end
	elseif kind == "forkOn" then -- v185 Tuning Fork: resonance
		local char, models = a[1], a[2]
		local r = char and char:FindFirstChild("HumanoidRootPart")
		if r then sound("Zap", r, 0.7) ringFx(r.Position - Vector3.new(0, 2.8, 0), Color3.fromRGB(200, 220, 255), 1, 14, 0.4) end
		if typeof(models) == "table" then
			for _, m in ipairs(models) do
				if m == player.Character then flashNote("RESONANCE! hold on, it gets stronger") end
				local head = typeof(m) == "Instance" and m:FindFirstChild("Head")
				if head then
					local g = Instance.new("BillboardGui") g.Size = UDim2.fromOffset(110, 36) g.StudsOffset = Vector3.new(0, 3, 0) g.AlwaysOnTop = true g.MaxDistance = 140
					local tl = Instance.new("TextLabel") tl.Size = UDim2.fromScale(1, 1) tl.BackgroundTransparency = 1 tl.Text = "~ ~ ~" tl.TextColor3 = Color3.fromRGB(190, 210, 255)
					tl.TextStrokeTransparency = 0 tl.TextScaled = true tl.Font = Enum.Font.GothamBlack tl.Parent = g
					g.Adornee = head g.Parent = head
					Debris:AddItem(g, 4.3)
				end
			end
		end
	elseif kind == "forkPulse" then
		local char, pos, k, out = a[1], a[2], a[3] or 1, a[4]
		if typeof(pos) == "Vector3" then
			local s = Defs.Sounds["Zap"]
			if s then local x = Instance.new("Sound") x.SoundId = s.id x.Volume = (s.vol or 0.5) * (0.5 + k * 0.15) x.PlaybackSpeed = 0.7 + k * 0.15 x.Parent = Workspace.Terrain x:Play() Debris:AddItem(x, 2) end
			local col = out and Color3.fromRGB(150, 200, 255) or Color3.fromRGB(255, 170, 120)
			if out then ringFx(pos - Vector3.new(0, 2.8, 0), col, 1, 10 + k * 3, 0.35) else ringFx(pos - Vector3.new(0, 2.8, 0), col, 10 + k * 3, 1, 0.35) end
		end
	elseif kind == "oleOn" then -- v185 Castanets: ole
		local char, dur = a[1], a[2] or 5
		local r = char and char:FindFirstChild("HumanoidRootPart")
		if r then
			sound("Drum", r, 0.8)
			local cape = Instance.new("Part") cape.Name = "SOPCape" cape.Size = Vector3.new(3.2, 3.6, 0.1) cape.Color = Color3.fromRGB(210, 30, 40) cape.Material = Enum.Material.Fabric
			cape.Anchored = true cape.CanCollide = false cape.CanQuery = false cape.CanTouch = false cape.Parent = Workspace
			Debris:AddItem(cape, dur + 0.1)
			task.spawn(function()
				local t0 = os.clock()
				while cape.Parent and r.Parent and os.clock() - t0 < dur do
					local sw = math.sin((os.clock() - t0) * 4) * 0.5
					cape.CFrame = r.CFrame * CFrame.new(1.6, -0.3, -1.2) * CFrame.Angles(0, sw, 0)
					if math.floor((os.clock() - t0) * 3) ~= math.floor((os.clock() - t0 - 0.03) * 3) then sound("Drum", r, 0.3) end
					task.wait()
				end
				if cape.Parent then cape:Destroy() end
			end)
		end
		if char == player.Character then flashNote("OLE! let them charge at you") end
	elseif kind == "oleDodge" then
		local char, victim, pos = a[1], a[2], a[3]
		if typeof(pos) == "Vector3" then sound("Whoosh", pos, 1.2) burst(pos, Color3.fromRGB(230, 40, 50), 16, 12, 0.45) end
		local r = char and char:FindFirstChild("HumanoidRootPart")
		if r then
			local g = Instance.new("BillboardGui") g.Size = UDim2.fromOffset(120, 44) g.StudsOffset = Vector3.new(0, 3.5, 0) g.AlwaysOnTop = true g.MaxDistance = 140
			local tl = Instance.new("TextLabel") tl.Size = UDim2.fromScale(1, 1) tl.BackgroundTransparency = 1 tl.Text = "OLE!" tl.TextColor3 = Color3.fromRGB(255, 220, 80)
			tl.TextStrokeTransparency = 0 tl.TextScaled = true tl.Font = Enum.Font.GothamBlack tl.Parent = g
			g.Adornee = r g.Parent = r
			Debris:AddItem(g, 0.9)
		end
	elseif kind == "oleOff" then
		local char = a[1]
	elseif kind == "paperOn" then -- v185 Paper Fan: paper-light
		local char, from, models, dur = a[1], a[2], a[3], a[4] or 5
		if typeof(from) == "Vector3" then sound("Whoosh", from, 0.9) end
		if typeof(models) == "table" then
			for _, m in ipairs(models) do
				if typeof(m) == "Instance" then
					local hl = Instance.new("Highlight") hl.Name = "SOPPaperHL" hl.FillColor = Color3.fromRGB(250, 248, 235) hl.FillTransparency = 0.35
					hl.OutlineColor = Color3.fromRGB(240, 90, 110) hl.OutlineTransparency = 0 hl.DepthMode = Enum.HighlightDepthMode.Occluded hl.Adornee = m hl.Parent = m
					Debris:AddItem(hl, dur)
					local r = m:FindFirstChild("HumanoidRootPart")
					if r then
						task.spawn(function()
							local t0 = os.clock()
							while hl.Parent and r.Parent and os.clock() - t0 < dur do burst(r.Position + Vector3.new(math.random() * 2 - 1, 0, math.random() * 2 - 1), Color3.fromRGB(255, 255, 250), 1, 2, 0.4) task.wait(0.25) end
						end)
					end
					if m == player.Character then flashNote("PAPER-LIGHT! you're as light as paper") end
				end
			end
		end
	elseif kind == "paperHit" then
		local victim, pos = a[1], a[2]
		if typeof(pos) == "Vector3" then sound("Whoosh", pos, 1) burst(pos, Color3.fromRGB(255, 255, 250), 14, 12, 0.4) end
	elseif kind == "paperOff" then
		local models = a[1]
		if typeof(models) == "table" then for _, m in ipairs(models) do local hl = typeof(m) == "Instance" and m:FindFirstChild("SOPPaperHL") if hl then hl:Destroy() end end end
	elseif kind == "quillOn" then -- v197 Quill: forgery
		local char, from, victim, T = a[1], a[2], a[3], a[4] or 0.35
		if typeof(from) == "Vector3" then sound("Whoosh", from, 0.8) end
		V197.fly("Quill", 4, typeof(from) == "Vector3" and from + Vector3.new(0, 1.5, 0) or from, victim, T, 2.5, 14, function(p)
			burst(p + Vector3.new(0, 1, 0), Color3.fromRGB(30, 36, 96), 12, 8, 0.3)
		end)
	elseif kind == "quillForged" then
		local char, victim, pos, got = a[1], a[2], a[3], a[4] or ""
		if typeof(pos) == "Vector3" then sound("Splat", pos, 0.7) burst(pos + Vector3.new(0, 1.5, 0), Color3.fromRGB(40, 50, 130), 10, 6, 0.35) end
		V197.pop(victim, got ~= "" and "FORGED!" or "INKED!", Color3.fromRGB(130, 206, 236), 1)
		if char == player.Character then flashNote(got ~= "" and ("you forged a " .. got .. " (1 use)") or "empty-handed: ink flick!") end
		if victim == player.Character and got ~= "" then flashNote("your " .. got .. " got FORGED") end
	elseif kind == "quillMiss" or kind == "thumbMiss" or kind == "frogMiss" or kind == "lunchMiss" or kind == "brushMiss" or kind == "pandaMiss" then
		local char, pos = a[1], a[2]
		if typeof(pos) == "Vector3" then burst(pos + Vector3.new(0, 1, 0), Color3.fromRGB(230, 220, 200), 8, 5, 0.3) end
		if char == player.Character then flashNote(kind == "thumbMiss" and "thumb war's off!" or "nobody close enough") end
	elseif kind == "thumbOn" then -- v197 Mitten: thumb war
		local char, victim, T = a[1], a[2], a[3] or 1.5
		local r1, r2 = char and char:FindFirstChild("HumanoidRootPart"), victim and victim:FindFirstChild("HumanoidRootPart")
		if r1 and r2 then
			V197.tether(r1, r2, Color3.fromRGB(220, 60, 70), T, 0.35)
			local words = { "1", "2", "3", "4", "THUMB WAR!" }
			for k, w in ipairs(words) do task.delay((k - 1) * T / #words, function() V197.pop(victim, w, Color3.fromRGB(255, 120, 120), 0.4) sound("Punch", r2, 0.5) end) end
		end
		if victim == player.Character then flashNote("THUMB WAR! you're locked in") end
		if char == player.Character then flashNote("1, 2, 3, 4, I declare a THUMB WAR") end
	elseif kind == "thumbWin" then
		local char, victim, pos = a[1], a[2], a[3]
		if typeof(pos) == "Vector3" then sound("Pow", pos, 1) burst(pos + Vector3.new(0, 1, 0), Color3.fromRGB(255, 90, 90), 16, 14, 0.4) ringFx(pos - Vector3.new(0, 2.6, 0), Color3.fromRGB(255, 90, 90), 1, 8, 0.35) end
		V197.pop(victim, "PINNED!", Color3.fromRGB(255, 90, 90), 1)
	elseif kind == "frogLeap" then -- v197 Frog: leapfrog
		local char, from, f, dist, T = a[1], a[2], a[3], a[4] or 12, a[5] or 0.6
		if typeof(from) == "Vector3" then
			sound("Boing", from, 1)
			ringFx(from - Vector3.new(0, 2.7, 0), Color3.fromRGB(110, 210, 90), 1, 6, 0.3)
		end
		if char == player.Character then flashNote("LEAPFROG!") end
	elseif kind == "frogSquash" then
		local char, victim, pos = a[1], a[2], a[3]
		if typeof(pos) == "Vector3" then sound("Squeak", pos, 1) burst(pos + Vector3.new(0, 2.5, 0), Color3.fromRGB(110, 210, 90), 12, 10, 0.35) end
		V197.pop(victim, "SQUASHED!", Color3.fromRGB(120, 220, 90), 0.9)
	elseif kind == "sharkOn" then -- v197 Shark: fin circles, then chomp
		local char, victim, T = a[1], a[2], a[3] or 2
		local vr = victim and victim:FindFirstChild("HumanoidRootPart")
		if vr then
			sound("Bubbles", vr, 0.8)
			local fin = V197.model("Shark", 6)
			if fin then
				Debris:AddItem(fin, T)
				task.spawn(function()
					local t0 = os.clock()
					while fin.Parent and vr.Parent do
						local u = os.clock() - t0
						local r = 5 - 3 * math.min(1, u / T)
						local ang = u * (5 + u * 2)
						local c = vr.Position - Vector3.new(0, 3.2, 0)
						local p = c + Vector3.new(math.cos(ang) * r, 0, math.sin(ang) * r)
						local tang = Vector3.new(-math.sin(ang), 0, math.cos(ang))
						pcall(function() fin:PivotTo(CFrame.lookAt(p, p + tang)) end)
						if math.random() < 0.3 then burst(p + Vector3.new(0, 0.5, 0), Color3.fromRGB(200, 235, 255), 2, 3, 0.25) end
						task.wait()
					end
				end)
			end
			for k = 0, 3 do task.delay(k * T / 4, function() if vr.Parent then sound("Drum", vr, 0.4 + k * 0.15) end end) end
		end
		if victim == player.Character then flashNote("dun-dun... JUMP at the last second!") end
	elseif kind == "sharkChomp" then
		local char, victim, pos = a[1], a[2], a[3]
		if typeof(pos) == "Vector3" then
			sound("TrapSnap", pos, 1) sound("Splat", pos, 0.7)
			burst(pos - Vector3.new(0, 1.5, 0), Color3.fromRGB(140, 210, 255), 20, 16, 0.5)
			ringFx(pos - Vector3.new(0, 2.7, 0), Color3.fromRGB(140, 210, 255), 1, 9, 0.4)
		end
		V197.pop(victim, "CHOMP!", Color3.fromRGB(150, 200, 255), 1)
	elseif kind == "sharkMiss" then
		local char, pos, victim = a[1], a[2], a[3]
		if typeof(pos) == "Vector3" then burst(pos - Vector3.new(0, 2, 0), Color3.fromRGB(200, 235, 255), 10, 8, 0.35) end
		if victim then V197.pop(victim, "DODGED!", Color3.fromRGB(200, 255, 200), 0.9) end
		if char == player.Character then flashNote(victim and "they jumped it!" or "nobody close enough") end
	elseif kind == "islandOn" then -- v197 Ukulele: island time
		local char, c, R, dur = a[1], a[2], a[3] or 16, a[4] or 4
		if typeof(c) == "Vector3" then
			sound("Drum", c, 0.6)
			ringFx(c - Vector3.new(0, 2.7, 0), Color3.fromRGB(255, 200, 110), 1, R * 2, 0.6)
			for k = 1, 6 do local ang = k * math.pi / 3 burst(c + Vector3.new(math.cos(ang) * R * 0.5, 1, math.sin(ang) * R * 0.5), Color3.fromRGB(255, 120, 170), 4, 3, 0.4) end
		end
		if char == player.Character then flashNote("ISLAND TIME: they're on vacation") end
	elseif kind == "islandIn" then
		local char, victim, dur = a[1], a[2], a[3] or 4
		V197.pop(victim, "~ island time ~", Color3.fromRGB(255, 200, 110), 1.4)
		if victim == player.Character then flashNote("island time... so... slow...") end
	elseif kind == "tumbleOn" then -- v197 Tumbleweed: tumble
		local char, start, f, L, sp = a[1], a[2], a[3], a[4] or 30, a[5] or 18
		if typeof(start) == "Vector3" and typeof(f) == "Vector3" then
			sound("Wind", start, 1)
			local tw = V197.model("Tumbleweed", 11)
			if tw then
				Debris:AddItem(tw, L / sp + 0.4)
				task.spawn(function()
					local t0 = os.clock()
					local axis = Vector3.new(-f.Z, 0, f.X)
					while tw.Parent do
						local u = os.clock() - t0
						local d = math.min(u * sp, L)
						local p = start + f * d + Vector3.new(0, -0.9 + math.abs(math.sin(u * 7)) * 0.9, 0)
						pcall(function() tw:PivotTo(CFrame.new(p) * CFrame.fromAxisAngle(axis, -d / 2)) end)
						if math.random() < 0.25 then burst(p - Vector3.new(0, 1.6, 0), Color3.fromRGB(200, 170, 120), 3, 3, 0.4) end
						if d >= L then break end
						task.wait()
					end
				end)
			end
		end
		if char == player.Character then flashNote("TUMBLE!") end
	elseif kind == "tumbleCatch" then
		local char, victim = a[1], a[2]
		local vr = victim and victim:FindFirstChild("HumanoidRootPart")
		if vr then sound("Whoosh", vr, 0.7) burst(vr.Position, Color3.fromRGB(190, 150, 90), 10, 6, 0.35) end
		V197.pop(victim, "TANGLED!", Color3.fromRGB(220, 180, 110), 0.9)
		if victim == player.Character then flashNote("caught in a tumbleweed!") end
	elseif kind == "tumbleEnd" then
		local char, pos = a[1], a[2]
		if typeof(pos) == "Vector3" then burst(pos, Color3.fromRGB(200, 170, 120), 16, 10, 0.4) end
	elseif kind == "lunchOpen" then -- v197 Lunchbox: snack attack
		local char, pos = a[1], a[2]
		if typeof(pos) == "Vector3" then sound("CanOpen", pos, 1) burst(pos + Vector3.new(0, 1, 0), Color3.fromRGB(255, 220, 80), 8, 6, 0.3) end
		if char == player.Character then flashNote("SNACK ATTACK!") end
	elseif kind == "lunchSnack" then
		local char, from, victim, which, T = a[1], a[2], a[3], a[4], a[5] or 0.4
		local col = ({ apple = Color3.fromRGB(220, 40, 40), sandwich = Color3.fromRGB(240, 200, 120), juice = Color3.fromRGB(255, 160, 40) })[which] or Color3.new(1, 1, 1)
		local vr = victim and victim:FindFirstChild("HumanoidRootPart")
		if typeof(from) == "Vector3" and vr then
			local s = Instance.new("Part")
			if which == "apple" then s.Shape = Enum.PartType.Ball s.Size = Vector3.new(0.9, 0.9, 0.9)
			elseif which == "sandwich" then s.Size = Vector3.new(1.1, 0.45, 1.1)
			else s.Size = Vector3.new(0.6, 0.95, 0.4) end
			s.Color = col s.Material = Enum.Material.SmoothPlastic s.Anchored = true s.CanCollide = false s.CanQuery = false s.CanTouch = false s.CastShadow = false s.Position = from s.Parent = Workspace
			Debris:AddItem(s, T + 0.2)
			sound("Throw", from, 0.8)
			task.spawn(function()
				local t0 = os.clock()
				while s.Parent do
					local k = math.clamp((os.clock() - t0) / T, 0, 1)
					s.CFrame = CFrame.new(from:Lerp(vr.Parent and vr.Position + Vector3.new(0, 1, 0) or from, k) + Vector3.new(0, math.sin(k * math.pi) * 3, 0)) * CFrame.Angles(k * 9, k * 6, 0)
					if k >= 1 then s:Destroy() break end
					task.wait()
				end
			end)
		end
	elseif kind == "lunchHit" then
		local victim, pos, which = a[1], a[2], a[3]
		local col = ({ apple = Color3.fromRGB(220, 40, 40), sandwich = Color3.fromRGB(240, 200, 120), juice = Color3.fromRGB(255, 160, 40) })[which] or Color3.new(1, 1, 1)
		if typeof(pos) == "Vector3" then sound(which == "apple" and "Pow" or "Splat", pos, 0.9) burst(pos + Vector3.new(0, 1, 0), col, 12, 9, 0.3) end
		V197.pop(victim, ({ apple = "BONK!", sandwich = "TOO FULL", juice = "SQUIRT!" })[which] or "SNACK!", col, 1)
		if victim == player.Character then flashNote(({ apple = "an apple to the face!", sandwich = "too full to run...", juice = "juice in your eyes!" })[which] or "snack attack!") end
	elseif kind == "brushOn" then -- v197 Hairbrush: tangled
		local char, victim, dur = a[1], a[2], a[3] or 4
		local r1, r2 = char and char:FindFirstChild("HumanoidRootPart"), victim and victim:FindFirstChild("HumanoidRootPart")
		local h2 = victim and victim:FindFirstChild("Head")
		if r1 and (h2 or r2) then
			sound("Whip", r1, 0.9)
			V197.tether(r1, h2 or r2, Color3.fromRGB(240, 140, 190), dur, 0.18)
		end
		V197.pop(victim, "TANGLED!", Color3.fromRGB(240, 140, 190), 1)
		if victim == player.Character then flashNote("the brush is stuck in your hair!") end
		if char == player.Character then flashNote("TANGLED: walk them to the edge!") end
	elseif kind == "brushOff" then
		local char, victim, pos = a[1], a[2], a[3]
		if typeof(pos) == "Vector3" then sound("Pow", pos, 1) burst(pos + Vector3.new(0, 2, 0), Color3.fromRGB(240, 140, 190), 14, 10, 0.3) end
		V197.pop(victim, "YANK!", Color3.fromRGB(255, 160, 210), 0.9)
	elseif kind == "pandaRoll" then -- v197 Panda: panda-monium
		local char, start, victim, idx, sp, chase = a[1], a[2], a[3], a[4] or 1, a[5] or 24, a[6] or 1.8
		local vr = victim and victim:FindFirstChild("HumanoidRootPart")
		if typeof(start) == "Vector3" and vr then
			if idx == 1 then sound("Squeak", start, 1) end
			local pm = V197.model("Panda", 4)
			if pm then
				Debris:AddItem(pm, chase + 0.2)
				task.spawn(function()
					local pos, last, t0 = start + Vector3.new(0, 0.6, 0), os.clock(), os.clock()
					while pm.Parent and vr.Parent do
						local now = os.clock()
						local to = vr.Position - Vector3.new(0, 2.2, 0) - pos
						local fl = Vector3.new(to.X, 0, to.Z)
						if fl.Magnitude < 1.5 then break end
						pos = pos + fl.Unit * math.min(fl.Magnitude, sp * (now - last)) + Vector3.new(0, to.Y, 0) * math.min(1, (now - last) * 8)
						last = now
						local axis = Vector3.new(-fl.Unit.Z, 0, fl.Unit.X)
						pcall(function() pm:PivotTo(CFrame.new(pos) * CFrame.fromAxisAngle(axis, -(now - t0) * 12)) end)
						task.wait()
					end
					if pm.Parent then pm:Destroy() end
				end)
			end
		end
	elseif kind == "pandaBonk" then
		local victim, pos = a[1], a[2]
		if typeof(pos) == "Vector3" then sound("Boing", pos, 1) burst(pos, Color3.fromRGB(245, 245, 245), 10, 8, 0.35) burst(pos, Color3.fromRGB(30, 30, 30), 6, 8, 0.3) end
		V197.pop(victim, "BOWLED!", Color3.fromRGB(240, 240, 240), 0.9)
	elseif kind == "pandaTired" then
		local char, pos = a[1], a[2]
		if typeof(pos) == "Vector3" then burst(pos + Vector3.new(0, 0.5, 0), Color3.fromRGB(240, 240, 240), 6, 4, 0.3) end
	elseif kind == "owlOn" then -- v197 Owl: night watch
		local char, dur = a[1], a[2] or 10
		local head = char and char:FindFirstChild("Head")
		if head then
			sound("Flap", head, 0.8)
			local ow = V197.model("Owl", 3.6)
			if ow then
				Debris:AddItem(ow, dur)
				task.spawn(function()
					while ow.Parent and head.Parent and (char:GetAttribute("SOPOwlUntil") or 0) > 0 do
						pcall(function() ow:PivotTo(head.CFrame * CFrame.new(1.4, 0.2, 0) * CFrame.Angles(0, math.pi, 0)) end)
						task.wait()
					end
					if ow.Parent then ow:Destroy() end
				end)
			end
		end
		if char == player.Character then flashNote("NIGHT WATCH: the owl's got your back") end
	elseif kind == "owlSwoop" then
		local char, victim, out, CT = a[1], a[2], a[3], a[4] or 0.8
		local vr = victim and victim:FindFirstChild("HumanoidRootPart")
		if vr then
			sound("Flap", vr, 1.2)
			local ow = V197.model("Owl", 5)
			if ow then
				Debris:AddItem(ow, CT + 0.6)
				task.spawn(function()
					local t0 = os.clock()
					while ow.Parent and vr.Parent do
						local u = os.clock() - t0
						local look = typeof(out) == "Vector3" and out or Vector3.new(0, 0, -1)
						pcall(function() ow:PivotTo(CFrame.lookAt(vr.Position + Vector3.new(0, 3.2, 0), vr.Position + Vector3.new(0, 3.2, 0) + look) * CFrame.Angles(math.sin(u * 20) * 0.15, 0, 0)) end)
						if u > CT then break end
						task.wait()
					end
					if ow.Parent then
						local p = ow:GetPivot()
						for k = 1, 10 do pcall(function() ow:PivotTo(p + Vector3.new(0, k * 1.2, 0)) end) task.wait(0.03) end
						ow:Destroy()
					end
				end)
			end
		end
		V197.pop(victim, "SWOOPED!", Color3.fromRGB(230, 200, 150), 1)
		if victim == player.Character then flashNote("an OWL got you!") end
	elseif kind == "owlDrop" then
		local char, victim, pos = a[1], a[2], a[3]
		if typeof(pos) == "Vector3" then burst(pos + Vector3.new(0, 2, 0), Color3.fromRGB(150, 100, 58), 8, 6, 0.3) end
	elseif kind == "owlOff" then
		local char = a[1]
		local r = char and char:FindFirstChild("HumanoidRootPart")
		if r then burst(r.Position + Vector3.new(1.4, 2, 0), Color3.fromRGB(150, 100, 58), 8, 6, 0.3) end
	elseif kind == "cornLand" then -- v197 Corn: kernel pop
		local spot, popT, delayT = a[1], a[2] or 2.4, a[3] or 0.5
		if typeof(spot) == "Vector3" then
			sound("Fuse", spot, 0.6)
			local cob = V197.model("Corn", 6)
			if cob then
				pcall(function() cob:PivotTo(CFrame.new(spot + Vector3.new(0, 0.6, 0)) * CFrame.Angles(math.pi / 2, math.random() * 6.28, 0)) end)
				Debris:AddItem(cob, delayT + popT + 0.3)
				task.delay(delayT, function()
					local t0 = os.clock()
					while cob.Parent and os.clock() - t0 < popT do
						pcall(function() cob:PivotTo(cob:GetPivot() * CFrame.new(math.random() * 0.1 - 0.05, 0, 0)) end)
						task.wait(0.05)
					end
				end)
			end
			ringFx(spot + Vector3.new(0, 0.2, 0), Color3.fromRGB(255, 220, 80), 1, 18, 0.5)
		end
	elseif kind == "cornPop" then
		local spot, victim = a[1], a[2]
		if typeof(spot) == "Vector3" then
			local vr = victim and victim:FindFirstChild("HumanoidRootPart")
			local tgt = vr and vr.Position or (spot + Vector3.new(math.random() * 10 - 5, 0, math.random() * 10 - 5))
			local k = Instance.new("Part") k.Shape = Enum.PartType.Ball k.Size = Vector3.new(0.7, 0.7, 0.7) k.Color = Color3.fromRGB(255, 252, 235) k.Material = Enum.Material.SmoothPlastic
			k.Anchored = true k.CanCollide = false k.CanQuery = false k.CanTouch = false k.CastShadow = false k.Position = spot + Vector3.new(0, 1, 0) k.Parent = Workspace
			Debris:AddItem(k, 0.5)
			local from = k.Position
			task.spawn(function()
				local t0 = os.clock()
				while k.Parent do
					local u = math.clamp((os.clock() - t0) / 0.3, 0, 1)
					k.Position = from:Lerp(tgt, u) + Vector3.new(0, math.sin(u * math.pi) * 4, 0)
					if u >= 1 then k:Destroy() break end
					task.wait()
				end
			end)
			sound("BubblePop", spot, 0.5)
			if vr then V197.pop(victim, "POP!", Color3.fromRGB(255, 230, 120), 0.5) end
		end
	elseif kind == "cornDone" then
		local spot = a[1]
		if typeof(spot) == "Vector3" then burst(spot + Vector3.new(0, 1, 0), Color3.fromRGB(255, 250, 220), 12, 8, 0.35) end
	elseif kind == "stapled" then -- v197 Stapler
		local victim, pos, pin = a[1], a[2], a[3] or 1.2
		local vr = victim and victim:FindFirstChild("HumanoidRootPart")
		if vr then
			sound("TrapSnap", vr, 0.8)
			for _, off in ipairs({ Vector3.new(-0.6, -2.9, 0), Vector3.new(0.6, -2.9, 0) }) do
				local st = Instance.new("Part") st.Size = Vector3.new(0.9, 0.12, 0.25) st.Color = Color3.fromRGB(200, 205, 215) st.Material = Enum.Material.Metal
				st.Anchored = true st.CanCollide = false st.CanQuery = false st.CanTouch = false st.CastShadow = false st.Position = vr.Position + off st.Parent = Workspace
				Debris:AddItem(st, pin)
			end
		end
		V197.pop(victim, "STAPLED!", Color3.fromRGB(220, 225, 235), 0.9)
		if victim == player.Character then flashNote("stapled to the floor!") end
	elseif kind == "sprinklerOn" then -- v197 Sprinkler: tick-tick-tick (drawn from the server's clock: no per-tick remotes)
		local m, pos, face, R, life, arc, per, slow, arm = a[1], a[2], a[3], a[4] or 16, a[5] or 8.6, a[6] or 140, a[7] or 2.4, a[8] or 2.0, a[9] or 0.4
		if typeof(pos) == "Vector3" and typeof(face) == "Vector3" then
			sound("Splat", pos, 0.6)
			task.spawn(function()
				local t0 = os.clock()
				local half = math.rad(arc / 2)
				local lastTick = 0
				while os.clock() - t0 < life and (not m or m.Parent) do
					local u = os.clock() - t0
					local kk = u % per
					local fast = kk >= slow
					local ang = fast and (half - 2 * half * ((kk - slow) / (per - slow))) or (-half + 2 * half * (kk / slow))
					local jet = Vector3.new(face.X * math.cos(ang) - face.Z * math.sin(ang), 0, face.X * math.sin(ang) + face.Z * math.cos(ang))
					if fast or os.clock() - lastTick > 0.18 then
						lastTick = os.clock()
						for d = 3, R, fast and 2.5 or 3.5 do
							local w = Instance.new("Part") w.Shape = Enum.PartType.Ball w.Size = Vector3.new(0.6, 0.6, 0.6) w.Color = Color3.fromRGB(150, 210, 255) w.Material = Enum.Material.Glass w.Transparency = 0.3
							w.Anchored = true w.CanCollide = false w.CanQuery = false w.CanTouch = false w.CastShadow = false
							w.Position = pos + jet * d + Vector3.new(0, 1 + math.sin(d / R * math.pi) * 2.5, 0) w.Parent = Workspace
							TweenService:Create(w, TweenInfo.new(0.35), { Transparency = 1, Position = w.Position - Vector3.new(0, 1, 0) }):Play()
							Debris:AddItem(w, 0.35)
						end
						if not fast then sound("Squeak", pos, 0.15) end
					end
					task.wait(fast and 0.05 or 0.06)
				end
			end)
		end
	elseif kind == "sprinkled" then
		local victim, pos, fast = a[1], a[2], a[3]
		if typeof(pos) == "Vector3" then burst(pos + Vector3.new(0, 1, 0), Color3.fromRGB(150, 210, 255), fast and 14 or 6, fast and 10 or 5, 0.3) end
		if fast then V197.pop(victim, "WHOOSH!", Color3.fromRGB(150, 210, 255), 0.8) end
	elseif kind == "tentSet" then -- v197 Tent: pop-up
		local m, pos, arm = a[1], a[2], a[3] or 0.35
		if typeof(pos) == "Vector3" then ringFx(pos + Vector3.new(0, 0.2, 0), Color3.fromRGB(255, 160, 60), 1, 12, arm) end
		if m and m.Parent then
			pcall(function()
				local pv = m:GetPivot()
				local sc = m:GetScale()
				m:ScaleTo(sc * 0.2)
				m:PivotTo(pv)
				task.delay(arm, function() if m.Parent then m:ScaleTo(sc) m:PivotTo(pv) end end)
			end)
		end
	elseif kind == "tentPop" then
		local m, pos, R = a[1], a[2], a[3] or 6
		if typeof(pos) == "Vector3" then
			sound("Boing", pos, 1) sound("Whoosh", pos, 0.8)
			ringFx(pos + Vector3.new(0, 0.2, 0), Color3.fromRGB(255, 160, 60), 1, R * 2.4, 0.4)
			burst(pos + Vector3.new(0, 2, 0), Color3.fromRGB(255, 180, 90), 18, 16, 0.5)
		end
	elseif kind == "tentBounce" then
		local m, victim, pos = a[1], a[2], a[3]
		if typeof(pos) == "Vector3" then sound("Boing", pos, 0.7) burst(pos, Color3.fromRGB(255, 160, 60), 8, 8, 0.3) end
	elseif kind == "radioBuild" then -- v197 Radio: bass drop
		local m, pos, build, R = a[1], a[2], a[3] or 2.6, a[4] or 15
		if typeof(pos) == "Vector3" then
			ringFx(pos + Vector3.new(0, 0.2, 0), Color3.fromRGB(255, 80, 80), R * 2, R * 2, build)
			task.spawn(function()
				local t0 = os.clock()
				local n = 0
				while os.clock() - t0 < build do
					local u = (os.clock() - t0) / build
					n += 1
					sound("Drum", pos, 0.3 + u * 0.6)
					ringFx(pos + Vector3.new(0, 0.3, 0), Color3.fromRGB(150, 225, 200), 1, R * 2 * (0.4 + u * 0.6), 0.3)
					task.wait(0.45 - u * 0.33)
				end
			end)
		end
	elseif kind == "radioDrop" then
		local m, pos, R = a[1], a[2], a[3] or 15
		if typeof(pos) == "Vector3" then
			sound("Boom", pos, 1.2) sound("Thunder", pos, 0.6)
			for k = 0, 2 do task.delay(k * 0.08, function() ringFx(pos + Vector3.new(0, 0.3 + k, 0), Color3.fromRGB(150, 225, 200), 2, R * 2.2, 0.45) end) end
			burst(pos + Vector3.new(0, 2, 0), Color3.fromRGB(150, 225, 200), 24, 20, 0.6)
			local cam = Workspace.CurrentCamera
			local r = player.Character and player.Character:FindFirstChild("HumanoidRootPart")
			if cam and r and (r.Position - pos).Magnitude < R * 1.6 then
				task.spawn(function() for k = 1, 8 do cam.CFrame = cam.CFrame * CFrame.new((math.random() - 0.5) * 0.4, (math.random() - 0.5) * 0.4, 0) task.wait() end end)
			end
		end
	elseif kind == "bagelHop" then -- v190 Bagel: everything bagel
		local char, from, victim, b, T = a[1], a[2], a[3], a[4] or 1, a[5] or 0.22
		local vr = victim and victim:FindFirstChild("HumanoidRootPart")
		if typeof(from) == "Vector3" and vr then
			if b == 1 then sound("Throw", from, 1) end
			local tpl = ItemSystem:FindFirstChild("Assets") and ItemSystem.Assets:FindFirstChild("Bagel")
			local bg = tpl and tpl:Clone()
			if bg then
				pcall(function() bg:ScaleTo(7) end)
				for _, q in ipairs(bg:GetDescendants()) do if q:IsA("BasePart") then q.Anchored = true q.CanCollide = false q.CanQuery = false q.CanTouch = false end end
				bg.Parent = Workspace
				Debris:AddItem(bg, T + 0.2)
				task.spawn(function()
					local t0 = os.clock()
					while bg.Parent do
						local k = math.clamp((os.clock() - t0) / T, 0, 1)
						local p = from:Lerp(vr.Parent and vr.Position or from, k) + Vector3.new(0, math.sin(k * math.pi) * (3 + b * 0.4), 0)
						pcall(function() bg:PivotTo(CFrame.new(p) * CFrame.Angles(0, (os.clock() - t0) * 18, 0) * CFrame.Angles(math.pi / 2, 0, 0)) end)
						if k >= 1 then bg:Destroy() break end
						task.wait()
					end
				end)
			end
			task.delay(T, function()
				if not vr.Parent then return end
				sound("Boing", vr, 0.8 + b * 0.12)
				burst(vr.Position + Vector3.new(0, 1, 0), Color3.fromRGB(250, 240, 210), 6 + b * 2, 8, 0.25)
				local head = victim:FindFirstChild("Head")
				if head then
					local bb = Instance.new("BillboardGui") bb.Size = UDim2.fromOffset(90, 40) bb.StudsOffset = Vector3.new(0, 3, 0) bb.AlwaysOnTop = true bb.MaxDistance = 140
					local tl = Instance.new("TextLabel") tl.Size = UDim2.fromScale(1, 1) tl.BackgroundTransparency = 1 tl.Text = "x" .. b tl.TextColor3 = Color3.fromRGB(255, 200, 90)
					tl.TextStrokeTransparency = 0 tl.TextScaled = true tl.Font = Enum.Font.GothamBlack tl.Parent = bb
					bb.Adornee = head bb.Parent = head
					TweenService:Create(bb, TweenInfo.new(0.7), { StudsOffset = Vector3.new(0, 5, 0) }):Play()
					Debris:AddItem(bb, 0.7)
				end
			end)
		end
		if victim == player.Character then flashNote("BAGELED!") end
	elseif kind == "bagelEnd" then
		local char, pos = a[1], a[2]
		if typeof(pos) == "Vector3" then burst(pos, Color3.fromRGB(240, 230, 200), 10, 6, 0.3) end
	elseif kind == "bagelMiss" or kind == "snipMiss" then
		local char, pos = a[1], a[2]
		if typeof(pos) == "Vector3" then burst(pos + Vector3.new(0, 1, 0), Color3.fromRGB(230, 220, 200), 8, 5, 0.3) end
		if char == player.Character then flashNote("nobody close enough") end
	elseif kind == "torpedoOn" then -- v190 Periscope: torpedo under the floor
		local char, start, f, L, sp = a[1], a[2], a[3], a[4] or 36, a[5] or 30
		if typeof(start) == "Vector3" and typeof(f) == "Vector3" then
			sound("Bubbles", start, 1) sound("Whoosh", start, 0.6)
			local floorY = start.Y - 2.9
			task.spawn(function()
				local t0 = os.clock()
				while os.clock() - t0 < L / sp + 0.05 do
					local d = math.min((os.clock() - t0) * sp, L)
					local p = Vector3.new(start.X, floorY + 0.3, start.Z) + f * d
					burst(p, Color3.fromRGB(200, 235, 255), 3, 4, 0.3)
					local w = Instance.new("Part") w.Shape = Enum.PartType.Cylinder w.Size = Vector3.new(0.1, 1.6, 1.6) w.Color = Color3.fromRGB(120, 200, 255) w.Material = Enum.Material.Neon w.Transparency = 0.5
					w.Anchored = true w.CanCollide = false w.CanQuery = false w.CanTouch = false w.CastShadow = false w.CFrame = CFrame.new(p) * CFrame.Angles(0, 0, math.pi / 2) w.Parent = Workspace
					TweenService:Create(w, TweenInfo.new(0.5), { Transparency = 1, Size = Vector3.new(0.1, 3, 3) }):Play()
					Debris:AddItem(w, 0.5)
					task.wait(0.06)
				end
			end)
		end
		if char == player.Character then flashNote("TORPEDO away!") end
	elseif kind == "torpedoBoom" then
		local char, pos, victim = a[1], a[2], a[3]
		if typeof(pos) == "Vector3" then
			sound("Boom", pos, 0.9) sound("Bubbles", pos, 1.3)
			local base = pos - Vector3.new(0, 2.8, 0)
			for k = 0, 5 do task.delay(k * 0.04, function() burst(base + Vector3.new(0, k * 1.6, 0), Color3.fromRGB(140, 210, 255), 12, 12, 0.5) end) end
			ringFx(base, Color3.fromRGB(140, 210, 255), 1, 9, 0.4)
			local tpl = ItemSystem:FindFirstChild("Assets") and ItemSystem.Assets:FindFirstChild("Periscope")
			local pm = tpl and tpl:Clone()
			if pm then
				pcall(function() pm:ScaleTo(6) end)
				for _, q in ipairs(pm:GetDescendants()) do if q:IsA("BasePart") then q.Anchored = true q.CanCollide = false q.CanQuery = false q.CanTouch = false end end
				pm:PivotTo(CFrame.new(base - Vector3.new(0, 3, 0)))
				pm.Parent = Workspace
				Debris:AddItem(pm, 1.2)
				task.spawn(function()
					local t0 = os.clock()
					while pm.Parent do
						local u = os.clock() - t0
						local h = u < 0.25 and (u / 0.25) * 4 or (u < 0.8 and 4 or 4 - (u - 0.8) * 10)
						pcall(function() pm:PivotTo(CFrame.new(base + Vector3.new(0, h - 3, 0)) * CFrame.Angles(0, u * 6, 0)) end)
						task.wait()
					end
				end)
			end
		end
		if victim == player.Character then flashNote("TORPEDOED from below!") end
	elseif kind == "torpedoFizzle" then
		local char, pos = a[1], a[2]
		if typeof(pos) == "Vector3" then burst(pos - Vector3.new(0, 2.6, 0), Color3.fromRGB(200, 235, 255), 10, 6, 0.4) end
	elseif kind == "thermalOn" then -- v190 Thermos: thermal column
		local char, c, R, dur = a[1], a[2], a[3] or 7, a[4] or 5
		if typeof(c) == "Vector3" then
			sound("Whoosh", c, 0.8) sound("Bubbles", c, 0.6)
			local col = Instance.new("Part") col.Shape = Enum.PartType.Cylinder col.Size = Vector3.new(16, R * 2, R * 2) col.Color = Color3.fromRGB(255, 170, 110)
			col.Material = Enum.Material.ForceField col.Transparency = 0.3 col.Anchored = true col.CanCollide = false col.CanQuery = false col.CanTouch = false col.CastShadow = false
			col.CFrame = CFrame.new(c + Vector3.new(0, 5, 0)) * CFrame.Angles(0, 0, math.pi / 2) col.Parent = Workspace
			Debris:AddItem(col, dur + 0.3)
			ringFx(c - Vector3.new(0, 2.8, 0), Color3.fromRGB(255, 160, 100), 1, R * 2, 0.5)
			task.spawn(function()
				local t0 = os.clock()
				while col.Parent and os.clock() - t0 < dur do
					local ang, rr = math.random() * math.pi * 2, math.random() * R
					local p = c + Vector3.new(math.cos(ang) * rr, -2.5, math.sin(ang) * rr)
					local s = Instance.new("Part") s.Shape = Enum.PartType.Ball s.Size = Vector3.new(0.8, 0.8, 0.8) s.Color = Color3.fromRGB(255, 245, 235) s.Material = Enum.Material.SmoothPlastic s.Transparency = 0.4
					s.Anchored = true s.CanCollide = false s.CanQuery = false s.CanTouch = false s.CastShadow = false s.Position = p s.Parent = Workspace
					TweenService:Create(s, TweenInfo.new(1.2), { Position = p + Vector3.new(0, 12, 0), Transparency = 1, Size = Vector3.new(2, 2, 2) }):Play()
					Debris:AddItem(s, 1.2)
					task.wait(0.08)
				end
			end)
		end
		if char == player.Character then flashNote("THERMAL! knock the floaters") end
	elseif kind == "thermalIn" then
		local char, victim = a[1], a[2]
		if victim == player.Character then flashNote("floating in hot air...") end
		local r = victim and victim:FindFirstChild("HumanoidRootPart")
		if r then sound("Whoosh", r, 0.5) end
	elseif kind == "thermalHit" then
		local victim, pos = a[1], a[2]
		if typeof(pos) == "Vector3" then burst(pos, Color3.fromRGB(255, 180, 120), 10, 10, 0.4) end
	elseif kind == "thermalOff" then
		local char, c = a[1], a[2]
		if typeof(c) == "Vector3" then burst(c + Vector3.new(0, 4, 0), Color3.fromRGB(255, 240, 230), 12, 6, 0.6) end
	elseif kind == "snipOn" then -- v190 Lobster: snip snip
		local char, from, victim, T = a[1], a[2], a[3], a[4] or 0.35
		local vr = victim and victim:FindFirstChild("HumanoidRootPart")
		if typeof(from) == "Vector3" and vr then
			sound("Throw", from, 1)
			local tpl = ItemSystem:FindFirstChild("Assets") and ItemSystem.Assets:FindFirstChild("Lobster")
			local lb = tpl and tpl:Clone()
			if lb then
				pcall(function() lb:ScaleTo(6) end)
				for _, q in ipairs(lb:GetDescendants()) do if q:IsA("BasePart") then q.Anchored = true q.CanCollide = false q.CanQuery = false q.CanTouch = false end end
				lb.Parent = Workspace
				Debris:AddItem(lb, T + 0.9)
				task.spawn(function()
					local t0 = os.clock()
					while lb.Parent do
						local u = os.clock() - t0
						local k = math.clamp(u / T, 0, 1)
						local tgt = vr.Parent and vr.Position or from
						local p = from:Lerp(tgt, k) + Vector3.new(0, math.sin(k * math.pi) * 4, 0)
						local look = Vector3.new(tgt.X - from.X, 0, tgt.Z - from.Z)
						if look.Magnitude < 0.1 then look = Vector3.new(0, 0, -1) end
						local snap = (k >= 1) and math.sin(u * 30) * 0.25 or 0
						pcall(function() lb:PivotTo(CFrame.lookAt(p, p + look.Unit) * CFrame.Angles(snap, 0, 0)) end)
						if u > T + 0.8 then lb:Destroy() break end
						task.wait()
					end
				end)
			end
		end
	elseif kind == "snipped" then
		local char, victim, pos, toolName, cut, left = a[1], a[2], a[3], a[4] or "", a[5] or 0, a[6] or -1
		if typeof(pos) == "Vector3" then
			sound("Chain", pos, 1.4) sound("Splat", pos, 0.6)
			burst(pos + Vector3.new(0, 1, 0), Color3.fromRGB(240, 70, 60), 12, 10, 0.3)
			local head = victim and victim:FindFirstChild("Head")
			if head then
				local bb = Instance.new("BillboardGui") bb.Size = UDim2.fromOffset(170, 44) bb.StudsOffset = Vector3.new(0, 3.4, 0) bb.AlwaysOnTop = true bb.MaxDistance = 160
				local tl = Instance.new("TextLabel") tl.Size = UDim2.fromScale(1, 1) tl.BackgroundTransparency = 1 tl.TextColor3 = Color3.fromRGB(255, 110, 90)
				tl.Text = (cut > 0 and toolName ~= "") and ("SNIP! " .. toolName .. (left == 0 and " gone" or (" -" .. cut))) or "PINCH!"
				tl.TextStrokeTransparency = 0 tl.TextScaled = true tl.Font = Enum.Font.GothamBlack tl.Parent = bb
				bb.Adornee = head bb.Parent = head
				TweenService:Create(bb, TweenInfo.new(1.1), { StudsOffset = Vector3.new(0, 5.5, 0) }):Play()
				Debris:AddItem(bb, 1.1)
			end
		end
		if victim == player.Character and cut > 0 then flashNote(left == 0 and "your item got SNIPPED!" or "SNIP! half your uses are gone") end
	elseif kind == "llamaOn" then -- v190 Llama: spit + buck kick
		local m, pos = a[1], a[2]
		if typeof(pos) == "Vector3" then sound("Squeak", pos, 0.6) burst(pos + Vector3.new(0, 1, 0), Color3.fromRGB(240, 230, 215), 10, 6, 0.4) end
	elseif kind == "llamaSpit" then
		local m, from, victim = a[1], a[2], a[3]
		local vr = victim and victim:FindFirstChild("HumanoidRootPart")
		if typeof(from) == "Vector3" and vr then
			sound("Splat", from, 0.7)
			local g = Instance.new("Part") g.Shape = Enum.PartType.Ball g.Size = Vector3.new(0.9, 0.9, 0.9) g.Color = Color3.fromRGB(170, 220, 120) g.Material = Enum.Material.Glass g.Transparency = 0.2
			g.Anchored = true g.CanCollide = false g.CanQuery = false g.CanTouch = false g.CastShadow = false g.Position = from g.Parent = Workspace
			Debris:AddItem(g, 0.3)
			task.spawn(function()
				local t0 = os.clock()
				while g.Parent do
					local k = math.clamp((os.clock() - t0) / 0.25, 0, 1)
					g.Position = from:Lerp(vr.Parent and vr.Position + Vector3.new(0, 1.2, 0) or from, k) + Vector3.new(0, math.sin(k * math.pi) * 1.5, 0)
					if k >= 1 then
						burst(g.Position, Color3.fromRGB(170, 220, 120), 12, 8, 0.35)
						sound("Splat", g.Position, 1)
						g:Destroy() break
					end
					task.wait()
				end
			end)
			if typeof(m) == "Instance" and m.Parent then
				local cf0 = m:GetPivot()
				task.spawn(function()
					for i = 1, 6 do if not m.Parent then break end m:PivotTo(cf0 * CFrame.Angles(math.sin(i * 1.3) * 0.12 * (1 - i / 7), 0, 0)) task.wait(0.03) end
					if m.Parent then m:PivotTo(cf0) end
				end)
			end
		end
		if victim == player.Character then flashNote("PTOO! the llama spat on you") end
	elseif kind == "llamaKick" then
		local m, victim, pos = a[1], a[2], a[3]
		local vr = victim and victim:FindFirstChild("HumanoidRootPart")
		if vr then sound("BatHit", vr, 1.1) burst(vr.Position, Color3.fromRGB(240, 230, 215), 14, 14, 0.4) end
		if typeof(m) == "Instance" and m.Parent then
			local cf0 = m:GetPivot()
			task.spawn(function()
				-- rear up: tip forward onto the front legs, back legs kick out
				for i = 1, 8 do if not m.Parent then break end m:PivotTo(cf0 * CFrame.Angles(-math.sin(i / 8 * math.pi) * 0.45, 0, 0)) task.wait(0.03) end
				if m.Parent then m:PivotTo(cf0) end
			end)
		end
		if victim == player.Character then flashNote("never stand behind a llama!") end
	elseif kind == "jinxOn" then -- v188 Salt Shaker: spilled salt, jinxed
		local char, from, victim, dur = a[1], a[2], a[3], a[4] or 8
		local head = victim and victim:FindFirstChild("Head")
		if typeof(from) == "Vector3" and head then
			sound("Throw", from, 0.8)
			for k = 1, 6 do
				local g = Instance.new("Part") g.Shape = Enum.PartType.Ball g.Size = Vector3.new(0.35, 0.35, 0.35) g.Color = Color3.fromRGB(250, 250, 255) g.Material = Enum.Material.SmoothPlastic
				g.Anchored = true g.CanCollide = false g.CanQuery = false g.CanTouch = false g.CastShadow = false g.Parent = Workspace
				local to = head.Position + Vector3.new(math.random() * 2 - 1, 1.5 + math.random(), math.random() * 2 - 1)
				g.Position = from + Vector3.new(0, 2, 0)
				TweenService:Create(g, TweenInfo.new(0.3 + k * 0.04, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), { Position = to }):Play()
				Debris:AddItem(g, 0.45 + k * 0.04)
			end
			task.delay(0.35, function()
				if not head.Parent then return end
				sound("Shrink", head, 0.7)
				burst(head.Position + Vector3.new(0, 1.2, 0), Color3.fromRGB(245, 245, 255), 14, 6, 0.3)
				local bb = Instance.new("BillboardGui") bb.Name = "SOPJinxTag" bb.Size = UDim2.fromOffset(130, 40) bb.StudsOffset = Vector3.new(0, 3.2, 0) bb.AlwaysOnTop = true bb.MaxDistance = 160
				local tl = Instance.new("TextLabel") tl.Size = UDim2.fromScale(1, 1) tl.BackgroundTransparency = 1 tl.Text = "JINXED" tl.TextColor3 = Color3.fromRGB(190, 120, 255)
				tl.TextStrokeTransparency = 0 tl.TextScaled = true tl.Font = Enum.Font.GothamBlack tl.Parent = bb
				bb.Adornee = head bb.Parent = head
				Debris:AddItem(bb, dur)
				-- a little cloud of salt keeps drizzling on them
				local att = Instance.new("Attachment") att.Name = "SOPJinxSalt" att.Position = Vector3.new(0, 2.2, 0) att.Parent = head
				local pe = Instance.new("ParticleEmitter") pe.Color = ColorSequence.new(Color3.fromRGB(250, 250, 255)) pe.Size = NumberSequence.new(0.12)
				pe.Rate = 18 pe.Lifetime = NumberRange.new(0.6, 0.9) pe.Speed = NumberRange.new(1, 2) pe.SpreadAngle = Vector2.new(40, 40) pe.Acceleration = Vector3.new(0, -14, 0)
				pe.LightEmission = 0.3 pe.Parent = att
				Debris:AddItem(att, dur)
			end)
		end
		if victim == player.Character then flashNote("JINXED! your items might BACKFIRE") end
		if char == player.Character and victim then flashNote("salt spilled... bad luck for them") end
	elseif kind == "jinxBackfire" then
		local char, id, pos = a[1], a[2], a[3]
		if typeof(pos) == "Vector3" then
			sound("Splat", pos, 1) sound("Zap", pos, 0.6)
			burst(pos + Vector3.new(0, 1, 0), Color3.fromRGB(245, 245, 255), 20, 14, 0.35)
			burst(pos + Vector3.new(0, 1, 0), Color3.fromRGB(80, 70, 90), 10, 8, 0.6)
			local head = char and char:FindFirstChild("Head")
			if head then
				local bb = Instance.new("BillboardGui") bb.Size = UDim2.fromOffset(150, 44) bb.StudsOffset = Vector3.new(0, 4.6, 0) bb.AlwaysOnTop = true bb.MaxDistance = 160
				local tl = Instance.new("TextLabel") tl.Size = UDim2.fromScale(1, 1) tl.BackgroundTransparency = 1 tl.Text = "BACKFIRE!" tl.TextColor3 = Color3.fromRGB(255, 120, 90)
				tl.TextStrokeTransparency = 0 tl.TextScaled = true tl.Font = Enum.Font.GothamBlack tl.Parent = bb
				bb.Adornee = head bb.Parent = head
				TweenService:Create(bb, TweenInfo.new(0.9), { StudsOffset = Vector3.new(0, 6.5, 0) }):Play()
				Debris:AddItem(bb, 0.9)
			end
		end
		if char == player.Character then flashNote("BACKFIRE! bad luck...") end
	elseif kind == "jinxMiss" or kind == "barrowMiss" then
		local char, pos = a[1], a[2]
		if typeof(pos) == "Vector3" then burst(pos + Vector3.new(0, 1, 0), Color3.fromRGB(230, 230, 240), 8, 5, 0.3) end
		if char == player.Character then flashNote("nobody close enough") end
	elseif kind == "blubberOn" then -- v188 Walrus: blubber
		local char, dur = a[1], a[2] or 6
		local r = char and char:FindFirstChild("HumanoidRootPart")
		local head = char and char:FindFirstChild("Head")
		if r then
			sound("Boing", r, 1)
			local old = char:FindFirstChild("SOPBlubber") if old then old:Destroy() end
			local f = Instance.new("Folder") f.Name = "SOPBlubber" f.Parent = char
			local b = Instance.new("Part") b.Name = "Blob" b.Shape = Enum.PartType.Ball b.Size = Vector3.new(6.4, 6.4, 6.4) b.Color = Color3.fromRGB(150, 110, 85)
			b.Material = Enum.Material.SmoothPlastic b.Transparency = 0.6 b.CanCollide = false b.CanQuery = false b.CanTouch = false b.Massless = true b.CastShadow = false
			b.CFrame = r.CFrame b.Parent = f
			local w = Instance.new("WeldConstraint") w.Part0 = r w.Part1 = b w.Parent = b
			local tpl = ItemSystem:FindFirstChild("Assets") and ItemSystem.Assets:FindFirstChild("Walrus")
			local wm = tpl and head and tpl:Clone()
			if wm then
				pcall(function() wm:ScaleTo(5) end)
				for _, q in ipairs(wm:GetDescendants()) do if q:IsA("BasePart") then q.Anchored = false q.CanCollide = false q.CanQuery = false q.CanTouch = false q.Massless = true end end
				wm:PivotTo(head.CFrame * CFrame.new(0, 1.5, 0))
				wm.Parent = f
				for _, q in ipairs(wm:GetDescendants()) do if q:IsA("BasePart") then local ww = Instance.new("WeldConstraint") ww.Part0 = head ww.Part1 = q ww.Parent = q end end
			end
			TweenService:Create(b, TweenInfo.new(0.25, Enum.EasingStyle.Back, Enum.EasingDirection.Out), { Size = Vector3.new(7, 7, 7) }):Play()
			Debris:AddItem(f, dur + 0.2)
		end
		if char == player.Character then flashNote("BLUBBER! bump into them") end
	elseif kind == "blubberBounce" or kind == "blubberWobble" then
		local char, victim, pos = a[1], a[2], a[3]
		if kind == "blubberWobble" then pos = a[2] end
		local f = char and char:FindFirstChild("SOPBlubber")
		local b = f and f:FindFirstChild("Blob")
		if b then
			b.Size = Vector3.new(8, 6, 8)
			TweenService:Create(b, TweenInfo.new(0.35, Enum.EasingStyle.Elastic, Enum.EasingDirection.Out), { Size = Vector3.new(7, 7, 7) }):Play()
		end
		if typeof(pos) == "Vector3" then sound("Boing", pos, kind == "blubberBounce" and 1.1 or 0.6) burst(pos, Color3.fromRGB(170, 130, 100), 8, 8, 0.4) end
	elseif kind == "blubberOff" then
		local char = a[1]
		local f = char and char:FindFirstChild("SOPBlubber") if f then f:Destroy() end
	elseif kind == "barrowOn" then -- v188 Wheelbarrow: runaway barrow
		local char, from, victim, dur = a[1], a[2], a[3], a[4] or 5
		local vr = victim and victim:FindFirstChild("HumanoidRootPart")
		if vr then
			sound("Throw", from, 0.8) sound("Whoosh", vr, 0.8)
			local old = victim:FindFirstChild("SOPBarrow") if old then old:Destroy() end
			local tpl = ItemSystem:FindFirstChild("Assets") and ItemSystem.Assets:FindFirstChild("Wheelbarrow")
			local wb = tpl and tpl:Clone()
			if wb then
				wb.Name = "SOPBarrow"
				pcall(function() wb:ScaleTo(7) end)
				local wheel = {}
				for _, q in ipairs(wb:GetDescendants()) do if q:IsA("BasePart") then q.Anchored = false q.CanCollide = false q.CanQuery = false q.CanTouch = false q.Massless = true if q.Name == "Wheelbarrow_Wheel" or q.Name == "Wheelbarrow_Hub" then table.insert(wheel, q) end end end
				-- the tray sits under their seat, the wheel out in front
				wb:PivotTo(vr.CFrame * CFrame.new(0, -2.2, 2.6))
				wb.Parent = victim
				for _, q in ipairs(wb:GetDescendants()) do if q:IsA("BasePart") then local w = Instance.new("WeldConstraint") w.Part0 = vr w.Part1 = q w.Parent = q end end
				Debris:AddItem(wb, dur + 0.2)
				task.spawn(function()
					while wb.Parent and vr.Parent do
						if math.random() < 0.25 then burst(vr.Position - Vector3.new(0, 2.6, 0), Color3.fromRGB(150, 120, 90), 2, 4, 0.35) end
						task.wait(0.1)
					end
				end)
			end
			local head = victim:FindFirstChild("Head")
			if head then
				local bb = Instance.new("BillboardGui") bb.Name = "SOPBarrowTag" bb.Size = UDim2.fromOffset(150, 40) bb.StudsOffset = Vector3.new(0, 3, 0) bb.AlwaysOnTop = true bb.MaxDistance = 160
				local tl = Instance.new("TextLabel") tl.Size = UDim2.fromScale(1, 1) tl.BackgroundTransparency = 1 tl.Text = "NO BRAKES!" tl.TextColor3 = Color3.fromRGB(255, 90, 70)
				tl.TextStrokeTransparency = 0 tl.TextScaled = true tl.Font = Enum.Font.GothamBlack tl.Parent = bb
				bb.Adornee = head bb.Parent = head
				Debris:AddItem(bb, dur)
			end
		end
		if victim == player.Character then flashNote("RUNAWAY BARROW! it won't stop, steer hard") end
	elseif kind == "barrowOff" then
		local victim = a[1]
		local wb = victim and victim:FindFirstChild("SOPBarrow") if wb then wb:Destroy() end
		local head = victim and victim:FindFirstChild("Head")
		local tg = head and head:FindFirstChild("SOPBarrowTag") if tg then tg:Destroy() end
	elseif kind == "clawOn" then -- v188 Robot Arm: claw machine
		local m, pos = a[1], a[2]
		if typeof(pos) == "Vector3" then sound("Zap", pos, 0.5) ringFx(pos + Vector3.new(0, 0.2, 0), Color3.fromRGB(250, 200, 40), 1, 10, 0.5) end
	elseif kind == "clawGrab" then
		local m, victim, apos, goal = a[1], a[2], a[3], a[4]
		local vr = victim and victim:FindFirstChild("HumanoidRootPart")
		if vr and typeof(m) == "Instance" then
			sound("Chain", vr, 1) sound("Zap", vr, 0.7)
			local tip
			for _, q in ipairs(m:GetDescendants()) do if q:IsA("BasePart") and q.Name == "RobotArm_Claw" then tip = q end end
			local f = Instance.new("Folder") f.Name = "SOPClawFx" f.Parent = victim
			-- 3 steel prongs round their shoulders
			for k = 0, 2 do
				local ang = k * math.pi * 2 / 3
				local pr = Instance.new("Part") pr.Size = Vector3.new(0.35, 2.4, 0.35) pr.Color = Color3.fromRGB(190, 195, 205) pr.Material = Enum.Material.Metal
				pr.CanCollide = false pr.CanQuery = false pr.CanTouch = false pr.Massless = true
				pr.CFrame = vr.CFrame * CFrame.new(math.cos(ang) * 1.5, 1.6, math.sin(ang) * 1.5) * CFrame.Angles(math.sin(ang) * 0.5, 0, -math.cos(ang) * 0.5)
				pr.Parent = f
				local w = Instance.new("WeldConstraint") w.Part0 = vr w.Part1 = pr w.Parent = pr
			end
			local hub = Instance.new("Part") hub.Size = Vector3.new(1.4, 0.5, 1.4) hub.Color = Color3.fromRGB(250, 200, 40) hub.Material = Enum.Material.Metal
			hub.CanCollide = false hub.CanQuery = false hub.CanTouch = false hub.Massless = true hub.CFrame = vr.CFrame * CFrame.new(0, 2.9, 0) hub.Parent = f
			local wh = Instance.new("WeldConstraint") wh.Part0 = vr wh.Part1 = hub wh.Parent = hub
			local cable = Instance.new("Part") cable.Name = "Cable" cable.Size = Vector3.new(0.25, 0.25, 1) cable.Color = Color3.fromRGB(60, 60, 70) cable.Material = Enum.Material.Metal
			cable.Anchored = true cable.CanCollide = false cable.CanQuery = false cable.CanTouch = false cable.CastShadow = false cable.Parent = Workspace
			Debris:AddItem(f, 5) Debris:AddItem(cable, 5)
			-- where they're going: a red target ring over the drop
			if typeof(goal) == "Vector3" then
				local mk = Instance.new("Part") mk.Shape = Enum.PartType.Cylinder mk.Size = Vector3.new(0.2, 5, 5) mk.Color = Color3.fromRGB(255, 70, 60) mk.Material = Enum.Material.Neon mk.Transparency = 0.4
				mk.Anchored = true mk.CanCollide = false mk.CanQuery = false mk.CanTouch = false mk.CFrame = CFrame.new(goal - Vector3.new(0, 2, 0)) * CFrame.Angles(0, 0, math.pi / 2) mk.Parent = Workspace
				Debris:AddItem(mk, 2.6)
			end
			task.spawn(function()
				local base = typeof(apos) == "Vector3" and apos or vr.Position
				while f.Parent and cable.Parent and vr.Parent do
					local top = tip and tip.Parent and tip.Position or (base + Vector3.new(0, 8, 0))
					local hp = hub.Position
					local L = (top - hp).Magnitude
					if L > 0.1 then cable.Size = Vector3.new(0.25, 0.25, L) cable.CFrame = CFrame.lookAt(hp:Lerp(top, 0.5), top) end
					task.wait()
				end
				if cable.Parent then cable:Destroy() end
			end)
		end
		if victim == player.Character then flashNote("CLAW MACHINE! you're the prize") end
	elseif kind == "clawDrop" then
		local m, victim, pos, why = a[1], a[2], a[3], a[4]
		local f = victim and victim:FindFirstChild("SOPClawFx")
		if f then f:Destroy() end
		if typeof(pos) == "Vector3" then
			sound("Chain", pos, 0.8)
			if why == "drop" then sound("Squeak", pos, 1) burst(pos, Color3.fromRGB(250, 200, 40), 14, 10, 0.4) end
		end
		if victim == player.Character and why == "drop" then flashNote("dropped!") end
	elseif kind == "topsyOn" then -- v188 Mushroom Lamp: topsy-turvy
		local m, pos, R, dur = a[1], a[2], a[3] or 12, a[4] or 8
		if typeof(pos) == "Vector3" then
			sound("GravHum", pos, 0.8)
			local ring = Instance.new("Part") ring.Shape = Enum.PartType.Cylinder ring.Size = Vector3.new(0.15, R * 2, R * 2) ring.Color = Color3.fromRGB(255, 120, 200)
			ring.Material = Enum.Material.Neon ring.Transparency = 0.82 ring.Anchored = true ring.CanCollide = false ring.CanQuery = false ring.CanTouch = false ring.CastShadow = false
			ring.CFrame = CFrame.new(pos + Vector3.new(0, 0.15, 0)) * CFrame.Angles(0, 0, math.pi / 2) ring.Parent = Workspace
			Debris:AddItem(ring, dur + 0.6)
			local light
			if typeof(m) == "Instance" then
				for _, q in ipairs(m:GetDescendants()) do
					if q:IsA("BasePart") and q.Name == "MushroomLamp_Glow" then
						light = Instance.new("PointLight") light.Color = Color3.fromRGB(255, 140, 210) light.Range = R light.Brightness = 2 light.Parent = q
					end
				end
			end
			task.spawn(function()
				local t0 = os.clock()
				while ring.Parent and os.clock() - t0 < dur + 0.5 do
					local s = (os.clock() - t0) * 3
					ring.Transparency = 0.78 + math.sin(s) * 0.06
					ring.Color = Color3.fromHSV((0.85 + math.sin(s * 0.5) * 0.08) % 1, 0.55, 1)
					if math.random() < 0.3 then
						local ang, rr = math.random() * math.pi * 2, math.random() * R
						burst(pos + Vector3.new(math.cos(ang) * rr, 0.6 + math.random() * 2, math.sin(ang) * rr), Color3.fromHSV(math.random() * 0.2 + 0.8, 0.5, 1), 1, 2, 0.3)
					end
					task.wait(0.05)
				end
				if light then light:Destroy() end
			end)
		end
	elseif kind == "topsyIn" then
		local m, victim, linger = a[1], a[2], a[3] or 1.5
		local head = victim and victim:FindFirstChild("Head")
		if head and not head:FindFirstChild("SOPTopsyTag") then
			sound("GravHum", head, 0.5)
			local bb = Instance.new("BillboardGui") bb.Name = "SOPTopsyTag" bb.Size = UDim2.fromOffset(170, 40) bb.StudsOffset = Vector3.new(0, 3, 0) bb.AlwaysOnTop = true bb.MaxDistance = 160
			local tl = Instance.new("TextLabel") tl.Size = UDim2.fromScale(1, 1) tl.BackgroundTransparency = 1 tl.Text = "TOPSY-TURVY" tl.TextColor3 = Color3.fromRGB(255, 140, 220)
			tl.TextStrokeTransparency = 0 tl.TextScaled = true tl.Font = Enum.Font.GothamBlack tl.Rotation = 180 tl.Parent = bb
			bb.Adornee = head bb.Parent = head
			Debris:AddItem(bb, 10)
			task.spawn(function()
				local t0 = os.clock()
				while bb.Parent do
					tl.Rotation = 180 + math.sin((os.clock() - t0) * 4) * 12
					task.wait()
				end
			end)
		end
		if victim == player.Character then flashNote("TOPSY-TURVY! everything is BACKWARDS") end
	elseif kind == "crepeOn" then -- v187 Pancake: roll-up
		local char, from, victim, T, dur = a[1], a[2], a[3], a[4] or 0.35, a[5] or 3
		local vr = victim and victim:FindFirstChild("HumanoidRootPart")
		if typeof(from) == "Vector3" and vr then
			sound("Throw", from, 1)
			local tpl = ItemSystem:FindFirstChild("Assets") and ItemSystem.Assets:FindFirstChild("Pancake")
			local pr = tpl and tpl:Clone()
			if pr then
				for _, q in ipairs(pr:GetDescendants()) do if q:IsA("BasePart") and q.Name == "Pancake_Plate" then q:Destroy() end end
				pcall(function() pr:ScaleTo(6) end)
				for _, q in ipairs(pr:GetDescendants()) do if q:IsA("BasePart") then q.Anchored = true q.CanCollide = false q.CanQuery = false q.CanTouch = false end end
				pr.Parent = Workspace
				Debris:AddItem(pr, T + 0.3)
				task.spawn(function()
					local t0 = os.clock()
					while pr.Parent do
						local k = math.clamp((os.clock() - t0) / T, 0, 1)
						local p = from:Lerp(vr.Parent and vr.Position or from, k) + Vector3.new(0, math.sin(k * math.pi) * 5, 0)
						pcall(function() pr:PivotTo(CFrame.new(p) * CFrame.Angles(k * math.pi * 2, 0, 0)) end)
						if k >= 1 then pr:Destroy() break end
						task.wait()
					end
				end)
			end
			task.delay(T, function()
				if not vr.Parent then return end
				sound("Splat", vr, 1)
				-- the crepe: a golden cylinder wrapped round them
				local wrap = Instance.new("Part") wrap.Name = "SOPCrepeWrap" wrap.Shape = Enum.PartType.Cylinder wrap.Size = Vector3.new(4.6, 3.4, 3.4)
				wrap.Color = Color3.fromRGB(235, 180, 90) wrap.Material = Enum.Material.SmoothPlastic wrap.Transparency = 0.1
				wrap.Anchored = false wrap.CanCollide = false wrap.CanQuery = false wrap.CanTouch = false wrap.Massless = true
				wrap.CFrame = vr.CFrame * CFrame.Angles(0, 0, math.pi / 2) wrap.Parent = victim
				local w = Instance.new("WeldConstraint") w.Part0 = vr w.Part1 = wrap w.Parent = wrap
				local syrup = Instance.new("Part") syrup.Shape = Enum.PartType.Cylinder syrup.Size = Vector3.new(0.3, 2.6, 2.6)
				syrup.Color = Color3.fromRGB(150, 80, 20) syrup.Material = Enum.Material.Glass syrup.Transparency = 0.2
				syrup.Anchored = false syrup.CanCollide = false syrup.CanQuery = false syrup.CanTouch = false syrup.Massless = true
				syrup.CFrame = wrap.CFrame * CFrame.new(2.35, 0, 0) syrup.Parent = wrap
				local w2 = Instance.new("WeldConstraint") w2.Part0 = wrap w2.Part1 = syrup w2.Parent = syrup
				Debris:AddItem(wrap, dur)
			end)
		end
		if victim == player.Character then flashNote("ROLLED UP! you're a crepe") end
	elseif kind == "crepeHit" then
		local victim, pos = a[1], a[2]
		if typeof(pos) == "Vector3" then sound("Boing", pos, 0.8) burst(pos, Color3.fromRGB(235, 180, 90), 12, 10, 0.45) end
	elseif kind == "crepeOff" then
		local victim = a[1]
		local w = victim and victim:FindFirstChild("SOPCrepeWrap") if w then w:Destroy() end
	elseif kind == "crepeMiss" or kind == "starMiss" then
		local char, pos = a[1], a[2]
		if typeof(pos) == "Vector3" then burst(pos, Color3.fromRGB(200, 200, 210), 8, 5, 0.4) end
		if char == player.Character then flashNote("nobody close enough") end
	elseif kind == "flakeOn" then -- v187 Snowflake: kaleidoscope
		local char, from, victim, hover, a0, L = a[1], a[2], a[3], a[4] or 1, a[5] or 0, a[6] or 18
		local vr = victim and victim:FindFirstChild("HumanoidRootPart")
		if typeof(from) == "Vector3" and vr then
			sound("Throw", from, 1)
			local tpl = ItemSystem:FindFirstChild("Assets") and ItemSystem.Assets:FindFirstChild("Snowflake")
			local fl = tpl and tpl:Clone()
			if fl then
				pcall(function() fl:ScaleTo(14) end)
				for _, q in ipairs(fl:GetDescendants()) do if q:IsA("BasePart") then q.Anchored = true q.CanCollide = false q.CanQuery = false q.CanTouch = false q.CastShadow = false end end
				fl.Parent = Workspace
				Debris:AddItem(fl, hover + 0.4)
				task.spawn(function()
					local t0 = os.clock()
					while fl.Parent and vr.Parent do
						local k = math.clamp((os.clock() - t0) / 0.35, 0, 1)
						local p = from:Lerp(vr.Position + Vector3.new(0, 6, 0), k)
						pcall(function() fl:PivotTo(CFrame.new(p) * CFrame.Angles(0, (os.clock() - t0) * 6, 0)) end)
						if os.clock() - t0 > hover then break end
						task.wait()
					end
					if fl.Parent then fl:Destroy() end
				end)
			end
			-- faint guide lines on the floor so people see where the beams will go
			task.spawn(function()
				local guides = {}
				for k = 0, 5 do
					local ang = a0 + k * math.pi / 3
					local u = Vector3.new(math.cos(ang), 0, math.sin(ang))
					local g = Instance.new("Part") g.Size = Vector3.new(0.6, 0.1, L) g.Color = Color3.fromRGB(180, 230, 255) g.Material = Enum.Material.Neon g.Transparency = 0.7
					g.Anchored = true g.CanCollide = false g.CanQuery = false g.CanTouch = false g.CastShadow = false g.Parent = Workspace
					table.insert(guides, { g, u })
					Debris:AddItem(g, hover + 0.1)
				end
				local t0 = os.clock()
				while vr.Parent and os.clock() - t0 < hover do
					local c = vr.Position - Vector3.new(0, 2.9, 0)
					for _, gg in ipairs(guides) do gg[1].CFrame = CFrame.lookAt(c + gg[2] * (L / 2), c + gg[2] * L) end
					task.wait()
				end
			end)
		end
		if victim == player.Character then flashNote("KALEIDOSCOPE! get your friends off the lines") end
	elseif kind == "flakeBurst" then
		local victim, c, a0, L = a[1], a[2], a[3] or 0, a[4] or 18
		if typeof(c) == "Vector3" then
			sound("SnowHit", c, 1.2) sound("Zap", c, 0.8)
			for k = 0, 5 do
				local ang = a0 + k * math.pi / 3
				local u = Vector3.new(math.cos(ang), 0, math.sin(ang))
				local b = Instance.new("Part") b.Size = Vector3.new(0.7, 0.7, L) b.CFrame = CFrame.lookAt(c + u * (L / 2), c + u * L)
				b.Color = Color3.fromRGB(190, 235, 255) b.Material = Enum.Material.Neon b.Anchored = true b.CanCollide = false b.CanQuery = false b.CanTouch = false b.CastShadow = false b.Parent = Workspace
				TweenService:Create(b, TweenInfo.new(0.4), { Transparency = 1, Size = Vector3.new(0.1, 0.1, L) }):Play()
				Debris:AddItem(b, 0.45)
				burst(c + u * L, Color3.fromRGB(220, 245, 255), 8, 8, 0.4)
			end
		end
	elseif kind == "toiletOn" then -- v187 Toilet: gotta go
		local m, pos = a[1], a[2]
		if typeof(pos) == "Vector3" then sound("Bubbles", pos, 0.6) end
	elseif kind == "toiletCall" then
		local m, victim = a[1], a[2]
		local head = victim and victim:FindFirstChild("Head")
		if head then
			local g = Instance.new("BillboardGui") g.Name = "SOPGottaGoTag" g.Size = UDim2.fromOffset(150, 44) g.StudsOffset = Vector3.new(0, 3, 0) g.AlwaysOnTop = true g.MaxDistance = 160
			local tl = Instance.new("TextLabel") tl.Size = UDim2.fromScale(1, 1) tl.BackgroundTransparency = 1 tl.Text = "GOTTA GO!!" tl.TextColor3 = Color3.fromRGB(255, 230, 90)
			tl.TextStrokeTransparency = 0 tl.TextScaled = true tl.Font = Enum.Font.GothamBlack tl.Parent = g
			g.Adornee = head g.Parent = head
			Debris:AddItem(g, 6)
			sound("Squeak", head, 0.8)
		end
		if victim == player.Character then flashNote("you REALLY have to go... to the toilet") end
	elseif kind == "toiletSit" then
		local m, victim = a[1], a[2]
		local head = victim and victim:FindFirstChild("Head")
		local tag = head and head:FindFirstChild("SOPGottaGoTag")
		local tl = tag and tag:FindFirstChildOfClass("TextLabel")
		if tl then tl.Text = "ahhh..." end
		if typeof(m) == "Instance" then
			for _, q in ipairs(m:GetDescendants()) do
				if q:IsA("BasePart") and q.Name == "Toilet_Handle" then
					local cf = q.CFrame
					task.delay(0.9, function() if q.Parent then q.CFrame = cf * CFrame.Angles(0, 0, -0.6) task.delay(0.3, function() if q.Parent then q.CFrame = cf end end) end end)
				end
			end
		end
	elseif kind == "toiletFlush" then
		local m, victim, pos = a[1], a[2], a[3]
		local head = victim and victim:FindFirstChild("Head")
		local tag = head and head:FindFirstChild("SOPGottaGoTag") if tag then tag:Destroy() end
		if typeof(pos) == "Vector3" then
			sound("Bubbles", pos, 1.4) sound("Whoosh", pos, 1.2)
			for k = 1, 4 do task.delay(k * 0.05, function() burst(pos + Vector3.new(0, k * 1.5, 0), Color3.fromRGB(120, 200, 255), 10, 10, 0.5) end) end
			ringFx(pos - Vector3.new(0, 2, 0), Color3.fromRGB(120, 200, 255), 1, 8, 0.4)
		end
		if victim == player.Character then flashNote("FLUSHED!") end
		-- v189 polish: the lid SLAMS shut behind them, then pops open again for the next one
		if typeof(m) == "Instance" and m.Parent then
			local lid
			for _, q in ipairs(m:GetDescendants()) do if q:IsA("BasePart") and q.Name == "Toilet_Lid" then lid = q end end
			if lid and not lid:GetAttribute("SOPLidBusy") then
				lid:SetAttribute("SOPLidBusy", true)
				local k = lid.Size.X / 0.31
				local hinge = m:GetPivot() * CFrame.new(0, 0.445 * k, 0.15 * k)
				local rel = hinge:ToObjectSpace(lid.CFrame)
				local open = lid.CFrame
				task.spawn(function()
					local function swing(a0, a1, T)
						local t0 = os.clock()
						while lid.Parent do
							local u = math.clamp((os.clock() - t0) / T, 0, 1)
							lid.CFrame = hinge * CFrame.Angles(a0 + (a1 - a0) * u, 0, 0) * rel
							if u >= 1 then break end
							task.wait()
						end
					end
					task.wait(0.15)
					swing(0, -math.pi / 2, 0.12)
					if lid.Parent then sound("BatHit", lid.Position, 0.5) burst(lid.Position, Color3.fromRGB(150, 210, 255), 6, 6, 0.3) end
					task.wait(1.0)
					swing(-math.pi / 2, 0, 0.35)
					if lid.Parent then lid.CFrame = open lid:SetAttribute("SOPLidBusy", nil) end
				end)
			end
		end
	elseif kind == "bathOn" then -- v187 Bathtub: slosh
		local m, pos, axis, dur, every, R = a[1], a[2], a[3], a[4] or 8, a[5] or 1, a[6] or 12
		if typeof(pos) == "Vector3" then sound("Bubbles", pos, 1) ringFx(pos + Vector3.new(0, 0.2, 0), Color3.fromRGB(120, 200, 255), 1, R * 2, 0.5) end
		if typeof(m) == "Instance" then
			local bub
			for _, q in ipairs(m:GetDescendants()) do if q:IsA("BasePart") and q.Name == "Bathtub_Bubbles" then bub = q end end
			if bub then
				local cf0 = bub.CFrame
				task.spawn(function()
					local t0 = os.clock()
					while bub.Parent and os.clock() - t0 < dur + 0.5 do
						local s = math.sin((os.clock() - t0) * math.pi / every)
						bub.CFrame = cf0 + (typeof(axis) == "Vector3" and axis or Vector3.new(1, 0, 0)) * s * 0.8 + Vector3.new(0, math.abs(s) * 0.3, 0)
````

## s0453-part-4

Path: `StarterPlayer/StarterPlayerScripts/ItemClient.client.lua`

Class: LocalScript. Source line 9755; part 4 of 4. Full script SHA-256: `622be0e9448cced0d55425b01a6457bea211b061c761b4917fb5ae73f96df8fb`.

````lua
						if math.random() < 0.2 then burst(bub.Position + Vector3.new(0, 0.6, 0), Color3.fromRGB(240, 250, 255), 1, 3, 0.6) end
						task.wait()
					end
				end)
			end
		end
	elseif kind == "bathWave" then
		local m, pos, dir = a[1], a[2], a[3]
		if typeof(pos) == "Vector3" and typeof(dir) == "Vector3" then
			sound("Whoosh", pos, 0.6)
			for k = -2, 2 do burst(pos + dir * 3 + Vector3.new(-dir.Z, 0, dir.X) * k * 2, Color3.fromRGB(120, 200, 255), 6, 10, 0.5) end
		end
	elseif kind == "bellOn" then -- v187 Service Bell: last call
		local char, c, R, fuse = a[1], a[2], a[3] or 16, a[4] or 3
		if typeof(c) == "Vector3" then
			sound("PowerUp", c, 1)
			local ring = Instance.new("Part") ring.Shape = Enum.PartType.Cylinder ring.Size = Vector3.new(0.2, R * 2, R * 2)
			ring.CFrame = CFrame.new(c - Vector3.new(0, 2.85, 0)) * CFrame.Angles(0, 0, math.pi / 2)
			ring.Color = Color3.fromRGB(255, 210, 80) ring.Material = Enum.Material.Neon ring.Transparency = 0.75
			ring.Anchored = true ring.CanCollide = false ring.CanQuery = false ring.CanTouch = false ring.CastShadow = false ring.Parent = Workspace
			Debris:AddItem(ring, fuse + 0.3)
			local holder = Instance.new("Part") holder.Size = Vector3.new(0.2, 0.2, 0.2) holder.Transparency = 1 holder.Anchored = true holder.CanCollide = false holder.CanQuery = false holder.CanTouch = false
			holder.CFrame = CFrame.new(c + Vector3.new(0, 3, 0)) holder.Parent = ring
			-- v189 polish: a GIANT service bell sits in the middle of the ring; its button goes DING, then DING DING
			local tplB = ItemSystem:FindFirstChild("Assets") and ItemSystem.Assets:FindFirstChild("ServiceBell")
			local bm = tplB and tplB:Clone()
			local btn, btn0
			if bm then
				bm.Name = "SOPBigBell"
				pcall(function() bm:ScaleTo(10) end)
				for _, q in ipairs(bm:GetDescendants()) do if q:IsA("BasePart") then q.Anchored = true q.CanCollide = false q.CanQuery = false q.CanTouch = false if q.Name == "ServiceBell_Button" then btn = q end end end
				local fl = Vector3.new(0, 0, -1)
				local cr = char and char:FindFirstChild("HumanoidRootPart")
				if cr then local lv = cr.CFrame.LookVector fl = Vector3.new(lv.X, 0, lv.Z) if fl.Magnitude < 0.1 then fl = Vector3.new(0, 0, -1) end end
				local base = c - Vector3.new(0, 2.9, 0)
				bm:PivotTo(CFrame.lookAt(base, base - fl.Unit))
				bm.Parent = Workspace
				Debris:AddItem(bm, fuse + 0.8)
				if btn then btn0 = btn.CFrame end
			end
			local function press()
				if btn and btn.Parent then
					btn.CFrame = btn0 - Vector3.new(0, 0.22, 0)
					task.delay(0.08, function() if btn.Parent then btn.CFrame = btn0 end end)
				end
			end
			press()
			if btn then
				task.delay(fuse, function() press() task.delay(0.16, press) end)
			end
			local g = Instance.new("BillboardGui") g.Size = UDim2.fromOffset(160, 50) g.AlwaysOnTop = true g.MaxDistance = 200 g.Adornee = holder g.Parent = holder
			local tl = Instance.new("TextLabel") tl.Size = UDim2.fromScale(1, 1) tl.BackgroundTransparency = 1 tl.TextColor3 = Color3.fromRGB(255, 220, 90)
			tl.TextStrokeTransparency = 0 tl.TextScaled = true tl.Font = Enum.Font.GothamBlack tl.Parent = g
			task.spawn(function()
				local t0 = os.clock()
				while ring.Parent and os.clock() - t0 < fuse do
					local left = fuse - (os.clock() - t0)
					tl.Text = ("LAST CALL %d"):format(math.ceil(left))
					ring.Transparency = 0.75 - 0.4 * (1 - left / fuse) * (0.5 + 0.5 * math.sin(os.clock() * 12))
					task.wait()
				end
			end)
		end
	elseif kind == "bellLast" then
		local char, c, R = a[1], a[2], a[3] or 16
		if typeof(c) == "Vector3" then
			sound("PowerUp", c, 1.2) sound("Boom", c, 0.6)
			ringFx(c - Vector3.new(0, 2.8, 0), Color3.fromRGB(255, 210, 80), 1, R * 2, 0.4)
		end
	elseif kind == "parry" then -- v138 Tennis Racket: THWOCK, batted back
		local char, pos = a[1], a[2]
		if typeof(pos) == "Vector3" then sound("BatHit", pos, 1.3) burst(pos, Color3.fromRGB(220, 255, 120), 16, 16, 0.3) ringFx(pos, Color3.fromRGB(230, 255, 140), 0.5, 5, 0.25) end
		if char == player.Character then flashNote("PARRY!") end
	elseif kind == "snailBoom" then -- v138 Snail: it got them
		local pos = a[1]
		if typeof(pos) == "Vector3" then burst(pos + Vector3.new(0, 1, 0), Color3.fromRGB(255, 170, 210), 24, 18, 0.5) end
	elseif kind == "jellyCatch" then -- v138 Jelly: SPLORP, caught
		local pos, model, m = a[1], a[2], a[3]
		local r = model and model:FindFirstChild("HumanoidRootPart")
		if r then sound("Boing", r, 1.1) burst(r.Position, Color3.fromRGB(255, 110, 140), 16, 10, 0.4) end
		if m and m.Parent then
			local cf0 = m:GetPivot()
			task.spawn(function()
				for i = 1, 10 do
					if not m.Parent then break end
					local k = math.sin(i * 1.4) * (1 - i / 11)
					m:PivotTo(cf0 * CFrame.Angles(k * 0.18, 0, k * 0.14))
					task.wait(0.03)
				end
				if m.Parent then m:PivotTo(cf0) end
			end)
		end
		if model == player.Character then flashNote("CAUGHT by the jelly!") end
	elseif kind == "refill" then -- v138 Popsicle
		local char, n = a[1], a[2] or 0
		local r = char and char:FindFirstChild("HumanoidRootPart")
		if r then sound("PowerUp", r, 1) burst(r.Position, Color3.fromRGB(255, 190, 90), 20, 8, 0.4) burst(r.Position + Vector3.new(0, 1.5, 0), Color3.fromRGB(220, 245, 255), 12, 4, 0.6, "rbxasset://textures/particles/smoke_main.dds") end
		if char == player.Character then flashNote(n > 0 and ("REFILL! +1 use on " .. n .. " items") or "brr! (nothing to refill)") end
	elseif kind == "flash" then -- v138 Lightbulb: IDEA!
		local char, pos, R = a[1], a[2], a[3] or 32
		if typeof(pos) == "Vector3" then
			sound("Zap", pos, 1.2)
			local p = Instance.new("Part")
			p.Anchored = true p.CanCollide = false p.CanQuery = false p.CanTouch = false p.CastShadow = false
			p.Shape = Enum.PartType.Ball p.Material = Enum.Material.Neon p.Color = Color3.fromRGB(255, 250, 210) p.Transparency = 0.2
			p.Size = Vector3.new(2, 2, 2) p.CFrame = CFrame.new(pos + Vector3.new(0, 1.5, 0)) p.Parent = PFX.folder()
			local l = Instance.new("PointLight") l.Range = 40 l.Brightness = 8 l.Color = Color3.fromRGB(255, 250, 220) l.Parent = p
			TweenService:Create(p, TweenInfo.new(0.35), { Size = Vector3.new(14, 14, 14), Transparency = 1 }):Play()
			TweenService:Create(l, TweenInfo.new(0.5), { Brightness = 0 }):Play()
			Debris:AddItem(p, 0.6)
		end
	elseif kind == "blinded" then
		local model, dur = a[1], a[2] or 2.2
		if model == player.Character then
			local gui = Instance.new("ScreenGui")
			gui.Name = "SOPFlash" gui.IgnoreGuiInset = true gui.ResetOnSpawn = true gui.DisplayOrder = 50
			local f = Instance.new("Frame")
			f.Size = UDim2.fromScale(1, 1) f.BackgroundColor3 = Color3.fromRGB(255, 253, 240) f.BackgroundTransparency = 0 f.BorderSizePixel = 0
			f.Parent = gui
			gui.Parent = player:FindFirstChildOfClass("PlayerGui")
			TweenService:Create(f, TweenInfo.new(dur, Enum.EasingStyle.Quad, Enum.EasingDirection.In), { BackgroundTransparency = 1 }):Play()
			Debris:AddItem(gui, dur + 0.1)
			flashNote("BLINDED!")
		end
	elseif kind == "chuteArm" then -- v137 Parachute
		local char = a[1]
		local r = char and char:FindFirstChild("HumanoidRootPart")
		if r then sound("Equip", r, 1) end
		if char == player.Character then flashNote("PARACHUTE ON: fall off and it opens by itself") end
	elseif kind == "chute" then -- the canopy pops open above them
		local char, dur = a[1], a[2] or 3
		local hd = char and char:FindFirstChild("Head")
		local assets = RS:FindFirstChild("ItemSystem") and RS.ItemSystem:FindFirstChild("Assets")
		local tpl = assets and assets:FindFirstChild("ParachuteCanopy")
		if hd then
			sound("Whoosh", hd, 1.2)
			burst(hd.Position + Vector3.new(0, 3, 0), Color3.fromRGB(255, 200, 140), 12, 8, 0.4)
			local old = char:FindFirstChild("SOPChuteCanopy") if old then old:Destroy() end
			if tpl then
				local m = tpl:Clone()
				m.Name = "SOPChuteCanopy"
				for _, q in ipairs(m:GetDescendants()) do if q:IsA("BasePart") then q.Anchored = false q.CanCollide = false q.CanQuery = false q.CanTouch = false q.Massless = true q.CastShadow = false end end
				pcall(function() m:ScaleTo(1.25) end)
				m:PivotTo(hd.CFrame * CFrame.new(0, 0.6, 0))
				for _, q in ipairs(m:GetDescendants()) do if q:IsA("BasePart") then local w = Instance.new("WeldConstraint") w.Part0 = q w.Part1 = hd w.Parent = q end end
				m.Parent = char
				Debris:AddItem(m, dur + 0.3)
			end
		end
		if char == player.Character then flashNote("CHUTE! back you go") end
	elseif kind == "chuteEnd" then
		local char = a[1]
		local m = char and char:FindFirstChild("SOPChuteCanopy")
		if m then Debris:AddItem(m, 0.25) end
	elseif kind == "dough" then -- v135 Rolling Pin: rolled flat along the ground
		local model, dur, dir = a[1], a[2] or 1.1, a[3]
		local r = model and model:FindFirstChild("HumanoidRootPart")
		if r then
			sound("Pan", r, 1.1)
			burst(r.Position - Vector3.new(0, 2, 0), Color3.fromRGB(250, 245, 230), 16, 8, 0.5, "rbxasset://textures/particles/smoke_main.dds")
			task.spawn(function()
				local t0 = os.clock()
				while os.clock() - t0 < dur and r.Parent do
					if math.floor((os.clock() - t0) * 10) % 3 == 0 then burst(r.Position - Vector3.new(0, 1.6, 0), Color3.fromRGB(245, 240, 225), 2, 4, 0.4) end
					task.wait(0.1)
				end
			end)
		end
		if model == player.Character then flashNote("ROLLED like dough!") end
	elseif kind == "spongeUp" then -- v135 Sponge
		local char, dur = a[1], a[2] or 6
		local tool = char and char:FindFirstChildOfClass("Tool")
		if tool then
			local h = Instance.new("Highlight")
			h.Name = "SOPSpongeGlow" h.FillTransparency = 0.8 h.FillColor = Color3.fromRGB(150, 220, 255) h.OutlineColor = Color3.fromRGB(160, 230, 255)
			h.Adornee = tool h.Parent = tool
			Debris:AddItem(h, dur)
		end
		if char == player.Character then flashNote("SPONGE UP! soak their hits") end
	elseif kind == "spongeSoak" then
		local model, n = a[1], a[2] or 1
		local r = model and model:FindFirstChild("HumanoidRootPart")
		if r then sound("Splat", r, 0.7 + n * 0.1) burst(r.Position, Color3.fromRGB(130, 200, 255), 8 + n * 4, 6, 0.3) end
		if model == player.Character then flashNote(("soaked %d/3"):format(n)) end
	elseif kind == "spongeSqueeze" then
		local char, pos, R, n = a[1], a[2], a[3] or 10, a[4] or 0
		if typeof(pos) == "Vector3" then
			sound("Splat", pos, 1.3)
			ringFx(pos + Vector3.new(0, -1.5, 0), Color3.fromRGB(120, 200, 255), 1, R * 2, 0.45)
			burst(pos, Color3.fromRGB(140, 210, 255), 20 + n * 10, 16 + n * 3, 0.4)
		end
		local tool = char and char:FindFirstChildOfClass("Tool")
		local g = tool and tool:FindFirstChild("SOPSpongeGlow") if g then g:Destroy() end
		if char == player.Character then flashNote(n > 0 and ("SQUEEZE! x" .. n) or "squeeze!") end
	elseif kind == "puffUp" then -- v135 Pufferfish: a big spiky ball round them
		local model, dur = a[1], a[2] or 2
		local r = model and model:FindFirstChild("HumanoidRootPart")
		local assets = RS:FindFirstChild("ItemSystem") and RS.ItemSystem:FindFirstChild("Assets")
		local tpl = assets and assets:FindFirstChild("Pufferfish")
		if r then
			sound("Boing", r, 1.2)
			burst(r.Position, Color3.fromRGB(255, 190, 80), 18, 12, 0.4)
			if tpl then
				local m = tpl:Clone()
				m.Name = "SOPPuffBall"
				for _, q in ipairs(m:GetDescendants()) do if q:IsA("BasePart") then q.Anchored = false q.CanCollide = false q.CanQuery = false q.CanTouch = false q.Massless = true q.CastShadow = false end end
				pcall(function() m:ScaleTo(4.5) end)
				m:PivotTo(r.CFrame)
				for _, q in ipairs(m:GetDescendants()) do if q:IsA("BasePart") then local w = Instance.new("WeldConstraint") w.Part0 = q w.Part1 = r w.Parent = q end end
				m.Parent = model
				Debris:AddItem(m, dur + 0.1)
			end
		end
		if model == player.Character then flashNote("PUFFED UP! you're floating away") end
	elseif kind == "puffDown" then
		local model = a[1]
		local o = model and model:FindFirstChild("SOPPuffBall")
		local r = model and model:FindFirstChild("HumanoidRootPart")
		if r then sound("BubblePop", r, 1) burst(r.Position, Color3.fromRGB(255, 200, 110), 14, 10, 0.3) end
		if o then o:Destroy() end
	elseif kind == "ricochet" then -- v135 Hockey puck: TING to the next one
		local from, to = a[1], a[2]
		if typeof(from) == "Vector3" then sound("Pan", from, 1.3) burst(from, Color3.fromRGB(220, 235, 255), 10, 12, 0.25) end
	elseif kind == "ufo" then -- v135 UFO: a green tractor beam from the saucer down to them
		local model, m, dur = a[1], a[2], a[3] or 2.3
		local r = model and model:FindFirstChild("HumanoidRootPart")
		if r then sound("Zap", r, 0.8) end
		local src = m and (m:FindFirstChild("UFOToy_Hull") or m:FindFirstChildWhichIsA("BasePart"))
		if r and src then
			local a0 = Instance.new("Attachment") a0.Name = "SOPUfoA" a0.Position = Vector3.new(0, -0.4, 0) a0.Parent = src
			local a1 = Instance.new("Attachment") a1.Name = "SOPUfoB" a1.Position = Vector3.new(0, -2.6, 0) a1.Parent = r
			local b = Instance.new("Beam")
			b.Attachment0 = a0 b.Attachment1 = a1 b.FaceCamera = true b.Segments = 1
			b.Width0 = 2.2 b.Width1 = 5.5 b.LightEmission = 1 b.LightInfluence = 0
			b.Color = ColorSequence.new(Color3.fromRGB(150, 255, 170))
			b.Transparency = NumberSequence.new(0.55)
			b.Parent = a0
			Debris:AddItem(a1, dur + 0.1)
			local l = Instance.new("PointLight") l.Color = Color3.fromRGB(140, 255, 160) l.Range = 12 l.Brightness = 2 l.Parent = src
		end
		if model == player.Character then flashNote("ABDUCTED!") end
	elseif kind == "ufoDrop" then
		local model = a[1]
		local r = model and model:FindFirstChild("HumanoidRootPart")
		if r then local o = r:FindFirstChild("SOPUfoB") if o then o:Destroy() end sound("Warp", r, 0.9) end
	elseif kind == "prick" then -- v134 Cactus: OUCH, spikes
		local pos, model, m = a[1], a[2], a[3]
		local r = model and model:FindFirstChild("HumanoidRootPart")
		if r then sound("Pow", r, 0.9) burst(r.Position, Color3.fromRGB(120, 200, 90), 14, 14, 0.25) end
		if m and m.Parent then
			local cf0 = m:GetPivot()
			task.spawn(function()
				for i = 1, 8 do
					if not m.Parent then break end
					m:PivotTo(cf0 * CFrame.Angles(math.sin(i * 1.9) * 0.12 * (1 - i / 9), 0, math.cos(i * 1.7) * 0.1 * (1 - i / 9)))
					task.wait(0.03)
				end
				if m.Parent then m:PivotTo(cf0) end
			end)
		end
		if model == player.Character then flashNote("OUCH! prickly") end
	elseif kind == "rake" then -- v134 Garden Rake: the handle whips up and WHACKS
		local pos, model, m = a[1], a[2], a[3]
		if typeof(pos) == "Vector3" then sound("Pan", pos, 1.2) end
		if m and m.Parent then
			local cf0 = m:GetPivot()
			task.spawn(function()
				for i = 1, 6 do
					if not m.Parent then break end
					m:PivotTo(cf0 * CFrame.Angles(math.rad(i * 13), 0, 0))
					task.wait(0.02)
				end
				task.wait(0.15)
				if m.Parent then m:PivotTo(cf0) end
			end)
		end
		local hd = model and model:FindFirstChild("Head")
		if hd then burst(hd.Position, Color3.fromRGB(255, 240, 120), 12, 10, 0.3) end
	elseif kind == "dizzy" then
		local model, dur = a[1], a[2] or 2.5
		local hd = model and model:FindFirstChild("Head")
		if hd then
			local bb = Instance.new("BillboardGui")
			bb.Size = UDim2.fromOffset(80, 50) bb.StudsOffsetWorldSpace = Vector3.new(0, 2.2, 0) bb.AlwaysOnTop = true bb.MaxDistance = 120
			local tl = Instance.new("TextLabel")
			tl.Size = UDim2.fromScale(1, 1) tl.BackgroundTransparency = 1 tl.Font = Enum.Font.FredokaOne tl.TextScaled = true
			tl.Text = "* @ *" tl.TextColor3 = Color3.fromRGB(255, 230, 90) tl.TextStrokeTransparency = 0 tl.Parent = bb
			bb.Parent = hd
			Debris:AddItem(bb, dur)
			task.spawn(function()
				local t0 = os.clock()
				while bb.Parent and os.clock() - t0 < dur do
					tl.Rotation = math.sin((os.clock() - t0) * 9) * 25
					RunService.RenderStepped:Wait()
				end
			end)
		end
		if model == player.Character then flashNote("WHACK! you're DIZZY") shake(0.8, 0.3) end
	elseif kind == "disco" then -- v134 Disco Ball: it spins and throws coloured lights around
		local pos, R, m, dur = a[1], a[2] or 14, a[3], a[4] or 5
		if typeof(pos) == "Vector3" then sound("Boing", pos, 1) ringFx(pos + Vector3.new(0, 0.3, 0), Color3.fromRGB(255, 120, 220), 1, R * 2, 0.6) end
		if m and m.Parent then
			local ball = m:FindFirstChild("DiscoBall_Light") or m:FindFirstChildWhichIsA("BasePart")
			local lights = {}
			if ball then
				local cols = { Color3.fromRGB(255, 80, 200), Color3.fromRGB(80, 220, 255), Color3.fromRGB(255, 230, 60), Color3.fromRGB(120, 255, 120) }
				for i, col in ipairs(cols) do
					local sl = Instance.new("SpotLight")
					sl.Color = col sl.Brightness = 6 sl.Range = 22 sl.Angle = 35 sl.Face = Enum.NormalId.Bottom
					sl.Parent = ball
					table.insert(lights, sl)
				end
				local pl = Instance.new("PointLight") pl.Color = Color3.fromRGB(255, 200, 255) pl.Range = 14 pl.Brightness = 2 pl.Parent = ball
				table.insert(lights, pl)
			end
			local cf0 = m:GetPivot()
			task.spawn(function()
				local t0 = os.clock()
				local glow = m:FindFirstChild("DiscoBall_Glow")
				while m.Parent and os.clock() - t0 < dur do
					local k = os.clock() - t0
					m:PivotTo(cf0 * CFrame.Angles(0, k * 2.5, 0))
					if glow then glow.Color = Color3.fromHSV((k * 0.8) % 1, 0.7, 1) end
					RunService.RenderStepped:Wait()
				end
				for _, l in ipairs(lights) do l:Destroy() end
			end)
		end
	elseif kind == "dancing" then
		local model, dur = a[1], a[2] or 4
		local hd = model and model:FindFirstChild("Head")
		if hd then
			local bb = Instance.new("BillboardGui")
			bb.Size = UDim2.fromOffset(60, 60) bb.StudsOffsetWorldSpace = Vector3.new(0, 2.4, 0) bb.AlwaysOnTop = true bb.MaxDistance = 120
			local tl = Instance.new("TextLabel")
			tl.Size = UDim2.fromScale(1, 1) tl.BackgroundTransparency = 1 tl.Font = Enum.Font.FredokaOne tl.TextScaled = true
			tl.Text = "~ d(^_^)b ~" tl.TextColor3 = Color3.fromRGB(255, 140, 230) tl.TextStrokeTransparency = 0 tl.Parent = bb
			bb.Parent = hd
			Debris:AddItem(bb, dur)
		end
		if model == player.Character then flashNote("DANCE PARTY! you can't stop dancing") end
	elseif kind == "melonSmash" then -- v132 Watermelon: SMASH, juice everywhere, 4 slices skid out in a cross
		local spot, dirs, range = a[1], a[2], a[3] or 15
		if typeof(spot) == "Vector3" then
			sound("Splat", spot, 1.3)
			burst(spot + Vector3.new(0, 1, 0), Color3.fromRGB(240, 70, 90), 30, 22, 0.5)
			burst(spot + Vector3.new(0, 0.8, 0), Color3.fromRGB(110, 190, 80), 14, 16, 0.45)
			burst(spot + Vector3.new(0, 0.6, 0), Color3.fromRGB(40, 30, 30), 10, 12, 0.18)
			ringFx(spot + Vector3.new(0, 0.3, 0), Color3.fromRGB(255, 110, 120), 1, 11, 0.4)
			local assets = RS:FindFirstChild("ItemSystem") and RS.ItemSystem:FindFirstChild("Assets")
			local tpl = assets and assets:FindFirstChild("WatermelonSlice")
			for i, dv in ipairs(typeof(dirs) == "table" and dirs or {}) do
				if typeof(dv) == "Vector3" and tpl then
					local m = tpl:Clone()
					for _, p in ipairs(m:GetDescendants()) do if p:IsA("BasePart") then p.Anchored = true p.CanCollide = false p.CanQuery = false p.CanTouch = false p.CastShadow = false end end
					pcall(function() m:ScaleTo(2.2) end)
					m.Parent = PFX.folder()
					local from = spot + Vector3.new(0, 0.7, 0)
					task.spawn(function()
						local t0, T = os.clock(), 0.5
						while m.Parent and os.clock() - t0 < T do
							local k = (os.clock() - t0) / T
							local pos = from + dv * range * (1 - (1 - k) * (1 - k)) + Vector3.new(0, math.sin(k * math.pi) * 1.2, 0)
							m:PivotTo(CFrame.lookAt(pos, pos + dv) * CFrame.Angles(0, k * 9 + i, 0))
							if math.floor(k * 10) % 3 == 0 then burst(pos, Color3.fromRGB(240, 80, 100), 1, 3, 0.25) end
							RunService.RenderStepped:Wait()
						end
						Debris:AddItem(m, 0.6)
					end)
				end
			end
		end
	elseif kind == "netUp" then -- v132 Fishing Net: held up, ready to catch
		local char, dur = a[1], a[2] or 3.5
		local r = char and char:FindFirstChild("HumanoidRootPart")
		if r then sound("Whoosh", r, 0.9) end
		local tool = char and char:FindFirstChildOfClass("Tool")
		local hoop = tool and tool:FindFirstChild("FishingNet_Hoop")
		if hoop then
			local h = Instance.new("Highlight")
			h.Name = "SOPNetGlow" h.FillTransparency = 1 h.OutlineColor = Color3.fromRGB(150, 220, 255) h.OutlineTransparency = 0.1
			h.Adornee = tool h.Parent = tool
			Debris:AddItem(h, dur)
		end
		if char == player.Character then flashNote("NET UP! catch shots from the front") end
	elseif kind == "netCatch" then
		local model, pos, got = a[1], a[2], a[3]
		if typeof(pos) == "Vector3" then sound("Pickup", pos, 1.2) burst(pos, Color3.fromRGB(235, 220, 175), 16, 10, 0.35) ringFx(pos, Color3.fromRGB(150, 220, 255), 1, 6, 0.3) end
		if model == player.Character then flashNote(got and ("CAUGHT! you got a " .. tostring(got)) or "CAUGHT!") end
	elseif kind == "confetti" then -- v132 Confetti Cannon: POP, a cone of party
		local char, pos, look = a[1], a[2], a[3]
		if typeof(pos) == "Vector3" and typeof(look) == "Vector3" then
			sound("Pow", pos, 1.2)
			local cols = { Color3.fromRGB(255, 90, 170), Color3.fromRGB(255, 214, 40), Color3.fromRGB(40, 200, 220), Color3.fromRGB(140, 230, 90), Color3.fromRGB(170, 110, 255) }
			for i = 1, 5 do
				local at = pos + Vector3.new(0, 1, 0) + look * (1.5 + i * 1.8)
				burst(at, cols[i], 10, 8 + i, 0.3)
			end
			ringFx(pos + Vector3.new(0, 1, 0) + look * 3, Color3.fromRGB(255, 240, 250), 1, 8, 0.25)
			burst(pos - look * 0.5, Color3.fromRGB(220, 220, 220), 8, 6, 0.6, "rbxasset://textures/particles/smoke_main.dds")
		end
		if char == player.Character then shake(0.5, 0.15) end
	elseif kind == "anchorOn" then -- v132 Anchor: THUD, and a chain from the anchor to you
		local char, m, spot, dur = a[1], a[2], a[3], a[4] or 6
		local r = char and char:FindFirstChild("HumanoidRootPart")
		if typeof(spot) == "Vector3" then
			sound("Pow", spot, 0.8)
			burst(spot + Vector3.new(0, 0.4, 0), Color3.fromRGB(150, 130, 110), 18, 12, 0.6, "rbxasset://textures/particles/smoke_main.dds")
			ringFx(spot + Vector3.new(0, 0.2, 0), Color3.fromRGB(200, 190, 170), 1, 9, 0.4)
		end
		local iron = m and (m:FindFirstChild("Anchor_Handle") or m:FindFirstChildWhichIsA("BasePart"))
		if r and iron then
			local a0 = Instance.new("Attachment") a0.Name = "SOPAnchorA" a0.Parent = iron
			local a1 = Instance.new("Attachment") a1.Name = "SOPAnchorB" a1.Position = Vector3.new(0, -0.6, 0) a1.Parent = r
			local b = Instance.new("Beam")
			b.Name = "SOPAnchorChain" b.Attachment0 = a0 b.Attachment1 = a1 b.FaceCamera = true b.Segments = 12
			b.Width0 = 0.32 b.Width1 = 0.32 b.CurveSize0 = -1.5 b.CurveSize1 = 1.5 b.LightInfluence = 1
			b.Color = ColorSequence.new(Color3.fromRGB(150, 156, 168)) b.Transparency = NumberSequence.new(0)
			b.Parent = a0
			Debris:AddItem(a0, dur + 0.2) Debris:AddItem(a1, dur + 0.2)
		end
		if char == player.Character then flashNote("ANCHORED! hits can't throw you far") end
	elseif kind == "anchorTug" then
		local char = a[1]
		local r = char and char:FindFirstChild("HumanoidRootPart")
		if r then sound("Chain", r, 1.1) burst(r.Position, Color3.fromRGB(190, 195, 205), 10, 10, 0.25) end
		if char == player.Character then shake(0.6, 0.15) flashNote("the chain holds!") end
	elseif kind == "anchorEnd" then
		local char = a[1]
		local r = char and char:FindFirstChild("HumanoidRootPart")
		if r then local o = r:FindFirstChild("SOPAnchorB") if o then o:Destroy() end end
	elseif kind == "squeak" then -- v132 Rubber Duck: SQUEAK! (it hops and squashes)
		local pos, R, m = a[1], a[2] or 18, a[3]
		if typeof(pos) == "Vector3" then
			sound("Squeak", pos, 1.3)
			ringFx(pos + Vector3.new(0, 1.5, 0), Color3.fromRGB(255, 220, 60), 1, R * 2, 0.5)
			burst(pos + Vector3.new(0, 2.5, 0), Color3.fromRGB(255, 240, 150), 10, 8, 0.35)
		end
		if m and m.Parent then
			local cf0 = m:GetPivot()
			task.spawn(function()
				for i = 1, 10 do
					if not m.Parent then break end
					local k = i / 10
					m:PivotTo(cf0 * CFrame.new(0, math.sin(k * math.pi) * 1.1, 0) * CFrame.Angles(0, 0, math.sin(k * math.pi * 2) * 0.25))
					task.wait(0.03)
				end
				if m.Parent then m:PivotTo(cf0) end
			end)
		end
	elseif kind == "lured" then
		local model, dur = a[1], a[2] or 1
		local hd = model and model:FindFirstChild("Head")
		if hd then
			local bb = Instance.new("BillboardGui")
			bb.Size = UDim2.fromOffset(60, 60) bb.StudsOffsetWorldSpace = Vector3.new(0, 2.4, 0) bb.AlwaysOnTop = true bb.MaxDistance = 120
			local tl = Instance.new("TextLabel")
			tl.Size = UDim2.fromScale(1, 1) tl.BackgroundTransparency = 1 tl.Font = Enum.Font.FredokaOne tl.TextScaled = true
			tl.Text = "<3" tl.TextColor3 = Color3.fromRGB(255, 120, 170) tl.TextStrokeTransparency = 0 tl.Parent = bb
			bb.Parent = hd
			Debris:AddItem(bb, dur)
		end
		if model == player.Character then flashNote("SQUEAK! you can't resist the duck") end
	elseif kind == "tangled" then -- v126 Bolas
		local model = a[1]
		local r = model and model:FindFirstChild("HumanoidRootPart")
		if r then sound("Chain", r, 1) burst(r.Position - Vector3.new(0, 1.5, 0), Color3.fromRGB(190, 160, 120), 12, 8, 0.4) end
		if model == player.Character then flashNote("TANGLED! you fell over") end
	elseif kind == "drill" then -- v126 Drill: whirr + sparks while it runs
		local model, dur = a[1], a[2] or 1.5
		local r = model and model:FindFirstChild("HumanoidRootPart")
		if r then local snd = sound("Zap", r, 0.6) if snd then snd.Looped = true Debris:AddItem(snd, dur) end end
		-- spin the bit on the held drill
		for _, t in ipairs(model and model:GetChildren() or {}) do
			if t:IsA("Tool") then
				local bit = t:FindFirstChild("Drill_Bit")
				if bit then
					task.spawn(function()
						local t0 = os.clock()
						while os.clock() - t0 < dur and bit.Parent do
							bit.LocalTransparencyModifier = (math.floor((os.clock() - t0) * 30) % 2 == 0) and 0 or 0.35
							RunService.RenderStepped:Wait()
						end
						if bit.Parent then bit.LocalTransparencyModifier = 0 end
					end)
				end
			end
		end
	elseif kind == "drillHit" then
		local model, pos = a[1], a[2]
		if typeof(pos) == "Vector3" then burst(pos + Vector3.new(0, 0.5, 0), Color3.fromRGB(255, 210, 90), 6, 14, 0.2) end
		if model == player.Character then shake(0.4, 0.1) end
	elseif kind == "drillEnd" then
		-- the looped whirr ends by itself
	elseif kind == "pied" then -- v126 Pie
		local model, dur, lost = a[1], a[2] or 3, a[3]
		local h = model and model:FindFirstChild("Head")
		if h then sound("Splat", h, 1.2) burst(h.Position, Color3.fromRGB(255, 250, 240), 20, 12, 0.5) end
		if model == player.Character then
			flashNote(lost and ("PIE'D! your " .. lost .. " went flying") or "PIE'D!")
			local gui = Instance.new("ScreenGui")
			gui.Name = "SOPPie" gui.IgnoreGuiInset = true gui.ResetOnSpawn = true gui.DisplayOrder = 49
			local rnd = Random.new()
			for i = 1, 6 do
				local f = Instance.new("Frame")
				local sz = rnd:NextNumber(0.18, 0.32)
				f.Size = UDim2.fromScale(sz, sz * 1.5)
				f.Position = UDim2.fromScale(rnd:NextNumber(0.1, 0.75), rnd:NextNumber(0.05, 0.6))
				f.BackgroundColor3 = Color3.fromRGB(255, 250, 238) f.BackgroundTransparency = 0.08 f.BorderSizePixel = 0
				local cr = Instance.new("UICorner") cr.CornerRadius = UDim.new(0.5, 0) cr.Parent = f
				f.Parent = gui
				task.delay(dur * rnd:NextNumber(0.4, 0.8), function()
					if f.Parent then TweenService:Create(f, TweenInfo.new(0.8), { BackgroundTransparency = 1, Position = f.Position + UDim2.fromScale(0, 0.15) }):Play() end
				end)
			end
			gui.Parent = player:FindFirstChildOfClass("PlayerGui")
			Debris:AddItem(gui, dur + 0.9)
		end
	elseif kind == "pieDisarm" then
		local model, name, at = a[1], a[2], a[3]
		if typeof(at) == "Vector3" then
			local p = Instance.new("Part")
			p.Size = Vector3.new(0.8, 0.8, 0.8) p.Shape = Enum.PartType.Ball p.Material = Enum.Material.Neon
			p.Color = Color3.fromRGB(255, 220, 120) p.CanCollide = false p.CanQuery = false p.CanTouch = false p.Anchored = true
			p.CFrame = CFrame.new(at) p.Parent = PFX.folder()
			local away = Vector3.new(math.random() - 0.5, 0, math.random() - 0.5)
			away = away.Magnitude > 0.05 and away.Unit or Vector3.new(1, 0, 0)
			TweenService:Create(p, TweenInfo.new(0.7, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), { CFrame = CFrame.new(at + away * 12 + Vector3.new(0, 6, 0)), Transparency = 1, Size = Vector3.new(0.2, 0.2, 0.2) }):Play()
			Debris:AddItem(p, 0.75)
		end
	elseif kind == "vacuum" then -- v126 Leaf Blower: whoosh + leaves swirling in toward the nozzle
		local model, dur = a[1], a[2] or 2
		local r = model and model:FindFirstChild("HumanoidRootPart")
		if r then
			local snd = sound("Wind", r, 1) if snd then snd.Looped = true Debris:AddItem(snd, dur + 0.3) end
			local at = Instance.new("Attachment") at.Position = Vector3.new(0, 0.5, -16) at.Parent = r
			local pe = Instance.new("ParticleEmitter")
			pe.Texture = "rbxasset://textures/particles/sparkles_main.dds"
			pe.Color = ColorSequence.new({ ColorSequenceKeypoint.new(0, Color3.fromRGB(255, 150, 40)), ColorSequenceKeypoint.new(0.5, Color3.fromRGB(110, 196, 64)), ColorSequenceKeypoint.new(1, Color3.fromRGB(250, 200, 50)) })
			pe.Size = NumberSequence.new(0.5)
			pe.Lifetime = NumberRange.new(0.6, 0.8)
			pe.Speed = NumberRange.new(20, 26)
			pe.EmissionDirection = Enum.NormalId.Back
			pe.SpreadAngle = Vector2.new(25, 25)
			pe.Rotation = NumberRange.new(0, 360) pe.RotSpeed = NumberRange.new(-200, 200)
			pe.Rate = 40
			pe.Parent = at
			task.delay(dur, function() pe.Enabled = false end)
			Debris:AddItem(at, dur + 1)
		end
		if model == player.Character then flashNote("SUCK... then BLOW") end
	elseif kind == "blowBlast" then
		local model, pos, lk = a[1], a[2], a[3]
		if typeof(pos) == "Vector3" and typeof(lk) == "Vector3" then
			sound("Pow", pos, 1) sound("Wind", pos, 1.3)
			burst(pos + lk * 4 + Vector3.new(0, 1, 0), Color3.fromRGB(255, 170, 60), 26, 30, 0.5)
		end
	elseif kind == "ballGone" then
		local pos = a[1]
		if typeof(pos) == "Vector3" then burst(pos, Color3.fromRGB(180, 180, 190), 8, 6, 0.6, "rbxasset://textures/particles/smoke_main.dds") end
	elseif kind == "placed" then
		local itemId, pos, model, fuse = a[1], a[2], a[3], a[4]
		burst(pos + Vector3.new(0, 0.3, 0), Color3.fromRGB(200, 190, 170), 8, 6, 0.4, "rbxasset://textures/particles/smoke_main.dds")
		if itemId == "Pinata" and model then -- v116: it wobbles harder and harder until it bursts
			task.spawn(function()
				local parts = {}
				for _, p in ipairs(model:GetChildren()) do if p:IsA("BasePart") then parts[p] = p.CFrame end end
				local t0 = os.clock()
				while model.Parent and os.clock() - t0 < (fuse or 1.6) do
					local k = (os.clock() - t0) / (fuse or 1.6)
					local ang = math.sin((os.clock() - t0) * (10 + 20 * k)) * math.rad(6 + 14 * k)
					local pivot = CFrame.new(pos)
					for p, cf0 in pairs(parts) do if p.Parent then p.CFrame = pivot * CFrame.Angles(0, 0, ang) * pivot:ToObjectSpace(cf0) end end
					task.wait(0.03)
				end
			end)
			fuse = 0
		end
		if itemId == "ClockBomb" and model then -- v128: the clock hand sweeps one full turn over the fuse
			task.spawn(function()
				local hand = model:FindFirstChild("ClockBomb_Hand", true)
				local body = model:FindFirstChild("ClockBomb_Body", true)
				if not (hand and body) then return end
				local cf0, c, ax = hand.CFrame, body.Position, model:GetPivot().LookVector
				local t0 = os.clock()
				local f = fuse or 3
				while model.Parent and hand.Parent and os.clock() - t0 < f do
					local ang = (os.clock() - t0) / f * math.pi * 2
					hand.CFrame = CFrame.new(c) * CFrame.fromAxisAngle(ax, -ang) * CFrame.new(-c) * cf0
					task.wait(0.03)
				end
			end)
		end
		if itemId == "TNT" and model then -- v201: the server's 5-4-3-2-1 billboard gets a local scale-pop (bigger on the red 3-2-1) + a beep
			task.spawn(function()
				local bb = model:FindFirstChild("SOPFuseCountdown", true) or model:WaitForChild("SOPFuseCountdown", 1)
				if not bb then
					for _, d in ipairs(model:GetDescendants()) do if d.Name == "SOPFuseCountdown" then bb = d break end end
				end
				local lbl = bb and bb:FindFirstChild("Num")
				local pop = lbl and lbl:FindFirstChild("Pop")
				if not (lbl and pop) then return end
				local host = bb.Parent
				local function beat()
					local n = tonumber(lbl.Text) or 5
					local big = n <= 3
					pop.Scale = big and 1.45 or 1.2
					TweenService:Create(pop, TweenInfo.new(big and 0.35 or 0.25, Enum.EasingStyle.Back, Enum.EasingDirection.Out), { Scale = 1 }):Play()
					if host and host:IsA("BasePart") then
						local s = Instance.new("Sound")
						s.SoundId = TNT_BEEP
						s.Volume = big and 0.55 or 0.35
						s.PlaybackSpeed = big and 1.25 or 1
						s.RollOffMaxDistance = 90
						s.Parent = host
						s:Play()
						Debris:AddItem(s, 1.5)
					end
				end
				beat()
				local conn
				conn = lbl:GetPropertyChangedSignal("Text"):Connect(beat)
				bb.AncestryChanged:Connect(function() if not bb:IsDescendantOf(game) and conn then conn:Disconnect() conn = nil end end)
			end)
		end
		if (fuse or 0) > 0 and model then
			-- lit TNT: hissing fuse + a white blink that speeds up until the blast
			local snd = sound("Fuse", model.PrimaryPart or model:FindFirstChildWhichIsA("BasePart"))
			if snd then snd.Looped = true Debris:AddItem(snd, fuse) end
			task.spawn(function()
				local t0 = os.clock()
				while model.Parent and os.clock() - t0 < fuse do
					flashModel(model, WHITE)
					local left = fuse - (os.clock() - t0)
					task.wait(math.clamp(left / 5, 0.08, 0.45))
				end
			end)
		end
	elseif kind == "opt123Hit" then
		local itemId, model, word = a[1], a[2], a[7]
		local f = RS:FindFirstChild("Options123Nov12")
		if f and f.Value and itemId == "BananaPeel" and word == "SLIP!" then
			V197.pop(model, "SLIP!", Color3.fromRGB(255, 214, 40), 0.65, true)
		end
	elseif kind == "trap" then
		local itemId, pos, model, ownerId, dur = a[1], a[2], a[3], a[4], a[5]
		if itemId == "BananaPeel" then -- v103: a slip, not a snap
			isound("BananaPeel", "hit", "Whoosh", pos, 1.2) -- v287: a squeaky slip (was the generic whoosh)
			burst(pos + Vector3.new(0, 0.4, 0), Color3.fromRGB(250, 225, 90), 12, 12, 0.35)
			if model == player.Character then shake(1.0, 0.2) flashNote("SLIPPED!") end
		else
			sound("TrapSnap", pos)
			burst(pos + Vector3.new(0, 0.5, 0), Color3.fromRGB(200, 205, 215), 14, 14, 0.4)
			flashModel(model, Color3.fromRGB(255, 120, 100))
			if model == player.Character then shake(1.4, 0.2) flashNote("TRAPPED!") end
		end
		if ownerId == player.UserId and model ~= player.Character then showHitmarker(true) sound("HitMarker", nil, 0.7) confirmHit(itemId, false) end -- v200: not for your own trap (v287: + hit-confirm)
	end
end)
````

