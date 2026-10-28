--!strict
-- Visual language for Starshard's UI. Every screen builds from these constructors so the look stays consistent and
-- no screen copies property blocks.
-- codex/ui-overhaul-r1 (tester: "the ui needs MAJOR improvements"): one shared token set, Shared/Visual/UiTheme
-- (colours, fonts, radius, strokes, spacing, text sizes; Lune-tested for contrast and the phone text floor). The
-- chunky cartoon look (LuckiestGuy / FredokaOne, glossy highlights, thick outlines, the gold shine loop) is replaced
-- by flat slate panels with a 1 px cool outline, bold Gotham / Builder Sans type, one gold call to action and bright
-- flat bars with a damage-trail chip. API unchanged for CharacterSelect / Hud / Shop. Hover/press, bars and the Shards
-- counter snap instead of tweening under Roblox's Reduced Motion (through Vfx/VfxBudget). Built-in fonts only.

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")

local Config = require(ReplicatedStorage.Shared.Config)
local MotionPolicy = require(ReplicatedStorage.Shared.Logic.MotionPolicy)
local Palette = require(ReplicatedStorage.Shared.Visual.Palette)
local UiTheme = require(ReplicatedStorage.Shared.Visual.UiTheme)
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

local c = UiTheme.colors

Theme.colors = table.freeze({
	ink = rgb(c.ink),
	panel = rgb(c.panel),
	panelLight = rgb(c.raised),
	selected = rgb(c.selected),
	stroke = rgb(c.line),
	line = rgb(c.line),
	accent = rgb(c.cyan),
	text = rgb(c.text),
	textDim = rgb(c.textDim),
	textOnLight = rgb(c.textOnLight), -- text on gold / cyan / green fills
	good = rgb(c.good),
	bad = rgb(c.danger),
	health = rgb(c.health),
	healthMid = rgb(c.healthMid),
	healthLow = rgb(c.healthLow),
	trail = rgb(c.trail),
	guard = rgb(c.guard),
	evasive = rgb(c.evasive),
	surge = rgb(c.surge),
	surgeHi = rgb(c.surgeHi),
	drain = rgb(c.drain),
	surgeText = rgb(c.surgeText), -- Surge wording on slate panels
	shard = rgb(c.shard),
	gold = rgb(c.gold),
	goldText = rgb(c.goldText), -- R307: small gold wording
	cooldown = rgb(c.cooldown),
	combo = Color3.fromRGB(255, 200, 60),
	comboDeep = Color3.fromRGB(255, 120, 40),
})

local function font(name: string): Font
	local item = (Enum.Font :: any)[name]
	return Font.fromEnum(item)
end

Theme.fonts = table.freeze({
	display = font(UiTheme.fonts.display),
	heading = font(UiTheme.fonts.heading),
	body = font(UiTheme.fonts.body),
	ui = font(UiTheme.fonts.ui),
	number = font(UiTheme.fonts.number),
})

Theme.radius = UiTheme.radius
Theme.space = UiTheme.space
Theme.textSizes = UiTheme.text
Theme.alpha = UiTheme.alpha
Theme.strokes = UiTheme.stroke

-- Text size for a role after a layout scale, floored at UiTheme.MIN_TEXT (phones).
function Theme.size(role: UiTheme.TextRole, scale: number?): number
	return UiTheme.textSize(role, scale)
end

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

-- "#RRGGBB" for RichText colour tags.
function Theme.hex(color: Color3): string
	return "#" .. color:ToHex()
end

function Theme.gradient(parent: Instance, top: Color3, bottom: Color3, rotation: number?): UIGradient
	local gradient = Instance.new("UIGradient")
	gradient.Color = ColorSequence.new(top, bottom)
	gradient.Rotation = rotation or 90
	gradient.Parent = parent
	return gradient
end

-- A darker version of a colour (pressed fills, outlines on bright chips).
function Theme.shade(color: Color3): Color3
	return color:Lerp(Theme.colors.ink, 0.55)
end

function Theme.corner(parent: Instance, radius: number?): UICorner
	local corner = Instance.new("UICorner")
	corner.CornerRadius = UDim.new(0, radius or UiTheme.radius.lg)
	corner.Parent = parent
	return corner
end

function Theme.stroke(parent: Instance, color: Color3?, thickness: number?, transparency: number?): UIStroke
	local stroke = Instance.new("UIStroke")
	stroke.Color = color or Theme.colors.line
	stroke.Thickness = thickness or UiTheme.stroke.hair
	stroke.Transparency = transparency or 0
	stroke.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
	stroke.Parent = parent
	return stroke
