-- READ-ONLY EXPORT of Survive On Pillars (SOP Test) live v564, 2026-10-30.
-- Instance: StarterPlayer.StarterPlayerScripts.SOPActionHUD (LocalScript). Editing this file changes nothing in the game.
-- Owner names, user ids and redeem codes are redacted; everything else is the real source.

-- v335 (Tab worker 3fff780a, Oct 19 2026; real Roblox app s07: a stray default "Label" text flashed by the ability button on the first
-- Super Jump): every TextLabel here now starts with Text = "" (Roblox's default text is "Label"). Look only.
-- SOPActionHUD (StarterPlayer.StarterPlayerScripts LocalScript) - Tab, lane C, Oct 14 2026.
-- v235 (Tab, lane A): layout avoids the BackpackUI hotbar (full 6-slot width) via SOPActionHUDCore.layout(..., avoid).
-- The BedWars-mobile style action buttons for touch screens, replacing ControlSystem's orange "ITEM" button and the
-- KitAbilityUI square on phones/tablets:
--   ITEM      big white disc left of the jump button; its 2D icon follows what you hold (sword / aim / shield / throw /
--             place / drink / ... from ItemDefs `action`, then name, then kind). Press/hold/release goes to the item system
--             exactly like the old button did (_G.SOPItemInput for new items, tool:Activate() for old tools).
--   BLESSING  above the jump button, rarity-coloured ring, radial cooldown wipe + seconds, soft "ready" ping.
--   SPRINT    small toggle further left; white runner when off, mint disc + speed lines when on, stamina arc around it,
--             shakes when the bar is empty. Calls _G.SOPSprint.toggle() (night/modules/Sprint).
-- Placed around Roblox's own jump button (DeviceProfile.jumpRect) inside the device safe area; re-laid out on rotate,
-- resize and when Roblox rebuilds its touch controls. Hidden unless the device has touch.
-- v257 (the owner 9:06 PM Oct 14): padlock is one image (closed on / open off); shift lock runs before the camera, re-adds
-- its offset if something resets it, works on any touch screen; the arc keeps 26 px (tablet) / 20 px (phone) between
-- every button INCLUDING the rarity ring, stamina arc and the "2" badge (SOPActionHUDCore.layout).
-- v254 (the owner 5:21 PM Oct 14): + SHIFT LOCK toggle (phones/tablets without a keyboard; jump-button look, padlock closes and
-- the ring brightens when on): while on, the character faces where the camera looks and the camera sits over the right
-- shoulder (Humanoid.CameraOffset +1.75 X), like Roblox's own shift lock. It pauses itself while flying, sitting,
-- spectating, frozen or dead, and is restored on the old character when you respawn (re-applied to the new one).
-- The four buttons now form one compact arc round the jump button with the same gap between every neighbour
-- (SOPActionHUDCore.arc), clear of the hotbar, the NEXT ITEM pill and the water meter. Hovering the ITEM button with a
-- mouse shows the item's name card (_G.SOPItemCard); the card no longer pops up on pickup.
local Players = game:GetService("Players")
local RS = game:GetService("ReplicatedStorage")
local UIS = game:GetService("UserInputService")
local TweenService = game:GetService("TweenService")
local RunService = game:GetService("RunService")

local player = Players.LocalPlayer
if not player then return end
local pg = player:WaitForChild("PlayerGui", 10)
if not pg then return end

local Core = require(RS:WaitForChild("SOPActionHUDCore"))
local Icons = require(RS:WaitForChild("SOPIcons"))
local C = Core.Config
local DP = nil
pcall(function() DP = require(RS:WaitForChild("DeviceProfile", 10)) end)
local ItemDefs = nil
pcall(function()
	local is = RS:FindFirstChild("ItemSystem")
	local m = is and is:FindFirstChild("ItemDefs")
	if m then ItemDefs = require(m) end
end)
local KitAbilities = {}
pcall(function() KitAbilities = require(RS:WaitForChild("KitAbilities", 10)) or {} end)
local rarityOf, rarityColor = {}, {}
pcall(function()
	local BC = require(RS:WaitForChild("BlessingCatalog", 5))
	for _, b in ipairs(BC.Blessings or BC.List or BC) do
		if type(b) == "table" and b.name then rarityOf[b.name] = b.rarity end
	end
	rarityColor = BC.RarityColors or {}
end)

-- one instance only (the script lives in PlayerScripts and runs once, but be safe on hot reloads)
for _, old in ipairs(pg:GetChildren()) do
	if old.Name == "SOPActionHUD" and old:IsA("ScreenGui") then old:Destroy() end
end
local screen = Instance.new("ScreenGui")
screen.Name = "SOPActionHUD"
screen.ResetOnSpawn = false
screen.IgnoreGuiInset = true -- same space as Roblox's TouchGui, so jumpRect lines up
screen.DisplayOrder = 221 -- above ControlSystem (220)
screen.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
screen.Enabled = UIS.TouchEnabled
screen.Parent = pg

-- ===== building blocks (Shop family: white disc, INK stroke 4, hard INK drop, FredokaOne) =====
local function circle(parent, name, color, z)
	local f = Instance.new("Frame")
	f.Name = name
	f.BackgroundColor3 = color
	f.BorderSizePixel = 0
	f.ZIndex = z or 1
	local c = Instance.new("UICorner") c.CornerRadius = UDim.new(0.5, 0) c.Parent = f
	f.Parent = parent
	return f, c
end

-- two-half radial wipe (cooldown / stamina arc); returns a setter f(0..1)
local function radial(parent, name, color, transparency, z)
	local holder = Instance.new("Frame")
	holder.Name = name
	holder.BackgroundTransparency = 1
	holder.AnchorPoint = Vector2.new(0.5, 0.5)
	holder.Position = UDim2.fromScale(0.5, 0.5)
	holder.Size = UDim2.fromScale(1, 1)
	holder.ZIndex = z
	holder.Parent = parent
	local seq = {}
	for _, kp in ipairs(Core.RADIAL_TRANSPARENCY) do table.insert(seq, NumberSequenceKeypoint.new(kp[1], kp[2])) end
	local halves = {}
	for i, side in ipairs({ "R", "L" }) do
		local clip = Instance.new("Frame")
		clip.Name = "Half" .. side
		clip.BackgroundTransparency = 1
		clip.ClipsDescendants = true
		clip.Size = UDim2.fromScale(0.5, 1)
		clip.Position = UDim2.fromScale(side == "R" and 0.5 or 0, 0)
		clip.ZIndex = z
		clip.Parent = holder
		local disc = circle(clip, "Disc", color, z)
		disc.BackgroundTransparency = transparency
		disc.Size = UDim2.fromScale(2, 1)
		disc.Position = UDim2.fromScale(side == "R" and -1 or 0, 0)
		local g = Instance.new("UIGradient")
		g.Transparency = NumberSequence.new(seq)
		g.Parent = disc
		halves[i] = { clip = clip, grad = g }
	end
	local last = -1
	local function set(f)
		f = math.clamp(f or 0, 0, 1)
		if math.abs(f - last) < 0.002 then return end
		last = f
		local rr, lr, rOn, lOn = Core.radial(f)
		halves[1].grad.Rotation = rr
		halves[2].grad.Rotation = lr
		halves[1].clip.Visible = rOn
		halves[2].clip.Visible = lOn
		holder.Visible = f > 0
	end
	set(0)
	return set, holder
end

-- v253 (the owner: "same transparency as the Jump button"): Roblox default jump-button look. A see-through dark disc,
-- a thin white ring, no ink drop. State colours (pressed yellow, sprint mint) stay, just see-through.
local JUMP_BASE = Color3.fromRGB(0, 0, 0)
local JUMP_DIM = Color3.fromRGB(60, 62, 74)
local function discT(col)
	if col == JUMP_BASE then return 0.5 end
	if col == JUMP_DIM then return 0.62 end
	return 0.38
end
local function makeButton(name)
	local b = Instance.new("TextButton")
	b.Name = name
	b.Text = ""
	b.AutoButtonColor = false
	b.BackgroundTransparency = 1
	b.AnchorPoint = Vector2.new(0.5, 0.5)
	b.Size = UDim2.fromOffset(70, 70)
	b.Visible = false
	b.ZIndex = 2
	b.Parent = screen
	local scale = Instance.new("UIScale") scale.Parent = b
	local drop = circle(b, "Drop", C.INK, 2)
	drop.BackgroundTransparency = 1 -- v253: no hard drop (jump-button look)
	drop.Visible = false
	drop.Size = UDim2.fromScale(1, 1)
	drop.Position = UDim2.fromOffset(0, C.Drop)
	local disc = circle(b, "Disc", JUMP_BASE, 4)
	disc.Size = UDim2.fromScale(1, 1)
	disc.BackgroundTransparency = discT(JUMP_BASE)
	local st = Instance.new("UIStroke") st.Thickness = 2 st.Color = Color3.new(1, 1, 1) st.Transparency = 0.3 st.Parent = disc
	local glyph = Instance.new("ImageLabel")
	glyph.Name = "Glyph"
	glyph.BackgroundTransparency = 1
	glyph.AnchorPoint = Vector2.new(0.5, 0.5)
	glyph.Position = UDim2.fromScale(0.5, 0.5)
	glyph.Size = UDim2.fromScale(C.GlyphScale, C.GlyphScale)
	glyph.ScaleType = Enum.ScaleType.Fit
	glyph.ZIndex = 6
	glyph.Parent = disc
	-- text fallback while an icon id is still 0 (never an emoji, never a default Roblox icon)
	local fb = Instance.new("TextLabel")
	fb.Name = "Fallback"
	fb.BackgroundTransparency = 1
	fb.AnchorPoint = Vector2.new(0.5, 0.5)
	fb.Position = UDim2.fromScale(0.5, 0.5)
	fb.Size = UDim2.fromScale(0.82, 0.4)
	fb.Font = Enum.Font.FredokaOne
	fb.TextScaled = true
	fb.TextColor3 = Color3.new(1, 1, 1)
	fb.Text = "" -- v335
	fb.ZIndex = 6
	fb.Parent = disc
	local o = { btn = b, scale = scale, disc = disc, stroke = st, glyph = glyph, fallback = fb, icon = nil, base = JUMP_BASE }
	function o.setIcon(nameIcon)
		if o.icon == nameIcon then return end
		o.icon = nameIcon
		local img = Icons.get(nameIcon)
		glyph.Image = img
		glyph.Visible = img ~= ""
		fb.Text = Core.label(nameIcon)
		fb.Visible = img == ""
	end
	function o.setBase(col)
		o.base = col
		if not o.pressed then disc.BackgroundColor3 = col disc.BackgroundTransparency = discT(col) end
	end
	function o.press(down)
		o.pressed = down
		disc.BackgroundColor3 = down and C.PRESS or o.base
		disc.BackgroundTransparency = discT(disc.BackgroundColor3)
		TweenService:Create(scale, TweenInfo.new(down and 0.06 or 0.1, down and Enum.EasingStyle.Quad or Enum.EasingStyle.Back, Enum.EasingDirection.Out), { Scale = down and 0.9 or 1 }):Play()
	end
	b.InputBegan:Connect(function(input)
		if input.UserInputType == Enum.UserInputType.Touch or input.UserInputType == Enum.UserInputType.MouseButton1 then o.press(true) end
	end)
	b.InputEnded:Connect(function(input)
		if input.UserInputType == Enum.UserInputType.Touch or input.UserInputType == Enum.UserInputType.MouseButton1 then o.press(false) end
	end)
	b.MouseLeave:Connect(function() if o.pressed then o.press(false) end end)
	return o
end

local function badge(parent, color)
	local f = Instance.new("TextLabel")
	f.Name = "Badge"
	f.AnchorPoint = Vector2.new(0.5, 0.5)
	-- v257: pulled in so it no longer reaches into the gap next to BLESSING (Core.Config.Badge; counted in every gap)
	local B = C.Badge or { x = 0.86, y = 0.14, size = 0.36 }
	f.Position = UDim2.fromScale(B.x, B.y)
	f.Size = UDim2.fromScale(B.size, B.size)
	f.BackgroundColor3 = color
	f.Font = Enum.Font.FredokaOne
	f.TextScaled = true
	f.TextColor3 = C.INK
	f.Text = "" -- v335
	f.ZIndex = 9
	f.Visible = false
	local c = Instance.new("UICorner") c.CornerRadius = UDim.new(0.5, 0) c.Parent = f
	local s = Instance.new("UIStroke") s.Thickness = 2.5 s.Color = C.INK s.ApplyStrokeMode = Enum.ApplyStrokeMode.Border s.Parent = f
	f.Parent = parent
	return f
end

-- ===== the three buttons =====
local item = makeButton("ItemButton")
local usesBadge = badge(item.btn, C.DISC) -- v286 ammo lab: white box + ink like the ammo bar (was gold); red on the last use
local function paintUses(n)
	local last = type(n) == "number" and n <= 1
	usesBadge.TextColor3 = last and Color3.fromRGB(242, 66, 60) or C.INK
	local s = usesBadge:FindFirstChildOfClass("UIStroke")
	if s then s.Color = last and Color3.fromRGB(242, 66, 60) or C.INK end
end

local bless = makeButton("BlessingButton")
bless.setIcon("act_blessing")
local ring = Instance.new("UIStroke") -- rarity ring just outside the ink stroke
ring.Name = "RarityRing"
ring.Thickness = 2.5
ring.Color = Color3.fromRGB(185, 192, 208)
local ringHolder = circle(bless.btn, "RingHolder", C.DISC, 3)
ringHolder.BackgroundTransparency = 1
ringHolder.AnchorPoint = Vector2.new(0.5, 0.5)
ringHolder.Position = UDim2.fromScale(0.5, 0.5)
ringHolder.Size = UDim2.new(1, 7, 1, 7)
ring.Parent = ringHolder
local setCooldown = radial(bless.disc, "Cooldown", Color3.new(0, 0, 0), 0.35, 7)
local cdText = Instance.new("TextLabel")
cdText.Name = "CooldownText"
cdText.BackgroundTransparency = 1
cdText.AnchorPoint = Vector2.new(0.5, 0.5)
cdText.Position = UDim2.fromScale(0.5, 0.5)
cdText.Size = UDim2.fromScale(0.6, 0.45)
cdText.Font = Enum.Font.FredokaOne
cdText.TextScaled = true
cdText.TextColor3 = Color3.new(1, 1, 1)
cdText.Text = ""
cdText.ZIndex = 8
local cdStroke = Instance.new("UIStroke") cdStroke.Thickness = 2.5 cdStroke.Color = C.INK cdStroke.Parent = cdText
cdText.Parent = bless.disc
local ping = circle(bless.btn, "ReadyPing", C.DISC, 1)
ping.BackgroundTransparency = 1
ping.AnchorPoint = Vector2.new(0.5, 0.5)
ping.Position = UDim2.fromScale(0.5, 0.5)
ping.Size = UDim2.fromScale(1, 1)
local pingStroke = Instance.new("UIStroke") pingStroke.Thickness = 3 pingStroke.Color = C.DISC pingStroke.Transparency = 1 pingStroke.Parent = ping
local toast = Instance.new("TextLabel")
toast.Name = "FailToast"
toast.AnchorPoint = Vector2.new(0.5, 1)
toast.Position = UDim2.new(0.5, 0, 0, -10)
toast.Size = UDim2.fromOffset(170, 26)
toast.BackgroundColor3 = C.INK
toast.BackgroundTransparency = 0.25
toast.Font = Enum.Font.FredokaOne
toast.TextColor3 = Color3.new(1, 1, 1)
toast.TextSize = 15
toast.Text = "" -- v335
toast.Visible = false
toast.ZIndex = 10
do local c = Instance.new("UICorner") c.CornerRadius = UDim.new(0, 14) c.Parent = toast
	local s = Instance.new("UIStroke") s.Thickness = 3 s.Color = C.INK s.ApplyStrokeMode = Enum.ApplyStrokeMode.Border s.Parent = toast end
toast.Parent = bless.btn

local sprint = makeButton("SprintButton")
sprint.setIcon("act_sprint_off")
local arcHolder = Instance.new("Frame") -- stamina arc: a radial disc 8 px larger than the button, behind it
arcHolder.Name = "StaminaArc"
arcHolder.BackgroundTransparency = 1
arcHolder.AnchorPoint = Vector2.new(0.5, 0.5)
arcHolder.Position = UDim2.fromScale(0.5, 0.5)
arcHolder.Size = UDim2.new(1, 10, 1, 10)
arcHolder.ZIndex = 1
arcHolder.Parent = sprint.btn
local setArc, arcDisc = radial(arcHolder, "Arc", C.SPRINT_ON, 0.15, 1)

-- v254: SHIFT LOCK toggle (mobile only). Same jump-button disc.
-- v257 (the owner 9:06 PM Oct 14, his iPad screenshot: the padlock was in two pieces): v254 drew the padlock from Frames and,
-- when OFF, moved the shackle ring 12% right and 16% up while its outline was a fixed-pixel stroke on a scaled frame, so at
-- iPad size the shackle floated detached above the body. Now the padlock is ONE image per state (white, black outline,
-- centred, shackle attached): CLOSED when on, OPEN when off. A clean Frame-built padlock (same shape) stands in only if
-- the image hasn't loaded after 5 s.
local LOCK_IMG = { on = "rbxassetid://79371348434073", off = "rbxassetid://92909842768347" } -- night/icons/act_shiftlock_on|off.png
local lock = makeButton("ShiftLockButton")
lock.glyph.Visible = false
lock.fallback.Visible = false
local lockImg = Instance.new("ImageLabel")
lockImg.Name = "PadlockImage"
lockImg.BackgroundTransparency = 1
lockImg.AnchorPoint = Vector2.new(0.5, 0.5)
lockImg.Position = UDim2.fromScale(0.5, 0.5)
lockImg.Size = UDim2.fromScale(C.GlyphScale + 0.04, C.GlyphScale + 0.04)
lockImg.ScaleType = Enum.ScaleType.Fit
lockImg.Image = LOCK_IMG.off
lockImg.ZIndex = 6
lockImg.Parent = lock.disc
-- fallback: a square box so nothing stretches; body + an upside-down U shackle (3 bars) whose legs go INTO the body
local lockIcon = Instance.new("Frame")
lockIcon.Name = "Padlock"
lockIcon.BackgroundTransparency = 1
lockIcon.AnchorPoint = Vector2.new(0.5, 0.5)
lockIcon.Position = UDim2.fromScale(0.5, 0.5)
lockIcon.Size = UDim2.fromScale(0.5, 0.5)
lockIcon.ZIndex = 6
lockIcon.Visible = false
lockIcon.Parent = lock.disc
do local ar = Instance.new("UIAspectRatioConstraint") ar.AspectRatio = 1 ar.Parent = lockIcon end
local function bar(name, x, y, w, h, z, parent)
	local f = Instance.new("Frame")
	f.Name = name
	f.BackgroundColor3 = Color3.new(1, 1, 1)
	f.BorderSizePixel = 0
	f.Position = UDim2.fromScale(x, y)
	f.Size = UDim2.fromScale(w, h)
	f.ZIndex = z
	f.Parent = parent or lockIcon
	return f
end
local lockBody = bar("Body", 0.1, 0.46, 0.8, 0.54, 8)
do local c = Instance.new("UICorner") c.CornerRadius = UDim.new(0.18, 0) c.Parent = lockBody end
local keyhole = bar("Keyhole", 0.43, 0.3, 0.14, 0.4, 9, lockBody)
keyhole.BackgroundColor3 = Color3.new(0, 0, 0)
keyhole.BackgroundTransparency = 0.35
do local c = Instance.new("UICorner") c.CornerRadius = UDim.new(0.5, 0) c.Parent = keyhole end
local shackle = Instance.new("Frame") -- the U, moved as one piece
shackle.Name = "Shackle"
shackle.BackgroundTransparency = 1
shackle.Size = UDim2.fromScale(1, 1)
shackle.ZIndex = 7
shackle.Parent = lockIcon
local shTop = bar("Top", 0.24, 0.0, 0.52, 0.13, 7, shackle)
do local c = Instance.new("UICorner") c.CornerRadius = UDim.new(0.5, 0) c.Parent = shTop end
local shL = bar("Left", 0.24, 0.05, 0.13, 0.6, 7, shackle) -- (long enough to stay inside the body when open)
local shR = bar("Right", 0.63, 0.05, 0.13, 0.5, 7, shackle)
local function lockLoaded()
	local ok, v = pcall(function() return lockImg.IsLoaded end)
	return (not ok) or v ~= false -- (no IsLoaded property = trust the image)
end
task.delay(5, function()
	if not lockLoaded() then lockImg.Visible = false lockIcon.Visible = true end
end)
local function drawLock(on)
	-- CLOSED padlock + bright ring when on; OPEN padlock (shackle up, right leg out of the body) + the usual ring when off
	lockImg.Image = on and LOCK_IMG.on or LOCK_IMG.off
	shackle.Position = on and UDim2.fromScale(0, 0) or UDim2.fromScale(0, -0.12)
	shR.Size = on and UDim2.fromScale(0.13, 0.5) or UDim2.fromScale(0.13, 0.3)
	lock.stroke.Transparency = on and 0 or 0.3
	lock.stroke.Thickness = on and 3 or 2
	lock.btn:SetAttribute("On", on == true)
end
drawLock(false)

-- meter items (Shield...): a thin arc around the ITEM button that follows the tool's MeterValue (MeterItem module)
local meterHolder = Instance.new("Frame")
meterHolder.Name = "MeterArc"
meterHolder.BackgroundTransparency = 1
meterHolder.AnchorPoint = Vector2.new(0.5, 0.5)
meterHolder.Position = UDim2.fromScale(0.5, 0.5)
meterHolder.Size = UDim2.new(1, 10, 1, 10)
meterHolder.ZIndex = 1
meterHolder.Visible = false
meterHolder.Parent = item.btn
local setMeterArc, meterDisc = radial(meterHolder, "Arc", Color3.fromRGB(59, 163, 255), 0.15, 1)
local function refreshMeterArc(tool)
	local v = tool and tool:GetAttribute("MeterValue")
	meterHolder.Visible = type(v) == "number"
	if type(v) ~= "number" then return end
	setMeterArc(math.clamp(v / 100, 0, 1))
	local st = tool:GetAttribute("MeterState")
	local col = (st == "broken" or v < 20) and Color3.fromRGB(242, 66, 60) or Color3.fromRGB(59, 163, 255)
	for _, half in ipairs(meterDisc:GetChildren()) do
		local d = half:FindFirstChild("Disc")
		if d then d.BackgroundColor3 = col end
	end
end

-- v253: a button never sits on top of the OPEN Quests drawer (iPad: Sprint covered the quest cards). Any button whose
-- box overlaps the open drawer steps aside (hidden) until the drawer closes; positions and sizes are unchanged.
local GuiService = game:GetService("GuiService")
local hookQuests -- v253, defined below
local function absRect(o, gui)
	local p, s = o.AbsolutePosition, o.AbsoluteSize
	if gui and not gui.IgnoreGuiInset then
		local okI, inset = pcall(function() return GuiService:GetGuiInset() end)
		if okI and inset then p = p + inset end
	end
	return p, s
end
local function underQuestsRaw(btn)
	local qg = pg:FindFirstChild("QuestsGUI")
	if not qg or not qg:IsA("ScreenGui") or not qg.Enabled or qg:GetAttribute("QuestsOpen") ~= true then return false end
	local c = qg:FindFirstChild("Container")
	local o = c and c:FindFirstChild("Outer")
	if not o then return false end
	local qp, qs = absRect(o, qg)
	local bp, bs = absRect(btn, screen)
	if qs.X <= 0 or bs.X <= 0 then return false end
	return bp.X < qp.X + qs.X and bp.X + bs.X > qp.X and bp.Y < qp.Y + qs.Y and bp.Y + bs.Y > qp.Y
end
local function underQuests(btn)
	local ok, r = pcall(underQuestsRaw, btn)
	return ok and r == true
end

-- ===== layout =====
local function localJump()
	local vp = (screen.AbsoluteSize and screen.AbsoluteSize.X > 0) and screen.AbsoluteSize
		or (DP and DP.Viewport) or (workspace.CurrentCamera and workspace.CurrentCamera.ViewportSize) or Vector2.new(1280, 720)
	local jp, js
	if DP and DP.jumpRect then
		jp, js = DP.jumpRect()
		jp = DP.toLocal(screen, jp)
	else
		local small = math.min(vp.X, vp.Y) <= 500
		js = Vector2.new(small and 70 or 120, small and 70 or 120)
		jp = Vector2.new(vp.X - (small and 95 or 170), vp.Y - (small and 90 or 210))
	end
	return vp, jp, js
end

-- v235: the BackpackUI hotbar (bottom centre) is avoided at its FULL 6-slot width, so the buttons never sit on a hotbar
-- slot and never jump around as items come and go (reviewer: SPRINT covered slots 4-6 on phones)
-- v318: the hotbar draws 7 slots since v316 (the Sword + the 6-item cap) with 14 px gaps since v272. The cluster first tries
-- to keep clear of that full 7-slot width (so it never sits where the 7th slot appears and never jumps when the bag fills);
-- only where that cannot fit (the smallest phones with Hotbar Size Big) it keeps the old 6-slot reserve instead of giving up.
local HOTBAR_SLOTS, HOTBAR_SLOT, HOTBAR_PAD = 7, 76, 14
local HOTBAR_SLOTS_FALLBACK, HOTBAR_PAD_FALLBACK = 6, 12
local function hotbarAvoid(fallback)
	local bh = pg:FindFirstChild("BackpackHUD")
	local hb = bh and bh:FindFirstChild("Hotbar")
	if not (hb and hb:IsA("GuiObject")) then return nil end
	local ap, as = hb.AbsolutePosition, hb.AbsoluteSize
	if as.Y <= 4 then return nil end
	local s = as.Y / HOTBAR_SLOT -- the hotbar's own on-screen scale
	local w = math.max(as.X, (HOTBAR_SLOTS * HOTBAR_SLOT + (HOTBAR_SLOTS - 1) * HOTBAR_PAD) * s)
	if fallback then w = (HOTBAR_SLOTS_FALLBACK * HOTBAR_SLOT + (HOTBAR_SLOTS_FALLBACK - 1) * HOTBAR_PAD_FALLBACK) * s end -- v318
	local p = (DP and DP.toLocal) and DP.toLocal(screen, ap) or (ap - screen.AbsolutePosition)
	local cx = p.X + as.X / 2
	local list = { { cx - w / 2, p.Y, cx + w / 2, p.Y + as.Y } }
	-- v254: the NEXT ITEM pill (over the hotbar) and the water / air meters (KitAbilityUI, over the hotbar toggle)
	local function addRect(o)
		if not (o and o:IsA("GuiObject")) then return end
		local op, os_ = o.AbsolutePosition, o.AbsoluteSize
		if os_.X <= 4 or os_.Y <= 4 then return end
		local q = (DP and DP.toLocal) and DP.toLocal(screen, op) or (op - screen.AbsolutePosition)
		table.insert(list, { q.X, q.Y, q.X + os_.X, q.Y + os_.Y })
	end
	addRect(bh:FindFirstChild("NextItemTimer"))
	local ka = pg:FindFirstChild("KitAbilityUI")
	if ka then addRect(ka:FindFirstChild("WaterMeter")) addRect(ka:FindFirstChild("AirMeter")) end
	return list
end

local lastLayout = nil
local function layout()
	local vp, jp, js = localJump()
	local safe = (DP and DP.Safe) or { Left = 0, Top = 0, Right = 0, Bottom = 0 }
	local okA, avoid = pcall(hotbarAvoid)
	-- v266: Settings "Button Size" (Small / Normal / Big); the layout still steps down until everything fits
	local SIZE_K = { Small = 0.86, Normal = 1, Big = 1.14 }
	local L = Core.layout(vp, safe, jp, js, okA and avoid or nil, SIZE_K[player:GetAttribute("ButtonSize") or "Normal"] or 1)
	if okA and avoid and not L.fits then -- v318: no room beside the full 7-slot bar: keep the old 6-slot reserve
		local okB, avoidB = pcall(hotbarAvoid, true)
		if okB and avoidB then
			local L2 = Core.layout(vp, safe, jp, js, avoidB, SIZE_K[player:GetAttribute("ButtonSize") or "Normal"] or 1)
			if L2.fits then L = L2 end
		end
	end
	lastLayout = L
	for name, o in pairs({ item = item, blessing = bless, sprint = sprint, shiftlock = lock }) do
		local r = L[name]
		o.btn.Position = UDim2.fromOffset(math.floor(r.x + 0.5), math.floor(r.y + 0.5))
		o.btn.Size = UDim2.fromOffset(math.floor(r.s + 0.5), math.floor(r.s + 0.5))
	end
	return L
end

-- ===== ITEM =====
local function getTool(includeBackpack)
	local char = player.Character
	local tool = char and char:FindFirstChildOfClass("Tool")
	if not tool and includeBackpack then
		local bp = player:FindFirstChild("Backpack")
		tool = bp and bp:FindFirstChildOfClass("Tool")
	end
	return tool
end
local function heldItem()
	local t = getTool(false)
	return (t and t:GetAttribute("ItemId")) and t or nil
end
local function alive()
	local char = player.Character
	local hum = char and char:FindFirstChildOfClass("Humanoid")
	return hum ~= nil and (hum.Health or 0) > 0
end

local shownTool = nil
local usesConn = nil
local meterConn = nil
local function refreshItem()
	local tool = getTool(true)
	local show = tool ~= nil and alive()
	item.btn.Visible = show and not underQuests(item.btn)
	if not show then shownTool = nil meterHolder.Visible = false return end
	item.setIcon(Core.actionFor(tool, ItemDefs))
	refreshMeterArc(tool)
	local u = Core.usesFor(tool, ItemDefs)
	usesBadge.Visible = u ~= nil
	if u then usesBadge.Text = tostring(u) paintUses(u) end
	if shownTool ~= tool then
		shownTool = tool
		if usesConn then usesConn:Disconnect() end
		if meterConn then meterConn:Disconnect() end
		meterConn = tool:GetAttributeChangedSignal("MeterValue"):Connect(function() if shownTool == tool then refreshMeterArc(tool) end end)
		usesConn = tool:GetAttributeChangedSignal("Uses"):Connect(function()
			if shownTool == tool then
				local n = Core.usesFor(tool, ItemDefs)
				usesBadge.Visible = n ~= nil
				if n then usesBadge.Text = tostring(n) paintUses(n) end
			end
		end)
		-- small pop so a new item is noticed (the owner: "I click it and I don't even know what happens")
		item.scale.Scale = 0.8
		TweenService:Create(item.scale, TweenInfo.new(0.14, Enum.EasingStyle.Back, Enum.EasingDirection.Out), { Scale = 1 }):Play()
	end
end

local itemDebounce = false
local function useItem()
	if itemDebounce then return end
	itemDebounce = true
	task.delay(0.35, function() itemDebounce = false end)
	local char = player.Character
	local tool = getTool(false)
	if not tool then
		tool = getTool(true)
		if tool and char then
			local hum = char:FindFirstChildOfClass("Humanoid")
			if hum then hum:EquipTool(tool) end
		end
	end
	if tool then
		if tool:GetAttribute("ItemId") and _G.SOPItemInput then return end -- press/hold/release path below
		pcall(function() tool:Activate() end)
	end
end
local heldInput = nil
item.btn.InputBegan:Connect(function(input)
	if input.UserInputType ~= Enum.UserInputType.Touch and input.UserInputType ~= Enum.UserInputType.MouseButton1 then return end
	if heldItem() and _G.SOPItemInput then
		heldInput = input
		_G.SOPItemInput(true)
	end
end)
UIS.InputEnded:Connect(function(input)
	if heldInput and input == heldInput then
		heldInput = nil
		if _G.SOPItemInput then _G.SOPItemInput(false) end
	end
end)
item.btn.Activated:Connect(useItem)
-- v254: the item's name card shows only while a MOUSE hovers this button (a touch hold here still aims / blocks, so on
-- touch the card is read by press-and-holding the hotbar slot instead)
local function lastTouch()
	local ok, t = pcall(function() return UIS:GetLastInputType() end)
	return ok and t == Enum.UserInputType.Touch
