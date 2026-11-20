# v1275 source pack 59

Dated Nov 19, 2026 reference, exported Nov 20. Not the current game. Redacted placeholders must never be deployed. These are excerpts from separate scripts, not one executable file. Use the script index to find every part and its original path. No code has been changed.

## s0573-part-1

Path: `StarterPlayer/StarterPlayerScripts/StarterPickClient.client.lua`

Class: LocalScript. Source line 1; part 1 of 1. Full script SHA-256: `7399292d4603b3994dfa21d35034fd76cdab8098d1d8bc8dbe158f109859bb06`.

````lua
-- StarterPickClient v2 (v655, Tab, Nov 3 2026). the owner (Nov 3, 5:26 PM): "whenever a new player joins, instead of default they will
-- have a choice to choose between Kangaroo, Flash or Tank, put Kangaroo in the middle flash on the right tank to the left, and make
-- it their 3d models and spinning and animating slowly ... and the names and make it all look super super good and neat" ...
-- "they shouldn't be in the round or even opening other gui" ... "give them a reminder ... pointing arrow to the Roll GUI".
-- WHAT IT DOES
--  * Shows when the server sets StarterPickNeeded = true (ServerScriptService.StarterPickServer decides: brand-new players only),
--    after the loading screen (SOPLoadingDone, LOAD_WAIT_MAX fallback), never while InRound (a join mid-round sees it after).
--  * Three cards: Tank (left), Kangaroo (middle, featured), Flash (right). Each shows the REAL rig (ReplicatedStorage.StarterPickRigs,
--    copied by the server from ServerStorage.KitRigs) in a ViewportFrame + WorldModel, playing its own in-game idle animation on a
--    glowing pedestal while the camera turns slowly around it. Name, COMMON tag, one line, SPEED / JUMP / WEIGHT bars, CHOOSE button.
--    CHOOSE -> the button turns into CONFIRM (the card lifts, gets a gold ring, the others dim) -> CONFIRM sends the pick.
--  * While it is up: every other ScreenGui is hidden and kept hidden (restored exactly as they were afterwards), the backpack is
--    hidden, movement is off, the world is blurred, and a full-screen catcher eats taps. The server holds AFKMode on the player
--    meanwhile, so RoundSystem never places them in a round.
--  * The server validates the pick (only once, only these 3, only a player who has no blessing yet) and saves it.
--  * After: the chosen card takes the stage ("KANGAROO IS YOURS!"), then the screen fades out, everything comes back, and a reminder
--    "You can get new blessings by rolling!" with a bobbing arrow + pulsing ring points at the HUD's Roll button (the button with the
--    OpenRoll script). It goes after HINT_TIME s, on a tap on it, or when the Roll panel opens.
--  * The one-time first-round line ("Last one on a pillar wins!") is kept from v1.
-- Built only from Roblox UI objects, built-in fonts, the rigs and the Shop's existing sunburst/glow images. No new assets.
-- v820 (Tab, Nov 8 2026): restyled to the white look of the other views (white panels, navy #1E2A4A, slate #5A6785, gold #F5B73B,
--   Common #9AA8BF tag). No lime, same layout, same flow. Also closes itself when the server auto-assigns a starter (timeout).
-- v821 (Tab, Nov 8 2026): the owner 9:08 AM: "Don't have a white background, keep it no background so players can still see the screen
--   ... whenever they see this all other GUIs should be gone". No backdrop colour and no blur any more: the world stays visible,
--   only a light navy shade at the top and bottom edges so the title reads. Title + subtitle get a text stroke and a drop shadow.
--   Close = cards shrink out (no white fade). The GUI hold also re-checks every 0.25 s and hides the core player list/health/emotes.
local Players = game:GetService("Players")
local RS = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")
local StarterGui = game:GetService("StarterGui")
local GuiService = game:GetService("GuiService")

local player = Players.LocalPlayer
local pg = player:WaitForChild("PlayerGui")

local L = {}
pcall(function()
	local m = RS:WaitForChild("StarterPickLayout", 15)
	if m then L = require(m) end
end)
local FLASH_READY = L.STARTER_FLASH_READY ~= false
local FONT = Enum.Font.FredokaOne
local WHITE = Color3.new(1, 1, 1)
local INK = Color3.fromRGB(30, 42, 74) -- navy #1E2A4A
local GOLD = Color3.fromRGB(245, 183, 59) -- gold #F5B73B
local SLATE = Color3.fromRGB(90, 103, 133) -- #5A6785
local COMMON = Color3.fromRGB(154, 168, 191) -- #9AA8BF
local function hex(s) return Color3.fromHex(s) end

local TITLE = "CHOOSE YOUR BLESSING"
local SUB = "Pick one to start."
local HINT_TEXT = "You can get new blessings by rolling!"
local HINT_SUB = "Tap Roll to try your luck"
local HINT_TIME = 8
local LOAD_WAIT_MAX = 16

-- per starter: display order is Tank (left), Kangaroo (middle), Flash (right)
local CARDS = {
	{ name = "Tank", line = "Hard to knock off", idle = 138865142438036,
		c1 = hex("9BEDAE"), c2 = hex("288252"), glow = hex("73D89D"), stats = { 0.35, 0.3, 1.0 } },
	{ name = "Kangaroo", line = "Jump higher", idle = 81328743002482,
		c1 = hex("FFC0C4"), c2 = hex("C8364D"), glow = hex("FC7186"), stats = { 0.6, 1.0, 0.35 } },
	{ name = "Flash", line = "Dash Away", idle = 95923169065176,
		c1 = hex("A4D9FF"), c2 = hex("2965BA"), glow = hex("75C5FC"), stats = { 1.0, 0.5, 0.22 } },
}
if not FLASH_READY then table.remove(CARDS, 3) end
-- Card and stage colors follow the starter identity. Avatar assets and rig setup are unchanged.
local ENAMEL = {
	Tank = { hex("185037"), hex("369566"), hex("ABEBB9"), hex("F5FAE8"), hex("E7F0D7") },
	Kangaroo = { hex("822637"), hex("D9525C"), hex("FFB2B5"), hex("FFF5E9"), hex("F8DEDA") },
	Flash = { hex("183E85"), hex("3F84D4"), hex("A6DBFF"), hex("F4FAFF"), hex("DAEBF7") },
}
local LABEL_LIGHT = hex("F8F7FF")
local CARD_INK = hex("15131F")
local CHOOSE_TOP, CHOOSE_BOTTOM = hex("FFE989"), hex("FFC43E")
local CONFIRM_TOP, CONFIRM_BOTTOM = hex("FFD778"), hex("F6AA28")
local STAT_NAMES = { "SPEED", "JUMP", "WEIGHT" }
-- the Shop's 2D art for each starter: only shown if the 3D rig can't be found
local ART2D = {}
for _, c in ipairs(L.ALL_CARDS or {}) do ART2D[c.name] = c.art end

local ART = {}
pcall(function()
	local K = require(RS:WaitForChild("SopUI", 10))
	ART.rays = K.Art.rays_card
	ART.glow = K.Art.fx_softglow
end)

local okSM, SM = pcall(function() return require(RS:WaitForChild("SoundManager", 5)) end)
local function sfx(name, vol)
	if okSM and SM then pcall(function() if SM.playUI then SM:playUI(name, vol) else SM:playSFX(name, vol) end end) end
end

local function tween(o, t, props, style, dir)
	local tw = TweenService:Create(o, TweenInfo.new(t, style or Enum.EasingStyle.Quad, dir or Enum.EasingDirection.Out), props)
	tw:Play()
	return tw
end
local function new(class, props, parent)
	local o = Instance.new(class)
	for k, v in pairs(props or {}) do o[k] = v end
	if parent then o.Parent = parent end
	return o
end
local function corner(o, r) return new("UICorner", { CornerRadius = r or UDim.new(0, 16) }, o) end
local function stroke(o, th, col, mode)
	return new("UIStroke", { Thickness = th, Color = col or INK, LineJoinMode = Enum.LineJoinMode.Round,
		ApplyStrokeMode = mode or Enum.ApplyStrokeMode.Border }, o)
end
local function grad(o, c1, c2, rot)
	return new("UIGradient", { Color = ColorSequence.new(c1, c2), Rotation = rot or 90 }, o)
end
local function text(parent, props)
	local t = new("TextLabel", { BackgroundTransparency = 1, Font = FONT, TextColor3 = WHITE, TextScaled = true,
		Text = "", ZIndex = 5 }, parent)
	for k, v in pairs(props) do t[k] = v end
	return t
end
local function maxText(t, mx, mn) new("UITextSizeConstraint", { MaxTextSize = mx, MinTextSize = mn or 8 }, t) end

-- ===== the lock-down while the picker is up =====
local locked = false
local hiddenWas = {} -- [ScreenGui] = Enabled before the lock
local lockConns = {}
local blur
local backpackWas
local chatWas -- { core = bool, window = bool, bar = bool }
local afkHidden = {}
local coreWas = {}
local lockSerial = 0
local CORE_HIDE = { Enum.CoreGuiType.PlayerList, Enum.CoreGuiType.Health, Enum.CoreGuiType.EmotesMenu }

-- the Settings screen's own "AFK" tag over this player's head (the round hold sets AFKMode): not shown over the picker
local function hideAfkTag(bb)
	if bb:IsA("BillboardGui") and bb.Name == "AFKIndicator" and bb.Enabled then
		afkHidden[bb] = true
		bb.Enabled = false
	end
end

local function holdGui(g, myGui)
	if g == myGui or not g:IsA("ScreenGui") then return end
	if hiddenWas[g] == nil then hiddenWas[g] = g.Enabled end
	if g.Enabled then g.Enabled = false end
	table.insert(lockConns, g:GetPropertyChangedSignal("Enabled"):Connect(function()
		if locked and g.Enabled then g.Enabled = false end
	end))
end

local function setControls(on)
	pcall(function()
		local pm = require(player:WaitForChild("PlayerScripts"):WaitForChild("PlayerModule", 5))
		local c = pm:GetControls()
		if on then c:Enable() else c:Disable() end
	end)
end

local function lockDown(myGui)
	if locked then return end
	locked = true
	for _, g in ipairs(pg:GetChildren()) do holdGui(g, myGui) end
	table.insert(lockConns, pg.ChildAdded:Connect(function(g) if locked then holdGui(g, myGui) end end))
	pcall(function() backpackWas = StarterGui:GetCoreGuiEnabled(Enum.CoreGuiType.Backpack) end)
	pcall(function() StarterGui:SetCoreGuiEnabled(Enum.CoreGuiType.Backpack, false) end)
	-- chat too: its window sits over the left card and would take taps meant for it
	chatWas = {}
	pcall(function() chatWas.core = StarterGui:GetCoreGuiEnabled(Enum.CoreGuiType.Chat) end)
	pcall(function() StarterGui:SetCoreGuiEnabled(Enum.CoreGuiType.Chat, false) end)
	pcall(function()
		local TCS = game:GetService("TextChatService")
		local w = TCS:FindFirstChildOfClass("ChatWindowConfiguration")
		local b = TCS:FindFirstChildOfClass("ChatInputBarConfiguration")
		if w then chatWas.window = w.Enabled w.Enabled = false end
		if b then chatWas.bar = b.Enabled b.Enabled = false end
	end)
	local function scanChar(ch)
		if not ch then return end
		for _, d in ipairs(ch:GetDescendants()) do hideAfkTag(d) end
		table.insert(lockConns, ch.DescendantAdded:Connect(function(d) if locked then task.defer(hideAfkTag, d) end end))
	end
	scanChar(player.Character)
	table.insert(lockConns, player.CharacterAdded:Connect(scanChar))
	setControls(false)
	-- v821: the core player list / health / emotes go too (restored as they were)
	coreWas = {}
	for _, ct in ipairs(CORE_HIDE) do
		pcall(function()
			coreWas[ct] = StarterGui:GetCoreGuiEnabled(ct)
			StarterGui:SetCoreGuiEnabled(ct, false)
		end)
	end
	-- v821: belt and braces for GUIs that get re-created or re-enabled by their own scripts: re-check every 0.25 s
	lockSerial += 1
	local mySerial = lockSerial
	task.spawn(function()
		while locked and lockSerial == mySerial do
			for _, g in ipairs(pg:GetChildren()) do
				if g:IsA("ScreenGui") and g ~= myGui then
					if hiddenWas[g] == nil then holdGui(g, myGui) elseif g.Enabled then g.Enabled = false end
				end
			end
			pcall(function()
				if StarterGui:GetCoreGuiEnabled(Enum.CoreGuiType.Backpack) then StarterGui:SetCoreGuiEnabled(Enum.CoreGuiType.Backpack, false) end
			end)
			task.wait(0.25)
		end
	end)
	-- v821: no blur: the world stays clear behind the picker (the owner wants players to still see the screen)
end

local function unlock()
	if not locked then return end
	locked = false
	for _, c in ipairs(lockConns) do c:Disconnect() end
	lockConns = {}
	for g, was in pairs(hiddenWas) do
		if g.Parent then pcall(function() g.Enabled = was end) end
	end
	hiddenWas = {}
	if backpackWas ~= nil then pcall(function() StarterGui:SetCoreGuiEnabled(Enum.CoreGuiType.Backpack, backpackWas) end) end
	if chatWas then
		local cw = chatWas
		chatWas = nil
		if cw.core ~= nil then pcall(function() StarterGui:SetCoreGuiEnabled(Enum.CoreGuiType.Chat, cw.core) end) end
		pcall(function()
			local TCS = game:GetService("TextChatService")
			local w = TCS:FindFirstChildOfClass("ChatWindowConfiguration")
			local b = TCS:FindFirstChildOfClass("ChatInputBarConfiguration")
			if w and cw.window ~= nil then w.Enabled = cw.window end
			if b and cw.bar ~= nil then b.Enabled = cw.bar end
		end)
	end
	for bb in pairs(afkHidden) do
		if bb.Parent and player:GetAttribute("AFKMode") == true then pcall(function() bb.Enabled = true end) end
	end
	afkHidden = {}
	for ct, was in pairs(coreWas) do pcall(function() StarterGui:SetCoreGuiEnabled(ct, was) end) end
	coreWas = {}
	setControls(true)
	if blur then
		local b = blur
		blur = nil
		tween(b, 0.4, { Size = 0 })
		task.delay(0.45, function() b:Destroy() end)
	end
end

-- ===== the 3D avatar in a card =====
local function getRig(name)
	local folder = RS:FindFirstChild("StarterPickRigs") or RS:WaitForChild("StarterPickRigs", 12)
	local src = folder and (folder:FindFirstChild(name) or folder:WaitForChild(name, 3))
	if not src then
		local f2 = RS:FindFirstChild("SOPCutsceneRigs")
		src = f2 and f2:FindFirstChild(name)
	end
	return src
end

-- builds the viewport; returns a stepper(dt, speedMul) that turns the camera, or nil
local function buildAvatar(holder, d, z)
	local vp = new("ViewportFrame", { Name = "Avatar", BackgroundTransparency = 1, Size = UDim2.fromScale(1, 1), ZIndex = z,
		Ambient = Color3.fromRGB(175, 175, 190), LightColor = WHITE, LightDirection = Vector3.new(-0.35, -0.7, -0.6) }, holder)
	local src = getRig(d.name)
	if not src then
		if ART2D[d.name] then
			vp:Destroy()
			local fit = d.name == "Flash" and (0.98 * 0.88) or 0.98
			new("ImageLabel", { Name = "Art2D", BackgroundTransparency = 1, Size = UDim2.fromScale(fit, fit), AnchorPoint = Vector2.new(0.5, 0.5),
				Position = UDim2.fromScale(0.5, 0.5), Image = ART2D[d.name], ScaleType = Enum.ScaleType.Fit, ZIndex = z }, holder)
		end
		return nil
	end
	local wm = new("WorldModel", {}, vp)
	local cam = new("Camera", { FieldOfView = 32 }, vp)
	vp.CurrentCamera = cam
	local RV = nil -- v(Nov 11 polish): blur fix (whole-point placement + light from the camera side), RS.PolishNov11
	pcall(function() local v = RS:FindFirstChild("PolishNov11") if v and v.Value == true then RV = require(RS:WaitForChild("SOPRigView", 5)) end end)
	if RV then pcall(RV.light, vp) pcall(RV.snap, vp) end
	local rig = src:Clone()
	for _, x in ipairs(rig:GetDescendants()) do
		if x:IsA("LuaSourceContainer") then x:Destroy()
		elseif x:IsA("BasePart") then x.Anchored = false x.CanCollide = false x.CanQuery = false x.CanTouch = false end
	end
	local hum = rig:FindFirstChildOfClass("Humanoid")
	if hum then
		hum.DisplayDistanceType = Enum.HumanoidDisplayDistanceType.None
		pcall(function() hum.HealthDisplayType = Enum.HumanoidHealthDisplayType.AlwaysOff end)
	end
	local hrp = rig:FindFirstChild("HumanoidRootPart")
	if hrp then hrp.Anchored = true end
	rig:PivotTo(CFrame.new(0, 0, 0))
	rig.Parent = wm
	local cf, size = rig:GetBoundingBox()
	-- which way the avatar faces (its root part's look vector; one rig's pivot is turned around)
	local face = Vector3.new(0, 0, -1)
	local fp = hrp or rig:FindFirstChild("Torso") or rig:FindFirstChild("Head")
	if fp and fp:IsA("BasePart") then
		local lv = fp.CFrame.LookVector
		local flat = Vector3.new(lv.X, 0, lv.Z)
		if flat.Magnitude > 0.1 then face = flat.Unit end
	end
	local baseAng = math.atan2(face.X, face.Z)
	local feetY = cf.Position.Y - size.Y / 2
	-- the pedestal: a glowing disc + a soft ring under the feet
	local w = math.max(size.X, size.Z, 2.4)
	local disc = new("Part", { Name = "Pedestal", Shape = Enum.PartType.Cylinder, Anchored = true, CanCollide = false,
		Material = Enum.Material.Neon, Color = d.glow, Size = Vector3.new(0.25, w * 1.05, w * 1.05),
		CFrame = CFrame.new(cf.Position.X, feetY - 0.13, cf.Position.Z) * CFrame.Angles(0, 0, math.rad(90)) }, wm)
	local rim = new("Part", { Name = "Rim", Shape = Enum.PartType.Cylinder, Anchored = true, CanCollide = false,
		Material = Enum.Material.SmoothPlastic, Color = d.c2:Lerp(Color3.new(0, 0, 0), 0.35), Transparency = 0,
		Size = Vector3.new(0.5, w * 1.25, w * 1.25),
		CFrame = CFrame.new(cf.Position.X, feetY - 0.4, cf.Position.Z) * CFrame.Angles(0, 0, math.rad(90)) }, wm)
	local _ = disc and rim
	-- idle animation (the avatar's own in-game idle)
	if hum and d.idle then
		pcall(function()
			local an = hum:FindFirstChildOfClass("Animator") or new("Animator", {}, hum)
			local anim = new("Animation", { AnimationId = "rbxassetid://" .. tostring(d.idle) })
			local tr = an:LoadAnimation(anim)
			tr.Looped = true
			tr:Play(0.2)
			tr:AdjustSpeed(0.85)
		end)
	end
	-- framing: fit the avatar (+ pedestal) in the frame whatever its aspect
	local target = Vector3.new(cf.Position.X, feetY + size.Y * 0.47, cf.Position.Z)
	local hFit = size.Y * 1.04 + 0.6
	local wFit = math.max(size.X, size.Z, w * 1.25) * 1.05
	-- v(Nov 9, blur fix, same as the Blessings panel): Roblox picks mesh / texture detail by distance from YOUR camera, and this stage
	-- sat at the world origin, far below the lobby. Each frame the stage (rig + pedestal) and its camera move to where your camera is;
	-- the picture is the same. If the WorldModel can't be pivoted, it stays at the origin as before.
	local stageOK = pcall(function() wm.WorldPivot = CFrame.new() end)
	local function nearO()
		local c = workspace.CurrentCamera
		-- v(Nov 10 avatar pass): 10 studs in front of your camera (inside its view): texture/mesh detail is picked by distance AND view
		return (stageOK and c) and CFrame.new(c.CFrame.Position + c.CFrame.LookVector * 10) or CFrame.new()
	end
	local ang = 0
	local function place()
		local abs = vp.AbsoluteSize
		local aspect = (abs.X > 1 and abs.Y > 1) and abs.X / abs.Y or 0.8
		local tanV = math.tan(math.rad(cam.FieldOfView / 2))
		local dist = math.max((hFit / 2) / tanV, (wFit / 2) / (tanV * aspect)) + w * 0.25
		local a = baseAng + ang
		local dir = Vector3.new(math.sin(a), 0, math.cos(a))
		local eye = target + dir * dist + Vector3.new(0, size.Y * 0.16, 0)
		local o = nearO()
		if stageOK then pcall(function() wm:PivotTo(o) end) end
		cam.CFrame = o * CFrame.lookAt(eye, target)
		if RV then vp.LightDirection = cam.CFrame:VectorToWorldSpace(Vector3.new(0.5, -0.8, -1)) end -- v(Nov 11 polish)
	end
	place()
	return function(dt, mul)
		ang += dt * (2 * math.pi / 16) * (mul or 1) -- one slow turn every 16 s
		place()
	end
end

-- ===== the picker =====
local gui
local cardsUI = {}
local selected, sending, finished = nil, false, false
local settled = false -- the server accepted the pick; the "yours!" beat is playing
local steppers = {}
local hover = {}

local function setSub(t, col)
	if gui and gui:FindFirstChild("Root") then
		local s = gui.Root:FindFirstChild("Sub")
		if s then s.Text = t s.TextColor3 = col or LABEL_LIGHT end
	end
end

local function refresh()
	for _, c in ipairs(cardsUI) do
		local on = selected == c.d.name
		local dim = selected ~= nil and not on
		tween(c.ring, 0.18, { Transparency = on and 0 or 1, Thickness = on and 5 or 0 })
		tween(c.lift, 0.22, { Position = UDim2.fromScale(0.5, on and 0.47 or 0.5) }, Enum.EasingStyle.Back)
		tween(c.shade, 0.2, { BackgroundTransparency = dim and 0.83 or 1 })
		if sending then
			c.btnLabel.Text = on and "..." or "CHOOSE"
		else
			c.btnLabel.Text = on and "CONFIRM" or "CHOOSE"
		end
		c.btnGrad.Color = on and ColorSequence.new(CONFIRM_TOP, CONFIRM_BOTTOM)
			or ColorSequence.new(CHOOSE_TOP, CHOOSE_BOTTOM)
	end
end

local function layout()
	if not gui then return end
	local root = gui:FindFirstChild("Root")
	if not root then return end
	local W, H = root.AbsoluteSize.X, root.AbsoluteSize.Y
	if W < 50 or H < 50 then return end
	local inset = 0
	pcall(function() inset = GuiService:GetGuiInset().Y end)
	local phone = H < 520 or W < 700
	local th = math.clamp(H * (phone and 0.079 or 0.074), 27, 64)
	local sh = math.clamp(H * 0.042, 16, 26)
	local topY = inset + math.max(5, H * 0.023)
	root.Title.Position = UDim2.fromOffset(W / 2, topY)
	root.Title.Size = UDim2.fromOffset(W * 0.92, th)
	root.Sub.Position = UDim2.fromOffset(W / 2, topY + th + 2)
	root.Sub.Size = UDim2.fromOffset(W * 0.9, sh)
	local cardsTop = topY + th + sh + math.max(11, H * 0.04)
	local cardsH = H - cardsTop - math.max(26, H * 0.045)
	local n = #cardsUI
	if n == 0 then return end
	local portrait = H >= W
	local feat = (n == 3 and not phone and not portrait) and 1.07 or 1
	local gap = math.clamp(W * 0.027, 10, 34)
	-- Full-bleed view: compact landscape reserves a symmetrical notch margin.
	local margin = (phone and not portrait) and math.min(64, W * 0.12) or math.clamp(W * 0.04, 18, 76)
	local maxW = W - 2 * margin
	local cw = math.min((maxW - gap * (n - 1)) / (n - 1 + feat), cardsH / feat * (phone and 0.91 or 0.82))
	local ch = math.min(cardsH / feat, cw / (phone and 0.88 or 0.77))
	if portrait then ch = math.min(cardsH, math.max(228, cw / 0.64)) end
	local totalW = cw * (n - 1 + feat) + gap * (n - 1)
	local x = (W - totalW) / 2
	for i, c in ipairs(cardsUI) do
		local f = (n == 3 and i == 2) and feat or 1
		local w, h = cw * f, ch * f
		local compact = h < 300
		local bottom = math.max(7, math.floor(h * 0.035))
		local btnH = math.max(48, math.floor(h * 0.105))
		local titleH = compact and math.floor(math.clamp(h * 0.12, 22, 30)) or math.floor(h * 0.103)
		local lineH = compact and math.floor(math.clamp(h * 0.09, 19, 23)) or math.floor(h * 0.065)
		local btnY = h - btnH - bottom
		local fieldY = math.floor(h * (compact and 0.54 or 0.51))
		if compact then fieldY = math.max(20, math.min(fieldY, btnY - titleH - lineH - 16)) end
		local titleY = fieldY + (compact and 7 or 12)
		local lineY = titleY + titleH + 2
		c.slot.Size = UDim2.fromOffset(w, h)
		c.slot.Position = UDim2.fromOffset(x + w / 2, cardsTop + cardsH / 2)
		x += w + gap
		local stageH = math.max(20, titleY - 2)
		c.avatarBox.Position = UDim2.new(0.5, 0, 0, 2)
		c.avatarBox.Size = UDim2.new(0.94, 0, 0, stageH - 2)
		local artBottom = titleY - 1.25
		local artW = math.min(w * 0.93, (artBottom - 3) * 160 / 108)
		local artH = math.floor(artW * 108 / 160 + 0.5)
		c.watermark.Position = UDim2.new(0.5, 0, 0, math.floor(artBottom) - artH)
		c.watermark.Size = UDim2.fromOffset(artW, artH)
		if c.artH ~= artH then
			c.artH = artH
			for _, s in ipairs(c.watermarkStrips) do
				local top = math.floor(s.y * artH / 65 + 0.5)
				local last = math.floor((s.y + 1) * artH / 65 + 0.5)
				s.frame.Position = UDim2.new(s.x, 0, 0, top)
				s.frame.Size = UDim2.new(s.w, 0, 0, last - top)
				s.frame.Visible = last > top
			end
		end
		c.nameL.Position = UDim2.new(0.5, 0, 0, titleY + titleH / 2)
		c.nameL.Size = UDim2.new(0.90, 0, 0, titleH)
		c.lineL.Position = UDim2.new(0.5, 0, 0, lineY + lineH / 2)
		c.lineL.Size = UDim2.new(0.91, 0, 0, lineH)
		c.stats.Visible = not compact
		c.stats.Position = UDim2.new(0.5, 0, 0, lineY + lineH + 2)
		c.stats.Size = UDim2.new(0.80, 0, 0, math.max(30, h - btnH - bottom - (lineY + lineH) - 11))
		c.btnWrap.Position = UDim2.new(0.5, 0, 1, -bottom)
		c.btnWrap.Size = UDim2.new(compact and 0.82 or 0.78, 0, 0, btnH)
	end
end

-- Static no-upload watermark strips generated from the reviewed vector art at 96 x 65.
-- One inert UI strip per occupied row; art has no handlers, asset IDs or render loop.
local WATERMARKS = {
	Tank = { Color3.fromRGB(176, 239, 186), {
		{47,0,2,0,4,0.25,4,0.75,5,1,5},
		{46,1,4,0,35,0.125,35,0.375,123,0.625,124,0.875,36,1,36},
		{44,2,8,0,17,0.0625,17,0.1875,95,0.3125,146,0.4375,147,0.6875,146,0.8125,95,0.9375,17,1,17},
		{42,3,12,0,17,0.041667,17,0.208333,141,0.291667,147,0.375,144,0.458333,95,0.541667,95,0.625,145,0.791667,141,0.958333,17,1,17},
		{40,4,16,0,7,0.03125,7,0.15625,141,0.28125,148,0.34375,114,0.40625,50,0.46875,37,0.59375,50,0.65625,113,0.71875,148,0.84375,141,0.96875,8,1,8},
		{38,5,20,0,16,0.025,16,0.125,137,0.225,148,0.275,122,0.325,68,0.375,37,0.625,37,0.675,68,0.725,122,0.775,148,0.825,146,0.875,137,0.975,17,1,17},
		{36,6,24,0,44,0.020833,44,0.0625,101,0.104167,143,0.1875,147,0.229167,118,0.270833,64,0.3125,37,0.6875,37,0.729167,64,0.770833,118,0.8125,147,0.895833,143,0.979167,46,1,46},
		{33,7,30,0,16,0.016667,16,0.083333,128,0.116667,146,0.15,147,0.183333,147,0.216667,113,0.25,59,0.283333,37,0.716667,37,0.75,59,0.783333,112,0.816667,147,0.883333,146,0.916667,129,0.983333,16,1,16},
		{30,8,36,0,19,0.013889,19,0.097222,144,0.152778,147,0.180556,137,0.236111,55,0.263889,37,0.736111,37,0.763889,55,0.819444,137,0.847222,147,0.902778,144,0.986111,19,1,19},
		{27,9,42,0,28,0.011905,28,0.059524,116,0.083333,146,0.130952,147,0.154762,147,0.178571,121,0.22619,39,0.25,37,0.77381,38,0.821429,120,0.845238,147,0.916667,146,0.940476,118,0.988095,29,1,29},
		{22,10,52,0,9,0.009615,9,0.086538,132,0.105769,146,0.144231,147,0.163462,145,0.221154,50,0.240385,37,0.759615,37,0.778846,50,0.836538,145,0.894231,146,0.913462,133,0.990385,9,1,9},
		{16,11,64,0,12,0.007812,12,0.101562,146,0.148438,147,0.164062,147,0.226562,43,0.242188,37,0.757812,37,0.773438,43,0.835938,147,0.898438,146,0.976562,32,0.992188,13,1,13},
		{14,12,68,0,29,0.007353,29,0.022059,135,0.036765,146,0.110294,148,0.125,147,0.139706,129,0.183824,47,0.198529,37,0.801471,37,0.816176,47,0.875,147,0.963235,146,0.977941,135,0.992647,29,1,29},
		{14,13,68,0,64,0.007353,64,0.022059,146,0.051471,133,0.125,43,0.139706,37,0.860294,37,0.875,43,0.963235,146,0.977941,146,0.992647,64,1,64},
		{14,14,68,0,64,0.007353,64,0.022059,146,0.036765,120,0.051471,37,0.948529,37,0.963235,120,0.977941,146,0.992647,64,1,64},
		{14,15,68,0,64,0.007353,64,0.022059,146,0.036765,120,0.051471,37,0.463235,37,0.492647,58,0.507353,37,0.948529,37,0.963235,120,0.977941,146,0.992647,64,1,64},
		{14,16,68,0,64,0.007353,64,0.022059,146,0.036765,120,0.051471,37,0.433824,37,0.477941,60,0.492647,60,0.507353,37,0.948529,37,0.963235,120,0.977941,146,0.992647,64,1,64},
		{14,17,68,0,64,0.007353,64,0.022059,146,0.036765,120,0.051471,37,0.404412,37,0.448529,60,0.492647,60,0.507353,37,0.948529,37,0.963235,120,0.977941,146,0.992647,64,1,64},
		{14,18,68,0,64,0.007353,64,0.022059,146,0.036765,120,0.051471,37,0.375,37,0.419118,60,0.492647,60,0.507353,37,0.948529,37,0.963235,120,0.977941,146,0.992647,64,1,64},
		{14,19,68,0,64,0.007353,64,0.022059,146,0.036765,120,0.051471,37,0.330882,37,0.389706,60,0.492647,60,0.507353,37,0.948529,37,0.963235,120,0.977941,146,0.992647,64,1,64},
		{14,20,68,0,64,0.007353,64,0.022059,146,0.036765,120,0.051471,37,0.272059,37,0.345588,60,0.492647,60,0.507353,37,0.948529,37,0.963235,120,0.977941,146,0.992647,64,1,64},
		{14,21,68,0,64,0.007353,64,0.022059,146,0.036765,120,0.051471,37,0.213235,37,0.286765,60,0.492647,60,0.507353,37,0.948529,37,0.963235,120,0.977941,146,0.992647,64,1,64},
		{14,22,68,0,64,0.007353,64,0.022059,146,0.036765,120,0.051471,37,0.169118,38,0.227941,60,0.492647,60,0.507353,37,0.948529,37,0.963235,120,0.977941,146,0.992647,64,1,64},
		{14,23,68,0,64,0.007353,64,0.022059,146,0.036765,120,0.051471,37,0.169118,39,0.183824,60,0.492647,60,0.507353,37,0.948529,37,0.963235,120,0.977941,146,0.992647,64,1,64},
		{14,24,68,0,64,0.007353,64,0.022059,146,0.036765,120,0.051471,37,0.169118,39,0.183824,60,0.492647,60,0.507353,37,0.948529,37,0.963235,120,0.977941,146,0.992647,64,1,64},
		{14,25,68,0,64,0.007353,64,0.022059,146,0.036765,120,0.051471,37,0.169118,39,0.183824,60,0.492647,60,0.507353,37,0.948529,37,0.963235,120,0.977941,146,0.992647,64,1,64},
		{14,26,68,0,64,0.007353,64,0.022059,146,0.036765,120,0.051471,37,0.169118,39,0.183824,60,0.492647,60,0.507353,37,0.948529,37,0.963235,120,0.977941,146,0.992647,64,1,64},
		{14,27,68,0,64,0.007353,64,0.022059,146,0.036765,120,0.051471,37,0.169118,39,0.183824,60,0.492647,60,0.507353,37,0.948529,37,0.963235,120,0.977941,146,0.992647,64,1,64},
		{14,28,68,0,64,0.007353,64,0.022059,146,0.036765,120,0.051471,37,0.169118,39,0.183824,60,0.492647,60,0.507353,37,0.948529,37,0.963235,120,0.977941,146,0.992647,64,1,64},
		{14,29,68,0,64,0.007353,64,0.022059,146,0.036765,120,0.051471,37,0.169118,39,0.183824,60,0.492647,60,0.507353,37,0.948529,37,0.963235,120,0.977941,146,0.992647,64,1,64},
		{14,30,68,0,63,0.007353,63,0.022059,146,0.036765,121,0.051471,37,0.169118,37,0.183824,60,0.492647,60,0.507353,37,0.948529,37,0.963235,120,0.977941,146,0.992647,63,1,63},
		{14,31,68,0,59,0.007353,59,0.022059,146,0.036765,124,0.051471,37,0.169118,37,0.183824,57,0.198529,60,0.492647,60,0.507353,37,0.948529,37,0.963235,124,0.977941,146,0.992647,59,1,59},
		{14,32,68,0,50,0.007353,50,0.022059,146,0.036765,133,0.051471,37,0.169118,37,0.198529,60,0.492647,60,0.507353,37,0.948529,37,0.963235,133,0.977941,146,0.992647,50,1,50},
		{14,33,68,0,36,0.007353,36,0.022059,146,0.036765,145,0.051471,38,0.066176,37,0.169118,37,0.198529,60,0.492647,60,0.507353,37,0.948529,38,0.963235,145,0.977941,146,0.992647,36,1,36},
		{14,34,68,0,14,0.007353,14,0.022059,146,0.036765,148,0.051471,53,0.066176,37,0.183824,39,0.198529,59,0.213235,60,0.492647,60,0.507353,37,0.933824,37,0.948529,53,0.963235,148,0.977941,146,0.992647,14,1,14},
		{15,35,66,0,133,0.007576,133,0.022727,148,0.037879,76,0.05303,37,0.174242,37,0.204545,60,0.492424,60,0.507576,37,0.94697,37,0.962121,76,0.977273,148,0.992424,133,1,133},
		{15,36,66,0,101,0.007576,101,0.022727,147,0.037879,103,0.05303,37,0.174242,37,0.219697,60,0.492424,60,0.507576,37,0.94697,37,0.962121,103,0.977273,147,0.992424,101,1,101},
		{15,37,66,0,59,0.007576,59,0.022727,146,0.037879,137,0.05303,38,0.189394,37,0.219697,60,0.492424,60,0.507576,37,0.94697,38,0.962121,137,0.977273,146,0.992424,59,1,59},
		{15,38,66,0,14,0.007576,14,0.022727,145,0.037879,148,0.05303,65,0.068182,37,0.204545,37,0.234848,60,0.492424,60,0.507576,37,0.931818,37,0.94697,65,0.962121,148,0.977273,145,0.992424,13,1,13},
		{16,39,64,0,99,0.007812,99,0.023438,146,0.039062,109,0.054688,37,0.210938,38,0.242188,60,0.492188,60,0.507812,37,0.945312,37,0.960938,109,0.976562,146,0.992188,99,1,99},
		{16,40,64,0,30,0.007812,30,0.023438,146,0.039062,146,0.054688,52,0.070312,37,0.226562,38,0.257812,60,0.492188,60,0.507812,37,0.929688,37,0.945312,52,0.960938,146,0.976562,146,0.992188,30,1,30},
		{17,41,62,0,104,0.008065,104,0.024194,147,0.040323,116,0.056452,37,0.233871,38,0.266129,60,0.491935,60,0.508065,37,0.943548,37,0.959677,116,0.975806,147,0.991935,104,1,104},
		{17,42,62,0,26,0.008065,26,0.024194,144,0.040323,148,0.056452,77,0.072581,37,0.25,37,0.282258,60,0.491935,60,0.508065,37,0.927419,37,0.943548,77,0.959677,148,0.975806,144,0.991935,25,1,25},
		{18,43,60,0,86,0.008333,86,0.025,146,0.041667,139,0.058333,44,0.075,37,0.258333,37,0.308333,60,0.491667,60,0.508333,37,0.925,37,0.941667,44,0.958333,139,0.975,146,0.991667,86,1,86},
		{18,44,60,0,11,0.008333,11,0.025,128,0.041667,147,0.058333,112,0.075,37,0.291667,38,0.325,60,0.491667,60,0.508333,37,0.925,37,0.941667,112,0.958333,147,0.975,128,0.991667,11,1,11},
		{19,45,58,0,26,0.008621,26,0.025862,138,0.043103,147,0.060345,100,0.077586,37,0.301724,37,0.353448,60,0.491379,60,0.508621,37,0.922414,37,0.939655,100,0.956897,147,0.974138,138,0.991379,26,1,26},
		{20,46,56,0,53,0.008929,53,0.026786,146,0.044643,148,0.080357,37,0.330357,37,0.383929,60,0.491071,60,0.508929,37,0.919643,37,0.955357,148,0.973214,146,0.991071,52,1,52},
		{21,47,54,0,82,0.009259,82,0.027778,146,0.046296,146,0.064815,75,0.083333,37,0.361111,38,0.416667,60,0.490741,60,0.509259,37,0.916667,37,0.935185,75,0.953704,146,0.972222,146,0.990741,82,1,82},
		{22,48,52,0,82,0.009615,82,0.028846,146,0.048077,146,0.086538,37,0.394231,38,0.451923,60,0.490385,60,0.509615,37,0.913462,37,0.951923,146,0.971154,146,0.990385,82,1,82},
		{23,49,50,0,81,0.01,81,0.03,146,0.05,148,0.09,37,0.41,37,0.47,60,0.49,60,0.51,37,0.91,37,0.95,148,0.97,146,0.99,81,1,81},
		{24,50,48,0,80,0.010417,80,0.03125,146,0.052083,147,0.072917,104,0.09375,40,0.114583,37,0.447917,37,0.489583,52,0.510417,37,0.885417,37,0.90625,40,0.927083,104,0.947917,147,0.96875,146,0.989583,80,1,80},
		{25,51,46,0,53,0.01087,53,0.032609,139,0.054348,147,0.076087,129,0.097826,58,0.119565,37,0.880435,37,0.902174,58,0.923913,129,0.945652,147,0.967391,139,0.98913,53,1,53},
		{26,52,44,0,30,0.011364,30,0.034091,134,0.056818,146,0.079545,143,0.102273,74,0.125,37,0.875,37,0.897727,73,0.920455,143,0.943182,146,0.965909,134,0.988636,31,1,31},
		{27,53,42,0,19,0.011905,19,0.035714,110,0.059524,146,0.083333,147,0.107143,107,0.130952,46,0.154762,37,0.845238,37,0.869048,46,0.892857,107,0.916667,147,0.940476,146,0.964286,110,0.988095,19,1,19},
		{29,54,38,0,62,0.013158,62,0.039474,140,0.065789,147,0.092105,139,0.118421,77,0.144737,37,0.855263,37,0.881579,76,0.907895,139,0.934211,147,0.960526,140,0.986842,62,1,62},
		{30,55,36,0,26,0.013889,26,0.041667,121,0.069444,146,0.097222,148,0.125,119,0.152778,52,0.180556,37,0.819444,37,0.847222,52,0.875,119,0.902778,148,0.930556,146,0.958333,121,0.986111,26,1,26},
		{32,56,32,0,69,0.015625,69,0.046875,140,0.078125,147,0.109375,143,0.171875,41,0.203125,37,0.828125,41,0.890625,143,0.921875,147,0.953125,140,0.984375,70,1,70},
		{33,57,30,0,23,0.016667,23,0.05,111,0.083333,146,0.116667,147,0.15,136,0.183333,74,0.216667,37,0.783333,37,0.816667,74,0.85,136,0.916667,146,0.95,112,0.983333,23,1,23},
		{35,58,26,0,50,0.019231,50,0.057692,128,0.096154,146,0.134615,147,0.173077,119,0.211538,65,0.25,37,0.75,37,0.788462,64,0.826923,119,0.865385,147,0.903846,146,0.942308,128,0.980769,50,1,50},
		{36,59,24,0,5,0.020833,5,0.104167,131,0.1875,148,0.229167,122,0.270833,65,0.3125,37,0.6875,37,0.729167,65,0.770833,121,0.8125,148,0.854167,146,0.895833,131,0.979167,5,1,5},
		{38,60,20,0,7,0.025,7,0.125,143,0.225,148,0.275,122,0.325,62,0.375,37,0.625,37,0.675,62,0.725,121,0.775,148,0.875,143,0.975,7,1,7},
		{40,61,16,0,16,0.03125,16,0.15625,140,0.28125,147,0.46875,37,0.53125,37,0.71875,147,0.84375,141,0.96875,16,1,16},
		{42,62,12,0,14,0.041667,14,0.208333,135,0.375,148,0.458333,128,0.541667,128,0.625,148,0.791667,135,0.958333,14,1,14},
		{44,63,8,0,7,0.0625,7,0.3125,139,0.4375,146,0.6875,140,0.9375,8,1,8},
		{46,64,4,0,9,0.125,9,0.375,64,0.625,65,0.875,10,1,10},
	} },
	Kangaroo = { Color3.fromRGB(255, 210, 201), {
		{66,2,11,0,15,0.045455,15,0.136364,99,0.227273,88,0.318182,12,0.409091,0,0.772727,4,0.863636,61,0.954545,41,1,41},
		{66,3,12,0,83,0.041667,83,0.125,129,0.291667,122,0.375,19,0.458333,0,0.625,0,0.708333,93,0.791667,137,0.875,142,0.958333,32,1,32},
		{66,4,12,0,115,0.041667,115,0.208333,67,0.291667,125,0.375,122,0.458333,6,0.541667,0,0.625,36,0.708333,140,0.791667,76,0.875,119,0.958333,86,1,86},
		{66,5,12,0,128,0.041667,128,0.125,84,0.208333,64,0.291667,71,0.375,136,0.541667,0,0.625,73,0.708333,119,0.791667,64,0.958333,114,1,114},
		{66,6,12,0,132,0.041667,132,0.125,80,0.208333,64,0.291667,64,0.375,89,0.458333,133,0.541667,6,0.625,106,0.708333,103,0.791667,64,0.958333,117,1,117},
		{66,7,12,0,133,0.041667,133,0.125,79,0.208333,64,0.375,64,0.458333,132,0.541667,48,0.625,135,0.708333,89,0.791667,64,0.958333,117,1,117},
		{66,8,12,0,133,0.041667,133,0.125,79,0.208333,64,0.375,64,0.458333,108,0.541667,105,0.625,143,0.708333,75,0.791667,64,0.958333,117,1,117},
		{66,9,12,0,133,0.041667,133,0.125,79,0.208333,64,0.375,64,0.458333,90,0.541667,142,0.625,138,0.708333,64,0.791667,64,0.958333,117,1,117},
		{66,10,12,0,133,0.041667,133,0.125,79,0.208333,64,0.375,64,0.458333,75,0.541667,142,0.625,122,0.708333,64,0.791667,64,0.958333,117,1,117},
		{66,11,12,0,133,0.041667,133,0.125,79,0.208333,64,0.458333,65,0.541667,142,0.708333,64,0.791667,64,0.958333,117,1,117},
		{66,12,12,0,133,0.041667,133,0.125,79,0.208333,64,0.458333,64,0.541667,136,0.625,88,0.708333,64,0.791667,64,0.958333,117,1,117},
		{66,13,13,0,133,0.038462,133,0.115385,79,0.192308,64,0.423077,64,0.5,83,0.576923,66,0.730769,64,0.884615,128,0.961538,14,1,14},
		{65,14,15,0,45,0.033333,45,0.1,141,0.166667,75,0.233333,64,0.7,64,0.766667,71,0.833333,125,0.9,125,0.966667,21,1,21},
		{64,15,17,0,32,0.029412,32,0.088235,137,0.205882,64,0.794118,66,0.852941,124,0.911765,125,0.970588,10,1,10},
		{63,16,18,0,21,0.027778,21,0.083333,132,0.138889,113,0.194444,64,0.805556,64,0.861111,70,0.916667,132,0.972222,92,1,92},
		{62,17,20,0,5,0.025,5,0.075,117,0.125,121,0.175,66,0.775,64,0.825,86,0.875,82,0.925,139,0.975,42,1,42},
		{62,18,22,0,76,0.022727,76,0.068182,133,0.113636,68,0.659091,64,0.704545,69,0.75,140,0.795455,107,0.840909,104,0.886364,137,0.977273,42,1,42},
		{61,19,26,0,31,0.019231,31,0.057692,139,0.096154,84,0.134615,64,0.634615,64,0.673077,107,0.75,67,0.788462,102,0.865385,142,0.903846,128,0.942308,77,0.980769,8,1,8},
		{60,20,27,0,8,0.018519,8,0.055556,125,0.092593,110,0.12963,64,0.833333,64,0.87037,73,0.944444,135,0.981481,92,1,92},
		{60,21,27,0,75,0.018519,75,0.055556,136,0.092593,68,0.12963,64,0.907407,64,0.944444,82,0.981481,134,1,134},
		{59,22,28,0,16,0.017857,16,0.053571,136,0.089286,89,0.125,64,0.910714,64,0.946429,84,0.982143,133,1,133},
		{59,23,28,0,90,0.017857,90,0.053571,119,0.089286,64,0.875,64,0.910714,76,0.946429,134,0.982143,86,1,86},
		{55,24,32,0,6,0.015625,6,0.109375,60,0.140625,141,0.171875,78,0.203125,64,0.828125,64,0.859375,68,0.921875,139,0.953125,114,0.984375,8,1,8},
		{50,25,36,0,13,0.013889,13,0.097222,103,0.152778,142,0.236111,142,0.263889,114,0.291667,64,0.680556,64,0.708333,73,0.736111,106,0.763889,123,0.847222,122,0.902778,142,0.930556,137,0.986111,6,1,6},
		{47,26,37,0,10,0.013514,10,0.067568,113,0.094595,142,0.121622,143,0.148649,137,0.22973,90,0.310811,64,0.716216,64,0.743243,81,0.77027,139,0.797297,135,0.824324,97,0.851351,89,0.905405,95,0.932432,81,0.986486,11,1,11},
		{45,27,32,0,37,0.015625,37,0.078125,137,0.109375,139,0.203125,75,0.234375,64,0.859375,64,0.890625,75,0.921875,136,0.953125,88,0.984375,8,1,8},
		{43,28,32,0,42,0.015625,42,0.046875,111,0.078125,142,0.171875,67,0.203125,64,0.921875,66,0.953125,129,0.984375,96,1,96},
		{41,29,34,0,13,0.014706,13,0.044118,102,0.073529,143,0.102941,124,0.132353,78,0.161765,64,0.897059,64,0.955882,137,0.985294,14,1,14},
		{40,30,34,0,52,0.014706,52,0.044118,130,0.073529,130,0.102941,88,0.132353,64,0.926471,64,0.955882,130,0.985294,71,1,71},
		{38,31,36,0,8,0.013889,8,0.041667,96,0.069444,142,0.125,66,0.152778,64,0.763889,64,0.791667,99,0.819444,70,0.902778,64,0.930556,85,0.958333,140,0.986111,13,1,13},
		{37,32,38,0,11,0.013158,11,0.039474,113,0.065789,135,0.092105,81,0.118421,64,0.75,64,0.776316,109,0.828947,64,0.881579,64,0.907895,74,0.934211,136,0.960526,119,0.986842,17,1,17},
		{36,33,40,0,21,0.0125,21,0.0375,122,0.0625,129,0.0875,74,0.1125,64,0.7375,64,0.7625,104,0.8125,64,0.8875,64,0.9125,75,0.9375,128,0.9625,128,0.9875,31,1,31},
		{35,34,42,0,21,0.011905,21,0.035714,128,0.059524,122,0.083333,68,0.107143,64,0.72619,64,0.75,100,0.77381,90,0.797619,64,0.892857,64,0.916667,66,0.940476,111,0.964286,138,0.988095,59,1,59},
		{34,35,44,0,11,0.011364,11,0.034091,122,0.056818,121,0.079545,65,0.488636,64,0.534091,92,0.556818,66,0.715909,64,0.738636,95,0.761364,96,0.784091,64,0.920455,64,0.965909,143,0.988636,84,1,84},
		{33,36,23,0,8,0.021739,8,0.065217,113,0.108696,128,0.152174,68,0.195652,64,0.847826,64,0.891304,70,0.978261,108,1,108},
		{56,36,24,0,113,0.020833,113,0.0625,107,0.104167,68,0.145833,64,0.395833,64,0.479167,107,0.520833,64,0.8125,64,0.854167,90,0.895833,138,0.9375,96,0.979167,8,1,8},
		{33,37,24,0,99,0.020833,99,0.0625,132,0.104167,71,0.145833,64,0.729167,64,0.770833,72,0.854167,112,0.895833,109,0.979167,75,1,75},
		{57,37,24,0,64,0.020833,64,0.354167,64,0.395833,72,0.4375,112,0.479167,96,0.520833,65,0.8125,64,0.854167,76,0.895833,131,0.9375,122,0.979167,14,1,14},
		{32,38,24,0,60,0.020833,60,0.0625,139,0.104167,76,0.145833,64,0.729167,64,0.8125,111,0.854167,111,0.9375,66,0.979167,64,1,64},
		{56,38,25,0,64,0.02,64,0.42,64,0.46,96,0.5,144,0.54,128,0.58,81,0.62,64,0.9,70,0.94,132,0.98,83,1,83},
		{31,39,25,0,38,0.02,38,0.06,138,0.1,92,0.14,64,0.66,64,0.7,70,0.74,100,0.78,112,0.86,68,0.98,64,1,64},
		{56,39,25,0,64,0.02,64,0.38,64,0.42,75,0.46,136,0.5,100,0.54,106,0.58,142,0.62,117,0.66,75,0.7,64,0.9,64,0.98,121,1,121},
		{30,40,25,0,24,0.02,24,0.06,136,0.1,110,0.14,64,0.66,64,0.7,70,0.74,107,0.78,110,0.82,78,0.86,64,0.98,64,1,64},
		{55,40,26,0,64,0.019231,64,0.403846,68,0.442308,131,0.480769,113,0.519231,6,0.557692,0,0.596154,44,0.634615,123,0.673077,141,0.75,68,0.788462,64,0.903846,64,0.980769,124,1,124},
		{29,41,26,0,12,0.019231,12,0.057692,122,0.096154,121,0.134615,66,0.634615,64,0.673077,67,0.711538,104,0.75,105,0.788462,71,0.826923,64,0.980769,64,1,64},
		{55,41,26,0,64,0.019231,64,0.365385,68,0.403846,124,0.442308,115,0.480769,10,0.596154,0,0.634615,5,0.711538,133,0.75,135,0.826923,65,0.903846,64,0.942308,114,0.980769,95,1,95},
		{28,42,26,0,7,0.019231,7,0.057692,110,0.096154,124,0.134615,66,0.673077,65,0.711538,102,0.75,106,0.788462,68,0.980769,64,1,64},
		{54,42,27,0,64,0.018519,64,0.314815,64,0.351852,72,0.388889,129,0.425926,118,0.462963,12,0.5,0,0.685185,0,0.722222,8,0.796296,136,0.833333,133,0.87037,109,0.907407,113,0.944444,142,0.981481,36,1,36},
		{28,43,26,0,104,0.019231,104,0.057692,134,0.096154,70,0.134615,64,0.634615,64,0.711538,113,0.75,75,0.788462,64,0.980769,64,1,64},
		{54,43,26,0,64,0.019231,64,0.288462,64,0.326923,73,0.365385,133,0.403846,121,0.442308,14,0.480769,0,0.788462,0,0.826923,18,0.865385,85,0.903846,126,0.942308,125,0.980769,53,1,53},
		{27,44,38,0,93,0.013158,93,0.039474,137,0.065789,79,0.092105,64,0.460526,64,0.486842,104,0.513158,94,0.539474,64,0.881579,64,0.907895,83,0.934211,134,0.960526,107,0.986842,12,1,12},
		{26,45,19,0,88,0.026316,88,0.078947,136,0.131579,77,0.184211,64,0.447368,64,0.5,78,0.605263,64,0.973684,71,1,71},
		{45,45,19,0,113,0.026316,113,0.078947,71,0.131579,64,0.710526,64,0.763158,66,0.868421,142,0.921053,86,0.973684,4,1,4},
		{25,46,18,0,90,0.027778,90,0.083333,140,0.138889,80,0.194444,64,0.472222,64,0.527778,87,0.583333,140,0.638889,140,0.75,68,0.972222,64,1,64},
		{43,46,19,0,64,0.026316,64,0.078947,78,0.131579,109,0.184211,64,0.763158,64,0.815789,77,0.868421,127,0.921053,137,0.973684,55,1,55},
		{23,47,19,0,4,0.026316,4,0.078947,94,0.131579,139,0.184211,85,0.236842,64,0.5,64,0.605263,142,0.657895,83,0.710526,74,0.763158,135,0.815789,139,0.921053,96,0.973684,84,1,84},
		{42,47,19,0,79,0.026316,79,0.078947,82,0.184211,124,0.236842,64,0.763158,64,0.868421,141,0.921053,110,0.973684,23,1,23},
		{22,48,18,0,13,0.027778,13,0.083333,107,0.138889,133,0.194444,78,0.25,64,0.472222,64,0.527778,66,0.583333,111,0.638889,137,0.694444,53,0.75,0,0.861111,8,0.972222,102,1,102},
		{40,48,19,0,132,0.026316,132,0.078947,142,0.289474,135,0.342105,65,0.763158,64,0.815789,70,0.868421,119,0.921053,135,0.973684,57,1,57},
		{21,49,18,0,31,0.027778,31,0.083333,128,0.138889,132,0.194444,72,0.472222,64,0.527778,70,0.583333,125,0.638889,135,0.694444,35,0.75,0,0.972222,0,1,0},
		{39,49,19,0,0,0.026316,0,0.078947,0,0.184211,21,0.236842,107,0.289474,137,0.342105,75,0.394737,64,0.763158,64,0.815789,81,0.868421,136,0.921053,126,0.973684,26,1,26},
		{20,50,18,0,67,0.027778,67,0.083333,139,0.138889,119,0.194444,71,0.25,64,0.472222,64,0.527778,78,0.583333,132,0.638889,123,0.694444,28,0.75,0,0.972222,0,1,0},
		{38,50,19,0,0,0.026316,0,0.184211,0,0.236842,85,0.289474,139,0.342105,83,0.394737,64,0.763158,64,0.868421,140,0.921053,99,0.973684,13,1,13},
		{17,51,19,0,6,0.026316,6,0.131579,126,0.184211,137,0.236842,93,0.289474,64,0.552632,64,0.657895,139,0.710526,94,0.763158,8,0.973684,0,1,0},
		{36,51,19,0,0,0.026316,0,0.236842,0,0.289474,78,0.342105,137,0.394737,81,0.447368,64,0.815789,71,0.868421,120,0.921053,137,0.973684,56,1,56},
		{10,52,22,0,6,0.022727,6,0.159091,0,0.204545,11,0.25,42,0.340909,132,0.386364,142,0.431818,114,0.477273,71,0.522727,64,0.75,68,0.795455,119,0.840909,142,0.931818,0,0.977273,0,1,0},
		{32,52,22,0,0,0.022727,0,0.295455,0,0.340909,16,0.386364,88,0.431818,141,0.477273,84,0.522727,64,0.795455,64,0.840909,79,0.886364,135,0.931818,128,0.977273,30,1,30},
		{9,53,22,0,26,0.022727,26,0.068182,132,0.113636,140,0.295455,143,0.340909,131,0.431818,75,0.477273,64,0.704545,64,0.75,90,0.795455,133,0.840909,122,0.886364,37,0.931818,0,0.977273,0,1,0},
		{31,53,22,0,0,0.022727,0,0.25,0,0.295455,21,0.386364,137,0.431818,135,0.477273,90,0.522727,64,0.795455,64,0.886364,139,0.931818,97,0.977273,11,1,11},
		{9,54,21,0,112,0.02381,112,0.071429,118,0.119048,89,0.214286,92,0.357143,64,0.642857,64,0.690476,84,0.738095,126,0.785714,140,0.833333,81,0.880952,6,0.97619,0,1,0},
		{30,54,21,0,0,0.02381,0,0.214286,0,0.261905,32,0.309524,99,0.357143,142,0.404762,129,0.5,65,0.547619,64,0.833333,70,0.880952,121,0.928571,139,0.97619,62,1,62},
		{9,55,20,0,142,0.025,142,0.075,78,0.125,64,0.525,64,0.575,65,0.675,126,0.725,143,0.775,108,0.825,26,0.875,0,0.975,0,1,0},
		{29,55,21,0,0,0.02381,0,0.166667,0,0.214286,33,0.261905,106,0.309524,142,0.357143,129,0.404762,89,0.452381,64,0.785714,64,0.833333,78,0.880952,133,0.928571,124,0.97619,27,1,27},
		{9,56,20,0,103,0.025,103,0.075,135,0.125,103,0.175,86,0.325,70,0.425,82,0.575,135,0.625,141,0.675,104,0.725,44,0.775,0,0.975,0,1,0},
		{29,56,20,0,0,0.025,0,0.075,0,0.125,40,0.175,102,0.225,142,0.275,125,0.375,64,0.775,64,0.875,140,0.925,102,0.975,12,1,12},
		{9,57,19,0,9,0.026316,9,0.078947,87,0.131579,137,0.447368,143,0.5,142,0.552632,118,0.657895,19,0.710526,0,0.973684,0,1,0},
		{28,57,19,0,0,0.026316,0,0.078947,0,0.131579,92,0.184211,143,0.236842,128,0.289474,84,0.342105,64,0.815789,66,0.868421,113,0.921053,141,0.973684,71,1,71},
		{11,58,35,0,4,0.014286,4,0.071429,44,0.128571,54,0.157143,48,0.242857,0,0.5,0,0.528571,16,0.557143,140,0.585714,88,0.614286,64,0.871429,64,0.9,78,0.928571,129,0.957143,130,0.985714,39,1,39},
		{29,59,16,0,35,0.03125,35,0.09375,133,0.15625,64,0.71875,64,0.84375,140,0.90625,102,0.96875,15,1,15},
		{29,60,14,0,9,0.035714,9,0.107143,136,0.178571,114,0.25,72,0.678571,64,0.75,67,0.821429,115,0.892857,142,0.964286,69,1,69},
		{30,61,12,0,44,0.041667,44,0.125,130,0.208333,142,0.541667,65,0.625,64,0.708333,79,0.791667,128,0.875,131,0.958333,45,1,45},
		{31,62,10,0,4,0.05,4,0.35,120,0.45,142,0.75,143,0.85,97,0.95,12,1,12},
		{35,63,4,0,21,0.125,21,0.375,59,0.625,65,0.875,33,1,33},
	} },
	Flash = { Color3.fromRGB(211, 239, 255), {
		{13,5,1,0,6,0.5,6,1,6},
		{12,6,3,0,84,0.166667,84,0.5,128,0.833333,17,1,17},
		{11,7,4,0,13,0.125,13,0.375,138,0.625,142,0.875,103,1,103},
		{11,8,5,0,50,0.1,50,0.3,139,0.5,95,0.7,140,0.9,71,1,71},
		{11,9,6,0,71,0.083333,71,0.25,130,0.416667,71,0.75,140,0.916667,56,1,56},
		{11,10,7,0,76,0.071429,76,0.214286,127,0.357143,71,0.5,71,0.642857,115,0.785714,139,0.928571,58,1,58},
		{11,11,8,0,68,0.0625,68,0.1875,132,0.3125,71,0.5625,71,0.8125,140,0.9375,71,1,71},
		{11,12,10,0,52,0.05,52,0.15,139,0.25,72,0.55,71,0.75,141,0.85,97,0.95,8,1,8},
		{11,13,11,0,27,0.045455,27,0.136364,140,0.227273,86,0.318182,71,0.590909,71,0.681818,97,0.772727,139,0.863636,118,0.954545,29,1,29},
		{12,14,12,0,127,0.041667,127,0.125,112,0.208333,71,0.541667,71,0.625,80,0.708333,124,0.791667,137,0.958333,9,1,9},
		{12,15,13,0,82,0.038462,82,0.115385,138,0.192308,74,0.653846,71,0.807692,141,0.884615,123,0.961538,34,1,34},
		{12,16,15,0,30,0.033333,30,0.1,140,0.233333,71,0.633333,71,0.7,84,0.766667,125,0.833333,139,0.9,88,0.966667,17,1,17},
		{13,17,15,0,98,0.033333,98,0.1,133,0.166667,72,0.7,71,0.833333,135,0.9,133,0.966667,65,1,65},
		{13,18,17,0,22,0.029412,22,0.088235,138,0.205882,71,0.676471,71,0.735294,74,0.852941,141,0.911765,117,0.970588,27,1,27},
		{14,19,17,0,81,0.029412,81,0.088235,136,0.147059,78,0.205882,71,0.735294,71,0.794118,89,0.852941,130,0.911765,135,0.970588,61,1,61},
		{14,20,19,0,8,0.026316,8,0.078947,124,0.131579,126,0.184211,72,0.763158,72,0.868421,140,0.921053,100,0.973684,12,1,12},
		{15,21,19,0,42,0.026316,42,0.078947,140,0.184211,71,0.763158,71,0.815789,93,0.868421,139,0.921053,115,0.973684,9,1,9},
		{13,22,22,0,21,0.022727,21,0.113636,0,0.204545,140,0.25,90,0.295455,71,0.795455,71,0.840909,85,0.886364,135,0.931818,105,0.977273,5,1,5},
		{12,23,23,0,72,0.021739,72,0.065217,140,0.108696,136,0.195652,49,0.282609,137,0.326087,86,0.369565,71,0.847826,71,0.891304,84,0.934783,137,0.978261,95,1,95},
		{12,24,24,0,132,0.020833,132,0.104167,103,0.145833,132,0.1875,141,0.3125,138,0.354167,83,0.395833,71,0.854167,71,0.9375,140,0.979167,51,1,51},
		{12,25,25,0,125,0.02,125,0.06,113,0.1,71,0.14,71,0.26,135,0.3,141,0.34,135,0.38,73,0.42,71,0.86,71,0.9,123,0.94,124,0.98,6,1,6},
		{12,26,25,0,82,0.02,82,0.06,139,0.1,72,0.26,72,0.34,109,0.38,72,0.86,71,0.9,79,0.94,139,0.98,63,1,63},
		{12,27,25,0,38,0.02,38,0.06,140,0.1,93,0.14,71,0.3,85,0.34,71,0.9,71,0.94,113,0.98,124,1,124},
		{13,28,25,0,114,0.02,114,0.06,127,0.1,71,0.18,71,0.22,92,0.26,135,0.3,123,0.38,71,0.86,71,0.9,79,0.94,140,0.98,57,1,57},
		{13,29,25,0,37,0.02,37,0.06,140,0.1,97,0.14,71,0.26,79,0.34,136,0.38,121,0.42,82,0.46,71,0.9,71,0.94,123,0.98,113,1,113},
		{14,30,25,0,85,0.02,85,0.06,137,0.1,83,0.14,71,0.26,71,0.3,84,0.34,118,0.38,135,0.46,73,0.86,71,0.94,140,0.98,19,1,19},
		{14,31,25,0,5,0.02,5,0.06,110,0.1,136,0.14,84,0.18,71,0.34,71,0.38,89,0.42,128,0.46,128,0.5,88,0.54,71,0.86,71,0.9,81,0.94,141,0.98,53,1,53},
		{15,32,24,0,14,0.020833,14,0.0625,121,0.104167,136,0.145833,82,0.1875,71,0.395833,74,0.4375,113,0.479167,136,0.5625,71,0.895833,71,0.9375,138,0.979167,76,1,76},
		{13,33,26,0,35,0.019231,35,0.057692,35,0.096154,6,0.134615,14,0.173077,111,0.211538,136,0.25,91,0.288462,71,0.480769,71,0.519231,95,0.557692,134,0.596154,112,0.634615,74,0.903846,71,0.942308,129,0.980769,90,1,90},
		{12,34,27,0,30,0.018519,30,0.055556,139,0.12963,137,0.203704,89,0.240741,132,0.277778,140,0.351852,73,0.388889,71,0.425926,74,0.5,115,0.611111,145,0.685185,129,0.87037,129,0.907407,105,0.944444,126,0.981481,95,1,95},
		{12,35,27,0,80,0.018519,80,0.055556,137,0.092593,84,0.203704,136,0.240741,141,0.314815,140,0.351852,128,0.388889,97,0.425926,136,0.462963,144,0.574074,131,0.685185,145,0.759259,130,0.907407,140,0.944444,134,0.981481,89,1,89},
		{12,36,27,0,93,0.018519,93,0.055556,128,0.092593,71,0.203704,71,0.314815,113,0.351852,140,0.388889,144,0.5,108,0.648148,111,0.685185,130,0.722222,111,0.833333,108,0.87037,110,0.907407,142,0.944444,145,0.981481,73,1,73},
		{12,37,27,0,67,0.018519,67,0.055556,140,0.092593,81,0.12963,71,0.277778,71,0.314815,90,0.351852,143,0.425926,108,0.87037,108,0.944444,148,0.981481,70,1,70},
		{12,38,28,0,12,0.017857,12,0.053571,130,0.089286,127,0.125,74,0.267857,71,0.303571,129,0.339286,135,0.375,108,0.839286,108,0.910714,146,0.946429,136,0.982143,28,1,28},
		{13,39,28,0,33,0.017857,33,0.053571,130,0.089286,124,0.125,77,0.196429,71,0.232143,88,0.267857,144,0.303571,117,0.339286,108,0.767857,108,0.803571,111,0.839286,142,0.875,114,0.946429,128,0.982143,35,1,35},
		{14,40,28,0,30,0.017857,30,0.053571,131,0.089286,135,0.125,87,0.160714,71,0.232143,141,0.267857,108,0.732143,108,0.767857,132,0.803571,138,0.839286,75,0.875,75,0.910714,128,0.946429,139,0.982143,65,1,65},
		{15,41,29,0,24,0.017241,24,0.051724,111,0.086207,140,0.12069,111,0.155172,134,0.189655,132,0.224138,108,0.637931,108,0.706897,143,0.741379,95,0.775862,71,0.844828,74,0.913793,140,0.948276,109,0.982759,45,1,45},
		{17,42,31,0,57,0.016129,57,0.048387,129,0.080645,147,0.177419,108,0.5,110,0.564516,144,0.629032,71,0.758065,71,0.790323,85,0.822581,122,0.854839,140,0.887097,127,0.919355,82,0.983871,17,1,17},
		{18,43,30,0,41,0.016667,41,0.05,144,0.15,142,0.25,117,0.316667,113,0.516667,140,0.55,97,0.583333,71,0.816667,71,0.85,83,0.916667,136,0.983333,140,1,140},
		{48,43,30,0,119,0.016667,119,0.116667,12,0.15,0,0.716667,0,0.75,8,0.816667,63,0.883333,78,0.95,48,0.983333,14,1,14},
		{18,44,31,0,55,0.016129,55,0.048387,141,0.080645,81,0.209677,143,0.403226,143,0.467742,118,0.5,82,0.532258,71,0.887097,72,0.983871,117,1,117},
		{49,44,31,0,132,0.016129,132,0.080645,139,0.241935,0,0.596774,0,0.629032,32,0.693548,135,0.725806,140,0.822581,132,0.919355,139,0.951613,105,0.983871,49,1,49},
		{18,45,32,0,67,0.015625,67,0.046875,142,0.078125,72,0.203125,73,0.296875,88,0.421875,71,0.984375,71,1,71},
		{50,45,16,0,77,0.03125,77,0.28125,139,0.34375,140,0.40625,132,0.59375,67,0.71875,46,0.84375,48,0.96875,74,1,74},
		{66,45,16,0,100,0.03125,100,0.09375,131,0.15625,140,0.21875,130,0.34375,80,0.59375,71,0.71875,93,0.84375,140,0.90625,114,0.96875,25,1,25},
		{18,46,32,0,72,0.015625,72,0.046875,139,0.078125,71,0.984375,71,1,71},
		{50,46,33,0,71,0.015152,71,0.136364,72,0.227273,121,0.287879,141,0.439394,142,0.5,125,0.590909,71,0.651515,71,0.681818,110,0.712121,79,0.742424,71,0.863636,71,0.893939,86,0.924242,131,0.954545,132,0.984848,37,1,37},
		{18,47,33,0,73,0.015152,73,0.045455,139,0.075758,71,0.984848,71,1,71},
		{51,47,33,0,71,0.015152,71,0.227273,71,0.348485,83,0.439394,71,0.5,92,0.530303,71,0.621212,71,0.651515,119,0.681818,129,0.712121,81,0.742424,71,0.863636,71,0.893939,75,0.924242,124,0.954545,136,0.984848,39,1,39},
		{18,48,33,0,73,0.015152,73,0.045455,139,0.075758,71,0.984848,71,1,71},
		{51,48,34,0,71,0.014706,71,0.426471,71,0.455882,89,0.485294,136,0.544118,71,0.632353,73,0.661765,117,0.691176,130,0.720588,81,0.75,71,0.867647,71,0.897059,73,0.926471,122,0.955882,132,0.985294,21,1,21},
		{18,49,67,0,73,0.007463,73,0.022388,139,0.037313,71,0.723881,71,0.738806,93,0.753731,136,0.783582,71,0.828358,71,0.843284,116,0.858209,104,0.873134,71,0.962687,74,0.977612,132,0.992537,96,1,96},
		{18,50,68,0,73,0.007353,73,0.022059,139,0.036765,71,0.727941,71,0.742647,95,0.757353,135,0.772059,78,0.786765,71,0.948529,71,0.963235,96,0.977941,139,0.992647,20,1,20},
		{18,51,68,0,73,0.007353,73,0.022059,139,0.036765,71,0.948529,71,0.963235,72,0.977941,138,0.992647,66,1,66},
		{18,52,68,0,73,0.007353,73,0.022059,139,0.036765,71,0.963235,71,0.977941,127,0.992647,91,1,91},
		{18,53,68,0,73,0.007353,73,0.022059,139,0.036765,71,0.963235,71,0.977941,123,0.992647,99,1,99},
		{18,54,68,0,73,0.007353,73,0.022059,144,0.051471,105,0.095588,71,0.933824,71,0.948529,81,0.977941,140,0.992647,93,1,93},
		{18,55,68,0,73,0.007353,73,0.022059,141,0.036765,108,0.066176,136,0.080882,136,0.198529,71,0.904412,71,0.919118,85,0.948529,136,0.963235,124,0.977941,139,0.992647,74,1,74},
		{18,56,68,0,73,0.007353,73,0.022059,139,0.036765,71,0.051471,71,0.169118,136,0.360294,101,0.845588,101,0.919118,136,0.963235,79,0.977941,141,0.992647,44,1,44},
		{18,57,68,0,73,0.007353,73,0.022059,139,0.036765,71,0.154412,71,0.272059,117,0.375,128,0.845588,128,0.875,120,0.919118,78,0.948529,71,0.963235,95,0.977941,139,0.992647,9,1,9},
		{18,58,67,0,69,0.007463,69,0.022388,140,0.037313,72,0.052239,71,0.962687,71,0.977612,112,0.992537,113,1,113},
		{18,59,67,0,32,0.007463,32,0.022388,140,0.052239,71,0.947761,71,0.962687,81,0.977612,137,0.992537,68,1,68},
		{19,60,66,0,89,0.007576,89,0.022727,140,0.05303,77,0.068182,71,0.916667,71,0.931818,72,0.94697,96,0.962121,137,0.977273,121,0.992424,7,1,7},
		{20,61,64,0,72,0.007812,72,0.023438,135,0.039062,140,0.085938,119,0.898438,119,0.960938,140,0.976562,101,0.992188,19,1,19},
		{21,62,61,0,9,0.008197,9,0.040984,71,0.07377,92,0.92623,92,0.959016,82,0.97541,61,0.991803,21,1,21},
	} },
}

local function watermark(card, key)
	local spec = WATERMARKS[key]
	local art = new("Frame", {Name = "AbilityWatermark", BackgroundTransparency = 1, BorderSizePixel = 0,
		AnchorPoint = Vector2.new(0.5, 0), Active = false, ZIndex = 3}, card)
	local strips = {}
	for i, p in ipairs(spec[2]) do
		local strip = new("Frame", {Name = "Strip" .. i, BackgroundColor3 = spec[1], BorderSizePixel = 0,
			Active = false, Visible = false, ZIndex = 3}, art)
		strips[i] = {frame = strip, x = p[1] / 96, y = p[2], w = p[3] / 96}
		local stops = {}
		for j = 4, #p, 2 do
			stops[#stops + 1] = NumberSequenceKeypoint.new(p[j], 1 - p[j + 1] / 255)
		end
		new("UIGradient", {Transparency = NumberSequence.new(stops)}, strip)
	end
	if key == "Kangaroo" then
		local eye = new("Frame", {Name = "RooEye", Active = false, AnchorPoint = Vector2.new(0.5, 0.5),
			Size = UDim2.fromScale(2.856 / 160, 3.4 / 108), Position = UDim2.fromScale(131.24 / 160, 31 / 108),
			ZIndex = 4, BackgroundColor3 = Color3.fromRGB(142, 53, 72), BackgroundTransparency = 0.478, BorderSizePixel = 0}, art)
		corner(eye, UDim.new(1, 0))
	end
	return art, strips
end

local function cardFrame(parent, d, index)
	local c = { d = d, material = ENAMEL[d.name] }
	local m = c.material
	local slot = new("Frame", { Name = d.name, BackgroundTransparency = 1, AnchorPoint = Vector2.new(0.5, 0.5) }, parent)
	c.slot = slot
	local pop = new("UIScale", { Scale = 0 }, slot) -- intro pop
	c.pop = pop
	-- lift: the card moves up a touch when selected / hovered
	local lift = new("Frame", { Name = "Lift", BackgroundTransparency = 1, AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.fromScale(1, 1) }, slot)
	c.lift = lift
	local hs = new("UIScale", { Scale = 1 }, lift)
	c.hoverScale = hs
	-- drop shadow
	local shadow = new("Frame", { Name = "Shadow", BackgroundColor3 = INK, BackgroundTransparency = 0.48,
		Position = UDim2.new(0, 0, 0, 7), Size = UDim2.fromScale(1, 1), ZIndex = 1 }, lift)
	corner(shadow, UDim.new(0, 20))
	-- One full-bleed poster. The footer is the same surface, not another card.
	local card = new("Frame", { Name = "Card", BackgroundColor3 = WHITE, Size = UDim2.fromScale(1, 1), ZIndex = 2,
		ClipsDescendants = true, BorderSizePixel = 0 }, lift)
	corner(card, UDim.new(0, 20))
	stroke(card, 4, CARD_INK)
	local wash = grad(card, m[2], m[1], 90)
	wash.Color = ColorSequence.new({ ColorSequenceKeypoint.new(0, m[2]),
		ColorSequenceKeypoint.new(0.33, m[2]:Lerp(m[3], 0.19)), ColorSequenceKeypoint.new(0.71, m[1]),
		ColorSequenceKeypoint.new(1, m[1]:Lerp(CARD_INK, 0.18)) })
	local lipLine = new("Frame", { Name = "PosterRim", BackgroundTransparency = 1,
		Position = UDim2.fromOffset(4, 4), Size = UDim2.new(1, -8, 1, -8), ZIndex = 3, BorderSizePixel = 0 }, card)
	corner(lipLine, UDim.new(0, 16))
	stroke(lipLine, 1.5, m[3]).Transparency = 0.68
	c.watermark, c.watermarkStrips = watermark(card, d.name)
	-- the avatar
	local avatarBox = new("Frame", { Name = "AvatarBox", BackgroundTransparency = 1, AnchorPoint = Vector2.new(0.5, 0),
		Position = UDim2.fromScale(0.5, 0.075), Size = UDim2.fromScale(0.90, 0.5), ZIndex = 5 }, card)
	c.avatarBox = avatarBox
	-- name + line
	local nameL = text(card, { Name = "BlessingName", Text = string.upper(d.name), AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.fromScale(0.5, 0.565), Size = UDim2.fromScale(0.9, 0.1), ZIndex = 8 })
	maxText(nameL, 46, 14)
	stroke(nameL, 2.8, CARD_INK, Enum.ApplyStrokeMode.Contextual)
	c.nameL = nameL
	local lineL = text(card, { Name = "Line", Text = d.line, AnchorPoint = Vector2.new(0.5, 0.5), TextColor3 = m[4],
		Position = UDim2.fromScale(0.5, 0.645), Size = UDim2.fromScale(0.88, 0.06), ZIndex = 8 })
	stroke(lineL, 1.35, m[1]:Lerp(CARD_INK, 0.45), Enum.ApplyStrokeMode.Contextual)
	lineL.TextWrapped = true
	maxText(lineL, 22, 11)
	c.lineL = lineL
	-- stat bars
	local stats = new("Frame", { Name = "Stats", BackgroundTransparency = 1, AnchorPoint = Vector2.new(0.5, 0),
		Position = UDim2.fromScale(0.5, 0.69), Size = UDim2.fromScale(0.84, 0.15), ZIndex = 7 }, card)
	c.stats = stats
	c.fills = {}
	for si, sname in ipairs(STAT_NAMES) do
		local row = new("Frame", { Name = sname, BackgroundTransparency = 1, Position = UDim2.fromScale(0, (si - 1) / 3), Size = UDim2.fromScale(1, 1 / 3), ZIndex = 7 }, stats)
		local sl = text(row, { Text = sname, TextXAlignment = Enum.TextXAlignment.Left, Size = UDim2.fromScale(0.36, 0.78),
			AnchorPoint = Vector2.new(0, 0.5), Position = UDim2.fromScale(0, 0.5), TextColor3 = m[4], ZIndex = 8 })
		maxText(sl, 16, 7)
		local track = new("Frame", { BackgroundColor3 = m[5], BackgroundTransparency = 0.82, AnchorPoint = Vector2.new(0, 0.5),
			Position = UDim2.fromScale(0.4, 0.5), Size = UDim2.fromScale(0.6, 0.42), ZIndex = 8 }, row)
		corner(track, UDim.new(1, 0))
		local fill = new("Frame", { BackgroundColor3 = WHITE, Size = UDim2.fromScale(0, 1), ZIndex = 9 }, track)
		corner(fill, UDim.new(1, 0))
		grad(fill, m[3], m[5], 0)
		c.fills[si] = { fill = fill, v = d.stats[si] }
	end
	-- CHOOSE button: the face frame carries this script's scales (the game's button polish owns the button's own UIScale)
	-- v(Nov 9 phone layouts p2): on a landscape phone the 0.105-tall button was ~24 px; phones get a 0.15-tall one (~35 px)
	-- in the empty band under the description. PC / tablet / console unchanged.
	local bw = new("Frame", { Name = "ChooseWrap", BackgroundTransparency = 1, AnchorPoint = Vector2.new(0.5, 1),
		Position = UDim2.fromScale(0.5, 0.965), Size = UDim2.fromScale(0.78, 0.125), ZIndex = 9 }, card)
	c.btnWrap = bw
	local bwScale = new("UIScale", { Scale = 1 }, bw)
	local btnDrop = new("Frame", { BackgroundColor3 = CARD_INK, Position = UDim2.new(0, 0, 0, 4), Size = UDim2.fromScale(1, 1), ZIndex = 9 }, bw)
	corner(btnDrop, UDim.new(0, 13))
	local btn = new("TextButton", { Name = "Choose", Text = "", AutoButtonColor = false, BackgroundColor3 = WHITE,
		Size = UDim2.fromScale(1, 1), ZIndex = 10 }, bw)
	corner(btn, UDim.new(0, 13))
	stroke(btn, 2.5, CARD_INK)
	c.btnGrad = grad(btn, CHOOSE_TOP, CHOOSE_BOTTOM, 90)
	local lip = new("Frame", { Name = "Lip", BackgroundColor3 = WHITE, BackgroundTransparency = 0.55, BorderSizePixel = 0,
		Position = UDim2.fromOffset(6, 4), Size = UDim2.new(1, -12, 0, 4), ZIndex = 11 }, btn)
	corner(lip, UDim.new(1, 0))
	local bl = text(btn, { Name = "Label", Text = "CHOOSE", TextColor3 = INK, Size = UDim2.fromScale(0.86, 0.61), AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.fromScale(0.5, 0.5), ZIndex = 11 })
	maxText(bl, 29, 9)
	
	c.btnLabel = bl
	c.btn = btn
	-- selected ring + dim shade
	local ring = new("Frame", { Name = "Ring", BackgroundTransparency = 1, Size = UDim2.fromScale(1, 1), ZIndex = 12 }, lift)
	corner(ring, UDim.new(0, 20))
	c.ring = stroke(ring, 0, GOLD)
	c.ring.Transparency = 1
	local shade = new("Frame", { Name = "Shade", BackgroundColor3 = hex("12233F"), BackgroundTransparency = 1,
		Size = UDim2.fromScale(1, 1), ZIndex = 13, Active = false }, lift)
	corner(shade, UDim.new(0, 20))
	c.shade = shade
	-- tap anywhere on the card = select it (the button confirms)
	card.Active = true -- tap anywhere on the card selects it (InputBegan below); the CHOOSE button on top confirms
	local function press()
		bwScale.Scale = 0.92
		tween(bwScale, 0.18, { Scale = 1 }, Enum.EasingStyle.Back)
	end
	local function choose(confirmTap)
		if sending or finished then return end
		if selected == d.name and confirmTap then
			press()
			sfx("Click", 0.6)
			c.onConfirm()
			return
		end
		selected = d.name
		sfx("Click", 0.5)
		refresh()
	end
	btn.Activated:Connect(function() choose(true) end)
	card.InputBegan:Connect(function(io)
		if io.UserInputType ~= Enum.UserInputType.MouseButton1 and io.UserInputType ~= Enum.UserInputType.Touch then return end
		-- a press on the CHOOSE button is the button's (its Activated confirms); only the rest of the card selects
		local p, bp, bs = io.Position, bw.AbsolutePosition, bw.AbsoluteSize
		local inset = GuiService:GetGuiInset()
		for _, q in ipairs({ Vector2.new(p.X, p.Y), Vector2.new(p.X, p.Y) + inset }) do
			if q.X >= bp.X - 6 and q.X <= bp.X + bs.X + 6 and q.Y >= bp.Y - 6 and q.Y <= bp.Y + bs.Y + 10 then return end
		end
		choose(false)
	end)
	local function setHover(on)
		hover[d.name] = on
		tween(hs, 0.18, { Scale = on and 1.035 or 1 })
		tween(bodyStroke, 0.18, { Thickness = on and 4.5 or 3 })
	end
	for _, o in ipairs({ card }) do
		o.MouseEnter:Connect(function() setHover(true) end)
		o.MouseLeave:Connect(function() setHover(false) end)
	end
	-- the avatar is built after the card is on screen (needs a real size for the framing)
	c.buildAvatar = function()
		local step = buildAvatar(avatarBox, d, 6)
		if step then steppers[d.name] = step end
	end
	c.index = index
	return c
end

local function closePicker(onDone)
	finished = true
	local root = gui and gui:FindFirstChild("Root")
	if not root then if onDone then onDone() end return end
	-- v821: no white fade over the world: the cards shrink out and the text fades
	for _, c in ipairs(cardsUI) do pcall(function() tween(c.pop, 0.35, { Scale = 0 }, Enum.EasingStyle.Back, Enum.EasingDirection.In) end) end
	for _, n in ipairs({ "Title", "Sub" }) do
		local o = root:FindFirstChild(n)
		if o then tween(o, 0.35, { TextTransparency = 1 }) end
	end
	for _, n in ipairs({ "TopShade", "BottomShade", "Sweep" }) do
		local o = root:FindFirstChild(n)
		if o then tween(o, 0.4, { BackgroundTransparency = 1 }) end
	end
	task.delay(0.5, function()
		pcall(function() RunService:UnbindFromRenderStep("StarterPickSpin") end)
		if gui then gui:Destroy() gui = nil end
		cardsUI = {}
		steppers = {}
		unlock()
		if onDone then onDone() end
	end)
end

local showHint -- below

local function celebrate(name)
	settled = true
	local root = gui and gui:FindFirstChild("Root")
	if not root then return end
	local W = root.AbsoluteSize.X
	for _, c in ipairs(cardsUI) do
		if c.d.name == name then
			tween(c.slot, 0.55, { Position = UDim2.fromOffset(W / 2, c.slot.Position.Y.Offset) }, Enum.EasingStyle.Quint)
			tween(c.pop, 0.55, { Scale = 1.12 }, Enum.EasingStyle.Back)
			tween(c.ring, 0.2, { Transparency = 0, Thickness = 6 })
			tween(c.shade, 0.2, { BackgroundTransparency = 1 })
			c.btnLabel.Text = "YOURS!"
			c.btnGrad.Color = ColorSequence.new(hex("FFB347"), hex("F08A24"))
		else
			tween(c.pop, 0.35, { Scale = 0 }, Enum.EasingStyle.Back, Enum.EasingDirection.In)
		end
	end
	root.Title.Text = string.upper(name) .. " IS YOURS!"
	setSub("Your first blessing. Roll for more anytime!", hex("FFDC91"))
	-- A single card lift + gold rim is the receipt. No full-world flash.
	sfx("Equip", 0.7)
end

local function confirm(name)
	if sending or finished then return end
	local rf = RS:FindFirstChild("StarterPick") or RS:WaitForChild("StarterPick", 5)
	if not rf then setSub("Try again in a sec!", hex("FF7A7A")) return end
	sending = true
	refresh()
	local ok, res = pcall(function() return rf:InvokeServer(name) end)
	sending = false
	if ok and type(res) == "table" and res.ok then
		celebrate(res.pick or name)
		task.delay(2.0, function() closePicker(function() task.delay(0.35, showHint) end) end)
	elseif ok and type(res) == "table" and res.why == "done" then
		-- already settled on the server (another tab / a retry): just close
		if res.pick then celebrate(res.pick) task.delay(1.6, function() closePicker(function() task.delay(0.35, showHint) end) end)
		else closePicker() end
	elseif ok and type(res) == "table" and res.why == "round" then
		closePicker() -- they joined mid-round; the picker comes back after it
		finished = false
	else
		setSub("Try again in a sec!", hex("FF7A7A"))
		refresh()
		task.delay(2.5, function() if not sending and not finished then setSub(SUB) end end)
	end
end

local function build()
	if gui then return end
	finished, sending, selected, settled = false, false, nil, false
	gui = new("ScreenGui", { Name = "StarterPickGui", ResetOnSpawn = false, IgnoreGuiInset = true, DisplayOrder = 1000,
		ZIndexBehavior = Enum.ZIndexBehavior.Sibling, Enabled = true })
	local root = new("Frame", { Name = "Root", BackgroundTransparency = 1, Size = UDim2.fromScale(1, 1) }, gui)
	-- backdrop: eats every tap, deep navy-violet wash over the blurred world
	-- (a Frame, not a button: the game's button polish would spring a button's scale on hover)
	-- v821: fully transparent (the world stays visible); it only eats taps
	local back = new("Frame", { Name = "Backdrop", Active = true, BackgroundColor3 = INK, BackgroundTransparency = 1,
		Size = UDim2.fromScale(1, 1), ZIndex = 0 }, root)
	-- v821: a light navy shade at the top and bottom edges only, so the title and the buttons read over a bright sky / water
	local topShade = new("Frame", { Name = "TopShade", BackgroundColor3 = INK, BackgroundTransparency = 0, BorderSizePixel = 0,
		Size = UDim2.fromScale(1, 0.3), ZIndex = 0, Active = false }, root)
	local tg = grad(topShade, INK, INK, 90)
	tg.Transparency = NumberSequence.new(0.55, 1)
	local botShade = new("Frame", { Name = "BottomShade", BackgroundColor3 = INK, BackgroundTransparency = 0, BorderSizePixel = 0,
		AnchorPoint = Vector2.new(0, 1), Position = UDim2.fromScale(0, 1), Size = UDim2.fromScale(1, 0.22), ZIndex = 0, Active = false }, root)
	local bgr = grad(botShade, INK, INK, 90)
	bgr.Transparency = NumberSequence.new(1, 0.65)
	-- title + subtitle
	-- v821: drop shadows (synced to the title/sub every frame below) + strokes, so both read over the world
	local titleShadow = text(root, { Name = "TitleShadow", Text = TITLE, AnchorPoint = Vector2.new(0.5, 0), ZIndex = 19,
		TextColor3 = INK, TextTransparency = 1 })
	maxText(titleShadow, 64, 14)
	local subShadow = text(root, { Name = "SubShadow", Text = SUB, AnchorPoint = Vector2.new(0.5, 0), ZIndex = 19,
		TextColor3 = INK, TextTransparency = 1 })
	maxText(subShadow, 26, 9)
	local title = text(root, { Name = "Title", Text = TITLE, AnchorPoint = Vector2.new(0.5, 0), ZIndex = 20 })
	maxText(title, 64, 14)
	title.TextColor3 = LABEL_LIGHT
	stroke(title, 3, hex("11192C"), Enum.ApplyStrokeMode.Contextual)
	local sub = text(root, { Name = "Sub", Text = SUB, AnchorPoint = Vector2.new(0.5, 0), TextColor3 = LABEL_LIGHT, ZIndex = 20 })
	maxText(sub, 26, 9)
	stroke(sub, 1.6, hex("11192C"), Enum.ApplyStrokeMode.Contextual)
	-- cards
	local holder = new("Frame", { Name = "Cards", BackgroundTransparency = 1, Size = UDim2.fromScale(1, 1), ZIndex = 2 }, root)
	for i, d in ipairs(CARDS) do
		local c = cardFrame(holder, d, i)
		c.onConfirm = function() task.spawn(confirm, d.name) end
		table.insert(cardsUI, c)
	end
	new("Frame", { Name = "Fade", BackgroundColor3 = WHITE, BackgroundTransparency = 1, Size = UDim2.fromScale(1, 1), ZIndex = 50, Active = false }, root)
	lockDown(gui)
	gui.Parent = pg
	root:GetPropertyChangedSignal("AbsoluteSize"):Connect(layout)
	layout()
	refresh()
	-- intro: title drops in, cards pop in one by one (Tank, Kangaroo, Flash), stat bars fill
	title.Position = title.Position - UDim2.fromOffset(0, 30)
	title.TextTransparency = 1
	sub.TextTransparency = 1
	local tpos = title.Position + UDim2.fromOffset(0, 30)
	tween(title, 0.5, { Position = tpos, TextTransparency = 0 }, Enum.EasingStyle.Back)
	tween(sub, 0.5, { TextTransparency = 0 })
	for i, c in ipairs(cardsUI) do
		task.delay(0.15 + 0.12 * i, function()
			if not gui then return end
			tween(c.pop, 0.45, { Scale = 1 }, Enum.EasingStyle.Back)
			task.delay(0.35, function()
				for _, f in ipairs(c.fills) do tween(f.fill, 0.6, { Size = UDim2.fromScale(math.max(0.06, f.v), 1) }, Enum.EasingStyle.Quint) end
			end)
		end)
	end
	sfx("Open", 0.5)
	task.delay(0.05, function()
		for _, c in ipairs(cardsUI) do task.spawn(c.buildAvatar) end
	end)
	RunService:BindToRenderStep("StarterPickSpin", Enum.RenderPriority.Last.Value, function(dt)
		if not gui then return end
		for _, c in ipairs(cardsUI) do
			local st = steppers[c.d.name]
			if st then st(dt, (hover[c.d.name] or selected == c.d.name) and 2.2 or 1) end

		end
		for _, pair in ipairs({ { titleShadow, title, 3, 4 }, { subShadow, sub, 2, 2 } }) do
			local sh, src = pair[1], pair[2]
			if src.Parent then
				sh.Size = src.Size
				sh.Position = src.Position + UDim2.fromOffset(pair[3], pair[4])
				sh.Text = src.Text
				sh.TextTransparency = 0.55 + 0.45 * src.TextTransparency
			end
		end
	end)
end

-- ===== the reminder: "You can get new blessings by rolling!" + an arrow at the Roll button =====
local function findRollButton()
	local hud = pg:FindFirstChild("HUD")
	if hud then
		for _, d in ipairs(hud:GetDescendants()) do
			if d:IsA("LocalScript") and d.Name == "OpenRoll" and d.Parent and d.Parent:IsA("GuiButton") then return d.Parent, hud end
		end
	end
	for _, g in ipairs(pg:GetChildren()) do
		if g:IsA("ScreenGui") then
			for _, d in ipairs(g:GetDescendants()) do
				if d:IsA("TextLabel") and d.Name == "IconLabel" and string.lower(d.Text) == "roll" and d.Parent and d.Parent:IsA("GuiButton") then
					return d.Parent, g
				end
			end
		end
	end
	return nil
end

local function shown(o)
	local x = o
	while x and x ~= pg do
		if x:IsA("GuiObject") and not x.Visible then return false end
		if x:IsA("ScreenGui") and not x.Enabled then return false end
		x = x.Parent
	end
	return true
end

function showHint()
	if player:GetAttribute("InRound") == true then return end
	local hint = new("ScreenGui", { Name = "StarterRollHint", ResetOnSpawn = false, IgnoreGuiInset = true, DisplayOrder = 900,
		ZIndexBehavior = Enum.ZIndexBehavior.Sibling })
	local btn = findRollButton()
	local toastWrap = new("Frame", { Name = "ToastWrap", BackgroundTransparency = 1, AnchorPoint = Vector2.new(0, 0.5), ZIndex = 5 }, hint)
	local tscale = new("UIScale", { Scale = 0 }, toastWrap)
	local toast = new("TextButton", { Name = "Toast", Text = "", AutoButtonColor = false, BackgroundColor3 = WHITE,
		Size = UDim2.fromScale(1, 1), ZIndex = 6 }, toastWrap)
	corner(toast, UDim.new(0, 16))
	local ts = stroke(toast, 3, WHITE)
	ts.Color = GOLD
	local tw = new("Frame", { BackgroundColor3 = WHITE, Size = UDim2.fromScale(1, 1), ZIndex = 6, BorderSizePixel = 0 }, toast)
	corner(tw, UDim.new(0, 16))
	local twg = grad(tw, hex("244565"), hex("354078"), 12)
	twg.Transparency = NumberSequence.new(0)
	local l1 = text(toast, { Name = "Msg", Text = HINT_TEXT, Position = UDim2.fromScale(0.04, 0.08), Size = UDim2.fromScale(0.92, 0.54), ZIndex = 8 })
	maxText(l1, 34, 12)
	l1.TextColor3 = LABEL_LIGHT
	-- Nov 10 journey QA (task b069d3e3): the sub line names the player's own input (it said "Tap Roll" on PC and on a controller too)
	local hintSub = HINT_SUB
	pcall(function()
		local UIS, GS = game:GetService("UserInputService"), game:GetService("GuiService")
		local con = false
		pcall(function() con = require(RS:WaitForChild("DeviceProfile", 2)).IsConsole == true end)
		if con or (UIS.GamepadEnabled and (GS:IsTenFootInterface() or tostring(UIS:GetLastInputType()):find("Gamepad"))) then
			hintSub = "Open Roll to try your luck"
		elseif UIS.MouseEnabled and UIS.KeyboardEnabled then
			hintSub = "Click Roll to try your luck"
		end
	end)
	local l2 = text(toast, { Name = "Msg2", Text = hintSub, Position = UDim2.fromScale(0.08, 0.64), Size = UDim2.fromScale(0.84, 0.28),
		TextColor3 = hex("C7DDF4"), ZIndex = 8 })
	maxText(l2, 20, 8)
	-- arrow: a shaft + a two-bar head, all in one frame that points at the button
	local arrow = new("Frame", { Name = "Arrow", BackgroundTransparency = 1, AnchorPoint = Vector2.new(0.5, 0.5), ZIndex = 9, Visible = false }, hint)
	local function bar(props)
		local b = new("Frame", { BackgroundColor3 = GOLD, BorderSizePixel = 0, AnchorPoint = Vector2.new(0.5, 0.5), ZIndex = 10 }, arrow)
		for k, v in pairs(props) do b[k] = v end
		corner(b, UDim.new(1, 0))
		stroke(b, 2.5, INK)
		return b
	end
	-- the arrow is drawn pointing LEFT (tip at x = 0); Rotation turns it toward the button
	bar({ Position = UDim2.fromScale(0.55, 0.5), Size = UDim2.fromScale(0.85, 0.2) })
	bar({ Position = UDim2.fromScale(0.2, 0.33), Size = UDim2.fromScale(0.42, 0.2), Rotation = -38 })
	bar({ Position = UDim2.fromScale(0.2, 0.67), Size = UDim2.fromScale(0.42, 0.2), Rotation = 38 })
	-- pulsing ring around the button
	local ring = new("Frame", { Name = "Ring", BackgroundTransparency = 1, AnchorPoint = Vector2.new(0.5, 0.5), ZIndex = 4, Visible = false }, hint)
	corner(ring, UDim.new(0, 18))
	local rs = stroke(ring, 5, GOLD)
	hint.Parent = pg
	tween(tscale, 0.4, { Scale = 1 }, Enum.EasingStyle.Back)
	sfx("Open", 0.4)
	local gone = false
	local conns = {}
	local function dismiss()
		if gone then return end
		gone = true
		for _, c in ipairs(conns) do c:Disconnect() end
		pcall(function() RunService:UnbindFromRenderStep("StarterRollHint") end)
		tween(tscale, 0.25, { Scale = 0 }, Enum.EasingStyle.Back, Enum.EasingDirection.In)
		tween(rs, 0.25, { Transparency = 1 })
		for _, b in ipairs(arrow:GetChildren()) do
			if b:IsA("Frame") then tween(b, 0.2, { BackgroundTransparency = 1 }) local s = b:FindFirstChildOfClass("UIStroke") if s then tween(s, 0.2, { Transparency = 1 }) end end
		end
		task.delay(0.3, function() hint:Destroy() end)
	end
	table.insert(conns, toast.Activated:Connect(dismiss))
	local rollUI = pg:FindFirstChild("RollUI")
	if rollUI then table.insert(conns, rollUI:GetPropertyChangedSignal("Enabled"):Connect(function() if rollUI.Enabled then dismiss() end end)) end
	table.insert(conns, player:GetAttributeChangedSignal("InRound"):Connect(function() if player:GetAttribute("InRound") == true then dismiss() end end))
	task.delay(HINT_TIME, dismiss)
	local t0 = os.clock()
	RunService:BindToRenderStep("StarterRollHint", Enum.RenderPriority.Last.Value, function()
		if gone then return end
		local t = os.clock() - t0
		local VW, VH = hint.AbsoluteSize.X, hint.AbsoluteSize.Y
		local phone = VH < 520 or VW < 700
		local tw_, th_ = math.clamp(VW * (phone and 0.46 or 0.38), 270, 520), math.clamp(VH * (phone and 0.18 or 0.14), 66, 120)
		local okB = btn and btn.Parent and shown(btn) and btn.AbsoluteSize.X > 4
		if okB then
			-- AbsolutePosition is one screen-wide system for every ScreenGui; this gui's own origin is hint.AbsolutePosition
			local bp, bs = btn.AbsolutePosition - hint.AbsolutePosition, btn.AbsoluteSize
			local bc = bp + bs / 2
			local alen = math.clamp(math.min(VW, VH) * 0.11, 44, 90)
			local gap = 10
			-- toast beside the button, on the side with more room
			local right = bc.X < VW / 2
			local tx = right and (bp.X + bs.X + gap * 2 + alen) or (bp.X - gap * 2 - alen - tw_)
			local ty = math.clamp(bc.Y, th_ / 2 + 6, VH - th_ / 2 - 6)
			toastWrap.Position = UDim2.fromOffset(tx, ty)
			toastWrap.Size = UDim2.fromOffset(tw_, th_)
			-- arrow between toast edge and button edge, bobbing toward the button
			local from = Vector2.new(right and tx - gap or tx + tw_ + gap, ty)
			local to = Vector2.new(right and bp.X + bs.X + gap or bp.X - gap, bc.Y)
			local dir = to - from
			local len = math.max(dir.Magnitude, 30)
			local bob = 0
			local mid = from + dir * 0.5 + (dir.Magnitude > 0 and dir.Unit or Vector2.new(-1, 0)) * (bob * 8)
			arrow.Visible = true
			arrow.Position = UDim2.fromOffset(mid.X, mid.Y)
			arrow.Size = UDim2.fromOffset(len, math.clamp(len * 0.55, 22, 44))
			arrow.Rotation = math.deg(math.atan2(dir.Y, dir.X)) + 180
			ring.Visible = true
			local pulse = 1
			ring.Position = UDim2.fromOffset(bc.X, bc.Y)
			ring.Size = UDim2.fromOffset(bs.X * 1.2 * pulse, bs.Y * 1.2 * pulse)
			rs.Transparency = 0.20
		else
			arrow.Visible = false
			ring.Visible = false
			toastWrap.Position = UDim2.fromOffset(VW / 2 - tw_ / 2, VH * 0.2)
			toastWrap.Size = UDim2.fromOffset(tw_, th_)
		end
	end)
end

-- ===== when to show it =====
local loadGateOpen = player:GetAttribute("SOPLoadingDone") == true
local update
local function openLoadGate()
	if loadGateOpen then return end
	loadGateOpen = true
	if update then update() end
end
player:GetAttributeChangedSignal("SOPLoadingDone"):Connect(function()
	if player:GetAttribute("SOPLoadingDone") == true then openLoadGate() end
end)
if not loadGateOpen then task.delay(LOAD_WAIT_MAX, openLoadGate) end
function update()
	local need = player:GetAttribute("StarterPickNeeded") == true
	local inRound = player:GetAttribute("InRound") == true
	if need and loadGateOpen and not inRound and not gui then
		build()
		-- v(Nov 9 console pass): with a controller / on a console, the selection lands on the first CHOOSE button when the
		-- picker opens (no B close: a starter has to be picked). Nothing changes for mouse, keyboard or touch.
		task.delay(0.9, function()
			pcall(function()
				local UIS, GS = game:GetService("UserInputService"), game:GetService("GuiService")
				local con = false
				pcall(function() con = require(game:GetService("ReplicatedStorage"):WaitForChild("DeviceProfile", 5)).IsConsole == true end)
				if not gui then return end
				if not (con or (UIS.GamepadEnabled and (GS:IsTenFootInterface() or tostring(UIS:GetLastInputType()):find("Gamepad")))) then return end
				local best, bx = nil, math.huge
				for _, d in ipairs(gui:GetDescendants()) do
					if d:IsA("GuiButton") and d.Name == "Choose" and d.Visible and d.AbsolutePosition.X < bx then best, bx = d, d.AbsolutePosition.X end
				end
				if best then GS.SelectedObject = best end
			end)
		end)
	elseif gui and not need and not finished and not sending and not settled and not inRound
		and player:GetAttribute("StarterPickState") == "auto" and type(player:GetAttribute("StarterBlessing")) == "string" then
		-- v820: the server auto-assigned a starter (no answer in time): show it as theirs, then close like a normal pick
		celebrate(player:GetAttribute("StarterBlessing"))
		task.delay(2.0, function() closePicker(function() task.delay(0.35, showHint) end) end)
	elseif gui and not finished and not sending and not settled and (inRound or not need) then
		-- a round took them (joined mid-round) or the server settled it elsewhere: close; it comes back if still needed
		closePicker()
		finished = false
	end
end
player:GetAttributeChangedSignal("StarterPickNeeded"):Connect(update)
player:GetAttributeChangedSignal("InRound"):Connect(update)
update()

-- ===== the one-time first-round line (from v1) =====
-- RoundSystem sets InRound and then RoundsPlayed + 1 at round start, so in a player's first round ever RoundsPlayed is 1.
local lineShown = false
local function showLine()
	-- No automatic first-round tutorial line. Starter selection itself is unchanged.
	if true then return end
	if lineShown or player:GetAttribute("InRound") ~= true then return end
	if player:GetAttribute("DataLoaded") ~= true then return end
	if (tonumber(player:GetAttribute("RoundsPlayed")) or 0) > 1 then return end
	-- Nov 10 journey QA (task b069d3e3): while the new-player tutorial runs, its "LAST ONE STANDING WINS!" card already says this;
	-- the two used to show at the same moment, stacked (same message twice). Switch: ReplicatedStorage.OnePopupAtATime false = old.
	do
		local q = RS:FindFirstChild("OnePopupAtATime")
		local tf = RS:FindFirstChild("NewPlayerTutorial")
		local qOn = not (q and q:IsA("BoolValue") and q.Value == false)
		if qOn and tf and tf:IsA("BoolValue") and tf.Value == true and player:GetAttribute("SOPTutorialDone") == false then
			lineShown = true
			return
		end
	end
	lineShown = true
	local g = new("ScreenGui", { Name = "FirstRoundLine", ResetOnSpawn = false, IgnoreGuiInset = true, DisplayOrder = 60 })
	local cam = workspace.CurrentCamera
	local vp = cam and cam.ViewportSize or Vector2.new(844, 390)
	local tsz = math.floor(math.max(20, math.min(34, vp.Y * 0.06)))
	local box = new("TextLabel", { Name = "Line", AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.new(0.5, 0, 0.2, 0),
		Size = UDim2.fromOffset(math.min(vp.X - 24, tsz * 15), tsz + 22), BackgroundColor3 = WHITE, Font = FONT, TextColor3 = INK,
		TextSize = tsz, Text = L.FIRST_ROUND_LINE or "Last one on a pillar wins!", TextWrapped = true }, g)
	corner(box, UDim.new(0, 12))
	local st = stroke(box, 4, INK)
	g.Parent = pg
	task.delay(3.5, function()
		pcall(function()
			tween(box, 0.4, { BackgroundTransparency = 1, TextTransparency = 1 })
			tween(st, 0.4, { Transparency = 1 })
		end)
		task.wait(0.45)
		g:Destroy()
	end)
end
player:GetAttributeChangedSignal("InRound"):Connect(function()
	if player:GetAttribute("InRound") == true then task.delay(1.5, showLine) end
end)
````

## s0574-part-1

Path: `StarterPlayer/StarterPlayerScripts/SwimmerDashClient.client.lua`

Class: LocalScript. Source line 1; part 1 of 1. Full script SHA-256: `47f69d189cf2f5dd47341dbfa5b6286e986c390f99a480c8c09a7aa3ee69b455`.

````lua
-- SwimmerDashClient (Tab, SOP Test, Oct 23 2026): the Swimmer's own side of her "Water Dash" blessing (SwimmerDashServer).
-- * Sends where her camera looks while she is in the water (the dash goes that way; the server only trusts it as a direction).
-- * JUMP in the water (Space / the phone's jump button / controller A) = the dolphin hop out of the sea (WaterDeath holds a Swimmer
--   in its band under the surface, so a normal jump never got her out).
-- * Her own camera: an FOV kick + a small shake on the breach, a settle on landing, a short whoosh in the swirl.
-- Looks/feel only; KitAbilityUI / SOPActionHUD (the button + cooldown) are untouched.
-- v522 (Tab, Oct 27 2026): the dash ends in a real physics LAUNCH straight up (SwimmerDashServer gives her a velocity, simulates the
-- rise and hands her body back to this client above the capitals: "air"). Here: (1) if the hand-off lost the launch speed (her body still slow when it should be rising), put the
-- launch speed back as gravity would have it by now (once; never adds height beyond the server's number); (2) on the way back
-- down into the sea, cap the dive speed at 70 studs/s so she does not punch deep under the swim band. Steering in the air is the
-- normal Roblox air control (nothing here moves her). (3) While she flies her Swimming state is off (a body left in Swimming hovers
-- in the air); it is switched back on when she lands, is back in the sea or dies.
local Players = game:GetService("Players")
local RS = game:GetService("ReplicatedStorage")
local UIS = game:GetService("UserInputService")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")
local player = Players.LocalPlayer
local ev = RS:WaitForChild("SwimmerDashEvent", 30)
if not ev then return end
local cam = workspace.CurrentCamera
print("[SwimmerDash] client v522 ready")

local WATER_Y, WATER_MARGIN = -1, 2
local kp, kpLook = nil, 0
local function waterLine()
	if (kp == nil or kp.Parent == nil) and os.clock() >= kpLook then
		kpLook = os.clock() + 2
		local arena = workspace:FindFirstChild("Arena")
		local wc = arena and arena:FindFirstChild("WaterController")
		kp = wc and wc:FindFirstChild("KillPlane")
	end
	local y = WATER_Y
	if kp and kp.Parent and kp.Position.Y > 0 then y = math.max(y, kp.Position.Y - 1) end
	return y, y > WATER_Y + 0.5
end
local function mine()
	if player:GetAttribute("CurrentKit") ~= "Swimmer" or player:GetAttribute("InRound") ~= true then return nil end
	if player:GetAttribute("Drowning") == true then return nil end
	local char = player.Character
	local root = char and char:FindFirstChild("HumanoidRootPart")
	local hum = char and char:FindFirstChildOfClass("Humanoid")
	if not root or not hum or hum.Health <= 0 then return nil end
	return char, root, hum
end
local function inWater(root)
	local y, risen = waterLine()
	if risen then return root.Position.Y < y + 2.6 end
	return root.Position.Y < WATER_Y + WATER_MARGIN
end
local function aimVec()
	cam = workspace.CurrentCamera or cam
	local lv = cam and cam.CFrame.LookVector or Vector3.new(0, 0, -1)
	return Vector3.new(lv.X, 0, lv.Z)
end

-- the aim: ~8 times a second while she is in the water (and only when it moved), so the press always has a fresh one
local lastSent, lastAt = nil, 0
task.spawn(function()
	while true do
		task.wait(0.12)
		local char, root = mine()
		if char and inWater(root) then
			local a = aimVec()
			if a.Magnitude > 0.05 then
				a = a.Unit
				if lastSent == nil or a:Dot(lastSent) < 0.995 or os.clock() - lastAt > 0.8 then
					lastSent, lastAt = a, os.clock()
					ev:FireServer("aim", a)
				end
			end
		end
	end
end)

-- jump in the water = the hop. Three doors to the same request (one per 0.35 s): JumpRequest, the jump key / gamepad A itself, and the
-- Humanoid's Jump flag (the phone's jump button sets it) — sd431a real client: Space in the sea fired no hop at all
local lastHop = 0
local function tryHop(src)
	local char, root, hum = mine()
	if not char or char:GetAttribute("SwimmerDash") ~= nil then return end
	if (tonumber(player:GetAttribute("WaterMeter")) or 0) <= 0 then return end
	if not inWater(root) then return end
	if os.clock() - lastHop < 0.35 then return end
	lastHop = os.clock()
	local a = aimVec()
	print("[SwimmerDash] hop asked (" .. src .. ") y=" .. string.format("%.1f", root.Position.Y))
	ev:FireServer("hop", a.Magnitude > 0.05 and a.Unit or nil)
end
UIS.JumpRequest:Connect(function() tryHop("jumprequest") end)
UIS.InputBegan:Connect(function(io, gp)
	if io.KeyCode == Enum.KeyCode.Space or io.KeyCode == Enum.KeyCode.ButtonA then
		if gp and UIS:GetFocusedTextBox() ~= nil then return end
		tryHop("key")
	end
end)
local function watchJump(char)
	local hum = char:WaitForChild("Humanoid", 10)
	if not hum then return end
	hum:GetPropertyChangedSignal("Jump"):Connect(function() if hum.Jump then tryHop("jumpflag") end end)
end
if player.Character then task.spawn(watchJump, player.Character) end
player.CharacterAdded:Connect(watchJump)

-- the camera
local baseFov = nil
local fovTween = nil
local function __sopMotionOff() -- v97x (Tab bug hunt, Nov 10): Settings > Camera Shake off / Reduced Motion = no camera shake or FOV kick here
	local p = game:GetService("Players").LocalPlayer
	return p ~= nil and (p:GetAttribute("ReducedMotion") == true or p:GetAttribute("CameraShake") == false)
end
local function kick(add, tIn, tOut)
	if __sopMotionOff() then return end
	cam = workspace.CurrentCamera or cam
	if not cam then return end
	baseFov = baseFov or cam.FieldOfView
	if fovTween then fovTween:Cancel() end
	fovTween = TweenService:Create(cam, TweenInfo.new(tIn, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), { FieldOfView = math.clamp(baseFov + add, 40, 110) })
	fovTween:Play()
	local my = fovTween
	task.delay(tIn, function()
		if fovTween ~= my then return end
		fovTween = TweenService:Create(cam, TweenInfo.new(tOut, Enum.EasingStyle.Sine, Enum.EasingDirection.InOut), { FieldOfView = baseFov })
		fovTween:Play()
		local back = fovTween
		task.delay(tOut + 0.05, function() if fovTween == back then baseFov = nil fovTween = nil end end)
	end)
end
local function shake(amp, dur)
	if __sopMotionOff() then return end
	local t0 = os.clock()
	local hum = player.Character and player.Character:FindFirstChildOfClass("Humanoid")
	if not hum then return end
	local conn
	conn = RunService.RenderStepped:Connect(function()
		local e = os.clock() - t0
		if e >= dur or not hum.Parent then hum.CameraOffset = Vector3.new() conn:Disconnect() return end
		local k = amp * (1 - e / dur)
		hum.CameraOffset = Vector3.new((math.random() - 0.5) * k, (math.random() - 0.5) * k, 0)
	end)
end
-- v522: the launch watch (see the header)
local PLUNGE = 70
local function watchLaunch(v, st)
	local char, root, hum = mine()
	if not char then return end
	local g = workspace.Gravity > 1 and workspace.Gravity or 196.2
	local t0 = os.clock()
	local function since()
		if st then local ok, n = pcall(function() return workspace:GetServerTimeNow() end) if ok and n then return math.max(0, n - st) end end
		return os.clock() - t0
	end
	local fixed = false
	local maxY, y0 = root.Position.Y, root.Position.Y
	-- the hand-off can leave her client body in the Swimming state from before the dash; Swimming in the air = hovering (seen in
	-- real client sd522a). While she flies: Swimming off + Freefall now; back on when she lands / is back in the sea / dies.
	local s0 = hum:GetState()
	pcall(function() hum:SetStateEnabled(Enum.HumanoidStateType.Swimming, false) end)
	pcall(function() hum:ChangeState(Enum.HumanoidStateType.Freefall) end)
	print(string.format("[SwimmerDash] launch got: vy=%.0f state was %s, y=%.1f vel.Y=%.1f", v.Y, tostring(s0), root.Position.Y, root.AssemblyLinearVelocity.Y))
	local nextLog = os.clock() + 0.3
	while char.Parent and hum.Health > 0 and char:GetAttribute("SwimmerDash") == "launch" and os.clock() - t0 < 9 do
		local vel = root.AssemblyLinearVelocity
		local e = since()
		local want = v.Y - g * e
		if not fixed and e < 0.6 and want > 25 and vel.Y < want * 0.5 then
			fixed = true
			pcall(function()
				local s = hum:GetState()
				if s == Enum.HumanoidStateType.Swimming or s == Enum.HumanoidStateType.Running or s == Enum.HumanoidStateType.Landed then hum:ChangeState(Enum.HumanoidStateType.Freefall) end
				root.AssemblyLinearVelocity = Vector3.new(vel.X, want, vel.Z)
			end)
			print(string.format("[SwimmerDash] launch speed restored on hand-off: vy %.0f -> %.0f (t=%.2f)", vel.Y, want, e))
		end
		if vel.Y < -PLUNGE and root.Position.Y < waterLine() + 6 then
			root.AssemblyLinearVelocity = Vector3.new(vel.X, -PLUNGE, vel.Z)
		end
		if root.Position.Y > maxY then maxY = root.Position.Y end
		if os.clock() >= nextLog then
			nextLog = os.clock() + 0.5
			print(string.format("[SwimmerDash] air t=%.2f y=%.1f vy=%.1f state=%s", os.clock() - t0, root.Position.Y, vel.Y, tostring(hum:GetState())))
		end
		if root.Position.Y < waterLine() + 2.6 and os.clock() - t0 > 0.4 then break end -- back in the sea
		RunService.Heartbeat:Wait()
	end
	pcall(function() hum:SetStateEnabled(Enum.HumanoidStateType.Swimming, true) end)
	print(string.format("[SwimmerDash] launch vy=%.0f from y=%.1f apex y=%.1f end y=%.1f t=%.2f", v.Y, y0, maxY, root.Position.Y, os.clock() - t0))
end
ev.OnClientEvent:Connect(function(what, a, b)
	if what ~= "result" then print("[SwimmerDash] fx " .. tostring(what)) end
	if what == "swirl" then
		kick(7, 0.12, math.max(0.2, (tonumber(a) or 0.5)))
	elseif what == "launch" then
		kick(18, 0.15, 1.1)
		shake(0.6, 0.35)
	elseif what == "air" then -- the server hands her body over (above the capitals): her own air control from here
		if typeof(a) == "Vector3" then task.spawn(watchLaunch, a, tonumber(b)) end
	elseif what == "land" then
		kick(-4, 0.08, 0.35)
		shake(0.35, 0.2)
	elseif what == "hop" then
		kick(5, 0.1, 0.4)
	elseif what == "result" then
		print("[SwimmerDash] " .. tostring(a)) -- test log line (dev console only)
	end
end)
player.CharacterAdded:Connect(function()
	if fovTween then fovTween:Cancel() fovTween = nil end
	if baseFov and cam then cam.FieldOfView = baseFov end
	baseFov = nil
end)
````

## s0575-part-1

Path: `StarterPlayer/StarterPlayerScripts/SwimmerDashGui.client.lua`

Class: LocalScript. Source line 1; part 1 of 1. Full script SHA-256: `7534284ae165889df156e35889dc55b169c9e4aef22e934dcff4cfa480b7d04c`.

````lua
-- SwimmerDashGui (Tab, SOP Test v521, Oct 27 2026; the owner 6:56 PM: "I want the gui for the ability to only show on every device
-- whenever she is in the water"). SWIMMER ONLY: her Water Dash button shows only while she is in the water (or mid-dash / mid-hop)
-- and hides on land, when she dies / drowns, and when the round ends - on every device:
--   * PC + console: KitAbilityUI.AbilityBtn (the square with the "Q" / "Y" key cap)
--   * phones / tablets: SOPActionHUD.BlessingButton
-- KitAbilityUI and SOPActionHUD are untouched (locked): this only flips the two buttons' Visible from the outside, and only while
-- the player's blessing is Swimmer. Every other blessing's button is never touched. "In the water" = SwimmerDashServer's own test
-- (root below the sea line -1 + 2 studs, or below the risen sudden-death line + 2.6). A short grace (0.35 s) stops a flicker when she
-- bobs at the surface. Q / Y / tap on land does nothing visible (the server's "Only in the water!" toast lives on the hidden button).
-- ROLLBACK: StarterPlayerScripts.SwimmerDashGui.Disabled = true (then the button shows in-round everywhere, as in v520).
local Players = game:GetService("Players")
local RS = game:GetService("ReplicatedStorage")
local UIS = game:GetService("UserInputService")
local RunService = game:GetService("RunService")
local player = Players.LocalPlayer
local pg = player:WaitForChild("PlayerGui")
local KitAbilities = {}
pcall(function() KitAbilities = require(RS:WaitForChild("KitAbilities", 10)) or {} end)

local KIT = "Swimmer"
local WATER_Y, WATER_MARGIN, GRACE = -1, 2, 0.35

local kp, kpLook = nil, 0
local function waterLine()
	if (kp == nil or kp.Parent == nil) and os.clock() >= kpLook then
		kpLook = os.clock() + 2
		local arena = workspace:FindFirstChild("Arena")
		local wc = arena and arena:FindFirstChild("WaterController")
		kp = wc and wc:FindFirstChild("KillPlane")
	end
	local y = WATER_Y
	if kp and kp.Parent and kp.Position.Y > 0 then y = math.max(y, kp.Position.Y - 1) end
	return y, y > WATER_Y + 0.5
end
local function inWater(root)
	local y, risen = waterLine()
	if risen then return root.Position.Y < y + 2.6 end
	return root.Position.Y < WATER_Y + WATER_MARGIN
end

local function isSwimmer() return player:GetAttribute("CurrentKit") == KIT end
local lastWet = -99
-- true = her button must be hidden right now (only ever true for a Swimmer)
local function mustHide()
	if not isSwimmer() then return false end
	if player:GetAttribute("InRound") ~= true then return true end
	local char = player.Character
	local root = char and char:FindFirstChild("HumanoidRootPart")
	local hum = char and char:FindFirstChildOfClass("Humanoid")
	if not root or not hum or hum.Health <= 0 then lastWet = -99 return true end
	if player:GetAttribute("Drowning") == true then return true end
	if char:GetAttribute("SwimmerDash") ~= nil or inWater(root) then lastWet = os.clock() return false end
	return os.clock() - lastWet > GRACE
end

local kaBtn, hudBtn = nil, nil
local hooked = setmetatable({}, { __mode = "k" }) -- (Tab, Oct 31 sweep) old buttons can be collected
local hiding = false
local function enforce(b)
	if b and b.Parent and b.Visible and hiding and isSwimmer() then b.Visible = false end
end
local function hook(b)
	if not b or hooked[b] then return end
	hooked[b] = true
	b:GetPropertyChangedSignal("Visible"):Connect(function()
		-- the locked scripts re-show it on their own refreshes (kit / round / respawn): put it back while she is out of the water
		if b.Visible and hiding and isSwimmer() and mustHide() then b.Visible = false end
	end)
end
local function findButtons()
	local g = pg:FindFirstChild("KitAbilityUI")
	local b = g and g:FindFirstChild("AbilityBtn")
	if b ~= kaBtn then kaBtn = b hook(b) end
	local h = pg:FindFirstChild("SOPActionHUD")
	local hb = h and h:FindFirstChild("BlessingButton")
	if hb ~= hudBtn then hudBtn = hb hook(hb) end
end
-- give the buttons back exactly as their own scripts would show them now
local function restore()
	local inRound = player:GetAttribute("InRound") == true
	if kaBtn and kaBtn.Parent then
		kaBtn.Visible = inRound and KitAbilities[player:GetAttribute("CurrentKit") or ""] ~= nil and not (UIS.TouchEnabled and pg:FindFirstChild("SOPActionHUD") ~= nil)
	end
	local api = _G.SOPActionHUD
	if api and api.refresh then pcall(api.refresh) end
end

local acc = 0
RunService.Heartbeat:Connect(function(dt)
	acc += dt
	if acc < 0.08 then return end
	acc = 0
	findButtons()
	local want = mustHide()
	if want then
		hiding = true
		enforce(kaBtn)
		enforce(hudBtn)
	elseif hiding then
		hiding = false
		restore()
	end
end)
player:GetAttributeChangedSignal("CurrentKit"):Connect(function()
	if not isSwimmer() then hiding = false end -- KitAbilityUI / SOPActionHUD refresh the new blessing's button themselves
end)
````

## s0576-part-1

Path: `StarterPlayer/StarterPlayerScripts/SwimmerSwimFX.client.lua`

Class: LocalScript. Source line 1; part 1 of 1. Full script SHA-256: `5bf0d5402b92fd7845e5ca1df48b5f1e410c4bcf9af1d21e0e8813e9c7e46d8c`.

````lua
-- SwimmerSwimFX (task d4ad5080, Oct 23 2026; the owner 3:46 PM: "realistic swimming VFX while she is in the water, visible to other
-- players"). Drawn by EVERY client for EVERY Swimmer in the water (the same code runs for your own Swimmer and for everyone
-- else's), from what the server already replicates (where she is, her blessing), so other players see exactly what she sees.
-- * Swimming (moving): front crawl - body flat at the surface facing the way she moves, arms windmilling over the water and
--   pulling under, a flutter kick, body roll, head turning to breathe every other stroke; a hand splash + spray off each stroke,
--   a white bow wave at her head, a foam wake trail behind her, ripple rings and little bubbles.
-- * Still: treading water - upright with her head out, sculling arms, eggbeater legs, a gentle bob and slow ripple rings.
-- Looks only: the body pose is set on each client's own copy of her joints (Motor6D.Transform, after the Animator, every frame);
-- nothing about where she really is, the water meter or drowning changes. WaterDeath / WaterImmune / WaterFX are untouched.
-- Off while she dashes (SwimmerDash), drowns, dies or leaves the water.
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")
local Debris = game:GetService("Debris")

local FOAM = Color3.fromRGB(240, 250, 255)
local AQUA = Color3.fromRGB(110, 205, 255)
local TEX = { drop = "rbxassetid://102205518711597", bubble = "rbxassetid://81434648127336", spray = "rbxassetid://74946196921889" }
local SPLASH_SND = "rbxassetid://9113263647"
local STROKE = 1.15 -- seconds per full arm cycle (each arm), so a hand enters the water every ~0.58 s
local MOVE_SPEED = 3 -- studs/s: above this she swims, below it she treads water

local folder = Instance.new("Folder") folder.Name = "SwimmerSwimLocal" folder.Parent = workspace
local rayP = RaycastParams.new() rayP.FilterType = Enum.RaycastFilterType.Include rayP.FilterDescendantsInstances = { workspace.Terrain } rayP.IgnoreWater = false

local function fxPart(name, shape, col, transp)
	local p = Instance.new("Part") p.Name = name p.Anchored = true p.CanCollide = false p.CanQuery = false p.CanTouch = false p.CastShadow = false
	p.Shape = shape or Enum.PartType.Block p.Material = Enum.Material.SmoothPlastic p.Color = col or FOAM p.Transparency = transp or 0
	p.Size = Vector3.new(1, 1, 1) p.TopSurface = Enum.SurfaceType.Smooth p.BottomSurface = Enum.SurfaceType.Smooth p.Parent = folder
	return p
end
local function emitter(parent, tex, col, size, life, speed, spread, accel)
	local e = Instance.new("ParticleEmitter") e.Texture = tex e.Color = ColorSequence.new(col)
	e.Size = size e.Lifetime = life e.Speed = speed e.SpreadAngle = spread e.Acceleration = accel or Vector3.zero
	e.Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.1), NumberSequenceKeypoint.new(1, 1) })
	e.Rate = 0 e.LightEmission = 0.3 e.Parent = parent
	return e
end
local function ripple(pos, r0, r1, life, transp)
	local p = fxPart("Ripple", Enum.PartType.Cylinder, FOAM, transp or 0.45)
	p.Size = Vector3.new(0.12, r0, r0) p.CFrame = CFrame.new(pos) * CFrame.Angles(0, 0, math.rad(90))
	TweenService:Create(p, TweenInfo.new(life, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), { Size = Vector3.new(0.12, r1, r1), Transparency = 1 }):Play()
	Debris:AddItem(p, life + 0.05)
end

local states = {} -- [Model] = state
local function surfaceAt(st, root)
	local now = os.clock()
	if st.sy and now - st.syT < 0.5 then return st.sy end
	st.syT = now
	local o = root.Position + Vector3.new(0, 25, 0)
	local hit = workspace:Raycast(o, Vector3.new(0, -60, 0), rayP)
	-- the sea is terrain water with its surface at y = -1 (WaterDeath's WATER_Y); use that if the ray finds no water
	st.sy = (hit and hit.Material == Enum.Material.Water) and hit.Position.Y or -1
	return st.sy
end
local JOINTS = { RootJoint = "HumanoidRootPart", Neck = "Torso", ["Left Shoulder"] = "Torso", ["Right Shoulder"] = "Torso", ["Left Hip"] = "Torso", ["Right Hip"] = "Torso" }
local function findJoints(st, char)
	-- looked up again each time she goes in: a blessing morph swaps her body parts (and joints) after she spawned
	st.joints = {}
	for n, parentName in pairs(JOINTS) do
		local par = char:FindFirstChild(parentName)
		local j = par and par:FindFirstChild(n)
		if j and j:IsA("Motor6D") then st.joints[n] = j end
	end
end
local function newState(char)
	local st = { char = char, t = 0, alpha = 0, dir = nil, lastStroke = 0, lastRipple = 0, strokeN = 0, joints = {} }
	return st
end
local function buildFX(st)
	if st.wake then return end
	st.wake = fxPart("SwimWake", Enum.PartType.Block, FOAM, 1)
	st.wake.Size = Vector3.new(0.2, 0.2, 0.2)
	local a0 = Instance.new("Attachment") a0.Position = Vector3.new(-1.1, 0, 0) a0.Parent = st.wake
	local a1 = Instance.new("Attachment") a1.Position = Vector3.new(1.1, 0, 0) a1.Parent = st.wake
	local tr = Instance.new("Trail") tr.Attachment0 = a0 tr.Attachment1 = a1 tr.Color = ColorSequence.new(FOAM, AQUA)
	tr.Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.15), NumberSequenceKeypoint.new(0.6, 0.6), NumberSequenceKeypoint.new(1, 1) })
	tr.WidthScale = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.8), NumberSequenceKeypoint.new(1, 2.4) })
	tr.Lifetime = 1.3 tr.MinLength = 0.1 tr.FaceCamera = false tr.LightEmission = 0.2 tr.Enabled = false tr.Parent = st.wake
	st.trail = tr
	st.bowL = fxPart("SwimBow", Enum.PartType.Block, FOAM, 1) st.bowR = fxPart("SwimBow", Enum.PartType.Block, FOAM, 1)
	st.bowC = fxPart("SwimBowCap", Enum.PartType.Cylinder, FOAM, 1)
	st.splash = fxPart("SwimSplash", Enum.PartType.Block, FOAM, 1) st.splash.Size = Vector3.new(0.2, 0.2, 0.2)
	st.drops = emitter(st.splash, TEX.drop, AQUA, NumberSequence.new(0.35, 0.1), NumberRange.new(0.35, 0.6), NumberRange.new(9, 15), Vector2.new(25, 25), Vector3.new(0, -45, 0))
	st.drops.EmissionDirection = Enum.NormalId.Top
	st.spray = emitter(st.splash, TEX.spray, FOAM, NumberSequence.new(0.9, 2.2), NumberRange.new(0.3, 0.45), NumberRange.new(3, 6), Vector2.new(60, 60), Vector3.new(0, -12, 0))
	st.spray.EmissionDirection = Enum.NormalId.Top
	st.bubbleP = fxPart("SwimBubbles", Enum.PartType.Block, FOAM, 1) st.bubbleP.Size = Vector3.new(1.5, 0.5, 1.5)
	st.bubbles = emitter(st.bubbleP, TEX.bubble, Color3.fromRGB(220, 245, 255), NumberSequence.new(0.25, 0.45), NumberRange.new(0.6, 1), NumberRange.new(2, 4), Vector2.new(30, 30), Vector3.new(0, 4, 0))
	st.bubbles.EmissionDirection = Enum.NormalId.Top st.bubbles.Rate = 6
	local s = Instance.new("Sound") s.SoundId = SPLASH_SND s.Volume = 0.18 s.RollOffMaxDistance = 70 s.Parent = st.splash
	st.snd = s
