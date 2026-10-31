-- READ-ONLY EXPORT of Survive On Pillars (SOP Test) live v564, 2026-10-30.
-- Instance: StarterPlayer.StarterPlayerScripts.SeraphSkirtSway (LocalScript). Editing this file changes nothing in the game.
-- Owner names, user ids and redeem codes are redacted; everything else is the real source.

-- SeraphSkirtSway (v345): Seraph's skirt is two pieces - the back/sides (Skin_Skirt, fixed to the torso) and a front
-- panel (Skin_SkirtFront) that swings forward from its waist hinge with whichever leg is forward (half the leg's angle),
-- so the skirt can hang slim and close to the body without the legs poking through it when she walks or runs.
-- Client-side and cheap, like SeraphWingFlap: only the front panel's SkinWeld.C0 changes, about the hinge stored on the
-- panel (attributes SkirtHinge = point in Torso space, SkirtGain, SkirtMaxDeg). The panel opens at once with the leg and
-- settles back softly. Visual only: the panel is massless and has no collision, touch or query. No gameplay effect.
local RunService = game:GetService("RunService")

local MAXDIST = 250    -- skip Seraphs far from the camera
local SETTLE = 12      -- how fast the panel falls back when the leg comes back (per second)

local tracked = {}  -- [model] = state
local pending = {}  -- [model] = true while waiting for parts to stream in

local function stop(model)
	local d = tracked[model]
	if not d then return end
	tracked[model] = nil
	if d.weld.Parent then d.weld.C0 = d.rest end
end

local function tryStart(model)
	if tracked[model] then return true end
	local torso = model:FindFirstChild("Torso")
	local rl = model:FindFirstChild("Right Leg")
	local ll = model:FindFirstChild("Left Leg")
	local hum = model:FindFirstChildOfClass("Humanoid")
	local panel = model:FindFirstChild("Skin_SkirtFront")
	local weld = panel and panel:FindFirstChild("SkinWeld")
	local hinge = panel and panel:GetAttribute("SkirtHinge")
	if not (torso and rl and ll and hum and weld and weld:IsA("Weld") and typeof(hinge) == "Vector3") then return false end
	if hum.Health <= 0 then return false end
	local gain = panel:GetAttribute("SkirtGain")
	local maxDeg = panel:GetAttribute("SkirtMaxDeg")
	tracked[model] = {
		torso = torso, rl = rl, ll = ll, hum = hum, weld = weld, rest = weld.C0,
		hinge = CFrame.new(hinge),
		gain = type(gain) == "number" and gain or 0.5,
		max = math.rad(type(maxDeg) == "number" and maxDeg or 25),
		cur = 0,
	}
	return true
end

local function consider(model)
	if not model:IsA("Model") then return end
	if tryStart(model) then pending[model] = nil return end
	pending[model] = os.clock() + 10   -- parts may still be streaming in: retry for 10 s
end

-- forward swing of a leg relative to the torso, in radians (+ = foot ahead of her, - = behind)
local function legForward(torsoCF, leg)
	local up = torsoCF:VectorToObjectSpace(leg.CFrame.UpVector)
	return math.atan2(up.Z, up.Y)
end

for _, c in ipairs(workspace:GetChildren()) do consider(c) end
workspace.ChildAdded:Connect(consider)
workspace.ChildRemoved:Connect(function(c)
	stop(c)
	pending[c] = nil
end)

RunService.RenderStepped:Connect(function(dt)
	if next(pending) ~= nil then
		local now = os.clock()
		for model, untilT in pairs(pending) do
			if tryStart(model) or now > untilT or not model.Parent then pending[model] = nil end
		end
	end
	if next(tracked) == nil then return end
	local cam = workspace.CurrentCamera
	local camPos = cam and cam.CFrame.Position
	for model, d in pairs(tracked) do
		if not model.Parent or not d.torso.Parent or not d.weld.Parent or d.hum.Health <= 0 then
			stop(model)
		elseif not camPos or (d.torso.CFrame.Position - camPos).Magnitude <= MAXDIST then
			local tcf = d.torso.CFrame
			local th = math.max(0, legForward(tcf, d.rl), legForward(tcf, d.ll))
			local target = math.min(d.max, d.gain * th)
			if target >= d.cur then
				d.cur = target
			else
				d.cur = target + (d.cur - target) * math.exp(-SETTLE * (dt or 0.016))
			end
			d.weld.C0 = d.hinge * CFrame.Angles(d.cur, 0, 0) * d.hinge:Inverse() * d.rest
		end
	end
end)
