-- StarterPickClient v2 (v655, assistant, Nov 3 2026). the owner (Nov 3, 5:26 PM): "whenever a new player joins, instead of default they will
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
-- v820 (assistant, Nov 8 2026): restyled to the white look of the other views (white panels, navy #1E2A4A, slate #5A6785, gold #F5B73B,
--   Common #9AA8BF tag). No lime, same layout, same flow. Also closes itself when the server auto-assigns a starter (timeout).
-- v821 (assistant, Nov 8 2026): the owner 9:08 AM: "Don't have a white background, keep it no background so players can still see the screen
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
local SUB = "Pick one to start. You can roll for more later!"
local HINT_TEXT = "You can get new blessings by rolling!"
local HINT_SUB = "Tap Roll to try your luck"
local HINT_TIME = 8
local LOAD_WAIT_MAX = 16

-- per starter: display order is Tank (left), Kangaroo (middle), Flash (right)
local CARDS = {
	{ name = "Tank", line = "Heavy. Hard to knock off!", idle = 138865142438036,
		c1 = hex("7FC8FF"), c2 = hex("2F6BEA"), glow = hex("5AB0FF"), stats = { 0.35, 0.3, 1.0 } },
	{ name = "Kangaroo", line = "Jumps super high!", idle = 81328743002482,
		c1 = hex("FFC56B"), c2 = hex("F0700F"), glow = hex("FFA040"), stats = { 0.6, 1.0, 0.35 } },
	{ name = "Flash", line = "Super fast. Dash away!", idle = 95923169065176,
		c1 = hex("FFF06A"), c2 = hex("FF9A0A"), glow = hex("FFD22E"), stats = { 1.0, 0.5, 0.22 } },
}
if not FLASH_READY then table.remove(CARDS, 3) end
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
			new("ImageLabel", { Name = "Art2D", BackgroundTransparency = 1, Size = UDim2.fromScale(0.8, 0.8), AnchorPoint = Vector2.new(0.5, 0.5),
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
		if s then s.Text = t s.TextColor3 = col or INK end
	end
end

local function refresh()
	for _, c in ipairs(cardsUI) do
		local on = selected == c.d.name
		local dim = selected ~= nil and not on
		tween(c.ring, 0.18, { Transparency = on and 0 or 1, Thickness = on and 5 or 0 })
		tween(c.lift, 0.22, { Position = UDim2.fromScale(0.5, on and 0.47 or 0.5) }, Enum.EasingStyle.Back)
		tween(c.shade, 0.2, { BackgroundTransparency = dim and 0.45 or 1 })
		if sending then
			c.btnLabel.Text = on and "..." or "CHOOSE"
		else
			c.btnLabel.Text = on and "CONFIRM" or "CHOOSE"
		end
		c.btnGrad.Color = on and ColorSequence.new(hex("FFB347"), hex("F08A24")) or ColorSequence.new(hex("FFD67A"), hex("F5B73B"))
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
	local th = math.clamp(H * (phone and 0.09 or 0.08), 24, 70)
	local sh = math.clamp(H * 0.038, 13, 26)
	local topY = inset + math.max(6, H * 0.025)
	root.Title.Position = UDim2.fromOffset(W / 2, topY)
	root.Title.Size = UDim2.fromOffset(W * 0.92, th)
	root.Sub.Position = UDim2.fromOffset(W / 2, topY + th + 2)
	root.Sub.Size = UDim2.fromOffset(W * 0.9, sh)
	local cardsTop = topY + th + sh + math.max(8, H * 0.03)
	local cardsH = H - cardsTop - math.max(8, H * 0.04)
	local n = #cardsUI
	local feat = 1.07 -- the middle card is a little bigger
	local gap = math.clamp(W * 0.02, 8, 30)
	local maxW = W * 0.95
	local cw = math.min((maxW - gap * (n - 1)) / (n - 1 + feat), cardsH / feat * 0.74)
	local ch = cw / 0.74
	if ch * feat > cardsH then ch = cardsH / feat cw = ch * 0.74 end
	local totalW = cw * (n - 1 + feat) + gap * (n - 1)
	local x = (W - totalW) / 2
	for i, c in ipairs(cardsUI) do
		local f = (n == 3 and i == 2) and feat or 1
		local w, h = cw * f, ch * f
		c.slot.Size = UDim2.fromOffset(w, h)
		c.slot.Position = UDim2.fromOffset(x + w / 2, cardsTop + cardsH / 2)
		x += w + gap
		c.stats.Visible = h >= 250
		local small = h < 250
		-- avatar takes more room when the stat bars are hidden
		c.avatarBox.Size = UDim2.fromScale(0.94, small and 0.6 or 0.5)
		c.nameL.Position = UDim2.fromScale(0.5, small and 0.66 or 0.565)
		c.lineL.Position = UDim2.fromScale(0.5, small and 0.745 or 0.645)
	end
end

local function cardFrame(parent, d, index)
	local c = { d = d }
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
	local shadow = new("Frame", { Name = "Shadow", BackgroundColor3 = INK, BackgroundTransparency = 0.84,
		Position = UDim2.new(0, 0, 0, 7), Size = UDim2.fromScale(1, 1), ZIndex = 1 }, lift)
	corner(shadow, UDim.new(0, 20))
	-- the card body: dark glass with a colour wash from the top
	local card = new("Frame", { Name = "Card", BackgroundColor3 = WHITE, Size = UDim2.fromScale(1, 1), ZIndex = 2,
		ClipsDescendants = true }, lift)
	corner(card, UDim.new(0, 20))
	local bodyStroke = stroke(card, 3, WHITE)
	grad(bodyStroke, d.c1, d.c2, 90)
	local wash = new("Frame", { Name = "Wash", BackgroundColor3 = WHITE, Size = UDim2.fromScale(1, 1), ZIndex = 2, BorderSizePixel = 0 }, card)
	corner(wash, UDim.new(0, 20))
	local wg = grad(wash, d.c1, d.c2, 90)
	wg.Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.45), NumberSequenceKeypoint.new(0.5, 0.82),
		NumberSequenceKeypoint.new(1, 1) })
	-- slow sunburst + soft glow behind the avatar (the Shop's own images)
	local raysImg
	if ART.rays then
		raysImg = new("ImageLabel", { Name = "Rays", BackgroundTransparency = 1, Image = ART.rays, AnchorPoint = Vector2.new(0.5, 0.5),
			Position = UDim2.fromScale(0.5, 0.3), Size = UDim2.fromScale(1.5, 1.5), SizeConstraint = Enum.SizeConstraint.RelativeXX,
			ImageColor3 = d.c1, ImageTransparency = 0.55, ZIndex = 3 }, card)
	end
	if ART.glow then
		new("ImageLabel", { Name = "Glow", BackgroundTransparency = 1, Image = ART.glow, AnchorPoint = Vector2.new(0.5, 0.5),
			Position = UDim2.fromScale(0.5, 0.32), Size = UDim2.fromScale(1.05, 1.05), SizeConstraint = Enum.SizeConstraint.RelativeXX,
			ImageColor3 = d.glow, ImageTransparency = 0.25, ZIndex = 3 }, card)
	end
	c.rays = raysImg
	-- gloss across the top
	local gloss = new("Frame", { Name = "Gloss", BackgroundColor3 = WHITE, Size = UDim2.fromScale(1, 0.22), ZIndex = 4, BorderSizePixel = 0 }, card)
	corner(gloss, UDim.new(0, 20))
	local gg = new("UIGradient", { Rotation = 90 }, gloss)
	gg.Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.78), NumberSequenceKeypoint.new(1, 1) })
	-- rarity tag
	local tag = new("Frame", { Name = "Tag", AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.fromScale(0.5, 0.035),
		Size = UDim2.fromScale(0.42, 0.07), BackgroundColor3 = WHITE, ZIndex = 7 }, card)
	corner(tag, UDim.new(1, 0))
	tag.BackgroundColor3 = COMMON
	stroke(tag, 2, WHITE)
	local tagL = text(tag, { Text = "COMMON", TextColor3 = WHITE, Size = UDim2.fromScale(0.86, 0.8),
		AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), ZIndex = 8 })
	maxText(tagL, 22, 8)
	-- the avatar
	local avatarBox = new("Frame", { Name = "AvatarBox", BackgroundTransparency = 1, AnchorPoint = Vector2.new(0.5, 0),
		Position = UDim2.fromScale(0.5, 0.075), Size = UDim2.fromScale(0.94, 0.5), ZIndex = 5 }, card)
	c.avatarBox = avatarBox
	-- name + line
	local nameL = text(card, { Name = "BlessingName", Text = string.upper(d.name), AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.fromScale(0.5, 0.565), Size = UDim2.fromScale(0.9, 0.1), ZIndex = 8 })
	maxText(nameL, 46, 10)
	nameL.TextColor3 = INK
	stroke(nameL, 3, WHITE, Enum.ApplyStrokeMode.Contextual)
	local ng = nil
	local _ = ng
	c.nameL = nameL
	local lineL = text(card, { Name = "Line", Text = d.line, AnchorPoint = Vector2.new(0.5, 0.5), TextColor3 = SLATE,
		Position = UDim2.fromScale(0.5, 0.645), Size = UDim2.fromScale(0.88, 0.06), ZIndex = 8 })
	maxText(lineL, 22, 8)
	stroke(lineL, 1.5, WHITE, Enum.ApplyStrokeMode.Contextual)
	c.lineL = lineL
	-- stat bars
	local stats = new("Frame", { Name = "Stats", BackgroundTransparency = 1, AnchorPoint = Vector2.new(0.5, 0),
		Position = UDim2.fromScale(0.5, 0.69), Size = UDim2.fromScale(0.84, 0.15), ZIndex = 7 }, card)
	c.stats = stats
	c.fills = {}
	for si, sname in ipairs(STAT_NAMES) do
		local row = new("Frame", { BackgroundTransparency = 1, Position = UDim2.fromScale(0, (si - 1) / 3), Size = UDim2.fromScale(1, 1 / 3), ZIndex = 7 }, stats)
		local sl = text(row, { Text = sname, TextXAlignment = Enum.TextXAlignment.Left, Size = UDim2.fromScale(0.36, 0.78),
			AnchorPoint = Vector2.new(0, 0.5), Position = UDim2.fromScale(0, 0.5), TextColor3 = SLATE, ZIndex = 8 })
		maxText(sl, 16, 7)
		local track = new("Frame", { BackgroundColor3 = hex("DCE2EC"), BackgroundTransparency = 0, AnchorPoint = Vector2.new(0, 0.5),
			Position = UDim2.fromScale(0.4, 0.5), Size = UDim2.fromScale(0.6, 0.42), ZIndex = 8 }, row)
		corner(track, UDim.new(1, 0))
		local fill = new("Frame", { BackgroundColor3 = WHITE, Size = UDim2.fromScale(0, 1), ZIndex = 9 }, track)
		corner(fill, UDim.new(1, 0))
		grad(fill, d.c1, d.c2, 0)
		c.fills[si] = { fill = fill, v = d.stats[si] }
	end
	-- CHOOSE button: the face frame carries this script's scales (the game's button polish owns the button's own UIScale)
	-- v(Nov 9 phone layouts p2): on a landscape phone the 0.105-tall button was ~24 px; phones get a 0.15-tall one (~35 px)
	-- in the empty band under the description. PC / tablet / console unchanged.
	local pickPhone = false
	pcall(function() pickPhone = require(game:GetService("ReplicatedStorage"):WaitForChild("DeviceProfile", 5)).IsPhone == true end)
	local bw = new("Frame", { Name = "ChooseWrap", BackgroundTransparency = 1, AnchorPoint = Vector2.new(0.5, 1),
		Position = UDim2.fromScale(0.5, pickPhone and 0.975 or 0.965), Size = UDim2.fromScale(0.8, pickPhone and 0.15 or 0.105), ZIndex = 9 }, card)
	local bwScale = new("UIScale", { Scale = 1 }, bw)
	local btnDrop = new("Frame", { BackgroundColor3 = hex("C98A12"), Position = UDim2.new(0, 0, 0, 4), Size = UDim2.fromScale(1, 1), ZIndex = 9 }, bw)
	corner(btnDrop, UDim.new(1, 0))
	local btn = new("TextButton", { Name = "Choose", Text = "", AutoButtonColor = false, BackgroundColor3 = WHITE,
		Size = UDim2.fromScale(1, 1), ZIndex = 10 }, bw)
	corner(btn, UDim.new(1, 0))
	stroke(btn, 2, WHITE)
	c.btnGrad = grad(btn, hex("FFD67A"), hex("F5B73B"), 90)
	local bl = text(btn, { Name = "Label", Text = "CHOOSE", Size = UDim2.fromScale(0.8, 0.66), AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.fromScale(0.5, 0.5), ZIndex = 11 })
	maxText(bl, 30, 9)
	stroke(bl, 2, hex("B5770A"), Enum.ApplyStrokeMode.Contextual)
	c.btnLabel = bl
	c.btn = btn
	-- selected ring + dim shade
	local ring = new("Frame", { Name = "Ring", BackgroundTransparency = 1, Size = UDim2.fromScale(1, 1), ZIndex = 12 }, lift)
	corner(ring, UDim.new(0, 20))
	c.ring = stroke(ring, 0, GOLD)
	c.ring.Transparency = 1
	local shade = new("Frame", { Name = "Shade", BackgroundColor3 = WHITE, BackgroundTransparency = 1,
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
	setSub("Your first blessing. Roll for more anytime!", hex("C98A12"))
	local flash = root:FindFirstChild("Flash")
	if flash then
		flash.BackgroundTransparency = 0.75
		tween(flash, 0.5, { BackgroundTransparency = 1 })
	end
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
	-- slow light sweep behind everything
	local sweep = new("Frame", { Name = "Sweep", BackgroundColor3 = GOLD, BackgroundTransparency = 0.94, AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.fromScale(0.5, 0.55), Size = UDim2.fromScale(0.9, 0.9), SizeConstraint = Enum.SizeConstraint.RelativeYY, ZIndex = 0 }, root)
	corner(sweep, UDim.new(1, 0))
	local sg = new("UIGradient", {}, sweep)
	sg.Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 1), NumberSequenceKeypoint.new(0.5, 0.2), NumberSequenceKeypoint.new(1, 1) })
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
	title.TextColor3 = INK
	stroke(title, 4, WHITE, Enum.ApplyStrokeMode.Contextual)
	local sub = text(root, { Name = "Sub", Text = SUB, AnchorPoint = Vector2.new(0.5, 0), TextColor3 = INK, ZIndex = 20 })
	maxText(sub, 26, 9)
	stroke(sub, 2.5, WHITE, Enum.ApplyStrokeMode.Contextual)
	-- cards
	local holder = new("Frame", { Name = "Cards", BackgroundTransparency = 1, Size = UDim2.fromScale(1, 1), ZIndex = 2 }, root)
	for i, d in ipairs(CARDS) do
		local c = cardFrame(holder, d, i)
		c.onConfirm = function() task.spawn(confirm, d.name) end
		table.insert(cardsUI, c)
	end
	-- white flash (celebration) + black fade (close)
	new("Frame", { Name = "Flash", BackgroundColor3 = WHITE, BackgroundTransparency = 1, Size = UDim2.fromScale(1, 1), ZIndex = 40, Active = false }, root)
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
	local t0 = os.clock()
	RunService:BindToRenderStep("StarterPickSpin", Enum.RenderPriority.Last.Value, function(dt)
		if not gui then return end
		local t = os.clock() - t0
		for _, c in ipairs(cardsUI) do
			local st = steppers[c.d.name]
			if st then st(dt, (hover[c.d.name] or selected == c.d.name) and 2.2 or 1) end
			if c.rays then c.rays.Rotation = (t * 6 + c.index * 40) % 360 end
		end
		sweep.Rotation = (t * 8) % 360
		for _, pair in ipairs({ { titleShadow, title, 3, 4 }, { subShadow, sub, 2, 2 } }) do
			local sh, src = pair[1], pair[2]
			if src.Parent then
				sh.Size = src.Size
				sh.Position = src.Position + UDim2.fromOffset(pair[3], pair[4])
				sh.Text = src.Text
				sh.TextTransparency = 0.55 + 0.45 * src.TextTransparency
			end
		end
		local selC = selected and not sending and not finished
		for _, c in ipairs(cardsUI) do
			if selC and selected == c.d.name then
				c.btnLabel.TextTransparency = 0.15 * (0.5 + 0.5 * math.sin(t * 6))
			else
				c.btnLabel.TextTransparency = 0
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
	local twg = grad(tw, hex("FFF4DC"), hex("F3F6FB"), 0)
	twg.Transparency = NumberSequence.new(0.2)
	local l1 = text(toast, { Name = "Msg", Text = HINT_TEXT, Position = UDim2.fromScale(0.04, 0.08), Size = UDim2.fromScale(0.92, 0.54), ZIndex = 8 })
	maxText(l1, 34, 12)
	l1.TextColor3 = INK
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
		TextColor3 = SLATE, ZIndex = 8 })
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
			local bob = 0.5 + 0.5 * math.sin(t * 7)
			local mid = from + dir * 0.5 + (dir.Magnitude > 0 and dir.Unit or Vector2.new(-1, 0)) * (bob * 8)
			arrow.Visible = true
			arrow.Position = UDim2.fromOffset(mid.X, mid.Y)
			arrow.Size = UDim2.fromOffset(len, math.clamp(len * 0.55, 22, 44))
			arrow.Rotation = math.deg(math.atan2(dir.Y, dir.X)) + 180
			ring.Visible = true
			local pulse = 1 + 0.12 * (0.5 + 0.5 * math.sin(t * 5))
			ring.Position = UDim2.fromOffset(bc.X, bc.Y)
			ring.Size = UDim2.fromOffset(bs.X * 1.2 * pulse, bs.Y * 1.2 * pulse)
			rs.Transparency = 0.15 + 0.4 * (0.5 + 0.5 * math.sin(t * 5))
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
