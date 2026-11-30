# v1405 source pack 18

Dated Nov 29, 2026 reference, exported Nov 29. Not the current game. Redacted placeholders must never be deployed. These are excerpts from separate scripts, not one executable file. Use the script index to find every part and its original path. No code has been changed.

## s0198-part-1

Path: `ServerScriptService/Leaderstats.server.lua`

Class: Script. Source line 1; part 1 of 1. Full script SHA-256: `51d6b4ff48e27f8338c38548512018cc8215752e52f61bdbb87be97824ed3a65`.

````lua
local Players = game:GetService("Players")

Players.PlayerAdded:Connect(function(player)
	local folder = player:FindFirstChild("leaderstats")
	if not folder then
		folder = Instance.new("Folder")
		folder.Name = "leaderstats"
		folder.Parent = player
	end

	if not folder:FindFirstChild("Coins") then
		local coins = Instance.new("IntValue")
		coins.Name = "Coins"
		coins.Value = 100
		coins.Parent = folder
	end

	if not folder:FindFirstChild("Wins") then
		local wins = Instance.new("IntValue")
		wins.Name = "Wins"
		wins.Value = 0
		wins.Parent = folder
	end
end)
````

## s0199-part-1

Path: `ServerScriptService/LikeForRewardServer.server.lua`

Class: Script. Source line 1; part 1 of 1. Full script SHA-256: `2cd89956aab99c152d9ba3fe9ca3ebb45ccf60b5b18386529e146bd30201c4d8`.

````lua
-- v224 (Tab, Oct 13 2026): DISABLED. It paid 500 Cash on the client's word (exploitable) and rewarding likes breaks Roblox's rules.
-- The Free Rolls panel never showed its LikeFrame since v48. Re-enable only with a server-verifiable condition.
--!strict
-- LIKE FOR REWARD - SERVER

local SERVER_CONFIG = {
	GAME_ID = game.PlaceId, -- v46: this place's id (was hard-coded to the main game's id)
	REWARD_TYPE = "cash",
	REWARD_AMOUNT = 500,
	REWARD_ITEM_NAME = "",
	DATASTORE_KEY = "LikedGameReward",
	DATASTORE_NAME = "LikeRewardStore",
	REMOTE_REQUEST_NAME = "LikeRewardRequest",
	REMOTE_RESPONSE_NAME = "LikeRewardResponse",
	CHECK_COOLDOWN = 10,
	USE_MARKETPLACE_CHECK = true,
	DEBUG = false,
}

