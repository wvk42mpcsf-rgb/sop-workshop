-- ChatPlacement (Tab, lane A, SOP Test v299, Oct 16 2026). NEW LocalScript, look-only.
-- Real client, PC: Roblox's chat window opens in the top-left corner, right over the game's Shop / Roll / Pass buttons, and
-- takes their clicks. On mouse + keyboard screens the chat window now sits in the BOTTOM-left corner instead (Roblox's own
-- TextChatService.ChatWindowConfiguration alignment; nothing else about chat changes). Phones / tablets (the thumbstick lives
-- bottom-left) and consoles keep Roblox's default spot. While a game panel is open the chat is off (ReplicatedStorage.PanelHud).
local okTCS, TextChatService = pcall(function() return game:GetService("TextChatService") end)
if not okTCS or not TextChatService then return end
local UserInputService = game:GetService("UserInputService")
local RS = game:GetService("ReplicatedStorage")

local okDP, DP = pcall(function() return require(RS:WaitForChild("DeviceProfile", 10)) end)
local function isPC()
	if okDP and DP and DP.IsTouch ~= nil then return not DP.IsTouch and not DP.IsConsole end
	return UserInputService.KeyboardEnabled and UserInputService.MouseEnabled and not UserInputService.TouchEnabled
end

local cfg = TextChatService:FindFirstChildOfClass("ChatWindowConfiguration") or TextChatService:WaitForChild("ChatWindowConfiguration", 10)
if not cfg then return end
local base = { v = cfg.VerticalAlignment, h = cfg.HorizontalAlignment }
local function apply()
	pcall(function()
		if isPC() then
			cfg.HorizontalAlignment = Enum.HorizontalAlignment.Left
			cfg.VerticalAlignment = Enum.VerticalAlignment.Bottom
		else
			cfg.HorizontalAlignment = base.h
			cfg.VerticalAlignment = base.v
		end
	end)
end
apply()
if okDP and DP and DP.Changed then DP.Changed:Connect(apply)
else UserInputService.LastInputTypeChanged:Connect(function() task.defer(apply) end) end
