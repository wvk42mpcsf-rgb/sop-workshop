-- READ-ONLY EXPORT of Survive On Pillars (SOP Test) live v564, 2026-10-30.
-- Instance: ReplicatedStorage.ItemSystem.ItemAnims (ModuleScript). Editing this file changes nothing in the game.
-- Owner names, user ids and redeem codes are redacted; everything else is the real source.

-- ItemAnims (Tab, v96): plays the item animations (uploaded R6 + R15 versions, ids in ItemDefs.Anims) on a Humanoid.
-- Client: a player's own Animator replicates to everyone. Tracks are cached per Humanoid.
local Defs = require(script.Parent:WaitForChild("ItemDefs"))
local ItemAnims = {}
local cache = setmetatable({}, { __mode = "k" })
local stoppedAt = setmetatable({}, { __mode = "k" }) -- hum -> { [name] = os.clock() of the last deliberate stop }

local function rigOf(hum) return hum.RigType == Enum.HumanoidRigType.R6 and "R6" or "R15" end

function ItemAnims.track(hum, name)
	if not hum or not name then return nil end
	local animator = hum:FindFirstChildOfClass("Animator")
	if not animator then return nil end
	local c = cache[hum]
	-- task 1bcaddee (Oct 23 2026): a new Animator (a blessing avatar swapped in) starts a fresh set of tracks
	if not c or c.__animator ~= animator then c = { __animator = animator } cache[hum] = c end
	if c[name] ~= nil then return c[name] or nil end
	local idv = Defs.Anims[rigOf(hum)][name]
	if not idv then c[name] = false return nil end
	local a = Instance.new("Animation")
	a.AnimationId = idv
	local ok, tr = pcall(function() return animator:LoadAnimation(a) end)
	if ok and tr then c[name] = tr return tr end
	return nil -- (a failed load is tried again next time, not remembered as "no track")
end

function ItemAnims.play(hum, name, fade, speed, weight)
	local tr = ItemAnims.track(hum, name)
	if tr then tr:Play(fade or 0.12, weight or 1, speed or 1) end
	return tr
end

function ItemAnims.stop(hum, name, fade)
	local c = hum and cache[hum]
	local tr = c and c[name]
	if hum and name then local s = stoppedAt[hum] if not s then s = {} stoppedAt[hum] = s end s[name] = os.clock() end
	if tr then pcall(function() tr:Stop(fade or 0.15) end) end
end

function ItemAnims.stopAll(hum, fade)
	local c = hum and cache[hum]
	if not c then return end
	for k, tr in pairs(c) do if k ~= "__animator" and tr then pcall(function() tr:Stop(fade or 0.15) end) end end
end

-- task 1bcaddee (Oct 23 2026), the item-grip bug: on the blessing avatars (Seraph, Swimmer ...) the hold animation was
-- sometimes not playing while the item was in hand (client log: only the avatar's idle track; the arm hung at the hip and
-- the item poked through the leg). The avatar's own Animate clears every playing track when it starts, which killed the
-- hold that had just been started, and nothing started it again until the next equip. Now, on your own character: while
-- an item is in hand and none of its own actions (charge / fire / use / swing) is playing, its hold is put back within
-- ~0.6 s (on a fresh track). A deliberate stop (a charge, a fan blow) is left alone for 0.8 s.
local RunService = game:GetService("RunService")
if RunService:IsClient() then
	local player = game:GetService("Players").LocalPlayer
	local miss, acc = 0, 0
	local function idNum(s) return s and tonumber(string.match(tostring(s), "%d+")) end
	RunService.Heartbeat:Connect(function(dt)
		acc += dt
		if acc < 0.2 then return end
		local step = acc acc = 0
		local char = player and player.Character
		local hum = char and char:FindFirstChildOfClass("Humanoid")
		local tool = char and char:FindFirstChildOfClass("Tool")
		if not hum or not tool or hum.Health <= 0 then miss = 0 return end
		local okId, id = pcall(Defs.idForTool, tool)
		local def = okId and id and Defs.Items[id]
		local idle = def and def.anims and def.anims.idle
		if not idle or tool:GetAttribute("UsedUp") then miss = 0 return end
		local animator = hum:FindFirstChildOfClass("Animator")
		if not animator then return end
		local c = cache[hum]
		local tr = c and c.__animator == animator and c[idle] or nil
		if tr and tr.IsPlaying then miss = 0 return end
		local s = stoppedAt[hum]
		if s and s[idle] and os.clock() - s[idle] < 0.8 then miss = 0 return end
		-- one of the item's own actions playing = the item is busy, leave the arm to it
		local rig = rigOf(hum)
		local busyIds = {}
		for k, v in pairs(def.anims) do
			if k ~= "idle" then
				for _, nm in ipairs(type(v) == "table" and v or { v }) do
					if nm ~= idle then local n = idNum(Defs.Anims[rig] and Defs.Anims[rig][nm]) if n then busyIds[n] = true end end
				end
			end
		end
		for _, t in ipairs(animator:GetPlayingAnimationTracks()) do
			local ok, n = pcall(function() return idNum(t.Animation and t.Animation.AnimationId) end)
			if ok and n and busyIds[n] and t.WeightCurrent > 0.05 then miss = 0 return end
		end
		miss += step
		if miss >= 0.6 then
			miss = 0
			if c and c[idle] then pcall(function() c[idle]:Stop(0) end) c[idle] = nil end -- maybe destroyed: start a fresh one
			ItemAnims.play(hum, idle, 0.2)
		end
	end)
end

return ItemAnims
