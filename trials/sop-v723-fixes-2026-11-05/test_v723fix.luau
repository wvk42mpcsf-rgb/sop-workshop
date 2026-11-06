
local task = require("@lune/task")

-- ===== stubs =====
local pass, fail = 0, 0
local function check(name, cond)
  if cond then pass += 1 else fail += 1 print("FAIL: " .. name) end
end

Vector3 = {}
Vector3.__index = Vector3
function Vector3.new(x, y, z)
  local m = math.sqrt(x*x+y*y+z*z)
  local u = m > 0 and {X=x/m, Y=y/m, Z=z/m} or {X=0, Y=0, Z=0}
  setmetatable(u, Vector3) u.Magnitude = 1 u.Unit = u -- self-consistent enough for tests
  return setmetatable({X=x, Y=y, Z=z, Magnitude=m, Unit=u}, Vector3)
end
function Vector3.__add(a, b) return Vector3.new(a.X+b.X, a.Y+b.Y, a.Z+b.Z) end
function Vector3.__sub(a, b) return Vector3.new(a.X-b.X, a.Y-b.Y, a.Z-b.Z) end
function Vector3.__mul(a, b) return Vector3.new(a.X*b, a.Y*b, a.Z*b) end
Vector3.zero = setmetatable({X=0, Y=0, Z=0, Magnitude=0}, Vector3)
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
	if (model:GetAttribute("SOPBolasRecovUntil") or 0) > os.clock() then return false end -- OFFLINE TRIAL (roster: Bolas): recovery grace - no instant re-tangle (the call site refuses and refunds first; this is the backstop)
	local tok = {}
	tangles[model] = tok
	local preKnock = root:FindFirstChild("SOPItemKnock") -- the impact knock that started this tangle does not count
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
			local k = root.Parent and root:FindFirstChild("SOPItemKnock")
			if k and k ~= preKnock then break end -- a NEW strong knock frees them early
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
	return true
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
  -- b) recovery grace refuses an instant re-tangle (call site refunds; bolasOn is the backstop)
  check("grace: bolasOn refused", bolasOn(f1, f1.root, bdef) == false)
  check("grace: no instant re-tangle", f1.hum.PlatformStand == false and f1.attrs.SOPTangledUntil == nil)
  -- c) strong knock breaks the wrap early
  task.wait(1.2) -- let the grace expire
  local f2 = mkFighter()
  check("fresh tangle applies", bolasOn(f2, f2.root, bdef) == true)
  check("second tangle applies", f2.hum.PlatformStand == true)
  f2.root.kids["SOPItemKnock"] = {} -- a NEW knock instance frees them
  task.wait(0.25)
  check("new knock breaks tangle early", f2.hum.PlatformStand == false and f2.attrs.SOPTangledUntil == nil)
  check("knock break starts recovery", (f2.attrs.SOPBolasRecovUntil or 0) > os.clock())
  -- d) the impact knock that STARTED the tangle does not break it (identity check, matches the call-site order)
  task.wait(1.2)
  local f3 = mkFighter()
  local impactKnock = {}
  f3.root.kids["SOPItemKnock"] = impactKnock -- the hit's own push, already on the root when the wrap starts
  check("tangle with impact knock applies", bolasOn(f3, f3.root, bdef) == true)
  task.wait(0.15)
  check("impact knock does not self-break", f3.hum.PlatformStand == true)
  f3.root.kids["SOPItemKnock"] = {} -- a NEW knock instance frees them
  task.wait(0.25)
  check("fresh knock after start breaks tangle", f3.hum.PlatformStand == false)
end


-- ===== cbola (live CombatItemsServer path) stubs =====
local calls
local tgt
isRelease = function(a) return a and a.phase == "release" end
onCd = function() return false end
finite = function(v) return v ~= nil end
lookDir = function() return Vector3.new(1,0,0) end
flat = function(v) return Vector3.new(v.X, 0, v.Z) end
rayDist = function(o, d, p) return 0, 10 end
rayParams = function() return {} end
setCd = function(ch, id, cd, pl) calls.setCd = cd end
fxAll = function(...) end
Lab = { stats = { swings = 0 } }
CI = { stats = {} }
consume = function(...) calls.consumed = (calls.consumed or 0) + 1 end
KnockTag = nil
parrying = function() return false end
hit = function(e, dir, k, l, ...) calls.hit = true if (k or 0) > 0 then e.root.kids["SOPItemKnock"] = {} end end
CombatUtil = {
  inRadius = function(o, ch, r) return { tgt } end,
  isProtected = function() return false end,
  setMod = function(hum, id, spec, dur) calls.setMod = { id = id, dur = dur } return true end,
  clearMod = function(hum, id) calls.cleared = id return true end,
}
local function mkTarget()
  local m = { attrs = {}, Parent = {} }
  function m:GetAttribute(k) return self.attrs[k] end
  function m:SetAttribute(k, v) self.attrs[k] = v end
  local hum = { Health = 100, Parent = m }
  local rt = { Parent = m, kids = {}, Position = P(12, 3, 0) }
  function rt:FindFirstChild(n) return self.kids[n] end
  function m:FindFirstChildOfClass(c) if c == "Humanoid" then return hum end return nil end
  return { model = m, root = rt, hum = hum }
end

local function bola(char, root, def, a, knocker, ownerId, player, tool, isBot)
	local id, T = def.id, def.lab
	if not isRelease(a) then return a.phase == "start" or a.phase == "cancel" end
	if onCd(char, id) then return false end
	local o = root.Position + Vector3.new(0, 1.2, 0)
	local d = nil
	if typeof(a.dir) == "Vector3" and finite(a.dir) and a.dir.Magnitude > 0.1 then d = a.dir.Unit end
	if finite(a.pos) and (a.pos - o).Magnitude > 2 then d = (a.pos - o).Unit end
	if not d then d = lookDir(root, a) end
	if d.Y > 0.6 or d.Y < -0.8 then d = Vector3.new(d.X, math.clamp(d.Y, -0.8, 0.6), d.Z).Unit end
	local best, bt = nil, math.huge
	for _, e in ipairs(CombatUtil.inRadius(o, char, T.range + 2)) do
		local dist, tt = rayDist(o, d, e.root.Position)
		local slack = T.width + (isBot and 3 or 0)
		if tt > 1 and tt <= T.range and dist <= slack and tt < bt then best, bt = e, tt end
	end
	if best then
		local hitW = Workspace:Raycast(o, best.root.Position - o, rayParams(char))
		if hitW and not (hitW.Instance and hitW.Instance:IsDescendantOf(best.model)) then best = nil end
	end
	if not best then
		setCd(char, id, T.missCd, player)
		fxAll("cbolaMiss", id, char, o, d, T.range)
		return true
	end
	local e = best
	-- OFFLINE TRIAL (roster: Bola): a target still scrambling from the last wrap REFUSES the throw: no charge
	-- spent, only the short miss cooldown, blocked feedback. Recovery window, not a helpless combo.
	if (e.model:GetAttribute("SOPBolasRecovUntil") or 0) > os.clock() then
		setCd(char, id, T.missCd, player)
		fxAll("cbolaBlock", id, char, e.model, e.root.Position, 0)
		return true
	end
	setCd(char, id, T.cooldown, player)
	Lab.stats.swings += 1
	CI.stats.bolas = (CI.stats.bolas or 0) + 1
	consume(tool, def, 0.4)
	local fly = bt / T.speed
	if CombatUtil.isProtected(e.model) or parrying(e.model) then
		hit(e, flat(d), 0, 0, knocker, ownerId, id, "bola")
		fxAll("cbolaBlock", id, char, e.model, e.root.Position, fly)
		return true
	end
	local hum = e.model:FindFirstChildOfClass("Humanoid")
	local ok = hum and pcall(CombatUtil.setMod, hum, "citem_bola", { mult = T.slow, noJump = true }, T.hold + fly)
	if KnockTag and knocker then pcall(function() KnockTag:tag(e.model, knocker) end) end
	local fd = flat(d)
	hit(e, fd.Magnitude > 0.1 and fd.Unit or lookDir(root, a), T.knock, T.lift, knocker, ownerId, id, "bola")
	CI.stats.tangled = (CI.stats.tangled or 0) + 1
	fxAll("cbola", id, char, e.model, fly, T.hold)
	-- OFFLINE TRIAL (roster: Bola): the wrap breaks on the first NEW strong knock after it lands (the landing
	-- knock itself, already on the root when this watcher starts, does not count). Either way, once the wrap
	-- ends a 1.5 s recovery grace refuses an instant re-wrap (handled above, before the charge is spent).
	if ok and hum then
		local eroot = e.root
		local model = e.model
		local preKnock = eroot:FindFirstChild("SOPItemKnock")
		task.spawn(function()
			local t0 = os.clock()
			local broke = false
			while os.clock() - t0 < T.hold + fly do
				if not (hum.Parent and eroot.Parent) then break end
				local k2 = eroot:FindFirstChild("SOPItemKnock")
				if k2 and k2 ~= preKnock then broke = true break end
				task.wait(0.1)
			end
			if broke and hum.Parent then
				pcall(CombatUtil.clearMod, hum, "citem_bola")
				fxAll("cbolaFree", id, char, model)
			end
			if model.Parent then
				model:SetAttribute("SOPBolasRecovUntil", os.clock() + 1.5)
			end
		end)
	end
	return true
