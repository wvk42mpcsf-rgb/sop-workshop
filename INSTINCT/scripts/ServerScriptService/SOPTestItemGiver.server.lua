-- READ-ONLY EXPORT of Survive On Pillars (SOP Test) live v635, 2026-11-02.
-- Instance: ServerScriptService.SOPTestItemGiver (Script). Editing this file changes nothing in the game.
-- Owner names, user ids and redeem codes are redacted; everything else is the real source.

-- SOPTestItemGiver (Nov 2 2026, day pass): a PLAYTEST tool for SOP Test only. Lets the place owner and the test alt
-- give themselves round items by chat so every item can be tried in a real round:
--   /ti <name>      up to 3 items whose name contains <name> (spaces/case ignored), e.g. "/ti wreck"
--   /ti new <n>     3 of the 45 Nov 2 items, starting at number n (1-45), in the doc's order
--   /ti one <name>  clears your items and puts ONE matching item straight in your hand
--   /ti clear       removes all your round items
-- Inert anywhere else: it returns at once unless this is the SOP Test place, and only the owner/alt are listened to.
-- It only clones Tools from ServerStorage.Items into the player's Backpack (the same Tools the rounds hand out).
if game.PlaceId ~= 0 --[[test place id redacted]] then return end
local Players = game:GetService("Players")
local SS = game:GetService("ServerStorage")
local TCS = game:GetService("TextChatService")
local ALT = 0
local BOTS_FOLDER = "Bots"
local function allowed(p)
	if not p then return false end
	if p.UserId == ALT then return true end
	return game.CreatorType == Enum.CreatorType.User and p.UserId == game.CreatorId
end
local function norm(s) return string.lower((string.gsub(s or "", "[%s%-_]", ""))) end
local NEW = { "Shockwave Drum", "Anvil Drop", "Tornado Jar", "Blink Crystal", "Cloud in a Bottle", "Plank Bridge", "Spring Boots", "Dash Boots", "Jetpack", "Balloon Bundle", "Frog Charm", "Pillar Cannon", "Recall Bell", "Bowling Ball", "Kick Me Sign", "Iron Anchor", "Life Buoy", "Lasso", "Wrecking Ball", "Glue Bottle", "Sticky Bomb", "Bumper Post", "Bear Trap", "Pogo Stick", "Sky Stairs", "Climbing Claws", "Moon Milk", "Thunder Cloud", "Smoke Bomb", "Bola", "Zipline Gun", "Warp Pads", "Frying Pan", "Flash Bomb", "Grabby Hand", "Updraft Vent", "Hover Board", "Spud Bomb", "Wind-Up Chomper", "Cactus Suit", "Trampoline", "Rope Ladder", "Trip Wire", "Snow Plow", "Swing Hook" }
local function buildNew() end
local function give(p, names)
	local bp = p:FindFirstChildOfClass("Backpack")
	local items = SS:FindFirstChild("Items")
	if not (bp and items) then return 0 end
	local n = 0
	for _, nm in ipairs(names) do
		local t = items:FindFirstChild(nm)
		if t and t:IsA("Tool") then t:Clone().Parent = bp n += 1 end
	end
	print("[SOPTestItemGiver]", p.Name, "got", table.concat(names, ", "))
	return n
end
local function clearAll(p)
	for _, c in ipairs({ p:FindFirstChildOfClass("Backpack"), p.Character }) do
		if c then for _, t in ipairs(c:GetChildren()) do if t:IsA("Tool") then t:Destroy() end end end
	end
end
local function run(p, text)
	if not allowed(p) then return end
	local arg = string.match(text or "", "^%s*/ti%s+(.+)$")
	if not arg then return end
	local items = SS:FindFirstChild("Items")
	if not items then return end
	if arg == "clear" then clearAll(p) return end
	-- /ti bot : TEST ONLY (day 2): move the nearest living bot onto your pillar, ~6 studs in front of you, so knock items
	-- (Stomp Boots, Whoopee Cushion) and the hit-direction chevron can be checked on a real target. Bots only, never players.
	if arg == "bot" then
		local char = p.Character
		local root = char and char:FindFirstChild("HumanoidRootPart")
		local folder = workspace:FindFirstChild(BOTS_FOLDER)
		if not (root and folder) then return end
		local best, bd = nil, math.huge
		for _, b in ipairs(folder:GetChildren()) do
			local h = b:FindFirstChildOfClass("Humanoid")
			local br = b:FindFirstChild("HumanoidRootPart")
			if b:IsA("Model") and h and h.Health > 0 and br then
				local d = (br.Position - root.Position).Magnitude
				if d < bd then best, bd = b, d end
			end
		end
		if best then
			local look = Vector3.new(root.CFrame.LookVector.X, 0, root.CFrame.LookVector.Z)
			look = look.Magnitude > 0.1 and look.Unit or Vector3.new(0, 0, -1)
			local at = root.Position + look * 6 + Vector3.new(0, 1, 0)
			best:PivotTo(CFrame.lookAt(at, at - look))
			print("[SOPTestItemGiver]", p.Name, "pulled bot", best.Name)
		end
		return
	end
	local one = string.match(arg, "^one%s+(.+)$")
	if one then
		local q = norm(one)
		local pick = nil
		for _, t in ipairs(items:GetChildren()) do
			if t:IsA("Tool") and norm(t.Name) == q then pick = t end
		end
		if not pick then
			for _, t in ipairs(items:GetChildren()) do
				if not pick and t:IsA("Tool") and string.find(norm(t.Name), q, 1, true) then pick = t end
			end
		end
		local char = p.Character
		local hum = char and char:FindFirstChildOfClass("Humanoid")
		if pick and hum then
			clearAll(p)
			local c = pick:Clone()
			c.Parent = char
			pcall(function() hum:EquipTool(c) end)
			print("[SOPTestItemGiver]", p.Name, "holds", pick.Name)
		end
		return
	end
	local k = tonumber(string.match(arg, "^new%s+(%d+)"))
	local names = {}
	if k then
		buildNew()
		for i = k, math.min(k + 2, #NEW) do table.insert(names, NEW[i]) end
	else
		local q = norm(arg)
		for _, t in ipairs(items:GetChildren()) do
			if t:IsA("Tool") and string.find(norm(t.Name), q, 1, true) and #names < 3 then table.insert(names, t.Name) end
		end
	end
	give(p, names)
end
pcall(function()
	local cmd = Instance.new("TextChatCommand")
	cmd.Name = "SOPTestItemGiverCmd"
	cmd.PrimaryAlias = "/ti"
	cmd.Parent = TCS
	cmd.Triggered:Connect(function(src, text)
		local p = src and Players:GetPlayerByUserId(src.UserId)
		run(p, text)
	end)
end)
