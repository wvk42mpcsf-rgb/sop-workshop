-- SOPFeelCore (ReplicatedStorage, ModuleScript) - assistant, v944 "juice everything" feel pass, Nov 9 2026. CLIENT LOOK/SOUND ONLY.
-- Owner, Nov 9 7:16 PM: "do that for Everything and I mean everything if possible to improve the game as much as possible".
-- Shared helpers for the SOPFeel* LocalScripts (StarterPlayerScripts). Nothing here reads or changes knockback, odds,
-- prices, rewards, data, abilities or layouts. No uploads: every sound is an id the game already uses (SOPAudio.LIB /
-- SoundManager.SFX); every particle is a plain UI Frame or a built-in rbxasset texture.
--  * shake(mag, dur): camera shake through ItemSystem.ItemFeel's own shake (one camera writer for the whole game, with its
--    v289 undo so the view never creeps). Mild on phone (x0.55), x0.8 on console. Settings > Camera Shake off or Reduced
--    Motion = no shake at all.
--  * kick(deg): the attacker's camera nudge (ItemFeel.kick, never stacks).
--  * fov(delta, upT, downT): a short FOV punch, ADDED on top of whatever FOV other scripts set (sprint etc.) and taken back
--    exactly; never stacks past +-10.
--  * edge(color, alpha, dur) / flash(color, alpha, dur): a screen-edge vignette (4 gradient frames) and a full-screen flash,
--    pooled in PlayerGui.SOPFeelFX (DisplayOrder 950, never clickable, never selectable). Off with Disable Visual Effects;
--    Reduced Motion keeps them at half strength.
--  * confetti(n, origin, colors, opt): 2D confetti from a pool of 90 rounded Frames (no new instances after the first build).
--  * sound(key, vol, kind): SOPAudio.play with a per-key throttle (UI kind obeys Settings > UI Sounds).
-- ROLLBACK: delete this module with the SOPFeel* scripts (place v943).
local Players = game:GetService("Players")
local RS = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")
local Workspace = game:GetService("Workspace")

local F = {}
local lp = Players.LocalPlayer

F.RARITY = {
	COMMON = Color3.fromHex("9AA8BF"), RARE = Color3.fromHex("3D8BFF"), EPIC = Color3.fromHex("A259FF"),
	LEGENDARY = Color3.fromHex("FFB300"), MYTHICAL = Color3.fromHex("FF4D6D"), CELESTIAL = Color3.fromHex("36D6E7"),
}
F.RANK = { COMMON = 1, RARE = 2, EPIC = 3, LEGENDARY = 4, MYTHICAL = 5, MYTHIC = 5, CELESTIAL = 6 }
F.GOLD = Color3.fromHex("F5B73B")
F.NAVY = Color3.fromHex("1E2A4A")
F.WHITE = Color3.new(1, 1, 1)
F.RED = Color3.fromHex("FF4D6D")
F.CONFETTI = { Color3.fromHex("F5B73B"), Color3.fromHex("3D8BFF"), Color3.fromHex("A259FF"), Color3.fromHex("FF4D6D"),
	Color3.fromHex("36D6E7"), Color3.fromHex("FFFFFF"), Color3.fromHex("FFB300") }

function F.rarityOf(s)
	if type(s) ~= "string" then return nil end
	local u = string.upper(s)
	for _, k in ipairs({ "CELESTIAL", "MYTHICAL", "MYTHIC", "LEGENDARY", "EPIC", "RARE", "COMMON" }) do
		if string.find(u, k, 1, true) then return k == "MYTHIC" and "MYTHICAL" or k end
	end
	return nil
end

-- ===== settings / device =====
local Feel
pcall(function() Feel = require(RS:WaitForChild("ItemSystem", 10):WaitForChild("ItemFeel", 10)) end)
local DP
pcall(function() DP = require(RS:WaitForChild("DeviceProfile", 5)) end)
local SOPA
pcall(function() SOPA = require(RS:WaitForChild("SOPAudio", 5)) end)

local function attr(a) return lp and lp:GetAttribute(a) end
function F.motionOff() return attr("ReducedMotion") == true or attr("CameraShake") == false end
function F.reduced() return attr("ReducedMotion") == true end
function F.vfxOff() return attr("DisableVisualEffects") == true end
-- v96x (GUI helper): Settings > Screen Flash off = no full-screen flashes and no coloured screen edges (ScreenFlash, SOPSettings_v1)
function F.flashOff() return attr("ScreenFlash") == false end
function F.lowDetail() return attr("LowDetailMode") == true or attr("DisableVisualEffects") == true end
function F.devMul()
	if DP and DP.IsPhone then return 0.55 end
	if DP and DP.IsConsole then return 0.8 end
	return 1
