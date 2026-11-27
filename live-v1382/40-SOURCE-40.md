# v1382 source pack 40

Dated Nov 26, 2026 reference, exported Nov 26. Not the current game. Redacted placeholders must never be deployed. These are excerpts from separate scripts, not one executable file. Use the script index to find every part and its original path. No code has been changed.

## s0452-part-1

Path: `StarterPlayer/StarterPlayerScripts/ItemClient.client.lua`

Class: LocalScript. Source line 1; part 1 of 4. Full script SHA-256: `dafbe65c50c2958e4d4be05224b8f18999d111689ac625256d4d0468440af7ae`.

````lua
local AimFeel=require(game:GetService("ReplicatedStorage"):WaitForChild("ItemSystem"):WaitForChild("AimFeelCore"))
-- ItemClient (Tab, v96 ITEM OVERHAUL, Oct 12 2026): the client side of every round item, in ONE place.
-- Tools carry no scripts any more; this watches what you hold (ItemDefs id) and does input, animation, aiming
-- (ItemSystem.AimController), local feedback and every item effect other people cause (ItemRemotes.ItemFX).
-- PC: hold left mouse to draw/charge (mouse aims while drawing), click to swing/use. Mobile: hold the screen or the
-- FIRE button, drag to aim, release. Gamepad: hold/release R2.
local Players = game:GetService("Players")
local RS = game:GetService("ReplicatedStorage")
local UIS = game:GetService("UserInputService")
local CAS = game:GetService("ContextActionService")
local RunService = game:GetService("RunService")
local Workspace = game:GetService("Workspace")
local TweenService = game:GetService("TweenService")
local Debris = game:GetService("Debris")
local TNT_BEEP = "rbxassetid://7743999789" -- v201: the game's own countdown Beep (SoundManager.Beep), reused for the TNT 5-4-3-2-1

local player = Players.LocalPlayer
local ItemSystem = RS:WaitForChild("ItemSystem", 30)
if not ItemSystem then return end
local Defs = require(ItemSystem:WaitForChild("ItemDefs"))
local Ballistics = require(ItemSystem:WaitForChild("Ballistics"))
local AimController = require(ItemSystem:WaitForChild("AimController"))
local AimInput = require(ItemSystem:WaitForChild("AimInput")) -- v196 touch / gamepad aim
local AimCore = require(ItemSystem:WaitForChild("AimCore")) -- v359 aim numbers + assist maths
local AimCamera = require(ItemSystem:WaitForChild("AimCamera")) -- v359 smooth look + slowdown aim assist
local AimCrosshair = require(ItemSystem:WaitForChild("AimCrosshair")) -- Nov 2: the ONE shared crosshair (no assist)
local PFX = require(ItemSystem:WaitForChild("ProjectileFX"))
local Anims = require(ItemSystem:WaitForChild("ItemAnims"))
-- v285 Hookshot rework: claw / cable / bite / reel / aim hint (look only). Optional: the old visuals run if it's missing.
local HookFX = nil
pcall(function() local m = ItemSystem:FindFirstChild("HookshotFX") if m then HookFX = require(m) end end)
-- v287 item sound + hit-feel pass: each item's own sound set (pitch varied) + the attacker's hit-confirm. Optional: the old
-- sounds play if it's missing. Client feel only (no damage / knockback / range / cooldown / ammo change).
local Feel = nil
pcall(function() local m = ItemSystem:FindFirstChild("ItemFeel") if m then Feel = require(m) end end)
-- v287 mix: every item sound goes through ReplicatedStorage.SOPAudio (SoundGroup SOP_SFX + pitch jitter; the attacker's
-- hit-confirm tick becomes a metal click instead of the menu click). Optional.
local SOPA = nil
pcall(function() local m = RS:FindFirstChild("SOPAudio") if m then SOPA = require(m) end end)
local remotes = RS:WaitForChild("ItemRemotes", 30)
if not remotes then return end
local actionEv = remotes:WaitForChild("ItemAction")
local fxEv = remotes:WaitForChild("ItemFX")
-- Launch intent only: reads existing movement, never captures or changes controls.
do
	task.spawn(function()
		local event = remotes:WaitForChild("LaunchSteerIntent", 15)
		if not event or not event:IsA("RemoteEvent") then return end
		local elapsed, sequence, focused, stopped = 0, 0, true, false
		local lastCharacter, lastRound, lastMove
		local connections = {}
		local function connect(signal, callback)
			table.insert(connections, signal:Connect(callback))
		end
		local function reset()
			lastCharacter, lastRound, lastMove = nil, nil, nil
		end
		connect(UIS.WindowFocusReleased, function() focused = false end)
		connect(UIS.WindowFocused, function() focused = true end)
		connect(player.CharacterRemoving, reset)
		connect(event:GetAttributeChangedSignal("Round"), reset)
		connect(script.Destroying, function()
			stopped = true
			for _, connection in ipairs(connections) do connection:Disconnect() end
			table.clear(connections)
		end)
		connect(RunService.Heartbeat, function(dt)
			if stopped then return end
			elapsed += dt
			if elapsed < 0.1 then return end
			elapsed = 0 -- Never catch up with a burst after a long frame.
			local round = event:GetAttribute("Round")
			local character = player.Character
			local hum = character and character:FindFirstChildOfClass("Humanoid")
			if event:GetAttribute("Enabled") ~= true or type(round) ~= "number" or round < 1
				or player:GetAttribute("InRound") ~= true or player:GetAttribute("RoundFrozen") == true
				or not character or not character.Parent or not hum or hum.Health <= 0
				or type(character:GetAttribute("ChronosStasis")) == "number" then
				reset()
				return
			end
			local move = focused and not UIS:GetFocusedTextBox() and hum.MoveDirection or Vector3.zero
			move = Vector3.new(move.X, 0, move.Z)
			if move.Magnitude < 0.001 then move = Vector3.zero end
			if lastCharacter == character and lastRound == round and lastMove == Vector3.zero and move == Vector3.zero then return end
			sequence += 1
			event:FireServer({character=character, round=round, sequence=sequence, stamp=Workspace:GetServerTimeNow(), movement=move})
			lastCharacter, lastRound, lastMove = character, round, move
		end)
	end)
end


local WHITE = Color3.fromRGB(255, 255, 255)
local GOLD = Color3.fromRGB(255, 226, 120)
-- v285 (rev3 look): the generic hit burst used each item's ItemDefs colour (Swap Blaster purple, Hookshot red, Launch Pad teal ...),
-- which is off the rev3 palette. Look only: ItemDefs is untouched (its colour also drives the interface); this table = v284 palette284
-- (RevampFX REV3 colours + LabFX main colours). Items not listed (Fireball, Phoenix Feather: rev3 neon fire) keep their ItemDefs colour.
local REV3_BURST = {
	Sword = Color3.fromRGB(255, 179, 26),
	SlamHammer = Color3.fromRGB(214, 122, 58),
	Longbow = Color3.fromRGB(70, 190, 110),
	FreezeRay = Color3.fromRGB(159, 227, 255),
	Hookshot = Color3.fromRGB(230, 161, 36),
	SwapBlaster = Color3.fromRGB(20, 194, 180),
	BlackHoleBomb = Color3.fromRGB(43, 240, 255),
	BananaPeel = Color3.fromRGB(255, 210, 30),
	LaunchPad = Color3.fromRGB(255, 194, 26),
	Shield = Color3.fromRGB(255, 179, 26),
	GustFan = Color3.fromRGB(60, 200, 150),
	TurboSoda = Color3.fromRGB(140, 242, 26),
	ThunderBat = Color3.fromRGB(255, 220, 60),
	FrostAxe = Color3.fromRGB(140, 215, 255),
	ShadowKnife = Color3.fromRGB(160, 64, 255),
	MagmaWrench = Color3.fromRGB(255, 110, 30),
	WindSword = Color3.fromRGB(58, 168, 255),
	CycloneMachete = Color3.fromRGB(255, 90, 170),
	BubbleWand = Color3.fromRGB(255, 122, 217),
	CometGauntlet = Color3.fromRGB(255, 179, 26),
	SpringGlove = Color3.fromRGB(255, 70, 70),
}
local function burstColor(itemId, def)
	return (itemId and REV3_BURST[itemId]) or (def and def.color) or GOLD
end

-- ===================== sounds & small effects =====================
local function sound(name, at, volMul)
	local s = Defs.Sounds[name]
	if not s then return end
	local snd = Instance.new("Sound")
	snd.SoundId = s.id
	snd.Volume = (s.vol or 0.5) * (volMul or 1)
	snd.PlaybackSpeed = (s.speed or 1) * (0.95 + math.random() * 0.1) -- v287: fixed-speed sounds (Drum) vary too
	snd.RollOffMinDistance = 12
	snd.RollOffMaxDistance = 160
	if SOPA then pcall(SOPA.dress, snd, name) end -- v287: group + pitch jitter, set before parenting
	if typeof(at) == "Vector3" then
		local a = Instance.new("Attachment")
		a.WorldPosition = at
		a.Parent = Workspace.Terrain
		snd.Parent = a
		Debris:AddItem(a, 4)
	elseif typeof(at) == "Instance" then
		snd.Parent = at
	else
		snd.Parent = Workspace.CurrentCamera -- 2D (UI) sound
	end
	snd:Play()
	Debris:AddItem(snd, 4)
	return snd
end

-- v287: an item's own sound (ItemFeel set, pitch varied) or, without one, the old named sound
local function isound(itemId, role, fallback, at, volMul)
	if Feel then
		local ok, s = pcall(Feel.play, itemId, role, at, volMul)
		if ok and s then return s end
	end
	return sound(fallback, at, volMul)
end
-- v287: the attacker's hit-confirm with no single target (a blast, a trap): camera kick + hit-stop, scaled by weight class
local function confirmHit(itemId, big)
	if Feel then pcall(Feel.confirm, itemId, big) end
end

local function burst(pos, color, count, speed, size, texture)
	local a = Instance.new("Attachment")
	a.WorldPosition = pos
	a.Parent = Workspace.Terrain
	local pe = Instance.new("ParticleEmitter")
	pe.Texture = texture or "rbxasset://textures/particles/sparkles_main.dds"
	pe.Rate = 0
	pe.Lifetime = NumberRange.new(0.25, 0.45)
	pe.Speed = NumberRange.new(speed * 0.5, speed)
	pe.SpreadAngle = Vector2.new(180, 180)
	pe.Drag = 6
	pe.LightEmission = 0.9
	pe.Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, size), NumberSequenceKeypoint.new(1, 0) })
	pe.Color = ColorSequence.new(color)
	pe.Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0), NumberSequenceKeypoint.new(1, 1) })
	pe.Parent = a
	pe:Emit(count)
	Debris:AddItem(a, 1)
end

local function ringFx(pos, color, from, to, dur)
	local p = Instance.new("Part")
	p.Shape = Enum.PartType.Cylinder
	p.Size = Vector3.new(0.15, from, from)
	p.CFrame = CFrame.new(pos) * CFrame.Angles(0, 0, math.rad(90))
	p.Material = Enum.Material.Neon
	p.Color = color
	p.Transparency = 0.2
	p.Anchored = true p.CanCollide = false p.CanQuery = false p.CanTouch = false p.CastShadow = false
	p.Parent = PFX.folder()
	TweenService:Create(p, TweenInfo.new(dur, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), { Size = Vector3.new(0.05, to, to), Transparency = 1 }):Play()
	Debris:AddItem(p, dur + 0.1)
end

local function flashModel(model, color)
	if not model or not model.Parent then return end
	local h = Instance.new("Highlight")
	h.FillColor = color or WHITE
	h.FillTransparency = 0.35
	h.OutlineTransparency = 1
	h.DepthMode = Enum.HighlightDepthMode.Occluded
	h.Parent = model
	TweenService:Create(h, TweenInfo.new(0.28), { FillTransparency = 1 }):Play()
	Debris:AddItem(h, 0.35)
end

local shakeUntil, shakeMag = 0, 0
local function shake(mag, dur)
	if Feel and Feel.motionOff() then return end -- v287: Reduced Motion / Camera Shake off = no item shake
	shakeMag = math.max(shakeMag, mag)
	shakeUntil = math.max(shakeUntil, os.clock() + dur)
end
RunService:BindToRenderStep("SOPItemShake", Enum.RenderPriority.Camera.Value + 1, function()
	local now = os.clock()
	if now < shakeUntil then
		local k = (shakeUntil - now) * shakeMag
		local cam = Workspace.CurrentCamera
		cam.CFrame = cam.CFrame * CFrame.Angles(math.rad((math.random() - 0.5) * k), math.rad((math.random() - 0.5) * k), 0)
	else
		shakeMag = 0
	end
end)

-- ===================== reticle =====================
local pg = player:WaitForChild("PlayerGui")
local old = pg:FindFirstChild("SOPAimGui")
if old then old:Destroy() end
local gui = Instance.new("ScreenGui")
gui.Name = "SOPAimGui"
gui.IgnoreGuiInset = true
gui.ResetOnSpawn = false
gui.DisplayOrder = 5
gui.Enabled = false
gui.Parent = pg
local center = Instance.new("Frame")
center.AnchorPoint = Vector2.new(0.5, 0.5)
center.Position = UDim2.fromScale(0.5, 0.5)
center.Size = UDim2.fromOffset(60, 60)
center.BackgroundTransparency = 1
center.Parent = gui
local dot = Instance.new("Frame")
dot.AnchorPoint = Vector2.new(0.5, 0.5)
dot.Position = UDim2.fromScale(0.5, 0.5)
dot.Size = UDim2.fromOffset(5, 5)
dot.BackgroundColor3 = WHITE
dot.BorderSizePixel = 0
dot.Parent = center
Instance.new("UICorner", dot).CornerRadius = UDim.new(1, 0)
local function stroke(f) local s = Instance.new("UIStroke") s.Thickness = 1 s.Color = Color3.new(0, 0, 0) s.Transparency = 0.55 s.Parent = f end
stroke(dot)
local ticks = {}
for i, d in ipairs({ Vector2.new(0, -1), Vector2.new(0, 1), Vector2.new(-1, 0), Vector2.new(1, 0) }) do
	local t = Instance.new("Frame")
	t.AnchorPoint = Vector2.new(0.5, 0.5)
	t.Size = (d.X == 0) and UDim2.fromOffset(2, 8) or UDim2.fromOffset(8, 2)
	t.BackgroundColor3 = WHITE
	t.BorderSizePixel = 0
	t.Parent = center
	stroke(t)
	ticks[i] = { f = t, d = d }
end
local function setSpread(px)
	for _, t in ipairs(ticks) do t.f.Position = UDim2.new(0.5, t.d.X * px, 0.5, t.d.Y * px) end
end
setSpread(13)
-- v194 (the owner: "there shouldn't be a crosshair especially on mobile and Xbox"): the dot + ticks are never shown on any
-- device and the PC mouse cursor is never hidden. The aim is the arc + landing ring while you draw (and the purple
-- highlight on your target for point-and-click items). The charge bar and the hit marker flash stay.
dot.Visible = false
for _, t in ipairs(ticks) do t.f.Visible = false end
local barBack = Instance.new("Frame")
barBack.AnchorPoint = Vector2.new(0.5, 0)
barBack.Position = UDim2.new(0.5, 0, 0.5, 26)
barBack.Size = UDim2.fromOffset(54, 4)
barBack.BackgroundColor3 = Color3.new(0, 0, 0)
barBack.BackgroundTransparency = 0.55
barBack.BorderSizePixel = 0
barBack.Visible = false
barBack.Parent = gui
Instance.new("UICorner", barBack).CornerRadius = UDim.new(1, 0)
local bar = Instance.new("Frame")
bar.Size = UDim2.fromScale(0, 1)
bar.BackgroundColor3 = WHITE
bar.BorderSizePixel = 0
bar.Parent = barBack
Instance.new("UICorner", bar).CornerRadius = UDim.new(1, 0)
local hitmark = {}
for i = 1, 4 do
	local h = Instance.new("Frame")
	h.AnchorPoint = Vector2.new(0.5, 0.5)
	h.Size = UDim2.fromOffset(2, 9)
	h.Rotation = 45 + 90 * (i - 1)
	local a = math.rad(45 + 90 * (i - 1))
	h.Position = UDim2.new(0.5, math.sin(a) * 11, 0.5, -math.cos(a) * 11)
	h.BackgroundColor3 = WHITE
	h.BackgroundTransparency = 1
	h.BorderSizePixel = 0
	h.Parent = center
	hitmark[i] = h
end
local function showHitmarker(big)
	pcall(function() require(ItemSystem:WaitForChild("AimCrosshair")).flash(big) end) -- Nov 2
	for _, h in ipairs(hitmark) do
		h.BackgroundTransparency = 0
		h.BackgroundColor3 = AimFeel.on() and (big and Color3.fromRGB(255,85,85) or WHITE) or (big and GOLD or WHITE)
		TweenService:Create(h, TweenInfo.new(AimFeel.on() and 0.15 or 0.35), { BackgroundTransparency = 1 }):Play()
	end
end
-- Private server-confirmed own item hits. Replace the old +knockback text pop with
-- the existing shared target paint, never with an input/swing or another player's stamp.
-- BEGIN-CONFIRM-CORE (pure sequence acceptance; the same bounded replay rules as before)
local CONFIRM_SEQ_WINDOW, CONFIRM_SEQ_JUMP, CONFIRM_GAP = 32, 1000000, 0.5
local function confirmAccept(s, seq, attackerId, myId, boot)
	if type(seq) ~= "number" or seq ~= seq or seq < 1 or seq % 1 ~= 0 or seq == math.huge then return false end
	if attackerId == nil or attackerId ~= myId then return false end
	if type(boot) ~= "number" or boot ~= boot then return false end
	if s.boot ~= boot then s.boot, s.seen, s.maxSeq = boot, {}, 0 end
	if seq > s.maxSeq + CONFIRM_SEQ_JUMP then return false end -- absurd jump: not a counter we know
	if s.seen[seq] then return false end
	if seq <= s.maxSeq - CONFIRM_SEQ_WINDOW then return false end -- too old to tell from a replay
	s.seen[seq] = true
	if seq > s.maxSeq then
		s.maxSeq = seq
		for k in pairs(s.seen) do if k <= s.maxSeq - CONFIRM_SEQ_WINDOW then s.seen[k] = nil end end
	end
	return true
end
-- END-CONFIRM-CORE
local confirmState = { seen = {}, maxSeq = 0, boot = nil }
local confirmLast = setmetatable({}, { __mode = "k" })
local function knockConfirmed(victim, seq, attackerId, boot)
	if not confirmAccept(confirmState, seq, attackerId, player.UserId, boot) then return end
	if typeof(victim) ~= "Instance" or not victim:IsA("Model") or victim == player.Character or not victim.Parent then return end
	local hum = victim:FindFirstChildOfClass("Humanoid")
	local root = victim:FindFirstChild("HumanoidRootPart") or victim.PrimaryPart
	if not hum or hum.Health <= 0 or not root then return end
	local now = os.clock()
	local last = confirmLast[victim]
	if last and now - last < CONFIRM_GAP then return end
	if Feel and Feel.confirmedHit and Feel.confirmedHit(victim) then confirmLast[victim] = now end
end

local note = Instance.new("TextLabel")
note.AnchorPoint = Vector2.new(0.5, 0)
note.Position = UDim2.new(0.5, 0, 0.5, 36)
note.Size = UDim2.fromOffset(200, 22)
note.BackgroundTransparency = 1
note.Font = Enum.Font.GothamBold
note.TextSize = 15
note.TextColor3 = WHITE
note.TextStrokeTransparency = 0.5
note.TextTransparency = 1
note.Text = ""
local noteGui = pg:FindFirstChild("SOPItemNote")
if noteGui then noteGui:Destroy() end
noteGui = Instance.new("ScreenGui")
noteGui.Name = "SOPItemNote"
noteGui.IgnoreGuiInset = true
noteGui.ResetOnSpawn = false
noteGui.DisplayOrder = 5
noteGui.Parent = pg
note.Parent = noteGui -- always visible (the reticle gui is only on for aimed items)
local function flashNote(text)
	if not gui.Enabled then note.Position = UDim2.new(0.5, 0, 0.5, 36) end
	note.Text = text
	note.TextTransparency = 0
	TweenService:Create(note, TweenInfo.new(0.9, Enum.EasingStyle.Quad, Enum.EasingDirection.In), { TextTransparency = 1 }):Play()
end
-- Nov 8 (Tab, denied-press feedback; owner: "do all of them"): a refused press says why in the small white toast
-- (ReplicatedStorage.SOPDenyToast: about 1.2 s, the same reason at most once per 0.5 s). Falls back to the note above.
local DenyToast = nil
pcall(function() DenyToast = require(RS:WaitForChild("SOPDenyToast", 5)) end)
local function denyNote(text, key, name)
	if DenyToast and DenyToast.show then
		local ok = pcall(DenyToast.show, text, key, name)
		if ok then return end
	end
	flashNote(text)
end

-- v108: what is this item? The first 2 times you pull out each item (per session) a small card above the hotbar names it.
-- v191 (the owner 10:38 AM Oct 12: "it shouldn't have the description of what that item does when they get it that's too much"):
-- the card shows the NAME only now; the description lives in the hotbar/backpack hover tooltip (BackpackUI).
local hintCard = Instance.new("Frame")
hintCard.Name = "ItemHint"
hintCard.AnchorPoint = Vector2.new(0.5, 1)
hintCard.Position = UDim2.new(0.5, 0, 1, -168)
hintCard.Size = UDim2.new(0.7, 0, 0, 0)
hintCard.AutomaticSize = Enum.AutomaticSize.Y
hintCard.BackgroundColor3 = Color3.new(0, 0, 0)
hintCard.BackgroundTransparency = 1
hintCard.BorderSizePixel = 0
hintCard.Visible = false
hintCard.Parent = noteGui
do
	local lim = Instance.new("UISizeConstraint") lim.MaxSize = Vector2.new(440, 200) lim.Parent = hintCard
	Instance.new("UICorner", hintCard).CornerRadius = UDim.new(0, 10)
	local pad = Instance.new("UIPadding")
	pad.PaddingTop = UDim.new(0, 6) pad.PaddingBottom = UDim.new(0, 7) pad.PaddingLeft = UDim.new(0, 12) pad.PaddingRight = UDim.new(0, 12)
	pad.Parent = hintCard
	local lay = Instance.new("UIListLayout") lay.HorizontalAlignment = Enum.HorizontalAlignment.Center lay.Padding = UDim.new(0, 2)
	lay.SortOrder = Enum.SortOrder.LayoutOrder lay.Parent = hintCard
end
local function hintLabel(name, order, font, size)
	local l = Instance.new("TextLabel")
	l.Name = name
	l.LayoutOrder = order
	l.Size = UDim2.new(1, 0, 0, 0)
	l.AutomaticSize = Enum.AutomaticSize.Y
	l.BackgroundTransparency = 1
	l.Font = font
	l.TextSize = size
	l.TextWrapped = true
	l.TextColor3 = WHITE
	l.TextStrokeTransparency = 0.6
	l.TextTransparency = 1
	l.Parent = hintCard
	return l
end
local hintTitle = hintLabel("Title", 1, Enum.Font.FredokaOne, 18)
hintTitle.TextStrokeTransparency = 0.35
local hintBody = hintLabel("Body", 2, Enum.Font.GothamMedium, 13)
local hintSeen, hintTok = {}, 0
local function showHint(def)
	if true then return end -- [ItemsLab] no item title / description card on equip (the owner, Oct 14 11:02 PM)
	if not def or not def.tool then return end
	local n = (hintSeen[def.id] or 0) + 1
	hintSeen[def.id] = n
	if n > 2 then return end
	hintTok += 1
	local tok = hintTok
	hintTitle.Text = string.upper(def.tool)
	-- the item colour lifted toward white: dark item colours (Fishing Rod navy, Bow brown) were unreadable on the dark card
	hintTitle.TextColor3 = (def.color or WHITE):Lerp(WHITE, 0.5)
	hintBody.Text = "" -- v191: no description on receive (hover a slot to read it)
	hintBody.Visible = false
	if UIS.TouchEnabled and (def.kind == "charge" or def.kind == "throw") then -- v196: how to aim on touch
		hintBody.Text = "Tap a spot to throw there \u{2022} Hold + drag to aim, let go to fire"
		hintBody.Visible = true
	end
	-- small (phone) screens: sit a bit lower so the card clears the character in the middle of the screen
	local vh = workspace.CurrentCamera and workspace.CurrentCamera.ViewportSize.Y or 720
	hintCard.Position = UDim2.new(0.5, 0, 1, -math.clamp(math.floor(vh * 0.23), 124, 168))
	hintCard.Visible = true
	hintCard.BackgroundTransparency = 0.45
	hintTitle.TextTransparency = 0
	hintBody.TextTransparency = hintBody.Visible and 0 or 1
	task.delay(hintBody.Visible and 3.2 or 1.4, function()
		if tok ~= hintTok then return end
		local ti = TweenInfo.new(0.5)
		TweenService:Create(hintCard, ti, { BackgroundTransparency = 1 }):Play()
		TweenService:Create(hintTitle, ti, { TextTransparency = 1 }):Play()
		TweenService:Create(hintBody, ti, { TextTransparency = 1 }):Play()
		task.delay(0.55, function() if tok == hintTok then hintCard.Visible = false end end)
	end)
end

-- swap target preview
local preview = Instance.new("Highlight")
preview.Name = "SOPSwapPreview"
preview.FillColor = Color3.fromRGB(175, 120, 255)
preview.FillTransparency = 0.7
preview.OutlineColor = Color3.fromRGB(205, 170, 255)
preview.OutlineTransparency = 0.1
preview.DepthMode = Enum.HighlightDepthMode.AlwaysOnTop
preview.Enabled = false
preview.Parent = gui

local iconHidden = false
local function setMouseIcon(hidden)
	if hidden == iconHidden then return end
	iconHidden = hidden
	UIS.MouseIconEnabled = not hidden
end

local featherConn, jumpConn = nil, nil -- Feather (see startFeather)
-- ===================== state =====================
local cur = nil      -- { tool, id, def, hum, char, aim, conns, holding }
local gustFx = setmetatable({}, { __mode = "k" }) -- v111 Wind Fan streams per character
local lassoFx = setmetatable({}, { __mode = "k" }) -- v113 Lasso rope per roped character
local localCd = {}   -- [id] = os.clock() when usable again
local nonceSeq = 0
local swingN = 0

local function now() return os.clock() end
local function ready(id) return (localCd[id] or 0) <= now() end

