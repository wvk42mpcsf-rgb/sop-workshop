# v1377 source pack 41

Dated Nov 26, 2026 reference, exported Nov 26. Not the current game. Redacted placeholders must never be deployed. These are excerpts from separate scripts, not one executable file. Use the script index to find every part and its original path. No code has been changed.

## s0452-part-2

Path: `StarterPlayer/StarterPlayerScripts/ItemClient.client.lua`

Class: LocalScript. Source line 3527; part 2 of 4. Full script SHA-256: `dafbe65c50c2958e4d4be05224b8f18999d111689ac625256d4d0468440af7ae`.

````lua
			d.Parent = PFX.folder()
			task.spawn(function()
				local t0 = os.clock()
				while d.Parent and sr.Parent and os.clock() - t0 < 0.45 do
					local k = (os.clock() - t0) / 0.45
					local p2 = pos:Lerp(sr.Position + Vector3.new(0, 1, 0), k) + Vector3.new(0, math.sin(k * math.pi) * 3, 0)
					d:PivotTo(CFrame.new(p2) * CFrame.Angles(0, os.clock() * 25, 0))
					RunService.Heartbeat:Wait()
				end
				d:Destroy()
			end)
		end
	elseif kind == "frisbeeCaught" then
		local shooter = a[1]
		local sr = shooter and shooter:FindFirstChild("HumanoidRootPart")
		if sr then sound("Pickup", sr, 1) burst(sr.Position + Vector3.new(0, 1, 0), Color3.fromRGB(255, 170, 70), 10, 6, 0.3) end
		if shooter == player.Character then flashNote("CAUGHT IT! throw kept") end
	elseif kind == "slimed" then -- v143 Slime: a green blob rides their head
		local model, dur = a[1], a[2] or 4
		local hd = model and model:FindFirstChild("Head")
		local tpl = ItemSystem:FindFirstChild("Assets") and ItemSystem.Assets:FindFirstChild("SlimeBlob")
		if hd then
			sound("Splat", hd, 1.1)
			burst(hd.Position, Color3.fromRGB(130, 240, 100), 14, 8, 0.4)
			local blob = tpl and tpl:Clone()
			if blob then
				local parts = {}
				for _, q in ipairs(blob:GetDescendants()) do if q:IsA("BasePart") then table.insert(parts, q) end end
				if blob:IsA("BasePart") then table.insert(parts, blob) end
				pcall(function() blob:ScaleTo(1.7) end)
				for _, q in ipairs(parts) do q.Anchored = false q.CanCollide = false q.CanQuery = false q.CanTouch = false q.Massless = true end
				local main = parts[1]
				blob:PivotTo(hd.CFrame * CFrame.new(0, hd.Size.Y * 0.5 + 0.2, 0))
				for _, q in ipairs(parts) do
					local w = Instance.new("WeldConstraint") w.Part0 = hd w.Part1 = q w.Parent = q
				end
				blob.Name = "SOPSlimeHat"
				blob.Parent = model
				Debris:AddItem(blob, dur)
			end
		end
		if model == player.Character then flashNote("SLIMED! you can't stop hopping!") end
	elseif kind == "slimeHop" then
		local model = a[1]
		local r = model and model:FindFirstChild("HumanoidRootPart")
		if r then sound("Boing", r, 0.9) burst(r.Position - Vector3.new(0, 2.5, 0), Color3.fromRGB(130, 240, 100), 6, 5, 0.3) end
	elseif kind == "unslimed" then
		local model = a[1]
		local h = model and model:FindFirstChild("SOPSlimeHat")
		if h then h:Destroy() end
	elseif kind == "rainOn" then -- v143 Rain Cloud: drops fall from its belly the whole time
		local m, life = a[1], a[2] or 8
		local cloud = m and (m:FindFirstChild("RainCloud_Cloud") or m:FindFirstChildWhichIsA("BasePart", true))
		local drops = m and m:FindFirstChild("RainCloud_Drops")
		if drops then drops.Transparency = 1 end
		if cloud then
			local att = Instance.new("Attachment") att.Position = Vector3.new(0, -cloud.Size.Y * 0.4, 0) att.Parent = cloud
			local pe = Instance.new("ParticleEmitter")
			pe.Texture = "rbxasset://textures/particles/sparkles_main.dds" pe.Color = ColorSequence.new(Color3.fromRGB(110, 170, 255))
			pe.Size = NumberSequence.new(0.22) pe.Lifetime = NumberRange.new(0.6, 0.8) pe.Rate = 90
			pe.Speed = NumberRange.new(14, 18) pe.EmissionDirection = Enum.NormalId.Bottom pe.SpreadAngle = Vector2.new(12, 12)
			pe.Shape = Enum.ParticleEmitterShape.Box pe.ShapeStyle = Enum.ParticleEmitterShapeStyle.Volume
			pe.Acceleration = Vector3.new(0, -20, 0) pe.Parent = att
			Debris:AddItem(att, life)
			sound("Wind", cloud, 0.5)
		end
	elseif kind == "rained" then
		local model = a[1]
		if model == player.Character then flashNote("rain cloud! you can't jump, run!") end
	elseif kind == "rainZap" then
		local pos, R = a[1], a[2] or 3.6
		if typeof(pos) == "Vector3" then
			sound("Thunder", pos, 1.3)
			local bolt = Instance.new("Part")
			bolt.Anchored = true bolt.CanCollide = false bolt.CanQuery = false bolt.CanTouch = false bolt.CastShadow = false
			bolt.Material = Enum.Material.Neon bolt.Color = Color3.fromRGB(255, 250, 170)
			bolt.Size = Vector3.new(0.6, 12, 0.6)
			bolt.CFrame = CFrame.new(pos - Vector3.new(0, 6, 0))
			bolt.Parent = PFX.folder()
			TweenService:Create(bolt, TweenInfo.new(0.3), { Transparency = 1, Size = Vector3.new(1.4, 12, 1.4) }):Play()
			Debris:AddItem(bolt, 0.35)
			burst(pos - Vector3.new(0, 11, 0), Color3.fromRGB(255, 250, 170), 20, 18, 0.35)
			ringFx(pos - Vector3.new(0, 11.5, 0), Color3.fromRGB(255, 245, 160), 1, R * 3, 0.3)
		end
	elseif kind == "frosting" then -- v143 Cupcake: sticky pink frosting glow
		local char, dur = a[1], a[2] or 5
		local hl = Instance.new("Highlight")
		hl.Name = "SOPFrostingGlow" hl.FillColor = Color3.fromRGB(255, 150, 210) hl.FillTransparency = 0.6
		hl.OutlineColor = Color3.fromRGB(255, 255, 255) hl.OutlineTransparency = 0.2
		if char then hl.Parent = char Debris:AddItem(hl, dur) end
		local r = char and char:FindFirstChild("HumanoidRootPart")
		if r then sound("Drink", r, 1) burst(r.Position, Color3.fromRGB(255, 160, 210), 16, 8, 0.35) end
		if char == player.Character then flashNote("STICKY FROSTING! bump into them") end
	elseif kind == "unfrosting" then
		local char = a[1]
		local hl = char and char:FindFirstChild("SOPFrostingGlow")
		if hl then hl:Destroy() end
	elseif kind == "stuck" then
		local model, char = a[1], a[2]
		local r = model and model:FindFirstChild("HumanoidRootPart")
		if r then sound("Splat", r, 1) burst(r.Position, Color3.fromRGB(255, 170, 220), 12, 6, 0.35) end
		if model == player.Character then flashNote("STUCK in frosting!") end
	elseif kind == "dryer" then -- v144 Hair Dryer: a wavy warm-air stream
		local char, dur, R = a[1], a[2] or 2.5, a[3] or 18
		local r = char and char:FindFirstChild("HumanoidRootPart")
		if r then
			sound("Wind", r, 1)
			task.spawn(function()
				local t0 = os.clock()
				while os.clock() - t0 < dur and r.Parent do
					local lk = r.CFrame.LookVector
					local dir = Vector3.new(lk.X, 0, lk.Z)
					dir = dir.Magnitude > 0.1 and dir.Unit or Vector3.new(0, 0, -1)
					local from = r.Position + Vector3.new(0, 0.9, 0) + dir * 1.8
					for i = 1, 3 do
						local k = math.random()
						local p2 = from + dir * (k * R) + Vector3.new((math.random() - 0.5) * k * 2, (math.random() - 0.3) * k * 2, (math.random() - 0.5) * k * 2)
						burst(p2, Color3.fromRGB(255, 200 + math.random(0, 40), 220), 1, 3, 0.35 + k * 0.5, "rbxasset://textures/particles/smoke_main.dds")
					end
					task.wait(0.06)
				end
			end)
		end
		if char == player.Character then flashNote("WHOOSH! lift them up, float them away") end
	elseif kind == "dried" then
		local model = a[1]
		if model == player.Character then flashNote("blown off your feet!") end
	elseif kind == "chained" then -- v144 Kettlebell: a ball and chain dragging behind them
		local model, dur = a[1], a[2] or 5
		local r = model and model:FindFirstChild("HumanoidRootPart")
		local tpl = ItemSystem:FindFirstChild("Assets") and ItemSystem.Assets:FindFirstChild("KettleBell")
		if r then
			sound("Pan", r, 0.8)
			local ball = tpl and tpl:Clone()
			if ball then
				for _, q in ipairs(ball:GetDescendants()) do if q:IsA("BasePart") then q.Anchored = true q.CanCollide = false q.CanQuery = false q.CanTouch = false q.CastShadow = false end end
				pcall(function() ball:ScaleTo(1.6) end)
				ball.Name = "SOPBallChain"
				ball.Parent = PFX.folder()
				local link = Instance.new("Part")
				link.Anchored = true link.CanCollide = false link.CanQuery = false link.CanTouch = false link.CastShadow = false
				link.Material = Enum.Material.Metal link.Color = Color3.fromRGB(110, 110, 120) link.Size = Vector3.new(0.15, 0.15, 1)
				link.Parent = PFX.folder()
				task.spawn(function()
					local t0 = os.clock()
					local bp = r.Position - r.CFrame.LookVector * 2.5 - Vector3.new(0, 2.4, 0)
					while os.clock() - t0 < dur and r.Parent and ball.Parent and model:GetAttribute("SOPChainUntil") do
						local foot = r.Position - Vector3.new(0, 2.6, 0)
						local want = foot + (bp - foot).Unit * 2.4
						if (bp - foot).Magnitude > 2.4 then bp = want end
						bp = Vector3.new(bp.X, foot.Y + 0.2, bp.Z)
						ball:PivotTo(CFrame.new(bp + Vector3.new(0, 1.1, 0)))
						local mid = (foot + bp) / 2
						link.Size = Vector3.new(0.15, 0.15, math.max(0.2, (bp - foot).Magnitude))
						link.CFrame = CFrame.lookAt(mid, bp)
						RunService.Heartbeat:Wait()
					end
					ball:Destroy() link:Destroy()
				end)
			end
		end
		if model == player.Character then flashNote("BALL AND CHAIN! too heavy to jump or fly") end
	elseif kind == "unchained" then
		local model = a[1]
		if model == player.Character then flashNote("free!") end
	elseif kind == "skate" then -- v144 Roller Skates: sparks at your heels while skating
		local char, dur = a[1], a[2] or 8
		local r = char and char:FindFirstChild("HumanoidRootPart")
		if r then
			local att = Instance.new("Attachment") att.Position = Vector3.new(0, -2.8, 0.4) att.Parent = r
			local pe = Instance.new("ParticleEmitter")
			pe.Texture = "rbxasset://textures/particles/sparkles_main.dds" pe.Color = ColorSequence.new(Color3.fromRGB(255, 230, 90))
			pe.Size = NumberSequence.new(0.25, 0) pe.Lifetime = NumberRange.new(0.25, 0.4) pe.Rate = 30
			pe.Speed = NumberRange.new(4, 7) pe.SpreadAngle = Vector2.new(35, 35) pe.EmissionDirection = Enum.NormalId.Back pe.Parent = att
			local tr0 = Instance.new("Attachment") tr0.Position = Vector3.new(-0.6, -2.6, 0.5) tr0.Parent = r
			local tr1 = Instance.new("Attachment") tr1.Position = Vector3.new(0.6, -2.6, 0.5) tr1.Parent = r
			local tr = Instance.new("Trail") tr.Attachment0 = tr0 tr.Attachment1 = tr1 tr.Lifetime = 0.35
			tr.Color = ColorSequence.new(Color3.fromRGB(255, 90, 100)) tr.Transparency = NumberSequence.new(0.4, 1) tr.Parent = r
			for _, x in ipairs({ att, tr0, tr1, tr }) do Debris:AddItem(x, dur) end
			-- the skates themselves, on both feet
			local tpl = ItemSystem:FindFirstChild("Assets") and ItemSystem.Assets:FindFirstChild("RollerSkate")
			if tpl then
				for _, fn in ipairs({ { "RightFoot", "Right Leg" }, { "LeftFoot", "Left Leg" } }) do
					local foot = char:FindFirstChild(fn[1]) or char:FindFirstChild(fn[2])
					if foot then
						local sk = tpl:Clone()
						local parts = {}
						for _, q in ipairs(sk:GetDescendants()) do if q:IsA("BasePart") then table.insert(parts, q) end end
						if sk:IsA("BasePart") then table.insert(parts, sk) end
						pcall(function() sk:ScaleTo(1.5) end)
						for _, q in ipairs(parts) do q.Anchored = false q.CanCollide = false q.CanQuery = false q.CanTouch = false q.Massless = true end
						local fr = Vector3.new(r.CFrame.LookVector.X, 0, r.CFrame.LookVector.Z)
						local bottom = foot.Position - Vector3.new(0, foot.Size.Y / 2 + 0.02, 0)
						sk:PivotTo(CFrame.lookAt(bottom, bottom + (fr.Magnitude > 0.1 and fr.Unit or Vector3.new(0, 0, -1))))
						for _, q in ipairs(parts) do local w = Instance.new("WeldConstraint") w.Part0 = foot w.Part1 = q w.Parent = q end
						sk.Name = "SOPSkate"
						sk.Parent = char
						Debris:AddItem(sk, dur)
					end
				end
			end
		end
		if char == player.Character then flashNote("ROLLER SKATES! ram into them") end
	elseif kind == "unskate" then
		local char = a[1]
		if char then for _, c in ipairs(char:GetChildren()) do if c.Name == "SOPSkate" then c:Destroy() end end end
	elseif kind == "ram" then
		local model, pos = a[1], a[2]
		if typeof(pos) == "Vector3" then sound("Pow", pos, 1.2) burst(pos, Color3.fromRGB(255, 120, 120), 14, 14, 0.35) end
		if model == player.Character then flashNote("RAMMED!") shake(0.6, 0.2) end
	elseif kind == "spiked" then -- v144 Fly Swatter: spiked down like a fly
		local model, pos = a[1], a[2]
		if typeof(pos) == "Vector3" then
			sound("Pan", pos, 1.4)
			burst(pos, Color3.fromRGB(150, 255, 120), 16, 14, 0.35)
			ringFx(pos, Color3.fromRGB(180, 255, 150), 0.5, 6, 0.25)
		end
		if model == player.Character then flashNote("SWATTED!") shake(0.8, 0.25) end
	elseif kind == "squashed" then
		local model, dur = a[1], a[2] or 1
		local hd = model and model:FindFirstChild("Head")
		if hd then
			sound("Pan", hd, 1)
			burst(hd.Position + Vector3.new(0, 0.6, 0), Color3.fromRGB(255, 240, 120), 10, 6, 0.3)
			local bb = Instance.new("BillboardGui")
			bb.Size = UDim2.fromOffset(120, 46) bb.StudsOffsetWorldSpace = Vector3.new(0, 2.6, 0) bb.AlwaysOnTop = true bb.MaxDistance = 120
			local tl = Instance.new("TextLabel")
			tl.Size = UDim2.fromScale(1, 1) tl.BackgroundTransparency = 1 tl.Font = Enum.Font.FredokaOne tl.TextScaled = true
			tl.Text = "SPLAT!" tl.TextColor3 = Color3.fromRGB(140, 255, 120) tl.TextStrokeTransparency = 0 tl.Parent = bb
			if V197.hitWords then bb.Parent = hd end -- v329: no floating hit word
			Debris:AddItem(bb, dur)
		end
		if model == player.Character then flashNote("SQUASHED!") end
	elseif kind == "cake" then -- v144 Birthday Cake: candle flames circling you
		local char, dur, N, R, spin = a[1], a[2] or 7, a[3] or 5, a[4] or 4.2, a[5] or 3.2
		local r = char and char:FindFirstChild("HumanoidRootPart")
		if r then
			sound("Fire", r, 1)
			local flames = {}
			for k = 1, N do
				local f = Instance.new("Part")
				f.Anchored = true f.CanCollide = false f.CanQuery = false f.CanTouch = false f.CastShadow = false
				f.Shape = Enum.PartType.Ball f.Material = Enum.Material.Neon f.Color = Color3.fromRGB(255, 190, 60) f.Size = Vector3.new(1.1, 1.1, 1.1)
				local pe = Instance.new("ParticleEmitter")
				pe.Texture = "rbxasset://textures/particles/fire_main.dds" pe.Color = ColorSequence.new(Color3.fromRGB(255, 200, 80), Color3.fromRGB(255, 90, 40))
				pe.Size = NumberSequence.new(0.9, 0.1) pe.Lifetime = NumberRange.new(0.3, 0.5) pe.Rate = 25 pe.Speed = NumberRange.new(1, 2)
				pe.LightEmission = 0.8 pe.Parent = f
				local pl = Instance.new("PointLight") pl.Color = Color3.fromRGB(255, 180, 90) pl.Range = 6 pl.Brightness = 1.5 pl.Parent = f
				f.Parent = PFX.folder()
				flames[k] = f
			end
			task.spawn(function()
				local t0 = os.clock()
				while os.clock() - t0 < dur and r.Parent and char:GetAttribute("SOPCakeUntil") do
					local a0 = (os.clock() - t0) * spin
					for k, f in ipairs(flames) do
						local ang = a0 + (k - 1) * (2 * math.pi / N)
						f.CFrame = CFrame.new(r.Position + Vector3.new(math.cos(ang) * R, -0.3 + math.sin(os.clock() * 6 + k) * 0.25, math.sin(ang) * R))
					end
					RunService.Heartbeat:Wait()
				end
				for _, f in ipairs(flames) do
					burst(f.Position, Color3.fromRGB(200, 200, 200), 4, 3, 0.4, "rbxasset://textures/particles/smoke_main.dds")
					f:Destroy()
				end
			end)
		end
		if char == player.Character then flashNote("MAKE A WISH! candles circle you") end
	elseif kind == "uncake" then
		-- (the flames puff out on their own when the attribute clears)
	elseif kind == "sunOn" then -- v145 Sunflower: a sunny ring; the flower's head turns to follow its owner
		local m, owner, pos, R, life = a[1], a[2], a[3], a[4] or 9, a[5] or 15
		if typeof(pos) == "Vector3" then
			local disc = Instance.new("Part")
			disc.Anchored = true disc.CanCollide = false disc.CanQuery = false disc.CanTouch = false disc.CastShadow = false
			disc.Shape = Enum.PartType.Cylinder disc.Material = Enum.Material.Neon disc.Color = Color3.fromRGB(255, 220, 90) disc.Transparency = 0.8
			disc.Size = Vector3.new(0.1, R * 2, R * 2)
			disc.CFrame = CFrame.new(pos + Vector3.new(0, 0.06, 0)) * CFrame.Angles(0, 0, math.rad(90))
			disc.Parent = PFX.folder()
			Debris:AddItem(disc, life)
		end
		if m and m.Parent then
			local s = 2.4 pcall(function() s = m:GetScale() end)
			local head = {}
			for _, n in ipairs({ "Sunflower_Seeds", "Sunflower_Back", "Sunflower_Petals", "Sunflower_Eyes", "Sunflower_Smile", "Sunflower_Cheeks" }) do
				local q = m:FindFirstChild(n) if q then head[q] = q.CFrame end
			end
			local pivot = m:GetPivot()
			local hc = pivot * CFrame.new(0, 1.06 * s, 0)
			task.spawn(function()
				local t0 = os.clock()
				while m.Parent and os.clock() - t0 < life do
					local orr = owner and owner:FindFirstChild("HumanoidRootPart")
					local yaw = math.sin((os.clock() - t0) * 1.5) * 0.12
					if orr then
						local lp = hc:PointToObjectSpace(orr.Position)
						yaw = math.atan2(-lp.X, -lp.Z) -- (front is -Z)
					end
					for q, cf0 in pairs(head) do if q.Parent then q.CFrame = hc * CFrame.Angles(0, yaw, 0) * hc:ToObjectSpace(cf0) end end
					task.wait(0.05)
				end
			end)
		end
	elseif kind == "sunIn" then
		local char, inside = a[1], a[2]
		local old = char and char:FindFirstChild("SOPSunGlow")
		if old then old:Destroy() end
		if char and inside then
			local hl = Instance.new("Highlight")
			hl.Name = "SOPSunGlow" hl.FillColor = Color3.fromRGB(255, 220, 90) hl.FillTransparency = 0.75
			hl.OutlineColor = Color3.fromRGB(255, 240, 150) hl.OutlineTransparency = 0.3 hl.Parent = char
			Debris:AddItem(hl, 16)
			local r = char:FindFirstChild("HumanoidRootPart")
			if r then burst(r.Position + Vector3.new(0, 2, 0), Color3.fromRGB(255, 225, 100), 10, 4, 0.3) end
		end
		if char == player.Character then flashNote(inside and "SUNSHINE! your hits are stronger" or "out of the sun") end
	elseif kind == "drowsy" then -- v145 Pillow: yawn...
		local model, d = a[1], a[2] or 1.2
		local hd = model and model:FindFirstChild("Head")
		if hd then
			burst(hd.Position, Color3.fromRGB(255, 255, 255), 14, 6, 0.3)
			local bb = Instance.new("BillboardGui")
			bb.Size = UDim2.fromOffset(110, 40) bb.StudsOffsetWorldSpace = Vector3.new(0, 2.6, 0) bb.AlwaysOnTop = true bb.MaxDistance = 120
			local tl = Instance.new("TextLabel")
			tl.Size = UDim2.fromScale(1, 1) tl.BackgroundTransparency = 1 tl.Font = Enum.Font.FredokaOne tl.TextScaled = true
			tl.Text = "*yawn*" tl.TextColor3 = Color3.fromRGB(200, 210, 255) tl.TextStrokeTransparency = 0 tl.Parent = bb
			bb.Parent = hd
			Debris:AddItem(bb, d)
		end
		if model == player.Character then flashNote("so... sleepy...") end
	elseif kind == "asleep" then
		local model, d = a[1], a[2] or 2
		local hd = model and model:FindFirstChild("Head")
		if hd then
			local bb = Instance.new("BillboardGui")
			bb.Name = "SOPZzz"
			bb.Size = UDim2.fromOffset(110, 46) bb.StudsOffsetWorldSpace = Vector3.new(0, 2.4, 0) bb.AlwaysOnTop = true bb.MaxDistance = 140
			local tl = Instance.new("TextLabel")
			tl.Size = UDim2.fromScale(1, 1) tl.BackgroundTransparency = 1 tl.Font = Enum.Font.FredokaOne tl.TextScaled = true
			tl.Text = "Zzz" tl.TextColor3 = Color3.fromRGB(170, 190, 255) tl.TextStrokeTransparency = 0 tl.Parent = bb
			bb.Parent = hd
			Debris:AddItem(bb, d)
			task.spawn(function()
				local t0 = os.clock()
				while bb.Parent and os.clock() - t0 < d do
					local k = (os.clock() - t0) % 1
					bb.StudsOffsetWorldSpace = Vector3.new(math.sin(k * 6) * 0.3, 2.2 + k * 0.8, 0)
					task.wait(0.05)
				end
			end)
		end
		if model == player.Character then flashNote("ASLEEP! zzz") end
	elseif kind == "awake" then
		local model, rude = a[1], a[2]
		local hd = model and model:FindFirstChild("Head")
		local z = hd and hd:FindFirstChild("SOPZzz")
		if z then z:Destroy() end
		if rude and model == player.Character then flashNote("RUDE AWAKENING!") end
	elseif kind == "alarmOn" then -- v145 Alarm Clock: clinging to their back
		local model, d = a[1], a[2] or 6
		local tor = model and (model:FindFirstChild("UpperTorso") or model:FindFirstChild("Torso"))
		local tpl = ItemSystem:FindFirstChild("Assets") and ItemSystem.Assets:FindFirstChild("AlarmClock")
		if tor and tpl then
			local old = model:FindFirstChild("SOPAlarmClock") if old then old:Destroy() end
			local c = tpl:Clone()
			local parts = {}
			for _, q in ipairs(c:GetDescendants()) do if q:IsA("BasePart") then table.insert(parts, q) end end
			if c:IsA("BasePart") then table.insert(parts, c) end
			pcall(function() c:ScaleTo(1.8) end)
			for _, q in ipairs(parts) do q.Anchored = false q.CanCollide = false q.CanQuery = false q.CanTouch = false q.Massless = true end
			c:PivotTo(tor.CFrame * CFrame.new(0, -0.3, tor.Size.Z * 0.5 + 0.05) * CFrame.Angles(0, math.pi, 0))
			for _, q in ipairs(parts) do local w = Instance.new("WeldConstraint") w.Part0 = tor w.Part1 = q w.Parent = q end
			c.Name = "SOPAlarmClock"
			c.Parent = model
			Debris:AddItem(c, d)
		end
		if model == player.Character then flashNote("ALARM CLOCK! every item you use sets it off") end
	elseif kind == "alarmRing" then
		local model, pos = a[1], a[2]
		if typeof(pos) == "Vector3" then
			sound("Pan", pos, 1.6)
			ringFx(pos, Color3.fromRGB(255, 90, 90), 0.5, 7, 0.3)
			burst(pos + Vector3.new(0, 1.5, 0), Color3.fromRGB(255, 120, 120), 12, 10, 0.3)
		end
		local hd = model and model:FindFirstChild("Head")
		if hd then
			local bb = Instance.new("BillboardGui")
			bb.Size = UDim2.fromOffset(130, 46) bb.StudsOffsetWorldSpace = Vector3.new(0, 2.8, 0) bb.AlwaysOnTop = true bb.MaxDistance = 120
			local tl = Instance.new("TextLabel")
			tl.Size = UDim2.fromScale(1, 1) tl.BackgroundTransparency = 1 tl.Font = Enum.Font.FredokaOne tl.TextScaled = true
			tl.Text = "RRRING!" tl.TextColor3 = Color3.fromRGB(255, 90, 90) tl.TextStrokeTransparency = 0 tl.Parent = bb
			if V197.hitWords then bb.Parent = hd end -- v329: no floating hit word
			Debris:AddItem(bb, 0.6)
		end
		if model == player.Character then shake(0.6, 0.2) end
	elseif kind == "foresight" then -- v145 Crystal Ball: a purple aura while you see the future
		local char, d = a[1], a[2] or 10
		local hl = Instance.new("Highlight")
		hl.Name = "SOPForesight" hl.FillColor = Color3.fromRGB(170, 90, 255) hl.FillTransparency = 0.8
		hl.OutlineColor = Color3.fromRGB(210, 160, 255) hl.OutlineTransparency = 0.1
		if char then hl.Parent = char Debris:AddItem(hl, d) end
		local r = char and char:FindFirstChild("HumanoidRootPart")
		if r then sound("Warp", r, 1) burst(r.Position + Vector3.new(0, 1.5, 0), Color3.fromRGB(190, 120, 255), 16, 6, 0.3) end
		if char == player.Character then flashNote("FORESIGHT! the next hit will miss") end
	elseif kind == "foresee" then
		local model, from, to = a[1], a[2], a[3]
		local hl = model and model:FindFirstChild("SOPForesight")
		if hl then hl:Destroy() end
		if typeof(from) == "Vector3" and typeof(to) == "Vector3" then
			sound("Warp", to, 1.2)
			burst(from, Color3.fromRGB(190, 120, 255), 18, 8, 0.4)
			burst(to, Color3.fromRGB(220, 170, 255), 12, 5, 0.35)
			local ghost = Instance.new("Part")
			ghost.Anchored = true ghost.CanCollide = false ghost.CanQuery = false ghost.CanTouch = false ghost.CastShadow = false
			ghost.Material = Enum.Material.Neon ghost.Color = Color3.fromRGB(180, 110, 255) ghost.Transparency = 0.5
			ghost.Size = Vector3.new(2, 5, 1) ghost.CFrame = CFrame.new(from)
			ghost.Parent = PFX.folder()
			TweenService:Create(ghost, TweenInfo.new(0.4), { Transparency = 1, Size = Vector3.new(2.6, 5.6, 1.3) }):Play()
			Debris:AddItem(ghost, 0.45)
		end
		if model == player.Character then flashNote("DODGED! saw it coming") end
	elseif kind == "topSpin" then -- v145 Spinning Top: it spins, a dust whirl around it
		local m, pos, life, R = a[1], a[2], a[3] or 3.5, a[4] or 10
		if m and m.Parent then
			local cf0 = m:GetPivot()
			task.spawn(function()
				local t0 = os.clock()
				while m.Parent and os.clock() - t0 < life + 0.3 do
					local tt = os.clock() - t0
					m:PivotTo(cf0 * CFrame.Angles(math.sin(tt * 5) * 0.08, tt * 22, math.cos(tt * 5) * 0.08))
					RunService.Heartbeat:Wait()
				end
			end)
		end
		if typeof(pos) == "Vector3" then
			sound("Wind", pos, 1.2)
			task.spawn(function()
				local t0 = os.clock()
				while os.clock() - t0 < life do
					local ang = (os.clock() - t0) * 7
					for k = 0, 2 do
						local a2 = ang + k * 2.1
						burst(pos + Vector3.new(math.cos(a2) * R * 0.5, 0.4, math.sin(a2) * R * 0.5), Color3.fromRGB(230, 220, 200), 1, 2, 0.7, "rbxasset://textures/particles/smoke_main.dds")
					end
					task.wait(0.08)
				end
			end)
		end
	elseif kind == "whirled" then
		local model = a[1]
		if model == player.Character then flashNote("WHIRLPOOL! get out!") end
	elseif kind == "topFling" then
		local pos, R = a[1], a[2] or 10
		if typeof(pos) == "Vector3" then sound("Pow", pos, 1.2) ringFx(pos + Vector3.new(0, 0.4, 0), Color3.fromRGB(255, 230, 200), 2, R * 2.4, 0.4) end
	elseif kind == "crash" then -- v147 Cymbals: CRASH, a golden shock ring
		local char, pos, R = a[1], a[2], a[3] or 10
		if typeof(pos) == "Vector3" then
			sound("Pan", pos, 1.5) sound("Pan", pos, 1.1)
			ringFx(pos, Color3.fromRGB(255, 220, 90), 1, R * 2, 0.35)
			ringFx(pos + Vector3.new(0, 1.5, 0), Color3.fromRGB(255, 240, 160), 1, R * 1.6, 0.25)
			burst(pos + Vector3.new(0, 1.5, 0), Color3.fromRGB(255, 230, 120), 18, 16, 0.3)
		end
		if char == player.Character then shake(0.4, 0.15) end
	elseif kind == "rattled" then
		local model, d = a[1], a[2] or 6
		local hd = model and model:FindFirstChild("Head")
		if hd then
			local bb = Instance.new("BillboardGui")
			bb.Size = UDim2.fromOffset(120, 40) bb.StudsOffsetWorldSpace = Vector3.new(0, 2.6, 0) bb.AlwaysOnTop = true bb.MaxDistance = 120
			local tl = Instance.new("TextLabel")
			tl.Size = UDim2.fromScale(1, 1) tl.BackgroundTransparency = 1 tl.Font = Enum.Font.FredokaOne tl.TextScaled = true
			tl.Text = "~rattled~" tl.TextColor3 = Color3.fromRGB(255, 220, 100) tl.TextStrokeTransparency = 0 tl.Parent = bb
			bb.Parent = hd
			Debris:AddItem(bb, d)
		end
		if model == player.Character then flashNote("RATTLED! your items recharge slower") shake(0.7, 0.3) end
	elseif kind == "hexed" then -- v147 Magic Wand: purple sparkles, a bolt from the caster
		local model, d, caster = a[1], a[2] or 5, a[3]
		local r = model and model:FindFirstChild("HumanoidRootPart")
		local cr = caster and caster:FindFirstChild("HumanoidRootPart")
		if r then
			sound("Warp", r, 1.2)
			burst(r.Position, Color3.fromRGB(190, 110, 255), 18, 8, 0.35)
			if cr then
				local a0 = Instance.new("Attachment") a0.WorldPosition = cr.Position + Vector3.new(0, 1, 0) a0.Parent = Workspace.Terrain
				local a1 = Instance.new("Attachment") a1.Parent = r
				local bm = Instance.new("Beam") bm.Attachment0 = a0 bm.Attachment1 = a1 bm.Width0 = 0.4 bm.Width1 = 0.15
				bm.Color = ColorSequence.new(Color3.fromRGB(200, 130, 255)) bm.LightEmission = 1 bm.FaceCamera = true bm.Parent = r
				Debris:AddItem(bm, 0.25) Debris:AddItem(a0, 0.25) Debris:AddItem(a1, 0.25)
			end
			local hl = Instance.new("Highlight")
			hl.Name = "SOPHexGlow" hl.FillColor = Color3.fromRGB(150, 60, 220) hl.FillTransparency = 0.7
			hl.OutlineColor = Color3.fromRGB(200, 140, 255) hl.OutlineTransparency = 0.2 hl.Parent = model
			Debris:AddItem(hl, d)
		end
		if model == player.Character then flashNote("HEXED! your hits backfire for 5 s") end
	elseif kind == "backfire" then
		local model, pos = a[1], a[2]
		if typeof(pos) == "Vector3" then sound("Pow", pos, 1.1) burst(pos, Color3.fromRGB(190, 110, 255), 14, 12, 0.3) end
		if model == player.Character then flashNote("BACKFIRE!") end
	elseif kind == "hypno" then -- v147 Hypno Pop: a rainbow spiral
		local char, pos = a[1], a[2]
		if typeof(pos) == "Vector3" then
			sound("Warp", pos, 0.9)
			for i = 0, 5 do
				task.delay(i * 0.06, function()
					ringFx(pos + Vector3.new(0, 1.5, 0), Color3.fromHSV(i / 6, 0.6, 1), 0.5, 6 + i * 3, 0.4)
				end)
			end
		end
		local tool = char and char:FindFirstChildOfClass("Tool")
		if tool then
			local sw = {}
			for _, q in ipairs(tool:GetDescendants()) do if q:IsA("BasePart") and (string.find(q.Name, "Swirl") or string.find(q.Name, "Candy")) then table.insert(sw, q) end end
			task.spawn(function()
				local t0 = os.clock()
				while os.clock() - t0 < 1 do
					for _, q in ipairs(sw) do q.LocalTransparencyModifier = 0 end
					task.wait(0.05)
				end
			end)
		end
	elseif kind == "hypnotized" then
		local model, d = a[1], a[2] or 3
		local hd = model and model:FindFirstChild("Head")
		if hd then
			local bb = Instance.new("BillboardGui")
			bb.Size = UDim2.fromOffset(80, 80) bb.StudsOffsetWorldSpace = Vector3.new(0, 2.8, 0) bb.AlwaysOnTop = true bb.MaxDistance = 120
			local tl = Instance.new("TextLabel")
			tl.Size = UDim2.fromScale(1, 1) tl.BackgroundTransparency = 1 tl.Font = Enum.Font.FredokaOne tl.TextScaled = true
			tl.Text = "@" tl.TextColor3 = Color3.fromRGB(255, 120, 220) tl.TextStrokeTransparency = 0 tl.Parent = bb
			bb.Parent = hd
			Debris:AddItem(bb, d)
			task.spawn(function()
				local t0 = os.clock()
				while bb.Parent and os.clock() - t0 < d do tl.Rotation = (os.clock() - t0) * 360 task.wait(0.03) end
			end)
		end
		if model == player.Character then flashNote("HYPNOTIZED! you copy their every step") end
	elseif kind == "piggy" then -- v147 Piggy Bank: coins burst, more for a bigger savings
		local model, pos, mul = a[1], a[2], a[3] or 1
		if typeof(pos) == "Vector3" then
			sound("Pickup", pos, 1 + (mul - 1) * 0.3)
			burst(pos, Color3.fromRGB(255, 210, 60), math.floor(6 + mul * 8), 8 + mul * 4, 0.3)
			local bb = Instance.new("BillboardGui")
			bb.Size = UDim2.fromOffset(110, 40) bb.StudsOffsetWorldSpace = Vector3.new(0, 1, 0) bb.AlwaysOnTop = true bb.MaxDistance = 120
			bb.Adornee = nil
			local pp = Instance.new("Part") pp.Anchored = true pp.CanCollide = false pp.CanQuery = false pp.CanTouch = false pp.Transparency = 1 pp.Size = Vector3.new(0.2, 0.2, 0.2) pp.CFrame = CFrame.new(pos + Vector3.new(0, 2, 0)) pp.Parent = PFX.folder()
			local tl = Instance.new("TextLabel")
			tl.Size = UDim2.fromScale(1, 1) tl.BackgroundTransparency = 1 tl.Font = Enum.Font.FredokaOne tl.TextScaled = true
			tl.Text = string.format("x%.1f", mul) tl.TextColor3 = Color3.fromRGB(255, 215, 60) tl.TextStrokeTransparency = 0 tl.Parent = bb
			bb.Parent = pp
			Debris:AddItem(pp, 0.8)
		end
	elseif kind == "knightHop" then -- v147 Chess Knight: an L-shaped hop with a sparkle trail
		local char, from, to, T = a[1], a[2], a[3], a[4] or 0.55
		local r = char and char:FindFirstChild("HumanoidRootPart")
		if r then
			sound("Boing", r, 1)
			local a0 = Instance.new("Attachment") a0.Position = Vector3.new(0, 0.6, 0) a0.Parent = r
			local a1 = Instance.new("Attachment") a1.Position = Vector3.new(0, -0.6, 0) a1.Parent = r
			local tr = Instance.new("Trail") tr.Attachment0 = a0 tr.Attachment1 = a1 tr.Lifetime = 0.4
			tr.Color = ColorSequence.new(Color3.fromRGB(255, 255, 255)) tr.Transparency = NumberSequence.new(0.3, 1) tr.Parent = r
			for _, x in ipairs({ a0, a1, tr }) do Debris:AddItem(x, T + 0.4) end
		end
	elseif kind == "knightLand" then
		local char, pos = a[1], a[2]
		if typeof(pos) == "Vector3" then sound("Pow", pos, 1.1) ringFx(pos - Vector3.new(0, 2.4, 0), Color3.fromRGB(255, 255, 255), 1, 9, 0.3) burst(pos - Vector3.new(0, 2, 0), Color3.fromRGB(230, 230, 230), 14, 10, 0.4) end
	elseif kind == "hatIn" then -- v148 Top Hat: a big hat at your feet, you vanish into it
		local char, pos, d = a[1], a[2], a[3] or 2.5
		local tpl = ItemSystem:FindFirstChild("Assets") and ItemSystem.Assets:FindFirstChild("TopHat")
		if typeof(pos) == "Vector3" then
			sound("Warp", pos, 1)
			burst(pos, Color3.fromRGB(220, 200, 255), 20, 8, 0.4, "rbxasset://textures/particles/smoke_main.dds")
			local hat = tpl and tpl:Clone()
			if hat then
				for _, q in ipairs(hat:GetDescendants()) do if q:IsA("BasePart") then q.Anchored = true q.CanCollide = false q.CanQuery = false q.CanTouch = false end end
				pcall(function() hat:ScaleTo(4) end)
				hat:PivotTo(CFrame.new(pos - Vector3.new(0, 2.9, 0)))
				hat.Name = "SOPHatProp"
				hat.Parent = PFX.folder()
				Debris:AddItem(hat, d + 0.4)
			end
		end
		if char then
			task.spawn(function()
				local t0 = os.clock()
				while os.clock() - t0 < d and char.Parent and char:GetAttribute("SOPHatUntil") do
					for _, q in ipairs(char:GetDescendants()) do if q:IsA("BasePart") or q:IsA("Decal") then q.LocalTransparencyModifier = 1 end end
					RunService.Heartbeat:Wait()
				end
				for _, q in ipairs(char:GetDescendants()) do if q:IsA("BasePart") or q:IsA("Decal") then q.LocalTransparencyModifier = 0 end end
			end)
		end
		if char == player.Character then flashNote("hidden in the hat... TA-DA in 2.5 s") end
	elseif kind == "hatOut" then
		local char, pos, pop = a[1], a[2], a[3]
		if typeof(pos) == "Vector3" and pop then
			sound("Pow", pos, 1.2)
			ringFx(pos - Vector3.new(0, 2, 0), Color3.fromRGB(230, 200, 255), 1, 14, 0.35)
			burst(pos, Color3.fromRGB(255, 220, 120), 24, 18, 0.35)
			burst(pos, Color3.fromRGB(220, 160, 255), 16, 12, 0.4)
		end
		if char == player.Character and pop then flashNote("TA-DA!") end
	elseif kind == "tripped" then -- v148 Traffic Cones: tripped on the tape
		local model, pos, m = a[1], a[2], a[3]
		if typeof(pos) == "Vector3" then sound("Pow", pos, 0.9) burst(pos - Vector3.new(0, 2, 0), Color3.fromRGB(255, 200, 60), 10, 8, 0.3) end
		local tape = m and m:FindFirstChild("Tape")
		if tape then
			local cf0 = tape.CFrame
			task.spawn(function()
				for i = 1, 10 do if not tape.Parent then break end tape.CFrame = cf0 * CFrame.new(0, 0, math.sin(i * 1.3) * 0.4 * (1 - i / 10)) task.wait(0.03) end
				if tape.Parent then tape.CFrame = cf0 end
			end)
		end
		if model == player.Character then flashNote("TRIPPED on the tape!") end
	elseif kind == "lavaOn" then -- v148 Lava Lamp: an orange glow
		local m, life = a[1], a[2] or 4.5
		local glass = m and m:FindFirstChild("LavaLamp_Glass")
		if glass then
			local pl = Instance.new("PointLight") pl.Color = Color3.fromRGB(255, 120, 40) pl.Range = 14 pl.Brightness = 2.5 pl.Parent = glass
			Debris:AddItem(pl, life + 0.5)
		end
	elseif kind == "lavaBlob" then
		local from, to, T = a[1], a[2], a[3] or 0.65
		if typeof(from) == "Vector3" and typeof(to) == "Vector3" then
			local b = Instance.new("Part")
			b.Anchored = true b.CanCollide = false b.CanQuery = false b.CanTouch = false b.CastShadow = false
			b.Shape = Enum.PartType.Ball b.Material = Enum.Material.Neon b.Color = Color3.fromRGB(255, 110, 40) b.Size = Vector3.new(1.2, 1.2, 1.2)
			b.Parent = PFX.folder()
			local mark = Instance.new("Part")
			mark.Anchored = true mark.CanCollide = false mark.CanQuery = false mark.CanTouch = false mark.CastShadow = false
			mark.Shape = Enum.PartType.Cylinder mark.Material = Enum.Material.Neon mark.Color = Color3.fromRGB(255, 80, 30) mark.Transparency = 0.6
			mark.Size = Vector3.new(0.08, 6.4, 6.4) mark.CFrame = CFrame.new(to + Vector3.new(0, 0.05, 0)) * CFrame.Angles(0, 0, math.rad(90))
			mark.Parent = PFX.folder()
			task.spawn(function()
				local t0 = os.clock()
				local hgt = 6 + (to - from).Magnitude * 0.25
				while b.Parent and os.clock() - t0 < T do
					local k = (os.clock() - t0) / T
					b.CFrame = CFrame.new(from:Lerp(to, k) + Vector3.new(0, math.sin(k * math.pi) * hgt, 0))
					RunService.Heartbeat:Wait()
				end
				b:Destroy() mark:Destroy()
			end)
		end
	elseif kind == "lavaSplat" then
		local pos = a[1]
		if typeof(pos) == "Vector3" then sound("Splat", pos, 1) burst(pos + Vector3.new(0, 0.5, 0), Color3.fromRGB(255, 120, 40), 18, 14, 0.4) ringFx(pos + Vector3.new(0, 0.2, 0), Color3.fromRGB(255, 140, 60), 1, 7, 0.3) end
	elseif kind == "pinStrike" then -- v148 Bowling Pin: the pin topples over
		local m, pos = a[1], a[2]
		if typeof(pos) == "Vector3" then sound("Pow", pos, 1.3) end
		if m and m.Parent then
			local cf0 = m:GetPivot()
			task.spawn(function()
				for i = 1, 10 do if not m.Parent then break end m:PivotTo(cf0 * CFrame.Angles(math.rad(i * 9), 0, 0)) task.wait(0.025) end
			end)
		end
	elseif kind == "toppled" then
		local model, pos, n = a[1], a[2], a[3] or 1
		if typeof(pos) == "Vector3" then sound("Pow", pos, 0.9 + n * 0.08) burst(pos, Color3.fromRGB(255, 255, 255), 10, 8, 0.3) end
		if n >= 3 then
			local hd = model and model:FindFirstChild("Head")
			if hd then
				local bb = Instance.new("BillboardGui")
				bb.Size = UDim2.fromOffset(130, 46) bb.StudsOffsetWorldSpace = Vector3.new(0, 2.6, 0) bb.AlwaysOnTop = true bb.MaxDistance = 140
				local tl = Instance.new("TextLabel")
				tl.Size = UDim2.fromScale(1, 1) tl.BackgroundTransparency = 1 tl.Font = Enum.Font.FredokaOne tl.TextScaled = true
				tl.Text = "STRIKE!" tl.TextColor3 = Color3.fromRGB(255, 80, 80) tl.TextStrokeTransparency = 0 tl.Parent = bb
				if V197.hitWords then bb.Parent = hd end -- v329: no floating hit word
				Debris:AddItem(bb, 1)
			end
		end
		if model == player.Character then flashNote("TOPPLED!") end
	elseif kind == "marked" then -- v148 Spyglass: spotted, glowing red for everyone
		local model, d, by = a[1], a[2] or 8, a[3]
		if model then
			local hl = Instance.new("Highlight")
			hl.Name = "SOPMarked" hl.FillColor = Color3.fromRGB(255, 60, 60) hl.FillTransparency = 0.65
			hl.OutlineColor = Color3.fromRGB(255, 200, 80) hl.OutlineTransparency = 0 hl.DepthMode = Enum.HighlightDepthMode.AlwaysOnTop
			hl.Parent = model
			Debris:AddItem(hl, d)
			local hd = model:FindFirstChild("Head")
			if hd then
				sound("Zap", hd, 1)
				local bb = Instance.new("BillboardGui")
				bb.Size = UDim2.fromOffset(120, 40) bb.StudsOffsetWorldSpace = Vector3.new(0, 3, 0) bb.AlwaysOnTop = true bb.MaxDistance = 300
				local tl = Instance.new("TextLabel")
				tl.Size = UDim2.fromScale(1, 1) tl.BackgroundTransparency = 1 tl.Font = Enum.Font.FredokaOne tl.TextScaled = true
				tl.Text = "SPOTTED" tl.TextColor3 = Color3.fromRGB(255, 90, 80) tl.TextStrokeTransparency = 0 tl.Parent = bb
				bb.Parent = hd
				Debris:AddItem(bb, d)
			end
		end
		if model == player.Character then flashNote("SPOTTED! hits on you knock 1.4x for 8 s") end
	elseif kind == "vacuum" then -- v148 Vacuum: dust being pulled into the nozzle
		local char, d, R = a[1], a[2] or 2.2, a[3] or 20
		local r = char and char:FindFirstChild("HumanoidRootPart")
		if r then
			sound("Wind", r, 0.8)
			task.spawn(function()
				local t0 = os.clock()
				while os.clock() - t0 < d and r.Parent do
					local lk = r.CFrame.LookVector
					local dir = Vector3.new(lk.X, 0, lk.Z)
					dir = dir.Magnitude > 0.1 and dir.Unit or Vector3.new(0, 0, -1)
					local mouth = r.Position + dir * 1.8 - Vector3.new(0, 1.5, 0)
					for i = 1, 2 do
						local k = math.random() * 0.8 + 0.2
						local side = Vector3.new(-dir.Z, 0, dir.X) * (math.random() - 0.5) * R * 0.8 * k
						local from = mouth + dir * R * k + side + Vector3.new(0, math.random() * 2, 0)
						local dust = Instance.new("Part")
						dust.Anchored = true dust.CanCollide = false dust.CanQuery = false dust.CanTouch = false dust.CastShadow = false
						dust.Material = Enum.Material.SmoothPlastic dust.Color = Color3.fromRGB(200, 195, 185) dust.Transparency = 0.3
						dust.Size = Vector3.new(0.3, 0.3, 0.3) dust.CFrame = CFrame.new(from) dust.Parent = PFX.folder()
						TweenService:Create(dust, TweenInfo.new(0.35, Enum.EasingStyle.Quad, Enum.EasingDirection.In), { CFrame = CFrame.new(mouth), Size = Vector3.new(0.1, 0.1, 0.1) }):Play()
						Debris:AddItem(dust, 0.36)
					end
					task.wait(0.05)
				end
			end)
		end
		if char == player.Character then flashNote("VACUUM! hoovering up their traps") end
	elseif kind == "sucked" then
		local pos, char = a[1], a[2]
		local r = char and char:FindFirstChild("HumanoidRootPart")
		if typeof(pos) == "Vector3" then sound("BubblePop", pos, 0.8) burst(pos, Color3.fromRGB(210, 205, 195), 10, 6, 0.4, "rbxasset://textures/particles/smoke_main.dds") end
	elseif kind == "vacSpit" then
		local char, pos, dir, n = a[1], a[2], a[3], a[4] or 0
		if typeof(pos) == "Vector3" and typeof(dir) == "Vector3" then
			sound("Pow", pos, 1)
			for i = 1, 4 do burst(pos + dir * (i * 3), Color3.fromRGB(190, 180, 170), 4 + n * 2, 10, 0.4) end
		end
		if char == player.Character then flashNote(n > 0 and ("PTOOEY! " .. n .. " pieces of junk") or "PTOOEY!") end
	-- ===== v149 batch S1 (lead #12) =====
	elseif kind == "robotOn" then -- Toy Robot: winds up, eyes blink while it marches
		local m, life = a[1], a[2] or 8
		local body = m and (m:FindFirstChild("ToyRobot_Lights") or m:FindFirstChild("ToyRobot_Body"))
		if body then
			sound("Reel", body.Position, 1.0)
			local pl = Instance.new("PointLight") pl.Color = Color3.fromRGB(120, 220, 255) pl.Range = 8 pl.Brightness = 2 pl.Parent = body
			Debris:AddItem(pl, life + 0.5)
			task.spawn(function()
				local t0 = os.clock()
				while pl.Parent and os.clock() - t0 < life do
					pl.Enabled = not pl.Enabled
					if body.Parent and math.random() < 0.5 then sound("Pan", body.Position, 0.25) end
					task.wait(0.25)
				end
			end)
		end
	elseif kind == "robotOff" then
		local m, pos = a[1], a[2]
		if typeof(pos) == "Vector3" then sound("Zap", pos, 0.6) burst(pos + Vector3.new(0, 1, 0), Color3.fromRGB(255, 220, 120), 14, 10, 0.3) end
	elseif kind == "bulldozed" then -- Toy Robot: caught in front of it
		local model, pos = a[1], a[2]
		if typeof(pos) == "Vector3" then sound("Pow", pos, 0.8) burst(pos, Color3.fromRGB(180, 200, 220), 10, 8, 0.3) end
		if model == player.Character then flashNote("BULLDOZED by a toy robot! Jump or step aside!") end
	elseif kind == "burrowIn" then -- Shovel: dig down, a dirt mound races to the target
		local char, from, to, T = a[1], a[2], a[3], a[4] or 1
		if typeof(from) == "Vector3" then
			sound("Whoosh", from, 1)
			burst(from - Vector3.new(0, 2.5, 0), Color3.fromRGB(120, 85, 50), 26, 14, 0.5, "rbxasset://textures/particles/smoke_main.dds")
		end
		if char then
			task.spawn(function()
				local t0 = os.clock()
				while os.clock() - t0 < T + 0.3 and char.Parent and char:GetAttribute("SOPBurrowUntil") do
					for _, q in ipairs(char:GetDescendants()) do if q:IsA("BasePart") or q:IsA("Decal") then q.LocalTransparencyModifier = 1 end end
					RunService.Heartbeat:Wait()
				end
				for _, q in ipairs(char:GetDescendants()) do if q:IsA("BasePart") or q:IsA("Decal") then q.LocalTransparencyModifier = 0 end end
			end)
		end
		if typeof(from) == "Vector3" and typeof(to) == "Vector3" then
			local mound = Instance.new("Part")
			mound.Anchored = true mound.CanCollide = false mound.CanQuery = false mound.CanTouch = false mound.CastShadow = false
			mound.Shape = Enum.PartType.Ball mound.Material = Enum.Material.Ground mound.Color = Color3.fromRGB(125, 90, 55)
			mound.Size = Vector3.new(3, 1.6, 3)
			mound.Parent = PFX.folder()
			task.spawn(function()
				local t0, lastPuff = os.clock(), 0
				local a0, b0 = from - Vector3.new(0, 3, 0), to - Vector3.new(0, 3, 0)
				while mound.Parent and os.clock() - t0 < T do
					local k = (os.clock() - t0) / T
					local p = a0:Lerp(b0, k)
					mound.CFrame = CFrame.new(p) * CFrame.Angles(0, k * 12, 0)
					if os.clock() - lastPuff > 0.12 then lastPuff = os.clock() burst(p + Vector3.new(0, 0.5, 0), Color3.fromRGB(120, 85, 50), 5, 6, 0.35, "rbxasset://textures/particles/smoke_main.dds") end
					RunService.Heartbeat:Wait()
				end
				mound:Destroy()
			end)
		end
		if char == player.Character then flashNote("tunnelling underground...") end
	elseif kind == "burrowOut" then
		local char, pos, erupt = a[1], a[2], a[3]
		if typeof(pos) == "Vector3" and erupt then
			sound("Boom", pos, 0.8)
			ringFx(pos + Vector3.new(0, 0.2, 0), Color3.fromRGB(140, 100, 60), 1, 12, 0.35)
			burst(pos + Vector3.new(0, 1, 0), Color3.fromRGB(120, 85, 50), 34, 26, 0.7, "rbxasset://textures/particles/smoke_main.dds")
			burst(pos + Vector3.new(0, 1, 0), Color3.fromRGB(90, 160, 70), 12, 18, 0.35)
		end
		if char == player.Character and erupt then flashNote("ERUPT!") end
	elseif kind == "saxRiff" then -- Saxophone: notes fly to the target
		local char, target = a[1], a[2]
		local hr = char and char:FindFirstChild("Head")
		local th = target and (target:FindFirstChild("Head") or target:FindFirstChild("HumanoidRootPart"))
		if hr then sound("Drum", hr.Position, 0.8) end
		if hr and th then
			for n = 1, 4 do
				task.delay(n * 0.07, function()
					local bb = Instance.new("Part")
					bb.Anchored = true bb.CanCollide = false bb.CanQuery = false bb.CanTouch = false bb.Transparency = 1 bb.Size = Vector3.new(0.2, 0.2, 0.2)
					bb.Parent = PFX.folder()
					local g = Instance.new("BillboardGui") g.Size = UDim2.fromOffset(40, 40) g.AlwaysOnTop = true g.Parent = bb g.Adornee = bb
					local tl = Instance.new("TextLabel") tl.Size = UDim2.fromScale(1, 1) tl.BackgroundTransparency = 1 tl.Text = (n % 2 == 0) and "♫" or "♪"
					tl.TextColor3 = Color3.fromRGB(255, 210, 60) tl.TextStrokeTransparency = 0.3 tl.TextScaled = true tl.Font = Enum.Font.GothamBold tl.Parent = g
					local p0 = hr.Position
					local t0 = os.clock()
					while bb.Parent and os.clock() - t0 < 0.4 and th.Parent do
						local k = (os.clock() - t0) / 0.4
						bb.CFrame = CFrame.new(p0:Lerp(th.Position, k) + Vector3.new(0, math.sin(k * math.pi) * 2 + math.sin(k * 20) * 0.3, 0))
						RunService.Heartbeat:Wait()
					end
					bb:Destroy()
				end)
			end
		end
	elseif kind == "earworm" then -- Saxophone: notes bob over their head while it lasts
		local model, d, count = a[1], a[2] or 4, a[3] or 1
		local head = model and model:FindFirstChild("Head")
		if head then
			local g = Instance.new("BillboardGui") g.Name = "SOPEarworm" g.Size = UDim2.fromOffset(90, 40) g.StudsOffset = Vector3.new(0, 2.6, 0) g.AlwaysOnTop = true g.MaxDistance = 140
			local tl = Instance.new("TextLabel") tl.Size = UDim2.fromScale(1, 1) tl.BackgroundTransparency = 1 tl.Text = "♪ ♫ ♪"
			tl.TextColor3 = Color3.fromRGB(255, 210, 60) tl.TextStrokeTransparency = 0.2 tl.TextScaled = true tl.Font = Enum.Font.GothamBold tl.Parent = g
			g.Adornee = head g.Parent = head
			Debris:AddItem(g, d)
			task.spawn(function()
				local t0 = os.clock()
				while g.Parent and os.clock() - t0 < d do
					g.StudsOffset = Vector3.new(math.sin((os.clock() - t0) * 6) * 0.6, 2.6 + math.abs(math.sin((os.clock() - t0) * 4)) * 0.5, 0)
					RunService.Heartbeat:Wait()
				end
			end)
			sound("Drum", head.Position, 0.5)
		end
		if model == player.Character then flashNote("EARWORM! It spreads to anyone near you... then BWAMP") end
	elseif kind == "earwormJump" then -- the tune hops to the next person
		local m1, m2 = a[1], a[2]
		local h1, h2 = m1 and m1:FindFirstChild("Head"), m2 and m2:FindFirstChild("Head")
		if h1 and h2 then
			local beam = Instance.new("Part")
			beam.Anchored = true beam.CanCollide = false beam.CanQuery = false beam.CanTouch = false beam.CastShadow = false
			beam.Material = Enum.Material.Neon beam.Color = Color3.fromRGB(255, 210, 60) beam.Transparency = 0.3
			local d = (h2.Position - h1.Position)
			beam.Size = Vector3.new(0.15, 0.15, d.Magnitude)
			beam.CFrame = CFrame.lookAt(h1.Position + d / 2, h2.Position)
			beam.Parent = PFX.folder()
			Debris:AddItem(beam, 0.25)
		end
	elseif kind == "earwormDrop" then -- BWAMP
		local model, pos, count = a[1], a[2], a[3] or 1
		if typeof(pos) == "Vector3" then
			sound("Pow", pos, 1)
			ringFx(pos, Color3.fromRGB(255, 210, 60), 1, 6 + count, 0.3)
			burst(pos, Color3.fromRGB(255, 220, 90), 12 + count * 3, 14, 0.35)
		end
		if model == player.Character then flashNote(("BWAMP! (%d caught it)"):format(count)) end
	elseif kind == "glowOn" then -- Glow Stick: a neon wall behind you
		local char, d, life = a[1], a[2] or 6, a[3] or 2.6
		local root = char and char:FindFirstChild("HumanoidRootPart")
		if root then
			sound("Zap", root.Position, 0.7)
			local pl = Instance.new("PointLight") pl.Color = Color3.fromRGB(255, 80, 210) pl.Range = 12 pl.Brightness = 3 pl.Parent = root
			Debris:AddItem(pl, d)
			task.spawn(function()
				local t0 = os.clock()
				local last = root.Position - Vector3.new(0, 2.6, 0)
				while root.Parent and os.clock() - t0 < d do
					task.wait(0.1)
					local now = root.Position - Vector3.new(0, 2.6, 0)
					local dv = now - last
					if dv.Magnitude > 0.3 and dv.Magnitude < 7 then
						local w = Instance.new("Part")
						w.Anchored = true w.CanCollide = false w.CanQuery = false w.CanTouch = false w.CastShadow = false
						w.Material = Enum.Material.Neon w.Color = Color3.fromRGB(255, 70, 200) w.Transparency = 0.15
						w.Size = Vector3.new(0.25, 1.4, dv.Magnitude + 0.1)
						w.CFrame = CFrame.lookAt(last + dv / 2 + Vector3.new(0, 0.7, 0), now + Vector3.new(0, 0.7, 0))
						w.Parent = PFX.folder()
						TweenService:Create(w, TweenInfo.new(life, Enum.EasingStyle.Quad, Enum.EasingDirection.In), { Transparency = 1, Size = Vector3.new(0.1, 0.5, dv.Magnitude + 0.1) }):Play()
						Debris:AddItem(w, life)
						last = now
					elseif dv.Magnitude >= 7 then
						last = now
					end
				end
			end)
		end
		if char == player.Character then flashNote("light trail ON: cut them off!") end
	elseif kind == "glowZap" then
		local pos, model = a[1], a[2]
		if typeof(pos) == "Vector3" then sound("Zap", pos, 0.9) burst(pos, Color3.fromRGB(255, 90, 220), 16, 14, 0.35) end
		if model == player.Character then flashNote("ZAPPED by the light trail!") end
	elseif kind == "beltOn" then -- Hot Dog: chevrons scroll along the mustard
		local m, dir, life, spd = a[1], a[2], a[3] or 10, a[4] or 21
		if m and typeof(dir) == "Vector3" then
			local belts = {}
			for _, q in ipairs(m:GetChildren()) do if q:IsA("BasePart") and q.Name:sub(1, 4) == "Belt" then table.insert(belts, q) end end
			local arrows = {}
			for _, b in ipairs(belts) do
				local ar = Instance.new("Part")
				ar.Anchored = true ar.CanCollide = false ar.CanQuery = false ar.CanTouch = false ar.CastShadow = false
				ar.Material = Enum.Material.Neon ar.Color = Color3.fromRGB(230, 60, 40) ar.Size = Vector3.new(1.6, 0.06, 0.35)
				ar.Parent = PFX.folder()
				table.insert(arrows, { p = ar, b = b })
			end
			if #belts > 0 then sound("Splat", belts[1].Position, 1) end
			task.spawn(function()
				local t0 = os.clock()
				while os.clock() - t0 < life and m.Parent do
					local k = ((os.clock() - t0) * spd / 3) % 1
					for _, x in ipairs(arrows) do
						if x.b.Parent then x.p.CFrame = x.b.CFrame * CFrame.new(0, 0.1, 1.5 - k * 3) end
					end
					RunService.Heartbeat:Wait()
				end
				for _, x in ipairs(arrows) do x.p:Destroy() end
			end)
		end
	elseif kind == "belted" then
		local model, pos = a[1], a[2]
		if typeof(pos) == "Vector3" then burst(pos - Vector3.new(0, 2.5, 0), Color3.fromRGB(255, 200, 40), 8, 6, 0.3) end
		if model == player.Character then flashNote("on the mustard conveyor! step off sideways!") end
	-- ===== v150 batch S2 (lead #12) =====
	elseif kind == "bucketOn" then -- Bucket: stuck over their head; the wearer only sees through a peephole
		local model, d = a[1], a[2] or 5
		local head = model and model:FindFirstChild("Head")
		local tpl = ItemSystem:FindFirstChild("Assets") and ItemSystem.Assets:FindFirstChild("Bucket")
		if head and tpl then
			local old = model:FindFirstChild("SOPBucketHat") if old then old:Destroy() end
			local bk = tpl:Clone()
			local parts = {}
			for _, q in ipairs(bk:GetDescendants()) do if q:IsA("BasePart") then table.insert(parts, q) end end
			if bk:IsA("BasePart") then table.insert(parts, bk) end
			pcall(function() bk:ScaleTo(3.2) end)
			for _, q in ipairs(parts) do q.Anchored = false q.CanCollide = false q.CanQuery = false q.CanTouch = false q.Massless = true end
			bk:PivotTo(head.CFrame * CFrame.new(0, -1.55, 0) * CFrame.Angles(math.pi, 0, 0))
			for _, q in ipairs(parts) do local w = Instance.new("WeldConstraint") w.Part0 = head w.Part1 = q w.Parent = q end
			bk.Name = "SOPBucketHat"
			bk.Parent = model
			Debris:AddItem(bk, d)
			sound("Pan", head.Position, 1.2)
		end
		if model == player.Character then
			flashNote("BUCKET HEAD! you can't see, and your aim goes wild")
			local pg = player:FindFirstChildOfClass("PlayerGui")
			if pg then
				local old = pg:FindFirstChild("SOPBucketView") if old then old:Destroy() end
				local sg = Instance.new("ScreenGui") sg.Name = "SOPBucketView" sg.IgnoreGuiInset = true sg.ResetOnSpawn = true sg.DisplayOrder = 5
				local function blk(x, y, w, hh)
					local fr = Instance.new("Frame") fr.BorderSizePixel = 0 fr.BackgroundColor3 = Color3.fromRGB(20, 40, 70) fr.BackgroundTransparency = 0.04
					fr.Position = UDim2.fromScale(x, y) fr.Size = UDim2.fromScale(w, hh) fr.Parent = sg
				end
				blk(0, 0, 1, 0.42) blk(0, 0.58, 1, 0.42) blk(0, 0.42, 0.43, 0.16) blk(0.57, 0.42, 0.43, 0.16)
				sg.Parent = pg
				Debris:AddItem(sg, d)
			end
		end
	elseif kind == "bucketWild" then
		local model = a[1]
		local head = model and model:FindFirstChild("Head")
		if head then sound("Pan", head.Position, 0.5) end
	elseif kind == "teddySet" then -- Teddy Bear: hearts while it's on duty
		local m, owner, life = a[1], a[2], a[3] or 15
		local fur = m and m:FindFirstChild("TeddyBear_Fur")
		if fur then
			burst(fur.Position, Color3.fromRGB(255, 120, 160), 10, 6, 0.4)
			local g = Instance.new("BillboardGui") g.Size = UDim2.fromOffset(40, 40) g.StudsOffset = Vector3.new(0, 2.4, 0) g.AlwaysOnTop = false g.MaxDistance = 90
			local tl = Instance.new("TextLabel") tl.Size = UDim2.fromScale(1, 1) tl.BackgroundTransparency = 1 tl.Text = "♥" tl.TextColor3 = Color3.fromRGB(255, 110, 150)
			tl.TextStrokeTransparency = 0.4 tl.TextScaled = true tl.Font = Enum.Font.GothamBold tl.Parent = g
			g.Adornee = fur g.Parent = fur
		end
		if owner == player.Character then flashNote("teddy on duty: the next hit on you lands on IT") end
	elseif kind == "teddySwap" then -- Teddy Bear: poof, swapped
		local model, from, to = a[1], a[2], a[3]
		if typeof(from) == "Vector3" then sound("Warp", from, 1) burst(from, Color3.fromRGB(255, 160, 190), 18, 10, 0.4, "rbxasset://textures/particles/smoke_main.dds") end
		if typeof(to) == "Vector3" then burst(to + Vector3.new(0, 2, 0), Color3.fromRGB(255, 160, 190), 18, 10, 0.4, "rbxasset://textures/particles/smoke_main.dds") end
		if model == player.Character then flashNote("SUBSTITUTE! the teddy took the hit") end
	elseif kind == "hypeOn" then -- Foam Finger: GO TEAM
		local char, d = a[1], a[2] or 10
		local head = char and char:FindFirstChild("Head")
		if head then
			sound("PowerUp", head.Position, 1)
			burst(head.Position + Vector3.new(0, 1, 0), Color3.fromRGB(60, 130, 255), 16, 10, 0.35)
			local g = Instance.new("BillboardGui") g.Name = "SOPHypeTag" g.Size = UDim2.fromOffset(110, 36) g.StudsOffset = Vector3.new(0, 3, 0) g.AlwaysOnTop = true g.MaxDistance = 140
			local tl = Instance.new("TextLabel") tl.Name = "T" tl.Size = UDim2.fromScale(1, 1) tl.BackgroundTransparency = 1 tl.Text = "#1"
			tl.TextColor3 = Color3.fromRGB(90, 160, 255) tl.TextStrokeTransparency = 0.2 tl.TextScaled = true tl.Font = Enum.Font.GothamBlack tl.Parent = g
			g.Adornee = head g.Parent = head
			Debris:AddItem(g, d)
		end
		if char == player.Character then flashNote("GO TEAM! every hit you land pumps up the crowd") end
	elseif kind == "hype" then
		local char, n = a[1], a[2] or 1
		local head = char and char:FindFirstChild("Head")
		local g = head and head:FindFirstChild("SOPHypeTag")
		if g and g:FindFirstChild("T") then g.T.Text = ("#1  x%.1f"):format(1 + 0.2 * n) end
		if head then sound("PowerUp", head.Position, 0.4) burst(head.Position + Vector3.new(0, 1.5, 0), Color3.fromRGB(255, 220, 80), 6 + n * 3, 10, 0.3) end
	elseif kind == "accordionClap" then -- Accordion: the bellows clap
		local char, pos, fwd = a[1], a[2], a[3]
		if typeof(pos) == "Vector3" and typeof(fwd) == "Vector3" then
			sound("Squeak", pos, 1.2)
			local right = Vector3.new(-fwd.Z, 0, fwd.X)
			for _, sgn in ipairs({ -1, 1 }) do
				local w = Instance.new("Part")
				w.Anchored = true w.CanCollide = false w.CanQuery = false w.CanTouch = false w.CastShadow = false
				w.Material = Enum.Material.Neon w.Color = Color3.fromRGB(255, 90, 90) w.Transparency = 0.45
				w.Size = Vector3.new(0.3, 4, 6)
				w.Parent = PFX.folder()
				task.spawn(function()
					local t0 = os.clock()
					while w.Parent and os.clock() - t0 < 0.22 do
						local k = (os.clock() - t0) / 0.22
						w.CFrame = CFrame.lookAt(pos + right * sgn * (7 - 6 * k), pos + right * sgn * (7 - 6 * k) + fwd)
						w.Transparency = 0.45 + 0.5 * k
						RunService.Heartbeat:Wait()
					end
					w:Destroy()
				end)
			end
		end
	elseif kind == "squeezed" then
		local model, pos = a[1], a[2]
		if typeof(pos) == "Vector3" then sound("Pow", pos, 0.9) burst(pos, Color3.fromRGB(255, 120, 120), 10, 10, 0.3) end
		if model == player.Character then flashNote("SQUEEZED by an accordion!") end
	elseif kind == "beanstalk" then -- Watering Can: leaves burst as it shoots up
		local char, base, H, life, m = a[1], a[2], a[3] or 14, a[4] or 8, a[5]
		if typeof(base) == "Vector3" then
			sound("Splat", base, 1)
			sound("Whoosh", base, 1)
			burst(base + Vector3.new(0, 0.5, 0), Color3.fromRGB(90, 190, 80), 24, 14, 0.5)
			task.delay(0.6, function() burst(base + Vector3.new(0, H, 0), Color3.fromRGB(110, 210, 90), 26, 12, 0.5) end)
		end
		if char == player.Character then flashNote("BEANSTALK! high ground for 8 s") end
	elseif kind == "beanstalkEnd" then
		local pos = a[1]
		if typeof(pos) == "Vector3" then burst(pos, Color3.fromRGB(150, 130, 70), 20, 10, 0.5, "rbxasset://textures/particles/smoke_main.dds") end
	-- ===== v151 batch T1 (lead #12) =====
	elseif kind == "foamOn" then -- Fire Extinguisher: a white foam jet from the nozzle
		local char, d = a[1], a[2] or 2.5
		local root = char and char:FindFirstChild("HumanoidRootPart")
		if root then
			sound("Wind", root.Position, 1.2)
			task.spawn(function()
				local t0 = os.clock()
				while root.Parent and os.clock() - t0 < d do
					local lk = root.CFrame.LookVector
					burst(root.Position + lk * 2.2 + Vector3.new(0, -0.3, 0), Color3.fromRGB(245, 248, 255), 6, 22, 0.9, "rbxasset://textures/particles/smoke_main.dds")
					task.wait(0.07)
				end
			end)
		end
		if char == player.Character then flashNote("WHOOSH! the kick pushes you backward: turn around to ride it") end
	elseif kind == "foamed" then
		local model, pos = a[1], a[2]
		if typeof(pos) == "Vector3" then burst(pos, Color3.fromRGB(240, 245, 255), 6, 8, 0.6, "rbxasset://textures/particles/smoke_main.dds") end
	elseif kind == "chordSmash" then -- Guitar: a crack races along the ground
		local char, from, fwd, L, spd = a[1], a[2], a[3], a[4] or 16, a[5] or 40
		if typeof(from) == "Vector3" and typeof(fwd) == "Vector3" then
			sound("Boom", from, 1)
			ringFx(from + Vector3.new(0, 0.2, 0), Color3.fromRGB(255, 140, 60), 1, 8, 0.3)
			task.spawn(function()
				local n = math.floor(L / 2)
				for k = 1, n do
					local p = from + fwd * (k * 2)
					local cr = Instance.new("Part")
					cr.Anchored = true cr.CanCollide = false cr.CanQuery = false cr.CanTouch = false cr.CastShadow = false
					cr.Material = Enum.Material.Neon cr.Color = Color3.fromRGB(255, 120, 40)
					cr.Size = Vector3.new(0.5, 0.12, 2.1)
					cr.CFrame = CFrame.lookAt(p + Vector3.new(0, 0.1, 0), p + Vector3.new(0, 0.1, 0) + fwd) * CFrame.Angles(0, math.rad((k % 2 == 0) and 12 or -12), 0)
					cr.Parent = PFX.folder()
					TweenService:Create(cr, TweenInfo.new(0.8), { Transparency = 1 }):Play()
					Debris:AddItem(cr, 0.85)
					burst(p + Vector3.new(0, 0.5, 0), Color3.fromRGB(150, 110, 70), 5, 10, 0.4, "rbxasset://textures/particles/smoke_main.dds")
					if k % 3 == 0 then sound("Drum", p, 0.35) end
					task.wait(2 / spd)
				end
			end)
		end
		if char == player.Character then flashNote("POWER CHORD!") end
	elseif kind == "wrenchUse" then
		local char, pos, n = a[1], a[2], a[3] or 0
		if typeof(pos) == "Vector3" then sound("Pan", pos, 1) end
		if char == player.Character then flashNote(n > 0 and ("RE-WIRED %d gadget%s: they work for you now"):format(n, n == 1 and "" or "s") or "BONK! (no enemy gadgets nearby to re-wire)") end
	elseif kind == "rewired" then
		local m, pos = a[1], a[2]
		if typeof(pos) == "Vector3" then
			burst(pos + Vector3.new(0, 1.5, 0), Color3.fromRGB(90, 170, 255), 18, 10, 0.3)
			sound("Zap", pos, 0.6)
			local hl = Instance.new("Highlight") hl.FillTransparency = 0.6 hl.FillColor = Color3.fromRGB(90, 170, 255) hl.OutlineColor = Color3.fromRGB(160, 210, 255)
			if m then hl.Adornee = m hl.Parent = m Debris:AddItem(hl, 0.8) end
		end
	elseif kind == "donutOn" then -- Donut: a ring round their neck
		local model, d = a[1], a[2] or 6
		local head = model and model:FindFirstChild("Head")
		local tpl = ItemSystem:FindFirstChild("Assets") and ItemSystem.Assets:FindFirstChild("Donut")
		if head and tpl then
			local old = model:FindFirstChild("SOPDonutRing") if old then old:Destroy() end
			local dn = tpl:Clone()
			local parts = {}
			for _, q in ipairs(dn:GetDescendants()) do if q:IsA("BasePart") then table.insert(parts, q) end end
			if dn:IsA("BasePart") then table.insert(parts, dn) end
			pcall(function() dn:ScaleTo(3.4) end)
			for _, q in ipairs(parts) do q.Anchored = false q.CanCollide = false q.CanQuery = false q.CanTouch = false q.Massless = true end
			-- lying flat round the neck: ring centre is 0.25*scale above the origin
			dn:PivotTo(head.CFrame * CFrame.new(0, -0.75, 0) * CFrame.Angles(math.pi / 2, 0, 0) * CFrame.new(0, -0.25 * 3.4, 0))
			for _, q in ipairs(parts) do local w = Instance.new("WeldConstraint") w.Part0 = head w.Part1 = q w.Parent = q end
			dn.Name = "SOPDonutRing"
			dn.Parent = model
			Debris:AddItem(dn, d)
		end
		if model == player.Character then flashNote("RING TOSS! the next item you use, the donut eats it") end
	elseif kind == "donutEat" then
		local char, id = a[1], a[2]
		local ring = char and char:FindFirstChild("SOPDonutRing")
		local head = char and char:FindFirstChild("Head")
		if head then sound("Splat", head.Position, 1) burst(head.Position, Color3.fromRGB(255, 160, 210), 16, 10, 0.35) end
		if ring then ring:Destroy() end
		if char == player.Character then flashNote("CHOMP! the donut ate that item") end
	elseif kind == "boardRide" then -- Skateboard: the runaway ride
		local model, m, d = a[1], a[2], a[3] or 1.8
		local root = model and model:FindFirstChild("HumanoidRootPart")
		if root then sound("Whoosh", root.Position, 1.2) end
		if model == player.Character then flashNote("RUNAWAY SKATEBOARD!") end
	elseif kind == "boardOff" then
		local model, pos = a[1], a[2]
		if typeof(pos) == "Vector3" then burst(pos - Vector3.new(0, 2.5, 0), Color3.fromRGB(200, 200, 200), 10, 8, 0.4, "rbxasset://textures/particles/smoke_main.dds") end
	-- ===== v152 batch T2 (lead #12) =====
	elseif kind == "preyOn" then -- Pumpkin: a glowing jack-o'-lantern over their head
		local model, d, hunter = a[1], a[2] or 6, a[3]
		local head = model and model:FindFirstChild("Head")
		local tpl = ItemSystem:FindFirstChild("Assets") and ItemSystem.Assets:FindFirstChild("Pumpkin")
		if head then
			sound("Warp", head.Position, 1)
			burst(head.Position, Color3.fromRGB(255, 150, 40), 18, 10, 0.4)
			if tpl then
				local old = model:FindFirstChild("SOPPumpkinHead") if old then old:Destroy() end
				local pk = tpl:Clone()
				local parts = {}
				for _, q in ipairs(pk:GetDescendants()) do if q:IsA("BasePart") then table.insert(parts, q) end end
				if pk:IsA("BasePart") then table.insert(parts, pk) end
				pcall(function() pk:ScaleTo(2.6) end)
				for _, q in ipairs(parts) do q.Anchored = false q.CanCollide = false q.CanQuery = false q.CanTouch = false q.Massless = true end
				pk:PivotTo(head.CFrame * CFrame.new(0, -0.75, 0))
				for _, q in ipairs(parts) do local w = Instance.new("WeldConstraint") w.Part0 = head w.Part1 = q w.Parent = q end
				pk.Name = "SOPPumpkinHead"
				pk.Parent = model
				local face = pk:FindFirstChild("Pumpkin_Face")
				if face then local pl = Instance.new("PointLight") pl.Color = Color3.fromRGB(255, 150, 40) pl.Range = 10 pl.Brightness = 2 pl.Parent = face end
				Debris:AddItem(pk, d)
			end
		end
		if model == player.Character then flashNote("JACK-O'-HEAD! you're their prey: only they can hit you, but 1.6x as hard")
		elseif hunter == player.Character then flashNote("they're YOUR prey for 6 s: nobody else can touch them") end
	elseif kind == "forgot" then -- Fishbowl: splash + question marks
		local model, d, n = a[1], a[2] or 3, a[3] or 0
		local head = model and model:FindFirstChild("Head")
		if head then
			sound("Splat", head.Position, 1.2)
			burst(head.Position, Color3.fromRGB(140, 210, 255), 22, 14, 0.4)
			burst(head.Position, Color3.fromRGB(255, 150, 40), 4, 8, 0.3)
			local g = Instance.new("BillboardGui") g.Size = UDim2.fromOffset(80, 40) g.StudsOffset = Vector3.new(0, 2.6, 0) g.AlwaysOnTop = true g.MaxDistance = 120
			local tl = Instance.new("TextLabel") tl.Size = UDim2.fromScale(1, 1) tl.BackgroundTransparency = 1 tl.Text = "? ? ?"
			tl.TextColor3 = Color3.fromRGB(140, 210, 255) tl.TextStrokeTransparency = 0.2 tl.TextScaled = true tl.Font = Enum.Font.GothamBlack tl.Parent = g
			g.Adornee = head g.Parent = head
			Debris:AddItem(g, d)
		end
		if model == player.Character then flashNote("GOLDFISH MEMORY! you forgot your items (and your hotbar got shuffled)") end
	elseif kind == "golfHit" then -- Golf Club: FORE!
		local model, pos, dist, ace = a[1], a[2], a[3] or 0, a[4]
		if typeof(pos) == "Vector3" then
			sound(ace and "Boom" or "Pow", pos, 1)
			burst(pos, ace and Color3.fromRGB(255, 220, 60) or Color3.fromRGB(255, 255, 255), ace and 30 or 12, ace and 20 or 10, 0.35)
			local bb = Instance.new("Part")
			bb.Anchored = true bb.CanCollide = false bb.CanQuery = false bb.CanTouch = false bb.Transparency = 1 bb.Size = Vector3.new(0.2, 0.2, 0.2)
			bb.CFrame = CFrame.new(pos + Vector3.new(0, 3, 0)) bb.Parent = PFX.folder()
			local g = Instance.new("BillboardGui") g.Size = UDim2.fromOffset(200, 50) g.AlwaysOnTop = true g.Adornee = bb g.Parent = bb g.MaxDistance = 250
			local tl = Instance.new("TextLabel") tl.Size = UDim2.fromScale(1, 1) tl.BackgroundTransparency = 1 tl.TextScaled = true tl.Font = Enum.Font.GothamBlack
			tl.Text = ace and "HOLE IN ONE!" or ("FORE! %d studs"):format(dist) tl.TextColor3 = ace and Color3.fromRGB(255, 220, 60) or Color3.new(1, 1, 1) tl.TextStrokeTransparency = 0.2 tl.Parent = g
			TweenService:Create(bb, TweenInfo.new(1.2), { CFrame = bb.CFrame + Vector3.new(0, 3, 0) }):Play()
			Debris:AddItem(bb, 1.2)
		end
	elseif kind == "flattened" then -- Paint Roller: painted flat
		local model, d = a[1], a[2] or 4
		if model then
			local hl = Instance.new("Highlight") hl.Name = "SOPFlatPaint" hl.FillColor = Color3.fromRGB(255, 120, 190) hl.FillTransparency = 0.35 hl.OutlineColor = Color3.fromRGB(255, 200, 230)
			hl.Adornee = model hl.Parent = model
			Debris:AddItem(hl, d)
			local root = model:FindFirstChild("HumanoidRootPart")
			if root then
				sound("Splat", root.Position, 1)
				burst(root.Position, Color3.fromRGB(255, 120, 190), 16, 10, 0.35)
				local sh = Instance.new("Part")
				sh.Anchored = true sh.CanCollide = false sh.CanQuery = false sh.CanTouch = false sh.CastShadow = false
				sh.Shape = Enum.PartType.Cylinder sh.Material = Enum.Material.SmoothPlastic sh.Color = Color3.fromRGB(255, 120, 190) sh.Transparency = 0.2
				sh.Size = Vector3.new(0.06, 4.2, 4.2)
				sh.Parent = PFX.folder()
				task.spawn(function()
					local t0 = os.clock()
					while sh.Parent and root.Parent and os.clock() - t0 < d do
						sh.CFrame = CFrame.new(root.Position - Vector3.new(0, 2.95, 0)) * CFrame.Angles(0, 0, math.rad(90))
						RunService.Heartbeat:Wait()
					end
					sh:Destroy()
				end)
			end
		end
		if model == player.Character then flashNote("FLATTENED! you're paper-light: hits send you 1.7x as far") end
	elseif kind == "mailed" then -- Mailbox: boxed up and shipped back
		local model, from, to, d = a[1], a[2], a[3], a[4] or 0.8
		for _, p in ipairs({ from, to }) do
			if typeof(p) == "Vector3" then
				burst(p, Color3.fromRGB(200, 160, 100), 16, 10, 0.4, "rbxasset://textures/particles/smoke_main.dds")
			end
		end
		if typeof(to) == "Vector3" then
			sound("Warp", to, 1)
			local box = Instance.new("Part")
			box.Anchored = true box.CanCollide = false box.CanQuery = false box.CanTouch = false
			box.Material = Enum.Material.Cardboard box.Color = Color3.fromRGB(200, 160, 100) box.Size = Vector3.new(3.4, 5.4, 3.4)
			box.CFrame = CFrame.new(to - Vector3.new(0, 0.2, 0)) box.Transparency = 0.15
			box.Parent = PFX.folder()
			local tape = Instance.new("Part") tape.Anchored = true tape.CanCollide = false tape.CanQuery = false tape.CanTouch = false
			tape.Material = Enum.Material.SmoothPlastic tape.Color = Color3.fromRGB(230, 200, 120) tape.Size = Vector3.new(3.5, 5.5, 0.6)
			tape.CFrame = box.CFrame tape.Parent = PFX.folder()
			Debris:AddItem(box, d) Debris:AddItem(tape, d)
		end
		if model == player.Character then flashNote("RETURN TO SENDER! shipped back to where you were 4 s ago") end
	-- ===== v154 batch U1 (lead #12) =====
	elseif kind == "coffeeOn" then -- Coffee Mug: jittery steam
		local char, d = a[1], a[2] or 8
		local head = char and char:FindFirstChild("Head")
		if head then
			sound("Drink", head.Position, 1)
			local g = Instance.new("BillboardGui") g.Size = UDim2.fromOffset(60, 36) g.StudsOffset = Vector3.new(0, 2.8, 0) g.AlwaysOnTop = true g.MaxDistance = 120
			local tl = Instance.new("TextLabel") tl.Size = UDim2.fromScale(1, 1) tl.BackgroundTransparency = 1 tl.Text = "☕ x2"
			tl.TextColor3 = Color3.fromRGB(240, 200, 150) tl.TextStrokeTransparency = 0.2 tl.TextScaled = true tl.Font = Enum.Font.GothamBlack tl.Parent = g
			g.Adornee = head g.Parent = head
			Debris:AddItem(g, d)
			task.spawn(function()
				local t0 = os.clock()
				while head.Parent and os.clock() - t0 < d do
					g.StudsOffset = Vector3.new((math.random() - 0.5) * 0.25, 2.8 + (math.random() - 0.5) * 0.2, 0)
					task.wait(0.05)
				end
			end)
		end
		if char == player.Character then flashNote("ESPRESSO! every item recharges twice as fast for 8 s") end
	elseif kind == "netSwipe" then
		local char, pos, fwd = a[1], a[2], a[3]
		if typeof(pos) == "Vector3" and typeof(fwd) == "Vector3" then sound("Whoosh", pos, 1) burst(pos + fwd * 4, Color3.fromRGB(150, 230, 170), 10, 8, 0.3) end
	elseif kind == "netStole" then -- Butterfly Net: power-ups flutter over to the thief
		local victim, thief, pos, n, what = a[1], a[2], a[3], a[4] or 0, a[5] or ""
		local tr = thief and thief:FindFirstChild("HumanoidRootPart")
		if typeof(pos) == "Vector3" then
			sound(n > 0 and "Pickup" or "Whoosh", pos, 1)
			if n > 0 and tr then
				for k = 1, 6 do
					task.delay(k * 0.05, function()
						local b = Instance.new("Part")
						b.Anchored = true b.CanCollide = false b.CanQuery = false b.CanTouch = false b.CastShadow = false
						b.Material = Enum.Material.Neon b.Color = Color3.fromHSV(math.random(), 0.6, 1) b.Size = Vector3.new(0.5, 0.05, 0.4)
						b.Parent = PFX.folder()
						local t0 = os.clock()
						while b.Parent and os.clock() - t0 < 0.5 and tr.Parent do
							local kk = (os.clock() - t0) / 0.5
							b.CFrame = CFrame.new(pos:Lerp(tr.Position, kk) + Vector3.new(0, math.sin(kk * math.pi) * 2.5, 0)) * CFrame.Angles(0, kk * 8, math.sin(kk * 30) * 0.8)
							RunService.Heartbeat:Wait()
						end
						b:Destroy()
					end)
				end
			end
		end
		if thief == player.Character then flashNote(n > 0 and ("SNATCHED: " .. what) or "swish! nothing to steal")
		elseif victim == player.Character and n > 0 then flashNote("your item got SNATCHED!") end
	elseif kind == "tsunami" then -- Seashell: a rolling wave
		local char, from, look, L, W, spd = a[1], a[2], a[3], a[4] or 20, a[5] or 10, a[6] or 22
		if typeof(from) == "Vector3" and typeof(look) == "Vector3" then
			sound("Wind", from, 1.3)
			local w = Instance.new("Part")
			w.Anchored = true w.CanCollide = false w.CanQuery = false w.CanTouch = false w.CastShadow = false
			w.Material = Enum.Material.Glass w.Color = Color3.fromRGB(80, 170, 255) w.Transparency = 0.35
			w.Size = Vector3.new(W, 4.5, 2.2)
			w.Parent = PFX.folder()
			local foam = Instance.new("Part")
			foam.Anchored = true foam.CanCollide = false foam.CanQuery = false foam.CanTouch = false foam.CastShadow = false
			foam.Material = Enum.Material.SmoothPlastic foam.Color = Color3.fromRGB(240, 250, 255) foam.Transparency = 0.1
			foam.Size = Vector3.new(W + 0.2, 0.6, 1.2)
			foam.Parent = PFX.folder()
			task.spawn(function()
				local t0 = os.clock()
				local T = L / spd
				while w.Parent and os.clock() - t0 < T do
					local k = (os.clock() - t0) / T
					local p = from + look * ((os.clock() - t0) * spd + 1.5)
					local hgt = 4.5 * (1 - 0.5 * k)
					w.Size = Vector3.new(W, hgt, 2.2)
					w.CFrame = CFrame.lookAt(p + Vector3.new(0, hgt / 2, 0), p + Vector3.new(0, hgt / 2, 0) + look)
					foam.CFrame = CFrame.lookAt(p + Vector3.new(0, hgt, 0.3), p + Vector3.new(0, hgt, 0.3) + look)
					if math.random() < 0.3 then burst(p + Vector3.new(0, hgt, 0), Color3.fromRGB(230, 245, 255), 6, 10, 0.4) end
					RunService.Heartbeat:Wait()
				end
				TweenService:Create(w, TweenInfo.new(0.3), { Transparency = 1 }):Play()
				TweenService:Create(foam, TweenInfo.new(0.3), { Transparency = 1 }):Play()
				Debris:AddItem(w, 0.35) Debris:AddItem(foam, 0.35)
			end)
		end
	elseif kind == "surfed" then
		local model, pos = a[1], a[2]
		if typeof(pos) == "Vector3" then burst(pos, Color3.fromRGB(120, 200, 255), 12, 10, 0.35) end
		if model == player.Character then flashNote("SWEPT UP BY A WAVE!") end
	elseif kind == "goldStrike" then -- Pickaxe: STRIKE GOLD
		local model, pos = a[1], a[2]
		if typeof(pos) == "Vector3" then
			sound("Pickup", pos, 1.3)
			burst(pos, Color3.fromRGB(255, 215, 60), 30, 18, 0.4)
			ringFx(pos, Color3.fromRGB(255, 220, 80), 1, 8, 0.3)
			local bb = Instance.new("Part")
			bb.Anchored = true bb.CanCollide = false bb.CanQuery = false bb.CanTouch = false bb.Transparency = 1 bb.Size = Vector3.new(0.2, 0.2, 0.2)
			bb.CFrame = CFrame.new(pos + Vector3.new(0, 3, 0)) bb.Parent = PFX.folder()
			local g = Instance.new("BillboardGui") g.Size = UDim2.fromOffset(180, 46) g.AlwaysOnTop = true g.Adornee = bb g.Parent = bb g.MaxDistance = 200
			local tl = Instance.new("TextLabel") tl.Size = UDim2.fromScale(1, 1) tl.BackgroundTransparency = 1 tl.TextScaled = true tl.Font = Enum.Font.GothamBlack
			tl.Text = "STRUCK GOLD!" tl.TextColor3 = Color3.fromRGB(255, 215, 60) tl.TextStrokeTransparency = 0.2 tl.Parent = g
			TweenService:Create(bb, TweenInfo.new(1), { CFrame = bb.CFrame + Vector3.new(0, 2.5, 0) }):Play()
			Debris:AddItem(bb, 1)
		end
	elseif kind == "tambSkip" then -- Tambourine: skims along the ground
		local char, from, pts, T = a[1], a[2], a[3], a[4] or 0.28
		local tpl = ItemSystem:FindFirstChild("Assets") and ItemSystem.Assets:FindFirstChild("Tambourine")
		if typeof(from) == "Vector3" and type(pts) == "table" then
			local tb = tpl and tpl:Clone()
			if tb then
				for _, q in ipairs(tb:GetDescendants()) do if q:IsA("BasePart") then q.Anchored = true q.CanCollide = false q.CanQuery = false q.CanTouch = false end end
				pcall(function() tb:ScaleTo(2.2) end)
				tb.Parent = PFX.folder()
			end
			task.spawn(function()
				local prev = from
				for k, q in ipairs(pts) do
					if typeof(q) ~= "Vector3" then break end
					local t0 = os.clock()
					local dst = q + Vector3.new(0, 0.4, 0)
					while os.clock() - t0 < T do
						local kk = (os.clock() - t0) / T
						local p = prev:Lerp(dst, kk) + Vector3.new(0, math.sin(kk * math.pi) * (k == 1 and 1.5 or 2.2), 0)
						if tb then tb:PivotTo(CFrame.new(p) * CFrame.Angles(math.pi / 2, os.clock() * 20, 0)) end
						RunService.Heartbeat:Wait()
					end
					sound("Pan", dst, 0.7)
					burst(dst, Color3.fromRGB(255, 220, 120), 10, 8, 0.3)
					ringFx(dst, Color3.fromRGB(255, 220, 120), 0.5, 5.6, 0.25)
					prev = dst
				end
				if tb then tb:Destroy() end
			end)
		end
	elseif kind == "crabOn" then -- v155 Crab: clack clack
		local m = a[1]
		local pv = m and m.Parent and m:GetPivot().Position
		if pv then sound("Squeak", pv, 0.8) burst(pv + Vector3.new(0, 0.5, 0), Color3.fromRGB(240, 220, 170), 10, 6, 0.3) end
	elseif kind == "crabOff" then
		local pos = a[2]
		if typeof(pos) == "Vector3" then burst(pos + Vector3.new(0, 0.6, 0), Color3.fromRGB(240, 80, 70), 12, 8, 0.35) end
	elseif kind == "pinch" then -- Crab: SNIP
		local m, victim, pos = a[1], a[2], a[3]
		if typeof(pos) == "Vector3" then
			sound("TrapSnap", pos, 1.1)
			burst(pos, Color3.fromRGB(255, 70, 60), 14, 12, 0.35)
			local at = Instance.new("Attachment") at.WorldPosition = pos + Vector3.new(0, 2.5, 0) at.Parent = Workspace.Terrain
			local g = Instance.new("BillboardGui") g.Size = UDim2.fromOffset(110, 40) g.AlwaysOnTop = true g.MaxDistance = 120 g.Adornee = at
			local tl = Instance.new("TextLabel") tl.Size = UDim2.fromScale(1, 1) tl.BackgroundTransparency = 1 tl.Text = "SNIP!"
			tl.TextColor3 = Color3.fromRGB(255, 90, 80) tl.TextStrokeTransparency = 0.1 tl.TextScaled = true tl.Font = Enum.Font.GothamBlack tl.Parent = g
			g.Parent = at
			TweenService:Create(at, TweenInfo.new(0.7), { WorldPosition = pos + Vector3.new(0, 4.2, 0) }):Play()
			TweenService:Create(tl, TweenInfo.new(0.7), { TextTransparency = 1, TextStrokeTransparency = 1 }):Play()
			Debris:AddItem(at, 0.75)
		end
	elseif kind == "crabbed" then -- Crab: stuck crab-walking (only sideways)
		local model, dur = a[1], a[2] or 4
		local head = model and model:FindFirstChild("Head")
		if head then
			local old = head:FindFirstChild("SOPCrabTag") if old then old:Destroy() end
			local g = Instance.new("BillboardGui") g.Name = "SOPCrabTag" g.Size = UDim2.fromOffset(120, 34) g.StudsOffset = Vector3.new(0, 2.6, 0) g.AlwaysOnTop = true g.MaxDistance = 140
			local tl = Instance.new("TextLabel") tl.Size = UDim2.fromScale(1, 1) tl.BackgroundTransparency = 1 tl.Text = "🦀 <-  ->"
			tl.TextColor3 = Color3.fromRGB(255, 110, 100) tl.TextStrokeTransparency = 0.2 tl.TextScaled = true tl.Font = Enum.Font.GothamBlack tl.Parent = g
			g.Adornee = head g.Parent = head
			Debris:AddItem(g, dur)
			task.spawn(function()
				local t0 = os.clock()
				while g.Parent and os.clock() - t0 < dur do
					g.StudsOffset = Vector3.new(math.sin((os.clock() - t0) * 9) * 0.6, 2.6, 0)
					RunService.RenderStepped:Wait()
				end
			end)
		end
		if model == player.Character then
			flashNote("PINCHED! you can only walk SIDEWAYS")
			local hum = model:FindFirstChildOfClass("Humanoid")
			local ok, controls = pcall(function() return require(player:WaitForChild("PlayerScripts"):WaitForChild("PlayerModule", 2)):GetControls() end)
			local name = "SOPCrabWalk"
			pcall(function() RunService:UnbindFromRenderStep(name) end)
			if ok and controls and hum then
				RunService:BindToRenderStep(name, Enum.RenderPriority.Input.Value + 2, function()
					if not model.Parent then
						RunService:UnbindFromRenderStep(name)
						return
					end
					local v = controls:GetMoveVector()
					if v.Magnitude > 0.05 then hum:Move(Vector3.new(v.X, 0, 0), true) end
				end)
				task.delay(dur + 0.05, function() pcall(function() RunService:UnbindFromRenderStep(name) end) end)
			end
		end
	elseif kind == "staticOn" then -- v155 Battery: sparks that grow as you run
		local char, dur, maxK = a[1], a[2] or 10, a[3] or 72
		local root = char and char:FindFirstChild("HumanoidRootPart")
		local head = char and char:FindFirstChild("Head")
		if root and head then
			sound("PowerUp", root.Position, 1)
			local g = Instance.new("BillboardGui") g.Name = "SOPStaticTag" g.Size = UDim2.fromOffset(90, 34) g.StudsOffset = Vector3.new(0, 2.8, 0) g.AlwaysOnTop = true g.MaxDistance = 140
			local tl = Instance.new("TextLabel") tl.Size = UDim2.fromScale(1, 1) tl.BackgroundTransparency = 1 tl.Text = "⚡ 0%"
			tl.TextColor3 = Color3.fromRGB(255, 230, 60) tl.TextStrokeTransparency = 0.2 tl.TextScaled = true tl.Font = Enum.Font.GothamBlack tl.Parent = g
			g.Adornee = head g.Parent = head
			task.spawn(function()
				local t0 = os.clock()
				while root.Parent and os.clock() - t0 < dur + 0.3 and char:GetAttribute("SOPStaticUntil") do
					local k = math.clamp((char:GetAttribute("SOPStatic") or 0) / maxK, 0, 1)
					tl.Text = ("⚡ %d%%"):format(math.floor(k * 100 + 0.5))
					tl.TextColor3 = Color3.fromRGB(255, 255 - math.floor(k * 120), 60 + math.floor(k * 160))
					for s = 1, 1 + math.floor(k * 5) do
						local sp = Instance.new("Part")
						sp.Anchored = true sp.CanCollide = false sp.CanQuery = false sp.CanTouch = false sp.CastShadow = false
						sp.Material = Enum.Material.Neon sp.Color = Color3.fromRGB(255, 240, 120)
						local L = 0.4 + k * 1.2
						sp.Size = Vector3.new(0.08, 0.08, L)
						local off = Vector3.new(math.random() - 0.5, math.random() * 1.6 - 0.9, math.random() - 0.5) * (2.2 + k * 1.5)
						sp.CFrame = CFrame.lookAt(root.Position + off, root.Position + off + Vector3.new(math.random() - 0.5, math.random() - 0.5, math.random() - 0.5))
						sp.Parent = PFX.folder()
						Debris:AddItem(sp, 0.08)
					end
					task.wait(0.07)
				end
				g:Destroy()
			end)
		end
		if char == player.Character then flashNote("STATIC! run to charge up, then TOUCH someone") end
	elseif kind == "staticZap" then -- Battery: one big discharge
		local char, from, victim, to, k = a[1], a[2], a[3], a[4], a[5] or 30
		if typeof(from) == "Vector3" and typeof(to) == "Vector3" then
			sound("Zap", to, 1.3)
			sound("Thunder", to, 0.5)
			local n = 6
			local prev = from
			for s = 1, n do
				local p = from:Lerp(to, s / n) + (s < n and Vector3.new(math.random() - 0.5, math.random() - 0.5, math.random() - 0.5) * 1.6 or Vector3.zero)
				local seg = Instance.new("Part")
				seg.Anchored = true seg.CanCollide = false seg.CanQuery = false seg.CanTouch = false seg.CastShadow = false
				seg.Material = Enum.Material.Neon seg.Color = Color3.fromRGB(255, 245, 140)
				seg.Size = Vector3.new(0.25, 0.25, (p - prev).Magnitude)
				seg.CFrame = CFrame.lookAt((p + prev) / 2, p)
				seg.Parent = PFX.folder()
				TweenService:Create(seg, TweenInfo.new(0.35), { Transparency = 1 }):Play()
				Debris:AddItem(seg, 0.4)
				prev = p
			end
			burst(to, Color3.fromRGB(255, 235, 90), 18 + math.floor(k / 4), 20, 0.4)
			ringFx(to, Color3.fromRGB(255, 240, 120), 1, 7, 0.3)
		end
		if victim == player.Character then flashNote("ZAPPED! static shock") shake(1.4, 0.3) end
	elseif kind == "layersOn" then -- v155 Sandwich: layers stacked over your head
		local char, n0, dur = a[1], a[2] or 4, a[3] or 15
		local head = char and char:FindFirstChild("Head")
		if head then
			sound("Drink", head.Position, 1)
			local cols = { Color3.fromRGB(226, 168, 92), Color3.fromRGB(110, 200, 70), Color3.fromRGB(255, 206, 60), Color3.fromRGB(250, 150, 160) }
			local slabs = {}
			for k = 1, n0 do
				local sl = Instance.new("Part")
				sl.Anchored = true sl.CanCollide = false sl.CanQuery = false sl.CanTouch = false sl.CastShadow = false
				sl.Material = Enum.Material.SmoothPlastic sl.Color = cols[(k - 1) % #cols + 1]
				sl.Size = Vector3.new(1.7, k == 1 and 0.28 or 0.18, 1.7)
				sl.Parent = PFX.folder()
				slabs[k] = sl
			end
			task.spawn(function()
				local t0 = os.clock()
				while head.Parent do
					local n = char:GetAttribute("SOPLayersUntil") and (char:GetAttribute("SOPLayers") or 0) or 0
					if os.clock() - t0 > dur + 0.5 then n = 0 end
					while #slabs > n do
						local sl = table.remove(slabs)
						local dir = Vector3.new(math.random() - 0.5, 0, math.random() - 0.5)
						dir = dir.Magnitude > 0.05 and dir.Unit or Vector3.new(1, 0, 0)
						TweenService:Create(sl, TweenInfo.new(0.6, Enum.EasingStyle.Quad, Enum.EasingDirection.Out),
							{ CFrame = sl.CFrame * CFrame.new(dir * 6 + Vector3.new(0, 2, 0)) * CFrame.Angles(math.random() * 3, math.random() * 3, 0), Transparency = 1 }):Play()
						Debris:AddItem(sl, 0.65)
					end
					if #slabs == 0 then break end
					local bob = math.sin((os.clock() - t0) * 3) * 0.08
					local yaw = (os.clock() - t0) * 0.8
					for k, sl in ipairs(slabs) do
						sl.CFrame = CFrame.new(head.Position + Vector3.new(0, 1.35 + (k - 1) * 0.22 + bob, 0)) * CFrame.Angles(0, yaw + k * 0.25, 0)
					end
					RunService.RenderStepped:Wait()
				end
				for _, sl in ipairs(slabs) do sl:Destroy() end
			end)
		end
		if char == player.Character then flashNote("CLUB SANDWICH! 4 layers of armour") end
	elseif kind == "layerOff" then -- Sandwich: a layer took the hit
		local model, n = a[1], a[2] or 0
		local head = model and model:FindFirstChild("Head")
		if head then
			sound("Splat", head.Position, 0.9)
			burst(head.Position + Vector3.new(0, 1.4, 0), Color3.fromRGB(240, 200, 120), 10, 10, 0.3)
		end
		if model == player.Character then flashNote(n > 0 and ("A LAYER took the hit! %d left"):format(n) or "LAST LAYER gone!") end
	elseif kind == "dishOn" then -- v155 Satellite Dish: scanning, light blinking
		local m, owner, life = a[1], a[2], a[3] or 14
		if m and m.Parent then
			local pv = m:GetPivot()
			sound("Warp", pv.Position, 0.6)
			local movers, light = {}, nil
			for _, q in ipairs(m:GetDescendants()) do
				if q:IsA("BasePart") then
					local nm = q.Name
					if nm:find("_Dish") or nm:find("_Rim") or nm:find("_Mount") or nm:find("_Struts") or nm:find("_Feed") or nm:find("_Light") then
						table.insert(movers, { q, pv:ToObjectSpace(q.CFrame) })
					end
					if nm:find("_Light") then light = q end
				end
			end
			task.spawn(function()
				local t0 = os.clock()
				while m.Parent and os.clock() - t0 < life do
					local t = os.clock() - t0
					local rot = pv * CFrame.Angles(0, math.sin(t * 1.3) * math.rad(30), 0)
					for _, mv in ipairs(movers) do mv[1].CFrame = rot * mv[2] end
					if light then light.Material = (math.floor(t * 3) % 2 == 0) and Enum.Material.Neon or Enum.Material.SmoothPlastic end
					RunService.RenderStepped:Wait()
				end
			end)
		end
		local head = owner and owner:FindFirstChild("Head")
		if head then
			local g = Instance.new("BillboardGui") g.Size = UDim2.fromOffset(110, 30) g.StudsOffset = Vector3.new(0, 2.8, 0) g.AlwaysOnTop = true g.MaxDistance = 140
			local tl = Instance.new("TextLabel") tl.Size = UDim2.fromScale(1, 1) tl.BackgroundTransparency = 1 tl.Text = "📡 LOCK-ON"
			tl.TextColor3 = Color3.fromRGB(150, 220, 255) tl.TextStrokeTransparency = 0.2 tl.TextScaled = true tl.Font = Enum.Font.GothamBlack tl.Parent = g
			g.Adornee = head g.Parent = head
			Debris:AddItem(g, life)
		end
		if owner == player.Character then flashNote("UPLINK! your shots curve onto the nearest enemy") end
	elseif kind == "dishOff" then
		local m = a[1]
		if m and m.Parent then burst(m:GetPivot().Position + Vector3.new(0, 1.5, 0), Color3.fromRGB(200, 220, 255), 12, 8, 0.3) end
	elseif kind == "uplinkLock" then -- Satellite Dish: the shot locks on
		local m, pos, victim = a[1], a[2], a[3]
		local vr = victim and victim:FindFirstChild("HumanoidRootPart")
		if typeof(pos) == "Vector3" then
			sound("Zap", pos, 0.5)
			ringFx(pos, Color3.fromRGB(120, 210, 255), 0.5, 3, 0.25)
			local src = m and m.Parent and (m:GetPivot().Position + Vector3.new(0, 2, 0)) or nil
			local function line(p0, p1, col)
				local ln = Instance.new("Part")
				ln.Anchored = true ln.CanCollide = false ln.CanQuery = false ln.CanTouch = false ln.CastShadow = false
				ln.Material = Enum.Material.Neon ln.Color = col ln.Transparency = 0.3
				ln.Size = Vector3.new(0.12, 0.12, (p1 - p0).Magnitude)
				ln.CFrame = CFrame.lookAt((p0 + p1) / 2, p1)
				ln.Parent = PFX.folder()
				TweenService:Create(ln, TweenInfo.new(0.4), { Transparency = 1 }):Play()
				Debris:AddItem(ln, 0.45)
			end
			if src then line(src, pos, Color3.fromRGB(120, 210, 255)) end
			if vr then line(pos, vr.Position, Color3.fromRGB(255, 80, 80)) ringFx(vr.Position - Vector3.new(0, 2.6, 0), Color3.fromRGB(255, 70, 70), 4, 1, 0.4) end
		end
		if victim == player.Character then flashNote("LOCKED ON by a satellite!") end
	elseif kind == "cuckooOn" then -- v155 Cuckoo Clock: wound up, ticking
		local char, dur = a[1], a[2] or 6
		local head = char and char:FindFirstChild("Head")
		if head then
			sound("Squeak", head.Position, 0.7)
			local g = Instance.new("BillboardGui") g.Name = "SOPCuckooTag" g.Size = UDim2.fromOffset(90, 34) g.StudsOffset = Vector3.new(0, 2.8, 0) g.AlwaysOnTop = true g.MaxDistance = 140
			local tl = Instance.new("TextLabel") tl.Size = UDim2.fromScale(1, 1) tl.BackgroundTransparency = 1 tl.Text = "🕰 6"
			tl.TextColor3 = Color3.fromRGB(240, 190, 110) tl.TextStrokeTransparency = 0.2 tl.TextScaled = true tl.Font = Enum.Font.GothamBlack tl.Parent = g
			g.Adornee = head g.Parent = head
			task.spawn(function()
				local t0 = os.clock()
				local lastS = -1
				while g.Parent and os.clock() - t0 < dur do
					local left = math.ceil(dur - (os.clock() - t0))
					if left ~= lastS then lastS = left tl.Text = "🕰 " .. left sound("Pan", head.Position, 0.25) end
					g.StudsOffset = Vector3.new(math.sin((os.clock() - t0) * 12) * 0.08, 2.8, 0)
					RunService.RenderStepped:Wait()
				end
				g:Destroy()
			end)
		end
		if char == player.Character then flashNote("TICK TOCK: your hits are BOOKED until the cuckoo") end
	elseif kind == "cuckooBooked" then -- Cuckoo Clock: another hit on the books
		local model, n = a[1], a[2] or 1
		local head = model and model:FindFirstChild("Head")
		if head then
			local g = head:FindFirstChild("SOPBookedTag")
			if not g then
				g = Instance.new("BillboardGui") g.Name = "SOPBookedTag" g.Size = UDim2.fromOffset(90, 34) g.StudsOffset = Vector3.new(0, 2.8, 0) g.AlwaysOnTop = true g.MaxDistance = 140
				local tl = Instance.new("TextLabel") tl.Name = "T" tl.Size = UDim2.fromScale(1, 1) tl.BackgroundTransparency = 1
				tl.TextColor3 = Color3.fromRGB(255, 200, 90) tl.TextStrokeTransparency = 0.2 tl.TextScaled = true tl.Font = Enum.Font.GothamBlack tl.Parent = g
				g.Adornee = head g.Parent = head
				Debris:AddItem(g, 8)
			end
			if g:FindFirstChild("T") then g.T.Text = "⏰ x" .. n end
			sound("Pan", head.Position, 0.5)
			burst(head.Position + Vector3.new(0, 2.2, 0), Color3.fromRGB(255, 210, 120), 6, 6, 0.25)
		end
		if model == player.Character then flashNote(("BOOKED x%d... wait for the CUCKOO"):format(n)) end
	elseif kind == "cuckoo" then -- Cuckoo Clock: the bird pops out
		local char, pos = a[1], a[2]
		local head = char and char:FindFirstChild("Head")
		if head then
			sound("Squeak", head.Position, 1.3)
			task.delay(0.25, function() if head.Parent then sound("Squeak", head.Position, 1.3) end end)
			local g = Instance.new("BillboardGui") g.Size = UDim2.fromOffset(170, 50) g.StudsOffset = Vector3.new(0, 3.2, 0) g.AlwaysOnTop = true g.MaxDistance = 160
			local tl = Instance.new("TextLabel") tl.Size = UDim2.fromScale(1, 1) tl.BackgroundTransparency = 1 tl.Text = "CUCKOO!"
			tl.TextColor3 = Color3.fromRGB(255, 214, 40) tl.TextStrokeTransparency = 0 tl.TextScaled = true tl.Font = Enum.Font.GothamBlack tl.Parent = g
			g.Adornee = head g.Parent = head
			TweenService:Create(g, TweenInfo.new(0.9), { StudsOffset = Vector3.new(0, 5, 0) }):Play()
			TweenService:Create(tl, TweenInfo.new(0.9, Enum.EasingStyle.Quad, Enum.EasingDirection.In), { TextTransparency = 1, TextStrokeTransparency = 1 }):Play()
			Debris:AddItem(g, 1)
			burst(head.Position + Vector3.new(0, 1.5, 0), Color3.fromRGB(255, 220, 80), 16, 10, 0.35)
		end
	elseif kind == "cuckooHit" then -- Cuckoo Clock: all the booked hits land at once
		local model, pos, n, power = a[1], a[2], a[3] or 1, a[4] or 30
		local head = model and model:FindFirstChild("Head")
		local g = head and head:FindFirstChild("SOPBookedTag")
		if g then g:Destroy() end
		if typeof(pos) == "Vector3" then
			sound("Boom", pos, 0.7)
			burst(pos, Color3.fromRGB(255, 210, 110), 14 + n * 4, 18, 0.45)
			ringFx(pos, Color3.fromRGB(255, 230, 150), 1, 6 + n, 0.35)
		end
		if model == player.Character then shake(1.8, 0.3) end
	elseif kind == "forkToss" then -- v156 Pitchfork: up and over
		local victim, by = a[1], a[2]
		local hd = victim and victim:FindFirstChild("Head")
		if hd then
			sound("Whoosh", hd.Position, 1.2)
			burst(hd.Position, Color3.fromRGB(235, 205, 110), 14, 10, 0.35) -- (hay)
		end
		if victim == player.Character then flashNote("FORKED! over their head you go") end
	elseif kind == "penguinOn" then -- v156 Penguin: bodyguard on duty
		local m, owner, life = a[1], a[2], a[3] or 15
		local pv = m and m.Parent and m:GetPivot().Position
		if pv then sound("Squeak", pv, 1) burst(pv + Vector3.new(0, 1, 0), Color3.fromRGB(220, 235, 255), 12, 8, 0.3) end
		if owner == player.Character then flashNote("PENGUIN BODYGUARD! it slams anyone who gets close") end
	elseif kind == "penguinSlide" then
		local m = a[1]
		local pv = m and m.Parent and m:GetPivot().Position
		if pv then sound("Whoosh", pv, 1.1) end
	elseif kind == "penguinSlam" then
		local m, victim, pos = a[1], a[2], a[3]
		if typeof(pos) == "Vector3" then
			sound("Squeak", pos, 1.3)
			burst(pos, Color3.fromRGB(200, 230, 255), 16, 14, 0.4, "rbxasset://textures/particles/smoke_main.dds")
			ringFx(pos - Vector3.new(0, 2.4, 0), Color3.fromRGB(220, 240, 255), 1, 6, 0.3)
		end
		if victim == player.Character then flashNote("BELLY SLIDE!") end
	elseif kind == "penguinOff" then
		local pos = a[2]
		if typeof(pos) == "Vector3" then burst(pos + Vector3.new(0, 0.8, 0), Color3.fromRGB(220, 235, 255), 10, 6, 0.3) end
	elseif kind == "windmillOn" then -- v156 Pinwheel: the wind arm sweeps round, the wheel spins
		local m, pos, R, period, life = a[1], a[2], a[3] or 12, a[4] or 2.2, a[5] or 10
		if m and m.Parent and typeof(pos) == "Vector3" then
			sound("Wind", pos, 1)
			local pv = m:GetPivot()
			local blades, hub = {}, nil
			for _, q in ipairs(m:GetDescendants()) do
				if q:IsA("BasePart") then
					local nm = q.Name
					if nm:find("_Red") or nm:find("_Orange") or nm:find("_Yellow") or nm:find("_Green") or nm:find("_Blue") or nm:find("_Purple") or nm:find("_Pin") then table.insert(blades, q) end
				end
			end
			local cx, cy, cz = 0, 0, 0
			for _, b in ipairs(blades) do cx += b.Position.X cy += b.Position.Y cz += b.Position.Z end
			local hubPos = #blades > 0 and Vector3.new(cx, cy, cz) / #blades or pv.Position
			local axis = pv.LookVector
			local rel = {}
			local hubCF = CFrame.lookAt(hubPos, hubPos + axis)
			for _, b in ipairs(blades) do rel[b] = hubCF:ToObjectSpace(b.CFrame) end
			local arm = Instance.new("Part")
			arm.Anchored = true arm.CanCollide = false arm.CanQuery = false arm.CanTouch = false arm.CastShadow = false
			arm.Material = Enum.Material.Neon arm.Color = Color3.fromRGB(220, 245, 255) arm.Transparency = 0.55
			arm.Size = Vector3.new(R, 1.4, 0.5)
			arm.Parent = PFX.folder()
			local tip = Instance.new("Part")
			tip.Anchored = true tip.CanCollide = false tip.CanQuery = false tip.CanTouch = false tip.CastShadow = false
			tip.Material = Enum.Material.Neon tip.Color = Color3.fromRGB(255, 160, 220) tip.Transparency = 0.4 tip.Shape = Enum.PartType.Ball
			tip.Size = Vector3.new(1.6, 1.6, 1.6)
			tip.Parent = PFX.folder()
			task.spawn(function()
				local t0 = os.clock()
				while m.Parent and os.clock() - t0 < life do
					local t = os.clock() - t0 - 0.5
					local a1 = math.max(t, 0) * 2 * math.pi / period
					local dir = Vector3.new(math.cos(a1), 0, math.sin(a1))
					local base = pos + Vector3.new(0, 1.0, 0)
					arm.CFrame = CFrame.lookAt(base + dir * (R / 2), base + dir * (R / 2) + Vector3.new(-dir.Z, 0, dir.X))
					arm.Transparency = t < 0 and 1 or 0.55 + math.sin(os.clock() * 20) * 0.1
					tip.CFrame = CFrame.new(base + dir * R)
					local spin = hubCF * CFrame.Angles(0, 0, -(os.clock() - t0) * 14)
					for _, b in ipairs(blades) do if b.Parent then b.CFrame = spin * rel[b] end end
					RunService.RenderStepped:Wait()
				end
				arm:Destroy() tip:Destroy()
			end)
		end
	elseif kind == "lightsOut" then -- v156 Candle: the world goes dark (not for the candle holder)
		local char, dur = a[1], a[2] or 6
		local head = char and char:FindFirstChild("Head")
		if head then
			sound("Whoosh", head.Position, 0.8)
			local pl = Instance.new("PointLight") pl.Name = "SOPCandleLight" pl.Color = Color3.fromRGB(255, 190, 110) pl.Range = 16 pl.Brightness = 3
			pl.Parent = head
			Debris:AddItem(pl, dur)
		end
		if char == player.Character then
			flashNote("LIGHTS OUT! only you can see for 6 s")
		elseif player.Character then
			local Lighting = game:GetService("Lighting")
			local cc = Instance.new("ColorCorrectionEffect")
			cc.Name = "SOPLightsOut" cc.Brightness = 0 cc.Contrast = 0 cc.Saturation = 0
			cc.Parent = Lighting
			TweenService:Create(cc, TweenInfo.new(0.4), { Brightness = -0.62, Saturation = -0.7, Contrast = 0.15 }):Play()
			local gui = Instance.new("ScreenGui") gui.Name = "SOPDark" gui.IgnoreGuiInset = true gui.DisplayOrder = 40
			local f = Instance.new("Frame") f.Size = UDim2.fromScale(1, 1) f.BorderSizePixel = 0 f.BackgroundColor3 = Color3.fromRGB(5, 5, 15) f.BackgroundTransparency = 1
			f.Parent = gui
			local grad = Instance.new("UIGradient")
			grad.Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0), NumberSequenceKeypoint.new(0.5, 0.55), NumberSequenceKeypoint.new(1, 0) })
			grad.Parent = f
			gui.Parent = player:FindFirstChildOfClass("PlayerGui")
			TweenService:Create(f, TweenInfo.new(0.4), { BackgroundTransparency = 0.2 }):Play()
			flashNote("LIGHTS OUT! someone blew out the lights")
			task.delay(math.max(0.5, dur - 0.6), function()
				TweenService:Create(cc, TweenInfo.new(0.6), { Brightness = 0, Saturation = 0, Contrast = 0 }):Play()
				TweenService:Create(f, TweenInfo.new(0.6), { BackgroundTransparency = 1 }):Play()
				Debris:AddItem(cc, 0.7) Debris:AddItem(gui, 0.7)
			end)
		end
	elseif kind == "fireflyBridge" then -- v156 Firefly Jar: the fireflies line up into a bridge
		local char, m, life = a[1], a[2], a[3] or 8
		if m and m.Parent then
			local tiles = {}
			for _, q in ipairs(m:GetChildren()) do if q:IsA("BasePart") then table.insert(tiles, q) end end
			table.sort(tiles, function(x, y) return (tonumber(x.Name:match("%d+")) or 0) < (tonumber(y.Name:match("%d+")) or 0) end)
			if tiles[1] then sound("PowerUp", tiles[1].Position, 1) end
			for k, tl in ipairs(tiles) do
				local tr0 = tl.Transparency
				tl.LocalTransparencyModifier = 1
				task.delay(k * 0.04, function()
					if tl.Parent then tl.LocalTransparencyModifier = 0 burst(tl.Position + Vector3.new(0, 0.6, 0), Color3.fromRGB(255, 250, 140), 5, 5, 0.25) end
				end)
			end
			task.spawn(function()
				local t0 = os.clock()
				while m.Parent and os.clock() - t0 < life do
					local left = life - (os.clock() - t0)
					for k, tl in ipairs(tiles) do
						if tl.Parent then tl.Transparency = 0.3 + math.sin(os.clock() * 6 + k) * 0.08 + (left < 1.5 and (math.floor(os.clock() * 8) % 2) * 0.4 or 0) end
					end
					task.wait(0.05)
				end
			end)
		end
		if char == player.Character then flashNote("FIREFLY BRIDGE! 8 s to cross") end
	elseif kind == "hotAirOn" then -- v157 Hot Air Balloon: up we go
		local char, dur = a[1], a[2] or 7
		local root = char and char:FindFirstChild("HumanoidRootPart")
		if root then
			sound("Fire", root.Position, 0.8)
			task.spawn(function()
				local t0 = os.clock()
				while root.Parent and os.clock() - t0 < dur and char:GetAttribute("SOPHotAirUntil") do
					burst(root.Position + Vector3.new(0, 4.2, 0), Color3.fromRGB(255, 170, 60), 2, 4, 0.25)
					task.wait(0.15)
				end
			end)
		end
		if char == player.Character then flashNote("UP UP AND AWAY! steer over them: sandbags drop on anyone below") end
	elseif kind == "hotAirOff" then
		local char, popped = a[1], a[2]
		local root = char and char:FindFirstChild("HumanoidRootPart")
		if root and popped then
			sound("BubblePop", root.Position, 1.3)
			burst(root.Position + Vector3.new(0, 4, 0), Color3.fromRGB(240, 90, 80), 18, 14, 0.4)
			if char == player.Character then flashNote("POP! the balloon burst") end
		end
	elseif kind == "sandbag" then -- Hot Air Balloon: THUD
		local char, from, victim, left = a[1], a[2], a[3], a[4] or 0
		local vr = victim and victim:FindFirstChild("HumanoidRootPart")
		if typeof(from) == "Vector3" and vr then
			local bag = Instance.new("Part")
			bag.Anchored = true bag.CanCollide = false bag.CanQuery = false bag.CanTouch = false
			bag.Material = Enum.Material.Fabric bag.Color = Color3.fromRGB(190, 150, 100) bag.Size = Vector3.new(1.1, 1.3, 1.1)
			bag.Parent = PFX.folder()
			task.spawn(function()
				local t0 = os.clock()
				while os.clock() - t0 < 0.35 and vr.Parent do
					local k = (os.clock() - t0) / 0.35
					bag.CFrame = CFrame.new(from:Lerp(vr.Position + Vector3.new(0, 1.5, 0), k * k)) * CFrame.Angles(k * 3, 0, k * 2)
					RunService.RenderStepped:Wait()
				end
				bag:Destroy()
				if vr.Parent then sound("Pow", vr.Position, 1) burst(vr.Position + Vector3.new(0, 1, 0), Color3.fromRGB(220, 190, 140), 14, 10, 0.4, "rbxasset://textures/particles/smoke_main.dds") end
			end)
		end
		if victim == player.Character then flashNote("THUD! a sandbag from above") end
	elseif kind == "gumballOn" then
		local m = a[1]
		local pv = m and m.Parent and m:GetPivot().Position
		if pv then sound("Squeak", pv, 0.8) end
	elseif kind == "gumball" then -- v157 Gumball Machine: a flavour flies
		local m, from, victim, fl, flight = a[1], a[2], a[3], a[4], a[5] or 0.4
		local vr = victim and victim:FindFirstChild("HumanoidRootPart")
		local cols = { red = Color3.fromRGB(240, 60, 60), blue = Color3.fromRGB(70, 140, 255), green = Color3.fromRGB(90, 220, 90), yellow = Color3.fromRGB(255, 220, 50), pink = Color3.fromRGB(255, 120, 200) }
		if typeof(from) == "Vector3" and vr then
			sound("Sling", from, 0.7)
			local b = Instance.new("Part")
			b.Anchored = true b.CanCollide = false b.CanQuery = false b.CanTouch = false b.Shape = Enum.PartType.Ball
			b.Material = Enum.Material.SmoothPlastic b.Color = cols[fl] or Color3.new(1, 1, 1) b.Size = Vector3.new(0.9, 0.9, 0.9)
			b.Parent = PFX.folder()
			task.spawn(function()
				local t0 = os.clock()
				while os.clock() - t0 < flight and vr.Parent do
					local k = (os.clock() - t0) / flight
					b.CFrame = CFrame.new(from:Lerp(vr.Position, k) + Vector3.new(0, math.sin(k * math.pi) * 3, 0))
					RunService.RenderStepped:Wait()
				end
				b:Destroy()
			end)
		end
	elseif kind == "gumHit" then
		local victim, pos, fl = a[1], a[2], a[3]
		local cols = { red = Color3.fromRGB(240, 60, 60), blue = Color3.fromRGB(70, 140, 255), green = Color3.fromRGB(90, 220, 90), yellow = Color3.fromRGB(255, 220, 50), pink = Color3.fromRGB(255, 120, 200) }
		local notes = { red = "RED GUMBALL: BONK!", blue = "BLUE GUMBALL: slowed", green = "GREEN GUMBALL: sticky, can't jump", yellow = "YELLOW GUMBALL: POP!", pink = "PINK GUMBALL: you're light as air" }
		if typeof(pos) == "Vector3" then sound("BubblePop", pos, 1) burst(pos, cols[fl] or Color3.new(1, 1, 1), 14, 12, 0.35) end
		if victim == player.Character then flashNote(notes[fl] or "GUMBALL!") end
	elseif kind == "pirouette" then -- v157 Ice Skate: spin with sparkling ice
		local char, dur = a[1], a[2] or 2.5
		local root = char and char:FindFirstChild("HumanoidRootPart")
		if root then
			sound("Whoosh", root.Position, 1.2)
			local ring = Instance.new("Part")
			ring.Anchored = true ring.CanCollide = false ring.CanQuery = false ring.CanTouch = false ring.CastShadow = false
			ring.Shape = Enum.PartType.Cylinder ring.Material = Enum.Material.Ice ring.Color = Color3.fromRGB(200, 235, 255) ring.Transparency = 0.35
			ring.Size = Vector3.new(0.2, 7, 7)
			ring.Parent = PFX.folder()
			local flakes = {}
			for k = 1, 6 do
				local f = Instance.new("Part")
				f.Anchored = true f.CanCollide = false f.CanQuery = false f.CanTouch = false f.CastShadow = false
				f.Material = Enum.Material.Neon f.Color = Color3.fromRGB(220, 245, 255) f.Size = Vector3.new(0.35, 0.35, 0.35)
				f.Parent = PFX.folder()
				flakes[k] = f
			end
			task.spawn(function()
				local t0 = os.clock()
				while root.Parent and os.clock() - t0 < dur do
					local t = os.clock() - t0
					ring.CFrame = CFrame.new(root.Position - Vector3.new(0, 2.9, 0)) * CFrame.Angles(0, 0, math.pi / 2)
					for k, f in ipairs(flakes) do
						local ang = t * 14 + k * math.pi / 3
						f.CFrame = CFrame.new(root.Position + Vector3.new(math.cos(ang) * 2.2, -1 + math.sin(t * 6 + k) * 1.2, math.sin(ang) * 2.2))
					end
					RunService.RenderStepped:Wait()
				end
				ring:Destroy()
				for _, f in ipairs(flakes) do f:Destroy() end
			end)
		end
		if char == player.Character then flashNote("PIROUETTE! hit me if you dare") end
	elseif kind == "spinCounter" then
		local model, attacker, pos = a[1], a[2], a[3]
		if typeof(pos) == "Vector3" then sound("Whip", pos, 1.1) burst(pos, Color3.fromRGB(200, 240, 255), 16, 16, 0.35) ringFx(pos, Color3.fromRGB(220, 245, 255), 1, 6, 0.3) end
		if attacker == player.Character then flashNote("SPUN AWAY by the pirouette!") end
	elseif kind == "catapultFire" then -- v157 Catapult: SPROING
		local m, victim, pos = a[1], a[2], a[3]
		if typeof(pos) == "Vector3" then sound("Boing", pos, 1.3) burst(pos, Color3.fromRGB(200, 160, 110), 16, 14, 0.4, "rbxasset://textures/particles/smoke_main.dds") end
		if victim == player.Character then flashNote("CATAPULTED into the sky!") end
	elseif kind == "skyFloat" then
		local victim, dur = a[1], a[2] or 3
		local root = victim and victim:FindFirstChild("HumanoidRootPart")
		if root then
			task.spawn(function()
				local t0 = os.clock()
				while root.Parent and os.clock() - t0 < dur and root:FindFirstChild("SOPSkyFloat") do
					burst(root.Position + Vector3.new(0, 3, 0), Color3.fromRGB(255, 255, 255), 2, 3, 0.3)
					task.wait(0.2)
				end
			end)
		end
		if victim == player.Character then flashNote("floating down... helpless!") end
	elseif kind == "teaPour" then -- v157 Teapot: tea party
		local char, pos, R = a[1], a[2], a[3] or 12
		if typeof(pos) == "Vector3" then
			sound("Drink", pos, 1.1)
			ringFx(pos - Vector3.new(0, 2.6, 0), Color3.fromRGB(190, 230, 240), 1, R, 0.5)
			burst(pos + Vector3.new(0, 1.5, 0), Color3.fromRGB(240, 240, 240), 14, 6, 0.5, "rbxasset://textures/particles/smoke_main.dds")
		end
		if char == player.Character then flashNote("TEA PARTY! everybody sit") end
	elseif kind == "teaSit" then
		local model, dur = a[1], a[2] or 2
		local head = model and model:FindFirstChild("Head")
		if head then
			local g = Instance.new("BillboardGui") g.Size = UDim2.fromOffset(60, 40) g.StudsOffset = Vector3.new(0, 2.4, 0) g.AlwaysOnTop = true g.MaxDistance = 120
			local tl = Instance.new("TextLabel") tl.Size = UDim2.fromScale(1, 1) tl.BackgroundTransparency = 1 tl.Text = "☕"
			tl.TextScaled = true tl.Font = Enum.Font.GothamBlack tl.Parent = g
			g.Adornee = head g.Parent = head
			Debris:AddItem(g, dur)
		end
		if model == player.Character then flashNote("TEA TIME: sit down and sip (2 s)") end
	elseif kind == "octoOn" then -- v159 Octopus
		local m = a[1]
		local pv = m and m.Parent and m:GetPivot().Position
		if pv then sound("Squeak", pv, 0.9) burst(pv + Vector3.new(0, 1, 0), Color3.fromRGB(220, 120, 220), 12, 8, 0.3) end
	elseif kind == "octoGrab" then -- a tentacle reaches out
		local m, victim, dur = a[1], a[2], a[3] or 1.1
		local vr = victim and victim:FindFirstChild("HumanoidRootPart")
		if m and m.Parent and vr then
			sound("Whip", vr.Position, 1)
			local ten = Instance.new("Part")
			ten.Anchored = true ten.CanCollide = false ten.CanQuery = false ten.CanTouch = false ten.CastShadow = false
			ten.Material = Enum.Material.SmoothPlastic ten.Color = Color3.fromRGB(210, 100, 210) ten.Shape = Enum.PartType.Cylinder
			ten.Parent = PFX.folder()
			task.spawn(function()
				local t0 = os.clock()
				while os.clock() - t0 < dur and m.Parent and vr.Parent do
					local a0 = m:GetPivot().Position + Vector3.new(0, 1, 0)
					local b0 = vr.Position
					local L = (b0 - a0).Magnitude
					ten.Size = Vector3.new(L, 0.45, 0.45)
					ten.CFrame = CFrame.lookAt((a0 + b0) / 2, b0) * CFrame.Angles(0, math.pi / 2, 0)
					RunService.RenderStepped:Wait()
				end
				ten:Destroy()
			end)
		end
		if victim == player.Character then flashNote("GRABBED by the octopus!") end
	elseif kind == "octoThrow" then
		local m, victim, pos = a[1], a[2], a[3]
		if typeof(pos) == "Vector3" then sound("Whoosh", pos, 1.2) burst(pos, Color3.fromRGB(230, 130, 230), 14, 14, 0.4) end
		if victim == player.Character then flashNote("HURLED toward the edge!") end
	elseif kind == "sugarRush" then -- v159 Cotton Candy
		local model, dur = a[1], a[2] or 2
		local root = model and model:FindFirstChild("HumanoidRootPart")
		if root then
			sound("PowerUp", root.Position, 1)
			task.spawn(function()
				local t0 = os.clock()
				while root.Parent and os.clock() - t0 < dur + 0.4 do
					burst(root.Position - Vector3.new(0, 1.5, 0), Color3.fromRGB(255, 170, 225), 3, 4, 0.3)
					task.wait(0.08)
				end
			end)
		end
		if model == player.Character then flashNote("SUGAR RUSH! you can't stop!") end
	elseif kind == "sugarCrash" then
		local model, dur = a[1], a[2] or 1.5
		local head = model and model:FindFirstChild("Head")
		if head then
			local g = Instance.new("BillboardGui") g.Size = UDim2.fromOffset(80, 40) g.StudsOffset = Vector3.new(0, 2.5, 0) g.AlwaysOnTop = true g.MaxDistance = 120
			local tl = Instance.new("TextLabel") tl.Size = UDim2.fromScale(1, 1) tl.BackgroundTransparency = 1 tl.Text = "Zzz"
			tl.TextColor3 = Color3.fromRGB(255, 190, 230) tl.TextStrokeTransparency = 0.2 tl.TextScaled = true tl.Font = Enum.Font.GothamBlack tl.Parent = g
			g.Adornee = head g.Parent = head
			Debris:AddItem(g, dur)
		end
		if model == player.Character then flashNote("SUGAR CRASH... zzz") end
	elseif kind == "oom" then -- v159 Tuba: OOM (pull)
		local char, pos, R = a[1], a[2], a[3] or 14
		if typeof(pos) == "Vector3" then sound("Drum", pos, 1.2) ringFx(pos - Vector3.new(0, 2.5, 0), Color3.fromRGB(240, 200, 90), R, 1, 0.4) end
		if char == player.Character then flashNote("OOM...") end
	elseif kind == "pah" then -- PAH (blast)
		local char, pos, R = a[1], a[2], a[3] or 9
		if typeof(pos) == "Vector3" then sound("Boom", pos, 0.9) ringFx(pos - Vector3.new(0, 2.5, 0), Color3.fromRGB(255, 220, 110), 1, R + 3, 0.35) burst(pos, Color3.fromRGB(255, 220, 110), 16, 16, 0.4) end
		if char == player.Character then flashNote("...PAH!") end
	elseif kind == "cubeTwist" then -- v159 Rubik's Cube
		local char, pos, n = a[1], a[2], a[3] or 1
		if typeof(pos) == "Vector3" then sound("Warp", pos, 1) end
		if char == player.Character then flashNote(n > 1 and "SCRAMBLED! everyone swapped places" or "nobody close enough to scramble") end
	elseif kind == "cubeSwap" then
		local model, from, to = a[1], a[2], a[3]
		local cols = { Color3.fromRGB(240, 60, 60), Color3.fromRGB(70, 140, 255), Color3.fromRGB(90, 220, 90), Color3.fromRGB(255, 220, 50), Color3.fromRGB(255, 140, 40), Color3.fromRGB(250, 250, 250) }
		if typeof(from) == "Vector3" and typeof(to) == "Vector3" then
			burst(from, cols[math.random(1, #cols)], 12, 10, 0.4)
			burst(to, cols[math.random(1, #cols)], 12, 10, 0.4)
		end
		if model == player.Character then flashNote("SCRAMBLED!") end
	elseif kind == "kazoo" then -- v159 Kazoo
		local char, pos, R = a[1], a[2], a[3] or 12
		if typeof(pos) == "Vector3" then
			sound("Squeak", pos, 1.4)
			task.delay(0.15, function() sound("Squeak", pos, 1.2) end)
			ringFx(pos, Color3.fromRGB(255, 120, 170), 1, R, 0.4)
		end
	elseif kind == "giggles" then
		local model, dur = a[1], a[2] or 3
		local head = model and model:FindFirstChild("Head")
		if head then
			local g = Instance.new("BillboardGui") g.Size = UDim2.fromOffset(100, 36) g.StudsOffset = Vector3.new(0, 2.5, 0) g.AlwaysOnTop = true g.MaxDistance = 120
			local tl = Instance.new("TextLabel") tl.Size = UDim2.fromScale(1, 1) tl.BackgroundTransparency = 1 tl.Text = "HA HA HA"
			tl.TextColor3 = Color3.fromRGB(255, 130, 180) tl.TextStrokeTransparency = 0.2 tl.TextScaled = true tl.Font = Enum.Font.GothamBlack tl.Parent = g
			g.Adornee = head g.Parent = head
			Debris:AddItem(g, dur)
			task.spawn(function()
				local t0 = os.clock()
				while g.Parent and os.clock() - t0 < dur do
					g.StudsOffset = Vector3.new(math.sin((os.clock() - t0) * 25) * 0.15, 2.5 + math.abs(math.sin((os.clock() - t0) * 12)) * 0.3, 0)
					RunService.RenderStepped:Wait()
				end
			end)
		end
		if model == player.Character then flashNote("THE GIGGLES! you can't stop laughing") end
	elseif kind == "hamsterOn" then -- v160 Hamster Ball: a clear ball rolls around you
		local char, dur = a[1], a[2] or 6
		local root = char and char:FindFirstChild("HumanoidRootPart")
		if root then
			sound("Boing", root, 0.9)
			local ball = Instance.new("Part")
			ball.Name = "SOPHamsterBall" ball.Shape = Enum.PartType.Ball ball.Size = Vector3.new(7.2, 7.2, 7.2)
			ball.Anchored = true ball.CanCollide = false ball.CanQuery = false ball.CanTouch = false ball.CastShadow = false
			ball.Material = Enum.Material.Glass ball.Transparency = 0.72 ball.Color = Color3.fromRGB(190, 230, 255)
			ball.Parent = PFX.folder()
			local band = Instance.new("Part")
			band.Shape = Enum.PartType.Cylinder band.Size = Vector3.new(0.35, 7.35, 7.35)
			band.Anchored = true band.CanCollide = false band.CanQuery = false band.CanTouch = false band.CastShadow = false
			band.Material = Enum.Material.SmoothPlastic band.Color = Color3.fromRGB(70, 150, 245) band.Transparency = 0.15
			band.Parent = ball
			task.spawn(function()
				local t0 = os.clock()
				local spin = 0
				local last = root.Position
				while ball.Parent and root.Parent and os.clock() - t0 < dur + 0.2 and (char:GetAttribute("SOPHamsterUntil") or 0) > 0 do
					local p = root.Position
					local d = p - last
					last = p
					spin += Vector3.new(d.X, 0, d.Z).Magnitude / 3.6
					local fl = Vector3.new(d.X, 0, d.Z)
					local axis = fl.Magnitude > 0.01 and Vector3.new(fl.Z, 0, -fl.X).Unit or Vector3.new(1, 0, 0)
					local c = p - Vector3.new(0, 0.4, 0)
					ball.CFrame = CFrame.new(c)
					band.CFrame = CFrame.new(c) * CFrame.fromAxisAngle(axis, -spin) * CFrame.Angles(0, math.pi / 2, 0)
					RunService.RenderStepped:Wait()
				end
				ball:Destroy()
			end)
		end
		if char == player.Character then flashNote("HAMSTER BALL! the edge bounces you back (6 s)") end
	elseif kind == "hamsterBounce" then
		local char, pos = a[1], a[2]
		if typeof(pos) == "Vector3" then sound("Boing", pos, 1.3) ringFx(pos, Color3.fromRGB(150, 210, 255), 1, 7, 0.3) burst(pos, Color3.fromRGB(190, 230, 255), 10, 10, 0.3) end
		if char == player.Character then flashNote("BOING!") end
	elseif kind == "hamsterOff" then
		local char = a[1]
		local r = char and char:FindFirstChild("HumanoidRootPart")
		if r then sound("BubblePop", r, 1) burst(r.Position, Color3.fromRGB(190, 230, 255), 16, 12, 0.4) end
	elseif kind == "trainOn" then -- v160 Toy Train: CHOO CHOO, a puffing funnel
		local m, dur = a[1], a[2] or 8
		if m and m.Parent then
			sound("Whoosh", m:GetPivot().Position, 1.1)
			task.spawn(function()
				local t0 = os.clock()
				while m.Parent and os.clock() - t0 < dur + 0.5 do
					local cf = m:GetPivot()
					burst(cf.Position + Vector3.new(0, 2.6, 0) + cf.LookVector * 0.6, Color3.fromRGB(235, 235, 240), 2, 3, 0.45)
					task.wait(0.18)
				end
			end)
		end
	elseif kind == "trainHitch" then
		local m, victim, n = a[1], a[2], a[3] or 1
		local r = victim and victim:FindFirstChild("HumanoidRootPart")
		if r then sound("Chain", r, 1) burst(r.Position, Color3.fromRGB(230, 60, 60), 12, 8, 0.35) end
		if victim == player.Character then flashNote("ALL ABOARD! you're a carriage now") end
	elseif kind == "trainDerail" then
		local m, pos, n = a[1], a[2], a[3] or 0
		if typeof(pos) == "Vector3" then sound("Boom", pos, 0.8) burst(pos + Vector3.new(0, 1, 0), Color3.fromRGB(255, 200, 60), 18, 16, 0.45) end
	elseif kind == "dartOn" then -- v160 Dartboard: a target ring over the board
		local m, owner, dur = a[1], a[2], a[3] or 12
		if m and m.Parent then
			sound("ArrowHit", m:GetPivot().Position, 1)
			local g = Instance.new("BillboardGui") g.Size = UDim2.fromOffset(120, 36) g.StudsOffset = Vector3.new(0, 4.2, 0) g.AlwaysOnTop = true g.MaxDistance = 160
			local tl = Instance.new("TextLabel") tl.Size = UDim2.fromScale(1, 1) tl.BackgroundTransparency = 1 tl.Text = "BULLSEYE"
			tl.TextColor3 = Color3.fromRGB(255, 80, 80) tl.TextStrokeTransparency = 0.2 tl.TextScaled = true tl.Font = Enum.Font.GothamBlack tl.Parent = g
			local pp = m.PrimaryPart or m:FindFirstChildWhichIsA("BasePart")
			if pp then g.Adornee = pp g.Parent = pp Debris:AddItem(g, dur) end
		end
		if owner == player.Character then flashNote("DARTBOARD: everyone you hit flies AT the board (12 s)") end
	elseif kind == "dartAim" then
		local victim, m = a[1], a[2]
		local r = victim and victim:FindFirstChild("HumanoidRootPart")
		if r and m and m.Parent then
			local a0, b0 = r.Position, m:GetPivot().Position + Vector3.new(0, 2.5, 0)
			local L = (b0 - a0).Magnitude
			local line = Instance.new("Part")
			line.Anchored = true line.CanCollide = false line.CanQuery = false line.CanTouch = false line.CastShadow = false
			line.Material = Enum.Material.Neon line.Color = Color3.fromRGB(255, 70, 70) line.Transparency = 0.5
			line.Size = Vector3.new(0.12, 0.12, L) line.CFrame = CFrame.lookAt((a0 + b0) / 2, b0)
			line.Parent = PFX.folder()
			Debris:AddItem(line, 0.35)
		end
	elseif kind == "bullseye" then
		local m, victim, spot, dur = a[1], a[2], a[3], a[4] or 1.5
		if typeof(spot) == "Vector3" then
			sound("ArrowHit", spot, 1.4) sound("Pow", spot, 0.9)
			ringFx(spot, Color3.fromRGB(255, 60, 60), 0.5, 5, 0.3)
			ringFx(spot, Color3.fromRGB(40, 170, 70), 0.5, 3, 0.25)
			burst(spot, Color3.fromRGB(255, 230, 120), 18, 14, 0.4)
		end
		local head = victim and victim:FindFirstChild("Head")
		if head then
			local g = Instance.new("BillboardGui") g.Size = UDim2.fromOffset(120, 40) g.StudsOffset = Vector3.new(0, 2.6, 0) g.AlwaysOnTop = true g.MaxDistance = 140
			local tl = Instance.new("TextLabel") tl.Size = UDim2.fromScale(1, 1) tl.BackgroundTransparency = 1 tl.Text = "BULLSEYE!"
			tl.TextColor3 = Color3.fromRGB(255, 80, 80) tl.TextStrokeTransparency = 0.2 tl.TextScaled = true tl.Font = Enum.Font.GothamBlack tl.Parent = g
			g.Adornee = head g.Parent = head
			Debris:AddItem(g, dur)
		end
		if victim == player.Character then flashNote("BULLSEYE! stuck on the dartboard") end
	elseif kind == "lighthouseOn" then -- v160 Lighthouse: a sweeping searchlight beam
		local m, dur, rev, len = a[1], a[2] or 12, a[3] or 3.2, a[4] or 34
		if m and m.Parent then
			sound("PowerUp", m:GetPivot().Position, 0.8)
			local beam = Instance.new("Part")
			beam.Name = "SOPLighthouseBeam"
			beam.Anchored = true beam.CanCollide = false beam.CanQuery = false beam.CanTouch = false beam.CastShadow = false
			beam.Material = Enum.Material.Neon beam.Color = Color3.fromRGB(255, 236, 140) beam.Transparency = 0.62
			beam.Size = Vector3.new(4.5, 2.2, len)
			beam.Parent = PFX.folder()
			local light = Instance.new("SpotLight") light.Brightness = 6 light.Range = len light.Angle = 30 light.Color = Color3.fromRGB(255, 236, 160) light.Face = Enum.NormalId.Front light.Parent = beam
			task.spawn(function()
				local t0 = os.clock()
				while beam.Parent and m.Parent and os.clock() - t0 < dur do
					local a0 = (os.clock() - t0) / rev * math.pi * 2
					local d = Vector3.new(math.cos(a0), 0, math.sin(a0))
					local top = m:GetPivot().Position + Vector3.new(0, 3.2, 0)
					beam.CFrame = CFrame.lookAt(top + d * (len / 2), top + d * len)
					RunService.RenderStepped:Wait()
				end
				beam:Destroy()
			end)
		end
	elseif kind == "dazzled" then
		local victim, dur = a[1], a[2] or 0.9
		local head = victim and victim:FindFirstChild("Head")
		if head then
			sound("Zap", head, 0.8)
			burst(head.Position, Color3.fromRGB(255, 245, 170), 14, 8, 0.35)
			local hl = Instance.new("Highlight") hl.FillColor = Color3.fromRGB(255, 240, 150) hl.FillTransparency = 0.45 hl.OutlineColor = Color3.fromRGB(255, 255, 255)
			hl.Adornee = victim hl.Parent = victim
			Debris:AddItem(hl, 3)
		end
		if victim == player.Character then
			flashNote("DAZZLED by the lighthouse!")
			local cc = Instance.new("ColorCorrectionEffect") cc.Brightness = 0.5 cc.Contrast = -0.3 cc.Parent = workspace.CurrentCamera
			Debris:AddItem(cc, dur)
		end
	elseif kind == "yarnTie" then -- v160 Yarn Ball: a pink yarn between two people
		local A, B, dur = a[1], a[2], a[3] or 5
		local ra, rb = A and A:FindFirstChild("HumanoidRootPart"), B and B:FindFirstChild("HumanoidRootPart")
		if ra and rb then
			sound("Whip", ra, 1)
			local line = Instance.new("Part")
			line.Name = "SOPYarnLine"
			line.Anchored = true line.CanCollide = false line.CanQuery = false line.CanTouch = false line.CastShadow = false
			line.Material = Enum.Material.Fabric line.Color = Color3.fromRGB(255, 130, 180) line.Shape = Enum.PartType.Cylinder
			line.Parent = PFX.folder()
			task.spawn(function()
				local t0 = os.clock()
				while line.Parent and ra.Parent and rb.Parent and os.clock() - t0 < dur and (A:GetAttribute("SOPYarnUntil") or 0) > 0 do
					local p0, p1 = ra.Position, rb.Position
					local L = (p1 - p0).Magnitude
					line.Size = Vector3.new(math.max(L, 0.1), 0.22, 0.22)
					line.CFrame = CFrame.lookAt((p0 + p1) / 2, p1) * CFrame.Angles(0, math.pi / 2, 0)
					RunService.RenderStepped:Wait()
				end
				line:Destroy()
			end)
		end
		if A == player.Character or B == player.Character then flashNote("TANGLED! tied to someone with yarn (5 s)") end
	elseif kind == "yarnSnap" then
		local A = a[1]
		local r = A and A:FindFirstChild("HumanoidRootPart")
		if r then burst(r.Position, Color3.fromRGB(255, 140, 190), 8, 6, 0.3) end
	elseif kind == "yarnTangle" then
		local victim = a[1]
		local r = victim and victim:FindFirstChild("HumanoidRootPart")
		if r then burst(r.Position, Color3.fromRGB(255, 140, 190), 12, 6, 0.35) end
		if victim == player.Character then flashNote("tangled in yarn: slowed") end
	elseif kind == "hogOn" then -- v161 Hedgehog
		local m = a[1]
		if m and m.Parent then sound("Squeak", m:GetPivot().Position, 0.8) burst(m:GetPivot().Position + Vector3.new(0, 1, 0), Color3.fromRGB(150, 96, 58), 10, 6, 0.3) end
	elseif kind == "hogKick" then
		local m, pos = a[1], a[2]
		if typeof(pos) == "Vector3" then sound("Punch", pos, 1) burst(pos + Vector3.new(0, 1, 0), Color3.fromRGB(200, 160, 110), 10, 10, 0.3) end
	elseif kind == "prick" then
		local m, victim, pos = a[1], a[2], a[3]
		if typeof(pos) == "Vector3" then sound("Punch", pos, 1.2) burst(pos, Color3.fromRGB(120, 70, 40), 14, 14, 0.3) end
		if victim == player.Character then flashNote("OUCH! pricked by the hedgehog") end
	elseif kind == "popcornOn" then -- v161 Popcorn
		local char, dur = a[1], a[2] or 8
		local r = char and char:FindFirstChild("HumanoidRootPart")
		if r then sound("Drink", r, 1) burst(r.Position + Vector3.new(0, 2, 0), Color3.fromRGB(255, 245, 210), 12, 6, 0.3) end
		if char == player.Character then flashNote("POPPIN'! every landing goes POP (8 s): jump!") end
	elseif kind == "popcornPop" then
		local char, pos, R = a[1], a[2], a[3] or 7
		if typeof(pos) == "Vector3" then
			sound("BubblePop", pos, 1.3)
			ringFx(pos - Vector3.new(0, 0.8, 0), Color3.fromRGB(255, 225, 120), 1, R, 0.3)
			burst(pos, Color3.fromRGB(255, 248, 225), 22, 18, 0.45)
			burst(pos, Color3.fromRGB(255, 214, 90), 10, 14, 0.35)
		end
	elseif kind == "popcornOff" then
		-- (nothing to tidy: the pops are one-shot)
	elseif kind == "xyloMusic" then -- v161 Xylophone: musical chairs
		local char, pos, dur, n = a[1], a[2], a[3] or 3, a[4] or 0
		local r = char and char:FindFirstChild("HumanoidRootPart")
		if r then
			local cols = { Color3.fromRGB(240, 70, 70), Color3.fromRGB(255, 150, 50), Color3.fromRGB(255, 220, 60), Color3.fromRGB(90, 210, 90), Color3.fromRGB(70, 170, 255), Color3.fromRGB(150, 110, 255) }
			task.spawn(function()
				local t0 = os.clock()
				local k = 0
				while r.Parent and os.clock() - t0 < dur do
					k += 1
					sound("Squeak", r, 0.7 + (k % 6) * 0.12)
					burst(r.Position + Vector3.new(math.random() * 4 - 2, 3, math.random() * 4 - 2), cols[(k % #cols) + 1], 4, 5, 0.4)
					task.wait(0.25)
				end
			end)
		end
		if char == player.Character then flashNote(n > 0 and "MUSICAL CHAIRS! when the music stops..." or "nobody close enough to play musical chairs") end
	elseif kind == "xyloListen" then
		local victim, dur = a[1], a[2] or 3
		local head = victim and victim:FindFirstChild("Head")
		if head then
			local g = Instance.new("BillboardGui") g.Size = UDim2.fromOffset(70, 40) g.StudsOffset = Vector3.new(0, 2.6, 0) g.AlwaysOnTop = true g.MaxDistance = 120
			local tl = Instance.new("TextLabel") tl.Size = UDim2.fromScale(1, 1) tl.BackgroundTransparency = 1 tl.Text = "♪ ♫"
			tl.TextColor3 = Color3.fromRGB(120, 200, 255) tl.TextStrokeTransparency = 0.2 tl.TextScaled = true tl.Font = Enum.Font.GothamBlack tl.Parent = g
			g.Adornee = head g.Parent = head
			Debris:AddItem(g, dur)
		end
		if victim == player.Character then flashNote("MUSICAL CHAIRS! when the music stops, get on a glowing spot!") end
	elseif kind == "xyloStop" then
		local char, spots, dur = a[1], a[2], a[3] or 1.6
		if type(spots) == "table" then
			local cols = { Color3.fromRGB(240, 70, 70), Color3.fromRGB(255, 220, 60), Color3.fromRGB(90, 210, 90), Color3.fromRGB(70, 170, 255), Color3.fromRGB(150, 110, 255) }
			for k, sp in ipairs(spots) do
				if typeof(sp) == "Vector3" then
					local d = Instance.new("Part")
					d.Shape = Enum.PartType.Cylinder d.Size = Vector3.new(0.25, 5, 5)
					d.Anchored = true d.CanCollide = false d.CanQuery = false d.CanTouch = false d.CastShadow = false
					d.Material = Enum.Material.Neon d.Color = cols[(k - 1) % #cols + 1] d.Transparency = 0.25
					d.CFrame = CFrame.new(sp + Vector3.new(0, 0.15, 0)) * CFrame.Angles(0, 0, math.pi / 2)
					d.Parent = PFX.folder()
					local bb = Instance.new("BillboardGui") bb.Size = UDim2.fromOffset(50, 50) bb.StudsOffset = Vector3.new(0, 2, 0) bb.AlwaysOnTop = true bb.MaxDistance = 150
					local tl = Instance.new("TextLabel") tl.Size = UDim2.fromScale(1, 1) tl.BackgroundTransparency = 1 tl.Text = "♪"
					tl.TextColor3 = d.Color tl.TextStrokeTransparency = 0 tl.TextScaled = true tl.Font = Enum.Font.GothamBlack tl.Parent = bb
					bb.Adornee = d bb.Parent = d
					Debris:AddItem(d, dur + 0.3)
				end
			end
		end
		if char and char:FindFirstChild("HumanoidRootPart") then sound("Pow", char.HumanoidRootPart, 1) end
		flashNote("THE MUSIC STOPPED! get on a glowing spot!")
	elseif kind == "xyloSafe" then
		local victim, pos = a[1], a[2]
		if typeof(pos) == "Vector3" then burst(pos, Color3.fromRGB(120, 255, 140), 10, 6, 0.3) end
		if victim == player.Character then flashNote("SAFE! you got a spot") end
	elseif kind == "xyloOut" then
		local victim, pos = a[1], a[2]
		if typeof(pos) == "Vector3" then sound("Boom", pos, 1) burst(pos, Color3.fromRGB(150, 110, 255), 18, 16, 0.45) end
		if victim == player.Character then flashNote("NO SPOT! you're OUT") end
	elseif kind == "mowerOn" then -- v161 Lawnmower: grass spray as it goes
		local m, dur = a[1], a[2] or 10
		if m and m.Parent then
			sound("Whoosh", m:GetPivot().Position, 0.9)
			task.spawn(function()
				local t0 = os.clock()
				while m.Parent and os.clock() - t0 < dur + 0.3 do
					local cf = m:GetPivot()
					burst(cf.Position + Vector3.new(0, 0.4, 0) + cf.RightVector * 1.2, Color3.fromRGB(90, 200, 80), 3, 6, 0.25)
					task.wait(0.1)
				end
			end)
		end
	elseif kind == "mowed" then
		local m, victim, pos = a[1], a[2], a[3]
		if typeof(pos) == "Vector3" then sound("Whoosh", pos, 1.2) burst(pos, Color3.fromRGB(90, 200, 80), 24, 18, 0.4) end
		if victim == player.Character then flashNote("MOWED!") end
	elseif kind == "volcanoOn" then -- v161 Volcano: rumble
		local m, dur = a[1], a[2] or 1.5
		if m and m.Parent then
			local cf0 = m:GetPivot()
			sound("Thunder", cf0.Position, 0.7)
			task.spawn(function()
				local t0 = os.clock()
				while m.Parent and os.clock() - t0 < dur do
					m:PivotTo(cf0 * CFrame.new((math.random() - 0.5) * 0.25, 0, (math.random() - 0.5) * 0.25))
					burst(cf0.Position + Vector3.new(0, 2.2, 0), Color3.fromRGB(120, 110, 110), 2, 3, 0.5)
					task.wait(0.05)
				end
				if m.Parent then m:PivotTo(cf0) end
			end)
		end
	elseif kind == "erupt" then
		local m, pos, dur, r0, r1 = a[1], a[2], a[3] or 6, a[4] or 3, a[5] or 13
		if typeof(pos) == "Vector3" then
			sound("Boom", pos, 1.2) sound("Fire", pos, 1)
			burst(pos + Vector3.new(0, 2.5, 0), Color3.fromRGB(255, 120, 30), 30, 30, 0.6)
			burst(pos + Vector3.new(0, 2.5, 0), Color3.fromRGB(255, 220, 80), 16, 24, 0.5)
			local pool = Instance.new("Part")
			pool.Name = "SOPLavaPool" pool.Shape = Enum.PartType.Cylinder
			pool.Anchored = true pool.CanCollide = false pool.CanQuery = false pool.CanTouch = false pool.CastShadow = false
			pool.Material = Enum.Material.Neon pool.Color = Color3.fromRGB(255, 110, 30) pool.Transparency = 0.15
			pool.Parent = PFX.folder()
			local pl = Instance.new("PointLight") pl.Color = Color3.fromRGB(255, 140, 60) pl.Brightness = 3 pl.Range = 16 pl.Parent = pool
			task.spawn(function()
				local t0 = os.clock()
				while pool.Parent and os.clock() - t0 < dur + 0.4 do
					local k = math.clamp((os.clock() - t0) / dur, 0, 1)
					local R = r0 + (r1 - r0) * k
					pool.Size = Vector3.new(0.2, R * 2, R * 2)
					pool.CFrame = CFrame.new(pos + Vector3.new(0, 0.12, 0)) * CFrame.Angles(0, 0, math.pi / 2)
					pool.Color = Color3.fromRGB(255, 100 + math.floor(math.sin(os.clock() * 6) * 20), 30)
					if math.random() < 0.3 then burst(pos + Vector3.new((math.random() - 0.5) * R * 1.6, 0.4, (math.random() - 0.5) * R * 1.6), Color3.fromRGB(255, 160, 60), 2, 4, 0.3) end
					RunService.RenderStepped:Wait()
				end
				pool:Destroy()
			end)
		end
	elseif kind == "hotFeet" then
		local victim, pos = a[1], a[2]
		if typeof(pos) == "Vector3" then sound("Fire", pos, 0.8) burst(pos - Vector3.new(0, 2.5, 0), Color3.fromRGB(255, 120, 30), 12, 10, 0.35) end
		if victim == player.Character then flashNote("HOT FEET! get out of the lava!") end
	elseif kind == "siestaOn" then -- v163 Sombrero: wear the big hat
		local char, dur, n = a[1], a[2] or 8, a[3] or 0
		local head = char and char:FindFirstChild("Head")
		if head then
			sound("PowerUp", head, 0.9)
			burst(head.Position + Vector3.new(0, 1, 0), Color3.fromRGB(255, 210, 80), 14, 8, 0.35)
			local tpl = ItemSystem:FindFirstChild("Assets") and ItemSystem.Assets:FindFirstChild("Sombrero")
			if tpl then
				local hat = tpl:Clone()
				local parts = {}
				for _, q in ipairs(hat:GetDescendants()) do if q:IsA("BasePart") then table.insert(parts, q) end end
				if hat:IsA("BasePart") then table.insert(parts, hat) end
				pcall(function() hat:ScaleTo(2.8) end)
				for _, q in ipairs(parts) do q.Anchored = false q.CanCollide = false q.CanQuery = false q.CanTouch = false q.Massless = true end
				local lk = head.CFrame.LookVector
				local top = head.Position + Vector3.new(0, head.Size.Y * 0.32, 0)
				hat:PivotTo(CFrame.lookAt(top, top + Vector3.new(lk.X, 0, lk.Z + 1e-3)))
				for _, q in ipairs(parts) do local w = Instance.new("WeldConstraint") w.Part0 = head w.Part1 = q w.Parent = q end
				hat.Name = "SOPSombrero"
				hat.Parent = char
				Debris:AddItem(hat, dur)
			end
		end
		if char == player.Character then flashNote(n > 0 and "SIESTA! shook it off, nothing sticks to you (8 s)" or "SIESTA! nothing can slow or stun you (8 s)") end
	elseif kind == "siestaOff" then
		local char = a[1]
		if char then for _, c in ipairs(char:GetChildren()) do if c.Name == "SOPSombrero" then c:Destroy() end end end
	elseif kind == "shadeBlock" then
		local char, pos = a[1], a[2]
		if typeof(pos) == "Vector3" then sound("ShieldBlock", pos, 0.6) burst(pos + Vector3.new(0, 2, 0), Color3.fromRGB(255, 220, 110), 8, 6, 0.3) end
		if char == player.Character then flashNote("too chill for that") end
	elseif kind == "scarecrowOn" then -- v163 Scarecrow
		local m = a[1]
		if m and m.Parent then sound("Flap", m:GetPivot().Position, 1) burst(m:GetPivot().Position + Vector3.new(0, 3, 0), Color3.fromRGB(30, 30, 35), 8, 8, 0.35) end
	elseif kind == "boo" then
		local m, victim, pos = a[1], a[2], a[3]
		if typeof(pos) == "Vector3" then sound("Flap", pos, 1.2) sound("Pow", pos, 0.8) burst(pos + Vector3.new(0, 1.5, 0), Color3.fromRGB(30, 30, 35), 14, 14, 0.4) end
		local head = victim and victim:FindFirstChild("Head")
		if head then
			local g = Instance.new("BillboardGui") g.Size = UDim2.fromOffset(110, 44) g.StudsOffset = Vector3.new(0, 2.6, 0) g.AlwaysOnTop = true g.MaxDistance = 140
			local tl = Instance.new("TextLabel") tl.Size = UDim2.fromScale(1, 1) tl.BackgroundTransparency = 1 tl.Text = "BOO!"
			tl.TextColor3 = Color3.fromRGB(255, 160, 40) tl.TextStrokeTransparency = 0 tl.TextScaled = true tl.Font = Enum.Font.GothamBlack tl.Parent = g
			g.Adornee = head g.Parent = head
			Debris:AddItem(g, 1.2)
		end
		if victim == player.Character then flashNote("BOO! never turn your back on the scarecrow") shake(0.8, 0.25) end
	elseif kind == "hydrantOn" then -- v163 Fire Hydrant: three water jets
		local m, pos, dirs, dur, len = a[1], a[2], a[3], a[4] or 6.4, a[5] or 16
		if m and m.Parent and typeof(pos) == "Vector3" and type(dirs) == "table" then
			sound("Splat", pos, 1)
			for _, d in ipairs(dirs) do
				if typeof(d) == "Vector3" then
					local o = pos + Vector3.new(0, 1.2, 0) + d * 1.2
					local jet = Instance.new("Part")
					jet.Anchored = true jet.CanCollide = false jet.CanQuery = false jet.CanTouch = false jet.CastShadow = false
					jet.Material = Enum.Material.Glass jet.Color = Color3.fromRGB(140, 200, 255) jet.Transparency = 0.45
					jet.Size = Vector3.new(1.6, 1.0, len) jet.CFrame = CFrame.lookAt(o + d * (len / 2), o + d * len)
					jet.Parent = PFX.folder()
					Debris:AddItem(jet, dur)
					task.spawn(function()
						local t0 = os.clock()
						while jet.Parent and os.clock() - t0 < dur do
							burst(o + d * (len * (0.7 + math.random() * 0.3)), Color3.fromRGB(190, 225, 255), 2, 6, 0.3)
							jet.Transparency = 0.4 + math.sin(os.clock() * 20) * 0.08
							task.wait(0.08)
						end
					end)
				end
			end
		end
	elseif kind == "hosed" then
		local victim, pos = a[1], a[2]
		if typeof(pos) == "Vector3" then sound("Splat", pos, 1.1) burst(pos, Color3.fromRGB(160, 210, 255), 14, 10, 0.35) end
		if victim == player.Character then flashNote("HOSED!") end
	elseif kind == "harmonica" then -- v163 Harmonica: the blues
		local char, pos, R = a[1], a[2], a[3] or 14
		if typeof(pos) == "Vector3" then
			sound("Squeak", pos, 0.6)
			task.delay(0.25, function() sound("Squeak", pos, 0.5) end)
			ringFx(pos, Color3.fromRGB(90, 140, 230), 1, R, 0.6)
		end
	elseif kind == "blues" then
		local victim, dur = a[1], a[2] or 6
		local head = victim and victim:FindFirstChild("Head")
		if head then
			local g = Instance.new("BillboardGui") g.Size = UDim2.fromOffset(110, 36) g.StudsOffset = Vector3.new(0, 2.6, 0) g.AlwaysOnTop = true g.MaxDistance = 120
			local tl = Instance.new("TextLabel") tl.Size = UDim2.fromScale(1, 1) tl.BackgroundTransparency = 1 tl.Text = "the blues..."
			tl.TextColor3 = Color3.fromRGB(110, 160, 255) tl.TextStrokeTransparency = 0.2 tl.TextScaled = true tl.Font = Enum.Font.GothamBlack tl.Parent = g
			g.Adornee = head g.Parent = head
			Debris:AddItem(g, dur)
			local hl = Instance.new("Highlight") hl.FillColor = Color3.fromRGB(70, 110, 220) hl.FillTransparency = 0.6 hl.OutlineTransparency = 1 hl.Adornee = victim hl.Parent = victim
			Debris:AddItem(hl, dur)
		end
		if victim == player.Character then flashNote("THE BLUES: your hits only knock half as far (6 s)") end
	elseif kind == "rodeoOn" then -- v163 Rocking Horse: saddle up
		local char, dur = a[1], a[2] or 7
		local r = char and char:FindFirstChild("HumanoidRootPart")
		if r then
			sound("Whoosh", r, 1)
			local tpl = ItemSystem:FindFirstChild("Assets") and ItemSystem.Assets:FindFirstChild("RockingHorse")
			if tpl then
				local h = tpl:Clone()
				local parts = {}
				for _, q in ipairs(h:GetDescendants()) do if q:IsA("BasePart") then table.insert(parts, q) end end
				if h:IsA("BasePart") then table.insert(parts, h) end
				pcall(function() h:ScaleTo(3.4) end)
				for _, q in ipairs(parts) do q.Anchored = false q.CanCollide = false q.CanQuery = false q.CanTouch = false q.Massless = true end
				local lk = r.CFrame.LookVector
				local feet = r.Position - Vector3.new(0, 2.9, 0)
				h:PivotTo(CFrame.lookAt(feet, feet + Vector3.new(lk.X, 0, lk.Z + 1e-3)))
				for _, q in ipairs(parts) do local w = Instance.new("WeldConstraint") w.Part0 = r w.Part1 = q w.Parent = q end
				h.Name = "SOPHorse"
				h.Parent = char
				Debris:AddItem(h, dur)
			end
		end
		if char == player.Character then flashNote("YEEHAW! the horse kicks anyone behind you (7 s)") end
	elseif kind == "rodeoOff" then
		local char = a[1]
		if char then for _, c in ipairs(char:GetChildren()) do if c.Name == "SOPHorse" then c:Destroy() end end end
	elseif kind == "buck" then
		local char, pos = a[1], a[2]
		if typeof(pos) == "Vector3" then sound("Punch", pos, 0.9) burst(pos - Vector3.new(0, 2, 0), Color3.fromRGB(200, 160, 110), 10, 10, 0.3) end
	elseif kind == "cauldronOn" then -- v164 Cauldron: bubbling
		local m, dur = a[1], a[2] or 2
		if m and m.Parent then
			sound("Bubbles", m:GetPivot().Position, 1)
			task.spawn(function()
				local t0 = os.clock()
				while m.Parent and os.clock() - t0 < dur do
					burst(m:GetPivot().Position + Vector3.new(0, 2.2, 0), Color3.fromRGB(120, 230, 90), 3, 4, 0.4)
					task.wait(0.1)
				end
			end)
		end
	elseif kind == "cauldronPoof" then
		local m, pos, R = a[1], a[2], a[3] or 14
		if typeof(pos) == "Vector3" then sound("Boom", pos, 0.8) ringFx(pos, Color3.fromRGB(120, 230, 90), 1, R, 0.5) burst(pos + Vector3.new(0, 2, 0), Color3.fromRGB(150, 90, 200), 30, 18, 0.6) end
	elseif kind == "frog" then
		local victim, dur = a[1], a[2] or 4
		local head = victim and victim:FindFirstChild("Head")
		if head then
			sound("Squeak", head, 0.5)
			local hl = Instance.new("Highlight") hl.FillColor = Color3.fromRGB(90, 200, 70) hl.FillTransparency = 0.25 hl.OutlineColor = Color3.fromRGB(30, 90, 30) hl.Adornee = victim hl.Parent = victim
			Debris:AddItem(hl, dur)
			local g = Instance.new("BillboardGui") g.Size = UDim2.fromOffset(110, 36) g.StudsOffset = Vector3.new(0, 2.6, 0) g.AlwaysOnTop = true g.MaxDistance = 120
			local tl = Instance.new("TextLabel") tl.Size = UDim2.fromScale(1, 1) tl.BackgroundTransparency = 1 tl.Text = "RIBBIT"
			tl.TextColor3 = Color3.fromRGB(120, 230, 90) tl.TextStrokeTransparency = 0.2 tl.TextScaled = true tl.Font = Enum.Font.GothamBlack tl.Parent = g
			g.Adornee = head g.Parent = head
			Debris:AddItem(g, dur)
		end
		if victim == player.Character then flashNote("YOU'RE A FROG! no items, and you can't stop hopping (4 s)") end
	elseif kind == "frogHop" then
		local victim, pos = a[1], a[2]
		if typeof(pos) == "Vector3" then sound("Squeak", pos, 0.4) burst(pos - Vector3.new(0, 2.5, 0), Color3.fromRGB(120, 230, 90), 5, 5, 0.3) end
	elseif kind == "unfrog" then
		local victim = a[1]
		local r = victim and victim:FindFirstChild("HumanoidRootPart")
		if r then burst(r.Position, Color3.fromRGB(150, 90, 200), 12, 8, 0.35) end
	elseif kind == "floatieOn" then -- v164 Flamingo Float: wear the ring
		local char, dur = a[1], a[2] or 8
		local r = char and char:FindFirstChild("HumanoidRootPart")
		if r then
			sound("Boing", r, 0.9)
			local tpl = ItemSystem:FindFirstChild("Assets") and ItemSystem.Assets:FindFirstChild("FlamingoFloat")
			if tpl then
				local fl = tpl:Clone()
				local parts = {}
				for _, q in ipairs(fl:GetDescendants()) do if q:IsA("BasePart") then table.insert(parts, q) end end
				if fl:IsA("BasePart") then table.insert(parts, fl) end
				pcall(function() fl:ScaleTo(3.2) end)
				for _, q in ipairs(parts) do q.Anchored = false q.CanCollide = false q.CanQuery = false q.CanTouch = false q.Massless = true end
				local lk = r.CFrame.LookVector
				local waist = r.Position - Vector3.new(0, 0.6, 0)
				fl:PivotTo(CFrame.lookAt(waist, waist + Vector3.new(lk.X, 0, lk.Z + 1e-3)))
				for _, q in ipairs(parts) do local w = Instance.new("WeldConstraint") w.Part0 = r w.Part1 = q w.Parent = q end
				fl.Name = "SOPFloatie"
				fl.Parent = char
				Debris:AddItem(fl, dur)
			end
		end
		if char == player.Character then flashNote("POOL FLOATIE! hits just bounce you up (8 s)") end
	elseif kind == "floatieBob" then
		local model, pos = a[1], a[2]
		if typeof(pos) == "Vector3" then sound("Boing", pos, 1.2) burst(pos, Color3.fromRGB(255, 150, 190), 10, 8, 0.3) end
	elseif kind == "volleyBoing" then -- v164 Beach Ball
		local model, pos = a[1], a[2]
		if typeof(pos) == "Vector3" then sound("Boing", pos, 1.1) burst(pos, Color3.fromRGB(255, 220, 80), 10, 10, 0.3) end
	elseif kind == "volleySpike" then
		local model, pos = a[1], a[2]
		if typeof(pos) == "Vector3" then
			sound("Pow", pos, 1.2) sound("Boing", pos, 1)
			ringFx(pos, Color3.fromRGB(255, 90, 90), 0.5, 7, 0.3)
			burst(pos, Color3.fromRGB(255, 230, 120), 22, 22, 0.45)
		end
		if model == player.Character then flashNote("SPIKED!") shake(0.7, 0.2) end
	elseif kind == "shredOn" then -- v164 Snowboard: the board under your feet
		local char, dur = a[1], a[2] or 7
		local r = char and char:FindFirstChild("HumanoidRootPart")
		if r then
			sound("Whoosh", r, 1)
			local tpl = ItemSystem:FindFirstChild("Assets") and ItemSystem.Assets:FindFirstChild("Snowboard")
			if tpl then
				local sb = tpl:Clone()
				local parts = {}
				for _, q in ipairs(sb:GetDescendants()) do if q:IsA("BasePart") then table.insert(parts, q) end end
				if sb:IsA("BasePart") then table.insert(parts, sb) end
				pcall(function() sb:ScaleTo(4.2) end)
				for _, q in ipairs(parts) do q.Anchored = false q.CanCollide = false q.CanQuery = false q.CanTouch = false q.Massless = true end
				local lk = r.CFrame.LookVector
				local feet = r.Position - Vector3.new(0, 2.85, 0)
				sb:PivotTo(CFrame.lookAt(feet, feet + Vector3.new(lk.X, 0, lk.Z + 1e-3)))
				for _, q in ipairs(parts) do local w = Instance.new("WeldConstraint") w.Part0 = r w.Part1 = q w.Parent = q end
				sb.Name = "SOPSnowboard"
				sb.Parent = char
				Debris:AddItem(sb, dur)
			end
		end
		if char == player.Character then flashNote("SHRED! carve hard turns to spray snow (7 s)") end
	elseif kind == "shredOff" then
		local char = a[1]
		if char then for _, c in ipairs(char:GetChildren()) do if c.Name == "SOPSnowboard" then c:Destroy() end end end
	elseif kind == "carve" then
		local char, pos, dir = a[1], a[2], a[3]
		if typeof(pos) == "Vector3" and typeof(dir) == "Vector3" then
			sound("SnowHit", pos, 1)
			for k = 1, 3 do burst(pos - Vector3.new(0, 2.4, 0) + dir * (1 + k * 1.5), Color3.fromRGB(240, 248, 255), 8, 10, 0.4) end
		end
	elseif kind == "treasureX" then -- v164 Treasure Map: X marks the spot
		local char, spot, dur = a[1], a[2], a[3] or 10
		if typeof(spot) == "Vector3" then
			local fold = Instance.new("Model") fold.Name = "SOPTreasureX"
			for _, ang in ipairs({ math.pi / 4, -math.pi / 4 }) do
				local bar = Instance.new("Part")
				bar.Anchored = true bar.CanCollide = false bar.CanQuery = false bar.CanTouch = false bar.CastShadow = false
				bar.Material = Enum.Material.Neon bar.Color = Color3.fromRGB(230, 40, 40)
				bar.Size = Vector3.new(0.7, 0.15, 5) bar.CFrame = CFrame.new(spot + Vector3.new(0, 0.1, 0)) * CFrame.Angles(0, ang, 0)
				bar.Parent = fold
			end
			local bb = Instance.new("BillboardGui") bb.Size = UDim2.fromOffset(120, 40) bb.StudsOffset = Vector3.new(0, 3, 0) bb.AlwaysOnTop = true bb.MaxDistance = 250
			local tl = Instance.new("TextLabel") tl.Size = UDim2.fromScale(1, 1) tl.BackgroundTransparency = 1 tl.Text = "TREASURE!"
			tl.TextColor3 = Color3.fromRGB(255, 215, 60) tl.TextStrokeTransparency = 0 tl.TextScaled = true tl.Font = Enum.Font.GothamBlack tl.Parent = bb
			bb.Adornee = fold:FindFirstChildWhichIsA("BasePart") bb.Parent = fold
			fold.Parent = PFX.folder()
			Debris:AddItem(fold, dur)
			sound("Pickup", spot, 1)
		end
		flashNote("X MARKS THE SPOT! first one there gets GOLD RUSH")
	elseif kind == "treasureClaim" then
		local model, spot = a[1], a[2]
		for _, c in ipairs(PFX.folder():GetChildren()) do if c.Name == "SOPTreasureX" then c:Destroy() end end
		if typeof(spot) == "Vector3" then sound("PowerUp", spot, 1.2) burst(spot + Vector3.new(0, 1, 0), Color3.fromRGB(255, 215, 60), 30, 16, 0.5) end
		if model == player.Character then flashNote("GOLD RUSH! your next 3 hits knock 1.6x") end
		local head = model and model:FindFirstChild("Head")
		if head then
			local g = Instance.new("BillboardGui") g.Size = UDim2.fromOffset(110, 36) g.StudsOffset = Vector3.new(0, 2.6, 0) g.AlwaysOnTop = true g.MaxDistance = 140
			local tl = Instance.new("TextLabel") tl.Size = UDim2.fromScale(1, 1) tl.BackgroundTransparency = 1 tl.Text = "GOLD RUSH"
			tl.TextColor3 = Color3.fromRGB(255, 215, 60) tl.TextStrokeTransparency = 0.1 tl.TextScaled = true tl.Font = Enum.Font.GothamBlack tl.Parent = g
			g.Adornee = head g.Parent = head
			Debris:AddItem(g, 10)
		end
	elseif kind == "treasureGone" then
		for _, c in ipairs(PFX.folder():GetChildren()) do if c.Name == "SOPTreasureX" then c:Destroy() end end
	elseif kind == "goldHit" then
		local model, pos, n = a[1], a[2], a[3] or 0
		if typeof(pos) == "Vector3" then sound("Pickup", pos, 1.3) burst(pos, Color3.fromRGB(255, 215, 60), 16, 14, 0.4) end
		if n <= 0 and model then local head = model:FindFirstChild("Head") if head then for _, g in ipairs(head:GetChildren()) do if g:IsA("BillboardGui") and g:FindFirstChildOfClass("TextLabel") and g:FindFirstChildOfClass("TextLabel").Text == "GOLD RUSH" then g:Destroy() end end end end
	elseif kind == "mouseOn" then -- v165 Wind-up Mouse: tick-tick-tick, then it zips off
		local m, dur = a[1], a[2] or 8
		if m and m.Parent then
			sound("Fuse", m:GetPivot().Position, 0.6)
			task.spawn(function()
				local t0 = os.clock()
				while m.Parent and os.clock() - t0 < dur do
					local pv = m:GetPivot()
					burst(pv.Position + Vector3.new(0, 0.3, 0) - pv.LookVector * 0.8, Color3.fromRGB(210, 210, 220), 2, 3, 0.25)
					task.wait(0.12)
				end
			end)
		end
	elseif kind == "mouseFlip" then
		local m, victim, pos = a[1], a[2], a[3]
		if typeof(pos) == "Vector3" then
			sound("Squeak", pos, 1.3)
			burst(pos - Vector3.new(0, 2.4, 0), Color3.fromRGB(200, 200, 215), 14, 12, 0.35)
		end
		local head = victim and victim:FindFirstChild("Head")
		if head then
			local g = Instance.new("BillboardGui") g.Size = UDim2.fromOffset(90, 34) g.StudsOffset = Vector3.new(0, 2.6, 0) g.AlwaysOnTop = true g.MaxDistance = 120
			local tl = Instance.new("TextLabel") tl.Size = UDim2.fromScale(1, 1) tl.BackgroundTransparency = 1 tl.Text = "EEK!"
			tl.TextColor3 = Color3.fromRGB(255, 255, 255) tl.TextStrokeTransparency = 0 tl.TextScaled = true tl.Font = Enum.Font.GothamBlack tl.Parent = g
			g.Adornee = head g.Parent = head
			Debris:AddItem(g, 1.2)
		end
		if victim == player.Character then flashNote("EEK! a MOUSE!") end
	elseif kind == "tikiRing" then -- v165 Tiki Torch: a ring of fire closes in
		local m, c, r0, r1, T = a[1], a[2], a[3] or 7, a[4] or 1.5, a[5] or 4
		if typeof(c) == "Vector3" then
			sound("Fire", c, 1)
			local fold = Instance.new("Model") fold.Name = "SOPTikiRing"
			local N = 18
			local flames = {}
			for k = 1, N do
				local f = Instance.new("Part")
				f.Anchored = true f.CanCollide = false f.CanQuery = false f.CanTouch = false f.CastShadow = false
				f.Material = Enum.Material.Neon f.Color = (k % 2 == 0) and Color3.fromRGB(255, 120, 30) or Color3.fromRGB(255, 200, 50)
				f.Shape = Enum.PartType.Ball f.Size = Vector3.new(1.3, 1.3, 1.3)
				f.Parent = fold
				flames[k] = f
			end
			fold.Parent = PFX.folder()
			Debris:AddItem(fold, T + 0.6)
			task.spawn(function()
				local t0 = os.clock()
				while fold.Parent do
					local el = os.clock() - t0
					local k = math.clamp(el / T, 0, 1)
					local R = r0 + (r1 - r0) * k
					for i, f in ipairs(flames) do
						local ang = (i / N) * math.pi * 2 + el * 0.8
						local h = 0.9 + math.abs(math.sin(el * 9 + i)) * 1.1
						f.Size = Vector3.new(1.1, h, 1.1)
						f.CFrame = CFrame.new(c + Vector3.new(math.cos(ang) * R, h * 0.5 + 0.1, math.sin(ang) * R))
					end
					if math.random() < 0.5 then
						local ang = math.random() * math.pi * 2
						burst(c + Vector3.new(math.cos(ang) * R, 1.2, math.sin(ang) * R), Color3.fromRGB(255, 150, 40), 2, 4, 0.3)
					end
					if k >= 1 then break end
					task.wait(0.05)
				end
			end)
		end
	elseif kind == "tikiBurn" then
		local victim, pos = a[1], a[2]
		if typeof(pos) == "Vector3" then sound("Fire", pos, 1.3) burst(pos, Color3.fromRGB(255, 120, 30), 10, 9, 0.35) end
		if victim == player.Character then flashNote("HOT! the flames bounce you back in") end
	elseif kind == "tikiBlast" then
		local m, c = a[1], a[2]
		if typeof(c) == "Vector3" then
			for _, x in ipairs(PFX.folder():GetChildren()) do if x.Name == "SOPTikiRing" then x:Destroy() end end
			sound("Boom", c, 1) sound("Fire", c, 0.8)
			ringFx(c + Vector3.new(0, 0.3, 0), Color3.fromRGB(255, 140, 30), 1, 9, 0.45)
			for k = 0, 4 do burst(c + Vector3.new(0, k * 2, 0), k < 2 and Color3.fromRGB(255, 200, 60) or Color3.fromRGB(255, 90, 20), 14, 14, 0.6) end
		end
	elseif kind == "totemOn" then -- v165 Totem Pole: the spirits stir
		local m = a[1]
		if m and m.Parent then sound("Drum", m:GetPivot().Position, 1) burst(m:GetPivot().Position + Vector3.new(0, 3, 0), Color3.fromRGB(255, 220, 120), 16, 8, 0.4) end
	elseif kind == "totemFrog" then
		local m, victim = a[1], a[2]
		local vr = victim and victim:FindFirstChild("HumanoidRootPart")
		if m and m.Parent then
			local mouth = m:GetPivot().Position + Vector3.new(0, 1.2, 0)
			sound("Whip", mouth, 1)
			if vr then
				local tg = Instance.new("Part")
				tg.Anchored = true tg.CanCollide = false tg.CanQuery = false tg.CanTouch = false tg.CastShadow = false
				tg.Material = Enum.Material.SmoothPlastic tg.Color = Color3.fromRGB(240, 110, 140)
				tg.Parent = PFX.folder()
				Debris:AddItem(tg, 0.6)
				task.spawn(function()
					local t0 = os.clock()
					while tg.Parent and vr.Parent and os.clock() - t0 < 0.55 do
						local p1 = vr.Position
						local d = (p1 - mouth).Magnitude
						tg.Size = Vector3.new(0.35, 0.2, math.max(0.2, d))
						tg.CFrame = CFrame.lookAt((mouth + p1) / 2, p1)
						task.wait()
					end
				end)
				if victim == player.Character then flashNote("FROG SPIRIT! the tongue reels you in") end
			else
				burst(mouth, Color3.fromRGB(120, 220, 90), 8, 6, 0.3)
			end
		end
	elseif kind == "totemBear" then
		local m, pos, R = a[1], a[2], a[3] or 10
		if typeof(pos) == "Vector3" then
			sound("Boom", pos, 0.9) sound("Thunder", pos, 0.5)
			ringFx(pos + Vector3.new(0, 0.4, 0), Color3.fromRGB(160, 100, 50), 1, R, 0.4)
			burst(pos + Vector3.new(0, 2.2, 0), Color3.fromRGB(190, 130, 70), 24, 18, 0.5)
			local me = player.Character and player.Character:FindFirstChild("HumanoidRootPart")
			if me and (me.Position - pos).Magnitude < R + 6 then shake(0.8, 0.3) end
		end
	elseif kind == "totemEagle" then
		local m, victim = a[1], a[2]
		local vr = victim and victim:FindFirstChild("HumanoidRootPart")
		if m and m.Parent then sound("Flap", m:GetPivot().Position, 1.2) end
		if vr then
			sound("Flap", vr, 1)
			burst(vr.Position + Vector3.new(0, 2, 0), Color3.fromRGB(245, 240, 230), 18, 14, 0.4)
			burst(vr.Position + Vector3.new(0, 3, 0), Color3.fromRGB(120, 80, 50), 10, 12, 0.35)
			if victim == player.Character then flashNote("EAGLE SPIRIT! snatched into the sky") end
		end
	elseif kind == "rhythmOn" then -- v165 Maracas: the beat plays
		local char, dur, beatT = a[1], a[2] or 8, a[3] or 0.6
		local r = char and char:FindFirstChild("HumanoidRootPart")
		if r then
			local mine = char == player.Character
			if mine then flashNote("FEEL THE RHYTHM! hit ON the beat for 1.8x (8 s)") end
			task.spawn(function()
				local t0 = os.clock()
				local n = 0
				while r.Parent and os.clock() - t0 < dur do
					n += 1
					sound(n % 2 == 1 and "Drum" or "Squeak", r, mine and 0.8 or 0.35)
					ringFx(r.Position - Vector3.new(0, 2.8, 0), (n % 2 == 1) and Color3.fromRGB(255, 90, 110) or Color3.fromRGB(255, 220, 80), 0.5, 3.2, 0.25)
					local nxt = t0 + n * beatT
					task.wait(math.max(0.02, nxt - os.clock()))
				end
			end)
		end
	elseif kind == "onBeat" then
		local kc, pos = a[1], a[2]
		if typeof(pos) == "Vector3" then
			sound("Pow", pos, 1.2)
			burst(pos, Color3.fromRGB(255, 220, 80), 18, 16, 0.4)
			burst(pos, Color3.fromRGB(255, 90, 110), 10, 12, 0.35)
		end
		if kc == player.Character then flashNote("ON THE BEAT! x1.8") end
	elseif kind == "flingGrab" then -- v165 Bagpipes: highland fling
		local char, victim, T = a[1], a[2], a[3] or 1.2
		local r = char and char:FindFirstChild("HumanoidRootPart")
		if r then sound("Wind", r, 1) sound("Whoosh", r, 0.8) end
		if victim then
			local hl = Instance.new("Highlight") hl.FillColor = Color3.fromRGB(40, 140, 80) hl.FillTransparency = 0.5 hl.OutlineColor = Color3.fromRGB(220, 40, 40) hl.Adornee = victim hl.Parent = victim
			Debris:AddItem(hl, T + 0.3)
			local vr = victim:FindFirstChild("HumanoidRootPart")
			if vr then
				task.spawn(function()
					local t0 = os.clock()
					while vr.Parent and os.clock() - t0 < T do
						burst(vr.Position, (math.floor((os.clock() - t0) * 10) % 2 == 0) and Color3.fromRGB(40, 140, 80) or Color3.fromRGB(220, 50, 50), 3, 4, 0.3)
						task.wait(0.06)
					end
				end)
			end
			if victim == player.Character then flashNote("HIGHLAND FLING! you're being spun round") end
		end
	elseif kind == "flingMiss" then
		local char, pos = a[1], a[2]
		if typeof(pos) == "Vector3" then sound("Wind", pos, 0.6) burst(pos, Color3.fromRGB(40, 140, 80), 8, 6, 0.3) end
	elseif kind == "flingThrow" then
		local char, victim, pos, aim = a[1], a[2], a[3], a[4]
		if typeof(pos) == "Vector3" and typeof(aim) == "Vector3" then
			sound("Whoosh", pos, 1.3)
			for k = 0, 3 do burst(pos + aim * k * 1.6, Color3.fromRGB(230, 230, 240), 6, 8, 0.35) end
		end
	elseif kind == "iglooDrop" then -- v167 Igloo: snowed in
		local m, victim, c, dur = a[1], a[2], a[3], a[4] or 2.5
		if typeof(c) == "Vector3" then
			sound("SnowHit", c, 1.2) sound("Pan", c, 0.5)
			burst(c + Vector3.new(0, 1, 0), Color3.fromRGB(235, 245, 255), 26, 14, 0.5)
			local me = player.Character and player.Character:FindFirstChild("HumanoidRootPart")
			if me and (me.Position - c).Magnitude < 14 then shake(0.4, 0.2) end
		end
		local head = victim and victim:FindFirstChild("Head")
		if head then
			local g = Instance.new("BillboardGui") g.Size = UDim2.fromOffset(130, 36) g.StudsOffset = Vector3.new(0, 4.2, 0) g.AlwaysOnTop = true g.MaxDistance = 140
			local tl = Instance.new("TextLabel") tl.Size = UDim2.fromScale(1, 1) tl.BackgroundTransparency = 1 tl.Text = "SNOWED IN!"
			tl.TextColor3 = Color3.fromRGB(170, 220, 255) tl.TextStrokeTransparency = 0 tl.TextScaled = true tl.Font = Enum.Font.GothamBlack tl.Parent = g
			g.Adornee = head g.Parent = head
			Debris:AddItem(g, dur)
		end
		if victim == player.Character then flashNote("SNOWED IN! it's about to burst...") end
	elseif kind == "iglooMiss" then
		local m, pos = a[1], a[2]
		if typeof(pos) == "Vector3" then burst(pos + Vector3.new(0, 1, 0), Color3.fromRGB(235, 245, 255), 10, 6, 0.35) end
	elseif kind == "iglooBurst" then
		local m, c, R = a[1], a[2], a[3] or 9
		if typeof(c) == "Vector3" then
			sound("Boom", c, 0.9) sound("SnowHit", c, 1)
			ringFx(c + Vector3.new(0, 0.4, 0), Color3.fromRGB(220, 240, 255), 1, R, 0.4)
			for k = 0, 2 do burst(c + Vector3.new(0, 1 + k * 1.5, 0), Color3.fromRGB(240, 248, 255), 20, 22, 0.7) end
			local me = player.Character and player.Character:FindFirstChild("HumanoidRootPart")
			if me and (me.Position - c).Magnitude < R + 6 then shake(0.7, 0.25) end
		end
	elseif kind == "shipOn" then -- v167 Toy Ship: anchors aweigh
		local m = a[1]
		if m and m.Parent then sound("Splat", m:GetPivot().Position, 0.6) end
		task.spawn(function()
			while m and m.Parent do
				local pv = m:GetPivot()
				burst(pv.Position + Vector3.new(0, 0.2, 0) - pv.LookVector * 1.2, Color3.fromRGB(120, 190, 255), 3, 4, 0.3)
				task.wait(0.1)
			end
		end)
	elseif kind == "broadside" then
		local m, pos, right, R, L = a[1], a[2], a[3], a[4], a[5]
		if typeof(pos) == "Vector3" and typeof(right) == "Vector3" then
			sound("Boom", pos, 0.7)
			for _, s in ipairs({ 1, -1 }) do
				local muzzle = pos + Vector3.new(0, 1.2, 0) + right * s * 1.4
				burst(muzzle, Color3.fromRGB(90, 90, 95), 10, 8, 0.45)
				burst(muzzle, Color3.fromRGB(255, 190, 70), 6, 12, 0.3)
				if (s == 1 and R) or (s == -1 and L) then
					for k = 1, 4 do burst(muzzle + right * s * k * 3, Color3.fromRGB(60, 60, 65), 3, 3, 0.35) end
				end
			end
		end
	elseif kind == "windsock" then -- v167 Windsock: the wind changes
		local m, pos, w, T, R = a[1], a[2], a[3], a[4] or 2.5, a[5] or 40
		if typeof(pos) == "Vector3" and typeof(w) == "Vector3" then
			sound("Wind", pos, 1)
			task.spawn(function()
				local t0 = os.clock()
				while m and m.Parent and os.clock() - t0 < T do
					for k = 1, 3 do
						local off = Vector3.new(math.random() - 0.5, 0, math.random() - 0.5) * R * 1.4
						burst(pos + off + Vector3.new(0, 1 + math.random() * 4, 0), Color3.fromRGB(235, 240, 250), 1, 3, 0.25)
					end
					task.wait(0.08)
				end
			end)
			local me = player.Character and player.Character:FindFirstChild("HumanoidRootPart")
			if me and (me.Position - pos).Magnitude < R then
				flashNote("THE WIND CHANGED! watch the windsock")
			end
		end
	elseif kind == "bonsaiGrow" then -- v167 Bonsai: it grows
		local m, pos, k = a[1], a[2], a[3] or 0
		if typeof(pos) == "Vector3" then burst(pos + Vector3.new(0, 1.5 + k * 1.5, 0), Color3.fromRGB(90, 190, 90), 4 + math.floor(k * 8), 4, 0.3) end
		if k >= 1 and typeof(pos) == "Vector3" then sound("PowerUp", pos, 0.6) end
	elseif kind == "bonsaiSnap" then
		local m, victim, pos, vpos, k = a[1], a[2], a[3], a[4], a[5] or 0
		if typeof(vpos) == "Vector3" then
			sound("Whip", vpos, 1.3) if k > 0.6 then sound("Pow", vpos, 1) end
			burst(vpos, Color3.fromRGB(90, 190, 90), 10 + math.floor(k * 20), 10 + k * 14, 0.4)
			burst(vpos, Color3.fromRGB(130, 90, 50), 6, 8, 0.3)
		end
		if victim == player.Character then flashNote(k > 0.9 and "WHIPLASH! a fully grown branch!" or "WHIPLASH!") end
	elseif kind == "pluckGrab" then -- v167 Chopsticks: plucked like a dumpling
		local char, victim, T = a[1], a[2], a[3] or 1
		local r = char and char:FindFirstChild("HumanoidRootPart")
		if r then sound("Pan", r, 0.5) sound("Whoosh", r, 0.8) end
		local head = victim and victim:FindFirstChild("Head")
		if head then
			local g = Instance.new("BillboardGui") g.Size = UDim2.fromOffset(120, 34) g.StudsOffset = Vector3.new(0, 2.6, 0) g.AlwaysOnTop = true g.MaxDistance = 120
			local tl = Instance.new("TextLabel") tl.Size = UDim2.fromScale(1, 1) tl.BackgroundTransparency = 1 tl.Text = "PLUCKED!"
			tl.TextColor3 = Color3.fromRGB(255, 90, 90) tl.TextStrokeTransparency = 0 tl.TextScaled = true tl.Font = Enum.Font.GothamBlack tl.Parent = g
			g.Adornee = head g.Parent = head
			Debris:AddItem(g, T + 0.4)
		end
		if victim == player.Character then flashNote("PLUCKED! you're about to be DUNKED") end
	elseif kind == "pluckMiss" then
		local char, pos = a[1], a[2]
		if typeof(pos) == "Vector3" then sound("Whoosh", pos, 0.6) burst(pos, Color3.fromRGB(200, 40, 40), 6, 5, 0.25) end
	elseif kind == "pluckDunk" then
		local char, victim, pos, R = a[1], a[2], a[3], a[4] or 7
		if typeof(pos) == "Vector3" then
			sound("Boom", pos, 1) sound("Pow", pos, 0.9)
			local g = pos - Vector3.new(0, 2.6, 0)
			ringFx(g + Vector3.new(0, 0.3, 0), Color3.fromRGB(255, 220, 160), 1, R, 0.35)
			burst(g + Vector3.new(0, 0.6, 0), Color3.fromRGB(200, 170, 130), 24, 18, 0.5)
			local me = player.Character and player.Character:FindFirstChild("HumanoidRootPart")
			if me and (me.Position - pos).Magnitude < R + 6 then shake(0.8, 0.25) end
		end
	elseif kind == "echoOn" then -- v168 Gramophone: the record plays
		local m, owner, dur = a[1], a[2], a[3] or 10
		if m and m.Parent then
			sound("Drum", m:GetPivot().Position, 0.8)
			task.spawn(function()
				local t0 = os.clock()
				while m.Parent and os.clock() - t0 < dur do
					local pv = m:GetPivot()
					burst(pv.Position + Vector3.new(0, 2.4, 0) - pv.LookVector * 1.2, Color3.fromRGB(255, 220, 120), 2, 4, 0.3)
					task.wait(0.25)
				end
			end)
		end
		if owner == player.Character then flashNote("ECHO! every hit you land hits again 1.2 s later (10 s)") end
	elseif kind == "echoHit" then
		local kc, victim, pos = a[1], a[2], a[3]
		if typeof(pos) == "Vector3" then
			sound("Drum", pos, 1.1) sound("Pow", pos, 0.7)
			ringFx(pos, Color3.fromRGB(255, 210, 90), 0.5, 4.5, 0.3)
			burst(pos, Color3.fromRGB(255, 230, 140), 12, 12, 0.35)
		end
		local head = victim and victim:FindFirstChild("Head")
		if head then
			local g = Instance.new("BillboardGui") g.Size = UDim2.fromOffset(100, 32) g.StudsOffset = Vector3.new(0, 2.6, 0) g.AlwaysOnTop = true g.MaxDistance = 120
			local tl = Instance.new("TextLabel") tl.Size = UDim2.fromScale(1, 1) tl.BackgroundTransparency = 1 tl.Text = "ECHO!"
			tl.TextColor3 = Color3.fromRGB(255, 215, 90) tl.TextStrokeTransparency = 0 tl.TextScaled = true tl.Font = Enum.Font.GothamBlack tl.Parent = g
			g.Adornee = head g.Parent = head
			Debris:AddItem(g, 0.9)
		end
	elseif kind == "phoneOn" then -- v168 Rotary Phone: call forwarding on
		local m, owner, dur = a[1], a[2], a[3] or 8
		if m and m.Parent then sound("Pickup", m:GetPivot().Position, 1) end
		if owner == player.Character then flashNote("CALL FORWARDING! the next 2 hits on you go to someone else (8 s)") end
		local head = owner and owner:FindFirstChild("Head")
		if head then
			local g = Instance.new("BillboardGui") g.Name = "SOPForwardTag" g.Size = UDim2.fromOffset(120, 30) g.StudsOffset = Vector3.new(0, 2.8, 0) g.AlwaysOnTop = true g.MaxDistance = 120
			local tl = Instance.new("TextLabel") tl.Size = UDim2.fromScale(1, 1) tl.BackgroundTransparency = 1 tl.Text = "FORWARDING"
			tl.TextColor3 = Color3.fromRGB(255, 90, 90) tl.TextStrokeTransparency = 0 tl.TextScaled = true tl.Font = Enum.Font.GothamBlack tl.Parent = g
			g.Adornee = head g.Parent = head
			Debris:AddItem(g, dur)
		end
	elseif kind == "forwarded" then
		local owner, victim, p0, p1, m = a[1], a[2], a[3], a[4], a[5]
		if typeof(p0) == "Vector3" and typeof(p1) == "Vector3" then
			sound("Zap", p0, 0.8) sound("Pow", p1, 1)
			for k = 0, 6 do burst(p0:Lerp(p1, k / 6) + Vector3.new(0, 1, 0), Color3.fromRGB(255, 80, 80), 3, 3, 0.3) end
			burst(p1, Color3.fromRGB(255, 220, 120), 14, 14, 0.4)
		end
		if victim == player.Character then flashNote("RING RING! a hit was FORWARDED to you") end
		if owner == player.Character then flashNote("FORWARDED! someone else took that hit") end
	elseif kind == "seesawLink" then -- v168 Seesaw: you and them on a seesaw
		local m, owner, victim, dur = a[1], a[2], a[3], a[4] or 8
		local head = victim and victim:FindFirstChild("Head")
		if head then
			local g = Instance.new("BillboardGui") g.Size = UDim2.fromOffset(120, 32) g.StudsOffset = Vector3.new(0, 2.8, 0) g.AlwaysOnTop = true g.MaxDistance = 140
			local tl = Instance.new("TextLabel") tl.Size = UDim2.fromScale(1, 1) tl.BackgroundTransparency = 1 tl.Text = "SEESAW"
			tl.TextColor3 = Color3.fromRGB(90, 180, 240) tl.TextStrokeTransparency = 0 tl.TextScaled = true tl.Font = Enum.Font.GothamBlack tl.Parent = g
			g.Adornee = head g.Parent = head
			Debris:AddItem(g, dur)
		end
		if owner == player.Character then flashNote("SEESAW! every time you land a jump, they fly up (8 s)") end
		if victim == player.Character then flashNote("You're on a SEESAW: when they land, you fly!") end
	elseif kind == "seesawMiss" then
		local m, pos = a[1], a[2]
		if typeof(pos) == "Vector3" then burst(pos + Vector3.new(0, 1, 0), Color3.fromRGB(90, 180, 240), 8, 6, 0.3) end
	elseif kind == "seesawTip" then
		local m, owner, victim, pos, pw = a[1], a[2], a[3], a[4], a[5] or 30
		local r = owner and owner:FindFirstChild("HumanoidRootPart")
		if r then burst(r.Position - Vector3.new(0, 2.8, 0), Color3.fromRGB(90, 180, 240), 8, 8, 0.3) end
		if typeof(pos) == "Vector3" then sound("Boing", pos, 0.9 + pw / 150) burst(pos - Vector3.new(0, 2.5, 0), Color3.fromRGB(255, 230, 120), 12, 10 + pw / 5, 0.4) end
		if m and m.Parent then burst(m:GetPivot().Position + Vector3.new(0, 1, 0), Color3.fromRGB(90, 180, 240), 6, 6, 0.3) end
	elseif kind == "timberUp" then -- v168 Ladder: it stands up, then TIMBER!
		local char, base, look, L, T = a[1], a[2], a[3], a[4] or 11, a[5] or 0.8
		if typeof(base) == "Vector3" and typeof(look) == "Vector3" then
			sound("Whoosh", base, 0.7)
			local tpl = ItemSystem:FindFirstChild("Assets") and ItemSystem.Assets:FindFirstChild("Ladder")
			local fold
			if tpl then
				fold = tpl:Clone()
				for _, q in ipairs(fold:GetDescendants()) do if q:IsA("BasePart") then q.Anchored = true q.CanCollide = false q.CanQuery = false q.CanTouch = false end end
				pcall(function() fold:ScaleTo(L * 0.92) end)
			else
				fold = Instance.new("Model")
				for _, x in ipairs({ -0.9, 0.9 }) do
					local rail = Instance.new("Part") rail.Anchored = true rail.CanCollide = false rail.CanQuery = false rail.CanTouch = false
					rail.Color = Color3.fromRGB(190, 140, 80) rail.Size = Vector3.new(0.35, L, 0.35) rail.CFrame = CFrame.new(x, L / 2, 0) rail.Parent = fold
				end
				fold.WorldPivot = CFrame.new()
			end
			fold.Name = "SOPTimber"
			local cf0 = CFrame.lookAt(base, base + look)
			fold:PivotTo(cf0)
			fold.Parent = PFX.folder()
			Debris:AddItem(fold, T + 2.6)
			task.spawn(function()
				task.wait(math.max(0, T - 0.3))
				local t0 = os.clock()
				while fold.Parent and os.clock() - t0 < 0.3 do
					local k = (os.clock() - t0) / 0.3
					fold:PivotTo(cf0 * CFrame.Angles(-k * k * math.pi / 2, 0, 0))
					task.wait()
				end
				if fold.Parent then fold:PivotTo(cf0 * CFrame.Angles(-math.pi / 2, 0, 0)) end
			end)
		end
	elseif kind == "timberDown" then
		local char, base, look, L = a[1], a[2], a[3], a[4] or 11
		if typeof(base) == "Vector3" and typeof(look) == "Vector3" then
			sound("Pan", base + look * L * 0.6, 1.2) sound("Boom", base + look * L * 0.6, 0.6)
			for k = 1, 5 do burst(base + look * (k * L / 5) + Vector3.new(0, 0.4, 0), Color3.fromRGB(200, 170, 130), 6, 8, 0.4) end
			local me = player.Character and player.Character:FindFirstChild("HumanoidRootPart")
			if me and (me.Position - (base + look * L * 0.5)).Magnitude < L then shake(0.6, 0.2) end
		end
	elseif kind == "pinned" then
		local victim, pos, dur = a[1], a[2], a[3] or 1.5
		local head = victim and victim:FindFirstChild("Head")
		if head then
			local g = Instance.new("BillboardGui") g.Size = UDim2.fromOffset(110, 32) g.StudsOffset = Vector3.new(0, 2.6, 0) g.AlwaysOnTop = true g.MaxDistance = 120
			local tl = Instance.new("TextLabel") tl.Size = UDim2.fromScale(1, 1) tl.BackgroundTransparency = 1 tl.Text = "PINNED!"
			tl.TextColor3 = Color3.fromRGB(255, 200, 90) tl.TextStrokeTransparency = 0 tl.TextScaled = true tl.Font = Enum.Font.GothamBlack tl.Parent = g
			g.Adornee = head g.Parent = head
			Debris:AddItem(g, dur)
		end
		if victim == player.Character then flashNote("PINNED under a ladder!") end
	elseif kind == "timberFlip" then
		local char, base, look = a[1], a[2], a[3]
		for _, c in ipairs(PFX.folder():GetChildren()) do if c.Name == "SOPTimber" then c:Destroy() end end
		if typeof(base) == "Vector3" then sound("Boing", base, 0.8) end
	elseif kind == "sweepUp" then -- v168 Mop: swish
		local char, pos, look, pile, n = a[1], a[2], a[3], a[4], a[5] or 0
		if typeof(pos) == "Vector3" and typeof(look) == "Vector3" then
			sound("Whoosh", pos, 1) sound("Wind", pos, 0.5)
			local right = Vector3.new(-look.Z, 0, look.X)
			for k = -3, 3 do
				local d = (look + right * k * 0.35).Unit
				burst(pos - Vector3.new(0, 2.4, 0) + d * 5, Color3.fromRGB(200, 190, 160), 4, 6, 0.35)
			end
		end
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
````
