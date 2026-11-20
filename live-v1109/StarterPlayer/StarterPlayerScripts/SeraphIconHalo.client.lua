-- SeraphIconHalo (assistant, Nov 9 2026 overnight bug fix: "halo mismatch"). Seraph's 3D model wears a floating gold halo, but her
-- blessing icon (the same picture in the Blessings panel, Index, roll, ability button, player card...) had none, so the icon and
-- the character didn't match. This draws a small glowing gold halo ring above the head of every Seraph icon on your screen.
-- Pure UI (a ring made of a rounded frame + strokes), no image upload, no change to the icon picture or to any other script.
-- It follows the icon: when an image swaps to / away from Seraph the halo shows / hides; it scales with the icon's size.
-- Nov 9 2026 (the owner 8:31 AM: "Sereph shouldn't keep he halo" / "It should be her current icon too"): NOT on her in-round
-- ability button (touch SOPActionHUD BlessingButton, PC KitAbilityUI AbilityBtn); the button shows her plain icon like every
-- other blessing. Every other Seraph icon (Blessings menu tile etc.) keeps the halo.
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local player = Players.LocalPlayer
local pg = player:WaitForChild("PlayerGui")

local SERAPH_ICON = "73056765683371"
local GOLD = Color3.fromRGB(255, 214, 102)
local GLOW = Color3.fromRGB(255, 240, 180)

local watched = setmetatable({}, { __mode = "k" })

local function isSeraph(img: string?): boolean
	return type(img) == "string" and string.find(img, SERAPH_ICON, 1, true) ~= nil
end

local rings = setmetatable({}, { __mode = "k" }) -- ring -> true (only Seraph icons have one)

local function makeHalo(lbl: any)
	-- holder = the square the picture is actually drawn in (a "Fit" icon in a wide box is centred, not stretched)
	local holder = Instance.new("Frame")
	holder.Name = "SOPSeraphHalo"
	holder.AnchorPoint = Vector2.new(0.5, 0.5)
	holder.Position = UDim2.fromScale(0.5, 0.5)
	holder.Size = UDim2.fromScale(1, 1)
	holder.BackgroundTransparency = 1
	holder.BorderSizePixel = 0
	holder.Active = false
	holder.ZIndex = lbl.ZIndex + 1
	if lbl.ScaleType == Enum.ScaleType.Fit then
		local ar = Instance.new("UIAspectRatioConstraint")
		ar.AspectRatio = 1
		ar.Parent = holder
	end
	local ring = Instance.new("Frame")
	ring.Name = "Ring"
	ring.AnchorPoint = Vector2.new(0.5, 0.5)
	ring.Position = UDim2.fromScale(0.51, 0.045) -- just above the top of her hair (the icon's head starts at 6 %)
	ring.Size = UDim2.fromScale(0.42, 0.07)
	ring.BackgroundTransparency = 1
	ring.BorderSizePixel = 0
	ring.ZIndex = lbl.ZIndex + 1
	local c = Instance.new("UICorner")
	c.CornerRadius = UDim.new(1, 0)
	c.Parent = ring
	local glow = Instance.new("UIStroke")
	glow.Name = "Glow"
	glow.Color = GLOW
	glow.Transparency = 0.55
	glow.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
	glow.Parent = ring
	local inner = Instance.new("Frame")
	inner.Name = "Inner"
	inner.AnchorPoint = Vector2.new(0.5, 0.5)
	inner.Position = UDim2.fromScale(0.5, 0.5)
	inner.Size = UDim2.fromScale(1, 1)
	inner.BackgroundTransparency = 1
	inner.BorderSizePixel = 0
	inner.ZIndex = lbl.ZIndex + 2
	local c2 = Instance.new("UICorner")
	c2.CornerRadius = UDim.new(1, 0)
	c2.Parent = inner
	local core = Instance.new("UIStroke")
	core.Name = "Core"
	core.Color = GOLD
	core.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
	core.Parent = inner
	inner.Parent = ring
	ring.Parent = holder
	local function fit()
		local w = math.min(lbl.AbsoluteSize.X, lbl.AbsoluteSize.Y)
		core.Thickness = math.max(1, w * 0.026)
		glow.Thickness = math.max(2, w * 0.055)
	end
	fit()
	lbl:GetPropertyChangedSignal("AbsoluteSize"):Connect(fit)
	holder.Parent = lbl
	rings[holder] = glow
	return holder
end

-- the in-round ability button: phones/tablets SOPActionHUD ... BlessingButton.Disc.Glyph; PC KitAbilityUI.AbilityBtn (KitIcon, BlessingArt)
local function onAbilityButton(lbl: Instance): boolean
	local b = lbl:FindFirstAncestor("BlessingButton")
	if b and b:FindFirstAncestor("SOPActionHUD") then return true end
	local a = lbl:FindFirstAncestor("AbilityBtn")
	if a and a:FindFirstAncestor("KitAbilityUI") then return true end
	return false
end

local function update(lbl: any)
	local holder = lbl:FindFirstChild("SOPSeraphHalo")
	if onAbilityButton(lbl) then
		if holder then rings[holder] = nil holder:Destroy() end
		return
	end
	local on = isSeraph(lbl.Image)
	if on and not holder then
		holder = makeHalo(lbl)
	end
	if holder then
		holder.Visible = on
		holder.ZIndex = lbl.ZIndex + 1
		local ring = holder:FindFirstChild("Ring")
		if ring then
			ring.ZIndex = lbl.ZIndex + 1
			local inner = ring:FindFirstChild("Inner")
			if inner then inner.ZIndex = lbl.ZIndex + 2 end
		end
	end
end

local function hook(d: Instance)
	if watched[d] then return end
	if not (d:IsA("ImageLabel") or d:IsA("ImageButton")) then return end
	watched[d] = true
	d:GetPropertyChangedSignal("Image"):Connect(function() pcall(update, d) end)
	-- the touch HUD names/parents its button after building the picture: re-check once it lands in place
	d.AncestryChanged:Connect(function() if d:FindFirstChild("SOPSeraphHalo") then pcall(update, d) end end)
	if isSeraph((d :: any).Image) then pcall(update, d) end
end

for _, d in ipairs(pg:GetDescendants()) do hook(d) end
pg.DescendantAdded:Connect(hook)

-- a soft shimmer so it reads as a glowing halo (only touches the few Seraph rings that exist)
local t0 = os.clock()
RunService.Heartbeat:Connect(function()
	if not next(rings) then return end
	local a = 0.45 + 0.15 * math.sin((os.clock() - t0) * 2.2)
	for holder, glow in pairs(rings) do
		if holder.Parent and holder.Visible then glow.Transparency = a end
	end
end)
