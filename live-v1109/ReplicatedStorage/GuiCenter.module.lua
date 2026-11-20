-- GuiCenter (assistant, Nov 11 2026, task d36691c9; switch ReplicatedStorage.GuiCenterNov11)
-- ONE rule for where SOP's UI goes, shared by every screen (rules + sources: files/game/GUI_CENTER_RULES.md):
--   * a centred thing is centred on the SCREEN (not on the area under the top bar), within 1 px;
--   * it stays clear of Roblox's top bar, the notch and the home bar on BOTH sides (symmetric area), so being
--     centred and being clear never fight: if it is taller/wider than that area it is scaled down, never pushed off-centre;
--   * one size rule: design size x clamp(min(areaW / designW, areaH / designH), 0.3, cap), cap 1 on phones (never
--     bigger than designed), PanelBoost on tablets, 1..1.35 with screen height on PC, 1.45 on console;
--   * positions are measured from what the engine actually drew (AbsolutePosition/AbsoluteSize), not guessed.
-- AbsolutePosition is measured from the bottom-left of the top bar (CoreUISafeInsets origin) whatever IgnoreGuiInset
-- says (DevForum 3771408), so GC.drawn() adds GuiService:GetGuiInset() to report SCREEN pixels.
local RS = game:GetService("ReplicatedStorage")
local GuiService = game:GetService("GuiService")
local GC = {}

function GC.on()
	local b = RS:FindFirstChild("GuiCenterNov11")
	return b ~= nil and b:IsA("BoolValue") and b.Value == true
end

local DP = nil
pcall(function()
	local m = RS:WaitForChild("DeviceProfile", 10)
	if m then local ok, r = pcall(require, m) if ok and type(r) == "table" then DP = r end end
end)
GC.DP = DP

function GC.viewport()
	local cam = workspace.CurrentCamera
	if cam and cam.ViewportSize.X > 2 then return cam.ViewportSize end
	return (DP and DP.Viewport) or Vector2.new(1280, 720)
end

function GC.safe()
	local s = (DP and DP.Safe) or {}
	return { Left = s.Left or 0, Top = s.Top or 0, Right = s.Right or 0, Bottom = s.Bottom or 0 }
end

-- bottom edge of Roblox's top bar in screen px (58 on the current top bar; TopbarInset can read 0 on the first frame)
function GC.topbar()
	local y = (DP and DP.TopInset) or 58
	pcall(function() local tl = GuiService:GetGuiInset() if tl and tl.Y > 0 then y = math.max(y, tl.Y) end end)
	pcall(function() local r = GuiService.TopbarInset if r and r.Height > 0 then y = math.max(y, r.Max.Y) end end)
	return y
end

function GC.margin()
	if DP and DP.IsPhone then return math.max(6, DP.Margin or 6) end
	if DP and DP.IsConsole then return DP.Margin or 54 end
	return 16
end

-- shrink any box to the biggest box centred on the screen that still fits inside it
function GC.symmetric(left, top, right, bottom, vp)
	vp = vp or GC.viewport()
	local cx, cy = vp.X / 2, vp.Y / 2
	local hw = math.max(0, math.min(cx - left, right - cx))
	local hh = math.max(0, math.min(cy - top, bottom - cy))
	return cx - hw, cy - hh, cx + hw, cy + hh
end

-- the area a centred panel may use, screen px
function GC.area(m)
	local vp = GC.viewport()
	local s = GC.safe()
	m = m or GC.margin()
	local mx = (DP and DP.IsConsole) and math.max(m, math.floor(vp.X * 0.05)) or m
	local l, t, r, b = s.Left + mx, math.max(s.Top, GC.topbar()) + m, vp.X - s.Right - mx, vp.Y - s.Bottom - m - ((DP and DP.IsConsole) and 56 or 0)
	l, t, r, b = GC.symmetric(l, t, r, b, vp)
	return { left = l, top = t, right = r, bottom = b, w = r - l, h = b - t, cx = vp.X / 2, cy = vp.Y / 2 }
end