end
local function dropFX(st)
	if not st.wake then return end
	for _, k in ipairs({ "bowL", "bowR", "bowC", "splash", "bubbleP" }) do if st[k] then st[k]:Destroy() st[k] = nil end end
	local w = st.wake st.wake = nil
	if st.trail then st.trail.Enabled = false st.trail = nil end
	Debris:AddItem(w, 1.5) -- the wake already drawn fades out on its own
end
local function release(st)
	for _, j in pairs(st.joints) do if j.Parent then j.Transform = CFrame.identity end end
end

local function inWater(st, plr, char)
	if plr:GetAttribute("CurrentKit") ~= "Swimmer" then return nil end
	if char:GetAttribute("SwimmerDash") or plr:GetAttribute("Drowning") then return nil end
	local hum = char:FindFirstChildOfClass("Humanoid")
	local root = char:FindFirstChild("HumanoidRootPart")
	if not hum or not root or hum.Health <= 0 then return nil end
	local sy = surfaceAt(st, root)
	if not sy then return nil end
	local y = root.Position.Y
	if y > sy + 1.0 or y < sy - 9 then return nil end
	return root, sy
end

local function setJoint(j, t) if j and j.Parent then j.Transform = t end end
local function poseTorso(st, root, D)
	local rj = st.joints.RootJoint
	if not rj then return end
	-- Part1 = Part0 * C0 * Transform * C1^-1  =>  Transform = (Part0 * C0)^-1 * D * C1
	local T = (root.CFrame * rj.C0):Inverse() * D * rj.C1
	setJoint(rj, CFrame.identity:Lerp(T, st.alpha))
