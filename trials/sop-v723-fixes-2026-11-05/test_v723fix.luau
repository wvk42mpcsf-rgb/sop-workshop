
local task = require("@lune/task")

-- ===== stubs =====
local pass, fail = 0, 0
local function check(name, cond)
  if cond then pass += 1 else fail += 1 print("FAIL: " .. name) end
end

Vector3 = {}
Vector3.__index = Vector3
function Vector3.new(x, y, z) return setmetatable({X=x, Y=y, Z=z}, Vector3) end
function Vector3.__add(a, b) return Vector3.new(a.X+b.X, a.Y+b.Y, a.Z+b.Z) end
function Vector3.__sub(a, b) return Vector3.new(a.X-b.X, a.Y-b.Y, a.Z-b.Z) end
CFrame = {}
function CFrame.new(p) return {p = p} end
Enum = { RaycastFilterType = { Exclude = "Exclude" } }
OverlapParams = {}
function OverlapParams.new() return { FilterDescendantsInstances = {} } end

-- world parts: axis-aligned boxes {minx,miny,minz,maxx,maxy,maxz,canCollide,parent}
local worldParts = {}
local charA = {name="A"}  -- excluded chars
local charB = {name="B"}
local function addBox(cx, cy, cz, sx, sy, sz, parent)
  local p = {minx=cx-sx/2, miny=cy-sy/2, minz=cz-sz/2, maxx=cx+sx/2, maxy=cy+sy/2, maxz=cz+sz/2, parent=parent}
  table.insert(worldParts, p)
  return p
end
Workspace = {}
function Workspace:GetPartBoundsInBox(cf, size, params)
  local c = cf.p
  local minx, miny, minz = c.X - size.X/2, c.Y - size.Y/2, c.Z - size.Z/2
  local maxx, maxy, maxz = c.X + size.X/2, c.Y + size.Y/2, c.Z + size.Z/2
  local out = {}
  for _, p in worldParts do
    local excluded = false
    for _, e in (params.FilterDescendantsInstances or {}) do
      if p.parent == e then excluded = true end
    end
    if not excluded and p.minx < maxx and p.maxx > minx and p.miny < maxy and p.maxy > miny and p.minz < maxz and p.maxz > minz then
      table.insert(out, p)
    end
  end
  return out
end
WATER_Y = -1
ItemHandler = {}

-- ===== code under test =====
-- OFFLINE TRIAL (Swap Blaster): a swap only happens if BOTH landing spots are dry and the WHOLE BODY fits there (feet to head,
-- not only headroom). A refused swap simply does not swap, and the shooter keeps the charge (see ItemHandler.refundUse).
do
	local swapBox = OverlapParams.new()
	swapBox.RespectCanCollide = true
	function ItemHandler.swapSafe(myChar, theirChar, myPos, theirPos)
		swapBox.FilterType = Enum.RaycastFilterType.Exclude
		swapBox.FilterDescendantsInstances = { myChar, theirChar }
		local function ok(p)
			if p.Y < WATER_Y + 3 then return false end -- nobody is swapped into or under the water
			-- the swap lands the root 3 studs above p, so the body fills p.Y + 0.1 .. p.Y + 5.45 at that spot (2 studs wide)
			local parts = Workspace:GetPartBoundsInBox(CFrame.new(p + Vector3.new(0, 2.775, 0)), Vector3.new(2.2, 5.35, 2.2), swapBox)
			return #parts == 0
		end
		return ok(myPos) and ok(theirPos)
	end
end