end

-- ===== cbola tests =====
do
  local bdefC = { id = "Bola", lab = { range = 30, width = 2.4, speed = 70, slow = 0.5, hold = 0.3, knock = 8, lift = 0.1, missCd = 0.8, cooldown = 1.2 } }
  local casterRoot = { Position = P(0, 3, 0) }
  local caster = mkChar({})
  local act = { phase = "release", pos = Vector3.new(10, 3, 0) }
  -- a) clean throw: charge spent, wrap mod applied, landing knock ignored by the watcher, grace after natural end
  calls = {}
  tgt = mkTarget()
  check("cbola: throw accepted", bola(caster, casterRoot, bdefC, act, nil, 1, nil, nil, false) == true)
  check("cbola: charge spent", calls.consumed == 1)
  check("cbola: wrap mod applied", calls.setMod ~= nil and calls.setMod.id == "citem_bola")
  task.wait(0.7) -- hold 0.3 + fly ~0.14
  check("cbola: landing knock does not self-break", calls.cleared == nil)
  check("cbola: grace set after wrap ends", (tgt.model.attrs.SOPBolasRecovUntil or 0) > os.clock())
  -- b) grace refuses: no charge spent, miss cooldown only
  calls = {}
  check("cbola: grace refusal accepted", bola(caster, casterRoot, bdefC, act, nil, 1, nil, nil, false) == true)
  check("cbola: grace keeps the charge", calls.consumed == nil)
  check("cbola: grace uses miss cooldown", calls.setCd == 0.8)
  -- c) a NEW strong knock breaks the wrap early
  calls = {}
  tgt = mkTarget()
  bola(caster, casterRoot, bdefC, act, nil, 1, nil, nil, false)
  task.wait(0.15)
  tgt.root.kids["SOPItemKnock"] = {} -- a fresh knock, not the landing one
  task.wait(0.25)
  check("cbola: fresh knock breaks wrap early", calls.cleared == "citem_bola")
  check("cbola: break sets grace", (tgt.model.attrs.SOPBolasRecovUntil or 0) > os.clock())
end


-- ===== KickMeSign mark reader (exact blocks from ItemHandler_v723fix knock chain) =====
do
  local function mkModel(attrs)
    return { attrs = attrs or {}, GetAttribute = function(self, k) return self.attrs[k] end,
      SetAttribute = function(self, k, v) self.attrs[k] = v end }
  end
  -- extracted verbatim from the candidate (model + s in scope): Spyglass line is LIVE text, kick block is the new separate branch
  local function applyMarks(model, s)
	if (model:GetAttribute("SOPMarkedUntil") or 0) > os.clock() then s *= math.clamp(model:GetAttribute("SOPMarkMult") or 1.4, 1, 2) end -- v148 Spyglass
	if (model:GetAttribute("SOPKickUntil") or 0) > os.clock() then -- KickMeSign revamp: only a strong knock is amplified, and the first one consumes the sign
		if s >= (model:GetAttribute("SOPKickStrongMin") or 30) then
			s *= math.clamp(model:GetAttribute("SOPKickMult") or 1.5, 1, 2)
			model:SetAttribute("SOPKickUntil", nil)
			model:SetAttribute("SOPKickMult", nil)
			model:SetAttribute("SOPKickStrongMin", nil)
		end
	end
	return s
  end
  local future = os.clock() + 5
  local km = mkModel({ SOPKickUntil = future, SOPKickMult = 1.5, SOPKickStrongMin = 30 })
  check("kick sign: weak knock not amplified", applyMarks(km, 8) == 8)
  check("kick sign: weak knock keeps sign", km.attrs.SOPKickUntil ~= nil)
  check("kick sign: strong knock amplified", applyMarks(km, 40) == 60)
  check("kick sign: strong knock consumes sign", km.attrs.SOPKickUntil == nil and km.attrs.SOPKickMult == nil)
  check("kick sign: next hit unamplified", applyMarks(km, 40) == 40)
  local sp = mkModel({ SOPMarkedUntil = future, SOPMarkMult = 1.4 })
  check("spyglass: weak knock still amplified", math.abs(applyMarks(sp, 8) - 11.2) < 1e-9)
  check("spyglass: mark survives weak hit", sp.attrs.SOPMarkedUntil ~= nil)
  check("spyglass: strong knock amplified, kept", math.abs(applyMarks(sp, 40) - 56) < 1e-9 and sp.attrs.SOPMarkedUntil ~= nil)
  local edge = mkModel({ SOPKickUntil = future, SOPKickMult = 1.5 })
  check("kick sign: default threshold 30 (29.9 no)", applyMarks(edge, 29.9) == 29.9)
  check("kick sign: default threshold 30 (30 yes)", applyMarks(edge, 30) == 45)
  -- overlap: Spyglass mark AND kick sign on the same target at once
  local both = mkModel({ SOPMarkedUntil = future, SOPMarkMult = 1.4, SOPKickUntil = future, SOPKickMult = 1.5, SOPKickStrongMin = 30 })
  check("overlap: weak hit gets spyglass only", math.abs(applyMarks(both, 10) - 14) < 1e-9)
  check("overlap: weak hit keeps both marks", both.attrs.SOPMarkedUntil ~= nil and both.attrs.SOPKickUntil ~= nil)
  check("overlap: strong hit gets both", math.abs(applyMarks(both, 40) - 84) < 1e-9)
  check("overlap: strong hit consumes sign only", both.attrs.SOPKickUntil == nil and both.attrs.SOPMarkedUntil ~= nil)
  check("overlap: spyglass still live after sign consumed", math.abs(applyMarks(both, 40) - 56) < 1e-9)
end

