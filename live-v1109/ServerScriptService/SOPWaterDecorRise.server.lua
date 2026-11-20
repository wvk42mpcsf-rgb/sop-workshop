-- SOPWaterDecorRise (assistant, Nov 8 2026). the owner 10:12 AM: "Closer + bigger plus reduce the fog so it's behind the decorations".
-- LOOKS ONLY. The ocean decor (Workspace.SOPWaterDecor) sits on the sea just outside the rise band (the band is terrain water out
-- to 360 studs from the centre; the decor starts at 362.5). When the sudden-death water rises, the band becomes a tall block of
-- water and the decor would end up behind / under it. This script lifts every decor piece with the band's top, so they keep
-- floating on the water line, and lowers them back when RoundSystem removes the rise at round end.
-- It only READS the 4 RisingWaterRing parts that RoundSystem makes (same way WaterTerrain does) and only MOVES the decor parts
-- (anchored, no collision / touch / query). Nothing here touches the water, the drown check, the kill plane or any player.
-- ROLLBACK: delete this script (the decor then stays at sea level).
local Workspace = game:GetService("Workspace")
local TweenService = game:GetService("TweenService")

local SEA_Y = 0
local folder = Workspace:WaitForChild("SOPWaterDecor", 60)
if not folder then return end

local pieces = {} -- [part] = base CFrame (at sea level)
for _, p in ipairs(folder:GetChildren()) do
	if p:IsA("BasePart") then pieces[p] = p.CFrame end
end

local rings = {}
local pending = false
local lastLift = 0
local function apply()
	pending = false
	local top = nil
	for p in pairs(rings) do
		if p.Parent then
			local t = p.Position.Y + p.Size.Y / 2
			if not top or t > top then top = t end
		else
			rings[p] = nil
		end
	end
	-- same 4-stud steps the band's terrain water fills in (WaterTerrain rounds the ring top the same way)
	local lift = 0
	if top then lift = math.max(0, math.floor(top / 4 + 0.5) * 4 - SEA_Y) end
	if lift == lastLift then return end
	local dur = (lift > lastLift) and 0.9 or 1.5
	lastLift = lift
	for p, base in pairs(pieces) do
		if p.Parent then
			pcall(function()
				TweenService:Create(p, TweenInfo.new(dur, Enum.EasingStyle.Sine, Enum.EasingDirection.Out), { CFrame = base + Vector3.new(0, lift, 0) }):Play()
			end)
		end
	end
end
local function queue() if not pending then pending = true task.defer(apply) end end
local function hookRing(p)
	if rings[p] or not p:IsA("BasePart") or p.Name ~= "RisingWaterRing" then return end
	rings[p] = true
	p:GetPropertyChangedSignal("CFrame"):Connect(queue)
	p:GetPropertyChangedSignal("Size"):Connect(queue)
	p.AncestryChanged:Connect(queue)
	queue()
end
local function watch(holder)
	for _, c in ipairs(holder:GetChildren()) do hookRing(c) end
	holder.ChildAdded:Connect(hookRing)
end
watch(Workspace)
local arena = Workspace:FindFirstChild("Arena") or Workspace:WaitForChild("Arena", 30)
if arena then watch(arena) end
-- safety net: if a ring update was ever missed, re-read every 2 s (cheap: 4 parts)
task.spawn(function()
	while true do
		task.wait(2)
		queue()
	end
end)