end

-- A soft dark outline around text so labels floating over the arena stay readable; follows TextTransparency.
function Theme.textStroke(parent: Instance, color: Color3?, thickness: number?): UIStroke
	local existing = parent:FindFirstChild("TextOutline")
	local stroke = if existing and existing:IsA("UIStroke") then existing else Instance.new("UIStroke")
	local base = 0.35
	if not existing and (parent:IsA("TextLabel") or parent:IsA("TextButton")) then
		local textObject = parent
		stroke.Transparency = math.max(base, textObject.TextTransparency)
		textObject:GetPropertyChangedSignal("TextTransparency"):Connect(function()
			stroke.Transparency = math.max(base, textObject.TextTransparency)
		end)
	end
	stroke.Name = "TextOutline"
	stroke.Color = color or Theme.colors.ink
	stroke.Thickness = thickness or 1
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

-- A panel: flat slate (a 4% top lift, no gloss), 8 px corners, a 1 px cool outline.
function Theme.panel(props: Props?, parent: Instance?): Frame
	local frame = Theme.frame({
		BackgroundTransparency = UiTheme.alpha.panel,
		BackgroundColor3 = Color3.new(1, 1, 1),
	}, nil)
	apply(frame, props)
	Theme.corner(frame, UiTheme.radius.lg)
	Theme.gradient(frame, Theme.colors.panel:Lerp(Theme.colors.panelLight, 0.35), Theme.colors.panel)
	Theme.stroke(frame, Theme.colors.line, UiTheme.stroke.hair, 0)
	frame.Parent = parent
	return frame
end

-- A thin accent strip along a panel's top edge (section headers, the selected card).
function Theme.accentBar(parent: Instance, color: Color3?, height: number?): Frame
	local bar = Theme.frame({
		Name = "AccentBar",
		BackgroundTransparency = 0,
		BackgroundColor3 = color or Theme.colors.gold,
		Size = UDim2.new(1, 0, 0, height or 3),
		ZIndex = 4,
	}, parent)
	Theme.corner(bar, 2)
	return bar
end

function Theme.text(props: Props?, parent: Instance?): TextLabel
	local label = Instance.new("TextLabel")
	label.BackgroundTransparency = 1
	label.BorderSizePixel = 0
	label.FontFace = Theme.fonts.body
	label.TextColor3 = Theme.colors.text
	label.TextSize = UiTheme.text.label
	label.Text = ""
	apply(label, props)
	Theme.textStroke(label, nil, 1)
	label.Parent = parent
	return label
end

export type ButtonStyle = "primary" | "gold" | "coral" | "ghost"

-- Restyles a Theme.button: a flat fill with a slightly darker foot, a thin outline, no text outline on bright fills.
-- graphics-r1 MUST FIX: the colour lives in BackgroundColor3 and the UIGradient is a grey shade (UiTheme.buttonShade),
-- because a button's UIGradient also multiplies its text: v26's coloured gradient made ghost text dark-on-dark.
function Theme.buttonStyle(button: TextButton, style: ButtonStyle)
	local ghost = style == "ghost"
	-- R295: the colours come from UiTheme.buttonColors, the same function the contrast spec checks.
	local drawn = UiTheme.buttonColors(style)
	local color = rgb(drawn.fill)
	button:SetAttribute("Style", style)
	button.BackgroundColor3 = color
	-- Pale text only on ghost (raised slate); every bright fill carries slate text (Palette.buttonText).
	local light = not ghost
	button.TextColor3 = rgb(drawn.text)
	local outline = button:FindFirstChild("TextOutline")
	if outline and outline:IsA("UIStroke") then
		outline.Color = Theme.colors.ink
		outline.Thickness = if light then 0 else 1
	end
	local gradient = button:FindFirstChildOfClass("UIGradient")
	if gradient then
		local keys = {}
		for _, key in UiTheme.buttonShade do
			table.insert(keys, ColorSequenceKeypoint.new(key[1], Color3.new(key[2], key[2], key[2])))
		end
		gradient.Color = ColorSequence.new(keys)
		-- R274 MUST FIX: ghost buttons are flat (no gradient at all), so nothing can multiply their pale text.
		gradient.Enabled = not ghost
	end
	local stroke = button:FindFirstChildOfClass("UIStroke")
	if stroke then
		stroke.Color = if light then color:Lerp(Color3.new(1, 1, 1), 0.3) else rgb(UiTheme.ghost.stroke)
		stroke.Thickness = if ghost then UiTheme.ghost.strokeThickness else UiTheme.stroke.hair
		stroke.Transparency = if ghost then UiTheme.ghost.strokeTransparency else 0
	end
