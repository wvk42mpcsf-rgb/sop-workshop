-- ItemFXNov11Client (assistant, Nov 11 2026, SOP Test): held-item feel for the five Nov 11 item models (Soap Bar, Hover Board,
-- Decoy Duck, Bridge Roll, Rolling Log), for every player's hands, drawn on each client:
--   * equip / pick up: the model pops into the hand with a squash-and-stretch and a few sparkles in the item's colour;
--   * held: a small idle bob + sway (an engine tween on the model's own weld, nothing runs per frame);
--   * put away: everything back exactly as it was.
-- Behind ReplicatedStorage.ItemFXNov11 (BoolValue; false = nothing here runs). LOOK ONLY: the Handle, Grip, hitboxes and
-- every item stat are untouched (only the welded look-mesh N11Mesh moves, by a few hundredths of a stud).
local Players = game:GetService("Players")
local RS = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")
local IS = RS:WaitForChild("ItemSystem")
local flag = RS:WaitForChild("ItemFXNov11", 30)
if not flag then return end
local N11
local function lib()
	if N11 == nil then
		local m = IS:WaitForChild("ItemFXNov11", 10)
		local ok, r = pcall(require, m)
		N11 = (ok and type(r) == "table") and r or false
	end
	return N11 or nil
end
local C = Color3.fromRGB
local ITEMS = {
	["Soap Bar"] = { col = C(170, 236, 242), bob = 0.07, sway = 5, per = 0.85 },
	["Hover Board"] = { col = C(54, 214, 231), bob = 0.06, sway = 3, per = 1.0 },
	["Decoy Duck"] = { col = C(255, 207, 46), bob = 0.08, sway = 6, per = 0.75 },
	["Bridge Roll"] = { col = C(236, 206, 152), bob = 0.06, sway = 4, per = 0.95 },
	["Rolling Log"] = { col = C(176, 120, 72), bob = 0.06, sway = 4, per = 0.95 },
}
local held = setmetatable({}, { __mode = "k" }) -- [tool] = state
local function restore(tool)
	local st = held[tool]
	if not st then return end
	held[tool] = nil
	for _, x in ipairs(st.tweens) do pcall(function() x:Cancel() end) end
	if st.weld and st.weld.Parent then st.weld.C0 = st.c0 end
	if st.mesh and st.mesh.Parent then st.mesh.Size = st.size end
end
local function onEquip(tool, char)
	if not flag.Value then return end
	local cfg = ITEMS[tool.Name]
	if not cfg or held[tool] then return end
	local mesh = tool:FindFirstChild("N11Mesh")
	local weld = mesh and mesh:FindFirstChild("ModelWeld")
	if not (mesh and mesh:IsA("BasePart") and weld and weld:IsA("Weld")) then return end
	local st = { mesh = mesh, weld = weld, c0 = weld.C0, size = mesh.Size, tweens = {} }
	held[tool] = st
	-- pop in: small -> overshoot -> settle
	mesh.Size = st.size * 0.5
	local pop = TweenService:Create(mesh, TweenInfo.new(0.32, Enum.EasingStyle.Back, Enum.EasingDirection.Out, 0, false, 0), { Size = st.size })
	pop:Play()
	table.insert(st.tweens, pop)
	local N = lib()
	if N and N.sparkles then
		task.defer(function() if mesh.Parent then pcall(N.sparkles, mesh.Position, cfg.col, 4, 0.8) end end)
	end
	-- idle: a gentle bob + sway on the look-mesh's own weld (engine tween, loops until put away)
	task.delay(0.34, function()
		if held[tool] ~= st or not weld.Parent then return end
		local a11 = game:GetService("ReplicatedStorage"):FindFirstChild("AnimsNov11") -- (assistant, Nov 11) with the keyframed item anims on,
		if a11 and a11:IsA("BoolValue") and a11.Value then return end -- the hand-keyed hold carries the motion, so no tween bob on top
		local idle = TweenService:Create(weld, TweenInfo.new(cfg.per, Enum.EasingStyle.Sine, Enum.EasingDirection.InOut, -1, true),
			{ C0 = st.c0 * CFrame.new(0, cfg.bob, 0) * CFrame.Angles(0, 0, math.rad(cfg.sway)) })
		idle:Play()
		table.insert(st.tweens, idle)
	end)
end
local function watchChar(char)
	if not char then return end
	char.ChildAdded:Connect(function(c)
		if c:IsA("Tool") and ITEMS[c.Name] then task.defer(onEquip, c, char) end
	end)
	char.ChildRemoved:Connect(function(c)
		if c:IsA("Tool") and held[c] then restore(c) end
	end)
	for _, c in ipairs(char:GetChildren()) do if c:IsA("Tool") and ITEMS[c.Name] then task.defer(onEquip, c, char) end end
end
local function watchPlayer(p)
	p.CharacterAdded:Connect(watchChar)
	if p.Character then watchChar(p.Character) end
end
Players.PlayerAdded:Connect(watchPlayer)
for _, p in ipairs(Players:GetPlayers()) do watchPlayer(p) end
flag.Changed:Connect(function()
	if not flag.Value then for t in pairs(held) do restore(t) end end
end)
print("[ItemFXNov11Client] ready")
