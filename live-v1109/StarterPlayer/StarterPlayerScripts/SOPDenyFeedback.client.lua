-- SOPDenyFeedback (StarterPlayer.StarterPlayerScripts LocalScript) - assistant, Nov 8 2026. Owner (the owner, 3:54 PM Nov 8): "do all of them".
-- DENIED-PRESS FEEDBACK for BLESSINGS. A blessing press (Q, controller Y, the phone BLESSING button, the PC ability square) that
-- the game refuses without a word now shows the white toast (ReplicatedStorage.SOPDenyToast) with the reason:
--   * not in a round           -> "blessings work in a round"   (the server ignores it; shown at most once per 3 s)
--   * before GO!               -> "round hasn't started"         (the server ignores it)
--   * frozen by Temporal Stasis -> "frozen in time"              (the server ignores it)
--   * still cooling down       -> "cooling down 3s"             (the button refuses it on its own)
--   * the cast is still running -> "already active"
-- It only LISTENS: the same UseKitAbility cooldown event the blessing buttons use, the player's own attributes, and the press
-- itself. It sends nothing to the server and changes no cooldown, rule or button. The blessing buttons' own scripts are locked
-- and untouched; reasons they already show ("No target in range!", "Too far!" ...) are left to them.
-- Not here: Seraph's Q / Y (her flight toggle) and Web Shooter's Q (click to swing) are not blessing presses.
-- ROLLBACK: delete this script.
local Players = game:GetService("Players")
local RS = game:GetService("ReplicatedStorage")
local UIS = game:GetService("UserInputService")
local GuiService = game:GetService("GuiService")

local player = Players.LocalPlayer
local okK, KitAbilities = pcall(function() return require(RS:WaitForChild("KitAbilities", 20)) end)
if not okK or type(KitAbilities) ~= "table" then return end
local okD, Deny = pcall(function() return require(RS:WaitForChild("SOPDenyToast", 20)) end)
if not okD or type(Deny) ~= "table" or not Deny.show then return end
local remote = RS:WaitForChild("UseKitAbility", 30)

-- the same cooldown clock the blessing buttons keep (they set it from this event exactly like this)
local cdUntil, cdLabel = 0, nil
if remote then
	remote.OnClientEvent:Connect(function(kitName, duration, failMsg, label)
		cdUntil = os.clock() + (duration or 1)
		cdLabel = (type(label) == "string" and label ~= "") and label or nil
	end)
end

local F = { count = 0 }
_G.SOPDenyFeedback = F -- test handle

local function reason()
	local kit = player:GetAttribute("CurrentKit") or "Default"
	local def = KitAbilities[kit]
	if type(def) ~= "table" then return nil end
	local name = def.name or kit
	if player:GetAttribute("InRound") ~= true then return "blessings work in a round", "lobby", name, 3 end
	if player:GetAttribute("RoundFrozen") then return "round hasn't started", "round", name end
	local ch = player.Character
	local hum = ch and ch:FindFirstChildOfClass("Humanoid")
	if not hum or hum.Health <= 0 then return nil end
	if type(ch:GetAttribute("ChronosStasis")) == "number" then return "frozen in time", "stasis", name end
	local left = cdUntil - os.clock()
	if left > 0.2 then
		if cdLabel == "LOCKED" and kit == "Keyboard Warrior" then return "only mid-air on key caps", "kw-locked", name end -- v(Nov 9): DROP KEYS
		if cdLabel then return "already active", "active", name end
		return Deny.cooldownText(left), "bless-cd", name
	end
	return nil
end
local function pressed(src)
	local ok, text, key, name, gap = pcall(reason)
	if ok and text then
		F.count += 1
		F.last = { text = text, src = src, t = os.clock() }
		pcall(Deny.show, text, key, name, gap)
	end
end
local function skipKey()
	local kit = player:GetAttribute("CurrentKit") or "Default"
	local def = KitAbilities[kit]
	if type(def) ~= "table" then return true end
	if kit == "Seraph" then return true end -- Q / Y = her flight toggle
	if def.kind == "grapple" then return true end -- Web Shooter swings on click, Q does nothing
	return false
end

UIS.InputBegan:Connect(function(input, processed)
	if processed then return end
	if input.KeyCode == Enum.KeyCode.Q or input.KeyCode == Enum.KeyCode.ButtonY then
		if input.KeyCode == Enum.KeyCode.ButtonY and GuiService.SelectedObject ~= nil then return end
		if skipKey() then return end
		pressed("key")
	end
end)

-- the on-screen blessing buttons (phone BLESSING button, PC ability square): listen to their presses, never change them
local hooked = setmetatable({}, { __mode = "k" })
local function hook(b)
	if hooked[b] or not b:IsA("GuiButton") then return end
	if b.Name ~= "BlessingButton" and b.Name ~= "AbilityBtn" then return end
	local sg = b:FindFirstAncestorOfClass("ScreenGui")
	if not sg or (sg.Name ~= "SOPActionHUD" and sg.Name ~= "KitAbilityUI") then return end
	hooked[b] = true
	b.Activated:Connect(function()
		pressed("button")
	end)
end
local pg = player:WaitForChild("PlayerGui", 30)
if pg then
	pg.DescendantAdded:Connect(function(d) if d:IsA("GuiButton") then task.defer(hook, d) end end)
	for _, d in ipairs(pg:GetDescendants()) do if d:IsA("GuiButton") then hook(d) end end
end