end
local function lerpT(st, t) return CFrame.identity:Lerp(t, st.alpha) end

local function step(dt)
	local viewer = Players.LocalPlayer
	local particlesOff = viewer and viewer:GetAttribute("DisableVisualEffects") == true
	local hideOthers = viewer and viewer:GetAttribute("HideOthersFX") == true
	for _, plr in ipairs(Players:GetPlayers()) do
		local char = plr.Character
		if char then
			local st = states[char]
			if not st then st = newState(char) states[char] = st end
			local root, sy = inWater(st, plr, char)
			if root then
				if st.alpha == 0 or not (st.joints.RootJoint and st.joints.RootJoint.Parent) then
					findJoints(st, char)
					if plr == Players.LocalPlayer then local n = 0 for _ in pairs(st.joints) do n += 1 end print(string.format("[SwimmerSwimFX] in the water: %d joints, surface %.1f, y %.1f", n, sy, root.Position.Y)) end
				end
				st.alpha = math.min(1, st.alpha + dt / 0.25)
				st.t += dt
				buildFX(st)
				local showFX = not particlesOff and not (hideOthers and plr ~= viewer)
				if not showFX then
					st.trail.Enabled = false st.trail:Clear()
					st.drops:Clear() st.spray:Clear() st.bubbles:Clear() st.bubbles.Rate = 0
					for _, b in ipairs({ st.bowL, st.bowR, st.bowC }) do b.Transparency = 1 end
				end
				local v = root.AssemblyLinearVelocity
				local flat = Vector3.new(v.X, 0, v.Z)
				local speed = flat.Magnitude
				local hum = char:FindFirstChildOfClass("Humanoid")
				if speed < 0.5 and hum and hum.MoveDirection.Magnitude > 0.1 then flat = hum.MoveDirection speed = 0 end
				local want = flat.Magnitude > 0.1 and flat.Unit or (st.dir or Vector3.new(root.CFrame.LookVector.X, 0, root.CFrame.LookVector.Z).Unit)
				st.dir = st.dir and (st.dir:Lerp(want, math.min(1, dt * 6))) or want
				if st.dir.Magnitude < 0.05 then st.dir = want end
				st.dir = st.dir.Unit
				local dir = st.dir
				local up = Vector3.yAxis
				local right = dir:Cross(up)
				local swimming = speed > MOVE_SPEED or (hum and hum.MoveDirection.Magnitude > 0.5)
				st.swimK = math.clamp((st.swimK or 0) + (swimming and dt or -dt) / 0.3, 0, 1)
				local k = st.swimK
				local pos = Vector3.new(root.Position.X, sy, root.Position.Z)
				local now = os.clock()
				if k > 0.5 then
					-- FRONT CRAWL
					local p = (st.t / STROKE) % 1
					local roll = math.sin(p * 2 * math.pi) * math.rad(28)
					local D = CFrame.fromMatrix(pos + up * -0.45, right, dir, up) * CFrame.Angles(0, roll, 0)
					poseTorso(st, root, D)
					local aR = math.pi - 2 * math.pi * p
					local aL = math.pi - 2 * math.pi * ((p + 0.5) % 1)
					setJoint(st.joints["Right Shoulder"], lerpT(st, CFrame.Angles(0, 0, aR) * CFrame.Angles(-0.12, 0, 0)))
					setJoint(st.joints["Left Shoulder"], lerpT(st, CFrame.Angles(0, 0, -aL) * CFrame.Angles(-0.12, 0, 0)))
					local kick = math.sin(st.t * 2 * math.pi * 3.2) * 0.38
					setJoint(st.joints["Right Hip"], lerpT(st, CFrame.Angles(0, 0, kick)))
					setJoint(st.joints["Left Hip"], lerpT(st, CFrame.Angles(0, 0, kick)))
					-- head: chin up a little to look ahead, turn to the side to breathe every other stroke
					local breathe = (math.floor(st.t / STROKE) % 2 == 0) and math.max(0, math.sin(p * 2 * math.pi)) or 0
					setJoint(st.joints.Neck, lerpT(st, CFrame.Angles(-0.35, 0, 0) * CFrame.Angles(0, 0, breathe * 1.0)))
					local n = math.floor(st.t / (STROKE / 2))
					local stroke = n ~= st.strokeN
					if stroke then
						st.strokeN = n
						-- Particle preferences do not mute swimming audio.
						pcall(function() st.snd.PlaybackSpeed = 1.5 + math.random() * 0.4 st.snd:Play() end)
					end
					if showFX then
						if stroke then
							local side = (n % 2 == 0) and 1 or -1
							local hand = pos + dir * 3.2 + right * side * 0.9 + up * 0.15
							st.splash.CFrame = CFrame.new(hand)
							st.drops:Emit(10) st.spray:Emit(3)
							ripple(Vector3.new(hand.X, sy + 0.22, hand.Z), 1, 5, 0.7, 0.4)
						end
						-- bow wave: a white V at her head, longer the faster she goes
						local sp = math.clamp(speed / 20, 0.35, 1.2)
						local head = pos + dir * 2.6 + up * 0.2
						for i, b in ipairs({ st.bowL, st.bowR }) do
							local s = i == 1 and -1 or 1
							local arm = (dir * -1 + right * s * 0.55).Unit
							local len = 2.4 + 3.5 * sp
							b.Size = Vector3.new(0.35, 0.12, len)
							b.CFrame = CFrame.lookAt(head + arm * len / 2, head + arm * len)
							b.Transparency = 0.25
						end
						st.bowC.Size = Vector3.new(0.12, 1.3 + sp, 1.3 + sp) st.bowC.CFrame = CFrame.new(head + dir * 0.4) * CFrame.Angles(0, 0, math.rad(90)) st.bowC.Transparency = 0.2
						st.trail.Enabled = true
						if now - st.lastRipple > 0.4 then st.lastRipple = now ripple(Vector3.new(pos.X, sy + 0.2, pos.Z), 2.5, 9, 0.9, 0.45) end
					end
				else
					-- TREADING WATER
					local bob = math.sin(st.t * 2 * math.pi * 0.7) * 0.22
					local D = CFrame.fromMatrix(pos + up * (-0.85 + bob), right, up, -dir) -- head and shoulders out
					poseTorso(st, root, D)
					local sc = math.sin(st.t * 2 * math.pi * 1.1) * 0.45
					setJoint(st.joints["Right Shoulder"], lerpT(st, CFrame.Angles(-0.95, 0, 0) * CFrame.Angles(0, 0, 0.35 + sc)))
					setJoint(st.joints["Left Shoulder"], lerpT(st, CFrame.Angles(-0.95, 0, 0) * CFrame.Angles(0, 0, -(0.35 + sc))))
					local eg = math.sin(st.t * 2 * math.pi * 1.4) * 0.55
					setJoint(st.joints["Right Hip"], lerpT(st, CFrame.Angles(0, 0, 0.25 + eg)))
					setJoint(st.joints["Left Hip"], lerpT(st, CFrame.Angles(0, 0, -0.25 + eg)))
					setJoint(st.joints.Neck, lerpT(st, CFrame.identity))
					if showFX then
						for _, b in ipairs({ st.bowL, st.bowR, st.bowC }) do b.Transparency = 1 end
						st.trail.Enabled = false
						if now - st.lastRipple > 0.75 then st.lastRipple = now ripple(Vector3.new(pos.X, sy + 0.2, pos.Z), 2, 7, 1.3, 0.4) end
						if now - st.lastStroke > 0.9 then st.lastStroke = now st.splash.CFrame = CFrame.new(pos + right * (math.random() < 0.5 and 1.2 or -1.2) + up * 0.1) st.drops:Emit(4) end
					end
				end
				-- her own camera follows the body she sees at the surface (the real root is pinned a few studs under it)
				if plr == Players.LocalPlayer and hum then
					if not st.camBase then st.camBase = hum.CameraOffset end
					local lift = math.clamp((sy + 1.6) - root.Position.Y, 0, 9.5) -- a little above the water so the wake and ripples read
					st.camLift = (st.camLift or 0) + (lift - (st.camLift or 0)) * math.min(1, dt * 8)
					hum.CameraOffset = st.camBase + Vector3.new(0, st.camLift, 0)
				end
				if showFX then
					st.wake.CFrame = CFrame.lookAt(Vector3.new(pos.X, sy + 0.24, pos.Z) - dir * 1.5, Vector3.new(pos.X, sy + 0.24, pos.Z) - dir * 0.5)
					st.bubbleP.CFrame = CFrame.new(pos + up * -1.6 - dir * 1.5)
					st.bubbles.Rate = k > 0.5 and 14 or 5
				end
			else
				if st.alpha > 0 then st.alpha = 0 release(st) end -- out of the water: her own animations take over again
				if st.camBase then
					local hum = char:FindFirstChildOfClass("Humanoid")
					if hum then hum.CameraOffset = st.camBase end
					st.camBase, st.camLift = nil, 0
				end
				dropFX(st)
				st.t = 0
				st.dir = nil
			end
		end
	end
	for char, st in pairs(states) do
		if not char.Parent then dropFX(st) states[char] = nil end
	end
