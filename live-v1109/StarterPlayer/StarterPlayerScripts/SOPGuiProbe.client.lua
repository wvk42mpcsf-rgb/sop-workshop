-- SOPGuiProbe (task 082312e6, Nov 11 2026): READ-ONLY layout probe for the GUI-on-all-devices pass.
-- Runs ONLY for the test account test-alt and only while ReplicatedStorage.GuiLayoutProbe is true. It never changes a GUI:
-- it prints the REAL engine's numbers (viewport, top-bar inset, safe-area rects, every visible GUI object's absolute rect,
-- TextFits) to the client log, so layout is checked from what Roblox itself computed, not from guessed offsets.
local Players = game:GetService("Players")
local RS = game:GetService("ReplicatedStorage")
local GuiService = game:GetService("GuiService")
local player = Players.LocalPlayer
if player.UserId ~= 0 --[[ID]] then return end
local flag = RS:WaitForChild("GuiLayoutProbe", 30)
if not flag or flag.Value ~= true then return end
local pg = player:WaitForChild("PlayerGui")
local function r4(p, s) return string.format("%d,%d,%d,%d", math.floor(p.X + 0.5), math.floor(p.Y + 0.5), math.floor(s.X + 0.5), math.floor(s.Y + 0.5)) end
local function rect(r) return string.format("%d,%d,%d,%d", math.floor(r.Min.X), math.floor(r.Min.Y), math.floor(r.Max.X), math.floor(r.Max.Y)) end
local function effVisible(o, g)
	local x = o
	while x and x ~= g do
		if x:IsA("GuiObject") and not x.Visible then return false end
		x = x.Parent
	end
	return true
end
local seq = 0
local function dump(reason)
	seq += 1
	local cam = workspace.CurrentCamera
	local vp = cam and cam.ViewportSize or Vector2.zero
	local tl, br = GuiService:GetGuiInset()
	local core, dev = "?", "?"
	pcall(function() core = rect(GuiService:GetInsetArea(Enum.ScreenInsets.CoreUISafeInsets)) end)
	pcall(function() dev = rect(GuiService:GetInsetArea(Enum.ScreenInsets.DeviceSafeInsets)) end)
	local tb = "?" pcall(function() tb = rect(GuiService.TopbarInset) end)
	print(string.format("GP|%d|VP|%d,%d|inset %d,%d,%d,%d|topbar %s|core %s|device %s|%s", seq, vp.X, vp.Y, tl.X, tl.Y, br.X, br.Y, tb, core, dev, reason))
	local n = 0
	for _, g in ipairs(pg:GetChildren()) do
		if g:IsA("ScreenGui") and g.Enabled then
			local ins = "?" pcall(function() ins = g.ScreenInsets.Name end)
			print(string.format("GP|%d|G|%s|%s|%s|DO=%d", seq, g.Name, ins, r4(g.AbsolutePosition, g.AbsoluteSize), g.DisplayOrder))
			for _, o in ipairs(g:GetDescendants()) do
				if o:IsA("GuiObject") and n < 2500 then
					local s = o.AbsoluteSize
					if s.X >= 3 and s.Y >= 3 and effVisible(o, g) then
						local isBtn = o:IsA("GuiButton")
						local isTxt = (o:IsA("TextLabel") or o:IsA("TextButton")) and o.Text ~= "" and o.TextTransparency < 0.9
						local top = o.Parent == g
						if isBtn or isTxt or top or o:IsA("ScrollingFrame") then
							n += 1
							local fits = ""
							if isTxt then fits = (o.TextFits and "F" or "NOFIT") .. ":" .. string.sub(string.gsub(o.Text, "[|\n]", " "), 1, 32) end
							local path = o.Name
							local p = o.Parent
							local d = 0
							while p and p ~= g and d < 3 do path = p.Name .. "/" .. path p = p.Parent d += 1 end
							print(string.format("GP|%d|E|%s|%s|%s|%s|%s", seq, g.Name, path, o.ClassName, r4(o.AbsolutePosition, s), fits))
						end
					end
				end
			end
		end
	end
	print(string.format("GP|%d|END|%d", seq, n))
end
-- dump when the screen size or the set of open screens changes (debounced), and on demand every 20 s
local last, lastAt = "", 0
local function sig()
	local cam = workspace.CurrentCamera
	local vp = cam and cam.ViewportSize or Vector2.zero
	local t = { string.format("%d,%d", vp.X, vp.Y) }
	for _, g in ipairs(pg:GetChildren()) do
		if g:IsA("ScreenGui") and g.Enabled then
			local vis = 0
			for _, c in ipairs(g:GetChildren()) do if c:IsA("GuiObject") and c.Visible then vis += 1 end end
			table.insert(t, g.Name .. vis)
		end
	end
	return table.concat(t, ";")
end
task.spawn(function()
	task.wait(8)
	local pending, since = nil, 0
	while true do
		task.wait(0.5)
		local s = sig()
		if s ~= last then
			if pending ~= s then pending, since = s, os.clock() end
			if os.clock() - since >= 1.5 then last = s pending = nil dump("change") lastAt = os.clock() end
		elseif os.clock() - lastAt > 20 then
			lastAt = os.clock() dump("tick")
		end
	end
end)
