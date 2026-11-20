-- SOPFeelAbility (StarterPlayerScripts, LocalScript) - assistant, v944 "juice everything" pass, Nov 9 2026. CLIENT LOOK ONLY.
-- Already in the game and unchanged: AbilityFeel (press squish on the blessing button, a punch when it fires, a gold ring
-- when it is ready again, a shake on "No target!") and SOPKitSoundFeel / the blessings' own sounds.
-- This ADDS the screen layer the moment your blessing actually fires (UseKitAbility's answer to you with a cooldown and no
-- fail message; KitAbilityUI / SOPActionHUD are locked and not edited): a short screen-edge pulse in your blessing's
-- rarity colour, a small FOV punch and a tiny camera nudge. Ability logic, numbers and cooldowns are untouched.
-- Settings: Camera Shake off / Reduced Motion = no FOV/nudge; Disable Visual Effects = no pulse. ROLLBACK: delete.
local Players = game:GetService("Players")
local RS = game:GetService("ReplicatedStorage")
local player = Players.LocalPlayer
if not player then return end
local F = require(RS:WaitForChild("SOPFeelCore", 20))

local RAR = { kangaroo = "COMMON", flash = "COMMON", tank = "COMMON", swimmer = "RARE", hotpotato = "RARE", sloth = "RARE",
	phantom = "EPIC", webshooter = "EPIC", builderman = "EPIC", keyboardwarrior = "LEGENDARY", phoenix = "LEGENDARY",
	judas = "LEGENDARY", berserker = "MYTHICAL", infinity = "MYTHICAL", necromancer = "MYTHICAL", seraph = "CELESTIAL",
	chronos = "CELESTIAL" }
local function colorOf(kit)
	local k = string.lower(string.gsub(tostring(kit or ""), "[%s_%-]", ""))
	for name, r in pairs(RAR) do if string.find(k, name, 1, true) then return F.RARITY[r], F.RANK[r] end end
	return F.GOLD, 2
end

local last = 0
task.spawn(function()
	local remote = RS:WaitForChild("UseKitAbility", 30)
	if not (remote and remote:IsA("RemoteEvent")) then return end
	remote.OnClientEvent:Connect(function(kitName, duration, failMsg)
		if type(failMsg) == "string" and failMsg ~= "" then return end
		if type(duration) ~= "number" or duration <= 0 then return end
		local now = os.clock()
		if now - last < 0.3 then return end
		last = now
		local col, rk = colorOf(kitName or player:GetAttribute("CurrentKit"))
		F.edge(col, 0.28 + 0.03 * rk, 0.4)
		F.fov(2.5 + 0.3 * rk, 0.05, 0.3)
		F.kick(0.25)
	end)
end)