-- [v365] melee items that declare a RING indicator (the Slam Hammer): its real slam radius is drawn around you while you hold it
-- (Brawl Stars style; only you see it). Grey while the hammer is cooling down. Uses the shared AimIndicators look.
do
	local okI, AimInd = pcall(function() return require(ItemSystem:WaitForChild("AimIndicators", 10)) end)
	local showing = false
	local ringAt, ringState = 0, nil
	local rp = RaycastParams.new()
	rp.FilterType = Enum.RaycastFilterType.Exclude
	if okI and AimInd then
		RunService.RenderStepped:Connect(function()
			local c = cur
			local spec = nil
			if c and c.def and c.def.kind == "melee" and c.tool and c.tool.Parent and c.char then
				local okS, s = pcall(AimCore.indicatorFor, c.id, c.def)
				if okS and s and s.type == "ring" then spec = s end
			end
			local root = spec and c.char:FindFirstChild("HumanoidRootPart")
			if spec and root and c.hum and c.hum.Health > 0 then
				local lv = root.CFrame.LookVector
				local look = Vector3.new(lv.X, 0, lv.Z)
				look = look.Magnitude > 0.1 and look.Unit or Vector3.new(0, 0, -1)
				rp.FilterDescendantsInstances = { c.char }
				local hit = Workspace:Raycast(root.Position, Vector3.new(0, -8, 0), rp)
				local ground = hit and hit.Position or (root.Position - Vector3.new(0, 3, 0))
				if not ready(c.id) then spec.color = Color3.fromRGB(150, 150, 150)
				else
					-- CANDIDATE (untested): coral when the swing would reach someone (estimate; server decides), light blue when only shielded
					-- ones are in reach; re-evaluated every 0.1 s from a cached list
					local t = os.clock()
					if t - (ringAt or 0) >= 0.1 and c.def.range then
						ringAt = t
						local entries = {}
						local function add(m, p)
							local r = m:FindFirstChild("HumanoidRootPart") or m.PrimaryPart
							local h = m:FindFirstChildOfClass("Humanoid")
							if r and h and h.Health > 0 then
								table.insert(entries, { pos = r.Position, protected = m:FindFirstChild("SOPShield") ~= nil or m:GetAttribute("SlothImmune") == true
									or m:GetAttribute("BellyFlopAir") == true or m:GetAttribute("PhantomPhase") == true or (p and p:GetAttribute("SlothImmune") == true) or false })
							end
						end
						for _, pl in ipairs(Players:GetPlayers()) do
							if pl ~= player and pl.Character and pl:GetAttribute("InRound") then add(pl.Character, pl) end
						end
						local bf = Workspace:FindFirstChild("Bots")
						if bf then for _, m in ipairs(bf:GetChildren()) do if m:IsA("Model") then add(m, nil) end end end
						ringState = AimCore.meleeReachState(root.Position, c.def.range, entries)
					end
					if ringState == "aligned" then spec.color = Color3.fromRGB(255, 110, 90)
					elseif ringState == "blocked" then spec.color = Color3.fromRGB(110, 200, 255) end
				end
				AimInd.draw(spec, { ground = ground + Vector3.new(0, 0.05, 0), look = look })
				showing = true
			elseif showing then
				showing = false
				ringState = nil
				AimInd.hide()
			end
		end)
	end
end
-- nothing happens before GO! or outside a round (the server refuses it too); say so instead of a dead click
local lastWaitNote = 0
local function canAct()
	if player:GetAttribute("InRound") == true and not player:GetAttribute("RoundFrozen") then return true end
	-- v(Nov 11 bugfix 3): GO! has landed (SOPDenyToast.goNow, BugfixNov11 on): the server unfroze this player in the same frame
	do local ok, go = pcall(function() local T = _G.SOPDenyToast return T and T.goNow and T.goNow() end) if ok and go == true then return true end end
	if now() - lastWaitNote > 1 and flashNote then
		lastWaitNote = now()
		denyNote(player:GetAttribute("InRound") == true and "round hasn't started" or "items work in a round", "round")
	end
	return false
end

local function handleOf(tool)
	local h = tool and tool:FindFirstChild("Handle")
	return (h and h:IsA("BasePart")) and h or nil
end

local function aimOrigin()
	local char = player.Character
	-- v101: left-hand Bow / Slingshot: the arc starts just in front of the bow, where the nocked shot is
	local lroot = cur and cur.def.leftHold and cur.tool:FindFirstChild("HoldRoot")
	local lnock = lroot and lroot:FindFirstChild("Nock")
	if lnock and lroot:IsA("BasePart") then
		local rest = lnock:GetAttribute("Rest")
		if typeof(rest) == "Vector3" then
			local cam = Workspace.CurrentCamera
			local look = cam and cam.CFrame.LookVector or lroot.CFrame.LookVector
			local head = char and char:FindFirstChild("Head")
			local o = lroot.CFrame:PointToWorldSpace(Vector3.new(0, rest.Y, 0)) + look * 0.6 -- the arrow rest on the grip line
			if not head or (o - head.Position).Magnitude < 6 then return o end
		end
	end
	local h = cur and handleOf(cur.tool)
	local root = char and char:FindFirstChild("HumanoidRootPart")
	local head = char and char:FindFirstChild("Head")
	local base = (h and h.Position) or (head and head.Position) or (root and root.Position) or Vector3.zero
	-- start the shot a little in front of the hand so it never clips the shooter
	local cam = Workspace.CurrentCamera
	local look = cam and cam.CFrame.LookVector or Vector3.new(0, 0, -1)
	return base + look * 1.2
end

-- the fighters a swap can target (players in the round + bots), never yourself
local function fighters()
	local list = {}
	for _, p in ipairs(Players:GetPlayers()) do
		if p ~= player and p:GetAttribute("InRound") and p.Character then
			local r = p.Character:FindFirstChild("HumanoidRootPart")
			local h = p.Character:FindFirstChildOfClass("Humanoid")
			if r and h and h.Health > 0 then table.insert(list, { model = p.Character, root = r }) end
		end
	end
	local bots = Workspace:FindFirstChild("Bots")
	if bots then
		for _, m in ipairs(bots:GetChildren()) do
			local r = m:FindFirstChild("HumanoidRootPart")
			local h = m:FindFirstChildOfClass("Humanoid")
			if r and h and h.Health > 0 then table.insert(list, { model = m, root = r }) end
		end
	end
	return list
end

local aimInput -- v196 (AimInput, made below)
local aimCam, aimCamWarned -- v359 (AimCamera, made below)
local function aimRay()
	-- Nov 2 2026: the crosshair ray only (AimController.aimRay: the camera ray through the crosshair, cast from your depth);
	-- no "tap on someone picks them" any more
	local _, start, dir = AimController.aimRay()
	return Ray.new(start, dir)
end

-- Nov 2 2026 (the owner: "doesn't lock in on players"): a "target" item only takes the person the crosshair ray actually hits
-- (or passes within 2.5 studs of their body axis: lag tolerance), never the nearest one in a cone around it
local function swapCandidate(def)
	local char = player.Character
	local head = char and char:FindFirstChild("Head")
	if not head then return nil end
	local ray = aimRay()
	local dir = ray.Direction.Unit
	local best, bestAlong = nil, math.huge
	for _, e in ipairs(fighters()) do
		local p = e.root.Position
		local fromHead = (p - head.Position).Magnitude
		local fallingAway = p.Y < head.Position.Y - 10 and e.root.AssemblyLinearVelocity.Y < -20 -- v108 (same rule as the server)
		if fromHead <= def.range and not fallingAway then
			local to = p - ray.Origin
			local along = to:Dot(dir)
			if along > 0 then
				local perp = (to - dir * along).Magnitude
				if perp <= 2.5 and along < bestAlong then best, bestAlong = e, along end
			end
		end
	end
	return best
end

local function playLocal(name, fade, speed)
	if not cur or not name then return nil end
	return Anims.play(cur.hum, name, fade, speed)
end

local function swordTrail(tool, on)
	if not tool then return end
	for _, d in ipairs(tool:GetDescendants()) do
		if d:IsA("Trail") and d.Name == "SlashTrail" then d.Enabled = on end
	end
end

-- ===================== actions =====================
local function fire()
	if not cur or not cur.aim or not cur.aim.charging then return end
	local def, id = cur.def, cur.id
	local origin, dir, charge = cur.aim:release()
	Anims.stop(cur.hum, def.anims.charge, 0.05)
	playLocal(def.anims.fire, 0.03)
	if not origin then return end
	nonceSeq += 1
	local key = PFX.spawn(id, origin, dir * Ballistics.speedFor(def.proj, charge), def.proj.gravity, def.proj.life, player.Character)
	PFX.linkNonce(nonceSeq, key)
	isound(id, "swing", def.sounds.fire, handleOf(cur.tool), 0.8 + 0.4 * charge)
	pcall(function() AimCrosshair.pulse() end) -- Nov 5: fire pop on the shared crosshair
	actionEv:FireServer(id, { phase = "fire", origin = origin, dir = dir, charge = charge, nonce = nonceSeq })
	localCd[id] = now() + def.cooldown
	if def.proj.path == "boomerang" then -- v108: no second throw while it's still out (the server holds it too)
		localCd[id] = now() + math.max(def.cooldown, Ballistics.boomerangTime(Ballistics.speedFor(def.proj, charge)))
	end
	if def.kind == "throw" then -- the thing in your hand is what flew; a fresh one appears a beat later (if any are left)
		local tool = cur.tool
		for _, p in ipairs(tool:GetDescendants()) do if p:IsA("BasePart") then p.LocalTransparencyModifier = 1 end end
		local back = def.proj.path == "boomerang" and Ballistics.boomerangTime(Ballistics.speedFor(def.proj, charge)) or nil -- v107
		task.delay(back or math.max(0.3, def.cooldown * 0.8), function()
			if tool.Parent then for _, p in ipairs(tool:GetDescendants()) do if p:IsA("BasePart") then p.LocalTransparencyModifier = 0 end end end
		end)
	end
	barBack.Visible = false
	setSpread(13)
	task.delay(0.35, function() if cur and cur.id == id then playLocal(def.anims.idle, 0.2) end end)
end

