-- SOPAudioExtras (StarterPlayerScripts, LocalScript) - assistant, v288, Oct 15 2026. CLIENT presentation only.
-- The v287 sound pass leftovers, through ReplicatedStorage.SOPAudio's mix (SOP_SFX / SOP_UI follow the Settings sliders):
--  * TOASTS: every little pop-up toast (a GuiObject named "Toast": the Shop family's SopUI toast, ShopView's, the item
--    "used up" toast) gives a soft notification tone when it appears or its message changes. Nothing in those scripts is
--    edited; this only watches the toast frames. Purchase toasts stay quiet (the v287 purchase chime already plays).
--    UI Sounds off = no toast tone (SOPAudio's UI kind obeys it).
--  * FOOTSTEPS: Roblox's default plastic "Running" loop is muted on every player's character and replaced by real steps:
--    one stone (or wood, on wood floors) footstep per stride, stride length follows speed, random pick from 6 / 4 takes
--    with no immediate repeat, +-7 % pitch, 3D on the character (other players within 70 studs). No step in the air, in
--    water, swimming or climbing. Sounds go to SOP_SFX.
-- ROLLBACK: StarterPlayerScripts.SOPAudioExtras.Disabled = true (the default running sound returns on the next spawn).
local Players = game:GetService("Players")
local RS = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local Workspace = game:GetService("Workspace")
local MPS = game:GetService("MarketplaceService")

local player = Players.LocalPlayer
local okA, A = pcall(function() return require(RS:WaitForChild("SOPAudio", 20)) end)
if not okA or type(A) ~= "table" then return end

local X = {}
-- all ids verified loadable live on SOP Test (w/v288/sndcheck288b.json): YuvoNet / Roblox licensed SFX library
X.NOTIFY = "rbxassetid://17208372272" -- "Roblox GUI - Notification Low" (Roblox), same id as SOPAudio.LIB.Notify
X.STONE = { 133325104274958, 93803555891980, 85682518019906, 80346333847986, 140594308250996, 82615619091463 } -- Stone Footstep 1-6
X.WOOD = { 121617932377026, 115817643566886, 83590661139010, 81644808425479 } -- Wood Footstep 2-5
X.STEP_PITCH = 0.07 -- +-7 %
X.STEP_VOL_SELF, X.STEP_VOL_OTHER = 0.32, 0.22
X.OTHER_RANGE = 70
X.WOOD_MATS = { [Enum.Material.Wood] = true, [Enum.Material.WoodPlanks] = true }
X.SOFT_MATS = { [Enum.Material.Grass] = true, [Enum.Material.LeafyGrass] = true, [Enum.Material.Sand] = true,
	[Enum.Material.Snow] = true, [Enum.Material.Ground] = true, [Enum.Material.Mud] = true, [Enum.Material.Fabric] = true }
function X.stride(speed) return math.clamp(3.2 + speed * 0.17, 3.6, 9.5) end -- 16 studs/s -> 5.9 studs = ~2.7 steps/s

-- ===================== toasts =====================
local lastToast, lastBuy = 0, 0
local function bought() lastBuy = os.clock() end
pcall(function() MPS.PromptProductPurchaseFinished:Connect(function(uid, _, ok) if ok and uid == player.UserId then bought() end end) end)
pcall(function() MPS.PromptGamePassPurchaseFinished:Connect(function(p, _, ok) if ok and p == player then bought() end end) end)
pcall(function() MPS.PromptPurchaseFinished:Connect(function(p, _, ok) if ok and p == player then bought() end end) end)
local function toastText(t)
	for _, d in ipairs(t:GetDescendants()) do
		if d:IsA("TextLabel") and d.Text ~= "" then return d.Text end
	end
	return ""
end
-- Nov 10 (assistant, overnight SFX pass): a toast that says NO (a refused item / blessing press, "Not enough cash!", the Luck Orb
-- still recharging / already waiting / waking up) gets a soft low "nope" instead of the bright notify tone. Same throttle,
-- same UI Sounds switch. Every other toast is unchanged.
X.DENY_WORDS = { "^not enough", "recharging", "already waiting", "waking up", "cooling down", "hasn't started", "work in a round",
	"frozen in time", "already active", "backpack full" }
function X.isDeny(t, msg)
	if t:FindFirstAncestor("SOPDenyToast") then return true end
	local m = string.lower(msg or "")
	for _, w in ipairs(X.DENY_WORDS) do if string.find(m, w) then return true end end
	return false
end
_G.SOPAudioExtras = X -- (test handle, Nov 10)
function X.toastTone(t)
	if os.clock() - lastToast < 0.25 then return end
	local msg = toastText(t)
	if msg == "" then return end
	if os.clock() - lastBuy < 1.5 or string.sub(msg, 1, 9) == "Purchased" then return end
	lastToast = os.clock()
	if X.isDeny(t, msg) then
		X.lastTone = "deny"
		A.play("Beep", { kind = "UI", vol = 0.2, speed = 0.62, var = 0 })
		A.play("Click", { kind = "UI", vol = 0.22, speed = 0.72, var = 0 })
		return
	end
	X.lastTone = "notify"
	A.play(X.NOTIFY, { kind = "UI", vol = 0.3, var = 0.03, fade = { 0.9, 0.4 } })
end
local hooked = setmetatable({}, { __mode = "k" })
local function hookToast(t)
	if hooked[t] or not t:IsA("GuiObject") then return end
	hooked[t] = true
	t:GetPropertyChangedSignal("Visible"):Connect(function()
		if t.Visible then task.defer(X.toastTone, t) end
	end)
	local function hookLabel(d)
		if d:IsA("TextLabel") then
			d:GetPropertyChangedSignal("Text"):Connect(function()
				if t.Visible and t:IsDescendantOf(player) then task.defer(X.toastTone, t) end
			end)
		end
	end
	for _, d in ipairs(t:GetDescendants()) do hookLabel(d) end
	t.DescendantAdded:Connect(hookLabel)
end
local pg = player:WaitForChild("PlayerGui")
for _, d in ipairs(pg:GetDescendants()) do if d.Name == "Toast" then hookToast(d) end end
pg.DescendantAdded:Connect(function(d) if d.Name == "Toast" then hookToast(d) end end)

-- ===================== footsteps =====================
local rng = Random.new()
local function muteRunning(s)
	if not s:IsA("Sound") or s.Name ~= "Running" then return end
	s.Volume = 0
	s:GetPropertyChangedSignal("Volume"):Connect(function() if s.Volume ~= 0 then s.Volume = 0 end end)
end
local chars = {} -- [character] = { hum, root, acc, last, self }
local function hookChar(p, char)
	local hum = char:WaitForChild("Humanoid", 10)
	local root = char:WaitForChild("HumanoidRootPart", 10)
	if not (hum and root) or not char.Parent then return end
	for _, c in ipairs(root:GetChildren()) do muteRunning(c) end
	root.ChildAdded:Connect(muteRunning)
	chars[char] = { hum = hum, root = root, acc = 0, last = 0, self = (p == player) }
	char.AncestryChanged:Connect(function(_, parent) if not parent then chars[char] = nil end end)
end
local function hookPlayer(p)
	if p.Character then task.spawn(hookChar, p, p.Character) end
	p.CharacterAdded:Connect(function(c) hookChar(p, c) end)
end
for _, p in ipairs(Players:GetPlayers()) do hookPlayer(p) end
Players.PlayerAdded:Connect(hookPlayer)
-- v292 (bug lab): bots (Workspace.Bots, attribute IsBot) had no footsteps at all; they now get the same steps as other
-- players (same range limit, same volume). They have no "Running" sound of their own, so nothing else changes.
task.spawn(function()
	local bots = Workspace:WaitForChild("Bots", 30)
	if not bots then return end
	local function hookBot(m)
		if m:IsA("Model") and m:GetAttribute("IsBot") == true and not chars[m] then task.spawn(hookChar, nil, m) end
	end
	for _, m in ipairs(bots:GetChildren()) do hookBot(m) end
	bots.ChildAdded:Connect(hookBot)
end)

local GROUNDED = { [Enum.HumanoidStateType.Running] = true, [Enum.HumanoidStateType.RunningNoPhysics] = true }
local rayParams = nil
function X.floor(st, char)
	if not rayParams then
		rayParams = RaycastParams.new()
		rayParams.FilterType = Enum.RaycastFilterType.Exclude
		rayParams.IgnoreWater = false
	end
	local root = st.root
	local down = st.hum.HipHeight + root.Size.Y / 2 + 1.6
	rayParams.FilterDescendantsInstances = { char }
	local hit = Workspace:Raycast(root.Position, Vector3.new(0, -down, 0), rayParams)
	return hit and hit.Material or nil
end
function X.step(st, char)
	local mat = X.floor(st, char)
	if not mat or mat == Enum.Material.Water or mat == Enum.Material.Air then return false end
	local set = X.WOOD_MATS[mat] and X.WOOD or X.STONE
	local i = rng:NextInteger(1, #set)
	if i == st.last then i = i % #set + 1 end
	st.last = i
	local soft = X.SOFT_MATS[mat] == true
	local vol = (st.self and X.STEP_VOL_SELF or X.STEP_VOL_OTHER) * (soft and 0.7 or 1)
	local s = A.play("rbxassetid://" .. set[i], { kind = "SFX", vol = vol, speed = soft and 0.88 or 1, var = X.STEP_PITCH, at = st.root, life = 2 })
	if s then s.RollOffMinDistance = 6 s.RollOffMaxDistance = 60 end
	return true
end
RunService.Heartbeat:Connect(function(dt)
	local cam = Workspace.CurrentCamera
	local camPos = cam and cam.CFrame.Position
	for char, st in pairs(chars) do
		local hum, root = st.hum, st.root
		if not (root.Parent and hum.Parent) or hum.Health <= 0 then st.acc = 0 continue end
		if not st.self and camPos and (root.Position - camPos).Magnitude > X.OTHER_RANGE then st.acc = 0 continue end
		local v = root.AssemblyLinearVelocity
		local speed = Vector3.new(v.X, 0, v.Z).Magnitude
		if speed < 1.5 or math.abs(v.Y) > 6 or not GROUNDED[hum:GetState()] or (st.self and hum.FloorMaterial == Enum.Material.Air) then
			st.acc = math.min(st.acc, X.stride(16) * 0.6) -- the first step after stopping / landing comes a little early
			continue
		end
		st.acc += speed * dt
		local stride = X.stride(speed)
		if st.acc >= stride then
			st.acc -= stride
			X.step(st, char)
		end
	end
end)

