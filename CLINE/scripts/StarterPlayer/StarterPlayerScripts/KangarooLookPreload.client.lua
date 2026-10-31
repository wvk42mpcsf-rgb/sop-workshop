-- READ-ONLY EXPORT of Survive On Pillars (SOP Test) live v564, 2026-10-30.
-- Instance: StarterPlayer.StarterPlayerScripts.KangarooLookPreload (LocalScript). Editing this file changes nothing in the game.
-- Owner names, user ids and redeem codes are redacted; everything else is the real source.

-- v416 (Tab, Oct 23 2026): the Chronos entries are the new mage avatar's 8 textures.
-- KangarooLookPreload (Tab, SOP v409 + v410 fix, Oct 22 2026 — the owner 4:46 PM "Fix #1 and #2", #2 = "Kangaroo spawns white before his colours load").
-- Why it happened: the Kangaroo rig lives in ServerStorage, so a client has never seen its 8 meshes' colour textures until the
-- morph clone appears in Workspace. Its MeshParts are plain white (Color 1,1,1) under their SurfaceAppearance, so for the
-- ~1 s the textures take to arrive (again at a later round start, once the client has let them go) he showed up WHITE.
-- The fix (look only, client only, nothing about the model changes):
--   1) at join, fetch Kangaroo's textures in the background (ContentProvider:PreloadAsync), so they are usually ready;
--   2) whenever a Kangaroo body appears (anyone's, at any round start), its Skin_ meshes are drawn see-through on THIS
--      client until ContentProvider:PreloadAsync says their textures are loaded (max MAX_HIDE s), then shown at once,
--      with their colours. The server's values are untouched (a local-only Transparency change, restored exactly).
-- v412 (Tab, Oct 22 2026 — the owner 5:16 PM "ok fix it", bug 3 of the sweep): Tank, Sloth, Swimmer and Chronos are built the same
-- way (white MeshParts under a SurfaceAppearance, rig in ServerStorage), so they could flash white too. The same mechanism now covers
-- EVERY textured kit body: any character Model with a Skin_ MeshPart that carries a SurfaceAppearance. On such a body every MeshPart
-- with a SurfaceAppearance (the Skin_ meshes, plus e.g. Chronos's Staff) is hidden until its textures load. For Kangaroo this is the
-- exact same 8 parts as v410. The join warm-up now fetches all five rigs' textures. Nothing about any model changes.
local ContentProvider = game:GetService("ContentProvider")
local RunService = game:GetService("RunService")

local HIDE_T = 0.999         -- rendered (so the engine still wants its texture) but invisible
local MAX_HIDE = 2.5         -- s: never keep him hidden longer than this, loaded or not
-- every texture of the textured kit rigs (SurfaceAppearance colour / normal / metalness / roughness maps). The v412 test checks this
-- list against ServerStorage.KitRigs, so a rig update that changes a texture fails the test instead of going stale.
local TEXTURES = {
	-- Kangaroo (v409 list)
	"rbxassetid://88218493692793",  -- Skin_Head
	"rbxassetid://101408115796368", -- Skin_Torso
	"rbxassetid://104677573822574", -- Skin_Left Arm
	"rbxassetid://128255833603612", -- Skin_Right Arm
	"rbxassetid://119779914166293", -- Skin_Left Leg + Skin_Right Leg
	"rbxassetid://109821759444915", -- Skin_Tail
	"rbxassetid://121558523625536", -- Skin_Joey
	"rbxassetid://70625986062410",  -- RoughnessMap (Kangaroo, Tank, Sloth)
	-- Tank
	"rbxassetid://102087536816683", -- Skin_Head
	"rbxassetid://70706649482635",  -- Skin_Head roughness
	"rbxassetid://116885372833615", -- Skin_Torso
	"rbxassetid://106683681918123", -- Skin_Left Arm
	"rbxassetid://111757629392819", -- Skin_Right Arm
	"rbxassetid://91245573965645",  -- Skin_Left Leg
	"rbxassetid://72011260786444",  -- Skin_Right Leg
	-- Sloth
	"rbxassetid://91845498149103",  -- Skin_Head
	"rbxassetid://140036923246306", -- Skin_Torso + Skin_RightShoe
	"rbxassetid://73467690887942",  -- Skin_Left Arm
	"rbxassetid://123241947156873", -- Skin_Right Arm
	"rbxassetid://114552027304008", -- Skin_Left Leg
	"rbxassetid://117199787575864", -- Skin_Right Leg
	-- Swimmer
	"rbxassetid://109867302226032", -- Skin_Head
	"rbxassetid://125818572646480", -- Skin_Torso
	"rbxassetid://97444030670761",  -- Skin_Left Arm
	"rbxassetid://118456227474936", -- Skin_Right Arm
	"rbxassetid://110847829324136", -- Skin_Left Leg
	"rbxassetid://79168212029928",  -- Skin_Right Leg
	"rbxassetid://79790371405792",  -- RoughnessMap (all 6)
	-- Chronos (v416 mage avatar; the 5 old v390 Chronos textures were dead weight since v414 and are gone)
	"rbxassetid://81544800366763", -- Skin_Head
	"rbxassetid://119161802220934", -- Skin_Torso
	"rbxassetid://80062545738634", -- Skin_Left Arm
	"rbxassetid://96739119282530", -- Skin_Right Arm
	"rbxassetid://114131440759898", -- Skin_Left Leg
	"rbxassetid://75109491293701", -- Skin_Right Leg
	"rbxassetid://100292192148752", -- HourglassBody
	"rbxassetid://116929062709154", -- PocketWatch
}

-- 1) background warm-up at join
task.spawn(function()
	pcall(function() ContentProvider:PreloadAsync(TEXTURES) end)
end)

-- a part whose look comes only from a texture (v412: any MeshPart with a SurfaceAppearance on a kit body, e.g. Chronos's Staff)
local function isTextured(d)
	return d:IsA("MeshPart") and d:FindFirstChildOfClass("SurfaceAppearance") ~= nil
end
-- a kit-rig skin mesh: marks the body as a textured kit body (all five textured rigs name their skins Skin_<part>)
local function isSkin(d)
	return isTextured(d) and string.sub(d.Name, 1, 5) == "Skin_"
end
local function isKitBody(m)
	for _, c in ipairs(m:GetChildren()) do if isSkin(c) then return true end end
	return false
end

local handled = setmetatable({}, { __mode = "k" })
local onModel
-- a body whose parts are still arriving: look again when its first skin mesh lands (for 1 s)
local function watchLate(m)
	local c
	c = m.ChildAdded:Connect(function(ch) if isSkin(ch) then c:Disconnect() onModel(m) end end)
	task.delay(1, function() c:Disconnect() end)
end
-- 2) hide a textured kit body (Kangaroo, Tank, Sloth, Swimmer, Chronos) until its textures are in, then show it
function onModel(m)
	if not m:IsA("Model") or handled[m] then return end
	if not isKitBody(m) then
		if m:FindFirstChildOfClass("Humanoid") or m:FindFirstChild("HumanoidRootPart") then watchLate(m) end
		return
	end
	handled[m] = true
	local saved = {} -- [part] = the server's Transparency
	local done = false
	local function hide(p)
		if done or saved[p] ~= nil or not isTextured(p) then return end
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
