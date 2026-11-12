-- HudPlan (assistant, Nov 11 2026, task e3b33d95, switch ReplicatedStorage.GuiFixNov11b): the HUD's SCREEN PLAN.
-- the owner's real iPhone (v1055): the round-start card sat on the top-row buttons, the trophy on the cash, banners piled on the
-- status row, three knock-out lines stacked into the corner. Root cause: every HUD script placed itself from its own guess
-- of where the others were. This module is the one place that says where each KIND of HUD thing lives, measured from the
-- engine's real safe area (notch / Dynamic Island / home bar) and Roblox's real top bar, plus two shared lanes so banners
-- and centre pop-ups take turns / stack instead of drawing on top of each other. The owner scripts ask it; it never moves
-- anything it was not handed. Off (GuiFixNov11b false or missing) = nobody asks it = v1056 exactly.
--   P.on()                         the switch
--   P.safe()  -> x0, y0, x1, y1    the device safe area, SCREEN px (0,0 = very top-left of the screen)
--   P.band()  -> x0, y1            Roblox's top-bar row: its own buttons end at x0, the row ends at y1 (58 phone/PC, 87 console)
--   P.rect(o) -> x0, y0, x1, y1    a GuiObject's drawn rect in screen px
--   P.toLocal(gui, x, y)           screen px -> that ScreenGui's own offset px
--   P.bandItems()                  rects of our own things that live in the top-bar row (top-left strip, cash, trophy)
--   P.statusBottom()               screen y under the top-centre status (round timer / alive, or the round-start card)
--   P.join(lane, obj, prio, opts)  hand an object to a shared lane ("announce": top-centre under the status row;
--                                  "center": the middle of the screen). The lane owns its Position from then on.
local Players = game:GetService("Players")
local RS = game:GetService("ReplicatedStorage")
local GuiService = game:GetService("GuiService")
local RunService = game:GetService("RunService")
local P = {}

function P.on()
	local v = RS:FindFirstChild("GuiFixNov11b")
	return v ~= nil and v:IsA("BoolValue") and v.Value == true
end

local function vp()
	local cam = workspace.CurrentCamera
	local v = cam and cam.ViewportSize or Vector2.new(1280, 720)
	if v.X < 2 or v.Y < 2 then v = Vector2.new(1280, 720) end
	return v
end
P.viewport = vp

local function insY()
	local y = 0
	pcall(function() y = GuiService:GetGuiInset().Y end)
	return y
end

function P.safe()
	local v = vp()
	local x0, y0, x1, y1 = 0, 0, v.X, v.Y
	pcall(function()
		local r = GuiService:GetInsetArea(Enum.ScreenInsets.DeviceSafeInsets)
		local iy = insY()
		if r and r.Width > 10 and r.Height > 10 then
			x0, x1 = r.Min.X, r.Max.X
			y0, y1 = r.Min.Y + iy, r.Max.Y + iy
		end
	end)
	-- an inset over 15 % of the screen is a stale read during a rotation; ignore it
	if x0 > v.X * 0.15 then x0 = 0 end
	if v.X - x1 > v.X * 0.15 then x1 = v.X end
	if v.Y - y1 > v.Y * 0.15 then y1 = v.Y end
	return math.max(0, x0), math.max(0, y0), math.min(v.X, x1), math.min(v.Y, y1)
end

function P.band()
	local x0, y1 = 214, 58
	pcall(function()
		local r = GuiService.TopbarInset
		if r and r.Height > 0 then y1 = r.Max.Y end
		if r and r.Width > 0 and r.Max.X > r.Min.X then x0 = r.Min.X end
	end)
	if y1 <= 0 then y1 = math.max(36, insY()) end
	return x0, y1
end

function P.rect(o)
	if not (o and o:IsA("GuiObject")) then return nil end
	local p, s = o.AbsolutePosition, o.AbsoluteSize
	local iy = insY()
	return p.X, p.Y + iy, p.X + s.X, p.Y + iy + s.Y
end

-- is o really on screen (itself and every ancestor visible, its ScreenGui enabled)?
function P.shown(o)
	if not (o and o.Parent) then return false end
	local x = o
	while x do
		if x:IsA("GuiObject") and not x.Visible then return false end
		if x:IsA("LayerCollector") then return x.Enabled end
		x = x.Parent
	end
	return false
end

function P.toLocal(gui, x, y)
	local o = gui.AbsolutePosition
	return x - o.X, y - (o.Y + insY())
end

local function pg()
	local lp = Players.LocalPlayer
	return lp and lp:FindFirstChildOfClass("PlayerGui")
end

-- our own things in the top-bar row (screen rects): the lobby's top-left strip, the cash box (phone) and the trophy
function P.bandItems()
	local out = {}
	local g = pg()
	if not g then return out end
	local _, by = P.band()
	local hud = g:FindFirstChild("HUD")
	if hud and hud:IsA("ScreenGui") and hud.Enabled then
		for _, n in ipairs({ "DailyRewardsButton", "IndexButton", "Icon", "CurrencyContainer" }) do
			local b = hud:FindFirstChild(n)
			if b and P.shown(b) then
				local x0, y0, x1, y1 = P.rect(b)
				if y0 < by and x1 - x0 > 4 then table.insert(out, { x0, y0, x1, y1, n }) end
			end
		end
	end
	local lb = g:FindFirstChild("SOPLeaderboardGui")
	local pill = lb and lb:FindFirstChild("BoardPill")
	if pill and P.shown(pill) then
		local x0, y0, x1, y1 = P.rect(pill)
		table.insert(out, { x0, y0, x1, y1, "BoardPill" })
	end
	return out