local function swing()
	if not cur then return end
	local def, id = cur.def, cur.id
	if not ready(id) or not canAct() then return end
	localCd[id] = now() + def.cooldown
	swingN += 1
	local list = def.anims.swing
	playLocal(list[(swingN - 1) % #list + 1], 0.04, 1.1)
	isound(id, "swing", def.sounds.swing, handleOf(cur.tool))
	local tool = cur.tool
	swordTrail(tool, true)
	task.delay(0.28, function() swordTrail(tool, false) end)
	local cam = Workspace.CurrentCamera
	pcall(function() AimCrosshair.pulse() end)
	actionEv:FireServer(id, { phase = "swing", dir = cam.CFrame.LookVector })
end

-- Nov 9 (moved above useSelf/useTarget so they can call it): why a press on the item in hand did nothing (used up / still cooling down); a press in the last 0.25 s of a
-- cooldown says nothing (it is about to be ready anyway)
local function denyItem(id)
	local c = cur
	local name = c and c.def and c.def.tool or nil
	if c and c.tool and c.tool:GetAttribute("UsedUp") then denyNote("used up", "used:" .. tostring(id), name) return end
	local left = (localCd[id] or 0) - now()
	if left > 0.25 then
		denyNote(DenyToast and DenyToast.cooldownText and DenyToast.cooldownText(left) or ("cooling down %.1fs"):format(left), "cd:" .. tostring(id), name)
	end
end
local function useSelf()
	if not cur then return end
	local def, id = cur.def, cur.id
	if not ready(id) or cur.tool:GetAttribute("UsedUp") then denyItem(id) return end
	if not canAct() then return end
	-- self items are one use (the server removes the tool; this only stops double taps); placeables (Banana Peel x2,
	-- Bear Trap, TNT) can go down again after their own cooldown (v106: was a flat 1.5 s for both)
	localCd[id] = now() + (def.useTime or 0) + (def.kind == "place" and (def.cooldown or 0.6) or 1.5)
	if def.kind == "gust" then localCd[id] = now() + (def.duration or (def.effect and 0 or 2)) + (def.cooldown or 1) end -- v111 Wind Fan
	if def.kind == "pulse" then localCd[id] = now() + (def.cooldown or 2) end -- v113 Thunder Drum
	if def.kind == "drill" then localCd[id] = now() + (def.duration or 1.5) + (def.cooldown or 1) end -- v126 Drill
	if def.kind == "remote" then localCd[id] = now() + (def.cooldown or 0.6) end -- v123 Teleport Remote (2 clicks)
	if def.kind == "dash" or def.kind == "yoyo" then localCd[id] = now() + (def.cooldown or 0.9) end -- v121 Jetpack (3 blasts) / v122 Yo-Yo
	playLocal(def.anims.use, 0.08)
	-- v107: placeables go down where you're LOOKING (the camera), so a Jump Pad faces the way you mean to fly
	local cam = Workspace.CurrentCamera
	pcall(function() AimCrosshair.pulse() end)
	actionEv:FireServer(id, { phase = "use", dir = (def.kind == "place" or def.kind == "dash" or def.kind == "yoyo" or def.kind == "confetti" or def.effect == "hose" or def.effect == "dryer" or def.effect == "vac") and cam and cam.CFrame.LookVector or nil }) -- v121: a Jetpack blasts where you look
end

local function useTarget()
	if not cur then return end
	local def, id = cur.def, cur.id
	if not ready(id) then denyItem(id) return end -- Nov 8: say it's cooling down
	if not canAct() then return end -- v108: say "Wait for GO!" instead of a silent dead click
	local cand = swapCandidate(def)
	local char = player.Character
	local head = char and char:FindFirstChild("Head")
	if not cand or not head then
		flashNote(def.effect and "No one in range" or "No one to swap with")
		sound("HitMarker", nil, 0.6)
		return
	end
	localCd[id] = now() + def.cooldown
	playLocal(def.anims.use, 0.04)
	pcall(function() AimCrosshair.pulse() end)
	actionEv:FireServer(id, { phase = "use", dir = (cand.root.Position - head.Position).Unit })
end

local itemLockUntil, itemLockWhy = 0, "" -- v115 (this screen's own clock)
local LOCK_WORDS = { ["Frozen!"] = "you're frozen", ["Sticky hands!"] = "sticky hands: no items" }
local function onDown()
	if not cur then return end
	cur.holding = true
	if cur.hum.Health <= 0 then return end -- v108: nothing from a dead character
	if os.clock() < itemLockUntil then denyNote(LOCK_WORDS[itemLockWhy] or itemLockWhy, "lock") return end -- v115: sticky hands / frozen (Nov 8: the toast)
	if not canAct() then return end
	local def, id = cur.def, cur.id
	if def.kind == "charge" or def.kind == "throw" then
		if not ready(id) or cur.tool:GetAttribute("UsedUp") then denyItem(id) return end
		if cur.aim.charging then return end -- v196: R2 + the tool's own Activated can both arrive for one press
		cur.aim:begin()
		cur.fullDing = false
		Anims.stop(cur.hum, def.anims.idle, 0.1)
		playLocal(def.anims.charge, 0.1)
		sound(def.sounds.charge, handleOf(cur.tool))
		barBack.Visible = false -- Nov 2: the draw shows on the crosshair ring (AimCrosshair) instead of a bar
		actionEv:FireServer(id, { phase = "start" })
	elseif def.kind == "melee" then
		swing()
		-- hold to keep swinging (mobile friendly)
		local c = cur
		task.spawn(function()
			while cur == c and c.holding do
				task.wait(0.05)
				if cur == c and c.holding and ready(id) then swing() end
			end
		end)
	elseif def.kind == "self" or def.kind == "place" or def.kind == "gust" or def.kind == "pulse" or def.kind == "roll" or def.kind == "dash" or def.kind == "yoyo" or def.kind == "remote" or def.kind == "drill" or def.kind == "confetti" then
		useSelf()
	elseif def.kind == "target" then
		useTarget()
	end
end

local function onUp()
	if not cur then return end
	cur.holding = false
	if cur.aim and cur.aim.charging then fire() end
end

-- Only regular charge/throw aiming is cancelled here; lab/meter wrappers keep their own input paths.
local function cancelRegularAim()
	local c = cur
	if not c or not c.aim or not c.aim.charging then return end
	c.holding = false
	c.aim:cancel()
	actionEv:FireServer(c.id, { phase = "cancel" })
	if c.hum then Anims.stop(c.hum, c.def.anims.charge, 0.1) playLocal(c.def.anims.idle, 0.15) end
	barBack.Visible = false
end

-- Separate cancel entry point avoids changing the signatures of the meter/lab input wrappers.
_G.SOPItemCancel=function()
 if not AimFeel.on() then return end
 if _G.SOPLabAimCancel and _G.SOPLabAimCancel() then return end
 if not cur or not cur.aim or not cur.aim.charging then return end
 local c=cur;c.holding=false;c.aim:cancel()
 actionEv:FireServer(c.id,{phase="cancel"})
 if c.hum then Anims.stop(c.hum,c.def.anims.charge,.1);playLocal(c.def.anims.idle,.15) end
 barBack.Visible=false
end
-- ===================== equip / unequip =====================
local function unequip()
	local c = cur
	if not c then return end
	cur = nil
	AimFeel.reset()
	if aimInput then aimInput:reset() end -- v196: let go of any touch aim (camera back to normal)
	for _, cn in ipairs(c.conns) do cn:Disconnect() end
	if c.aim and c.aim.charging then
		c.aim:cancel()
		actionEv:FireServer(c.id, { phase = "cancel" })
	end
	if c.hum then Anims.stopAll(c.hum, 0.15) end
	gui.Enabled = false
	barBack.Visible = false
	dot.Visible = false
	preview.Enabled = false
	preview.Adornee = nil
	setMouseIcon(false)
	AimCrosshair.release("ItemClient") -- Nov 2
end

local function equip(tool)
	unequip()
	local id = Defs.idForTool(tool)
	local def = id and Defs.Items[id]
	local char = player.Character
	local hum = char and char:FindFirstChildOfClass("Humanoid")
	if not def or not hum then return end
	local c = { tool = tool, id = id, def = def, hum = hum, char = char, conns = {}, holding = false }
	cur = c
	if def.kind == "charge" or def.kind == "throw" then c.aim = AimController.new(def, aimOrigin, id) end
	-- v196: on touch the tool's Activated + Deactivated arrive together on a tap (the draw could never show and the
	-- shot went to the screen centre); aimed items on touch are driven by AimInput instead (tap / hold-drag-release)
	local function touchOwned()
		return c.aim ~= nil and UIS:GetLastInputType() == Enum.UserInputType.Touch
	end
	table.insert(c.conns, tool.Activated:Connect(function() if not touchOwned() then onDown() end end))
	table.insert(c.conns, tool.Deactivated:Connect(function() if not touchOwned() then onUp() end end))
	Anims.play(hum, def.anims.equip, 0.05)
	Anims.play(hum, def.anims.idle, 0.2)
	sound(def.sounds.equip, handleOf(tool), 0.8)
	local ranged = def.kind == "charge" or def.kind == "throw" or def.kind == "target"
	gui.Enabled = ranged
	if ranged then AimCrosshair.acquire("ItemClient") end -- Nov 2: the shared crosshair while an aimed item is in hand
	pcall(showHint, def)
	-- touch: the game's own ITEM button (ControlSystem) sends press / hold / release here through _G.SOPItemInput
end

-- the ITEM button / X key path (ControlSystem): pressed = true, released = false
_G.SOPItemInput = function(down)
	-- v359: on touch the thumb holding the ITEM button also aims (drag it to turn); AimInput adopts that touch
	if down and aimInput and cur and cur.aim and UIS:GetLastInputType() == Enum.UserInputType.Touch then aimInput:buttonPressed() end
	if down then onDown() else onUp() end
end

-- v196 touch aim: while a finger aims, the camera holds its angle (it still follows you) so the ring tracks the finger
local frozenCam = nil
local function freezeCam(on)
	local cam = Workspace.CurrentCamera
	if on then
		if frozenCam or not cam then return end
		local root = cur and cur.char and cur.char:FindFirstChild("HumanoidRootPart")
		if not root or cam.CameraType ~= Enum.CameraType.Custom then return end
		local cf = cam.CFrame
		frozenCam = { root = root, off = cf.Position - root.Position, rot = cf - cf.Position }
		cam.CameraType = Enum.CameraType.Scriptable
	elseif frozenCam then
		frozenCam = nil
		if cam and cam.CameraType == Enum.CameraType.Scriptable then cam.CameraType = Enum.CameraType.Custom end
	end
end
local GuiService = game:GetService("GuiService")
aimInput = AimInput.new({
	uis = UIS,
	camera = function() return Workspace.CurrentCamera end,
	clock = os.clock,
	AimController = AimController,
	def = function() return cur and cur.def end,
	active = function()
		return cur ~= nil and cur.aim ~= nil and cur.hum ~= nil and cur.hum.Health > 0
	end,
	charging = function() return cur ~= nil and cur.aim ~= nil and cur.aim.charging == true end,
	down = function() onDown() end,
	up = function() onUp() end,
	cancel = cancelRegularAim,
	freeze = function() end, -- v359: the camera is never frozen while aiming any more (it turns, smoothed + slowed, AimCamera)
	menuOpen = function() return GuiService.SelectedObject ~= nil end,
	drag = function(dx, dy) if aimCam then aimCam:addDrag(dx, dy) end end,
})

-- v359 AIM ASSIST + SMOOTH LOOK (the owner: "aim assist where it's like slower on the crosshair part", no lock-on): runs right after
-- Roblox's camera while an aimed item is drawn. Slowdown only, never turns you; numbers in ItemSystem.AimCore.CONFIG.
local function aimPlatform()
	local ok, lit = pcall(function() return UIS:GetLastInputType() end)
	return AimCore.platform(ok and lit or nil, UIS.TouchEnabled, UIS.MouseEnabled)
end
local function aimCentred(plat)
	return plat ~= "pc" or UIS.MouseBehavior == Enum.MouseBehavior.LockCenter
end
local losCache = setmetatable({}, { __mode = "k" }) -- SOAK (Nov 10): weak keys, so old characters/bots are not kept in memory after they are gone
aimCam = AimCamera.new({
	camera = function() return Workspace.CurrentCamera end,
	platform = aimPlatform,
	active = function()
		local c = cur
		if not (c and c.aim and c.aim.charging and c.hum and c.hum.Health > 0) then return false end
		if c.char and c.char:GetAttribute("BellyFlop") then return false end
		return aimCentred(aimPlatform())
	end,
	candidates = function()
		local bots = Workspace:FindFirstChild("Bots")
		return AimCore.collect(Players:GetPlayers(), player, bots and bots:GetChildren() or {})
	end,
	los = function(o, pos, model)
		local hit = losCache[model]
		local t = os.clock()
		if hit and t - hit.t < 0.1 then return hit.ok end
		local r = Workspace:Raycast(o, pos - o, AimController.castParams())
		local ok = (r == nil) or r.Instance:IsDescendantOf(model)
		losCache[model] = { t = t, ok = ok }
		return ok
	end,
})
local function aimCamStep(dt)
	local ok, err = pcall(function() aimCam:step(dt) end)
	if not ok and not aimCamWarned then aimCamWarned = true warn("[AimCamera] " .. tostring(err)) end
end
if not pcall(function() RunService:BindToRenderStep("SOPAimAssist", Enum.RenderPriority.Camera.Value + 1, aimCamStep) end) then
	RunService.RenderStepped:Connect(aimCamStep)
end

RunService.RenderStepped:Connect(function()
	aimInput:step()
	if frozenCam then
		local cam = Workspace.CurrentCamera
		if frozenCam.root.Parent and cam.CameraType == Enum.CameraType.Scriptable then
			cam.CFrame = CFrame.new(frozenCam.root.Position + frozenCam.off) * frozenCam.rot
		else
			freezeCam(false)
		end
	end
	local c = cur
	if not c then setMouseIcon(false) return end
	if gui.Enabled then -- the reticle sits where you aim (mouse cursor on PC, screen centre otherwise)
		local sx, sy, centred = AimController.screenPoint()
		center.Position = UDim2.fromOffset(sx, sy)
		barBack.Position = UDim2.fromOffset(sx, sy + 26)
		note.Position = UDim2.fromOffset(sx, sy + 36)
		setMouseIcon(false) -- v194: keep the real cursor (no crosshair replaces it)
		-- v359: a clean crosshair (dot + 4 ticks that close in as it charges) shows ONLY while you draw from the middle of the screen
		-- (touch, controller, shift lock); it warms to a soft red while the aim-assist slowdown is on someone. No crosshair otherwise.
		local show = false -- Nov 2: the crosshair is AimCrosshair now (every device, no assist tint); these old ticks stay hidden
		dot.Visible = show
		local w = aimCam and aimCam.weight or 0
		local col = WHITE
		dot.BackgroundColor3 = col
		for _, t in ipairs(ticks) do t.f.Visible = show t.f.BackgroundColor3 = col end
	else
		setMouseIcon(false)
		dot.Visible = false
		for _, t in ipairs(ticks) do t.f.Visible = false end
	end
	if c.aim and c.aim.charging and os.clock() - (c.aim.t0 or os.clock()) > 10 then
		-- safety net: a draw nobody released (lost input) is put away instead of staying on screen
		c.aim:cancel()
		actionEv:FireServer(c.id, { phase = "cancel" })
		Anims.stop(c.hum, c.def.anims.charge, 0.1)
		playLocal(c.def.anims.idle, 0.2)
		barBack.Visible = false
	end
	if c.aim and c.aim.charging then
		c.aim:update()
		local ch = c.aim.charge
		bar.Size = UDim2.fromScale(math.max(ch, c.def.minCharge or 0), 1)
		bar.BackgroundColor3 = ch >= 1 and GOLD or WHITE
		if ch >= 1 and not c.fullDing then c.fullDing = true sound("HitMarker", nil, 0.45) end -- "fully drawn" tick
		setSpread(13 - 8 * ch)
	end
	if c.def.kind == "target" then
		-- Nov 2: no highlight on "who it would pick" (that read as a lock-on); the crosshair is the aim
		preview.Adornee = nil
		preview.Enabled = false
	end
end)

local function hookCharacter(char)
	unequip()
	-- v108: dying mid-draw dropped you into the respawn wait still in the over-the-shoulder aim with the arc showing;
	-- now everything (aim, camera, arc, swap preview) lets go the moment you die
	task.spawn(function()
		local hum = char:WaitForChild("Humanoid", 10)
		if hum then hum.Died:Connect(function() if cur and cur.char == char then unequip() end end) end
	end)
	char.ChildAdded:Connect(function(ch)
		if ch:IsA("Tool") and Defs.idForTool(ch) then equip(ch) end
	end)
	char.ChildRemoved:Connect(function(ch)
		if cur and ch == cur.tool then unequip() end
	end)
	for _, ch in ipairs(char:GetChildren()) do
		if ch:IsA("Tool") and Defs.idForTool(ch) then equip(ch) break end
	end
end
if player.Character then hookCharacter(player.Character) end
player.CharacterAdded:Connect(hookCharacter)
player.CharacterRemoving:Connect(function() unequip() if featherConn then featherConn:Disconnect() featherConn = nil end if jumpConn then jumpConn:Disconnect() jumpConn = nil end end)

-- ===================== Feather (your own character: you own its physics) =====================
local function startFeather(char, flaps, dur)
	if featherConn then featherConn:Disconnect() featherConn = nil end
	if jumpConn then jumpConn:Disconnect() jumpConn = nil end
	local def = Defs.Items.Feather
	local root = char:FindFirstChild("HumanoidRootPart")
	local hum = char:FindFirstChildOfClass("Humanoid")
	if not root or not hum then return end
	local left, lastFlap = flaps, 0
	-- v106: the window is timed on THIS client (the server's FeatherUntil is its own os.clock, a different clock;
	-- comparing it with GetServerTimeNow ended the slow fall + flaps on the very first frame)
	local untilT = now() + (tonumber(dur) or def.duration or 7)
	flashNote(("FEATHER! slow fall + %d flaps (jump in the air)"):format(left))
	featherConn = RunService.Heartbeat:Connect(function()
		if not char.Parent or hum.Health <= 0 or now() > untilT then
			if featherConn then featherConn:Disconnect() featherConn = nil end
			if jumpConn then jumpConn:Disconnect() jumpConn = nil end
			return
		end
		local v = root.AssemblyLinearVelocity
		local cap = def.fallCap or 16
		if v.Y < -cap and not root:FindFirstChild("SOPItemKnock") then root.AssemblyLinearVelocity = Vector3.new(v.X, -cap, v.Z) end
	end)
	jumpConn = UIS.JumpRequest:Connect(function()
		if left <= 0 or now() - lastFlap < 0.35 then return end
		local st = hum:GetState()
		if st ~= Enum.HumanoidStateType.Freefall and st ~= Enum.HumanoidStateType.Jumping then return end
		if st == Enum.HumanoidStateType.Jumping and root.AssemblyLinearVelocity.Y > 5 then return end -- the normal jump, not a flap
		left -= 1
		lastFlap = now()
		local v = root.AssemblyLinearVelocity
		root.AssemblyLinearVelocity = Vector3.new(v.X, def.flapSpeed or 40, v.Z)
		burst(root.Position - Vector3.new(0, 1.5, 0), WHITE, 12, 10, 0.35)
		sound("Flap", root)
		flashNote(left > 0 and ("%d flap left"):format(left) or "no flaps left")
	end)
end


-- ===================== v101: left-hand Bow / Slingshot: the string follows the drawing hand =====================
-- Drawn on EVERY screen for every archer (players and bots): the bow's string is two Beams through a "Nock" attachment;
-- while that character's draw animation plays, the nock is pulled from its rest to the right hand, and a nocked arrow
-- (or pebble) sits on the string. Nothing here is sent anywhere; it reads the replicated animation tracks.
local nockVis = {} -- [tool] = { model, kind, seen }
local function idNum(s) return s and string.match(tostring(s), "%d+") or nil end
local animNumCache = {}
local function animNum(rig, name)
	local key = rig .. "/" .. tostring(name)
	local v = animNumCache[key]
	if v == nil then v = idNum(Defs.Anims[rig] and Defs.Anims[rig][name]) or false animNumCache[key] = v end
	return v or nil
end
local function drawAmount(char, def)
	local hum = char:FindFirstChildOfClass("Humanoid")
	local animator = hum and hum:FindFirstChildOfClass("Animator")
	if not animator or hum.Health <= 0 then return 0 end
	local rig = hum.RigType == Enum.HumanoidRigType.R6 and "R6" or "R15"
	local want = animNum(rig, def.anims.charge)
	if not want then return 0 end
	local amt = 0
	for _, tr in ipairs(animator:GetPlayingAnimationTracks()) do
		local a = tr.Animation
		if a and idNum(a.AnimationId) == want then
			amt = math.max(amt, math.clamp(tr.TimePosition / (def.leftHold.drawTime or 0.4), 0, 1) * math.clamp(tr.WeightCurrent, 0, 1))
		end
	end
	return amt
end
local function makeNocked(kind)
	local m
	local assets = ItemSystem:FindFirstChild("Assets")
	local src = kind == "Arrow" and assets and assets:FindFirstChild("Arrow")
	if src then
		m = src:Clone()
		for _, p in ipairs(m:GetDescendants()) do
			if p:IsA("BasePart") then p.Anchored = true p.CanCollide = false p.CanQuery = false p.CanTouch = false end
		end
	else
		m = Instance.new("Part")
		m.Shape = Enum.PartType.Ball
		m.Size = Vector3.new(0.45, 0.45, 0.45)
		m.Color = Color3.fromRGB(120, 116, 110)
		m.Material = Enum.Material.Slate
		m.Anchored = true m.CanCollide = false m.CanQuery = false m.CanTouch = false
	end
	m.Name = "NockedShot"
	return { model = m, kind = src and "Arrow" or "Pebble" }
end
local function updateLeftHold(tool, char)
	local id = Defs.idForTool(tool)
	local def = id and Defs.Items[id]
	if not def or not def.leftHold then return end
	local root = tool:FindFirstChild("HoldRoot")
	local nock = root and root:FindFirstChild("Nock")
	if not nock or not root:IsA("BasePart") then return end
	local rest = nock:GetAttribute("Rest")
	if typeof(rest) ~= "Vector3" then rest = Vector3.zero end
	local amt = drawAmount(char, def)
	local rh = char:FindFirstChild("RightHand") or char:FindFirstChild("Right Arm")
	local ga = rh and rh:FindFirstChild("RightGripAttachment")
	local handW = (ga and ga:IsA("Attachment")) and ga.WorldPosition or (rh and rh:IsA("BasePart") and rh.Position) or nil
	local rcf = root.CFrame
	if amt > 0.01 and handW then
		local restW = rcf:PointToWorldSpace(rest)
		nock.Position = rcf:PointToObjectSpace(restW:Lerp(handW, amt))
	elseif nock.Position ~= rest then
		nock.Position = rest
	end
	local vis = nockVis[tool]
	if amt > 0.05 then
		if not vis then vis = makeNocked(def.leftHold.nocked) nockVis[tool] = vis end
		vis.seen = true
		local nw = nock.WorldPosition
		local through = rcf:PointToWorldSpace(Vector3.new(0, rest.Y, 0)) -- the arrow rest on the grip line
		local dir = through - nw
		dir = dir.Magnitude > 0.2 and dir.Unit or rcf.LookVector
		if vis.kind == "Arrow" then
			vis.model:PivotTo(CFrame.lookAt(nw + dir * 1.5, nw + dir * 3))
		else
			vis.model.CFrame = CFrame.new(nw + dir * 0.15)
		end
		if vis.model.Parent ~= Workspace then vis.model.Parent = Workspace end
	elseif vis then
		vis.seen = true
		vis.model.Parent = nil
	end
end
local function scanLeftHold(char)
	if not char then return end
	for _, c in ipairs(char:GetChildren()) do
		if c:IsA("Tool") and c:GetAttribute("LeftHold") == true then
			local ok, err = pcall(updateLeftHold, c, char)
			if not ok then warn("[ItemClient] leftHold: " .. tostring(err)) c:SetAttribute("LeftHold", false) end
		end
	end
end
-- v198 (iPad perf): finding WHO holds a bow/slingshot walked every player's and bot's children every frame
-- (~13 characters x ~25 children = ~330 child checks per frame). Now: the full search runs 5x a second (your own
-- character is still checked every frame so your draw is instant); every frame only the found holders are updated.
local lhHolders = {} -- { {tool, char}, ... }
local lhNextScan = 0
local function lhCollect(char, out)
	if not char then return end
	for _, c in ipairs(char:GetChildren()) do
		if c:IsA("Tool") and c:GetAttribute("LeftHold") == true then table.insert(out, { c, char }) end
	end
end
RunService.RenderStepped:Connect(function()
	local now = os.clock()
	local myChar = player.Character
	if now >= lhNextScan then
		lhNextScan = now + 0.2
		local list = {}
		for _, p in ipairs(Players:GetPlayers()) do if p.Character ~= myChar then lhCollect(p.Character, list) end end
		local bots = Workspace:FindFirstChild("Bots")
		if bots then for _, m in ipairs(bots:GetChildren()) do lhCollect(m, list) end end
		lhHolders = list
	end
	for _, v in pairs(nockVis) do v.seen = false end
	scanLeftHold(myChar)
	for _, h in ipairs(lhHolders) do
		local c, char = h[1], h[2]
		if c.Parent == char and c:GetAttribute("LeftHold") == true then
			local ok, err = pcall(updateLeftHold, c, char)
			if not ok then warn("[ItemClient] leftHold: " .. tostring(err)) c:SetAttribute("LeftHold", false) end
		end
	end
	for tool, v in pairs(nockVis) do
		if not v.seen then v.model:Destroy() nockVis[tool] = nil end
	end
end)

-- ===================== effects other people (and the server) cause =====================
local function headOf(model) return model and (model:FindFirstChild("Head") or model:FindFirstChild("HumanoidRootPart")) end

-- v126 Spring Shoes: jump again in mid-air (this screen moves its own character)
local springLeft, springNext = 0, 0
UIS.JumpRequest:Connect(function()
	if springLeft <= 0 then return end
	local char = player.Character
	local hum = char and char:FindFirstChildOfClass("Humanoid")
	local r = char and char:FindFirstChild("HumanoidRootPart")
	if not (hum and r) or hum.Health <= 0 or char:GetAttribute("SOPSpringJumps") == nil then springLeft = 0 return end
	if os.clock() < springNext then return end
	local st = hum:GetState()
	if st ~= Enum.HumanoidStateType.Freefall then return end
	springLeft -= 1
	springNext = os.clock() + 0.25
	local v = r.AssemblyLinearVelocity
	r.AssemblyLinearVelocity = Vector3.new(v.X, 58, v.Z)
	sound("Boing", r, 1.1)
	burst(r.Position - Vector3.new(0, 2.6, 0), Color3.fromRGB(120, 200, 255), 12, 10, 0.4)
	flashNote(springLeft > 0 and ("BOING! " .. springLeft .. " air jumps left") or "BOING! (last one)")
end)
-- v197 (worker b466771e): shared client visuals for the 15 new items (one local so the main chunk stays light)
local V197 = {}
function V197.model(name, scale)
	local tpl = ItemSystem:FindFirstChild("Assets") and ItemSystem.Assets:FindFirstChild(name)
	local m = tpl and tpl:Clone()
	if not m then return nil end
	if name == "Quill" then for _, n in ipairs({ "Quill_Bottle", "Quill_Ink", "Quill_Label" }) do local q = m:FindFirstChild(n) if q then q:Destroy() end end end
	pcall(function() m:ScaleTo(scale or 5) end)
	for _, q in ipairs(m:GetDescendants()) do if q:IsA("BasePart") then q.Anchored = true q.CanCollide = false q.CanQuery = false q.CanTouch = false q.CastShadow = false end end
	m.Parent = Workspace
	return m
end
-- fly an asset from a point to a (moving) person in T seconds, hopping, then call done(pos)
function V197.fly(name, scale, from, victim, T, hop, spin, done)
	local vr = victim and victim:FindFirstChild("HumanoidRootPart")
	if typeof(from) ~= "Vector3" or not vr then return end
	local m = V197.model(name, scale)
	local ball
	if not m then
		ball = Instance.new("Part") ball.Shape = Enum.PartType.Ball ball.Size = Vector3.new(0.8, 0.8, 0.8) ball.Anchored = true ball.CanCollide = false ball.CanQuery = false ball.CanTouch = false
		ball.CastShadow = false ball.Position = from ball.Parent = Workspace
		m = ball
	end
	Debris:AddItem(m, T + 0.3)
	task.spawn(function()
		local t0 = os.clock()
		while m.Parent do
			local k = math.clamp((os.clock() - t0) / T, 0, 1)
			local tgt = vr.Parent and vr.Position or from
			local p = from:Lerp(tgt, k) + Vector3.new(0, math.sin(k * math.pi) * (hop or 3), 0)
			local look = Vector3.new(tgt.X - from.X, 0, tgt.Z - from.Z)
			if look.Magnitude < 0.1 then look = Vector3.new(0, 0, -1) end
			local cf = CFrame.lookAt(p, p + look.Unit) * CFrame.Angles(0, (spin or 0) * (os.clock() - t0), 0)
			pcall(function() if m:IsA("BasePart") then m.CFrame = cf else m:PivotTo(cf) end end)
			if k >= 1 then
				m:Destroy()
				if done then done(tgt) end
				break
			end
			task.wait()
		end
	end)
end
-- a word that pops over someone's head
V197.hitWords = false -- v329 (the owner: "I don't like the text whenever you hit someone with an item"): floating hit words are off; the hit, its sounds and its non-text effects stay
function V197.pop(victim, text, color, life, optBanana)
	if not V197.hitWords and not optBanana then return end -- default still off; Nov12 explicitly asks only Banana SLIP
	local head = victim and victim:FindFirstChild("Head")
	if not head then return end
	local bb = Instance.new("BillboardGui") bb.Size = UDim2.fromOffset(150, 42) bb.StudsOffset = Vector3.new(0, 3.2, 0) bb.AlwaysOnTop = true bb.MaxDistance = 150
	local tl = Instance.new("TextLabel") tl.Size = UDim2.fromScale(1, 1) tl.BackgroundTransparency = 1 tl.Text = text tl.TextColor3 = color or Color3.new(1, 1, 1)
	tl.TextStrokeTransparency = 0 tl.TextScaled = true tl.Font = Enum.Font.GothamBlack tl.Parent = bb
	bb.Adornee = head bb.Parent = head
	TweenService:Create(bb, TweenInfo.new(life or 1), { StudsOffset = Vector3.new(0, 5.2, 0) }):Play()
	Debris:AddItem(bb, life or 1)
end
-- a thin glowing tether between two parts for dur seconds
function V197.tether(a, b, color, dur, width)
	if not (a and b) then return end
	local a0 = Instance.new("Attachment") a0.Parent = a
	local a1 = Instance.new("Attachment") a1.Parent = b
	local bm = Instance.new("Beam") bm.Attachment0 = a0 bm.Attachment1 = a1 bm.Width0 = width or 0.2 bm.Width1 = width or 0.2 bm.FaceCamera = true
	bm.Color = ColorSequence.new(color or Color3.new(1, 1, 1)) bm.LightEmission = 0.3 bm.Segments = 8 bm.CurveSize0 = -1 bm.CurveSize1 = 1 bm.Parent = a
	Debris:AddItem(a0, dur) Debris:AddItem(a1, dur) Debris:AddItem(bm, dur)
end
if HookFX then pcall(function() HookFX.bind({ sound = sound, burst = burst, shake = shake }) HookFX.start() end) end -- v285
fxEv.OnClientEvent:Connect(function(kind, ...)
	local a = table.pack(...)
	if kind == "proj" then
		local sid, itemId, origin, v0, g, shooter, ownerId, nonce = a[1], a[2], a[3], a[4], a[5], a[6], a[7], a[8]
		local serverT0 = a[9] -- v731: the server's flight-start clock (GetServerTimeNow is shared across server + clients)
		-- v731: NaN-safe, bounded: a missing/stale/future stamp falls back to no clock shift (reseed still fixes path)
		local elapsed = 0
		if type(serverT0) == "number" and serverT0 == serverT0 then
			elapsed = math.clamp(Workspace:GetServerTimeNow() - serverT0, 0, 2)
		end
		local def = Defs.Items[itemId]
		local key = (ownerId == player.UserId and nonce ~= 0) and PFX.keyForNonce(nonce) or nil
		if not key then
			key = PFX.spawn(itemId, origin, v0, g, def and def.proj and def.proj.life or 3, shooter)
			if def then isound(itemId, "swing", def.sounds.fire, origin, 0.9) end
		end
		-- v731: align the visual with the server's true shot: re-seed your predicted shot when the server clamped the
		-- charge or snapped the muzzle, and back-date every visual by the trip time so hits line up with what you see
		pcall(PFX.reseed, key, origin, v0, g, elapsed)
		PFX.linkServer(sid, key)
	elseif kind == "projEnd" then
		local sid, pos, normal, how = a[1], a[2], a[3], a[4]
		local key = PFX.keyForServer(sid)
		local pdef = key and Defs.Items[PFX.itemOf(key) or ""]
		if key then PFX.finish(key, pos, how, a[5]) end -- v285: + what it hit (the Hookshot claw rides a hooked player)
		if pdef and pdef.proj and pdef.proj.puff and (how == "world" or how == "char") then
			burst(pos, pdef.proj.puff, 14, 12, 0.55, "rbxasset://textures/particles/smoke_main.dds")
			if how == "world" then isound(PFX.itemOf and PFX.itemOf(key), "hit", pdef.sounds.hit, pos, 0.8) end
		elseif how == "water" then
			burst(pos, Color3.fromRGB(150, 205, 255), 16, 14, 0.5, "rbxasset://textures/particles/smoke_main.dds")
			ringFx(pos + Vector3.new(0, 0.2, 0), Color3.fromRGB(200, 235, 255), 1, 6, 0.4)
		elseif how == "world" then
			burst(pos, Color3.fromRGB(235, 225, 205), 6, 8, 0.35, "rbxasset://textures/particles/smoke_main.dds")
		elseif how == "block" then
			burst(pos, Color3.fromRGB(120, 210, 255), 10, 14, 0.4)
			sound("ShieldBlock", pos)
		elseif how == "pan" then
			burst(pos, Color3.fromRGB(255, 240, 200), 12, 18, 0.35)
			sound("Pan", pos)
		elseif how == "catch" then -- v107 Boomerang back in the hand
			sound("Whoosh", pos, 1.3)
			burst(pos, Color3.fromRGB(255, 205, 150), 6, 6, 0.3)
		end
	elseif kind == "hit" then
		local itemId, pos, model, attackerId, power = a[1], a[2], a[3], a[4], a[5]
		local def = Defs.Items[itemId]
		burst(pos, WHITE, 10, 18, 0.45)
		burst(pos, burstColor(itemId, def), 8, 12, 0.35) -- v285: rev3 palette (was def.color)
		ringFx(pos, WHITE, 1, 5, 0.25)
		-- v287 HIT FEEL (the owner: hit feel on all 23 items first): hit-stop for the attacker, camera kick, a white blink on the
		-- target (one pooled Highlight), palette sparks at the contact point, a tiny shake for the victim on heavy hits.
		-- The impact sound plays on the hit-stop frame (this same frame).
		local felt = false
		if Feel then felt = pcall(Feel.hit, itemId, model, pos, attackerId, power, (power or 0) >= 55, { noSound = true, noVictim = true }) end
		if def then isound(itemId, "hit", def.sounds.hit, pos) end
		if not felt then flashModel(model, Color3.fromRGB(255,77,87)) end
		if model == player.Character then
			shake(Feel and (0.8 + 1.0 * Feel.weight(itemId)) or 1.6, 0.22) -- v287: light hits shake less, huge ones a bit more
			if def and def.proj and def.proj.slow then flashNote("FROSTED! slowed for a moment") end -- v106 Ice Wand
		end
		if attackerId == player.UserId and model ~= player.Character then -- v200: your own trap/blast hitting you is no hit
			showHitmarker((power or 0) >= 55)
			sound("HitMarker", nil, 0.7)
		end
	elseif kind == "knockOK" then -- private sequenced item confirmation -> pooled red target contour
		pcall(knockConfirmed, a[1], a[2], a[3], a[4])
	elseif kind == "block" then
		local pos, model = a[1], a[2]
		burst(pos, Color3.fromRGB(120, 210, 255), 12, 14, 0.4)
		sound("ShieldBlock", pos)
	elseif kind == "swing" then
		local itemId, model = a[1], a[2]
		if model ~= player.Character then
			local def = Defs.Items[itemId]
			if def then isound(itemId, "swing", def.sounds.swing, headOf(model), 0.9) end
			local tool = model and model:FindFirstChildOfClass("Tool")
			if tool then swordTrail(tool, true) task.delay(0.28, function() swordTrail(tool, false) end) end
		end
	elseif kind == "charge" then
		local itemId, model = a[1], a[2]
		if model ~= player.Character then
			local def = Defs.Items[itemId]
			if def then sound(def.sounds.charge, headOf(model), 0.8) end
		end
	elseif kind == "use" then
		local itemId, model = a[1], a[2]
		local def = Defs.Items[itemId]
		if def and def.sounds.use then isound(itemId, "swing", def.sounds.use, headOf(model)) end
	elseif kind == "energy" then
		local model = a[1]
		local r = model and model:FindFirstChild("HumanoidRootPart")
		if r then
			ringFx(r.Position - Vector3.new(0, 2.6, 0), Color3.fromRGB(170, 255, 90), 2, 10, 0.4)
			burst(r.Position, Color3.fromRGB(190, 255, 110), 16, 16, 0.4)
			sound("PowerUp", r)
		end
		if model == player.Character then flashNote("ENERGY! faster + higher jumps") end
	elseif kind == "shield" then
		local model = a[1]
		local r = model and model:FindFirstChild("HumanoidRootPart")
		if r then ringFx(r.Position, Color3.fromRGB(110, 200, 255), 2, 9, 0.35) end
	elseif kind == "swap" then
		local pa, pb, ma, mb = a[1], a[2], a[3], a[4]
		local col = Color3.fromRGB(175, 120, 255)
		burst(pa + Vector3.new(0, 2, 0), col, 18, 16, 0.5)
		burst(pb + Vector3.new(0, 2, 0), col, 18, 16, 0.5)
		ringFx(pa, col, 2, 9, 0.35)
		ringFx(pb, col, 2, 9, 0.35)
		local p = Instance.new("Part")
		local dist = (pb - pa).Magnitude
		p.Size = Vector3.new(0.25, 0.25, dist)
		p.CFrame = CFrame.lookAt((pa + pb) / 2 + Vector3.new(0, 2, 0), pb + Vector3.new(0, 2, 0))
		p.Material = Enum.Material.Neon
		p.Color = col
		p.Anchored = true p.CanCollide = false p.CanQuery = false p.CanTouch = false p.CastShadow = false
		p.Parent = PFX.folder()
		TweenService:Create(p, TweenInfo.new(0.35), { Transparency = 1, Size = Vector3.new(0.05, 0.05, dist) }):Play()
		Debris:AddItem(p, 0.4)
		sound("Swap", pa)
		sound("Swap", pb)
		if ma == player.Character or mb == player.Character then shake(1.2, 0.2) end
	elseif kind == "boom" then
		local itemId, pos, radius, ownerId, hits = a[1], a[2], a[3], a[4], a[5]
		local def = Defs.Items[itemId]
		local hot = (PFX.glowColor and PFX.glowColor(itemId)) or Color3.fromRGB(255, 140, 40) -- v284: rev3 colour (cyan Black Hole Bomb)
		local p = Instance.new("Part")
		p.Shape = Enum.PartType.Ball
		p.Size = Vector3.new(2, 2, 2)
		p.CFrame = CFrame.new(pos)
		p.Material = Enum.Material.Neon
		p.Color = hot
		p.Transparency = 0.15
		p.Anchored = true p.CanCollide = false p.CanQuery = false p.CanTouch = false p.CastShadow = false
		p.Parent = PFX.folder()
		local d = (radius or 10) * 1.6
		TweenService:Create(p, TweenInfo.new(0.32, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), { Size = Vector3.new(d, d, d), Transparency = 1 }):Play()
		Debris:AddItem(p, 0.4)
		local light = Instance.new("PointLight")
		light.Color = hot light.Range = 18 light.Brightness = 4
		light.Parent = p
		ringFx(pos, Color3.fromRGB(255, 220, 150), 2, (radius or 10) * 2.2, 0.35)
		burst(pos, hot, 22, 26, 0.7)
		burst(pos, Color3.fromRGB(90, 85, 80), 10, 10, 1.2, "rbxasset://textures/particles/smoke_main.dds")
		sound("Boom", pos)
		local char = player.Character
		local r = char and char:FindFirstChild("HumanoidRootPart")
		if r then
			local dist = (r.Position - pos).Magnitude
			if dist < 40 then shake(2.2 * (1 - dist / 40) + 0.3, 0.3) end
		end
		if ownerId == player.UserId and (hits or 0) > 0 then showHitmarker(true) sound("HitMarker", nil, 0.7) confirmHit(itemId, true) end -- v287: + hit-confirm
	elseif kind == "warp" then
		local from, to, model = a[1], a[2], a[3]
		local col = Color3.fromRGB(110, 255, 222)
		burst(from, col, 18, 14, 0.5)
		burst(to, col, 24, 16, 0.55)
		ringFx(to - Vector3.new(0, 2.5, 0), col, 2, 9, 0.35)
		sound("Warp", from, 0.8)
		sound("Warp", to)
		if model == player.Character then
			shake(0.8, 0.15)
		end
	elseif kind == "feather" then
		local model, dur, flaps = a[1], a[2], a[3]
		local r = model and model:FindFirstChild("HumanoidRootPart")
		if r then burst(r.Position, WHITE, 16, 10, 0.4) sound("Flap", r) end
		if model == player.Character then startFeather(model, flaps or 2, dur) end
	elseif kind == "hook" and HookFX and a[1] == HookFX.ID and (function() local ok, took = pcall(HookFX.onHook, a[2], a[3]) return ok and took end)() then
		-- v285: the Hookshot claw rides the yanked player on the cable, then reels home
		local r = a[3] and a[3]:FindFirstChild("HumanoidRootPart")
		if r then sound("Reel", r) end
		if a[3] == player.Character then shake(1.2, 0.2) flashNote("HOOKED!") end
	elseif kind == "hook" then -- v107 Fishing Rod: a taut line from the rod to whoever got hooked, for a moment
		local itemId, shooter, model = a[1], a[2], a[3]
		local tool = shooter and shooter:FindFirstChildOfClass("Tool")
		local tip = tool and tool:FindFirstChild("RodTip", true)
		local r = model and model:FindFirstChild("HumanoidRootPart")
		if tip and tip:IsA("Attachment") and r then
			local a1 = Instance.new("Attachment")
			a1.Parent = r
			local b = Instance.new("Beam")
			b.Attachment0 = tip b.Attachment1 = a1
			b.Width0 = 0.06 b.Width1 = 0.06 b.FaceCamera = true b.Segments = 2
			b.Color = ColorSequence.new(WHITE)
			b.Parent = r
			Debris:AddItem(a1, 0.35) Debris:AddItem(b, 0.35)
		end
		if r then sound("Reel", r) end
		if model == player.Character then shake(1.2, 0.2) flashNote("HOOKED!") end
	elseif kind == "pad" then -- v107 Jump Pad launch
		local itemId, pos, model, padModel = a[1], a[2], a[3], a[4]
		isound(itemId or "LaunchPad", "hit", "Boing", pos) -- v287
		ringFx(pos + Vector3.new(0, 0.9, 0), Color3.fromRGB(150, 255, 140), 1.5, 7, 0.35)
		burst(pos + Vector3.new(0, 1, 0), Color3.fromRGB(170, 255, 150), 14, 18, 0.4)
		if padModel and padModel.Parent then
			-- the disc springs: squash it down and pop it back
			for _, p in ipairs(padModel:GetChildren()) do
				if p:IsA("BasePart") and (p.Name == "JumpPad_Top" or p.Name == "JumpPad_Ring" or string.find(p.Name, "PadArrow")) then
					local cf0 = p:GetAttribute("RestCF")
					if typeof(cf0) ~= "CFrame" then cf0 = p.CFrame p:SetAttribute("RestCF", cf0) end
					p.CFrame = cf0 * CFrame.new(0, -0.3, 0)
					TweenService:Create(p, TweenInfo.new(0.35, Enum.EasingStyle.Back, Enum.EasingDirection.Out), { CFrame = cf0 }):Play()
				end
			end
		end
		if model == player.Character then flashNote("BOING!") end
	elseif kind == "slam" then -- v104 Hammer shockwave
		local itemId, pos, radius, model = a[1], a[2], a[3], a[4]
		local tide = itemId == "TideWave" -- Nov 5: the Tide Wave's ring is sea-water, not dust
		ringFx(pos + Vector3.new(0, 0.2, 0), tide and Color3.fromRGB(90, 220, 255) or Color3.fromRGB(235, 225, 205), 2, (radius or 8) * 2.2, tide and 0.45 or 0.35)
		burst(pos + Vector3.new(0, 0.4, 0), tide and Color3.fromRGB(160, 230, 255) or Color3.fromRGB(190, 180, 160), tide and 30 or 22, tide and 22 or 18, 0.8, "rbxasset://textures/particles/smoke_main.dds")
		sound(tide and "Bubbles" or "Boom", pos, tide and 0.9 or 0.55)
		local char = player.Character
		local r = char and char:FindFirstChild("HumanoidRootPart")
		if r then
			local dist = (r.Position - pos).Magnitude
			if dist < 30 then shake(1.6 * (1 - dist / 30) + 0.3, 0.25) end
		end
	elseif kind == "slamFizzle" then -- Nov 5 revamp: the slammer jumped in the windup, so the slam whiffed - a little sad puff, no ring, no shake, no hit
		local itemId, model = a[1], a[2]
		local r = model and model:FindFirstChild("HumanoidRootPart")
		if r then
			burst(r.Position + Vector3.new(0, 0.4, 0), Color3.fromRGB(205, 205, 210), 10, 8, 0.5, "rbxasset://textures/particles/smoke_main.dds")
			sound("Whoosh", r.Position, 0.5)
		end
	elseif kind == "smoke" then -- v104 Smoke Bomb cloud
		local pos, radius, dur = a[1], a[2] or 14, a[3] or 6
		local cloud = Instance.new("Part")
		cloud.Name = "SOPSmokeCloud"
		cloud.Shape = Enum.PartType.Ball
		cloud.Size = Vector3.new(radius * 2, radius * 2, radius * 2)
		cloud.CFrame = CFrame.new(pos)
		cloud.Transparency = 1
		cloud.Anchored = true cloud.CanCollide = false cloud.CanQuery = false cloud.CanTouch = false cloud.CastShadow = false
		cloud.Parent = PFX.folder()
		local pe = Instance.new("ParticleEmitter")
		pe.Texture = "rbxasset://textures/particles/smoke_main.dds"
		pe.Shape = Enum.ParticleEmitterShape.Sphere
		pe.ShapeStyle = Enum.ParticleEmitterShapeStyle.Volume
		pe.Rate = 70
		pe.Lifetime = NumberRange.new(2, 3)
		pe.Speed = NumberRange.new(0.5, 2)
		pe.RotSpeed = NumberRange.new(-20, 20)
		pe.Rotation = NumberRange.new(0, 360)
		pe.Color = ColorSequence.new(Color3.fromRGB(175, 175, 180))
		pe.Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, 6), NumberSequenceKeypoint.new(1, 10) })
		pe.Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 1), NumberSequenceKeypoint.new(0.2, 0.15), NumberSequenceKeypoint.new(0.8, 0.25), NumberSequenceKeypoint.new(1, 1) })
		pe.Parent = cloud
		pe:Emit(60)
		sound("Fuse", pos, 1.2)
		task.delay(math.max(0, dur - 1.5), function() pe.Enabled = false end)
		Debris:AddItem(cloud, dur + 3)
		-- inside the cloud your own screen goes grey (you can't see out)
		task.spawn(function()
			local cc = Instance.new("ColorCorrectionEffect")
			cc.Name = "SOPSmokeBlind"
			cc.Parent = Workspace.CurrentCamera
			local t0 = os.clock()
			while os.clock() - t0 < dur do
				local char = player.Character
				local r = char and char:FindFirstChild("HumanoidRootPart")
				local inside = r and (r.Position - pos).Magnitude < radius * 0.9
				local want = inside and 1 or 0
				cc.Brightness = cc.Brightness + ((want * 0.35) - cc.Brightness) * 0.25
				cc.Saturation = cc.Saturation + ((want * -0.9) - cc.Saturation) * 0.25
				cc.Contrast = cc.Contrast + ((want * -0.6) - cc.Contrast) * 0.25
				task.wait(0.05)
			end
			cc:Destroy()
		end)
	elseif kind == "grapple" and HookFX and (function() local ok, took = pcall(HookFX.onGrapple, a[1], a[2], a[3], a[4]) return ok and took end)() then
		-- v285: HookshotFX planted the claw + a taut brass/steel cable, spool sparks, reel sound; the claw snaps home after
	elseif kind == "grapple" then -- v111 Grappling Hook: a rope from the gun to where the claw bit, while you're reeled in
		local model, dest, bite, dur = a[1], a[2], a[3], a[4] or 1
		local tool = model and model:FindFirstChildOfClass("Tool")
		local tip = tool and tool:FindFirstChild("RodTip", true)
		local anchor = Instance.new("Part")
		anchor.Name = "SOPGrappleBite"
		anchor.Size = Vector3.new(0.6, 0.6, 0.6)
		anchor.Transparency = 1
		anchor.Anchored = true anchor.CanCollide = false anchor.CanQuery = false anchor.CanTouch = false anchor.CastShadow = false
		anchor.CFrame = CFrame.new(bite)
		anchor.Parent = PFX.folder()
		local assets = RS:FindFirstChild("ItemSystem") and RS.ItemSystem:FindFirstChild("Assets")
		local claw = assets and assets:FindFirstChild("GrappleClaw")
		if claw and tip then -- the claw stays stuck where it bit, pointing away from you
			local cm = claw:Clone()
			for _, p in ipairs(cm:GetDescendants()) do if p:IsA("BasePart") then p.Anchored = true p.CanCollide = false p.CanQuery = false p.CanTouch = false end end
			local from = tip.WorldPosition
			if (bite - from).Magnitude > 0.5 then cm:PivotTo(CFrame.lookAt(bite, bite + (bite - from).Unit)) else cm:PivotTo(CFrame.new(bite)) end
			cm.Parent = anchor
		end
		local eye = Instance.new("Attachment") eye.Parent = anchor
		if tip and tip:IsA("Attachment") then
			local b = Instance.new("Beam")
			b.Attachment0 = tip b.Attachment1 = eye
			b.Width0 = 0.09 b.Width1 = 0.09 b.FaceCamera = true b.Segments = 2
			b.Color = ColorSequence.new(Color3.fromRGB(150, 120, 90))
			b.Transparency = NumberSequence.new(0.05)
			b.Parent = anchor
		end
		burst(bite, Color3.fromRGB(220, 220, 230), 10, 10, 0.35)
		sound("ArrowHit", bite, 0.9)
		sound("Chain", headOf(model), 0.9)
		Debris:AddItem(anchor, dur + 0.15)
	elseif kind == "gravity" then -- v111 Gravity Bomb: a little black hole that sucks in, then pops (the pop is the "boom")
		local itemId, pos, radius, dur = a[1], a[2], a[3] or 16, a[4] or 1.1
		local core = Instance.new("Part")
		core.Name = "SOPGravityCore"
		core.Shape = Enum.PartType.Ball
		core.Size = Vector3.new(1, 1, 1)
		core.Material = Enum.Material.Neon
		core.Color = Color3.fromRGB(8, 12, 20) -- v284: rev3 Black Hole Bomb = gunmetal + cyan neon (was purple)
		core.Anchored = true core.CanCollide = false core.CanQuery = false core.CanTouch = false core.CastShadow = false
		core.CFrame = CFrame.new(pos + Vector3.new(0, 1.5, 0))
		core.Parent = PFX.folder()
		TweenService:Create(core, TweenInfo.new(dur * 0.85, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), { Size = Vector3.new(4.2, 4.2, 4.2) }):Play()
		local halo = Instance.new("Part")
		halo.Shape = Enum.PartType.Cylinder
		halo.Size = Vector3.new(0.12, radius * 2, radius * 2)
		halo.CFrame = CFrame.new(pos + Vector3.new(0, 0.3, 0)) * CFrame.Angles(0, 0, math.rad(90))
		halo.Material = Enum.Material.Neon
		halo.Color = Color3.fromRGB(43, 240, 255)
		halo.Transparency = 0.55
		halo.Anchored = true halo.CanCollide = false halo.CanQuery = false halo.CanTouch = false halo.CastShadow = false
		halo.Parent = PFX.folder()
		TweenService:Create(halo, TweenInfo.new(dur, Enum.EasingStyle.Quad, Enum.EasingDirection.In), { Size = Vector3.new(0.12, 2, 2), Transparency = 0.15 }):Play()
		local l = Instance.new("PointLight") l.Color = Color3.fromRGB(43, 240, 255) l.Range = 18 l.Brightness = 3 l.Parent = core
		-- streaks pulled in from the edge of the pull toward the middle
		local ring = Instance.new("Attachment")
		ring.WorldPosition = pos + Vector3.new(0, 1.5, 0)
		ring.Parent = Workspace.Terrain
		local pe = Instance.new("ParticleEmitter")
		pe.Texture = "rbxasset://textures/particles/sparkles_main.dds"
		pe.Shape = Enum.ParticleEmitterShape.Sphere
		pe.ShapeStyle = Enum.ParticleEmitterShapeStyle.Surface
		pe.ShapeInOut = Enum.ParticleEmitterShapeInOut.Inward
		-- v295: removed `pe.ShapeRadius = radius * 0.8`: ParticleEmitter has no ShapeRadius, the line threw and the whole
		-- Gravity Bomb pop effect below it never ran (real error report: ItemClient:1359 on the owner's phone)
		pe.Rate = 90
		pe.Lifetime = NumberRange.new(0.45, 0.6)
		pe.Speed = NumberRange.new(radius * 1.4, radius * 1.8)
		pe.LightEmission = 1
		pe.Color = ColorSequence.new(Color3.fromRGB(200, 252, 255), Color3.fromRGB(20, 170, 220))
		pe.Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.5), NumberSequenceKeypoint.new(1, 0.1) })
		pe.Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.3), NumberSequenceKeypoint.new(1, 1) })
		pe.Parent = ring
		local hum = sound("GravHum", pos, 1)
		task.delay(dur, function()
			pe.Enabled = false
			if hum then hum:Stop() end
			TweenService:Create(core, TweenInfo.new(0.15), { Size = Vector3.new(0.2, 0.2, 0.2), Transparency = 1 }):Play()
			if halo.Parent then halo:Destroy() end
		end)
		Debris:AddItem(core, dur + 0.3)
		Debris:AddItem(halo, dur + 0.3)
		Debris:AddItem(ring, dur + 1)
	elseif kind == "bubble" then -- v111 Bubble Wand: someone got trapped (the bubble itself is the server's part)
		local model, dur = a[1], a[2] or 2.2
		local r = model and model:FindFirstChild("HumanoidRootPart")
		if r then
			burst(r.Position, Color3.fromRGB(200, 245, 255), 14, 8, 0.4)
			sound("Bubbles", r, 1)
		end
		if model == player.Character then flashNote("BUBBLED! floating away...") end
	elseif kind == "bubblePop" then
		local pos, model = a[1], a[2]
		if typeof(pos) == "Vector3" then
			burst(pos, Color3.fromRGB(220, 250, 255), 22, 18, 0.45)
			ringFx(pos, Color3.fromRGB(200, 240, 255), 3, 9, 0.3)
			sound("BubblePop", pos, 1)
		end
	elseif kind == "gust" then -- v111 Wind Fan: wind streams out of the fan; your own character faces the camera while it blows
		local itemId, model, dur, range = a[1], a[2], a[3] or 2, a[4] or 22
		local tool = model and model:FindFirstChildOfClass("Tool")
		local head = tool and (tool:FindFirstChild("WindFan_Cage") or tool:FindFirstChild("Handle"))
		if head and head:IsA("BasePart") then
			local att = Instance.new("Attachment")
			att.Name = "SOPWind"
			att.Parent = head
			local pe = Instance.new("ParticleEmitter")
			pe.Texture = "rbxasset://textures/particles/smoke_main.dds"
			pe.Rate = 45
			pe.Lifetime = NumberRange.new(range / 40, range / 30)
			pe.Speed = NumberRange.new(30, 40)
			pe.SpreadAngle = Vector2.new(16, 16)
			pe.EmissionDirection = Enum.NormalId.Front
			pe.LightEmission = 0.4
			pe.Color = ColorSequence.new(Color3.fromRGB(235, 248, 255))
			pe.Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.6), NumberSequenceKeypoint.new(1, 4) })
			pe.Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.55), NumberSequenceKeypoint.new(1, 1) })
			pe.Parent = att
			local streak = pe:Clone()
			streak.Texture = "rbxasset://textures/particles/sparkles_main.dds"
			streak.Rate = 30
			streak.Size = NumberSequence.new(0.18)
			streak.Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.2), NumberSequenceKeypoint.new(1, 1) })
			streak.Parent = att
			Debris:AddItem(att, dur + 0.1)
			gustFx[model] = att
		end
		local spinW = tool and tool:FindFirstChild("SpinWeld", true)
		if spinW and spinW:IsA("Weld") then -- the blades whirl while it blows
			local base = spinW.C0
			task.spawn(function()
				local t0 = os.clock()
				while os.clock() - t0 < dur and spinW.Parent and gustFx[model] ~= nil do
					local t = os.clock() - t0
					spinW.C0 = base * CFrame.Angles(0, 0, -t * 40)
					RunService.RenderStepped:Wait()
				end
				if spinW.Parent then spinW.C0 = base end
			end)
		end
		sound("Wind", headOf(model), 1)
		if model == player.Character then
			-- you aim the gust with the camera: the character turns with it while it blows
			local hum = model:FindFirstChildOfClass("Humanoid")
			local root = model:FindFirstChild("HumanoidRootPart")
			if hum and root then
				local tok = {}
				gustFx.mine = tok
				hum.AutoRotate = false
				task.spawn(function()
					local t0 = os.clock()
					while os.clock() - t0 < dur and gustFx.mine == tok and root.Parent and hum.Health > 0 do
						local look = Workspace.CurrentCamera.CFrame.LookVector
						local f = Vector3.new(look.X, 0, look.Z)
						if f.Magnitude > 0.1 then root.CFrame = CFrame.lookAt(root.Position, root.Position + f.Unit) end
						RunService.RenderStepped:Wait()
					end
					if gustFx.mine == tok then gustFx.mine = nil hum.AutoRotate = true end
				end)
			end
		end
	elseif kind == "gustEnd" then
		local itemId, model = a[1], a[2]
		local att = model and gustFx[model]
		if att then gustFx[model] = nil if att.Parent then att:Destroy() end end
		if model == player.Character and gustFx.mine then
			gustFx.mine = nil
			local hum = model:FindFirstChildOfClass("Humanoid")
			if hum then hum.AutoRotate = true end
		end
	elseif kind == "zap" then -- v112 Lightning Staff: a jagged bolt through every link of the chain
		local itemId, pts, model = a[1], a[2], a[3]
		if type(pts) == "table" and #pts >= 2 then
			for i = 1, #pts - 1 do
				local p0, p1 = pts[i], pts[i + 1] + Vector3.new(0, 0.5, 0)
				local segs = math.clamp(math.floor((p1 - p0).Magnitude / 4), 3, 10)
				local prev = p0
				for k = 1, segs do
					local q = p0:Lerp(p1, k / segs)
					if k < segs then q += Vector3.new(math.random() - 0.5, math.random() - 0.5, math.random() - 0.5) * 2.2 end
					for _, w in ipairs({ { 0.35, Color3.fromRGB(255, 250, 200), 0 }, { 0.9, Color3.fromRGB(255, 220, 60), 0.6 } }) do
						local s = Instance.new("Part")
						s.Size = Vector3.new(w[1], w[1], (q - prev).Magnitude)
						s.CFrame = CFrame.lookAt((prev + q) / 2, q)
						s.Material = Enum.Material.Neon
						s.Color = w[2]
						s.Transparency = w[3]
						s.Anchored = true s.CanCollide = false s.CanQuery = false s.CanTouch = false s.CastShadow = false
						s.Parent = PFX.folder()
						TweenService:Create(s, TweenInfo.new(0.28), { Transparency = 1 }):Play()
						Debris:AddItem(s, 0.3)
					end
					prev = q
				end
				burst(p1, Color3.fromRGB(255, 235, 120), 14, 16, 0.4)
				local l = Instance.new("PointLight")
				local la = Instance.new("Attachment") la.WorldPosition = p1 la.Parent = Workspace.Terrain
				l.Color = Color3.fromRGB(255, 230, 120) l.Range = 16 l.Brightness = 5 l.Parent = la
				Debris:AddItem(la, 0.2)
			end
			sound("Thunder", pts[2], 0.9) -- (the cast crackle is the item's "use" sound)
		end
	elseif kind == "magnet" then -- v112 Magnet: sparks fly from them to you; the item zips over
		local itemId, model, victim, stolenId = a[1], a[2], a[3], a[4]
		local tool = model and model:FindFirstChildOfClass("Tool")
		local tipPart = tool and tool:FindFirstChild("Magnet_Tips")
		local vr = victim and victim:FindFirstChild("HumanoidRootPart")
		if tipPart and vr then
			local a0 = Instance.new("Attachment") a0.Parent = tipPart
			local a1 = Instance.new("Attachment") a1.Parent = vr
			local bm = Instance.new("Beam")
			bm.Attachment0 = a0 bm.Attachment1 = a1
			bm.Width0 = 0.5 bm.Width1 = 0.9 bm.FaceCamera = true bm.LightEmission = 1 bm.Segments = 8
			bm.CurveSize0 = 2 bm.CurveSize1 = -2
			bm.Color = ColorSequence.new(Color3.fromRGB(255, 90, 80), Color3.fromRGB(150, 200, 255))
			bm.Transparency = NumberSequence.new(0.3, 0.8)
			bm.Parent = a0
			Debris:AddItem(a0, 0.35) Debris:AddItem(a1, 0.35)
			burst(vr.Position, Color3.fromRGB(255, 120, 110), 12, 10, 0.35)
			sound("Chain", vr, 1)
		end
		local sdef = stolenId and Defs.Items[stolenId]
		if sdef then
			if model == player.Character then flashNote("Stole a " .. sdef.tool .. "!") sound("Pickup", nil, 1) end
			if victim == player.Character then flashNote("Your " .. sdef.tool .. " got stolen!") end
		end
	elseif kind == "mirror" then -- v112 Mirror Shield raised: a cool shimmer while it reflects
		local model, dur = a[1], a[2] or 4
		local r = model and model:FindFirstChild("HumanoidRootPart")
		if r then
			local hl = Instance.new("Highlight")
			hl.FillColor = Color3.fromRGB(210, 235, 255) hl.OutlineColor = Color3.fromRGB(255, 255, 255)
			hl.FillTransparency = 0.85 hl.OutlineTransparency = 0.2
			hl.DepthMode = Enum.HighlightDepthMode.Occluded
			hl.Parent = model
			Debris:AddItem(hl, dur)
			ringFx(r.Position, Color3.fromRGB(220, 240, 255), 2, 8, 0.3)
		end
		if model == player.Character then flashNote("MIRROR UP: shots from the front bounce back") end
	elseif kind == "reflect" then
		local pos, model = a[1], a[2]
		burst(pos, Color3.fromRGB(230, 245, 255), 18, 18, 0.45)
		ringFx(pos, Color3.fromRGB(255, 255, 255), 1, 6, 0.25)
		sound("ShieldBlock", pos, 1.1)
	elseif kind == "portal" then -- v112 Portal Pads: a swirl on the ring (blue / orange)
		local itemId, pos, model, which = a[1], a[2], a[3], a[4]
		local col = which == "orange" and Color3.fromRGB(255, 150, 40) or Color3.fromRGB(70, 160, 255)
		local base = model and (model:FindFirstChild("PortalPad_Ring") or model:FindFirstChildWhichIsA("BasePart"))
		if base then
			local at = Instance.new("Attachment")
			at.WorldPosition = pos + Vector3.new(0, 0.4, 0)
			at.Parent = base
			local pe = Instance.new("ParticleEmitter")
			pe.Texture = "rbxasset://textures/particles/sparkles_main.dds"
			pe.Rate = 30
			pe.Lifetime = NumberRange.new(0.6, 1)
			pe.Speed = NumberRange.new(1.5, 3)
			pe.SpreadAngle = Vector2.new(15, 15)
			pe.EmissionDirection = Enum.NormalId.Top
			pe.LightEmission = 1
			pe.Color = ColorSequence.new(col)
			pe.Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.35), NumberSequenceKeypoint.new(1, 0) })
			pe.Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.1), NumberSequenceKeypoint.new(1, 1) })
			pe.Parent = at
			local l = Instance.new("PointLight") l.Color = col l.Range = 9 l.Brightness = 2 l.Parent = at
		end
		ringFx(pos + Vector3.new(0, 0.3, 0), col, 1, 6, 0.4)
		sound("Warp", pos, 0.8)
	elseif kind == "portalClose" then
		local pos = a[1]
		if typeof(pos) == "Vector3" then burst(pos + Vector3.new(0, 0.5, 0), Color3.fromRGB(200, 200, 255), 10, 8, 0.3) end
	elseif kind == "lasso" then -- v113 Lasso: a rope from the thrower to whoever's roped, while the leash lasts
		local itemId, caster, victim, dur = a[1], a[2], a[3], a[4] or 2.2
		local tool = caster and caster:FindFirstChildOfClass("Tool")
		local tip = tool and tool:FindFirstChild("RodTip", true)
		local vr = victim and victim:FindFirstChild("HumanoidRootPart")
		if vr then
			local a1 = Instance.new("Attachment") a1.Name = "SOPLassoEnd" a1.Parent = vr
			local a0 = tip
			if not (a0 and a0:IsA("Attachment")) then
				local cr = caster and caster:FindFirstChild("HumanoidRootPart")
				if cr then a0 = Instance.new("Attachment") a0.Parent = cr Debris:AddItem(a0, dur + 0.2) end
			end
			if a0 then
				local bm = Instance.new("Beam")
				bm.Attachment0 = a0 bm.Attachment1 = a1
				bm.Width0 = 0.14 bm.Width1 = 0.14 bm.FaceCamera = true bm.Segments = 10 bm.CurveSize0 = -1.5 bm.CurveSize1 = 1.5
				bm.Color = ColorSequence.new(Color3.fromRGB(176, 130, 80))
				bm.Parent = a1
			end
			-- the loop around their middle
			local ring = Instance.new("Part")
			ring.Name = "SOPLassoRing"
			ring.Shape = Enum.PartType.Cylinder
			ring.Size = Vector3.new(0.25, 3.4, 3.4)
			ring.Material = Enum.Material.Fabric
			ring.Color = Color3.fromRGB(176, 130, 80)
			ring.Transparency = 0.15
			ring.CanCollide = false ring.CanQuery = false ring.CanTouch = false ring.Massless = true ring.CastShadow = false
			ring.CFrame = vr.CFrame * CFrame.Angles(0, 0, math.rad(90))
			local w = Instance.new("WeldConstraint") w.Part0 = ring w.Part1 = vr w.Parent = ring
			ring.Parent = victim
			Debris:AddItem(a1, dur + 0.2)
			Debris:AddItem(ring, dur + 0.2)
			lassoFx[victim] = { a1, ring }
		end
		if victim == player.Character then flashNote("LASSOED! you're on a leash") end
	elseif kind == "lassoEnd" then
		local caster, victim = a[1], a[2]
		local f = victim and lassoFx[victim]
		if f then lassoFx[victim] = nil for _, x in ipairs(f) do if x.Parent then x:Destroy() end end end
	elseif kind == "ray" then -- v113 Shrink Ray beam
		local itemId, from, to = a[1], a[2], a[3]
		if typeof(from) == "Vector3" and typeof(to) == "Vector3" then
			local beam = Instance.new("Part")
			beam.Size = Vector3.new(0.3, 0.3, (to - from).Magnitude)
			beam.CFrame = CFrame.lookAt((from + to) / 2, to)
			beam.Material = Enum.Material.Neon
			beam.Color = Color3.fromRGB(255, 90, 200)
			beam.Anchored = true beam.CanCollide = false beam.CanQuery = false beam.CanTouch = false beam.CastShadow = false
			beam.Parent = PFX.folder()
			TweenService:Create(beam, TweenInfo.new(0.25), { Transparency = 1, Size = Vector3.new(0.05, 0.05, beam.Size.Z) }):Play()
			Debris:AddItem(beam, 0.3)
			burst(to, Color3.fromRGB(255, 120, 210), 16, 12, 0.4)
		end
	elseif kind == "shrink" then
		local model, dur = a[1], a[2] or 6
		local r = model and model:FindFirstChild("HumanoidRootPart")
		if r then ringFx(r.Position, Color3.fromRGB(255, 120, 210), 7, 1, 0.35) sound("Shrink", r) end
		if model == player.Character then flashNote(("SHRUNK! hits knock you 1.5x farther for %d s"):format(dur)) end
	elseif kind == "unshrink" then
		local model = a[1]
		local r = model and model:FindFirstChild("HumanoidRootPart")
		if r then burst(r.Position, Color3.fromRGB(255, 160, 220), 14, 10, 0.4) end
	elseif kind == "glue" then -- v113 Glue Bomb puddle
		local itemId, pos, radius, dur = a[1], a[2], a[3] or 6, a[4] or 6
		local assets = RS:FindFirstChild("ItemSystem") and RS.ItemSystem:FindFirstChild("Assets")
		local tpl = assets and assets:FindFirstChild("GluePuddle")
		local m
		if tpl then
			m = tpl:Clone()
			for _, p in ipairs(m:GetDescendants()) do if p:IsA("BasePart") then p.Anchored = true p.CanCollide = false p.CanQuery = false p.CanTouch = false end end
			m:PivotTo(CFrame.new(pos + Vector3.new(0, 0.05, 0)) * CFrame.Angles(0, math.random() * 6.28, 0))
			pcall(function() m:ScaleTo(radius * 2 / 6) end)
		else
			m = Instance.new("Part")
			m.Shape = Enum.PartType.Cylinder m.Size = Vector3.new(0.12, radius * 2, radius * 2)
			m.CFrame = CFrame.new(pos + Vector3.new(0, 0.06, 0)) * CFrame.Angles(0, 0, math.rad(90))
			m.Material = Enum.Material.Glass m.Color = Color3.fromRGB(140, 230, 60) m.Transparency = 0.25
			m.Anchored = true m.CanCollide = false m.CanQuery = false m.CanTouch = false
		end
		m.Parent = PFX.folder()
		burst(pos + Vector3.new(0, 0.5, 0), Color3.fromRGB(150, 230, 60), 20, 14, 0.55)
		sound("Splat", pos, 1)
		task.delay(math.max(0, dur - 0.6), function()
			for _, p in ipairs(m:IsA("BasePart") and { m } or m:GetDescendants()) do
				if p:IsA("BasePart") then TweenService:Create(p, TweenInfo.new(0.6), { Transparency = 1 }):Play() end
			end
		end)
		Debris:AddItem(m, dur + 0.2)
		task.spawn(function() -- stuck in it: a note once
			local t0 = os.clock()
			local said = false
			while os.clock() - t0 < dur and not said do
				local ch = player.Character
				local r = ch and ch:FindFirstChild("HumanoidRootPart")
				if r and (Vector3.new(r.Position.X - pos.X, 0, r.Position.Z - pos.Z)).Magnitude <= radius and math.abs(r.Position.Y - pos.Y) < 4.5 then
					said = true
					flashNote("GLUED! slow, tiny hops")
				end
				task.wait(0.2)
			end
		end)
	elseif kind == "drum" then -- v113 Thunder Drum shockwave
		local itemId, model, pos, radius = a[1], a[2], a[3], a[4] or 13
		local base = pos - Vector3.new(0, 2.6, 0)
		ringFx(base, Color3.fromRGB(255, 220, 120), 2, radius * 2, 0.35)
		ringFx(base + Vector3.new(0, 1, 0), Color3.fromRGB(255, 255, 255), 2, radius * 1.6, 0.25)
		burst(pos, Color3.fromRGB(255, 210, 100), 20, 22, 0.5)
		burst(base, Color3.fromRGB(150, 140, 130), 12, 14, 1, "rbxasset://textures/particles/smoke_main.dds")
		sound("Drum", pos, 1)
		local ch = player.Character
		local r = ch and ch:FindFirstChild("HumanoidRootPart")
		if r and (r.Position - pos).Magnitude < radius * 2 then shake(1.2, 0.25) end
	elseif kind == "apple" then -- v103 Golden Apple
		local model, dur = a[1], a[2]
		local r = model and model:FindFirstChild("HumanoidRootPart")
		if r then
			burst(r.Position, Color3.fromRGB(255, 215, 90), 18, 12, 0.45)
			ringFx(r.Position - Vector3.new(0, 2.5, 0), Color3.fromRGB(255, 220, 120), 2, 8, 0.35)
			sound("PowerUp", r)
		end
		if model == player.Character then flashNote(("Knockback halved for %d s"):format(dur or 6)) end
	elseif kind == "miss" then
		flashNote(a[2] or "No one to swap with")
		localCd[a[1]] = 0
	elseif kind == "refused" then
		-- v110: the server didn't take that shot: take the predicted projectile back and show the item in hand again
		local itemId, nonce = a[1], a[2]
		local key = PFX.keyForNonce(nonce)
		if key then PFX.finish(key, nil, "expire") end
		local c = cur
		if c and c.id == itemId and c.tool and c.tool.Parent and not c.tool:GetAttribute("UsedUp") then
			for _, p in ipairs(c.tool:GetDescendants()) do if p:IsA("BasePart") then p.LocalTransparencyModifier = 0 end end
			localCd[itemId] = math.min(localCd[itemId] or 0, now() + 0.15)
		end
	elseif kind == "balloons" then -- v114 Balloons
		local model, dur = a[1], a[2] or 7
		local r = model and model:FindFirstChild("HumanoidRootPart")
		if r then sound("PowerUp", r, 0.8) burst(r.Position + Vector3.new(0, 4, 0), Color3.fromRGB(255, 220, 230), 12, 8, 0.5) end
		if model == player.Character then flashNote("UP UP AND AWAY! every hit pops a balloon") end
	elseif kind == "balloonPop" then
		local model, at, left = a[1], a[2], a[3] or 0
		if typeof(at) == "Vector3" then
			sound("BubblePop", at, 1.1)
			local col = ({ [2] = Color3.fromRGB(52, 128, 240), [1] = Color3.fromRGB(255, 206, 40), [0] = Color3.fromRGB(232, 52, 58) })[left] or Color3.new(1, 1, 1)
			burst(at, col, 16, 16, 0.4)
		end
		if model == player.Character then flashNote(left > 0 and ("POP! %d left"):format(left) or "POP! no balloons left") end
	elseif kind == "balloonEnd" then
		-- (the balloons are server parts: they go by themselves)
	elseif kind == "decoyPop" then -- v114 Decoy: confetti
		local pos = a[1]
		if typeof(pos) == "Vector3" then
			for _, col in ipairs({ Color3.fromRGB(255, 80, 90), Color3.fromRGB(255, 210, 60), Color3.fromRGB(80, 170, 255), Color3.fromRGB(120, 230, 110) }) do
				burst(pos, col, 14, 26, 0.9)
			end
			sound("Squeak", pos, 1)
		end
	elseif kind == "cannon" then -- v114 Cannon: boom, smoke, recoil
		local model, muzzle, dir = a[1], a[2], a[3]
		if typeof(muzzle) == "Vector3" then
			sound("Boom", muzzle, 0.6)
			burst(muzzle, Color3.fromRGB(255, 190, 90), 10, 14, 0.25)
			burst(muzzle, Color3.fromRGB(200, 200, 200), 10, 6, 0.9, "rbxasset://textures/particles/smoke_main.dds")
			local ch = player.Character
			local r = ch and ch:FindFirstChild("HumanoidRootPart")
			if r and (r.Position - muzzle).Magnitude < 20 then shake(0.8, 0.15) end
		end
		if model and model.Parent and typeof(dir) == "Vector3" then
			for _, p in ipairs(model:GetChildren()) do
				if p:IsA("BasePart") and (p.Name == "Cannon_Barrel" or p.Name == "Cannon_Brass") then
					local cf0 = p.CFrame
					local back = Vector3.new(-dir.X, 0, -dir.Z)
					if back.Magnitude > 0.01 then
						p.CFrame = cf0 + back.Unit * 0.35
						TweenService:Create(p, TweenInfo.new(0.3, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), { CFrame = cf0 }):Play()
					end
				end
			end
		end
	elseif kind == "cannonDone" then
		local model = a[1]
		local pp = model and model:FindFirstChildWhichIsA("BasePart")
		if pp then burst(pp.Position, Color3.fromRGB(200, 190, 170), 10, 6, 0.5, "rbxasset://textures/particles/smoke_main.dds") end
	elseif kind == "tramp" then -- v114 Trampoline bounce
		local itemId, pos, model, trampModel, n = a[1], a[2], a[3], a[4], a[5] or 1
		sound("Boing", pos, 0.9 + n * 0.12)
		ringFx(pos + Vector3.new(0, 1, 0), Color3.fromRGB(120, 170, 255), 2, 5 + n * 2, 0.3)
		if trampModel and trampModel.Parent then
			for _, p in ipairs(trampModel:GetChildren()) do
				if p:IsA("BasePart") and p.Name == "Trampoline_Mat" then
					local cf0 = p:GetAttribute("RestCF")
					if typeof(cf0) ~= "CFrame" then cf0 = p.CFrame p:SetAttribute("RestCF", cf0) end
					p.CFrame = cf0 * CFrame.new(0, -0.35, 0)
					TweenService:Create(p, TweenInfo.new(0.3, Enum.EasingStyle.Back, Enum.EasingDirection.Out), { CFrame = cf0 }):Play()
				end
			end
		end
		if model == player.Character and n >= 3 then flashNote("MAX BOUNCE!") end
	elseif kind == "freeze" then -- v115 Freeze Ray: an ice block around them
		local model, dur = a[1], a[2] or 1.5
		local r = model and model:FindFirstChild("HumanoidRootPart")
		if r then
			local ice = Instance.new("Part")
			ice.Name = "SOPIceBlock"
			ice.Size = Vector3.new(4.2, 6.2, 3.2)
			ice.Material = Enum.Material.Ice
			ice.Color = Color3.fromRGB(170, 230, 255)
			ice.Transparency = 0.45
			ice.CanCollide = false ice.CanQuery = false ice.CanTouch = false ice.Massless = true ice.CastShadow = false
			ice.CFrame = r.CFrame * CFrame.new(0, -0.4, 0)
			local w = Instance.new("WeldConstraint") w.Part0 = ice w.Part1 = r w.Parent = ice
			ice.Parent = model
			Debris:AddItem(ice, dur + 0.1)
			sound("SnowHit", r, 1.1)
			burst(r.Position, Color3.fromRGB(200, 240, 255), 16, 10, 0.5)
		end
		if model == player.Character then flashNote("FROZEN! the next hit shatters you") itemLockUntil = os.clock() + dur itemLockWhy = "Frozen!" end
	elseif kind == "thaw" or kind == "shatter" then
		local model = a[1]
		local ice = model and model:FindFirstChild("SOPIceBlock")
		local r = model and model:FindFirstChild("HumanoidRootPart")
		if model == player.Character and itemLockWhy == "Frozen!" then itemLockUntil = 0 end
		if ice then ice:Destroy() end
		if r then
			burst(r.Position, Color3.fromRGB(200, 240, 255), kind == "shatter" and 26 or 10, kind == "shatter" and 24 or 8, 0.6)
			if kind == "shatter" then sound("SnowHit", r, 1.3) end
		end
	elseif kind == "honey" then -- v115 Honey Pot: dripping, sticky hands
		local model, dur = a[1], a[2] or 4
		local r = model and model:FindFirstChild("HumanoidRootPart")
		if r then
			local att = Instance.new("Attachment") att.Parent = r
			local pe = Instance.new("ParticleEmitter")
			pe.Texture = "rbxasset://textures/particles/sparkles_main.dds"
			pe.Rate = 18 pe.Lifetime = NumberRange.new(0.5, 0.8) pe.Speed = NumberRange.new(0, 1)
			pe.Acceleration = Vector3.new(0, -18, 0)
			pe.Size = NumberSequence.new(0.35, 0.1)
			pe.Color = ColorSequence.new(Color3.fromRGB(240, 170, 40))
			pe.Parent = att
			Debris:AddItem(att, dur)
			local hl = Instance.new("Highlight")
			hl.FillColor = Color3.fromRGB(240, 170, 40) hl.FillTransparency = 0.6 hl.OutlineTransparency = 1
			hl.Parent = model
			Debris:AddItem(hl, dur)
		end
		if model == player.Character then flashNote(("STICKY HANDS! no items for %d s"):format(dur)) itemLockUntil = os.clock() + dur itemLockWhy = "Sticky hands!" end
	elseif kind == "rewind" then -- v115 Hourglass
		local model, from, to = a[1], a[2], a[3]
		if typeof(from) == "Vector3" and typeof(to) == "Vector3" then
			sound("Warp", to, 1)
			burst(from, Color3.fromRGB(230, 200, 120), 18, 10, 0.5)
			burst(to, Color3.fromRGB(255, 230, 150), 22, 12, 0.6)
			ringFx(to - Vector3.new(0, 2.5, 0), Color3.fromRGB(255, 220, 130), 1, 8, 0.4)
		end
		if model == player.Character then flashNote("REWIND!") end
	elseif kind == "cloud" then -- v115 Cloud Jar: puff in, bob gently
		local pos, model, life = a[1], a[2], a[3] or 7
		sound("Bubbles", pos, 0.8)
		burst(pos + Vector3.new(0, 0.8, 0), Color3.fromRGB(255, 255, 255), 20, 8, 1.2, "rbxasset://textures/particles/smoke_main.dds")
		if model then -- a gentle bob on this screen (the floor itself stays put)
			task.spawn(function()
				local parts = {}
				for _, p in ipairs(model:GetChildren()) do if p:IsA("BasePart") and p.Name ~= "CloudFloor" then parts[p] = p.CFrame end end
				local t0 = os.clock()
				while model.Parent and os.clock() - t0 < life do
					local off = math.sin((os.clock() - t0) * 2.2) * 0.15
					for p, cf0 in pairs(parts) do if p.Parent then p.CFrame = cf0 + Vector3.new(0, off, 0) end end
					task.wait(0.05)
				end
			end)
		end
	elseif kind == "cloudGone" then
		local model = a[1]
		if model then
			for _, p in ipairs(model:GetChildren()) do
				if p:IsA("BasePart") and p.Name ~= "CloudFloor" then TweenService:Create(p, TweenInfo.new(0.5), { Transparency = 1 }):Play() end
			end
		end
	elseif kind == "shieldBreak" then -- v116 Wrecking Ball smashed a Shield
		local pos, model = a[1], a[2]
		if typeof(pos) == "Vector3" then
			sound("ShieldBlock", pos, 1.2) sound("BatHit", pos, 1)
			burst(pos, Color3.fromRGB(150, 210, 255), 24, 22, 0.5)
		end
		if model == player.Character then flashNote("SHIELD SMASHED!") end
	elseif kind == "pogo" then
		local model = a[1]
		if model == player.Character then flashNote("POGO! land on someone to stomp them") end
	elseif kind == "pogoBoing" then
		local model = a[1]
		local r = model and model:FindFirstChild("HumanoidRootPart")
		if r then sound("Boing", r, 0.55) end
	elseif kind == "stomp" then
		local model, victim = a[1], a[2]
		local vr = victim and victim:FindFirstChild("HumanoidRootPart")
		if vr then
			sound("Pow", vr, 1)
			ringFx(vr.Position + Vector3.new(0, 2.5, 0), Color3.fromRGB(255, 230, 120), 1, 7, 0.3)
			burst(vr.Position + Vector3.new(0, 2.5, 0), Color3.fromRGB(255, 230, 120), 14, 14, 0.45)
		end
		if victim == player.Character then shake(1.2, 0.2) flashNote("STOMPED!") end
	elseif kind == "rocketUp" or kind == "rocketDive" then -- v116 Rocket Boots: flame jets under the feet
		local model = a[1]
		local r = model and model:FindFirstChild("HumanoidRootPart")
		if r then
			sound(kind == "rocketUp" and "Rocket" or "Whoosh", r, 0.8)
			local boots = model:FindFirstChild("SOPRocketBoots")
			for _, p in ipairs(boots and boots:GetChildren() or {}) do
				if p:IsA("BasePart") and string.find(p.Name, "Flame") and not p:FindFirstChild("Jet") then
					local att = Instance.new("Attachment") att.Name = "Jet" att.Parent = p
					local pe = Instance.new("ParticleEmitter")
					pe.Texture = "rbxasset://textures/particles/fire_main.dds"
					pe.Rate = 60 pe.Lifetime = NumberRange.new(0.15, 0.3) pe.Speed = NumberRange.new(10, 16)
					pe.EmissionDirection = Enum.NormalId.Bottom
					pe.Size = NumberSequence.new(0.7, 0.1)
					pe.Color = ColorSequence.new(Color3.fromRGB(255, 200, 80), Color3.fromRGB(255, 90, 30))
					pe.LightEmission = 0.8
					pe.Parent = att
				end
			end
			burst(r.Position - Vector3.new(0, 3, 0), Color3.fromRGB(255, 170, 70), 12, 14, 0.5)
		end
		if model == player.Character and kind == "rocketUp" then flashNote("BLAST OFF! you'll slam down ahead") end
	elseif kind == "pinataBurst" then -- v116 confetti + candy
		local pos = a[1]
		if typeof(pos) == "Vector3" then
			for _, col in ipairs({ Color3.fromRGB(255, 120, 200), Color3.fromRGB(255, 210, 60), Color3.fromRGB(80, 170, 255), Color3.fromRGB(120, 230, 110) }) do
				burst(pos, col, 16, 28, 0.8)
			end
			sound("Pow", pos, 1) sound("Squeak", pos, 0.8)
		end
	elseif kind == "anvilWarn" then -- v117 Anvil: a dark shadow that grows until it drops
		local pos, delay, radius = a[1], a[2] or 0.9, a[3] or 4
		if typeof(pos) == "Vector3" then
			local sh = Instance.new("Part")
			sh.Shape = Enum.PartType.Cylinder
			sh.Size = Vector3.new(0.08, 1, 1)
			sh.CFrame = CFrame.new(pos + Vector3.new(0, 0.06, 0)) * CFrame.Angles(0, 0, math.rad(90))
			sh.Color = Color3.fromRGB(20, 20, 24) sh.Material = Enum.Material.SmoothPlastic sh.Transparency = 0.5
			sh.Anchored = true sh.CanCollide = false sh.CanQuery = false sh.CanTouch = false sh.CastShadow = false
			sh.Parent = PFX.folder()
			TweenService:Create(sh, TweenInfo.new(delay), { Size = Vector3.new(0.08, radius * 2, radius * 2), Transparency = 0.25 }):Play()
			Debris:AddItem(sh, delay + 0.05)
			local assets = RS:FindFirstChild("ItemSystem") and RS.ItemSystem:FindFirstChild("Assets")
			local tpl = assets and assets:FindFirstChild("Anvil")
			if tpl then -- the anvil itself, falling from high up onto the spot
				local m = tpl:Clone()
				for _, p in ipairs(m:GetDescendants()) do if p:IsA("BasePart") then p.Anchored = true p.CanCollide = false p.CanQuery = false p.CanTouch = false end end
				pcall(function() m:ScaleTo(2.2) end)
				m:PivotTo(CFrame.new(pos + Vector3.new(0, 60, 0)))
				m.Parent = PFX.folder()
				local t0 = os.clock()
				task.spawn(function()
					while m.Parent and os.clock() - t0 < delay do
						local k = (os.clock() - t0) / delay
						m:PivotTo(CFrame.new(pos + Vector3.new(0, 60 * (1 - k * k), 0)))
						RunService.RenderStepped:Wait()
					end
					m:PivotTo(CFrame.new(pos))
					task.delay(0.7, function() for _, p in ipairs(m:GetDescendants()) do if p:IsA("BasePart") then TweenService:Create(p, TweenInfo.new(0.4), { Transparency = 1 }):Play() end end end)
					Debris:AddItem(m, 1.2)
				end)
			end
		end
	elseif kind == "anvilDrop" then
		local pos = a[1]
		if typeof(pos) == "Vector3" then
			sound("Pan", pos, 1.2) sound("Boom", pos, 0.5)
			ringFx(pos + Vector3.new(0, 0.3, 0), Color3.fromRGB(200, 200, 205), 2, 10, 0.35)
			burst(pos + Vector3.new(0, 0.5, 0), Color3.fromRGB(170, 160, 150), 16, 14, 1, "rbxasset://textures/particles/smoke_main.dds")
			local ch = player.Character
			local r = ch and ch:FindFirstChild("HumanoidRootPart")
			if r and (r.Position - pos).Magnitude < 14 then shake(1.3, 0.2) end
		end
	elseif kind == "jack" then -- v117 Jack-in-the-Box: the glove springs out
		local model, dir, victim = a[1], a[2], a[3]
		if model and model.Parent and typeof(dir) == "Vector3" then
			for _, p in ipairs(model:GetChildren()) do
				if p:IsA("BasePart") and (p.Name == "SpringBoxingGlove_Glove" or p.Name == "SpringBoxingGlove_Cuff") then
					local cf0 = p:GetAttribute("RestCF")
					if typeof(cf0) ~= "CFrame" then cf0 = p.CFrame p:SetAttribute("RestCF", cf0) end
					p.CFrame = cf0 + dir * 3.5
					TweenService:Create(p, TweenInfo.new(0.45, Enum.EasingStyle.Elastic, Enum.EasingDirection.Out), { CFrame = cf0 }):Play()
				end
			end
			local pp = model:FindFirstChildWhichIsA("BasePart")
			if pp then sound("Boing", pp, 1.1) end
		end
		if victim == player.Character then flashNote("BOING! jack-in-the-box") end
	elseif kind == "ice" then -- v117 Slippery Potion
		local pos, radius = a[1], a[2] or 3.2
		sound("SnowHit", pos, 1)
		burst(pos + Vector3.new(0, 0.5, 0), Color3.fromRGB(190, 230, 255), 22, 14, 0.5)
		ringFx(pos + Vector3.new(0, 0.2, 0), Color3.fromRGB(200, 240, 255), 1, radius * 2, 0.3)
	elseif kind == "iceGone" then
		local model = a[1]
		if model then for _, p in ipairs(model:GetChildren()) do if p:IsA("BasePart") then TweenService:Create(p, TweenInfo.new(0.5), { Transparency = 1 }):Play() end end end
	elseif kind == "slip" then
		local model = a[1]
		local r = model and model:FindFirstChild("HumanoidRootPart")
		if r then sound("Whoosh", r, 1.3) end
		if model == player.Character then flashNote("ICE! you're sliding") end
	elseif kind == "bees" then -- v117 Bee Hive
		local model = a[1]
		local r = model and model:FindFirstChild("HumanoidRootPart")
		if r then sound("Bubbles", r, 1.4) end
		if model == player.Character then flashNote("GO GET 'EM!") end
	elseif kind == "beeGone" then
		local pos = a[1]
		if typeof(pos) == "Vector3" then burst(pos, Color3.fromRGB(250, 200, 40), 6, 6, 0.3) end
	elseif kind == "sting" then
		local model = a[1]
		local r = model and model:FindFirstChild("HumanoidRootPart")
		if r then burst(r.Position + Vector3.new(0, 1, 0), Color3.fromRGB(250, 200, 40), 10, 10, 0.35) end
		if model == player.Character then flashNote("STUNG! slowed") end
	elseif kind == "shout" then -- v118 Megaphone: a sound-wave cone
		local model, pos, look, range = a[1], a[2], a[3], a[4] or 24
		if typeof(pos) == "Vector3" and typeof(look) == "Vector3" then
			sound("Pow", pos, 0.8) sound("Whoosh", pos, 0.6)
			for i = 1, 3 do
				task.delay((i - 1) * 0.08, function()
					local ring = Instance.new("Part")
					ring.Shape = Enum.PartType.Cylinder
					ring.Size = Vector3.new(0.15, 2, 2)
					ring.Material = Enum.Material.Neon
					ring.Color = Color3.fromRGB(255, 230, 120)
					ring.Transparency = 0.3
					ring.Anchored = true ring.CanCollide = false ring.CanQuery = false ring.CanTouch = false ring.CastShadow = false
					local at = pos + Vector3.new(0, 1, 0) + look * 1.5
					ring.CFrame = CFrame.lookAt(at, at + look) * CFrame.Angles(0, math.rad(90), 0)
					ring.Parent = PFX.folder()
					local to = pos + Vector3.new(0, 1, 0) + look * (range * 0.7)
					TweenService:Create(ring, TweenInfo.new(0.4), { CFrame = CFrame.lookAt(to, to + look) * CFrame.Angles(0, math.rad(90), 0), Size = Vector3.new(0.15, range * 0.8, range * 0.8), Transparency = 1 }):Play()
					Debris:AddItem(ring, 0.45)
				end)
			end
		end
	elseif kind == "fear" then
		local model, dur = a[1], a[2] or 1.4
		local r = model and model:FindFirstChild("HumanoidRootPart")
		if r then burst(r.Position + Vector3.new(0, 3, 0), Color3.fromRGB(180, 140, 255), 8, 6, 0.4) end
		if model == player.Character then shake(0.8, 0.2) flashNote("AAAH! (you panic and run)") end
	elseif kind == "carpet" then
		local model = a[1]
		local r = model and model:FindFirstChild("HumanoidRootPart")
		if r then sound("Wind", r, 0.6) burst(r.Position - Vector3.new(0, 3, 0), Color3.fromRGB(255, 220, 120), 14, 8, 0.4) end
		if model == player.Character then flashNote("MAGIC CARPET! turn to steer") end
	elseif kind == "carpetEnd" then
		local model = a[1]
		local r = model and model:FindFirstChild("HumanoidRootPart")
		if r then burst(r.Position - Vector3.new(0, 3, 0), Color3.fromRGB(200, 120, 220), 12, 8, 0.4) end
	elseif kind == "kite" then
		local model = a[1]
		if model == player.Character then flashNote("KITE! jump off and glide") end
	elseif kind == "kiteEnd" then
		-- nothing to clean up on screen
	elseif kind == "tornadoGone" then
		local model = a[1]
		local pp = model and model:FindFirstChildWhichIsA("BasePart")
		if pp then burst(pp.Position, Color3.fromRGB(200, 205, 215), 16, 10, 1, "rbxasset://textures/particles/smoke_main.dds") end
	elseif kind == "ink" then -- v120 Ink Bottle: splats over the victim's screen
		local model, dur = a[1], a[2] or 3
		local r = model and model:FindFirstChild("HumanoidRootPart")
		if r then burst(r.Position + Vector3.new(0, 1.5, 0), Color3.fromRGB(30, 20, 50), 18, 12, 0.6) end
		if model == player.Character then
			local gui = Instance.new("ScreenGui")
			gui.Name = "SOPInk" gui.IgnoreGuiInset = true gui.ResetOnSpawn = true gui.DisplayOrder = 50
			local rnd = Random.new()
			for i = 1, 9 do
				local f = Instance.new("Frame")
				local s = rnd:NextNumber(0.22, 0.45)
				f.Size = UDim2.fromScale(s, s * 1.6)
				f.Position = UDim2.fromScale(rnd:NextNumber(-0.05, 0.85), rnd:NextNumber(-0.05, 0.75))
				f.BackgroundColor3 = Color3.fromRGB(18, 12, 30)
				f.BorderSizePixel = 0
				f.BackgroundTransparency = 0.02
				local cr = Instance.new("UICorner") cr.CornerRadius = UDim.new(0.5, 0) cr.Parent = f
				local ar = Instance.new("UIAspectRatioConstraint") ar.AspectRatio = rnd:NextNumber(0.8, 1.3) ar.Parent = f
				f.Parent = gui
				task.delay(dur * rnd:NextNumber(0.55, 0.9), function()
					if f.Parent then TweenService:Create(f, TweenInfo.new(0.6), { BackgroundTransparency = 1, Position = f.Position + UDim2.fromScale(0, 0.08) }):Play() end
				end)
			end
			gui.Parent = player:FindFirstChildOfClass("PlayerGui")
			Debris:AddItem(gui, dur + 0.7)
			flashNote("INKED!")
		end
	elseif kind == "ghost" then -- v120 Ghost Potion
		local model, dur = a[1], a[2] or 5
		local r = model and model:FindFirstChild("HumanoidRootPart")
		if r then burst(r.Position, Color3.fromRGB(220, 245, 255), 20, 8, 0.6) sound("Warp", r, 0.6) end
		if model == player.Character then
			flashNote("GHOST! bots can't see you")
			task.delay(0.1, function() -- you still see yourself faintly
				for _, p in ipairs(model:GetDescendants()) do if p:IsA("BasePart") and p.Name ~= "HumanoidRootPart" and p.Transparency >= 0.9 and p.Transparency < 1 then p.Transparency = 0.6 end end
			end)
		end
	elseif kind == "ghostOff" then
		local model = a[1]
		local r = model and model:FindFirstChild("HumanoidRootPart")
		if r then burst(r.Position, Color3.fromRGB(220, 245, 255), 12, 6, 0.5) end
	elseif kind == "potato" then -- v120 Hot Potato: whoever has it
		local holder, left = a[1], a[2] or 4
		local r = holder and holder:FindFirstChild("HumanoidRootPart")
		if r then sound("Fuse", r, 0.8) end
		if holder == player.Character then flashNote(("HOT POTATO! touch someone to pass it (%d s)"):format(math.ceil(left))) end
	elseif kind == "potatoBoom" then
		local pos, holder = a[1], a[2]
		if typeof(pos) == "Vector3" then
			sound("Boom", pos, 1)
			burst(pos, Color3.fromRGB(255, 160, 60), 24, 24, 0.8)
			burst(pos, Color3.fromRGB(200, 190, 170), 12, 12, 1.2, "rbxasset://textures/particles/smoke_main.dds")
		end
		if holder == player.Character then shake(1.6, 0.3) end
	elseif kind == "strike" then -- v120 Bowling Ball
		local model, at = a[1], a[2]
		if typeof(at) == "Vector3" then sound("BatHit", at, 1) burst(at + Vector3.new(0, 1, 0), Color3.fromRGB(255, 255, 255), 14, 16, 0.4) end
		if model == player.Character then flashNote("STRIKE!") end
	elseif kind == "jet" then -- v121 Jetpack: flame + smoke out of the pack, a whoosh
		local model, d, dur = a[1], a[2], a[3] or 0.35
		local r = model and model:FindFirstChild("HumanoidRootPart")
		if r then
			sound("Whoosh", r, 1.2)
			local torso = model:FindFirstChild("UpperTorso") or model:FindFirstChild("Torso") or r
			local at = Instance.new("Attachment")
			at.Position = Vector3.new(0, -torso.Size.Y / 2, torso.Size.Z / 2 + 0.4)
			at.Parent = torso
			local fire = Instance.new("ParticleEmitter")
			fire.Texture = "rbxasset://textures/particles/fire_main.dds"
			fire.Color = ColorSequence.new(Color3.fromRGB(255, 220, 90), Color3.fromRGB(255, 80, 30))
			fire.Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, 1.1), NumberSequenceKeypoint.new(1, 0.2) })
			fire.Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.1), NumberSequenceKeypoint.new(1, 1) })
			fire.LightEmission = 1
			fire.Lifetime = NumberRange.new(0.2, 0.35)
			fire.Speed = NumberRange.new(14, 20)
			fire.EmissionDirection = Enum.NormalId.Bottom
			fire.SpreadAngle = Vector2.new(12, 12)
			fire.Rate = 140
			fire.Parent = at
			local smoke = Instance.new("ParticleEmitter")
			smoke.Texture = "rbxasset://textures/particles/smoke_main.dds"
			smoke.Color = ColorSequence.new(Color3.fromRGB(200, 200, 205))
			smoke.Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.8), NumberSequenceKeypoint.new(1, 2.4) })
			smoke.Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.4), NumberSequenceKeypoint.new(1, 1) })
			smoke.Lifetime = NumberRange.new(0.5, 0.9)
			smoke.Speed = NumberRange.new(4, 7)
			smoke.EmissionDirection = Enum.NormalId.Bottom
			smoke.Rate = 50
			smoke.Parent = at
			task.delay(dur + 0.15, function() fire.Enabled = false smoke.Enabled = false end)
			Debris:AddItem(at, dur + 1.2)
		end
		if model == player.Character then shake(0.6, 0.15) end
	elseif kind == "umbrella" then -- v121 Umbrella: open, raised over you
		local model, dur = a[1], a[2] or 4
		local r = model and model:FindFirstChild("HumanoidRootPart")
		if r then sound("Whoosh", r, 0.7) burst(r.Position + Vector3.new(0, 3, 0), Color3.fromRGB(255, 120, 120), 10, 6, 0.4) end
		if model == player.Character then flashNote("UMBRELLA! walk into them to shove") end
	elseif kind == "umbrellaEnd" then
		-- the held umbrella goes away with the tool
	elseif kind == "gum" then -- v121 Bubblegum
		local model = a[1]
		local r = model and model:FindFirstChild("HumanoidRootPart")
		if r then sound("Bubbles", r, 0.9) end
		if r then burst(r.Position, Color3.fromRGB(255, 150, 210), 16, 10, 0.5) end -- (no client-side scaling: the bubble is welded to the character)
		if model == player.Character then flashNote("BUBBLE! they bounce right off") end
	elseif kind == "gumBounce" then
		local model, other = a[1], a[2]
		local r = (other or model) and (other or model):FindFirstChild("HumanoidRootPart")
		if r then sound("Boing", r, 1.15) burst(r.Position, Color3.fromRGB(255, 140, 200), 10, 10, 0.35) end
		if other == player.Character then flashNote("BOING! bubblegum") end
	elseif kind == "gumPop" then
		local model, pos = a[1], a[2]
		if typeof(pos) == "Vector3" then sound("BubblePop", pos, 0.8) burst(pos, Color3.fromRGB(255, 128, 196), 26, 18, 0.5) end
	elseif kind == "dome" then -- v121 Snow Globe: the glass rises out of the ground, snow falls inside
		local spot, R, H, dur, model = a[1], a[2] or 9, a[3] or 13, a[4] or 6, a[5]
		if typeof(spot) == "Vector3" then
			sound("SnowHit", spot, 0.7) sound("ShieldUp", spot, 0.9)
			burst(spot + Vector3.new(0, 1, 0), Color3.fromRGB(235, 245, 255), 30, 18, 0.7)
			if model then
				for _, w in ipairs(model:GetChildren()) do
					if w:IsA("BasePart") and w.Name == "DomeWall" then
						local cf = w.CFrame
						w.LocalTransparencyModifier = 0
						w.CFrame = cf * CFrame.new(0, -H, 0)
						TweenService:Create(w, TweenInfo.new(0.35, Enum.EasingStyle.Back, Enum.EasingDirection.Out), { CFrame = cf }):Play()
					end
				end
			end
			local snow = Instance.new("Part")
			snow.Size = Vector3.new(R * 1.6, 0.2, R * 1.6)
			snow.Anchored = true snow.CanCollide = false snow.CanQuery = false snow.CanTouch = false snow.Transparency = 1
			snow.CFrame = CFrame.new(spot + Vector3.new(0, H - 2, 0))
			snow.Parent = PFX.folder()
			local pe = Instance.new("ParticleEmitter")
			pe.Texture = "rbxasset://textures/particles/sparkles_main.dds"
			pe.Color = ColorSequence.new(Color3.fromRGB(255, 255, 255))
			pe.Size = NumberSequence.new(0.35)
			pe.Lifetime = NumberRange.new(2.5, 3.5)
			pe.Speed = NumberRange.new(2, 4)
			pe.EmissionDirection = Enum.NormalId.Bottom
			pe.SpreadAngle = Vector2.new(25, 25)
			pe.Rate = 40
			pe.Parent = snow
			Debris:AddItem(snow, dur + 0.5)
		end
		local me = player.Character and player.Character:FindFirstChild("HumanoidRootPart")
		if me and typeof(spot) == "Vector3" and Vector3.new(me.Position.X - spot.X, 0, me.Position.Z - spot.Z).Magnitude < R then flashNote("SNOW GLOBE! nobody in, nobody out") end
	elseif kind == "domeGone" then
		local spot, model = a[1], a[2]
		if typeof(spot) == "Vector3" then sound("ShieldBlock", spot, 1.1) burst(spot + Vector3.new(0, 4, 0), Color3.fromRGB(210, 236, 255), 30, 22, 0.6) end
		if model then for _, w in ipairs(model:GetChildren()) do if w:IsA("BasePart") then TweenService:Create(w, TweenInfo.new(0.3), { Transparency = 1 }):Play() end end end
	elseif kind == "yoyo" then -- v122 Yo-Yo: the yo-yo spins out along the line and zips back on its string
		local model, from, d, reach, outT, backT = a[1], a[2], a[3], a[4] or 15, a[5] or 0.2, a[6] or 0.25
		if typeof(from) == "Vector3" and typeof(d) == "Vector3" then
			sound("Whip", from, 0.9)
			local tpl = ItemSystem:FindFirstChild("Assets") and ItemSystem.Assets:FindFirstChild("YoYo")
			local yo
			if tpl then
				yo = tpl:Clone()
				for _, p in ipairs(yo:GetDescendants()) do if p:IsA("BasePart") then p.Anchored = true p.CanCollide = false p.CanQuery = false p.CanTouch = false if p.Name == "YoYo_String" then p.Transparency = 1 end end end
				pcall(function() yo:ScaleTo(1.6) end)
				yo.Parent = PFX.folder()
			end
			local str = Instance.new("Part")
			str.Name = "YoYoString"
			str.Anchored = true str.CanCollide = false str.CanQuery = false str.CanTouch = false str.CastShadow = false
			str.Color = Color3.fromRGB(238, 232, 212) str.Material = Enum.Material.SmoothPlastic
			str.Parent = PFX.folder()
			-- hide the held yo-yo while it's out
			local hidden = {}
			for _, t in ipairs(model and model:GetChildren() or {}) do
				if t:IsA("Tool") then for _, p in ipairs(t:GetChildren()) do if p:IsA("BasePart") and (p.Name == "YoYo_Red" or p.Name == "YoYo_White" or p.Name == "YoYo_Axle") then p.LocalTransparencyModifier = 1 table.insert(hidden, p) end end end
			end
			task.spawn(function()
				local t0 = os.clock()
				local total = outT + backT
				local hand = model and (model:FindFirstChild("RightHand") or model:FindFirstChild("Right Arm"))
				while os.clock() - t0 < total do
					local t = os.clock() - t0
					local k = t < outT and (t / outT) or (1 - (t - outT) / backT)
					k = 1 - (1 - k) * (1 - k)
					local h = (hand and hand.Parent) and (hand.Position - Vector3.new(0, 0.6, 0)) or from
					local pos = h + d * (reach * k)
					if yo then pcall(function() yo:PivotTo(CFrame.lookAt(pos, pos + d) * CFrame.Angles(t * 40, 0, 0) * CFrame.new(0, 0.62 * 1.6, 0)) end) end
					local len = (pos - h).Magnitude
					if len > 0.05 then
						str.Size = Vector3.new(0.07, 0.07, len)
						str.CFrame = CFrame.lookAt(h, pos) * CFrame.new(0, 0, -len / 2)
					end
					RunService.RenderStepped:Wait()
				end
				if yo then yo:Destroy() end
				str:Destroy()
				for _, p in ipairs(hidden) do if p.Parent then p.LocalTransparencyModifier = 0 end end
			end)
		end
	elseif kind == "yoyoPull" then
		local model = a[1]
		local r = model and model:FindFirstChild("HumanoidRootPart")
		if r then sound("Reel", r, 1.2) end
		if model == player.Character then flashNote("YO-YO'D! reeled in") end
	elseif kind == "gravWave" then -- v122 Gravity Remote: a purple ring rolls out
		local model, pos, range = a[1], a[2], a[3] or 25
		if typeof(pos) == "Vector3" then
			sound("GravHum", pos, 0.8)
			ringFx(pos + Vector3.new(0, 0.3, 0), Color3.fromRGB(170, 90, 255), 2, range * 2, 0.5)
			ringFx(pos + Vector3.new(0, 2.5, 0), Color3.fromRGB(210, 160, 255), 1, range * 1.6, 0.6)
		end
	elseif kind == "floaty" then
		local model, dur = a[1], a[2] or 5
		local r = model and model:FindFirstChild("HumanoidRootPart")
		if r then
			local pe = Instance.new("ParticleEmitter")
			pe.Name = "SOPFloatyFX"
			pe.Texture = "rbxasset://textures/particles/sparkles_main.dds"
			pe.Color = ColorSequence.new(Color3.fromRGB(190, 120, 255))
			pe.Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.4), NumberSequenceKeypoint.new(1, 0) })
			pe.LightEmission = 0.8
			pe.Lifetime = NumberRange.new(0.6, 1.0)
			pe.Speed = NumberRange.new(0.5, 1.5)
			pe.SpreadAngle = Vector2.new(180, 180)
			pe.Acceleration = Vector3.new(0, 3, 0)
			pe.Rate = 16
			pe.Parent = r
			Debris:AddItem(pe, dur + 0.2)
		end
		if model == player.Character then flashNote("FLOATY! low gravity, careful") end
	elseif kind == "floatyOff" then
		local model = a[1]
		local r = model and model:FindFirstChild("HumanoidRootPart")
		local pe = r and r:FindFirstChild("SOPFloatyFX")
		if pe then pe.Enabled = false Debris:AddItem(pe, 1) end
	elseif kind == "mystery" then -- v122 Mystery Box: the lid pops, a burst of "?" colours and what you got
		local model, what, pos = a[1], a[2], a[3]
		if typeof(pos) == "Vector3" then
			sound("PowerUp", pos, 1)
			burst(pos + Vector3.new(0, 2, 0), Color3.fromRGB(240, 182, 52), 18, 14, 0.5)
			burst(pos + Vector3.new(0, 2, 0), Color3.fromRGB(150, 80, 230), 18, 14, 0.5)
		end
		local names = { boom = "BOOM! everyone blasted away", ghost = "GHOST! you're invisible", bubble = "BUBBLE! they bounce off you", speed = "SPEED RUSH!", rocket = "ROCKET RIDE! wheee" }
		if model == player.Character then flashNote("MYSTERY BOX: " .. (names[what] or "?")) end
	elseif kind == "beat" then -- v122 Boombox: the speakers thump, a ring of sound and music notes
		local pos, model, n, radius = a[1], a[2], a[3] or 1, a[4] or 13
		if typeof(pos) == "Vector3" then
			sound("Drum", pos, 1.1)
			ringFx(pos + Vector3.new(0, 0.3, 0), Color3.fromRGB(255, 120, 200), 2, radius * 2, 0.35)
			burst(pos + Vector3.new(0, 2, 0), Color3.fromHSV((n * 0.17) % 1, 0.7, 1), 12, 10, 0.45)
		end
		if model then
			for _, p in ipairs(model:GetChildren()) do
				if p:IsA("BasePart") and (p.Name == "Boombox_Cones" or p.Name == "Boombox_Glow") then
					local s0 = p.Size
					TweenService:Create(p, TweenInfo.new(0.08), { Size = s0 * 1.18 }):Play()
					task.delay(0.1, function() if p.Parent then TweenService:Create(p, TweenInfo.new(0.2), { Size = s0 }):Play() end end)
				end
			end
		end
		local me = player.Character and player.Character:FindFirstChild("HumanoidRootPart")
		if me and typeof(pos) == "Vector3" and (me.Position - pos).Magnitude < radius then shake(0.5, 0.12) end
	elseif kind == "boomboxGone" then
		local pos = a[1]
		if typeof(pos) == "Vector3" then burst(pos + Vector3.new(0, 1, 0), Color3.fromRGB(200, 190, 170), 10, 8, 0.6, "rbxasset://textures/particles/smoke_main.dds") end
	elseif kind == "caltrops" then -- v123 Caltrops: the bag bursts
		local spot, n = a[1], a[2] or 0
		if typeof(spot) == "Vector3" then sound("TrapSnap", spot, 0.7) burst(spot + Vector3.new(0, 0.6, 0), Color3.fromRGB(190, 170, 140), 14, 10, 0.4) end
	elseif kind == "trip" then
		local model, at = a[1], a[2]
		local r = model and model:FindFirstChild("HumanoidRootPart")
		if r then sound("TrapSnap", r, 1.2) burst(r.Position - Vector3.new(0, 2.5, 0), Color3.fromRGB(160, 165, 175), 10, 10, 0.3) end
		if model == player.Character then shake(1, 0.2) flashNote("OUCH! caltrop") end
	elseif kind == "dizzy" then -- v123 Sticky Hand: spinning stars over their head; on your own screen the controls flip
		local model, dur = a[1], a[2] or 3
		local head = model and model:FindFirstChild("Head")
		if head then
			sound("Splat", head, 1.1)
			local holder = Instance.new("Part")
			holder.Size = Vector3.new(0.2, 0.2, 0.2) holder.Transparency = 1
			holder.Anchored = true holder.CanCollide = false holder.CanQuery = false holder.CanTouch = false
			holder.Parent = PFX.folder()
			local stars = {}
			for i = 1, 3 do
				local st = Instance.new("Part")
				st.Shape = Enum.PartType.Ball
				st.Size = Vector3.new(0.45, 0.45, 0.45)
				st.Material = Enum.Material.Neon
				st.Color = ({ Color3.fromRGB(255, 230, 80), Color3.fromRGB(255, 140, 200), Color3.fromRGB(120, 230, 255) })[i]
				st.Anchored = true st.CanCollide = false st.CanQuery = false st.CanTouch = false st.CastShadow = false
				st.Parent = holder
				stars[i] = st
			end
			-- the pink hand stuck on their face for a beat
			local tpl = ItemSystem:FindFirstChild("Assets") and ItemSystem.Assets:FindFirstChild("StickyHandTip")
			local face
			if tpl then
				face = tpl:Clone()
				for _, q in ipairs(face:GetDescendants()) do if q:IsA("BasePart") then q.Anchored = true q.CanCollide = false q.CanQuery = false q.CanTouch = false end end
				pcall(function() face:ScaleTo(1.4) end)
				face.Parent = PFX.folder()
			end
			task.spawn(function()
				local t0 = os.clock()
				while os.clock() - t0 < dur and head.Parent do
					local t = os.clock() - t0
					for i, st in ipairs(stars) do
						local ang = t * 6 + i * (math.pi * 2 / 3)
						st.CFrame = CFrame.new(head.Position + Vector3.new(math.cos(ang) * 1.1, 1.1 + math.sin(t * 8 + i) * 0.12, math.sin(ang) * 1.1))
					end
					if face and t < 0.9 then pcall(function() face:PivotTo(head.CFrame * CFrame.new(0, -0.3, -0.75) * CFrame.Angles(math.rad(-90), 0, 0)) end)
					elseif face then face:Destroy() face = nil end
					RunService.RenderStepped:Wait()
				end
				holder:Destroy()
				if face then face:Destroy() end
			end)
		end
		if model == player.Character then
			flashNote("DIZZY! your controls are backwards")
			local hum = model:FindFirstChildOfClass("Humanoid")
			local ok, controls = pcall(function() return require(player:WaitForChild("PlayerScripts"):WaitForChild("PlayerModule", 2)):GetControls() end)
			local name = "SOPDizzy"
			pcall(function() RunService:UnbindFromRenderStep(name) end)
			if ok and controls and hum then
				RunService:BindToRenderStep(name, Enum.RenderPriority.Input.Value + 1, function()
					if not model.Parent or not model:GetAttribute("SOPDizzyUntil") then
						RunService:UnbindFromRenderStep(name)
						return
					end
					local v = controls:GetMoveVector()
					if v.Magnitude > 0.05 then hum:Move(-v, true) end
				end)
				task.delay(dur + 0.1, function() pcall(function() RunService:UnbindFromRenderStep(name) end) end)
			end
		end
	elseif kind == "beacon" then -- v123 Teleport Remote
		local model, pos, m = a[1], a[2], a[3]
		if typeof(pos) == "Vector3" then sound("Warp", pos, 0.6) ringFx(pos + Vector3.new(0, 0.3, 0), Color3.fromRGB(70, 236, 255), 1, 6, 0.4) end
		if m then
			for _, q in ipairs(m:GetChildren()) do
				if q:IsA("BasePart") and (q.Name == "BeaconPad_Glow" or q.Name == "BeaconPad_Lamp") then
					local tw = TweenService:Create(q, TweenInfo.new(0.5, Enum.EasingStyle.Sine, Enum.EasingDirection.InOut, -1, true), { Transparency = 0.5 })
					tw:Play()
				end
			end
		end
		if model == player.Character then flashNote("BEACON DOWN! click again to beam someone onto it") end
	elseif kind == "beaconGone" then
		local pos = a[1]
		if typeof(pos) == "Vector3" then burst(pos + Vector3.new(0, 0.5, 0), Color3.fromRGB(70, 236, 255), 10, 6, 0.3) end
	elseif kind == "beamed" then
		local model, from, dest = a[1], a[2], a[3]
		if typeof(from) == "Vector3" and typeof(dest) == "Vector3" then
			local len = (dest - from).Magnitude
			if len > 0.5 then
				local beam = Instance.new("Part")
				beam.Anchored = true beam.CanCollide = false beam.CanQuery = false beam.CanTouch = false beam.CastShadow = false
				beam.Material = Enum.Material.Neon beam.Color = Color3.fromRGB(70, 236, 255)
				beam.Size = Vector3.new(0.4, 0.4, len)
				beam.CFrame = CFrame.lookAt(from, dest) * CFrame.new(0, 0, -len / 2)
				beam.Parent = PFX.folder()
				TweenService:Create(beam, TweenInfo.new(0.4), { Transparency = 1, Size = Vector3.new(0.05, 0.05, len) }):Play()
				Debris:AddItem(beam, 0.45)
			end
		end
		if model == player.Character then flashNote("BEAMED! teleport remote") end
	elseif kind == "grow" then -- v125 Super Mushroom
		local model, dur = a[1], a[2] or 6
		local r = model and model:FindFirstChild("HumanoidRootPart")
		if r then sound("PowerUp", r, 1) burst(r.Position, Color3.fromRGB(255, 80, 80), 20, 14, 0.6) burst(r.Position + Vector3.new(0, 2, 0), Color3.fromRGB(255, 255, 255), 14, 10, 0.4) end
		if model == player.Character then shake(0.8, 0.25) flashNote("SUPER SIZE! you're huge for 6 s") end
	elseif kind == "ungrow" then
		local model = a[1]
		local r = model and model:FindFirstChild("HumanoidRootPart")
		if r then burst(r.Position, Color3.fromRGB(255, 200, 200), 12, 8, 0.4) end
	elseif kind == "whistle" then -- v125 Whistle: red light
		local model, pos, R, warnT, watch = a[1], a[2], a[3] or 30, a[4] or 0.6, a[5] or 1.8
		if typeof(pos) == "Vector3" then
			sound("Squeak", pos, 1.2)
			ringFx(pos + Vector3.new(0, 0.3, 0), Color3.fromRGB(255, 60, 60), 2, R * 2, 0.5)
		end
		local me = player.Character and player.Character:FindFirstChild("HumanoidRootPart")
		if me and model ~= player.Character and typeof(pos) == "Vector3" and (me.Position - pos).Magnitude <= R then
			flashNote("RED LIGHT! DON'T MOVE")
			local gui = Instance.new("ScreenGui")
			gui.Name = "SOPRedLight" gui.IgnoreGuiInset = true gui.ResetOnSpawn = true gui.DisplayOrder = 40
			local f = Instance.new("Frame")
			f.Size = UDim2.fromScale(1, 1) f.BackgroundColor3 = Color3.fromRGB(255, 0, 0) f.BackgroundTransparency = 0.82 f.BorderSizePixel = 0
			f.Parent = gui
			gui.Parent = player:FindFirstChildOfClass("PlayerGui")
			Debris:AddItem(gui, warnT + watch)
		elseif model == player.Character then
			flashNote("RED LIGHT! anyone who moves gets blown away")
		end
	elseif kind == "caught" then
		local model = a[1]
		local r = model and model:FindFirstChild("HumanoidRootPart")
		if r then sound("Pow", r, 1) burst(r.Position + Vector3.new(0, 2, 0), Color3.fromRGB(255, 60, 60), 16, 14, 0.5) end
		if model == player.Character then flashNote("YOU MOVED! caught") end
	elseif kind == "greenLight" then
		local g = player:FindFirstChildOfClass("PlayerGui") and player.PlayerGui:FindFirstChild("SOPRedLight")
		if g then g:Destroy() end
	elseif kind == "lantern" then -- v125 Lantern: a warm flash that rolls out
		local model, pos, R = a[1], a[2], a[3] or 22
		if typeof(pos) == "Vector3" then
			sound("Fire", pos, 0.8) sound("PowerUp", pos, 0.6)
			ringFx(pos + Vector3.new(0, 1, 0), Color3.fromRGB(255, 200, 90), 2, R * 2, 0.45)
			local lp = Instance.new("Part")
			lp.Size = Vector3.new(0.2, 0.2, 0.2) lp.Transparency = 1 lp.Anchored = true lp.CanCollide = false lp.CanQuery = false lp.CanTouch = false
			lp.CFrame = CFrame.new(pos + Vector3.new(0, 3, 0)) lp.Parent = PFX.folder()
			local light = Instance.new("PointLight") light.Color = Color3.fromRGB(255, 190, 90) light.Range = R light.Brightness = 4 light.Parent = lp
			TweenService:Create(light, TweenInfo.new(0.8), { Brightness = 0 }):Play()
			Debris:AddItem(lp, 0.9)
		end
		if model == player.Character then flashNote("LANTERN! their buffs are snuffed, your curses cleared") end
		if model == player.Character then -- your own ink / red light screens go too
			local pg = player:FindFirstChildOfClass("PlayerGui")
			for _, nm in ipairs({ "SOPInk" }) do local g = pg and pg:FindFirstChild(nm) if g then g:Destroy() end end
		end
	elseif kind == "snuffed" then
		local model = a[1]
		local r = model and model:FindFirstChild("HumanoidRootPart")
		if r then burst(r.Position + Vector3.new(0, 1, 0), Color3.fromRGB(120, 110, 100), 14, 8, 0.6, "rbxasset://textures/particles/smoke_main.dds") end
		if model == player.Character then flashNote("SNUFFED! your buffs are gone") end
	elseif kind == "starBurst" then -- [v362] Firework Rocket: bang flash + 5 coloured spark beams along the star's arms
		local itemId, pos, fwd, arms, len = a[1], a[2], a[3], a[4] or 5, a[5] or 8
		if typeof(pos) == "Vector3" then
			if typeof(fwd) ~= "Vector3" or fwd.Magnitude < 0.1 then fwd = Vector3.new(0, 0, -1) end
			sound("Boom", pos, 0.9)
			burst(pos, Color3.fromRGB(255, 240, 200), 30, 30, 0.6)
			ringFx(pos, Color3.fromRGB(255, 214, 90), 1, 5, 0.3)
			local cols = { Color3.fromRGB(255, 70, 70), Color3.fromRGB(255, 200, 60), Color3.fromRGB(90, 220, 120), Color3.fromRGB(80, 170, 255), Color3.fromRGB(220, 110, 255) }
			for i = 0, arms - 1 do
				local dir = CFrame.fromAxisAngle(Vector3.new(0, 1, 0), (i / arms) * math.pi * 2):VectorToWorldSpace(fwd)
				local col = cols[(i % #cols) + 1]
				local p = Instance.new("Part")
				p.Anchored = true p.CanCollide = false p.CanQuery = false p.CanTouch = false p.CastShadow = false
				p.Material = Enum.Material.Neon
				p.Color = col
				p.Size = Vector3.new(0.5, 0.5, 0.6)
				p.CFrame = CFrame.lookAt(pos + dir * 0.3, pos + dir * 2)
				p.Parent = PFX.folder()
				TweenService:Create(p, TweenInfo.new(0.16, Enum.EasingStyle.Quad, Enum.EasingDirection.Out),
					{ Size = Vector3.new(0.5, 0.5, len), CFrame = CFrame.lookAt(pos + dir * (len / 2), pos + dir * len) }):Play()
				task.delay(0.16, function()
					if p.Parent then TweenService:Create(p, TweenInfo.new(0.3), { Transparency = 1, Size = Vector3.new(0.15, 0.15, len) }):Play() end
				end)
				Debris:AddItem(p, 0.6)
				burst(pos + dir * len, col, 10, 12, 0.4)
			end
		end
	elseif kind == "jellyWall" then -- [v363] Jelly Wall: it SPLATS up out of the ground with a wobble
		local pos, m, life = a[1], a[2], a[3] or 6
		if typeof(pos) == "Vector3" then
			sound("Splat", pos, 0.8)
			ringFx(pos - Vector3.new(0, 2.5, 0), Color3.fromRGB(110, 255, 170), 1, 6, 0.35)
			burst(pos, Color3.fromRGB(150, 255, 200), 18, 16, 0.45)
		end
		local box = typeof(m) == "Instance" and m:FindFirstChild("JellyBlock")
		if box then
			local full = box.Size
			box.Size = Vector3.new(full.X, 0.4, full.Z)
			TweenService:Create(box, TweenInfo.new(0.35, Enum.EasingStyle.Elastic, Enum.EasingDirection.Out), { Size = full }):Play()
		end
	elseif kind == "jellyBoing" then -- [v363] someone bounced off the jelly: it jiggles
		local pos, m = a[1], a[2]
		if typeof(pos) == "Vector3" then
			sound("Boing", pos, 0.7)
			burst(pos, Color3.fromRGB(150, 255, 200), 10, 12, 0.3)
		end
		local box = typeof(m) == "Instance" and m:FindFirstChild("JellyBlock")
		if box and not box:GetAttribute("SOPJiggle") then
			box:SetAttribute("SOPJiggle", true)
			local full = box.Size
			local t1 = TweenService:Create(box, TweenInfo.new(0.09, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), { Size = Vector3.new(full.X * 1.06, full.Y * 0.92, full.Z * 1.5) })
			t1:Play()
			task.delay(0.09, function()
				if box.Parent then TweenService:Create(box, TweenInfo.new(0.45, Enum.EasingStyle.Elastic, Enum.EasingDirection.Out), { Size = full }):Play() end
				task.delay(0.45, function() if box.Parent then box:SetAttribute("SOPJiggle", nil) end end)
			end)
		end
	elseif kind == "jellyGone" then -- [v363] the wall melts with a splat
		local pos, m = a[1], a[2]
		if typeof(pos) == "Vector3" then
			sound("Splat", pos, 0.55)
			burst(pos, Color3.fromRGB(110, 255, 170), 14, 10, 0.4)
		end
		if typeof(m) == "Instance" then
			for _, q in ipairs(m:GetChildren()) do
				if q:IsA("BasePart") then TweenService:Create(q, TweenInfo.new(0.28), { Transparency = 1, Size = Vector3.new(q.Size.X, 0.2, q.Size.Z) }):Play() end
			end
		end
	elseif kind == "decoyIn" then -- [v363] Mirror Decoy: the copy shimmers in
		local pos = a[1]
		if typeof(pos) == "Vector3" then
			sound("Warp", pos, 0.5)
			ringFx(pos - Vector3.new(0, 2.6, 0), Color3.fromRGB(170, 230, 255), 0.5, 4, 0.3)
			burst(pos, Color3.fromRGB(220, 245, 255), 14, 10, 0.4)
		end
	elseif kind == "decoyPop" then -- [v363] the copy POPS: glass sparkle + confetti
		local pos, m, r = a[1], a[2], a[3] or 6
		if typeof(pos) == "Vector3" then
			sound("BubblePop", pos, 0.9)
			sound("Boom", pos, 0.45)
			ringFx(pos, Color3.fromRGB(255, 255, 255), 1, r, 0.3)
			burst(pos, Color3.fromRGB(220, 245, 255), 20, 26, 0.5)
			for _, c in ipairs({ Color3.fromRGB(255, 80, 120), Color3.fromRGB(255, 210, 60), Color3.fromRGB(80, 220, 140), Color3.fromRGB(90, 170, 255), Color3.fromRGB(200, 110, 255) }) do
				burst(pos + Vector3.new(0, 1, 0), c, 8, 22, 0.7)
			end
		end
		if typeof(m) == "Instance" then
			for _, q in ipairs(m:GetDescendants()) do
				if q:IsA("BasePart") then q.Transparency = 1 elseif q:IsA("Decal") then q.Transparency = 1 end
			end
		end
	elseif kind == "decoyGone" then -- [v363] time is up: the copy fades out
		local pos, m = a[1], a[2]
		if typeof(pos) == "Vector3" then burst(pos, Color3.fromRGB(220, 245, 255), 10, 8, 0.4) end
		if typeof(m) == "Instance" then
			for _, q in ipairs(m:GetDescendants()) do
				if q:IsA("BasePart") and q.Transparency < 1 then TweenService:Create(q, TweenInfo.new(0.3), { Transparency = 1 }):Play() end
			end
		end
	elseif kind == "ballBounce" then -- [v362] Rubber Ball: BOING ring at each bounce, a new colour per bounce
		local pos, n, last = a[1], a[2] or 1, a[3]
		if typeof(pos) == "Vector3" then
			local cols = { Color3.fromRGB(255, 90, 160), Color3.fromRGB(255, 200, 60), Color3.fromRGB(90, 220, 255), Color3.fromRGB(140, 255, 120) }
			local col = cols[math.clamp(n, 1, #cols)]
			sound("Boing", pos, last and 0.5 or 0.8)
			ringFx(pos, col, 0.5, last and 2 or 3.5, 0.3)
			burst(pos, col, last and 6 or 12, 10, 0.3)
		end
	elseif kind == "sawBounce" then
		local pos = a[1]
		if typeof(pos) == "Vector3" then sound("SwordHit", pos, 0.6) burst(pos, Color3.fromRGB(255, 220, 120), 12, 18, 0.25) end
	elseif kind == "spring" then -- v126 Spring Shoes
		local model, dur, jumps = a[1], a[2] or 10, a[3] or 3
		local r = model and model:FindFirstChild("HumanoidRootPart")
		if r then sound("Boing", r, 0.9) end
		if model == player.Character then springLeft = jumps flashNote("SPRING SHOES! jump again in mid-air (" .. jumps .. ")") end
	elseif kind == "springEnd" then
		if a[1] == player.Character then springLeft = 0 end
	elseif kind == "springHop" then
		local model = a[1]
		local r = model and model:FindFirstChild("HumanoidRootPart")
		if r then sound("Boing", r, 1.1) burst(r.Position - Vector3.new(0, 2.6, 0), Color3.fromRGB(120, 200, 255), 12, 10, 0.4) end
	elseif kind == "soak" then -- v128 Water Balloon: SPLOOSH
		local spot, R = a[1], a[2] or 7
		if typeof(spot) == "Vector3" then
			sound("Splat", spot, 1.2)
			burst(spot + Vector3.new(0, 0.6, 0), Color3.fromRGB(110, 190, 255), 34, 24, 0.5)
			burst(spot + Vector3.new(0, 0.3, 0), Color3.fromRGB(220, 240, 255), 14, 12, 0.35)
			ringFx(spot + Vector3.new(0, 0.25, 0), Color3.fromRGB(120, 200, 255), 1, R * 2, 0.45)
		end
	elseif kind == "wet" then -- v128: dripping blue for a while
		local model, dur = a[1], a[2] or 6
		local r = model and model:FindFirstChild("HumanoidRootPart")
		if r then
			local old = r:FindFirstChild("SOPDrips") if old then old:Destroy() end
			local oldH = model:FindFirstChild("SOPWetTint") if oldH then oldH:Destroy() end
			local pe = Instance.new("ParticleEmitter")
			pe.Name = "SOPDrips"
			pe.Texture = "rbxasset://textures/particles/sparkles_main.dds"
			pe.Color = ColorSequence.new(Color3.fromRGB(120, 200, 255))
			pe.Rate = 16 pe.Lifetime = NumberRange.new(0.4, 0.7) pe.Speed = NumberRange.new(1, 3)
			pe.SpreadAngle = Vector2.new(40, 40) pe.Acceleration = Vector3.new(0, -35, 0)
			pe.Size = NumberSequence.new(0.2) pe.LightEmission = 0.3 pe.EmissionDirection = Enum.NormalId.Bottom
			pe.Parent = r
			Debris:AddItem(pe, dur)
			local hl = Instance.new("Highlight")
			hl.Name = "SOPWetTint" hl.FillColor = Color3.fromRGB(90, 170, 255) hl.FillTransparency = 0.72 hl.OutlineTransparency = 1
			hl.DepthMode = Enum.HighlightDepthMode.Occluded
			hl.Parent = model
			Debris:AddItem(hl, dur)
		end
		if model == player.Character then flashNote("SOAKED! slower, and ice + lightning hit you harder") end
	elseif kind == "dice" then -- v128 Lucky Dice: it tumbles, then the number comes up
		local spot, n, rt = a[1], a[2] or 1, a[3] or 0.7
		if typeof(spot) == "Vector3" then
			sound("Boing", spot, 0.9)
			local assets = RS:FindFirstChild("ItemSystem") and RS.ItemSystem:FindFirstChild("Assets")
			local tpl = assets and assets:FindFirstChild("Dice")
			-- which way up shows each number (Roblox faces: +Y=1, +Z=2, -X=3, +X=4, -Z=5, -Y=6)
			local faces = { CFrame.new(), CFrame.Angles(math.rad(-90), 0, 0), CFrame.Angles(0, 0, math.rad(-90)), CFrame.Angles(0, 0, math.rad(90)), CFrame.Angles(math.rad(90), 0, 0), CFrame.Angles(math.pi, 0, 0) }
			if tpl then
				local die = tpl:Clone()
				for _, q in ipairs(die:GetDescendants()) do if q:IsA("BasePart") then q.Anchored = true q.CanCollide = false q.CanQuery = false q.CanTouch = false end end
				pcall(function() die:ScaleTo(2.2) end)
				local base = spot + Vector3.new(0, 1.0, 0)
				die:PivotTo(CFrame.new(base))
				die.Parent = workspace
				task.spawn(function()
					local t0 = os.clock()
					local spin = Vector3.new(math.random() * 20 - 10, math.random() * 20 - 10, math.random() * 20 - 10)
					while die.Parent and os.clock() - t0 < rt * 0.8 do
						local t = os.clock() - t0
						local hop = math.abs(math.sin(t * 9)) * 1.2 * (1 - t / rt)
						die:PivotTo(CFrame.new(base + Vector3.new(0, hop, 0)) * CFrame.Angles(spin.X * t, spin.Y * t, spin.Z * t))
						task.wait()
					end
					if die.Parent then die:PivotTo(CFrame.new(base) * CFrame.Angles(0, math.random() * math.pi * 2, 0) * (faces[n] or CFrame.new())) end
				end)
				Debris:AddItem(die, rt + 1.6)
			end
			task.delay(rt * 0.8, function()
				local holder = Instance.new("Part")
				holder.Anchored = true holder.CanCollide = false holder.CanQuery = false holder.CanTouch = false holder.Transparency = 1
				holder.Size = Vector3.new(0.2, 0.2, 0.2) holder.CFrame = CFrame.new(spot + Vector3.new(0, 3.6, 0)) holder.Parent = workspace
				local bb = Instance.new("BillboardGui")
				bb.Size = UDim2.fromOffset(120, 120) bb.AlwaysOnTop = true bb.MaxDistance = 150 bb.Parent = holder
				local tl = Instance.new("TextLabel")
				tl.Size = UDim2.fromScale(1, 1) tl.BackgroundTransparency = 1 tl.Font = Enum.Font.FredokaOne tl.TextScaled = true
				tl.Text = tostring(n) .. (n == 6 and "!" or "")
				tl.TextColor3 = n == 1 and Color3.fromRGB(200, 200, 205) or n == 6 and Color3.fromRGB(255, 215, 60) or Color3.fromRGB(255, 255, 255)
				tl.TextStrokeTransparency = 0 tl.TextStrokeColor3 = Color3.fromRGB(40, 20, 50)
				tl.Parent = bb
				Debris:AddItem(holder, 1.4)
				if n == 6 then burst(spot + Vector3.new(0, 2, 0), Color3.fromRGB(255, 215, 60), 30, 26, 0.5) end
			end)
		end
	elseif kind == "diceDud" then
		local spot = a[1]
		if typeof(spot) == "Vector3" then sound("Squeak", spot, 0.8) burst(spot + Vector3.new(0, 1, 0), Color3.fromRGB(170, 170, 175), 10, 5, 0.5, "rbxasset://textures/particles/smoke_main.dds") end
	elseif kind == "fireworkRide" then -- v128 Firework: riding it up into the sky
		local model, dur = a[1], a[2] or 1
		local r = model and model:FindFirstChild("HumanoidRootPart")
		if r then
			sound("Rocket", r, 1)
			local assets = RS:FindFirstChild("ItemSystem") and RS.ItemSystem:FindFirstChild("Assets")
			local tpl = assets and assets:FindFirstChild("FireworkRocket")
			if tpl then
				local m = tpl:Clone()
				m.Name = "SOPFireworkRide"
				for _, q in ipairs(m:GetDescendants()) do if q:IsA("BasePart") then q.Anchored = false q.CanCollide = false q.CanQuery = false q.CanTouch = false q.Massless = true end end
				pcall(function() m:ScaleTo(2.4) end)
				m:PivotTo(r.CFrame * CFrame.new(0, -4.6, 0))
				for _, q in ipairs(m:GetDescendants()) do if q:IsA("BasePart") then local w = Instance.new("WeldConstraint") w.Part0 = q w.Part1 = r w.Parent = q end end
				m.Parent = model
				Debris:AddItem(m, dur)
			end
			local at = Instance.new("Attachment") at.Name = "SOPFireworkFlame" at.Position = Vector3.new(0, -4.8, 0) at.Parent = r
			local fe = Instance.new("ParticleEmitter")
			fe.Texture = "rbxasset://textures/particles/sparkles_main.dds"
			fe.Color = ColorSequence.new(Color3.fromRGB(255, 220, 90), Color3.fromRGB(255, 90, 40))
			fe.Rate = 90 fe.Lifetime = NumberRange.new(0.25, 0.45) fe.Speed = NumberRange.new(12, 18)
			fe.EmissionDirection = Enum.NormalId.Bottom fe.SpreadAngle = Vector2.new(14, 14) fe.LightEmission = 1
			fe.Size = NumberSequence.new(0.5, 0) fe.Parent = at
			Debris:AddItem(at, dur)
		end
		if model == player.Character then flashNote("WHEEE! you're riding a firework") end
	elseif kind == "fireworkBurst" then
		local pos = a[1]
		if typeof(pos) == "Vector3" then
			sound("Boom", pos, 1.1)
			for _, c in ipairs({ Color3.fromRGB(255, 70, 90), Color3.fromRGB(255, 210, 60), Color3.fromRGB(90, 230, 120), Color3.fromRGB(90, 160, 255), Color3.fromRGB(255, 120, 230) }) do
				burst(pos, c, 14, 34, 0.55)
			end
			ringFx(pos, Color3.fromRGB(255, 230, 140), 1, 18, 0.4)
		end
	elseif kind == "timeStop" then -- v128 Clock Bomb: TIME STOPS
		local pos, R, dur = a[2], a[3] or 13, a[4] or 2.5
		if typeof(pos) == "Vector3" then
			sound("Warp", pos, 1.2)
			ringFx(pos + Vector3.new(0, 0.3, 0), Color3.fromRGB(210, 220, 255), 1, R * 2, 0.5)
			local sph = Instance.new("Part")
			sph.Shape = Enum.PartType.Ball sph.Size = Vector3.new(R * 2, R * 2, R * 2)
			sph.Material = Enum.Material.ForceField sph.Color = Color3.fromRGB(170, 190, 255) sph.Transparency = 0.2
			sph.Anchored = true sph.CanCollide = false sph.CanQuery = false sph.CanTouch = false sph.CastShadow = false
			sph.CFrame = CFrame.new(pos) sph.Parent = workspace
			pcall(function() TweenService:Create(sph, TweenInfo.new(dur), { Transparency = 1 }):Play() end)
			Debris:AddItem(sph, dur + 0.2)
		end
	elseif kind == "timeFrozen" then
		local model, dur = a[1], a[2] or 2.5
		if model then
			local hl = Instance.new("Highlight")
			hl.Name = "SOPTimeTint" hl.FillColor = Color3.fromRGB(150, 150, 170) hl.FillTransparency = 0.35 hl.OutlineColor = Color3.fromRGB(220, 225, 255)
			hl.DepthMode = Enum.HighlightDepthMode.Occluded hl.Parent = model
			Debris:AddItem(hl, dur)
		end
		if model == player.Character then flashNote("TIME STOPPED!") itemLockUntil = os.clock() + dur itemLockWhy = "Time stopped!" end
	elseif kind == "timeResume" then
		local model = a[1]
		local hl = model and model:FindFirstChild("SOPTimeTint")
		if hl then hl:Destroy() end
		if model == player.Character and itemLockWhy == "Time stopped!" then itemLockUntil = 0 end
	elseif kind == "grab" then -- v128 Plunger: SHLORP, hoisted up
		local char, model, dur = a[1], a[2], a[3] or 0.7
		local r = model and model:FindFirstChild("HumanoidRootPart")
		if r then
			sound("Squeak", r, 1) burst(r.Position + Vector3.new(0, 1, 0), Color3.fromRGB(220, 60, 60), 10, 8, 0.4)
			-- polish: the plunger's handle stretches from your hand up to the cup stuck on their back
			local hand = char and (char:FindFirstChild("RightHand") or char:FindFirstChild("Right Arm"))
			if hand then
				local a0 = Instance.new("Attachment") a0.Name = "SOPGrabA" a0.Position = Vector3.new(0, -hand.Size.Y / 2, 0) a0.Parent = hand
				local a1 = Instance.new("Attachment") a1.Name = "SOPGrabB" a1.Position = Vector3.new(0, -0.4, 0.6) a1.Parent = r
				local b = Instance.new("Beam")
				b.Attachment0 = a0 b.Attachment1 = a1 b.Width0 = 0.22 b.Width1 = 0.22 b.FaceCamera = true b.Segments = 1
				b.Color = ColorSequence.new(Color3.fromRGB(170, 115, 60)) b.LightInfluence = 1 b.Parent = a0
				local cup = Instance.new("Part")
				cup.Name = "SOPGrabCup" cup.Shape = Enum.PartType.Cylinder cup.Size = Vector3.new(0.5, 1.3, 1.3)
				cup.Color = Color3.fromRGB(220, 40, 40) cup.Material = Enum.Material.SmoothPlastic
				cup.CanCollide = false cup.CanQuery = false cup.CanTouch = false cup.Massless = true cup.CastShadow = false
				cup.CFrame = r.CFrame * CFrame.new(0, -0.4, 0.75) * CFrame.Angles(0, math.rad(90), 0)
				local w = Instance.new("WeldConstraint") w.Part0 = cup w.Part1 = r w.Parent = cup
				cup.Parent = model
				Debris:AddItem(a0, dur) Debris:AddItem(a1, dur) Debris:AddItem(cup, dur)
			end
		end
		if model == player.Character then flashNote("PLUNGED! you're getting thrown") itemLockUntil = os.clock() + dur itemLockWhy = "Grabbed!" end
	elseif kind == "grabThrow" then
		local char, model = a[1], a[2]
		local r = model and model:FindFirstChild("HumanoidRootPart")
		if r then sound("Whoosh", r, 1.1) end
	elseif kind == "combo" then -- v129 Squeaky Hammer: x2, x3 HOME RUN
		local model, n, max = a[1], a[2] or 1, a[3] or 3
		local hd = model and (model:FindFirstChild("Head") or model:FindFirstChild("HumanoidRootPart"))
		if hd then
			local snd = sound("Squeak", hd, 1)
			if snd then snd.PlaybackSpeed = 0.9 + 0.25 * n end
			if n > 1 then
				local bb = Instance.new("BillboardGui")
				bb.Size = UDim2.fromOffset(160, 50) bb.StudsOffsetWorldSpace = Vector3.new(0, 2.6, 0) bb.AlwaysOnTop = true bb.MaxDistance = 120
				local tl = Instance.new("TextLabel")
				tl.Size = UDim2.fromScale(1, 1) tl.BackgroundTransparency = 1 tl.Font = Enum.Font.FredokaOne tl.TextScaled = true
				tl.Text = n >= max and "HOME RUN!" or ("x" .. n)
				tl.TextColor3 = n >= max and Color3.fromRGB(255, 220, 60) or Color3.fromRGB(255, 120, 120)
				tl.TextStrokeTransparency = 0 tl.Parent = bb
				if V197.hitWords then bb.Parent = hd end -- v329: no floating hit word
				Debris:AddItem(bb, 0.9)
				if n >= max then burst(hd.Position, Color3.fromRGB(255, 220, 60), 18, 20, 0.4) end
			end
		end
	elseif kind == "harpooned" then -- v129 Harpoon Gun: skewered
		local model, dur = a[1], a[2] or 1.6
		local r = model and model:FindFirstChild("HumanoidRootPart")
		if r then
			sound("ArrowHit", r, 1.1)
			local assets = RS:FindFirstChild("ItemSystem") and RS.ItemSystem:FindFirstChild("Assets")
			local tpl = assets and assets:FindFirstChild("Harpoon")
			if tpl then
				local h = tpl:Clone()
				h.Name = "SOPHarpoonStuck"
				for _, q in ipairs(h:GetDescendants()) do if q:IsA("BasePart") then q.Anchored = false q.CanCollide = false q.CanQuery = false q.CanTouch = false q.Massless = true end end
				pcall(function() h:ScaleTo(1.6) end)
				h:PivotTo(r.CFrame * CFrame.new(0.3, 0.6, 0.2) * CFrame.Angles(0, math.rad(200), math.rad(10)))
				for _, q in ipairs(h:GetDescendants()) do if q:IsA("BasePart") then local w = Instance.new("WeldConstraint") w.Part0 = q w.Part1 = r w.Parent = q end end
				h.Parent = model
				Debris:AddItem(h, dur)
			end
		end
		if model == player.Character then flashNote("HARPOONED!") end
	elseif kind == "pinned" then
		local model, dur = a[1], a[2] or 1.2
		local r = model and model:FindFirstChild("HumanoidRootPart")
		if r then burst(r.Position, Color3.fromRGB(220, 225, 235), 12, 10, 0.4) sound("Chain", r, 0.9) end
		if model == player.Character then flashNote("PINNED! can't move") end
	elseif kind == "crystalWall" then -- v129 Crystal Shard: the wall bursts up out of the ground
		local spot, m, dur = a[1], a[2], a[3] or 6
		if typeof(spot) == "Vector3" then
			sound("Pow", spot, 1.1)
			burst(spot + Vector3.new(0, 1, 0), Color3.fromRGB(180, 110, 255), 26, 22, 0.5)
			burst(spot + Vector3.new(0, 0.4, 0), Color3.fromRGB(150, 130, 120), 12, 10, 0.6, "rbxasset://textures/particles/smoke_main.dds")
		end
		if m then
			task.spawn(function()
				local parts = {}
				for _, q in ipairs(m:GetDescendants()) do if q:IsA("BasePart") and q.Transparency < 1 then parts[q] = q.CFrame end end
				local t0 = os.clock()
				while os.clock() - t0 < 0.18 do
					local k = (os.clock() - t0) / 0.18
					for q, cf0 in pairs(parts) do if q.Parent then q.CFrame = cf0 - Vector3.new(0, (1 - k) * 4.5, 0) end end
					task.wait()
				end
				for q, cf0 in pairs(parts) do if q.Parent then q.CFrame = cf0 end end
			end)
		end
	elseif kind == "crystalGone" then
		local spot = a[1]
		if typeof(spot) == "Vector3" then sound("SnowHit", spot, 1.2) burst(spot + Vector3.new(0, 2.5, 0), Color3.fromRGB(190, 130, 255), 30, 16, 0.45) end
	elseif kind == "spicy" then -- v131 Chili Pepper: on fire
		local model, dur = a[1], a[2] or 5
		local r = model and model:FindFirstChild("HumanoidRootPart")
		if r then
			sound("Fire", r, 1.1)
			local old = r:FindFirstChild("SOPSpicyFire") if old then old:Destroy() end
			local f = Instance.new("Fire")
			f.Name = "SOPSpicyFire" f.Size = 7 f.Heat = 12 f.Color = Color3.fromRGB(255, 120, 30) f.SecondaryColor = Color3.fromRGB(255, 40, 20)
			f.Parent = r
			Debris:AddItem(f, dur)
			local l = Instance.new("PointLight") l.Name = "SOPSpicyLight" l.Color = Color3.fromRGB(255, 120, 40) l.Range = 12 l.Brightness = 2 l.Parent = r
			Debris:AddItem(l, dur)
		end
		if model == player.Character then flashNote("ON FIRE! anyone close gets burned") end
	elseif kind == "spicyEnd" then
		local model = a[1]
		local r = model and model:FindFirstChild("HumanoidRootPart")
		if r then
			for _, n in ipairs({ "SOPSpicyFire", "SOPSpicyLight" }) do local o = r:FindFirstChild(n) if o then o:Destroy() end end
			burst(r.Position, Color3.fromRGB(120, 110, 100), 10, 6, 0.6, "rbxasset://textures/particles/smoke_main.dds")
		end
	elseif kind == "burn" then
		local model, pos = a[1], a[2]
		if typeof(pos) == "Vector3" then sound("Fire", pos, 0.8) burst(pos, Color3.fromRGB(255, 130, 40), 14, 14, 0.45) end
		if model == player.Character then flashNote("OUCH! burned") end
	elseif kind == "scoop" then -- v131 Ice Cream: the scoop tower on their head
		local model, n, dur = a[1], a[2] or 0, a[3] or 8
		local hd = model and model:FindFirstChild("Head")
		if hd then
			local old = model:FindFirstChild("SOPScoopStack") if old then old:Destroy() end
			if n > 0 and n < 3 then
				local st = Instance.new("Model") st.Name = "SOPScoopStack"
				local cols = { Color3.fromRGB(255, 170, 200), Color3.fromRGB(170, 240, 200) }
				for i = 1, n do
					local b = Instance.new("Part")
					b.Shape = Enum.PartType.Ball b.Size = Vector3.new(1.3, 1.3, 1.3) b.Color = cols[i] b.Material = Enum.Material.SmoothPlastic
					b.CanCollide = false b.CanQuery = false b.CanTouch = false b.Massless = true
					b.CFrame = hd.CFrame * CFrame.new(0, hd.Size.Y / 2 + 0.45 + (i - 1) * 0.95, 0)
					local w = Instance.new("WeldConstraint") w.Part0 = b w.Part1 = hd w.Parent = b
					b.Parent = st
				end
				st.Parent = model
				Debris:AddItem(st, dur)
				sound("Splat", hd, 0.9 + n * 0.15)
			elseif n >= 3 then
				sound("Splat", hd, 0.7) burst(hd.Position + Vector3.new(0, 1, 0), Color3.fromRGB(255, 190, 215), 24, 16, 0.5)
			end
		end
		if model == player.Character then
			if n == 1 then flashNote("a scoop on your head: slower") elseif n == 2 then flashNote("2 scoops: slower and no jumping!") elseif n >= 3 then flashNote("TOO MUCH ICE CREAM! you fell over") end
		end
	elseif kind == "bong" then -- v131 Gong
		local pos, R, model = a[1], a[2] or 15, a[3]
		if typeof(pos) == "Vector3" then
			sound("Drum", pos, 1.2)
			ringFx(pos + Vector3.new(0, 2.5, 0), Color3.fromRGB(255, 210, 90), 1, R * 2, 0.6)
			ringFx(pos + Vector3.new(0, 0.3, 0), Color3.fromRGB(255, 230, 150), 1, R * 2, 0.8)
			local disc = model and model:FindFirstChild("Gong_Disc", true)
			if disc then
				local cf0 = disc.CFrame
				task.spawn(function()
					for i = 1, 8 do
						if not disc.Parent then break end
						disc.CFrame = cf0 * CFrame.Angles(math.rad(math.sin(i * 1.6) * 7 * (1 - i / 9)), 0, 0)
						task.wait(0.04)
					end
					if disc.Parent then disc.CFrame = cf0 end
				end)
			end
		end
	elseif kind == "silenced" then
		local model, dur = a[1], a[2] or 2
		local hd = model and model:FindFirstChild("Head")
		if hd then
			local bb = Instance.new("BillboardGui")
			bb.Size = UDim2.fromOffset(70, 70) bb.StudsOffsetWorldSpace = Vector3.new(0, 2.4, 0) bb.AlwaysOnTop = true bb.MaxDistance = 100
			local tl = Instance.new("TextLabel")
			tl.Size = UDim2.fromScale(1, 1) tl.BackgroundTransparency = 1 tl.Font = Enum.Font.FredokaOne tl.TextScaled = true
			tl.Text = "..." tl.TextColor3 = Color3.fromRGB(255, 220, 120) tl.TextStrokeTransparency = 0 tl.Parent = bb
			bb.Parent = hd
			Debris:AddItem(bb, dur)
		end
		if model == player.Character then flashNote("SILENCED! no items for a moment") itemLockUntil = os.clock() + dur itemLockWhy = "Silenced!" end
	elseif kind == "sunbeam" then -- v131 Magnifying Glass: a hot beam from the lens to them
		local char, model, dur = a[1], a[2], a[3] or 1.3
		local r = model and model:FindFirstChild("HumanoidRootPart")
		local tool = char and char:FindFirstChildOfClass("Tool")
		local lens = tool and tool:FindFirstChild("MagnifyingGlass_Lens", true)
		local from = lens or (char and char:FindFirstChild("Head"))
		if r and from then
			local a0 = Instance.new("Attachment") a0.Name = "SOPSunA" a0.Parent = from
			local a1 = Instance.new("Attachment") a1.Name = "SOPSunB" a1.Parent = r
			local b = Instance.new("Beam")
			b.Name = "SOPSunBeam" b.Attachment0 = a0 b.Attachment1 = a1 b.FaceCamera = true b.Segments = 1
			b.Width0 = 0.5 b.Width1 = 0.12 b.LightEmission = 1 b.LightInfluence = 0
			b.Color = ColorSequence.new(Color3.fromRGB(255, 250, 210), Color3.fromRGB(255, 200, 80))
			b.Transparency = NumberSequence.new(0.35)
			b.Parent = a0
			local smoke = Instance.new("Smoke") smoke.Name = "SOPSunSmoke" smoke.Size = 1.2 smoke.RiseVelocity = 4 smoke.Opacity = 0.25 smoke.Parent = r
			Debris:AddItem(a0, dur + 0.05) Debris:AddItem(a1, dur + 0.05) Debris:AddItem(smoke, dur + 0.3)
			sound("Zap", r, 0.6)
		end
		if model == player.Character then flashNote("SUNBEAM! break line of sight!") end
	elseif kind == "sunbeamOff" then
		local char, model = a[1], a[2]
		for _, inst in ipairs({ model and model:FindFirstChild("HumanoidRootPart") }) do
			for _, n in ipairs({ "SOPSunB", "SOPSunSmoke" }) do local o = inst:FindFirstChild(n) if o then o:Destroy() end end
		end
		if char then for _, d in ipairs(char:GetDescendants()) do if d.Name == "SOPSunA" then d:Destroy() end end end
	elseif kind == "sunPop" then
		local model, pos = a[1], a[2]
		if typeof(pos) == "Vector3" then sound("Pow", pos, 1.1) burst(pos, Color3.fromRGB(255, 240, 160), 26, 24, 0.5) burst(pos, Color3.fromRGB(110, 100, 90), 10, 8, 0.7, "rbxasset://textures/particles/smoke_main.dds") end
	elseif kind == "shell" then -- v131 Spiked Shell: off it goes
		local char, m = a[1], a[2]
		local r = char and char:FindFirstChild("HumanoidRootPart")
		if r then sound("Whoosh", r, 1) end
		local main = m and (m.PrimaryPart or m:FindFirstChildWhichIsA("BasePart"))
		if main then
			local at = Instance.new("Attachment") at.Parent = main
			local pe = Instance.new("ParticleEmitter")
			pe.Texture = "rbxasset://textures/particles/sparkles_main.dds" pe.Color = ColorSequence.new(Color3.fromRGB(255, 220, 120))
			pe.Rate = 40 pe.Lifetime = NumberRange.new(0.2, 0.4) pe.Speed = NumberRange.new(4, 8) pe.SpreadAngle = Vector2.new(180, 20)
			pe.LightEmission = 1 pe.Size = NumberSequence.new(0.25, 0) pe.Parent = at
		end
	elseif kind == "shroom" then -- v141 Bounce Shroom: BOING
		local pos, model, m = a[1], a[2], a[3]
		if typeof(pos) == "Vector3" then sound("Boing", pos, 1.2) burst(pos + Vector3.new(0, 2.5, 0), Color3.fromRGB(255, 200, 200), 14, 10, 0.4) end
		if m and m.Parent then
			local cf0 = m:GetPivot()
			task.spawn(function()
				for i = 1, 8 do
					if not m.Parent then break end
					local k = math.sin(i / 8 * math.pi)
					m:PivotTo(cf0 * CFrame.new(0, -k * 0.35, 0))
					task.wait(0.025)
				end
				if m.Parent then m:PivotTo(cf0) end
			end)
		end
		if model == player.Character then flashNote("BOING! incoming...") end
	elseif kind == "stomp" then
		local pos, model = a[1], a[2]
		if typeof(pos) == "Vector3" then sound("Pow", pos, 1.1) ringFx(pos - Vector3.new(0, 2.4, 0), Color3.fromRGB(255, 220, 200), 1, 10, 0.35) end
		if model == player.Character then flashNote("STOMPED!") shake(0.7, 0.2) end
	elseif kind == "boba" then -- v139 Bubble Tea: sugar rush
		local char, dur = a[1], a[2] or 8
		local r = char and char:FindFirstChild("HumanoidRootPart")
		if r then sound("Drink", r, 1) burst(r.Position + Vector3.new(0, 1.5, 0), Color3.fromRGB(200, 160, 120), 14, 6, 0.4) end
		if char == player.Character then flashNote("SUGAR RUSH! auto boba for 8 s") end
	elseif kind == "spray" then -- v139 Spray Can: a red pepper mist cone
		local char, pos, look, R = a[1], a[2], a[3], a[4] or 13
		if typeof(pos) == "Vector3" and typeof(look) == "Vector3" then
			sound("Whoosh", pos, 1.3)
			for i = 1, 5 do
				burst(pos + Vector3.new(0, 1.2, 0) + look * (i * R / 5.5), Color3.fromRGB(255, 120 - i * 10, 90), 8, 3 + i, 0.6 + i * 0.12, "rbxasset://textures/particles/smoke_main.dds")
			end
		end
	elseif kind == "sprayed" then
		local model = a[1]
		if model == player.Character then flashNote("PEPPER SPRAY! ah... ah...") end
	elseif kind == "sneeze" then
		local model, k = a[1], a[2] or 1
		local hd = model and model:FindFirstChild("Head")
		if hd then
			sound("Pow", hd, 0.6)
			burst(hd.Position + hd.CFrame.LookVector * 0.8, Color3.fromRGB(230, 240, 255), 10, 10, 0.3)
			local bb = Instance.new("BillboardGui")
			bb.Size = UDim2.fromOffset(110, 46) bb.StudsOffsetWorldSpace = Vector3.new(0, 2.6, 0) bb.AlwaysOnTop = true bb.MaxDistance = 120
			local tl = Instance.new("TextLabel")
			tl.Size = UDim2.fromScale(1, 1) tl.BackgroundTransparency = 1 tl.Font = Enum.Font.FredokaOne tl.TextScaled = true
			tl.Text = "ACHOO!" tl.TextColor3 = Color3.fromRGB(255, 255, 255) tl.TextStrokeTransparency = 0 tl.Parent = bb
			if V197.hitWords then bb.Parent = hd end -- v329: no floating hit word
			Debris:AddItem(bb, 0.5)
		end
		if model == player.Character then shake(0.5, 0.12) end
	elseif kind == "wave" then -- v139 Trumpet: a ring of sound rolling out
		local char, center, R, T = a[1], a[2], a[3] or 30, a[4] or 1.5
		if typeof(center) == "Vector3" then
			sound("Drum", center, 1.3)
			local ring = Instance.new("Part")
			ring.Anchored = true ring.CanCollide = false ring.CanQuery = false ring.CanTouch = false ring.CastShadow = false
			ring.Shape = Enum.PartType.Cylinder ring.Material = Enum.Material.Neon ring.Color = Color3.fromRGB(255, 220, 90) ring.Transparency = 0.35
			ring.Size = Vector3.new(0.3, 1, 1)
			ring.CFrame = CFrame.new(center - Vector3.new(0, 2.2, 0)) * CFrame.Angles(0, 0, math.rad(90))
			ring.Parent = PFX.folder()
			TweenService:Create(ring, TweenInfo.new(T, Enum.EasingStyle.Linear), { Size = Vector3.new(0.3, R * 2, R * 2), Transparency = 0.85 }):Play()
			Debris:AddItem(ring, T + 0.05)
			ringFx(center - Vector3.new(0, 1.2, 0), Color3.fromRGB(255, 235, 140), 1, R * 2, T)
		end
	elseif kind == "waveDodge" then
		local model = a[1]
		if model == player.Character then flashNote("jumped the wave!") end
	elseif kind == "mineSet" then -- v139 Bomb Bag: a land mine, blinking
		local spot, m = a[1], a[2]
		local spark = m and m:FindFirstChild("BombBag_Spark")
		if spark then
			task.spawn(function()
				while spark.Parent do
					spark.Transparency = (spark.Transparency < 0.5) and 0.8 or 0
					task.wait(0.4)
				end
			end)
		end
	elseif kind == "mineBoom" then
		local pos = a[1]
		if typeof(pos) == "Vector3" then burst(pos + Vector3.new(0, 1, 0), Color3.fromRGB(255, 150, 60), 24, 20, 0.5) end
	elseif kind == "flip" then -- v139 Pinball Flipper: FLICK
		local pos, model, m = a[1], a[2], a[3]
		if typeof(pos) == "Vector3" then sound("Pow", pos, 1.3) burst(pos + Vector3.new(0, 1, 0), Color3.fromRGB(255, 240, 120), 12, 14, 0.25) end
		local paddle = m and m:FindFirstChild("PinballFlipper_Paddle")
		if m and m.Parent then
			local parts = {}
			for _, n in ipairs({ "PinballFlipper_Paddle", "PinballFlipper_Rubber" }) do local q = m:FindFirstChild(n) if q then parts[q] = q.CFrame end end
			local pivot = m:GetPivot()
			task.spawn(function()
				for i = 1, 8 do
					local ang = math.rad(70) * math.sin(math.min(1, i / 4) * math.pi / 2) * (i <= 4 and 1 or (8 - i) / 4)
					for q, cf0 in pairs(parts) do if q.Parent then q.CFrame = pivot * CFrame.Angles(0, ang, 0) * pivot:ToObjectSpace(cf0) end end
					task.wait(0.025)
				end
				for q, cf0 in pairs(parts) do if q.Parent then q.CFrame = cf0 end end
			end)
		end
		if model == player.Character then flashNote("FLIPPED!") end
	elseif kind == "bellRing" then -- v142 Karma Bell: DING, a golden ring; a ghost bell over the target
		local char, pos, foe, karma = a[1], a[2], a[3], a[4]
		if typeof(pos) == "Vector3" then
			sound("Pan", pos, 1.2)
			ringFx(pos, Color3.fromRGB(255, 215, 90), 1, 16, 0.5)
			burst(pos + Vector3.new(0, 2, 0), Color3.fromRGB(255, 230, 120), 14, 10, 0.3)
		end
		local fr = foe and foe:FindFirstChild("HumanoidRootPart")
		if fr then
			local assets = ItemSystem and ItemSystem:FindFirstChild("Assets")
			local tpl = assets and assets:FindFirstChild("Bell")
			local bell = tpl and tpl:Clone()
			if bell and bell:IsA("Model") then
				for _, q in ipairs(bell:GetDescendants()) do
					if q:IsA("BasePart") then
						q.Anchored = true q.CanCollide = false q.CanQuery = false q.CanTouch = false q.CastShadow = false
						q.Transparency = math.max(q.Transparency, 0.35)
						if karma then q.Material = Enum.Material.Neon end
					end
				end
				pcall(function() bell:ScaleTo(4.5) end)
				local h, off = 3.5, Vector3.zero
				pcall(function() local bc, sz = bell:GetBoundingBox() h = sz.Y off = bell:GetPivot().Position - bc.Position end)
				-- the bell's mouth comes down over them (its bottom ends up at their hips)
				local land = fr.Position + Vector3.new(0, -1.4 + h / 2, 0) + off
				local top = land + Vector3.new(0, 14, 0)
				bell:PivotTo(CFrame.new(top))
				bell.Parent = PFX.folder()
				task.spawn(function()
					local t0 = os.clock()
					while bell.Parent and os.clock() - t0 < 0.4 do
						local k = (os.clock() - t0) / 0.4
						bell:PivotTo(CFrame.new(top:Lerp(land, k * k)))
						RunService.Heartbeat:Wait()
					end
					if bell.Parent then
						bell:PivotTo(CFrame.new(land))
						for i = 1, 8 do
							if not bell.Parent then break end
							bell:PivotTo(CFrame.new(land) * CFrame.Angles(0, 0, math.sin(i * 1.4) * 0.25 * (1 - i / 8)))
							task.wait(0.04)
						end
					end
				end)
				Debris:AddItem(bell, 0.85)
			end
			local hd = foe:FindFirstChild("Head")
			if hd and karma then
				local bb = Instance.new("BillboardGui")
				bb.Size = UDim2.fromOffset(120, 46) bb.StudsOffsetWorldSpace = Vector3.new(0, 3.2, 0) bb.AlwaysOnTop = true bb.MaxDistance = 160
				local tl = Instance.new("TextLabel")
				tl.Size = UDim2.fromScale(1, 1) tl.BackgroundTransparency = 1 tl.Font = Enum.Font.FredokaOne tl.TextScaled = true
				tl.Text = "KARMA!" tl.TextColor3 = Color3.fromRGB(255, 210, 80) tl.TextStrokeTransparency = 0 tl.Parent = bb
				if V197.hitWords then bb.Parent = hd end -- v329: no floating hit word
				Debris:AddItem(bb, 1.2)
			end
		end
		if char == player.Character then flashNote(karma and "DING! KARMA!" or (foe and "DING!" or "ding... nobody to ring for")) end
		if foe == player.Character then flashNote(karma and "KARMA! the bell tolls for you" or "the bell tolls for you!") end
	elseif kind == "karmaHit" then
		local model, pos = a[1], a[2]
		if typeof(pos) == "Vector3" then
			sound("Pan", pos, 1.4)
			ringFx(pos - Vector3.new(0, 2.4, 0), Color3.fromRGB(255, 210, 90), 1, 12, 0.35)
			burst(pos, Color3.fromRGB(255, 220, 110), 20, 18, 0.35)
		end
		if model == player.Character then shake(0.8, 0.25) end
	elseif kind == "cheeseLink" then -- v142 Pizza Slice: a gooey cheese string between two people
		local m1, m2, dur = a[1], a[2], a[3] or 0.8
		local r1 = m1 and m1:FindFirstChild("HumanoidRootPart")
		local r2 = m2 and m2:FindFirstChild("HumanoidRootPart")
		if r1 and r2 then
			sound("Splat", r1, 1)
			local a0 = Instance.new("Attachment") a0.Parent = r1
			local a1 = Instance.new("Attachment") a1.Parent = r2
			local bm = Instance.new("Beam")
			bm.Attachment0 = a0 bm.Attachment1 = a1
			bm.Width0 = 0.6 bm.Width1 = 0.6 bm.CurveSize0 = -2 bm.CurveSize1 = 2 bm.Segments = 14
			bm.Color = ColorSequence.new(Color3.fromRGB(255, 215, 90)) bm.LightEmission = 0.2 bm.FaceCamera = true
			bm.Transparency = NumberSequence.new(0.05)
			bm.Parent = r1
			Debris:AddItem(bm, dur + 0.15) Debris:AddItem(a0, dur + 0.15) Debris:AddItem(a1, dur + 0.15)
			burst(r1.Position, Color3.fromRGB(255, 200, 80), 10, 8, 0.35)
			burst(r2.Position, Color3.fromRGB(255, 200, 80), 10, 8, 0.35)
		end
		if m1 == player.Character or m2 == player.Character then flashNote("CHEESE PULL!") end
	elseif kind == "cheeseBonk" then
		local mid, m1, m2 = a[1], a[2], a[3]
		if typeof(mid) == "Vector3" then
			sound("Pow", mid, 1.3)
			burst(mid + Vector3.new(0, 1, 0), Color3.fromRGB(255, 220, 110), 22, 18, 0.4)
			ringFx(mid, Color3.fromRGB(255, 230, 140), 1, 9, 0.3)
		end
		if m1 == player.Character or m2 == player.Character then flashNote("BONK!") shake(0.7, 0.2) end
	elseif kind == "cheeseSplat" then
		local model, pos = a[1], a[2]
		if typeof(pos) == "Vector3" then burst(pos, Color3.fromRGB(255, 200, 80), 14, 10, 0.4) end
	elseif kind == "hose" then -- v142 Water Gun: a blue water stream out of the gun for the whole squirt
		local char, dur, R = a[1], a[2] or 3, a[3] or 28
		local r = char and char:FindFirstChild("HumanoidRootPart")
		if r then
			sound("Splat", r, 0.8)
			local jet = Instance.new("Part")
			jet.Anchored = true jet.CanCollide = false jet.CanQuery = false jet.CanTouch = false jet.CastShadow = false
			jet.Material = Enum.Material.Glass jet.Color = Color3.fromRGB(90, 170, 255) jet.Transparency = 0.35
			jet.Shape = Enum.PartType.Cylinder
			jet.Parent = PFX.folder()
			local core = jet:Clone() core.Material = Enum.Material.Neon core.Color = Color3.fromRGB(200, 235, 255) core.Transparency = 0.5 core.Parent = PFX.folder()
			local rp = RaycastParams.new() rp.FilterType = Enum.RaycastFilterType.Exclude rp.FilterDescendantsInstances = { char, PFX.folder() }
			task.spawn(function()
				local t0 = os.clock()
				local lastSplash = 0
				while os.clock() - t0 < dur and r.Parent and jet.Parent do
					local lk = r.CFrame.LookVector
					local dir = Vector3.new(lk.X, 0, lk.Z)
					dir = dir.Magnitude > 0.1 and dir.Unit or Vector3.new(0, 0, -1)
					local from = r.Position + Vector3.new(0, 0.9, 0) + dir * 1.8 + Vector3.new(-dir.Z, 0, dir.X) * 0.5
					local hit = Workspace:Raycast(from, dir * R + Vector3.new(0, -1.2, 0), rp)
					local to = hit and hit.Position or (from + dir * R + Vector3.new(0, -1.2, 0))
					local len = (to - from).Magnitude
					local wob = 1 + math.sin(os.clock() * 30) * 0.12
					local cf = CFrame.lookAt((from + to) / 2, to) * CFrame.Angles(0, math.rad(90), 0)
					jet.Size = Vector3.new(len, 0.55 * wob, 0.55 * wob) jet.CFrame = cf
					core.Size = Vector3.new(len, 0.25, 0.25) core.CFrame = cf
					if os.clock() - lastSplash > 0.12 then
						lastSplash = os.clock()
						burst(to, Color3.fromRGB(150, 210, 255), 5, 9, 0.25)
					end
					RunService.Heartbeat:Wait()
				end
				jet:Destroy() core:Destroy()
			end)
		end
		if char == player.Character then flashNote("SQUIRT! keep it on them") end
	elseif kind == "sweep" then -- v142 Feather Duster: a big pink swish of feathers
		local char, pos, look, side = a[1], a[2], a[3], a[4] or 1
		if typeof(pos) == "Vector3" and typeof(look) == "Vector3" then
			sound("Flap", pos, 1.2)
			local right = Vector3.new(-look.Z, 0, look.X)
			for i = -3, 3 do
				local ang = i / 3
				local p2 = pos + Vector3.new(0, 0.6, 0) + look * (4 * math.cos(ang)) + right * (4.5 * math.sin(ang))
				burst(p2, Color3.fromRGB(255, 150 + i * 12, 210), 4, 5 + math.abs(i), 0.35)
			end
		end
	elseif kind == "mimicSet" then -- v142 Treasure Chest: lid slightly open, breathing, gold sparkles
		local m = a[1]
		if m and m.Parent then
			local s = 2.2 pcall(function() s = m:GetScale() end)
			local lids = {}
			for _, n in ipairs({ "TreasureChest_Lid", "TreasureChest_LidTrim" }) do local q = m:FindFirstChild(n) if q then lids[q] = q.CFrame end end
			local hinge = m:GetPivot() * CFrame.new(0, 0.27 * s, 0.40 * s)
			m:SetAttribute("SOPLidOpen", 1)
			task.spawn(function()
				local t0 = os.clock()
				while m.Parent do
					local open = m:GetAttribute("SOPLidOpen") or 1
					local ang = open > 0 and math.rad(18 + math.sin((os.clock() - t0) * 3) * 8) or 0
					for q, cf0 in pairs(lids) do if q.Parent then q.CFrame = hinge * CFrame.Angles(ang, 0, 0) * hinge:ToObjectSpace(cf0) end end
					if open > 0 and math.random() < 0.12 then
						burst(m:GetPivot().Position + Vector3.new(0, 1.2, 0), Color3.fromRGB(255, 220, 80), 2, 3, 0.25)
					end
					task.wait(0.05)
				end
			end)
		end
	elseif kind == "chomp" then
		local pos, model, m, hold = a[1], a[2], a[3], a[4] or 1.4
		if typeof(pos) == "Vector3" then sound("TrapSnap", pos, 1.3) burst(pos + Vector3.new(0, 1.5, 0), Color3.fromRGB(255, 210, 80), 18, 14, 0.35) end
		if m and m.Parent then
			m:SetAttribute("SOPLidOpen", 0)
			local cf0 = m:GetPivot()
			task.spawn(function()
				local t0 = os.clock()
				while m.Parent and os.clock() - t0 < hold do
					m:PivotTo(cf0 * CFrame.Angles(0, math.sin((os.clock() - t0) * 40) * 0.08, math.sin((os.clock() - t0) * 33) * 0.06))
					task.wait(0.03)
				end
				if m.Parent then m:PivotTo(cf0) end
			end)
		end
		if model == player.Character then flashNote("CHOMP! it's a MIMIC!") shake(0.6, 0.3) end
	elseif kind == "spit" then
		local pos, model, m = a[1], a[2], a[3]
		if m and m.Parent then m:SetAttribute("SOPLidOpen", 1) end
		if typeof(pos) == "Vector3" then sound("Pow", pos, 1.2) burst(pos + Vector3.new(0, 2, 0), Color3.fromRGB(255, 220, 90), 24, 20, 0.35) end
		if model == player.Character then flashNote("PTOO!") end
	elseif kind == "frostOn" then -- v143 Snowman: an icy ring on the ground + drifting snow for its life
		local m, pos, R, life = a[1], a[2], a[3] or 12, a[4] or 10
		if typeof(pos) == "Vector3" then
			local disc = Instance.new("Part")
			disc.Anchored = true disc.CanCollide = false disc.CanQuery = false disc.CanTouch = false disc.CastShadow = false
			disc.Shape = Enum.PartType.Cylinder disc.Material = Enum.Material.Ice disc.Color = Color3.fromRGB(190, 230, 255) disc.Transparency = 0.55
			disc.Size = Vector3.new(0.12, 1, 1)
			disc.CFrame = CFrame.new(pos + Vector3.new(0, 0.08, 0)) * CFrame.Angles(0, 0, math.rad(90))
			disc.Parent = PFX.folder()
			TweenService:Create(disc, TweenInfo.new(0.5), { Size = Vector3.new(0.12, R * 2, R * 2) }):Play()
			local att = Instance.new("Attachment") att.Position = Vector3.new(0, 0, 0) att.Parent = disc
			local pe = Instance.new("ParticleEmitter")
			pe.Texture = "rbxasset://textures/particles/sparkles_main.dds" pe.Color = ColorSequence.new(Color3.fromRGB(235, 248, 255))
			pe.Size = NumberSequence.new(0.35, 0.1) pe.Lifetime = NumberRange.new(1.2, 2) pe.Rate = 40
			pe.Speed = NumberRange.new(1, 3) pe.SpreadAngle = Vector2.new(180, 180) pe.Shape = Enum.ParticleEmitterShape.Cylinder
			pe.ShapeStyle = Enum.ParticleEmitterShapeStyle.Volume pe.Parent = disc
			task.delay(life - 0.5, function() if disc.Parent then pe.Enabled = false TweenService:Create(disc, TweenInfo.new(0.5), { Transparency = 1 }):Play() end end)
			Debris:AddItem(disc, life + 0.2)
			sound("Wind", pos, 0.7)
		end
	elseif kind == "frosty" then
		local model = a[1]
		local hd = model and model:FindFirstChild("Head")
		if hd then burst(hd.Position, Color3.fromRGB(200, 235, 255), 8, 4, 0.3) end
		-- v509: the Frost Axe's out-hit chill fires "frosty" too (a[2] == "axe"); it showed the Snowman's line
		if model == player.Character then flashNote(a[2] == "axe" and "CHILLED! slower for a moment" or "brrr... get away from the snowman!") end
	elseif kind == "frostFreeze" then
		local model, pos = a[1], a[2]
		if typeof(pos) == "Vector3" then burst(pos, Color3.fromRGB(200, 240, 255), 22, 12, 0.45) ringFx(pos - Vector3.new(0, 2.4, 0), Color3.fromRGB(190, 230, 255), 1, 8, 0.35) end
		if model == player.Character then flashNote("FROZEN SOLID!") end
	elseif kind == "frisbeeBack" then -- v143 Frisbee: zips back to the thrower
		local pos, shooter = a[1], a[2]
		local sr = shooter and shooter:FindFirstChild("HumanoidRootPart")
		local tpl = ItemSystem:FindFirstChild("Assets") and ItemSystem.Assets:FindFirstChild("Frisbee")
		if typeof(pos) == "Vector3" and sr and tpl then
			local d = tpl:Clone()
			for _, q in ipairs(d:GetDescendants()) do if q:IsA("BasePart") then q.Anchored = true q.CanCollide = false q.CanQuery = false q.CanTouch = false end end
			if d:IsA("BasePart") then d.Anchored = true d.CanCollide = false end
			pcall(function() d:ScaleTo(1.6) end)
````