end
RunService.Stepped:Connect(function(_, dt)
	local ok, err = pcall(step, dt)
	if not ok and not _G.SOPSwimFXWarned then _G.SOPSwimFXWarned = true warn("[SwimmerSwimFX] " .. tostring(err)) end
end)
````

## s0577-part-1

Path: `StarterPlayer/StarterPlayerScripts/TankAim.client.lua`

Class: LocalScript. Source line 1; part 1 of 1. Full script SHA-256: `dd8a8a8cbe56cb0899592e7cbe8583b0ee814a79c063dc5ca79820726bfea258`.

````lua
-- TankAim (Tab, SOP Test v350, Oct 19 2026; v351: lower aim arc, stronger circle): HOLD TO AIM the Tank's Belly Flop (the owner, 6:18 PM: "he should be able to aim it with
-- his ability if you hold it down and aim, it should be a 3d version and look like this 3d aiming thing brawl stars had").
--   PC:     hold Q -> aim with the mouse (where the mouse points on the ground, 4-28 studs from him); let go of Q = belly flop there.
--           A quick tap of Q (< 0.2 s) = flop forward (~10 studs). Right-click while aiming = cancel.
--   Phones: hold the BLESSING button and drag like a joystick (direction + how far = where he lands); let go = flop. Drag back to the
--           middle of the button = cancel. A tap = flop forward.
-- v353 (the owner 7:36 PM: "the aiming thing for it might be off for mobile and console so check that out too"):
--   Phones:     the drag now reaches the full 4-28 range inside the room a phone has next to the button (56 px button at
--               844x390 / 667x375: full range at ~90 px of drag, was 140 px, past the screen edge to the right); the finger's
--               dead zone is small (30% of the button); a quick tap (< 0.2 s) is always a forward flop even if the finger slid a bit.
--   Controller: hold Y -> aim with the RIGHT stick (direction from the camera, push farther = lands farther, 4-28 studs; stick
--               left alone = forward 10); let go of Y = belly flop. Quick press of Y = flop forward. B while aiming = cancel.
--               While aiming, the right stick does not turn the camera; the left stick still walks.
--   All:        the guide arc starts at his belly and its hump grows with the distance (v354: 0.8-4 studs), so at the normal close
--               camera it stays low and readable (the real flight is unchanged: still 18-22 studs high).
-- Looks only, on THIS player's screen only (everything lives under the local camera, nothing replicates): a white see-through 3D arc
-- from him to the landing spot and a soft white circle the size of the knock zone with a brighter rim, lying on the ground. Nothing
-- red here (the red danger circle is for the other players: BellyFlopFeel). The server (KitAbilityHandler) checks the range, the
-- cooldown and the round, clamps the point, and does the flying; this script only says where he wants to land.
local Players = game:GetService("Players")
local RS = game:GetService("ReplicatedStorage")
local UIS = game:GetService("UserInputService")
local RunService = game:GetService("RunService")
local CAS = game:GetService("ContextActionService")
local GuiService = game:GetService("GuiService")
local player = Players.LocalPlayer
local KitAbilities = require(RS:WaitForChild("KitAbilities", 10))
local remote = RS:WaitForChild("UseKitAbility", 10)
local MIN, MAX, TAP_DIST, TAP_T = 4, 100, 10, 0.2 -- (task 1bcaddee, Oct 23 2026: 28 -> 100, reaches the next pillar; same as KitAbilityHandler)
local DEF = KitAbilities.Tank or {}
local RADIUS = DEF.radius or 18
local WHITE = Color3.new(1, 1, 1)
local cooldownUntil = 0
if remote then
	remote.OnClientEvent:Connect(function(kitName, duration)
		if kitName == "Tank" and type(duration) == "number" then cooldownUntil = os.clock() + duration end
	end)
