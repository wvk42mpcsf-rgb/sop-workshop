--!strict
-- Author: Lead Dev's Codex. Mount inside an existing credits/settings layout, never over fight controls.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local OwnerCredit = {}
function OwnerCredit.mount(container: GuiObject): () -> ()
	local label = Instance.new("TextLabel")
	label.Name = "OwnerCredit"
	label.BackgroundTransparency = 1
	label.Size = UDim2.fromScale(1, 0)
	label.AutomaticSize = Enum.AutomaticSize.Y
	label.TextSize = 14
	label.TextWrapped = true
	label.TextColor3 = Color3.fromRGB(220, 224, 234)
	label.Font = Enum.Font.Gotham
	label.RichText = false
	local function refresh()
		local text = ReplicatedStorage:GetAttribute("StarshardOwnerCredit")
		label.Text = if type(text) == "string" then text else ""
		label.Visible = label.Text ~= ""
	end
	local connection = ReplicatedStorage:GetAttributeChangedSignal("StarshardOwnerCredit"):Connect(refresh)
	refresh()
	label.Parent = container
	return function()
		connection:Disconnect()
		label:Destroy()
	end
end
return OwnerCredit
