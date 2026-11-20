-- SOPRigView (assistant, Nov 11 2026, POLISH_NOV11 blur fix): the shared setup for the blessing rig previews (3D models in a ViewportFrame).
-- What was wrong (measured on the real client and in his Nov 8 screenshot, see files/game/POLISH_NOV11.md):
--  1. SCALING: a ViewportFrame is drawn at 1 pixel per UI point. On a phone the menus are shrunk by a UIScale (0.64 on an iPhone 15), so the
--     preview landed at a fractional position and size (e.g. 432.4,142.4 / 128.5x196.6). The finished 3D picture was then re-sampled onto that
--     fractional rectangle, which smears every pixel into its neighbours on top of the phone's own 3x stretch. snap() keeps the preview on whole
--     points, so each rendered pixel lands exactly on the screen's pixel grid.
--  2. FRAMING: the camera distance only looked at the rig's height, so on the narrow phone stage the arms / wings / fists of 13 of the 17 rigs
--     went past the edge (clipped) when the rig turned. camRel() fits height AND the turning width to the box's real shape.
--  3. LIGHTING: very high ambient (200,212,232) plus a white light from behind-left left the front of every rig flat (no shading), which reads as
--     mush at low pixel counts. light() lights the rig from the front-left with lower ambient (+20% local contrast, measured).
-- SWITCH: ReplicatedStorage.PolishNov11 (BoolValue). false = the old preview exactly. ROLLBACK: set it false, or delete this module.
local RS = game:GetService("ReplicatedStorage")
local M = {}
M.AMBIENT = Color3.fromRGB(150, 156, 170)
M.LIGHT = Color3.fromRGB(235, 232, 225)
M.DIR = Vector3.new(-0.5, -0.8, 1)
M.FILL = 0.92 -- the rig's height / turning width fills 92% of the box (6% margin top+bottom)
function M.on()
	local v = RS:FindFirstChild("PolishNov11")
	return v ~= nil and v:IsA("BoolValue") and v.Value == true
end
function M.light(vf)
	vf.Ambient = M.AMBIENT
	vf.LightColor = M.LIGHT
	vf.LightDirection = M.DIR
end
-- extents of a model that is already pivoted so its bounding-box centre is the turning centre (bcf = model:GetBoundingBox())
function M.extents(model, bcf)
	local c = bcf.Position
	local pts = {}
	local ymin, ymax, r = math.huge, -math.huge, 0
	for _, d in ipairs(model:GetDescendants()) do
		if d:IsA("BasePart") and d.Transparency < 0.99 and d.Name ~= "HumanoidRootPart" then
			local h = d.Size / 2
			for _, sx in ipairs({ -1, 1 }) do for _, sy in ipairs({ -1, 1 }) do for _, sz in ipairs({ -1, 1 }) do
				local p = d.CFrame:PointToWorldSpace(Vector3.new(h.X * sx, h.Y * sy, h.Z * sz)) - c
				if p.Y < ymin then ymin = p.Y end
				if p.Y > ymax then ymax = p.Y end
				local rr = math.sqrt(p.X * p.X + p.Z * p.Z)
				if rr > r then r = rr end
				table.insert(pts, { rr, p.Y })
			end end end
		end
	end
	if ymin == math.huge then return nil end
	local mid = (ymin + ymax) / 2
	for _, q in ipairs(pts) do q[2] = math.abs(q[2] - mid) end
	return { ymin = ymin, ymax = ymax, h = ymax - ymin, mid = mid, r = r, pts = pts }
end
-- the preview camera (relative to the stage origin) so the whole turning rig fits a box of this aspect (width / height)
function M.camRel(ext, aspect, fov)
	local tv = math.tan(math.rad((fov or 30) / 2))
	local th = tv * math.max(0.2, aspect or 1)
	local f = M.FILL
	-- height: every corner stays inside even at the moment it swings closest to the camera (perspective makes near parts bigger)
	local kv = tv * f
	local dV = (ext.h / 2) / kv
	for _, q in ipairs(ext.pts or {}) do
		local need = q[1] + q[2] / kv
		if need > dV then dV = need end
	end
	-- width: the turning circle never crosses the side edges
	local kh = th * f
	local dH = ext.r * math.sqrt(1 + 1 / (kh * kh))
	local d = math.max(dV, dH)
	local y = ext.mid
	return CFrame.lookAt(Vector3.new(0, y, -d), Vector3.new(0, y, 0)), d
end
-- keep a ViewportFrame (Size 1,0,1,0 inside its parent) on whole UI points. Returns a disconnect function.
function M.snap(vf)
	local p = vf.Parent
	if not (p and p:IsA("GuiObject")) then return function() end end
	local busy = false
	local function upd()
		if busy or not vf.Parent then return end
		busy = true
		local P, S = p.AbsolutePosition, p.AbsoluteSize
		-- (UDim offsets are whole numbers and get multiplied by the menu's UIScale, so position by fractions of the parent instead)
		if S.X > 2 and S.Y > 2 then
			local x0, y0 = math.ceil(P.X - 0.001), math.ceil(P.Y - 0.001)
			local x1, y1 = math.floor(P.X + S.X + 0.001), math.floor(P.Y + S.Y + 0.001)
			vf.Position = UDim2.fromScale((x0 - P.X) / S.X, (y0 - P.Y) / S.Y)
			vf.Size = UDim2.fromScale(math.max(1, x1 - x0) / S.X, math.max(1, y1 - y0) / S.Y)
		end
		busy = false
	end
	local c1 = p:GetPropertyChangedSignal("AbsolutePosition"):Connect(upd)
	local c2 = p:GetPropertyChangedSignal("AbsoluteSize"):Connect(upd)
	-- (a tween on a menu, or a UIScale changing, does not always fire the signals above: look again twice a second while on screen)
	local lastP, lastS, acc = nil, nil, 0
	local c3 = game:GetService("RunService").Heartbeat:Connect(function(dt)
		acc += dt
		if acc < 0.5 then return end
		acc = 0
		if not vf.Parent then return end
		local P, S = p.AbsolutePosition, p.AbsoluteSize
		if P ~= lastP or S ~= lastS then lastP, lastS = P, S upd() end
	end)
	upd()
	return function() c1:Disconnect() c2:Disconnect() c3:Disconnect() vf.Position = UDim2.new() vf.Size = UDim2.fromScale(1, 1) end
end
function M.aspect(vf)
	local a = vf.AbsoluteSize
	return (a.Y > 1) and (a.X / a.Y) or 1
end
return M
