-- Vide-powered UI polish: animated counters + smooth button hover/press (FIXED - no leaks)
local Players = game:GetService("Players")
local RS = game:GetService("ReplicatedStorage")
local UIS = game:GetService("UserInputService") -- v944

local player = Players.LocalPlayer
if not player then return end

local videModule = RS:WaitForChild("Vide", 5)
if not videModule then return end
local vide = require(videModule)

local source = vide.source
local spring = vide.spring
local effect = vide.effect
local cleanup = vide.cleanup

local pg = player:WaitForChild("PlayerGui", 10)
if not pg then return end

local function isCounter(inst)
	if not inst:IsA("TextLabel") then return false end
	-- v395b (assistant, Oct 22; real-client playtest: the round countdown showed "2" for 3 s, never "3"/"1"): the round's 3-2-1 badge
	-- (CenterPopupV2's "CountText") is a word, not a counter; springing it from 3 to 2 to 1 drew "2" the whole time.
	if inst:FindFirstAncestor("CenterPopupGUI") then return false end
	local n = string.lower(inst.Name)
	return n:find("coin") or n:find("roll") or n:find("cash") or n:find("count") or n:find("currency")
end

local tracked = {}
local hooked = {}

local function hookCounter(label)
	if tracked[label] then return end
	-- v(Nov 9, bug fix: the Blessings panel's "41/17" counter): the counter used to start from ALL the digits glued together
	-- ("13 / 17" -> 1317) and then took its own in-between frames ("7 / 17") as new targets, so a label that a script sets
	-- (not only coins) could stop on a wrong number. It now starts from the first number, keeps the words around it, and
	-- ignores the text it wrote itself; a label with no number yet is left alone (no stray "0").
	local first = label.Text:match("%d+")
	local startNum = tonumber(first or "") or 0
	local target = source(startNum)
	local prefix, suffix = "", ""
	local hasNum = first ~= nil
	local lastWritten = nil
	if first then
		local s0, e0 = label.Text:find(first, 1, true)
		prefix = label.Text:sub(1, s0 - 1)
		suffix = label.Text:sub(e0 + 1)
	end
	local conns = {}

	local destroyRoot = vide.root(function()
		local animated = spring(function() return target() end, 0.35, 1)
		effect(function()
			if not label.Parent then return end
			local v = animated()
			if not hasNum then return end
			local t = prefix.. tostring(math.floor(v + 0.5)).. suffix
			lastWritten = t
			label.Text = t
		end)
		cleanup(function()
			for _, c in ipairs(conns) do pcall(function() c:Disconnect() end) end
		end)
	end)

	conns[1] = label:GetPropertyChangedSignal("Text"):Connect(function()
		local raw = label.Text
		if raw == lastWritten then return end -- v(Nov 9): our own frame, not a new value
		local numStr = raw:match("%d+")
		if not numStr then return end
		hasNum = true
		local num = tonumber(numStr)
		if not num then return end
		local s, e = raw:find(numStr, 1, true)
		if not s then return end
		prefix = raw:sub(1, s - 1)
		suffix = raw:sub(e + 1)
		if math.abs(num - target()) > 0.5 then target(num) end
	end)
	conns[2] = label.Destroying:Connect(function()
		if destroyRoot then destroyRoot() end
			tracked[label] = nil
	end)

	tracked[label] = {root = destroyRoot, conns = conns}
end

local function hookButton(btn)
	if hooked[btn] then return end
	if not (btn:IsA("TextButton") or btn:IsA("ImageButton")) then return end

	local uiScale = btn:FindFirstChildOfClass("UIScale")
	if not uiScale then
		uiScale = Instance.new("UIScale")
		uiScale.Scale = 1
		uiScale.Parent = btn
	end

	local target = source(1)
	local conns = {}

	local destroyRoot = vide.root(function()
		local animated = spring(function() return target() end, 0.16, 0.55) -- v944: a touch springier (was 0.18, 0.75)
		effect(function()
			if not btn.Parent then return end
			uiScale.Scale = animated()
		end)
		cleanup(function()
			for _, c in ipairs(conns) do pcall(function() c:Disconnect() end) end
		end)
	end)

	-- v944 (assistant, Nov 9 2026 feel pass; owner: "feedback on everything ... button presses"): a real press squish. Down = 0.92
	-- (0.95 when the button isn't centre-anchored, so it doesn't visibly slide toward its corner), released with a little
	-- overshoot; hover grow (1.04) only with a mouse: on phones a tap used to leave the button stuck at 1.05. Screen-sized
	-- click-catchers / backdrops don't squish at all. Only this UIScale's target changed; Size / Position are never touched.
	local function hoverOK() return UIS.MouseEnabled and not UIS.TouchEnabled end
	local function backdrop()
		local cam = workspace.CurrentCamera
		local vs = cam and cam.ViewportSize or Vector2.new(1280, 720)
		local s = btn.AbsoluteSize
		return s.X >= vs.X * 0.6 and s.Y >= vs.Y * 0.6
	end
	local hovering = false
	conns[1] = btn.MouseEnter:Connect(function() if hoverOK() then hovering = true target(1.04) end end)
	conns[2] = btn.MouseLeave:Connect(function() hovering = false target(1) end)
	conns[3] = btn.MouseButton1Down:Connect(function()
		if player:GetAttribute("ReducedMotion") == true or backdrop() then return end
		local ap = btn.AnchorPoint
		local v = (math.abs(ap.X - 0.5) < 0.01 and math.abs(ap.Y - 0.5) < 0.01) and 0.92 or 0.95
		target(v)
		-- a press that closes its own panel never gets its MouseButton1Up: spring back anyway, so the button is never left
		-- squished for the next time the panel opens
		task.delay(0.45, function() if btn.Parent and target() == v then target(hovering and 1.04 or 1) end end)
	end)
	conns[4] = btn.MouseButton1Up:Connect(function() target(hovering and 1.04 or 1) end)
	conns[5] = btn.Destroying:Connect(function()
		if destroyRoot then destroyRoot() end
			hooked[btn] = nil
	end)

	hooked[btn] = {root = destroyRoot, conns = conns}
end

local function scan(inst)
	if isCounter(inst) then hookCounter(inst)
	elseif inst:IsA("TextButton") or inst:IsA("ImageButton") then hookButton(inst) end
end

for _, desc in ipairs(pg:GetDescendants()) do scan(desc) end
pg.DescendantAdded:Connect(scan)
pg.DescendantRemoving:Connect(function(inst)
	local t = tracked[inst]
	if t and t.root then t.root() tracked[inst] = nil end
	local h = hooked[inst]
	if h and h.root then h.root() hooked[inst] = nil end
end)
