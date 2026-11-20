-- SOPButtonFeel (StarterPlayerScripts, LocalScript) - assistant, v944 "juice everything" pass, Nov 9 2026. CLIENT LOOK ONLY.
-- Every GuiButton in PlayerGui (now and any made later) gets a press squish (0.92, springs back to 1.0 with a little
-- overshoot) and, on a mouse, a subtle hover grow (1.04). It only ever adds ONE UIScale child named "SOPPressScale": no
-- Size / Position / AnchorPoint / layout is touched, so no layout can move.
-- Skipped: buttons that already have their own scale animation (any other UIScale on them: the HUD icon tiles' animator,
-- the ability button's AbilityFeel, SOPWhiteKit / Daily Spin presses, the HudSkin hop is Position-only and untouched),
-- screen-sized invisible backdrops, buttons inside a BillboardGui / SurfaceGui, and buttons whose owner later adds its own
-- UIScale (ours is removed again). The click SOUND is already global (SoundSystem plays one click per press, the v287
-- AudioDirector plays the hover tick), so no second click is added here.
-- Console: the gold focus ring (PlayerGui.SelectionImageObject) is untouched; a gamepad A press squishes the same way.
-- v944 NOTE: StarterGui.SOPClientScripts.UIPolishVide already springs every Text/ImageButton (was a faint 0.97 press);
-- v944 deepened THAT one to 0.92 (+ mouse-only hover, backdrop skip). It gives every button a UIScale, so this script
-- stands back on all of those (it never adds a second scale) and only acts on a button nothing else scales: it is the
-- safety net if UIPolishVide is ever disabled.
-- Reduced Motion = no squish/hover. ROLLBACK: delete this LocalScript (place v943).
local Players = game:GetService("Players")
local TweenService = game:GetService("TweenService")
local UIS = game:GetService("UserInputService")
local Workspace = game:GetService("Workspace")
local player = Players.LocalPlayer
if not player then return end
local pg = player:WaitForChild("PlayerGui")

local NAME = "SOPPressScale"
local DOWN = TweenInfo.new(0.07, Enum.EasingStyle.Quad, Enum.EasingDirection.Out)
local UP = TweenInfo.new(0.28, Enum.EasingStyle.Back, Enum.EasingDirection.Out)
local HOV = TweenInfo.new(0.12, Enum.EasingStyle.Quad, Enum.EasingDirection.Out)
local function reduced() return player:GetAttribute("ReducedMotion") == true end
local function mouseFirst() return UIS.MouseEnabled and not UIS.TouchEnabled end

local done = setmetatable({}, { __mode = "k" })

local function otherScale(b)
	for _, c in ipairs(b:GetChildren()) do if c:IsA("UIScale") and c.Name ~= NAME then return true end end
	return false
end
local function skip(b)
	if b:FindFirstAncestorWhichIsA("BillboardGui") or b:FindFirstAncestorWhichIsA("SurfaceGui") then return true end
	if b:GetAttribute("SOPNoPress") then return true end
	if otherScale(b) then return true end
	local cam = Workspace.CurrentCamera
	local vs = cam and cam.ViewportSize or Vector2.new(1280, 720)
	local s = b.AbsoluteSize
	if s.X >= vs.X * 0.6 and s.Y >= vs.Y * 0.6 then return true end -- full-screen backdrop / click-catcher
	if s.X > vs.X * 0.5 and b.BackgroundTransparency >= 1 and #b:GetChildren() == 0 then return true end
	return false
end

local function hook(b)
	if done[b] then return end
	done[b] = true
	local sc = nil
	local pressed, hovered = false, false
	local cur = nil
	local function to(v, info)
		if not sc or not sc.Parent then return end
		if cur then cur:Cancel() end
		cur = TweenService:Create(sc, info, { Scale = v })
		cur:Play()
	end
	local function ensure()
		if sc and sc.Parent == b then return true end
		sc = nil
		if skip(b) then return false end
		sc = Instance.new("UIScale")
		sc.Name = NAME
		sc.Scale = 1
		sc.Parent = b
		return true
	end
	local function rest() return hovered and 1.04 or 1 end
	-- our UIScale only exists around a press / while hovered, then it is removed again, so another script's lazy
	-- "FindFirstChildOfClass('UIScale') or create" never adopts ours
	local gen = 0
	local function dropLater(t)
		gen += 1
		local my = gen
		task.delay(t, function()
			if my == gen and not pressed and not hovered and sc and sc.Parent then
				if cur then cur:Cancel() cur = nil end
				sc:Destroy()
				sc = nil
			end
		end)
	end
	local endConn = nil
	local function release()
		if endConn then endConn:Disconnect() endConn = nil end
		if not pressed then return end
		pressed = false
		to(rest(), UP)
		dropLater(0.34)
	end
	b.MouseButton1Down:Connect(function()
		if reduced() then return end
		if not ensure() then return end
		pressed = true
		gen += 1
		to(0.92, DOWN)
		-- v952 (phones): a finger that drags off the button (scrolling a list) never sends MouseButton1Up to it, and the button
		-- stayed squished at 92 % until the next tap. Any end of the touch / click / A press now springs it back.
		if endConn then endConn:Disconnect() end
		endConn = UIS.InputEnded:Connect(function(io)
			local t = io.UserInputType
			if t == Enum.UserInputType.Touch or t == Enum.UserInputType.MouseButton1 or io.KeyCode == Enum.KeyCode.ButtonA then
				task.defer(release)
			end
		end)
	end)
	b.MouseButton1Up:Connect(release)
	b.Activated:Connect(function() if pressed then release() end end)
	b.MouseEnter:Connect(function()
		if not mouseFirst() or reduced() then return end
		hovered = true
		if not pressed and ensure() then gen += 1 to(1.04, HOV) end
	end)
	b.MouseLeave:Connect(function()
		hovered = false
		if pressed then pressed = false end
		if sc and sc.Parent then to(1, HOV) dropLater(0.3) end
	end)
	-- the owner added its own UIScale after us: give the button back to it
	b.ChildAdded:Connect(function(c)
		if c:IsA("UIScale") and c.Name ~= NAME and sc then
			if cur then cur:Cancel() end
			sc:Destroy()
			sc = nil
			done[b] = "owner"
		end
	end)
	b:GetPropertyChangedSignal("Visible"):Connect(function()
		if not b.Visible and sc and sc.Parent then if cur then cur:Cancel() end sc.Scale = 1 pressed = false hovered = false end
	end)
end

local function consider(d)
	if not d:IsA("GuiButton") or done[d] then return end
	-- wait a moment: the owner script usually adds its own UIScale right after creating the button
	task.delay(0.6, function()
		if d.Parent and not done[d] then hook(d) end
	end)
end
for _, d in ipairs(pg:GetDescendants()) do consider(d) end
pg.DescendantAdded:Connect(consider)
