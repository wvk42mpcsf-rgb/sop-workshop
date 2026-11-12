-- ResultsChatClear (assistant, Nov 9 2026 overnight bug fix). On PC the Roblox chat window can sit in the bottom-right corner
-- (ChatPlacement's fallback when it doesn't fit under the lobby buttons), and there it covered the right half of the
-- ROUND RESULTS card (the Battle Pass XP bar and "Next round in Ns" were hidden under the chat; seen in the real client).
-- Now, only while the results card is on screen AND the chat window actually overlaps it, the chat window is hidden;
-- the moment the card goes away it comes back exactly as it was.
-- v2 (same night): the same for the open QUESTS drawer (real client: the chat lines were drawn over the bottom quest's
-- reward chips and CLAIM row, and Roblox's chat window takes the clicks under it on PC). Closed drawer = off screen = no overlap. Phones / tablets / consoles and any chat that doesn't
-- touch the card are left alone. Look-only: no game data, no other script changed.
-- ROLLBACK: disable or delete StarterPlayer.StarterPlayerScripts.ResultsChatClear.
local Players = game:GetService("Players")
local RS = game:GetService("ReplicatedStorage")
local UIS = game:GetService("UserInputService")
local okT, TCS = pcall(function() return game:GetService("TextChatService") end)
if not okT or not TCS then return end
local player = Players.LocalPlayer
local pg = player:WaitForChild("PlayerGui")

local okDP, DP = pcall(function() return require(RS:WaitForChild("DeviceProfile", 10)) end)
local function isPC()
	if okDP and DP and DP.IsTouch ~= nil then return not DP.IsTouch and not DP.IsConsole end
	return UIS.KeyboardEnabled and UIS.MouseEnabled and not UIS.TouchEnabled
end
local okPH, PanelHud = pcall(function() return require(RS:WaitForChild("PanelHud", 10)) end)
local function panelHiding()
	if not (okPH and PanelHud and PanelHud.state) then return false end
	local ok, st = pcall(PanelHud.state)
	return ok and type(st) == "table" and st.hidden ~= nil
end

local cfg = TCS:FindFirstChildOfClass("ChatWindowConfiguration") or TCS:WaitForChild("ChatWindowConfiguration", 10)
if not cfg then return end

local hiddenByUs = false
local function chatRect()
	local ok, p, s = pcall(function() return cfg.AbsolutePosition, cfg.AbsoluteSize end)
	if not ok or typeof(p) ~= "Vector2" or typeof(s) ~= "Vector2" or s.X < 2 or s.Y < 2 then return nil end
	return p, s
end
local function cardRect_unused(gui)
	local h = gui:FindFirstChild("Holder")
	local face = h and h:FindFirstChild("Face", true)
	local o = face or h
	if not (o and o:IsA("GuiObject")) then return nil end
	local p, s = o.AbsolutePosition, o.AbsoluteSize
	if s.X < 2 or s.Y < 2 then return nil end
	return p, s
end
local function overlap(p1, s1, p2, s2)
	return p1.X < p2.X + s2.X and p2.X < p1.X + s1.X and p1.Y < p2.Y + s2.Y and p2.Y < p1.Y + s1.Y
end

-- what the chat must not cover: each returns the on-screen frame while it is showing, else nil
local TARGETS = {
	function()
		local gui = pg:FindFirstChild("RoundResultsGUI")
		if not (gui and gui:IsA("ScreenGui") and gui.Enabled) then return nil end
		local h = gui:FindFirstChild("Holder")
		return h and (h:FindFirstChild("Face", true) or h)
	end,
	function()
		local gui = pg:FindFirstChild("QuestsGUI")
		if not (gui and gui:IsA("ScreenGui") and gui.Enabled) then return nil end
		local cont = gui:FindFirstChild("Container")
		if not (cont and cont:IsA("GuiObject") and cont.Visible) then return nil end
		return cont:FindFirstChild("Panel", true) or cont
	end,
}
local function covered(cp, cs)
	local inset = game:GetService("GuiService"):GetGuiInset()
	for _, f in ipairs(TARGETS) do
		local ok, o = pcall(f)
		if ok and o and o:IsA("GuiObject") then
			local kp, ks = o.AbsolutePosition, o.AbsoluteSize
			if ks.X > 2 and ks.Y > 2 and (overlap(cp + Vector2.new(0, inset.Y), cs, kp, ks) or overlap(cp, cs, kp, ks)) then
				return true
			end
		end
	end
	return false
end

local function step()
	if not hiddenByUs then
		if isPC() and cfg.Enabled and not panelHiding() then
			local cp, cs = chatRect()
			if cp and covered(cp, cs) then
				hiddenByUs = true
				cfg.Enabled = false
			end
		end
	else
		if panelHiding() then return end -- a game panel switched chat off meanwhile; it puts it back itself
		-- chat is off, so its rect is the last one it had; re-test with that rect
		local cp, cs = chatRect()
		if cp and covered(cp, cs) then return end
		if not cp and (function() for _, f in ipairs(TARGETS) do local ok, o = pcall(f) if ok and o then return true end end return false end)() then return end
		hiddenByUs = false
		if cfg.Enabled == false then cfg.Enabled = true end
	end
end

task.spawn(function()
	while true do
		task.wait(0.25)
		pcall(step)
	end
end)