end
F.Feel = Feel

-- ===== camera =====
function F.shake(mag, dur)
	if not Feel or F.motionOff() then return false end
	mag = math.min((mag or 0.5) * F.devMul(), 1.6)
	dur = dur or 0.3
	if mag <= 0 then return false end
	local steps = math.max(1, math.floor(dur / 0.12 + 0.5))
	for i = 0, steps - 1 do
		local m = mag * (1 - i / steps)
		if i == 0 then pcall(Feel.victimShake, m) else task.delay(i * 0.12, function() pcall(Feel.victimShake, m) end) end
	end
	return true
end
function F.kick(deg)
	if not Feel or F.motionOff() then return false end
	local ok = pcall(Feel.kick, (deg or 0.4) * F.devMul(), 0.6)
	return ok
end

-- FOV punch: impulses summed and added on top of the camera's own FOV, removed exactly
local imp = {} -- up to 4 { d, t0, up, down }
local appliedFov = 0
local fovBound = false
local function fovNow()
	local now = os.clock()
	local sum = 0
	for i = #imp, 1, -1 do
		local e = imp[i]
		local t = now - e.t0
		if t >= e.up + e.down then
			table.remove(imp, i)
		elseif t < e.up then
			local u = t / e.up
			sum += e.d * (1 - (1 - u) * (1 - u))
		else
			local u = (t - e.up) / e.down
			sum += e.d * (1 - u * u * (3 - 2 * u))
		end
	end
	return math.clamp(sum, -10, 10)
end
local lastSet = nil
local function fovStep()
	local cam = Workspace.CurrentCamera
	if not cam then return end
	local want = fovNow()
	if want == 0 and appliedFov == 0 then return end
	-- someone else wrote the FOV since our last frame (sprint, a cutscene, the kill cam): their value is the new base
	local base
	if lastSet and math.abs(cam.FieldOfView - lastSet) > 1e-3 then base = cam.FieldOfView else base = cam.FieldOfView - appliedFov end
	local v = math.clamp(base + want, 1, 120)
	cam.FieldOfView = v
	lastSet = cam.FieldOfView
	appliedFov = lastSet - base
	if want == 0 then appliedFov = 0 lastSet = nil end
end
function F.fov(delta, up, down)
	if F.motionOff() then return false end
	if #imp >= 4 then table.remove(imp, 1) end
	table.insert(imp, { d = delta * (F.devMul() < 1 and 0.7 or 1), t0 = os.clock(), up = up or 0.06, down = down or 0.3 })
	if not fovBound then
		fovBound = true
		local ok = pcall(function() RunService:BindToRenderStep("SOPFeelFov", Enum.RenderPriority.Camera.Value + 5, fovStep) end)
		if not ok then RunService.RenderStepped:Connect(fovStep) end
	end
	return true
end

-- ===== screen layer (pooled) =====
local gui, flashF, edges, cRoot
local pool, poolI = {}, 0
local rings, ringI = {}, 0
local tok = {} -- piece -> spawn counter (a recycled piece is never hidden by its old timer)
local function pg() return lp and (lp:FindFirstChildOfClass("PlayerGui") or lp:WaitForChild("PlayerGui", 10)) end
local function mk(cls, props, parent)
	local o = Instance.new(cls)
	for k, v in pairs(props) do o[k] = v end
	if parent then o.Parent = parent end
	return o
