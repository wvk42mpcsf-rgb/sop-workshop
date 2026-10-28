--!nocheck
-- Lead Dev's Codex, R457. TEMP Studio telemetry, never ship. No remote/file output.
local RunService = game:GetService("RunService")
local Probe = {}
local active = nil
local connections = {}

local function permitted()
	return RunService:IsStudio() and RunService:IsClient() and workspace:GetAttribute("R457ReplayProbe") == true
end

local function disconnect()
	for _, connection in connections do
		connection:Disconnect()
	end

	table.clear(connections)
end

local function sample(tag, track, saved, deadline, flag)
	local row = active
	if not row then
		return
	end
	if #row.events >= 512 then
		row.overflow = true
		disconnect()
		return
	end
	local event = {
		tag = tag, t = os.clock(), render = row.render, animation = row.animation,
		saved = saved, deadline = deadline, flag = flag,
	}
	if track then
		local ok, err = pcall(function()
			event.speed = track.Speed
			event.position = track.TimePosition
			event.playing = track.IsPlaying
			event.length = track.Length
			event.weight = track.WeightCurrent
		end)
		if not ok then
			event.error = tostring(err)
		end
	end
	table.insert(row.events, event)
end

-- Operator arms a row BEFORE ordinary M1 input. m1Called binds the actual cached track.
function Probe.arm(rowId, mode, model)
	assert(permitted(), "R457 requires private Studio client and explicit workspace opt-in")
	assert(active == nil, "finish prior row first")
	assert(mode == "natural" or mode == "owned_zero", "unknown replay mode")
	assert(typeof(model) == "Instance" and model:IsA("Model"), "real model required")
	active = {
		id = rowId, mode = mode, model = model, events = {}, render = 0, animation = 0,
		status = "not_run", injected = false, m1Calls = 0,
	}

	table.insert(connections, RunService.PreAnimation:Connect(function(dt)
		if active then
			active.animation += 1
			sample("pre_animation", active.track)
			active.events[#active.events].dt = dt
		end
	end))
	table.insert(connections, RunService.PreRender:Connect(function(dt)
		if active then
			active.render += 1
			sample("pre_render", active.track)
			active.events[#active.events].dt = dt
		end
	end))
	local row = active
	task.delay(2, function()
		if active == row then
			sample("timeout", row.track)
			disconnect()
		end
	end)
end

-- Add only at the actual M1Anim loaded:Play call in a disposable copy.
function Probe.m1Called(model, track, speed, clipName)
	if not permitted() or not active or model ~= active.model then
		return
	end
	local row = active
	row.m1Calls += 1
	if row.track == nil then
		local humanoid = model:FindFirstChildOfClass("Humanoid")
		assert(humanoid and humanoid:FindFirstChildOfClass("Animator"), "live Humanoid Animator required")
		assert(typeof(track) == "Instance" and track:IsA("AnimationTrack") and track.Length > 0, "loaded M1 track required")
		row.track = track
		row.clip = clipName -- existing clip label only, no player names
		row.initialCallSpeed = speed
	end
	if track == row.track then
		sample("m1_play_call", track, speed)
	else
		row.otherM1Track = true
	end
end

-- Called by generated TEMP Feel instrumentation; filters by exact model AND track identity.
function Probe.mark(tag, model, track, saved, deadline, flag)
	if not permitted() or not active or model ~= active.model then
		return
	end
	local row = active
	if track == nil then
		sample(tag, row.track, saved, deadline, flag)
		return
	end
	if track ~= row.track then
		return
	end
	sample(tag, track, saved, deadline, flag)
	if tag == "pause_after" and row.mode == "owned_zero" and not row.injected then
		row.injected = true
		task.defer(function()
			if active ~= row or not permitted() then
				return
			end
			if not track.IsPlaying or track.Speed ~= 0 or os.clock() >= deadline then
				sample("injection_invalid", track)
				return
			end
			-- Explicit engine control on the REAL cached M1 track under the REAL hold.
			-- Never present this deliberate replay as naturally occurring game input.
			sample("injected_play_zero", track)
			track:Play(0, 1, 0)
		end)
	end
end

function Probe.finish()
	assert(active, "no active row")
	disconnect()
	local row = active
	sample("finish", row.track)
	active = nil
	-- Return JSON-safe telemetry only; operator evaluates against the runbook.
	row.model = nil
	row.track = nil
	return row
end

return Probe
