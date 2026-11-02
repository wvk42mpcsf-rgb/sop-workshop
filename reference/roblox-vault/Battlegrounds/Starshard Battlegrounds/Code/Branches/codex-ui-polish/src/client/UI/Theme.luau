--!strict
-- Visual language for Starshard's UI (adapted from Finfathom's Theme): chunky and cartoony. Every screen builds from
-- these constructors so the look stays consistent and no screen copies property blocks.
-- codex/ui-polish (UI Polish Spec tokens, Shared/Visual/Palette): slate panels with a thin subdued outline, gold
-- call-to-action buttons with slate text (pale on gold failed contrast), pale text on slate. Hover/press motion
-- snaps instead of tweening under Roblox's Reduced Motion (through Vfx/VfxBudget).

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")

local Palette = require(ReplicatedStorage.Shared.Visual.Palette)
local VfxBudget = require(script.Parent.Parent.Vfx.VfxBudget)

local function rgb(triple: Palette.Rgb): Color3
	return Color3.fromRGB(triple[1], triple[2], triple[3])
end

local function commas(n: number): string
	local text = tostring(math.floor(n))
	local formatted = string.reverse((string.gsub(string.reverse(text), "(%d%d%d)", "%1,")))
	return (string.gsub(formatted, "^,", ""))
end

local Theme = {}

Theme.colors = table.freeze({
	panel = rgb(Palette.slate),
	panelLight = rgb(Palette.raised),
	stroke = rgb(Palette.subdued),
	accent = Color3.fromRGB(40, 220, 200),
	text = rgb(Palette.pale),
	textDim = rgb(Palette.subdued),
	textOnLight = rgb(Palette.slate), -- text on gold / teal / green fills
	good = Color3.fromRGB(110, 240, 140),
	bad = Color3.fromRGB(255, 96, 120),
	health = Color3.fromRGB(110, 235, 120),
	healthLow = Color3.fromRGB(255, 120, 90),
	guard = Color3.fromRGB(120, 190, 255),
	evasive = Color3.fromRGB(80, 235, 255),
	surge = Color3.fromRGB(255, 120, 240),
	surgeText = rgb(Palette.surgeText), -- Surge wording on slate panels
	shard = Color3.fromRGB(200, 170, 255),
	gold = rgb(Palette.gold),
	combo = Color3.fromRGB(255, 200, 60),
	comboDeep = Color3.fromRGB(255, 120, 40),
})

Theme.fonts = table.freeze({
	display = Font.fromEnum(Enum.Font.LuckiestGuy),
	body = Font.fromEnum(Enum.Font.FredokaOne),
	ui = Font.fromEnum(Enum.Font.FredokaOne),
})

export type Props = { [string]: any }

local function apply(instance: Instance, props: Props?)
	if not props then
		return
	end
	for key, value in props do
		if key == "Font" then
			(instance :: any).FontFace = value
		else
			(instance :: any)[key] = value
		end
	end
end

function Theme.gradient(parent: Instance, top: Color3, bottom: Color3, rotation: number?): UIGradient
	local gradient = Instance.new("UIGradient")
	gradient.Color = ColorSequence.new(top, bottom)
	gradient.Rotation = rotation or 90
	gradient.Parent = parent
	return gradient
end

-- A darker version of a colour, used for strokes so every shape has a bold cartoon outline.
function Theme.shade(color: Color3): Color3
	return color:Lerp(Color3.fromRGB(4, 12, 40), 0.65)
end

-- A soft white highlight across the top third: the "glossy plastic" look.
local function gloss(parent: Instance)
	local highlight = Theme.frame({
		Position = UDim2.fromOffset(5, 3),
		Size = UDim2.new(1, -10, 0.3, 0),
		BackgroundTransparency = 0.87,
		BackgroundColor3 = Color3.new(1, 1, 1),
		Active = false,
	}, parent)
	Theme.corner(highlight, 10)
end

function Theme.corner(parent: Instance, radius: number?): UICorner
	local corner = Instance.new("UICorner")
	corner.CornerRadius = UDim.new(0, radius or 10)
	corner.Parent = parent
	return corner
end

function Theme.stroke(parent: Instance, color: Color3?, thickness: number?, transparency: number?): UIStroke
	local stroke = Instance.new("UIStroke")
	stroke.Color = color or Theme.colors.stroke
	stroke.Thickness = thickness or 1.5
	stroke.Transparency = transparency or 0.35
	stroke.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
	stroke.Parent = parent
	return stroke
