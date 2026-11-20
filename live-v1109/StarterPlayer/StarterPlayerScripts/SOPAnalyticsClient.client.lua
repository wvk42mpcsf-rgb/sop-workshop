-- SOPAnalyticsClient (assistant, Nov 8 2026): the one client piece of SOPAnalytics (ServerScriptService). How to Play is a client-only panel
-- (HowToPlayView turns PlayerGui.HowToPlayGUI on/off; nothing reaches the server), so this tells the server ONCE when it closes, for
-- the onboarding funnel. Read-only: it never changes any GUI. It also prints "[SOPAnalytics] ..." lines a tester asked for with
-- /sopadebug (OFF by default). ROLLBACK: delete this + ServerScriptService.SOPAnalytics.
local Players = game:GetService("Players")
local RS = game:GetService("ReplicatedStorage")
local player = Players.LocalPlayer

local remote = RS:WaitForChild("SOPAnalyticsRemote", 60)
if not (remote and remote:IsA("RemoteEvent")) then return end

remote.OnClientEvent:Connect(function(kind, msg)
	if kind == "dbg" then print("[SOPAnalytics] " .. tostring(msg)) end
end)

task.spawn(function()
	local pg = player:WaitForChild("PlayerGui", 60)
	local gui = pg and pg:WaitForChild("HowToPlayGUI", 120)
	if not (gui and gui:IsA("ScreenGui")) then return end
	local wasOpen, sent = gui.Enabled, false
	gui:GetPropertyChangedSignal("Enabled"):Connect(function()
		local now = gui.Enabled
		if wasOpen and not now and not sent and player:GetAttribute("InRound") ~= true then
			sent = true
			pcall(function() remote:FireServer("htp_closed") end)
		end
		wasOpen = now
	end)
end)