function GC.cap()
	if DP and DP.IsConsole then return 1.45 end
	if DP and DP.IsPhone then return 1 end
	if DP and DP.IsTablet then return DP.PanelBoost or 1 end
	return math.clamp(GC.viewport().Y / 1080, 1, 1.35)
end

-- the one size rule
function GC.fit(designW, designH, m)
	local a = GC.area(m)
	return math.clamp(math.min(a.w / math.max(1, designW), a.h / math.max(1, designH)), 0.3, GC.cap())
end

-- union of what is DRAWN under root (root itself included when includeSelf), clipped like the engine clips,
-- shadows/drops left out; SCREEN px; nil when nothing is drawn
local function isDrawn(o)
	if o.BackgroundTransparency < 0.95 then return true end
	if (o:IsA("ImageLabel") or o:IsA("ImageButton")) and o.Image ~= "" and o.ImageTransparency < 0.95 then return true end
	if (o:IsA("TextLabel") or o:IsA("TextButton") or o:IsA("TextBox")) and o.Text ~= "" and o.TextTransparency < 0.9 then return true end
	if o:IsA("ViewportFrame") or o:IsA("VideoFrame") then return true end
	return false
end
local function skipName(o)
	local nm = string.lower(o.Name)
	return string.find(nm, "shadow", 1, true) ~= nil or string.find(nm, "drop", 1, true) ~= nil
end
-- body = true: the panel's BODY only — pieces narrower than 30 % of the widest piece AND shorter than half the tallest (corner X
-- buttons, badges, sparkles hanging over an edge) do not count, so a close button on one corner does not pull the panel
-- off-centre (pro rule: centre the panel, let the badge overhang)
function GC.drawn(root, includeSelf, body)
	local rects = {}
	local function add(c, cx0, cy0, cx1, cy1)
		local p, sz = c.AbsolutePosition, c.AbsoluteSize
		local ax0, ay0 = math.max(p.X, cx0), math.max(p.Y, cy0)
		local ax1, ay1 = math.min(p.X + sz.X, cx1), math.min(p.Y + sz.Y, cy1)
		if ax1 - ax0 >= 2 and ay1 - ay0 >= 2 and isDrawn(c) then
			table.insert(rects, { ax0, ay0, ax1, ay1 })
		end
		if c.ClipsDescendants or c:IsA("ScrollingFrame") then
			return math.max(cx0, p.X), math.max(cy0, p.Y), math.min(cx1, p.X + sz.X), math.min(cy1, p.Y + sz.Y)
		end
		return cx0, cy0, cx1, cy1
	end
	local function walk(o, cx0, cy0, cx1, cy1)
		for _, c in ipairs(o:GetChildren()) do
			if c:IsA("GuiObject") and c.Visible and not skipName(c) then
				local a, b, cc, d = add(c, cx0, cy0, cx1, cy1)
				walk(c, a, b, cc, d)
			end
		end
	end
	local H = math.huge
	if includeSelf and root:IsA("GuiObject") then
		local a, b, c, d = add(root, -H, -H, H, H)
		walk(root, a, b, c, d)
	else
		walk(root, -H, -H, H, H)
	end
	if #rects == 0 then return nil end
	local mw, mh = 0, 0
	for _, r in ipairs(rects) do mw, mh = math.max(mw, r[3] - r[1]), math.max(mh, r[4] - r[2]) end
	local x0, y0, x1, y1 = math.huge, math.huge, -math.huge, -math.huge
	for _, r in ipairs(rects) do
		if not body or (r[3] - r[1]) >= mw * 0.3 or (r[4] - r[2]) >= mh * 0.5 then
			x0, y0, x1, y1 = math.min(x0, r[1]), math.min(y0, r[2]), math.max(x1, r[3]), math.max(y1, r[4])
		end
	end
	local tl = Vector2.new(0, 0)
	pcall(function() tl = GuiService:GetGuiInset() end)
	return { x0 = x0 + tl.X, y0 = y0 + tl.Y, x1 = x1 + tl.X, y1 = y1 + tl.Y }
end

return GC