-- ===== swapSafe tests =====
local function P(x,y,z) return Vector3.new(x,y,z) end
-- a) both spots clear
check("clear swap allowed", ItemHandler.swapSafe(charA, charB, P(0,3,0), P(50,3,50)) == true)
-- b) wall at torso height of destination
addBox(50, 5, 50, 1, 4, 10)
check("wall in body box refused", ItemHandler.swapSafe(charA, charB, P(0,3,0), P(50,3,50)) == false)
worldParts = {}
-- c) floor just below feet (top of platform at p.Y) is allowed
addBox(50, 2.5, 50, 12, 1, 12)  -- platform top at y=3 == p.Y
check("floor under feet allowed", ItemHandler.swapSafe(charA, charB, P(0,3,0), P(50,3,50)) == true)
worldParts = {}
-- d) low ceiling (part bottom at p.Y+4)
addBox(50, 7.5, 50, 8, 1, 8) -- slab 7..8, body tops at 8.45? box top = 3+2.775+2.675 = 8.45 -> overlaps slab bottom 7.0
check("low ceiling refused", ItemHandler.swapSafe(charA, charB, P(0,3,0), P(50,3,50)) == false)
worldParts = {}
-- d2) high ceiling (bottom at p.Y+6) allowed
addBox(50, 9.5, 50, 8, 1, 8) -- slab 9..10, above box top 8.45
check("high ceiling allowed", ItemHandler.swapSafe(charA, charB, P(0,3,0), P(50,3,50)) == true)
worldParts = {}
-- e) water
check("water refused", ItemHandler.swapSafe(charA, charB, P(0,-3,0), P(50,3,50)) == false)
check("water other side refused", ItemHandler.swapSafe(charA, charB, P(0,3,0), P(50,-3,50)) == false)
-- f) char's own parts are excluded
addBox(50, 5, 50, 2, 5, 2, charB) -- their own body
check("own body excluded", ItemHandler.swapSafe(charA, charB, P(0,3,0), P(50,3,50)) == true)
worldParts = {}

-- ===== refundUse stubs =====
local function mkTool(id, uses, usedup, tok)
  local t = { _isTool = true, Name = id, attrs = {}, Parent = nil }
  t.attrs.Uses = uses
  t.attrs.UsedUp = usedup
  t.attrs.SOPConsumeTok = tok
  function t:GetAttribute(k) return self.attrs[k] end
  function t:SetAttribute(k, v) self.attrs[k] = v end
  function t:IsA(c) return c == "Tool" end
  return t
end
local function mkChar(tools, health)
  local humStub = { Health = health or 100, IsA = function() return false end }
  local ch = { children = {}, hum = humStub, Parent = {} }
  for _, t in ipairs(tools or {}) do t.Parent = ch table.insert(ch.children, t) end
  table.insert(ch.children, ch.hum)
  function ch:GetChildren() return self.children end
  function ch:FindFirstChildOfClass(c) if c == "Humanoid" then return self.hum end return nil end
  return ch
end
Defs = { idForTool = function(t) return t.Name end }
backpackStore = nil
function backpackFor(model, create) return backpackStore end
Players = { GetPlayerFromCharacter = function() return nil end }
fxEvent = { FireClient = function() end, FireAllClients = function() end }
templateTool = mkTool("SwapBlaster", nil, nil, nil)
game = {}
function game:GetService(s)
  if s == "ServerStorage" then
    return { FindFirstChild = function(_, n)
      if n == "Items" then return { FindFirstChild = function(_, tn)
        if tn == "SwapBlaster" then return { Clone = function() local c = mkTool("SwapBlaster", nil, nil, nil) granted = c return c end } end
        return nil
      end } end
      return nil
    end }
  end
  return nil
end

