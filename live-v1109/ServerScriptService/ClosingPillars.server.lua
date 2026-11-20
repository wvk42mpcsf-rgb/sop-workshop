-- ClosingPillars (assistant, Nov 4 2026) — ON BY DEFAULT (the owner, Nov 4 10:04 PM: it shouldn't need a toggle; items stay every 10 s).
-- the owner (10:56 PM Nov 3): the core loop is boring because players can't reach each other's pillars and sit waiting for
-- items. Idea he approved: the pillars close in during a round, plus an item every 5 s instead of 10 (try it out).
-- Toggle: ReplicatedStorage.ClosingPillars (BoolValue, default TRUE - every round starts with pillars closing).
-- Chat "/closing off" remains as an escape hatch (only the game's creator and the test alt test-alt can flip it);
-- it takes effect at the next round start, and off mid-round stops the pillars where they are.
-- What happens when it is on, per round (v2, Nov 4 retune after the owner's 7:45/7:48 AM feedback: "way too fast", "too much",
-- "why didn't the red one close in", "every 15 seconds the pillars should move just a little ... smoother ... no player
-- should actually fall off"):
--   From CONFIG.FIRST_STEP_AT s, every CONFIG.STEP_INTERVAL s, EVERY outer pillar still standing takes one small step
--   (CONFIG.STEP_STUDS) toward the middle, eased (sine in-out over CONFIG.TWEEN_TIME s, top speed ~3.5 studs/s). All 12 move
--   the same distance at the same time, so the ring shrinks evenly (the v1 plus-grid held the 4 axis pillars back — the red
--   and blue ones — which is why the red one barely moved). Steps stop when the closest two pillars are CONFIG.MIN_GAP
--   studs apart (edge to edge); the last step is shortened to land exactly there. Every path is checked at start-up.
--   Pillars on the X/Z axes go straight in; the 8 others go in along a line blended CONFIG.DIAGONAL_BLEND of the way from
--   straight-in toward their quadrant's diagonal, which keeps every neighbour gap shrinking evenly instead of two corners
--   meeting early (with straight-in only, corner pairs hit the minimum after ~15 studs and the rest could not move).
--   Items: RoundSystem still gives its item every 10 s (untouched). The optional extra halfway give (same tools, same
--   uniform pick, same cap, same "You got an item!") exists below but is DISABLED while CONFIG.EXTRA_ITEMS is false.
--   Pillars go back to their original spots at intermission. Collapsed pillars (PillarCollapse) stay down until its reset.
-- How it stays compatible with the locked scripts (none edited):
--   * PillarCollapse moves pillars with PivotTo(home * offset). We move the parts but keep each model's WorldPivot at its
--     original home, so its shake/sink/reset are applied relative to where the pillar is now.
--   * PillarCrumbling (client) jitters PlatformCover around its OriginalPos attribute: we keep that attribute current.
--   * Players are carried by ClosingPillarsClient (client) which also renders the slide smoothly every frame; bots are
--     carried here (their move target is shifted too), and BotAI's cached pillar centres are kept current.
-- ROLLBACK: delete this script, StarterPlayer.StarterPlayerScripts.ClosingPillarsClient and ReplicatedStorage.ClosingPillars.
local Players = game:GetService("Players")
local RS = game:GetService("ReplicatedStorage")
local SS = game:GetService("ServerStorage")
local SSS = game:GetService("ServerScriptService")
local RunService = game:GetService("RunService")
local Workspace = game:GetService("Workspace")

local CREATOR_ID = 0 --[[ID]]
local ALLOW_NAMES = { test-alt = true }
-- ===== CONFIG: every tuning number lives here =====
local CONFIG = {
	FIRST_STEP_AT = 12,     -- round seconds before the first step (Nov 8: 12/26/40/54, so the last step ends at 0:59, just before
	                        -- the water starts at 1:00 - the owner Nov 4 9:08 AM: close enough to jump by the end of the minute;
	                        -- it also keeps the last warning clear of the SUDDEN DEATH / WATER IS RISING pop-ups at 1:00)
	STEP_INTERVAL = 14,     -- seconds between steps (was 15)
	STEP_STUDS = 11,         -- how far each pillar moves per step
	TWEEN_TIME = 5,         -- seconds each step takes (sine in-out)
	MIN_GAP = 9,            -- stop when the closest two pillars are this far apart, edge to edge (a normal running jump
	                        -- clears ~8.7 studs flat plus a stud of foot overhang each side)
	DIAGONAL_BLEND = 0.6,   -- 0 = straight at the middle, 1 = along the quadrant diagonal (axis pillars always go straight)
	EXTRA_ITEM_EARLY = 5,   -- extra item this many seconds before RoundSystem's 10 s give (= an item every 5 s)
	EXTRA_ITEMS = false,    -- Nov 4 10:05 PM, the owner: keep items every 10 s for now - the extra 5 s give stays OFF. Nov 8: the 5 s give now lives in ServerScriptService.ItemPace5s (every round, closing on or off), so this copy stays off
}
local EXTRA_ITEM_EARLY = CONFIG.EXTRA_ITEM_EARLY

local flag = RS:FindFirstChild("ClosingPillars")
-- Nov 8 (job C): the saved BoolValue was still FALSE from the v668 off-by-default test, so the on-by-default rule above never took
-- effect and no round closed in (the extra 5 s give below is off with it). Every server now starts ON; "/closing off" still works.
if flag and flag:IsA("BoolValue") then flag.Value = true end
if not flag then
	flag = Instance.new("BoolValue")
	flag.Name = "ClosingPillars"
	flag.Value = true
	flag.Parent = RS
end
local cmd = RS:FindFirstChild("ClosingPillarsCmd")
if not cmd then
	cmd = Instance.new("RemoteEvent")
	cmd.Name = "ClosingPillarsCmd"
	cmd.Parent = RS
end

local function allowed(p)
	return p and (p.UserId == CREATOR_ID or ALLOW_NAMES[p.Name] == true)
end
local function setFlag(p, word)
	if not allowed(p) then return end
	word = string.lower(tostring(word or ""))
	if word == "on" then flag.Value = true elseif word == "off" then flag.Value = false else return end
	pcall(function() cmd:FireClient(p, "ack", flag.Value, tostring(Workspace:GetAttribute("SOPCPStatus")) .. " b2") end)
end
local function hookChat(p)
	pcall(function()
		p.Chatted:Connect(function(msg)
			local w = string.match(string.lower(tostring(msg)), "^/closing%s+(%a+)%s*$")
			if w then setFlag(p, w) end
			-- test only: park this player's own camera beside their pillar (for clips); creator / test-alt only
			local cw = string.match(string.lower(tostring(msg)), "^/cpcam%s+(%a+)%s*$")
			if cw and allowed(p) then pcall(function() cmd:FireClient(p, "cam", cw == "on") end) end
		end)
	end)
end
Players.PlayerAdded:Connect(hookChat)
for _, p in ipairs(Players:GetPlayers()) do hookChat(p) end
cmd.OnServerEvent:Connect(function(p, action, word)
	if action == "set" then setFlag(p, word) end
end)

---------------------------------------------------------------------------------------------------------------------
-- arena snapshot (taken at server start, before anything moves)
---------------------------------------------------------------------------------------------------------------------
local arena = Workspace:WaitForChild("Arena", 30)
local mid = arena and arena:FindFirstChild("MiddlePillar")
local pillars = {}   -- { model, parts = {BasePart}, homeCF = {CFrame}, pivot, cx, cz, w, dir = Vector3 (unit, XZ), cover, coverHome }
local byModel = {}
local enabledGeom = false
local function bbox(m)
	local ok, cf, size = pcall(function() return m:GetBoundingBox() end)
	if ok then return cf, size end
	return nil
end
-- world-space XZ footprint (half-extents of every part, rotation included). A model's GetBoundingBox is in its pivot's
-- frame, and the MiddlePillar's pivot is tipped on its side (its box reads 189 studs wide), which disabled the feature (v674).
local function footprint(m, cx, cz)
	local ext = 0
	for _, d in ipairs(m:GetDescendants()) do
		if d:IsA("BasePart") then
			local cf, h = d.CFrame, d.Size / 2
			local rx = math.abs(cf.RightVector.X) * h.X + math.abs(cf.UpVector.X) * h.Y + math.abs(cf.LookVector.X) * h.Z
			local rz = math.abs(cf.RightVector.Z) * h.X + math.abs(cf.UpVector.Z) * h.Y + math.abs(cf.LookVector.Z) * h.Z
			ext = math.max(ext, math.abs(cf.Position.X - cx) + rx, math.abs(cf.Position.Z - cz) + rz)
		end
	end
	return ext * 2
end
local function sgn(x) if x > 0.5 then return 1 elseif x < -0.5 then return -1 else return 0 end end
local sMax = 0  -- how far (studs) every pillar travels in total before MIN_GAP is reached

local function initGeometry()
	if not (arena and mid) then Workspace:SetAttribute("SOPCPStatus", "no arena") return end
	local mcf, msize = bbox(mid)
	local cX, cZ = mcf.Position.X, mcf.Position.Z
	local maxW = 0
	for _, m in ipairs(arena:GetChildren()) do
		if m:IsA("Model") and string.match(m.Name, "^Outer%d+$") then
			local cf, size = bbox(m)
			if cf then
				local e = { model = m, parts = {}, homeCF = {}, pivot = m:GetPivot(), cx = cf.Position.X, cz = cf.Position.Z }
				e.w = footprint(m, e.cx, e.cz)
				for _, d in ipairs(m:GetDescendants()) do
					if d:IsA("BasePart") then
						table.insert(e.parts, d)
						table.insert(e.homeCF, d.CFrame)
						if d.Name == "PlatformCover" and d.Parent == m then e.cover = d e.coverHome = d.Position end
					end
				end
				maxW = math.max(maxW, e.w)
				table.insert(pillars, e)
				byModel[m] = e
			end
		end
	end
	local ok = (#pillars == 12)
	-- direction of travel per pillar
	local bl = math.clamp(CONFIG.DIAGONAL_BLEND, 0, 1)
	for _, e in ipairs(pillars) do
		local dx, dz = cX - e.cx, cZ - e.cz
		local len = math.sqrt(dx * dx + dz * dz)
		if len < 1 then ok = false break end
		local rx, rz = dx / len, dz / len
		if math.abs(dx) > 5 and math.abs(dz) > 5 then
			local gx, gz = sgn(dx) / math.sqrt(2), sgn(dz) / math.sqrt(2)
			rx, rz = rx * (1 - bl) + gx * bl, rz * (1 - bl) + gz * bl
			local n = math.sqrt(rx * rx + rz * rz)
			rx, rz = rx / n, rz / n
		end
		e.dir = Vector3.new(rx, 0, rz)
	end
	-- closest edge-to-edge distance (axis-aligned square footprints, as the pillars are) when everyone has moved s studs
	local mw = footprint(mid, cX, cZ)
	local function sqGap(ax, az, aw, bx, bz, bw)
		local gx = math.max(0, math.abs(ax - bx) - (aw + bw) / 2)
		local gz = math.max(0, math.abs(az - bz) - (aw + bw) / 2)
		return math.sqrt(gx * gx + gz * gz)
	end
	local function minGapAt(sv)
		local worst = math.huge
		for i, e in ipairs(pillars) do
			local ax, az = e.cx + e.dir.X * sv, e.cz + e.dir.Z * sv
			worst = math.min(worst, sqGap(ax, az, e.w, cX, cZ, mw))
			for j = i + 1, #pillars do
				local f = pillars[j]
				worst = math.min(worst, sqGap(ax, az, e.w, f.cx + f.dir.X * sv, f.cz + f.dir.Z * sv, f.w))
			end
		end
		return worst
	end
	if ok then
		local g0 = minGapAt(0)
		if g0 < CONFIG.MIN_GAP then ok = false end
		-- walk the shared path in 0.1-stud steps until the next one would break MIN_GAP (checks every point on the way)
		local sv = 0
		while ok and sv < 200 and minGapAt(sv + 0.1) >= CONFIG.MIN_GAP do sv += 0.1 end
		sMax = math.floor(sv * 10 + 0.5) / 10
		if sMax < 1 then ok = false end
		print(string.format("[ClosingPillars] geometry: %d pillars, widest %.1f, middle %.1f, gap now %.1f, travel %.1f studs to a %.1f-stud gap (%d steps)",
			#pillars, maxW, mw, g0, sMax, CONFIG.MIN_GAP, math.ceil(sMax / CONFIG.STEP_STUDS - 0.001)))
		Workspace:SetAttribute("SOPCPTravel", sMax)
	end
	enabledGeom = ok
	if not ok then warn("[ClosingPillars] arena does not match the expected 12-pillar ring; feature disabled") end
	for _, e in ipairs(pillars) do
		if e.dir then e.model:SetAttribute("SOPCPDir", e.dir) end
		for i, p in ipairs(e.parts) do p:SetAttribute("SOPCPHomePos", e.homeCF[i].Position) end
	end
	Workspace:SetAttribute("SOPCPStatus", ok and "ready" or "arena mismatch, disabled")
end
local okInit, errInit = pcall(initGeometry)
if not okInit then
	enabledGeom = false
	Workspace:SetAttribute("SOPCPStatus", "init error: " .. string.sub(tostring(errInit), 1, 120))
	warn("[ClosingPillars] init error: " .. tostring(errInit))
end

-- BotAI keeps its own cached pillar centres; keep them current (same table, edited in place)
local botPillar = {}
task.spawn(pcall, function()
	local BotAI = require(SSS:WaitForChild("BotAI", 10))
	for _, pl in ipairs(BotAI.getPillars()) do
		if pl.model and byModel[pl.model] then botPillar[pl.model] = { pl = pl, cx = pl.cx, cz = pl.cz } end
	end
end)

---------------------------------------------------------------------------------------------------------------------
-- moving
---------------------------------------------------------------------------------------------------------------------
local active, clock, stage, sliding, slideStart, fFrom, fTo, fNow = false, 0, 0, false, 0, 0, 0, 0 -- f = studs travelled (s)
local shifted = false
local publishedT0 = nil
local function frozen()
	return (tonumber(Workspace:GetAttribute("SOPTimeStoppedUntil")) or 0) > Workspace:GetServerTimeNow()
end
local function smooth(u) return (1 - math.cos(math.pi * u)) / 2 end -- sine in-out
local function downed(m) return m:GetAttribute("SOPCollapsing") ~= nil or m:GetAttribute("SOPCollapsed") ~= nil end

local botRay = RaycastParams.new()
botRay.FilterType = Enum.RaycastFilterType.Include
local inc = {}
for _, e in ipairs(pillars) do table.insert(inc, e.model) end
botRay.FilterDescendantsInstances = inc

local function moveTo(e, off)
	local cfs = table.create(#e.parts)
	for i, cf in ipairs(e.homeCF) do cfs[i] = cf + off end
	Workspace:BulkMoveTo(e.parts, cfs, Enum.BulkMoveMode.FireCFrameChanged)
	pcall(function() e.model.WorldPivot = e.pivot end) -- PillarCollapse's PivotTo(home * x) stays relative to here
	if e.cover then e.cover:SetAttribute("OriginalPos", e.coverHome + off) end
	local bp = botPillar[e.model]
	if bp then bp.pl.cx, bp.pl.cz = bp.cx + off.X, bp.cz + off.Z end
	e.off = off
end

-- Nov 8 (job C): carry what lies on a sliding pillar (see applyF)
local carryErr = false
local POSKEYS = { "pos", "cpos", "rpos", "home" }
local looseParams = OverlapParams.new()
looseParams.FilterType = Enum.RaycastFilterType.Exclude
local function pillarTop(e)
	if not e.topY then
		local t = -math.huge
		for i, p in ipairs(e.parts) do t = math.max(t, e.homeCF[i].Position.Y + p.Size.Y / 2) end
		e.topY = t
	end
	return e.topY
end
local function pillarUnder(pos, prevOff)
	for e, po in pairs(prevOff) do
		local h = e.w / 2 + 0.5
		local top = pillarTop(e)
		if math.abs(pos.X - (e.cx + po.X)) <= h and math.abs(pos.Z - (e.cz + po.Z)) <= h and pos.Y >= top - 3 and pos.Y <= top + 12 then
			return e
		end
	end
	return nil
end
local function shiftRec(rec, delta, prevOff)
	if type(rec) ~= "table" or rec.dead or typeof(rec.pos) ~= "Vector3" then return end
	local e = pillarUnder(rec.pos, prevOff)
	local d = e and delta[e.model]
	if not (d and d.Magnitude > 0) then return end
	for _, k in ipairs(POSKEYS) do if typeof(rec[k]) == "Vector3" then rec[k] = rec[k] + d end end
	if type(rec.spots) == "table" then
		for i, v in ipairs(rec.spots) do if typeof(v) == "Vector3" then rec.spots[i] = v + d end end
	end
	local m = rec.model or rec.part
	if typeof(m) == "Instance" and m.Parent then
		if m:IsA("Model") then m:PivotTo(m:GetPivot() + d) elseif m:IsA("BasePart") then m.CFrame = m.CFrame + d end
	end
end
local function carryLoose(delta, prevOff)
	-- 1) placed items, caltrops, glue
	local IH = rawget(_G, "SOPItemHandler")
	if type(IH) == "table" then
		if type(IH.placed) == "table" then for _, rec in ipairs(IH.placed) do shiftRec(rec, delta, prevOff) end end
		if type(IH.glues) == "table" then for _, rec in ipairs(IH.glues) do shiftRec(rec, delta, prevOff) end end
		if type(IH.caltrops) == "table" then
			for _, g in ipairs(IH.caltrops) do
				if type(g) == "table" and type(g.spikes) == "table" then for _, rec in ipairs(g.spikes) do shiftRec(rec, delta, prevOff) end end
			end
		end
	end
	-- 2) loose dropped Tools lying on top
	local ex = { arena }
	local bots = Workspace:FindFirstChild("Bots")
	if bots then table.insert(ex, bots) end
	for _, p in ipairs(Players:GetPlayers()) do if p.Character then table.insert(ex, p.Character) end end
	looseParams.FilterDescendantsInstances = ex
	local moved = {}
	for e, po in pairs(prevOff) do
		local d = delta[e.model]
		if d and d.Magnitude > 0 then
			local top = pillarTop(e)
			local hits = Workspace:GetPartBoundsInBox(CFrame.new(e.cx + po.X, top + 3, e.cz + po.Z), Vector3.new(e.w, 6, e.w), looseParams)
			for _, part in ipairs(hits) do
				if not part.Anchored and part:FindFirstAncestorOfClass("Tool") then
					local root = part.AssemblyRootPart or part
					if not moved[root] then moved[root] = true root.CFrame = root.CFrame + d end
				end
			end
		end
	end
end

local function applyF(f)
	-- which pillar is each bot standing on (before the move)
	local carry = {}
	local bots = Workspace:FindFirstChild("Bots")
	if bots then
		for _, b in ipairs(bots:GetChildren()) do
			local root = b:FindFirstChild("HumanoidRootPart")
			if root and root:IsA("BasePart") and not root.Anchored then
				local hit = Workspace:Raycast(root.Position, Vector3.new(0, -14, 0), botRay)
				if hit then
					local m = hit.Instance
					while m and not byModel[m] do m = m.Parent end
					if m then carry[b] = m end
				end
			end
		end
	end
	local delta, prevOff = {}, {}
	for _, e in ipairs(pillars) do
		if not downed(e.model) then
			local off = e.dir * f
			prevOff[e] = e.off or Vector3.zero
			delta[e.model] = off - prevOff[e]
			moveTo(e, off)
		end
	end
	-- Nov 8 (job C): things lying on a sliding pillar ride along with it (before this they stayed in mid-air while the pillar
	-- slid out from under them): placed items (Bear Trap, TNT, Banana Peel, Paint Bucket ... from ItemHandler's own lists, read
	-- through its _G handle: the model and its trigger spot both move), Caltrops, Glue, and loose dropped Tools.
	local okC, errC = pcall(carryLoose, delta, prevOff)
	if not okC and not carryErr then carryErr = true warn("[ClosingPillars] carry error: " .. tostring(errC)) end
	for b, m in pairs(carry) do
		local d = delta[m]
		if d and d.Magnitude > 0 then
			local root = b:FindFirstChild("HumanoidRootPart")
			if root then root.CFrame = root.CFrame + d end
			local hum = b:FindFirstChildOfClass("Humanoid")
			if hum and not hum.WalkToPart then pcall(function() hum.WalkToPoint = hum.WalkToPoint + d end) end
		end
	end
	fNow = f
end

local function publish(t0)
	if t0 ~= publishedT0 then
		publishedT0 = t0
		Workspace:SetAttribute("SOPCPT0", t0)
	end
end

local function restore()
	active, sliding = false, false
	publish(nil)
	Workspace:SetAttribute("SOPCPStage", nil)
	if not shifted then return end
	shifted = false
	for _, e in ipairs(pillars) do
		pcall(function()
			Workspace:BulkMoveTo(e.parts, e.homeCF, Enum.BulkMoveMode.FireCFrameChanged)
			e.model.WorldPivot = e.pivot
			if e.cover then e.cover:SetAttribute("OriginalPos", e.coverHome) end
		end)
		local bp = botPillar[e.model]
		if bp then bp.pl.cx, bp.pl.cz = bp.cx, bp.cz end
		e.off = nil
	end
	fNow = 0
	Workspace:SetAttribute("SOPPillarsShifted", nil)
end

-- Nov 8 (job C): Workspace.SOPCPNextAt = server time the next step starts (nil while frozen, sliding, done or off), so the client
-- can warn players a few seconds before every step (countdown + glowing rims on the pillars that are about to move).
local nextPub = nil
local function setNext(v)
	if v == nil then
		if nextPub ~= nil then nextPub = nil Workspace:SetAttribute("SOPCPNextAt", nil) end
		return
	end
	if nextPub == nil or math.abs(v - nextPub) > 0.25 then nextPub = v Workspace:SetAttribute("SOPCPNextAt", v) end
end
local hbErr = false
local function step(dt)
	if not active then setNext(nil) return end
	if frozen() then if sliding then publish(nil) end setNext(nil) return end
	clock += dt
	if not sliding and fNow < sMax - 0.01 then
		setNext(Workspace:GetServerTimeNow() + math.max(0, CONFIG.FIRST_STEP_AT + stage * CONFIG.STEP_INTERVAL - clock))
	else
		setNext(nil)
	end
	if not sliding and fNow < sMax - 0.01 and clock >= CONFIG.FIRST_STEP_AT + stage * CONFIG.STEP_INTERVAL then
		stage += 1
		sliding, slideStart, fFrom, fTo = true, clock, fNow, math.min(sMax, fNow + CONFIG.STEP_STUDS)
		shifted = true
		Workspace:SetAttribute("SOPPillarsShifted", true)
		Workspace:SetAttribute("SOPCPFrom", fFrom)
		Workspace:SetAttribute("SOPCPTo", fTo)
		Workspace:SetAttribute("SOPCPDur", CONFIG.TWEEN_TIME)
		Workspace:SetAttribute("SOPCPLast", fTo >= sMax - 0.01)
		Workspace:SetAttribute("SOPCPStage", stage)
	end
	if sliding then
		local u = math.min(1, (clock - slideStart) / CONFIG.TWEEN_TIME)
		if u >= 1 then publish(nil) elseif publishedT0 == nil then publish(Workspace:GetServerTimeNow() - (clock - slideStart)) end
		applyF(fFrom + (fTo - fFrom) * smooth(u))
		if u >= 1 then sliding = false end
	end
end
RunService.Heartbeat:Connect(function(dt)
	local ok, err = pcall(step, dt)
	if not ok and not hbErr then
		hbErr = true
		Workspace:SetAttribute("SOPCPStatus", "step error: " .. string.sub(tostring(err), 1, 120))
		warn("[ClosingPillars] step error: " .. tostring(err))
	end
end)

---------------------------------------------------------------------------------------------------------------------
-- 5 s items (one extra give between RoundSystem's 10 s gives) — same give as RoundSystem's own
---------------------------------------------------------------------------------------------------------------------
local roundEvent = RS:FindFirstChild("RoundUIEvent")
local ItemCap = nil
pcall(function() ItemCap = require(SSS:WaitForChild("ItemCap", 5)) end)
local itemPool = {}
local ItemsFolder = SS:FindFirstChild("Items")
if ItemsFolder then
	for _, item in ipairs(ItemsFolder:GetChildren()) do
		if item:IsA("Tool") then itemPool[item.Name] = item end
	end
end
local function giveRandomItemToModel(model)
	if not model then return end
	local itemNames = {}
	for name in pairs(itemPool) do table.insert(itemNames, name) end
	if #itemNames == 0 then return end
	local picked = itemNames[math.random(1, #itemNames)]
	local itemTemplate = itemPool[picked]
	if not itemTemplate then return end
	local clone = itemTemplate:Clone()
	if model:GetAttribute("IsBot") then
		local ok, BB = pcall(function() return require(SSS:WaitForChild("BotBackpack", 5)) end)
		local bp = ok and BB and BB.get(model, true)
		if bp then clone.Parent = bp else clone:Destroy() end
		return
	end
	clone.Parent = model
	local hum = model:FindFirstChildOfClass("Humanoid")
	if hum then pcall(function() hum:EquipTool(clone) end) end
end
local function giveRandomItem(player)
	if ItemCap and ItemCap.isFull(player) then ItemCap.toast(player) return end
	giveRandomItemToModel(player.Character)
	if roundEvent then roundEvent:FireClient(player, "ItemReceived", "You got an item!") end
end
local function aliveBody(model)
	local root = model and model:FindFirstChild("HumanoidRootPart")
	local hum = model and model:FindFirstChildOfClass("Humanoid")
	if not root or not hum or hum.Health <= 0 then return false end
	local kp = arena and arena:FindFirstChild("WaterController") and arena.WaterController:FindFirstChild("KillPlane")
	if kp and root.Position.Y < kp.Position.Y then return false end
	return true
end

local NEXT = "SOPNextItemAt"
local mine = setmetatable({}, { __mode = "k" })    -- [player] = the value we wrote ourselves
local pending = setmetatable({}, { __mode = "k" }) -- [player] = RoundSystem's deadline we scheduled an extra give for
local botCycles = {}
local function onNext(p)
	local v = p:GetAttribute(NEXT)
	if v ~= nil and mine[p] == v then return end
	mine[p] = nil
	pending[p] = nil
	if v == nil or not active or not CONFIG.EXTRA_ITEMS then return end
	local now = Workspace:GetServerTimeNow()
	local at = v - EXTRA_ITEM_EARLY
	if at - now < 1 then return end
	pending[p] = v
	mine[p] = at
	p:SetAttribute(NEXT, at)
	task.delay(at - now, function()
		if pending[p] ~= v or not active or not p.Parent then return end
		if p:GetAttribute("InRound") and not frozen() and aliveBody(p.Character) then pcall(giveRandomItem, p) end
		if pending[p] == v and p:GetAttribute(NEXT) == at then mine[p] = v p:SetAttribute(NEXT, v) end
	end)
	-- bots: once per RoundSystem cycle, the same extra give
	local key = math.floor(v * 2 + 0.5)
	if not botCycles[key] then
		botCycles[key] = true
		task.delay(at - now, function()
			botCycles[key] = nil
			if not active or frozen() then return end
			local bots = Workspace:FindFirstChild("Bots")
			if not bots then return end
			for _, b in ipairs(bots:GetChildren()) do
				if b:IsA("Model") and b:GetAttribute("IsBot") and aliveBody(b) and not (ItemCap and ItemCap.isModelFull and ItemCap.isModelFull(b)) then
					pcall(giveRandomItemToModel, b)
				end
			end
		end)
	end
end
local function hookPlayer(p)
	p:GetAttributeChangedSignal(NEXT):Connect(function() onNext(p) end)
end
Players.PlayerAdded:Connect(hookPlayer)
for _, p in ipairs(Players:GetPlayers()) do hookPlayer(p) end

---------------------------------------------------------------------------------------------------------------------
-- round hooks
---------------------------------------------------------------------------------------------------------------------
local rse = SSS:FindFirstChild("RoundStateEvent") or SSS:WaitForChild("RoundStateEvent", 10)
if rse then
	rse.Event:Connect(function(state)
		if state == "RoundStart" then
			restore()
			if flag.Value and enabledGeom then
				active, clock, stage, sliding, fNow = true, 0, 0, false, 0
				Workspace:SetAttribute("SOPCPStage", 0)
				print("[ClosingPillars] round start: closing pillars ON (items stay every 10 s)")
			elseif flag.Value then
				warn("[ClosingPillars] toggle is on but the feature is disabled: " .. tostring(Workspace:GetAttribute("SOPCPStatus")))
			end
		elseif state == "Intermission" then
			restore()
		end
	end)
end
Workspace:GetAttributeChangedSignal("SOPWaterPct"):Connect(function()
	-- the round is over (RoundSystem clears it) -> stop; the pillars go home at intermission
	if Workspace:GetAttribute("SOPWaterPct") == nil and active and clock > 1 then active = false sliding = false publish(nil) end
end)
flag.Changed:Connect(function()
	if not flag.Value and active then active = false sliding = false publish(nil) end -- off mid-round: stop where they are
end)
