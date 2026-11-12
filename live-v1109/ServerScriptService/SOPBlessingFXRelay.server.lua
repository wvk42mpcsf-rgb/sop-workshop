-- SOPBlessingFXRelay (assistant, SOP Test, Nov 10 2026, overnight blessing-FX helper #9). LOOKS ONLY.
-- Seraph's Glide (and the other KitAbilityHandler blessings) send no signal the other players' screens can hear: the only
-- "it worked" moment is the server-side BindableEvent ServerScriptService.AbilityFX.Cast. This script listens to that event
-- (read-only, beside AbilityFX) and passes (who, blessing, kind, position, duration) to every client on a NEW RemoteEvent
-- ReplicatedStorage.SOPBlessingFXCast, which StarterPlayerScripts.SOPBlessingFXPlus draws from. It never changes damage,
-- knockback, cooldowns, durations or what any ability does, and it never listens to anything a client sends.
-- ROLLBACK: ServerScriptService.SOPBlessingFXRelay.Disabled = true (SOPBlessingFXPlus then simply never hears a glide).
local RS = game:GetService("ReplicatedStorage")
local SSS = game:GetService("ServerScriptService")

local remote = RS:FindFirstChild("SOPBlessingFXCast")
if not (remote and remote:IsA("RemoteEvent")) then
	remote = Instance.new("RemoteEvent")
	remote.Name = "SOPBlessingFXCast"
	remote.Parent = RS
end

local PASS = { glide = true, sloth_yawn = true, raise = true, bellyflop_impact = true, phoenix = true }
local lastAt = {}

local function relay(who, kitName, def, prePos)
	local kind = type(def) == "table" and def.kind or nil
	if type(kind) ~= "string" or not PASS[kind] then return end
	if typeof(who) ~= "Instance" then return end
	local now = os.clock()
	local key = tostring(who) .. kind
	if lastAt[key] and now - lastAt[key] < 0.25 then return end
	lastAt[key] = now
	local char = who:IsA("Player") and who.Character or who
	local root = char and char:FindFirstChild("HumanoidRootPart")
	local pos = (typeof(prePos) == "Vector3" and prePos) or (root and root.Position) or nil
	local dur = type(def.duration) == "number" and def.duration or nil
	remote:FireAllClients(who, tostring(kitName or ""), kind, pos, dur)
end

task.spawn(function()
	local fx = SSS:WaitForChild("AbilityFX", 30)
	local ev = fx and fx:WaitForChild("Cast", 30)
	if not (ev and ev:IsA("BindableEvent")) then
		warn("[SOPBlessingFXRelay] AbilityFX.Cast not found; nothing to relay")
		return
	end
	ev.Event:Connect(function(...)
		local ok, err = pcall(relay, ...)
		if not ok then warn("[SOPBlessingFXRelay] " .. tostring(err)) end
	end)
end)

-- forget the throttle keys now and then (players come and go)
task.spawn(function()
	while true do
		task.wait(120)
		table.clear(lastAt)
	end
end)
