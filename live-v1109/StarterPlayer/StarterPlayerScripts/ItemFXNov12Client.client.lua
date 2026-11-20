-- ItemFXNov12Client (assistant, Nov 12 2026 overnight, SOP Test): the always-on half of ItemSystem.ItemFXNov12.
--   * keeps a kept item's use pose playing through its used-up break (a one-use Tool is removed ~0.4 s after the use and the
--     unequip stopped every item track: the Leaf Blower's braced hold, the moments' summon and the Nov 11 throws were cut at 0.4 s);
--   * keeps a copy of the Leaf Blower in the blower's hand for the stream (the stream used to come out of an empty hand);
--   * cleans up its own effects on death / respawn / round reset (the snow, the wind).
-- Behind ReplicatedStorage.ItemFXNov12 (BoolValue; false = nothing here runs). LOOK ONLY: nothing is sent to the server.
local Players = game:GetService("Players")
local RS = game:GetService("ReplicatedStorage")
local flag = RS:WaitForChild("ItemFXNov12", 30)
if not (flag and flag:IsA("BoolValue")) then return end
local IS = RS:WaitForChild("ItemSystem")
local okM, M = pcall(function() return require(IS:WaitForChild("ItemFXNov12", 20)) end)
if not (okM and type(M) == "table" and M.ready) then return end
local Defs
pcall(function() Defs = require(IS:WaitForChild("ItemDefs")) end)
local player = Players.LocalPlayer

-- the use clips that should finish even when their tool is gone
local KEEP = { "N12Summon", "N12HornCall", "N12Blower", "N12BoomThrow", "N12PlungerShot", "N12SwapZap",
	"N11SoapThrow", "N11BoardHop", "N11DuckPlace", "N11BridgeRoll", "N11LogShove", "N11OrbSlam", "N11HammerSlam" }
local function refreshKeep()
	if not (Defs and Defs.Anims) then return end
	for _, rig in ipairs({ "R6", "R15" }) do
		for _, n in ipairs(KEEP) do
			local v = Defs.Anims[rig] and Defs.Anims[rig][n]
			local id = v and tonumber(string.match(tostring(v), "%d+"))
			if id then M.keepClips[id] = true end
		end
	end
end
refreshKeep()

local function toolIn(char)
	return char and char:FindFirstChildOfClass("Tool") or nil
end
local function watchChar(char)
	if not char then return end
	local hum = char:WaitForChild("Humanoid", 10)
	if not hum then return end
	local function hookAnimator(an)
		an.AnimationPlayed:Connect(function(track)
			if not flag.Value then return end
			pcall(M.watchTrack, track, an, toolIn(char))
		end)
	end
	local an = hum:FindFirstChildOfClass("Animator")
	if an then hookAnimator(an) end
	hum.ChildAdded:Connect(function(c) if c:IsA("Animator") then hookAnimator(c) end end)
	hum.Died:Connect(function() pcall(M.snowOff) pcall(M.gustEnd) end)
end
player.CharacterAdded:Connect(function(c) pcall(M.snowOff) pcall(M.gustEnd) watchChar(c) end)
if player.Character then task.spawn(watchChar, player.Character) end
flag:GetPropertyChangedSignal("Value"):Connect(function()
	if not flag.Value then pcall(M.snowOff) pcall(M.gustEnd) end
end)