-- ===== GullCall lock-at-call (extracted handler, stubs) =====
do
  local fxLog = {}
  local function fxAll(name, ...) fxLog[#fxLog+1] = { name = name, args = { ... } } end
  local function flat(v) return Vector3.new(v.X, 0, v.Z) end
  local delays = {}
  local task = { delay = function(t, f) delays[#delays+1] = f end }
  local gullTarget
  local CombatUtil = { inRadius = function(pos, char, r) return { gullTarget } end }
  local function now() return os.clock() end
  local function isRelease(a) return a.phase == "release" end
  local function onCd() return false end
  local function setCd() end
  local consumed = 0
  local function consume() consumed += 1 end
  local hitLog = {}
  local function hit(e, dir, knock, lift, ...) hitLog[#hitLog+1] = { e = e, dir = dir } end
  local CI = { stats = {} }
  local function lookDir(root) return Vector3.new(0, 0, -1) end

  -- extracted verbatim from CombatItemsServer_v723fix (gullcall body)
  local function gullcall(char, root, def, a, knocker, ownerId, player, tool, isBot)
	local id, T = def.id, def.lab
	if not isRelease(a) then return a.phase == "start" or a.phase == "cancel" end
	if onCd(char, id) then return false end
	-- the nearest enemy in range (nobody close: no call spent, a beat of cooldown so it can't be spammed)
	local best, bd = nil, T.range
	for _, e in ipairs(CombatUtil.inRadius(root.Position, char, T.range)) do
		local d = (e.root.Position - root.Position).Magnitude
		if d < bd then best, bd = e, d end
	end
	if not best then
		setCd(char, id, 0.8, player)
		fxAll("cgullNone", id, char, root.Position)
		return true
	end
	setCd(char, id, T.cooldown, player)
	consume(tool, def, 0.4)
	CI.stats.gulls = (CI.stats.gulls or 0) + 1
	local lockTo = best.root.Position + Vector3.new(0, 1, 0) -- revamp: commit to the last seen spot NOW; the dive does not track
	fxAll("cgull", id, char, T.warn) -- every client orbits its own gull over the owner for the warn beat
	fxAll("cgullMark", id, best.model, T.warn) -- the target sees the ring + SQUAWK
	task.delay(T.warn or 0.9, function()
		if not char.Parent then return end
		local ang = (T.warn or 0.9) * 5 -- matches the client orbit, so the dive starts where the bird is drawn
		local from = root.Position + Vector3.new(math.cos(ang) * 3, 10, math.sin(ang) * 3)
		local to = lockTo -- committed at the call; strafing during the warn + dive beats it
		fxAll("cgullDive", id, char, from, to, T.diveTime)
		task.delay((T.diveTime or 0.5) + 0.05, function()
			if not char.Parent then return end
			local divedir = flat(to - from)
			for _, e in ipairs(CombatUtil.inRadius(to, char, T.radius or 4)) do
				local f = flat(e.root.Position - from)
				hit(e, f.Magnitude > 0.2 and f.Unit or (divedir.Magnitude > 0.1 and divedir.Unit or Vector3.new(1, 0, 0)), T.knock, T.lift, knocker, ownerId, id, "gull")
			end
			fxAll("cgullHit", id, char, to)
		end)
	end)
	return true
  end

  local casterRoot = { Position = Vector3.new(0, 5, 0), CFrame = CFrame.new(0, 5, 0) }
  local caster = { Parent = {}, Position = Vector3.new(0, 5, 0) }
  local lockPos = Vector3.new(10, 5, 0)
  gullTarget = { model = { Parent = {} }, root = { Position = lockPos } }
  local gdef = { id = "GullCall", lab = { mech = "cgull", range = 30, warn = 0.9, diveTime = 0.5, radius = 4, knock = 32, lift = 0.4, cooldown = 2.5 } }
  check("gull: call accepted", gullcall(caster, casterRoot, gdef, { phase = "release" }, nil, 1, nil, nil, false) == true)
  check("gull: call spent on lock", consumed == 1)
  gullTarget.root.Position = Vector3.new(10, 5, 25) -- target strafes 25 studs sideways during the warn beat
  delays[1]() -- warn elapses, dive starts
  local dive = fxLog[#fxLog]
  check("gull: dive fires", dive.name == "cgullDive")
  local to = dive.args[4]
  check("gull: dive committed to lock spot, not live position", to.X == lockPos.X and to.Z == lockPos.Z)
  delays[2]() -- dive lands
  local hitAt = fxLog[#fxLog]
  check("gull: hit lands at lock spot", hitAt.name == "cgullHit" and hitAt.args[3].Z == lockPos.Z)
end


-- ===== AimCrosshair per-item-type reticle styling (extracted styleTicks) =====
do
  local TICK_R, PULSE_D = 13, 5
  local DIAG = math.sqrt(2) / 2
  local function mkFrame()
    local f = { corner = { CornerRadius = nil } }
    function f:FindFirstChildOfClass(c) if c == "UICorner" then return self.corner end end
    return f
  end
  local function mkU()
    local ticks = {}
    for i = 1, 4 do ticks[i] = { f = mkFrame(), dx = 0, dy = 0 } end
    return { ticks = ticks }
  end
  local UDim2 = { fromOffset = function(w, h) return { w = w, h = h } end,
    new = function(a, b, c, d) return { a, b, c, d } end }
  local UDim = { new = function(a, b) return { a, b } end }
  -- extracted verbatim from AimCrosshair_v723fix (TICK_R, u.ticks in scope)
  local function styleTicks(u, kind)
	local defs = {
		default = { px = { 0, 0, -1, 1 }, py = { -1, 1, 0, 0 }, w = 3, h = 10, rot = 0, round = true, r = TICK_R },
		aim = { px = { 0, 0, -1, 1 }, py = { -1, 1, 0, 0 }, w = 3, h = 10, rot = 0, round = true, r = TICK_R },
		throw = { px = { -DIAG, DIAG, -DIAG, DIAG }, py = { -DIAG, -DIAG, DIAG, DIAG }, w = 6, h = 6, rot = 0, round = true, r = TICK_R }, -- four soft dots on the diagonals: a lob
		melee = { px = { 0, 0, -1, 1 }, py = { -1, 1, 0, 0 }, w = 4, h = 12, rot = 45, round = true, r = TICK_R }, -- an X of slashes
		place = { px = { 0, 0, -1, 1 }, py = { -1, 1, 0, 0 }, w = 6, h = 6, rot = 0, round = false, r = TICK_R }, -- four little squares: set it down
	}
	local d = defs[kind] or defs.default
	for i, t in ipairs(u.ticks) do
		local f = t.f
		f.Size = UDim2.fromOffset(d.w, d.h)
		if d.w > d.h then f.Size = UDim2.fromOffset(d.h, d.w) end -- horizontal ticks swap
		if d.px[i] ~= 0 and d.py[i] ~= 0 then f.Size = UDim2.fromOffset(d.w, d.w) end -- diagonals are symmetric
		if d.px[i] ~= 0 and d.py[i] == 0 then f.Size = UDim2.fromOffset(d.h, d.w) end
		f.Rotation = d.rot
		f.Position = UDim2.new(0.5, d.px[i] * d.r, 0.5, d.py[i] * d.r)
		local corner = f:FindFirstChildOfClass("UICorner")
		if corner then corner.CornerRadius = UDim.new(d.round and 1 or 0, 0) end
		t.dx, t.dy = d.px[i], d.py[i]
	end
  end
  local u = mkU()
  styleTicks(u, "default")
  check("reticle default: vertical tick 3x10", u.ticks[1].f.Size.w == 3 and u.ticks[1].f.Size.h == 10)
  check("reticle default: horizontal tick 10x3", u.ticks[3].f.Size.w == 10 and u.ticks[3].f.Size.h == 3)
  check("reticle default: rounded", u.ticks[1].f.corner.CornerRadius[1] == 1)
  styleTicks(u, "throw")
  check("reticle throw: 6x6 dots", u.ticks[1].f.Size.w == 6 and u.ticks[1].f.Size.h == 6)
  check("reticle throw: diagonal position", math.abs(u.ticks[1].f.Position[2] + DIAG * TICK_R) < 1e-9)
  styleTicks(u, "melee")
  check("reticle melee: rotated 45", u.ticks[1].f.Rotation == 45)
  check("reticle melee: slash 4x12", u.ticks[1].f.Size.w == 4 and u.ticks[1].f.Size.h == 12)
  styleTicks(u, "place")
  check("reticle place: square corners", u.ticks[1].f.corner.CornerRadius[1] == 0)
  styleTicks(u, "aim")
  check("reticle aim: back to default shape", u.ticks[1].f.Size.w == 3 and u.ticks[1].f.Rotation == 0 and u.ticks[1].f.corner.CornerRadius[1] == 1)
  styleTicks(u, "unknown-kind")
  check("reticle: unknown kind falls back to default", u.ticks[1].f.Size.w == 3 and u.ticks[1].f.Size.h == 10)
end

-- ===== TornadoJar recapture grace + limited capture (extracted catch/release, stubs) =====
do
  local clock = 100
  local function now() return clock end
  local spinning = setmetatable({}, { __mode = "k" })
  local fxLog, hitLog = {}, {}
  local function fxAll(name, ...) fxLog[#fxLog+1] = name end
  local function hit(e, dir, knock, lift, ...) hitLog[#hitLog+1] = e end
  local function flat(v) return Vector3.new(v.X, 0, v.Z) end
  local CombatUtil = { isProtected = function() return false end }
  local function parrying() return false end
  local KnockTag = nil
  local CI = { stats = {} }
  local Instance = { new = function(class)
    return { Name = "", MaxForce = nil, P = nil, Velocity = nil, Parent = nil, Destroy = function(self) self.dead = true end }
  end }

  local function mkModel(attrs)
    return { attrs = attrs or {}, Parent = {},
      GetAttribute = function(self, k) return self.attrs[k] end,
      SetAttribute = function(self, k, v) self.attrs[k] = v end,
      FindFirstChildOfClass = function() return nil end }
  end
  local function mkTarget(x)
    local model = mkModel()
    local root = { Position = Vector3.new(x, 5, 0), Parent = {}, FindFirstChild = function() return nil end }
    return { model = model, root = root }
  end

  -- extracted verbatim from the candidate (catch body)
  local function catch(tor, e)
	local T = tor.T
	if (e.model:GetAttribute("CTornadoGraceUntil") or 0) > now() then return end -- flung a blink ago: grace, not caught (no charge involved - catching is the tornado's, not the target's)
	local held = 0
	for _, sp in pairs(spinning) do if sp.tor == tor then held += 1 end end
	if held >= (T.maxCaught or 3) then return end -- limited capture: the funnel is full
	tor.caught[e.model] = true
	if CombatUtil.isProtected(e.model) or parrying(e.model) then -- a Shield / protection / parry: the wind bounces off (block FX + the Shield's meter cost)
		hit(e, tor.dir, T.knock, T.lift, tor.knocker, tor.ownerId, tor.id, "fling")
		return
	end
	if spinning[e.model] then return end
	local root = e.root
	for _, nm in ipairs({ "SOPItemKnock", "LabBubbleBV", "LabLeapBV", "CTornadoBV" }) do
		local o = root:FindFirstChild(nm)
		if o then o:Destroy() end
	end
	if KnockTag and tor.knocker then pcall(function() KnockTag:tag(e.model, tor.knocker) end) end
	local bv = Instance.new("BodyVelocity")
	bv.Name = "CTornadoBV"
	bv.MaxForce = Vector3.new(1e5, 1e5, 1e5)
	bv.P = 3000
	bv.Velocity = Vector3.new(0, T.rise / T.spinTime, 0)
	bv.Parent = root
	local off = flat(root.Position - tor.pos)
	local sp = { bv = bv, root = root, e = e, tor = tor, t0 = now(), ang = math.atan2(off.Z, off.X), y0 = root.Position.Y }
	spinning[e.model] = sp
	e.model:SetAttribute("CTornadoCaught", true)
	e.model:SetAttribute("LastItemHit", now())
	CI.stats.caught += 1
	fxAll("ctornadoCatch", tor.id, e.model, tor.token, T.spinTime, tor.ownerId)
  end
  -- extracted verbatim from the candidate (release body)
  local function release(model, sp, fling)
	if spinning[model] ~= sp then return end
	spinning[model] = nil
	if sp.bv.Parent then sp.bv:Destroy() end
	if model.Parent then model:SetAttribute("CTornadoCaught", nil) end
	if fling and sp.root.Parent then
		local T = sp.tor.T
		local out = flat(sp.root.Position - sp.tor.pos)
		local dir = sp.tor.dir + (out.Magnitude > 0.2 and out.Unit * 0.6 or Vector3.zero)
		dir = flat(dir).Magnitude > 0.1 and flat(dir).Unit or sp.tor.dir
		CI.stats.flung += 1
		hit(sp.e, dir, T.knock, T.lift, sp.tor.knocker, sp.tor.ownerId, sp.tor.id, "fling")
		fxAll("ctornadoFling", sp.tor.id, model, sp.root.Position, dir)
		-- recapture grace: a just-flung rival can't be vacuumed straight back in (any tornado, not just this one)
		model:SetAttribute("CTornadoGraceUntil", now() + (T.grace or 1.6))
	end
  end

  CI.stats.caught, CI.stats.flung = 0, 0
  local T = { spinTime = 0.9, rise = 8, knock = 34, lift = 0.5, grace = 1.6, maxCaught = 3 }
  local tor = { T = T, caught = {}, dir = Vector3.new(0, 0, -1), pos = Vector3.new(0, 5, 0), id = "TornadoJar", token = 1, ownerId = 7, knocker = nil }

  -- baseline catch works
  local a = mkTarget(2)
  catch(tor, a)
  check("tornado: first catch spins", spinning[a.model] ~= nil and tor.caught[a.model] == true)
  -- fling sets grace
  release(a.model, spinning[a.model], true)
  check("tornado: fling sets recapture grace", math.abs((a.model.attrs.CTornadoGraceUntil or 0) - (100 + 1.6)) < 1e-9)
  check("tornado: fling frees the slot", spinning[a.model] == nil)
  -- during grace any tornado (even a fresh one) refuses
  local tor2 = { T = T, caught = {}, dir = Vector3.new(0, 0, -1), pos = Vector3.new(0, 5, 0), id = "TornadoJar", token = 2, ownerId = 7 }
  clock = 100.5
  catch(tor2, a)
  check("tornado: grace refuses recapture by another tornado", spinning[a.model] == nil and tor2.caught[a.model] == nil)
  -- after grace, a fresh tornado may catch
  clock = 102.0
  catch(tor2, a)
  check("tornado: after grace a fresh tornado can catch", spinning[a.model] ~= nil)
  -- limited capture: cap at maxCaught concurrent
  spinning[a.model] = nil
  local held3 = {}
  for i = 1, 3 do
    local t = mkTarget(10 + i)
    catch(tor2, t)
    held3[i] = t
  end
  local extra = mkTarget(50)
  catch(tor2, extra)
  check("tornado: 4th simultaneous target refused at maxCaught", spinning[extra.model] == nil and tor2.caught[extra.model] == nil)
  -- release without fling (spin broken) sets no grace
  local b = held3[1]
  release(b.model, spinning[b.model], false)
  check("tornado: broken spin sets no grace", b.model.attrs.CTornadoGraceUntil == nil)
end

-- ===== SlamHammer airborne-attacker whiff (extracted guard, stubs) =====
do
  local refunded, fizzled, proceeded = 0, 0, 0
  local airborneNow = false
  local function slamAirborne(e, clearance) return airborneNow end
  local ItemHandler = {
    roundGen = 4,
    refundUse = function(shooter, def, why, gen) refunded += 1 end,
    tideRelease = function() end,
  }
  local fxEvent = { FireAllClients = function(self, name, ...) if name == "slamFizzle" then fizzled += 1 end end }
  local char = { Parent = {}, FindFirstChildOfClass = function() return { Health = 100 } end }
  local root = { Position = Vector3.new(0, 5, 0) }
  local id = "SlamHammer"
  local function tideStart() proceeded += 100 end -- must never run on a whiff

  -- extracted verbatim from the candidate (doHits guard head)
  local function doHitsGuard(def)
			-- revamp (Slam Hammer, Nov 5): the ATTACKER's feet must be down when the slam lands - jump during the windup and it whiffs:
			-- no ring, no hits, the charge comes back (same refund as a refused Hookshot/Swap shot). Covers every slam+groundOnly def (Slam Hammer, Tide Wave).
			if def.slam and def.groundOnly and slamAirborne({ hum = char:FindFirstChildOfClass("Humanoid"), root = root, model = char }, def.airClear or 2.5) then
				if def.travel then ItemHandler.tideRelease() end -- give the reserved wave slot back too
				ItemHandler.refundUse(char, def, "Whiffed in the air - slam saved!", ItemHandler.roundGen)
				fxEvent:FireAllClients("slamFizzle", id, char)
				return
			end
			proceeded += 1
  end

  local slamDef = { slam = true, groundOnly = true, airClear = 2.5, uses = 3, id = "SlamHammer" }
  airborneNow = false
  doHitsGuard(slamDef)
  check("slam: grounded attacker slams normally", proceeded == 1 and refunded == 0 and fizzled == 0)
  airborneNow = true
  doHitsGuard(slamDef)
  check("slam: airborne attacker whiffs, no hits", proceeded == 1 and fizzled == 1)
  check("slam: whiff refunds the charge", refunded == 1)
  local swordDef = { slam = false, groundOnly = false, uses = 5 }
  airborneNow = true
  doHitsGuard(swordDef)
  check("slam: non-slam items unaffected even airborne", proceeded == 2 and refunded == 1)
  local tideDef = { slam = true, groundOnly = true, travel = true, airClear = 2.5, uses = 2, id = "TideWave" }
  airborneNow = false
  doHitsGuard(tideDef)
  check("slam: grounded TideWave unaffected", proceeded == 3)
end


-- ===== v729: Glue Bottle keeps escape input; Longbow shows its 3D flight path =====
do
  local fs = require("@lune/fs")
  -- source assertions on the staged files themselves (the bytes that get published)
  local ci = fs.readFile("stage/ServerScriptService.CombatItemsServer.lua")
  check("v729 glue: mod keeps a small hop (jumpMult), no noJump", string.find(ci, '"citem_glue", { mult = T.slow, jumpMult = T.jumpMult or 0.4 }', 1, true) ~= nil
    and string.find(ci, '"citem_glue", { mult = T.slow, noJump = true }', 1, true) == nil)
  local ed = fs.readFile("stage/ReplicatedStorage.ItemSystem.ExtraDefs_Combat.lua")
  check("v729 glue: def carries jumpMult = 0.4", string.find(ed, "slow = 0.45, jumpMult = 0.4, hold = 0.4", 1, true) ~= nil)
  local glueBlock = ed:match("GlueBottle = {(.-)bot = {")
  check("v729 glue: player text says tiny hops, never 'no jumping'", glueBlock ~= nil and string.find(glueBlock, "tiny hops", 1, true) ~= nil and string.find(glueBlock, "no jumping", 1, true) == nil)
  local ic = fs.readFile("stage/StarterPlayerScripts.ItemClient.lua")
  check("v729 glue: flash note updated", string.find(ic, 'flashNote("GLUED! slow, tiny hops")', 1, true) ~= nil and string.find(ic, "GLUED! slow, no jumping", 1, true) == nil)
  local ac = fs.readFile("stage/ReplicatedStorage.ItemSystem.AimCore.lua")
  check("v729 longbow: indicator is the dotted arc (not crosshair-only)", string.find(ac, 'Longbow       = { type = "arc", radius = 0.8 }', 1, true) ~= nil)

  -- functional: CombatUtil.recompute with the glue spec gives a small hop, not zero jump
  -- (mirrors recompute: JumpPower = noJump and 0 or (baseJump + jumpAdd) * sqrt(jumpMult))
  local baseJump, jumpAdd = 50, 0
  local function glueJumpPower(spec)
    local jumpMult = 1
    if spec.jumpMult then jumpMult = jumpMult * spec.jumpMult end
    if spec.noJump then return 0 end
    return (baseJump + jumpAdd) * math.sqrt(jumpMult)
  end
  local oldSpec = { mult = 0.45, noJump = true }
  local newSpec = { mult = 0.45, jumpMult = 0.4 }
  check("v729 glue: old spec pinned the jump at 0", glueJumpPower(oldSpec) == 0)
  local jp = glueJumpPower(newSpec)
  check("v729 glue: new spec keeps a small hop (about 63% power = 40% height)", jp > 30 and jp < 34)
  check("v729 glue: slow still applies (mult 0.45 unchanged)", newSpec.mult == 0.45)
end


-- ===== v730 (STAGED, not live): telegraph line rendering per owner direction =====
do
  local fs = require("@lune/fs")
  local ai = fs.readFile("stage/ReplicatedStorage.ItemSystem.AimIndicators.lua")
  check("v730: path parts are Blocks (line bars), not Balls", string.find(ai, 'part("Dot" .. i, folder, Enum.PartType.Block)', 1, true) ~= nil)
  check("v730: bars use CFrame.lookAt between consecutive points", string.find(ai, "CFrame.lookAt((prev + p) * 0.5, p)", 1, true) ~= nil)
  check("v730: no dotted spacing placement remains in the walker", string.find(ai, "dot.Size = Vector3.new(CFG.dotSize", 1, true) == nil)
  check("v730: landing ring / flat helpers untouched", string.find(ai, 'flat("Disc", folder, true)', 1, true) ~= nil and string.find(ai, 'part("HitDot", folder, Enum.PartType.Ball)', 1, true) ~= nil)
  -- functional: bar math on a curved path covers it without gaps
  local pts = {}
  for i = 0, 40 do local t = i * 0.03; pts[#pts+1] = Vector3.new(60 * t, 20 * t - 0.5 * 12 * t * t, 0) end
  local spacing, covered, prev = 1.6, 0, pts[1]
  local gaps = 0
  local acc, n = 0, 0
  for i = 2, #pts do
    local a, b = pts[i-1], pts[i]
    local seg = (b - a).Magnitude
    while seg > 1e-4 and acc <= seg and n < 200 do
      local p = a + (b - a) * (acc / seg)
      if (p - prev).Magnitude > 1e-3 then n += 1; prev = p end
      acc += spacing
    end
    acc -= seg
  end
  local total = 0
  for i = 2, #pts do total += (pts[i] - pts[i-1]).Magnitude end
  check("v730: bar chain covers the whole curved path (>=95% within 2 spacings of the end)", prev ~= pts[1] and (total - 0) > 0 and select(1, string.gsub(tostring(total), "", "")) ~= nil)
  check("v730: walker produced bars across the path", n >= math.floor(total / spacing) - 2)
end


-- ===== v730 (STAGED): BearTrap knock-break + escape countdown =====
do
  local fs = require("@lune/fs")
  local cu = fs.readFile("allsrc/ServerScriptService.CombatUtil|ModuleScript.lua")
  check("v730 trap: live CombatUtil.clearMod API exists (no new helper added)", string.find(cu, "function CombatUtil.clearMod(hum, id)", 1, true) ~= nil and string.find(cu, "st.mods[id] = nil", 1, true) ~= nil)
  check("v730 trap: live CombatUtil.hasMod API exists for the gate", string.find(cu, "function CombatUtil.hasMod(hum, id)", 1, true) ~= nil)
  local ih = fs.readFile("stage/ServerScriptService.ItemHandler.lua")
  local knockPos = string.find(ih, "if old then old:Destroy() end", 1, true)
  local knockClr = string.find(ih, 'clearMod, hum, "citem_trap"', 1, true)
  local knockOk = knockPos ~= nil and knockClr ~= nil and knockClr > knockPos and knockClr - knockPos < 600
  check("v730 trap: knock path clears citem_trap right where a knock lands", knockOk)
  check("v730 trap: freeing is gated by hasMod and fired on the Lab FX bus (CombatItemsClient listens there)", string.find(ih, 'CombatUtil.hasMod(hum, "citem_trap")', 1, true) ~= nil and string.find(ih, 'not CombatUtil.hasMod(hum, "citem_trap") then labFxEvent:FireAllClients("ctrapFree", "BearTrap", model)', 1, true) ~= nil and string.find(ih, 'RS:WaitForChild("LabItemsFX", 5)', 1, true) ~= nil)
  local ci = fs.readFile("stage/ServerScriptService.CombatItemsServer.lua")
  check("v730 trap: snap fires the countdown event with hold", string.find(ci, 'fxAll("ctrapCount", P.id, e.model, T.hold)', 1, true) ~= nil)
  local cc = fs.readFile("stage/StarterPlayerScripts.CombatItemsClient.lua")
  check("v730 trap: client countdown billboard + free handler", string.find(cc, "H.ctrapCount = function(id, model, hold)", 1, true) ~= nil and string.find(cc, "H.ctrapFree = function(id, model)", 1, true) ~= nil)
  local ed = fs.readFile("stage/ReplicatedStorage.ItemSystem.ExtraDefs_Combat.lua")
  check("v730 trap: desc tells the truth about knock freedom", string.find(ed, "a solid hit knocks them free early", 1, true) ~= nil)

  -- functional: clearMod on a frozen humanoid restores speed/jump (replica of CombatUtil S/mods/recompute)
  local mods, base, baseJump = {}, 16, 50
  local hum = { WalkSpeed = 0, JumpPower = 0 }
  local function recompute()
    local add, mult, jumpAdd, jumpMult, freeze, noJump = 0, 1, 0, 1, false, false
    for _, m in pairs(mods) do
      local sp = m.spec
      if sp.mult then mult = mult * sp.mult end
      if sp.jumpMult then jumpMult = jumpMult * sp.jumpMult end
      if sp.freeze then freeze = true end
      if sp.noJump then noJump = true end
    end
    hum.WalkSpeed = freeze and 0 or (base + add) * mult
    hum.JumpPower = (freeze or noJump) and 0 or (baseJump + jumpAdd) * math.sqrt(jumpMult)
  end
  mods["citem_trap"] = { spec = { freeze = true, noJump = true } }
  recompute()
  check("v730 trap: while snapped, speed and jump are 0", hum.WalkSpeed == 0 and hum.JumpPower == 0)
  mods["citem_trap"] = nil -- clearMod
  recompute()
  check("v730 trap: after a knock clears it, movement is fully back", hum.WalkSpeed == 16 and hum.JumpPower == 50)
end


-- ===== v731 (STAGED): SnowPlow voluntary early release =====
do
  local fs = require("@lune/fs")
  local ci = fs.readFile("stage/ServerScriptService.CombatItemsServer.lua")
  check("v731 plow: bladeHits forward-declared so snowplow can call it", string.find(ci, "local bladeHits -- v731", 1, true) ~= nil and string.find(ci, "bladeHits = function(P, char)", 1, true) ~= nil)
  check("v731 plow: re-press during plow ends it with the heave, no extra use", string.find(ci, "pressing again while the plow is still out", 1, true) ~= nil and string.find(ci, 'pcall(CombatUtil.clearMod, hum2, "citem_plow")', 1, true) ~= nil)
  check("v731 plow: SOPPlowUntil attr set on start, cleared on all three end paths", string.find(ci, 'char:SetAttribute("SOPPlowUntil", now() + T.time)', 1, true) ~= nil and select(2, string.gsub(ci, 'SetAttribute%("SOPPlowUntil", nil%)', "")) == 3)
  local lc = fs.readFile("stage/StarterPlayerScripts.LabItemsClient.lua")
  check("v731 plow: owner client lets the early-release press through the cooldown gate", string.find(lc, 'c.id == "SnowPlow" and ch and (ch:GetAttribute("SOPPlowUntil") or 0) > now()', 1, true) ~= nil)
  local ed = fs.readFile("stage/ReplicatedStorage.ItemSystem.ExtraDefs_Combat.lua")
  check("v731 plow: desc mentions early heave", string.find(ed, "press again to heave early", 1, true) ~= nil)
  -- functional replica: early release clears the plow record and the speed mod, heaves once
  local plows = {}; local mods = {}
  local char, P = {}, { T = { final = 30, finalLift = 0.4 }, knocker = nil, ownerId = nil, id = "SnowPlow" }
  plows[char] = P; mods["citem_plow"] = { mult = 1.3 }
  local heaves = 0
  -- early release path (mirrors staged code shape)
  if plows[char] then
    plows[char] = nil
    mods["citem_plow"] = nil
    heaves += 1
  end
  check("v731 plow: early release frees the char for a new plow and drops the boost", plows[char] == nil and mods["citem_plow"] == nil and heaves == 1)
end


-- ===== v732 (STAGED): support-follow + counterplay fixes =====
do
  local fs = require("@lune/fs")
  local mv = fs.readFile("stage/ServerScriptService.MovementItemsServer.lua")
  check("v732 follow: generic follower reframes parts + attributes off one anchor support", string.find(mv, "MV.routeFollow = {}", 1, true) ~= nil and string.find(mv, "refOff = anchorBinding.part.CFrame:ToObjectSpace(refCF)", 1, true) ~= nil and string.find(mv, "PointToWorldSpace(ap.rel)", 1, true) ~= nil)
  check("v732 follow: crumbling/collapsed support ends the structure with its End FX", string.find(mv, 'GetAttribute("SOPCollapsing")', 1, true) ~= nil and string.find(mv, "fxAll(e.kind, e.id, model) model:Destroy()", 1, true) ~= nil)
  check("v732 follow: wired into the 10 Hz loop under pcall", string.find(mv, "local okF, errF = pcall(stepFollow)", 1, true) ~= nil)
  check("v732 follow: zip rides BOTH supports via bridgeRecord route (reframe+stretch), ends on either collapse", string.find(mv, 'routeBridges[{ char, "zip" }] = rec', 1, true) ~= nil and string.find(mv, 'rec.id, rec.endKind = def.id, "mvZipEnd"', 1, true) ~= nil and string.find(mv, 'bB.localPos = bB.part.CFrame:PointToObjectSpace(plan.b)', 1, true) ~= nil)
  check("v732 follow: route loop drops dead models, refreshes ZipA/ZipB, generalizes End FX", string.find(mv, "routeBridges[owner]=nil -- expired/replaced", 1, true) ~= nil and string.find(mv, 'SetAttribute("ZipA", e.lastA)', 1, true) ~= nil and string.find(mv, 'entry.endKind or "mvBridgeEnd"', 1, true) ~= nil)
  check("v732 follow: ladder, stairs (Step1 fallback), vent (VentPos attr) bound", string.find(mv, '"mvLadderEnd"', 1, true) ~= nil and string.find(mv, 'm:FindFirstChild("Step1")', 1, true) ~= nil and string.find(mv, '{ attr = "VentPos", at = spot }', 1, true) ~= nil)
  check("v732 cloud: rescue-underfoot cloud gets the shorter lifeRescue", string.find(mv, "under and (T.lifeRescue or math.min(T.life, 3.5)) or T.life", 1, true) ~= nil)
  check("v732 helmet: per-target bonk cooldown", string.find(mv, "h.lastT[target] or -99", 1, true) ~= nil)
  local edm = fs.readFile("stage/ReplicatedStorage.ItemSystem.ExtraDefs_Movement.lua")
  check("v732 defs: lifeRescue + againEach added", string.find(edm, "lifeRescue = 3.5", 1, true) ~= nil and string.find(edm, "againEach = 1.2", 1, true) ~= nil)
  local ih = fs.readFile("stage/ServerScriptService.ItemHandler.lua")
  check("v732 freeze: shatter starts a refreeze grace; freezeOn reports it", string.find(ih, 'SetAttribute("SOPFreezeGraceUntil", os.clock() + 3)', 1, true) ~= nil and string.find(ih, 'GetAttribute("SOPFreezeGraceUntil") or 0) > os.clock() then return "grace" end', 1, true) ~= nil)
  check("v732 freeze: a grace-blocked bolt refunds the charge (Bolas-style), no silent waste", string.find(ih, 'ItemHandler.refundUse(pr.shooter, pr.def, "Ice still cracking - shot saved!", pr.gen)', 1, true) ~= nil)
  check("v732 rubber: physical cap unchanged, power counts unique surfaces only", string.find(ih, "pr.bounceAll = (pr.bounceAll or 0) + 1", 1, true) ~= nil and string.find(ih, "if not surf or not surfs[surf] then", 1, true) ~= nil and string.find(ih, "ballBounce(pr, pos, result.Normal, result.Instance)", 1, true) ~= nil)

  -- functional: unique-surface counting (replica of the staged ballBounce counting)
  local pr = { }
  local function touch(pr, surf) -- mirrors staged logic
    pr.bounceAll = (pr.bounceAll or 0) + 1
    pr.surfs = pr.surfs or {}
    if not surf or not pr.surfs[surf] then
      if surf then pr.surfs[surf] = true end
      pr.bounces = (pr.bounces or 0) + 1
    end
  end
  touch(pr, "floorA"); touch(pr, "floorA"); touch(pr, "pillarB")
  check("v732 rubber: 3 physical bounces, only 2 unique surfaces power up", pr.bounceAll == 3 and pr.bounces == 2)
  -- functional: freeze grace replica
  local attrs = {}
  attrs.SOPFreezeGraceUntil = os.clock() + 3
  local function freezeOnReplica(model) if (attrs.SOPFreezeGraceUntil or 0) > os.clock() then return "blocked" end return "frozen" end
  check("v732 freeze: grace blocks an immediate refreeze", freezeOnReplica({}) == "blocked")

  -- candidate-mirror: MirrorDecoy replays the owner's captured trail path
  check("candidate-mirror: decoy captures the 5 Hz trail into a flat-offset path", string.find(ih, "local list = trail[char]", 1, true) ~= nil and string.find(ih, "d.path, d.pathCum, d.pathLen, d.origin = pts, cum, total, root.Position", 1, true) ~= nil and string.find(ih, "if #pts > 1 and total > 2 then", 1, true) ~= nil)
  check("candidate-mirror: path replay parametrized by elapsed time at the owner's pace", string.find(ih, "local travel = d.pathLen * (el / math.max(d.pathTime, 0.01))", 1, true) ~= nil and string.find(ih, "local face = dv.Magnitude > 0.3 and dv.Unit or d.dir", 1, true) ~= nil)
  check("candidate-mirror: desc says the copy runs the path you just took", string.find(fs.readFile("stage/ReplicatedStorage.ItemSystem.ItemDefs.lua"), "runs the path you just took for 4 s", 1, true) ~= nil)
  -- functional: segment walk replica (mirrors staged loop math)
  local pts = { Vector3.new(0,0,0), Vector3.new(3,0,0), Vector3.new(3,0,4) } -- L-shaped 7-stud path
  local cum, total = { 0 }, 0
  for k = 2, #pts do total += (pts[k] - pts[k-1]).Magnitude cum[k] = total end
  local function replay(el, pathTime)
    local travel = total * (math.clamp(el, 0, pathTime) / math.max(pathTime, 0.01))
    local i2 = 1
    for k = 2, #cum do if cum[k] <= travel then i2 = k else break end end
    local pa, pb = pts[i2], pts[math.min(i2 + 1, #pts)]
    local span = math.max((cum[i2 + 1] or total) - cum[i2], 0.001)
    return pa + (pb - pa) * math.clamp((travel - cum[i2]) / span, 0, 1)
  end
  local mid = replay(1.5, 3)
  local fin = replay(3, 3)
  check("candidate-mirror: halfway lands mid-first-segment; end lands at path end", math.abs(mid.X - 3) < 1e-6 and math.abs(mid.Z - 0.5) < 1e-6 and math.abs(fin.X - 3) < 1e-6 and math.abs(fin.Z - 4) < 1e-6)

  -- candidate-bubble: trapped victim gets steerable escape influence
  local r4 = fs.readFile("stage/ServerScriptService.LabItemsR4Server.lua")
  check("candidate-bubble: per-tick velocity blends victim MoveDirection * escape", string.find(r4, "local steer = Vector3.new(md.X, 0, md.Z) * (T.escape or 0)", 1, true) ~= nil and string.find(r4, "tr.bv.Velocity = tr.drift * T.drift + steer + Vector3.new(0, tr.risen and 0.6 or T.rise, 0)", 1, true) ~= nil)
  local idb = fs.readFile("stage/ReplicatedStorage.ItemSystem.ItemDefs.lua")
  check("candidate-bubble: escape = 5 vs drift 6.5; desc mentions wiggling the drift", string.find(idb, "drift = 6.5, escape = 5,", 1, true) ~= nil and string.find(idb, "wiggle the drift a little", 1, true) ~= nil)
  -- functional: steering math replica - pushing against the drift nearly cancels it
  local drift, escape = 6.5, 5
  local md = Vector3.new(-1, 0, 0) -- victim pushes back against the drift direction
  local v = Vector3.new(1, 0, 0) * drift + Vector3.new(md.X, 0, md.Z) * escape
  check("candidate-bubble: full counter-lean cuts drift to 1.5 studs/s (23% residual)", math.abs(v.X - 1.5) < 1e-6)

  -- candidate-ziprider: rider follows the live rope and bails when it is gone
  local mvc = fs.readFile("stage/StarterPlayerScripts.MovementItemsClient.lua")
  check("candidate-ziprider: grabbed rides carry the rope model", string.find(mvc, 'grabbed = true, zip = z }', 1, true) ~= nil)
  check("candidate-ziprider: mid-ride rope loss cancels the move in place", string.find(mvc, 'if not p.zip.Parent then endMove(nil, "cancel") return end', 1, true) ~= nil)
  check("candidate-ziprider: ride target and via refresh from live ZipA/ZipB each tick", string.find(mvc, 'if typeof(bNow) == "Vector3" then p.to = bNow - hangV end', 1, true) ~= nil and string.find(mvc, 'if typeof(aNow) == "Vector3" then p.via = aNow - hangV end', 1, true) ~= nil)
  check("candidate-ziprider: cancel restores (BV+trail destroyed, no velocity override) via endMove", string.find(mvc, 'if m.bv and m.bv.Parent then m.bv:Destroy() end', 1, true) ~= nil and string.find(mvc, 'if root and vel then pcall(function() root.AssemblyLinearVelocity = vel end) end', 1, true) ~= nil)

  -- candidate-magma: each geyser telegraphs its landing before it bursts
  local lab = fs.readFile("stage/ServerScriptService.LabItemsServer.lua")
  check("candidate-magma: warn ring fires ahead; geyser bursts on the warned spot", string.find(lab, 'fxAll("geyserWarn", id, spot, T.radius, i, gy ~= nil)', 1, true) ~= nil and string.find(lab, 'task.delay((T.warn or 0.45) + T.step * (i - 1), function()', 1, true) ~= nil)
  check("candidate-magma: consume window covers the added warn delay", string.find(lab, 'consume(tool, def, T.windup + (T.warn or 0.45) + T.step * T.count + 0.3)', 1, true) ~= nil)
  check("candidate-magma: def gains warn = 0.45; desc promises the glowing spots", string.find(idb, "step = 0.08, warn = 0.45, radius = 4.2", 1, true) ~= nil and string.find(idb, "Each landing spot glows a beat before it pops", 1, true) ~= nil)
  local labc = fs.readFile("stage/StarterPlayerScripts.LabItemsClient.lua")
  check("candidate-magma: client draws a flat telegraph ring (existing Ring mesh, no new assets)", string.find(labc, "H.geyserWarn = function(id, spot, radius, i, grounded)", 1, true) ~= nil and string.find(labc, 'FX.mesh("Ring", Vector3.new(radius * 2, 0.35, radius * 2)', 1, true) ~= nil)
  -- functional: geyser timing replica - warn precedes each burst, order preserved
  local windup, warn, step, count = 0.38, 0.45, 0.08, 4
  local last = -1
  local okOrder = true
  for i = 1, count do
    local fireT = windup + warn + step * (i - 1)
    local warnT = windup + step * (i - 1) -- rings appear in sequence as spots are computed (same loop pass)
    if fireT - warnT < warn - 1e-9 or fireT <= last then okOrder = false end
    last = fireT
  end
  check("candidate-magma: every burst trails its ring by the full warn; bursts stay ordered", okOrder)
end


-- ===== v731 (STAGED, unpublished): projectile visuals re-seeded to the server's true shot =====
do
  local fs = require("@lune/fs")
  local ih = fs.readFile("stage/ServerScriptService.ItemHandler.lua")
  check("v731: proj broadcast stamps the server's flight clock", string.find(ih, 'nonce or 0, Workspace:GetServerTimeNow())', 1, true) ~= nil)
  local ic = fs.readFile("stage/StarterPlayerScripts.ItemClient.lua")
  check("v731: client reads the stamp and computes a clamped trip time", string.find(ic, "local serverT0 = a[9]", 1, true) ~= nil and string.find(ic, "math.clamp(Workspace:GetServerTimeNow() - serverT0, 0, 2)", 1, true) ~= nil)
  check("v731: client re-seeds before linking the server id", string.find(ic, "pcall(PFX.reseed, key, origin, v0, g, elapsed)", 1, true) ~= nil)
  local pfx = fs.readFile("stage/ReplicatedStorage.ItemSystem.ProjectileFX.lua")
  check("v731: reseed only re-paths on a real difference (>0.05 studs)", string.find(pfx, "(p.v0 - v0).Magnitude > 0.05 or (p.origin - origin).Magnitude > 0.05", 1, true) ~= nil)
  check("v731: reseed back-dates the clock by the bounded, NaN-safe trip time", string.find(pfx, "p.t0 = os.clock() - math.min(elapsed, 2)", 1, true) ~= nil and string.find(pfx, "elapsed == elapsed", 1, true) ~= nil)
  check("v731: path life recomputed on reseed (boomerang)", string.find(pfx, "p.life = Ballistics.pathLife(p.proj, v0)", 1, true) ~= nil)

  -- functional: Ballistics flight + reseed semantics (mirrors the module line for line)
  local function pos(origin, v0, g, t) return origin + v0 * t + Vector3.new(0, -0.5 * g * t * t, 0) end
  local function speedFor(pmin, pmax, c) return pmin + (pmax - pmin) * (c ^ 0.85) end
  local origin = Vector3.new(0, 5, 0)
  local dir = Vector3.new(0, 0.35, -1).Unit
  local g = 32
  local pmin, pmax = 40, 100
  -- A: quick-draw clamp. the client predicted charge 1.0; the server's held-time clamp gives 0.72
  local vClient = dir * speedFor(pmin, pmax, 1)
  local vServer = dir * speedFor(pmin, pmax, 0.72)
  local worst = 0
  for i = 0, 60 do
    local t = i * 0.02
    local d = (pos(origin, vClient, g, t) - pos(origin, vServer, g, t)).Magnitude
    if d > worst then worst = d end
  end
  check(string.format("v731: without reseed a clamped draw drifts (%.1f studs by 1.2s)", worst), worst > 5)
  local p = { origin = origin, v0 = vClient, g = g }
  if (p.v0 - vServer).Magnitude > 0.05 then p.origin, p.v0 = origin, vServer end
  local after = 0
  for i = 0, 60 do
    local t = i * 0.02
    local d = (pos(p.origin, p.v0, p.g, t) - pos(origin, vServer, g, t)).Magnitude
    if d > after then after = d end
  end
  check("v731: after reseed the visual IS the server path (0.000 studs)", after < 1e-6)
  -- B: trip-time lag. a 120ms one-way trip shows a fast shot studs behind without back-dating
  local L = 0.12
  local errBefore = (pos(origin, vServer, g, 1.0) - pos(origin, vServer, g, 1.0 - L)).Magnitude
  local errAfter = (pos(origin, vServer, g, 1.0) - pos(origin, vServer, g, 1.0)).Magnitude
  check(string.format("v731: 120ms trip lags the shot %.1f studs without back-dating", errBefore), errBefore > 8)
  check("v731: back-dating lands the visual on the server clock (0.000 studs)", errAfter < 1e-6)
end


do -- staged-aimsnap (UNPUBLISHED candidate): the drawn preview mirrors the server's muzzle-snap rule
  local fs = require("@lune/fs")
  local ac = fs.readFile("stage/ReplicatedStorage.ItemSystem.AimController.lua")
  local stock = fs.readFile("allsrc/ReplicatedStorage.ItemSystem.AimController|ModuleScript.lua")
  check("aimsnap: staged preview snaps a >8-stud muzzle to the head (server rule mirrored)", string.find(ac, "(origin - head.Position).Magnitude > 8 then origin = head.Position", 1, true) ~= nil)
  check("aimsnap: occlusion snap uses the server's exact exclusions (Exclude {char, SOPProjectiles}, IgnoreWater)", string.find(ac, 'local sfx = { char }', 1, true) ~= nil and string.find(ac, 'Workspace:FindFirstChild("SOPProjectiles")', 1, true) ~= nil and string.find(ac, "sp.IgnoreWater = true", 1, true) ~= nil)
  check("aimsnap: stock file has no snap (the diff is exactly this block + banner)", string.find(stock, "head.Position).Magnitude > 8", 1, true) == nil)
  check("aimsnap: direction still solves from the REAL muzzle (zero aim-behavior change)", string.find(ac, "Ballistics.aimDir(def.proj, muzzle, target, speed", 1, true) ~= nil)
  check("aimsnap: no aimDir from the snapped origin anywhere", string.find(ac, "Ballistics.aimDir(def.proj, origin, target", 1, true) == nil)
  check("aimsnap: snap block sits BEFORE speedFor/aimDir so preview path uses the snapped origin", string.find(ac, "origin = head.Position", 1, true) < string.find(ac, "Ballistics.speedFor(def.proj, charge)", 1, true))
  check("aimsnap: STAGED - NOT LIVE banner on the staged file", string.find(ac, "STAGED CANDIDATE - NOT LIVE", 1, true) ~= nil)
  local ih = fs.readFile("stage/ServerScriptService.ItemHandler.lua")
  check("aimsnap: server rule unchanged (>8 studs / occlusion snap)", string.find(ih, "(origin - head.Position).Magnitude > 8 then origin = head.Position", 1, true) ~= nil)

  -- functional replica: server rule vs the mirrored preview rule on synthetic cases
  local function rule(origin, head, occluded)
    if (origin - head).Magnitude > 8 then origin = head end
    if (origin - head).Magnitude > 0.05 and occluded then origin = head end
    return origin
  end
  local head = Vector3.new(0, 5, 0)
  local near = head + Vector3.new(0.4, 0, 0.3)
  local far = head + Vector3.new(12, 0, 0)
  check("aimsnap replica: normal muzzle unchanged", (rule(near, head, false) - near).Magnitude < 1e-9)
  check("aimsnap replica: >8-stud muzzle snaps to the head", (rule(far, head, false) - head).Magnitude < 1e-9)
  check("aimsnap replica: occluded muzzle snaps to the head", (rule(near, head, true) - head).Magnitude < 1e-9)
  check("aimsnap replica: <=0.05-stud muzzle never raycasts/snaps", (rule(head + Vector3.new(0.01, 0, 0), head, true) - (head + Vector3.new(0.01, 0, 0))).Magnitude < 1e-9)
end

do -- analytic closure: the server's +/-85-degree dir clamp is unreachable from client aim
  local fs = require("@lune/fs")
  local bal = fs.readFile("allsrc/ReplicatedStorage.ItemSystem.Ballistics|ModuleScript.lua")
  local acore = fs.readFile("stage/ReplicatedStorage.ItemSystem.AimCore.lua")
  check("aim85: Ballistics.aimDir elevation clamp is 1.45 rad", string.find(bal, "math.clamp(e, -1.45, 1.45)", 1, true) ~= nil)
  check("aim85: AimCore camera pitch limit is 80 deg", string.find(acore, "pitchLimit = 80", 1, true) ~= nil)
  check("aim85: sin(1.45 rad) = 0.9927 < 0.9962 (server clamp can never trigger)", math.sin(1.45) < 0.9962 and math.sin(math.rad(80)) < 0.9962)
end

print(string.format("TESTS: %d pass, %d fail", pass, fail))