end

-- R232: the scale every ancestor UIScale applies right now, and the worst a Polish.menu pop ("MenuPop") can still
-- shrink it to (Config.Ui.MenuPop) relative to now.
local function outerScale(object: GuiObject): (number, number)
	local now, chain = 1, 1
	local node = object.Parent
	while node and not node:IsA("LayerCollector") do
		for _, child in node:GetChildren() do
			if child:IsA("UIScale") then
				now *= child.Scale
				if child.Name == "MenuPop" then
					chain *= math.min(1, Config.Ui.MenuPop / math.max(child.Scale, 1e-3))
				end
			end
		end
		node = node.Parent
	end
	return now, chain
end

-- Hover grows, press squashes, release pops back; gamepad selection counts as hover.
-- R232 MUST FIX: the press squash is MotionPolicy.pressScale, so the pressed target (its AbsoluteSize = its input
-- hit area) never drops under Config.Ui.MinTouch, including mid menu pop. Big buttons keep the full 0.94 squash.
function Theme.hover(object: GuiObject, button: GuiButton?)
	local scale = Instance.new("UIScale")
	scale.Parent = object
	local function pressed(): number
		local own = math.max(scale.Scale, 1e-3)
		local size = object.AbsoluteSize
		local restPx = math.min(size.X, size.Y) / own
		local _, chain = outerScale(object)
		return MotionPolicy.pressScale(restPx, chain, Config.Ui.MinTouch, Config.Ui.PressSquash)
	end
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
		-- R240: a shrinking tween never overshoots below its guarded destination (MotionPolicy.resizeEase)
		local style = if MotionPolicy.resizeEase(scale.Scale, amount) == "Quad"
			then Enum.EasingStyle.Quad
			else Enum.EasingStyle.Back
		local nextTween =
			TweenService:Create(scale, TweenInfo.new(0.18, style, Enum.EasingDirection.Out), { Scale = amount })
		active = nextTween
		nextTween:Play()
	end
	object.MouseEnter:Connect(function()
		hovered = true
		resize(1.04)
	end)
	object.MouseLeave:Connect(function()
		hovered = false
		resize(1)
	end)
	if button then
		button.SelectionGained:Connect(function()
			hovered = true
			resize(1.04)
		end)
		button.SelectionLost:Connect(function()
			hovered = false
			resize(1)
		end)
		button.InputBegan:Connect(function(input)
			if input.KeyCode == Enum.KeyCode.ButtonA or input.KeyCode == Enum.KeyCode.Return then
				resize(pressed())
			end
		end)
		button.InputEnded:Connect(function(input)
			if input.KeyCode == Enum.KeyCode.ButtonA or input.KeyCode == Enum.KeyCode.Return then
				resize(if hovered then 1.04 else 1)
			end
		end)
		button.MouseButton1Down:Connect(function()
			resize(pressed())
		end)
		button.MouseButton1Up:Connect(function()
			resize(if hovered then 1.04 else 1)
		end)
	end
end

-- A flat rounded button with a 1 px outline and press animation. `style` defaults from the legacy
-- BackgroundColor3 prop (gold / panelLight) so older call sites keep their look.
function Theme.button(props: Props?, parent: Instance?, style: ButtonStyle?): TextButton
	local button = Instance.new("TextButton")
	button.AutoButtonColor = false
	button.BorderSizePixel = 0
	button.FontFace = Theme.fonts.ui
	button.TextSize = UiTheme.text.label
	button.Selectable = true
	apply(button, props)
	Theme.corner(button, UiTheme.radius.md)
	Theme.stroke(button, nil, UiTheme.stroke.hair, 0)
	Theme.gradient(button, Theme.colors.accent, Theme.colors.accent)
	Theme.textStroke(button, nil, 1)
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
	return button
end