end
local function ensureGui()
	if gui and gui.Parent then return gui end
	local p = pg()
	if not p then return nil end
	gui = p:FindFirstChild("SOPFeelFX")
	if gui and gui:FindFirstChild("Flash") then
		flashF = gui.Flash
		edges = { gui:FindFirstChild("EdgeT"), gui:FindFirstChild("EdgeB"), gui:FindFirstChild("EdgeL"), gui:FindFirstChild("EdgeR") }
		cRoot = gui:FindFirstChild("Confetti")
		rings = {}
		for _, r in ipairs(gui:GetChildren()) do if r.Name == "Ring" then table.insert(rings, { f = r, st = r:FindFirstChildOfClass("UIStroke") }) end end
		pool = {}
		for _, c in ipairs(cRoot:GetChildren()) do if c:IsA("Frame") then table.insert(pool, c) end end
		return gui
	end
	gui = mk("ScreenGui", { Name = "SOPFeelFX", ResetOnSpawn = false, IgnoreGuiInset = true, DisplayOrder = 950,
		ZIndexBehavior = Enum.ZIndexBehavior.Sibling }, p)
	flashF = mk("Frame", { Name = "Flash", Size = UDim2.fromScale(1, 1), BackgroundColor3 = F.WHITE, BackgroundTransparency = 1,
		BorderSizePixel = 0, Active = false, Selectable = false, ZIndex = 1, Visible = false }, gui)
	edges = {}
	local spec = {
		{ "EdgeT", UDim2.fromScale(0, 0), UDim2.fromScale(1, 0.24), 90 },
		{ "EdgeB", UDim2.fromScale(0, 0.76), UDim2.fromScale(1, 0.24), -90 },
		{ "EdgeL", UDim2.fromScale(0, 0), UDim2.fromScale(0.16, 1), 0 },
		{ "EdgeR", UDim2.fromScale(0.84, 0), UDim2.fromScale(0.16, 1), 180 },
	}
	for i, s in ipairs(spec) do
		local f = mk("Frame", { Name = s[1], Position = s[2], Size = s[3], BackgroundColor3 = F.RED, BackgroundTransparency = 1,
			BorderSizePixel = 0, Active = false, Selectable = false, ZIndex = 2, Visible = false }, gui)
		mk("UIGradient", { Rotation = s[4], Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0),
			NumberSequenceKeypoint.new(0.55, 0.7), NumberSequenceKeypoint.new(1, 1) }) }, f)
		edges[i] = f
	end
	cRoot = mk("Frame", { Name = "Confetti", Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1, Active = false,
		Selectable = false, ZIndex = 3 }, gui)
	pool = {}
	for i = 1, 90 do
		local c = mk("Frame", { Name = "C", Size = UDim2.fromOffset(10, 6), AnchorPoint = Vector2.new(0.5, 0.5),
			BackgroundColor3 = F.WHITE, BorderSizePixel = 0, Active = false, Selectable = false, Visible = false, ZIndex = 3 }, cRoot)
		mk("UICorner", { CornerRadius = UDim.new(0, 2) }, c)
		pool[i] = c
	end
	return gui
end
F.ensureGui = ensureGui

local tweens = {} -- object -> tween (so a new effect replaces the old one instead of fighting it)
local function tw(o, t, props, style, dir)
	local old = tweens[o]
	if old then old:Cancel() end
	local x = TweenService:Create(o, TweenInfo.new(t, style or Enum.EasingStyle.Quad, dir or Enum.EasingDirection.Out), props)
	tweens[o] = x
	x:Play()
	return x
end
F.tw = tw

function F.flash(color, alpha, dur)
	if F.vfxOff() or F.flashOff() or not ensureGui() then return false end
	if F.reduced() then alpha = alpha * 0.5 end
	flashF.BackgroundColor3 = color or F.WHITE
	flashF.BackgroundTransparency = 1 - math.clamp(alpha or 0.2, 0, 0.6)
	flashF.Visible = true
	tw(flashF, dur or 0.25, { BackgroundTransparency = 1 })
	return true
end
function F.edge(color, alpha, dur, hold)
	if F.vfxOff() or F.flashOff() or not ensureGui() then return false end
	if F.reduced() then alpha = alpha * 0.5 end
	local a = 1 - math.clamp(alpha or 0.4, 0, 0.85)
	for _, f in ipairs(edges) do
		f.BackgroundColor3 = color or F.RED
		f.Visible = true
		if (hold or 0) > 0 then
			tw(f, 0.05, { BackgroundTransparency = a })
			local ff = f
			task.delay(hold, function() if f.BackgroundTransparency <= a + 0.01 then tw(ff, dur or 0.4, { BackgroundTransparency = 1 }) end end)
		else
			f.BackgroundTransparency = a
			tw(f, dur or 0.4, { BackgroundTransparency = 1 })
		end
	end
	return true
end