end

-- Outline around text (for labels floating over the busy ocean).
function Theme.textStroke(parent: Instance, color: Color3?, thickness: number?): UIStroke
	local existing = parent:FindFirstChild("TextOutline")
	local stroke = if existing and existing:IsA("UIStroke") then existing else Instance.new("UIStroke")
	if not existing and (parent:IsA("TextLabel") or parent:IsA("TextButton")) then
		local textObject = parent
		stroke.Transparency = textObject.TextTransparency
		textObject:GetPropertyChangedSignal("TextTransparency"):Connect(function()
			stroke.Transparency = textObject.TextTransparency
		end)
	end
	stroke.Name = "TextOutline"
	stroke.Color = color or Color3.fromRGB(6, 14, 30)
	stroke.Thickness = thickness or 2
	stroke.ApplyStrokeMode = Enum.ApplyStrokeMode.Contextual
	stroke.Parent = parent
	return stroke
end

function Theme.padding(parent: Instance, pixels: number): UIPadding
	local padding = Instance.new("UIPadding")
	local u = UDim.new(0, pixels)
	padding.PaddingTop, padding.PaddingBottom, padding.PaddingLeft, padding.PaddingRight = u, u, u, u
	padding.Parent = parent
	return padding
end

function Theme.frame(props: Props?, parent: Instance?): Frame
	local frame = Instance.new("Frame")
	frame.BorderSizePixel = 0
	frame.BackgroundTransparency = 1
	apply(frame, props)
	frame.Parent = parent
	return frame
end

-- A panel: raised-slate to slate gradient, 12 px corners, a thin subdued outline and a soft gloss.
function Theme.panel(props: Props?, parent: Instance?): Frame
	local frame = Theme.frame({ BackgroundTransparency = 0, BackgroundColor3 = Color3.new(1, 1, 1) }, nil)
	apply(frame, props)
	Theme.corner(frame, 12)
	Theme.gradient(frame, Theme.colors.panelLight, Theme.colors.panel)
	Theme.stroke(frame, Theme.colors.stroke, 1.5, 0.4)
	gloss(frame)
	frame.Parent = parent
	return frame
end

function Theme.text(props: Props?, parent: Instance?): TextLabel
	local label = Instance.new("TextLabel")
	label.BackgroundTransparency = 1
	label.BorderSizePixel = 0
	label.FontFace = Theme.fonts.body
	label.TextColor3 = Theme.colors.text
	label.TextSize = 18
	label.Text = ""
	apply(label, props)
	Theme.textStroke(label, nil, 2)
	label.Parent = parent
	return label
end

export type ButtonStyle = "primary" | "gold" | "coral" | "ghost"

local function styleColor(style: ButtonStyle): Color3
	return if style == "gold"
		then Theme.colors.gold
		elseif style == "coral" then Theme.colors.health
		elseif style == "ghost" then Theme.colors.panelLight
		else Theme.colors.accent
end

-- Restyles a Theme.button (gradient and outline colours). Gold buttons also get a periodic shine.
function Theme.buttonStyle(button: TextButton, style: ButtonStyle)
	local color = styleColor(style)
	button:SetAttribute("Style", style)
	button.BackgroundColor3 = Color3.new(1, 1, 1)
	-- Pale text only on ghost (raised slate); every bright fill carries slate text (Palette.buttonText).
	local light = style ~= "ghost"
	button.TextColor3 = if light then Theme.colors.textOnLight else Theme.colors.text
	local outline = button:FindFirstChild("TextOutline")
	if outline and outline:IsA("UIStroke") then
		outline.Color = if light then color:Lerp(Color3.new(1, 1, 1), 0.45) else Color3.fromRGB(6, 14, 30)
		outline.Thickness = if light then 1 else 2.5
	end
	local gradient = button:FindFirstChildOfClass("UIGradient")
	if gradient then
		gradient.Color = if style == "gold"
			then ColorSequence.new({
				ColorSequenceKeypoint.new(0, color),
				ColorSequenceKeypoint.new(0.4, color),
				ColorSequenceKeypoint.new(0.5, color:Lerp(Color3.new(1, 1, 1), 0.5)),
				ColorSequenceKeypoint.new(0.6, color),
				ColorSequenceKeypoint.new(1, color:Lerp(Theme.shade(color), 0.35)),
			})
			else ColorSequence.new(color, color:Lerp(Theme.shade(color), 0.35))
	end
	local stroke = button:FindFirstChildOfClass("UIStroke")
	if stroke then
		stroke.Color = Theme.shade(color)
	end