ItemHandler.refundUse = function(shooter, def, why, gen)
	if gen ~= nil and gen ~= ItemHandler.roundGen then return end -- OFFLINE TRIAL: round turned over since the shot - no re-grant into a new round
	if not (shooter and shooter.Parent) then return end
	if not def or (def.uses or 0) <= 0 then return end
	local hum = shooter:FindFirstChildOfClass("Humanoid")
	if not hum or hum.Health <= 0 then return end
	local bp = backpackFor(shooter, true)
	local tool
	for _, where in ipairs({ shooter, bp }) do
		if where then
			for _, c in ipairs(where:GetChildren()) do
				if c:IsA("Tool") and Defs.idForTool(c) == def.id then tool = c break end
			end
		end
		if tool then break end
	end
	if tool then
		tool:SetAttribute("SOPConsumeTok", (tool:GetAttribute("SOPConsumeTok") or 0) + 1)
		tool:SetAttribute("UsedUp", nil)
		tool:SetAttribute("Uses", math.min((tool:GetAttribute("Uses") or 0) + 1, def.uses))
	else
		local items = game:GetService("ServerStorage"):FindFirstChild("Items")
		local tpl = items and items:FindFirstChild(def.tool)
		if not tpl then return end
		tool = tpl:Clone()
		tool:SetAttribute("Uses", 1)
		tool:SetAttribute("UsedUp", nil)
		tool.Parent = bp or shooter
	end
	local pl = Players:GetPlayerFromCharacter(shooter)
	if pl then fxEvent:FireClient(pl, "miss", def.id, why or "Shot saved!") end
end

local def = { id = "SwapBlaster", tool = "SwapBlaster", uses = 1 }
-- a) live tool with 0 left, UsedUp, pending destroy tok 1 -> refunded, token bumped
local t1 = mkTool("SwapBlaster", 0, true, 1)
local c1 = mkChar({t1})
ItemHandler.refundUse(c1, def, "x")
check("refund restores use", t1.attrs.Uses == 1)
check("refund clears UsedUp", t1.attrs.UsedUp == nil)
check("refund bumps destroy token", t1.attrs.SOPConsumeTok == 2)
-- b) capped at def.uses
local t2 = mkTool("SwapBlaster", 3, nil, 0)
local c2 = mkChar({t2})
ItemHandler.refundUse(c2, { id = "SwapBlaster", tool = "SwapBlaster", uses = 3 }, "x")
check("refund capped at max", t2.attrs.Uses == 3)
-- c) tool already destroyed -> clone with Uses=1 into backpack
backpackStore = { children = {}, GetChildren = function(self) return self.children end }
granted = nil
local c3 = mkChar({})
do
  local realCloneSvc = game
  ItemHandler.refundUse(c3, def, "x")
  -- the clone is whatever got parented to the backpack: track via a sentinel set by the template Clone
end
check("re-grant cloned tool", granted ~= nil and granted.attrs.Uses == 1 and granted.Parent == backpackStore)
-- d) dead player -> nothing
local t4 = mkTool("SwapBlaster", 0, true, 1)
local c4 = mkChar({t4}, 0)
ItemHandler.refundUse(c4, def, "x")
check("dead player not refunded", t4.attrs.Uses == 0)
-- e) no parent char -> nothing
local c5 = mkChar({})
ItemHandler.refundUse({ Parent = nil }, def, "x")
check("parentless shooter safe", true)


-- ===== round-generation guard tests =====
ItemHandler.roundGen = 7
do
  local t5 = mkTool("SwapBlaster", 0, true, 1)
  local c6 = mkChar({t5})
  ItemHandler.refundUse(c6, def, "x", 6) -- shot fired last round, refusal landed after the turn-over
  check("stale round: no refund", t5.attrs.Uses == 0 and t5.attrs.UsedUp == true and t5.attrs.SOPConsumeTok == 1)
  ItemHandler.refundUse(c6, def, "x", 7) -- same round
  check("same round: refund lands", t5.attrs.Uses == 1 and t5.attrs.UsedUp == nil and t5.attrs.SOPConsumeTok == 2)
  ItemHandler.refundUse(c6, def, "x") -- no gen (legacy caller) still refunds
  check("no gen: refund lands", t5.attrs.Uses == 1)
end

