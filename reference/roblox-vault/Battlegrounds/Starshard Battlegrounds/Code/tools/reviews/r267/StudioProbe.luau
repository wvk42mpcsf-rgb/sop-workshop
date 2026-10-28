-- Lead Dev's Codex, 2026-10-23. Optional read-only Studio client adapter.
-- Place beside LayoutProbe as ModuleScripts in a disposable review place.
local Probe = require(script.Parent.LayoutProbe)
local Adapter = {}

local function rect(gui)
	local p, s = gui.AbsolutePosition, gui.AbsoluteSize
	return { x = p.X, y = p.Y, w = s.X, h = s.Y }
end

-- safe is explicit: use the rendered safe container's rect in AbsolutePosition space.
-- required uses GetFullName ids. include can add custom Frame/TextBox touch targets.
function Adapter.scan(root, safe, required, include)
	local targets = {}
	local objects = root:GetDescendants()
	table.insert(objects, root)
	for _, gui in objects do
		if not gui:IsA("GuiObject") or not (gui:IsA("GuiButton") or (include and include(gui))) then
			continue
		end
		local clips, hidden, unsupported = {}, false, nil
		local ancestor = gui
		while ancestor do
			if ancestor:IsA("GuiObject") then
				hidden = hidden or not ancestor.Visible
				if ancestor.AbsoluteRotation ~= 0 then
					unsupported = "rotated object or ancestor"
				end
				if ancestor ~= gui and (ancestor.ClipsDescendants or ancestor:IsA("ScrollingFrame")) then
					table.insert(clips, rect(ancestor))
				end
			elseif ancestor:IsA("ScreenGui") then
				hidden = hidden or not ancestor.Enabled
			end
			ancestor = ancestor.Parent
		end
		table.insert(
			targets,
			{ id = gui:GetFullName(), rect = rect(gui), clips = clips, hidden = hidden, unsupported = unsupported }
		)
	end
	return Probe.inspect(safe, targets, required)
end

Adapter.rect = rect
return Adapter