end

-- Hover grows, press squashes, release pops back; gamepad selection counts as hover.
function Theme.hover(object: GuiObject, button: GuiButton?)
	local scale = Instance.new("UIScale")
	scale.Parent = object
	local active: Tween? = nil
	local hovered = false
	local function resize(amount: number)
		if active then
			active:Cancel()
		end
		if VfxBudget.reducedMotion() then
			active = nil
			scale.Scale = amount
			return
		end
		local nextTween = TweenService:Create(
			scale,
			TweenInfo.new(0.18, Enum.EasingStyle.Back, Enum.EasingDirection.Out),
			{ Scale = amount }
		)
		active = nextTween
		nextTween:Play()
	end
	object.MouseEnter:Connect(function()
		hovered = true
		resize(1.06)
	end)
	object.MouseLeave:Connect(function()
		hovered = false
		resize(1)
	end)
	if button then
		button.SelectionGained:Connect(function()
			hovered = true
			resize(1.06)
		end)
		button.SelectionLost:Connect(function()
			hovered = false
			resize(1)
		end)
		button.InputBegan:Connect(function(input)
			if input.KeyCode == Enum.KeyCode.ButtonA or input.KeyCode == Enum.KeyCode.Return then
				resize(0.94)
			end
		end)
		button.InputEnded:Connect(function(input)
			if input.KeyCode == Enum.KeyCode.ButtonA or input.KeyCode == Enum.KeyCode.Return then
				resize(if hovered then 1.06 else 1)
			end
		end)
		button.MouseButton1Down:Connect(function()
			resize(0.94)
		end)
		button.MouseButton1Up:Connect(function()
			resize(if hovered then 1.06 else 1)
		end)
	end
end

-- Gold call-to-action buttons sweep a shine across themselves every few seconds while on screen.
-- One shared loop serves every button; weak keys let destroyed buttons drop out.
local shiny: { [TextButton]: boolean } = setmetatable({}, { __mode = "k" }) :: any
local SHINE_INFO = TweenInfo.new(0.8, Enum.EasingStyle.Quad, Enum.EasingDirection.Out)

local function onScreen(object: GuiObject): boolean
	local node: Instance? = object
	while node do
		if node:IsA("GuiObject") and not node.Visible then
			return false
		elseif node:IsA("LayerCollector") then
			return node.Enabled
		end
		node = node.Parent
	end
	return false
end

task.spawn(function()
	while true do
		task.wait(3)
		for button in shiny do
			local gradient = button:FindFirstChildOfClass("UIGradient")
			if
				gradient
				and button:GetAttribute("Style") == "gold"
				and onScreen(button)
				and not VfxBudget.reducedMotion()
			then
				gradient.Offset = Vector2.new(0, -0.4)
				TweenService:Create(gradient, SHINE_INFO, { Offset = Vector2.new(0, 0.4) }):Play()
			end
		end
	end
end)

-- A rounded gradient button with a thick outline and press animation. `style` defaults from the legacy
-- BackgroundColor3 prop (gold / panelLight) so older call sites keep their look.
function Theme.button(props: Props?, parent: Instance?, style: ButtonStyle?): TextButton
	local button = Instance.new("TextButton")
	button.AutoButtonColor = false
	button.BorderSizePixel = 0
	button.FontFace = Theme.fonts.display
	button.TextSize = 20
	button.Selectable = true
	apply(button, props)
	Theme.corner(button, 8)
	Theme.stroke(button, nil, 2, 0)
	Theme.gradient(button, Theme.colors.accent, Theme.colors.accent)
	Theme.textStroke(button, nil, 2.5)
	local chosen: ButtonStyle = style
		or (
			if button.BackgroundColor3 == Theme.colors.gold
				then "gold"
				elseif button.BackgroundColor3 == Theme.colors.panelLight then "ghost"
				else "primary"
		)
	Theme.buttonStyle(button, chosen)
	Theme.hover(button, button)
	button.Parent = parent
	shiny[button] = true
	return button
end

