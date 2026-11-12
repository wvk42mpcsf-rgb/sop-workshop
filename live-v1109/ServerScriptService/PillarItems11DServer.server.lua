-- PillarItems11DServer (assistant, Nov 11 2026, SOP Test). The server side of ITEM REHAUL helper D (ReplicatedStorage.ItemSystem.ExtraDefs_Nov11D):
-- three items with a mechanic none of the other items has. the owner, 12:03 AM Nov 11: "not the same mechanic renamed 10 times ... readable
-- counterplay ... Make them feel different without turning every hit into an instant unfair knockout."
--   Fishing Net   a slow lobbed net; everyone it lands on can't walk or jump for 1.2 s. No push, no %. Shields / Mirror / Super Star /
--                 Ghost Cape / Bubble Wrap / a sleeping Sloth slip out of it. A net over the water just sinks. 1.5 s re-catch immunity.
--   Copycat Mask  8 s: the next item a rival within 40 studs uses (its "Uses" goes down) is copied: you get a fresh one-use clone from
--                 ServerStorage.Items (marked R11Rolled before it is parented, hold cap 6). Legendary / moment items are never copied.
--                 Nothing copied = the mask is kept (refund).
--   Decoy Duck    a big rubber duck in your colours for 5 s, riding your pillar. BotAI's own decoy rule (Workspace.SOPPlaced, attr Decoy +
--                 OwnerName: bots within 110 studs go after it) steers the bots; helper A's Homing Bees chasing you turn to the duck
--                 (through _G.SOPItems11A.bees, no edit to that script). Anyone who bumps the duck pops it and gets bonked back (push 24).
-- Every push goes through _G.SOPItemsNov9.hit (the damage % path). Timers use the SOPWorldClock task shim; step loops stand still while
-- Chronos has time stopped. Plugs into LabItemsServer HANDLERS (ItemHandler's gating runs first). No existing script edited; no uploads.
local WC = nil
local task = (function() local ok, W = pcall(function() return require(game:GetService("ServerScriptService"):WaitForChild("SOPWorldClock", 10)) end) if ok and type(W) == "table" then WC = W return W.task end return task end)()
local Players = game:GetService("Players")
local RS = game:GetService("ReplicatedStorage")
local SSS = game:GetService("ServerScriptService")
local SS = game:GetService("ServerStorage")
local Workspace = game:GetService("Workspace")
local RunService = game:GetService("RunService")

local Lab, N9
for _ = 1, 900 do
	Lab, N9 = _G.SOPLabItems, _G.SOPItemsNov9
	if Lab and Lab.HANDLERS and Lab.consume and Lab.setCd and N9 and N9.hit and N9.pillars then break end
	task.wait(0.1)
end
if not (Lab and Lab.HANDLERS and N9 and N9.hit) then warn("[R11D] LabItemsServer / Nov9 items not running; helper-D items inert") return nil end
local CombatUtil = require(SSS:WaitForChild("CombatUtil"))
local ItemCap, BB = nil, nil
pcall(function() ItemCap = require(SSS:WaitForChild("ItemCap", 5)) end)
pcall(function() BB = require(SSS:WaitForChild("BotBackpack", 5)) end)
local Defs = nil
pcall(function() Defs = require(RS:WaitForChild("ItemSystem"):WaitForChild("ItemDefs", 10)) end)

local fxEv = RS:FindFirstChild("R11DFX")
if not fxEv then fxEv = Instance.new("RemoteEvent") fxEv.Name = "R11DFX" fxEv.Parent = RS end
local Dx = { version = 1, stats = { uses = {}, hits = {}, misses = 0, refused = 0, caught = 0, slipped = 0, sunk = 0, copies = 0, refunds = 0, tooBig = 0, pops = 0, bonks = 0, beeTurns = 0 } }
_G.SOPItems11D = Dx
local function now() return os.clock() end
local function stime() return Workspace:GetServerTimeNow() end
-- game time: stands still while Chronos has time stopped (all lifetimes below run on it)
local gt = 0
local function stopped() return WC ~= nil and WC.stopped and WC.stopped() == true end
local function gnow() return gt end
Dx.gnow = gnow
Dx.stime = function() return stime() end
local function fxAll(...) fxEv:FireAllClients(...) end
local function fxTo(p, ...) if p then fxEv:FireClient(p, ...) end end
local function flat(v) return Vector3.new(v.X, 0, v.Z) end
local function unitFlat(v, fb) local f = flat(v) if f.Magnitude > 0.05 then return f.Unit end return fb or Vector3.new(0, 0, -1) end
local function finite(v)
	return typeof(v) == "Vector3" and v.X == v.X and v.Y == v.Y and v.Z == v.Z and math.abs(v.X) < 1e6 and math.abs(v.Y) < 1e6 and math.abs(v.Z) < 1e6
end
local function isUse(a) return a.phase == "release" or a.phase == "swing" or a.phase == "use" or a.phase == "fire" end
local function log(s) print("[R11D] " .. s) end
local function who(char, player) return player and player.Name or (char and char.Name) or "?" end
local function folder()
	local f = Workspace:FindFirstChild("R11DItems")
	if not f then f = Instance.new("Folder") f.Name = "R11DItems" f.Parent = Workspace end
	return f
end
local function placedFolder() -- BotAI's decoy folder (v114: bots go after a Decoy in here)
	local f = Workspace:FindFirstChild("SOPPlaced")
	if not f then f = Instance.new("Folder") f.Name = "SOPPlaced" f.Parent = Workspace end
	return f
end
local function alive(m)
	if not (m and m.Parent) then return false end
	local h = m:FindFirstChildOfClass("Humanoid")
	return h ~= nil and h.Health > 0 and m:FindFirstChild("HumanoidRootPart") ~= nil
end
local function playerOf(m) return m and Players:GetPlayerFromCharacter(m) or nil end
local function refuse(player, text)
	Dx.stats.refused += 1
	fxTo(player, "r11dRefuse", text)
	return false
end
local function spend(char, def, player, tool, delay)
	Lab.setCd(char, def.id, def.lab.cooldown or def.cooldown or 0.8, player)
	Lab.consume(tool, def, delay or 0.4)
	Dx.stats.uses[def.id] = (Dx.stats.uses[def.id] or 0) + 1
end
local function softCd(char, def, player, t) Lab.setCd(char, def.id, t or 0.4, player) end
local function hit(e, dir, power, lift, knocker, ownerId, id, kind)
	local ok = N9.hit(e, dir, power, lift, knocker, ownerId, id, kind)
	if ok then Dx.stats.hits[id] = (Dx.stats.hits[id] or 0) + 1 end
	return ok
end
local function entry(m)
	local r = m and m:FindFirstChild("HumanoidRootPart")
	local h = m and m:FindFirstChildOfClass("Humanoid")
	if not (r and h) then return nil end
	return { model = m, root = r, hum = h, player = playerOf(m), isBot = playerOf(m) == nil }
end
local function aimOf(char, root, a)
	local head = char:FindFirstChild("Head")
	local hp = head and head.Position or (root.Position + Vector3.new(0, 1.5, 0))
	local dir = (finite(a.dir) and a.dir.Magnitude > 0.3) and a.dir.Unit or root.CFrame.LookVector
	local origin = (finite(a.origin) and (a.origin - hp).Magnitude < 140) and a.origin or hp
	return origin, dir, hp
end
local function standH(char, root)
	local hum = char:FindFirstChildOfClass("Humanoid")
	local ok, h = pcall(function()
		if hum.RigType == Enum.HumanoidRigType.R6 then return 3 end
		return hum.HipHeight + root.Size.Y / 2
	end)
	return (ok and type(h) == "number" and h > 0.8 and h < 20) and h or 3
end
local function rayExcl(extra)
	local prm = RaycastParams.new()
	prm.FilterType = Enum.RaycastFilterType.Exclude
	local ex = { folder() }
	for _, pl in ipairs(Players:GetPlayers()) do if pl.Character then table.insert(ex, pl.Character) end end
	for _, n in ipairs({ "Bots", "LabFX", "MovementItems", "Nov9Items", "B1Items", "R11AItems", "R11BItems", "R11CItems", "SOPPlaced" }) do local f = Workspace:FindFirstChild(n) if f then table.insert(ex, f) end end
	if extra then for _, x in ipairs(extra) do table.insert(ex, x) end end
	prm.FilterDescendantsInstances = ex
	return prm
end
local function blocked(a, b, prm)
	local v = b - a
	if v.Magnitude < 0.05 then return false end
	return Workspace:Raycast(a, v, prm or rayExcl()) ~= nil
end
local function aimTarget(char, origin, dir, range, assist)
	local best, bs = nil, math.huge
	for _, e in ipairs(CombatUtil.getTargets(char)) do
		local v = e.root.Position - origin
		local along = v:Dot(dir)
		if along > 2 and along < range then
			local perp = (v - dir * along).Magnitude
			if perp <= 3.5 + along * (assist or 0.06) then
				local s = perp / math.max(along, 1) + along * 0.0015
				if s < bs and not blocked(origin, e.root.Position) then best, bs = e, s end
			end
		end
	end
	return best
end
local function waterY()
	local PX = _G.SOPPillarExtras
	if PX and PX.waterY then local ok, y = pcall(PX.waterY) if ok and type(y) == "number" then return y end end
	return 0
end
-- pillars: the part a thing sits on, so it rides that pillar when it moves (Closing Pillars) or sinks
local function capOf(pl)
	if not pl then return nil end
	local cap = pl.model:FindFirstChild("capital_geom") or pl.model:FindFirstChild("capital_geom", true)
	return (cap and cap:IsA("BasePart")) and cap or nil
end
local function attachAt(pos)
	local pl = N9.pillarUnder(pos, 1.5)
	local cap = capOf(pl)
	if not cap then return nil end
	return { part = cap, off = cap.CFrame:ToObjectSpace(CFrame.new(pos)), pl = pl }
end
local function follow(att)
	if att and att.part and att.part.Parent then return (att.part.CFrame * att.off).Position end
	return nil
end
Dx.attachAt, Dx.follow = attachAt, follow
-- who can't be netted / is safe from the duck's bonk: blessing + item shields, Mirror, Super Star, Ghost Cape, Bubble Wrap, sleeping Sloth,
-- flopping Tank, phasing Phantom (CombatUtil.isProtected covers the shields / Sloth / Tank / Phantom)
local function guarded(m)
	if not m then return false end
	if CombatUtil.isProtected(m) then return true end
	local t, st = now(), stime()
	if (m:GetAttribute("B1MirrorUntil") or 0) > t then return true end
	if (m:GetAttribute("SOPRollUntil") or 0) > t then return true end -- Ghost Cape / rolls: untouchable
	if (m:GetAttribute("B1StarUntil") or 0) > st then return true end
	if (m:GetAttribute("R11GhostUntil") or 0) > st then return true end
	local C11 = _G.SOPItems11C
	if C11 and type(C11.wraps) == "table" and C11.wraps[m] then return true end
	return false
end
Dx.guarded = guarded
local C = Color3.fromRGB
local WHITE, PEARL, NAVY, GOLD, SKY, SLATE = C(255, 255, 255), C(243, 246, 251), C(30, 42, 74), C(245, 183, 59), C(150, 220, 255), C(90, 103, 133)
local function mk(cls, props, parent)
	local p = Instance.new(cls)
	if p:IsA("BasePart") then
		p.Anchored = true p.CanCollide = false p.CanQuery = false p.CanTouch = false p.CastShadow = false
		p.Material = Enum.Material.SmoothPlastic
		p.TopSurface = Enum.SurfaceType.Smooth p.BottomSurface = Enum.SurfaceType.Smooth
	end
	for k, v in pairs(props) do if k ~= "Mesh" then p[k] = v end end
	if props.Mesh then local sm = Instance.new("SpecialMesh") sm.MeshType = props.Mesh sm.Parent = p end
	p.Parent = parent
	return p
end
local Hn = {}
local steps = {}

-- ===================== 1. FISHING NET =====================
local shots = {} -- [id] = shot
local shotN = 0
local netted = {} -- [model] = { t0, hold, hum, def }
local immuneTill = setmetatable({}, { __mode = "k" }) -- [model] = gnow() until which a net can't catch them again
Dx.shots, Dx.netted, Dx.immuneTill = shots, netted, immuneTill
local function freeNet(m, why)
	local n = netted[m]
	if not n then return end
	netted[m] = nil
	if n.hum and n.hum.Parent then pcall(CombatUtil.clearMod, n.hum, "r11d_net") end
	pcall(function() if m.Parent then m:SetAttribute("R11NetUntil", nil) end end)
	immuneTill[m] = gnow() + (n.def and n.def.lab.immune or 1.5)
	fxAll("r11dNetFree", m, why)
end
Dx.freeNet = freeNet
local function catchAt(pos, s)
	local L = s.def.lab
	local caught, slipped = {}, {}
	for _, e in ipairs(CombatUtil.getTargets(s.char)) do
		local v = e.root.Position - pos
		if flat(v).Magnitude <= L.radius and v.Y > -3 and v.Y < 7 then
			if guarded(e.model) then
				table.insert(slipped, e.model)
			elseif netted[e.model] or (immuneTill[e.model] or -1) > gnow() then
				table.insert(slipped, e.model)
			else
				if CombatUtil.setMod(e.hum, "r11d_net", { freeze = true, noJump = true }) ~= false then
					netted[e.model] = { t0 = gnow(), hold = L.hold, hum = e.hum, def = s.def }
					e.model:SetAttribute("R11NetUntil", stime() + L.hold)
					table.insert(caught, e.model)
				else
					table.insert(slipped, e.model) -- (a Sombrero's shade: nothing harmful sticks)
				end
			end
		end
	end
	Dx.stats.caught += #caught
	Dx.stats.slipped += #slipped
	if #caught == 0 then Dx.stats.misses += 1 end
	fxAll("r11dNetLand", s.id, pos, L.radius, caught, slipped, L.hold)
	if #caught > 0 then log(("net: %s caught %d"):format(s.char.Name, #caught)) end
	return caught
end
function Hn.r11d_net(char, root, def, a, knocker, ownerId, player, tool, isBot)
	if not isUse(a) or Lab.onCd(char, def.id) then return false end
	local L = def.lab
	local origin, dir, hp = aimOf(char, root, a)
	local aimPt = nil
	if isBot then
		local e = aimTarget(char, origin, dir, L.range, 0.15)
		if e then aimPt = e.root.Position - Vector3.new(0, standH(e.model, e.root), 0) end
	end
	if not aimPt then
		local r = Workspace:Raycast(origin, dir * (L.range + 40), rayExcl())
		aimPt = r and r.Position or (origin + dir * L.range)
	end
	local start = hp + unitFlat(dir) * 2
	local v = aimPt - start
	if flat(v).Magnitude > L.range then
		local f = flat(v).Unit * L.range
		v = Vector3.new(f.X, v.Y, f.Z)
	end
	if v.Magnitude < 1 then v = unitFlat(dir) * 4 - Vector3.new(0, 3, 0) end
	-- slow and readable: at least 0.75 s in the air, even close up
	local T = math.max(flat(v).Magnitude / L.speed, 0.75)
	local G = L.grav
	local vel = v / T + Vector3.new(0, 0.5 * G * T, 0)
	spend(char, def, player, tool, 0.35)
	shotN += 1
	local s = { id = shotN, char = char, def = def, start = start, vel = vel, G = G, t = 0, maxT = T + 4, last = start, prm = rayExcl({ char }),
		land = start + v, knocker = knocker, ownerId = ownerId }
	shots[s.id] = s
	fxAll("r11dNet", s.id, char, start, vel, G, s.maxT, s.land, L.radius)
	return true
end
steps.nets = function(dt)
	for id, s in pairs(shots) do
		s.t += dt
		local t = s.t
		local p = s.start + s.vel * t - Vector3.new(0, 0.5 * s.G * t * t, 0)
		local seg = p - s.last
		local wall = seg.Magnitude > 0.01 and Workspace:Raycast(s.last, seg, s.prm) or nil
		-- a net that comes down onto a body lands on them (at their feet)
		local body, bk = nil, math.huge
		if s.vel.Y - s.G * t < 0 then
			for _, e in ipairs(CombatUtil.getTargets(s.char)) do
				local c = e.root.Position
				local k = seg.Magnitude > 0.01 and math.clamp((c - s.last):Dot(seg) / seg:Dot(seg), 0, 1) or 1
				local q = s.last + seg * k
				if (q - c).Magnitude <= s.def.lab.catchR and (not wall or (q - s.last).Magnitude <= (wall.Position - s.last).Magnitude + 0.5) and k < bk then body, bk = e, k end
			end
		end
		s.last = p
		local landAt, onWater = nil, false
		if body then
			landAt = body.root.Position - Vector3.new(0, standH(body.model, body.root), 0)
		elseif wall then
			landAt = wall.Position
		elseif p.Y < waterY() + 0.3 or t >= s.maxT then
			landAt, onWater = p, true
		end
		if landAt then
			shots[id] = nil
			if not onWater and (landAt.Y < waterY() + 0.5 or N9.pillarUnder(landAt + Vector3.new(0, 0.5, 0), 1.5) == nil and not body) then onWater = true end
			if onWater then
				Dx.stats.sunk += 1
				Dx.stats.misses += 1
				fxAll("r11dNetSink", id, Vector3.new(landAt.X, math.max(waterY(), landAt.Y), landAt.Z))
			else
				catchAt(landAt, s)
			end
		end
	end
	for m, n in pairs(netted) do
		if not (m.Parent and n.hum and n.hum.Parent and n.hum.Health > 0) then freeNet(m, "gone")
		elseif gnow() - n.t0 >= n.hold then freeNet(m, "time") end
	end
end

-- ===================== 2. COPYCAT MASK =====================
local masks = {} -- [char] = { t0, def, tool, player, seen = { [Tool] = { uses, up } } }
Dx.masks = masks
local NEVER = { R11C_StarShower = true, R11C_BigGust = true, R11C_SnowGlobe = true, R11C_Shuffle = true }
local function rarityOf(name, tpl)
	local RH = _G.SOPItemRehaul
	if RH and type(RH.rarityOf) == "function" then
		local ok, r = pcall(RH.rarityOf, name, tpl)
		if ok and type(r) == "string" then return r end
	end
	local r = tpl and tpl:GetAttribute("Rarity")
	if type(r) == "string" then return r end
	local id = tpl and tpl:GetAttribute("ItemId")
	local d = Defs and Defs.Items and id and Defs.Items[id]
	return d and d.ui and d.ui.rarity or "Common"
end
-- can this Tool be copied? -> template, or nil + why
local function copyable(t, maskDef)
	if t:GetAttribute("SOPStarter") then return nil, "starter" end
	local items = SS:FindFirstChild("Items")
	local tpl = items and items:FindFirstChild(t.Name)
	if not (tpl and tpl:IsA("Tool")) then return nil, "notpool" end
	if t.Name == maskDef.tool or tpl:GetAttribute("R11Id") == maskDef.id then return nil, "mask" end
	local id = tpl:GetAttribute("ItemId")
	local d = Defs and Defs.Items and id and Defs.Items[id]
	local r = string.lower(rarityOf(t.Name, tpl))
	if NEVER[id or ""] or (d and (d.moment or (d.lab and d.lab.moment))) or r:find("legend") or r:find("mythic") or r:find("moment") then return nil, "big" end
	return tpl
end
Dx.copyable = copyable
local function counts(t)
	if not t:IsA("Tool") then return false end
	if ItemCap and ItemCap.counts then return ItemCap.counts(t) end
	return not t:GetAttribute("SOPStarter")
end
local function bagOf(m)
	local pl = playerOf(m)
	if pl then return pl:FindFirstChildOfClass("Backpack") or pl:FindFirstChild("Backpack") end
	return BB and BB.get(m, true) or nil
end
local function heldCount(m, except)
	local n = 0
	local pl = playerOf(m)
	local bag = pl and (pl:FindFirstChildOfClass("Backpack") or pl:FindFirstChild("Backpack")) or (BB and BB.get(m, false))
	for _, c in ipairs({ bag, m }) do
		if c then for _, t in ipairs(c:GetChildren()) do if t ~= except and counts(t) and not t:GetAttribute("UsedUp") then n += 1 end end end
	end
	return n
end
Dx.heldCount = heldCount
local function maskEnd(char, why)
	local m = masks[char]
	if not m then return end
	masks[char] = nil
	pcall(function() if char.Parent then char:SetAttribute("R11CopyUntil", nil) end end)
	if why == "time" then
		Dx.stats.refunds += 1
		if char.Parent and m.tool and m.tool.Parent then Lab.setCd(char, m.def.id, 1.0, m.player) end
		fxTo(m.player, "r11dRefuse", "Nothing to copy. You keep the mask!")
	end
	fxAll("r11dMaskEnd", char, why)
end
Dx.maskEnd = maskEnd
function Hn.r11d_mask(char, root, def, a, knocker, ownerId, player, tool, isBot)
	if not isUse(a) or Lab.onCd(char, def.id) then return false end
	if masks[char] then softCd(char, def, player, 0.4) return refuse(player, "Your mask is already on!") end
	local L = def.lab
	softCd(char, def, player, 0.6)
	local m = { t0 = gnow(), def = def, tool = tool, player = player, seen = setmetatable({}, { __mode = "k" }), warned = setmetatable({}, { __mode = "k" }) }
	masks[char] = m
	Dx.stats.uses[def.id] = (Dx.stats.uses[def.id] or 0) + 1
	char:SetAttribute("R11CopyUntil", stime() + L.time)
	fxAll("r11dMask", char, L.time, L.range)
	log(("mask on: %s"):format(who(char, player)))
	return true
end
local function giveCopy(char, m, tpl, from)
	local c = tpl:Clone()
	c:SetAttribute("Uses", 1)
	c:SetAttribute("UsedUp", nil)
	c:SetAttribute("R11Rolled", true) -- (the rehaul switch never re-draws it)
	c:SetAttribute("R11Copied", true)
	local bag = bagOf(char)
	if not bag then c:Destroy() return false end
	-- the mask goes, the copy takes its place (one for one: the hold cap 6 is kept)
	if m.tool and m.tool.Parent then Lab.consume(m.tool, m.def, 0) end
	c.Parent = bag
	return true
end
local function maskCopy(char, m, rival, t, tpl)
	if heldCount(char, m.tool) >= ((ItemCap and ItemCap.MAX) or 6) then
		if not m.warned.full then m.warned.full = true fxTo(m.player, "r11dRefuse", "Your bag is full!") end
		return false
	end
	if not giveCopy(char, m, tpl, rival) then return false end
	masks[char] = nil
	Dx.stats.copies += 1
	pcall(function() char:SetAttribute("R11CopyUntil", nil) end)
	fxAll("r11dCopied", char, rival, t.Name)
	fxTo(m.player, "r11dRefuse", "Copied: " .. t.Name .. "!")
	local rp = playerOf(rival)
	if rp then fxTo(rp, "r11dRefuse", "Copycat copied your " .. t.Name .. "!") end
	log(("mask: %s copied %s from %s"):format(char.Name, t.Name, rival.Name))
	return true
end
steps.masks = function(dt)
	for char, m in pairs(masks) do
		if not alive(char) then maskEnd(char, "gone")
		elseif not (m.tool and m.tool.Parent) then maskEnd(char, "lost")
		elseif gnow() - m.t0 >= m.def.lab.time then maskEnd(char, "time")
		else
			local root = char:FindFirstChild("HumanoidRootPart")
			local range = m.def.lab.range
			local done = false
			for _, e in ipairs(CombatUtil.getTargets(char)) do
				if done then break end
				local near = root and (e.root.Position - root.Position).Magnitude <= range
				for _, t in ipairs(e.model:GetChildren()) do
					if t:IsA("Tool") then
						local u, up = t:GetAttribute("Uses"), t:GetAttribute("UsedUp") == true
						local prev = m.seen[t]
						if prev and near and type(u) == "number" and ((type(prev.u) == "number" and u < prev.u) or (up and not prev.up)) then
							local tpl, why = copyable(t, m.def)
							if tpl then
								if maskCopy(char, m, e.model, t, tpl) then done = true break end
							elseif why == "big" and not m.warned[t] then
								m.warned[t] = true
								Dx.stats.tooBig += 1
								fxTo(m.player, "r11dRefuse", t.Name .. " is too big to copy!")
							end
						end
						m.seen[t] = { u = u, up = up }
					end
				end
			end
		end
	end
end

-- ===================== 3. DECOY DUCK =====================
local ducks = {} -- [model] = duck
Dx.ducks = ducks
local function notGreen(c)
	if typeof(c) ~= "Color3" then return GOLD end
	if c.G > c.R * 1.15 and c.G > c.B * 1.15 then return GOLD end
	return c
end
local function coloursOf(char)
	local bc = char:FindFirstChildOfClass("BodyColors")
	local torso = char:FindFirstChild("UpperTorso") or char:FindFirstChild("Torso")
	local head = char:FindFirstChild("Head")
	local body = (torso and torso:IsA("BasePart") and torso.Color) or (bc and bc.TorsoColor3) or GOLD
	local hc = (head and head:IsA("BasePart") and head.Color) or (bc and bc.HeadColor3) or PEARL
	return notGreen(body), notGreen(hc)
end
local function buildDuck(at, look, body, head, size)
	local k = size / 5
	local pv = CFrame.lookAt(at, at + look)
	local m = Instance.new("Model")
	m.Name = "R11DDecoyDuck"
	local function part(name, sz, cf, color, mat, refl)
		return mk("Part", { Name = name, Size = sz * k, CFrame = pv * CFrame.new(cf.Position * k) * (cf - cf.Position), Color = color, Material = mat or Enum.Material.SmoothPlastic,
			Reflectance = refl or 0.08, Mesh = Enum.MeshType.Sphere }, m)
	end
	-- Nov 11 item models (RS.ItemModelsNov11 = true): the approved Blender duck mesh, tinted with your shirt colour (its texture lets
	-- MeshPart.Color show through the body). "Body" stays as the invisible PrimaryPart in the same spot, so nothing else changes.
	local flag = RS:FindFirstChild("ItemModelsNov11")
	local lib = SS:FindFirstChild("ItemModelsNov11Lib")
	local src = flag and flag:IsA("BoolValue") and flag.Value and lib and lib:FindFirstChild("DecoyDuckWorld")
	if src and src:IsA("MeshPart") then
		local b = part("Body", Vector3.new(3.4, 2.6, 4.2), CFrame.new(0, 1.35, 0.3), body)
		b.Transparency = 1
		local dm = src:Clone()
		dm.Name = "DuckMesh"
		dm.Anchored = true dm.CanCollide = false dm.CanQuery = false dm.CanTouch = false dm.CastShadow = false
		dm.Size = src.Size * k
		dm.Color = body
		dm.CFrame = pv * CFrame.new(0, dm.Size.Y / 2, 0)
		dm.Parent = m
		m.PrimaryPart = b
		m:SetAttribute("R11D", true)
		m:SetAttribute("N11Mesh", true)
		return m
	end
	local b = part("Body", Vector3.new(3.4, 2.6, 4.2), CFrame.new(0, 1.35, 0.3), body)
	part("Belly", Vector3.new(3.0, 1.8, 3.6), CFrame.new(0, 0.95, 0.2), WHITE)
	part("Tail", Vector3.new(1.2, 1.2, 1.4), CFrame.new(0, 2.25, 2.25) * CFrame.Angles(math.rad(-35), 0, 0), body)
	part("WingL", Vector3.new(0.5, 1.4, 2.4), CFrame.new(-1.65, 1.55, 0.5) * CFrame.Angles(0, 0, math.rad(-12)), WHITE)
	part("WingR", Vector3.new(0.5, 1.4, 2.4), CFrame.new(1.65, 1.55, 0.5) * CFrame.Angles(0, 0, math.rad(12)), WHITE)
	part("Neck", Vector3.new(1.7, 1.2, 1.7), CFrame.new(0, 2.6, -1.0), body)
	part("Head", Vector3.new(2.2, 2.1, 2.2), CFrame.new(0, 3.55, -1.15), head)
	part("Beak", Vector3.new(1.3, 0.55, 1.4), CFrame.new(0, 3.35, -2.35), GOLD, nil, 0.15)
	part("Bow", Vector3.new(1.6, 0.6, 0.55), CFrame.new(0, 2.55, -1.85), NAVY)
	part("BowKnot", Vector3.new(0.5, 0.5, 0.5), CFrame.new(0, 2.55, -2.05), GOLD)
	part("Shine", Vector3.new(0.5, 0.9, 0.9), CFrame.new(-0.7, 4.05, -1.45), WHITE, Enum.Material.Neon, 0)
	m.PrimaryPart = b
	m:SetAttribute("R11D", true)
	return m
end
local function duckEnd(m, why, by)
	local d = ducks[m]
	if not d then return end
	ducks[m] = nil
	-- bees that were sent at the duck go back to chasing its owner
	local A = _G.SOPItems11A
	if A and type(A.bees) == "table" then
		for bm, b in pairs(A.bees) do
			if b.r11dDuck == m then
				b.r11dDuck = nil
				local back = alive(d.owner) and entry(d.owner) or nil
				if back then b.target = back elseif b.r11dWas then b.target = b.r11dWas end
				b.r11dWas = nil
			end
		end
	end
	local at = m.PrimaryPart and m.PrimaryPart.Position or d.pos
	if why == "bonk" or why == "bee" then Dx.stats.pops += 1 end
	fxAll("r11dDuckPop", m, at, why)
	if m.Parent then m:Destroy() end
end
Dx.duckEnd = duckEnd
function Hn.r11d_duck(char, root, def, a, knocker, ownerId, player, tool, isBot)
	if not isUse(a) or Lab.onCd(char, def.id) then return false end
	local L = def.lab
	local _, dir = aimOf(char, root, a)
	local look = unitFlat(dir, unitFlat(root.CFrame.LookVector))
	local feet = root.Position - Vector3.new(0, standH(char, root), 0)
	local side = Vector3.new(-look.Z, 0, look.X)
	local spot = nil
	for _, off in ipairs({ look * L.ahead, look * 2.5, side * 3.5, -side * 3.5, -look * 3 }) do
		local q = feet + off
		local pl = N9.pillarUnder(q + Vector3.new(0, 0.5, 0), 0.5)
		if pl and capOf(pl) and pl.center.Y > waterY() + 0.5 then
			local top = pl.center.Y
			if math.abs(top - feet.Y) < 4 then spot = Vector3.new(q.X, top, q.Z) break end
		end
	end
	if not spot then softCd(char, def, player, 0.4) return refuse(player, "Stand on a pillar to drop it!") end
	spend(char, def, player, tool, 0.3)
	for om, od in pairs(ducks) do if od.owner == char then duckEnd(om, "new") end end -- one duck each
	local body, head = coloursOf(char)
	local m = buildDuck(spot, -look, body, body, L.size) -- (all in your shirt colour; it faces you: it looks like it's standing beside you)
	m:SetAttribute("Decoy", true)
	m:SetAttribute("OwnerName", char.Name)
	m.Parent = placedFolder()
	local att = attachAt(spot)
	-- anyone already standing where it lands isn't bonked until they step out and come back (a duck is never a shove)
	local ignore = setmetatable({}, { __mode = "k" })
	local centre = spot + Vector3.new(0, 1.6 * L.size / 5, 0)
	for _, e in ipairs(CombatUtil.getTargets(char)) do
		local v = e.root.Position - centre
		if flat(v).Magnitude <= L.bumpR + 1 and math.abs(v.Y) < 5 then ignore[e.model] = true end
	end
	ducks[m] = { owner = char, def = def, t0 = gnow(), pos = spot, att = att, look = -look, knocker = knocker, ownerId = ownerId, player = player, ignore = ignore }
	fxAll("r11dDuck", m, spot, L.time)
	log(("duck: %s dropped a decoy"):format(who(char, player)))
	return true
end
steps.ducks = function(dt)
	local A = _G.SOPItems11A
	for m, d in pairs(ducks) do
		local L = d.def.lab
		if not m.Parent then ducks[m] = nil continue end
		if gnow() - d.t0 >= L.time then duckEnd(m, "time") continue end
		if not alive(d.owner) then duckEnd(m, "owner") continue end
		-- ride the pillar (Closing Pillars slides it, sinking pillars take it down)
		local p = follow(d.att)
		if d.att and not p then duckEnd(m, "sink") continue end
		if p then
			if p.Y < waterY() + 0.2 then duckEnd(m, "sink") continue end
			if (p - d.pos).Magnitude > 0.01 then
				d.pos = p
				local cur = m.PrimaryPart and m.PrimaryPart.Position
				if cur then
					local want = p + Vector3.new(0, 1.35 * L.size / 5, 0)
					m:PivotTo(m:GetPivot() + (want - cur))
				end
			end
		end
		local centre = d.pos + Vector3.new(0, 1.6 * L.size / 5, 0)
		-- someone bumps into it: POP, and they get bonked back (the trap)
		local bumped = nil
		for _, e in ipairs(CombatUtil.getTargets(d.owner)) do
			local v = e.root.Position - centre
			local inside = flat(v).Magnitude <= L.bumpR and math.abs(v.Y) < 5
			if d.ignore[e.model] then
				if not inside and flat(v).Magnitude > L.bumpR + 1 then d.ignore[e.model] = nil end
			elseif inside and gnow() - d.t0 >= 0.25 then bumped = e break end
		end
		if bumped then
			local away = unitFlat(bumped.root.Position - centre, unitFlat(-d.look))
			duckEnd(m, "bonk", bumped.model)
			if not guarded(bumped.model) then
				if hit(bumped, away, L.power, L.lift, d.knocker, d.ownerId, d.def.id, "duck") then Dx.stats.bonks += 1 end
			end
			continue
		end
		-- helper A's Homing Bees: one that is chasing the duck's owner turns to the duck; at the duck it pops it
		if A and type(A.bees) == "table" then
			for bm, b in pairs(A.bees) do
				if b.r11dDuck == nil and b.target and b.target.model == d.owner and b.owner ~= d.owner and bm.Parent then
					b.r11dWas = b.target
					b.r11dDuck = m
					b.target = { model = d.owner, root = m.PrimaryPart, hum = b.target.hum, player = nil, isBot = true }
					Dx.stats.beeTurns += 1
					fxAll("r11dBeeTurn", bm, m)
				end
				if b.r11dDuck == m and typeof(b.pos) == "Vector3" and (b.pos - centre).Magnitude <= 3.2 then
					A.bees[bm] = nil
					if bm.Parent then bm:Destroy() end
					duckEnd(m, "bee")
					break
				end
			end
		end
	end
end

-- ===================== wiring =====================
for k, f in pairs(Hn) do Lab.HANDLERS[k] = f end
Dx.HANDLERS = Hn
RunService.Heartbeat:Connect(function(dt)
	if stopped() then return end
	dt = math.min(dt, 0.1)
	gt += dt
	for name, f in pairs(steps) do
		local ok, err = pcall(f, dt)
		if not ok then warn("[R11D] step " .. name .. ": " .. tostring(err)) end
	end
end)
local function clearAll()
	for m in pairs(netted) do freeNet(m, "clear") end
	for ch in pairs(masks) do maskEnd(ch, "clear") end
	for m in pairs(ducks) do duckEnd(m, "clear") end
	table.clear(shots) table.clear(netted) table.clear(masks) table.clear(ducks)
	local f = Workspace:FindFirstChild("R11DItems")
	if f then f:ClearAllChildren() end
	fxAll("r11dClear")
end
Dx.clearAll = clearAll
local rse = SSS:FindFirstChild("RoundStateEvent") or SSS:WaitForChild("RoundStateEvent", 10)
if rse then
	rse.Event:Connect(function(state)
		if state == "Intermission" or state == "RoundStart" then clearAll() end
	end)
end
-- a fighter in the water is out: free them, drop their mask, pop their duck
Players.PlayerRemoving:Connect(function(p)
	local ch = p.Character
	if ch then freeNet(ch, "left") maskEnd(ch, "left") for m, d in pairs(ducks) do if d.owner == ch then duckEnd(m, "owner") end end end
end)
log("ready")
return nil