-- ===== lassoBlocked stubs + code under test =====
local walls = {} -- barrier planes {x, halfz}
projFolder = { name = "projs" }
function Workspace:Raycast(from, delta, params)
  local x1, x2 = from.X, from.X + delta.X
  local lo, hi = math.min(x1, x2), math.max(x1, x2)
  for _, w in walls do
    if w.x > lo and w.x < hi and math.abs(from.Z - w.z) <= w.halfz then return { Instance = w } end
  end
  return nil
end
RaycastParams = {}
function RaycastParams.new() return {} end

-- OFFLINE TRIAL (roster: Lasso): true when a solid wall or pillar stands between caster and victim, so the leash
-- snaps instead of yanking someone through it. Called only while the pull is active (one raycast per pull beat).
local lassoParams = RaycastParams.new()
lassoParams.FilterType = Enum.RaycastFilterType.Exclude
lassoParams.IgnoreWater = true
local function lassoBlocked(casterChar, victimChar, cr, vr)
	lassoParams.FilterDescendantsInstances = { casterChar, victimChar, projFolder }
	return Workspace:Raycast(cr.Position, vr.Position - cr.Position, lassoParams) ~= nil
end

-- ===== lassoBlocked tests =====
do
  local cr = { Position = P(0, 3, 0) }
  local vr = { Position = P(20, 3, 0) }
  check("clear lane: not blocked", lassoBlocked(charA, charB, cr, vr) == false)
  walls = { {x = 10, z = 0, halfz = 5} }
  check("wall between: blocked", lassoBlocked(charA, charB, cr, vr) == true)
  walls = { {x = 10, z = 30, halfz = 5} }
  check("wall off-lane: not blocked", lassoBlocked(charA, charB, cr, vr) == false)
  walls = {}
end

-- ===== bolas stubs =====
RS = { FindFirstChild = function() return nil end }
Debris = { AddItem = function() end }
local function mkFighter()
  local m = { attrs = {}, Parent = {} }
  function m:GetAttribute(k) return self.attrs[k] end
  function m:SetAttribute(k, v) self.attrs[k] = v end
  local hum = { Health = 100, PlatformStand = false, gotUp = false, Parent = m }
  function hum:ChangeState(st) if st == Enum.HumanoidStateType.GettingUp then self.gotUp = true end end
  local root = { Parent = m, kids = {} }
  function root:FindFirstChild(n) return self.kids[n] end
  m.hum, m.root = hum, root
  function m:FindFirstChildOfClass(c) if c == "Humanoid" then return self.hum end return nil end
  function m:FindFirstChild(n) return nil end
  return m
end
Enum.HumanoidStateType = { GettingUp = "GettingUp" }