-- A small rounded pill label: a dark tinted fill with tinted text and outline (Shards counter, role tags).
function Theme.chip(props: Props?, parent: Instance?, color: Color3?): TextLabel
	local label = Theme.text(props, parent)
	local tint = color or Theme.colors.accent
	label.BackgroundTransparency = 0
	label.BackgroundColor3 = Theme.colors.panel:Lerp(tint, 0.18)
	label.FontFace = Theme.fonts.ui
	label.TextColor3 = Theme.colors.panel:Lerp(tint, 0.85):Lerp(Color3.new(1, 1, 1), 0.25)
	Theme.corner(label, UiTheme.radius.md)
	Theme.stroke(label, tint, UiTheme.stroke.hair, 0.2)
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
		{ Size = UDim2.fromScale(1, 1), TextColor3 = Theme.colors.shard, TextSize = 18, Visible = false },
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
		if VfxBudget.reducedMotion() then
			-- codex/ui-overhaul-r1: Reduced Motion: no count-up, pop or float, just the new total
			shown.Value = amount
			render(amount)
			return
		end
		local nextCount = TweenService:Create(shown, TweenInfo.new(0.4), { Value = amount })
		counting = nextCount
		nextCount:Play()
		scale.Scale = 1.1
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
	trail: Frame?, -- codex/ui-overhaul-r1: the damage chip behind the fill (opts.trail)
	setTrail: (fraction: number) -> (),
	setColor: (color: Color3) -> (),
}

export type BarOptions = { trail: boolean?, ticks: number?, radius: number? }

-- A flat progress bar on a dark track: optional damage-trail chip and quarter ticks, centred text. The fill tweens
-- to new values (snaps under Reduced Motion).
function Theme.bar(props: Props?, color: Color3, parent: Instance?, options: BarOptions?): Bar
	local opts: BarOptions = options or {}
	local radius = opts.radius or UiTheme.radius.sm
	local frame = Theme.frame({
		BackgroundTransparency = UiTheme.alpha.track,
		BackgroundColor3 = Theme.colors.ink,
	}, nil)
	apply(frame, props)
	frame.ClipsDescendants = false
	Theme.corner(frame, radius)
	Theme.stroke(frame, Theme.colors.ink, UiTheme.stroke.hair, 0.1)
	local trail: Frame? = nil
	if opts.trail then
		local chip = Theme.frame({
			Name = "Trail",
			BackgroundTransparency = 0,
			BackgroundColor3 = Theme.colors.trail,
			Size = UDim2.fromScale(1, 1),
			ZIndex = 1,
		}, frame)
		Theme.corner(chip, radius)
		trail = chip
	end
	local fill = Theme.frame({
		Name = "Fill",
		BackgroundTransparency = 0,
		BackgroundColor3 = color,
		Size = UDim2.fromScale(1, 1),
		ZIndex = 2,
	}, frame)
	Theme.corner(fill, radius)
	Theme.gradient(fill, Color3.new(1, 1, 1), Color3.fromRGB(205, 215, 225))
	local ticks = opts.ticks or 0
	for i = 1, ticks - 1 do
		Theme.frame({
			Name = "Tick",
			BackgroundTransparency = 0.55,
			BackgroundColor3 = Theme.colors.ink,
			AnchorPoint = Vector2.new(0.5, 0),
			Position = UDim2.fromScale(i / ticks, 0),
			Size = UDim2.new(0, 2, 1, 0),
			ZIndex = 3,
		}, frame)
	end
	local label = Theme.text({
		Size = UDim2.fromScale(1, 1),
		TextSize = UiTheme.text.caption,
		FontFace = Theme.fonts.ui,
		ZIndex = 4,
	}, frame)
	Theme.textStroke(label, nil, 1.5)
	frame.Parent = parent
	local active: Tween? = nil
	local lastFraction = -1
	return {
		frame = frame,
		fill = fill,
		label = label,
		trail = trail,
		set = function(fraction: number, text: string?)
			local bounded = math.clamp(fraction, 0, 1)
			if bounded ~= lastFraction then
				lastFraction = bounded
				if active then
					active:Cancel()
					active = nil
				end
				if VfxBudget.reducedMotion() then
					fill.Size = UDim2.fromScale(bounded, 1)
				else
					local nextTween =
						TweenService:Create(fill, TweenInfo.new(0.12), { Size = UDim2.fromScale(bounded, 1) })
					active = nextTween
					nextTween:Play()
				end
			end
			-- r309-polish-2 (R355 #7): the HUD calls these every frame, so write only on change.
			local nextText = text or ""
			if label.Text ~= nextText then
				label.Text = nextText
			end
		end,
		setTrail = function(fraction: number)
			if trail then
				local size = UDim2.fromScale(math.clamp(fraction, 0, 1), 1)
				if trail.Size ~= size then
					trail.Size = size
				end
			end
		end,
		setColor = function(next: Color3)
			if fill.BackgroundColor3 ~= next then
				fill.BackgroundColor3 = next
			end
		end,
	}
end

return Theme
