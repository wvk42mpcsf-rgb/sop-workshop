-- LabItemsClient (StarterPlayerScripts LocalScript) — assistant items lab (lane B), Oct 15 2026.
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
	cooldownEv.OnClientEvent:Connect(function(id, dur)
		local d = Defs.Items[id]
		if d and d.kind == "lab" and type(dur) == "number" then Lab.readyAt[id] = now() + dur end
	end)
end
local function ready(id) return now() >= (Lab.readyAt[id] or 0) end
-- Nov 8 (assistant, denied-press feedback; owner: "do all of them"): a refused press says why in the small white toast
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
			if left > 0.25 then labDeny(c, DenyToast and DenyToast.cooldownText and DenyToast.cooldownText(left) or "cooling down", "cd:" .. tostring(c.id)) end
			return
		end
	end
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
	table.insert(c.conns, tool.Activated:Connect(press))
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

-- the ITEM button / X key: only while a lab weapon is in hand, everything else goes to ItemClient as before
local wrapped, innerInput = nil, nil
wrapped = function(down)
	if cur then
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
	if not c or not c.tool.Parent or c.tool.Parent ~= c.char then
		if c then unequip() end
		return
	end
	local root = rootOf(c.char)
	if not root then return end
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
	if not felt then FX.flash(model, WHITE, big and 0.22 or 0.16) end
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