end

-- bottom of the top-centre status (round timer / alive pill or the round-start card), screen px; at least the top-bar row
function P.statusBottom()
	local _, by = P.band()
	local b = by
	local g = pg()
	local ru = g and g:FindFirstChild("RoundUI")
	if ru and ru:IsA("ScreenGui") and ru.Enabled then
		for _, n in ipairs({ "MatchStatusContainer", "IntermissionBar" }) do
			local o = ru:FindFirstChild(n)
			if o and P.shown(o) and o.AbsoluteSize.Y > 4 then
				local _, y0, _, y1 = P.rect(o)
				if y0 > -20 and y1 > b then b = y1 end
			end
		end
	end
	return b
end

---------------------------------------------------------------------------------------------------------------------
-- shared lanes
---------------------------------------------------------------------------------------------------------------------
local lanes = { announce = {}, center = {} }
local pending = false
local seq = 0
local function layoutLane(name)
	local L = lanes[name]
	local live = {}
	for i = #L, 1, -1 do
		local m = L[i]
		if not (m.obj and m.obj.Parent) then table.remove(L, i)
		elseif P.shown(m.obj) and m.obj.AbsoluteSize.X > 2 then table.insert(live, m) end
	end
	table.sort(live, function(a, b) if a.prio ~= b.prio then return a.prio > b.prio end return a.at > b.at end)
	local v = vp()
	local sx0, _, sx1, sy1 = P.safe()
	local cx = (sx0 + sx1) / 2
	local y
	if name == "announce" then
		y = P.statusBottom() + 6
	else
		-- the middle lane is centred on the screen's middle; members stack downward from just above it
		local total = 0
		for _, m in ipairs(live) do total += m.obj.AbsoluteSize.Y + 8 end
		y = math.max(P.statusBottom() + 6, v.Y * 0.36 - total / 2)
	end
	for i, m in ipairs(live) do
		local o = m.obj
		local gui = o:FindFirstAncestorWhichIsA("LayerCollector")
		-- size without the object's own pop-in UIScale, so a scale tween does not move its anchor
		local own = 1
		for _, c in ipairs(o:GetChildren()) do if c:IsA("UIScale") and c.Scale > 0.05 then own *= c.Scale end end
		local h = o.AbsoluteSize.Y / own
		local wdt = o.AbsoluteSize.X / own
		local ap = o.AnchorPoint
		local par = o.Parent
		-- screen top-left we want -> the object's own Position (its parent's origin, its anchor point)
		local px, py = 0, 0
		if par and par:IsA("GuiObject") then
			local a, b2 = par.AbsolutePosition.X, par.AbsolutePosition.Y + insY()
			px, py = a, b2
		elseif gui then
			local a = gui.AbsolutePosition
			px, py = a.X, a.Y + insY()
		end
		local wantX = cx
		local wantY = y + ap.Y * h
		-- UIScale on the object scales around its anchor; the anchor is what we place
		o.Position = UDim2.fromOffset(math.floor(wantX - px + (ap.X - 0.5) * wdt + 0.5), math.floor(wantY - py + 0.5))
		y += h + 6
		if i >= 3 then break end
	end
	-- the budget is 3: anything past it waits off screen until a slot frees (its owner's own fade / timer still runs)
	for i = 4, #live do live[i].obj.Position = UDim2.new(0.5, 0, 0, -400) end
end
local function schedule()
	if pending then return end
	pending = true
	task.defer(function()
		pending = false
		for n in pairs(lanes) do pcall(layoutLane, n) end
	end)
end
P.relayout = schedule

function P.join(lane, obj, prio, opts)
	if not (obj and obj:IsA("GuiObject")) then return end
	local L = lanes[lane]
	if not L then return end
	for _, m in ipairs(L) do if m.obj == obj then m.prio = prio or m.prio return end end
	seq += 1
	local m = { obj = obj, prio = prio or 0, at = seq, maxStack = opts and opts.maxStack }
	table.insert(L, m)
	for _, prop in ipairs({ "Visible", "AbsoluteSize" }) do
		obj:GetPropertyChangedSignal(prop):Connect(function()
			if prop == "Visible" and obj.Visible then seq += 1 m.at = seq end
			schedule()
		end)
	end
	local gui = obj:FindFirstAncestorWhichIsA("LayerCollector")
	if gui then gui:GetPropertyChangedSignal("Enabled"):Connect(schedule) end
	schedule()
end

-- the status row and the screen size move the announce lane too
task.spawn(function()
	if not RunService:IsClient() then return end
	local function hookCam()
		local cam = workspace.CurrentCamera
		if cam then cam:GetPropertyChangedSignal("ViewportSize"):Connect(schedule) end
	end
	workspace:GetPropertyChangedSignal("CurrentCamera"):Connect(hookCam)
	hookCam()
	local g = pg() or (Players.LocalPlayer and Players.LocalPlayer:WaitForChild("PlayerGui", 30))
	if not g then return end
	local function hookRU(ru)
		if not (ru and ru.Name == "RoundUI") then return end
		for _, n in ipairs({ "MatchStatusContainer", "IntermissionBar" }) do
			local o = ru:WaitForChild(n, 10)
			if o then
				o:GetPropertyChangedSignal("Visible"):Connect(schedule)
				o:GetPropertyChangedSignal("AbsoluteSize"):Connect(schedule)
			end
		end
	end
	g.ChildAdded:Connect(function(c) if c.Name == "RoundUI" then task.defer(hookRU, c) end end)
	if g:FindFirstChild("RoundUI") then task.spawn(hookRU, g.RoundUI) end
end)

return P