end
item.btn.MouseEnter:Connect(function()
	if lastTouch() then return end
	local api = _G.SOPItemCard
	if api and api.show then pcall(api.show, getTool(true), "ItemButton") end
end)
item.btn.MouseLeave:Connect(function()
	local api = _G.SOPItemCard
	if api and api.hide then pcall(api.hide, "ItemButton") end
end)

local refreshAll -- defined below
local bound = setmetatable({}, { __mode = "k" })
local function bindContainers()
	for _, c in ipairs({ player.Character, player:FindFirstChild("Backpack") }) do
		if c and not bound[c] then
			bound[c] = true
			c.ChildAdded:Connect(function(ch) if ch:IsA("Tool") then task.defer(refreshItem) end end)
			c.ChildRemoved:Connect(function(ch) if ch:IsA("Tool") then task.defer(refreshItem) end end)
		end
	end
	local char = player.Character
	local hum = char and char:FindFirstChildOfClass("Humanoid")
	if hum and not bound[hum] then
		bound[hum] = true
		hum.Died:Connect(function()
			if heldInput then heldInput = nil if _G.SOPItemInput then _G.SOPItemInput(false) end end
			task.defer(refreshAll)
		end)
	end
end

-- ===== BLESSING =====
local abilityRemote = RS:WaitForChild("UseKitAbility", 10)
local cooldownUntil, cooldownDur = 0, 1
local cooldownLabel = nil -- v407: a word shown instead of the countdown on a full wipe
local currentKit = nil
local function refreshBless()
	local kit = player:GetAttribute("CurrentKit") or "Default"
	currentKit = kit
	local def = KitAbilities[kit]
	bless.btn.Visible = def ~= nil and player:GetAttribute("InRound") == true and alive() and not underQuests(bless.btn)
	local col = rarityColor[rarityOf[kit] or ""]
	ring.Color = typeof(col) == "Color3" and col or Color3.fromRGB(185, 192, 208)