end
local function isTank()
	local kit = player:GetAttribute("CurrentKit")
	return kit ~= nil and KitAbilities[kit] ~= nil and KitAbilities[kit].kind == "bellyflop"
end
local function alive()
	local char = player.Character
	local hum = char and char:FindFirstChildOfClass("Humanoid")
	local root = char and char:FindFirstChild("HumanoidRootPart")
	return hum ~= nil and hum.Health > 0 and root ~= nil, root, char
end
local function canAim()
	local ok = alive()
	return ok and not UIS:GetFocusedTextBox() and not GuiService.MenuIsOpen and isTank() and player:GetAttribute("InRound") == true and not player:GetAttribute("RoundFrozen") and os.clock() >= cooldownUntil
		and not (player.Character and player.Character:GetAttribute("BellyFlop"))
end
-- the same arc as the server flies (KitAbilityHandler flopPath): straight line + a parabola bump; apex 18-22 studs, higher if farther
local function apex(dist) return 18 + math.clamp(dist, 0, MAX) / MAX * 20 end

-- ===== visuals (local only: parented to the camera) =====
local vis = nil
local function makeDisc(parent, name)
	local p = Instance.new("Part")
	p.Name = name
	p.Anchored, p.CanCollide, p.CanTouch, p.CanQuery, p.CastShadow = true, false, false, false, false
	p.Transparency = 1
	p.Size = Vector3.new(RADIUS * 2, 0.05, RADIUS * 2)
	p.Parent = parent
	local sg = Instance.new("SurfaceGui")
	sg.Name = "Disc"
	sg.Face = Enum.NormalId.Top
	sg.SizingMode = Enum.SurfaceGuiSizingMode.PixelsPerStud
	sg.PixelsPerStud = 14
	sg.LightInfluence = 0
	sg.AlwaysOnTop = false
	sg.ResetOnSpawn = false
	sg.Adornee = p
	sg.Parent = p
	local fill = Instance.new("Frame")
	fill.Name = "Fill"
	fill.AnchorPoint = Vector2.new(0.5, 0.5)
	fill.Position = UDim2.fromScale(0.5, 0.5)
	fill.Size = UDim2.fromScale(1, 1)
	fill.BackgroundColor3 = WHITE
	fill.BackgroundTransparency = 0.62
	fill.BorderSizePixel = 0
	fill.Parent = sg
	local c = Instance.new("UICorner") c.CornerRadius = UDim.new(0.5, 0) c.Parent = fill
	local rim = Instance.new("UIStroke")
	rim.Name = "Rim"
	rim.Color = WHITE
	rim.Thickness = 12
	rim.Transparency = 0.05
	rim.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
	rim.Parent = fill
	return p, fill, rim