-- Bolas: wraps round their legs: they TOPPLE over (PlatformStand) for 1.4 s, then scramble up
local tangles = setmetatable({}, { __mode = "k" })
function bolasOn(model, root, def)
	local hum = model:FindFirstChildOfClass("Humanoid")
	if not hum then return end
	if (model:GetAttribute("SOPBolasRecovUntil") or 0) > os.clock() then return end -- OFFLINE TRIAL (roster: Bolas): recovery grace - no instant re-tangle
	local tok = {}
	tangles[model] = tok
	local dur = def.proj.tangleTime or 1.4
	model:SetAttribute("SOPTangledUntil", os.clock() + dur)
	local old = model:FindFirstChild("SOPBolasWrap")
	if old then old:Destroy() end
	local assets = RS:FindFirstChild("ItemSystem") and RS.ItemSystem:FindFirstChild("Assets")
	local tpl = assets and assets:FindFirstChild("Bolas")
	if tpl then
		local m = tpl:Clone()
		m.Name = "SOPBolasWrap"
		for _, q in ipairs(m:GetDescendants()) do if q:IsA("BasePart") then q.Anchored = false q.CanCollide = false q.CanQuery = false q.CanTouch = false q.Massless = true end end
		-- v127: big enough to show round both legs, plus two rope loops lashing the legs together
		local cs = 1
		pcall(function() cs = model:GetScale() end)
		local feet = feetOf(model, root)
		pcall(function() m:ScaleTo(2.1 * cs) end)
		m:PivotTo(root.CFrame * CFrame.new(0, -feet + 0.95 * cs, 0))
		local loopT = assets:FindFirstChild("LassoLoop")
		if loopT then
			for i, y in ipairs({ 0.55, 1.3 }) do
				local l = loopT:Clone()
				l.Name = "Loop" .. i
				for _, q in ipairs(l:GetDescendants()) do if q:IsA("BasePart") then q.Anchored = false q.CanCollide = false q.CanQuery = false q.CanTouch = false q.Massless = true end end
				pcall(function() l:ScaleTo(2.05 * cs) end)
				l:PivotTo(root.CFrame * CFrame.new(0, -feet + y * cs, 0) * CFrame.Angles(0, math.rad(i == 1 and 0 or 40), 0))
				l.Parent = m
			end
		end
		for _, q in ipairs(m:GetDescendants()) do if q:IsA("BasePart") then local w = Instance.new("WeldConstraint") w.Part0 = q w.Part1 = root w.Parent = q end end
		m.Parent = model
		Debris:AddItem(m, dur + 0.2)
	end
	hum.PlatformStand = true
	fxEvent:FireAllClients("tangled", model, dur)
	-- OFFLINE TRIAL (roster: Bolas): the wrap breaks on the first strong knock (SOPItemKnock) instead of always
	-- running the full clock, so a follow-up hit frees them early - recovery window, not a helpless combo.
	task.spawn(function()
		local t0 = os.clock()
		while os.clock() - t0 < dur do
			if tangles[model] ~= tok then return end
			if root.Parent and root:FindFirstChild("SOPItemKnock") then break end
			task.wait(0.1)
		end
		if tangles[model] ~= tok then return end
		tangles[model] = nil
		if hum.Parent then
			hum.PlatformStand = false
			pcall(function() hum:ChangeState(Enum.HumanoidStateType.GettingUp) end)
		end
		if model.Parent then
			model:SetAttribute("SOPTangledUntil", nil)
			model:SetAttribute("SOPBolasRecovUntil", os.clock() + 1.5)
		end
		local w = model.Parent and model:FindFirstChild("SOPBolasWrap")
		if w then w:Destroy() end
	end)
end

-- ===== bolas tests =====
do
  local bdef = { proj = { tangleTime = 0.35 } }
  -- a) full tangle runs its clock
  local f1 = mkFighter()
  bolasOn(f1, f1.root, bdef)
  check("tangle applies PlatformStand", f1.hum.PlatformStand == true)
  check("tangle sets SOPTangledUntil", (f1.attrs.SOPTangledUntil or 0) > os.clock())
  task.wait(0.5)
  check("tangle ends: standing again", f1.hum.PlatformStand == false and f1.hum.gotUp == true)
  check("tangle ends: attr cleared", f1.attrs.SOPTangledUntil == nil)
  check("recovery grace set", (f1.attrs.SOPBolasRecovUntil or 0) > os.clock())
  -- b) recovery grace refuses an instant re-tangle
  bolasOn(f1, f1.root, bdef)
  check("grace: no instant re-tangle", f1.hum.PlatformStand == false and f1.attrs.SOPTangledUntil == nil)
  -- c) strong knock breaks the wrap early
  task.wait(1.2) -- let the grace expire
  local f2 = mkFighter()
  bolasOn(f2, f2.root, bdef)
  check("second tangle applies", f2.hum.PlatformStand == true)
  f2.root.kids["SOPItemKnock"] = {}
  task.wait(0.25)
  check("knock breaks tangle early", f2.hum.PlatformStand == false and f2.attrs.SOPTangledUntil == nil)
  check("knock break starts recovery", (f2.attrs.SOPBolasRecovUntil or 0) > os.clock())
end

print(string.format("TESTS: %d pass, %d fail", pass, fail))
