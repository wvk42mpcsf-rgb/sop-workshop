-- READ-ONLY EXPORT of Survive On Pillars (SOP Test) live v635, 2026-11-02.
-- Instance: StarterPlayer.StarterPlayerScripts.SwimmerDashGui (LocalScript). Editing this file changes nothing in the game.
-- Owner names, user ids and redeem codes are redacted; everything else is the real source.

-- SwimmerDashGui (Tab, SOP Test v521, Oct 27 2026; the owner 6:56 PM: "I want the gui for the ability to only show on every device
-- whenever she is in the water"). SWIMMER ONLY: her Water Dash button shows only while she is in the water (or mid-dash / mid-hop)
-- and hides on land, when she dies / drowns, and when the round ends - on every device:
--   * PC + console: KitAbilityUI.AbilityBtn (the square with the "Q" / "Y" key cap)
--   * phones / tablets: SOPActionHUD.BlessingButton
-- KitAbilityUI and SOPActionHUD are untouched (locked): this only flips the two buttons' Visible from the outside, and only while
-- the player's blessing is Swimmer. Every other blessing's button is never touched. "In the water" = SwimmerDashServer's own test
-- (root below the sea line -1 + 2 studs, or below the risen sudden-death line + 2.6). A short grace (0.35 s) stops a flicker when she
-- bobs at the surface. Q / Y / tap on land does nothing visible (the server's "Only in the water!" toast lives on the hidden button).
-- ROLLBACK: StarterPlayerScripts.SwimmerDashGui.Disabled = true (then the button shows in-round everywhere, as in v520).
local Players = game:GetService("Players")
local RS = game:GetService("ReplicatedStorage")
local UIS = game:GetService("UserInputService")
local RunService = game:GetService("RunService")
local player = Players.LocalPlayer
local pg = player:WaitForChild("PlayerGui")
local KitAbilities = {}
pcall(function() KitAbilities = require(RS:WaitForChild("KitAbilities", 10)) or {} end)

local KIT = "Swimmer"
local WATER_Y, WATER_MARGIN, GRACE = -1, 2, 0.35

local kp, kpLook = nil, 0
local function waterLine()
	if (kp == nil or kp.Parent == nil) and os.clock() >= kpLook then
		kpLook = os.clock() + 2
		local arena = workspace:FindFirstChild("Arena")
		local wc = arena and arena:FindFirstChild("WaterController")
		kp = wc and wc:FindFirstChild("KillPlane")
	end
	local y = WATER_Y
	if kp and kp.Parent and kp.Position.Y > 0 then y = math.max(y, kp.Position.Y - 1) end
	return y, y > WATER_Y + 0.5
end
local function inWater(root)
	local y, risen = waterLine()
	if risen then return root.Position.Y < y + 2.6 end
	return root.Position.Y < WATER_Y + WATER_MARGIN
end

local function isSwimmer() return player:GetAttribute("CurrentKit") == KIT end
local lastWet = -99
-- true = her button must be hidden right now (only ever true for a Swimmer)
local function mustHide()
	if not isSwimmer() then return false end
	if player:GetAttribute("InRound") ~= true then return true end
	local char = player.Character
	local root = char and char:FindFirstChild("HumanoidRootPart")
	local hum = char and char:FindFirstChildOfClass("Humanoid")
	if not root or not hum or hum.Health <= 0 then lastWet = -99 return true end
	if player:GetAttribute("Drowning") == true then return true end
	if char:GetAttribute("SwimmerDash") ~= nil or inWater(root) then lastWet = os.clock() return false end
	return os.clock() - lastWet > GRACE
end

local kaBtn, hudBtn = nil, nil
local hooked = setmetatable({}, { __mode = "k" }) -- (Tab, Oct 31 sweep) old buttons can be collected
local hiding = false
local function enforce(b)
	if b and b.Parent and b.Visible and hiding and isSwimmer() then b.Visible = false end
end
local function hook(b)
	if not b or hooked[b] then return end
	hooked[b] = true
	b:GetPropertyChangedSignal("Visible"):Connect(function()
		-- the locked scripts re-show it on their own refreshes (kit / round / respawn): put it back while she is out of the water
		if b.Visible and hiding and isSwimmer() and mustHide() then b.Visible = false end
	end)
end
local function findButtons()
	local g = pg:FindFirstChild("KitAbilityUI")
	local b = g and g:FindFirstChild("AbilityBtn")
	if b ~= kaBtn then kaBtn = b hook(b) end
	local h = pg:FindFirstChild("SOPActionHUD")
	local hb = h and h:FindFirstChild("BlessingButton")
	if hb ~= hudBtn then hudBtn = hb hook(hb) end
end
-- give the buttons back exactly as their own scripts would show them now
local function restore()
	local inRound = player:GetAttribute("InRound") == true
	if kaBtn and kaBtn.Parent then
		kaBtn.Visible = inRound and KitAbilities[player:GetAttribute("CurrentKit") or ""] ~= nil and not (UIS.TouchEnabled and pg:FindFirstChild("SOPActionHUD") ~= nil)
	end
	local api = _G.SOPActionHUD
	if api and api.refresh then pcall(api.refresh) end
end

local acc = 0
RunService.Heartbeat:Connect(function(dt)
	acc += dt
	if acc < 0.08 then return end
	acc = 0
	findButtons()
	local want = mustHide()
	if want then
		hiding = true
		enforce(kaBtn)
		enforce(hudBtn)
	elseif hiding then
		hiding = false
		restore()
	end
end)
player:GetAttributeChangedSignal("CurrentKit"):Connect(function()
	if not isSwimmer() then hiding = false end -- KitAbilityUI / SOPActionHUD refresh the new blessing's button themselves
end)
