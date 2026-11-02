-- Lead Dev's Codex, 2026-10-23. Studio CLIENT command-bar read-only receipt collector.
-- Run only in a disposable playtest, after observing the state being captured.
-- This snapshots geometry/visibility; it does NOT prove input blocking, scrolling, flash rates or budgets.
-- Does not collect player names, user IDs, chat, account information or unrestricted GUI text.
local Players = game:GetService("Players")
local HttpService = game:GetService("HttpService")
local player = Players.LocalPlayer
assert(player, "Run in Studio's CLIENT context")
local wanted: { [string]: boolean } = {
	StarshardShop = true,
	StarshardSettings = true,
	StarshardSelect = true,
	StarshardHud = true,
}
local function rect(position: Vector2, size: Vector2)
	return { x = position.X, y = position.Y, w = size.X, h = size.Y }
end
local function visible(object: Instance): boolean
	local current: Instance? = object
	while current and current ~= player.PlayerGui do
		if current:IsA("GuiObject") and not current.Visible then
			return false
		end
		if current:IsA("ScreenGui") and not current.Enabled then
			return false
		end
		current = current.Parent
	end
	return true
end
local result: any = {
	scope = "Observed client GUI snapshot only; attach actual PNG and interaction/rotation observations separately",
	clock = os.clock(),
	guis = {},
}
local camera = workspace.CurrentCamera
if camera then
	result.viewport = { x = camera.ViewportSize.X, y = camera.ViewportSize.Y }
end
for _, screen in player.PlayerGui:GetChildren() do
	if wanted[screen.Name] and screen:IsA("ScreenGui") then
		local receipt: any = { name = screen.Name, enabled = screen.Enabled, controls = {}, scrolls = {} }
		for _, object in screen:GetDescendants() do
			if object:IsA("GuiButton") then
				local clips = {}
				local parent = object.Parent
				while parent and parent ~= screen do
					if parent:IsA("GuiObject") and parent.ClipsDescendants then
						table.insert(clips, rect(parent.AbsolutePosition, parent.AbsoluteSize))
					end
					parent = parent.Parent
				end
				table.insert(receipt.controls, {
					-- Object names from these four game-owned interfaces; no arbitrary label text.
					name = object.Name,
					rect = rect(object.AbsolutePosition, object.AbsoluteSize),
					visible = visible(object),
					active = object.Active,
					clips = clips,
				})
			elseif object:IsA("ScrollingFrame") then
				table.insert(receipt.scrolls, {
					name = object.Name,
					rect = rect(object.AbsolutePosition, object.AbsoluteSize),
					canvasY = object.AbsoluteCanvasSize.Y,
					scrollY = object.CanvasPosition.Y,
					scrollingEnabled = object.ScrollingEnabled,
				})
			end
		end
		table.insert(result.guis, receipt)
	end
end
print("CODEX_R292_GUI " .. HttpService:JSONEncode(result))