local Players = game:GetService("Players")
local DataStoreService = game:GetService("DataStoreService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerScriptService = game:GetService("ServerScriptService")
local AntiCheat = require(ServerScriptService:WaitForChild("AntiCheat", 5))

local remotesFolder = ReplicatedStorage:FindFirstChild("LikeRewardRemotes")
if not remotesFolder then
	remotesFolder = Instance.new("Folder")
	remotesFolder.Name = "LikeRewardRemotes"
	remotesFolder.Parent = ReplicatedStorage
end

local function ensureRemote(name)
	local r = remotesFolder:FindFirstChild(name)
	if not r then
		r = Instance.new("RemoteEvent")
		r.Name = name
		r.Parent = remotesFolder
	end
	return r
end

local requestRemote = ensureRemote(SERVER_CONFIG.REMOTE_REQUEST_NAME)
local responseRemote = ensureRemote(SERVER_CONFIG.REMOTE_RESPONSE_NAME)

local rewardStore
local storeOk, storeErr = pcall(function()
	rewardStore = DataStoreService:GetDataStore(SERVER_CONFIG.DATASTORE_NAME)
end)
if not storeOk then
	warn("[LikeReward] DataStore unavailable: " .. tostring(storeErr))
end

local lastCheckTime = {}

local function canCheck(player)
	local userId = player.UserId
	local now = tick()
	local last = lastCheckTime[userId]
	if last and (now - last) < SERVER_CONFIG.CHECK_COOLDOWN then
		return false
	end
	lastCheckTime[userId] = now
	return true
end

local function hasAlreadyClaimed(player)
	if not rewardStore then return nil end
	local key = SERVER_CONFIG.DATASTORE_KEY .. "_" .. tostring(player.UserId)
	local ok, result = pcall(function() return rewardStore:GetAsync(key) end)
	if not ok then warn("[LikeReward] GetAsync failed: " .. tostring(result)); return nil end
	return result == true
end

local function markClaimed(player)
	if not rewardStore then return false end
	local key = SERVER_CONFIG.DATASTORE_KEY .. "_" .. tostring(player.UserId)
	local ok, err = pcall(function() rewardStore:SetAsync(key, true) end)
	if not ok then warn("[LikeReward] SetAsync failed: " .. tostring(err)); return false end
	return true
end

local function grantReward(player)
	local rewardType = SERVER_CONFIG.REWARD_TYPE
	if rewardType == "cash" or rewardType == "gems" then
		local leaderstats = player:FindFirstChild("leaderstats")
		if leaderstats then
			local currencyName = rewardType == "cash" and "Cash" or "Gems"
			local stat = leaderstats:FindFirstChild(currencyName) or leaderstats:FindFirstChild("Coins")
			if stat and (stat:IsA("IntValue") or stat:IsA("NumberValue")) then
				stat.Value = stat.Value + SERVER_CONFIG.REWARD_AMOUNT
				if SERVER_CONFIG.DEBUG then print("[LikeReward] Gave " .. SERVER_CONFIG.REWARD_AMOUNT .. " to " .. player.Name) end
				return true
			end
			warn("[LikeReward] currency stat not found for " .. player.Name)
			return false
		end
		warn("[LikeReward] leaderstats missing for " .. player.Name)
		return false
	end
	warn("[LikeReward] Unknown reward type: " .. tostring(rewardType))
	return false
end

requestRemote.OnServerEvent:Connect(function(player, clientReportsLiked)
	if not AntiCheat:isSane(player) then return end
	if not AntiCheat:rateLimit(player, "LikeRewardRequest", 3, 10) then return end
	if not canCheck(player) then
		responseRemote:FireClient(player, "cooldown")
		return
	end
	local claimed = hasAlreadyClaimed(player)
	if claimed == nil then
		responseRemote:FireClient(player, "error")
		return
	end
	if claimed then
		responseRemote:FireClient(player, "already_claimed")
		return
	end
	-- v46: only a literal true counts. NOTE: Roblox has no server-side "has this user favorited" API, so the favorite itself
	-- is checked on the client (AvatarEditorService:GetFavorite). The reward stays once per account (DataStore flag).
	if clientReportsLiked ~= true then
		responseRemote:FireClient(player, "not_liked")
		return
	end
	local granted = grantReward(player)
	if not granted then
		responseRemote:FireClient(player, "grant_failed")
		return
	end
	-- v73: save the cash right away (the claimed flag lives in its own store and is written next; without this a server
	-- closing before the next autosave kept the flag but lost the 500 cash)
	local sn = ServerScriptService:FindFirstChild("DataSaveNow")
	if sn then sn:Fire(player) end
	local saved = markClaimed(player)
	if not saved then
		warn("[LikeReward] Reward granted but flag not saved for " .. player.Name)
	end
	responseRemote:FireClient(player, "success", SERVER_CONFIG.REWARD_TYPE, SERVER_CONFIG.REWARD_AMOUNT)
end)

Players.PlayerRemoving:Connect(function(player)
	lastCheckTime[player.UserId] = nil
end)

print("[LikeReward] Server ready.")
````

## s0200-part-1

Path: `ServerScriptService/LobbyArenaScreen.server.lua`

Class: Script. Source line 1; part 1 of 1. Full script SHA-256: `0796e8de64215c98974eafde6725435fae42b525126e0f66455adb891468e52c`.

````lua
-- LobbyArenaScreen (Tab overnight lane, Nov 7 2026, SOP Test): the ARENA LIVE screen in the lobby.
-- Owner (Nov 7 12:22 AM): "a place to watch the match ... clearer routes to existing features ... help new players understand".
-- A big screen on the lobby's west side, facing the spawn, built in the Daily Spin wheel's design language (navy pedestal +
-- gold trim, pearl bezel, gold studs) from plain primitives (no uploads). The SCREEN face is drawn per player by
-- StarterPlayerScripts.LobbyArenaScreenClient (round state, fighters still standing, kill feed, last winner) from what
-- RoundSystem / SpectateFocus already send to every client; the two ProximityPrompts here are LOCAL to each player (the client
-- adds them) so "Watch Live" opens that player's own Spectate panel. This script changes nothing about rounds, data or the glass.
-- ROLLBACK: delete this script and StarterPlayerScripts.LobbyArenaScreenClient.
if workspace:FindFirstChild("LobbyArenaScreen") then return end

local NAVY = Color3.fromHex("423F61")
local NAVY_D = Color3.fromHex("29243D")
local PEARL = Color3.fromHex("F3F5FA")
local GOLD = Color3.fromHex("FFD43B")
local SCREEN_BG = Color3.fromHex("1B1F3B")

local plat = workspace:FindFirstChild("LobbyHub") and workspace.LobbyHub:FindFirstChild("MainPlatform")
local platPos, platSize = Vector3.new(200, 480, 0), Vector3.new(120, 3, 120)
if plat and plat:IsA("BasePart") then platPos, platSize = plat.CFrame.Position, plat.Size end
-- west edge, 6 studs in from the glass edge, centred on the platform's z; faces the platform centre (+X)
local basePos = platPos + Vector3.new(-platSize.X / 2 + 6, platSize.Y / 2, 0)
local look = CFrame.lookAt(basePos, Vector3.new(platPos.X, basePos.Y, platPos.Z))
local rot = look.Rotation

local model = Instance.new("Model")
model.Name = "LobbyArenaScreen"

local function part(name, shape, size, cf, color, mat)
	local p = Instance.new("Part")
	p.Name = name
	p.Shape = shape or Enum.PartType.Block
	p.Size = size
	p.CFrame = cf
	p.Color = color
	p.Material = mat or Enum.Material.SmoothPlastic
	p.TopSurface, p.BottomSurface = Enum.SurfaceType.Smooth, Enum.SurfaceType.Smooth
	p.Anchored = true
	p.CastShadow = false
	p.Parent = model
	return p
end
-- local frame helper: x = right (seen from the platform), y = up, z = toward the back wall
local function at(x, y, z) return CFrame.new(basePos) * rot * CFrame.new(-x, y, z) end
local function cyl(name, len, d, cf, color) return part(name, Enum.PartType.Cylinder, Vector3.new(len, d, d), cf, color) end

local SW, SH = 28, 15.75         -- screen face (studs)
local SY = 4.4 + SH / 2         -- screen centre height above the glass (legs show below it)
-- base: a long stepped navy plinth with gold lips (same build as the wheel's BaseBoard / BaseTrim / BaseStep)
part("BaseBoard", nil, Vector3.new(SW + 2, 0.7, 3.4), at(0, 0.35, 0.6), NAVY)
part("BaseTrim", nil, Vector3.new(SW + 2.1, 0.14, 3.5), at(0, 0.5, 0.6), GOLD) -- v749: a thin band below the top, navy on top
part("BaseStep", nil, Vector3.new(SW - 1, 0.5, 2.6), at(0, 0.97, 0.7), NAVY)
part("StepTrim", nil, Vector3.new(SW - 0.9, 0.1, 2.7), at(0, 1.08, 0.7), GOLD) -- v749: band, not a slab
-- two fluted navy posts with gold bands and gold ball finials, holding the screen
for _, sx in ipairs({ -(SW / 2 - 2.2), SW / 2 - 2.2 }) do
	part("Post", nil, Vector3.new(1.3, SY + SH / 2 + 0.4 - 1.3, 1.1), at(sx, 1.3 + (SY + SH / 2 + 0.4 - 1.3) / 2, 1.15), NAVY)
	for _, fx in ipairs({ -0.36, 0, 0.36 }) do
		part("Flute", nil, Vector3.new(0.12, 1.9, 0.1), at(sx + fx, 2.5, 0.6), NAVY_D)
	end
	local band = cyl("PostBand", 0.26, 1.7, at(sx, 3.5, 1.15) * CFrame.Angles(0, 0, math.rad(90)), GOLD)
	band.Shape = Enum.PartType.Cylinder
end
-- the screen: pearl bezel, navy frame ring, the dark face, gold corner studs
part("Bezel", nil, Vector3.new(SW + 1.4, SH + 1.4, 0.7), at(0, SY, 0.85), PEARL)
part("Frame", nil, Vector3.new(SW + 2.0, SH + 2.0, 0.45), at(0, SY, 1.2), NAVY_D)
local face = part("Screen", nil, Vector3.new(SW, SH, 0.3), at(0, SY, 0.45), SCREEN_BG)
face:SetAttribute("SurfaceW", SW)
face:SetAttribute("SurfaceH", SH)
for _, cx in ipairs({ -1, 1 }) do
	for _, cy in ipairs({ -1, 1 }) do
		part("Stud", Enum.PartType.Ball, Vector3.new(0.75, 0.75, 0.75), at(cx * (SW / 2 + 0.35), SY + cy * (SH / 2 + 0.35), 0.45), GOLD)
	end
end
-- along the bezel: 6 small gold studs top and bottom (the wheel rim's studs)
for i = 1, 6 do
	local x = -SW / 2 + SW * (i - 0.5) / 6
	part("RimStud", Enum.PartType.Ball, Vector3.new(0.4, 0.4, 0.4), at(x, SY + SH / 2 + 0.38, 0.45), GOLD)
	part("RimStud", Enum.PartType.Ball, Vector3.new(0.4, 0.4, 0.4), at(x, SY - SH / 2 - 0.38, 0.45), GOLD)
end
-- crest on top: a pearl pill with a red LIVE lamp in a gold cup (the client lights it while a round is live)
local crestY = SY + SH / 2 + 1.25
part("Crest", nil, Vector3.new(6.2, 1.4, 0.9), at(0, crestY, 0.85), PEARL)
part("CrestTrim", nil, Vector3.new(6.4, 0.16, 1.0), at(0, crestY - 0.72, 0.85), GOLD)
local crestFace = part("CrestFace", nil, Vector3.new(4.4, 1.1, 0.1), at(0.6, crestY, 0.36), PEARL)
crestFace.Transparency = 1
cyl("LampCup", 0.5, 1.2, at(-2.3, crestY, 0.55) * CFrame.Angles(0, math.rad(90), 0), GOLD)
local lamp = part("LiveLamp", Enum.PartType.Ball, Vector3.new(0.85, 0.85, 0.85), at(-2.3, crestY, 0.3), Color3.fromHex("5A2430"), Enum.Material.SmoothPlastic)
-- the prompts' anchor: an invisible block at chest height in front of the screen
local hit = part("PromptAnchor", nil, Vector3.new(4, 4, 1), at(0, 3, -1.2), PEARL)
hit.Transparency = 1
hit.CanCollide = false
hit.CanQuery = false
hit.CanTouch = false
for _, p in ipairs(model:GetDescendants()) do
	if p:IsA("BasePart") and p ~= hit then p.CanTouch = false end
end
model.PrimaryPart = face
model:SetAttribute("ArenaScreen", true)
model.Parent = workspace
````

## s0201-part-1

Path: `ServerScriptService/LobbyChampions.server.lua`

Class: Script. Source line 1; part 1 of 1. Full script SHA-256: `c2d6c656305bb1af6c1491390e9ac8f4ea76614f6bf793e89e4713d88d27ced2`.

````lua
-- LobbyChampions (Tab overnight lane, Nov 7 2026, SOP Test): the CHAMPIONS podium in the lobby.
-- v750: pearl capitals with rank-colour necking + top plates, the board's post removed (it floats), celebration emotes.
-- Owner (Nov 7 12:22 AM): "displays that show off players". The all-time top 3 of the MOST WINS board stand as avatar statues on
-- three of the game's own pillars (the Arena's MiddlePillar meshes abacus / shaft / capital, cloned and scaled, no uploads):
-- 2nd left (silver), 1st centre and tallest (gold, crown), 3rd right (bronze), like the approved end-of-round podium. Each pillar
-- has a navy plaque: rank, name, wins. A free spot says "WIN ROUNDS TO CLAIM THIS PILLAR". The data is READ ONLY from the same
-- OrderedDataStore the Most Wins board reads (LB_TotalWins_v1, written by LeaderboardManager); nothing is ever written.
-- Statues are anchored, CanCollide/CanQuery/CanTouch off, health locked, nameplates off, and live above the arena's height limit
-- (SpectateFocus ignores bodies above y 300), so rounds, spectate and items never see them. The glass platform is untouched.
-- ROLLBACK: delete this script.
if workspace:FindFirstChild("LobbyChampions") then return end
local Players = game:GetService("Players")
local DataStoreService = game:GetService("DataStoreService")

local NAVY = Color3.fromHex("423F61")
local NAVY_D = Color3.fromHex("29243D")
local PEARL = Color3.fromHex("F3F5FA")
local GOLD = Color3.fromHex("FFD43B")
local MEDAL = { Color3.fromHex("FFD43B"), Color3.fromHex("CDD5E3"), Color3.fromHex("E3A066") }
local MEDAL_TXT = { "FFE23A", "E4EAF5", "F2B27A" }
local FONT = Font.new("rbxasset://fonts/families/FredokaOne.json", Enum.FontWeight.Bold)
local INK = Color3.fromRGB(21, 19, 31)

local plat = workspace:FindFirstChild("LobbyHub") and workspace.LobbyHub:FindFirstChild("MainPlatform")
local platPos, platSize = Vector3.new(200, 480, 0), Vector3.new(120, 3, 120)
if plat and plat:IsA("BasePart") then platPos, platSize = plat.CFrame.Position, plat.Size end
-- south edge, 7 studs in from the glass edge, centred on x; faces the platform centre
local basePos = platPos + Vector3.new(0, platSize.Y / 2, platSize.Z / 2 - 7)
local rot = CFrame.lookAt(basePos, Vector3.new(platPos.X, basePos.Y, platPos.Z)).Rotation
local function at(x, y, z) return CFrame.new(basePos) * rot * CFrame.new(-x, y, z) end -- x = right as seen from the platform

local model = Instance.new("Model")
model.Name = "LobbyChampions"
local function part(name, shape, size, cf, color, mat, parent)
	local p = Instance.new("Part")
	p.Name = name
	p.Shape = shape or Enum.PartType.Block
	p.Size = size
	p.CFrame = cf
	p.Color = color
	p.Material = mat or Enum.Material.SmoothPlastic
	p.TopSurface, p.BottomSurface = Enum.SurfaceType.Smooth, Enum.SurfaceType.Smooth
	p.Anchored = true
	p.CanTouch = false
	p.Parent = parent or model
	return p
end
local function textOn(adornee, props)
	local sg = Instance.new("SurfaceGui")
	sg.Face = Enum.NormalId.Front
	sg.SizingMode = Enum.SurfaceGuiSizingMode.PixelsPerStud
	sg.PixelsPerStud = 60
	sg.LightInfluence = 0
	sg.MaxDistance = 200
	sg.Parent = adornee
	local t = Instance.new("TextLabel")
	t.BackgroundTransparency = 1
	t.FontFace = FONT
	t.TextScaled = true
	t.TextColor3 = Color3.new(1, 1, 1)
	t.Size = UDim2.fromScale(1, 1)
	for k, v in pairs(props) do if k ~= "StrokeT" then t[k] = v end end
	t.Parent = sg
	local s = Instance.new("UIStroke")
	s.Thickness = props.StrokeT or 4
	s.Color = INK
	s.ApplyStrokeMode = Enum.ApplyStrokeMode.Contextual
	s.Parent = t
	return t, sg
end

-- the game's own pillar meshes (white MiddlePillar), cloned while the arena is intact
local function meshOf(kind)
	local mp = workspace:FindFirstChild("Arena") and workspace.Arena:FindFirstChild("MiddlePillar")
	local m = mp and mp:FindFirstChild(kind)
	local g = m and m:FindFirstChild(kind .. "_geom")
	if g and g:IsA("MeshPart") then return g end
	return nil
end
local K = 0.1 -- 1/10 of the arena pillar
local NATIVE = { abacus = Vector3.new(38, 19, 38), shaft = Vector3.new(34, 144, 34), capital = Vector3.new(49, 31, 49) }
local function pillarPiece(kind, name, size, cf, color)
	local src = meshOf(kind)
	local p
	if src then
		p = src:Clone()
		for _, c in ipairs(p:GetChildren()) do c:Destroy() end
		p.Name = name
		p.Size = size
		p.CFrame = cf
		p.Color = color
		p.Material = Enum.Material.SmoothPlastic
		p.Anchored = true
		p.CanTouch = false
		p.Transparency = 0
		p.Parent = model
	else
		p = part(name, Enum.PartType.Cylinder, Vector3.new(size.Y, size.X, size.Z), cf * CFrame.Angles(0, 0, math.rad(90)), color)
	end
	return p
end

local SPOTS = { -- rank, x (viewer right +), shaft height
	{ 1, 0, 5.4 }, { 2, -8.5, 3.9 }, { 3, 8.5, 2.9 },
}
local tops, plaques = {}, {}
for _, s in ipairs(SPOTS) do
	local rank, x, hs = s[1], s[2], s[3]
	local b = NATIVE.abacus * K
	local sh = Vector3.new(NATIVE.shaft.X * K, hs, NATIVE.shaft.Z * K)
	local cp = NATIVE.capital * K
	pillarPiece("abacus", "Base" .. rank, b, at(x, b.Y / 2, 0), MEDAL[rank])
	pillarPiece("shaft", "Shaft" .. rank, sh, at(x, b.Y + hs / 2, 0), PEARL)
	-- v750: pearl capitals (the arena pillars' own white), with the rank colour kept as a thin necking band under the capital
	-- and as the top plate the champion stands on
	pillarPiece("capital", "Capital" .. rank, cp, at(x, b.Y + hs + cp.Y / 2, 0), PEARL)
	part("Necking" .. rank, Enum.PartType.Cylinder, Vector3.new(0.22, sh.X + 0.18, sh.X + 0.18), at(x, b.Y + hs - 0.05, 0) * CFrame.Angles(0, 0, math.rad(90)), MEDAL[rank]).CanCollide = false
	local topY = b.Y + hs + cp.Y
	local cap = part("TopPlate" .. rank, Enum.PartType.Cylinder, Vector3.new(0.3, cp.X - 0.1, cp.X - 0.1), at(x, topY + 0.15, 0) * CFrame.Angles(0, 0, math.rad(90)), MEDAL[rank])
	cap.CanCollide = true
	tops[rank] = { x = x, y = topY + 0.3 }
	-- navy plaque on the shaft's front: rank / name / wins
	local plq = part("Plaque" .. rank, nil, Vector3.new(3.0, 2.3, 0.25), at(x, b.Y + math.max(1.3, hs * 0.5), -1.78), NAVY)
	part("PlaqueRim" .. rank, nil, Vector3.new(3.2, 2.5, 0.18), at(x, b.Y + math.max(1.3, hs * 0.5), -1.66), MEDAL[rank])
	local holder = Instance.new("SurfaceGui")
	holder.Face = Enum.NormalId.Front
	holder.SizingMode = Enum.SurfaceGuiSizingMode.PixelsPerStud
	holder.PixelsPerStud = 80
	holder.LightInfluence = 0
	holder.MaxDistance = 160
	holder.Parent = plq
	local function line(y, h, txt, col, st)
		local t = Instance.new("TextLabel")
		t.BackgroundTransparency = 1
		t.FontFace = FONT
		t.TextScaled = true
		t.Text = txt
		t.TextColor3 = col
		t.Position = UDim2.fromScale(0.05, y)
		t.Size = UDim2.fromScale(0.9, h)
		t.Parent = holder
		local s2 = Instance.new("UIStroke")
		s2.Thickness = st
		s2.Color = INK
		s2.ApplyStrokeMode = Enum.ApplyStrokeMode.Contextual
		s2.Parent = t
		return t
	end
	plaques[rank] = {
		rank = line(0.04, 0.34, "#" .. rank, Color3.fromHex(MEDAL_TXT[rank]), 5),
		name = line(0.4, 0.3, "---", Color3.new(1, 1, 1), 4),
		wins = line(0.72, 0.22, "", Color3.fromHex("B6FF6A"), 3),
	}
end
-- low pearl kerb joining the three bases (keeps the podium one piece; 0.35 tall, so nobody trips)
part("Kerb", nil, Vector3.new(21.5, 0.35, 4.4), at(0, 0.175, 0.2), NAVY)
part("KerbTrim", nil, Vector3.new(21.6, 0.08, 4.5), at(0, 0.24, 0.2), GOLD) -- v749: band below the top
-- title board, floating behind #1
local boardY = tops[1].y + 8.6
-- v750: no post (owner's taste: no plain-part piles); the board floats behind #1 like the lobby itself floats in the sky
local board = part("Board", nil, Vector3.new(11, 2.4, 0.6), at(0, boardY, 3.0), NAVY)
part("BoardRim", nil, Vector3.new(11.6, 3.0, 0.4), at(0, boardY, 3.25), PEARL)
part("BoardTrim", nil, Vector3.new(11.7, 0.16, 0.7), at(0, boardY - 1.55, 3.05), GOLD)
for _, sx in ipairs({ -5.8, 5.8 }) do part("BoardStud", Enum.PartType.Ball, Vector3.new(0.6, 0.6, 0.6), at(sx, boardY, 2.75), GOLD) end
textOn(board, { Text = "CHAMPIONS", Position = UDim2.fromScale(0.04, 0.06), Size = UDim2.fromScale(0.92, 0.6), StrokeT = 6 })
local sub = textOn(board, { Text = "MOST WINS OF ALL TIME", TextColor3 = Color3.fromHex("FFE23A"), Position = UDim2.fromScale(0.15, 0.66), Size = UDim2.fromScale(0.7, 0.28), StrokeT = 3 })
sub.Parent.Name = "SubText"
-- a gold crown over #1's head
-- v753 (owner, Nov 7 8:02 AM: "choose a good looking default crown in Roblox toolbox", "float slowly up and down and shine and be
-- super golden"): ServerStorage.ChampionsCrown is a free Creator Store crown mesh (asset 8269921264 "Crown" by milolemonade15; its
-- mesh and texture are the creator's own public assets, nothing re-uploaded, no scripts kept). It gets a gold sheen, a warm light
-- and a few gold glints; the client script LobbyChampionsCrownFx bobs and slowly turns it. If the asset is missing, the v749
-- primitive crown below is built instead.
local CROWN_W = 2.3 -- studs across
local crown
local crownTemplate = game:GetService("ServerStorage"):FindFirstChild("ChampionsCrown")
if crownTemplate then
	crown = crownTemplate:Clone()
	crown.Name = "Crown"
	for _, d in ipairs(crown:GetDescendants()) do
		if not (d:IsA("BasePart") or d:IsA("DataModelMesh") or d:IsA("Decal") or d:IsA("SurfaceAppearance") or d:IsA("Attachment")) then d:Destroy() end
	end
	local _, csz = crown:GetBoundingBox()
	local w = math.max(csz.X, csz.Z)
	if w > 0 then pcall(function() crown:ScaleTo(crown:GetScale() * CROWN_W / w) end) end
	local main
	for _, p in ipairs(crown:GetDescendants()) do
		if p:IsA("BasePart") then
			main = main or p
			p.Anchored = true
			p.CanTouch = false
			p.CastShadow = false
			p.Material = Enum.Material.Foil
			p.Reflectance = 0.3
			p.Color = Color3.fromRGB(255, 200, 40)
		end
	end
	if main then
		crown.PrimaryPart = main
		local light = Instance.new("PointLight")
		light.Color = Color3.fromRGB(255, 205, 80)
		light.Brightness = 2.2
		light.Range = 9
		light.Shadows = false
		light.Parent = main
		local glints = Instance.new("ParticleEmitter")
		glints.Name = "Glints"
		glints.Texture = "rbxasset://textures/particles/sparkles_main.dds"
		glints.Color = ColorSequence.new(Color3.fromRGB(255, 240, 170), Color3.fromRGB(255, 196, 40))
		glints.LightEmission = 1
		glints.LightInfluence = 0
		glints.Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0), NumberSequenceKeypoint.new(0.3, 0.45), NumberSequenceKeypoint.new(1, 0) })
		glints.Transparency = NumberSequence.new(0.1)
		glints.Lifetime = NumberRange.new(0.8, 1.4)
		glints.Rate = 5
		glints.Speed = NumberRange.new(0.3, 0.8)
		glints.SpreadAngle = Vector2.new(180, 180)
		glints.Rotation = NumberRange.new(0, 360)
		glints.RotSpeed = NumberRange.new(-90, 90)
		glints.Parent = main
	end
	crown:PivotTo(at(0, tops[1].y + 6.4, 0))
else
	crown = Instance.new("Model")
	crown.Name = "Crown"
	local crownCF = at(0, tops[1].y + 6.4, 0)
	-- v749: an open band of 12 gold segments (reads as a ring, not a disc), 6 spikes with ruby tips, a navy inner lining
	local R = 1.25
	for i = 0, 11 do
		local a = math.rad(i * 30)
		local cf = crownCF * CFrame.Angles(0, a, 0) * CFrame.new(0, 0, -R)
		part("BandSeg", nil, Vector3.new(0.7, 0.55, 0.16), cf, GOLD, nil, crown)
		part("Lining", nil, Vector3.new(0.66, 0.4, 0.06), cf * CFrame.new(0, 0, 0.11), NAVY, nil, crown)
		if i % 2 == 0 then
			local sc = cf * CFrame.new(0, 0.62, 0)
			-- two wedges back to back: an isosceles spike seen from outside
			part("Spike", Enum.PartType.Wedge, Vector3.new(0.16, 0.75, 0.3), sc * CFrame.new(-0.15, 0, 0) * CFrame.Angles(0, math.rad(90), 0), GOLD, nil, crown)
			part("Spike", Enum.PartType.Wedge, Vector3.new(0.16, 0.75, 0.3), sc * CFrame.new(0.15, 0, 0) * CFrame.Angles(0, math.rad(-90), 0), GOLD, nil, crown)
			part("Tip", Enum.PartType.Ball, Vector3.new(0.26, 0.26, 0.26), sc * CFrame.new(0, 0.45, 0), Color3.fromHex("FF5A6E"), Enum.Material.Neon, crown)
		else
			part("Gem", Enum.PartType.Ball, Vector3.new(0.22, 0.22, 0.12), cf * CFrame.new(0, 0, -0.09), Color3.fromHex("4FA8FF"), Enum.Material.Neon, crown)
		end
	end
end
crown:SetAttribute("Home", crown:GetPivot())
crown.Parent = model
for _, p in ipairs(crown:GetDescendants()) do if p:IsA("BasePart") then p.CanCollide = false p.CanQuery = false end end

local statues = Instance.new("Folder")
statues.Name = "Statues"
statues.Parent = model
model.Parent = workspace

local setupEmotes
-- ---------- v750: celebration emotes ----------
-- Roblox's own default avatar emotes (the /e wave, /e cheer, /e dance animations every experience can play; nothing uploaded).
-- Each champion breathes in the default idle and, every ~16 s in turn, celebrates: #1 cheers, #2 waves, #3 cheers;
-- a new champion taking a spot celebrates straight away.
local EMOTE = {
	R15 = { idle = "rbxassetid://507766388", cheer = "rbxassetid://507770677", wave = "rbxassetid://507770239", dance = "rbxassetid://507771019" },
	R6 = { idle = "rbxassetid://180435571", cheer = "rbxassetid://129423030", wave = "rbxassetid://128777973", dance = "rbxassetid://182435998" },
}
local CELEBRATE = { "cheer", "wave", "cheer" }
local tracks = {} -- [rank] = { idle = AnimationTrack, cheer = ..., wave = ... }
local function loadTrack(animator, id, prio, looped)
	local a = Instance.new("Animation")
	a.AnimationId = id
	local ok, t = pcall(function() return animator:LoadAnimation(a) end)
	if not ok or not t then return nil end
	t.Priority = prio
	t.Looped = looped
	return t
end
setupEmotes = function(rank, m)
	tracks[rank] = nil
	local hum = m:FindFirstChildOfClass("Humanoid")
	if not hum or not m:FindFirstChild("HumanoidRootPart") then return end
	local animator = hum:FindFirstChildOfClass("Animator") or Instance.new("Animator")
	animator.Parent = hum
	local set = EMOTE[hum.RigType == Enum.HumanoidRigType.R6 and "R6" or "R15"]
	local t = {}
	t.idle = loadTrack(animator, set.idle, Enum.AnimationPriority.Idle, true)
	t.celebrate = loadTrack(animator, set[CELEBRATE[rank]], Enum.AnimationPriority.Action, false)
	tracks[rank] = t
	if t.idle then pcall(function() t.idle:Play(0.3) end) end
	task.delay(1.2 + rank * 0.4, function()
		if tracks[rank] == t and t.celebrate then pcall(function() t.celebrate:Play(0.2) end) end
	end)
end
task.spawn(function()
	local turn = 0
	while true do
		task.wait(16 / 3)
		if not model.Parent then break end
		turn = turn % 3 + 1
		local t = tracks[turn]
		if t and t.celebrate and not t.celebrate.IsPlaying then pcall(function() t.celebrate:Play(0.2) end) end
	end
end)

-- ---------- statues ----------
local current = {} -- [rank] = userId
local function placeStatue(rank, userId)
	local old = statues:FindFirstChild("Champion" .. rank)
	if old then old:Destroy() end
	if not userId then return true end
	local ok, m = pcall(function() return Players:CreateHumanoidModelFromUserId(userId) end)
	if not ok or not m then return end
	m.Name = "Champion" .. rank
	m:SetAttribute("LobbyStatue", true)
	local hum = m:FindFirstChildOfClass("Humanoid")
	if hum then
		hum.DisplayDistanceType = Enum.HumanoidDisplayDistanceType.None
		hum.HealthDisplayType = Enum.HumanoidHealthDisplayType.AlwaysOff
		hum.BreakJointsOnDeath = false
		hum.MaxHealth = math.huge
		hum.Health = math.huge
		hum.PlatformStand = true
		pcall(function() hum.EvaluateStateMachine = false end)
	end
	-- v750: only the root is anchored, so the limbs can play the champion's celebration emote (Motor6D joints stay intact)
	local hrp = m:FindFirstChild("HumanoidRootPart")
	for _, d in ipairs(m:GetDescendants()) do
		if d:IsA("BasePart") then
			d.Anchored = (hrp == nil) or (d == hrp)
			d.CanCollide = false
			d.CanQuery = false
			d.CanTouch = false
			d.Massless = true
		elseif d:IsA("Script") or d:IsA("LocalScript") then
			d:Destroy()
		end
	end
	local t = tops[rank]
	m:PivotTo(at(t.x, t.y + 3, 0)) -- a character looks along its -Z, the same way as at(): toward the platform centre
	local cf, size = m:GetBoundingBox()
	local bottom = cf.Position.Y - size.Y / 2
	m:PivotTo(m:GetPivot() + Vector3.new(0, (basePos.Y + t.y) - bottom, 0))
	m.Parent = statues
	setupEmotes(rank, m)
	if rank == 1 then
		local _, sz = m:GetBoundingBox()
		local _, csz = crown:GetBoundingBox()
		-- v753: the crown hovers with its bottom ~0.7 studs over the statue's head (bob is +-0.35, so it never touches)
		crown:PivotTo(at(t.x, t.y + sz.Y + 0.7 + csz.Y / 2, 0))
		crown:SetAttribute("Home", crown:GetPivot())
	end
	return true
end

local store = DataStoreService:GetOrderedDataStore("LB_TotalWins_v1")
local nameCache = {}
local function nameOf(userId)
	if nameCache[userId] then return nameCache[userId] end
	local p = Players:GetPlayerByUserId(userId)
	if p then nameCache[userId] = p.DisplayName return p.DisplayName end
	local ok, n = pcall(function() return Players:GetNameFromUserIdAsync(userId) end)
	if ok and n then nameCache[userId] = n return n end
	return "Player"
end
local function fmt(n)
	n = math.floor(tonumber(n) or 0)
	if n >= 1000000 then return string.format("%.1fM", n / 1000000) end
	if n >= 10000 then return string.format("%.1fK", n / 1000) end
	local s = tostring(n):reverse():gsub("(%d%d%d)", "%1,"):reverse()
	return (s:gsub("^,", ""))
end
local function refresh()
	local ok, pages = pcall(function() return store:GetSortedAsync(false, 3) end)
	if not ok or not pages then return end
	local ok2, data = pcall(function() return pages:GetCurrentPage() end)
	if not ok2 or type(data) ~= "table" then return end
	for rank = 1, 3 do
		local e = data[rank]
		local uid = e and tonumber(e.key) or nil
		local pq = plaques[rank]
		if uid then
			pq.name.Text = nameOf(uid)
			pq.wins.Text = fmt(e.value) .. (tonumber(e.value) == 1 and " WIN" or " WINS")
		else
			pq.name.Text = "Your spot?"
			pq.wins.Text = "WIN ROUNDS TO CLAIM IT"
		end
		if current[rank] ~= uid then
			-- Record only a completed display update so an avatar-fetch failure retries next refresh.
			if placeStatue(rank, uid) then current[rank] = uid end
		end
	end
	crown.Parent = current[1] and model or nil
end
task.spawn(function()
	task.wait(5)
	while model.Parent do
		pcall(refresh)
		task.wait(120)
	end
end)
````

## s0202-part-1

Path: `ServerScriptService/LobbyExploreBoard.server.lua`

Class: Script. Source line 1; part 1 of 1. Full script SHA-256: `52c219de36ab54ffc09b3b1dc727f1252ebfa88cefd5d11061a5b62c55a2f98f`.

````lua
-- LobbyExploreBoard (Tab overnight lane, Nov 7 2026, SOP Test v750): the EXPLORE board on the lobby's east side.
-- Owner (Nov 7): "clearer routes to existing features ... make existing features feel finished". A wide tap board facing the
-- spawn (opposite the Arena screen, same family: navy stepped plinth with thin gold bands, fluted navy posts, pearl bezel, gold
-- studs, a pearl crest), built from plain primitives, nothing uploaded. Its face is drawn per player by
-- StarterPlayerScripts.LobbyExploreBoardClient: five cards (Shop, Index, Quests, Daily Rewards, Battle Pass) that open the
-- game's OWN panels exactly the way the HUD buttons do. This script changes nothing about rounds, data, the shop or the glass.
-- ROLLBACK: delete this script and StarterPlayerScripts.LobbyExploreBoardClient.
if workspace:FindFirstChild("LobbyExploreBoard") then return end

local NAVY = Color3.fromHex("423F61")
local NAVY_D = Color3.fromHex("29243D")
local PEARL = Color3.fromHex("F3F5FA")
local GOLD = Color3.fromHex("FFD43B")
local FACE_BG = Color3.fromHex("1B1F3B")

local plat = workspace:FindFirstChild("LobbyHub") and workspace.LobbyHub:FindFirstChild("MainPlatform")
local platPos, platSize = Vector3.new(200, 480, 0), Vector3.new(120, 3, 120)
if plat and plat:IsA("BasePart") then platPos, platSize = plat.CFrame.Position, plat.Size end
-- east edge, 6 studs in from the glass edge, centred on the platform's z (mirrors the Arena screen); faces the centre (-X)
local basePos = platPos + Vector3.new(platSize.X / 2 - 6, platSize.Y / 2, 0)
local rot = CFrame.lookAt(basePos, Vector3.new(platPos.X, basePos.Y, platPos.Z)).Rotation

local model = Instance.new("Model")
model.Name = "LobbyExploreBoard"
local function part(name, shape, size, cf, color, mat)
	local p = Instance.new("Part")
	p.Name = name
	p.Shape = shape or Enum.PartType.Block
	p.Size = size
	p.CFrame = cf
	p.Color = color
	p.Material = mat or Enum.Material.SmoothPlastic
	p.TopSurface, p.BottomSurface = Enum.SurfaceType.Smooth, Enum.SurfaceType.Smooth
	p.Anchored = true
	p.CastShadow = false
	p.CanTouch = false
	p.Parent = model
	return p
end
-- x = right (seen from the platform), y = up, z = toward the back wall
local function at(x, y, z) return CFrame.new(basePos) * rot * CFrame.new(-x, y, z) end

local SW, SH = 22, 7.6            -- the tap face (studs)
local SY = 2.3 + SH / 2           -- low enough to read and tap from the glass on a phone
part("BaseBoard", nil, Vector3.new(SW + 2, 0.7, 3.2), at(0, 0.35, 0.6), NAVY)
part("BaseTrim", nil, Vector3.new(SW + 2.1, 0.14, 3.3), at(0, 0.5, 0.6), GOLD)
part("BaseStep", nil, Vector3.new(SW - 1, 0.45, 2.4), at(0, 0.92, 0.75), NAVY)
part("StepTrim", nil, Vector3.new(SW - 0.9, 0.1, 2.5), at(0, 1.02, 0.75), GOLD)
for _, sx in ipairs({ -(SW / 2 + 0.2), SW / 2 + 0.2 }) do
	local top = SY + SH / 2 + 1.2
	part("Post", nil, Vector3.new(1.2, top - 1.1, 1.1), at(sx, 1.1 + (top - 1.1) / 2, 1.0), NAVY)
	for _, fx in ipairs({ -0.33, 0, 0.33 }) do part("Flute", nil, Vector3.new(0.11, 1.6, 0.1), at(sx + fx, 2.2, 0.42), NAVY_D) end
	local band = part("PostBand", Enum.PartType.Cylinder, Vector3.new(0.24, 1.55, 1.55), at(sx, 3.05, 1.0) * CFrame.Angles(0, 0, math.rad(90)), GOLD)
	part("Finial", Enum.PartType.Ball, Vector3.new(0.9, 0.9, 0.9), at(sx, top + 0.35, 1.0), GOLD)
end
part("Bezel", nil, Vector3.new(SW + 1.2, SH + 1.2, 0.6), at(0, SY, 0.8), PEARL)
part("Frame", nil, Vector3.new(SW + 1.8, SH + 1.8, 0.4), at(0, SY, 1.1), NAVY_D)
local face = part("Face", nil, Vector3.new(SW, SH, 0.3), at(0, SY, 0.45), FACE_BG)
face:SetAttribute("SurfaceW", SW)
face:SetAttribute("SurfaceH", SH)
for i = 1, 8 do
	local x = -SW / 2 + SW * (i - 0.5) / 8
	part("RimStud", Enum.PartType.Ball, Vector3.new(0.36, 0.36, 0.36), at(x, SY + SH / 2 + 0.33, 0.45), GOLD)
end
-- crest: a pearl pill on top with a gold trim; the client writes EXPLORE on it
local crestY = SY + SH / 2 + 1.25
part("Crest", nil, Vector3.new(7.2, 1.4, 0.9), at(0, crestY, 0.8), PEARL)
part("CrestTrim", nil, Vector3.new(7.4, 0.16, 1.0), at(0, crestY - 0.72, 0.8), GOLD)
for _, sx in ipairs({ -3.25, 3.25 }) do part("CrestStud", Enum.PartType.Ball, Vector3.new(0.5, 0.5, 0.5), at(sx, crestY, 0.3), GOLD) end
local crestFace = part("CrestFace", nil, Vector3.new(5.6, 1.15, 0.1), at(0, crestY, 0.32), PEARL)
crestFace.Transparency = 1
crestFace.CanCollide = false
crestFace.CanQuery = false
model.PrimaryPart = face
model:SetAttribute("ExploreBoard", true)
model.Parent = workspace
````

## s0203-part-1

Path: `ServerScriptService/LobbySpinWheel.server.lua`

Class: Script. Source line 1; part 1 of 1. Full script SHA-256: `7238d0879a02c083e6b403979e464d8455465becebcddd38ced1b028f1bdbb4e`.

````lua
-- LobbySpinWheel v2 (ServerScriptService, Tab, Nov 7 2026, SOP Test). Owner (Nov 7): "the wheel is so deformed rn and
-- ugly you gotta remake it completely ... keep the part where it shows the icons ... remove the spin the wheel interaction,
-- instead have a animations thing like the video ... players can js step on it and the gui pops up and when they get out
-- the gui disappears". Rebuilt from scratch:
--   * the face is real geometry: 7 slices x 8 thin wedge triangles each (a 56-sided disc, perfectly round), gold seams,
--     a raised 72-segment gold rim on a dark-gold lip and a navy back plate, 16 neon bulbs, a navy+gold hub
--   * slice icons / labels / % are a SurfaceGui on a flat transparent face card (no CanvasGroup, nothing stretched)
--   * a gold pin pointer at the top under a DAILY SPIN plaque; navy A-frame stand on a stepped round base
--   * NO ProximityPrompt. A glowing step-on circle (SpinZone) sits on the floor in front; DailySpinClient animates it
--     and opens / closes the Daily Spin panel when the player stands in it (center + radius on workspace attributes,
--     so it works with StreamingEnabled). The OpenDailySpin remote is still created (the client listens for it).
-- No uploads: icons are the same game art ids the wheel already used; the sparkle texture is an engine built-in.
local RS = game:GetService("ReplicatedStorage")
local Config = require(RS:WaitForChild("DailySpinConfig"))

if workspace:FindFirstChild("LobbySpinWheel") then return end

local openRemote = RS:FindFirstChild("OpenDailySpin")
if not openRemote then
	openRemote = Instance.new("RemoteEvent")
	openRemote.Name = "OpenDailySpin"
	openRemote.Parent = RS
end

local FONT = Font.new("rbxasset://fonts/families/FredokaOne.json", Enum.FontWeight.Bold)
local INK = Color3.fromRGB(21, 19, 31)
local WHITE = Color3.new(1, 1, 1)
local N = #Config.Rewards
local SEG = 360 / N
local function hx(s) return Color3.fromHex(s) end

local TOTALW = 0
for _, r in ipairs(Config.Rewards) do TOTALW += math.max(0, tonumber(r.weight) or 0) end
local function pct(r)
	if TOTALW <= 0 then return "" end
	local p = 100 * math.max(0, tonumber(r.weight) or 0) / TOTALW
	if math.abs(p - math.floor(p + 0.5)) < 0.05 then return string.format("%d%%", math.floor(p + 0.5)) end
	return string.format("%.1f%%", p)
end
-- slice skins (same table as DailySpinClient's panel wheel): navy / pearl / gold with jewel tones for the rare slices
local SKIN = {
	sky = { hx("A8DCFF"), hx("63B6F5"), hx("3C8AD6") }, ruby = { hx("FF7F91"), hx("E2365A"), hx("A3173D") },
	purple = { hx("B992FF"), hx("8053E6"), hx("5B30B8") }, gold = { hx("FFE27A"), hx("F7BC3C"), hx("DA9114") },
	navy = { hx("4B5494"), hx("2F3772"), hx("1F2550") }, royal = { hx("6E9BF5"), hx("3F69CF"), hx("2949A3") },
	pearl = { hx("FFFFFF"), hx("F2EFE7"), hx("D8D2C2") },
}
local function skinOf(r)
 if r.kind=="xp" then return {hx("7FF0E0"),hx("2FD4C0"),hx("16A99A")}end
 if r.kind=="spins" then return {hx("FFA3D2"),hx("FF6FB5"),hx("E2408F")}end
	if r.kind == "potion" then return r.potion == "CelestialPotion" and SKIN.sky or SKIN.purple end
	if r.kind == "blessing" or r.rainbow or r.kind == "mythic" then return SKIN.ruby end
	if r.kind == "coins" then return {hx("FFC56B"),hx("FF9A2E"),hx("F0700F")}end
	if r.kind == "rolls" then return (tonumber(r.amount) or 0) >= 2 and SKIN.royal or SKIN.sky end
	return SKIN.navy
end
local KIND_ICONS = {
	cash1 = "rbxassetid://137231125533467", cash2 = "rbxassetid://79089179045034",
	roll1 = "rbxassetid://80161755444471", roll2 = "rbxassetid://74853785672566",
	potionLeg = "rbxassetid://121257714311068",
}
local function iconFor(r)
	if type(r.icon) == "string" and r.icon ~= "" and r.icon ~= "rbxassetid://0" then return r.icon end
	if r.kind == "potion" then return KIND_ICONS.potionLeg end
	if r.kind == "coins" then return (tonumber(r.amount) or 0) >= 200 and KIND_ICONS.cash2 or KIND_ICONS.cash1 end
	if r.kind == "rolls" then return (tonumber(r.amount) or 0) >= 2 and KIND_ICONS.roll2 or KIND_ICONS.roll1 end
	return nil
end

local NAVY = hx("2F3772")
local NAVY_D = hx("1F2550")
local GOLD = hx("FFC83D")
local GOLD_D = hx("D9961C")
local PEARL = hx("F3F5FA")

-- placement: the +X/+Z corner of the main platform (same spot as before), facing the platform centre
local plat = workspace:FindFirstChild("MainPlatform", true)
local platPos, platSize = Vector3.new(200, 480, 0), Vector3.new(120, 3, 120)
if plat and plat:IsA("BasePart") then platPos, platSize = plat.CFrame.Position, plat.Size end
local basePos = platPos + Vector3.new(platSize.X / 2 - 7.0, platSize.Y / 2, platSize.Z / 2 - 7.0)
local fwd = (Vector3.new(platPos.X, basePos.Y, platPos.Z) - basePos).Unit -- toward the players
local UPV = Vector3.new(0, 1, 0)

local model = Instance.new("Model")
model.Name = "LobbySpinWheel"
pcall(function() model.ModelStreamingMode = Enum.ModelStreamingMode.Persistent end)

local function part(name, shape, size, cf, color, parent, mat)
	local p = Instance.new("Part")
	p.Name = name
	p.Shape = shape or Enum.PartType.Block
	p.Size = size
	p.CFrame = cf
	p.Color = color
	p.Material = mat or Enum.Material.SmoothPlastic
	p.TopSurface = Enum.SurfaceType.Smooth
	p.BottomSurface = Enum.SurfaceType.Smooth
	p.Anchored = true
	p.CastShadow = false
	p.Parent = parent or model
	return p
end
local function wedge(name, size, cf, color, parent)
	local w = Instance.new("WedgePart")
	w.Name = name
	w.Size = size
	w.CFrame = cf
	w.Color = color
	w.Material = Enum.Material.SmoothPlastic
	w.TopSurface = Enum.SurfaceType.Smooth
	w.BottomSurface = Enum.SurfaceType.Smooth
	w.Anchored = true
	w.CastShadow = false
	w.Parent = parent or model
	return w
end
-- a flat triangle a-b-c (world points) of the given thickness, from two wedges
local function tri(a, b, c, thick, color, name, parent)
	local ab, ac, bc = b - a, c - a, c - b
	local abd, acd, bcd = ab:Dot(ab), ac:Dot(ac), bc:Dot(bc)
	if abd > acd and abd > bcd then c, a = a, c elseif acd > bcd and acd > abd then a, b = b, a end
	ab, ac, bc = b - a, c - a, c - b
	local right = ac:Cross(ab).Unit
	local up = bc:Cross(right).Unit
	local back = bc.Unit
	local height = math.abs(ab:Dot(up))
	local w1 = wedge(name, Vector3.new(thick, height, math.abs(ab:Dot(back))), CFrame.fromMatrix((a + b) / 2, right, up, back), color, parent)
	local w2 = wedge(name, Vector3.new(thick, height, math.abs(ac:Dot(back))), CFrame.fromMatrix((a + c) / 2, -right, up, -back), color, parent)
	return w1, w2
end
local function strut(a, b, thick, color, name, parent)
	local d = b - a
	return part(name, nil, Vector3.new(thick, thick, d.Magnitude), CFrame.lookAt(a, b) * CFrame.new(0, 0, -d.Magnitude / 2), color, parent)
end

-- ===================== the stand =====================
local stand = Instance.new("Model")
stand.Name = "Stand"
stand.Parent = model
local function vcyl(name, d, h, y, color, zOff) -- vertical cylinder on the base axis
	return part(name, Enum.PartType.Cylinder, Vector3.new(h, d, d),
		CFrame.new(basePos + Vector3.new(0, y, 0) + fwd * (zOff or 0)) * CFrame.Angles(0, 0, math.rad(90)), color, stand)
end
vcyl("Base", 7.6, 0.6, 0.3, NAVY_D)
vcyl("BaseBand", 7.75, 0.14, 0.62, GOLD)
vcyl("Step", 6.0, 0.5, 0.95, NAVY)
vcyl("StepBand", 6.12, 0.12, 1.24, GOLD)
vcyl("Plinth", 3.4, 0.5, 1.5, NAVY_D, -0.9)

local R = 6 -- wheel radius (studs)
local HUB_Y = 10.4 -- wheel centre above the floor
local center = basePos + Vector3.new(0, HUB_Y, 0)
local rightV = (-fwd):Cross(UPV) -- the viewer's right (explicit basis: x right, y up, z toward the viewer)
local function W(x, y, z) return center + rightV * x + UPV * y + fwd * z end -- x right, y up, z toward the viewer
local function at(x, y, z) return CFrame.fromMatrix(W(x, y, z), -rightV, UPV, -fwd) end -- a frame whose Front (-Z) faces the viewer
local function face(x, y, z) return CFrame.fromMatrix(W(x, y, z), fwd, UPV, -rightV) end -- cylinder axis (X) toward the viewer

vcyl("Column", 1.5, HUB_Y - 1.75, 1.75 + (HUB_Y - 1.75) / 2, NAVY, -1.25)
vcyl("ColumnBand", 1.8, 0.22, 2.4, GOLD, -1.25)
for _, s in ipairs({ -1, 1 }) do
	local a = W(s * 2.9, -HUB_Y + 1.25, -1.25)
	local b = W(s * 0.75, -0.8, -1.25)
	strut(a, b, 0.75, NAVY, "Leg", stand)
	part("Foot", Enum.PartType.Ball, Vector3.new(1.05, 1.05, 1.05), CFrame.new(a), GOLD, stand)
end
part("Axle", Enum.PartType.Cylinder, Vector3.new(1.4, 1.1, 1.1), face(0, 0, -0.95), NAVY_D, stand)

-- ===================== the wheel =====================
local wheelM = Instance.new("Model")
wheelM.Name = "Wheel"
wheelM.Parent = model
part("BackPlate", Enum.PartType.Cylinder, Vector3.new(0.4, 2 * (R + 1.25), 2 * (R + 1.25)), face(0, 0, -0.55), NAVY_D, wheelM)
-- the lip sits BEHIND the slice faces (front at -0.05 vs the slices' 0.15); in v755 it sat in front and hid them
part("RimLip", Enum.PartType.Cylinder, Vector3.new(0.3, 2 * (R + 0.95), 2 * (R + 0.95)), face(0, 0, -0.2), GOLD_D, wheelM)

-- the slices: 8 thin triangles each, so the face is a 56-sided disc
local SUB = 8
local function P(angDeg, r, z) local a = math.rad(angDeg) return W(r * math.sin(a), r * math.cos(a), z) end
local slices = Instance.new("Model")
slices.Name = "Slices"
slices.Parent = wheelM
for i, r in ipairs(Config.Rewards) do
	local sk = skinOf(r)
	local a0 = (i - 1) * SEG
	for k = 0, SUB - 1 do
		local t0, t1 = a0 + SEG * k / SUB, a0 + SEG * (k + 1) / SUB
		-- outer band in the slice's rim colour, inner band in its middle colour, a hub band in its deep colour:
		-- a stepped radial gradient that reads as depth without any gloss
		local function band(r0, r1, col)
			if r0 <= 0 then
				tri(P(t0, 0, 0), P(t0, r1, 0), P(t1, r1, 0), 0.3, col, "Slice" .. i, slices)
			else
				tri(P(t0, r0, 0), P(t0, r1, 0), P(t1, r1, 0), 0.3, col, "Slice" .. i, slices)
				tri(P(t0, r0, 0), P(t1, r1, 0), P(t1, r0, 0), 0.3, col, "Slice" .. i, slices)
			end
		end
		band(0, 2.6, sk[3])
		band(2.6, R - 0.6, sk[2])
		band(R - 0.6, R * 0.995, sk[1]) -- a light edge just inside the rim
	end
end
-- gold seams between slices
for i = 1, N do
	local a = (i - 1) * SEG
	local p0, p1 = P(a, 1.7, 0.2), P(a, R - 0.05, 0.2)
	part("Seam", nil, Vector3.new(0.12, 0.14, (p1 - p0).Magnitude), CFrame.lookAt((p0 + p1) / 2, p1, -fwd), GOLD, wheelM)
end
-- the raised gold rim: 72 tangential segments (smooth to the eye at this size)
local RIM_IN, RIM_OUT = R - 0.08, R + 0.8
local rimM = Instance.new("Model")
rimM.Name = "Rim"
rimM.Parent = wheelM
local RS_N = 72
for k = 0, RS_N - 1 do
	local a = (k + 0.5) * 360 / RS_N
	local mid = (RIM_IN + RIM_OUT) / 2
	local len = 2 * RIM_OUT * math.tan(math.pi / RS_N) + 0.03
	local c = P(a, mid, 0.18)
	local radial = (P(a, 1, 0.18) - P(a, 0, 0.18)).Unit
	local tangent = radial:Cross(fwd).Unit
	part("RimSeg", nil, Vector3.new(len, RIM_OUT - RIM_IN, 0.5), CFrame.fromMatrix(c, tangent, radial, tangent:Cross(radial)), GOLD, rimM)
end
-- 16 bulbs on the rim (offset half a step so none hides behind the pointer); the client chases them
local lights = Instance.new("Model")
lights.Name = "Lights"
lights.Parent = wheelM
for k = 0, 15 do
	local b = part("Bulb", Enum.PartType.Ball, Vector3.new(0.42, 0.42, 0.42), CFrame.new(P(k * 22.5 + 11.25, R + 0.36, 0.5)),
		k % 2 == 0 and hx("FFF3CF") or GOLD, lights, Enum.Material.Neon)
	b.CanCollide = false
	b:SetAttribute("Idx", k + 1)
end
-- hub
part("HubRing", Enum.PartType.Cylinder, Vector3.new(0.5, 3.6, 3.6), face(0, 0, 0.25), GOLD, wheelM)
local hub = part("Hub", Enum.PartType.Cylinder, Vector3.new(0.5, 3.0, 3.0), face(0, 0, 0.42), NAVY, wheelM)

-- labels: one SurfaceGui on a flat transparent card over the slices (crisp, square, never stretched)
local card = part("FaceCard", nil, Vector3.new(2 * R, 2 * R, 0.02), at(0, 0, 0.2), WHITE, wheelM)
card.Transparency = 1
card.CanCollide = false
card.CanQuery = false
card.CanTouch = false
local sg = Instance.new("SurfaceGui")
sg.Name = "WheelFace"
sg.Face = Enum.NormalId.Front
sg.SizingMode = Enum.SurfaceGuiSizingMode.PixelsPerStud
sg.PixelsPerStud = 60
sg.LightInfluence = 0
sg.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
sg.Parent = card
local function make(cls, props, parent)
	local o = Instance.new(cls)
	for k, v in pairs(props) do o[k] = v end
	o.Parent = parent
	return o
end
local function label(parent, txt, pos, size, color, strokeT, z)
	local t = make("TextLabel", { BackgroundTransparency = 1, FontFace = FONT, Text = txt, TextScaled = true, TextColor3 = color or WHITE,
		AnchorPoint = Vector2.new(0.5, 0.5), Position = pos, Size = size, ZIndex = z or 3 }, parent)
	make("UIStroke", { Thickness = strokeT or 5, Color = INK, LineJoinMode = Enum.LineJoinMode.Round }, t)
	return t
end
for i, r in ipairs(Config.Rewards) do
	local mid = (i - 1) * SEG + SEG / 2
	local flip = mid % 360 > 100 and mid % 360 < 281
	local arm = make("Frame", { Name = "Slice" .. i, AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5),
		Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1, Rotation = mid }, sg)
	local rare = (tonumber(r.weight) or 0) <= 4
	local function at2(rad) return UDim2.fromScale(0.5, 0.5 - rad) end
	local rot = flip and 180 or 0
	local pctL = label(arm, pct(r), at2(0.44), UDim2.fromScale(0.19, 0.06), rare and hx("FFE27A") or WHITE, 5, 4)
	pctL.Rotation = rot
	local nameL = label(arm, r.short or r.label, at2(0.372), UDim2.fromScale(0.22, 0.058), WHITE, 5, 4)
	nameL.Rotation = rot
	local img = iconFor(r)
	if img then
		local ic = make("ImageLabel", { Name = "Icon", BackgroundTransparency = 1, Image = img, ScaleType = Enum.ScaleType.Fit,
			AnchorPoint = Vector2.new(0.5, 0.5), Position = at2(0.255), Size = UDim2.fromScale(0.16, 0.16), Rotation = rot, ZIndex = 3 }, arm)
		make("ImageLabel", { Name = "IconShadow", BackgroundTransparency = 1, Image = img, ScaleType = Enum.ScaleType.Fit, ImageColor3 = INK,
			ImageTransparency = 0.55, AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.new(0.5, 3, 0.5 - 0.255, 5),
			Size = UDim2.fromScale(0.16, 0.16), Rotation = rot, ZIndex = 2 }, arm)
		local _ = ic
	elseif r.emoji then
		local e = label(arm, r.emoji, at2(0.255), UDim2.fromScale(0.13, 0.13), WHITE, 0, 3)
		e.Rotation = rot
	end
end
-- hub text
local hsg = make("SurfaceGui", { Name = "HubText", Face = Enum.NormalId.Right, SizingMode = Enum.SurfaceGuiSizingMode.PixelsPerStud,
	PixelsPerStud = 80, LightInfluence = 0 }, hub)
label(hsg, "DAILY", UDim2.fromScale(0.5, 0.36), UDim2.fromScale(0.62, 0.2), hx("FFD866"), 4)
label(hsg, "SPIN", UDim2.fromScale(0.5, 0.62), UDim2.fromScale(0.66, 0.28), WHITE, 5)

-- the pointer: a gold pin (navy-outlined tip, gold head with a pearl jewel) dipping into the top of the rim
local ptrM = Instance.new("Model")
ptrM.Name = "Pointer"
ptrM.Parent = model
tri(W(-0.95, R + 1.35, 0.62), W(0.95, R + 1.35, 0.62), W(0, R - 0.95, 0.62), 0.3, NAVY_D, "PointerEdge", ptrM)
tri(W(-0.72, R + 1.3, 0.8), W(0.72, R + 1.3, 0.8), W(0, R - 0.62, 0.8), 0.32, GOLD, "PointerTip", ptrM)
part("PointerHead", Enum.PartType.Ball, Vector3.new(1.55, 1.55, 1.55), CFrame.new(W(0, R + 1.55, 0.7)), GOLD, ptrM)
part("PointerJewel", Enum.PartType.Ball, Vector3.new(0.6, 0.6, 0.6), CFrame.new(W(0, R + 1.6, 1.33)), PEARL, ptrM, Enum.Material.Neon)

-- the DAILY SPIN plaque above the pointer
local plaque = part("Plaque", nil, Vector3.new(7.2, 1.7, 0.45), at(0, R + 3.05, 0.45), NAVY, model)
part("PlaqueFrame", nil, Vector3.new(7.6, 2.1, 0.35), at(0, R + 3.05, 0.3), GOLD, model)
for _, s in ipairs({ -1, 1 }) do
	part("PlaqueKnob", Enum.PartType.Ball, Vector3.new(0.9, 0.9, 0.9), CFrame.new(W(s * 4.05, R + 3.05, 0.35)), GOLD, model)
end
local psg = make("SurfaceGui", { Name = "PlaqueText", Face = Enum.NormalId.Front, SizingMode = Enum.SurfaceGuiSizingMode.PixelsPerStud,
	PixelsPerStud = 60, LightInfluence = 0 }, plaque)
label(psg, "DAILY SPIN", UDim2.fromScale(0.5, 0.5), UDim2.fromScale(0.9, 0.78), hx("FFD866"), 6)

-- ===================== the step-on circle =====================
local ZR = 5 -- radius players stand in
local zc = basePos + fwd * 10.5
local zone = Instance.new("Model")
zone.Name = "SpinZone"
zone.Parent = model
local FY = basePos.Y
local function flat(name, d, h, y, color, mat, tr)
	local p = part(name, Enum.PartType.Cylinder, Vector3.new(h, d, d), CFrame.new(Vector3.new(zc.X, FY + y, zc.Z)) * CFrame.Angles(0, 0, math.rad(90)), color, zone, mat)
	p.CanCollide = false
	p.CanQuery = false
	p.CanTouch = false
	p.Transparency = tr or 0
	return p
end
flat("Glow", 2 * ZR + 0.5, 0.04, 0.03, GOLD, Enum.Material.Neon)
flat("Disc", 2 * ZR - 0.1, 0.08, 0.05, NAVY_D, nil, 0.08)
flat("InnerDisc", 2 * 3.0, 0.04, 0.1, NAVY, nil, 0.1)
local pulse = flat("Pulse", 2, 0.02, 0.105, GOLD, Enum.Material.Neon, 0.4)
local function ringSegs(groupName, r, count, arcDeg, gapsEvery, w, color, y)
	local g = Instance.new("Model")
	g.Name = groupName
	g.Parent = zone
	for k = 0, count - 1 do
		local a = math.rad(k * 360 / count)
		if not gapsEvery or (k % gapsEvery) < gapsEvery - 2 then
			local len = 2 * r * math.tan(math.rad(arcDeg) / 2) + 0.02
			local pos = Vector3.new(zc.X + r * math.cos(a), FY + y, zc.Z + r * math.sin(a))
			local tangent = Vector3.new(-math.sin(a), 0, math.cos(a))
			local p = part("Seg", nil, Vector3.new(w, 0.05, len), CFrame.lookAt(pos, pos + tangent), color, g, Enum.Material.Neon)
			p.CanCollide = false
			p.CanQuery = false
			p.CanTouch = false
		end
	end
	return g
end
ringSegs("Arcs", ZR - 0.75, 36, 10, 12, 0.42, GOLD, 0.12) -- 3 long gold arcs (10 segments each, 2-gap breaks)
ringSegs("Dash", 3.45, 16, 12, nil, 0.18, PEARL, 0.12) -- 16 pearl dashes, counter-rotating
-- the floor label (reads upright for someone walking toward the wheel)
local tag = part("ZoneText", nil, Vector3.new(0.02, 4.4, 5.6), CFrame.fromMatrix(Vector3.new(zc.X, FY + 0.13, zc.Z), UPV, -fwd, UPV:Cross(-fwd)), WHITE, zone)
tag.Transparency = 1
tag.CanCollide = false
tag.CanQuery = false
tag.CanTouch = false
local zsg = make("SurfaceGui", { Name = "ZoneText", Face = Enum.NormalId.Right, SizingMode = Enum.SurfaceGuiSizingMode.PixelsPerStud,
	PixelsPerStud = 50, LightInfluence = 0 }, tag)
label(zsg, "DAILY SPIN", UDim2.fromScale(0.5, 0.4), UDim2.fromScale(0.94, 0.26), hx("FFD866"), 5)
label(zsg, "STEP IN", UDim2.fromScale(0.5, 0.64), UDim2.fromScale(0.6, 0.16), PEARL, 4)
-- soft rising sparkles (engine built-in texture, no upload)
local em = part("Sparkles", nil, Vector3.new(2 * ZR - 1.5, 0.1, 2 * ZR - 1.5), CFrame.new(Vector3.new(zc.X, FY + 0.15, zc.Z)), WHITE, zone)
em.Transparency = 1
em.CanCollide = false
em.CanQuery = false
em.CanTouch = false
local pe = Instance.new("ParticleEmitter")
pe.Name = "Rise"
pe.Texture = "rbxasset://textures/particles/sparkles_main.dds"
pe.Color = ColorSequence.new(hx("FFE7A0"), GOLD)
pe.LightEmission = 1
pe.Rate = 7
pe.Lifetime = NumberRange.new(1.4, 2.4)
pe.Speed = NumberRange.new(1.5, 3)
pe.EmissionDirection = Enum.NormalId.Top
pe.SpreadAngle = Vector2.new(8, 8)
pe.Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.35), NumberSequenceKeypoint.new(1, 0) })
pe.Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.2), NumberSequenceKeypoint.new(1, 1) })
pe.Parent = em