-- confetti: origin = Vector2 (screen px, burst) or nil (rain across the top); opt = { spread, up, life, size }
function F.confetti(n, origin, colors, opt)
	if F.vfxOff() or not ensureGui() then return 0 end
	opt = opt or {}
	n = math.floor(n or 30)
	if F.lowDetail() then n = math.floor(n * 0.4) end
	if F.reduced() then n = math.floor(n * 0.6) end
	n = math.clamp(n, 0, #pool)
	local vs = (Workspace.CurrentCamera and Workspace.CurrentCamera.ViewportSize) or Vector2.new(1280, 720)
	local sc = math.clamp(vs.Y / 720, 0.6, 1.6)
	colors = colors or F.CONFETTI
	for i = 1, n do
		poolI = poolI % #pool + 1
		local c = pool[poolI]
		local col = colors[(i - 1) % #colors + 1]
		local w = math.random(7, 13) * sc
		local h = math.random(4, 7) * sc
		c.Size = UDim2.fromOffset(w, h)
		c.BackgroundColor3 = col
		c.BackgroundTransparency = 0
		c.Rotation = math.random(0, 360)
		local p0
		if origin then p0 = origin else p0 = Vector2.new(math.random() * vs.X, -20 - math.random() * vs.Y * 0.15) end
		c.Position = UDim2.fromOffset(p0.X, p0.Y)
		c.Visible = true
		local life = (opt.life or 1.3) * (0.8 + math.random() * 0.5)
		local fall = vs.Y * (origin and 0.35 or 1.05) * (0.7 + math.random() * 0.5)
		local my = c
		tok[c] = (tok[c] or 0) + 1
		local myTok = tok[c]
		if origin then
			local a = math.random() * math.pi * 2
			local spread = (opt.spread or 220) * sc * (0.35 + math.random() * 0.65)
			local p1 = p0 + Vector2.new(math.cos(a) * spread, math.sin(a) * spread * 0.75 - (opt.up or 90) * sc)
			tw(c, 0.32 + math.random() * 0.12, { Position = UDim2.fromOffset(p1.X, p1.Y), Rotation = c.Rotation + math.random(-180, 180) })
			task.delay(0.4, function()
				if tok[my] == myTok then
					tw(my, life, { Position = UDim2.fromOffset(p1.X + math.random(-40, 40) * sc, p1.Y + fall),
						Rotation = my.Rotation + math.random(-360, 360), BackgroundTransparency = 1 }, Enum.EasingStyle.Quad, Enum.EasingDirection.In)
				end
			end)
		else
			tw(c, life * 1.6, { Position = UDim2.fromOffset(p0.X + math.random(-80, 80) * sc, p0.Y + fall),
				Rotation = c.Rotation + math.random(-540, 540), BackgroundTransparency = 0.15 }, Enum.EasingStyle.Sine, Enum.EasingDirection.In)
		end
		task.delay((origin and 0.45 or 0) + life * (origin and 1 or 1.6) + 0.05, function()
			if tok[my] == myTok then my.Visible = false end
		end)
	end
	return n
end


-- a pop ring: a circle outline that blasts out from a screen point and fades (3 pooled rings)
function F.ring(origin, color, size, t)
	if F.vfxOff() or not ensureGui() then return false end
	if #rings == 0 then
		for i = 1, 3 do
			local r = mk("Frame", { Name = "Ring", AnchorPoint = Vector2.new(0.5, 0.5), BackgroundTransparency = 1, Size = UDim2.fromOffset(10, 10),
				Active = false, Selectable = false, Visible = false, ZIndex = 4 }, gui)
			mk("UICorner", { CornerRadius = UDim.new(0.5, 0) }, r)
			local st = mk("UIStroke", { Thickness = 6, Color = F.WHITE, Transparency = 0 }, r)
			rings[i] = { f = r, st = st }
		end
	end
	ringI = ringI % #rings + 1
	local e = rings[ringI]
	local vs = (Workspace.CurrentCamera and Workspace.CurrentCamera.ViewportSize) or Vector2.new(1280, 720)
	origin = origin or Vector2.new(vs.X / 2, vs.Y * 0.42)
	local sc = math.clamp(vs.Y / 720, 0.6, 1.6)
	local d = (size or 260) * sc
	e.f.Position = UDim2.fromOffset(origin.X, origin.Y)
	e.f.Size = UDim2.fromOffset(d * 0.15, d * 0.15)
	e.f.Visible = true
	e.st.Color = color or F.WHITE
	e.st.Transparency = 0.05
	e.st.Thickness = 7 * sc
	tw(e.f, t or 0.45, { Size = UDim2.fromOffset(d, d) })
	tw(e.st, t or 0.45, { Transparency = 1, Thickness = 1 })
	return true
end

-- ===== sound =====
local lastAt = {}
function F.sound(key, vol, kind, opt)
	if not SOPA then return nil end
	local now = os.clock()
	if lastAt[key] and now - lastAt[key] < ((opt and opt.gap) or 0.08) then return nil end
	lastAt[key] = now
	local o = { kind = kind or "SFX", vol = vol or 0.5 }
	if opt then for k, v in pairs(opt) do if k ~= "gap" then o[k] = v end end end
	local ok, s = pcall(SOPA.play, key, o)
	return ok and s or nil
end

-- pop a GuiObject of OUR OWN (or any object through a dedicated UIScale named SOPFeelPop when it has no UIScale)
function F.pop(obj, peak, t)
	if not obj or F.reduced() then return end
	local sc = obj:FindFirstChildOfClass("UIScale")
	if not sc then sc = mk("UIScale", { Name = "SOPFeelPop", Scale = 1 }, obj) end
	if sc.Name ~= "SOPFeelPop" then return end -- someone else owns this object's scale: leave it alone
	sc.Scale = peak or 1.15
	tw(sc, t or 0.35, { Scale = 1 }, Enum.EasingStyle.Back)
end

function F.inRound() return attr("InRound") == true end
return F