end
local function useBlessing()
	if not currentKit or not KitAbilities[currentKit] then return end
	if os.clock() < cooldownUntil then return end
	local api = _G.SOPKitAbility
	if api and api.use then api.use() -- KitAbilityUI's own path (grapple aim, Judas target...)
	elseif abilityRemote then abilityRemote:FireServer() end
end
bless.btn.Activated:Connect(useBlessing)
local toastSeq = 0
local function showFail(msg)
	toastSeq += 1
	local my = toastSeq
	toast.Text = msg
	toast.Visible = true
	task.delay(1.6, function() if my == toastSeq then toast.Visible = false end end)
end
if abilityRemote then
	abilityRemote.OnClientEvent:Connect(function(kitName, duration, failMsg, label)
		cooldownUntil = os.clock() + (duration or 1)
		cooldownDur = math.max(duration or 1, 0.05)
		cooldownLabel = (type(label) == "string" and label ~= "") and label or nil -- v407 (Chronos): "ACTIVE" while the cast runs
		-- v411 (bug #1, the "9" blip): the first frame of a new cooldown shows its own start (full wipe, starting number),
		-- never what the last cooldown left behind
		if (duration or 0) > 0 then
			setCooldown(1)
			cdText.Text = cooldownLabel or Core.cooldownText(duration)
		end
		if type(failMsg) == "string" and failMsg ~= "" then showFail(failMsg) end
	end)
end

-- ===== SPRINT =====
local SprintCfg = nil
pcall(function() SprintCfg = require(RS:WaitForChild("SOPSprint", 10)).Config end)
local function sprintAPI() return _G.SOPSprint end
local function refreshSprint()
	local api = sprintAPI()
	local allowed = SprintCfg == nil or SprintCfg.AllowInLobby or player:GetAttribute("InRound") == true
	sprint.btn.Visible = api ~= nil and allowed and alive() and not underQuests(sprint.btn)
	if not api then return end
	local on = api.isOn()
	sprint.setIcon(on and "act_sprint_on" or "act_sprint_off")
	sprint.setBase((player:GetAttribute("RoundFrozen") or api.winded()) and JUMP_DIM or (on and C.SPRINT_ON or JUMP_BASE))
	local s = api.stamina()
	setArc(s < 0.999 and s or 0) -- full bar = no arc (clean), draining = arc
	arcDisc.Visible = s < 0.999
	for _, h in ipairs(arcDisc:GetChildren()) do
		local d = h:FindFirstChild("Disc")
		if d then d.BackgroundColor3 = api.winded() and Color3.fromRGB(255, 77, 109) or (s < 0.25 and Color3.fromRGB(255, 176, 32) or C.SPRINT_ON) end
	end
end
local function shake()
	local b = sprint.btn
	local p0 = b.Position
	task.spawn(function()
		for _, dx in ipairs({ -6, 6, -4, 4, -2, 0 }) do
			b.Position = UDim2.new(p0.X.Scale, p0.X.Offset + dx, p0.Y.Scale, p0.Y.Offset)
			task.wait(0.03)
		end
		b.Position = p0
	end)
end
sprint.btn.Activated:Connect(function()
	local api = sprintAPI()
	if api then api.toggle() end
	task.defer(refreshSprint)
end)
local sprintHooked = false
local function hookSprint()
	local api = sprintAPI()
	if sprintHooked or not api then return end
	sprintHooked = true
	if api.Changed then api.Changed:Connect(function() refreshSprint() end) end
	if api.Exhausted then api.Exhausted:Connect(function() shake() refreshSprint() end) end
end

-- ===== SHIFT LOCK (v254) =====
-- Mobile only: a touch screen with no keyboard (a PC / touch laptop keeps Roblox's own Shift key option).
local SHIFT_OFFSET = Vector3.new(1.75, 0, 0) -- Roblox's own shift-lock shoulder offset
local shift = { on = false, hum = nil, offsetOn = false, rotOn = false, autoWas = nil }
-- v257: any touch screen (v254 also required "no keyboard", so an iPad with a keyboard case / Bluetooth keyboard, or a
-- device that reports one, got no button and shift lock switched itself off)
local function isMobile() return UIS.TouchEnabled == true end
local function myHum()
	local char = player.Character
	return char and char:FindFirstChildOfClass("Humanoid"), char
end
local function spectating(hum)
	local cam = workspace.CurrentCamera
	if not cam then return false end
	local subj = cam.CameraSubject
	if cam.CameraType ~= nil and cam.CameraType ~= Enum.CameraType.Custom then return true end -- kill cam / cutscenes
	return subj ~= nil and hum ~= nil and subj ~= hum and not (subj:IsA("BasePart") and subj:IsDescendantOf(player.Character))
end
local function shiftAllowed()
	return SprintCfg == nil or SprintCfg.AllowInLobby or player:GetAttribute("InRound") == true
end
-- the camera offset layer (kept while flying; KitMorph's own Y offset is preserved: we only add / remove our X)
local function setOffset(hum, want)
	if not hum or shift.offsetOn == want then return end
	shift.offsetOn = want
	local cur = hum.CameraOffset or Vector3.new(0, 0, 0)
	if want then
		hum.CameraOffset = cur + SHIFT_OFFSET
	elseif cur.X >= SHIFT_OFFSET.X - 0.05 then -- (still ours: a later reset by another script is left alone)
		hum.CameraOffset = cur - SHIFT_OFFSET
	end
end
-- the facing layer: AutoRotate off + face the camera's yaw. Flight owns AutoRotate while flying, so it pauses then.
local function setRotate(hum, want)
	if not hum or shift.rotOn == want then return end
	shift.rotOn = want
	if want then
		if shift.autoWas == nil then shift.autoWas = hum.AutoRotate end
		hum.AutoRotate = false
	else
		local char = hum.Parent
		local flying = char and char:GetAttribute("Flying") == true
		-- back to Roblox's default (true). While flying, Flight owns it and puts it back itself when you land.
		if not flying and hum.AutoRotate == false then hum.AutoRotate = true end
		shift.autoWas = nil
	end
end
local function releaseShift(hum)
	hum = hum or shift.hum
	if hum then
		setRotate(hum, false)
		setOffset(hum, false)
	end
	shift.offsetOn, shift.rotOn, shift.autoWas = false, false, nil
end
local function shiftStep()
	if not shift.on and not shift.offsetOn and not shift.rotOn and shift.hum == nil then return end -- idle: nothing to do
	local hum, char = myHum()
	if shift.hum and shift.hum ~= hum then releaseShift(shift.hum) shift.hum = nil end -- respawned / morphed
	if not hum or not char then return end
	shift.hum = hum
	local root = char:FindFirstChild("HumanoidRootPart")
	local live = (hum.Health or 0) > 0 and root ~= nil
	local wantOffset = shift.on and isMobile() and live and shiftAllowed() and not spectating(hum)
	local flying = char:GetAttribute("Flying") == true
	local wantRot = wantOffset and not flying and not hum.Sit and not hum.PlatformStand
		and not (root and root.Anchored) and player:GetAttribute("RoundFrozen") ~= true
	setOffset(hum, wantOffset)
	-- v257: if another script reset CameraOffset (KitMorph / a respawn tween), v254 still thought the offset was on and
	-- never put it back; now it is re-added the same frame
	if wantOffset and shift.offsetOn and (hum.CameraOffset or Vector3.new()).X < SHIFT_OFFSET.X - 0.05 then
		hum.CameraOffset = (hum.CameraOffset or Vector3.new()) + SHIFT_OFFSET
	end
	setRotate(hum, wantRot)
	if not shift.on and not shift.offsetOn and not shift.rotOn then shift.hum = nil end
	if wantRot then
		if hum.AutoRotate then hum.AutoRotate = false end -- (another script turned it back on: shift lock still owns facing)
		local cam = workspace.CurrentCamera
		local cf = cam and cam.CFrame
		local look = cf and cf.LookVector
		local flat = look and Vector3.new(look.X, 0, look.Z)
		if flat and flat.Magnitude > 0.05 then
			local u = flat.Unit
			root.CFrame = CFrame.new(root.Position) * CFrame.Angles(0, math.atan2(-u.X, -u.Z), 0)
		end
	end
end
local function setShift(on)
	shift.on = on == true
	drawLock(shift.on)
	if not shift.on then releaseShift() end
	shiftStep()
end
lock.btn.Activated:Connect(function() setShift(not shift.on) end)
local function refreshLock()
	local hum = myHum()
	lock.btn.Visible = isMobile() and alive() and shiftAllowed() and not spectating(hum) and not underQuests(lock.btn)
		and player:GetAttribute("ShiftLockButton") ~= false -- v266: Settings "Shift Lock Button" (nil = shown)
end
do -- v257: runs just BEFORE Roblox's camera (v254 ran just after it). The camera reads Humanoid.CameraOffset in the
	-- character's own facing, so turning the character after the camera had already been placed made the shoulder
	-- offset lag one frame behind every turn (the view wobbled / jittered while you swiped). Now: face the camera's
	-- direction first, then the camera places itself from that facing, all in the same frame.
	local okB = pcall(function()
		RunService:BindToRenderStep("SOPShiftLock", Enum.RenderPriority.Camera.Value - 1, function() shiftStep() end)
	end)
	if not okB then RunService.RenderStepped:Connect(function() shiftStep() end) end
end
player.CharacterRemoving:Connect(function() releaseShift() end)
-- v258: no shift lock in the lobby. Coming back to the lobby with it on switches it OFF (normal camera offset +
-- AutoRotate restored); it stays off until the player taps it again in a round.
local function lobbyShiftOff()
	if not shiftAllowed() and shift.on then setShift(false) end
end
player:GetAttributeChangedSignal("InRound"):Connect(lobbyShiftOff)
lobbyShiftOff()
-- v266: hiding the Shift Lock button in Settings also turns shift lock OFF (so it can't get stuck on with no button)
player:GetAttributeChangedSignal("ShiftLockButton"):Connect(function()
	if player:GetAttribute("ShiftLockButton") == false and shift.on then setShift(false) end
	refreshLock()
end)

-- ===== refresh / visibility =====
function refreshAll()
	screen.Enabled = UIS.TouchEnabled
	hookSprint()
	bindContainers()
	refreshItem()
	refreshBless()
	refreshSprint()
	refreshLock()
end
for _, a in ipairs({ "CurrentKit", "InRound", "RoundFrozen" }) do
	player:GetAttributeChangedSignal(a):Connect(refreshAll)
end
for _, a in ipairs({ "SprintOn", "SprintStamina", "SprintWinded", "Sprinting" }) do
	player:GetAttributeChangedSignal(a):Connect(refreshSprint)
end
player.CharacterAdded:Connect(function()
	heldInput = nil
	task.defer(refreshAll)
end)
player.ChildAdded:Connect(function(c) if c:IsA("Backpack") then task.defer(refreshAll) end end)
UIS:GetPropertyChangedSignal("TouchEnabled"):Connect(function() refreshAll() layout() end)
screen:GetPropertyChangedSignal("AbsoluteSize"):Connect(layout)
-- v266: Settings "Button Size" / "Hotbar Size" re-lay the cluster (the hotbar rescales first, so wait a frame for it)
player:GetAttributeChangedSignal("ButtonSize"):Connect(function() layout() end)
player:GetAttributeChangedSignal("HotbarSize"):Connect(function() task.delay(0.3, layout) end)
if DP and DP.Changed then DP.Changed:Connect(layout) end
local hookedHotbar = nil
local function hookHotbar(d)
	if hookedHotbar == d or not d:IsA("GuiObject") then return end
	hookedHotbar = d
	task.defer(layout)
	d:GetPropertyChangedSignal("AbsoluteSize"):Connect(layout)
	d:GetPropertyChangedSignal("AbsolutePosition"):Connect(layout)
end
do local bh = pg:FindFirstChild("BackpackHUD") local hb = bh and bh:FindFirstChild("Hotbar") if hb then hookHotbar(hb) end end
pg.DescendantAdded:Connect(function(d)
	if d.Name == "Hotbar" and d.Parent and d.Parent.Name == "BackpackHUD" then hookHotbar(d) end
	-- v254: the NEXT ITEM pill and the water / air meters are kept clear too
	if (d.Name == "NextItemTimer" or d.Name == "WaterMeter" or d.Name == "AirMeter") and d:IsA("GuiObject") then
		task.defer(layout)
		d:GetPropertyChangedSignal("AbsoluteSize"):Connect(layout)
		d:GetPropertyChangedSignal("AbsolutePosition"):Connect(layout)
	end
	if d.Name == "JumpButton" then
		task.defer(layout)
		if d:IsA("GuiObject") then
			d:GetPropertyChangedSignal("AbsolutePosition"):Connect(layout)
			d:GetPropertyChangedSignal("Visible"):Connect(layout)
		end
	end
end)

-- per frame: only the cooldown wipe and the ready ping (cheap: early-outs when idle or hidden)
local wasCooling, nextPing = false, 0
RunService.RenderStepped:Connect(function()
	if not screen.Enabled or not bless.btn.Visible then
		-- v411: a cooldown that ran out while the button was hidden (died / round over) is cleared now, so the button never
		-- comes back next round still showing its old number (e.g. a "9") for a frame
		if wasCooling and os.clock() >= cooldownUntil then
			wasCooling = false
			setCooldown(0)
			cdText.Text = ""
			bless.glyph.ImageTransparency = 0
			bless.fallback.TextTransparency = 0
		end
		return
	end
	local now = os.clock()
	local remain = cooldownUntil - now
	if remain > 0 then
		wasCooling = true
		setCooldown(cooldownLabel and 1 or remain / cooldownDur) -- v407: a label keeps the wipe full
		cdText.Text = cooldownLabel or Core.cooldownText(remain)
		bless.glyph.ImageTransparency = 0.45
		bless.fallback.TextTransparency = 0.45
	elseif wasCooling then
		wasCooling = false
		setCooldown(0)
		cdText.Text = ""
		bless.glyph.ImageTransparency = 0
		bless.fallback.TextTransparency = 0
		nextPing = 0
	end
	if remain <= 0 and now >= nextPing then
		nextPing = now + 4
		ping.Size = UDim2.fromScale(1, 1)
		pingStroke.Transparency = 0.1
		TweenService:Create(ping, TweenInfo.new(0.6, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), { Size = UDim2.fromScale(1.35, 1.35) }):Play()
		TweenService:Create(pingStroke, TweenInfo.new(0.6), { Transparency = 1 }):Play()
	end
end)

-- v253: re-check when the Quests drawer opens/closes (and once more after its 0.15 s slide)
local hookedQuests = nil
hookQuests = function()
	local qg = pg:FindFirstChild("QuestsGUI")
	if not qg or qg == hookedQuests then return end
	hookedQuests = qg
	qg:GetAttributeChangedSignal("QuestsOpen"):Connect(function()
		refreshAll()
		task.delay(0.25, refreshAll)
	end)
end
hookQuests()

-- slow safety net (tools can arrive in odd orders; _G.SOPSprint may load after us)
task.spawn(function()
	while screen.Parent do
		task.wait(0.5)
		if screen.Enabled then
			hookSprint()
			local tool = getTool(true)
			if (tool ~= nil and alive() and not underQuests(item.btn)) ~= item.btn.Visible or (tool and tool ~= shownTool) then refreshItem() end
			if sprintAPI() and not sprint.btn.Visible and not underQuests(sprint.btn) then refreshSprint() end
			refreshLock() -- v254: spectate / lobby / drawer changes
			hookQuests()
		end
	end
end)

-- public: other GUIs / tests can read the layout and the current icon
_G.SOPActionHUD = {
	layout = layout,
	lastLayout = function() return lastLayout end,
	icon = function() return item.icon end,
	refresh = refreshAll,
	shiftLock = function() return shift.on end, -- v254
	setShiftLock = setShift,
	toast = function(msg) showFail(msg) end, -- v295 (bug lab): KitAbilityUI's own fail text (Web Shooter "Aim at a surface!") on the BLESSING button
}

layout()
refreshAll()
task.delay(2, layout) -- Roblox builds TouchGui a moment after spawn
