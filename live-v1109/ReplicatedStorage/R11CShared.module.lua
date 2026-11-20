-- R11CShared (assistant, Nov 11 2026, item rehaul helper C). Rules the server AND the client both use, so an aim preview shows exactly
-- what the server will do (the owner's review note: "Swap's preview needs to match who the server will actually let you swap with";
-- the same rule for the Grab Bag here).
local S = {}
S.ATTR_STEAL = "R11CSteal" -- set by the server on every fighter: how many items in their bag can be stolen (0 = shielded / none)
local function flat(v) return Vector3.new(v.X, 0, v.Z) end
S.flat = flat
-- GRAB BAG target: the fighter nearest the aim ray, inside `range`, alive, with something to steal, in sight.
-- cands = { { model, root, alive, steal } ...}; sight(origin, vec) -> true when nothing is in the way
function S.grabPick(origin, dir, range, cands, sight)
	if typeof(origin) ~= "Vector3" or typeof(dir) ~= "Vector3" or dir.Magnitude < 0.3 then return nil end
	dir = dir.Unit
	local list = {}
	for _, c in ipairs(cands) do
		if c.alive and (c.steal or 0) > 0 and c.root then
			local v = c.root.Position - origin
			local along = v:Dot(dir)
			if along > 2 and along < range then
				local perp = (v - dir * along).Magnitude
				if perp <= 3.5 + along * 0.06 then table.insert(list, { c = c, s = perp / math.max(along, 1) + along * 0.0015, v = v }) end
			end
		end
	end
	table.sort(list, function(a, b) return a.s < b.s end)
	for _, x in ipairs(list) do
		if sight(origin, x.v) then return x.c end
	end
	return nil
end
-- the pillar under a point, from a list of { model, cap, center (top middle), half } (square tops, in the cap's own frame)
function S.onTop(p, pos, slack)
	local lp = p.cap.CFrame:PointToObjectSpace(pos)
	local top = p.cap.Size.Y / 2
	return math.abs(lp.X) <= p.half + (slack or 0) and math.abs(lp.Z) <= p.half + (slack or 0) and lp.Y >= top - 3 and lp.Y <= top + 12
end
function S.pillarsFrom(arena)
	local out = {}
	if not arena then return out end
	for _, m in ipairs(arena:GetChildren()) do
		local cap = m:IsA("Model") and m:FindFirstChild("capital_geom", true)
		if cap and cap:IsA("BasePart") then
			local cf = cap.CFrame
			table.insert(out, { model = m, cap = cap, center = (cf * CFrame.new(0, cap.Size.Y / 2, 0)).Position, half = math.min(cap.Size.X, cap.Size.Z) / 2 })
		end
	end
	return out
end
-- how far from `pos` to the edge of that pillar's top going along flat direction `d` (square top), or nil when not on it
function S.edgeDist(p, pos, d)
	local lp = p.cap.CFrame:PointToObjectSpace(pos)
	local ld = p.cap.CFrame:VectorToObjectSpace(d)
	local best = math.huge
	for _, ax in ipairs({ "X", "Z" }) do
		local dv = ld[ax]
		if math.abs(dv) > 1e-4 then
			local lim = (dv > 0) and (p.half - lp[ax]) or (p.half + lp[ax])
			best = math.min(best, lim / math.abs(dv))
		end
	end
	return best
end
-- drift step for the wind / ice: never moves a fighter closer than `keep` studs to the edge it is heading for
function S.safeStep(pills, pos, step, keep)
	local d = flat(step)
	local m = d.Magnitude
	if m < 1e-4 then return Vector3.zero end
	local u = d / m
	for _, p in ipairs(pills) do
		if S.onTop(p, pos, 0.5) then
			local e = S.edgeDist(p, pos, u)
			local room = e - keep
			if room <= 0 then return Vector3.zero end
			return u * math.min(m, room)
		end
	end
	return Vector3.zero -- not on a pillar (in the air / in the water): the wind does nothing
end
-- a read-only copy of CombatUtil.isProtected (attributes + the shield ForceField replicate, so a client can ask too):
-- shielded / Super Star / sleeping Sloth / flopping Tank / phasing Phantom fighters are immune to the wind, the ice, the honey and the shuffle
function S.isProtected(model, player)
	if not model then return false end
	if model:FindFirstChild("SOPShield") then return true end
	if model:GetAttribute("SlothImmune") or model:GetAttribute("BellyFlopAir") or model:GetAttribute("PhantomPhase") then return true end
	if player and player:GetAttribute("SlothImmune") then return true end
	return false
end
return S
