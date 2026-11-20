-- SOPBlessingButtonIcon (assistant, Nov 9 2026, the owner 8:28 AM: "the ability icon gui in the gameplay rn is all just the old sereph icon ...
-- the ability icon for each blessing should be the icon for the blessing itself in blessings gui"). LOOK-ONLY, client only.
-- The in-round BLESSING button on phones/tablets (SOPActionHUD, locked) is drawn once with the generic SOPIcons act_blessing art,
-- so every blessing showed the same angel icon. This sets that button's picture (and KitAbilityUI's KitIcon fallback on PC) to the
-- player's own blessing icon: the SAME image ids as the Blessings menu tiles (StarterGui.BlessingsGUI.BlessingsView BL_ART).
-- Nothing else is touched: cooldown wipe + seconds, the LOCKED word (Keyboard Warrior), the ready ping, rarity ring, toasts and
-- presses all stay with the locked HUD. Seraph's gold halo (SeraphIconHalo) follows the picture by itself.
-- Re-applies when the blessing changes, the HUD is (re)built, you respawn, or a round starts; it only writes when the picture is wrong
-- (a GetPropertyChangedSignal("Image") guard, no per-frame loop). ROLLBACK: StarterPlayerScripts.SOPBlessingButtonIcon.Disabled = true.
local Players = game:GetService("Players")
local RS = game:GetService("ReplicatedStorage")
local player = Players.LocalPlayer
if not player then return end
local pg = player:WaitForChild("PlayerGui")

-- same ids as the Blessings menu (BlessingsView BL_ART); keep in sync when a blessing icon is swapped there
local ICON = {
	["Kangaroo"] = "rbxassetid://105227867047922",
	["Flash"] = "rbxassetid://97114264630066",
	["Tank"] = "rbxassetid://138243221736016",
	["Swimmer"] = "rbxassetid://97772569775814",
	["Hot Potato"] = "rbxassetid://88392394927831",
	["Sloth"] = "rbxassetid://87577031608451",
	["Phantom"] = "rbxassetid://91381023193869",
	["Web Shooter"] = "rbxassetid://71891550094851",
	["Builderman"] = "rbxassetid://80337170892137",
	["Keyboard Warrior"] = "rbxassetid://72461600563111",
	["Phoenix"] = "rbxassetid://79409599997087",
	["Judas"] = "rbxassetid://135712896651908",
	["Berserker"] = "rbxassetid://85770690157443",
	["Infinity"] = "rbxassetid://111298084331375",
	["Necromancer"] = "rbxassetid://93440338143132",
	["Seraph"] = "rbxassetid://73056765683371",
	["Chronos"] = "rbxassetid://115864487614744"
}
local FALLBACK = ""
pcall(function()
	local Icons = require(RS:WaitForChild("SOPIcons", 10))
	FALLBACK = Icons.get("act_blessing") or ""
end)

local function wanted(): string
	local kit = player:GetAttribute("CurrentKit")
	return (type(kit) == "string" and ICON[kit]) or FALLBACK
end

local targets = setmetatable({}, { __mode = "k" }) -- ImageLabel -> true

local function apply(lbl: ImageLabel)
	if not lbl.Parent then return end
	local w = wanted()
	if w ~= "" and lbl.Image ~= w then lbl.Image = w end
end

local function isTarget(d: Instance): boolean
	if not d:IsA("ImageLabel") then return false end
	local p = d.Parent
	if d.Name == "Glyph" then -- SOPActionHUD.BlessingButton.Disc.Glyph (phones / tablets)
		local b = p and p.Name == "Disc" and p.Parent
		return b ~= nil and b.Name == "BlessingButton" and b:FindFirstAncestor("SOPActionHUD") ~= nil
	elseif d.Name == "KitIcon" then -- KitAbilityUI.AbilityBtn.KitIcon (PC fallback under KitAbilitySkin's art)
		return p ~= nil and p.Name == "AbilityBtn" and p:FindFirstAncestor("KitAbilityUI") ~= nil
	end
	return false
end

local function hook(d: Instance)
	if targets[d] or not isTarget(d) then return end
	local lbl = d :: ImageLabel
	targets[lbl] = true
	lbl:GetPropertyChangedSignal("Image"):Connect(function() apply(lbl) end)
	apply(lbl)
end

local function applyAll()
	for lbl in pairs(targets) do pcall(apply, lbl) end
end

for _, d in ipairs(pg:GetDescendants()) do pcall(hook, d) end
pg.DescendantAdded:Connect(function(d)
	pcall(hook, d)
	-- the Glyph is built before its button gets its final name/parent: check again once the HUD is in place
	if d:IsA("ImageLabel") and (d.Name == "Glyph" or d.Name == "KitIcon") then task.defer(function() pcall(hook, d) end) end
end)
player:GetAttributeChangedSignal("CurrentKit"):Connect(applyAll)
player:GetAttributeChangedSignal("InRound"):Connect(function() task.defer(applyAll) end)
player.CharacterAdded:Connect(function() task.defer(applyAll) end)