-- the client reads these (works under StreamingEnabled even before the parts stream in)
workspace:SetAttribute("DailySpinZone", Vector3.new(zc.X, FY, zc.Z))
workspace:SetAttribute("DailySpinZoneR", ZR)

for _, d in ipairs(model:GetDescendants()) do
	if d:IsA("BasePart") and d.Parent ~= zone and d.Parent and d.Parent.Parent ~= zone and d.Name ~= "Bulb" and d.Name ~= "FaceCard" then
		d.CanCollide = true
	end
end
model.Parent = workspace
````

## s0204-part-1

Path: `ServerScriptService/MeterItemServer.server.lua`

Class: Script. Source line 1; part 1 of 1. Full script SHA-256: `ff6814ec94617dbfa81144fc31f9db442aa9af3199b7ecc07490363ebf119936`.

````lua
-- MeterItemServer (ServerScriptService Script) — Tab, lane C, Oct 14 2026.
-- Runs every "meter item" (ReplicatedStorage.SOPMeterItem.Items, active when ItemDefs.Items[id].kind == "meter").
-- The client only ASKS (RemoteEvent SOPMeterItemAction: tool, "start" | "stop"); the server owns the meter.
-- SHIELD while raised (all through existing systems, nothing new in knockback):
--   * a ForceField named "SOPShield" (Visible = false) in the character = CombatUtil.isProtected = immune to every push,
--     pull, swap, freeze, slip and launch from every side (the game's existing protection path)
--   * CombatUtil.setMod(hum, "meter_shield", {mult = 0.6, jumpMult = 0.8}) = slower walk, lower jump (the ONE speed system)
--   * character attributes SOPShieldUp + SprintBlocked (sprint refuses), white Highlight outline so everyone SEES it
--   * a blocked hit costs meter: ItemHandler's push() calls CombatUtil.onShieldBlock (1-line patch); 8 %, heavy 15 %
-- Published on the Tool for the client GUI: MeterValue (0-100), MeterState, MeterBrokenLeft, MeterBlockSeq.
local task = (function() local ok, W = pcall(function() return require(game:GetService("ServerScriptService"):WaitForChild("SOPWorldClock", 10)) end) return ok and type(W) == "table" and W.task or task end)() -- v395: Chronos's freeze holds this script's timers (SOPWorldClock)
local Players = game:GetService("Players")
local RS = game:GetService("ReplicatedStorage")
local SSS = game:GetService("ServerScriptService")
local RunService = game:GetService("RunService")

local Meter = require(RS:WaitForChild("SOPMeterItem"))
local CombatUtil = require(SSS:WaitForChild("CombatUtil"))
local AntiCheat = nil
pcall(function() AntiCheat = require(SSS:WaitForChild("AntiCheat", 5)) end)
local ItemDefs = nil
pcall(function()
	local is = RS:FindFirstChild("ItemSystem")
	local m = is and is:WaitForChild("ItemDefs", 5)
	if m then ItemDefs = require(m) end
end)

local remote = RS:FindFirstChild("SOPMeterItemAction")
if not remote then
	remote = Instance.new("RemoteEvent")
	remote.Name = "SOPMeterItemAction"
	remote.Parent = RS
end

local MOD = "meter_shield"
-- Nov 12 (Tab, overnight lead): the OG SHIELD as a FORWARD BARRIER (switch ReplicatedStorage.ShieldBarrierNov12, BoolValue).
-- true: raising sets character attributes SOPBarrierUp (+ SOPShieldUp) and NO all-sides ForceField; CombatUtil.barrierBlocks decides
-- per hit (front arc only). Every blocked hit costs durability by its strength (BARRIER_COST); 0 = it SHATTERS (broken lockout,
-- then recharges). The wall's look is drawn by each client (StarterPlayerScripts.ShieldBarrierClient) from these attributes and
-- the RemoteEvent ReplicatedStorage.ShieldBarrierFX ("raise" | "block" | "break" | "lower"). Bots holding it turn to face the
-- nearest rival. false = the v1077 Shield exactly (all-sides ForceField, 7 s meter).
local barrierSw = RS:FindFirstChild("ShieldBarrierNov12")
local function barrierOn() return barrierSw ~= nil and barrierSw.Value == true end
local barrierFX = RS:FindFirstChild("ShieldBarrierFX")
if not barrierFX then barrierFX = Instance.new("RemoteEvent") barrierFX.Name = "ShieldBarrierFX" barrierFX.Parent = RS end
local function barrierCost(power)
	local p = math.abs(tonumber(power) or 30)
	return math.clamp(6 + p * 0.22, 6, 24)
end
if CombatUtil.SHADE_OK then CombatUtil.SHADE_OK[MOD] = true end -- our own slow is never "harmful" (Sombrero shade)

local meters = setmetatable({}, { __mode = "k" }) -- [Tool] = { m, cfg, id, owner, fx = {}, lastPub, lastBlock = {} }
local live = {} -- tools whose meter is changing (active / recharging / broken) -> ticked

local function now() return os.clock() end

local function cfgFor(tool)
	if typeof(tool) ~= "Instance" or not tool:IsA("Tool") then return nil end
	local id = tool:GetAttribute("ItemId")
	local cfg = Meter.config(id)
	if not cfg then return nil end
	if ItemDefs and ItemDefs.Items and ItemDefs.Items[id] and ItemDefs.Items[id].kind ~= "meter" then return nil end -- old v229 items stay theirs
	return cfg, id
end

local function rec(tool)
	local r = meters[tool]
	if r then return r end
	local cfg, id = cfgFor(tool)
	if not cfg then return nil end
	r = { m = Meter.new(cfg, now()), cfg = cfg, id = id, fx = {}, lastPub = -1, lastBlock = {}, blockSeq = 0 }
	meters[tool] = r
	return r
end

local function publish(tool, r, force)
	local t = now()
	local st = r.m:state(t)
	local pct = math.floor(r.m:percent() * 10 + 0.5) / 10
	if force or st ~= tool:GetAttribute("MeterState") or math.abs(pct - (tool:GetAttribute("MeterValue") or -1)) >= 0.5 or t - r.lastPub > 0.5 then
		r.lastPub = t
		tool:SetAttribute("MeterValue", pct)
		tool:SetAttribute("MeterState", st)
		tool:SetAttribute("MeterBrokenLeft", r.m.brokenUntil and (r.m.brokenUntil - t) or 0)
	end
	if st == "ready" or st == "empty" then live[tool] = nil else live[tool] = true end
end

-- ===== effects of "in use" =====
local function effectsOn(tool, r, char)
	local cfg = r.cfg
	local hum = char:FindFirstChildOfClass("Humanoid")
	r.char = char
	if cfg.protect and cfg.barrier and barrierOn() then
		r.fx.barrier = true
		char:SetAttribute("SOPBarrierUp", true)
		char:SetAttribute("SOPShieldUp", true) -- (Chronos time stop pauses the drain, as before)
		if hum and char:GetAttribute("IsBot") then r.fx.botRot = hum.AutoRotate hum.AutoRotate = false end
		pcall(function() barrierFX:FireAllClients("raise", char, r.m:percent()) end)
	elseif cfg.protect then
		if not char:FindFirstChild(CombatUtil.SHIELD_NAME) then
			local ff = Instance.new("ForceField")
			ff.Name = CombatUtil.SHIELD_NAME
			ff.Visible = false
			ff:SetAttribute("MeterItem", true)
			ff.Parent = char
			r.fx.ff = ff
		else -- v278: a Fortify / bubble shield already there: hold it too, so its timer can't end your raised Shield
			-- (MeterHeld, not MeterItem: hits while that shield covers you stay free, exactly as before)
			local ff = char:FindFirstChild(CombatUtil.SHIELD_NAME)
			ff:SetAttribute("MeterHeld", true)
			r.fx.ffHeld = ff
		end
		local h = Instance.new("Highlight")
		h.Name = "SOPMeterHighlight"
		h.FillTransparency = 1
		h.OutlineColor = Color3.new(1, 1, 1)
		h.OutlineTransparency = 0.15
		h.DepthMode = Enum.HighlightDepthMode.Occluded
		h.Parent = char
		r.fx.hl = h
		char:SetAttribute("SOPShieldUp", true)
	end
	if cfg.noSprint then char:SetAttribute("SprintBlocked", true) end
	if hum and (cfg.walkMult or cfg.jumpMult) then
		CombatUtil.setMod(hum, MOD, { mult = cfg.walkMult, jumpMult = cfg.jumpMult })
		r.fx.hum = hum
	end
end

local function effectsOff(tool, r)
	local char = r.char
	-- v278: lowering removes the ForceField only if no Fortify / bubble timer is still running on it
	for _, key in ipairs({ "ff", "ffHeld" }) do
		local ff = r.fx[key]
		if ff and ff.Parent then
			ff:SetAttribute("MeterItem", nil)
			ff:SetAttribute("MeterHeld", nil)
			if not ff:GetAttribute("SOPShieldTimed") then ff:Destroy() end
		end
	end
	if r.fx.hl then r.fx.hl:Destroy() end
	if r.fx.barrier and char then
		char:SetAttribute("SOPBarrierUp", nil)
		local hum2 = char:FindFirstChildOfClass("Humanoid")
		if hum2 and r.fx.botRot ~= nil then hum2.AutoRotate = r.fx.botRot end
		pcall(function() barrierFX:FireAllClients(r.m.brokenUntil and "break" or "lower", char) end)
	end
	if r.fx.hum and r.fx.hum.Parent then CombatUtil.clearMod(r.fx.hum, MOD) end
	if char then
		char:SetAttribute("SOPShieldUp", nil)
		char:SetAttribute("SprintBlocked", nil)
	end
	r.fx = {}
	r.char = nil
end

local function stopUse(tool, r)
	r.m:stop(now())
	effectsOff(tool, r)
	publish(tool, r, true)
end

local function ownerOf(tool)
	local char = tool.Parent
	local plr = char and Players:GetPlayerFromCharacter(char)
	return plr, char
end

local function canUse(plr, char)
	if plr:GetAttribute("RoundFrozen") then return false end -- nothing before GO!
	if char and (type(char:GetAttribute("ChronosStasis")) == "number"
		or (tonumber(char:GetAttribute("SOPTimeStopUntil")) or 0) > now()) then return false end
	local hum = char and char:FindFirstChildOfClass("Humanoid")
	return hum ~= nil and hum.Health > 0
end

remote.OnServerEvent:Connect(function(plr, tool, action)
	if AntiCheat and not AntiCheat:isSane(plr) then return end
	if AntiCheat and not AntiCheat:rateLimit(plr, "MeterItem", 20, 1) then return end
	if typeof(tool) ~= "Instance" or not tool:IsA("Tool") then return end
	local owner, char = ownerOf(tool)
	if owner ~= plr then return end -- only the tool in YOUR hands
	local r = rec(tool)
	if not r then return end
	if action == "start" then
		if r.m.active or not canUse(plr, char) then return end
		local ok, why = r.m:start(now())
		if ok then effectsOn(tool, r, char) end
		if not ok then tool:SetAttribute("MeterRefused", why) end
		publish(tool, r, true)
	elseif action == "stop" then
		if r.m.active then stopUse(tool, r) end
	end
end)

-- blocked hits (called by ItemHandler's push when the target is protected; see patches/)
CombatUtil.onShieldBlock = function(model, knocker, power, heavy)
	if typeof(model) ~= "Instance" then return end
	local ff = model:FindFirstChild(CombatUtil.SHIELD_NAME)
	if not ff or not ff:GetAttribute("MeterItem") then return end -- someone else's shield (Fortify etc.): free
	for tool, r in pairs(meters) do
		if r.m.active and r.char == model then
			local t = now()
			-- one hit = one cost: the push hook and the block effect of the same hit arrive together
			if r.lastBlockT and t - r.lastBlockT < 0.25 then return end
			r.lastBlockT = t
			if heavy == nil and knocker and ItemDefs then -- (ItemsV2) a hit from a Slam Hammer (ItemDefs heavy = true) is heavy
				local kc = typeof(knocker) == "Instance" and (knocker:IsA("Player") and knocker.Character or knocker) or nil
				if kc and typeof(kc) == "Instance" then
					for _, c in ipairs(kc:GetChildren()) do
						local d = c:IsA("Tool") and ItemDefs.Items[c:GetAttribute("ItemId") or ""]
						if d and d.heavy then heavy = true break end
					end
				end
			end
			if heavy == nil then heavy = type(power) == "number" and power >= (r.cfg.heavyPower or math.huge) end
			local _, ev = r.m:hit(t, heavy)
			r.blockSeq += 1
			tool:SetAttribute("MeterBlockSeq", r.blockSeq)
			if ev then effectsOff(tool, r) end
			publish(tool, r, true)
			return
		end
	end
end

-- Nov 12: a hit the forward barrier stopped (ItemHandler's push / projectile / blast checks call this). Costs durability by the
-- hit's strength; the block is shown where the hit met the wall.
CombatUtil.onBarrierBlock = function(model, knocker, power, fromPos)
	if typeof(model) ~= "Instance" then return end
	for tool, r in pairs(meters) do
		if r.m.active and r.char == model and r.fx.barrier then
			local t = now()
			if r.lastBlockT and t - r.lastBlockT < 0.12 then return end -- one hit = one cost (several checks of the same hit)
			r.lastBlockT = t
			local _, ev = r.m:spend(t, barrierCost(power))
			r.blockSeq += 1
			tool:SetAttribute("MeterBlockSeq", r.blockSeq)
			local root = model:FindFirstChild("HumanoidRootPart")
			local at = nil
			if root and typeof(fromPos) == "Vector3" then
				local v = fromPos - root.Position
				local f = Vector3.new(v.X, 0, v.Z)
				at = root.Position + (f.Magnitude > 0.05 and f.Unit * 4.2 or root.CFrame.LookVector * 4.2) + Vector3.new(0, math.clamp(v.Y, -2, 3), 0)
			end
			pcall(function() barrierFX:FireAllClients("block", model, at, tonumber(power) or 30, r.m:percent(), ev == "broke") end)
			if ev then effectsOff(tool, r) end
			publish(tool, r, true)
			return
		end
	end
end
local function nearestRival(char, root)
	local best, bd = nil, 70
	for _, p in ipairs(Players:GetPlayers()) do
		local c = p.Character
		local rr = c and c ~= char and p:GetAttribute("InRound") and c:FindFirstChild("HumanoidRootPart")
		if rr then local d = (rr.Position - root.Position).Magnitude if d < bd then best, bd = rr, d end end
	end
	local bots = workspace:FindFirstChild("Bots")
	if bots then for _, m in ipairs(bots:GetChildren()) do
		local rr = m ~= char and m:FindFirstChild("HumanoidRootPart")
		if rr then local d = (rr.Position - root.Position).Magnitude if d < bd then best, bd = rr, d end end
	end end
	return best
end

-- tick: only meters that are changing; also drop use when the tool leaves the hand or the body dies
RunService.Heartbeat:Connect(function()
	local t = now()
	for tool in pairs(live) do
		local r = meters[tool]
		if not r or not tool.Parent then
			if r and r.m.active then effectsOff(tool, r) end
			live[tool] = nil
		else
			if r.m.active then
				local _, char = ownerOf(tool)
				local hum = char and char:FindFirstChildOfClass("Humanoid")
				if char ~= r.char or not hum or hum.Health <= 0 then
					stopUse(tool, r)
				elseif r.fx.barrier and r.char:GetAttribute("IsBot") then -- a bot aims its wall at the nearest rival (players aim with the camera)
					local root = r.char:FindFirstChild("HumanoidRootPart")
					local tr = root and nearestRival(r.char, root)
					if tr then
						local v = tr.Position - root.Position
						v = Vector3.new(v.X, 0, v.Z)
						if v.Magnitude > 0.5 then
							local want = CFrame.lookAt(root.Position, root.Position + v)
							pcall(function() root.CFrame = root.CFrame:Lerp(want, 0.25) end)
						end
					end
				end
			end
			local ev = r.m:step(t)
			if ev and r.char then effectsOff(tool, r) end
			publish(tool, r, ev ~= nil)
		end
	end
end)

-- a fresh meter shows 100 % the moment the tool exists; leaving the hand while raised lowers it
local function watchTool(tool)
	if not tool:IsA("Tool") then return end
	local r = rec(tool)
	if not r then return end
	publish(tool, r, true)
	tool.AncestryChanged:Connect(function()
		local rr = meters[tool]
		if rr and rr.m.active and rr.char and tool.Parent ~= rr.char then stopUse(tool, rr) end
	end)
end
local function hookContainer(c)
	for _, ch in ipairs(c:GetChildren()) do watchTool(ch) end
	c.ChildAdded:Connect(function(ch) task.defer(watchTool, ch) end)
end
local function hookPlayer(plr)
	local bp = plr:FindFirstChild("Backpack")
	if bp then hookContainer(bp) end
	plr.ChildAdded:Connect(function(c) if c:IsA("Backpack") then hookContainer(c) end end)
	plr.CharacterAdded:Connect(function(ch) hookContainer(ch) end)
	if plr.Character then hookContainer(plr.Character) end
end
Players.PlayerAdded:Connect(hookPlayer)
for _, p in ipairs(Players:GetPlayers()) do hookPlayer(p) end

-- API for the item worker (ItemsV2: refill on a duplicate grant, bots, fuel items' own effects)
local function botOwner(tool)
	local char = tool.Parent
	if typeof(char) ~= "Instance" or not char:IsA("Model") or not char:GetAttribute("IsBot") then return nil end
	return char
end
_G.SOPMeterItem = {
	refill = function(tool) local r = rec(tool) if r then r.m:refill(now()) publish(tool, r, true) end end,
	isActive = function(char) return typeof(char) == "Instance" and char:GetAttribute("SOPShieldUp") == true end,
	percent = function(tool) local r = meters[tool] return r and r.m:percent() or nil end,
	-- (ItemsV2) a BOT raises / lowers the meter item it holds (players use the remote). Returns ok, why.
	start = function(tool, char)
		if typeof(tool) ~= "Instance" or not tool:IsA("Tool") then return false, "tool" end
		local bot = botOwner(tool)
		if not bot or bot ~= char or bot:GetAttribute("Frozen") then return false, "owner" end
		local hum = bot:FindFirstChildOfClass("Humanoid")
		if not hum or hum.Health <= 0 then return false, "dead" end
		local r = rec(tool)
		if not r then return false, "not meter" end
		if r.m.active then return false, "active" end
		local ok, why = r.m:start(now())
		if ok then effectsOn(tool, r, bot) end
		publish(tool, r, true)
		return ok, why
	end,
	stop = function(tool) local r = meters[tool] if r and r.m.active then stopUse(tool, r) return true end return false end,
	-- (ItemsV2) Phoenix Feather: no drain while held on the ground; a flap costs a lump
	setPaused = function(tool, paused)
		local r = meters[tool]
		if r and (r.m.paused == true) ~= (paused == true) then r.m:setPaused(now(), paused) publish(tool, r, true) end
	end,
	spend = function(tool, amount)
		local r = meters[tool]
		if not r then return 0 end
		local took, ev = r.m:spend(now(), amount)
		if ev and r.char then effectsOff(tool, r) end
		publish(tool, r, true)
		return took, ev
	end,
	state = function(tool) local r = rec(tool) return r and r.m:state(now()) or nil end,
	value = function(tool) local r = rec(tool) if r then r.m:step(now()) end return r and r.m.value or nil end,
}
````

## s0205-part-1

Path: `ServerScriptService/MovementItemsServer.server.lua`

Class: Script. Source line 1; part 1 of 1. Full script SHA-256: `f1faec6c419170962cb22f65e191d0aef073c6c4d2068f87635b474c63d902bb`.

````lua
-- MovementItemsServer (overnight Nov 2 2026, job B lane itemsM): the server side of the MOVEMENT ITEMS
-- (ReplicatedStorage.ItemSystem.ExtraDefs_Movement). Same framework as LabItemsR4Server: it adds its mechanics to
-- LabItemsServer's handler table (_G.SOPLabItems.HANDLERS), so ItemHandler.perform (round / GO! / frozen / silenced /
-- sticky-hands gating + rate limit) -> v2Perform -> LabItemsServer.perform runs them like every lab item.
-- AUTHORITY: the server checks the cooldown and the uses, does every ground search (MovementCore, the same maths the
-- client's aim marker draws) and refuses a use that would put you in the water (nothing spent).
--   * teleports (Blink Crystal, Recall Bell) are done HERE (a server CFrame on the root replicates reliably);
--   * platforms (Cloud in a Bottle, Plank Bridge) are anchored server parts in Workspace.MovementItems;
--   * flights (Spring Boots, Dash Boots, Jetpack, Balloon Bundle, Frog Charm, Pillar Cannon) are computed here and sent to
--     the user's OWN client as an exact path to fly (ReplicatedStorage.MovementItemsMove): a client owns its body, and
--     server-side velocity on it does nothing reliable (Oct 29 real-client lesson). A knock hit ends any flight.
-- Pure movement: nothing here pushes anyone, except Stomp Boots' landing shockwave (day pass, through Lab.hit, never its owner).
-- Bots never use these (their defs say bot.use = "leap"; isBot is refused).
local task = (function() local ok, W = pcall(function() return require(game:GetService("ServerScriptService"):WaitForChild("SOPWorldClock", 10)) end) return ok and type(W) == "table" and W.task or task end)() -- Chronos's freeze holds this script's timers (SOPWorldClock)
local Players = game:GetService("Players")
local RS = game:GetService("ReplicatedStorage")
local Workspace = game:GetService("Workspace")
local RunService = game:GetService("RunService")
local Debris = game:GetService("Debris")

local IS = RS:WaitForChild("ItemSystem")
local Core = require(IS:WaitForChild("MovementCore"))

local Lab = _G.SOPLabItems
for _ = 1, 600 do
	if Lab then break end
	task.wait(0.1)
	Lab = _G.SOPLabItems
end
if not Lab then warn("[MovementItems] LabItemsServer is not running; the movement items stay inert") return nil end

local moveEv = RS:FindFirstChild("MovementItemsMove")
if not moveEv then
	moveEv = Instance.new("RemoteEvent")
	moveEv.Name = "MovementItemsMove"
	moveEv.Parent = RS
end
local function folder()
	local f = Workspace:FindFirstChild("MovementItems")
	if not f then
		f = Instance.new("Folder")
		f.Name = "MovementItems"
		f.Parent = Workspace
	end
	return f
end

local MV = { version = 1, stats = { uses = 0, refused = 0, blinks = 0, clouds = 0, bridges = 0, flights = 0, marks = 0, recalls = 0 } }
local function now() return os.clock() end
local function fxAll(...) Lab.fx:FireAllClients(...) end
local onCd, setCd, consume, lookDir = Lab.onCd, Lab.setCd, Lab.consume, Lab.lookDir
local flat, finite = Core.flat, Core.finite

local function cast(origin, dir, extra)
	local r = Workspace:Raycast(origin, dir, Core.params(Workspace, Players, extra))
	return r
end
MV.cast = cast
local function castFn(extra) return function(o, d) return cast(o, d, extra) end end

-- the aim the client sent: the camera ray through the crosshair. Clamped: the origin must be near you (camera zoom is
-- at most 128 studs), the direction finite; anything else falls back to your head + your facing.
local function aimOf(char, root, a)
	local head = char:FindFirstChild("Head")
	local hp = head and head.Position or (root.Position + Vector3.new(0, 1.5, 0))
	local dir = (finite(a.dir) and a.dir.Magnitude > 0.5) and a.dir.Unit or nil
	local origin = finite(a.origin) and a.origin or nil
	if origin and (origin - hp).Magnitude > 140 then origin = nil end
	if not dir then dir = lookDir(root, nil) end
	-- where the client says it stands (its own body is ahead of the server's copy by its ping): used for the aim maths when
	-- it is within 14 studs of where the server sees you, so the server's answer = the marker the player saw
	local base = root.Position
	if finite(a.pos) and (a.pos - root.Position).Magnitude <= 14 then base = a.pos end
	return origin or hp, dir, base
end
MV.aimOf = aimOf

-- Nov 8 (Tab, late-round items; owner: "do all of them"): Cloud in a Bottle and Pillar Pop last 1.5x as long while the water is
-- high (Workspace SOPWaterPct >= 60; numbers in ReplicatedStorage.ItemSystem.ItemCounters.Late). Lifetime only: no push, no HP.
local LateCfg = nil
pcall(function() LateCfg = require(game:GetService("ReplicatedStorage"):WaitForChild("ItemSystem"):WaitForChild("ItemCounters", 10)) end)
local function lateMult(id)
	local ok, m = pcall(function() return LateCfg and LateCfg.lateMult(id) or 1 end)
	return (ok and type(m) == "number" and m >= 1 and m <= 2) and m or 1
end
MV.lateMult = lateMult
MV.stats.late = 0
local function refuse(player, id, text)
	MV.stats.refused += 1
	if player then moveEv:FireClient(player, { k = "refused", id = id, text = text }) end
	return false
end
MV.refuse = refuse

local function canFly(char, player, id)
	if char:GetAttribute("LabBubbled") then return refuse(player, id, "Bubbled!") end
	if char:GetAttribute("LabLeaping") then return refuse(player, id, "Not now!") end
	if (char:GetAttribute("SOPChainUntil") or 0) > now() then return refuse(player, id, "Too heavy to fly!") end -- Kettlebell
	if char:GetAttribute("CTornadoCaught") then return refuse(player, id, "Not now!") end -- caught in a Tornado Jar
	local hum = char:FindFirstChildOfClass("Humanoid")
	local okW, wsp = pcall(function() return hum and hum.WalkSpeed end)
	if okW and type(wsp) == "number" and wsp <= 0.01 then return refuse(player, id, "You're stuck!") end -- frozen / trapped (Bear Trap, Freeze Ray...)
	return true
end
local function isUse(a) return a.phase == "release" or a.phase == "swing" end
local function opt123On()
 local v = RS:FindFirstChild("Options123Nov12") return v and v:IsA("BoolValue") and v.Value == true
end
local function preamble(def, a, char, player, isBot)
 if isBot and not (def.id == "Trampoline" and opt123On()) then return false, false end
	if not isUse(a) then return false, (a.phase == "start" or a.phase == "cancel") end
	if onCd(char, def.id) then return false, false end
	return true
end
local function used(char, def, player, tool, delay)
	setCd(char, def.id, def.lab.cooldown or def.cooldown or 0.5, player)
	consume(tool, def, delay or 0.4)
	Lab.stats.swings += 1
	MV.stats.uses += 1
end
MV.used = used

-- stand a root on a ground spot (the R6/R15 root sits 3 studs over the feet), facing `face`
local function rideH(char, root)
	-- how high this fighter's root rides over the ground (R6 3; R15 HipHeight + half the root; custom avatars differ)
	local hum = char:FindFirstChildOfClass("Humanoid")
	local ok, h = pcall(function()
		if hum.RigType == Enum.HumanoidRigType.R6 then return 3 end
		return hum.HipHeight + root.Size.Y / 2
	end)
	if ok and type(h) == "number" and h > 0.8 and h < 20 then return h end
	return 3
end
MV.rideH = rideH
local function teleport(char, root, spot, face)
	local dest = spot + Vector3.new(0, rideH(char, root) + 0.05, 0)
	face = Core.unitFlat(face or root.CFrame.LookVector)
	for _, nm in ipairs({ "SOPItemKnock", "LabLeapBV" }) do local o = root:FindFirstChild(nm) if o then o:Destroy() end end
	root.CFrame = CFrame.lookAt(dest, dest + face)
	pcall(function() root.AssemblyLinearVelocity = Vector3.zero end)
	return dest
end
MV.teleport = teleport

-- ============================================================================================================
-- BLINK CRYSTAL
-- ============================================================================================================
local function blink(char, root, def, a, knocker, ownerId, player, tool, isBot)
	local go, ret = preamble(def, a, char, player, isBot)
	if not go then return ret end
	if char:GetAttribute("LabBubbled") then return refuse(player, def.id, "Bubbled!") end
	local origin, dir, base = aimOf(char, root, a)
	local spot = Core.blinkSpot(castFn(), base, origin, dir, def.lab)
	if not spot then return refuse(player, def.id, "No ground there!") end
	used(char, def, player, tool, 0.4)
	local from = root.Position
	local dest = teleport(char, root, spot, spot - from)
	MV.stats.blinks += 1
	if player then moveEv:FireClient(player, { k = "tp", id = def.id, to = dest, face = flat(spot - from) }) end
	fxAll("mvBlink", def.id, char, from, dest)
	return true
end

-- ============================================================================================================
-- CLOUD IN A BOTTLE (anchored platform)
-- ============================================================================================================
local clouds = setmetatable({}, { __mode = "k" }) -- [char] = { part, part }
MV.clouds = clouds
local function someoneIn(char, center, halfW, below, above)
	local list = {}
	for _, pl in ipairs(Players:GetPlayers()) do if pl.Character and pl.Character ~= char then table.insert(list, pl.Character) end end
	local bots = Workspace:FindFirstChild("Bots")
	if bots then for _, m in ipairs(bots:GetChildren()) do if m ~= char then table.insert(list, m) end end end
	for _, m in ipairs(list) do
		local r = m:FindFirstChild("HumanoidRootPart")
		if r and flat(r.Position - center).Magnitude < halfW and r.Position.Y - center.Y > -below and r.Position.Y - center.Y < above then return true end
	end
	return false
end
MV.someoneIn = someoneIn
local function cloud(char, root, def, a, knocker, ownerId, player, tool, isBot)
	local go, ret = preamble(def, a, char, player, isBot)
	if not go then return ret end
	local T = def.lab
	local origin, dir, base = aimOf(char, root, a)
	local top, under = Core.cloudSpot(castFn(), base, origin, dir, T)
	if not top then return refuse(player, def.id, "Can't put a cloud there!") end
	if someoneIn(char, top, T.size / 2 + 1.5, 3.2, 4.5) then return refuse(player, def.id, "Someone's in the way!") end
	used(char, def, player, tool, 0.4)
	local p = Instance.new("Part")
	p.Name = "MvCloud"
	p.Shape = Enum.PartType.Cylinder
	p.Size = Vector3.new(T.thick, T.size, T.size)
	p.CFrame = CFrame.new(top - Vector3.new(0, T.thick / 2, 0)) * CFrame.Angles(0, 0, math.rad(90))
	p.Anchored = true
	p.CanCollide = true
	p.CanTouch = false
	p.Material = Enum.Material.SmoothPlastic
	p.Color = Color3.fromRGB(250, 252, 255)
	p.Transparency = 0.05
	p.TopSurface = Enum.SurfaceType.Smooth
	p.BottomSurface = Enum.SurfaceType.Smooth
	p:SetAttribute("MvOwner", ownerId)
	p:SetAttribute("MvLife", T.life)
	p.Parent = folder()
	local list = clouds[char] or {}
	clouds[char] = list
	table.insert(list, p)
	while #list > (T.maxPerOwner or 2) do
		local old = table.remove(list, 1)
		if old and old.Parent then fxAll("mvCloudEnd", def.id, old) old:Destroy() end
	end
	-- v732 (design CSV CloudBottle: "distinct short rescue lifetime versus placed lifetime"): a cloud popped right under
	-- your feet is a quick save, not a platform: it fades sooner than an aimed, placed one.
	local life = under and (T.lifeRescue or math.min(T.life, 3.5)) or T.life
	local lm = lateMult(def.id) -- Nov 8: lasts longer while the water is high
	if lm > 1 then life = life * lm MV.stats.late += 1 p:SetAttribute("SOPLateBoost", lm) end
	p:SetAttribute("MvLife", life)
	MV.stats.clouds += 1
	fxAll("mvCloud", def.id, char, p, top, T.size, life, math.min(T.warn, life - 0.5), under)
	task.delay(life, function()
		if p.Parent then fxAll("mvCloudEnd", def.id, p) p:Destroy() end
	end)
	Debris:AddItem(p, life + 2)
	return true
end

-- ============================================================================================================
-- PLANK BRIDGE (anchored deck across the gap)
-- ============================================================================================================
local bridges = setmetatable({}, { __mode = "k" }) -- [char] = model
MV.bridges = bridges
local WOOD = Color3.fromRGB(176, 120, 70)
local WOOD_D = Color3.fromRGB(122, 80, 45)
local ROPE = Color3.fromRGB(214, 190, 140)
local function bpart(model, size, cf, color, collide, material)
	local p = Instance.new("Part")
	p.Size = size
	p.CFrame = cf
	p.Anchored = true
	p.CanCollide = collide
	p.CanTouch = false
	p.CanQuery = collide
	p.Color = color
	p.Material = material or Enum.Material.Wood
	p.TopSurface = Enum.SurfaceType.Smooth
	p.BottomSurface = Enum.SurfaceType.Smooth
	p.Parent = model
	return p
end
function MV.buildBridge(span, T, ownerId)
	local from, to = span.from, span.to
	local L = (to - from).Magnitude
	local mid = (from + to) / 2
	local frame = CFrame.lookAt(mid, to)
	local m = Instance.new("Model")
	m.Name = "MvBridge"
	m:SetAttribute("MvOwner", ownerId)
	local deck = bpart(m, Vector3.new(T.width, T.thick, L), frame * CFrame.new(0, -T.thick / 2, 0), WOOD, true, Enum.Material.WoodPlanks)
	deck.Name = "Deck"
	m.PrimaryPart = deck
	-- cross slats on top (look only), every 2 studs
	local n = math.floor(L / 2)
	for i = 0, n - 1 do
		local z = -L / 2 + 1 + i * 2
		bpart(m, Vector3.new(T.width + 0.4, 0.14, 0.9), frame * CFrame.new(0, 0.06, z), (i % 2 == 0) and WOOD or WOOD_D, false)
	end
	-- side ropes + end posts (look only: they never block you)
	for _, sx in ipairs({ -1, 1 }) do
		local x = sx * (T.width / 2 + 0.1)
		bpart(m, Vector3.new(0.18, 0.18, L), frame * CFrame.new(x, 1.6, 0), ROPE, false, Enum.Material.Fabric)
		for _, sz in ipairs({ -1, 1 }) do
			bpart(m, Vector3.new(0.45, 2.1, 0.45), frame * CFrame.new(x, 0.9, sz * (L / 2 - 0.3)), WOOD_D, false)
		end
	end
	return m, deck
end
-- OFFLINE ROUTE REWORK: one shared 10Hz updater, capped one bridge/warp pair per owner.
local routeBridges={}
local function endBridge(owner,entry)
	if routeBridges[owner]~=entry then return end
	routeBridges[owner]=nil
	if entry.model.Parent then fxAll(entry.endKind or "mvBridgeEnd", entry.id or "PlankBridge", entry.model) entry.model:Destroy() end
end
local function bridgeRecord(model,a,b,span,T)
	local cf,len=Core.routeFrame(span.from,span.to,T.maxDist+8,math.max(T.upTol,T.downTol))
	if not cf then return nil end
	local e={model=model,a=a,b=b,T=T,initialLen=len,parts={}}
	for _,p in ipairs(model:GetChildren()) do if p:IsA("BasePart") then
		local rel=cf:ToObjectSpace(p.CFrame)
		table.insert(e.parts,{part=p,rel=rel,size=p.Size,stretch=(p.Name=="Deck" or (p.Size.Z>len*.8 and p.Size.X<.3))})
	end end
	return e
end
local routeRound=0
local function updateBridge(e)
	local a,b=Core.resolveSupport(e.a,Workspace),Core.resolveSupport(e.b,Workspace)
	if not a or not b then return false end
	e.lastA, e.lastB = a, b
	local cf,len=Core.routeFrame(a,b,e.T.maxDist+8,math.max(e.T.upTol,e.T.downTol))
	if not cf then return false end
	local ratio=len/e.initialLen
	for _,d in ipairs(e.parts) do if d.part.Parent then
		local pos=d.rel.Position
		d.part.CFrame=cf*CFrame.new(pos.X,pos.Y,pos.Z*ratio)*(d.rel-d.rel.Position)
		if d.stretch then d.part.Size=Vector3.new(d.size.X,d.size.Y,d.size.Z*ratio) end
	end end
	return true
end
MV.routeBridges=routeBridges

-- v732 (design CSV: Zipline "route follows moving endpoints", Rope Ladder "anchor to moving pillar side", Sky Stairs
-- "attach staircase base to supporting pillar", Updraft Vent "support-follow when placed on pillar"): a placed structure
-- rides the support it stands on. Rigid reframe off ONE anchor support at 10 Hz; a support that is destroyed, crumbling
-- or collapsed (the locked PillarCollapse system's attributes, read only here) ends the structure with its normal End FX.
-- Zip: anchored on the START support; the far support is only VALIDATED (if it goes, the zip ends). Placements with no
-- support under them (a vent floating over the gap) stay exactly as they were: static. No placement or cost rules change.
MV.routeFollow = {}
local function followUnsafe(inst)
	local m = inst
	while m and m ~= Workspace do
		if m:GetAttribute("SOPCollapsing") or m:GetAttribute("SOPCollapsed") then return true end
		m = m.Parent
	end
	return false
end
local function followStart(model, anchorBinding, refCF, endId, endKind, watchBinding, attrPoints)
	-- attrPoints: { { attr = "VentPos", at = Vector3 } ... } - world points re-expressed each tick so client-side
	-- attribute readers (the vent column, the zip grab check) follow the structure too.
	local attrs = nil
	if attrPoints then
		attrs = {}
		for _, ap in ipairs(attrPoints) do table.insert(attrs, { attr = ap.attr, rel = refCF:PointToObjectSpace(ap.at) }) end
	end
	local e = { model = model, part = anchorBinding.part, refOff = anchorBinding.part.CFrame:ToObjectSpace(refCF),
		watch = watchBinding and watchBinding.part or nil, id = endId, kind = endKind, parts = {}, attrs = attrs }
	for _, q in ipairs(model:GetChildren()) do
		if q:IsA("BasePart") then table.insert(e.parts, { part = q, rel = refCF:ToObjectSpace(q.CFrame) }) end
	end
	MV.routeFollow[model] = e
end
MV.followStart = followStart
local function updateFollow(e)
	local sp = e.part
	if not sp or not sp.Parent or followUnsafe(sp) then return false end
	if e.watch and (not e.watch.Parent or followUnsafe(e.watch)) then return false end
	local refCF = sp.CFrame * e.refOff
	for _, d in ipairs(e.parts) do
		if d.part.Parent then d.part.CFrame = refCF * d.rel end
	end
	if e.attrs then
		for _, ap in ipairs(e.attrs) do e.model:SetAttribute(ap.attr, refCF:PointToWorldSpace(ap.rel)) end
	end
	return true
end
local function stepFollow()
	for model, e in pairs(MV.routeFollow) do
		if not model.Parent then
			MV.routeFollow[model] = nil -- expired/cleaned up normally: its own End FX already fired
		elseif not updateFollow(e) then
			MV.routeFollow[model] = nil
			if model.Parent then fxAll(e.kind, e.id, model) model:Destroy() end
		end
	end
end
MV.stepFollow = stepFollow

local function bridge(char, root, def, a, knocker, ownerId, player, tool, isBot)
	local go, ret = preamble(def, a, char, player, isBot)
	if not go then return ret end
	local T = def.lab
	local origin, dir, base = aimOf(char, root, a)
	local look = Core.unitFlat(dir, lookDir(root, nil))
	local span, why = Core.bridgeSpan(castFn(), base, look, T)
	if not span then return refuse(player, def.id, why == "blocked" and "Something's in the way!" or "Face a gap to lay a bridge!") end
	-- Nov 5 merge: a bridge that reaches a pillar binds both ends and follows them; no pillar in reach keeps the old free plank (a ledge
	-- you can stand on / dodge to), static, so the item never turns into a dead click.
	local supportA,supportB
	if span.reached then
		supportA=Core.bindSupport(castFn(),span.from)
		supportB=Core.bindSupport(castFn(),span.to)
		if not supportA or not supportB or not Core.routeFrame(span.from,span.to,T.maxDist+8,math.max(T.upTol,T.downTol)) then supportA,supportB=nil,nil
		else
			-- Binding uses the checked local deck endpoints, retaining overlap onto each support.
			supportA.localPos=supportA.part.CFrame:PointToObjectSpace(span.from)
			supportB.localPos=supportB.part.CFrame:PointToObjectSpace(span.to)
		end
	end
	used(char, def, player, tool, 0.5)
	local previous=routeBridges[char] if previous then endBridge(char,previous) end
	local old = bridges[char]
	if old and old.Parent then fxAll("mvBridgeEnd", def.id, old) old:Destroy() end
	local m = MV.buildBridge(span, T, ownerId)
	m.Parent = folder()
	bridges[char] = m
	routeBridges[char]=(supportA and supportB) and bridgeRecord(m,supportA,supportB,span,T) or nil
	MV.stats.bridges += 1
	fxAll("mvBridge", def.id, char, m, span.from, span.to, T.life, T.warn, span.reached)
	task.delay(T.life, function()
		if m.Parent then fxAll("mvBridgeEnd", def.id, m) m:Destroy() end
	end)
	Debris:AddItem(m, T.life + 2)
	return true
end

-- ============================================================================================================
-- FLIGHTS: the server computes the path, the user's client flies it (a hit ends it)
-- ============================================================================================================
local function fly(char, root, def, player, tool, plan, kind, delay)
	used(char, def, player, tool, delay or 0.6)
	plan.id = def.id
	plan.k = kind
	plan.t = now()
	moveEv:FireClient(player, plan)
	MV.stats.flights += 1
	fxAll("mvUse", def.id, char, kind, plan.dur or plan.time or plan.window or 1, plan.dir)
	return true
end
MV.fly = fly
local function spring(char, root, def, a, knocker, ownerId, player, tool, isBot)
	local go, ret = preamble(def, a, char, player, isBot)
	if not go then return ret end
	if not canFly(char, player, def.id) then return false end
	local T = def.lab
	local _, dir = aimOf(char, root, a)
	local look = Core.unitFlat(dir, lookDir(root, nil))
	return fly(char, root, def, player, tool, { up = T.up, fwd = look * T.fwd, grav = T.grav, maxTime = T.maxTime, dir = look }, "spring")
end
local function dash(char, root, def, a, knocker, ownerId, player, tool, isBot)
	local go, ret = preamble(def, a, char, player, isBot)
	if not go then return ret end
	if not canFly(char, player, def.id) then return false end
	local T = def.lab
	local _, dir = aimOf(char, root, a)
	local d = Core.dashDir(dir, T.maxY) or lookDir(root, nil)
	return fly(char, root, def, player, tool, { dir = d, speed = T.speed, time = T.time, hang = T.hang, keep = T.keep }, "dash")
end
local function jet(char, root, def, a, knocker, ownerId, player, tool, isBot)
	local go, ret = preamble(def, a, char, player, isBot)
	if not go then return ret end
	if not canFly(char, player, def.id) then return false end
	local T = def.lab
	local _, dir = aimOf(char, root, a)
	local d = Core.jetDir(dir, T.minY, T.maxY)
	return fly(char, root, def, player, tool, { dir = d, speed = T.speed, time = T.time, lift = T.lift, ramp = T.ramp, keep = T.keep }, "jet")
end
local function float(char, root, def, a, knocker, ownerId, player, tool, isBot)
	local go, ret = preamble(def, a, char, player, isBot)
	if not go then return ret end
	if not canFly(char, player, def.id) then return false end
	local T = def.lab
	return fly(char, root, def, player, tool, { rise = T.rise, riseTime = T.riseTime, fall = T.fall, time = T.time }, "float")
end
local function airjump(char, root, def, a, knocker, ownerId, player, tool, isBot)
	local go, ret = preamble(def, a, char, player, isBot)
	if not go then return ret end
	local T = def.lab
	return fly(char, root, def, player, tool, { window = T.window, jumps = T.jumps, power = T.power, gap = T.gap }, "airjump")
end
local function cannon(char, root, def, a, knocker, ownerId, player, tool, isBot)
	local go, ret = preamble(def, a, char, player, isBot)
	if not go then return ret end
	if not canFly(char, player, def.id) then return false end
	local T = def.lab
	local origin, dir, base = aimOf(char, root, a)
	local spot, dist = Core.cannonSpot(castFn(), base, origin, dir, T)
	if not spot then return refuse(player, def.id, "No pillar there!") end
	local to = spot + Vector3.new(0, 3.05, 0)
	local dur = Core.arcTime(T, dist)
	local h = Core.arcApex(T, dist)
	return fly(char, root, def, player, tool, { from = base, to = to, dur = dur, h = h, dir = Core.unitFlat(to - root.Position) }, "arc", dur + 0.3)
end

-- ============================================================================================================
-- RECALL BELL (mark -> warp back)
-- ============================================================================================================
local marks = setmetatable({}, { __mode = "k" }) -- [char] = { pos, untilT, warping }
MV.marks = marks
local function recall(char, root, def, a, knocker, ownerId, player, tool, isBot)
	local go, ret = preamble(def, a, char, player, isBot)
	if not go then return ret end
	local T = def.lab
	local m = marks[char]
	if m and now() > m.untilT then marks[char] = nil m = nil end
	if not m then
		-- RING 1: mark the ground you stand on (no use spent)
		local g = Core.groundAt(castFn(), root.Position, root.Position.Y, T.markTol)
		if not g then return refuse(player, def.id, "Stand on a pillar to ring it!") end
		local binding=Core.bindSupport(castFn(),g)
		if not binding then return refuse(player,def.id,"Stand on solid ground!") end
		setCd(char, def.id, T.cooldown, player)
		marks[char] = { pos = g, support=binding, untilT = now() + T.window, routeGen=routeRound }
		MV.stats.marks += 1
		fxAll("mvMark", def.id, char, g, T.window, ownerId, binding.part, binding.localPos)
		local mine = marks[char]
		task.delay(T.window, function()
			if marks[char] == mine and not mine.warping then marks[char] = nil fxAll("mvMarkEnd", def.id, char) end
		end)
		return true
	end
	if m.warping then return false end
	-- RING 2: warp back, if the spot still has ground under it (pillars collapse)
	local g = Core.resolveSupport(m.support,Workspace)
	if not g then
		marks[char] = nil
		fxAll("mvMarkEnd", def.id, char)
		return refuse(player, def.id, "Your spot is gone!")
	end
	m.warping = true
	setCd(char, def.id, T.windup + T.cooldown, player)
	fxAll("mvChime", def.id, char, T.windup)
	local knocked = false
	local conn = root.ChildAdded:Connect(function(c) if c.Name == "SOPItemKnock" then knocked = true end end)
	task.delay(T.windup, function()
		conn:Disconnect()
		if marks[char] ~= m then return end
		marks[char] = nil
		local hum = char:FindFirstChildOfClass("Humanoid")
		if not char.Parent or not root.Parent or not hum or hum.Health <= 0 then return end
		if knocked then
			fxAll("mvMarkEnd", def.id, char)
			refuse(player, def.id, "Interrupted!")
			return
		end
		local g2 = m.routeGen==routeRound and Core.resolveSupport(m.support,Workspace) or nil
		if not g2 then fxAll("mvMarkEnd", def.id, char) refuse(player, def.id, "Your spot is gone!") return end
		local from = root.Position
		consume(tool, def, 0.4)
		Lab.stats.swings += 1
		MV.stats.uses += 1
		MV.stats.recalls += 1
		local dest = teleport(char, root, g2, root.CFrame.LookVector)
		if player then moveEv:FireClient(player, { k = "tp", id = def.id, to = dest, face = flat(root.CFrame.LookVector) }) end
		fxAll("mvRecall", def.id, char, from, dest)
	end)
	return true
end

-- ============================================================================================================
-- ROUND 2 (lane itemsM2): Pogo Stick, Sky Stairs, Climbing Claws, Moon Milk
-- ============================================================================================================
local function pogo(char, root, def, a, knocker, ownerId, player, tool, isBot)
	local go, ret = preamble(def, a, char, player, isBot)
	if not go then return ret end
	if not canFly(char, player, def.id) then return false end
	local T = def.lab
	return fly(char, root, def, player, tool, { time = T.time, base = T.base, step = T.step, max = T.max, fwd = T.fwd }, "pogo")
end
local function claws(char, root, def, a, knocker, ownerId, player, tool, isBot)
	local go, ret = preamble(def, a, char, player, isBot)
	if not go then return ret end
	if char:GetAttribute("LabBubbled") then return refuse(player, def.id, "Bubbled!") end
	local T = def.lab
	return fly(char, root, def, player, tool, { window = T.window, climb = T.climb, stamina = T.stamina, clings = T.clings,
		reach = T.reach, slide = T.slide, vaultUp = T.vaultUp, vaultIn = T.vaultIn, vaultTime = T.vaultTime, kick = T.kick, kickUp = T.kickUp }, "claws")
end
local function moon(char, root, def, a, knocker, ownerId, player, tool, isBot)
	local go, ret = preamble(def, a, char, player, isBot)
	if not go then return ret end
	if char:GetAttribute("LabBubbled") then return refuse(player, def.id, "Bubbled!") end
	local T = def.lab
	return fly(char, root, def, player, tool, { time = T.time, lift = T.lift, maxFall = T.maxFall }, "moon")
end

-- SKY STAIRS (anchored staircase: look-only steps over one invisible walkable ramp + a landing)
local stairs = setmetatable({}, { __mode = "k" }) -- [char] = model
MV.stairs = stairs
local GLASS = Color3.fromRGB(205, 236, 255)
function MV.buildStairs(plan, T, ownerId, color)
	local m = Instance.new("Model")
	m.Name = "MvStairs"
	m:SetAttribute("MvOwner", ownerId)
	local parts = Core.stairsParts(plan, T)
	local i = 0
	for _, s in ipairs(parts) do
		local p = Instance.new("Part")
		if s.name == "Step" then i += 1 p.Name = "Step" .. i else p.Name = s.name end
		p.Size = s.size
		p.CFrame = s.cf
		p.Anchored = true
		p.CanCollide = s.collide
		p.CanQuery = s.collide
		p.CanTouch = false
		p.CastShadow = false
		p.TopSurface = Enum.SurfaceType.Smooth
		p.BottomSurface = Enum.SurfaceType.Smooth
		if s.ramp then
			p.Transparency = 1
			p.Material = Enum.Material.SmoothPlastic
		elseif s.glow then
			p.Material = Enum.Material.Neon
			p.Color = color
		else
			p.Material = Enum.Material.Glass
			p.Color = GLASS
			p.Transparency = 0.25
		end
		p.Parent = m
	end
	return m
end
local function skyStairs(char, root, def, a, knocker, ownerId, player, tool, isBot)
	local go, ret = preamble(def, a, char, player, isBot)
	if not go then return ret end
	local T = def.lab
	local origin, dir, base = aimOf(char, root, a)
	local look = Core.unitFlat(dir, lookDir(root, nil))
	local plan, why = Core.stairsPlan(castFn(), base, look, T)
	if not plan then return refuse(player, def.id, why == "air" and "Stand on something first!" or "Something's in the way!") end
	used(char, def, player, tool, 0.5)
	local old = stairs[char]
	if old and old.Parent then fxAll("mvStairsEnd", def.id, old) old:Destroy() end
	local m = MV.buildStairs(plan, T, ownerId, def.color or Color3.fromRGB(110, 200, 255))
	m.Parent = folder()
	stairs[char] = m
	-- v732: the staircase stands on its pillar; it follows the pillar and goes when the pillar goes
	do
		local b = Core.bindSupport(castFn(), base)
		local refp = m:FindFirstChild("Step1") or m.PrimaryPart
		if b and refp then followStart(m, b, refp.CFrame, def.id, "mvStairsEnd") end
	end
	MV.stats.stairs = (MV.stats.stairs or 0) + 1
	fxAll("mvStairs", def.id, char, m, plan.n, T.life, T.warn)
	task.delay(T.life, function()
		if m.Parent then fxAll("mvStairsEnd", def.id, m) m:Destroy() end
	end)
	Debris:AddItem(m, T.life + 2)
	return true
end

-- ============================================================================================================
-- ROUND 2b (lane itemsM2): Zipline Gun, Warp Pads
-- ============================================================================================================
local zips = setmetatable({}, { __mode = "k" }) -- [char] = model
MV.zips = zips
local ROPE_C = Color3.fromRGB(70, 60, 50)
local POST_C = Color3.fromRGB(120, 125, 140)
function MV.buildZip(plan, T, ownerId, color)
	local m = Instance.new("Model")
	m.Name = "MvZip"
	m:SetAttribute("MvOwner", ownerId)
	m:SetAttribute("ZipA", plan.a)
	m:SetAttribute("ZipB", plan.b)
	m:SetAttribute("ZipSpeed", T.speed)
	m:SetAttribute("ZipHang", T.hang)
	m:SetAttribute("ZipGrab", T.grabR)
	local function part(name, size, cf, col, mat, collide)
		local p = Instance.new("Part")
		p.Name = name p.Size = size p.CFrame = cf p.Color = col p.Material = mat or Enum.Material.SmoothPlastic
		p.Anchored = true p.CanCollide = collide or false p.CanQuery = collide or false p.CanTouch = false p.CastShadow = false
		p.TopSurface = Enum.SurfaceType.Smooth p.BottomSurface = Enum.SurfaceType.Smooth
		p.Parent = m
		return p
	end
	-- posts (look only: they never block a walk), the rope, a bright tag at each end
	local function post(ground, top)
		local h = top.Y - ground.Y + 0.6
		part("Post", Vector3.new(h, 0.6, 0.6), CFrame.new(ground + Vector3.new(0, h / 2, 0)) * CFrame.Angles(0, 0, math.rad(90)), POST_C, Enum.Material.Metal)
		part("Cap", Vector3.new(0.9, 0.9, 0.9), CFrame.new(top), color, Enum.Material.Neon).Shape = Enum.PartType.Ball
	end
	post(plan.groundA, plan.a)
	post(plan.groundB, plan.b)
	local L = (plan.b - plan.a).Magnitude
	local rope = part("Rope", Vector3.new(0.22, 0.22, L), CFrame.lookAt((plan.a + plan.b) / 2, plan.b), ROPE_C, Enum.Material.Fabric)
	m.PrimaryPart = rope
	return m
end
local function zipline(char, root, def, a, knocker, ownerId, player, tool, isBot)
	local go, ret = preamble(def, a, char, player, isBot)
	if not go then return ret end
	if not canFly(char, player, def.id) then return false end
	local T = def.lab
	local origin, dir, base = aimOf(char, root, a)
	local plan, why = Core.zipPlan(castFn(), base, origin, dir, T)
	if not plan then
		local msg = ({ air = "Stand on a pillar first!", uphill = "Ziplines only go across or down!", blocked = "Something's in the way!" })[why] or "No pillar there!"
		return refuse(player, def.id, msg)
	end
	local old = zips[char]
	if old and old.Parent then fxAll("mvZipEnd", def.id, old) old:Destroy() end
	routeBridges[{ char, "zip" }] = nil -- a replaced zip's route record goes with it (the new one is bound below)
	local m = MV.buildZip(plan, T, ownerId, def.color or Color3.fromRGB(255, 215, 70))
	m:SetAttribute("ZipUntil", Workspace:GetServerTimeNow() + T.life)
	m.Parent = folder()
	zips[char] = m
	-- v732: BOTH endpoints ride their own pillars (they can move independently): the zip reframes and stretches between
	-- the resolved endpoints every route tick, updates ZipA/ZipB for the client grab, and ends with mvZipEnd if either
	-- support sinks or crumbles. A zip that cannot bind both ends keeps the old static behavior.
	do
		local bA = plan.groundA and Core.bindSupport(castFn(), plan.groundA)
		local bB = plan.groundB and Core.bindSupport(castFn(), plan.groundB)
		if bA and bB then
			bA.localPos = bA.part.CFrame:PointToObjectSpace(plan.a)
			bB.localPos = bB.part.CFrame:PointToObjectSpace(plan.b)
			local rec = bridgeRecord(m, bA, bB, { from = plan.a, to = plan.b }, { maxDist = T.maxDist, upTol = T.upTol, downTol = T.downTol })
			if rec then
				rec.id, rec.endKind = def.id, "mvZipEnd"
				routeBridges[{ char, "zip" }] = rec -- table key: never collides with the owner's one real bridge
			end
		end
	end
	MV.stats.zips = (MV.stats.zips or 0) + 1
	fxAll("mvZip", def.id, char, m, plan.a, plan.b, T.life, T.warn)
	task.delay(T.life, function()
		if m.Parent then fxAll("mvZipEnd", def.id, m) m:Destroy() end
	end)
	Debris:AddItem(m, T.life + 2)
	local dur = plan.len / T.speed
	return fly(char, root, def, player, tool, { from = base, via = plan.aR, to = plan.bR, speed = T.speed, dur = dur, dir = (plan.bR - plan.aR).Unit, zip = m }, "zip", dur + 0.3)
end

-- WARP PADS: a linked pair; anyone who steps onto one comes out of the other (the server moves them, then tells their client)
local pads = setmetatable({}, { __mode = "k" }) -- [char] = { model, A, B, untilT, inside = { [char] = pad } }
MV.pads = pads
local PAD_C = Color3.fromRGB(80, 230, 200)
function MV.buildPads(gA, gB, T, ownerId, color)
	local m = Instance.new("Model")
	m.Name = "MvWarpPads"
	m:SetAttribute("MvOwner", ownerId)
	local list = {}
	for i, g in ipairs({ gA, gB }) do
		local p = Instance.new("Part")
		p.Name = i == 1 and "PadA" or "PadB"
		p.Shape = Enum.PartType.Cylinder
		p.Size = Vector3.new(0.35, T.radius * 2, T.radius * 2)
		p.CFrame = CFrame.new(g + Vector3.new(0, 0.18, 0)) * CFrame.Angles(0, 0, math.rad(90))
		p.Color = color
		p.Material = Enum.Material.Neon
		p.Transparency = 0.15
		p.Anchored = true p.CanCollide = false p.CanQuery = false p.CanTouch = false p.CastShadow = false
		p.Parent = m
		local rim = p:Clone()
		rim.Name = p.Name .. "Rim"
		rim.Size = Vector3.new(0.3, T.radius * 2 + 0.7, T.radius * 2 + 0.7)
		rim.CFrame = p.CFrame * CFrame.new(-0.04, 0, 0)
		rim.Color = Color3.fromRGB(40, 50, 70)
		rim.Material = Enum.Material.Metal
		rim.Transparency = 0
		rim.Parent = m
		list[i] = p
	end
	return m, list[1], list[2]
end
local function fighters()
	local list = {}
	for _, pl in ipairs(Players:GetPlayers()) do if pl.Character then table.insert(list, { char = pl.Character, player = pl }) end end
	local bots = Workspace:FindFirstChild("Bots")
	if bots then for _, m in ipairs(bots:GetChildren()) do table.insert(list, { char = m }) end end
	return list
end
MV.fighters = fighters
local function onPad(root, padPos, T)
	local d = root.Position - padPos
	return Vector3.new(d.X, 0, d.Z).Magnitude <= T.radius + 0.3 and d.Y > -1 and d.Y < 5.5
end
function MV.padStep()
	local t = now()
	for owner, pr in pairs(pads) do
		local a=Core.resolveSupport(pr.supportA,Workspace) local b=Core.resolveSupport(pr.supportB,Workspace)
		if a and b and pr.model.Parent then
			for _,p in ipairs(pr.model:GetChildren()) do if p:IsA("BasePart") then
				local old,new
				if p.Name=="PadA" or p.Name=="PadARim" then old,new=pr.A,a else old,new=pr.B,b end
				p.CFrame=p.CFrame+(new-old)
			end end
			pr.A,pr.B=a,b
		end
		if not a or not b or t > pr.untilT or not pr.model.Parent then
			if pr.model.Parent then fxAll("mvWarpPadsEnd",pr.id,pr.model) pr.model:Destroy() end
			pads[owner] = nil
		else
			for _, f in ipairs(fighters()) do
				local ch = f.char
				local r = ch:FindFirstChild("HumanoidRootPart")
				local hum = ch:FindFirstChildOfClass("Humanoid")
				-- not while a hit is pushing them (a pad never cuts a hit's push short), bubbled, mid-leap or chained by the Kettlebell
				local busy = ch:GetAttribute("LabBubbled") or ch:GetAttribute("LabLeaping") or (ch:GetAttribute("SOPChainUntil") or 0) > t
					or ch:GetAttribute("CTornadoCaught")
					or (r and (r:FindFirstChild("SOPItemKnock") or r:FindFirstChild("LabLeapBV") or r:FindFirstChild("CTornadoBV")
						or r:FindFirstChild("CGrabBV") or r:FindFirstChild("CLassoBV")))
				if r and hum and hum.Health > 0 and not busy then
					local onA, onB = onPad(r, pr.A, pr.T), onPad(r, pr.B, pr.T)
					local was = pr.inside[ch]
					if was and not (was == "A" and onA) and not (was == "B" and onB) then pr.inside[ch] = nil was = nil end
					if not was and (onA or onB) then
						local from = r.Position
						local toG = onA and pr.B or pr.A
						-- the far pad must still have ground under it (pillars sink)
						local g = Core.groundAt(castFn(), toG + Vector3.new(0, 1, 0), toG.Y + 2, 6)
						if g then
							local dest = teleport(ch, r, g, r.CFrame.LookVector)
							pr.inside[ch] = onA and "B" or "A"
							MV.stats.warps = (MV.stats.warps or 0) + 1
							if f.player then moveEv:FireClient(f.player, { k = "tp", id = pr.id, to = dest, face = flat(r.CFrame.LookVector) }) end
							fxAll("mvWarp", pr.id, ch, from, dest)
						end
					end
				end
			end
		end
	end
end
local padAcc = 0
RunService.Heartbeat:Connect(function(dt)
	padAcc += dt
	if padAcc < 0.1 then return end
	padAcc = 0
	for owner,e in pairs(routeBridges) do
		if not e.model.Parent then
			routeBridges[owner]=nil -- expired/replaced: its own End FX already fired
		elseif not updateBridge(e) then
			endBridge(owner,e)
		elseif e.endKind == "mvZipEnd" and e.lastA then
			e.model:SetAttribute("ZipA", e.lastA) e.model:SetAttribute("ZipB", e.lastB) -- client grab follows the moved ends
		end
	end
	local okF, errF = pcall(stepFollow)
	if not okF then warn("[MovementItems] follow: " .. tostring(errF)) end
	if next(pads) == nil then return end
	local ok, err = pcall(MV.padStep)
	if not ok then warn("[MovementItems] pads: " .. tostring(err)) end
end)
local function warpPads(char, root, def, a, knocker, ownerId, player, tool, isBot)
	local go, ret = preamble(def, a, char, player, isBot)
	if not go then return ret end
	if char:GetAttribute("LabBubbled") then return refuse(player, def.id, "Bubbled!") end
	local T = def.lab
	local origin, dir, base = aimOf(char, root, a)
	local gA = Core.groundAt(castFn(), base, base.Y - 1.5, 4.5)
	if not gA then return refuse(player, def.id, "Stand on a pillar first!") end
	local gB = Core.blinkSpot(castFn(), base, origin, dir, T)
	if not gB or flat(gB - gA).Magnitude < T.minDist then return refuse(player, def.id, "Aim further away!") end
	local supportA,supportB=Core.bindSupport(castFn(),gA),Core.bindSupport(castFn(),gB)
	if not supportA or not supportB then return refuse(player,def.id,"Both pads need solid ground!") end
	used(char, def, player, tool, 0.5)
	local old = pads[char]
	if old and old.model.Parent then fxAll("mvWarpPadsEnd", def.id, old.model) old.model:Destroy() end
	local m = MV.buildPads(gA, gB, T, ownerId, def.color or PAD_C)
	m.Parent = folder()
	-- you're standing on pad A: you only warp once you step off it and back on
	pads[char] = { model = m, A = gA, B = gB, untilT = now() + T.life, T = T, id = def.id, supportA=supportA, supportB=supportB, inside = { [char] = "A" } }
	MV.stats.padPairs = (MV.stats.padPairs or 0) + 1
	fxAll("mvWarpPads", def.id, char, m, gA, gB, T.life, T.warn)
	task.delay(T.life, function()
		if m.Parent then fxAll("mvWarpPadsEnd", def.id, m) m:Destroy() end
	end)
	Debris:AddItem(m, T.life + 2)
	return true
end

-- ============================================================================================================
-- ROUND 2c (lane itemsM2): Updraft Vent
-- ============================================================================================================
local vents = setmetatable({}, { __mode = "k" }) -- [char] = part
MV.vents = vents
function MV.buildVent(spot, T, ownerId, color)
	local m = Instance.new("Model")
	m.Name = "MvVent"
	m:SetAttribute("MvOwner", ownerId)
	m:SetAttribute("VentPos", spot)
	m:SetAttribute("VentR", T.radius)
	m:SetAttribute("VentHover", T.hover)
	m:SetAttribute("VentTop", T.top)
	m:SetAttribute("VentCatch", T.catch)
	m:SetAttribute("VentRise", T.rise)
	m:SetAttribute("VentSink", T.sink)
	m:SetAttribute("VentGain", T.gain)
	local function part(name, shape, size, cf, col, mat, tr)
		local p = Instance.new("Part")
		p.Name = name p.Shape = shape p.Size = size p.CFrame = cf p.Color = col p.Material = mat p.Transparency = tr or 0
		p.Anchored = true p.CanCollide = false p.CanQuery = false p.CanTouch = false p.CastShadow = false
		p.TopSurface = Enum.SurfaceType.Smooth p.BottomSurface = Enum.SurfaceType.Smooth
		p.Parent = m
		return p
	end
	local flatCF = CFrame.new(spot + Vector3.new(0, 0.3, 0)) * CFrame.Angles(0, 0, math.rad(90))
	local base = part("Base", Enum.PartType.Cylinder, Vector3.new(0.6, 5.2, 5.2), flatCF, Color3.fromRGB(70, 80, 95), Enum.Material.Metal)
	part("Grill", Enum.PartType.Cylinder, Vector3.new(0.65, 4.2, 4.2), flatCF, color, Enum.Material.Neon, 0.25)
	for i = 0, 2 do
		part("Blade", Enum.PartType.Block, Vector3.new(0.12, 0.5, 4), CFrame.new(spot + Vector3.new(0, 0.66, 0)) * CFrame.Angles(0, math.rad(60 * i), math.rad(12)), Color3.fromRGB(220, 230, 240), Enum.Material.Metal)
	end
	-- the wind column, faint, so everyone sees where it lifts
	part("Column", Enum.PartType.Cylinder, Vector3.new(T.top, T.radius * 2, T.radius * 2), CFrame.new(spot + Vector3.new(0, T.top / 2, 0)) * CFrame.Angles(0, 0, math.rad(90)), color, Enum.Material.ForceField, 0.75)
	m.PrimaryPart = base
	return m
end
local function updraft(char, root, def, a, knocker, ownerId, player, tool, isBot)
	local go, ret = preamble(def, a, char, player, isBot)
	if not go then return ret end
	local T = def.lab
	local origin, dir, base = aimOf(char, root, a)
	local spot = Core.cloudSpot(castFn(), base, origin, dir, T)
	if not spot or not Core.finite(spot) then return refuse(player, def.id, "Can't put a vent there!") end
	used(char, def, player, tool, 0.4)
	local old = vents[char]
	if old and old.Parent then fxAll("mvVentEnd", def.id, old) old:Destroy() end
	local m = MV.buildVent(spot, T, ownerId, def.color or Color3.fromRGB(150, 220, 255))
	m:SetAttribute("VentUntil", Workspace:GetServerTimeNow() + T.life)
	m.Parent = folder()
	vents[char] = m
	-- v732: a vent placed on a pillar rides it (a vent floating over the gap stays put, as before); updates VentPos too
	do
		local b = Core.bindSupport(castFn(), spot)
		if b then followStart(m, b, CFrame.new(spot), def.id, "mvVentEnd", nil, { { attr = "VentPos", at = spot } }) end
	end
	MV.stats.vents = (MV.stats.vents or 0) + 1
	fxAll("mvVent", def.id, char, m, spot, T.life, T.warn)
	task.delay(T.life, function()
		if m.Parent then fxAll("mvVentEnd", def.id, m) m:Destroy() end
	end)
	Debris:AddItem(m, T.life + 2)
	return true
end

-- HOVER BOARD (lane itemsM2): a 6 s ride on the user's own client
local function hoverBoard(char, root, def, a, knocker, ownerId, player, tool, isBot)
	local go, ret = preamble(def, a, char, player, isBot)
	if not go then return ret end
	if not canFly(char, player, def.id) then return false end
	local T = def.lab
	local _, dir = aimOf(char, root, a)
	local look = Core.unitFlat(dir, lookDir(root, nil))
	return fly(char, root, def, player, tool, { time = T.time, speed = T.speed, accel = T.accel, decel = T.decel, turn = T.turn,
		hover = T.hover, sink = T.sink, hop = T.hop, grav = T.grav, stepUp = T.stepUp, dir = look }, "board")
end

-- TRAMPOLINE (lane itemsM2): a look-only trampoline (its mat is the one solid part, so you land on it); every client
-- bounces its own body when it lands on a live one
local tramps = setmetatable({}, { __mode = "k" })
local optTramps = {} -- server-owned shared bounce counters; never client-authorized
-- A later upgraded bounce inherits the original ownership mode, not the prior bounce's temporary nil owner.
local trampOwners=setmetatable({}, {__mode="k"})
local function takeTrampOwner(root)
 local st=trampOwners[root]
 if not st then
  local ok,owner,auto=pcall(function() return root:GetNetworkOwner(),root:GetNetworkOwnershipAuto() end)
  if not ok then return nil end
  st={owner=owner,auto=auto}
 end
 local ok=pcall(function() root:SetNetworkOwner(nil) end)
 if not ok then return nil end
 local token={}
 st.token=token trampOwners[root]=st
 return function()
  if trampOwners[root]~=st or st.token~=token then return end
  trampOwners[root]=nil
  if not root.Parent then return end
  pcall(function()
   -- Do not overwrite ownership that another movement system explicitly changed in the meantime.
   if root:GetNetworkOwnershipAuto() or root:GetNetworkOwner()~=nil then return end
   if st.auto then root:SetNetworkOwnershipAuto()
   elseif st.owner and st.owner.Parent then root:SetNetworkOwner(st.owner)
   elseif st.owner then root:SetNetworkOwnershipAuto()
   else root:SetNetworkOwner(nil) end -- explicitly server-owned bots stay server-owned
  end)
 end
end
MV.tramps = tramps
function MV.buildTramp(g, T, ownerId, color)
	local m = Instance.new("Model")
	m.Name = "MvTramp"
	m:SetAttribute("MvOwner", ownerId)
	m:SetAttribute("TrampPos", g + Vector3.new(0, T.height, 0))
	m:SetAttribute("TrampR", T.radius)
	m:SetAttribute("TrampBase", T.base)
	m:SetAttribute("TrampAdd", T.add)
	m:SetAttribute("TrampMax", T.max)
	m:SetAttribute("TrampChain", T.chain)
	local function part(name, shape, size, cf, col, mat, collide)
		local p = Instance.new("Part")
		p.Name = name p.Shape = shape p.Size = size p.CFrame = cf p.Color = col p.Material = mat
		p.Anchored = true p.CanCollide = collide or false p.CanQuery = collide or false p.CanTouch = false p.CastShadow = false
		p.TopSurface = Enum.SurfaceType.Smooth p.BottomSurface = Enum.SurfaceType.Smooth
		p.Parent = m
		return p
	end
	local R, h = T.radius, T.height
	local rot = CFrame.Angles(0, 0, math.rad(90))
	part("Frame", Enum.PartType.Cylinder, Vector3.new(0.5, R * 2 + 0.8, R * 2 + 0.8), CFrame.new(g + Vector3.new(0, h - 0.25, 0)) * rot, Color3.fromRGB(60, 120, 230), Enum.Material.SmoothPlastic)
	local mat = part("Mat", Enum.PartType.Cylinder, Vector3.new(0.3, R * 2, R * 2), CFrame.new(g + Vector3.new(0, h - 0.1, 0)) * rot, Color3.fromRGB(30, 30, 38), Enum.Material.Fabric, true)
	for i = 0, 3 do
		local a = math.rad(45 + 90 * i)
		local off = Vector3.new(math.cos(a), 0, math.sin(a)) * (R * 0.85)
		part("Leg", Enum.PartType.Block, Vector3.new(0.3, h, 0.3), CFrame.new(g + off + Vector3.new(0, h / 2 - 0.2, 0)), Color3.fromRGB(150, 155, 165), Enum.Material.Metal)
	end
	part("Pad", Enum.PartType.Cylinder, Vector3.new(0.52, R * 2 + 0.9, R * 2 + 0.9), CFrame.new(g + Vector3.new(0, h - 0.24, 0)) * rot, color, Enum.Material.Neon).Transparency = 0.55
	m.PrimaryPart = mat
	return m
end
local function trampoline(char, root, def, a, knocker, ownerId, player, tool, isBot)
	local go, ret = preamble(def, a, char, player, isBot)
	if not go then return ret end
	local T = def.lab
	local origin, dir, base = aimOf(char, root, a)
	local g = Core.blinkSpot(castFn(), base, origin, dir, T)
	if not g then
		-- nothing in reach under the crosshair: at your feet
		g = Core.groundAt(castFn(), base, base.Y - 1.5, 4.5)
	end
	if not g then return refuse(player, def.id, "Needs ground!") end
	-- not on someone (they'd be stuck in the mat)
	for _, f in ipairs(fighters()) do
		local r = f.char ~= char and f.char:FindFirstChild("HumanoidRootPart")
		if r and flat(r.Position - g).Magnitude < T.radius + 1.2 and math.abs(r.Position.Y - 3 - g.Y) < 3 then return refuse(player, def.id, "Someone's in the way!") end
	end
	-- Keep the one-use Tool through the requested .46s follow-through; legacy timing is unchanged.
 used(char, def, player, tool, opt123On() and .55 or .4)
	local old = tramps[char]
	if old and old.Parent then fxAll("mvTrampEnd", def.id, old) old:Destroy() end
	local m = MV.buildTramp(g, T, ownerId, def.color or Color3.fromRGB(80, 200, 120))
	m:SetAttribute("TrampUntil", Workspace:GetServerTimeNow() + T.life)
	m.Parent = folder()
 if opt123On() then
  m:SetAttribute("Opt123Tramp",true)
  m:SetAttribute("TrampBouncesLeft",3)
  local state = {model=m,owner=char,knocker=knocker,ownerId=ownerId,top=g+Vector3.new(0,T.height,0),
   radius=T.radius,untilT=now()+8,left=3,cool=setmetatable({}, {__mode="k"})}
  optTramps[m] = state
  -- Keep the invisible solid mat for landing detection, replace only the visual parts with the held mesh.
  local template = tool and tool:FindFirstChild("N12Mesh")
  if template and template:IsA("MeshPart") then
   for _,v in ipairs(m:GetChildren()) do if v:IsA("BasePart") then v.Transparency=1 end end
   local visual=template:Clone()
   for _,v in ipairs(visual:GetChildren()) do if v:IsA("JointInstance") or v:IsA("WeldConstraint") then v:Destroy() end end
   visual.Name="N12Mesh" visual.Anchored=true visual.CanCollide=false visual.CanQuery=false visual.CanTouch=false
   visual.Size=Vector3.new(T.radius*2+.8,T.height,T.radius*2+.8)
   visual.CFrame=CFrame.new(g+Vector3.new(0,T.height/2,0)) visual.Parent=m
  end
 end
	tramps[char] = m
	MV.stats.tramps = (MV.stats.tramps or 0) + 1
	fxAll("mvTramp", def.id, char, m, g, T.life, T.warn)
	task.delay(T.life, function()
		if m.Parent then fxAll("mvTrampEnd", def.id, m) m:Destroy() end
	end)
	Debris:AddItem(m, T.life + 2)
	return true
end

-- ROPE LADDER (lane itemsM2): a TrussPart hung down the pillar's side; climbing it is Roblox's own (every device)
local ladders = setmetatable({}, { __mode = "k" })
MV.ladders = ladders
function MV.buildLadder(plan, T, ownerId)
	local m = Instance.new("Model")
	m.Name = "MvLadder"
	m:SetAttribute("MvOwner", ownerId)
	local cf = CFrame.lookAt(plan.center, plan.center + plan.n)
	local tr = Instance.new("TrussPart")
	tr.Name = "Ladder"
	tr.Size = Vector3.new(2, plan.len, 2)
	tr.CFrame = cf
	tr.Color = Color3.fromRGB(150, 105, 60)
	tr.Material = Enum.Material.Wood
	tr.Anchored = true
	tr.CanCollide = true
	tr.CanTouch = false
	tr.CastShadow = false
	pcall(function() tr.Style = Enum.Style.NoSupports end)
	tr.Parent = m
	-- rope rails + a bar over the edge (look only)
	for _, sx in ipairs({ -1.1, 1.1 }) do
		local r = Instance.new("Part")
		r.Name = "Rope"
		r.Size = Vector3.new(0.25, plan.len, 0.25)
		r.CFrame = cf * CFrame.new(sx, 0, 0)
		r.Color = Color3.fromRGB(205, 175, 120)
		r.Material = Enum.Material.Fabric
		r.Anchored = true r.CanCollide = false r.CanQuery = false r.CanTouch = false r.CastShadow = false
		r.Parent = m
	end
	local bar = Instance.new("Part")
	bar.Name = "Hook"
	bar.Size = Vector3.new(3, 0.35, 0.35)
	bar.CFrame = CFrame.lookAt(plan.edgeP + Vector3.new(0, 0.25, 0) - plan.n * 0.4, plan.edgeP + Vector3.new(0, 0.25, 0) - plan.n * 0.4 + plan.n)
	bar.Color = Color3.fromRGB(90, 95, 110)
	bar.Material = Enum.Material.Metal
	bar.Anchored = true bar.CanCollide = false bar.CanQuery = false bar.CanTouch = false
	bar.Parent = m
	m.PrimaryPart = tr
	return m
end
local function ropeLadder(char, root, def, a, knocker, ownerId, player, tool, isBot)
	local go, ret = preamble(def, a, char, player, isBot)
	if not go then return ret end
	local T = def.lab
	local _, dir, base = aimOf(char, root, a)
	local look = Core.unitFlat(dir, lookDir(root, nil))
	local plan, why = Core.ladderPlan(castFn(), base, look, T)
	if not plan then
		return refuse(player, def.id, ({ air = "Stand on a pillar first!", noedge = "Face the edge!", blocked = "Something's in the way!" })[why] or "Face the edge!")
	end
	used(char, def, player, tool, 0.4)
	local old = ladders[char]
	if old and old.Parent then fxAll("mvLadderEnd", def.id, old) old:Destroy() end
	local m = MV.buildLadder(plan, T, ownerId)
	m.Parent = folder()
	ladders[char] = m
	-- v732: the ladder hangs off its pillar's side; it follows the pillar and goes when the pillar goes
	do
		local b = plan.edgeP and Core.bindSupport(castFn(), plan.edgeP)
		if b and m.PrimaryPart then followStart(m, b, m.PrimaryPart.CFrame, def.id, "mvLadderEnd") end
	end
	MV.stats.ladders = (MV.stats.ladders or 0) + 1
	fxAll("mvLadder", def.id, char, m, plan.edgeP, plan.n, plan.len, T.life, T.warn)
	task.delay(T.life, function()
		if m.Parent then fxAll("mvLadderEnd", def.id, m) m:Destroy() end
	end)
	Debris:AddItem(m, T.life + 2)
	return true
end

-- Nov12 Trampoline only: the server determines each landing and owns the global3-bounce/8s budget.
local optAcc=0
function MV.optTrampStep()
 for m,st in pairs(optTramps) do
  if not m.Parent then optTramps[m]=nil
  elseif now()>=st.untilT or st.left<=0 then
   fxAll("mvTrampEnd","Trampoline",m) m:Destroy() optTramps[m]=nil
  else
   for _,f in ipairs(fighters()) do
    if st.left<=0 then break end
    local ch=f.char
    local root=ch:FindFirstChild("HumanoidRootPart")
    local hum=ch:FindFirstChildOfClass("Humanoid")
    local inRound=not f.player or f.player:GetAttribute("InRound")==true
    if root and hum and hum.Health>0 and inRound and not root.Anchored and
     now() >= (st.cool[ch] or 0) and not ch:GetAttribute("LabBubbled") and not root:FindFirstChild("SOPItemKnock") then
     local d=flat(root.Position-st.top)
     local feet=root.Position.Y-rideH(ch,root)
     if d.Magnitude<=st.radius and feet>st.top.Y-.8 and feet<st.top.Y+1.4 and root.AssemblyLinearVelocity.Y<=3 then
      st.cool[ch]=now()+.45
      local dir = ch==st.owner and Vector3.zero or Core.unitFlat(d,root.CFrame.LookVector)
      local ih=_G.SOPItemHandler
      -- Physical hold and release use the same validated item push/damage% path as the other two.
      -- A short server ownership window avoids a player's client immediately discarding the launch.
      local restore=takeTrampOwner(root)
      local called,ok=pcall(function()
       return ih and ih.pushOpt123 and ih.pushOpt123(root,dir,30,3.5,st.knocker,"Trampoline",st.top,st.ownerId)
      end)
      if not called then
       if restore then restore() end
       warn("[MovementItems] Opt123 bounce: "..tostring(ok))
       continue
      end
      local mover=root:FindFirstChild("SOPItemKnock")
      if ok and mover then
       st.left-=1 m:SetAttribute("TrampBouncesLeft",st.left)
       MV.stats.trampBounces=(MV.stats.trampBounces or 0)+1
      end
      if restore then
       if ok and mover then task.delay(.55,restore) else restore() end
      end
     end
    end
   end
   if st.left<=0 and m.Parent then fxAll("mvTrampEnd","Trampoline",m) m:Destroy() optTramps[m]=nil end
  end
 end
end
RunService.Heartbeat:Connect(function(dt)
 optAcc+=dt if optAcc<.05 then return end optAcc=0
 local ok,err=pcall(MV.optTrampStep)
 if not ok then warn("[MovementItems] Opt123 trampoline: "..tostring(err)) end
end)

-- BOTS on shared movement objects (players' own clients handle players): bots bounce on trampolines and ride updrafts too
local botTramp = setmetatable({}, { __mode = "k" }) -- [bot] = { last, n }
function MV.botStep()
	local bots = Workspace:FindFirstChild("Bots")
	local f = Workspace:FindFirstChild("MovementItems")
	if not bots then return end
	local t = now()
	local sNow = Workspace:GetServerTimeNow()
	for _, b in ipairs(bots:GetChildren()) do
		local r = b:FindFirstChild("HumanoidRootPart")
		local hum = b:FindFirstChildOfClass("Humanoid")
		if r and hum and hum.Health > 0 then
			local busy = r:FindFirstChild("SOPItemKnock") or r:FindFirstChild("LabLeapBV") or r:FindFirstChild("CTornadoBV")
				or r:FindFirstChild("CGrabBV") or r:FindFirstChild("CLassoBV") or b:GetAttribute("LabBubbled")
			local inVent = false
			if f and not busy then
				for _, z in ipairs(f:GetChildren()) do
					if z.Name == "MvTramp" and not z:GetAttribute("Opt123Tramp") and (z:GetAttribute("TrampUntil") or 0) > sNow then
						local c0 = z:GetAttribute("TrampPos")
						local st = botTramp[b] or { last = -10, n = 0 }
						local feet = r.Position.Y - rideH(b, r)
						local v = r.AssemblyLinearVelocity
						if typeof(c0) == "Vector3" and t - st.last > 0.3 and v.Y <= 3 and flat(r.Position - c0).Magnitude <= (z:GetAttribute("TrampR") or 3.6)
							and feet > c0.Y - 0.8 and feet < c0.Y + 1.4 then
							st.n = (t - st.last < (z:GetAttribute("TrampChain") or 1.6)) and st.n + 1 or 1
							st.last = t
							botTramp[b] = st
							local vy = math.min((z:GetAttribute("TrampBase") or 70) + (z:GetAttribute("TrampAdd") or 12) * (st.n - 1), z:GetAttribute("TrampMax") or 106)
							pcall(function() hum:ChangeState(Enum.HumanoidStateType.Jumping) end)
							r.AssemblyLinearVelocity = Vector3.new(v.X, vy, v.Z)
							MV.stats.botBounces = (MV.stats.botBounces or 0) + 1
						end
					elseif z.Name == "MvVent" and (z:GetAttribute("VentUntil") or 0) > sNow and not inVent then
						local c0 = z:GetAttribute("VentPos")
						if typeof(c0) == "Vector3" then
							local dy = r.Position.Y - c0.Y
							if flat(r.Position - c0).Magnitude <= (z:GetAttribute("VentR") or 5) and dy <= (z:GetAttribute("VentTop") or 22) + 2 and dy >= -(z:GetAttribute("VentCatch") or 34) then
								inVent = true
								local bv = r:FindFirstChild("MvVentBV")
								if not bv then
									bv = Instance.new("BodyVelocity")
									bv.Name = "MvVentBV"
									bv.MaxForce = Vector3.new(0, 1e5, 0)
									bv.P = 6000
									bv.Parent = r
								end
								bv.Velocity = Vector3.new(0, math.clamp((c0.Y + (z:GetAttribute("VentHover") or 16) - r.Position.Y) * (z:GetAttribute("VentGain") or 2.6),
									-(z:GetAttribute("VentSink") or 8), z:GetAttribute("VentRise") or 34), 0)
							end
						end
					end
				end
			end
			if not inVent then local bv = r:FindFirstChild("MvVentBV") if bv then bv:Destroy() end end
		end
	end
end
local botAcc = 0
RunService.Heartbeat:Connect(function(dt)
	botAcc += dt
	if botAcc < 0.05 then return end
	botAcc = 0
	local ok, err = pcall(MV.botStep)
	if not ok then warn("[MovementItems] bots: " .. tostring(err)) end
end)

-- SWING HOOK (lane itemsM2): the swing itself rides the user's own client; the server draws the rope (pivot -> the
-- swinger) for everyone and drops it the moment a hit (or any other mover) takes them
local swings = setmetatable({}, { __mode = "k" }) -- [char] = { model, rope, untilT }
MV.swings = swings
local function buildSwing(plan, ownerId, color)
	local m = Instance.new("Model")
	m.Name = "MvSwing"
	m:SetAttribute("MvOwner", ownerId)
	local function part(name, size, cf, col, mat, shape)
		local p = Instance.new("Part")
		p.Name = name p.Size = size p.CFrame = cf p.Color = col p.Material = mat or Enum.Material.SmoothPlastic
		if shape then p.Shape = shape end
		p.Anchored = true p.CanCollide = false p.CanQuery = false p.CanTouch = false p.CastShadow = false
		p.Parent = m
		return p
	end
	part("Hook", Vector3.new(0.4, 1.6, 0.4), CFrame.new(plan.P + Vector3.new(0, 0.6, 0)), Color3.fromRGB(150, 155, 170), Enum.Material.Metal)
	part("Glow", Vector3.new(1.4, 1.4, 1.4), CFrame.new(plan.P + Vector3.new(0, 1.5, 0)), color, Enum.Material.Neon, Enum.PartType.Ball).Transparency = 0.3
	local rope = part("Rope", Vector3.new(0.2, 0.2, plan.rS), CFrame.lookAt((plan.P + plan.S) / 2, plan.S), Color3.fromRGB(205, 175, 120), Enum.Material.Fabric)
	m.PrimaryPart = rope
	return m, rope
end
local function swingHook(char, root, def, a, knocker, ownerId, player, tool, isBot)
	local go, ret = preamble(def, a, char, player, isBot)
	if not go then return ret end
	if not canFly(char, player, def.id) then return false end
	local T = def.lab
	local _, dir, base = aimOf(char, root, a)
	local look = Core.unitFlat(dir, lookDir(root, nil))
	local plan, why = Core.swingPlan(castFn(), base, look, T)
	if not plan then
		return refuse(player, def.id, ({ air = "Stand on a pillar first!", noedge = "Face the edge!", noground = "No pillar in reach!", blocked = "Something's in the way!" })[why] or "No pillar in reach!")
	end
	local via = math.max(0, (plan.S - base).Magnitude - 1.5) / T.toEdge
	local old = swings[char]
	if old and old.model.Parent then old.model:Destroy() end
	local m, rope = buildSwing(plan, ownerId, def.color or Color3.fromRGB(240, 170, 60))
	m.Parent = folder()
	local sw = { model = m, rope = rope, P = plan.P, untilT = now() + via + plan.time + 0.4 }
	swings[char] = sw
	MV.stats.swings = (MV.stats.swings or 0) + 1
	Debris:AddItem(m, via + plan.time + 3)
	return fly(char, root, def, player, tool, { S = plan.S, E = plan.E, P = plan.P, u = plan.u, thS = plan.thS, thE = plan.thE,
		rS = plan.rS, rE = plan.rE, time = plan.time, via = via, toEdge = T.toEdge, boostF = T.boostF, boostUp = T.boostUp,
		dur = via + plan.time }, "swing", via + plan.time + 0.3)
end
function MV.swingStep()
	local t = now()
	for char, sw in pairs(swings) do
		local r = char.Parent and char:FindFirstChild("HumanoidRootPart")
		local off = not r or t > sw.untilT or not sw.model.Parent
		if r and not off then
			for _, nm in ipairs({ "SOPItemKnock", "LabLeapBV", "CTornadoBV", "CGrabBV", "CLassoBV", "LabBubbleBV" }) do
				if r:FindFirstChild(nm) then off = true break end
			end
		end
		if off then
			swings[char] = nil
			if sw.model.Parent then fxAll("mvSwingEnd", "SwingHook", sw.model) sw.model:Destroy() end
		elseif sw.rope.Parent then
			local hand = r.Position + Vector3.new(0, 1.6, 0)
			local L = math.max(0.2, (hand - sw.P).Magnitude)
			sw.rope.Size = Vector3.new(0.2, 0.2, L)
			sw.rope.CFrame = CFrame.lookAt((hand + sw.P) / 2, hand)
		end
	end
end
RunService.Heartbeat:Connect(function()
	if next(swings) == nil then return end
	local ok, err = pcall(MV.swingStep)
	if not ok then warn("[MovementItems] swing: " .. tostring(err)) end
end)

-- ============================================================================================================
-- DAY PASS (Nov 2 2026, lane day): Stomp Boots (hop + slam + landing shockwave), Rewind Hourglass (back ~3 s)
-- ============================================================================================================
local CombatUtil = nil
pcall(function() CombatUtil = require(game:GetService("ServerScriptService"):WaitForChild("CombatUtil", 5)) end)
-- the landing shockwave: everyone (never the owner: CombatUtil.inRadius skips it) within T.radius whose feet are near the
-- landing height is knocked straight away from the landing point, through Lab.hit (protection, parry, Tank, kill credit)
function MV.stompWave(char, def, spot, knocker, ownerId)
	local T = def.lab
	fxAll("mvStomp", def.id, char, spot, T.radius)
	if not CombatUtil or not Lab.hit then return 0 end
	local n = 0
	for _, e in ipairs(CombatUtil.inRadius(spot, char, T.radius + 3)) do
		local off = e.root.Position - spot
		local f = flat(off)
		local feetY = e.root.Position.Y - 3
		if f.Magnitude <= T.radius and math.abs(feetY - spot.Y) <= T.dy then
			local dir = f.Magnitude > 0.3 and f.Unit or Core.unitFlat(e.root.Position - char:GetPivot().Position, Vector3.new(0, 0, 1))
			local ok = pcall(Lab.hit, e, dir, T.knock, T.lift, knocker, ownerId, def.id, "wave")
			if ok then n += 1 end
		end
	end
	MV.stats.stompHits = (MV.stats.stompHits or 0) + n
	return n
end
local function stomp(char, root, def, a, knocker, ownerId, player, tool, isBot)
	local go, ret = preamble(def, a, char, player, isBot)
	if not go then return ret end
	if not canFly(char, player, def.id) then return false end
	local T = def.lab
	local g = Core.groundAt(castFn(), root.Position, root.Position.Y, T.reach)
	if not g then return refuse(player, def.id, "No pillar under you!") end
	local h = rideH(char, root)
	local onGround = (root.Position.Y - g.Y) <= h + 1.2
	fly(char, root, def, player, tool, { up = onGround and T.hop or T.airUp, fwd = Vector3.zero, grav = T.grav, maxTime = T.maxTime,
		dir = lookDir(root, nil) }, "spring", 0.6)
	MV.stats.stomps = (MV.stats.stomps or 0) + 1
	-- the landing (the client flies its own body; we watch it come down): seen in the air first, then on the ground again
	local t0 = now()
	local seenAir = not onGround
	local hum = char:FindFirstChildOfClass("Humanoid")
	local conn
	conn = RunService.Heartbeat:Connect(function()
		local ok, err = pcall(function()
			if not char.Parent or not root.Parent or not hum or hum.Health <= 0 then conn:Disconnect() return end
			if root:FindFirstChild("SOPItemKnock") then conn:Disconnect() return end -- knocked out of the stomp: no shockwave
			local g2 = Core.groundAt(castFn(), root.Position, root.Position.Y, h + 1.4)
			if not g2 then seenAir = true end
			if g2 and seenAir and now() - t0 > 0.12 then
				conn:Disconnect()
				MV.stompWave(char, def, g2, knocker, ownerId)
			elseif now() - t0 > T.maxTime + 0.5 then
				-- never saw the hop come down (a lagging client): the stomp still lands where you stand, if on ground
				conn:Disconnect()
				if g2 then MV.stompWave(char, def, g2, knocker, ownerId) end
			end
		end)
		if not ok then conn:Disconnect() warn("[MovementItems] stomp: " .. tostring(err)) end
	end)
	return true
end

-- REWIND HOURGLASS: every T.every s each fighter's ground spot (only while standing on something) is kept for T.keep s
local trail = setmetatable({}, { __mode = "k" }) -- [char] = { {t, pos}, ... } oldest first
MV.rewindTrail = trail
local RW = nil
local function rwDef()
	if RW then return RW end
	local ok, Defs = pcall(function() return require(IS:WaitForChild("ItemDefs")) end)
	RW = ok and Defs and Defs.Items and Defs.Items.RewindHourglass and Defs.Items.RewindHourglass.lab or { keep = 5, every = 0.2 }
	return RW
end
local rwAcc = 0
function MV.sampleTrails()
	local T = rwDef()
	local t = now()
	for _, p in ipairs(Players:GetPlayers()) do
		local ch = p.Character
		local root = ch and ch:FindFirstChild("HumanoidRootPart")
		local hum = ch and ch:FindFirstChildOfClass("Humanoid")
		if root and hum and hum.Health > 0 then
			local list = trail[ch]
			if not list then list = {} trail[ch] = list end
			local g = Core.groundAt(castFn(), root.Position, root.Position.Y, rideH(ch, root) + 1.4)
			if g then table.insert(list, { t = t, pos = g, support = Core.bindSupport(castFn(), g) }) end -- OFFLINE TRIAL: remember WHICH pillar part, support-local
			while list[1] and t - list[1].t > T.keep do table.remove(list, 1) end
		end
	end
end
RunService.Heartbeat:Connect(function(dt)
	rwAcc += dt
	if rwAcc < (RW and RW.every or 0.2) then return end
	rwAcc = 0
	local ok, err = pcall(MV.sampleTrails)
	if not ok then warn("[MovementItems] rewind trail: " .. tostring(err)) end
end)
-- the spot to go back to: the newest kept spot at least T.back s old; with less history, the oldest one if it is at least
-- T.minBack s old. Only a spot that still has ground (pillars collapse).
-- OFFLINE TRIAL (Rewind Hourglass): a kept spot is bound to its pillar part (support-local), so a pillar that moved is followed and a pillar that
-- sank, tilted over, was destroyed, or is crumbling/collapsed (attributes set by the locked PillarCollapse system, read only here) is REFUSED, never
-- replaced by whatever now stands at the old world coordinates. Entries with no binding keep the original world-coordinate behavior.
local function rwUnsafe(part)
	local m = part
	while m and m ~= Workspace do
		if m:GetAttribute("SOPCollapsing") or m:GetAttribute("SOPCollapsed") then return true end
		m = m.Parent
	end
	return false
end
local function rwLanding(g, res, char)
	if not g then return nil end
	if res and res.Instance then
		if rwUnsafe(res.Instance) or res.Material == Enum.Material.Water then return nil end
	end
	if castFn()(g + Vector3.new(0, 1, 0), Vector3.new(0, 5, 0)) then return nil end -- headroom
	for _, f in ipairs(MV.fighters()) do
		local r = f.char ~= char and f.char:FindFirstChild("HumanoidRootPart")
		if r and (r.Position - (g + Vector3.new(0, 3, 0))).Magnitude < 3.4 then return nil end -- somebody is standing there
	end
	return g
end
local function rwResolve(entry, char)
	local base = entry.pos
	local viaSupport = false
	if entry.support then
		if rwUnsafe(entry.support.part) then return nil end
		local resolved = Core.resolveSupport(entry.support, Workspace)
		if resolved then base = resolved viaSupport = true end
		-- bound support gone/tilted/sunk: the OLD world point may still be used ONLY if it independently finds a safe landing (below)
	end
	local g, res = Core.groundAt(castFn(), base + Vector3.new(0, 1, 0), base.Y + 2, 6)
	return rwLanding(g, res, char)
end
MV.rewindResolve = rwResolve
function MV.rewindSpot(char, T, t)
	local list = trail[char]
	if not list or #list == 0 then return nil end
	t = t or now()
	local pick = nil
	for i = #list, 1, -1 do
		if t - list[i].t >= T.back then pick = i break end
	end
	if not pick and t - list[1].t >= T.minBack then pick = 1 end
	if not pick then return nil end
	for i = pick, 1, -1 do -- that spot gone? an older one that still stands
		local g = rwResolve(list[i], char)
		if g then return g, list[i] end
	end
	return nil
end
local rewinding = setmetatable({}, { __mode = "k" })
local function rewind(char, root, def, a, knocker, ownerId, player, tool, isBot)
	local go, ret = preamble(def, a, char, player, isBot)
	if not go then return ret end
	if rewinding[char] then return false end
	local T = def.lab
	local spot, spotEntry = MV.rewindSpot(char, T)
	if not spot then return refuse(player, def.id, "Nothing to rewind to yet!") end
	rewinding[char] = true
	setCd(char, def.id, T.windup + T.cooldown, player)
	fxAll("mvChime", def.id, char, T.windup)
	local knocked = false
	local conn = root.ChildAdded:Connect(function(c) if c.Name == "SOPItemKnock" then knocked = true end end)
	task.delay(T.windup, function()
		conn:Disconnect()
		rewinding[char] = nil
		local hum = char:FindFirstChildOfClass("Humanoid")
		if not char.Parent or not root.Parent or not hum or hum.Health <= 0 then return end
		if knocked then refuse(player, def.id, "Interrupted!") return end
		local g2 = MV.rewindResolve(spotEntry, char) -- re-resolved NOW: the pillar may have moved, sunk or crumbled during the whirr
		if not g2 then refuse(player, def.id, "That spot is gone!") return end
		local from = root.Position
		consume(tool, def, 0.4)
		Lab.stats.swings += 1
		MV.stats.uses += 1
		MV.stats.rewinds = (MV.stats.rewinds or 0) + 1
		local dest = teleport(char, root, g2, root.CFrame.LookVector)
		if player then moveEv:FireClient(player, { k = "tp", id = def.id, to = dest, face = flat(root.CFrame.LookVector) }) end
		fxAll("mvRecall", def.id, char, from, dest)
		trail[char] = {} -- a fresh trail from here (a second rewind does not bounce you back to where you just were)
	end)
	return true
end

-- ============================================================================================================
-- DAY 2 (Nov 2 2026, afternoon): Cloud Walkers (walk on air at your height for a few seconds), Pole Vault (a running
-- vault: the faster you run, the farther you fly), Bounce Helmet (bounce off people's heads for 10 s)
-- ============================================================================================================
-- CLOUD WALKERS: only from a pillar top (ground within reach below you): it's for walking across a gap, not a mid-fall save
local function airwalk(char, root, def, a, knocker, ownerId, player, tool, isBot)
	local go, ret = preamble(def, a, char, player, isBot)
	if not go then return ret end
	if not canFly(char, player, def.id) then return false end
	local T = def.lab
	local g = Core.groundAt(castFn(), root.Position, root.Position.Y, rideH(char, root) + T.reach)
	if not g then return refuse(player, def.id, "Start on a pillar!") end
	MV.stats.airwalks = (MV.stats.airwalks or 0) + 1
	return fly(char, root, def, player, tool, { time = T.time, warn = T.warn }, "airwalk")
end
-- POLE VAULT: the run speed the client reports is capped by what your legs can do (WalkSpeed, with a little slack)
function MV.vaultPlan(T, spd, walkSpeed)
	spd = tonumber(spd) or 0
	if spd ~= spd then spd = 0 end
	spd = math.clamp(spd, 0, math.min(math.max(0, (walkSpeed or 16) * 1.15 + 2), T.maxRun))
	local up = math.min(T.up + T.upPer * spd, T.maxUp)
	local fwd = math.min(T.fwd + T.fwdPer * spd, T.maxFwd)
	return up, fwd, spd
end
local function vault(char, root, def, a, knocker, ownerId, player, tool, isBot)
	local go, ret = preamble(def, a, char, player, isBot)
	if not go then return ret end
	if not canFly(char, player, def.id) then return false end
	local T = def.lab
	local g = Core.groundAt(castFn(), root.Position, root.Position.Y, rideH(char, root) + 2.5)
	if not g then return refuse(player, def.id, "Plant it on the ground!") end
	local hum = char:FindFirstChildOfClass("Humanoid")
	local ws = 16
	pcall(function() ws = hum.WalkSpeed end)
	local up, fwd = MV.vaultPlan(T, a.spd, ws)
	local _, dir = aimOf(char, root, a)
	local look = Core.unitFlat(dir, lookDir(root, nil))
	used(char, def, player, tool, 0.6)
	local plan = { id = def.id, k = "spring", t = now(), up = up, fwd = look * fwd, grav = T.grav, maxTime = T.maxTime, dir = look, rise = T.rise }
	moveEv:FireClient(player, plan)
	MV.stats.flights += 1
	MV.stats.vaults = (MV.stats.vaults or 0) + 1
	fxAll("mvUse", def.id, char, "vault", T.maxTime, look)
	return true
end
-- BOUNCE HELMET: the wearer's client sees its own feet land on a head and asks; the server checks it really is above
-- that fighter, close, and still wearing the helmet, then squashes them (Lab.hit: protection, parry, Tank, kill credit)
local helmets = setmetatable({}, { __mode = "k" }) -- [char] = { untilT, last, knocker, ownerId, def }
MV.helmets = helmets
local function helmet(char, root, def, a, knocker, ownerId, player, tool, isBot)
	local go, ret = preamble(def, a, char, player, isBot)
	if not go then return ret end
	local T = def.lab
	helmets[char] = { untilT = now() + T.time, last = 0, lastT = {}, knocker = knocker, ownerId = ownerId, def = def, n = 0 }
	MV.stats.helmets = (MV.stats.helmets or 0) + 1
	return fly(char, root, def, player, tool, { time = T.time, bounce = T.bounce, catchR = T.catchR }, "helmet")
end
-- pure (tested): may this wearer bonk that target? positions are the roots
function MV.bonkOk(T, myRoot, theirRoot, sinceLast)
	if sinceLast < T.again then return false, "again" end
	local d = myRoot - theirRoot
	if Vector3.new(d.X, 0, d.Z).Magnitude > T.catchR + T.slack then return false, "far" end
	if d.Y < 1.2 or d.Y > 9 then return false, "height" end
	return true
end
function MV.bonk(player, target)
	local char = player and player.Character
	local h = char and helmets[char]
	if not h or now() > h.untilT + 0.3 then return false, "nohelmet" end
	if target == nil or target == char then return false, "target" end -- (only a model on the fighter list below counts)
	local root = char:FindFirstChild("HumanoidRootPart")
	local hum = char:FindFirstChildOfClass("Humanoid")
	if not root or not hum or hum.Health <= 0 then return false, "dead" end
	local T = h.def.lab
	local e = nil
	if CombatUtil then
		for _, c in ipairs(CombatUtil.inRadius(root.Position, char, 14)) do if c.model == target then e = c end end
	end
	if not e then return false, "notfighter" end
	local ok, why = MV.bonkOk(T, root.Position, e.root.Position, now() - h.last)
	if not ok then return false, why end
	-- v732 (design CSV BounceHelmet: "same-target cooldown prevents farming infinite bounce"): the same head can only
	-- feed you a bounce every againEach seconds; fresh heads keep the chain quick.
	if now() - (h.lastT[target] or -99) < (T.againEach or 1.2) then return false, "samehead" end
	h.last = now()
	h.lastT[target] = now()
	h.n += 1
	local dir = Core.unitFlat(e.root.Position - root.Position, lookDir(root, nil))
	local okH = Lab.hit and pcall(Lab.hit, e, dir, T.knock, T.lift, h.knocker, h.ownerId, h.def.id, "bonk")
	MV.stats.bonks = (MV.stats.bonks or 0) + 1
	fxAll("mvBonk", h.def.id, char, target, e.root.Position)
	return okH and true or false
end
local bonkAsk = setmetatable({}, { __mode = "k" })
if moveEv.OnServerEvent then moveEv.OnServerEvent:Connect(function(player, msg)
	if type(msg) ~= "table" or msg.k ~= "bonk" then return end
	if now() - (bonkAsk[player] or 0) < 0.1 then return end -- a flood of asks is dropped
	bonkAsk[player] = now()
	local ok, err = pcall(MV.bonk, player, msg.target)
	if not ok then warn("[MovementItems] bonk: " .. tostring(err)) end
end) end

-- ============================================================================================================
-- PILLAR POP (Nov 5): a stubby stone pillar pops up where you aim (same spot logic as the cloud); anyone can stand on it
-- ============================================================================================================
local pillars = setmetatable({}, { __mode = "k" }) -- [char] = list
local function pillar(char, root, def, a, knocker, ownerId, player, tool, isBot)
	local go, ret = preamble(def, a, char, player, isBot)
	if not go then return ret end
	local T = def.lab
	local origin, dir, base = aimOf(char, root, a)
	local top, under = Core.cloudSpot(castFn(), base, origin, dir, T)
	if not top then return refuse(player, def.id, "Can't pop a pillar there!") end
	if someoneIn(char, top, T.size / 2 + 1.5, 3.2, 4.5) then return refuse(player, def.id, "Someone's in the way!") end
	used(char, def, player, tool, 0.4)
	local p = Instance.new("Part")
	p.Name = "MvPillar"
	p.Shape = Enum.PartType.Cylinder
	p.Size = Vector3.new(T.thick, T.size, T.size)
	p.CFrame = CFrame.new(top - Vector3.new(0, T.thick / 2, 0)) * CFrame.Angles(0, 0, math.rad(90))
	p.Anchored = true
	p.CanCollide = true
	p.CanTouch = false
	p.Material = Enum.Material.Sand
	p.Color = Color3.fromRGB(222, 200, 150)
	p.TopSurface = Enum.SurfaceType.Smooth
	p.BottomSurface = Enum.SurfaceType.Smooth
	p:SetAttribute("MvOwner", ownerId)
	p:SetAttribute("MvLife", T.life)
	p.Parent = folder()
	local list = pillars[char] or {}
	pillars[char] = list
	table.insert(list, p)
	while #list > (T.maxPerOwner or 2) do
		local old = table.remove(list, 1)
		if old and old.Parent then fxAll("mvPillarEnd", def.id, old) old:Destroy() end
	end
	MV.stats.pillars = (MV.stats.pillars or 0) + 1
	local life = T.life
	local lm = lateMult(def.id) -- Nov 8: lasts longer while the water is high
	if lm > 1 then life = life * lm MV.stats.late += 1 p:SetAttribute("SOPLateBoost", lm) p:SetAttribute("MvLife", life) end
	fxAll("mvPillar", def.id, char, p, top, T.size, life, T.warn, under)
	task.delay(life, function()
		if p.Parent then fxAll("mvPillarEnd", def.id, p) p:Destroy() end
	end)
	Debris:AddItem(p, life + 2)
	return true
end

MV.HANDLERS = { mv_pillar = pillar, mv_blink = blink, mv_cloud = cloud, mv_bridge = bridge, mv_spring = spring, mv_dash = dash, mv_jet = jet,
	mv_float = float, mv_airjump = airjump, mv_cannon = cannon, mv_recall = recall,
	mv_pogo = pogo, mv_stairs = skyStairs, mv_claws = claws, mv_moon = moon, mv_zip = zipline, mv_warp = warpPads, mv_vent = updraft, mv_board = hoverBoard, mv_tramp = trampoline, mv_ladder = ropeLadder, mv_swing = swingHook,
	mv_stomp = stomp, mv_rewind = rewind, mv_airwalk = airwalk, mv_vault = vault, mv_helmet = helmet }
for k, fn in pairs(MV.HANDLERS) do Lab.HANDLERS[k] = fn end

-- a fighter who dies / leaves: their mark goes (clouds and bridges expire on their own within 7 s)
local function hookChar(ch)
	local hum = ch:FindFirstChildOfClass("Humanoid") or ch:WaitForChild("Humanoid", 5)
	if hum then hum.Died:Connect(function() if marks[ch] then marks[ch] = nil fxAll("mvMarkEnd", "RecallBell", ch) end end) end
end
for _, p in ipairs(Players:GetPlayers()) do if p.Character then task.spawn(hookChar, p.Character) end p.CharacterAdded:Connect(hookChar) end
Players.PlayerAdded:Connect(function(p) p.CharacterAdded:Connect(hookChar) end)

local routeEvent=game:GetService("ServerScriptService"):FindFirstChild("RoundStateEvent")
if routeEvent then routeEvent.Event:Connect(function(state)
	if state~="RoundStart" and state~="Intermission" then return end
	routeRound+=1
 for m in pairs(optTramps) do if m.Parent then m:Destroy() end optTramps[m]=nil end
	local owners={} for owner in pairs(routeBridges) do table.insert(owners,owner) end
	for _,owner in ipairs(owners) do endBridge(owner,routeBridges[owner]) end
	for ch,pr in pairs(pads) do if pr.model.Parent then fxAll("mvWarpPadsEnd",pr.id,pr.model) pr.model:Destroy() end pads[ch]=nil end
	for ch in pairs(marks) do marks[ch]=nil fxAll("mvMarkEnd","RecallBell",ch) end
end) end

_G.SOPMovementItems = MV
return nil

````

## s0206-part-1

Path: `ServerScriptService/Necromancer.server.lua`

Class: Script. Source line 1; part 1 of 1. Full script SHA-256: `ef936e530133635121c61d1b52e42b7f5035d88325481982cfa6caca87a0356f`.

````lua
-- Necromancer — raises skeletons.
-- * Passive: every time a player dies in a round, you GAIN a charge (capped).
-- * Active (Q): spend 1 charge to raise a small skeleton that carries one random
--   item and follows you. Skeletons never attack you.
-- Player attribute "SkeletonCharges" drives the UI indicator.
-- Nov 10 2026 (task 24045f21): NECRO V2 skeletons (see the NECRO V2 block), switch ReplicatedStorage.NecroV2. ROLLBACK: NecroV2.Value = false.
local Players = game:GetService("Players")
local ServerStorage = game:GetService("ServerStorage")
local RunService = game:GetService("RunService")
local Debris = game:GetService("Debris")
local SSS = game:GetService("ServerScriptService")
local CombatUtil, KnockTag = nil, nil
pcall(function() CombatUtil = require(SSS:WaitForChild("CombatUtil", 10)) end)
pcall(function() KnockTag = require(SSS:WaitForChild("KnockTag", 10)) end)
-- v45 (Tab, Oct 10 2026): skeletons FIGHT. Each one chases the nearest enemy (player or bot, not its owner, not shielded)
-- within AGGRO studs and knocks it back (modest) when it gets within HIT_RANGE, at most once per HIT_COOLDOWN s.
local AGGRO, HIT_RANGE, HIT_COOLDOWN, HIT_POWER, HIT_UP = 35, 5, 1.5, 38, 14

local KIT = "Necromancer"
local MAX_CHARGES = 8
local MAX_SKELETONS = 10
local START_CHARGES = 2

local skellies = {}      -- [player] = { models = {model,...} }

-- pick a dummy template + item list
local templates = ServerStorage:FindFirstChild("DummyTemplates")
local templateList = {}
if templates then
	for _, c in ipairs(templates:GetChildren()) do
		if c:IsA("Model") then table.insert(templateList, c) end
	end
end

local itemsFolder = ServerStorage:FindFirstChild("Items")
local itemList = {}
if itemsFolder then
	for _, c in ipairs(itemsFolder:GetChildren()) do
		if c:IsA("Tool") then table.insert(itemList, c) end
	end
end

local function bones(model)
	for _, d in ipairs(model:GetDescendants()) do
		if d:IsA("BasePart") then
			d.Color = Color3.fromRGB(238, 238, 230)
			d.Material = Enum.Material.SmoothPlastic
			pcall(function() d.Anchored = false end)
		end
	end
end

-- ===== SOP nextpass (Tab, Oct 23 2026, task ee7ad545; the owner 11:06 AM: "give abilities to blessings who don't got any yet and
-- visuals to them too"): RAISE DEAD, rebuilt. The old skeletons walked, so they could never cross the sea between pillars (~88 studs)
-- and never reached anyone. Now:
--   * Summon: a green summoning circle opens at his feet, soul fire bursts out and the skeleton CLAWS UP OUT OF THE GROUND (0.55 s)
--     with glowing green eyes and a soul-fire aura; he plays a raise-the-dead animation.
--   * Fight: each skeleton hunts the nearest enemy (player or bot; never its owner, another skeleton or a shielded one). On the same
--     pillar it runs at them (speed 16) and swipes (knock 38 + 14 up, every 1.5 s, credit to the Necromancer). Up to LEAP_RANGE away
--     on ANOTHER pillar it does a BONE LEAP: crouches, flies in an arc over the gap (a green trail) and crashes down beside them in a
--     burst of bone dust that knocks them (48 + 18 up). The arc is checked against the arena so it never clips a pillar; no clear
--     arc = it waits. One leap per skeleton every 4 s.
--   * A skeleton that falls into the sea or reaches the end of its 60 s life crumbles into bones and green smoke.
-- Charges, the cap of 10, round resets and every other rule are unchanged. ROLLBACK: ServerStorage.SOPnecro_Removed.Necromancer_pre.
local TweenService = game:GetService("TweenService")
local SKEL = { SPEED = 16, LEAP_RANGE = 115, LEAP_CD = 4, LEAP_POWER = 48, LEAP_UP = 18, LEAP_R = 7, RISE_T = 0.55, LIFE = 60, TICK = 0.25 }

-- ===== NECRO V2 (Tab, Nov 10 2026, task 24045f21; the owner 10:34 AM: "make a miniature Roblox avatar Skelton feature that actually looks
-- good and rises from the dead ... only spawns with 1 Skeleton ... gets 1 every time someone dies ... like a 15 second cooldown ...
-- smart Kinda like the AI bots ... one single wooden or sum sword ... not too crazy knockback but nun too minimal").
-- Switch: ReplicatedStorage.NecroV2 (BoolValue). true = everything below; false = the Oct 23 skeletons above, exactly as before.
--   * Look: a mini R6 avatar skeleton (scale 0.65) built in place from bone parts (round skull with dark sockets + glowing green eyes,
--     jaw, spine, 3 ribs, collarbone, pelvis, thin limb bones with knobs, little feet) on an invisible R6 rig with real R6 joints, and ONE
--     wooden sword (handle, pommel, crossguard, wooden blade) in its right hand. No uploads, no catalog items, no layered clothing.
--   * Rise: it waits under the ground while the ground cracks and glows (0.35 s), then claws up out of it (0.75 s, with a wobble); the
--     cracks, glow, dust, bone bits and sounds are drawn by every client (StarterPlayerScripts.SOPNecroV2FX, settings-aware).
--   * Brain (server, 5 ticks/s, staggered): picks a target like the bots do (nearest, a big bonus on its own pillar, a penalty when other
--     skeletons already chase that one, keeps its target unless another is clearly better), never its owner, a skeleton, a shielded /
--     sleeping / invisible fighter. Same pillar: walks to it, every walk point is checked for ground with a 2.5-stud rim margin, so it
--     never walks off by itself; stuck for 1.2 s = it hops. Another pillar within 110: BONE LEAP over the gap (every 5 s, crash 44 + 16 up,
--     radius 7). In reach (5.5): a sword swing (0.28 s wind-up, re-checked) = knock 42 + 15 up, once per 1.4 s, credit to the Necromancer.
--   * Charges: 1 at round start, +1 for every fighter knocked out (player or bot, any cause), at most 5 stored, at most 3 skeletons out,
--     15 s between raises (KitAbilities cooldown). Each skeleton lives 40 s, crumbles into bones + smoke at the end of its life, in the
--     water, at round end, or when its Necromancer is out / leaves.
local RSv2 = game:GetService("ReplicatedStorage")
local V2 = { START = 1, MAX_CHARGES = 5, MAX_ALIVE = 3, LIFE = 40, SPEED = 17, SCALE = 0.65, TICK = 0.2,
	SWING_R = 5.5, SWING_CD = 1.4, WINDUP = 0.28, SWING_POWER = 42, SWING_UP = 15,
	LEAP_RANGE = 110, LEAP_CD = 5, LEAP_POWER = 44, LEAP_UP = 16, LEAP_R = 7, EDGE = 2.5,
	CRACK_T = 0.35, RISE_T = 0.75, RETARGET = 1.0, SWITCH_BY = 12, PILE = 25, SAME_PILLAR = 30 }
local function v2on() local b = RSv2:FindFirstChild("NecroV2") return b ~= nil and b:IsA("BoolValue") and b.Value == true end
local fxRemote = RSv2:FindFirstChild("SOPNecroFX")
if not (fxRemote and fxRemote:IsA("RemoteEvent")) then fxRemote = Instance.new("RemoteEvent") fxRemote.Name = "SOPNecroFX" fxRemote.Parent = RSv2 end
local function v2fx(kind, sk, pos, extra) pcall(function() fxRemote:FireAllClients(kind, sk, pos, extra) end) end
local SOUL = Color3.fromRGB(80, 255, 140)
local SOUL_DK = Color3.fromRGB(20, 120, 60)
local BONE = Color3.fromRGB(238, 238, 230)
local NSND = { rise = "rbxassetid://9116412767", crack = "rbxassetid://9113524237", leap = "rbxassetid://9113840530", land = "rbxassetid://9113480917", swipe = "rbxassetid://9120742729", crumble = "rbxassetid://9118749929" }
local NTEX = { fire = "rbxasset://textures/particles/fire_main.dds", smoke = "rbxasset://textures/particles/smoke_main.dds", spark = "rbxasset://textures/particles/sparkles_main.dds" }
local NECRO_CAST = "rbxassetid://94432238020742" -- v513 (Oct 27): the new Necromancer avatar's summon-raise signature (was the raise-the-dead anim 88087328686354)
local N11A = (function() local f = game:GetService("ReplicatedStorage"):FindFirstChild("AnimsNov11") return f ~= nil and f:IsA("BoolValue") and f.Value == true end)() -- Nov 11 (Tab, the owner "improve the animations ... everything"): the Blender-keyed blessing animation behind RS.AnimsNov11 (read at server start); false = the old clip, speed and start point exactly
if N11A then NECRO_CAST = "rbxassetid://73537901981807" end -- plays at x1
local nfx = workspace:FindFirstChild("NecromancerFX")
if not nfx then nfx = Instance.new("Folder") nfx.Name = "NecromancerFX" nfx.Parent = workspace end
local function nsound(parent, id, vol, pitch)
	local s = Instance.new("Sound") s.SoundId = id s.Volume = vol or 0.6 s.PlaybackSpeed = pitch or 1 s.RollOffMaxDistance = 100 s.RollOffMinDistance = 8
	s.Parent = parent s:Play() Debris:AddItem(s, 4)
end
local function npart(name, size, cf, color, transp, shape, material)
	local p = Instance.new("Part") p.Name = name p.Anchored = true p.CanCollide = false p.CanTouch = false p.CanQuery = false p.CastShadow = false
	p.Size = size p.CFrame = cf p.Color = color p.Transparency = transp or 0 p.Material = material or Enum.Material.Neon
	if shape then p.Shape = shape end
	p.Parent = nfx
	return p
end
local function nburst(pos, n, tex, color, size, speed, life, accel)
	local a = npart("NecroBurst", Vector3.new(1, 1, 1), CFrame.new(pos), SOUL, 1)
	local e = Instance.new("ParticleEmitter")
	e.Texture = tex e.Color = color e.LightEmission = (tex == NTEX.smoke) and 0.2 or 1 e.Size = NumberSequence.new(size, 0)
	e.Transparency = NumberSequence.new(0.1, 1) e.Lifetime = NumberRange.new(life * 0.6, life) e.Speed = NumberRange.new(speed * 0.4, speed)
	e.SpreadAngle = Vector2.new(180, 180) e.Rate = 0 e.Drag = 3 e.Acceleration = accel or Vector3.new(0, 6, 0)
	e.RotSpeed = NumberRange.new(-90, 90) e.Rotation = NumberRange.new(0, 360) e.Parent = a
	e:Emit(n)
	Debris:AddItem(a, life + 0.2)
end
local function nring(pos, d0, d1, t, color, transp)
	local p = npart("NecroRing", Vector3.new(0.3, d0, d0), CFrame.new(pos) * CFrame.Angles(0, 0, math.rad(90)), color, transp or 0.15, Enum.PartType.Cylinder)
	TweenService:Create(p, TweenInfo.new(t, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), { Size = Vector3.new(0.1, d1, d1), Transparency = 1 }):Play()
	Debris:AddItem(p, t + 0.1)
end
-- the summoning circle: a dark disc with a glowing rim and a slowly turning inner ring, fading after the rise
local function circle(pos)
	local disc = npart("NecroCircle", Vector3.new(0.1, 7, 7), CFrame.new(pos + Vector3.new(0, 0.06, 0)) * CFrame.Angles(0, 0, math.rad(90)), Color3.fromRGB(15, 30, 20), 0.25, Enum.PartType.Cylinder, Enum.Material.SmoothPlastic)
	local rim = npart("NecroRim", Vector3.new(0.12, 7.4, 7.4), CFrame.new(pos + Vector3.new(0, 0.05, 0)) * CFrame.Angles(0, 0, math.rad(90)), SOUL, 0.2, Enum.PartType.Cylinder)
	local inner = npart("NecroInner", Vector3.new(0.14, 4.2, 4.2), CFrame.new(pos + Vector3.new(0, 0.08, 0)) * CFrame.Angles(0, 0, math.rad(90)), SOUL_DK, 0.3, Enum.PartType.Cylinder)
	for _, p in ipairs({ disc, rim, inner }) do
		p.Size = Vector3.new(p.Size.X, 0.5, 0.5)
		TweenService:Create(p, TweenInfo.new(0.25, Enum.EasingStyle.Back, Enum.EasingDirection.Out), { Size = Vector3.new(p.Size.X, (p == disc and 7) or (p == rim and 7.4) or 4.2, (p == disc and 7) or (p == rim and 7.4) or 4.2) }):Play()
		task.delay(0.9, function() if p.Parent then TweenService:Create(p, TweenInfo.new(0.6), { Transparency = 1 }):Play() end end)
		Debris:AddItem(p, 1.6)
	end
	TweenService:Create(inner, TweenInfo.new(1.5, Enum.EasingStyle.Linear), { CFrame = inner.CFrame * CFrame.Angles(math.rad(270), 0, 0) }):Play()
	local L = Instance.new("PointLight") L.Color = SOUL L.Range = 14 L.Brightness = 3 L.Parent = rim
end
local function skelLook(sk)
	local head = sk:FindFirstChild("Head")
	if head then
		for _, sx in ipairs({ -1, 1 }) do
			local eye = Instance.new("Part") eye.Name = "SoulEye" eye.Shape = Enum.PartType.Ball eye.Material = Enum.Material.Neon eye.Color = SOUL
			eye.Size = Vector3.new(0.22, 0.22, 0.22) eye.CanCollide = false eye.CanTouch = false eye.CanQuery = false eye.Massless = true
			eye.CFrame = head.CFrame * CFrame.new(sx * head.Size.X * 0.2, head.Size.Y * 0.08, -head.Size.Z * 0.48)
			local w = Instance.new("WeldConstraint") w.Part0 = head w.Part1 = eye w.Parent = eye
			eye.Parent = sk
		end
		local face = head:FindFirstChildOfClass("Decal") if face then face.Transparency = 1 end
	end
	local torso = sk:FindFirstChild("Torso") or sk:FindFirstChild("UpperTorso") or sk:FindFirstChild("HumanoidRootPart")
	if torso then
		local e = Instance.new("ParticleEmitter") e.Name = "SoulFire" e.Texture = NTEX.fire
		e.Color = ColorSequence.new(SOUL, SOUL_DK) e.LightEmission = 1 e.Size = NumberSequence.new(1.0, 0) e.Transparency = NumberSequence.new(0.35, 1)
		e.Lifetime = NumberRange.new(0.3, 0.6) e.Rate = 22 e.Speed = NumberRange.new(0.5, 2) e.Acceleration = Vector3.new(0, 5, 0) e.Parent = torso
		local L = Instance.new("PointLight") L.Color = SOUL L.Range = 8 L.Brightness = 1.5 L.Parent = torso
		local hl = Instance.new("Highlight") hl.Name = "SoulOutline" hl.FillColor = SOUL hl.FillTransparency = 0.85 hl.OutlineColor = SOUL hl.OutlineTransparency = 0.1
		hl.DepthMode = Enum.HighlightDepthMode.Occluded hl.Parent = sk
		local a0 = Instance.new("Attachment") a0.Name = "BoneTrailA" a0.Position = Vector3.new(0, 1.0, 0) a0.Parent = torso
		local a1 = Instance.new("Attachment") a1.Name = "BoneTrailB" a1.Position = Vector3.new(0, -1.0, 0) a1.Parent = torso
		local tr = Instance.new("Trail") tr.Name = "BoneTrail" tr.Attachment0 = a0 tr.Attachment1 = a1 tr.Lifetime = 0.5 tr.LightEmission = 0.8
		tr.Color = ColorSequence.new(SOUL, SOUL_DK) tr.Transparency = NumberSequence.new(0.3, 1) tr.Enabled = false tr.Parent = torso
	end
end
local function crumble(sk)
	local r = sk:FindFirstChild("HumanoidRootPart")
	local pos = r and r.Position or sk:GetPivot().Position
	if pos.Y > -10 then
		nburst(pos, 16, NTEX.smoke, ColorSequence.new(SOUL_DK, Color3.fromRGB(60, 60, 55)), 2.5, 6, 0.9)
		for i = 1, 8 do
			local bone = npart("NecroBone", Vector3.new(0.25, 0.25, 0.9), CFrame.new(pos) * CFrame.Angles(math.random() * 6, math.random() * 6, 0), BONE, 0, nil, Enum.Material.SmoothPlastic)
			local to = pos + Vector3.new(math.random(-30, 30) / 10, -1.5, math.random(-30, 30) / 10)
			TweenService:Create(bone, TweenInfo.new(0.4, Enum.EasingStyle.Bounce, Enum.EasingDirection.Out), { CFrame = CFrame.new(to) * CFrame.Angles(0, math.random() * 6, math.rad(90)) }):Play()
			task.delay(0.8, function() if bone.Parent then TweenService:Create(bone, TweenInfo.new(0.5), { Transparency = 1 }):Play() end end)
			Debris:AddItem(bone, 1.4)
		end
		if r then nsound(nfx, NSND.crumble, 0.5, 1.6) end
	end
	sk:Destroy()
end
local function skelParams(sk, owner)
	local ex = { nfx, sk }
	for _, p in ipairs(Players:GetPlayers()) do if p.Character then table.insert(ex, p.Character) end end
	for _, n in ipairs({ "Bots", "CenterLoot", "AbilityFX", "PhoenixFX", "JudasFX" }) do local f = workspace:FindFirstChild(n) if f then table.insert(ex, f) end end
	for _, m in ipairs(workspace:GetChildren()) do if m.Name == "Skeleton" then table.insert(ex, m) end end
	local rp = RaycastParams.new() rp.FilterType = Enum.RaycastFilterType.Exclude rp.FilterDescendantsInstances = ex rp.IgnoreWater = true
	return rp
end
-- the ground (part + point) under a position
local function groundAt(pos, rp, depth)
	local hit = workspace:Raycast(pos + Vector3.new(0, 3, 0), Vector3.new(0, -(depth or 12), 0), rp)
	return hit
end
local function arenaModelOf(inst)
	local arena = workspace:FindFirstChild("Arena")
	while inst and arena and inst.Parent ~= arena do inst = inst.Parent end
	return (inst and arena and inst.Parent == arena) and inst or nil
end
-- a clear arc from a to b (sampled; every segment raycast against the arena)
local function arcPoint(a, b, h, u) return a:Lerp(b, u) + Vector3.new(0, 4 * h * u * (1 - u), 0) end
local function clearArc(a, b, rp)
	local d = Vector3.new(b.X - a.X, 0, b.Z - a.Z).Magnitude
	for _, extra in ipairs({ 0, 10, 22 }) do
		local h = math.max(b.Y - a.Y, 0) + 14 + d * 0.1 + extra
		local ok = true
		local prev = a
		for i = 1, 20 do
			local u = i / 20
			local p = arcPoint(a, b, h, u)
			if u < 0.92 then
				local hit = workspace:Raycast(prev, p - prev, rp)
				if hit then ok = false break end
			end
			prev = p
		end
		if ok then return h end
	end
	return nil
end
local function knock(owner, model, root, from, power, up)
	if CombatUtil and CombatUtil.isProtected(model) then return false end
	local ih = rawget(_G, "SOPItemHandler")
	local dir = Vector3.new(root.Position.X - from.X, 0, root.Position.Z - from.Z)
	if dir.Magnitude < 0.1 then dir = Vector3.new(1, 0, 0) end
	-- Nov 10 2026 TUNE (TuneNov10b, the owner 4:44 PM: "the skeletons should only do 5% per hit not 10% ... the knockback is WAYYYY too
	-- damn much ... for the skeletons"): every skeleton hit (sword swing AND bone leap) adds 5% and pushes x0.8 (on top of the game-wide
	-- KnockbackScale 0.6, so a skeleton hit is x0.48 = about half of v1001's). Numbers: attributes NecroPushScale / NecroHitPct on RS.TuneNov10b.
	local tsw = RSv2:FindFirstChild("TuneNov10b")
	local tuned = tsw ~= nil and tsw:IsA("BoolValue") and tsw.Value == true
	if tuned then
		local ps = tonumber(tsw:GetAttribute("NecroPushScale")) or 0.8
		if ps ~= ps then ps = 0.8 end
		ps = math.clamp(ps, 0.1, 1.5)
		power, up = power * ps, up * ps
	end
	local kfBefore = (CombatUtil and CombatUtil.dmgPct) and CombatUtil.dmgPct(model) or nil -- KNOCKFIX Nov 10c
	if type(ih) == "table" and type(ih.push) == "function" then
		if tuned and CombatUtil then
			local hp = tonumber(tsw:GetAttribute("NecroHitPct")) or 5
			CombatUtil._nextGain = (hp == hp) and math.clamp(hp, 0, 20) or 5
		end
		local ok, res = pcall(ih.push, root, dir, power, up / power, owner.Character)
		if CombatUtil then CombatUtil._nextGain = nil end
		if ok then return res end
	end
	if KnockTag then KnockTag:tag(model, owner) end
	-- KNOCKFIX Nov 10c (Tab, the owner 10:18 PM Nov 10 'fix 2 1 and 3'; switch ReplicatedStorage.KnockFixNov10c, false = v1012 exactly)
	-- backup push: now x(1 + %/100) x KnockbackScale and adds the skeleton's % (5 with TuneNov10b) like the normal path
	local kfM = 1
	if CombatUtil and CombatUtil.kfFallbackMult and CombatUtil.kfOn and CombatUtil.kfOn() then
		if tuned then local hp = tonumber(tsw:GetAttribute("NecroHitPct")) or 5 CombatUtil._nextGain = (hp == hp) and math.clamp(hp, 0, 20) or 5 end
		kfM = CombatUtil.kfFallbackMult(model, power, kfBefore)
		CombatUtil._nextGain = nil
	end
	local bv = Instance.new("BodyVelocity")
	bv.Velocity = (dir.Unit * power + Vector3.new(0, up, 0)) * ((CombatUtil and CombatUtil.knockbackScale) and CombatUtil.knockbackScale(model) or 1) * kfM
	bv.MaxForce = Vector3.new(1e5, 1e5, 1e5) bv.P = 3000 bv.Parent = root
	Debris:AddItem(bv, 0.3)
	return true
end
-- BONE LEAP: anchored flight along the arc, then the crash
local function boneLeap(owner, sk, sHrp, hum, enemy)
	local rp = skelParams(sk, owner)
	local eroot = enemy.root
	local g = groundAt(eroot.Position, rp, 14)
	if not g or g.Position.Y < 2 then return false end
	local away = Vector3.new(sHrp.Position.X - eroot.Position.X, 0, sHrp.Position.Z - eroot.Position.Z)
	away = away.Magnitude > 0.1 and away.Unit or Vector3.new(1, 0, 0)
	local landXZ = eroot.Position + away * 3
	local lg = groundAt(Vector3.new(landXZ.X, g.Position.Y + 2, landXZ.Z), rp, 8)
	if not lg or arenaModelOf(lg.Instance) ~= arenaModelOf(g.Instance) then lg = g landXZ = eroot.Position end
	local hip = sHrp.Position.Y - (groundAt(sHrp.Position, rp, 10) and groundAt(sHrp.Position, rp, 10).Position.Y or sHrp.Position.Y - 2)
	hip = math.clamp(hip, 1, 4)
	local a = sHrp.Position
	local b = Vector3.new(landXZ.X, lg.Position.Y + hip, landXZ.Z)
	local h = clearArc(a, b, rp)
	if not h then return false end
	sk:SetAttribute("Leaping", true)
	local isV2 = sk:GetAttribute("NecroV2") == true
	local LP = isV2 and V2 or SKEL
	local torso = sk:FindFirstChild("Torso") or sk:FindFirstChild("UpperTorso") or sHrp
	local tr = torso and torso:FindFirstChild("BoneTrail")
	-- crouch + launch
	if isV2 then v2fx("leap", sk, a - Vector3.new(0, hip - 0.3, 0)) else
	nburst(a - Vector3.new(0, hip - 0.3, 0), 10, NTEX.smoke, ColorSequence.new(SOUL_DK), 1.6, 5, 0.5)
	nsound(sHrp, NSND.leap, 0.6, 1.3)
	end
	sHrp.Anchored = true
	if tr then tr.Enabled = true end
	local sf = torso and torso:FindFirstChild("SoulFire")
	if sf then sf.Rate = 70 end
	local dist = (b - a).Magnitude
	local T = 0.45 + dist / 95
	local t0 = os.clock()
	local face = Vector3.new(b.X - a.X, 0, b.Z - a.Z)
	face = face.Magnitude > 0.1 and face.Unit or Vector3.new(0, 0, -1)
	while true do
		do local W = rawget(_G, "SOPWorldClock") if W and W.stopped() then t0 += RunService.Heartbeat:Wait() continue end end -- (Tab, Oct 31 sweep) Chronos's freeze holds a leap mid-air (it used to land its crash during the freeze, and Chronos got the kill credit)
		local u = math.clamp((os.clock() - t0) / T, 0, 1)
		if not sk.Parent or not sHrp.Parent or hum.Health <= 0 then return true end
		local p = arcPoint(a, b, h, u)
		local spin = CFrame.Angles(-math.rad(360 * u), 0, 0) -- a front flip through the air
		sk:PivotTo(CFrame.lookAt(p, p + face) * spin)
		if u >= 1 then break end
		RunService.Heartbeat:Wait()
	end
	sk:PivotTo(CFrame.lookAt(b, b + face))
	sHrp.Anchored = false
	pcall(function() sHrp:SetNetworkOwner(nil) end)
	sHrp.AssemblyLinearVelocity = Vector3.new()
	if tr then tr.Enabled = false end
	if sf then sf.Rate = 22 end
	sk:SetAttribute("Leaping", nil)
	-- crash: bone dust ring + knock anyone close
	local gpos = Vector3.new(b.X, lg.Position.Y + 0.1, b.Z)
	if isV2 then v2fx("land", sk, gpos, LP.LEAP_R) else
	nring(gpos, 2, SKEL.LEAP_R * 2.2, 0.4, SOUL, 0.1)
	nburst(gpos + Vector3.new(0, 0.8, 0), 18, NTEX.smoke, ColorSequence.new(BONE, SOUL_DK), 2.2, 10, 0.7)
	nburst(gpos + Vector3.new(0, 0.8, 0), 14, NTEX.spark, ColorSequence.new(SOUL), 0.5, 18, 0.4, Vector3.new(0, -10, 0))
	nsound(sHrp, NSND.land, 0.9, 1.1)
	nsound(sHrp, NSND.crack, 0.7, 1.4)
	end
	local hits = 0
	local function tryHit(m)
		if m == owner.Character or m == sk or m.Name == "Skeleton" then return end
		local r = m:FindFirstChild("HumanoidRootPart") local hh = m:FindFirstChildOfClass("Humanoid")
		if r and hh and hh.Health > 0 and (r.Position - gpos).Magnitude <= LP.LEAP_R + 2 and not (isV2 and m:GetAttribute("PhantomInvisible") == true) then
			if knock(owner, m, r, gpos, LP.LEAP_POWER, LP.LEAP_UP) then hits += 1 end
		end
	end
	for _, p in ipairs(Players:GetPlayers()) do if p.Character and p:GetAttribute("InRound") and not p:GetAttribute("RoundFrozen") then tryHit(p.Character) end end
	local bots = workspace:FindFirstChild("Bots")
	if bots then for _, m in ipairs(bots:GetChildren()) do if m:IsA("Model") then tryHit(m) end end end
	sk:SetAttribute("LastHit", os.clock())
	sk:SetAttribute("LeapHits", (sk:GetAttribute("LeapHits") or 0) + hits)
	return true
end

local function raiseSkeleton(player)
	local char = player.Character
	local hrp = char and char:FindFirstChild("HumanoidRootPart")
	if not hrp then return nil end
	if #templateList == 0 then return nil end

	local template = templateList[math.random(1, #templateList)]
	local sk = template:Clone()
	sk.Name = "Skeleton"
	bones(sk)
	sk:ScaleTo(0.75) -- v439: 0.55 was a speck on the real client; a bit bigger + a green outline so you can follow it
	-- rises from the ground beside the necromancer (in front of him, on his pillar)
	local rp0 = skelParams(sk, player)
	local look = Vector3.new(hrp.CFrame.LookVector.X, 0, hrp.CFrame.LookVector.Z)
	look = look.Magnitude > 0.1 and look.Unit or Vector3.new(0, 0, -1)
	local spot
	for _, off in ipairs({ look * 5 + Vector3.new(math.random(-2, 2), 0, math.random(-2, 2)), look * 3, -look * 3, Vector3.new(3, 0, 0), Vector3.new(-3, 0, 0), Vector3.new() }) do
		local g = groundAt(hrp.Position + off, rp0, 10)
		if g and math.abs(g.Position.Y - (hrp.Position.Y - 3)) < 3 then spot = g.Position break end
	end
	if not spot then -- (Tab, Oct 31 sweep) pressed in the air: it used to rise in mid-air and fall; over the sea it crumbled and the charge was gone.
		-- A pillar below him still counts; over the open sea the raise is refused (cooldown refunded, no charge spent).
		local g = groundAt(hrp.Position, rp0, 80)
		local gn = g and string.lower(g.Instance.Name) or ""
		if g and g.Position.Y > 1 and not string.find(gn, "water", 1, true) and gn ~= "killplane" then spot = g.Position else sk:Destroy() return nil end
	end
	local _, size = sk:GetBoundingBox()
	local standCF = CFrame.lookAt(spot + Vector3.new(0, size.Y / 2 + 0.05, 0), spot + Vector3.new(0, size.Y / 2 + 0.05, 0) + look)
	local sHrp0 = sk:FindFirstChild("HumanoidRootPart")
	if sHrp0 then sHrp0.Anchored = true end
	sk:PivotTo(standCF * CFrame.new(0, -size.Y - 0.3, 0))
	skelLook(sk)
	sk.Parent = workspace
	circle(spot)
	nburst(spot + Vector3.new(0, 0.5, 0), 22, NTEX.fire, ColorSequence.new(SOUL, SOUL_DK), 2.4, 9, 0.7)
	nsound(nfx, NSND.rise, 0.8, 0.7)
	local rv = Instance.new("CFrameValue") rv.Value = sk:GetPivot()
	rv.Changed:Connect(function(v) if sk.Parent then sk:PivotTo(v) end end)
	TweenService:Create(rv, TweenInfo.new(SKEL.RISE_T, Enum.EasingStyle.Back, Enum.EasingDirection.Out), { Value = standCF }):Play()
	task.delay(SKEL.RISE_T + 0.05, function()
		rv:Destroy()
		if sk.Parent then
			sk:PivotTo(standCF)
			if sHrp0 and sHrp0.Parent then sHrp0.Anchored = false pcall(function() sHrp0:SetNetworkOwner(nil) end) end
			nburst(spot + Vector3.new(0, 0.5, 0), 10, NTEX.smoke, ColorSequence.new(Color3.fromRGB(90, 80, 70)), 1.8, 5, 0.6)
		end
	end)

	-- a humanoid, made passive
	local hum = sk:FindFirstChildOfClass("Humanoid")
	if hum then
		hum.WalkSpeed = SKEL.SPEED
		hum.DisplayName = "Skeleton"
	end

	-- give it ONE random item
	if #itemList > 0 and hum then
		local tool = itemList[math.random(1, #itemList)]:Clone()
		tool.Parent = sk
		pcall(function() hum:EquipTool(tool) end)
	end

	-- the hunt: swipe on the same pillar, BONE LEAP across the gap to an enemy on another one
	task.spawn(function()
		task.wait(SKEL.RISE_T + 0.1)
		local born = os.clock()
		local nextLeap = os.clock() + 0.6
		while sk.Parent and os.clock() - born < SKEL.LIFE do
			task.wait(SKEL.TICK)
			if not sk.Parent then break end
			do local W = rawget(_G, "SOPWorldClock") if W and W.stopped() then continue end end -- v570 (Gritz): skeletons stand still during Chronos's freeze
			if hum and hum.Health <= 0 then break end
			-- v56: a Necromancer who is eliminated / leaves takes their skeletons with them
			if not player.Parent or player:GetAttribute("InRound") ~= true then break end
			local myChar = player.Character
			local myHrp = myChar and myChar:FindFirstChild("HumanoidRootPart")
			local sHrp = sk:FindFirstChild("HumanoidRootPart")
			if not sHrp then break end
			if sHrp.Position.Y < 1 then break end -- in the sea: crumble
			if sk:GetAttribute("Leaping") then continue end
			local enemy = nil
			if hum and CombatUtil then
				enemy = CombatUtil.nearest(sHrp.Position, myChar, SKEL.LEAP_RANGE, function(e)
					return e.model ~= sk and e.model.Name ~= "Skeleton" and not CombatUtil.isProtected(e.model)
				end)
			end
			if enemy then
				local rp = skelParams(sk, player)
				local myG = groundAt(sHrp.Position, rp, 8)
				local theirG = groundAt(enemy.root.Position, rp, 14)
				local samePillar = myG and theirG and arenaModelOf(myG.Instance) ~= nil and arenaModelOf(myG.Instance) == arenaModelOf(theirG.Instance)
				local flatD = Vector3.new(enemy.root.Position.X - sHrp.Position.X, 0, enemy.root.Position.Z - sHrp.Position.Z).Magnitude
				if samePillar or (flatD <= AGGRO and myG and theirG and math.abs(myG.Position.Y - theirG.Position.Y) < 4) then
					hum:MoveTo(enemy.root.Position)
					local now = os.clock()
					if (enemy.root.Position - sHrp.Position).Magnitude <= HIT_RANGE and now - (sk:GetAttribute("LastHit") or 0) >= HIT_COOLDOWN then
						sk:SetAttribute("LastHit", now)
						if knock(player, enemy.model, enemy.root, sHrp.Position, HIT_POWER, HIT_UP) then
							nburst(enemy.root.Position, 10, NTEX.spark, ColorSequence.new(SOUL), 0.6, 14, 0.35, Vector3.new())
							nsound(sHrp, NSND.swipe, 0.6, 1.3)
						end
					end
				elseif myG and theirG and os.clock() >= nextLeap then
					nextLeap = os.clock() + SKEL.LEAP_CD
					hum:MoveTo(sHrp.Position)
					local ok, err = pcall(boneLeap, player, sk, sHrp, hum, enemy)
					if not ok then warn("[Necromancer] leap: " .. tostring(err)) if sHrp.Parent then sHrp.Anchored = false end sk:SetAttribute("Leaping", nil) end
				end
			elseif myHrp and sHrp and hum then
				local d = (myHrp.Position - sHrp.Position)
				if d.Magnitude > 14 then
					hum:MoveTo(myHrp.Position + Vector3.new(math.random(-8,8), 0, math.random(-8,8)))
				end
			end
		end
		if sk and sk.Parent then crumble(sk) end
	end)

	return sk
end

local V2ANIM = { idle = "rbxassetid://180435571", walk = "rbxassetid://180426354", jump = "rbxassetid://125750702", fall = "rbxassetid://180436148",
	hold = "rbxassetid://182393478", slash1 = "rbxassetid://133036783858316", slash2 = "rbxassetid://93294264712633" } -- Roblox's own R6 idle/walk/jump/fall/tool-hold + the game's R6 sword slashes
local BONE2 = Color3.fromRGB(240, 234, 216)
local BONE_SH = Color3.fromRGB(214, 206, 186)
local WOOD_L, WOOD_D, WOOD_M = Color3.fromRGB(198, 150, 96), Color3.fromRGB(112, 72, 42), Color3.fromRGB(140, 92, 54)
local function c6(x, y, z, r00, r01, r02, r10, r11, r12, r20, r21, r22) return CFrame.new(x, y, z, r00, r01, r02, r10, r11, r12, r20, r21, r22) end
local function bonePart(rig, host, name, size, rel, color, shape, material, neon)
	local p = Instance.new("Part") p.Name = name p.Size = size p.Color = color p.Material = material or Enum.Material.SmoothPlastic
	if shape then p.Shape = shape end
	p.CanCollide = false p.CanTouch = false p.CanQuery = false p.CastShadow = false p.Massless = true p.Anchored = false
	p.TopSurface = Enum.SurfaceType.Smooth p.BottomSurface = Enum.SurfaceType.Smooth
	if neon then p.Material = Enum.Material.Neon end
	p.CFrame = host.CFrame * rel
	local w = Instance.new("Weld") w.Name = "BoneWeld" w.Part0 = host w.Part1 = p w.C0 = rel w.Parent = p
	p.Parent = rig
	return p
end
local VERT = CFrame.Angles(0, 0, math.rad(90)) -- a cylinder's axis (X) turned upright
local v2template = nil
local function buildV2Template()
	if v2template then return v2template end
	local m = Instance.new("Model") m.Name = "Skeleton"
	local function body(name, size, cf, collide)
		local p = Instance.new("Part") p.Name = name p.Size = size p.CFrame = cf p.Transparency = 1 p.CanCollide = collide == true
		p.CanTouch = false p.CastShadow = false p.TopSurface = Enum.SurfaceType.Smooth p.BottomSurface = Enum.SurfaceType.Smooth p.Parent = m
		return p
	end
	local base = CFrame.new(0, 3, 0)
	local hrp = body("HumanoidRootPart", Vector3.new(2, 2, 1), base, false)
	local torso = body("Torso", Vector3.new(2, 2, 1), base, true)
	local head = body("Head", Vector3.new(2, 1, 1), base * CFrame.new(0, 1.5, 0), true)
	local ra = body("Right Arm", Vector3.new(1, 2, 1), base * CFrame.new(1.5, 0, 0), false)
	local la = body("Left Arm", Vector3.new(1, 2, 1), base * CFrame.new(-1.5, 0, 0), false)
	local rl = body("Right Leg", Vector3.new(1, 2, 1), base * CFrame.new(0.5, -2, 0), false)
	local ll = body("Left Leg", Vector3.new(1, 2, 1), base * CFrame.new(-0.5, -2, 0), false)
	m.PrimaryPart = hrp
	local function joint(name, p0, p1, C0, C1)
		local j = Instance.new("Motor6D") j.Name = name j.Part0 = p0 j.Part1 = p1 j.C0 = C0 j.C1 = C1 j.MaxVelocity = 0.1 j.Parent = p0
	end
	-- the standard R6 joints, so every R6 animation bends at the shoulders / hips / neck
	joint("RootJoint", hrp, torso, c6(0, 0, 0, -1, 0, 0, 0, 0, 1, 0, 1, 0), c6(0, 0, 0, -1, 0, 0, 0, 0, 1, 0, 1, 0))
	joint("Neck", torso, head, c6(0, 1, 0, -1, 0, 0, 0, 0, 1, 0, 1, 0), c6(0, -0.5, 0, -1, 0, 0, 0, 0, 1, 0, 1, 0))
	joint("Right Shoulder", torso, ra, c6(1, 0.5, 0, 0, 0, 1, 0, 1, 0, -1, 0, 0), c6(-0.5, 0.5, 0, 0, 0, 1, 0, 1, 0, -1, 0, 0))
	joint("Left Shoulder", torso, la, c6(-1, 0.5, 0, 0, 0, -1, 0, 1, 0, 1, 0, 0), c6(0.5, 0.5, 0, 0, 0, -1, 0, 1, 0, 1, 0, 0))
	joint("Right Hip", torso, rl, c6(1, -1, 0, 0, 0, 1, 0, 1, 0, -1, 0, 0), c6(0.5, 1, 0, 0, 0, 1, 0, 1, 0, -1, 0, 0))
	joint("Left Hip", torso, ll, c6(-1, -1, 0, 0, 0, -1, 0, 1, 0, 1, 0, 0), c6(-0.5, 1, 0, 0, 0, -1, 0, 1, 0, 1, 0, 0))
	local CYL, BALL = Enum.PartType.Cylinder, Enum.PartType.Ball
	-- skull: a round cranium, a jaw, dark eye sockets with glowing green eyes, a little nose
	bonePart(m, head, "Skull", Vector3.new(1.3, 1.3, 1.3), CFrame.new(0, 0.12, 0), BONE2, BALL)
	bonePart(m, head, "Jaw", Vector3.new(0.86, 0.32, 0.7), CFrame.new(0, -0.42, -0.1), BONE_SH)
	for _, sx in ipairs({ -1, 1 }) do
		bonePart(m, head, "Socket", Vector3.new(0.4, 0.4, 0.4), CFrame.new(sx * 0.26, 0.14, -0.5), Color3.fromRGB(28, 26, 34), BALL)
		bonePart(m, head, "SoulEye", Vector3.new(0.2, 0.2, 0.2), CFrame.new(sx * 0.26, 0.14, -0.64), SOUL, BALL, nil, true)
	end
	bonePart(m, head, "Nose", Vector3.new(0.14, 0.14, 0.1), CFrame.new(0, -0.1, -0.62), Color3.fromRGB(40, 36, 44))
	-- chest: spine, 3 ribs, collarbone, pelvis
	bonePart(m, torso, "Spine", Vector3.new(2.0, 0.34, 0.34), CFrame.new(0, 0, 0.18) * VERT, BONE_SH, CYL)
	for i, r in ipairs({ { 0.55, 1.75 }, { 0.12, 1.6 }, { -0.3, 1.35 } }) do
		bonePart(m, torso, "Rib" .. i, Vector3.new(r[2], 0.22, 0.22), CFrame.new(0, r[1], -0.12), BONE2, CYL)
	end
	bonePart(m, torso, "Collar", Vector3.new(2.1, 0.24, 0.24), CFrame.new(0, 0.88, 0), BONE2, CYL)
	bonePart(m, torso, "Pelvis", Vector3.new(1.5, 0.36, 0.62), CFrame.new(0, -0.82, 0), BONE2)
	-- arms + legs: thin bones with round knobs, little feet
	for _, a in ipairs({ ra, la }) do
		bonePart(m, a, "ArmBone", Vector3.new(1.75, 0.3, 0.3), VERT, BONE2, CYL)
		bonePart(m, a, "ShoulderKnob", Vector3.new(0.46, 0.46, 0.46), CFrame.new(0, 0.82, 0), BONE2, BALL)
		bonePart(m, a, "Hand", Vector3.new(0.44, 0.44, 0.44), CFrame.new(0, -0.9, 0), BONE_SH, BALL)
	end
	for _, l in ipairs({ rl, ll }) do
		bonePart(m, l, "LegBone", Vector3.new(1.7, 0.32, 0.32), CFrame.new(0, 0.05, 0) * VERT, BONE2, CYL)
		bonePart(m, l, "Foot", Vector3.new(0.52, 0.28, 0.82), CFrame.new(0, -0.88, -0.14), BONE_SH)
	end
	-- ONE wooden sword in the right hand (the tool grip spot: the blade points forward, up when the arm is raised)
	local hand = CFrame.new(0, -1, 0)
	bonePart(m, ra, "SwordHandle", Vector3.new(0.22, 0.22, 0.8), hand * CFrame.new(0, 0, 0.05), WOOD_D, nil, Enum.Material.Wood)
	bonePart(m, ra, "SwordPommel", Vector3.new(0.32, 0.32, 0.32), hand * CFrame.new(0, 0, 0.5), WOOD_M, BALL, Enum.Material.Wood)
	bonePart(m, ra, "SwordGuard", Vector3.new(0.95, 0.22, 0.24), hand * CFrame.new(0, 0, -0.42), WOOD_M, nil, Enum.Material.Wood)
	local blade = bonePart(m, ra, "SwordBlade", Vector3.new(0.14, 0.46, 2.2), hand * CFrame.new(0, 0, -1.62), WOOD_L, nil, Enum.Material.Wood)
	bonePart(m, ra, "SwordTip", Vector3.new(0.14, 0.33, 0.33), hand * CFrame.new(0, 0, -2.72) * CFrame.Angles(math.rad(45), 0, 0), WOOD_L, nil, Enum.Material.Wood)
	local ta = Instance.new("Attachment") ta.Name = "BladeA" ta.Position = Vector3.new(0, 0, 0.9) ta.Parent = blade
	local tb = Instance.new("Attachment") tb.Name = "BladeB" tb.Position = Vector3.new(0, 0, -1.25) tb.Parent = blade
	local hum = Instance.new("Humanoid") hum.RigType = Enum.HumanoidRigType.R6 hum.DisplayName = "Skeleton"
	hum.DisplayDistanceType = Enum.HumanoidDisplayDistanceType.None hum.HealthDisplayType = Enum.HumanoidHealthDisplayType.AlwaysOff
	hum.BreakJointsOnDeath = false hum.WalkSpeed = V2.SPEED hum.UseJumpPower = true hum.JumpPower = 50 hum.Parent = m
	Instance.new("Animator").Parent = hum
	pcall(function() m:ScaleTo(V2.SCALE) end)
	v2template = m
	return m
end
local v2targets = {} -- [skeleton] = target model (to spread skeletons over several fighters)
local function pileOn(model, except)
	local n = 0
	for s, t in pairs(v2targets) do if t == model and s ~= except and s.Parent then n += 1 end end
	return n
end
local function v2valid(e)
	if not e or not e.model or not e.model.Parent or not e.root or not e.root.Parent then return false end
	if e.model.Name == "Skeleton" then return false end
	if e.hum and e.hum.Health <= 0 then return false end
	if e.model:GetAttribute("PhantomInvisible") == true then return false end
	if CombatUtil and CombatUtil.isProtected(e.model) then return false end
	if e.player and e.player:GetAttribute("RoundFrozen") then return false end
	return true
end
-- walk point toward `to`, pulled back until there is ground under it AND EDGE studs past it (never walks itself off the rim)
local function safeWalkPoint(from, to, rp)
	local d = Vector3.new(to.X - from.X, 0, to.Z - from.Z)
	if d.Magnitude < 0.5 then return from end
	local dir = d.Unit
	for _, f in ipairs({ 1, 0.75, 0.5, 0.25 }) do
		local p = from + d * f
		local g1 = groundAt(Vector3.new(p.X, from.Y, p.Z), rp, 9)
		local q = p + dir * V2.EDGE
		local g2 = groundAt(Vector3.new(q.X, from.Y, q.Z), rp, 9)
		if g1 and g2 and math.abs(g1.Position.Y - g2.Position.Y) < 2 and g1.Position.Y > 2 then return Vector3.new(p.X, from.Y, p.Z) end
	end
	return nil
end
local function v2crumble(sk)
	if not sk or not sk.Parent then return end
	v2targets[sk] = nil
	local r = sk:FindFirstChild("HumanoidRootPart")
	local pos = r and r.Position or sk:GetPivot().Position
	v2fx("crumble", nil, pos, pos.Y > -10)
	sk:Destroy()
end
local function v2anims(hum)
	local an = hum:FindFirstChildOfClass("Animator")
	if not an then
		an = Instance.new("Animator")
		an.Parent = hum
	end
	local T = {}
	for k, id in pairs(V2ANIM) do
		local ok, tr = pcall(function() local a = Instance.new("Animation") a.AnimationId = id return an:LoadAnimation(a) end)
		if ok and tr then
			tr.Priority = (k == "idle") and Enum.AnimationPriority.Idle or (k == "hold") and Enum.AnimationPriority.Action
				or (k == "slash1" or k == "slash2") and Enum.AnimationPriority.Action2 or Enum.AnimationPriority.Movement
			tr.Looped = (k == "idle" or k == "walk" or k == "hold" or k == "fall")
			T[k] = tr
		end
	end
	return T
end
local function v2base(T, st, name)
	if st.anim == name then return end
	st.anim = name
	for k, t in pairs(T) do if (k == "idle" or k == "walk" or k == "jump" or k == "fall") and k ~= name and t.IsPlaying then t:Stop(0.15) end end
	if T[name] then T[name]:Play(0.15) end
end
local function raiseV2(player)
	local char = player.Character
	local hrp = char and char:FindFirstChild("HumanoidRootPart")
	if not hrp then return nil end
	local sk = buildV2Template():Clone()
	sk.Name = "Skeleton"
	sk:SetAttribute("NecroV2", true)
	sk:SetAttribute("OwnerId", player.UserId)
	local rp0 = skelParams(sk, player)
	local look = Vector3.new(hrp.CFrame.LookVector.X, 0, hrp.CFrame.LookVector.Z)
	look = look.Magnitude > 0.1 and look.Unit or Vector3.new(0, 0, -1)
	local spot
	for _, off in ipairs({ look * 5 + Vector3.new(math.random(-2, 2), 0, math.random(-2, 2)), look * 3, -look * 3, Vector3.new(3, 0, 0), Vector3.new(-3, 0, 0), Vector3.new() }) do
		local g = groundAt(hrp.Position + off, rp0, 10)
		if g and math.abs(g.Position.Y - (hrp.Position.Y - 3)) < 3 then
			local q = g.Position + look * V2.EDGE -- not right on the rim
			local g2 = groundAt(Vector3.new(q.X, g.Position.Y + 1, q.Z), rp0, 4)
			if g2 or off.Magnitude < 0.1 then spot = g.Position break end
		end
	end
	if not spot then
		local g = groundAt(hrp.Position, rp0, 80)
		local gn = g and string.lower(g.Instance.Name) or ""
		if g and g.Position.Y > 1 and not string.find(gn, "water", 1, true) and gn ~= "killplane" then spot = g.Position else sk:Destroy() return nil end
	end
	local _, size = sk:GetBoundingBox()
	local h = size.Y
	local standCF = CFrame.lookAt(spot + Vector3.new(0, h / 2 + 0.05, 0), spot + Vector3.new(0, h / 2 + 0.05, 0) + look)
	local sHrp = sk:FindFirstChild("HumanoidRootPart")
	local hum = sk:FindFirstChildOfClass("Humanoid")
	if not (sHrp and hum) then sk:Destroy() return nil end
	hum.WalkSpeed = V2.SPEED hum.JumpPower = 50 -- ScaleTo(0.65) also scales these (the real client showed walk 11); set them back
	sHrp.Anchored = true
	local below = standCF * CFrame.new(0, -h - 0.4, 0)
	sk:PivotTo(below)
	sk.Parent = workspace
	v2fx("rise", sk, spot, { crack = V2.CRACK_T, rise = V2.RISE_T, look = look })
	-- crack, then claw up out of the ground with a wobble (anchored, so nobody's physics fights it)
	task.spawn(function()
		task.wait(V2.CRACK_T)
		local t0 = os.clock()
		while sk.Parent do
			local u = math.clamp((os.clock() - t0) / V2.RISE_T, 0, 1)
			local e = 1 - (1 - u) ^ 3 + math.sin(u * math.pi) * 0.12 -- ease out with a little overshoot
			local wob = CFrame.Angles(math.rad(math.sin(u * 18) * 9 * (1 - u)), 0, math.rad(math.cos(u * 15) * 7 * (1 - u)))
			sk:PivotTo(below:Lerp(standCF, math.min(e, 1.04)) * wob)
			if u >= 1 then break end
			RunService.Heartbeat:Wait()
		end
		if not sk.Parent then return end
		sk:PivotTo(standCF)
		sHrp.Anchored = false
		pcall(function() sHrp:SetNetworkOwner(nil) end)
		v2fx("risen", sk, spot)
	end)
	-- the brain
	task.spawn(function()
		task.wait(V2.CRACK_T + V2.RISE_T + 0.1 + math.random() * 0.1)
		if not sk.Parent then return end
		local T = v2anims(hum)
		local ast = {}
		if T.hold then T.hold:Play(0.2) end
		v2base(T, ast, "idle")
		hum.Running:Connect(function(speed) if sk:GetAttribute("Leaping") then return end if speed > 1 then v2base(T, ast, "walk") else v2base(T, ast, "idle") end end)
		local born = os.clock()
		local nextLeap = os.clock() + 0.8
		local lastSwing = 0
		local swingN = 0
		local target, retargetAt = nil, 0
		local rp, rpAt = nil, 0
		local lastPos, stuckT = sHrp.Position, 0
		local walking = false
		while sk.Parent and os.clock() - born < V2.LIFE do
			task.wait(V2.TICK)
			if not sk.Parent or not sHrp.Parent then break end
			do local W = rawget(_G, "SOPWorldClock") if W and W.stopped() then born += V2.TICK continue end end -- Chronos freeze holds them (and their clock)
			if hum.Health <= 0 then break end
			if not player.Parent or player:GetAttribute("InRound") ~= true then break end
			if sHrp.Position.Y < 1 then break end -- in the sea
			if sk:GetAttribute("Leaping") then continue end
			local now = os.clock()
			if not rp or now - rpAt > 1 then rp = skelParams(sk, player) rpAt = now end
			-- pick / keep a target
			if now >= retargetAt or not (target and v2valid(target)) then
				retargetAt = now + V2.RETARGET
				local best, bestS = nil, math.huge
				local curS = math.huge
				local myG0 = groundAt(sHrp.Position, rp, 8)
				local myPillar = myG0 and arenaModelOf(myG0.Instance)
				if CombatUtil then
					for _, e in ipairs(CombatUtil.getTargets(player.Character)) do
						if v2valid(e) then
							local d = (e.root.Position - sHrp.Position).Magnitude
							if d <= V2.LEAP_RANGE + 10 then
								local eg = groundAt(e.root.Position, rp, 14)
								local s = d + pileOn(e.model, sk) * V2.PILE
								if myPillar and eg and arenaModelOf(eg.Instance) == myPillar then s -= V2.SAME_PILLAR end
								if not eg then s += 60 end -- in the air / over the sea: not worth it yet
								if target and e.model == target.model then curS = s end
								if s < bestS then best, bestS = e, s end
							end
						end
					end
				end
				if best and target and best.model ~= target.model and curS < math.huge and bestS > curS - V2.SWITCH_BY then best = target end
				target = best
				v2targets[sk] = target and target.model or nil
			end
			-- stuck = a hop
			local moved = (sHrp.Position - lastPos).Magnitude
			lastPos = sHrp.Position
			if walking and moved < 0.25 then stuckT += V2.TICK else stuckT = 0 end
			if stuckT >= 1.2 then stuckT = 0 hum.Jump = true end
			if target then
				local troot = target.root
				local myG = groundAt(sHrp.Position, rp, 8)
				local theirG = groundAt(troot.Position, rp, 14)
				local samePillar = myG and theirG and arenaModelOf(myG.Instance) ~= nil and arenaModelOf(myG.Instance) == arenaModelOf(theirG.Instance)
				local dist = (troot.Position - sHrp.Position).Magnitude
				if samePillar or (myG and theirG and math.abs(myG.Position.Y - theirG.Position.Y) < 4 and dist < 30) then
					local wp = safeWalkPoint(sHrp.Position, troot.Position, rp)
					if wp and (wp - sHrp.Position).Magnitude > 1 then hum:MoveTo(wp) walking = true else hum:MoveTo(sHrp.Position) walking = false end
					if dist <= V2.SWING_R and now - lastSwing >= V2.SWING_CD then
						lastSwing = now
						swingN += 1
						sk:SetAttribute("Swing", swingN)
						local tr = (swingN % 2 == 1) and T.slash1 or T.slash2
						if tr then tr:Play(0.05, 1, 1.15) end
						v2fx("swing", sk, sHrp.Position)
						local tgt = target
						task.delay(V2.WINDUP, function()
							if not sk.Parent or not sHrp.Parent or hum.Health <= 0 or not v2valid(tgt) then return end
							do local W = rawget(_G, "SOPWorldClock") if W and W.stopped() then return end end
							if (tgt.root.Position - sHrp.Position).Magnitude <= V2.SWING_R + 1.5 then
								if knock(player, tgt.model, tgt.root, sHrp.Position, V2.SWING_POWER, V2.SWING_UP) then
									sk:SetAttribute("Hits", (sk:GetAttribute("Hits") or 0) + 1)
									v2fx("hit", sk, tgt.root.Position)
									retargetAt = 0
								end
							end
						end)
					end
				elseif myG and theirG and now >= nextLeap and dist <= V2.LEAP_RANGE then
					nextLeap = now + V2.LEAP_CD
					hum:MoveTo(sHrp.Position) walking = false
					v2base(T, ast, "jump")
					local ok, err = pcall(boneLeap, player, sk, sHrp, hum, target)
					if not ok then warn("[Necromancer] v2 leap: " .. tostring(err)) if sHrp.Parent then sHrp.Anchored = false end sk:SetAttribute("Leaping", nil) end
					v2base(T, ast, "idle")
				elseif myG then
					-- wait at our own rim, facing them (a step short of the edge)
					local wp = safeWalkPoint(sHrp.Position, troot.Position, rp)
					if wp and (wp - sHrp.Position).Magnitude > 2 then hum:MoveTo(wp) walking = true else hum:MoveTo(sHrp.Position) walking = false end
				end
			else
				-- nobody to chase: stay near the Necromancer on this pillar
				local myHrp = player.Character and player.Character:FindFirstChild("HumanoidRootPart")
				if myHrp and (myHrp.Position - sHrp.Position).Magnitude > 12 then
					local wp = safeWalkPoint(sHrp.Position, myHrp.Position + Vector3.new(math.random(-6, 6), 0, math.random(-6, 6)), rp)
					if wp then hum:MoveTo(wp) walking = true end
				else walking = false end
			end
		end
		v2crumble(sk)
	end)
	return sk
end

local function necroRaise(player)
	if player:GetAttribute("CurrentKit") ~= KIT then return false end
	local charges = player:GetAttribute("SkeletonCharges") or 0
	if charges <= 0 then return false, "No skeletons left to raise!" end -- (Cline, v592) say why
	local data = skellies[player]
	if not data then data = { models = {} } skellies[player] = data end
	-- v45: prune destroyed / dead skeletons so they stop counting against the cap
	for i = #data.models, 1, -1 do
		local m = data.models[i]
		local h = m and m.Parent and m:FindFirstChildOfClass("Humanoid")
		if not h or h.Health <= 0 then table.remove(data.models, i) end
	end
	if #data.models >= (v2on() and V2.MAX_ALIVE or MAX_SKELETONS) then return false, "Too many skeletons out!" end -- (Cline, v592)
	local sk
	if v2on() then sk = raiseV2(player) else sk = raiseSkeleton(player) end -- NecroV2 switch
	if not sk then return false, "No ground here to raise from!" end -- (Cline, v592)
	pcall(function() -- SOP nextpass: the Necromancer's raise-the-dead animation
		local h = player.Character and player.Character:FindFirstChildOfClass("Humanoid")
		local an = h and h:FindFirstChildOfClass("Animator")
		if an and NECRO_CAST ~= "rbxassetid://0" then
			local A = Instance.new("Animation") A.AnimationId = NECRO_CAST
			local t = an:LoadAnimation(A) t.Priority = Enum.AnimationPriority.Action t:Play(0.05, 1, N11A and 1 or 1.2) -- v513: 1.2x, arms up as the skeleton breaks the ground
		end
	end)
	table.insert(data.models, sk)
	player:SetAttribute("SkeletonCharges", charges - 1)
	return true
end

-- expose to KitAbilityHandler via a BindableFunction
local bf = Instance.new("BindableFunction")
bf.Name = "RaiseSkeleton"
bf.OnInvoke = function(player)
	return necroRaise(player)
end
bf.Parent = script

-- gain a charge whenever any player dies in a round
Players.PlayerAdded:Connect(function(player)
	player:SetAttribute("SkeletonCharges", v2on() and V2.START or START_CHARGES)
end)
for _, p in ipairs(Players:GetPlayers()) do
	p:SetAttribute("SkeletonCharges", v2on() and V2.START or START_CHARGES)
end

-- grant a charge to every Necromancer in the round (one death = +1 each, max MAX_CHARGES)
local function grantDeathCharge()
	for _, other in ipairs(Players:GetPlayers()) do
		if other:GetAttribute("CurrentKit") == KIT and other:GetAttribute("InRound") then
			local c = other:GetAttribute("SkeletonCharges") or 0
			other:SetAttribute("SkeletonCharges", math.min(v2on() and V2.MAX_CHARGES or MAX_CHARGES, c + 1))
		end
	end
end

-- v67 (the owner OK'd 3:27 PM Oct 10, "#5"): a bot going out counts exactly like a player death. RoundSystem fires this
-- once per bot when it removes the bot from the round (bots fill empty pillars and should count like players).
local botOut = Instance.new("BindableEvent")
botOut.Name = "BotEliminated"
botOut.Event:Connect(function() grantDeathCharge() end)
botOut.Parent = script

-- v91 (the owner OK'd 4:50 PM Oct 11, "fix both of them"): only the death of ANOTHER fighter who was in the running round
-- (on the arena) gives a charge. A friend resetting in the lobby, a reset outside a round, or the Necromancer's own death
-- gives nothing. Bots still count through BotEliminated above. Charge amount, cap and everything else unchanged.
-- RoundSystem may take the dead player out of the round (InRound = false) in the same frame as the death, so a player
-- who left the round within the last moment still counts as "in the round".
local roundOutAt = setmetatable({}, { __mode = "k" }) -- [player] = os.clock() when their InRound last went from true to false (bug sweep Nov 10: weak keys, so a player who left is not kept in memory)
local function watchInRound(player)
	local was = player:GetAttribute("InRound") == true
	player:GetAttributeChangedSignal("InRound"):Connect(function()
		local now = player:GetAttribute("InRound") == true
		if was and not now then roundOutAt[player] = os.clock() end
		was = now
	end)
end
local function wasInRound(victim)
	if victim:GetAttribute("InRound") == true then return true end
	local t = roundOutAt[victim]
	return t ~= nil and os.clock() - t <= 1.5
end
local function grantFromDeathOf(victim)
	for _, other in ipairs(Players:GetPlayers()) do
		if other ~= victim and other:GetAttribute("CurrentKit") == KIT and other:GetAttribute("InRound") then
			local c = other:GetAttribute("SkeletonCharges") or 0
			other:SetAttribute("SkeletonCharges", math.min(v2on() and V2.MAX_CHARGES or MAX_CHARGES, c + 1))
		end
	end
end

-- hook deaths via Humanoid.Died on each character
local function hookChar(player, char)
	local hum = char:WaitForChild("Humanoid", 5)
	if not hum then return end
	hum.Died:Connect(function()
		local inNow = player:GetAttribute("InRound") == true
		task.wait(0.1) -- let RoundSystem's own death handling (InRound -> false) land first, whichever order they run in
		if player.Parent and (inNow or wasInRound(player)) then grantFromDeathOf(player) end
	end)
end
Players.PlayerAdded:Connect(function(p) watchInRound(p) p.CharacterAdded:Connect(function(c) hookChar(p, c) end) if p.Character then hookChar(p, p.Character) end end)
for _, p in ipairs(Players:GetPlayers()) do
	watchInRound(p)
	p.CharacterAdded:Connect(function(c) hookChar(p, c) end)
	if p.Character then hookChar(p, p.Character) end
end

-- reset charges + clear skeletons at round start
local RoundStateEvent = game.ServerScriptService:FindFirstChild("RoundStateEvent")
if RoundStateEvent then
	RoundStateEvent.Event:Connect(function(state)
		if state == "RoundStart" then
			for _, data in pairs(skellies) do -- NecroV2: nothing left over from the last round
				for _, m in ipairs(data.models) do if m and m.Parent and m:GetAttribute("NecroV2") then v2crumble(m) end end
			end
			for _, player in ipairs(Players:GetPlayers()) do
				player:SetAttribute("SkeletonCharges", v2on() and V2.START or START_CHARGES)
			end
		elseif state == "Intermission" then
			for _, data in pairs(skellies) do
				for _, m in ipairs(data.models) do if m and m.Parent then if m:GetAttribute("NecroV2") then v2crumble(m) else m:Destroy() end end end
				data.models = {}
			end
		end
	end)
end
Players.PlayerRemoving:Connect(function(player) local d0 = skellies[player] if d0 then for _, m in ipairs(d0.models) do if m and m.Parent and m:GetAttribute("NecroV2") then v2crumble(m) end end end skellies[player] = nil roundOutAt[player] = nil end)

_G.SOPNecro = { raise = raiseSkeleton, raiseV2 = raiseV2, v2on = v2on, V2 = V2, boneLeap = boneLeap, clearArc = clearArc, SKEL = SKEL, raisePress = necroRaise, v2targets = v2targets, crumble = v2crumble } -- harness / live-smoke handle
print("[Necromancer] Ready")
````
