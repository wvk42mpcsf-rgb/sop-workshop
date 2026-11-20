-- ChatPlacement (assistant, lane A, SOP Test v299, Oct 16 2026; v300 Oct 17). Look-only LocalScript.
-- v299: real client, PC: Roblox's chat window opens in the top-left corner, right over the game's Shop / Roll / Pass buttons,
-- and takes their clicks. On mouse + keyboard screens the chat window sits in the BOTTOM-left corner instead (Roblox's own
-- TextChatService.ChatWindowConfiguration alignment). Phones / tablets (the thumbstick lives bottom-left) and consoles keep
-- Roblox's default spot. While a game panel is open the chat is off (ReplicatedStorage.PanelHud).
-- v300 (real-client retest of v299: bottom-left, the chat's top edge sat on the SPECTATE button and grew over it on hover, and
-- the spectate panel's left arrow sat under it). Now, on PC:
--   * the chat window is made just short enough (Roblox's own HeightScale, 0.45 .. 1) that its top, with the input bar that
--     appears on hover, stays below the lowest lobby button (Spectate) with a margin; measured from the chat's own
--     AbsolutePosition / AbsoluteSize when Roblox gives them, else from Roblox's default chat size;
--   * while the Spectate panel is open (its arrows are at the bottom centre) the chat is also made just narrow enough
--     (WidthScale, 0.45 .. 1) to end left of the panel;
--   * if even the shortest / narrowest chat can't fit, it sits in the BOTTOM-RIGHT corner (same size rules, right of the
--     panel) instead.
-- Re-checked on any screen-size / device change, when the HUD or the Spectate panel opens / closes, and every 2 s.
-- v301 (real-client retest of v300: the chat window's real rect also has an invisible TABS row above the window, so
-- the fitted chat still reached the SPECTATE button and took its clicks). The SPECTATE button itself now lives at the
-- bottom centre (DeviceLayout v301), out of the chat's corner. Here: the tabs row (48 px) is counted in the chat's
-- height; the left column's buttons the chat must stay under are only the ones in the chat's own corner (SPECTATE is
-- no longer one of them); and the chat is never wider than the room left of (or, bottom-right, right of) SPECTATE.
-- v658 (Nov 3 2026): SPECTATE is back under the left icon column (DeviceLayout v658): it counts in buttonsBottom again
-- (the chat, tabs row included, stays below it) and the bottom-centre width cap is off.
local okTCS, TextChatService = pcall(function() return game:GetService("TextChatService") end)
if not okTCS or not TextChatService then return end
local UserInputService = game:GetService("UserInputService")
local GuiService = game:GetService("GuiService")
local Players = game:GetService("Players")
local RS = game:GetService("ReplicatedStorage")
local Workspace = game:GetService("Workspace")

local okDP, DP = pcall(function() return require(RS:WaitForChild("DeviceProfile", 10)) end)
local function isPC()
	if okDP and DP and DP.IsTouch ~= nil then return not DP.IsTouch and not DP.IsConsole end
	return UserInputService.KeyboardEnabled and UserInputService.MouseEnabled and not UserInputService.TouchEnabled
end

local cfg = TextChatService:FindFirstChildOfClass("ChatWindowConfiguration") or TextChatService:WaitForChild("ChatWindowConfiguration", 10)
if not cfg then return end
local bar = TextChatService:FindFirstChildOfClass("ChatInputBarConfiguration")
local base = { v = cfg.VerticalAlignment, h = cfg.HorizontalAlignment, hs = 1, ws = 1 }
pcall(function() base.hs = cfg.HeightScale end)
pcall(function() base.ws = cfg.WidthScale end)

local ChatPlacement = {}
ChatPlacement.MARGIN = 12        -- px between the chat (incl. its hover input bar) and the lowest lobby button
ChatPlacement.EDGE = 8           -- px Roblox keeps between the chat and the screen edge
ChatPlacement.BAR = 44           -- px of the input bar that appears under the window on hover / focus
ChatPlacement.TABS = 48          -- v301: px of the (invisible until hovered) channel tabs row above the window
ChatPlacement.MIN_HS = 0.45      -- shortest chat we'll use before moving it to the right
ChatPlacement.MIN_PX = 150       -- v658: fewer px of chat window than this on the left (under SPECTATE) -> the chat goes right
ChatPlacement.MIN_WS = 0.45      -- narrowest chat we'll use next to the Spectate panel
ChatPlacement.MIN_HOT_WS = 0.3   -- v307: narrowest chat we'll use beside the hotbar (a narrow chat beats one over slot 1)
ChatPlacement.DEFAULT_W = 0.4    -- Roblox's default chat window width as a share of the screen (used only if unmeasured)
ChatPlacement.DEFAULT_H = 0.3    -- Roblox's default chat window height as a share of the screen (used only if unmeasured)

local player = Players.LocalPlayer
local function viewport()
	local cam = Workspace.CurrentCamera
	return cam and cam.ViewportSize or Vector2.new(1280, 720)
end

-- y (screen pixels from the very top) of a ScreenGui's local y = 0: CoreUISafeInsets guis start under Roblox's top bar,
-- DeviceSafeInsets / IgnoreGuiInset ones at the top of the screen (the HUD: DeviceLayout notes)
local function guiTop(sg)
	local ok, top = pcall(function()
		if sg.IgnoreGuiInset then return 0 end
		local ins = sg.ScreenInsets
		if ins == Enum.ScreenInsets.DeviceSafeInsets or ins == Enum.ScreenInsets.None then return 0 end
		return GuiService:GetGuiInset().Y
	end)
	return ok and top or 0
end

local function shown(o, sg)
	local x = o
	while x and x ~= sg do
		if x:IsA("GuiObject") and not x.Visible then return false end
		x = x.Parent
	end
	return sg.Enabled
end

-- lowest bottom edge (screen y) of the lobby buttons the chat must stay under (HUD left column incl. SPECTATE)
function ChatPlacement.buttonsBottom(pg)
	local hud = pg and pg:FindFirstChild("HUD")
	if not (hud and hud:IsA("ScreenGui") and hud.Enabled) then return nil end
	local icons = hud:FindFirstChild("Icons")
	if not (icons and icons:IsA("GuiObject") and shown(icons, hud)) then return nil end
	local top = guiTop(hud)
	local low = nil
	-- v301: only buttons in the chat's corner (left of the widest chat); SPECTATE sits bottom-centre now
	local cornerR = ChatPlacement.EDGE + viewport().X * 0.8
	pcall(function() cornerR = ChatPlacement.EDGE + (select(1, ChatPlacement.fullSizeFn(viewport()))) end)
	for _, c in ipairs(icons:GetChildren()) do
		if c:IsA("GuiObject") and c.Visible and c.AbsoluteSize.Y > 1 and c.AbsolutePosition.X < cornerR then -- v658: SPECTATE is back in the left column, so it counts again
			local b = c.AbsolutePosition.Y + c.AbsoluteSize.Y + top
			if not low or b > low then low = b end
		end
	end
	return low
end

-- v301: the SPECTATE button's left / right edges (screen x) while the lobby HUD shows it, else nil
function ChatPlacement.spectateButton(pg)
	local hud = pg and pg:FindFirstChild("HUD")
	if not (hud and hud:IsA("ScreenGui") and hud.Enabled) then return nil end
	local icons = hud:FindFirstChild("Icons")
	local b = icons and icons:FindFirstChild("SpectateIconPanel")
	if not (b and b:IsA("GuiObject") and shown(b, hud) and b.AbsoluteSize.X > 1) then return nil end
	return { l = b.AbsolutePosition.X, r = b.AbsolutePosition.X + b.AbsoluteSize.X }
end

-- v307 (real Roblox app at 800x600, v306: the chat window, bottom-left, covered hotbar slot 1 in a round): the hotbar's
-- left / right edges (screen x) while our hotbar shows, else nil. The chat is made just narrow enough to end left of it.
function ChatPlacement.hotbar(pg)
	local bp = pg and pg:FindFirstChild("BackpackHUD")
	if not (bp and bp:IsA("ScreenGui") and bp.Enabled) then return nil end
	local hot = bp:FindFirstChild("Hotbar")
	if not (hot and hot:IsA("GuiObject") and shown(hot, bp) and hot.AbsoluteSize.X > 1) then return nil end
	return { l = hot.AbsolutePosition.X, r = hot.AbsolutePosition.X + hot.AbsoluteSize.X }
end

-- the Spectate panel's left / right edges (screen x) while it is open, else nil
local function spectatePanel(pg)
	local sp = pg and pg:FindFirstChild("SpectateGUI")
	if not (sp and sp:IsA("ScreenGui") and sp.Enabled) then return nil end
	local main = sp:FindFirstChild("Main")
	if not (main and main:IsA("GuiObject") and main.Visible) then return nil end
	local l, r = nil, nil
	for _, o in ipairs(main:GetDescendants()) do
		if o:IsA("GuiButton") and o.AbsoluteSize.X > 1 and shown(o, sp) then
			local a, b = o.AbsolutePosition.X, o.AbsolutePosition.X + o.AbsoluteSize.X
			if not l or a < l then l = a end
			if not r or b > r then r = b end
		end
	end
	if not l then l, r = main.AbsolutePosition.X, main.AbsolutePosition.X + main.AbsoluteSize.X end
	return { l = l, r = r }
end

-- the chat window's size in pixels at Height/WidthScale 1. Measured from Roblox's own AbsoluteSize only while both scales
-- are 1 (right after we change a scale Roblox may not have re-laid the window out yet), kept as a share of the screen, and
-- only if it looks like a chat window (5..60 % of the height, 15..80 % of the width); else Roblox's default share.
local measured = nil
local function fullSize(vp)
	if not measured then
		pcall(function()
			local sz = cfg.AbsoluteSize
			if typeof(sz) == "Vector2" and math.abs(cfg.HeightScale - 1) < 0.001 and math.abs(cfg.WidthScale - 1) < 0.001 then
				local fw, fh = sz.X / math.max(1, vp.X), sz.Y / math.max(1, vp.Y)
				if fh >= 0.05 and fh <= 0.6 and fw >= 0.15 and fw <= 0.8 then measured = { fw = fw, fh = fh } end
			end
		end)
	end
	local fw = measured and measured.fw or ChatPlacement.DEFAULT_W
	local fh = measured and measured.fh or ChatPlacement.DEFAULT_H
	return vp.X * fw, vp.Y * fh
end
ChatPlacement.fullSizeFn = fullSize

-- pure decision (also used by the tests): side ("left" / "right"), HeightScale, WidthScale
-- v658: rightBottom = lowest bottom (screen y) of our things on the right edge the chat must stay under on the right side
-- (the Quests tab); the left side also needs room for at least MIN_PX of chat window (real client at 800x600: Roblox draws
-- the window ~150 px tall whatever HeightScale says, so a "fitted" left chat still covered SPECTATE and took its clicks).
function ChatPlacement.decide(vp, buttonsBottom, panel, wFull, hFull, spect, hot, rightBottom)
	local hs = 1
	if buttonsBottom then
		local free = vp.Y - ChatPlacement.EDGE - ChatPlacement.BAR - ChatPlacement.TABS - (buttonsBottom + ChatPlacement.MARGIN)
		hs = math.min(1, free / math.max(1, hFull))
	end
	local ws, side = 1, "left"
	if panel then
		local wl = math.min(1, (panel.l - ChatPlacement.MARGIN - ChatPlacement.EDGE) / math.max(1, wFull))
		local wr = math.min(1, (vp.X - panel.r - ChatPlacement.MARGIN - ChatPlacement.EDGE) / math.max(1, wFull))
		if wl >= ChatPlacement.MIN_WS then ws = wl
		else side, ws, hs = "right", wr, 1 end -- (no lobby buttons on the right)
	end
	if side == "left" and (hs < ChatPlacement.MIN_HS or (buttonsBottom and hs * hFull < ChatPlacement.MIN_PX)) then
		side, hs = "right", 1
		-- v658: on the right, beside an open Spectate panel: only the room right of it (was: the left side's width)
		if panel then ws = math.min(1, (vp.X - panel.r - ChatPlacement.MARGIN - ChatPlacement.EDGE) / math.max(1, wFull)) end
	end
	if side == "right" and rightBottom then -- v658: stay under the Quests tab on the right edge
		local freeR = vp.Y - ChatPlacement.EDGE - ChatPlacement.BAR - ChatPlacement.TABS - (rightBottom + ChatPlacement.MARGIN)
		hs = math.max(ChatPlacement.MIN_HS, math.min(hs, freeR / math.max(1, hFull)))
	end
	-- v301: never as wide as the SPECTATE button (bottom-centre): end MARGIN px before it on the chat's side
	-- (v658: SPECTATE is back in the left column; apply() passes spect = nil, kept for the tests)
	if spect then
		local room = side == "left" and (spect.l - ChatPlacement.MARGIN - ChatPlacement.EDGE) or (vp.X - spect.r - ChatPlacement.MARGIN - ChatPlacement.EDGE)
		ws = math.min(ws, room / math.max(1, wFull))
	end
	-- v307: in a round, never over the hotbar (bottom-centre): end MARGIN px before its first / last slot
	if hot then
		local room = side == "left" and (hot.l - ChatPlacement.MARGIN - ChatPlacement.EDGE) or (vp.X - hot.r - ChatPlacement.MARGIN - ChatPlacement.EDGE)
		ws = math.min(ws, room / math.max(1, wFull))
		ws = math.max(ws, ChatPlacement.MIN_HOT_WS)
	else
		ws = math.max(ws, ChatPlacement.MIN_WS)
	end
	return side, math.floor(hs * 100) / 100, math.floor(ws * 100) / 100
end

-- v658: the Quests tab's bottom edge (screen y) while it shows on the right edge, else nil
function ChatPlacement.rightBottom(pg)
	local q = pg and pg:FindFirstChild("QuestsGUI")
	if not (q and q:IsA("ScreenGui") and q.Enabled) then return nil end
	local c = q:FindFirstChild("Container")
	if not (c and c:IsA("GuiObject") and shown(c, q) and c.AbsoluteSize.Y > 1) then return nil end
	local vp = viewport()
	if c.AbsolutePosition.X >= vp.X or c.AbsolutePosition.X + c.AbsoluteSize.X < vp.X * 0.5 then return nil end
	return c.AbsolutePosition.Y + c.AbsoluteSize.Y + guiTop(q)
end

local function apply()
	pcall(function()
		if not isPC() then
			cfg.HorizontalAlignment = base.h
			cfg.VerticalAlignment = base.v
			pcall(function() cfg.HeightScale = base.hs end)
			pcall(function() cfg.WidthScale = base.ws end)
			return
		end
		local pg = player and player:FindFirstChildOfClass("PlayerGui")
		local vp = viewport()
		local wFull, hFull = fullSize(vp)
		local bb, panel, spb = ChatPlacement.buttonsBottom(pg), spectatePanel(pg), nil -- v658: SPECTATE is in the left column again (counted in bb), no bottom-centre width cap
		local hot = ChatPlacement.hotbar(pg)
		local side, hs, ws = ChatPlacement.decide(vp, bb, panel, wFull, hFull, spb, hot, ChatPlacement.rightBottom(pg))
		-- (what was measured, for anyone checking a live client: an attribute on Roblox's own chat config, this device only)
		pcall(function() cfg:SetAttribute("SOPChatFit", string.format("%s hs=%.2f ws=%.2f btnBottom=%s panel=%s full=%dx%d vp=%dx%d",
			side, hs, ws, tostring(bb and math.floor(bb)), panel and (math.floor(panel.l) .. "-" .. math.floor(panel.r)) or "-", wFull, hFull, vp.X, vp.Y)) end)
		cfg.VerticalAlignment = Enum.VerticalAlignment.Bottom
		cfg.HorizontalAlignment = side == "right" and Enum.HorizontalAlignment.Right or Enum.HorizontalAlignment.Left
		pcall(function() if math.abs(cfg.HeightScale - hs) > 0.005 then cfg.HeightScale = hs end end)
		pcall(function() if math.abs(cfg.WidthScale - ws) > 0.005 then cfg.WidthScale = ws end end)
	end)
end
apply()
if okDP and DP and DP.Changed then DP.Changed:Connect(function() task.defer(apply) end)
else UserInputService.LastInputTypeChanged:Connect(function() task.defer(apply) end) end
pcall(function()
	local cam = Workspace.CurrentCamera
	if cam then cam:GetPropertyChangedSignal("ViewportSize"):Connect(function() task.defer(apply) end) end
end)
task.spawn(function()
	local pg = player and player:WaitForChild("PlayerGui", 30)
	if not pg then return end
	local function watch(name)
		task.spawn(function()
			local g = pg:WaitForChild(name, 30)
			if g and g:IsA("ScreenGui") then g:GetPropertyChangedSignal("Enabled"):Connect(function() task.defer(apply) end) end
		end)
	end
	watch("SpectateGUI") watch("HUD") watch("QuestsGUI")
	-- v307: the hotbar shows / hides with your items: re-fit the chat right then (not only on the 2 s check)
	task.spawn(function()
		while true do
			local g = pg:FindFirstChild("BackpackHUD")
			local hot = g and g:FindFirstChild("Hotbar")
			if hot and hot:IsA("GuiObject") then
				hot:GetPropertyChangedSignal("Visible"):Connect(function() task.defer(apply) end)
				task.defer(apply)
				repeat task.wait(1) until hot.Parent == nil or g.Parent == nil -- (a new life builds a new hotbar)
			else
				task.wait(1)
			end
		end
	end)
	task.wait(1)
	apply()
	while true do
		task.wait(2)
		apply()
	end
end)
