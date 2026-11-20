-- B1SwapRule (assistant, Nov 11 2026, item rehaul). ONE rule for "who will Swap trade places with", used by BOTH the server
-- (PillarItemsB1Server, the real decision) and the holder's aim preview (PillarItemsB1Client), so the ring you see is exactly
-- who the server lets you swap with. Code-review finding (Nov 10): the preview picked by its own looser rule (range + 20, no line
-- of sight, no shield or water check), so it could show a ring on someone the server then refused. Reproduced in the emulator
-- (files/game/overnight-nov11/items/review_repro_before_fix.txt) before this fix.
-- pick(origin, dir, range, o) -> target model or nil, reason ("ok" | "none" | "blocked" | "shielded" | "water"), the candidate
--   o.exclude   = the swapper's character (never picked)
--   o.raycast   = function(from, vector) -> hit or nil (the caller's own Exclude params: characters, bots, item folders)
--   o.assist    = cone widening per stud (0.06 players, 0.12 bots: bots aim with their whole body)
--   o.waterY    = the current flood line (Y); o.myY = the swapper's own root Y
local Players = game:GetService("Players")
local Workspace = game:GetService("Workspace")
local R = {}
R.SHIELD_NAME = "SOPShield"
-- the same test as CombatUtil.isProtected (every input here replicates: the ForceField and the attributes)
-- Nov 12: the OG Shield's forward barrier stops a Swap aimed at its FRONT (same test as CombatUtil.barrierBlocks; inputs replicate)
function R.barrierBlocks(model, fromPos)
	if typeof(model) ~= "Instance" or typeof(fromPos) ~= "Vector3" or model:GetAttribute("SOPBarrierUp") ~= true then return false end
	local root = model:FindFirstChild("HumanoidRootPart")
	if not root then return false end
	local v = fromPos - root.Position
	local flat = Vector3.new(v.X, 0, v.Z)
	local d = flat.Magnitude
	if d < 3.0 or math.abs(v.Y) > d * 1.6 + 3 then return false end
	local lv = root.CFrame.LookVector
	local f = Vector3.new(lv.X, 0, lv.Z)
	if f.Magnitude < 0.05 then return false end
	return f.Unit:Dot(flat / d) >= math.cos(math.rad(62))
end
function R.isProtected(model, fromPos)
	if not model then return false end
	if fromPos ~= nil and R.barrierBlocks(model, fromPos) then return true end
	if model:FindFirstChild(R.SHIELD_NAME) then return true end
	if model:GetAttribute("SlothImmune") or model:GetAttribute("BellyFlopAir") or model:GetAttribute("PhantomPhase") then return true end
	-- Nov 11 rehaul: a Ghost Cape user can't be swapped either (attribute is a server-time number)
	local gh = model:GetAttribute("R11GhostUntil")
	if type(gh) == "number" and gh > workspace:GetServerTimeNow() then return true end
	local p = Players:GetPlayerFromCharacter(model)
	if p and p:GetAttribute("SlothImmune") then return true end
	return false
end
-- the fighters that can be swapped with: the same list as CombatUtil.getTargets (players in the round + bots, alive)
function R.candidates(exclude)
	local out = {}
	for _, pl in ipairs(Players:GetPlayers()) do
		local ch = pl.Character
		if ch and ch ~= exclude and pl:GetAttribute("InRound") then table.insert(out, ch) end
	end
	local bots = Workspace:FindFirstChild("Bots")
	if bots then for _, m in ipairs(bots:GetChildren()) do if m:IsA("Model") and m ~= exclude then table.insert(out, m) end end end
	local res = {}
	for _, m in ipairs(out) do
		local r = m:FindFirstChild("HumanoidRootPart") or m.PrimaryPart
		local h = m:FindFirstChildOfClass("Humanoid")
		if r and h and h.Health > 0 then table.insert(res, { model = m, root = r }) end
	end
	return res
end
-- the flood line, the same maths as PillarExtrasServer.waterY (KillPlane - 1, never under the sea level 0)
function R.waterY()
	if Workspace:GetAttribute("SOPWaterPct") == nil then return 0 end
	local wc = Workspace:FindFirstChild("WaterController", true)
	local kp = wc and wc:FindFirstChild("KillPlane", true) or Workspace:FindFirstChild("KillPlane", true)
	if kp and kp:IsA("BasePart") then return math.max(0, kp.Position.Y - 1) end
	return 0
end
function R.pick(origin, dir, range, o)
	o = o or {}
	local assist = o.assist or 0.06
	local list = o.list or R.candidates(o.exclude)
	local best, bs = nil, math.huge
	for _, e in ipairs(list) do
		local v = e.root.Position - origin
		local along = v:Dot(dir)
		if along > 2 and along < range then
			local perp = (v - dir * along).Magnitude
			if perp <= 3.5 + along * assist then
				local s = perp / math.max(along, 1) + along * 0.0015
				if s < bs then
					local hit = o.raycast and o.raycast(origin, v) or nil
					if not hit then best, bs = e, s end
				end
			end
		end
	end
	if not best then return nil, "none", nil end
	if R.isProtected(best.model, origin) then return nil, "shielded", best end
	local wy = o.waterY or 0
	if best.root.Position.Y < wy + 2 or (o.myY and o.myY < wy + 2) then return nil, "water", best end
	return best, "ok", best
end
return R