end
local function build()
	if vis and vis.folder.Parent then return vis end
	local cam = workspace.CurrentCamera
	local folder = Instance.new("Folder")
	folder.Name = "SOPTankAim"
	local anchor = Instance.new("Part")
	anchor.Name = "ArcAnchor"
	anchor.Anchored, anchor.CanCollide, anchor.CanTouch, anchor.CanQuery, anchor.CastShadow = true, false, false, false, false
	anchor.Transparency = 1
	anchor.Size = Vector3.new(0.2, 0.2, 0.2)
	anchor.CFrame = CFrame.new()
	anchor.Parent = folder
	local a0 = Instance.new("Attachment") a0.Name = "A0" a0.Parent = anchor
	local a1 = Instance.new("Attachment") a1.Name = "A1" a1.Parent = anchor
	local beam = Instance.new("Beam")
	beam.Name = "Arc"
	beam.Attachment0, beam.Attachment1 = a0, a1
	beam.Segments = 32
	beam.Width0, beam.Width1 = 0.10, 0.08
	beam.FaceCamera = true
	beam.Color = ColorSequence.new(WHITE)
	beam.Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.62), NumberSequenceKeypoint.new(0.25, 0.48), NumberSequenceKeypoint.new(1, 0.42) })
	beam.LightEmission = 0.6
	beam.LightInfluence = 0
	beam.Parent = anchor
	local core = beam:Clone() -- a thinner brighter core line down the middle of the band
	core.Name = "ArcCore"
	core.Enabled = false -- one thin line instead of a broad double band
	core.Width0, core.Width1 = 0.10, 0.08
	core.Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.5), NumberSequenceKeypoint.new(1, 0.25) })
	core.Parent = anchor
	local disc, fill, rim = makeDisc(folder, "LandingDisc")
	folder.Parent = cam
	vis = { folder = folder, a0 = a0, a1 = a1, beam = beam, core = core, disc = disc, fill = fill, rim = rim }
	return vis
