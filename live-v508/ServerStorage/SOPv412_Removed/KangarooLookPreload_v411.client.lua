-- KangarooLookPreload (Tab, SOP v409 + v410 fix, Oct 22 2026 — the owner 4:46 PM "Fix #1 and #2", #2 = "Kangaroo spawns white before his colours load").
-- Why it happened: the Kangaroo rig lives in ServerStorage, so a client has never seen its 8 meshes' colour textures until the
-- morph clone appears in Workspace. Its MeshParts are plain white (Color 1,1,1) under their SurfaceAppearance, so for the
-- ~1 s the textures take to arrive (again at a later round start, once the client has let them go) he showed up WHITE.
-- The fix (look only, client only, nothing about the model changes):
--   1) at join, fetch Kangaroo's textures in the background (ContentProvider:PreloadAsync), so they are usually ready;
--   2) whenever a Kangaroo body appears (anyone's, at any round start), its Skin_ meshes are drawn see-through on THIS
--      client until ContentProvider:PreloadAsync says their textures are loaded (max MAX_HIDE s), then shown at once,
--      with their colours. The server's values are untouched (a local-only Transparency change, restored exactly).
local ContentProvider = game:GetService("ContentProvider")
local RunService = game:GetService("RunService")

local KIT_MARK = "Skin_Joey" -- only the Kangaroo rig has this part (the joey in the pouch)
local HIDE_T = 0.999         -- rendered (so the engine still wants its texture) but invisible
local MAX_HIDE = 2.5         -- s: never keep him hidden longer than this, loaded or not
-- the rig's SurfaceAppearance ColorMaps (7, both legs share one) + the shared RoughnessMap; the v409 test checks this list
-- against ServerStorage.KitRigs.Kangaroo, so a rig update that changes a texture fails the test instead of going stale
local TEXTURES = {
	"rbxassetid://88218493692793",  -- Skin_Head
	"rbxassetid://101408115796368", -- Skin_Torso
	"rbxassetid://104677573822574", -- Skin_Left Arm
	"rbxassetid://128255833603612", -- Skin_Right Arm
	"rbxassetid://119779914166293", -- Skin_Left Leg + Skin_Right Leg
	"rbxassetid://109821759444915", -- Skin_Tail
	"rbxassetid://121558523625536", -- Skin_Joey
	"rbxassetid://70625986062410",  -- RoughnessMap (all 8)
}

-- 1) background warm-up at join
task.spawn(function()
	pcall(function() ContentProvider:PreloadAsync(TEXTURES) end)
end)

local function isSkin(d)
	return d:IsA("MeshPart") and string.sub(d.Name, 1, 5) == "Skin_" and d:FindFirstChildOfClass("SurfaceAppearance") ~= nil
end

local handled = setmetatable({}, { __mode = "k" })
local onModel
-- a body whose parts are still arriving: look again when its joey part lands (for 1 s)
local function watchLate(m)
	local c
	c = m.ChildAdded:Connect(function(ch) if ch.Name == KIT_MARK then c:Disconnect() onModel(m) end end)
	task.delay(1, function() c:Disconnect() end)
end
-- 2) hide a Kangaroo body until its textures are in, then show it
function onModel(m)
	if not m:IsA("Model") or handled[m] then return end
	if not m:FindFirstChild(KIT_MARK) then
		if m:FindFirstChildOfClass("Humanoid") or m:FindFirstChild("HumanoidRootPart") then watchLate(m) end
		return
	end
	handled[m] = true
	local saved = {} -- [part] = the server's Transparency
	local done = false
	local function hide(p)
		if done or saved[p] ~= nil or not isSkin(p) then return end
		saved[p] = p.Transparency
		p.Transparency = HIDE_T
	end
	for _, d in ipairs(m:GetDescendants()) do hide(d) end
	local addConn = m.DescendantAdded:Connect(hide)
	local t0 = os.clock()
	local function show()
		if done then return end
		done = true
		addConn:Disconnect()
		for p, tr in pairs(saved) do
			-- v410: Transparency is stored as a 32-bit float, so it reads back as 0.99900001..., never == 0.999 (in v409 that kept
			-- him see-through for good); compare with a tolerance. Leave it if the server changed it since.
			if p.Parent and math.abs(p.Transparency - HIDE_T) < 1e-4 then p.Transparency = tr end
		end
		m:SetAttribute("SOPLookShownAfter", os.clock() - t0) -- local only: how long this client hid him (the v409 check reads it)
	end
	task.delay(MAX_HIDE, show)
	task.spawn(function()
		local list = {}
		for p in pairs(saved) do
			table.insert(list, p)
			local sa = p:FindFirstChildOfClass("SurfaceAppearance")
			if sa then table.insert(list, sa) end
		end
		pcall(function() ContentProvider:PreloadAsync(list) end)
		pcall(function() ContentProvider:PreloadAsync(TEXTURES) end)
		RunService.RenderStepped:Wait() -- one frame for the loaded textures to reach the renderer
		show()
	end)
end

workspace.ChildAdded:Connect(onModel)
for _, c in ipairs(workspace:GetChildren()) do task.spawn(onModel, c) end
