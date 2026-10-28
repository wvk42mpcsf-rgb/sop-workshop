--!strict
-- Menu open/close pop for whole panels (codex/ui-polish; Lead Dev's Polish.sketch drop with Claude R192's fixes).
-- Opening scales the panel 0.96 -> 1 (Back, 0.18 s); closing scales to 0.98 (Quad In, 0.10 s) then hides it.
-- Roblox's Reduced Motion snaps both. Closing a panel that is already hidden is a no-op (R192 must-fix: the old
-- sketch showed it for a frame). Use on panels only, never on Theme.button (it has its own hover UIScale), and
-- every target inside is at least Config.Ui.MenuTargetMin (46 px) so it is still 44 px mid-pop.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")

local Config = require(ReplicatedStorage.Shared.Config)
local MotionPolicy = require(ReplicatedStorage.Shared.Logic.MotionPolicy)
local VfxBudget = require(script.Parent.Parent.Vfx.VfxBudget)

local Polish = {}

local OPEN = TweenInfo.new(0.18, Enum.EasingStyle.Back, Enum.EasingDirection.Out)
local CLOSE = TweenInfo.new(0.10, Enum.EasingStyle.Quad, Enum.EasingDirection.In)

-- Returns setOpen(open). The panel's Visible is owned by this setter from now on.
function Polish.menu(panel: GuiObject): (open: boolean) -> ()
	local scale = Instance.new("UIScale")
	scale.Name = "MenuPop"
	scale.Parent = panel
	local active: Tween? = nil
	local activeKind: ("open" | "close")? = nil
	local serial = 0
	-- R-review finding 2: Reduced Motion turned on mid-pop finishes the pop/close at its end state now.
	VfxBudget.onMotionChanged(function()
		local settle = MotionPolicy.menuSettle(if active then activeKind else nil, VfxBudget.reducedMotion())
		if not settle then
			return
		end
		serial += 1
		if active then
			active:Cancel()
			active = nil
		end
		activeKind = nil
		scale.Scale = settle.scale or 1
		if settle.setVisible ~= nil then
			panel.Visible = settle.setVisible
		end
	end)
	return function(open: boolean)
		serial += 1
		local mine = serial
		if active then
			active:Cancel()
			active = nil
		end
		activeKind = nil
		local step = MotionPolicy.menu(open, panel.Visible, VfxBudget.reducedMotion(), Config.Ui.MenuPop)
		if step.scale then
			scale.Scale = step.scale
		end
		if step.setVisible ~= nil then
			panel.Visible = step.setVisible
		end
		if step.tween == "open" then
			local tween = TweenService:Create(scale, OPEN, { Scale = 1 })
			active = tween
			activeKind = "open"
			tween:Play()
		elseif step.tween == "close" then
			local tween = TweenService:Create(scale, CLOSE, { Scale = 0.98 })
			active = tween
			activeKind = "close"
			tween.Completed:Connect(function(state)
				if state == Enum.PlaybackState.Completed and serial == mine then
					active = nil
					activeKind = nil
					panel.Visible = false
					scale.Scale = 1
				end
			end)
			tween:Play()
		end
	end
end

return Polish