end
local function hide()
	if vis and vis.folder.Parent then vis.folder.Parent = nil end
end
local function show()
	local v = build()
	local cam = workspace.CurrentCamera
	if v.folder.Parent ~= cam then v.folder.Parent = cam end
	return v
end
local function rayParams()
	local rp = RaycastParams.new()
	rp.FilterType = Enum.RaycastFilterType.Exclude
	local ex = { workspace.CurrentCamera }
	for _, p in ipairs(Players:GetPlayers()) do if p.Character then table.insert(ex, p.Character) end end
	for _, n in ipairs({ "Bots", "AbilityFX" }) do local f = workspace:FindFirstChild(n) if f then table.insert(ex, f) end end
	rp.FilterDescendantsInstances = ex
	pcall(function() rp.RespectCanCollide = true end)
	return rp
end
local function isWater(hit)
	return hit.Material == Enum.Material.Water or (hit.Instance ~= nil and string.find(string.lower(hit.Instance.Name), "water", 1, true) ~= nil)
end
local function groundY(x, z, fromY, rp)
	local hit = workspace:Raycast(Vector3.new(x, fromY + 22, z), Vector3.new(0, -120, 0), rp)
	if hit and not isWater(hit) then return hit.Position.Y end
	return nil
end
local function feetOffset(root, rp)
	local g = groundY(root.Position.X, root.Position.Z, root.Position.Y - 2, rp)
	if g and root.Position.Y - g > 1.5 and root.Position.Y - g < 6 then return root.Position.Y - g end
	return 3