-- A small rounded pill label with a gradient fill (Shards counter, rewards, stat values).
function Theme.chip(props: Props?, parent: Instance?, color: Color3?): TextLabel
	local label = Theme.text(props, parent)
	local tint = color or Theme.colors.accent
	label.BackgroundTransparency = 0
	label.BackgroundColor3 = Color3.new(1, 1, 1)
	Theme.corner(label, 12)
	Theme.gradient(label, tint, tint:Lerp(Theme.shade(tint), 0.4))
	Theme.stroke(label, Theme.shade(tint), 3, 0)
	return label
end

-- Turns a label into a Shards counter. The returned setter counts up to the new total, pops the label and floats
-- a "+N" above it; decreases (spending) snap straight to the new value. Reuses one floating label.
function Theme.shardCounter(label: TextLabel): (number) -> ()
	local shown = Instance.new("NumberValue")
	shown.Parent = label
	local scale = Instance.new("UIScale")
	scale.Parent = label
	local float = Theme.text(
		{ Size = UDim2.fromScale(1, 1), TextColor3 = Theme.colors.shard, TextSize = 20, Visible = false },
		label
	)
	local counting: Tween? = nil
	local rising: Tween? = nil
	local fading: Tween? = nil
	local target: number? = nil
	-- R133: written directly as well as on Changed. A NumberValue starts at 0, so setting 0 fired nothing and a
	-- new player's counter stayed blank (the unlabeled purple pill between HEROES and SHOP in the playtest).
	local function render(amount: number)
		label.Text = `✦ {commas(amount + 0.5)} Shards`
	end
	render(0)
	shown.Changed:Connect(render)
	return function(amount: number)
		if amount == target then
			return
		end
		local previous = target
		target = amount
		if counting then
			counting:Cancel()
		end
		if previous == nil or amount < previous then
			shown.Value = amount
			render(amount)
			return
		end
		local nextCount = TweenService:Create(shown, TweenInfo.new(0.4), { Value = amount })
		counting = nextCount
		nextCount:Play()
		scale.Scale = 1.18
		TweenService:Create(scale, TweenInfo.new(0.3, Enum.EasingStyle.Back), { Scale = 1 }):Play()
		if rising then
			rising:Cancel()
		end
		if fading then
			fading:Cancel()
		end
		float.Text = `+{amount - previous}`
		float.Visible = true
		float.TextTransparency = 0
		float.Position = UDim2.fromOffset(0, 20)
		local nextRise = TweenService:Create(float, TweenInfo.new(0.8), { Position = UDim2.fromOffset(0, -24) })
		local nextFade = TweenService:Create(float, TweenInfo.new(0.8), { TextTransparency = 1 })
		rising, fading = nextRise, nextFade
		nextRise:Play()
		nextFade:Play()
	end
end

export type Bar = {
	frame: Frame,
	fill: Frame,
	label: TextLabel,
	set: (fraction: number, text: string?) -> (),
}

-- A rounded progress bar with a glossy gradient fill that tweens to new values, and centred text.
function Theme.bar(props: Props?, color: Color3, parent: Instance?): Bar
	local frame = Theme.frame({ BackgroundTransparency = 0.3, BackgroundColor3 = Color3.fromRGB(10, 14, 20) }, nil)
	apply(frame, props)
	Theme.corner(frame, 8)
	local fill =
		Theme.frame({ BackgroundTransparency = 0, BackgroundColor3 = color, Size = UDim2.fromScale(1, 1) }, frame)
	fill.ClipsDescendants = true
	Theme.corner(fill, 8)
	Theme.gradient(fill, Color3.new(1, 1, 1), Color3.fromRGB(155, 180, 205))
	gloss(fill)
	local label = Theme.text({ Size = UDim2.fromScale(1, 1), TextSize = 13, ZIndex = 3 }, frame)
	Theme.textStroke(label, nil, 1.5)
	frame.Parent = parent
	local active: Tween? = nil
	local lastFraction = -1
	return {
		frame = frame,
		fill = fill,
		label = label,
		set = function(fraction: number, text: string?)
			local bounded = math.clamp(fraction, 0, 1)
			if bounded ~= lastFraction then
				lastFraction = bounded
				if active then
					active:Cancel()
				end
				local nextTween = TweenService:Create(fill, TweenInfo.new(0.16), { Size = UDim2.fromScale(bounded, 1) })
				active = nextTween
				nextTween:Play()
			end
			label.Text = text or ""
		end,
	}
end

return Theme