end
-- task 4bf8c332 (Oct 23 2026): pillar snap, the same rule as the server (KitAbilityHandler flopSnap): no ground at the aimed point =
-- the circle jumps to the nearest safe spot on a pillar top within 30 degrees of the aim and inside the reach.
local function safeAt(x, z, gy, fromY, rp)
	for _, o in ipairs({ Vector3.new(3, 0, 0), Vector3.new(-3, 0, 0), Vector3.new(0, 0, 3), Vector3.new(0, 0, -3) }) do
		local g2 = groundY(x + o.X, z + o.Z, fromY, rp)
		if not g2 or math.abs(g2 - gy) > 2.5 then return false end
	end
	return true
end
local function settle(x, z, gy, here, rp)
	if safeAt(x, z, gy, here.Y, rp) then return x, z, gy end
	for _, r in ipairs({ 3, 6, 9 }) do
		for a = 0, 315, 45 do
			local px, pz = x + math.cos(math.rad(a)) * r, z + math.sin(math.rad(a)) * r
			local g2 = groundY(px, pz, here.Y, rp)
			if g2 and g2 <= here.Y + 20 and math.abs(g2 - gy) < 4 and safeAt(px, pz, g2, here.Y, rp) then return px, pz, g2 end
		end
	end
	return x, z, gy
end
local snapCache = { key = nil, t = 0, res = nil }
local function snap(here, dir, want, rp, haveGround, gy0)
	local key = string.format("%d,%d,%d,%d", math.floor(here.X / 2), math.floor(here.Z / 2), math.floor(want.X / 2), math.floor(want.Z / 2))
	if snapCache.key == key and os.clock() - snapCache.t < 0.25 then return snapCache.res end
	local res = nil
	if haveGround then
		local x, z, gy = settle(want.X, want.Z, gy0, here, rp)
		res = { x, z, gy, (Vector3.new(x, 0, z) - Vector3.new(here.X, 0, here.Z)).Magnitude }
	else
		local best, bestD = nil, math.huge
		for a = -30, 30, 5 do
			local d2 = (CFrame.Angles(0, math.rad(a), 0) * dir)
			for r = MIN + 8, MAX, 4 do
				local x, z = here.X + d2.X * r, here.Z + d2.Z * r
				-- Candidate performance: an equal/farther point cannot replace best, regardless of ground.
				-- Keep the original traversal and strict tie rule; skip only rays with no possible effect.
				local dd = best and (Vector3.new(x, 0, z) - Vector3.new(want.X, 0, want.Z)).Magnitude or nil
				if not best or dd < bestD then
					local gy = groundY(x, z, here.Y, rp)
					if gy and gy <= here.Y + 20 then
						best, bestD = { x = x, z = z, gy = gy }, dd or (Vector3.new(x, 0, z) - Vector3.new(want.X, 0, want.Z)).Magnitude
					end
				end
			end
		end
		if best then
			local x, z, gy = settle(best.x, best.z, best.gy, here, rp)
			res = { x, z, gy, (Vector3.new(x, 0, z) - Vector3.new(here.X, 0, here.Z)).Magnitude }
		end
	end
	snapCache.key, snapCache.t, snapCache.res = key, os.clock(), res
	return res
end
-- clamp a wanted point into range; returns the flat target point + whether there is ground there + the ground point
local function solve(root, want, rp)
	local here = root.Position
	local d = Vector3.new(want.X - here.X, 0, want.Z - here.Z)
	local look = Vector3.new(root.CFrame.LookVector.X, 0, root.CFrame.LookVector.Z)
	look = look.Magnitude > 0.01 and look.Unit or Vector3.new(0, 0, -1)
	local dir = d.Magnitude > 0.05 and d.Unit or look
	local dist = math.clamp(d.Magnitude, MIN, MAX)
	local x, z = here.X + dir.X * dist, here.Z + dir.Z * dist
	local gy = groundY(x, z, here.Y, rp)
	if gy and gy > here.Y + 20 then gy = nil end
	if d.Magnitude > MIN + 6 then
		local s = snap(here, dir, Vector3.new(x, 0, z), rp, gy ~= nil, gy)
		if s then x, z, gy, dist = s[1], s[2], s[3], s[4] end
	end
	local foff = feetOffset(root, rp)
	return Vector3.new(x, gy or (here.Y - foff), z), gy ~= nil, dist, foff
end
local function draw(root, g, grounded, dist, foff)
	local v = show()
	-- Predict the existing root flight parabola; landing can still be revalidated by the server.
	local p0 = root.Position
	local p3 = g + Vector3.new(0, foff or 3, 0)
	local hb = apex(dist) + math.abs(p3.Y-p0.Y)/2
	local d = p3 - p0
	local up = Vector3.new(0, 4 * hb / 3, 0)
	local v0 = d / 3 + up       -- first bezier handle (from the start)
	local v1 = d / 3 - up       -- P3 - second handle
	local function frame(pos, x)
		if x.Magnitude < 1e-4 then x = Vector3.new(0, 1, 0) end
		x = x.Unit
		local helper = math.abs(x.Y) > 0.95 and Vector3.new(1, 0, 0) or Vector3.new(0, 1, 0)
		local zv = x:Cross(helper).Unit
		local yv = zv:Cross(x).Unit
		return CFrame.fromMatrix(pos, x, yv, zv)
	end
	v.a0.WorldCFrame = frame(p0, v0)
	v.a1.WorldCFrame = frame(p3, v1)
	v.beam.CurveSize0, v.beam.CurveSize1 = v0.Magnitude, v1.Magnitude
	v.core.CurveSize0, v.core.CurveSize1 = v0.Magnitude, v1.Magnitude
	v.disc.CFrame = CFrame.new(g + Vector3.new(0, 0.08, 0))
	v.fill.BackgroundTransparency = grounded and 0.62 or 0.88
	v.rim.Transparency = grounded and 0.05 or 0.6
end

-- ===== aiming =====
local aim = nil -- { mode = "key"|"touch"|"pad", t0, input, center, left, want, ... }
local STICK_ACTION = "SOPTankAimStick"
local function camAxes()
	local cam = workspace.CurrentCamera
	local f = Vector3.new(cam.CFrame.LookVector.X, 0, cam.CFrame.LookVector.Z)
	f = f.Magnitude > 0.01 and f.Unit or Vector3.new(0, 0, -1)
	return f, Vector3.new(-f.Z, 0, f.X) -- camera forward and camera right, flat on the ground
end
local function forwardTap(root)
	local look = Vector3.new(root.CFrame.LookVector.X, 0, root.CFrame.LookVector.Z)
	if look.Magnitude > 0.01 then return root.Position + look.Unit * TAP_DIST end
	return nil
end
local function mouseWant(root, rp)
	local cam = workspace.CurrentCamera
	local mp = UIS:GetMouseLocation()
	local ray = cam:ViewportPointToRay(mp.X, mp.Y)
	local hit = workspace:Raycast(ray.Origin, ray.Direction * 600, rp)
	if hit then return hit.Position end
	local feetY = root.Position.Y - 3
	if math.abs(ray.Direction.Y) > 1e-3 then
		local t = (feetY - ray.Origin.Y) / ray.Direction.Y
		if t > 0 then return ray.Origin + ray.Direction * t end
	end
	return ray.Origin + ray.Direction * MAX
end
-- phones: a joystick on the BLESSING button. v353: sized from the button (56 px on a phone, 83 px on a 1280x720 tablet), read once
-- when the finger lands (the button's press animation shrinks it 10%): dead zone 30% of the button (at least 14 px), full range at
-- 1.6 x the button (84-120 px), which fits in the ~100 px between the button and the right edge of a phone.
local DEAD, REACH, REACH_MIN, REACH_MAX, DEAD_MIN = 0.3, 1.6, 84, 120, 14
local function touchWant(root)
	local off = aim.pos - aim.center
	aim.maxOff = math.max(aim.maxOff or 0, off.Magnitude)
	if off.Magnitude <= aim.dead then return nil end
	local k = math.clamp((off.Magnitude - aim.dead) / (aim.reach - aim.dead), 0, 1)
	local f, r = camAxes()
	local dir = (r * off.X - f * off.Y).Unit -- finger up the screen = away from the camera
	return root.Position + dir * (MIN + (MAX - MIN) * k)
end
-- controllers: the right stick while Y is held. Direction from the camera, how far it is pushed = how far he lands (4-28);
-- a stick left in the middle = forward 10. When the stick springs back to the middle in the same moment Y is let go, the last
-- pushed aim is kept for a short moment so the flop still goes where it was aimed.
local PAD_DEAD, PAD_KEEP = 0.25, 0.18
local function padStick()
	if aim.stick then return aim.stick end
	local ok, st = pcall(function() return UIS:GetGamepadState(aim.pad or Enum.UserInputType.Gamepad1) end)
	if ok and type(st) == "table" then
		for _, io in ipairs(st) do
			if io.KeyCode == Enum.KeyCode.Thumbstick2 then return Vector2.new(io.Position.X, io.Position.Y) end
		end
	end
	return Vector2.new(0, 0)
end
local function padWant(root)
	local s = padStick()
	local m = math.min(s.Magnitude, 1)
	if m < PAD_DEAD then
		if aim.lastPad and os.clock() - aim.lastPadT < PAD_KEEP then return aim.lastPad end
		aim.lastPad = nil
		return forwardTap(root)
	end
	local f, r = camAxes()
	local dir = (r * s.X + f * s.Y).Unit -- stick up = away from the camera
	local k = math.clamp((m - PAD_DEAD) / (1 - PAD_DEAD), 0, 1)
	local w = root.Position + dir * (MIN + (MAX - MIN) * k)
	aim.lastPad, aim.lastPadT = w, os.clock()
	return w
end
local function stickAction(_, state, io)
	if not aim or aim.mode ~= "pad" then return Enum.ContextActionResult.Pass end
	if state == Enum.UserInputState.End or state == Enum.UserInputState.Cancel then
		aim.stick = Vector2.new(0, 0)
	else
		aim.stick = Vector2.new(io.Position.X, io.Position.Y)
	end
	return Enum.ContextActionResult.Sink -- the camera does not turn while he aims
end
local function stopAim()
	local a = aim
	aim = nil
	if a and a.mode == "pad" then pcall(function() CAS:UnbindAction(STICK_ACTION) end) end
	return a
end
local function cast(want)
	hide()
	if not canAim() then return end
	if remote then
		if want then remote:FireServer(nil, want) else remote:FireServer() end
	end
end
local cancelledTouchActivation = false
local function cancel()
	if aim and aim.mode == "touch" then cancelledTouchActivation = true end
	stopAim() hide()
end
-- Cancel interrupted holds without casting. A late release then has no aim to finish.
UIS.WindowFocusReleased:Connect(function() if aim then cancel() end end)
UIS.TextBoxFocused:Connect(function() if aim then cancel() end end)
GuiService.MenuOpened:Connect(function() if aim then cancel() end end)
UIS.GamepadDisconnected:Connect(function(gamepad)
	if aim and aim.mode == "pad" and aim.pad == gamepad then cancel() end
end)
local function begin(mode, input, button)
	if aim or not canAim() then return false end
	cancelledTouchActivation = false -- a fresh accepted hold owns its later activation
	aim = { mode = mode, t0 = os.clock(), input = input, button = button, left = false }
	if mode == "touch" then
		-- the joystick's centre is where the finger first touched the button (same coordinates as the drag, whatever the GUI inset)
		aim.center = Vector2.new(input.Position.X, input.Position.Y)
		aim.pos = aim.center
		local size = 56
		if button then
			local sc = button:FindFirstChildOfClass("UIScale")
			local k = (sc and sc.Scale > 0.05) and sc.Scale or 1
			size = math.max(button.AbsoluteSize.X, button.AbsoluteSize.Y) / k
			if size < 20 then size = 56 end
		end
		aim.size = size
		aim.dead = math.max(size * DEAD, DEAD_MIN)
		aim.reach = math.clamp(size * REACH, REACH_MIN, REACH_MAX)
	elseif mode == "pad" then
		aim.pad = input.UserInputType
		pcall(function()
			CAS:BindActionAtPriority(STICK_ACTION, stickAction, false, Enum.ContextActionPriority.High.Value + 50, Enum.KeyCode.Thumbstick2)
		end)
	end
	return true
end
local function finish()
	local a = stopAim()
	if not a then return end
	local held = os.clock() - a.t0
	if a.mode == "key" or a.mode == "pad" then
		if held < TAP_T or not a.want then hide() cast(nil) return end
		cast(a.want)
	else
		-- never dragged out, or a quick tap where the finger slid a little = forward
		local quick = held < TAP_T and (a.maxOff or 0) < a.dead * 2.2
		if not a.left or quick then hide() cast(nil) return end
		if not a.want then cancel() return end -- dragged back to the middle: cancel
		cast(a.want)
	end
	a.done = os.clock()
end
local lastTouchEnd = 0
RunService.RenderStepped:Connect(function()
	if not aim then return end
	local ok, root = alive()
	if not ok or not isTank() or player:GetAttribute("InRound") ~= true or player:GetAttribute("RoundFrozen") then cancel() return end
	local rp = rayParams()
	local want
	if aim.mode == "key" then
		want = mouseWant(root, rp)
	elseif aim.mode == "pad" then
		want = padWant(root)
	else
		want = touchWant(root)
		if want then aim.left = true end
		if not want and not aim.left and os.clock() - aim.t0 >= TAP_T then -- holding in the middle: preview the forward tap
			want = forwardTap(root)
		end
	end
	if not want then aim.want = nil hide() return end
	local g, grounded, dist, foff = solve(root, want, rp)
	if aim.mode == "touch" and not aim.left then aim.want = nil else aim.want = g end
	if (aim.mode == "key" or aim.mode == "pad") and os.clock() - aim.t0 < 0.08 then return end -- a quick tap shows nothing
	draw(root, g, grounded, dist, foff)
end)
local function padFree()
	return GuiService.SelectedObject == nil -- a controller moving through a menu is not aiming
end
UIS.InputBegan:Connect(function(input, processed)
	if input.KeyCode == Enum.KeyCode.Q then
		if processed or not isTank() then return end
		begin("key", input)
		return
	end
	if input.KeyCode == Enum.KeyCode.ButtonY then
		if processed or not isTank() or not padFree() then return end
		begin("pad", input)
		return
	end
	if input.UserInputType == Enum.UserInputType.MouseButton2 and aim and aim.mode == "key" then cancel() return end
	if input.KeyCode == Enum.KeyCode.ButtonB and aim and aim.mode == "pad" then cancel() return end
end)
-- phones: the touch starts ON the action HUD's BLESSING button (its own InputBegan, like the HUD's press animation). The button
-- is a TextButton, so that finger is the GUI's: Roblox's camera never pans with it and the move stick keeps its own finger.
local hooked = setmetatable({}, { __mode = "k" })
local function hook(b)
	if not b or hooked[b] then return end
	hooked[b] = true
	b.InputBegan:Connect(function(input)
		if input.UserInputType == Enum.UserInputType.Touch and isTank() then begin("touch", input, b)
		elseif input.UserInputType == Enum.UserInputType.MouseButton1 and canAim() then cancelledTouchActivation = false end
	end)
end
task.spawn(function()
	while true do
		local pg = player:FindFirstChildOfClass("PlayerGui")
		local hud = pg and pg:FindFirstChild("SOPActionHUD")
		local b = hud and hud:FindFirstChild("BlessingButton", true)
		if b and b:IsA("GuiObject") then hook(b) end
		local ku = pg and pg:FindFirstChild("KitAbilityUI")
		local sq = ku and ku:FindFirstChild("AbilityBtn", true)
		if sq and sq:IsA("GuiObject") then hook(sq) end
		task.wait(1)
	end
end)
UIS.InputChanged:Connect(function(input)
	if aim and aim.mode == "touch" and input == aim.input then aim.pos = Vector2.new(input.Position.X, input.Position.Y) end
end)
UIS.InputEnded:Connect(function(input)
	if not aim then return end
	if aim.mode == "key" and input.KeyCode == Enum.KeyCode.Q then finish()
	elseif aim.mode == "pad" and input.KeyCode == Enum.KeyCode.ButtonY then finish()
	elseif aim.mode == "touch" and input == aim.input then lastTouchEnd = os.clock() finish() end
end)
player:GetAttributeChangedSignal("CurrentKit"):Connect(function() if aim then cancel() end end)

-- his own landing spot while he flies: the same white circle (no arc, nothing red), gone when he lands
task.spawn(function()
	local ev = RS:WaitForChild("BellyFlopCast", 30)
	if not ev or not ev:IsA("RemoteEvent") then return end
	ev.OnClientEvent:Connect(function(caster, _, land, _, windup, air, radius, ground)
		if caster ~= player or typeof(land) ~= "Vector3" then return end
		hide()
		local g = typeof(ground) == "Vector3" and ground or (land - Vector3.new(0, 3, 0))
		local cam = workspace.CurrentCamera
		local p, fill, rim = makeDisc(cam, "SOPTankLanding")
		if type(radius) == "number" and radius > 0 then p.Size = Vector3.new(radius * 2, 0.05, radius * 2) end
		p.CFrame = CFrame.new(g + Vector3.new(0, 0.08, 0))
		fill.BackgroundTransparency = typeof(ground) == "Vector3" and 0.78 or 0.9
		rim.Transparency = typeof(ground) == "Vector3" and 0.15 or 0.6
		local life = (type(windup) == "number" and windup or 0.35) + (type(air) == "number" and air or 1.6)
		game:GetService("Debris"):AddItem(p, math.clamp(life, 0.5, 4))
	end)
end)

-- KitAbilityUI's on-screen square / the action HUD's BLESSING button call this for the Belly Flop: a touch-aim that just ran (or is
-- running) already handled the press; anything else (a click on the PC square) is a quick tap = flop forward.
_G.SOPTankAim = {
	fromButton = function()
		if cancelledTouchActivation then return end -- ignore the cancelled touch's late button activation
		if aim and aim.mode == "touch" then return end
		if os.clock() - lastTouchEnd < 0.5 then return end
		cast(nil)
	end,
	aiming = function() return aim ~= nil end,
}
````

